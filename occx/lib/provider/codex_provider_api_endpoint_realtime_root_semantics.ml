(* Completeness deepening round 12 (2026-12-24): codex-api
   endpoint / realtime-websocket / responses-websocket /
   session / error / telemetry root supply shallow surface,
   semantic 1:1 at 52baeae.

   What the generic engine still only pinned in
   codex_provider_surface_api (42 entries) was the本体 of:
   image-error into_parts and images/session request-telemetry
   attachment; memory summarize input encoding; models raw fetch
   (URL override, body limit, ETag); realtime call creation
   (session/headers arms, AVAS validation, backend JSON vs
   multipart body, intent/architecture query shaping, SDP and
   Location call-id decoding); realtime websocket writer
   (session history, audio frame parser split, conversation
   item / function-call output / handoff / standalone handoff /
   response-create / session-update messages with frameless
   500-byte context-append chunking, transport close swap,
   payload send closed ladder); realtime events (next_event
   pending/closed/read-error/close/binary ladder with active
   transcript updates, transcript tail and completed-transcript
   draining); realtime client builders and WebRTC sideband
   connect (URL normalization, session-id header, merge
   precedence, initialize ladder, retry loop with policy /
   session-ended short-circuits); sideband transport simulation
   (32-deep channels, 1MiB message bound, drain-on-shutdown,
   write command ladder) and close_sideband_input; responses
   stream_request_with_observer (encode, observer, session /
   subagent headers, private tool-results splice, redirect
   restart without private results); responses websocket
   uses_url_host / is_closed / probe_handshake /
   connect_with_connector / probe before_upgrade; endpoint
   session stream_encoded_json_with; current-user usage fetch
   and decode (exact period/amount grammar, ties-to-even
   percent); provider error parsing with cyber-failure binding;
   cyber refusal pending/handle_error; responses event error
   unwrapping; request-telemetry retry wrapper; and the
   codex-client SSE stream pump.  Live effects (HTTP sends,
   socket dials, spawns, sleeps) stay with the wiring modules;
   every decision those calls depend on is computed here over
   supplied state, with responses/outcomes injected so the
   ladders are executable.  Realtime outbound messages, session
   JSON, call-id decoding and chunking are reused from
   Codex_realtime; terminal provider error parsing is reused
   from Codex_api_error and overlaid with the cyber context it
   does not carry.  Copy complete first; literals verbatim.
   Credential values never cross the JSON boundary: auth
   providers, factories and header values supplied by callers
   are presence/shape only in plans, and SDP bodies are carried
   as the request body they are, never logged.

   JSON boundary convention (as registered): registry entries
   carry no [self], so adapters run over the default
   client/connection/session unless a parameter object carries
   supplied state (["self"] / ["state"] / ["session"] /
   ["provider"]) or an outcome field (["response"], ["error"],
   ["attempts"], ["messages"], ...).  Results are
   [{ok:true, value|...}] / [{ok:false, error}] with upstream
   ApiError variant names and messages verbatim; builder methods
   return the updated self object directly. *)

module J = Codex_json
module U = Codex_encoding_utilities module R = Codex_realtime
let field name j = J.get name j
let field_string name j = J.get_string name j
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let bool_of_json default = function J.Bool b -> b | _ -> default
let int_of_json default = function | J.Num n -> Option.value (int_of_string_opt n) ~default | _ -> default
let int64_of_json default = function | J.Num n -> Option.value (Int64.of_string_opt n) ~default | _ -> default
let list_of_json = function J.Arr xs -> xs | _ -> []
let opt_string_json = function Some s -> J.str s | None -> J.Null
let is_present = function J.Null -> false | _ -> true
let injected name params = List.find_map (fun j -> match j with J.Obj _ -> J.get name j | _ -> None) params
let injected_bool name params = match injected name params with Some (J.Bool b) -> b | _ -> false
let state_of params = match injected "self" params with | Some _ as s -> s | None -> (
      match injected "state" params with | Some _ as s -> s | None -> injected "session" params)
let set_field name value = function | J.Obj fields -> J.obj ((name, value) :: List.remove_assoc name fields)
  | _ -> J.obj [ (name, value) ]
let ok_value v = J.obj [ ("ok", J.bool true); ("value", v) ]
let ok_unit = J.obj [ ("ok", J.bool true) ]
let err_json e = J.obj [ ("ok", J.bool false); ("error", e) ]
let variant name = J.obj [ ("variant", J.str name) ]
let variant_with name fields = J.obj (("variant", J.str name) :: fields)
let string_param name j = match j with | J.Str s -> s | J.Obj _ -> ( match field_string name j with | Some s -> s
      | None -> string_or_empty (Option.value (field "value" j) ~default:J.Null)) | _ -> ""
let opt_string_param = function | J.Null -> None | J.Str s -> Some s | J.Obj _ as j -> field_string "value" j
  | _ -> None
let headers_of_json j = match j with | J.Arr xs -> List.filter_map (function
          | J.Arr [ J.Str k; J.Str v ] -> Some (k, v) | J.Obj _ as o -> (
              match (field_string "name" o, field_string "value" o) with | Some k, Some v -> Some (k, v) | _ -> None)
          | _ -> None) xs | J.Obj fields -> List.filter_map
        (fun (k, v) -> match v with J.Str s -> Some (k, s) | _ -> None) fields | _ -> []
let headers_json headers = J.arr (List.map (fun (k, v) -> J.arr [ J.str k; J.str v ]) headers)
let header_get name headers = List.find_map (fun (k, v) ->
      if String.lowercase_ascii k = String.lowercase_ascii name then Some v else None) headers
let header_set name value headers = List.filter
    (fun (k, _) -> String.lowercase_ascii k <> String.lowercase_ascii name) headers @ [ (name, value) ]
let starts_with prefix s = U.starts_with ~prefix s
let contains_substring needle s = let n = String.length s and m = String.length needle in
  let rec go i = i + m <= n && (String.sub s i m = needle || go (i + 1)) in m = 0 || go 0
(* ---------- upstream constants (verbatim) ---------- *)
let responses_path = "/responses"
let models_path = "models"
let memories_path = "memories/trace_summarize"
let realtime_calls_path = "realtime/calls"
let usage_path = "usage/me"
let usage_response_limit = 64 * 1024
let max_response_message_bytes = 15 * 1024 * 1024
let sideband_max_message_bytes = 1024 * 1024
let sideband_channel_capacity = 32
let openai_realtime_api_base_url = "https://api.openai.com/v1"
let x_codex_turn_state_header = "x-codex-turn-state"
let x_codex_websocket_max_message_bytes_header = "x-codex-websocket-max-message-bytes"
let x_models_etag_header = "x-models-etag"
let x_reasoning_included_header = "x-reasoning-included"
let openai_model_header = "openai-model"
let request_id_headers = [ "x-request-id"; "x-oai-request-id"; "x-openai-request-id"; "x-ms-request-id"; "cf-ray" ]
(* ---------- ApiError JSON (error.rs Display verbatim) ---------- *)
let api_error_json variant_name message = variant_with variant_name [ ("message", J.str message) ]
let stream_error message = api_error_json "Stream" message
let invalid_request_error message = api_error_json "InvalidRequest" message
let transport_error_json kind message = variant_with "Transport" [ ("kind", J.str kind); ("message", J.str message) ]
(* Map a supplied error object/string to the ApiError it carries. *)
let supplied_error_json j = match j with | J.Str message -> stream_error message | J.Obj _ -> (
      match field_string "variant" j with | Some _ -> j | None ->
          stream_error (Option.value (field_string "message" j) ~default:"")) | _ -> stream_error ""
(* map_realtime_websocket_connect_error: policy denial first,
   HTTP handshake keeps status with the verbatim message, every
   other WsError is a Stream carrying its Display. *)
let map_realtime_websocket_connect_error error = match error with
  | J.Obj _ when Option.is_some (field "policy_denied" error) -> transport_error_json "Policy" (string_or_empty
           (Option.value (field "policy_denied" error) ~default:J.Null)) | J.Obj _ -> (
      match field_string "variant" error with | Some "Http" -> variant_with "Api" [ ( "status",
                Option.value (field "status" error) ~default:J.Null );
              ("message", J.str "realtime websocket handshake failed") ] | _ -> let display =
            match field_string "message" error with | Some m -> m | None -> ( match field_string "variant" error with
                | Some "ConnectionClosed" -> "Connection closed normally" | Some "AlreadyClosed" -> "Already closed"
                | Some v -> v | None -> "") in stream_error ("failed to connect realtime websocket: " ^ display))
  | J.Str display -> stream_error ("failed to connect realtime websocket: " ^ display)
  | _ -> stream_error "failed to connect realtime websocket: "
(* ---------- provider / session request construction ---------- *)
let provider_of params = match injected "provider" params with | Some (J.Obj _ as p) -> p | _ -> (
      match state_of params with | Some (J.Obj _ as s) -> ( match field "provider" s with | Some (J.Obj _ as p) -> p
          | _ -> s) | _ -> J.obj [])
let provider_base_url params = Option.value (field_string "base_url" (provider_of params)) ~default:""
let provider_headers params = headers_of_json (Option.value (field "headers" (provider_of params)) ~default:J.Null)
let trim_end_matches c s = let n = ref (String.length s) in while !n > 0 && s.[!n - 1] = c do decr n done;
  String.sub s 0 !n
let trim_start_matches c s = let i = ref 0 in while !i < String.length s && s.[!i] = c do incr i done;
  String.sub s !i (String.length s - !i)
(* Provider::url_for_path *)
let url_for_path provider path = let base = trim_end_matches '/'
      (Option.value (field_string "base_url" provider) ~default:"") in let path = trim_start_matches '/' path in
  let url = if path = "" then base else base ^ "/" ^ path in let query_params = headers_of_json
      (Option.value (field "query_params" provider) ~default:J.Null) in if query_params = [] then url else url ^ "?"
    ^ String.concat "&" (List.map (fun (k, v) -> k ^ "=" ^ v) query_params)
let request_plan ~meth ~url ~headers ~body = J.obj [ ("method", J.str meth); ("url", J.str url);
      ("headers", headers_json headers); ("body", body) ]
(* EndpointSession::make_request + execute_with shape: provider
   request, extra headers extend, configure mutates, then
   run_with_request_telemetry over auth-apply + dispatch. *)
let execute_plan params ~meth ~path ~extra_headers ~body ~configure = let provider = provider_of params in let url =
    match field_string "url" configure with | Some url -> url | None -> url_for_path provider path in let headers =
    List.fold_left (fun acc (k, v) -> header_set k v acc) (provider_headers params) (headers_of_json extra_headers) in
  let headers = List.fold_left (fun acc (k, v) -> header_set k v acc) headers (headers_of_json
         (Option.value (field "headers" configure) ~default:J.Null)) in let body =
    match field "body" configure with Some b -> b | None -> body in J.obj
    [ ("request", request_plan ~meth ~url ~headers ~body); ("path", J.str path); ( "response_body_limit_bytes",
        Option.value (field "response_body_limit_bytes" configure) ~default:J.Null );
      ("auth_apply", J.str "apply_auth"); ("on_dispatch", J.bool true) ]
let response_of params = match injected "response" params with | Some (J.Obj _ as r) -> Some r | _ -> None
let response_body_string response = match field "body" response with | Some (J.Str s) -> s
  | Some other -> J.to_string other | None -> ""
