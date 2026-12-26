(* Protocol unit-test surface round 19 (2026-12-27, protocol
   line): client-request read/list Object_specs params wire
   strictness cluster, the residual registered in round 18.
   The depth tail is 0 named cases, so this continues the
   neighbouring fail-open surface: the read/list
   client_request_definitions! variants still carried
   Object_specs params in the envelope, and normalize_specs
   checks presence/defaults/duplicates but not the type of a
   present field -- skills/list and hooks/list with numeric
   cwds, app/read with a string appIds, app/list / model/list
   / experimentalFeature/list with a negative or fractional
   limit, thread/realtime/start with a near-miss
   outputModality / handoff mode / version, a malformed
   initial item or transport, remoteControl/client/list with
   no environmentId at all (the envelope defaulted it to the
   empty string; upstream RemoteControlClientsListParams has
   no serde default on environment_id, only a derived
   Default for internal construction) or a near-miss order,
   config/read with a numeric cwd, account/read with a
   string refreshToken.  No upstream cases are transcribed
   (these envelope arms have no upstream unit cases of their
   own beyond the already-pinned common.rs surface), so the
   399 denominator is unchanged; every pin is the upstream
   production serde semantics, semantic 1:1, no assertion
   weakened to pass.  Unknown fields stay ignored; Option
   fields absent-or-null read None; duplicate known fields
   error (never first-wins); cwds are Vec<PathBuf> so
   relative paths stay decodable (not AbsolutePathBuf);
   outputModality / version / initial-item role are
   snake_case closed enums, codexResponseHandoffMode and
   remote-control order are camelCase; prompt is the
   double-option field (absent omits, null stays null).
   Lion four-way: pure semantics 27 checks; mock IO 0;
   blocked 0 in this surface (the single blocked case stays
   the round-2 macOS intersection case); impl detail 0.
   Deviations are fixed in production bodies, never here. *)

module J = Codex_json
module C = Codex_app_server_common_envelope_codecs

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

let request method_ params =
  C.client_request_of_json
    (J.Object
       [ ("method", J.String method_); ("id", J.int 1);
         ("params", parse params) ])

let params_of method_ params =
  match request method_ params with
  | Ok req -> (
      match J.find "params" (C.client_request_to_json req) with
      | Some params -> params
      | None -> J.Null)
  | Error _ -> J.Null

(* ---------- skills / hooks list ---------- *)

let checks_skills_hooks =
  [
    ( "skills_list_minimal_and_full_roundtrip",
      is_ok (request "skills/list" {|{}|})
      && is_ok
           (request "skills/list"
              {|{"cwds":["relative/repo","/abs/repo"],"forceReload":true}|})
      && J.find "forceReload"
           (params_of "skills/list" {|{"forceReload":false}|})
         = None
      && J.find "cwds" (params_of "skills/list" {|{"cwds":[]}|}) = None );
    ( "skills_list_cwds_must_be_path_strings",
      is_error (request "skills/list" {|{"cwds":[1]}|})
      && is_error (request "skills/list" {|{"cwds":[null]}|})
      && is_error (request "skills/list" {|{"cwds":"/repo"}|})
      && is_error (request "skills/list" {|{"cwds":null}|})
      && is_error (request "skills/list" {|{"forceReload":"yes"}|})
      && is_error (request "skills/list" {|{"forceReload":null}|})
      && is_error
           (request "skills/list" {|{"cwds":[],"cwds":["/repo"]}|}) );
    ( "hooks_list_cwds_and_thread_typed",
      is_ok (request "hooks/list" {|{}|})
      && is_ok
           (request "hooks/list"
              {|{"cwds":["relative"],"threadId":"t1"}|})
      && is_ok (request "hooks/list" {|{"threadId":null}|})
      && is_error (request "hooks/list" {|{"cwds":[1]}|})
      && is_error (request "hooks/list" {|{"threadId":1}|})
      && is_error
           (request "hooks/list" {|{"threadId":"a","threadId":"b"}|}) );
  ]

(* ---------- apps ---------- *)

