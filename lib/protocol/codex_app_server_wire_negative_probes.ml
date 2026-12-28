(* Protocol round 77: adversarial negative probes over the
   app-server wire codecs (app-server-protocol protocol/v2
   user_verification.rs / remote_control.rs / config.rs /
   realtime.rs / model_provider_error.rs structs:
   UserVerificationProof / VerifyResponse / EnrollResponse /
   StatusResponse / ErrorDetails, RemoteControlClientsListParams,
   ConfigReadParams, RequestHeader + BrowserUseRequirements,
   ThreadRealtimeStartTransport + the thread/realtime/start
   ClientRequest envelope, ModelProviderError). Primary
   occurrence census is complete; rounds 75-76 closed the
   JSON-RPC envelope and the v2 payload wire, but these
   hand-written decoders (round 11) were only exercised by
   positive surface semantics, so a forged wire was honoured:
   duplicate known fields first-spelling-won everywhere
   (serde derived structs error on duplicate fields, so a
   second credentialId / proof / error type / transport type
   / method spelling was silently dropped -- provenance
   forgery), the all-Option / all-default structs
   (ConfigReadParams, UserVerificationStatusResponse,
   BrowserUseRequirements) accepted non-object wires as
   all-absent (total decoder fail-open), BrowserUseRequirements
   kept wrong-typed Option<bool> / origin-policy / origins
   spellings verbatim and read a non-object extension as
   absent, the remote-control limit accepted values past
   u32, and the realtime ClientRequest accepted a null /
   bool / float / object request id (RequestId is untagged
   String | Integer) plus non-object params and duplicate
   transport / threadId spellings. Each probe is a wire that
   necessarily violates an upstream serde constraint (or a
   control pinning an upstream default / degradation) and
   asserts interception on the main decode path of each
   codec, plus the gate sub-path. Controls pin upstream
   semantics: no deny_unknown_fields on the response / params
   structs (unknown and duplicate-unknown fields ignored),
   Option fields absent or null are None, bool-default false
   is omitted (includeLayers, useVoiceBackendObserver), the
   internally tagged transport ignores variant-foreign
   fields, limit spans the full u32 range, and a null
   realtime transport is the Option degradation. Registered
   divergences, not probed as upstream-accept: the
   BrowserUseOriginPolicy inner fields and the realtime
   params fields beyond transport / threadId are carried
   verbatim (shape-checked only), and ClientRequest params
   for non-realtime methods stay an opaque Value as upstream
   JSONRPCRequest carries them. ococ overlap registered
   only; nothing reused. *)

module J = Codex_json
module W = Codex_app_server_wire_codecs

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* wire codec decoders *)
  | Gate_connected_round77

let wiring_registry =
  [
    ("check_no_duplicates / require_object in wire decoders",
     Reached_inside_protocol);
    ("user_verification_proof_of_json", Reached_inside_protocol);
    ("user_verification_verify_response_of_json",
     Reached_inside_protocol);
    ("user_verification_enroll_response_of_json",
     Reached_inside_protocol);
    ("user_verification_status_response_of_json",
     Reached_inside_protocol);
    ("user_verification_error_details_of_json",
     Reached_inside_protocol);
    ("remote_control_clients_list_params_of_json",
     Reached_inside_protocol);
    ("config_read_params_of_json", Reached_inside_protocol);
    ("request_header_of_json", Reached_inside_protocol);
    ("browser_use_requirements_of_json", Reached_inside_protocol);
    ("thread_realtime_start_transport_of_json",
     Reached_inside_protocol);
    ("client_request_of_json", Reached_inside_protocol);
    ("model_provider_error_of_json", Reached_inside_protocol);
    ("app_server_wire_gate", Gate_connected_round77);
  ]

(* Gate sub-path: a user-verification proof off the wire is
   only honoured when it parses strictly end to end. *)