let response_headers response = headers_of_json (Option.value (field "headers" response) ~default:J.Null)
let duration_ms_of_json j = match j with | J.Num _ -> int64_of_json 0L j | J.Obj _ -> (
      match field "duration_ms" j with | Some d -> int64_of_json 0L d | None -> ( match field "secs" j with
          | Some s -> Int64.mul (int64_of_json 0L s) 1000L | None -> 0L)) | _ -> 0L
(* ---------- images.rs / session.rs telemetry attachment ---------- *)
let into_parts_json () = J.arr [ J.Null; J.Null ]
let into_parts_with ~state = let error = Option.value (field "error" state) ~default:J.Null in let request_id =
    Option.value (field "imagegen_request_id" state) ~default:J.Null in J.arr [ error; request_id ]
let with_request_telemetry session request = set_field "request_telemetry" request session
let with_request_telemetry_json ~request = let session = match state_of [ request ] with | Some (J.Obj _ as s) -> s
    | _ -> J.obj [] in with_request_telemetry session request
(* ImagesClient::with_telemetry wraps the session result. *)
let with_telemetry_json ~request = let client = match state_of [ request ] with | Some (J.Obj _ as c) -> c
    | _ -> J.obj [] in let session = match field "session" client with | Some (J.Obj _ as s) -> s | _ -> J.obj [] in
  set_field "session" (with_request_telemetry session request) client
(* ---------- memories.rs ---------- *)
let summarize_input_json ~input ~extra_headers = let params = [ input; extra_headers ] in
  match injected "encode_error" params with | Some (J.Str e) -> err_json
        (stream_error ("failed to encode memory summarize input: " ^ e)) | _ -> ( let plan =
        execute_plan params ~meth:"POST" ~path:memories_path ~extra_headers ~body:input ~configure:(J.obj []) in
      match response_of params with | None -> ok_value plan | Some response -> ( match field "error" response with
          | Some e when is_present e -> err_json (supplied_error_json e) | _ -> (
              let body = response_body_string response in match J.of_string body with | Ok parsed -> (
                  match field "output" parsed with | Some (J.Arr _ as output) -> ok_value output
                  | _ -> err_json (stream_error body)) | Error _ -> err_json (stream_error body))))
(* ---------- models.rs ---------- *)
let list_models_raw_json ~request_url ~extra_headers ~response_body_limit_bytes =
  let params = [ request_url; extra_headers; response_body_limit_bytes ] in let configure = J.obj
      [ ("url", J.str (string_param "request_url" request_url));
        ("response_body_limit_bytes", response_body_limit_bytes) ] in let plan =
    execute_plan params ~meth:"GET" ~path:models_path ~extra_headers ~body:J.Null ~configure in
  match response_of params with | None -> ok_value plan | Some response -> ( match field "error" response with
      | Some e when is_present e -> err_json (supplied_error_json e) | _ ->
          let etag = header_get "etag" (response_headers response) in ok_value (J.arr
               [ J.str (response_body_string response); opt_string_json etag ]))
(* ---------- realtime_call.rs ---------- *)
let parser_of_json j = let raw = match j with | J.Str s -> s | J.Obj _ -> Option.value
          (match field_string "event_parser" j with | Some _ as s -> s | None -> field_string "variant" j)
          ~default:"v1" | _ -> "v1" in match String.lowercase_ascii raw with
  | "frameless_bidi" | "framelessbidi" | "v3" -> R.Frameless_bidi
  | "realtime_v2" | "realtimev2" | "v2" -> R.Realtime_v2 | _ -> R.V1
let parser_name = function | R.V1 -> "v1" | R.Frameless_bidi -> "frameless_bidi" | R.Realtime_v2 -> "realtime_v2"
let role_of_json j = match String.lowercase_ascii (string_param "role" j) with | "assistant" -> R.Assistant_role
  | "developer" -> R.Developer_role | _ -> R.User_role
let session_config_of_json j = let items = List.map (fun item ->
        ( Option.value (field_string "text" item) ~default:"",
          role_of_json (Option.value (field "role" item) ~default:J.Null) ))
      (list_of_json (Option.value (field "initial_items" j) ~default:J.Null)) in
  { R.instructions = Option.value (field_string "instructions" j) ~default:""; initial_items = items;
    delegation_ack_filler = (match field "delegation_ack_filler" j with | Some (J.Bool b) -> Some b | _ -> None);
    model = field_string "model" j; session_id = field_string "session_id" j; event_parser = parser_of_json j;
    session_mode = (match field_string "session_mode" j with | Some "transcription" -> R.Transcription
      | _ -> R.Conversational); output_modality = (match field_string "output_modality" j with
      | Some "text" -> R.Text_modality | _ -> R.Audio_modality) }
let decode_sdp_response body invalid_utf8 = if invalid_utf8 then Error (stream_error
         "failed to decode realtime call SDP response: invalid utf-8") else Ok body
let decode_call_response params response = match field "error" response with
  | Some e when is_present e -> err_json (supplied_error_json e) | _ -> ( let invalid = bool_of_json false
          (Option.value (field "invalid_utf8" response) ~default:(J.bool false)) in
      match decode_sdp_response (response_body_string response) invalid with | Error e -> err_json e | Ok sdp -> (
          match R.call_id_from_location (response_headers response) with
          | Error message -> err_json (stream_error message) | Ok call_id -> let _ = params in ok_value
                (J.obj [ ("sdp", J.str sdp); ("call_id", J.str call_id) ])))
let create_with_headers_json ~sdp ~extra_headers = let params = [ sdp; extra_headers ] in let configure = J.obj
      [ ("headers", headers_json [ ("content-type", "application/sdp") ]); ("body", J.str (string_param "sdp" sdp)) ]
  in let plan = execute_plan params ~meth:"POST" ~path:realtime_calls_path ~extra_headers ~body:J.Null ~configure in
  match response_of params with | None -> ok_value plan | Some response -> decode_call_response params response
let create_with_session_and_headers_json ~sdp ~session_config ~extra_headers =
  let params = [ sdp; session_config; extra_headers ] in let config = session_config_of_json session_config in
  match R.validate_avas_session_config config with | Error message -> err_json (invalid_request_error message)
  | Ok () -> ( let base_url = provider_base_url params in let backend_shape = R.uses_backend_request_shape base_url in
      let path = R.call_path_for_session ~base_url config.event_parser in
      let session = R.session_update_session_json config in let session = match session with
        | J.Obj fields -> J.obj (List.remove_assoc "id" fields) | other -> other in let url = R.configure_call_url
          (url_for_path (provider_of params) path) config.event_parser backend_shape in
      let sdp_value = string_param "sdp" sdp in if backend_shape then match injected "encode_error" params with
        | Some (J.Str e) -> err_json (stream_error ("failed to encode realtime call: " ^ e)) | _ -> let body =
              J.obj [ ("sdp", J.str sdp_value); ("session", session) ] in let configure =
              J.obj [ ("url", J.str url); ("body", body) ] in let plan =
              execute_plan params ~meth:"POST" ~path ~extra_headers ~body ~configure in (match response_of params with
            | None -> ok_value plan | Some response -> decode_call_response params response) else
        let session_string = J.to_string session in let body = Printf.sprintf
            "--%s\r\nContent-Disposition: form-data; name=\"sdp\"\r\n\
             Content-Type: application/sdp\r\n\r\n%s\r\n--%s\r\n\
             Content-Disposition: form-data; name=\"session\"\r\n\
             Content-Type: application/json\r\n\r\n%s\r\n--%s--\r\n"
            R.multipart_boundary sdp_value R.multipart_boundary session_string R.multipart_boundary in let configure =
          J.obj [ ("url", J.str url); ( "headers", headers_json [ ("content-type", R.multipart_content_type) ] );
              ("body", J.str body) ] in let plan = execute_plan params ~meth:"POST" ~path ~extra_headers ~body:J.Null
            ~configure in match response_of params with | None -> ok_value plan
        | Some response -> decode_call_response params response)
let create_with_session_json ~sdp ~session_config = create_with_session_and_headers_json ~sdp ~session_config
    ~extra_headers:(J.arr [])
(* ---------- realtime_websocket writer ---------- *)
let writer_of params = match state_of params with | Some (J.Obj _ as s) -> ( match field "writer" s with
      | Some (J.Obj _ as w) -> w | _ -> s) | _ -> J.obj []
let writer_parser params = let writer = writer_of params in match field "event_parser" writer with
  | Some p -> parser_of_json p | None -> ( match injected "event_parser" params with | Some p -> parser_of_json p
      | None -> R.V1)
let writer_channel params = let writer = writer_of params in let raw =
    match field_string "context_append_channel" writer with | Some _ as s -> s | None -> (
        match injected "context_append_channel" params with | Some (J.Str s) -> Some s | _ -> None) in match raw with
  | Some "speakable" -> Some R.Speakable | Some "commentary" -> Some R.Commentary | _ -> None
(* send_payload closed ladder, shared by every writer send. *)
let send_frames params frames = let writer = writer_of params in let is_closed = bool_of_json false
      (Option.value (field "is_closed" writer) ~default:(J.bool false)) || injected_bool "is_closed" params in
  if is_closed then
    let closed_error = match field "terminal_policy_error" writer with | Some denied when is_present denied ->
          J.obj [ ("policy_denied", denied) ] | _ -> ( match injected "closed_error" params with | Some e -> e
          | None -> J.obj [ ("variant", J.str "ConnectionClosed") ]) in
    err_json (map_realtime_websocket_connect_error closed_error) else match injected "send_error" params with
    | Some e when is_present e -> err_json (map_realtime_websocket_connect_error e) | _ -> J.obj
          [ ("ok", J.bool true); ("frames", J.arr (List.map J.str frames)); ( "messages", J.arr (List.map
                   (fun frame -> match J.of_string frame with | Ok parsed -> parsed | Error _ -> J.str frame)
                   frames) ) ]
(* send_json: frameless context appends chunk at 500 bytes, one
   frame per chunk; everything else is a single frame. *)
let send_message params payload = let frames = match J.of_string payload with | Ok parsed -> (
        match J.get_string "type" parsed with | Some ("delegation.context.append" | "session.context.append") ->
            let content = list_of_json (Option.value (field "content" parsed) ~default:J.Null) in (match content with
            | first :: _ -> let text = Option.value (field_string "text" first) ~default:"" in
                let parser = writer_parser params in let channel = writer_channel params in List.map (fun chunk ->
                    if J.get_string "type" parsed = Some "delegation.context.append" then
                      R.conversation_handoff_append_message parser ~handoff_id: (Option.value
                             (field_string "delegation_item_id" parsed) ~default:"") ~output_text:chunk ~channel else
                      R.conversation_item_create_message parser ~text:chunk ~role:R.User_role ~channel)
                  (R.context_append_chunks text) | [] -> [ payload ]) | _ -> [ payload ]) | Error _ -> [ payload ] in
  send_frames params frames
let send_session_history_json ~items = let params = [ items ] in let mapped = List.map (fun item -> J.obj
          [ ("role", Option.value (field "role" item) ~default:J.Null);
            ("text", Option.value (field "text" item) ~default:J.Null) ]) (list_of_json items) in let frame =
    J.to_string (J.obj [ ("type", J.str "session.history"); ("items", J.arr mapped) ]) in send_frames params [ frame ]
