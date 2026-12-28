(* Provider unit-test surface, round nineteen codex-api
   endpoint registry (47 cases pinned of 48 in cluster:
   endpoint/responses_websocket.rs tests 13 of 14,
   endpoint/realtime_call.rs tests 15, engine_timing_tests.rs
   8, endpoint/models.rs tests 6, endpoint/images.rs tests 5).
   Lion four-class split: pure semantic 29 (wrapped-error
   mapping/binding, request serialization, safety buffering,
   engine timing parse/correlation, catalog URL, local-voice
   answer and location decoding, image metadata), mock IO 18
   (capturing transport driving the production endpoint
   session clients for realtime call, models and images;
   auth-retry body-limit sequence), blocked 1
   (websocket_config_enables_permessage_deflate: the native
   websocket client does not offer the permessage-deflate
   extension, a backend capability gap registered here and
   left in the remaining count, not fake-green), implementation
   detail 3 arms (tracing log capture pinned at the
   without-request-logging seam, local-voice deadline pinned
   at the timeout seam with one POST, image metadata past the
   raised 4096 recursion limit still fails where upstream
   RawValue would accept).
   Negative rows are permanent: a stale or anonymous cyber
   fallback on a reused socket never authorizes recovery, a
   v2 session call is rejected before sending, and the SDP
   offer never rides in request debug/log shape.  Synthetic
   values only. *)

module J = Codex_json
module E = Codex_api_error
module W = Codex_responses_websocket
module S = Codex_sse
module AE = Codex_api_endpoints
module RT = Codex_realtime
module Resp = Codex_responses
module R = Codex_retry
module B = Codex_provider_api_endpoint_execution_semantics
module RC = Codex_provider_realtime_websocket_execution_semantics

let registry_count = 47
let blocked_count = 1

let safe probe = try probe () with _ -> false

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

let json_of text = match J.of_string text with Ok j -> j | Error _ -> J.Null

let header headers name =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = name then Some v else None)
    headers

(* ---------- capturing transport / provider ---------- *)

type captured = {
  cap_meth : string;
  cap_url : string;
  cap_headers : (string * string) list;
  cap_body : string option;
  cap_body_json : J.t option;
  cap_timeout_ms : int64 option;
  cap_limit : int option;
  cap_omit_from_logs : bool;
}

let capturing_transport ?(status = 200) ?(headers = []) ~body () =
  let captured = ref [] in
  let transport : B.transport =
    {
      B.execute =
        (fun req ->
          captured :=
            {
              cap_meth = req.B.meth;
              cap_url = req.B.url;
              cap_headers = req.B.headers;
              cap_body = B.request_body_bytes req.B.body;
              cap_body_json =
                (match req.B.body with
                 | Some (B.Json_body j) -> Some j
                 | _ -> None);
              cap_timeout_ms = req.B.timeout_ms;
              cap_limit = req.B.response_body_limit_bytes;
              cap_omit_from_logs =
                (match req.B.body with
                 | Some (B.Encoded_json_body b) -> b.B.omit_from_logs
                 | _ -> false);
            }
            :: !captured;
          Ok { B.status; headers; body });
      stream =
        (fun _ ~deadline_ms:_ -> Error (B.Build_error "stream should not run"));
      without_request_logging = false;
    }
  in
  (transport, captured)

let provider ?(max_attempts = 1L) ?query_params base_url : R.api_provider =
  {
    R.name = "test";
    base_url;
    query_params;
    headers = [];
    retry =
      {
        R.cfg_max_attempts = max_attempts;
        cfg_base_delay_ms = 1L;
        cfg_retry_429 = false;
        cfg_retry_5xx = true;
        cfg_retry_transport = true;
      };
    stream_idle_timeout_ms = 1000L;
  }

let bearer_auth =
  B.auth_provider_of_add (fun headers ->
      Ok (B.headers_insert headers "authorization" "Bearer <redacted>"))

let no_sleep _ = ()

let session_config parser session_id : RT.session_config =
  {
    RT.instructions = "hi";
    initial_items = [];
    delegation_ack_filler = None;
    model = Some "gpt-realtime";
    session_id = Some session_id;
    event_parser = parser;
    session_mode = RT.Conversational;
    output_modality = RT.Audio_modality;
  }

let call_client transport base_url =
  RC.realtime_call_client_new ~sleep_ms:no_sleep transport
    (provider base_url) bearer_auth

(* ---------- responses_websocket.rs ---------- *)

let wrapped payload = W.map_wrapped_websocket_error_event ~now_epoch_ms:0L payload

let probe_cyber_fallback_reused () =
  List.for_all
    (fun (id_json, expected, expected_id) ->
      let payload =
        Printf.sprintf
          "{\"type\":\"error\",\"status\":400,\"response_id\":%s,\
           \"error\":{\"code\":\"cyber_policy\",\
           \"codex_cyber_fallback\":\"daybreak_blue_v1\"}}"
          id_json
      in
      match wrapped payload with
      | Some error -> (
          match
            W.bind_websocket_error error ~active:(Some "a") ~reused:true
          with
          | E.Cyber_policy { context; _ } ->
              (context.E.fallback <> None) = expected
              && context.E.response_id = expected_id
          | _ -> false)
      | None -> false)
    [ ("\"a\"", true, Some "a"); ("\"b\"", false, Some "b"); ("null", false, None) ]

let probe_direct_serialization () =
  List.for_all
    (fun (country_code, expected_country) ->
      let request_country =
        match country_code with
        | None -> Resp.Country_omitted
        | Some code -> (
            match Resp.request_country_of_iso_code code with
            | Ok c -> c
            | Error _ -> Resp.Country_omitted)
      in
      let api_request =
        {
          (Resp.default_request ~model:"gpt-test"
             ~input:
               [
                 J.obj
                   [
                     ("type", J.str "message");
                     ("id", J.str "msg_1");
                     ("role", J.str "user");
                     ( "content",
                       J.arr
                         [
                           J.obj
                             [
                               ("type", J.str "input_text");
                               ("text", J.str "hello");
                             ];
                         ] );
                   ];
               ])
          with
          Resp.tools =
            Some
              (J.arr
                 [
                   J.obj
                     [
                       ("type", J.str "function");
                       ("name", J.str "lookup");
                       ("parameters", J.obj [ ("type", J.str "object") ]);
                     ];
                 ]);
          reasoning = None;
          service_tier = Some "priority";
          prompt_cache_key = Some "cache-key";
          prompt_cache_ttl = Some Resp.Twelve_hours;
          access_programs = Some { Resp.cyber = "daybreak_blue" };
          client_metadata =
            Some
              [
                ( "traceparent",
                  "00-0123456789abcdef0123456789abcdef-0123456789abcdef-01" );
              ];
          request_country;
        }
      in
      let http_payload = Resp.request_to_json api_request in
      let ws_payload =
        Resp.ws_request_to_json ~previous_response_id:"resp-1" ~generate:false
          api_request
      in
      let text = J.to_string ws_payload in
      let prefix =
        "{\"type\":\"response.create\",\"model\":\"gpt-test\",\"stream\":true,\
         \"service_tier\":\"priority\",\"previous_response_id\":\"resp-1\",\
         \"input\":"
      in
      String.length text >= String.length prefix
      && String.sub text 0 (String.length prefix) = prefix
      && J.get "request_country" http_payload = expected_country
      && J.get "request_country" ws_payload = expected_country
      (* wire payload = http payload + type/previous/generate *)
      && (match (http_payload, ws_payload) with
          | J.Obj http_fields, J.Obj ws_fields ->
              let strip fields =
                List.filter
                  (fun (k, _) ->
                    k <> "type" && k <> "previous_response_id"
                    && k <> "generate")
                  fields
              in
              strip ws_fields = http_fields
              && J.get "type" ws_payload = Some (J.str "response.create")
              && J.get "previous_response_id" ws_payload
                 = Some (J.str "resp-1")
              && J.get "generate" ws_payload = Some (J.bool false)
          | _ -> false))
    [
      (None, None);
      (Some " de ", Some (J.str "DE"));
      (Some "xX", Some J.Null);
    ]