let checks_apps =
  [
    ( "app_read_app_ids_must_be_string_array",
      is_ok (request "app/read" {|{"appIds":["app-a","app-b"]}|})
      && is_ok (request "app/read" {|{"appIds":[]}|})
      && is_error (request "app/read" {|{}|})
      && is_error (request "app/read" {|{"appIds":"app-a"}|})
      && is_error (request "app/read" {|{"appIds":[1]}|})
      && is_error (request "app/read" {|{"appIds":null}|}) );
    ( "app_read_thread_and_include_tools_typed",
      is_ok
        (request "app/read"
           {|{"appIds":["a"],"threadId":"t1","includeTools":true}|})
      && is_error (request "app/read" {|{"appIds":["a"],"threadId":1}|})
      && is_error
           (request "app/read" {|{"appIds":["a"],"includeTools":"yes"}|})
      && is_error
           (request "app/read" {|{"appIds":["a"],"includeTools":null}|}) );
    ( "app_list_pagination_and_flags_typed",
      is_ok (request "app/list" {|{}|})
      && is_ok
           (request "app/list"
              {|{"cursor":"c1","limit":25,"threadId":"t1","forceRefetch":true}|})
      && is_error (request "app/list" {|{"cursor":1}|})
      && is_error (request "app/list" {|{"limit":-1}|})
      && is_error (request "app/list" {|{"limit":1.5}|})
      && is_error (request "app/list" {|{"limit":4294967296}|})
      && is_error (request "app/list" {|{"limit":"25"}|})
      && is_error (request "app/list" {|{"threadId":1}|})
      && is_error (request "app/list" {|{"forceRefetch":"yes"}|}) );
    ( "app_installed_thread_and_force_refresh_typed",
      is_ok (request "app/installed" {|{}|})
      && is_ok
           (request "app/installed"
              {|{"threadId":"t1","forceRefresh":true}|})
      && is_error (request "app/installed" {|{"threadId":1}|})
      && is_error (request "app/installed" {|{"forceRefresh":1}|})
      && is_error (request "app/installed" {|{"forceRefresh":null}|}) );
  ]

(* ---------- thread realtime ---------- *)

let realtime = "thread/realtime/start"