let send_audio_frame_json ~frame = let params = [ frame ] in let data = match frame with | J.Str s -> s
    | J.Obj _ -> Option.value (field_string "data" frame) ~default:"" | _ -> "" in let payload =
    match writer_parser params with | R.V1 | R.Realtime_v2 -> R.input_audio_buffer_append_message data
    | R.Frameless_bidi -> R.input_audio_append_message data in send_message params payload
let send_conversation_item_create_json ~text ~role = let params = [ text; role ] in send_message params
    (R.conversation_item_create_message (writer_parser params)
       ~text:(string_param "text" text) ~role:(role_of_json role) ~channel:(writer_channel params))
let send_conversation_function_call_output_json ~call_id ~output_text = let params = [ call_id; output_text ] in
  send_message params (R.conversation_function_call_output_message (writer_parser params)
       ~call_id:(string_param "call_id" call_id) ~output_text:(string_param "output_text" output_text)
       ~channel:(writer_channel params))
let send_conversation_handoff_append_json ~handoff_id ~output_text = let params = [ handoff_id; output_text ] in
  match writer_parser params with | R.Realtime_v2 -> err_json (variant_with "Unreachable" [ ( "message",
               J.str "realtime v2 does not send conversation handoff output" ) ]) | parser -> send_message params
        (R.conversation_handoff_append_message parser ~handoff_id:(string_param "handoff_id" handoff_id)
           ~output_text:(string_param "output_text" output_text) ~channel:(writer_channel params))
let send_standalone_handoff_json ~handoff_id ~output_text = let params = [ handoff_id; output_text ] in
  match writer_parser params with | R.Realtime_v2 -> err_json (variant_with "Unreachable" [ ( "message",
               J.str "realtime v2 does not send standalone handoff output" ) ]) | parser -> send_message params
        (R.standalone_handoff_message parser ~handoff_id:(string_param "handoff_id" handoff_id)
           ~output_text:(string_param "output_text" output_text) ~channel:(writer_channel params))
let send_response_create_json () = send_message [] R.response_create_message
let send_response_create_with ~state = send_message [ state ] R.response_create_message
let send_session_update_json ~instructions ~initial_items ~session_mode ~output_modality ~delegation_ack_filler =
  let params = [ instructions; initial_items; session_mode; output_modality; delegation_ack_filler ] in
  let parser = writer_parser params in let config = { R.instructions = string_param "instructions" instructions;
      initial_items = List.map (fun item -> ( Option.value (field_string "text" item) ~default:"",
              role_of_json (Option.value (field "role" item) ~default:J.Null) )) (list_of_json initial_items);
      delegation_ack_filler = (match delegation_ack_filler with | J.Bool b -> Some b | _ -> None); model = None;
      session_id = None; event_parser = parser; session_mode = (match string_param "session_mode" session_mode with
        | "transcription" -> R.Transcription | _ -> R.Conversational); output_modality =
        (match string_param "output_modality" output_modality with | "text" -> R.Text_modality
        | _ -> R.Audio_modality) } in
  (* Upstream normalizes the mode before session_update_message,
     which normalizes again; frameless keeps its own session
     shape with model None. *)
  let payload = match parser with | R.Frameless_bidi -> J.to_string (J.obj [ ("type", J.str "session.update");
               ( "session", R.frameless_session_json ~model:None ~instructions:config.R.instructions
                   ~initial_items:config.R.initial_items ~delegation_ack_filler:config.R.delegation_ack_filler ) ])
    | R.V1 | R.Realtime_v2 -> R.session_update_message config in send_message params payload
let close_transport_with ~state = let writer = writer_of [ state ] in let already_closed = bool_of_json false
      (Option.value (field "is_closed" writer) ~default:(J.bool false)) in if already_closed then
    J.obj [ ("ok", J.bool true); ("already_closed", J.bool true) ] else match injected "close_error" [ state ] with
    | Some (J.Str e) -> err_json (stream_error ("failed to close websocket transport: " ^ e))
    | Some e when is_present e -> err_json (stream_error ("failed to close websocket transport: "
             ^ Option.value (field_string "message" e) ~default:"")) | _ -> J.obj [ ("ok", J.bool true);
            ("already_closed", J.bool false); ( "close_frame",
              J.obj [ ("code", J.str "Normal"); ("reason", J.str "") ] ) ]
let close_transport_json () = close_transport_with ~state:(J.obj [])
let send_payload_json ~payload = send_frames [ payload ] [ string_param "payload" payload ]
(* ---------- transcript state ---------- *)
type transcript_entry = { role : string; text : string } type active_transcript = { entries : transcript_entry list;
  flushed_user_inputs : string list; new_input_entry : bool; new_output_entry : bool; }
let empty_transcript = { entries = []; flushed_user_inputs = []; new_input_entry = false; new_output_entry = false }
let transcript_of_json j = let active = match field "active" j with | Some (J.Obj _ as a) -> a | _ -> j in { entries =
      List.map (fun e -> { role = Option.value (field_string "role" e) ~default:"";
            text = Option.value (field_string "text" e) ~default:"" })
        (list_of_json (Option.value (field "entries" active) ~default:J.Null)); flushed_user_inputs =
      List.filter_map string_of_json (list_of_json
           (Option.value (field "flushed_user_inputs" active) ~default:J.Null)); new_input_entry = bool_of_json false
        (Option.value (field "new_input_entry" active) ~default:(J.bool false)); new_output_entry = bool_of_json false
        (Option.value (field "new_output_entry" active) ~default:(J.bool false)) }
let transcript_json t = J.obj [ ( "entries", J.arr (List.map (fun e ->
               J.obj [ ("role", J.str e.role); ("text", J.str e.text) ]) t.entries) ); ( "flushed_user_inputs",
        J.arr (List.map J.str t.flushed_user_inputs) ); ("new_input_entry", J.bool t.new_input_entry);
      ("new_output_entry", J.bool t.new_output_entry) ]
let entries_json entries = J.arr (List.map (fun e -> J.obj [ ("role", J.str e.role); ("text", J.str e.text) ])
       entries)
let transcript_state_of params = match injected "transcript_state" params with
  | Some (J.Obj _ as t) -> transcript_of_json t | _ -> ( match state_of params with | Some (J.Obj _ as s) -> (
          match field "transcript_state" s with | Some (J.Obj _ as t) -> transcript_of_json t
          | _ -> transcript_of_json s) | _ -> empty_transcript)
(* append_transcript_delta / apply_transcript_done: frameless
   finds the last entry of the role, legacy only the tail. *)
let find_entry_index parser entries role = match parser with | R.Frameless_bidi -> let rec go i = function
        | [] -> None | e :: rest -> ( match go (i + 1) rest with | Some _ as found -> found
            | None -> if e.role = role then Some i else None) in go 0 entries | R.V1 | R.Realtime_v2 -> (
      match List.rev entries with | last :: _ when last.role = role -> Some (List.length entries - 1) | _ -> None)
let replace_entry entries index entry = List.mapi (fun i e -> if i = index then entry else e) entries
let append_transcript_delta parser entries role delta force_new = if delta = "" then entries else
    match find_entry_index parser entries role with | Some index when not force_new ->
        let entry = List.nth entries index in replace_entry entries index { entry with text = entry.text ^ delta }
    | _ -> entries @ [ { role; text = delta } ]
let apply_transcript_done parser entries role text force_new = if text = "" then entries else
    match find_entry_index parser entries role with | Some index when not force_new ->
        let entry = List.nth entries index in if parser <> R.Frameless_bidi || starts_with entry.text text then
          replace_entry entries index { entry with text } else entries | _ -> entries @ [ { role; text } ]
let contains_transcript_entry entries role text = List.exists (fun e -> e.role = role && U.trim e.text = U.trim text)
    entries
let append_handoff_input active input = let input = U.trim input in if input = ""
    || contains_transcript_entry active.entries "user" input || (active.flushed_user_inputs <> []
       && List.mem input active.flushed_user_inputs) then active
  else { active with entries = active.entries @ [ { role = "user"; text = input } ] }
let take_entries active = (active.entries, { active with entries = []; flushed_user_inputs = [] })
let update_active_transcript parser active event = match event with
  | R.Input_audio_speech_started _ -> { active with new_input_entry = true } | R.Input_transcript_delta delta ->
      let entries = append_transcript_delta parser active.entries "user" delta active.new_input_entry in { active with
        entries; new_input_entry = (if delta <> "" || parser <> R.Frameless_bidi then false
           else active.new_input_entry) } | R.Output_transcript_delta delta -> let entries =
        append_transcript_delta parser active.entries "assistant" delta active.new_output_entry in { active with
        entries; new_output_entry = (if delta <> "" || parser <> R.Frameless_bidi then false
           else active.new_output_entry) } | R.Input_transcript_done text -> { active with entries =
          apply_transcript_done parser active.entries "user" text active.new_input_entry;
        new_input_entry = parser = R.Frameless_bidi } | R.Output_transcript_done text -> { active with entries =
          apply_transcript_done parser active.entries "assistant" text active.new_output_entry;
        new_output_entry = parser = R.Frameless_bidi } | R.Handoff_requested handoff ->
      let active = append_handoff_input active handoff.R.input_transcript in
      let _taken, active = take_entries active in { active with new_input_entry = true; new_output_entry = true }
  | R.Response_created _ -> { active with new_output_entry = true } | _ -> active
let realtime_event_json = function | R.Session_updated { realtime_session_id; instructions } ->
      variant_with "SessionUpdated" [ ("realtime_session_id", J.str realtime_session_id);
          ("instructions", opt_string_json instructions) ] | R.Input_audio_speech_started item_id ->
      variant_with "InputAudioSpeechStarted" [ ("item_id", opt_string_json item_id) ]
  | R.Input_transcript_delta delta -> variant_with "InputTranscriptDelta" [ ("delta", J.str delta) ]
  | R.Input_transcript_done text -> variant_with "InputTranscriptDone" [ ("text", J.str text) ]
  | R.Output_transcript_delta delta -> variant_with "OutputTranscriptDelta" [ ("delta", J.str delta) ]
  | R.Output_transcript_done text -> variant_with "OutputTranscriptDone" [ ("text", J.str text) ]
  | R.Audio_out frame -> variant_with "AudioOut" [ ("data", J.str frame.R.data);
          ("sample_rate", J.int frame.R.sample_rate); ("num_channels", J.int frame.R.num_channels) ]
  | R.Response_created id -> variant_with "ResponseCreated" [ ("response_id", opt_string_json id) ]
  | R.Response_cancelled id -> variant_with "ResponseCancelled" [ ("response_id", opt_string_json id) ]
  | R.Response_done id -> variant_with "ResponseDone" [ ("response_id", opt_string_json id) ]
  | R.Conversation_item_added item -> variant_with "ConversationItemAdded" [ ("item", item) ]
  | R.Conversation_item_done item_id -> variant_with "ConversationItemDone" [ ("item_id", J.str item_id) ]
  | R.Handoff_requested handoff -> variant_with "HandoffRequested" [ ("handoff_id", J.str handoff.R.handoff_id);
          ("item_id", J.str handoff.R.handoff_item_id); ("input_transcript", J.str handoff.R.input_transcript) ]
  | R.Noop_requested { call_id; item_id } -> variant_with "NoopRequested"
        [ ("call_id", J.str call_id); ("item_id", J.str item_id) ] | R.Error_event message ->
      variant_with "Error" [ ("message", J.str message) ]