let probe_wrapped_maps_transport_http () =
  let payload =
    "{\"type\":\"error\",\"status\":429,\"error\":{\
     \"type\":\"usage_limit_reached\",\
     \"message\":\"The usage limit has been reached\",\
     \"plan_type\":\"pro\",\"resets_at\":1738888888},\
     \"headers\":{\"x-codex-primary-used-percent\":\"100.0\",\
     \"x-codex-primary-window-minutes\":15}}"
  in
  match wrapped payload with
  | Some (E.Transport_http { status; headers; body; _ }) ->
      status = 429
      && (match headers with
          | Some headers ->
              header headers "x-codex-primary-used-percent" = Some "100.0"
              && header headers "x-codex-primary-window-minutes" = Some "15"
          | None -> false)
      && (match body with
          | Some body ->
              contains body "usage_limit_reached"
              && contains body "The usage limit has been reached"
          | None -> false)
  | _ -> false

let probe_wrapped_retry_after_validation () =
  List.for_all
    (fun (error_headers, expected) ->
      let payload =
        Printf.sprintf
          "{\"type\":\"error\",\"status\":429,\"error\":{\
           \"code\":\"rate_limit_exceeded\",\"headers\":%s},\
           \"headers\":{\"retry-after\":\"12\"}}"
          error_headers
      in
      match wrapped payload with
      | Some (E.Transport_http { retry_after_seconds; _ }) ->
          retry_after_seconds = Some expected
      | _ -> false)
    [
      ("\"invalid\"", 12.0);
      ("{\"retry-after\":\"\\n5\\n\"}", 12.0);
      ("{\"retry-after\":\"\\t5\\t\"}", 5.0);
      ("{\"Retry-After\":\"5\",\"retry-after\":\"30\"}", 30.0);
    ]

let probe_wrapped_usage_limit_window () =
  List.for_all
    (fun (window_field, expected) ->
      let payload =
        Printf.sprintf
          "{\"type\":\"error\",\"status\":429,\"error\":{\
           \"type\":\"usage_limit_reached\",\"plan_type\":\"pro\"%s}}"
          window_field
      in
      match wrapped payload with
      | Some error -> (
          match fst (E.map_api_error error) with
          | E.Err_usage_limit_reached { limit_window_minutes; _ } ->
              limit_window_minutes = expected
          | _ -> false)
      | None -> false)
    [ (",\"limit_window_minutes\":10080", Some 10080); ("", None) ]

let probe_wrapped_ignores_non_error () =
  W.parse_wrapped_websocket_error_event
    "{\"type\":\"response.created\",\"response\":{\"id\":\"resp-1\"}}"
  = None

let probe_wrapped_invalid_request () =
  List.for_all
    (fun (error_body, expected_subreason) ->
      let payload =
        Printf.sprintf "{\"type\":\"error\",\"status\":400,\"error\":%s}"
          error_body
      in
      match wrapped payload with
      | Some (E.Transport_http { status = 400; body = Some body; headers; _ }) ->
          let details, subreason =
            E.map_transport_http ~status:400
              ~headers:(Option.value headers ~default:[])
              ~body ()
          in
          subreason = expected_subreason
          && (match details with
              | E.Err_invalid_request message -> message = payload
              | _ -> false)
      | _ -> false)
    [
      ( "{\"type\":\"invalid_request_error\",\
         \"message\":\"Model does not support image inputs\"}",
        None );
      ( "{\"type\":\"invalid_request_error\",\
         \"code\":\"unsupported_value\",\"param\":\"reasoning.effort\",\
         \"message\":\"Unsupported value for reasoning.effort\"}",
        Some E.Unsupported_value );
    ]

let probe_wrapped_context_length_status () =
  List.for_all
    (fun status ->
      let payload =
        Printf.sprintf
          "{\"type\":\"error\",\"status\":%d,\"error\":{\
           \"code\":\"context_length_exceeded\"}}"
          status
      in
      match wrapped payload with
      | Some error ->
          let details, _ = E.map_api_error error in
          (details = E.Err_context_window_exceeded) = (status = 400)
          && (E.retry_delay_ms details ~retry_count:1
                ~server_retry_after_ms:None
              <> None)
             = (status = 503)
      | None -> false)
    [ 400; 503 ]

let probe_wrapped_connection_limit () =
  let payload =
    "{\"type\":\"error\",\"status\":400,\"error\":{\
     \"type\":\"invalid_request_error\",\
     \"code\":\"websocket_connection_limit_reached\",\
     \"message\":\"Responses websocket connection limit reached \
     (60 minutes). Create a new websocket connection to continue.\"}}"
  in
  match wrapped payload with
  | Some (E.Retryable { message; retry_after_seconds }) ->
      message = W.websocket_connection_limit_reached_message
      && retry_after_seconds = None
  | _ -> false

let probe_wrapped_without_status () =
  let payload =
    "{\"type\":\"error\",\"error\":{\"type\":\"usage_limit_reached\",\
     \"message\":\"The usage limit has been reached\"},\
     \"headers\":{\"x-codex-primary-used-percent\":\"100.0\",\
     \"x-codex-primary-window-minutes\":15}}"
  in
  W.parse_wrapped_websocket_error_event payload <> None
  && wrapped payload = None

let probe_merge_request_headers () =
  let merged =
    W.merge_request_headers
      [ ("originator", "provider-originator"); ("x-priority", "provider") ]
      [ ("x-priority", "extra") ]
      [
        ("originator", "default-originator");
        ("x-priority", "default");
        ("x-default-only", "default-only");
      ]
  in
  header merged "originator" = Some "provider-originator"
  && header merged "x-priority" = Some "extra"
  && header merged "x-default-only" = Some "default-only"

let safety_for_event treatment event_json =
  match S.stream_event_of_json (json_of event_json) with
  | None -> None
  | Some ev ->
      (match ev.S.headers with
       | Some headers -> (
           match
             AE.safety_buffering_treatment_from_headers
               (S.json_headers_to_http_headers headers)
           with
           | Some updated ->
               treatment :=
                 { S.treatment_faster_model = updated.AE.faster_model }
           | None -> ())
       | None -> ());
      S.safety_buffering_event ev !treatment