let checks_realtime =
  [
    ( "realtime_start_minimal_and_full_roundtrip",
      is_ok
        (request realtime {|{"threadId":"t1","outputModality":"text"}|})
      && is_ok
           (request realtime
              {|{"threadId":"t1","clientManagedHandoffs":true,"delegationAckFiller":false,"flushTranscriptTailOnSessionEnd":true,"codexResponsesAsItems":true,"codexResponseItemPrefix":"[x]","codexResponseHandoffMode":"bemTags","backendReasoningStatus":true,"codexResponseHandoffChannelPrefixes":{"analysis":["[THINKING]"]},"model":"m1","outputModality":"audio","includeStartupContext":false,"initialItems":[{"role":"developer","text":"hi"}],"realtimeStartInstructions":"start","realtimeEndInstructions":"end","prompt":"p","realtimeSessionId":"s1","voiceSessionId":"v1","transport":{"type":"websocket"},"version":"v3"}|}) );
    ( "realtime_start_identity_and_modality_closed",
      (* a near-miss modality must never start a session in a
         defaulted mode *)
      is_error (request realtime {|{"outputModality":"text"}|})
      && is_error
           (request realtime {|{"threadId":1,"outputModality":"text"}|})
      && is_error (request realtime {|{"threadId":"t1"}|})
      && is_error
           (request realtime {|{"threadId":"t1","outputModality":"Text"}|})
      && is_error
           (request realtime {|{"threadId":"t1","outputModality":"video"}|})
      && is_error
           (request realtime {|{"threadId":"t1","outputModality":null}|}) );
    ( "realtime_start_optional_scalars_typed",
      is_error
        (request realtime
           {|{"threadId":"t1","outputModality":"text","clientManagedHandoffs":"yes"}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","delegationAckFiller":1}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","includeStartupContext":"no"}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","backendReasoningStatus":null}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","model":1}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","codexResponseItemPrefix":1}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","realtimeStartInstructions":1}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","realtimeSessionId":1}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","voiceSessionId":1}|}) );
    ( "realtime_start_handoff_mode_and_version_closed",
      is_ok
        (request realtime
           {|{"threadId":"t1","outputModality":"text","codexResponseHandoffMode":"thinking","version":"v1"}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","codexResponseHandoffMode":"bem_tags"}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","codexResponseHandoffMode":"steer"}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","version":"V3"}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","version":"v4"}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","version":3}|}) );
    ( "realtime_start_channel_prefixes_typed_map",
      is_ok
        (request realtime
           {|{"threadId":"t1","outputModality":"text","codexResponseHandoffChannelPrefixes":{"final":["[DONE]"],"custom":[]}}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","codexResponseHandoffChannelPrefixes":[]}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","codexResponseHandoffChannelPrefixes":{"analysis":"[THINKING]"}}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","codexResponseHandoffChannelPrefixes":{"analysis":[1]}}|}) );
    ( "realtime_start_initial_items_typed",
      is_ok
        (request realtime
           {|{"threadId":"t1","outputModality":"text","initialItems":[{"role":"user","text":"a"},{"role":"assistant","text":"b","future":1}]}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","initialItems":{}}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","initialItems":[{"role":"system","text":"a"}]}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","initialItems":[{"role":"user"}]}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","initialItems":[{"role":"user","text":1}]}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","initialItems":[{"role":"user","role":"assistant","text":"a"}]}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","initialItems":["a"]}|}) );
    ( "realtime_start_prompt_double_option",
      J.find "prompt"
        (params_of realtime {|{"threadId":"t1","outputModality":"text"}|})
      = None
      && J.find "prompt"
           (params_of realtime
              {|{"threadId":"t1","outputModality":"text","prompt":null}|})
         = Some J.Null
      && J.find "prompt"
           (params_of realtime
              {|{"threadId":"t1","outputModality":"text","prompt":"p"}|})
         = Some (J.String "p")
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","prompt":1}|}) );
    ( "realtime_start_transport_tagged_typed",
      is_ok
        (request realtime
           {|{"threadId":"t1","outputModality":"text","transport":{"type":"webrtc","sdp":"offer"}}|})
      && is_ok
           (request realtime
              {|{"threadId":"t1","outputModality":"text","transport":{"type":"existingCall","callId":"c1","useVoiceBackendObserver":true}}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","transport":{"type":"webrtc"}}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","transport":{"type":"webrtc","sdp":1}}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","transport":{"type":"existingCall"}}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","transport":{"type":"existingCall","callId":"c1","useVoiceBackendObserver":"yes"}}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","transport":{"type":"carrierPigeon"}}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","transport":"websocket"}|})
      && is_error
           (request realtime
              {|{"threadId":"t1","outputModality":"text","transport":{"type":"websocket","type":"webrtc","sdp":"x"}}|}) );
    ( "realtime_append_speech_typed",
      is_ok
        (request "thread/realtime/appendSpeech"
           {|{"threadId":"t1","text":"hello"}|})
      && is_error
           (request "thread/realtime/appendSpeech" {|{"threadId":"t1"}|})
      && is_error
           (request "thread/realtime/appendSpeech"
              {|{"threadId":1,"text":"hello"}|})
      && is_error
           (request "thread/realtime/appendSpeech"
              {|{"threadId":"t1","text":1}|})
      && is_error
           (request "thread/realtime/appendSpeech"
              {|{"threadId":"t1","text":null}|}) );
  ]

(* ---------- model / experimental feature list ---------- *)