(* next_event: closed short-circuits, pending events drain
   first, then the message loop (text parse + transcript update,
   close ladder, binary error event, ping/pong/frame skip, read error, stream end).  Messages are injected as
   [{kind:"text",text:...}|{kind:"close",code:...}|...]. *)
let next_event_with ~state = let parser = writer_parser [ state ] in let is_closed = bool_of_json false
      (Option.value (field "is_closed" state) ~default:(J.bool false)) in
  let transcript = transcript_state_of [ state ] in let finish result transcript closed = match result with
    | Ok event -> J.obj [ ("ok", J.bool true); ("value", event); ("is_closed", J.bool closed);
            ("transcript_state", transcript_json transcript) ] | Error e -> J.obj [ ("ok", J.bool false);
            ("error", e); ("is_closed", J.bool closed); ("transcript_state", transcript_json transcript) ] in
  if is_closed then finish (Ok J.Null) transcript true else
    let pending = list_of_json (Option.value (field "pending_events" state) ~default:J.Null) in match pending with
    | first :: _ -> finish (Ok first) transcript false | [] -> let messages =
          list_of_json (Option.value (field "messages" state) ~default:J.Null) in let rec loop transcript = function
          | [] ->
              (* Stream ended. *)
              if parser = R.Frameless_bidi then finish (Error (stream_error
                        "realtime websocket event stream ended unexpectedly")) transcript true
              else finish (Ok J.Null) transcript true | message :: rest -> ( let kind =
                Option.value (field_string "kind" message) ~default:"text" in match kind with | "read_error" ->
                  let error = Option.value (field "error" message) ~default:J.Null in finish
                    (Error (map_realtime_websocket_connect_error error)) transcript true
              | "stream_end" -> loop transcript [] | "text" -> ( let text =
                    Option.value (field_string "text" message) ~default:"" in
                  match R.parse_realtime_event parser text with | Some event -> let transcript =
                        update_active_transcript parser transcript event in
                      finish (Ok (realtime_event_json event)) transcript false | None -> loop transcript rest)
              | "close" -> if parser <> R.Frameless_bidi then finish (Ok J.Null) transcript true else
                    (match field "code" message with | Some (J.Str "Normal") | Some (J.Num "1000") ->
                        finish (Ok J.Null) transcript true | Some code -> let code_text = match code with
                          | J.Str s -> s | J.Num n -> n | _ -> "" in finish (Error (stream_error (Printf.sprintf
                                   "realtime websocket closed unexpectedly: \
                                    code=%s"
                                   code_text))) transcript true | None -> finish (Error (stream_error
                                "realtime websocket closed unexpectedly \
                                 without a status code"))
                          transcript true) | "binary" -> finish (Ok (variant_with "Error" [ ( "message",
                              J.str "unexpected binary realtime websocket event" ) ])) transcript false
              | _ -> loop transcript rest) in loop transcript messages
let next_event_json () = next_event_with ~state:(J.obj [ ("is_closed", J.bool true) ])
let with_context_append_channel writer channel = set_field "context_append_channel" channel writer
let with_context_append_channel_json ~channel = with_context_append_channel (writer_of [ channel ]) channel
let take_transcript_tail_with ~state = let active = transcript_state_of [ state ] in
  let entries, next = take_entries active in J.obj [ ("entries", entries_json entries);
      ("transcript_state", transcript_json next) ]
let take_transcript_tail_json () = J.arr []
let transcript_entries_bytes entries = List.fold_left
    (fun acc e -> acc + String.length e.role + String.length e.text + 3) 0 entries
let take_completed_transcript_json ~event ~threshold = let params = [ event; threshold ] in
  let parser = writer_parser params in let event_variant = match event with
    | J.Obj _ -> Option.value (field_string "variant" event) ~default:"" | J.Str s -> s | _ -> "" in let is_done =
    event_variant = "InputTranscriptDone" || event_variant = "OutputTranscriptDone" in
  if parser <> R.Frameless_bidi || not is_done then J.obj [ ("entries", J.arr []);
        ("transcript_state", transcript_json (transcript_state_of params)) ] else
    let active = transcript_state_of params in let open_role =
      if event_variant = "InputTranscriptDone" && not active.new_output_entry then Some "assistant" else if
        event_variant = "OutputTranscriptDone" && not active.new_input_entry then Some "user" else None in
    let end_index = match open_role with | None -> List.length active.entries | Some role ->
          let rec rposition i = function | [] -> None | e :: rest -> ( match rposition (i + 1) rest with
                | Some _ as found -> found | None -> if e.role = role then Some i else None) in
          Option.value (rposition 0 active.entries) ~default:(List.length active.entries) in
    let threshold_value = int_of_json 0 threshold in if end_index = 0
      || transcript_entries_bytes active.entries <= threshold_value then J.obj
        [ ("entries", J.arr []); ("transcript_state", transcript_json active) ] else
      let completed = List.filteri (fun i _ -> i < end_index) active.entries in let remaining =
        List.filteri (fun i _ -> i >= end_index) active.entries in let flushed = active.flushed_user_inputs
        @ List.filter_map (fun e -> if e.role = "user" then Some (U.trim e.text) else None) completed in J.obj
        [ ("entries", entries_json completed); ( "transcript_state", transcript_json
              { active with entries = remaining; flushed_user_inputs = flushed } ) ]
(* ---------- realtime client builders + sideband connect ---------- *)
let client_of params = match state_of params with | Some (J.Obj _ as c) -> c | _ -> J.obj []
let with_http_client_factory_json ~factory = set_field "http_client_factory" factory (client_of [ factory ])
let with_webrtc_sideband_base_url_json ~base_url =
  set_field "webrtc_sideband_base_url" base_url (client_of [ base_url ])
let split_url url =
  (* (scheme, authority, path, query) *)
  let scheme_end = let rec go i = if i + 2 < String.length url && String.sub url i 3 = "://" then Some i
      else if i < String.length url then go (i + 1) else None in go 0 in match scheme_end with | None -> None
  | Some i -> let scheme = String.sub url 0 i in let rest = String.sub url (i + 3) (String.length url - i - 3) in
      let authority_end = List.fold_left (fun acc c -> match String.index_opt rest c with | Some idx -> min acc idx
            | None -> acc) (String.length rest) [ '/'; '?'; '#' ] in
      let authority = String.sub rest 0 authority_end in let tail =
        String.sub rest authority_end (String.length rest - authority_end) in let path, query =
        match String.index_opt tail '?' with | Some q -> ( String.sub tail 0 q,
              Some (String.sub tail (q + 1) (String.length tail - q - 1)) ) | None -> (tail, None) in
      Some (scheme, authority, path, query)
let join_url scheme authority path query = scheme ^ "://" ^ authority ^ path
  ^ (match query with Some q when q <> "" -> "?" ^ q | _ -> "")
let normalize_realtime_path parser path = if parser = R.Frameless_bidi then
    if path = "" || path = "/" || path = "/v1" || path = "/v1/" then "/v1/live" else
      let trimmed = trim_end_matches '/' path in if U.ends_with ~suffix:"/realtime" trimmed then
        String.sub trimmed 0 (String.length trimmed - 9) ^ "/live"
      else if U.ends_with ~suffix:"/live/" path then trim_end_matches '/' path else path
  else if path = "" || path = "/" then "/v1/realtime" else if U.ends_with ~suffix:"/realtime" path then path
  else if U.ends_with ~suffix:"/realtime/" path then trim_end_matches '/' path
  else if U.ends_with ~suffix:"/v1" path then path ^ "/realtime"
  else if U.ends_with ~suffix:"/v1/" path then path ^ "realtime" else path
let websocket_url_from_api_url api_url parser = match split_url api_url with | None -> Error (stream_error
           (Printf.sprintf "failed to parse realtime api_url: %s" api_url))
  | Some (scheme, authority, path, query) -> ( let path = normalize_realtime_path parser path in match scheme with
      | "ws" | "wss" -> Ok (scheme, authority, path, query) | "http" -> Ok ("ws", authority, path, query)
      | "https" -> Ok ("wss", authority, path, query) | other -> Error (stream_error
               (Printf.sprintf "unsupported realtime api_url scheme: %s" other)))
let append_query query key value = let pair = key ^ "=" ^ value in match query with
  | Some q when q <> "" -> Some (q ^ "&" ^ pair) | _ -> Some pair
let webrtc_sideband_url base_url parser call_id = match websocket_url_from_api_url base_url parser with
  | Error _ as e -> e | Ok (scheme, authority, path, query) -> ( let query = match R.websocket_intent parser with
        | Some intent -> append_query query "intent" intent | None -> query in match parser with | R.Frameless_bidi ->
          if call_id = "." || call_id = ".." then Error (invalid_request_error
                 (Printf.sprintf "invalid realtime call id: %s" call_id)) else
            let path = trim_end_matches '/' path ^ "/" ^ call_id in Ok (join_url scheme authority path query)
      | R.V1 | R.Realtime_v2 -> Ok (join_url scheme authority path (append_query query "call_id" call_id)))
(* merge_request_headers: provider, then extra overwrites, then
   defaults only into vacant names. *)
let merge_request_headers provider_headers extra_headers default_headers = let merged = List.fold_left
      (fun acc (k, v) -> header_set k v acc) provider_headers extra_headers in List.fold_left (fun acc (k, v) ->
      if Option.is_some (header_get k acc) then acc else acc @ [ (k, v) ]) merged default_headers
let backoff_ms base_ms attempt = if attempt = 0 then base_ms else
    let exp = 1 lsl min 30 (attempt - 1) in base_ms * exp
let connect_webrtc_sideband_json ~config ~call_id ~extra_headers ~default_headers ~transcript_state = let params =
    [ config; call_id; extra_headers; default_headers; transcript_state ] in let client = client_of params in
  let parser = parser_of_json config in let base_url = match field_string "webrtc_sideband_base_url" client with
    | Some url -> url | None -> ( match injected "webrtc_sideband_base_url" params with | Some (J.Str url) -> url
        | _ -> openai_realtime_api_base_url) in
  match webrtc_sideband_url base_url parser (string_param "call_id" call_id) with | Error e -> err_json e
  | Ok ws_url -> let session_id = field_string "session_id" config in let extra = headers_of_json extra_headers in
      let extra = match session_id with | Some id -> header_set "x-session-id" id extra | None -> extra in
      let headers = merge_request_headers (provider_headers params) extra (headers_of_json default_headers) in
      let initialize_session = parser <> R.Frameless_bidi in let plan = J.obj [ ("url", J.str ws_url);
            ("headers", headers_json headers); ("event_parser", J.str (parser_name parser));
            ("session_initialization", J.str "LegacyWebrtcSideband");
            ("initialize_session", J.bool initialize_session); ("transcript_state", transcript_state) ] in
      (* Retry loop over injected attempt outcomes. *)
      let retry = provider_of params in let max_attempts = int_of_json 0
          (Option.value (field "max_attempts" retry) ~default:J.Null) in let base_delay_ms = int_of_json 0
          (Option.value (field "base_delay_ms" retry) ~default:J.Null) in let attempts = list_of_json
          (Option.value (injected "attempts" params) ~default:J.Null) in if attempts = [] then ok_value plan else
        let rec loop attempt delays = function | [] -> if attempt > max_attempts then err_json
                  (stream_error "realtime sideband websocket retry loop exhausted") else err_json
                  (stream_error "realtime sideband websocket retry loop exhausted") | outcome :: rest -> ( match
                (match field "error" outcome with | Some e when is_present e -> Some e | _ -> None) with
              | None -> ok_value (set_field "attempts_used" (J.int (attempt + 1)) plan |> set_field "delays_ms" (J.arr (List.map J.int (List.rev delays))))
              | Some e -> let is_policy = match e with | J.Obj _ -> field_string "kind" e = Some "Policy"
                        || Option.is_some (field "policy_denied" e) | _ -> false in let status = match e with
                    | J.Obj _ -> ( match field "status" e with | Some s -> Some (int_of_json 0 s) | None -> None)
                    | _ -> None in let session_ended = match status with Some (404 | 410) -> true | _ -> false in
                  if is_policy || session_ended then err_json (supplied_error_json e)
                  else if attempt < max_attempts then loop (attempt + 1)
                      (backoff_ms base_delay_ms (attempt + 1) :: delays) rest else err_json (supplied_error_json e))
        in loop 0 [] attempts