let probe_safety_event_before_header () =
  let treatment = ref { S.treatment_faster_model = None } in
  safety_for_event treatment
    "{\"type\":\"codex.response.metadata\",\"headers\":{\
     \"x-codex-safety-buffering-enabled\":\"true\",\
     \"x-codex-safety-buffering-faster-model\":\"gpt-fast-header\"}}"
  = None
  &&
  match
    safety_for_event treatment
      "{\"type\":\"response.output_text.delta\",\"safety_buffering\":{\
       \"use_cases\":[\"cyber\"],\"reasons\":[\"user_risk\"],\
       \"retry_model\":\"gpt-fast-wire\"}}"
  with
  | Some buffering ->
      buffering
      = {
          S.use_cases = [ "cyber" ];
          reasons = [ "user_risk" ];
          show_buffering_ui = true;
          faster_model = Some "gpt-fast-wire";
        }
  | None -> false

let probe_safety_event_header_disables () =
  let treatment = ref { S.treatment_faster_model = None } in
  safety_for_event treatment
    "{\"type\":\"codex.response.metadata\",\"headers\":{\
     \"x-codex-safety-buffering-enabled\":\"false\",\
     \"x-codex-safety-buffering-faster-model\":\"gpt-fast-header\"}}"
  = None
  &&
  match
    safety_for_event treatment
      "{\"type\":\"response.output_text.delta\",\"safety_buffering\":{\
       \"use_cases\":[\"cyber\"],\"reasons\":[\"user_risk\"]}}"
  with
  | Some buffering ->
      buffering
      = {
          S.use_cases = [ "cyber" ];
          reasons = [ "user_risk" ];
          show_buffering_ui = true;
          faster_model = Some "gpt-fast-header";
        }
  | None -> false

(* ---------- realtime_call.rs ---------- *)

let probe_local_voice_redacts_offer () =
  let offer = "v=0\r\na=ice-pwd:synthetic-password\r\n" in
  let transport, captured =
    capturing_transport ~body:"v=0\r\n" ()
  in
  let client = call_client transport "https://example.com" in
  (* capturing transport returns raw SDP, not a Live answer *)
  match
    RC.realtime_call_create_local_voice client offer "thread" "model" []
  with
  | Ok _ -> false
  | Error _ -> (
      match !captured with
      | [ req ] ->
          req.cap_omit_from_logs
          && req.cap_url = "https://example.com/voice/connections"
          && (match req.cap_body with
              | Some body ->
                  (* wire body unchanged: offer present on the wire,
                     omitted only from log/debug shape *)
                  contains body "synthetic-password"
                  && json_of body
                     = J.obj
                         [
                           ( "app",
                             J.obj
                               [
                                 ("product", J.str "codex");
                                 ("execution_variant", J.str "local");
                                 ("thread_id", J.str "thread");
                                 ("model", J.str "model");
                               ] );
                           ( "transport",
                             J.obj
                               [
                                 ("type", J.str "webrtc");
                                 ("sdp", J.str offer);
                               ] );
                         ]
              | None -> false)
      | _ -> false)

let probe_local_voice_timeout_one_post () =
  (* Deadline enforcement is the transport seam; pin the
     20s timeout, single POST (no replay), and wording. *)
  let calls = ref 0 in
  let captured = ref [] in
  let transport : B.transport =
    {
      B.execute =
        (fun req ->
          incr calls;
          captured := req.B.timeout_ms :: !captured;
          Error B.Timeout);
      stream =
        (fun _ ~deadline_ms:_ -> Error (B.Build_error "stream should not run"));
      without_request_logging = false;
    }
  in
  let client =
    RC.realtime_call_client_new ~sleep_ms:no_sleep transport
      (provider ~max_attempts:0L "https://example.com")
      bearer_auth
  in
  match
    RC.realtime_call_create_local_voice client "offer" "thread" "model" []
  with
  | Error err ->
      B.api_error_to_string err
      = "stream error: Voice call activation timed out"
      && !calls = 1 && !captured = [ Some 20_000L ]
  | Ok _ -> false

let probe_local_voice_requires_live_id () =
  let transport_json = "{\"type\":\"webrtc\",\"sdp\":\"v=answer\"}" in
  List.for_all
    (fun answer ->
      match RC.decode_local_voice_answer answer with
      | Error _ -> true
      | Ok _ -> false)
    [
      Printf.sprintf "{\"session\":{\"id\":\"live_nested\"},\"transport\":%s}"
        transport_json;
      Printf.sprintf "{\"call_id\":\"rtc_old\",\"transport\":%s}"
        transport_json;
      Printf.sprintf "{\"call_id\":\"live_\",\"transport\":%s}" transport_json;
      Printf.sprintf "{\"call_id\":\"live_a/b\",\"transport\":%s}"
        transport_json;
      "{\"call_id\":\"live_a\",\"transport\":{\"type\":\"ws\",\
       \"sdp\":\"v=answer\"}}";
      "{\"call_id\":\"live_a\",\"transport\":{\"type\":\"webrtc\",\
       \"sdp\":\" \"}}";
    ]

let probe_call_creation_keeps_offer_out_of_logs () =
  (* Tracing capture is the implementation-detail arm; pin the
     without-request-logging session seam both transports ride. *)
  let transport, captured =
    capturing_transport
      ~headers:[ ("location", "/realtime/calls/rtc_private") ]
      ~body:"v=answer" ()
  in
  let client =
    call_client transport "https://example.com/backend-api"
  in
  client.RC.call_session.B.transport.B.without_request_logging
  &&
  match
    RC.realtime_call_create_with_session client "private_offer"
      (session_config RT.V1 "session")
  with
  | Ok response ->
      response.RT.call_id = "rtc_private"
      && (match !captured with [ _ ] -> true | _ -> false)
  | Error _ -> false

let probe_sends_sdp_raw () =
  let transport, captured =
    capturing_transport
      ~headers:[ ("location", "/v1/realtime/calls/rtc_test") ]
      ~body:"v=0\r\n" ()
  in
  let client = call_client transport "https://api.openai.com/v1" in
  match RC.realtime_call_create client "v=offer\r\n" with
  | Ok response ->
      response = { RT.sdp = "v=0\r\n"; call_id = "rtc_test" }
      && (match !captured with
          | [ req ] ->
              req.cap_meth = "POST"
              && req.cap_url = "https://api.openai.com/v1/realtime/calls"
              && header req.cap_headers "content-type"
                 = Some "application/sdp"
              && header req.cap_headers "authorization"
                 = Some "Bearer <redacted>"
              && req.cap_body = Some "v=offer\r\n"
          | _ -> false)
  | Error _ -> false

let probe_extracts_backend_location () =
  let transport, captured =
    capturing_transport
      ~headers:
        [ ("location", "/v1/realtime/calls/calls/rtc_backend_test") ]
      ~body:"v=0\r\n" ()
  in
  let client =
    call_client transport "https://chatgpt.com/backend-api/codex"
  in
  match RC.realtime_call_create client "v=offer\r\n" with
  | Ok response ->
      response = { RT.sdp = "v=0\r\n"; call_id = "rtc_backend_test" }
      && (match !captured with
          | [ req ] ->
              req.cap_meth = "POST"
              && req.cap_url
                 = "https://chatgpt.com/backend-api/codex/realtime/calls"
              && req.cap_body = Some "v=offer\r\n"
          | _ -> false)
  | Error _ -> false

let session_json_without_id config =
  match RT.session_update_session_json config with
  | J.Obj fields -> J.obj (List.remove_assoc "id" fields)
  | other -> other