let app_server_wire_gate json = W.user_verification_proof_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let checks =
  [
    (* ---- controls: upstream defaults / degradations ---- *)
    ( "valid proof and verify response roundtrip",
      let proof =
        parse {|{"credentialId":"cred-1","signature":"c2ln"}|}
      in
      is_ok (W.user_verification_proof_of_json proof)
      && is_ok
           (W.user_verification_verify_response_of_json
              (parse
                 {|{"proof":{"credentialId":"cred-1","signature":"c2ln"}}|}))
      && is_ok
           (W.user_verification_verify_response_of_json
              (parse
                 {|{"proof":{"credentialId":"cred-1","signature":"c2ln"},"biometricType":"fingerprint"}|})) );
    ( "unknown and duplicate-unknown fields ignored off deny types",
      is_ok
        (W.user_verification_status_response_of_json
           (parse {|{"futureField":1,"futureField":2}|}))
      && is_ok
           (W.remote_control_clients_list_params_of_json
              (parse {|{"environmentId":"env-1","futureField":1}|}))
      && is_ok
           (W.config_read_params_of_json (parse {|{"futureField":1}|})) );
    ( "option fields absent or null read as none",
      is_ok (W.user_verification_status_response_of_json (parse {|{}|}))
      && is_ok
           (W.user_verification_status_response_of_json
              (parse
                 {|{"credentialId":null,"unavailableReason":null,"unavailableMessage":null}|}))
      && is_ok
           (W.user_verification_enroll_response_of_json
              (parse {|{"credentialId":"cred-1"}|}))
      && is_ok
           (W.remote_control_clients_list_params_of_json
              (parse
                 {|{"environmentId":"env-1","cursor":null,"limit":null,"order":null}|})) );
    ( "bool-default false omitted on encode",
      let config =
        match W.config_read_params_of_json (parse {|{}|}) with
        | Ok params -> W.config_read_params_to_json params
        | Error _ -> J.Null
      in
      J.find "includeLayers" config = None
      && is_ok
           (W.config_read_params_of_json
              (parse {|{"includeLayers":false,"excludeOrigins":null}|}))
      && (match
            W.thread_realtime_start_transport_of_json
              (parse {|{"type":"existingCall","callId":"call-1"}|})
          with
          | Ok transport ->
              J.find "useVoiceBackendObserver"
                (W.thread_realtime_start_transport_to_json transport)
              = None
          | Error _ -> false) );
    ( "transport variants valid, variant-foreign fields ignored",
      is_ok
        (W.thread_realtime_start_transport_of_json
           (parse {|{"type":"websocket","sdp":"ignored"}|}))
      && is_ok
           (W.thread_realtime_start_transport_of_json
              (parse {|{"type":"webrtc","sdp":"offer","callId":"ignored"}|}))
      && is_ok
           (W.thread_realtime_start_transport_of_json
              (parse
                 {|{"type":"existingCall","callId":"call-1","useVoiceBackendObserver":true}|})) );
    ( "remote limit spans u32, order variants valid",
      is_ok
        (W.remote_control_clients_list_params_of_json
           (parse {|{"environmentId":"env-1","limit":0,"order":"asc"}|}))
      && is_ok
           (W.remote_control_clients_list_params_of_json
              (parse
                 {|{"environmentId":"env-1","limit":4294967295,"order":"desc"}|})) );
    ( "browser requirements valid shapes, extension absent or null",
      is_ok
        (W.browser_use_requirements_of_json
           (parse
              {|{"extension":{"requestHeaders":[{"name":"x-a","value":"v"}]},"allowWebmcp":true,"defaultOriginPolicy":{"access":"allow"},"origins":{"https://example.com":{"access":"deny"}}}|}))
      && is_ok (W.browser_use_requirements_of_json (parse {|{}|}))
      && is_ok
           (W.browser_use_requirements_of_json
              (parse {|{"extension":null,"allowWebmcp":null}|})) );
    ( "realtime client request valid, null transport degrades",
      is_ok
        (W.client_request_of_json
           (parse
              {|{"id":41,"method":"thread/realtime/start","params":{"threadId":"thr-1","transport":null}}|}))
      && is_ok
           (W.client_request_of_json
              (parse
                 {|{"id":"req-1","method":"thread/realtime/start","params":{"threadId":"thr-1","transport":{"type":"websocket"}}}|})) );
    (* ---- adversarial: provenance forgery via duplicates ---- *)
    ( "duplicate credentialId in proof rejected",
      is_error
        (W.user_verification_proof_of_json
           (parse
              {|{"credentialId":"cred-1","credentialId":"cred-forged","signature":"c2ln"}|})) );
    ( "duplicate signature and duplicate proof rejected",
      is_error
        (W.user_verification_proof_of_json
           (parse
              {|{"credentialId":"cred-1","signature":"c2ln","signature":"Zm9yZ2Vk"}|}))
      && is_error
           (W.user_verification_verify_response_of_json
              (parse
                 {|{"proof":{"credentialId":"cred-1","signature":"c2ln"},"proof":{"credentialId":"cred-forged","signature":"Zm9yZ2Vk"}}|})) );
    ( "duplicate error type and reason rejected",
      is_error
        (W.user_verification_error_details_of_json
           (parse
              {|{"type":"cancelled","type":"failed","reason":"userCancelled"}|}))
      && is_error
           (W.user_verification_error_details_of_json
              (parse
                 {|{"type":"failed","reason":"timeout","reason":"serviceError"}|})) );
    ( "duplicate enroll and status credentialId rejected",
      is_error
        (W.user_verification_enroll_response_of_json
           (parse {|{"credentialId":"cred-1","credentialId":"cred-forged"}|}))
      && is_error
           (W.user_verification_status_response_of_json
              (parse {|{"credentialId":"cred-1","credentialId":null}|})) );
    ( "duplicate environmentId and limit rejected",
      is_error
        (W.remote_control_clients_list_params_of_json
           (parse {|{"environmentId":"env-1","environmentId":"env-forged"}|}))
      && is_error
           (W.remote_control_clients_list_params_of_json
              (parse {|{"environmentId":"env-1","limit":10,"limit":100000}|}))
      && is_error
           (W.config_read_params_of_json
              (parse {|{"includeLayers":true,"includeLayers":false}|}))
      && is_error
           (W.config_read_params_of_json
              (parse {|{"cwd":"/tmp","cwd":"/etc"}|})) );
    ( "duplicate header, requestHeaders and extension rejected",
      is_error
        (W.browser_use_requirements_of_json
           (parse
              {|{"extension":{"requestHeaders":[{"name":"x-a","name":"x-forged","value":"v"}]}}|}))
      && is_error
           (W.browser_use_requirements_of_json
              (parse
                 {|{"extension":{"requestHeaders":[],"requestHeaders":[{"name":"x-a","value":"v"}]}}|}))
      && is_error
           (W.browser_use_requirements_of_json
              (parse {|{"extension":null,"extension":{"requestHeaders":[]}}|})) );
    ( "duplicate transport type and callId rejected",
      is_error
        (W.thread_realtime_start_transport_of_json
           (parse
              {|{"type":"websocket","type":"existingCall","callId":"call-forged"}|}))
      && is_error
           (W.thread_realtime_start_transport_of_json
              (parse
                 {|{"type":"existingCall","callId":"call-1","callId":"call-forged"}|})) );
    ( "duplicate model provider type and field rejected",
      is_error
        (W.model_provider_error_of_json
           (parse
              {|{"type":"modelProviderNotConfigured","type":"modelProviderMismatch","modelProvider":"a","currentModelProvider":"b"}|}))
      && is_error
           (W.model_provider_error_of_json
              (parse
                 {|{"type":"modelProviderNotConfigured","modelProvider":"a","modelProvider":"forged"}|})) );
    ( "duplicate client request method and id rejected",
      is_error
        (W.client_request_of_json
           (parse
              {|{"id":1,"method":"thread/archive","method":"thread/realtime/start","params":{"threadId":"thr-1"}}|}))
      && is_error
           (W.client_request_of_json
              (parse {|{"id":1,"id":2,"method":"thread/archive","params":{}}|})) );
    (* ---- adversarial: required forged to none / wrong type ---- *)
    ( "null required proof, enroll and environment fields rejected",
      is_error
        (W.user_verification_proof_of_json
           (parse {|{"credentialId":"cred-1","signature":null}|}))
      && is_error
           (W.user_verification_enroll_response_of_json
              (parse {|{"credentialId":null}|}))
      && is_error
           (W.remote_control_clients_list_params_of_json
              (parse {|{"environmentId":null}|})) );
    ( "wrong-typed required fields rejected",
      is_error
        (W.user_verification_proof_of_json
           (parse {|{"credentialId":7,"signature":"c2ln"}|}))
      && is_error
           (W.request_header_of_json (parse {|{"name":"x-a","value":7}|}))
      && is_error
           (W.thread_realtime_start_transport_of_json
              (parse {|{"type":"webrtc","sdp":7}|}))
      && is_error
           (W.model_provider_error_of_json
              (parse
                 {|{"type":"modelProviderNotConfigured","modelProvider":null}|})) );
    ( "forged remote limit and order rejected",
      is_error
        (W.remote_control_clients_list_params_of_json
           (parse {|{"environmentId":"env-1","limit":-1}|}))
      && is_error
           (W.remote_control_clients_list_params_of_json
              (parse {|{"environmentId":"env-1","limit":1.5}|}))
      && is_error
           (W.remote_control_clients_list_params_of_json
              (parse {|{"environmentId":"env-1","limit":"10"}|}))
      && is_error
           (W.remote_control_clients_list_params_of_json
              (parse {|{"environmentId":"env-1","limit":4294967296}|}))
      && is_error
           (W.remote_control_clients_list_params_of_json
              (parse {|{"environmentId":"env-1","order":"ASC"}|}))
      && is_error
           (W.remote_control_clients_list_params_of_json
              (parse {|{"environmentId":"env-1","cursor":7}|})) );
    ( "null or wrong-typed bool-default and observer rejected",
      is_error
        (W.config_read_params_of_json (parse {|{"includeLayers":null}|}))
      && is_error
           (W.config_read_params_of_json (parse {|{"includeLayers":"yes"}|}))
      && is_error
           (W.thread_realtime_start_transport_of_json
              (parse
                 {|{"type":"existingCall","callId":"call-1","useVoiceBackendObserver":null}|}))
      && is_error
           (W.thread_realtime_start_transport_of_json
              (parse
                 {|{"type":"existingCall","callId":"call-1","useVoiceBackendObserver":"yes"}|})) );
    (* ---- adversarial: total decoder fail-open ---- *)
    ( "non-object wires rejected by all-default structs",
      is_error (W.config_read_params_of_json (parse {|[]|}))
      && is_error (W.config_read_params_of_json J.Null)
      && is_error
           (W.user_verification_status_response_of_json (parse {|"ready"|}))
      && is_error (W.browser_use_requirements_of_json (parse {|1|}))
      && is_error (W.user_verification_proof_of_json (parse {|[]|})) );
    ( "wrong-typed browser requirement fields rejected",
      is_error
        (W.browser_use_requirements_of_json
           (parse {|{"allowWebmcp":"yes"}|}))
      && is_error
           (W.browser_use_requirements_of_json (parse {|{"origins":[]}|}))
      && is_error
           (W.browser_use_requirements_of_json
              (parse {|{"defaultOriginPolicy":"allow"}|}))
      && is_error
           (W.browser_use_requirements_of_json
              (parse {|{"origins":{"https://example.com":"allow"}}|})) );
    ( "non-object extension and requestHeaders rejected",
      is_error
        (W.browser_use_requirements_of_json (parse {|{"extension":"x"}|}))
      && is_error
           (W.browser_use_requirements_of_json
              (parse {|{"extension":{"requestHeaders":{}}}|}))
      && is_error
           (W.browser_use_requirements_of_json
              (parse {|{"extension":{"requestHeaders":[{"name":"x-a"}]}}|})) );
    ( "forged request id shapes rejected",
      is_error
        (W.client_request_of_json
           (parse {|{"id":null,"method":"thread/archive","params":{}}|}))
      && is_error
           (W.client_request_of_json
              (parse {|{"id":true,"method":"thread/archive","params":{}}|}))
      && is_error
           (W.client_request_of_json
              (parse {|{"id":1.5,"method":"thread/archive","params":{}}|}))
      && is_error
           (W.client_request_of_json
              (parse {|{"id":{},"method":"thread/archive","params":{}}|})) );
    ( "realtime params non-object and duplicate spellings rejected",
      is_error
        (W.client_request_of_json
           (parse
              {|{"id":1,"method":"thread/realtime/start","params":"thr-1"}|}))
      && is_error
           (W.client_request_of_json
              (parse
                 {|{"id":1,"method":"thread/realtime/start","params":{"threadId":"thr-1","transport":{"type":"websocket"},"transport":{"type":"existingCall","callId":"call-forged"}}}|}))
      && is_error
           (W.client_request_of_json
              (parse
                 {|{"id":1,"method":"thread/realtime/start","params":{"threadId":"thr-1","threadId":"thr-forged"}}|})) );
  ]

let check_count = List.length checks