(* ---------- sideband transport (methods/sideband.rs) ---------- *)
let from_sideband_json ~transport ~event_parser = let parser = parser_of_json event_parser in let incoming =
    list_of_json (Option.value (field "incoming" transport) ~default:J.Null) in let commands =
    list_of_json (Option.value (field "commands" transport) ~default:J.Null) in let read_trace =
    let rec go draining acc = function | [] -> List.rev acc | event :: rest -> ( let kind =
            Option.value (field_string "kind" event) ~default:"text" in match kind with
          | "input_stop" | "outgoing_closed" -> go true (J.obj [ ("action", J.str "close_incoming");
                     ("reason", J.str kind) ] :: acc) rest | "text" -> let text =
                Option.value (field_string "text" event) ~default:"" in
              if String.length text > sideband_max_message_bytes then List.rev
                  (J.obj [ ("action", J.str "break_oversize") ] :: acc) else go draining (J.obj
                     [ ("action", J.str "forward"); ("text", J.str text); ("draining", J.bool draining) ] :: acc) rest
          | _ -> go draining acc rest) in go false [] incoming in let write_trace = let rec go acc = function
      | [] -> List.rev acc | command :: rest -> ( let kind =
            Option.value (field_string "kind" command) ~default:"send_text" in match kind with | "close" -> List.rev
                (J.obj [ ("action", J.str "close_ok"); ("break", J.bool true) ] :: acc) | "send_text" -> let text =
                Option.value (field_string "text" command) ~default:"" in
              if String.length text > sideband_max_message_bytes then List.rev (J.obj
                     [ ("action", J.str "send_error"); ("error", J.str "sideband message too large");
                       ("break", J.bool true) ] :: acc) else if bool_of_json false
                  (Option.value (field "send_fails" command) ~default:(J.bool false)) then List.rev (J.obj
                     [ ("action", J.str "send_error"); ("error", J.str "ConnectionClosed"); ("break", J.bool true) ]
                   :: acc) else go (J.obj [ ("action", J.str "send_ok"); ("text", J.str text) ] :: acc) rest | _ ->
              List.rev (J.obj [ ("action", J.str "send_error"); ("error", J.str "sideband requires JSON text");
                     ("break", J.bool true) ] :: acc)) in go [] commands in J.obj
    [ ("event_parser", J.str (parser_name parser)); ("command_channel_capacity", J.int sideband_channel_capacity);
      ("message_channel_capacity", J.int sideband_channel_capacity);
      ("max_message_bytes", J.int sideband_max_message_bytes); ("read_trace", J.arr read_trace);
      ("write_trace", J.arr write_trace); ("sideband_input_stop", J.bool true);
      ("transcript_state", transcript_json empty_transcript) ]
let close_sideband_input_with ~state = let present = match field "sideband_input_stop" state with
    | Some v -> is_present v | None -> true in J.obj [ ("send_replace", if present then J.bool true else J.Null) ]