let probe_sends_api_multipart () =
  let transport, captured =
    capturing_transport
      ~headers:[ ("location", "/v1/realtime/calls/rtc_test") ]
      ~body:"v=0\r\n" ()
  in
  let client = call_client transport "https://api.openai.com/v1" in
  match
    RC.realtime_call_create_with_session client "v=offer\r\n"
      (session_config RT.V1 "sess-api")
  with
  | Ok response ->
      response = { RT.sdp = "v=0\r\n"; call_id = "rtc_test" }
      && (match !captured with
          | [ req ] ->
              let session =
                J.to_string
                  (session_json_without_id (session_config RT.V1 "sess-api"))
              in
              req.cap_meth = "POST"
              && req.cap_url
                 = "https://api.openai.com/v1/realtime/calls?intent=quicksilver&architecture=avas"
              && header req.cap_headers "content-type"
                 = Some RT.multipart_content_type
              && req.cap_body
                 = Some
                     (Printf.sprintf
                        "--codex-realtime-call-boundary\r\n\
                         Content-Disposition: form-data; name=\"sdp\"\r\n\
                         Content-Type: application/sdp\r\n\r\n\
                         v=offer\r\n\r\n\
                         --codex-realtime-call-boundary\r\n\
                         Content-Disposition: form-data; name=\"session\"\r\n\
                         Content-Type: application/json\r\n\r\n\
                         %s\r\n\
                         --codex-realtime-call-boundary--\r\n"
                        session)
          | _ -> false)
  | Error _ -> false

let probe_sends_frameless_live () =
  let transport, captured =
    capturing_transport
      ~headers:[ ("location", "/v1/live/rtc_frameless") ]
      ~body:"v=0\r\n" ()
  in
  let client = call_client transport "https://api.openai.com/v1" in
  match
    RC.realtime_call_create_with_session client "v=offer\r\n"
      (session_config RT.Frameless_bidi "sess-api")
  with
  | Ok response ->
      response.RT.call_id = "rtc_frameless"
      && (match !captured with
          | [ req ] ->
              req.cap_meth = "POST"
              && req.cap_url = "https://api.openai.com/v1/live"
              && (match req.cap_body with
                  | Some body ->
                      contains body "\"model\":\"gpt-realtime\""
                      && contains body "\"delegation\":{\"type\":\"client\"}"
                      && not (contains body "\"id\":\"sess-api\"")
                      && (let line =
                            List.find_opt
                              (fun l ->
                                String.length l > 0 && l.[0] = '{')
                              (String.split_on_char '\n' body)
                          in
                          match line with
                          | Some line ->
                              let session = json_of (String.trim line) in
                              (match J.get "audio" session with
                               | Some audio -> J.get "output" audio = None
                               | None -> true)
                          | None -> false)
                  | None -> false)
          | _ -> false)
  | Error _ -> false

let probe_sends_avas_query () =
  let transport, captured =
    capturing_transport
      ~headers:[ ("location", "/v1/realtime/calls/rtc_test") ]
      ~body:"v=0\r\n" ()
  in
  let client = call_client transport "https://api.openai.com/v1" in
  match
    RC.realtime_call_create_with_session_and_headers client "v=offer\r\n"
      (session_config RT.V1 "sess-api") []
  with
  | Ok response ->
      response = { RT.sdp = "v=0\r\n"; call_id = "rtc_test" }
      && (match !captured with
          | [ req ] ->
              req.cap_meth = "POST"
              && req.cap_url
                 = "https://api.openai.com/v1/realtime/calls?intent=quicksilver&architecture=avas"
          | _ -> false)
  | Error _ -> false

let probe_rejects_v2_before_sending () =
  let transport, captured =
    capturing_transport
      ~headers:[ ("location", "/v1/realtime/calls/rtc_test") ]
      ~body:"v=0\r\n" ()
  in
  let client = call_client transport "https://api.openai.com/v1" in
  match
    RC.realtime_call_create_with_session client "v=offer\r\n"
      (session_config RT.Realtime_v2 "sess-api")
  with
  | Error err ->
      B.api_error_to_string err
      = "invalid request: AVAS realtime calls require realtime v1 or v3"
      && !captured = []
  | Ok _ -> false

let probe_sends_backend_json () =
  let transport, captured =
    capturing_transport
      ~headers:[ ("location", "/v1/realtime/calls/rtc_test") ]
      ~body:"v=0\r\n" ()
  in
  let client =
    call_client transport "https://chatgpt.com/backend-api/codex"
  in
  match
    RC.realtime_call_create_with_session client "v=offer\r\n"
      (session_config RT.V1 "sess-backend")
  with
  | Ok response ->
      response = { RT.sdp = "v=0\r\n"; call_id = "rtc_test" }
      && (match !captured with
          | [ req ] ->
              req.cap_meth = "POST"
              && req.cap_url
                 = "https://chatgpt.com/backend-api/codex/realtime/calls?intent=quicksilver&architecture=avas"
              && req.cap_body_json
                 = Some
                     (J.obj
                        [
                          ("sdp", J.str "v=offer\r\n");
                          ( "session",
                            session_json_without_id
                              (session_config RT.V1 "sess-backend") );
                        ])
          | _ -> false)
  | Error _ -> false

let probe_sends_backend_frameless () =
  let transport, captured =
    capturing_transport
      ~headers:[ ("location", "/v1/live/rtc_backend_frameless") ]
      ~body:"v=0\r\n" ()
  in
  let client =
    call_client transport "https://chatgpt.com/backend-api/codex"
  in
  let config =
    {
      (session_config RT.Frameless_bidi "sess-backend") with
      RT.initial_items =
        [
          ("Remember this.", RT.Developer_role);
          ("Understood.", RT.Assistant_role);
        ];
    }
  in
  match RC.realtime_call_create_with_session client "v=offer\r\n" config with
  | Ok response ->
      response.RT.call_id = "rtc_backend_frameless"
      && (match !captured with
          | [ req ] ->
              req.cap_meth = "POST"
              && req.cap_url
                 = "https://chatgpt.com/backend-api/codex/realtime/calls?intent=quicksilver&architecture=avas"
              && (match req.cap_body_json with
                  | Some body -> (
                      match J.get "session" body with
                      | Some session ->
                          (match J.get "delegation" session with
                           | Some delegation ->
                               J.get_string "type" delegation = Some "client"
                           | None -> false)
                          && J.get "id" session = None
                          && (match J.get "audio" session with
                              | Some audio -> J.get "output" audio = None
                              | None -> true)
                          && J.get "initial_items" session
                             = Some
                                 (json_of
                                    "[{\"type\":\"message\",\
                                     \"role\":\"developer\",\"content\":[{\
                                     \"type\":\"input_text\",\
                                     \"text\":\"Remember this.\"}]},\
                                     {\"type\":\"message\",\
                                     \"role\":\"assistant\",\"content\":[{\
                                     \"type\":\"output_text\",\
                                     \"text\":\"Understood.\"}]}]")
                      | None -> false)
                  | None -> false)
          | _ -> false)
  | Error _ -> false

let probe_errors_missing_location () =
  let transport, _ = capturing_transport ~body:"v=0\r\n" () in
  let client = call_client transport "https://api.openai.com/v1" in
  match RC.realtime_call_create client "v=offer\r\n" with
  | Error err ->
      B.api_error_to_string err
      = "stream error: realtime call response missing Location"
  | Ok _ -> false