let checks_model_feature =
  [
    ( "model_list_pagination_and_flags_typed",
      is_ok (request "model/list" {|{}|})
      && is_ok
           (request "model/list"
              {|{"limit":25,"cursor":"c1","includeHidden":true,"modelProvider":"p1"}|})
      && is_error (request "model/list" {|{"limit":-1}|})
      && is_error (request "model/list" {|{"limit":4294967296}|})
      && is_error (request "model/list" {|{"cursor":1}|})
      && is_error (request "model/list" {|{"includeHidden":"yes"}|})
      && is_error (request "model/list" {|{"modelProvider":1}|}) );
    ( "experimental_feature_list_typed",
      is_ok (request "experimentalFeature/list" {|{}|})
      && is_ok
           (request "experimentalFeature/list"
              {|{"cursor":"c1","limit":25,"threadId":"t1","names":["a","b"],"compact":true}|})
      && is_error (request "experimentalFeature/list" {|{"cursor":1}|})
      && is_error (request "experimentalFeature/list" {|{"limit":-1}|})
      && is_error (request "experimentalFeature/list" {|{"threadId":1}|})
      && is_error
           (request "experimentalFeature/list" {|{"names":"a"}|})
      && is_error
           (request "experimentalFeature/list" {|{"names":[1]}|})
      && is_error (request "experimentalFeature/list" {|{"compact":1}|}) );
  ]

(* ---------- remote control ---------- *)

let checks_remote_control =
  [
    ( "remote_control_pairing_start_status_typed",
      is_ok (request "remoteControl/pairing/start" {|{}|})
      && is_ok
           (request "remoteControl/pairing/start" {|{"manualCode":true}|})
      && is_error
           (request "remoteControl/pairing/start" {|{"manualCode":"yes"}|})
      && is_error
           (request "remoteControl/pairing/start" {|{"manualCode":null}|})
      && is_ok
           (request "remoteControl/pairing/status"
              {|{"pairingCode":"p1","manualPairingCode":"123456"}|})
      && is_error
           (request "remoteControl/pairing/status" {|{"pairingCode":1}|})
      && is_error
           (request "remoteControl/pairing/status"
              {|{"manualPairingCode":1}|}) );
    ( "remote_control_client_list_environment_required_and_typed",
      (* a list with no environment must never decode against
         a fabricated empty environment id *)
      is_ok
        (request "remoteControl/client/list"
           {|{"environmentId":"env-1","cursor":"c1","limit":25,"order":"desc"}|})
      && is_ok
           (request "remoteControl/client/list"
              {|{"environmentId":"","order":"asc"}|})
      && is_error (request "remoteControl/client/list" {|{}|})
      && is_error
           (request "remoteControl/client/list" {|{"environmentId":1}|})
      && is_error
           (request "remoteControl/client/list"
              {|{"environmentId":"e","cursor":1}|})
      && is_error
           (request "remoteControl/client/list"
              {|{"environmentId":"e","limit":-1}|})
      && is_error
           (request "remoteControl/client/list"
              {|{"environmentId":"e","order":"ascending"}|})
      && is_error
           (request "remoteControl/client/list"
              {|{"environmentId":"e","order":"Asc"}|}) );
    ( "remote_control_client_revoke_typed",
      is_ok
        (request "remoteControl/client/revoke"
           {|{"environmentId":"env-1","clientId":"client-1"}|})
      && is_error
           (request "remoteControl/client/revoke"
              {|{"environmentId":"env-1"}|})
      && is_error
           (request "remoteControl/client/revoke"
              {|{"environmentId":1,"clientId":"client-1"}|})
      && is_error
           (request "remoteControl/client/revoke"
              {|{"environmentId":"env-1","clientId":null}|}) );
  ]

(* ---------- config / account read ---------- *)

let checks_config_account =
  [
    ( "config_read_typed",
      is_ok (request "config/read" {|{}|})
      && is_ok
           (request "config/read"
              {|{"includeLayers":true,"excludeOrigins":true,"cwd":"relative/repo"}|})
      && is_ok (request "config/read" {|{"cwd":null}|})
      && is_error (request "config/read" {|{"includeLayers":"yes"}|})
      && is_error (request "config/read" {|{"includeLayers":null}|})
      && is_error (request "config/read" {|{"excludeOrigins":1}|})
      && is_error (request "config/read" {|{"cwd":1}|}) );
    ( "account_read_refresh_token_bool_only",
      (* a string refreshToken must never read as a proactive
         token-refresh request *)
      is_ok (request "account/read" {|{}|})
      && is_ok (request "account/read" {|{"refreshToken":true}|})
      && J.find "refreshToken"
           (params_of "account/read" {|{"refreshToken":false}|})
         = None
      && is_error (request "account/read" {|{"refreshToken":"yes"}|})
      && is_error (request "account/read" {|{"refreshToken":null}|})
      && is_error
           (request "account/read"
              {|{"refreshToken":true,"refreshToken":false}|}) );
  ]