let close_sideband_input_json () = close_sideband_input_with ~state:(J.obj [])
(* ---------- responses.rs stream_request_with_observer ---------- *)
let insert_header headers name value =
  (* HeaderName/HeaderValue parse failure silently skips. *)
  let valid_name = name <> "" && String.for_all (fun c -> (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9') || c = '-') name in let valid_value =
    String.for_all (fun c -> c >= ' ' && c <> '\127') value in
  if valid_name && valid_value then header_set name value headers else headers
let build_session_headers session_id thread_id = let headers = [] in let headers = match session_id with
    | Some id -> insert_header headers "session-id" id | None -> headers in match thread_id with
  | Some id -> insert_header headers "thread-id" id | None -> headers
let subagent_header session_source = match session_source with | J.Obj _ -> (
      match field "sub_agent" session_source with | Some (J.Str "review") -> Some "review"
      | Some (J.Str "compact") -> Some "compact" | Some (J.Str "memory_consolidation") -> Some "memory_consolidation"
      | Some (J.Obj _ as sub) -> ( match field_string "variant" sub with | Some "Review" -> Some "review"
          | Some "Compact" -> Some "compact" | Some "MemoryConsolidation" -> Some "memory_consolidation"
          | Some "ThreadSpawn" -> Some "collab_spawn" | Some "Other" -> field_string "label" sub | _ -> None)
      | Some (J.Str label) -> Some label | _ -> None) | _ -> None
(* with_tool_results raw splice: locate input[item] executed
   tool-call rows by brace matching, insert tool_result fields
   before each row's closing brace within the byte budget. *)
let find_matching s start open_c close_c = let n = String.length s in let rec go i depth in_string escaped =
    if i >= n then None else if in_string then if escaped then go (i + 1) depth true false
      else if s.[i] = '\\' then go (i + 1) depth true true
      else if s.[i] = '"' then go (i + 1) depth false false
      else go (i + 1) depth true false
    else if s.[i] = '"' then go (i + 1) depth true false
    else if s.[i] = open_c then go (i + 1) (depth + 1) false false else if s.[i] = close_c then
      if depth = 1 then Some i else go (i + 1) (depth - 1) false false else go (i + 1) depth false false in
  go start 0 false false
let array_elements s open_index =
  (* spans of top-level elements inside s[open_index]='[' *)
  match find_matching s open_index '[' ']' with | None -> [] | Some close ->
      let rec go i depth in_string escaped start acc = if i >= close then
          let acc = if start < close && U.trim (String.sub s start (close - start)) <> "" then (start, close) :: acc
            else acc in List.rev acc else if in_string then if escaped then go (i + 1) depth true false start acc
          else if s.[i] = '\\' then go (i + 1) depth true true start acc
          else if s.[i] = '"' then go (i + 1) depth false false start acc
          else go (i + 1) depth true false start acc
        else if s.[i] = '"' then go (i + 1) depth true false start acc
        else if s.[i] = '{' || s.[i] = '[' then go (i + 1) (depth + 1) false false start acc
        else if s.[i] = '}' || s.[i] = ']' then go (i + 1) (depth - 1) false false start acc
        else if s.[i] = ',' && depth = 0 then go (i + 1) depth false false (i + 1) ((start, i) :: acc)
        else go (i + 1) depth false false start acc in go (open_index + 1) 0 false false (open_index + 1) []
let with_tool_results json results = let remaining = max_response_message_bytes - String.length json in
  if results = [] || remaining <= 0 then None else match String.index_opt json '[' with | None -> None
    | Some input_open -> let items = array_elements json input_open in let rec go cursor remaining enriched = function
          | [] -> if enriched = "" then None else Some (enriched
                  ^ String.sub json cursor (String.length json - cursor))
          | (item_index, call_index, body_json, call_id_json) :: rest -> ( match List.nth_opt items item_index with
              | None -> None | Some (item_start, item_end) -> let item_text =
                    String.sub json item_start (item_end - item_start) in (match
                     let needle = "\"executed_tool_calls\"" in let rec find i =
                       if i + String.length needle > String.length item_text then None else if
                         String.sub item_text i (String.length needle) = needle then Some i else find (i + 1) in
                     find 0 with | None -> None | Some needle_at -> ( match
                        String.index_from_opt item_text needle_at '[' with | None -> None | Some calls_open -> (
                          let calls = array_elements item_text calls_open in match List.nth_opt calls call_index with
                          | None -> None | Some (row_start, row_end) -> let row = U.trim
                                  (String.sub item_text row_start (row_end - row_start)) in if
                                String.length row < 2 || row.[0] <> '{' || row.[String.length row - 1] <> '}'
                                || U.trim (String.sub row 1 (String.length row - 2)) = "" then None else
                                let close = item_start + row_start + (String.length (String.sub item_text row_start
                                          (row_end - row_start)) - String.length (U.trim_end_matches ' '
                                            (String.sub item_text row_start (row_end - row_start))))
                                  + String.length row - 1 in if close <= cursor then None else
                                  let field = ",\"tool_result\":" in
                                  let call_id_field = ",\"tool_result_call_id\":" in let cost = String.length field
                                    + String.length body_json + (match call_id_json with | Some id ->
                                          String.length call_id_field + String.length id | None -> 0) in
                                  if cost > remaining then go cursor remaining enriched rest else
                                    let enriched = enriched ^ String.sub json cursor (close - cursor)
                                      ^ field ^ body_json ^ (match call_id_json with | Some id -> call_id_field ^ id
                                        | None -> "") in go close (remaining - cost) enriched rest)))) in
        go 0 remaining "" results
let stream_request_with_observer_json ~request ~options ~on_encoded = let params = [ request; options; on_encoded ] in
  match injected "encode_error" params with | Some (J.Str e) ->
      err_json (stream_error ("failed to encode responses request: " ^ e)) | _ -> let body_json = match request with
        | J.Str s -> s | other -> J.to_string other in let session_id = field_string "session_id" options in
      let thread_id = field_string "thread_id" options in
      let headers = headers_of_json (Option.value (field "extra_headers" options) ~default:J.Null) in let headers =
        match thread_id with | Some id -> insert_header headers "x-client-request-id" id | None -> headers in
      let headers = List.fold_left (fun acc (k, v) -> header_set k v acc)
          headers (build_session_headers session_id thread_id) in let headers = match subagent_header
            (Option.value (field "session_source" options) ~default:J.Null) with
        | Some subagent -> insert_header headers "x-openai-subagent" subagent | None -> headers in let tool_results =
        List.map (fun r -> ( int_of_json 0 (Option.value (field "item" r) ~default:J.Null),
              int_of_json 0 (Option.value (field "call" r) ~default:J.Null), (match field "body" r with
              | Some (J.Str s) -> s | Some other -> J.to_string other | None -> "null"), (match field "call_id" r with
              | Some (J.Str s) -> Some (J.to_string (J.str s))
              | Some other when is_present other -> Some (J.to_string other) | _ -> None) )) (list_of_json
             (Option.value (field "tool_results" options) ~default:J.Null)) in let private_json =
        if tool_results = [] then None else with_tool_results body_json tool_results in let base = J.obj
          [ ("on_encoded_bytes", J.int (String.length body_json)); ("headers", headers_json headers);
            ("body", J.str body_json); ("compression", Option.value (field "compression" options) ~default:J.Null);
            ("turn_state", Option.value (field "turn_state" options) ~default:J.Null) ] in (match private_json with
      | None -> ok_value base | Some enriched -> let first = injected "first_stream" params in let redirect_restart =
            match first with | Some (J.Obj _ as outcome) -> ( match field "error" outcome with
                | Some (J.Obj _ as e) -> let status = int_of_json 0 (Option.value (field "status" e) ~default:J.Null)
                    in let location = header_get "location" (headers_of_json
                           (Option.value (field "headers" e) ~default:J.Null)) in (status = 307 || status = 308)
                    && (match location with | Some loc -> loc <> "" | None -> false) | _ -> false) | _ -> false in
          if redirect_restart then ok_value (set_field "private_body" (J.str enriched) base
              |> set_field "redirect_restart_without_private" (J.bool true)
              |> set_field "final_body" (J.str body_json)) else ok_value
              (set_field "private_body" (J.str enriched) base
              |> set_field "redirect_restart_without_private" (J.bool false)
              |> set_field "final_body" (J.str enriched)))
(* ---------- responses_websocket.rs ---------- *)
let uses_url_host_with ~state = J.bool (bool_of_json false
       (Option.value (field "uses_url_host" state) ~default:(J.bool false)))
let uses_url_host_json () = J.bool false
let is_closed_with ~state = let permit_ok = bool_of_json true
      (Option.value (field "permit_ok" state) ~default:(J.bool true)) in if not permit_ok then J.bool true else
    match field "idle" state with | None | Some J.Null -> J.bool true | Some idle -> J.bool (bool_of_json false
             (Option.value (field "pump_task_finished" idle) ~default:(J.bool false)))
let is_closed_json () = J.bool true
let websocket_url_for_path provider path = let url = url_for_path provider path in match split_url url with
  | None -> Error url | Some (scheme, authority, path, query) -> let scheme = match scheme with | "http" -> "ws"
        | "https" -> "wss" | other -> other in Ok (join_url scheme authority path query)
let copy_request_id_headers headers = List.concat_map (fun name -> List.filter_map (fun (k, v) ->
          if String.lowercase_ascii k = name then Some (name, v) else None) headers) request_id_headers
let probe_error error stage status headers = J.obj [ ("error", error); ("stage", J.str stage); ("status", status);
      ("headers", headers) ]
let before_upgrade_json ~error ~stage = probe_error (supplied_error_json error) (match stage with | J.Str s -> s
    | J.Obj _ -> Option.value (field_string "variant" stage) ~default:"Unknown" | _ -> "Unknown") J.Null J.Null
let connect_websocket_plan params ~extra_headers ~default_headers = let provider = provider_of params in
  match websocket_url_for_path provider responses_path with | Error url -> Error (probe_error (stream_error
              (Printf.sprintf "failed to build websocket URL: %s" url)) "Unknown" J.Null J.Null) | Ok ws_url -> (
      let headers = merge_request_headers (provider_headers params) (headers_of_json extra_headers)
          (headers_of_json default_headers) in match injected "auth_error" params with | Some e when is_present e ->
          Error (probe_error (supplied_error_json e) "Unknown" J.Null J.Null) | _ -> let headers =
            match injected "auth_headers" params with | Some auth -> List.fold_left
                  (fun acc (k, v) -> header_set k v acc) headers (headers_of_json auth) | None -> headers in
          Ok (ws_url, headers))
let connect_outcome params = match injected "connect" params with | Some (J.Obj _ as c) -> Some c | _ -> None
let ws_connect_error_stage error = match error with | J.Obj _ -> ( match field_string "variant" error with
      | Some "Tls" -> "Tls" | Some "Io" -> if bool_of_json false
              (Option.value (field "rustls_source" error) ~default:(J.bool false)) then "Tls" else "Unknown"
      | _ -> "Unknown") | _ -> "Unknown"
let map_ws_error error url = match error with | J.Obj _ when Option.is_some (field "policy_denied" error) ->
      transport_error_json "Policy" (string_or_empty (Option.value (field "policy_denied" error) ~default:J.Null))
  | J.Obj _ -> ( match field_string "variant" error with | Some "Http" -> variant_with "Transport"
            [ ("kind", J.str "Http"); ("status", Option.value (field "status" error) ~default:J.Null);
              ("url", J.str url); ("headers", Option.value (field "headers" error) ~default:J.Null);
              ("body", Option.value (field "body" error) ~default:J.Null) ]
      | Some ("ConnectionClosed" | "AlreadyClosed") -> stream_error "websocket closed" | Some "Io" ->
          transport_error_json "Network" (Option.value (field_string "message" error) ~default:"") | _ ->
          transport_error_json "Network" (Option.value (field_string "message" error) ~default:""))
  | J.Str message -> transport_error_json "Network" message | _ -> transport_error_json "Network" ""
let probe_handshake_json ~http_client_factory ~extra_headers ~default_headers ~immediate_close_timeout = let params =
    [ http_client_factory; extra_headers; default_headers; immediate_close_timeout ] in
  match connect_websocket_plan params ~extra_headers ~default_headers with | Error e -> err_json e
  | Ok (ws_url, headers) -> ( match injected "tls_error" params with | Some (J.Str e) -> err_json (probe_error
               (stream_error (Printf.sprintf "failed to configure websocket TLS: %s" e)) "Tls" J.Null J.Null) | _ -> (
          match connect_outcome params with | None -> ok_value (J.obj [ ("url", J.str ws_url);
                     ("headers", headers_json headers); ( "immediate_close_timeout_ms",
                       J.int64 (duration_ms_of_json immediate_close_timeout) ) ]) | Some connect -> (
              match field "error" connect with | Some e when is_present e -> err_json
                    (probe_error (map_ws_error e ws_url) (ws_connect_error_stage e) J.Null J.Null) | _ -> let status =
                    int_of_json 101 (Option.value (field "status" connect) ~default:J.Null) in let response_headers =
                    headers_of_json (Option.value (field "headers" connect) ~default:J.Null) in
                  let copied = copy_request_id_headers response_headers in let immediate_close =
                    match field "immediate_close" connect with | Some (J.Obj _ as message) -> (
                        match field_string "kind" message with | Some "close" -> ( match field "frame" message with
                            | Some (J.Obj _ as frame) -> J.obj [ ( "code", J.str (match field "code" frame with
                                        | Some (J.Str s) -> s | Some (J.Num n) -> n | _ -> "") ); ( "reason", J.str
                                        (Option.value (field_string "reason" frame) ~default:"") ) ] | _ -> J.obj
                                  [ ("code", J.str "1005"); ("reason", J.str "") ]) | _ -> J.Null) | _ -> J.Null in
                  (match field "immediate_close_error" connect with | Some e when is_present e -> err_json
                        (probe_error (match e with | J.Obj _ when Option.is_some (field "policy_denied" e) ->
                               transport_error_json "Policy" (string_or_empty (Option.value (field "policy_denied" e)
                                       ~default:J.Null)) | _ -> stream_error (Option.value (field_string "message" e)
                                    ~default:"")) "Unknown" (J.int status) (headers_json copied)) | _ -> ok_value
                        (J.obj [ ("url", J.str ws_url); ("status", J.int status); ("headers", headers_json copied);
                             ( "reasoning_included", J.bool (Option.is_some (header_get x_reasoning_included_header
                                       response_headers)) ); ( "server_model_present", J.bool (Option.is_some
                                    (header_get openai_model_header response_headers)) );
                             ("immediate_close", immediate_close) ])))))
let connect_with_connector_json ~connector ~extra_headers ~default_headers ~turn_state ~telemetry = let params =
    [ connector; extra_headers; default_headers; turn_state; telemetry ] in
  match connect_websocket_plan params ~extra_headers ~default_headers with | Error e ->
      (* connect_with_connector unwraps the probe error's ApiError. *)
      err_json (Option.value (field "error" e) ~default:e) | Ok (ws_url, headers) ->
      let uses_url_host = Option.is_none (header_get "host" headers) in (match connect_outcome params with
      | Some connect -> ( match field "error" connect with
          | Some e when is_present e -> err_json (map_ws_error e ws_url) | _ -> let response_headers = headers_of_json
                  (Option.value (field "headers" connect) ~default:J.Null) in ok_value (J.obj [ ("url", J.str ws_url);
                     ("uses_url_host", J.bool uses_url_host); ( "server_reasoning_included", J.bool (Option.is_some
                            (header_get x_reasoning_included_header response_headers)) ); ( "server_model",
                       opt_string_json (header_get openai_model_header response_headers) );
                     ( "stream_idle_timeout_ms", J.int64 (int64_of_json 0L (Option.value
                               (field "stream_idle_timeout_ms" (provider_of params)) ~default:J.Null)) );
                     ("telemetry_present", J.bool (is_present telemetry));
                     ("turn_state_present", J.bool (is_present turn_state)) ])) | None -> ok_value (J.obj
               [ ("url", J.str ws_url); ("headers", headers_json headers); ("uses_url_host", J.bool uses_url_host) ]))
(* ---------- session.rs stream_encoded_json_with ---------- *)
let stream_encoded_json_with_json ~method_ ~path ~extra_headers ~body ~configure =
  let params = [ method_; path; extra_headers; body; configure ] in let configure_obj =
    match configure with J.Obj _ -> configure | _ -> J.obj [] in let encoded_body = match body with | J.Null -> J.Null
    | other -> J.obj [ ("kind", J.str "EncodedJson"); ("body", other) ] in let plan =
    execute_plan params ~meth:(string_param "method" method_)
      ~path:(string_param "path" path) ~extra_headers ~body:encoded_body ~configure:configure_obj in
  match injected "prepare_error" params with | Some (J.Str e) -> err_json (transport_error_json "Build" e) | _ -> (
      let idle_ms = int64_of_json 0L (Option.value (field "stream_idle_timeout_ms" (provider_of params))
             ~default:J.Null) in let now_ms = match injected "now_ms" params with | Some j -> int64_of_json 0L j
        | None -> 0L in let plan = set_field "deadline_ms" (J.int64 (Int64.add now_ms idle_ms)) plan in
      match response_of params with | None -> ok_value plan | Some response -> ( match field "error" response with
          | Some e when is_present e -> err_json (supplied_error_json e) | _ -> ok_value response))
(* ---------- usage.rs ---------- *)
let is_all_digits s = s <> "" && String.for_all (fun c -> c >= '0' && c <= '9') s
(* parse_usd_nanos as a decimal string (u128 range): whole must
   fit u64, fraction 2..=9 digits. *)
let parse_usd_nanos value = match String.index_opt value '.' with | None -> None | Some dot ->
      let whole = String.sub value 0 dot in let fraction = String.sub value (dot + 1) (String.length value - dot - 1)
      in if whole = "" || not (is_all_digits whole) || String.length fraction < 2 || String.length fraction > 9
        || not (is_all_digits fraction) then None else
        (* u64 bound: at most 18446744073709551615 *)
        let whole_trimmed = trim_start_matches '0' whole in
        let whole_norm = if whole_trimmed = "" then "0" else whole_trimmed in if String.length whole_norm > 20
          || (String.length whole_norm = 20 && whole_norm > "18446744073709551615") then None else
          let fraction_padded = fraction ^ String.make (9 - String.length fraction) '0' in
          let nanos = whole_norm ^ fraction_padded in let trimmed = trim_start_matches '0' nanos in
          Some (if trimmed = "" then "0" else trimmed)
let compare_nat a b = if String.length a <> String.length b then compare (String.length a) (String.length b)
  else String.compare a b
let sub_nat a b =
  (* a >= b, decimal strings *)
  let la = String.length a and lb = String.length b in let digits = Array.make la 0 in for i = 0 to la - 1 do
    digits.(i) <- Char.code a.[i] - Char.code '0' done;
  let borrow = ref 0 in for i = 0 to la - 1 do
    let idx = la - 1 - i in
    let b_digit = if i < lb then Char.code b.[lb - 1 - i] - Char.code '0' else 0 in
    let sub = b_digit + !borrow in
    if digits.(idx) < sub then begin digits.(idx) <- digits.(idx) + 10 - sub; borrow := 1 end else begin
      digits.(idx) <- digits.(idx) - sub; borrow := 0 end done;
  let result = String.init la (fun i -> Char.chr (digits.(i) + Char.code '0')) in
  let trimmed = trim_start_matches '0' result in if trimmed = "" then "0" else trimmed
let divmod_nat a b =
  (* long division, b <> "0" *)
  let quotient = Buffer.create (String.length a) in let remainder = ref "0" in String.iter (fun c -> remainder :=
        (let r = if !remainder = "0" then String.make 1 c else !remainder ^ String.make 1 c in
         let t = trim_start_matches '0' r in if t = "" then "0" else t);
      let digit = ref 0 in while compare_nat !remainder b >= 0 do remainder := sub_nat !remainder b; incr digit done;
      Buffer.add_char quotient (Char.chr (!digit + Char.code '0'))) a;
  let q = trim_start_matches '0' (Buffer.contents quotient) in ((if q = "" then "0" else q), !remainder)
let used_percent used limit = if compare_nat used limit >= 0 then 100 else
    let scaled = used ^ "00" in let percent, remainder = divmod_nat scaled limit in let twice_remainder =
      (* remainder * 2 *)
      let carry = ref 0 in let chars = Array.init (String.length remainder) (fun i -> let d =
              (Char.code remainder.[String.length remainder - 1 - i] - Char.code '0') * 2 + !carry in carry := d / 10;
            Char.chr ((d mod 10) + Char.code '0')) in let reversed = String.init (Array.length chars) (fun i ->
            chars.(Array.length chars - 1 - i)) in let result =
        if !carry > 0 then string_of_int !carry ^ reversed else reversed in
      let trimmed = trim_start_matches '0' result in if trimmed = "" then "0" else trimmed in
    let percent_int = int_of_string percent in let round_up = compare_nat twice_remainder limit > 0
      || (twice_remainder = limit && percent_int mod 2 = 1) in percent_int + if round_up then 1 else 0
(* decode_usage strict (round 75): from_slice duplicate known
   fields fail at every level (was last-wins via J.get), period
   bounds are plain-decimal i64 with no default masking of a
   wrong-typed/malformed value (was int64_of_json 0L), and the
   period span must survive checked_sub.  Only an explicit
   null effective_usage_limit means uncapped; the key itself
   is required. *)
let decode_usage body =
  let fields_of = function J.Obj fields -> Some fields | _ -> None in
  let strict_field fields name =
    match List.filter (fun (k, _) -> k = name) fields with
    | [ (_, value) ] -> Some value
    | _ -> None
  in
  let i64_of_json = function
    | J.Num text ->
        let digits =
          if String.length text > 0 && text.[0] = '-' then
            String.sub text 1 (String.length text - 1)
          else text
        in
        if
          digits = ""
          || (String.length digits > 1 && digits.[0] = '0')
          || not (String.for_all (fun c -> c >= '0' && c <= '9') digits)
        then None
        else Int64.of_string_opt text
    | _ -> None
  in
  let amount_of value =
    match fields_of value with
    | Some af -> (
        match (strict_field af "amount", strict_field af "unit") with
        | Some (J.Str amount), Some (J.Str "usd") -> Some amount
        | _ -> None)
    | None -> None
  in
  match J.of_string body with
  | Error _ -> None
  | Ok parsed -> (
      match fields_of parsed with
      | None -> None
      | Some fields -> (
          match
            ( strict_field fields "reached",
              strict_field fields "usage_periods" )
          with
          | Some (J.Bool reached), Some (J.Arr [ period ]) -> (
              match fields_of period with
              | None -> None
              | Some pf -> (
                  match
                    ( strict_field pf "period",
                      strict_field pf "period_start",
                      strict_field pf "period_end",
                      strict_field pf "current_usage_amount",
                      strict_field pf "effective_usage_limit" )
                  with
                  | ( Some (J.Str "month"),
                      Some start_json,
                      Some end_json,
                      Some amount,
                      Some limit_field ) -> (
                      match
                        ( i64_of_json start_json,
                          i64_of_json end_json,
                          amount_of amount )
                      with
                      | Some period_start, Some period_end, Some used_usd
                        when period_end > period_start
                             && Int64.sub period_end period_start > 0L -> (
                          match parse_usd_nanos used_usd with
                          | None -> None
                          | Some used -> (
                              let limit_usd =
                                match limit_field with
                                | J.Null -> Some None
                                | other ->
                                    Option.map
                                      (fun a -> Some a)
                                      (amount_of other)
                              in
                              match limit_usd with
                              | None -> None
                              | Some limit_usd -> (
                                  let percent =
                                    match limit_usd with
                                    | None -> Some None
                                    | Some amount -> (
                                        match parse_usd_nanos amount with
                                        | None -> None
                                        | Some limit ->
                                            Some
                                              (Some
                                                 (used_percent used limit)))
                                  in
                                  match percent with
                                  | None -> None
                                  | Some percent ->
                                      Some
                                        (J.obj
                                           [
                                             ("used_usd", J.str used_usd);
                                             ( "limit_usd",
                                               opt_string_json limit_usd );
                                             ( "used_percent",
                                               match percent with
                                               | Some p -> J.int p
                                               | None -> J.Null );
                                             ("reached", J.bool reached);
                                             ( "period_start",
                                               J.int64 period_start );
                                             ("resets_at", J.int64 period_end);
                                           ]))))
                      | _ -> None)
                  | _ -> None))
          | _ -> None))
let get_current_user_usage_json ~transport ~provider ~auth ~request_url =
  let params = [ transport; provider; auth; request_url ] in let configure = J.obj
      [ ("url", J.str (string_param "request_url" request_url));
        ("response_body_limit_bytes", J.int usage_response_limit) ] in let plan =
    execute_plan params ~meth:"GET" ~path:usage_path ~extra_headers:(J.arr []) ~body:J.Null ~configure in
  match response_of params with | None -> ok_value plan | Some response -> ( match field "error" response with
      | Some e when is_present e -> err_json (supplied_error_json e) | _ -> (
          match decode_usage (response_body_string response) with | Some spend -> ok_value spend | None -> err_json
                (invalid_request_error "Invalid monthly usage response from the gateway")))
(* ---------- error.rs cyber binding ---------- *)
let cyber_context_of_body body = let error = Option.value (field "error" body) ~default:J.Null in let fallback = if
      field_string "codex_cyber_fallback" error = Some "daybreak_blue_v1"
      && Option.is_none (field "daybreak_recovery" error) then Some "daybreak_blue_v1" else None in (fallback, None)
let bind_cyber_failure context id ambiguous = let fallback, _ = context in let response_id = match id with
    | Some (J.Str s) when U.trim s <> "" -> Some s | _ -> None in let fallback =
    if ambiguous || (Option.is_some id && Option.is_none response_id) then None else fallback in
  (fallback, response_id)
let cyber_context_json (fallback, response_id) = J.obj [ ("fallback", opt_string_json fallback);
      ("response_id", opt_string_json response_id); ("resolved_program", J.Null); ("token_usage", J.Null) ]
let api_error_t_json error = let open Codex_api_error in match error with
  | Transport message -> transport_error_json "Network" message
  | Transport_policy denied ->
      transport_error_json "Policy"
        (Codex_api_error.network_policy_denied_to_string denied)
  | Transport_http { status; body; _ } -> variant_with "Api"
        [ ("status", J.int status);
          ("message", J.str (Option.value body ~default:"")) ]
  | Api { status; message } -> variant_with "Api"
        [ ("status", J.int status); ("message", J.str message) ] | Stream message -> stream_error message
  | Websocket_message_too_large -> variant "WebsocketMessageTooLarge" | Content_filter -> variant "ContentFilter"
  | Response_incomplete { reason; response_id; _ } -> variant_with "ResponseIncomplete" [ ("reason", J.str reason);
          ("response_id", opt_string_json response_id) ] | Context_window_exceeded -> variant "ContextWindowExceeded"
  | Quota_exceeded -> variant "QuotaExceeded" | Spend_limit_exceeded scope -> variant_with "SpendLimitExceeded"
        [ ( "scope", J.str (match scope with | Api_key_scope -> "api_key" | Project_scope -> "project"
              | Organization_scope -> "organization") ) ] | Usage_not_included -> variant "UsageNotIncluded"
  | Session_budget_exceeded -> variant "SessionBudgetExceeded"
  | Retryable { message; _ } -> api_error_json "Retryable" message | Rate_limit_exceeded { message; _ } ->
      api_error_json "RateLimitExceeded" message | Rate_limit message -> api_error_json "RateLimit" message
  | Invalid_request { message } -> invalid_request_error message | Access_program_not_enabled { message } ->
      api_error_json "AccessProgramNotEnabled" message | Strong_session_required { message } ->
      api_error_json "StrongSessionRequired" message | Invalid_audio_input { message; kind } ->
      variant_with "InvalidAudioInput" [ ("message", J.str message); ( "kind", J.str (match kind with
              | Recording -> "recording" | Recording_too_long -> "recording_too_long"
              | Combined_too_large -> "combined_too_large" | Unknown_size_limit -> "unknown_size_limit") ) ]
  | Model_not_found { message; status; _ } -> variant_with "ModelNotFound" [ ("message", J.str message); ( "status",
            match status with Some s -> J.int s | None -> J.Null ) ]
  | Invalid_prompt { message } -> api_error_json "InvalidPrompt" message | Inference_hook_denied { message } ->
      api_error_json "InferenceHookDenied" message | Content_policy_violation { message; status } ->
      variant_with "ContentPolicyViolation" [ ("message", J.str message); ( "status",
            match status with Some s -> J.int s | None -> J.Null ) ]
  | Cyber_policy { message; _ } -> api_error_json "CyberPolicy" message
  | Bio_policy { message } -> api_error_json "BioPolicy" message | Misalignment_policy_violation { message; _ } ->
      api_error_json "MisalignmentPolicyViolation" message | Flex_unavailable -> variant "FlexUnavailable"
  | Policy_capacity_unavailable _ -> variant "PolicyCapacityUnavailable"
  | Server_overloaded _ -> variant "ServerOverloaded"
  | Refresh_token_failed message -> api_error_json "RefreshTokenFailed" message
  | Fatal message -> api_error_json "Fatal" message
  | Protocol _ -> api_error_json "Protocol" (Codex_api_error.to_string error)
let parse_http_provider_error_json ~body ~status = let status_value = int_of_json 0 status in match
    Codex_api_error.parse_terminal_provider_error (field "error" body) (Some status_value) with | None -> J.Null
  | Some error -> let json = api_error_t_json error in (match error with | Codex_api_error.Cyber_policy _ ->
          let context = bind_cyber_failure (cyber_context_of_body body) (field "response_id" body)
              (Option.is_some (field "daybreak_recovery" body) || Option.is_some (field "response" body)) in
          set_field "context" (cyber_context_json context) json | _ -> json)
let bind_cyber_failure_json ~id ~ambiguous = let params = [ id; ambiguous ] in let error = match state_of params with
    | Some (J.Obj _ as e) -> e | _ -> variant "CyberPolicy" in
  if field_string "variant" error <> Some "CyberPolicy" then error else
    let existing = match field "context" error with | Some context ->
          (field_string "fallback" context, field_string "response_id" context) | None -> (None, None) in
    let id_value = if is_present id then Some id else None in let context =
      bind_cyber_failure existing id_value (bool_of_json false ambiguous) in
    set_field "context" (cyber_context_json context) error
(* ---------- sse/cyber_refusal.rs ---------- *)
let cyber_refusal_of params = match injected "refusal" params with | Some (J.Obj _ as r) -> r | _ -> (
      match state_of params with | Some (J.Obj _ as s) -> s | _ -> J.obj [])
let take_pending_json () = J.Null
let take_pending_with ~state = let refusal = cyber_refusal_of [ state ] in match field "pending" refusal with
  | Some (J.Obj _ as pending) -> J.obj [ ( "value", Option.value (field "error" pending) ~default:J.Null );
          ("refusal", set_field "pending" J.Null refusal) ] | _ -> J.obj [ ("value", J.Null); ("refusal", refusal) ]
let error_context error = match field "context" error with | Some (J.Obj _ as c) -> c | _ -> J.obj []
let handle_error_json ~error ~advisory = let params = [ error; advisory ] in let refusal = cyber_refusal_of params in
  let advisory_value = bool_of_json false advisory in
  let is_cyber e = field_string "variant" e = Some "CyberPolicy" in let error =
    if is_cyber error && not advisory_value then
      let conflicting = bool_of_json false (Option.value (field "conflicting_ids" refusal) ~default:(J.bool false)) in
      let refusal_id = field_string "response_id" refusal in
      let context_id = field_string "response_id" (error_context error) in
      if conflicting || (Option.is_some refusal_id && refusal_id <> context_id) then set_field "context"
          (cyber_context_json (None, None)) error else error else error in let pending =
    match field "pending" refusal with | Some (J.Obj _ as p) -> field "error" p | _ -> None in
  let refusal = set_field "pending" J.Null refusal in let pending_matches = match pending with
    | Some first when is_cyber first && is_cyber error ->
        let first_id = field_string "response_id" (error_context first) in
        let last_id = field_string "response_id" (error_context error) in Option.is_some last_id
        && (Option.is_none first_id || first_id = last_id) | _ -> false in match pending with
  | Some pending_error when not pending_matches -> J.obj [ ("ok", J.bool false); ("error", pending_error);
          ("refusal", refusal) ] | _ -> if is_cyber error then
        let context = error_context error in let fallback = field_string "fallback" context in
        if advisory_value && Option.is_some fallback then
          let error = set_field "context" (set_field "fallback" J.Null context) error in let refusal =
            set_field "pending" (J.obj [ ("error", error); ("deadline_secs", J.int 3) ]) refusal in J.obj
            [ ("ok", J.bool true); ("refusal", refusal) ] else
          let error = if bool_of_json false (Option.value (field "unsafe_to_retry" refusal) ~default:(J.bool false))
            then set_field "context" (set_field "fallback" J.Null context) error else error in J.obj
            [ ("ok", J.bool false); ("error", error); ("refusal", refusal) ] else J.obj
          [ ("ok", J.bool false); ("error", error); ("refusal", refusal) ]
(* ---------- sse/responses.rs into_api_error ---------- *)
let into_api_error_with ~state = match field_string "variant" state with
  | Some "Api" -> Option.value (field "error" state) ~default:J.Null | _ -> state
let into_api_error_json () = J.Null
(* ---------- telemetry.rs run_with_request_telemetry ---------- *)
let should_retry policy error attempt max_attempts = if attempt >= max_attempts then false else
    let flag name = bool_of_json false (Option.value (field name policy) ~default:(J.bool false)) in match error with
    | J.Obj _ -> ( match field_string "kind" error with | Some "Http" -> let status =
              int_of_json 0 (Option.value (field "status" error) ~default:J.Null) in
            (flag "retry_429" && status = 429) || (flag "retry_5xx" && status >= 500 && status < 600)
        | Some ("Timeout" | "Connection" | "Network") -> flag "retry_transport" | _ -> false) | _ -> false
let run_with_request_telemetry_json ~policy ~telemetry ~make_request =
  let params = [ policy; telemetry; make_request ] in let max_attempts =
    int_of_json 0 (Option.value (field "max_attempts" policy) ~default:J.Null) in let base_delay_ms =
    int_of_json 0 (Option.value (field "base_delay_ms" policy) ~default:J.Null) in let attempts =
    list_of_json (Option.value (injected "attempts" params) ~default:J.Null) in
  let has_telemetry = is_present telemetry in let rec loop attempt trace = function | [] ->
        if attempt > max_attempts then err_json (transport_error_json "RetryLimit" "retry limit") else J.obj
            [ ("ok", J.bool true); ("plan", J.str "run_with_retry"); ("max_attempts", J.int max_attempts);
              ("trace", J.arr (List.rev trace)) ] | outcome :: rest -> ( let status, error =
          match field "error" outcome with | Some (J.Obj _ as e) when is_present e -> let status =
                match field "status" e with | Some s -> Some (int_of_json 0 s) | None -> None in (status, Some e)
          | _ -> ( Some (int_of_json 200 (Option.value (field "status" outcome) ~default:J.Null)), None ) in
        let trace = if has_telemetry then J.obj [ ("attempt", J.int attempt); ( "status",
                  match status with Some s -> J.int s | None -> J.Null );
                ("error_present", J.bool (Option.is_some error)); ( "elapsed_ms", J.int64 (int64_of_json 0L
                       (Option.value (field "elapsed_ms" outcome) ~default:J.Null)) ) ] :: trace else trace in
        match error with | None -> J.obj [ ("ok", J.bool true); ("value", outcome);
                ("attempts_used", J.int (attempt + 1)); ("trace", J.arr (List.rev trace)) ] | Some e ->
            if should_retry policy e attempt max_attempts then
              let delay = match field "retry_after_ms" e with | Some d -> int_of_json 0 d
                | None -> backoff_ms base_delay_ms (attempt + 1) in let trace = set_field "delay_ms" (J.int delay)
                  (match trace with first :: _ -> first | [] -> J.obj [])
                :: (match trace with _ :: rest -> rest | [] -> []) in loop (attempt + 1) trace rest else J.obj
                [ ("ok", J.bool false); ("error", e); ("trace", J.arr (List.rev trace)) ]) in loop 0 [] attempts
(* ---------- codex-client sse.rs ---------- *)
let sse_stream_json ~stream ~idle_timeout ~tx = let events = match stream with | J.Arr xs -> xs | J.Obj _ ->
        list_of_json (Option.value (field "events" stream) ~default:J.Null) | _ -> [] in let rec loop sent = function
    | [] -> (List.rev sent, "ended") | event :: rest -> ( let kind =
          Option.value (field_string "kind" event) ~default:"data" in match kind with | "data" -> let data =
              Option.value (field_string "data" event) ~default:"" in if bool_of_json false
                (Option.value (field "tx_fails" event) ~default:(J.bool false)) then (List.rev sent, "tx_closed") else
              loop (J.obj [ ("ok", J.bool true); ("value", J.str data) ] :: sent) rest | "error" -> let message =
              Option.value (field_string "message" event) ~default:"" in ( List.rev (J.obj [ ("ok", J.bool false);
                     ( "error", variant_with "Stream" [ ("message", J.str message) ] ) ] :: sent), "error" )
        | "timeout" -> ( List.rev (J.obj [ ("ok", J.bool false); ("error", variant "Timeout") ] :: sent), "timeout" )
        | _ ->
            (* Ok(None): stream closed before completion. *)
            ( List.rev (J.obj [ ("ok", J.bool false); ( "error", variant_with "Stream" [ ( "message",
                             J.str "stream closed before completion" ) ] ) ] :: sent), "closed" )) in
  let sent, disposition = loop [] events in J.obj [ ("sent", J.arr sent); ("disposition", J.str disposition);
      ("idle_timeout_ms", J.int64 (duration_ms_of_json idle_timeout)); ("tx_present", J.bool (is_present tx)) ]
(* ---------- registry ---------- *)
let codex_provider_api_endpoint_realtime_root_registry =
  [ ("codex-api", "codex-api/src/endpoint/images.rs", "fn", "into_parts");
    ("codex-api", "codex-api/src/endpoint/images.rs", "fn", "with_telemetry");
    ("codex-api", "codex-api/src/endpoint/memories.rs", "fn", "summarize_input");
    ("codex-api", "codex-api/src/endpoint/models.rs", "fn", "list_models_raw");
    ("codex-api", "codex-api/src/endpoint/realtime_call.rs", "fn", "create_with_session");
    ("codex-api", "codex-api/src/endpoint/realtime_call.rs", "fn", "create_with_headers");
    ("codex-api", "codex-api/src/endpoint/realtime_call.rs", "fn", "create_with_session_and_headers");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_session_history");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_audio_frame");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_conversation_item_create");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_conversation_function_call_output");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "next_event");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "with_context_append_channel");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_conversation_handoff_append");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_standalone_handoff");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_response_create");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_session_update");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "close_transport");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "send_payload");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "take_transcript_tail");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "take_completed_transcript");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "with_http_client_factory");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "with_webrtc_sideband_base_url");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods.rs", "fn", "connect_webrtc_sideband");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods/sideband.rs", "fn", "from_sideband");
    ("codex-api", "codex-api/src/endpoint/realtime_websocket/methods/sideband.rs", "fn", "close_sideband_input");
    ("codex-api", "codex-api/src/endpoint/responses.rs", "fn", "stream_request_with_observer");
    ("codex-api", "codex-api/src/endpoint/responses_websocket.rs", "fn", "uses_url_host");
    ("codex-api", "codex-api/src/endpoint/responses_websocket.rs", "fn", "is_closed");
    ("codex-api", "codex-api/src/endpoint/responses_websocket.rs", "fn", "probe_handshake");
    ("codex-api", "codex-api/src/endpoint/responses_websocket/connector.rs", "fn", "connect_with_connector");
    ("codex-api", "codex-api/src/endpoint/responses_websocket_probe.rs", "fn", "before_upgrade");
    ("codex-api", "codex-api/src/endpoint/session.rs", "fn", "with_request_telemetry");
    ("codex-api", "codex-api/src/endpoint/session.rs", "fn", "stream_encoded_json_with");
    ("codex-api", "codex-api/src/endpoint/usage.rs", "fn", "get_current_user_usage");
    ("codex-api", "codex-api/src/error.rs", "fn", "parse_http_provider_error");
    ("codex-api", "codex-api/src/error.rs", "fn", "bind_cyber_failure");
    ("codex-api", "codex-api/src/sse/cyber_refusal.rs", "fn", "take_pending");
    ("codex-api", "codex-api/src/sse/cyber_refusal.rs", "fn", "handle_error");
    ("codex-api", "codex-api/src/sse/responses.rs", "fn", "into_api_error");
    ("codex-api", "codex-api/src/telemetry.rs", "fn", "run_with_request_telemetry");
    ("codex-client", "codex-client/src/sse.rs", "fn", "sse_stream") ]
let codex_provider_api_endpoint_realtime_root_registry_count =
  List.length codex_provider_api_endpoint_realtime_root_registry