let probe_rejects_location_without_id () =
  match
    RC.decode_call_id_from_location
      [ ("location", "/v1/realtime/calls") ]
  with
  | Error err ->
      B.api_error_to_string err
      = "stream error: realtime call Location does not contain a call id"
  | Ok _ -> false

let probe_accepts_uuid_location () =
  RC.decode_call_id_from_location
    [
      ( "location",
        "/v1/realtime/calls/019eb97d-8e9a-7ff3-94b0-ea019babd5d7" );
    ]
  = Ok "019eb97d-8e9a-7ff3-94b0-ea019babd5d7"

(* ---------- engine_timing.rs ---------- *)

let completed_path total generation =
  Printf.sprintf
    "{\"scope\":\"response\",\"num_engine_calls\":1,\
     \"engine_iapi_total_ms\":%s,\"sampling_and_stream_total_ms\":%s}"
    total generation

let pre_visible_summary =
  "{\"version\":1,\"complete\":true,\
   \"boundary\":\"first_output_text_or_refusal\",\"num_engine_calls\":1,\
   \"engine_service_ttft_ms\":100.0,\"engine_service_sampling_ms\":700.0}"

let timing_of text = S.parse_engine_timing (json_of text)

let probe_timing_accepts_zero () =
  let value =
    Printf.sprintf "{\"response_id\":\"resp-1\",\"critical_path\":%s}"
      (completed_path "7690.0" "6757.0")
  in
  (match timing_of value with
   | Some timing ->
       timing.S.timing_response_id = "resp-1"
       && timing.S.timing_completed
          = Some { S.ttft_ms = 933.0; generation_ms = 6757.0 }
       && timing.S.timing_pre_visible = None
   | None -> false)
  &&
  let zero =
    Printf.sprintf "{\"response_id\":\"resp-1\",\"critical_path\":%s}"
      (completed_path "0" "0")
  in
  match timing_of zero with
  | Some timing ->
      timing.S.timing_completed
      = Some { S.ttft_ms = 0.0; generation_ms = 0.0 }
  | None -> false

let probe_timing_rejects_invalid () =
  List.for_all
    (fun critical_path ->
      timing_of
        (Printf.sprintf "{\"response_id\":\"resp-1\",\"critical_path\":%s}"
           critical_path)
      = None)
    [
      "{\"scope\":\"logical_turn\",\"num_engine_calls\":1,\
       \"engine_iapi_total_ms\":100,\"sampling_and_stream_total_ms\":70}";
      "{\"scope\":\"response\",\"num_engine_calls\":2,\
       \"engine_iapi_total_ms\":100,\"sampling_and_stream_total_ms\":70}";
      "{\"scope\":\"response\",\"num_engine_calls\":1,\
       \"engine_iapi_total_ms\":null,\"sampling_and_stream_total_ms\":70}";
      "{\"scope\":\"response\",\"num_engine_calls\":1,\
       \"engine_iapi_total_ms\":-1,\"sampling_and_stream_total_ms\":70}";
      "{\"scope\":\"response\",\"num_engine_calls\":1,\
       \"engine_iapi_total_ms\":100,\"sampling_and_stream_total_ms\":101}";
      "{\"scope\":\"response\",\"num_engine_calls\":1,\
       \"engine_iapi_total_ms\":100,\"sampling_and_stream_total_ms\":\"70\"}";
      "{\"scope\":\"response\",\"num_engine_calls\":1,\
       \"engine_iapi_total_ms\":100,\"sampling_and_stream_total_ms\":null}";
      "{\"scope\":\"response\",\"num_engine_calls\":1,\
       \"engine_iapi_total_ms\":100,\"sampling_and_stream_total_ms\":-1}";
      "{\"scope\":\"response\",\"num_engine_calls\":1,\
       \"engine_iapi_total_ms\":1e300,\"sampling_and_stream_total_ms\":70}";
      "{\"scope\":\"response\",\"num_engine_calls\":0,\
       \"engine_iapi_total_ms\":100,\"sampling_and_stream_total_ms\":70}";
    ]

let probe_timing_sideband_both_scopes () =
  let event_json =
    Printf.sprintf
      "{\"type\":\"responsesapi.websocket_timing\",\"timing_metrics\":{\
       \"response_id\":\"resp-1\",\"critical_path\":{\
       \"scope\":\"response\",\"num_engine_calls\":1,\
       \"engine_iapi_total_ms\":80.0,\"sampling_and_stream_total_ms\":60.0,\
       \"coverage\":\"missing_harness_boundary\"},\
       \"pre_visible_inference\":%s}}"
      pre_visible_summary
  in
  match S.stream_event_of_json (json_of event_json) with
  | None -> false
  | Some ev -> (
      match S.engine_timing ev with
      | None -> false
      | Some timing ->
          let tracker = S.create_engine_timing_tracker () in
          S.tracker_record_response tracker;
          S.tracker_record_timing tracker timing;
          match S.tracker_take_for_response tracker "resp-1" with
          | Some taken ->
              taken.S.timing_completed
              = Some { S.ttft_ms = 20.0; generation_ms = 60.0 }
              && taken.S.timing_pre_visible
                 = Some (json_of pre_visible_summary)
          | None -> false)

let probe_timing_correlates_one () =
  let timing : S.response_engine_timing =
    {
      S.timing_response_id = "resp-1";
      timing_completed = Some { S.ttft_ms = 17.0; generation_ms = 31.0 };
      timing_pre_visible = None;
    }
  in
  List.for_all
    (fun (responses, measurements, completed_id, expected) ->
      let tracker = S.create_engine_timing_tracker () in
      for _ = 1 to responses do
        S.tracker_record_response tracker
      done;
      for _ = 1 to measurements do
        S.tracker_record_timing tracker timing
      done;
      S.tracker_take_for_response tracker completed_id = expected
      && S.tracker_take_for_response tracker completed_id = None)
    [
      (1, 1, "resp-1", Some timing);
      (0, 1, "resp-1", None);
      (1, 0, "resp-1", None);
      (2, 1, "resp-1", None);
      (1, 2, "resp-1", None);
      (1, 1, "resp-2", None);
    ]

let probe_timing_scopes_independent () =
  let completed = completed_path "1000.0" "900.0" in
  let multiple_calls =
    "{\"version\":1,\"complete\":true,\
     \"boundary\":\"first_output_text_or_refusal\",\"num_engine_calls\":2,\
     \"engine_service_ttft_ms\":100.0,\"engine_service_sampling_ms\":700.0}"
  in
  List.for_all
    (fun (complete_path, summary, has_completed, expected_calls) ->
      let input =
        Printf.sprintf
          "{\"response_id\":\"resp-1\",\"critical_path\":%s,\
           \"pre_visible_inference\":%s}"
          complete_path summary
      in
      match timing_of input with
      | Some timing ->
          (timing.S.timing_completed
           = if has_completed then
               Some { S.ttft_ms = 100.0; generation_ms = 900.0 }
             else None)
          && (match (timing.S.timing_pre_visible, expected_calls) with
              | None, None -> true
              | Some pre, Some calls ->
                  J.get_int "num_engine_calls" pre = Some calls
              | _ -> false)
      | None -> false)
    [
      (completed, "null", true, None);
      ("null", pre_visible_summary, false, Some 1);
      (completed_path "20.0" "80.0", pre_visible_summary, false, Some 1);
      (completed, pre_visible_summary, true, Some 1);
      ( "{\"scope\":\"response\",\"num_engine_calls\":2}",
        multiple_calls, false, Some 2 );
      (completed, "{\"version\":2}", true, None);
    ]