(* ---------- envelope level ---------- *)

let checks_envelope =
  [
    ( "client_request_read_list_methods_all_known",
      List.for_all
        (fun (method_, params) -> is_ok (request method_ params))
        [
          ("skills/list", {|{}|});
          ("hooks/list", {|{}|});
          ("app/read", {|{"appIds":[]}|});
          ("app/list", {|{}|});
          ("app/installed", {|{}|});
          (realtime, {|{"threadId":"t1","outputModality":"text"}|});
          ( "thread/realtime/appendSpeech",
            {|{"threadId":"t1","text":"hi"}|} );
          ("model/list", {|{}|});
          ("modelProvider/capabilities/read", {|{}|});
          ("experimentalFeature/list", {|{}|});
          ("remoteControl/pairing/start", {|{}|});
          ("remoteControl/pairing/status", {|{}|});
          ("remoteControl/client/list", {|{"environmentId":"env-1"}|});
          ( "remoteControl/client/revoke",
            {|{"environmentId":"env-1","clientId":"client-1"}|} );
          ("collaborationMode/list", {|{}|});
          ("config/read", {|{}|});
          ("account/read", {|{}|});
        ] );
    ( "client_request_read_list_absent_or_malformed_params_rejected",
      is_error
        (C.client_request_of_json (parse {|{"method":"skills/list","id":1}|}))
      && is_error
           (C.client_request_of_json
              (parse {|{"method":"app/read","id":1,"params":null}|}))
      && is_error
           (C.client_request_of_json
              (parse {|{"method":"model/list","id":1,"params":[]}|}))
      && is_error
           (C.client_request_of_json
              (parse
                 {|{"method":"account/read","id":1,"params":{},"params":{"refreshToken":true}}|})) );
    ( "client_request_read_list_unknown_fields_dropped_on_render",
      let params = params_of "model/list" {|{"limit":5,"future":1}|} in
      J.find "future" params = None
      && J.find "limit" params = Some (J.int 5)
      && J.find "cursor" params = Some J.Null );
    ( "client_request_read_list_scopes_and_experimental_survive",
      (match request "skills/list" {|{}|} with
       | Ok req ->
           C.client_request_serialization_scope req
           = Some (C.Global_shared_read "config")
       | Error _ -> false)
      && (match
            request realtime {|{"threadId":"t1","outputModality":"text"}|}
          with
          | Ok req ->
              C.client_request_serialization_scope req
              = Some (C.Thread "t1")
              && C.client_request_experimental_reason req
                 = Some "thread/realtime/start"
          | Error _ -> false)
      && (match
            request "remoteControl/client/list"
              {|{"environmentId":"env-1"}|}
          with
          | Ok req ->
              C.client_request_serialization_scope req
              = Some (C.Global_shared_read "remote-control-clients")
              && C.client_request_experimental_reason req
                 = Some "remoteControl/client/list"
          | Error _ -> false)
      && (match request "account/read" {|{}|} with
          | Ok req ->
              C.client_request_serialization_scope req
              = Some (C.Global "account-auth")
          | Error _ -> false) );
  ]

let checks =
  checks_skills_hooks @ checks_apps @ checks_realtime
  @ checks_model_feature @ checks_remote_control
  @ checks_config_account @ checks_envelope

(* Zero upstream cases for these envelope arms: nothing
   transcribed into the 399 denominator, which stays
   unchanged. *)
let transcribed_case_count = 0
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: the gate re-exports the strict client-request
   envelope decoder so the cluster is reachable on the sub
   path, not only from the selfcheck. *)
let client_request_read_list_wire_strict_depth_gate wire =
  C.client_request_of_json wire

let wiring_registry =
  [
    ("client_request_of_json", "main");
    ("make_client_request", "main");
    ("client_request_read_list_wire_strict_depth_gate", "sub");
  ]