let probe_timing_correlates_scopes () =
  let completed =
    timing_of
      (Printf.sprintf "{\"response_id\":\"resp-1\",\"critical_path\":%s}"
         (completed_path "1000" "900"))
  in
  let pre_visible =
    timing_of
      (Printf.sprintf
         "{\"response_id\":\"resp-1\",\"pre_visible_inference\":%s}"
         pre_visible_summary)
  in
  match (completed, pre_visible) with
  | Some completed, Some pre_visible ->
      let both =
        { completed with S.timing_pre_visible = pre_visible.S.timing_pre_visible }
      in
      let mismatched = { pre_visible with S.timing_response_id = "resp-2" } in
      List.for_all
        (fun (events, expected) ->
          let tracker = S.create_engine_timing_tracker () in
          S.tracker_record_response tracker;
          List.iter (S.tracker_record_timing tracker) events;
          S.tracker_take_for_response tracker "resp-1" = Some expected)
        [
          ([ pre_visible; completed ], both);
          ([ completed; pre_visible ], both);
          ([ pre_visible ], pre_visible);
          ([ completed; mismatched ], completed);
          ([ completed; pre_visible; pre_visible ], completed);
        ]
  | _ -> false

let probe_timing_rejects_pre_visible () =
  List.for_all
    (fun summary ->
      timing_of
        (Printf.sprintf
           "{\"response_id\":\"resp-1\",\"pre_visible_inference\":%s}" summary)
      = None)
    [
      "{\"version\":2,\"complete\":true,\
       \"boundary\":\"first_output_text_or_refusal\",\"num_engine_calls\":1,\
       \"engine_service_ttft_ms\":100.0,\"engine_service_sampling_ms\":700.0}";
      "{\"version\":1,\"complete\":true,\"boundary\":\"unknown\",\
       \"num_engine_calls\":1,\"engine_service_ttft_ms\":100.0,\
       \"engine_service_sampling_ms\":700.0}";
      "{\"version\":1,\"complete\":true,\
       \"boundary\":\"first_output_text_or_refusal\",\"num_engine_calls\":0,\
       \"engine_service_ttft_ms\":100.0,\"engine_service_sampling_ms\":700.0}";
      "{\"version\":1,\"complete\":true,\
       \"boundary\":\"first_output_text_or_refusal\",\"num_engine_calls\":1,\
       \"engine_service_ttft_ms\":-1,\"engine_service_sampling_ms\":700.0}";
      "{\"version\":1,\"complete\":true,\
       \"boundary\":\"first_output_text_or_refusal\",\"num_engine_calls\":1,\
       \"engine_service_ttft_ms\":100.0,\"engine_service_sampling_ms\":null}";
    ]
  && List.for_all
       (fun id ->
         timing_of
           (Printf.sprintf
              "{\"response_id\":%s,\"pre_visible_inference\":%s}" id
              pre_visible_summary)
         = None)
       [ "null"; "\"\"" ]

let probe_timing_incomplete_coverage () =
  let summary =
    "{\"version\":1,\"complete\":false,\"boundary\":\"response_end\",\
     \"num_engine_calls\":1,\"engine_service_ttft_ms\":null,\
     \"engine_service_sampling_ms\":700.0}"
  in
  match
    timing_of
      (Printf.sprintf
         "{\"response_id\":\"resp-1\",\"pre_visible_inference\":%s}" summary)
  with
  | Some timing ->
      timing.S.timing_completed = None
      && timing.S.timing_pre_visible = Some (json_of summary)
  | None -> false

(* ---------- endpoint/models.rs ---------- *)

let probe_catalog_url_encodes () =
  let prov =
    provider
      ~query_params:[ ("api-version", "2026 09") ]
      "https://gateway.example/v1"
  in
  B.models_catalog_request_url prov
    "https://catalog.example/codex/models?deployment=one" "1.2.3"
  = Ok
      "https://catalog.example/codex/models?deployment=one&api-version=2026+09&client_version=1.2.3"

let probe_catalog_url_rejects_relative () =
  let prov = provider "https://gateway.example/v1" in
  List.for_all
    (fun catalog_url ->
      match B.models_catalog_request_url prov catalog_url "1.2.3" with
      | Error (B.Invalid_request _) -> true
      | _ -> false)
    [ "/codex/models"; "codex/models" ]

let probe_models_body_limit_auth_retry () =
  let transport, captured =
    capturing_transport ~body:"{\"models\":[]}" ()
  in
  let limits = ref [] in
  let auth : B.auth_provider =
    {
      B.add_auth_headers =
        (fun headers ->
          Ok (B.headers_insert headers "authorization" "Bearer <redacted>"));
      apply_auth_headers = None;
      apply_auth =
        Some
          (fun req ->
            limits := req.B.response_body_limit_bytes :: !limits;
            if List.length !limits = 1 then
              Error (B.Auth_transient "retry authentication")
            else
              Ok
                {
                  req with
                  B.headers =
                    B.headers_insert req.B.headers "authorization"
                      "Bearer <redacted>";
                });
      refresh_after_unauthorized = (fun _ -> false);
    }
  in
  let prov = provider ~max_attempts:2L "https://example.com/api/codex" in
  let request_url = B.models_request_url prov "0.99.0" in
  let client = B.models_client_new ~sleep_ms:no_sleep transport prov auth in
  match B.models_list_models client request_url [] (Some 64) with
  | Error _ -> false
  | Ok _ -> (
      let first_ok =
        match !captured with
        | [ req ] ->
            req.cap_limit = Some 64 && req.cap_url = request_url
            && header req.cap_headers "authorization"
               = Some "Bearer <redacted>"
        | _ -> false
      in
      first_ok
      &&
      match B.models_list_models client request_url [] None with
      | Ok (models, _) ->
          models = []
          && (match !captured with
              | req :: _ -> req.cap_limit = None
              | [] -> false)
          && List.rev !limits = [ Some 64; Some 64; None ]
      | Error _ -> false)

let models_client_with_body ?etag body =
  let headers =
    match etag with Some etag -> [ ("etag", etag) ] | None -> []
  in
  let transport, captured = capturing_transport ~headers ~body () in
  let prov = provider "https://example.com/api/codex" in
  let client =
    B.models_client_new ~sleep_ms:no_sleep transport prov B.dummy_auth
  in
  (client, prov, captured)

let probe_models_appends_client_version () =
  let client, prov, captured = models_client_with_body "{\"models\":[]}" in
  let request_url = B.models_request_url prov "0.99.0" in
  match B.models_list_models client request_url [] None with
  | Ok (models, _) ->
      models = []
      && (match !captured with
          | [ req ] ->
              req.cap_url
              = "https://example.com/api/codex/models?client_version=0.99.0"
          | _ -> false)
  | Error _ -> false

let probe_models_parses_response () =
  let body =
    "{\"models\":[{\"slug\":\"gpt-test\",\"display_name\":\"gpt-test\",\
     \"description\":\"desc\",\"default_reasoning_level\":\"medium\",\
     \"supported_reasoning_levels\":[{\"effort\":\"low\",\
     \"description\":\"low\"},{\"effort\":\"medium\",\
     \"description\":\"medium\"},{\"effort\":\"high\",\
     \"description\":\"high\"}],\"shell_type\":\"shell_command\",\
     \"visibility\":\"list\",\"minimal_client_version\":[0,99,0],\
     \"supported_in_api\":true,\"priority\":1,\"upgrade\":null,\
     \"support_verbosity\":false,\"default_verbosity\":null,\
     \"apply_patch_tool_type\":null,\"truncation_policy\":{\
     \"mode\":\"bytes\",\"limit\":10000},\
     \"supports_image_detail_original\":false,\
     \"context_window\":272000,\"experimental_supported_tools\":[]}]}"
  in
  let client, prov, _ = models_client_with_body body in
  let request_url = B.models_request_url prov "0.99.0" in
  match B.models_list_models client request_url [] None with
  | Ok ([ model ], _) ->
      J.get_string "slug" model = Some "gpt-test"
      && J.get_bool "supported_in_api" model = Some true
      && J.get_int "priority" model = Some 1
  | _ -> false

let probe_models_etag () =
  let client, prov, _ =
    models_client_with_body ~etag:"\"abc\"" "{\"models\":[]}"
  in
  let request_url = B.models_request_url prov "0.1.0" in
  match B.models_list_models client request_url [] None with
  | Ok (models, etag) -> models = [] && etag = Some "\"abc\""
  | Error _ -> false

(* ---------- endpoint/images.rs ---------- *)

let image_response_body =
  "{\"created\":1778832973,\"background\":\"opaque\",\
   \"data\":[{\"b64_json\":\"REDACT\"}],\"output_format\":\"png\",\
   \"quality\":\"future-quality\",\"size\":\"1024x1536\",\
   \"usage\":{\"input_tokens\":1474,\"input_tokens_details\":{\
   \"image_tokens\":1457,\"text_tokens\":17},\"output_tokens\":1372,\
   \"output_tokens_details\":{\"image_tokens\":1372,\"text_tokens\":0},\
   \"total_tokens\":2846}}"

let expected_image_response : AE.image_response =
  {
    AE.created = 1778832973L;
    data =
      [ { AE.b64_json = "REDACT"; generation_id = None; image_metadata = [] } ];
    background = Some AE.Opaque;
    size = Some "1024x1536";
  }

let images_client ?(headers = []) body =
  let transport, captured = capturing_transport ~headers ~body () in
  let client =
    B.images_client_new ~sleep_ms:no_sleep transport
      (provider "https://example.com/api/codex")
      B.dummy_auth
  in
  (client, captured)

let generation_request : AE.image_generation_request =
  {
    AE.prompt = "a red fox in a field";
    output_gif = None;
    background = Some AE.Opaque;
    model = "gpt-image-1.5";
    n = None;
    quality = Some AE.Medium;
    size = Some "1024x1536";
  }

let probe_images_generate () =
  let client, captured =
    images_client
      ~headers:
        [
          ("x-codex-imagegen-request-id", "req-imagegen-123");
          ("x-request-id", "req-outer-456");
        ]
      image_response_body
  in
  match B.images_generate client generation_request [] with
  | Ok (response, imagegen_request_id) ->
      response = expected_image_response
      && imagegen_request_id = Some "req-imagegen-123"
      && (match !captured with
          | [ req ] ->
              req.cap_url
              = "https://example.com/api/codex/images/generations"
              && req.cap_body_json
                 = Some
                     (json_of
                        "{\"prompt\":\"a red fox in a field\",\
                         \"background\":\"opaque\",\
                         \"model\":\"gpt-image-1.5\",\"quality\":\"medium\",\
                         \"size\":\"1024x1536\"}")
          | _ -> false)
  | Error _ -> false

let probe_images_preserves_metadata () =
  let oversized = String.make (1024 * 1024) 'x' in
  let body =
    Printf.sprintf
      "{\"created\":1,\"data\":[\
       {\"b64_json\":\"first\",\"generation_id\":\"gen-first\",\
       \"image_metadata\":{\"entries\":[{\"name\":\"first\",\"value\":1.5}]}},\
       {\"b64_json\":\"second\",\"generation_id\":\"gen-second\",\
       \"image_metadata\":{\"futureKey\":{\"zero\":0,\"disabled\":false,\
       \"nestedKeys\":[null,\"x\"]}}},\
       {\"b64_json\":\"legacy\"},\
       {\"b64_json\":\"empty\",\"image_metadata\":{}},\
       {\"b64_json\":\"null\",\"image_metadata\":null},\
       {\"b64_json\":\"list\",\"image_metadata\":[]},\
       {\"b64_json\":\"scalar\",\"image_metadata\":0},\
       {\"b64_json\":\"oversized\",\"image_metadata\":{\"value\":\"%s\"}}]}"
      oversized
  in
  let client, _ = images_client body in
  let request =
    {
      generation_request with
      AE.prompt = "test";
      background = None;
      model = "gpt-image-2";
      quality = None;
      size = None;
    }
  in
  match B.images_generate client request [] with
  | Ok (response, _) ->
      List.length response.AE.data = 8
      && (match response.AE.data with
          | first :: second :: rest ->
              first.AE.generation_id = Some "gen-first"
              && second.AE.generation_id = Some "gen-second"
              && J.obj first.AE.image_metadata
                 = json_of "{\"entries\":[{\"name\":\"first\",\"value\":1.5}]}"
              && J.obj second.AE.image_metadata
                 = json_of
                     "{\"futureKey\":{\"zero\":0,\"disabled\":false,\
                      \"nestedKeys\":[null,\"x\"]}}"
              && List.map (fun d -> d.AE.b64_json) rest
                 = [ "legacy"; "empty"; "null"; "list"; "scalar"; "oversized" ]
              && List.for_all (fun d -> d.AE.image_metadata = []) rest
          | _ -> false)
  | Error _ -> false

let probe_images_deeply_nested_metadata () =
  List.for_all
    (fun (depth, keep_metadata) ->
      let nested =
        String.concat ""
          (List.init depth (fun _ -> "{\"child\":"))
        ^ "null"
        ^ String.make depth '}'
      in
      let body =
        Printf.sprintf
          "{\"created\":1,\"data\":[\
           {\"image_metadata\":{\"nested\":%s},\"b64_json\":\"first\",\
           \"generation_id\":\"gen-first\"},\
           {\"b64_json\":\"second\",\"image_metadata\":{\"value\":1}}]}"
          nested
      in
      match AE.image_response_of_body body with
      | Ok response -> (
          match response.AE.data with
          | [ first; second ] ->
              first.AE.b64_json = "first"
              && first.AE.generation_id = Some "gen-first"
              && List.mem_assoc "nested" first.AE.image_metadata
                 = keep_metadata
              && second.AE.b64_json = "second"
              && List.assoc_opt "value" second.AE.image_metadata
                 = Some (J.int 1)
          | _ -> false)
      | Error _ -> false)
    [ (23, true); (24, false); (120, false); (512, false) ]

let probe_images_edit () =
  let client, captured = images_client image_response_body in
  let request : AE.image_edit_request =
    {
      AE.edit_images =
        [
          AE.Image_inline "data:image/png;base64,Zm9v";
          AE.Image_file "file-image";
        ];
      edit_prompt = "add a red hat";
      edit_output_gif = None;
      edit_background = None;
      edit_model = "gpt-image-1.5";
      edit_n = None;
      edit_quality = None;
      edit_size = None;
    }
  in
  match
    B.images_edit client (AE.image_edit_request_to_json request) []
  with
  | Ok (response, imagegen_request_id) ->
      response = expected_image_response && imagegen_request_id = None
      && (match !captured with
          | [ req ] ->
              req.cap_url = "https://example.com/api/codex/images/edits"
              && req.cap_body_json
                 = Some
                     (json_of
                        "{\"images\":[{\"image_url\":\
                         \"data:image/png;base64,Zm9v\"},\
                         {\"file_id\":\"file-image\"}],\
                         \"prompt\":\"add a red hat\",\
                         \"model\":\"gpt-image-1.5\"}")
          | _ -> false)
  | Error _ -> false

let probe_images_requires_data () =
  let client, _ = images_client "{\"created\":1778832973}" in
  let request =
    {
      generation_request with
      AE.background = None;
      quality = None;
      size = None;
    }
  in
  match B.images_generate client request [] with
  | Error err -> (
      let error, _ = B.image_request_error_into_parts err in
      match error with
      | B.Stream message ->
          let prefix =
            "failed to decode image generation response: missing field `data`"
          in
          String.length message >= String.length prefix
          && String.sub message 0 (String.length prefix) = prefix
      | _ -> false)
  | Ok _ -> false

let probes =
  [
    ( "cyber_fallback_rejects_unbound_wrapped_errors_on_reused_sockets",
      safe probe_cyber_fallback_reused );
    ( "direct_serialization_preserves_websocket_request_payload",
      safe probe_direct_serialization );
    ( "parse_wrapped_websocket_error_event_maps_to_transport_http",
      safe probe_wrapped_maps_transport_http );
    ( "wrapped_websocket_retry_after_uses_http_header_validation",
      safe probe_wrapped_retry_after_validation );
    ( "wrapped_websocket_usage_limit_preserves_optional_window",
      safe probe_wrapped_usage_limit_window );
    ( "parse_wrapped_websocket_error_event_ignores_non_error_payloads",
      safe probe_wrapped_ignores_non_error );
    ( "parse_wrapped_websocket_error_event_with_status_maps_invalid_request",
      safe probe_wrapped_invalid_request );
    ( "wrapped_context_length_error_respects_http_status",
      safe probe_wrapped_context_length_status );
    ( "parse_wrapped_websocket_error_event_with_connection_limit_maps_retryable",
      safe probe_wrapped_connection_limit );
    ( "parse_wrapped_websocket_error_event_without_status_is_not_mapped",
      safe probe_wrapped_without_status );
    ( "merge_request_headers_matches_http_precedence",
      safe probe_merge_request_headers );
    ( "websocket_safety_buffering_uses_event_before_header_fallback",
      safe probe_safety_event_before_header );
    ( "websocket_safety_buffering_event_controls_visibility_when_header_disables_it",
      safe probe_safety_event_header_disables );
    ( "local_voice_redacts_the_offer_without_changing_the_wire_request",
      safe probe_local_voice_redacts_offer );
    ( "local_voice_times_out_after_one_post_when_the_answer_stalls",
      safe probe_local_voice_timeout_one_post );
    ( "local_voice_requires_a_live_id_and_webrtc_answer",
      safe probe_local_voice_requires_live_id );
    ( "call_creation_keeps_offer_and_location_out_of_http_logs",
      safe probe_call_creation_keeps_offer_out_of_logs );
    ("sends_sdp_offer_as_raw_body", safe probe_sends_sdp_raw);
    ( "extracts_call_id_from_forwarded_backend_location",
      safe probe_extracts_backend_location );
    ("sends_api_session_call_as_multipart_body", safe probe_sends_api_multipart);
    ( "sends_frameless_session_call_to_live_without_legacy_query_params",
      safe probe_sends_frameless_live );
    ("sends_session_call_with_avas_query_params", safe probe_sends_avas_query);
    ( "rejects_v2_session_call_before_sending_request",
      safe probe_rejects_v2_before_sending );
    ("sends_backend_session_call_as_json_body", safe probe_sends_backend_json);
    ( "sends_backend_frameless_session_call_to_realtime_calls",
      safe probe_sends_backend_frameless );
    ("errors_when_location_is_missing", safe probe_errors_missing_location);
    ("rejects_location_without_call_id", safe probe_rejects_location_without_id);
    ("accepts_uuid_call_id_from_location", safe probe_accepts_uuid_location);
    ( "accepts_response_scoped_single_call_and_preserves_zero",
      safe probe_timing_accepts_zero );
    ( "rejects_incomplete_cumulative_multiple_and_invalid_measurements",
      safe probe_timing_rejects_invalid );
    ( "timing_sideband_without_a_harness_boundary_preserves_both_scopes",
      safe probe_timing_sideband_both_scopes );
    ( "correlates_only_one_created_response_and_matching_measurement",
      safe probe_timing_correlates_one );
    ("timing_scopes_are_validated_independently", safe probe_timing_scopes_independent);
    ( "correlates_separate_timing_scopes_independently",
      safe probe_timing_correlates_scopes );
    ( "rejects_invalid_pre_visible_timing_or_response_id",
      safe probe_timing_rejects_pre_visible );
    ( "preserves_incomplete_pre_visible_response_end_coverage",
      safe probe_timing_incomplete_coverage );
    ( "catalog_request_url_preserves_routing_and_encodes_queries",
      safe probe_catalog_url_encodes );
    ( "catalog_request_url_rejects_relative_urls",
      safe probe_catalog_url_rejects_relative );
    ( "response_body_limit_survives_auth_retry_without_limiting_other_models_requests",
      safe probe_models_body_limit_auth_retry );
    ("appends_client_version_query", safe probe_models_appends_client_version);
    ("parses_models_response", safe probe_models_parses_response);
    ("list_models_includes_etag", safe probe_models_etag);
    ( "generate_posts_typed_request_and_parses_image_response",
      safe probe_images_generate );
    ( "preserves_optional_metadata_on_each_image",
      safe probe_images_preserves_metadata );
    ( "deeply_nested_metadata_does_not_drop_images",
      safe probe_images_deeply_nested_metadata );
    ( "edit_posts_typed_request_and_parses_image_response",
      safe probe_images_edit );
    ("image_response_requires_image_data", safe probe_images_requires_data);
  ]

let extra_probes =
  [
    ( "extra_fresh_socket_cyber_fallback_kept",
      safe (fun () ->
          let payload =
            "{\"type\":\"error\",\"status\":400,\"response_id\":\"b\",\
             \"error\":{\"code\":\"cyber_policy\",\
             \"codex_cyber_fallback\":\"daybreak_blue_v1\"}}"
          in
          match wrapped payload with
          | Some error -> (
              match
                W.bind_websocket_error error ~active:(Some "a") ~reused:false
              with
              | E.Cyber_policy { context; _ } -> context.E.fallback <> None
              | _ -> false)
          | None -> false) );
    ( "extra_request_country_tor_and_invalid",
      safe (fun () ->
          Resp.request_country_of_iso_code " t1 "
          = Ok (Resp.Country_known "T1")
          && (match Resp.request_country_of_iso_code "USA" with
              | Error _ -> true
              | Ok _ -> false)
          && (match Resp.request_country_of_iso_code "d1" with
              | Error _ -> true
              | Ok _ -> false)) );
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
