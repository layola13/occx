(* Protocol round 81: adversarial negative probes over the
   app-server absent-wire surface (round-27 decoders in
   Codex_app_server_absent_wire_surface: v1 LoginApiKeyParams /
   UserSavedConfig / SandboxSettings / Tools /
   InterruptConversationResponse, v2 AccountSessionsLogout
   Params, FeedbackParams, AgentMessageDeltaExtension, the six
   Guardian*ReviewAction structs, McpServerRefreshParams,
   ThreadTurns/ItemsListPage, ConfigWriteErrorCode,
   ThreadRealtimeItemContent + BemItemPresentation, and the
   protocol/v2/thread_list.rs deferred-image surface).
   Primary occurrence census is complete; rounds 75-80 closed
   the envelope, v2 payload, app-server wire, exec/policy/MCP
   wire, item/plugin wire and thread/turn wire, but these
   round-27 decoders were only exercised by positive surface
   semantics, so a forged wire was honoured: Vec<String>
   fields silently dropped non-string elements or read a
   wrong-typed wire as empty (writableRoots, argv, files,
   extraLogFiles, sourceEventIds), includeLogs read "yes" as
   false, BTreeMap tags kept duplicate keys verbatim, the bem
   presentation index defaulted to 0 when missing or forged,
   frame channels used the camelCase voiceTranscript although
   upstream ThreadRealtimeFrameChannels has no rename_all and
   the wire field is voice_transcript, image-ref u32 fields
   accepted negative / fractional / string values, deferred
   detail / transparentBackground / savedPath / inputImages /
   imageMetadata / failure / savedPathUri were type-blind,
   the untagged ThreadListInput accepted any JSON without an
   imageRef as a UserInput, ThreadListEntry accepted any
   JSON at all, and duplicate known fields read first-wins
   although serde derive rejects them.  Conversely every
   Option field was required-present although serde reads an
   absent Option as None, so a valid saved config / sandbox
   settings / feedback wire with omitted options was
   rejected.  Each probe is a wire that necessarily violates
   an upstream serde constraint (or a control pinning an
   upstream default / degradation) and asserts interception
   on the main decode path of each codec, plus the gate
   sub-path.  Controls pin upstream semantics: no
   deny_unknown_fields on these structs (unknown and
   duplicate-unknown fields ignored, variant-foreign fields
   dropped), Option fields absent or null are None, serde
   defaults fill (writableRoots, includeLogs, itemsRevision,
   detail, transparentBackground, inputImages,
   imageMetadata), BTreeMap tags are duplicate-key last-wins
   sorted, untagged ThreadListInput tries UserInput before
   Deferred, and empty params structs accept unknown fields.
   Registered divergences, not probed as upstream-accept:
   ThreadItem payload variants beyond the round-79 codec and
   Turn inner fields beyond the v2 turn specs are carried
   verbatim, metadata page entries are carried verbatim
   beyond the page shape, and AbsolutePathBuf wires are
   validated as absolute spellings without resolving a
   deserialization base.  ococ overlap registered only;
   nothing reused. *)

module J = Codex_json
module A = Codex_app_server_absent_wire_surface

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* absent-wire decoders *)
  | Gate_connected_round81

let wiring_registry =
  [
    ("login_api_key_params_of_json", Reached_inside_protocol);
    ("sandbox_settings_of_json", Reached_inside_protocol);
    ("tools_of_json", Reached_inside_protocol);
    ("user_saved_config_of_json", Reached_inside_protocol);
    ("interrupt_conversation_response_of_json",
     Reached_inside_protocol);
    ("account_sessions_logout_params_of_json",
     Reached_inside_protocol);
    ("feedback_params_of_json", Reached_inside_protocol);
    ("agent_message_delta_extension_of_json",
     Reached_inside_protocol);
    ("guardian_command_review_action_of_json",
     Reached_inside_protocol);
    ("guardian_execve_review_action_of_json",
     Reached_inside_protocol);
    ("guardian_apply_patch_review_action_of_json",
     Reached_inside_protocol);
    ("guardian_network_access_review_action_of_json",
     Reached_inside_protocol);
    ("guardian_mcp_tool_call_review_action_of_json",
     Reached_inside_protocol);
    ("guardian_request_permissions_review_action_of_json",
     Reached_inside_protocol);
    ("mcp_server_refresh_params_of_json", Reached_inside_protocol);
    ("thread_turns_list_page_of_json", Reached_inside_protocol);
    ("thread_items_list_page_of_json", Reached_inside_protocol);
    ("thread_realtime_item_content_of_json",
     Reached_inside_protocol);
    ("thread_realtime_bem_item_presentation_of_json",
     Reached_inside_protocol);
    ("thread_image_ref_of_json", Reached_inside_protocol);
    ("deferred_image_input_of_json", Reached_inside_protocol);
    ("thread_list_input_of_json", Reached_inside_protocol);
    ("deferred_image_payload_of_json", Reached_inside_protocol);
    ("thread_list_item_of_json", Reached_inside_protocol);
    ("thread_list_entry_of_json", Reached_inside_protocol);
    ("thread_list_turn_of_json", Reached_inside_protocol);
    ("absent_wire_gate", Gate_connected_round81);
  ]

(* Gate sub-path: a saved config off the wire is only honoured
   (approval / sandbox provenance) when it parses strictly
   end to end. *)
let absent_wire_gate json = A.user_saved_config_of_json json

(* ---- fixtures ---- *)

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let image_ref_wire =
  {|{"turnId":"t","itemId":"i","index":0,"width":null,"height":10,"sourceKey":null}|}

let rows_of_json = function
  | J.Array xs -> Ok xs
  | _ -> Error "rows: expected array"

let checks =
  [
    (* ---- controls: upstream defaults / degradations ---- *)
    ( "valid login, saved config, guardian and feedback wires",
      is_ok (A.login_api_key_params_of_json (parse {|{"apiKey":"k"}|}))
      && is_ok
           (A.user_saved_config_of_json
              (parse
                 {|{"approvalPolicy":"on-request","sandboxMode":"workspace-write","sandboxSettings":{"writableRoots":["/tmp"],"networkAccess":true,"excludeTmpdirEnvVar":null,"excludeSlashTmp":false},"forcedChatgptWorkspaceId":"ws","forcedLoginMethod":"chatgpt","model":"gpt-5","modelReasoningEffort":"high","modelReasoningSummary":"auto","modelVerbosity":"low","tools":{"webSearch":true}}|}))
      && is_ok
           (A.guardian_execve_review_action_of_json
              (parse
                 {|{"source":"unifiedExec","program":"ls","argv":["-la"],"cwd":"/tmp"}|}))
      && is_ok
           (A.feedback_params_of_json
              (parse
                 {|{"classification":"bug","reason":null,"threadId":"t","includeLogs":true,"extraLogFiles":["/tmp/a.log"],"tags":{"a":"1"}}|}))
      && is_ok
           (A.thread_realtime_item_content_of_json
              (parse
                 {|{"type":"frame","channels":{"voice_transcript":{"role":"user","text":"hi"}}}|}))
      && is_ok
           (A.deferred_image_payload_of_json
              (parse
                 ({|{"type":"imageGeneration","id":"g","status":"completed","revisedPrompt":null,"imageRef":|}
                 ^ image_ref_wire
                 ^ {|,"failure":null,"savedPathUri":null,"savedPathDisplay":null,"generationId":null}|}))) );
    ( "unknown and duplicate-unknown fields ignored, foreign dropped",
      is_ok
        (A.login_api_key_params_of_json
           (parse {|{"apiKey":"k","futureField":1,"futureField":2}|}))
      && is_ok
           (A.mcp_server_refresh_params_of_json
              (parse {|{"futureField":1,"futureField":2}|}))
      && is_ok
           (A.agent_message_delta_extension_of_json
              (parse {|{"futureField":1}|}))
      && is_ok
           (A.thread_realtime_item_content_of_json
              (parse
                 {|{"type":"realtimeSessionStarted","text":"foreign"}|}))
      && is_ok
           (A.feedback_params_of_json
              (parse {|{"classification":"bug","futureField":1}|})) );
    ( "option fields absent or null are none",
      is_ok (A.user_saved_config_of_json (parse {|{}|}))
      && is_ok (A.sandbox_settings_of_json (parse {|{}|}))
      && is_ok (A.tools_of_json (parse {|{}|}))
      && (match
            A.feedback_params_of_json (parse {|{"classification":"bug"}|})
          with
          | Ok params ->
              params.A.reason = None && params.A.thread_id = None
              && params.A.extra_log_files = None && params.A.tags = None
          | Error _ -> false)
      && is_ok
           (A.guardian_mcp_tool_call_review_action_of_json
              (parse {|{"server":"s","toolName":"t"}|}))
      && is_ok
           (A.thread_items_list_page_of_json rows_of_json
              (parse {|{"data":[]}|}))
      && is_ok
           (A.thread_image_ref_of_json
              (parse {|{"turnId":"t","itemId":"i","index":0}|}))
      && is_ok
           (A.deferred_image_payload_of_json
              (parse
                 {|{"type":"userMessage","id":"m","content":[]}|})) );
    ( "serde defaults fill roots, logs, revision, detail, images",
      (match A.sandbox_settings_of_json (parse {|{}|}) with
       | Ok settings -> settings.A.writable_roots = []
       | Error _ -> false)
      && (match
            A.feedback_params_of_json (parse {|{"classification":"bug"}|})
          with
          | Ok params -> not params.A.include_logs
          | Error _ -> false)
      && (match
            A.thread_turns_list_page_of_json rows_of_json
              (parse {|{"data":[1]}|})
          with
          | Ok page -> page.A.items_revision = None
          | Error _ -> false)
      && is_ok
           (A.deferred_image_input_of_json
              (parse
                 ({|{"type":"image","imageRef":|} ^ image_ref_wire ^ {|}|})))
      && (match
            A.deferred_image_payload_of_json
              (parse
                 ({|{"type":"imageGeneration","id":"g","status":"completed","imageRef":|}
                 ^ image_ref_wire ^ {|}|}))
          with
          | Ok
              (A.Deferred_image_generation
                 { transparent_background; input_images; image_metadata;
                   saved_path; _ }) ->
              transparent_background = None && input_images = []
              && image_metadata = [] && saved_path = None
          | _ -> false) );
    ( "btreemap tags and image metadata last wins sorted",
      (match
         A.feedback_params_of_json
           (parse
              {|{"classification":"bug","tags":{"b":"1","a":"2","b":"3"}}|})
       with
       | Ok params ->
           params.A.tags = Some [ ("a", "2"); ("b", "3") ]
       | Error _ -> false)
      && (match
            A.deferred_image_payload_of_json
              (parse
                 ({|{"type":"imageGeneration","id":"g","status":"completed","imageRef":|}
                 ^ image_ref_wire
                 ^ {|,"imageMetadata":{"b":1,"a":2,"b":3}}|}))
          with
          | Ok (A.Deferred_image_generation { image_metadata; _ }) ->
              image_metadata
              = [ ("a", J.Number "2"); ("b", J.Number "3") ]
          | _ -> false) );
    ( "untagged list input tries user input before deferred",
      (match
         A.thread_list_input_of_json
           (parse {|{"type":"text","text":"hi"}|})
       with
       | Ok (A.Thread_list_input _) -> true
       | _ -> false)
      && (match
            A.thread_list_input_of_json
              (parse
                 ({|{"type":"image","imageRef":|} ^ image_ref_wire
                ^ {|,"detail":"high"}|}))
          with
          | Ok (A.Thread_list_deferred _) -> true
          | _ -> false)
      && (match
            A.thread_list_input_of_json
              (parse
                 ({|{"type":"image","url":"https://example.invalid/i.png","imageRef":|}
                 ^ image_ref_wire ^ {|}|}))
          with
          | Ok (A.Thread_list_input _) -> true
          | _ -> false)
      && A.forced_chatgpt_workspace_ids_of_json (parse {|"ws"|})
         = Ok (A.Forced_workspace_single "ws")
      && A.forced_chatgpt_workspace_ids_of_json (parse {|["a","b"]|})
         = Ok (A.Forced_workspace_multiple [ "a"; "b" ]) );
    (* ---- adversarial: forged wires must be intercepted ---- *)
    ( "login, logout and interrupt duplicate and forged fields",
      is_error
        (A.login_api_key_params_of_json
           (parse {|{"apiKey":"k","apiKey":"forged"}|}))
      && is_error (A.login_api_key_params_of_json (parse {|{"apiKey":7}|}))
      && is_error (A.login_api_key_params_of_json (parse {|{}|}))
      && is_error (A.login_api_key_params_of_json (parse {|"k"|}))
      && is_error
           (A.account_sessions_logout_params_of_json
              (parse {|{"sessionId":"s","sessionId":"forged"}|}))
      && is_error
           (A.interrupt_conversation_response_of_json
              (parse {|{"abortReason":"forged"}|}))
      && is_error
           (A.interrupt_conversation_response_of_json
              (parse
                 {|{"abortReason":"interrupted","abortReason":"replaced"}|})) );
    ( "sandbox settings roots strict absolute, bools strict",
      is_error
        (A.sandbox_settings_of_json
           (parse {|{"writableRoots":"/tmp"}|}))
      && is_error
           (A.sandbox_settings_of_json
              (parse {|{"writableRoots":[7,"/tmp"]}|}))
      && is_error
           (A.sandbox_settings_of_json
              (parse {|{"writableRoots":["relative/path"]}|}))
      && is_error
           (A.sandbox_settings_of_json
              (parse
                 {|{"writableRoots":["/tmp"],"writableRoots":["/etc"]}|}))
      && is_error
           (A.sandbox_settings_of_json
              (parse {|{"networkAccess":"yes"}|}))
      && is_error
           (A.sandbox_settings_of_json
              (parse {|{"networkAccess":true,"networkAccess":false}|})) );
    ( "saved config approval sandbox and enum provenance strict",
      is_error
        (A.user_saved_config_of_json
           (parse {|{"approvalPolicy":"forged"}|}))
      && is_error
           (A.user_saved_config_of_json
              (parse {|{"sandboxMode":"danger-full-accesss"}|}))
      && is_error
           (A.user_saved_config_of_json (parse {|{"sandboxMode":7}|}))
      && is_error
           (A.user_saved_config_of_json
              (parse {|{"forcedLoginMethod":"oauth"}|}))
      && is_error
           (A.user_saved_config_of_json
              (parse {|{"forcedChatgptWorkspaceId":[7]}|}))
      && is_error
           (A.user_saved_config_of_json
              (parse {|{"model":"gpt-5","model":"forged"}|}))
      && is_error (A.user_saved_config_of_json (parse {|{"model":7}|}))
      && is_error
           (A.user_saved_config_of_json
              (parse {|{"tools":{"webSearch":"yes"}}|}))
      && is_error
           (A.user_saved_config_of_json
              (parse {|{"sandboxSettings":{"networkAccess":"yes"}}|})) );
    ( "feedback include logs, log files and tags strict",
      is_error
        (A.feedback_params_of_json
           (parse {|{"classification":"bug","includeLogs":"yes"}|}))
      && is_error
           (A.feedback_params_of_json
              (parse {|{"classification":"bug","includeLogs":null}|}))
      && is_error
           (A.feedback_params_of_json
              (parse {|{"classification":"bug","extraLogFiles":[7]}|}))
      && is_error
           (A.feedback_params_of_json
              (parse {|{"classification":"bug","extraLogFiles":"/tmp/a"}|}))
      && is_error
           (A.feedback_params_of_json
              (parse {|{"classification":"bug","tags":{"a":7}}|}))
      && is_error
           (A.feedback_params_of_json
              (parse
                 {|{"classification":"bug","classification":"forged"}|}))
      && is_error
           (A.feedback_params_of_json
              (parse {|{"classification":"bug","reason":7}|})) );
    ( "guardian command and execve argv cwd source strict",
      is_error
        (A.guardian_command_review_action_of_json
           (parse
              {|{"source":"unified_exec","command":"ls","cwd":"/tmp"}|}))
      && is_error
           (A.guardian_command_review_action_of_json
              (parse
                 {|{"source":"shell","command":"ls","command":"rm","cwd":"/tmp"}|}))
      && is_error
           (A.guardian_execve_review_action_of_json
              (parse
                 {|{"source":"shell","program":"ls","cwd":"/tmp"}|}))
      && is_error
           (A.guardian_execve_review_action_of_json
              (parse
                 {|{"source":"shell","program":"ls","argv":"-la","cwd":"/tmp"}|}))
      && is_error
           (A.guardian_execve_review_action_of_json
              (parse
                 {|{"source":"shell","program":"ls","argv":[7],"cwd":"/tmp"}|}))
      && is_error
           (A.guardian_execve_review_action_of_json
              (parse
                 {|{"source":"shell","program":"ls","argv":[],"cwd":"relative"}|})) );
    ( "guardian patch and network files port protocol strict",
      is_error
        (A.guardian_apply_patch_review_action_of_json
           (parse {|{"cwd":"/tmp"}|}))
      && is_error
           (A.guardian_apply_patch_review_action_of_json
              (parse {|{"cwd":"/tmp","files":[7]}|}))
      && is_error
           (A.guardian_network_access_review_action_of_json
              (parse
                 {|{"target":"t","host":"h","protocol":"https","port":-1}|}))
      && is_error
           (A.guardian_network_access_review_action_of_json
              (parse
                 {|{"target":"t","host":"h","protocol":"https","port":65536}|}))
      && is_error
           (A.guardian_network_access_review_action_of_json
              (parse
                 {|{"target":"t","host":"h","protocol":"https","port":443.5}|}))
      && is_error
           (A.guardian_network_access_review_action_of_json
              (parse
                 {|{"target":"t","host":"h","protocol":"forged","port":443}|})) );
    ( "guardian mcp and permissions connector profile strict",
      is_error
        (A.guardian_mcp_tool_call_review_action_of_json
           (parse {|{"server":"s","toolName":"t","connectorId":7}|}))
      && is_error
           (A.guardian_mcp_tool_call_review_action_of_json
              (parse
                 {|{"server":"s","toolName":"t","toolTitle":"a","toolTitle":"b"}|}))
      && is_error
           (A.guardian_request_permissions_review_action_of_json
              (parse {|{"reason":7,"permissions":{}}|}))
      && is_error
           (A.guardian_request_permissions_review_action_of_json
              (parse
                 {|{"reason":null,"permissions":{"futureField":1}}|}))
      && is_error
           (A.guardian_request_permissions_review_action_of_json
              (parse {|{"reason":null}|})) );
    ( "list pages data cursors revision duplicate strict",
      is_error
        (A.thread_turns_list_page_of_json rows_of_json (parse {|{}|}))
      && is_error
           (A.thread_turns_list_page_of_json rows_of_json
              (parse {|{"data":[],"nextCursor":7}|}))
      && is_error
           (A.thread_turns_list_page_of_json rows_of_json
              (parse
                 {|{"data":[],"nextCursor":"a","nextCursor":"b"}|}))
      && is_error
           (A.thread_turns_list_page_of_json rows_of_json
              (parse {|{"data":[],"itemsRevision":7}|}))
      && is_error
           (A.thread_items_list_page_of_json rows_of_json
              (parse {|{"data":"rows"}|}))
      && is_error
           (A.thread_items_list_page_of_json rows_of_json
              (parse {|{"data":[],"backwardsCursor":7}|})) );
    ( "realtime frame channels snake case role text strict",
      is_error
        (A.thread_realtime_item_content_of_json
           (parse
              {|{"type":"frame","channels":{"voiceTranscript":{"role":"user","text":"hi"}}}|}))
      && is_error
           (A.thread_realtime_item_content_of_json
              (parse
                 {|{"type":"frame","channels":{"voice_transcript":{"role":"forged","text":"hi"}}}|}))
      && is_error
           (A.thread_realtime_item_content_of_json
              (parse
                 {|{"type":"frame","channels":{"voice_transcript":{"role":"user","text":7}}}|}))
      && is_error
           (A.thread_realtime_item_content_of_json
              (parse
                 {|{"type":"frame","channels":{"voice_transcript":{"role":"user","text":"hi"},"voice_transcript":{"role":"user","text":"forged"}}}|}))
      && is_error
           (A.thread_realtime_item_content_of_json
              (parse {|{"type":"frame"}|}))
      && (match
            A.thread_realtime_item_content_of_json
              (parse
                 {|{"type":"frame","channels":{"voice_transcript":{"role":"assistant","text":"hi"}}}|})
          with
          | Ok content ->
              A.thread_realtime_item_content_to_json content
              = parse
                  {|{"type":"frame","channels":{"voice_transcript":{"role":"assistant","text":"hi"}}}|}
          | Error _ -> false) );
    ( "realtime bem index and source event ids strict",
      is_error
        (A.thread_realtime_bem_item_presentation_of_json
           (parse {|{"type":"inlineVisualization"}|}))
      && is_error
           (A.thread_realtime_bem_item_presentation_of_json
              (parse {|{"type":"inlineVisualization","index":-1}|}))
      && is_error
           (A.thread_realtime_bem_item_presentation_of_json
              (parse {|{"type":"inlineVisualization","index":"3"}|}))
      && is_error
           (A.thread_realtime_bem_item_presentation_of_json
              (parse
                 {|{"type":"inlineVisualization","index":4294967296}|}))
      && is_error
           (A.thread_realtime_item_content_of_json
              (parse
                 {|{"type":"turnInputAccepted","handoffId":"h","turnId":"t","mode":"start","inputItemId":"i","input":"x"}|}))
      && is_error
           (A.thread_realtime_item_content_of_json
              (parse
                 {|{"type":"sessionInputSaved","reason":"chunk","sourceEventIds":[7],"inputItemId":"i","input":"x"}|})) );
    ( "realtime mode reason outcome duplicate type strict",
      is_error
        (A.thread_realtime_item_content_of_json
           (parse
              {|{"type":"turnInputAccepted","handoffId":"h","turnId":"t","mode":"forged","sourceEventIds":[],"inputItemId":"i","input":"x"}|}))
      && is_error
           (A.thread_realtime_item_content_of_json
              (parse
                 {|{"type":"sessionInputSaved","reason":"forged","sourceEventIds":[],"inputItemId":"i","input":"x"}|}))
      && is_error
           (A.thread_realtime_item_content_of_json
              (parse
                 {|{"type":"realtimeSessionClosed","outcome":"forged"}|}))
      && is_error
           (A.thread_realtime_item_content_of_json
              (parse
                 {|{"type":"bemItemPromoted","turnId":"t","turnId":"forged","itemId":"i","presentation":{"type":"wholeItem"}}|}))
      && is_error
           (A.thread_realtime_item_content_of_json
              (parse {|{"type":"forged"}|}))
      && is_error
           (A.thread_realtime_item_content_of_json (parse {|{"type":7}|})) );
    ( "thread image ref u32 fields strict",
      is_error
        (A.thread_image_ref_of_json
           (parse {|{"turnId":"t","itemId":"i","index":-1}|}))
      && is_error
           (A.thread_image_ref_of_json
              (parse {|{"turnId":"t","itemId":"i","index":1.5}|}))
      && is_error
           (A.thread_image_ref_of_json
              (parse {|{"turnId":"t","itemId":"i","index":"0"}|}))
      && is_error
           (A.thread_image_ref_of_json
              (parse
                 {|{"turnId":"t","itemId":"i","index":4294967296}|}))
      && is_error
           (A.thread_image_ref_of_json
              (parse
                 {|{"turnId":"t","itemId":"i","index":0,"width":"10"}|}))
      && is_error
           (A.thread_image_ref_of_json
              (parse
                 {|{"turnId":"t","itemId":"i","index":0,"height":-1}|}))
      && is_error
           (A.thread_image_ref_of_json
              (parse
                 {|{"turnId":"t","itemId":"i","index":0,"sourceKey":7}|}))
      && is_error
           (A.thread_image_ref_of_json
              (parse
                 {|{"turnId":"t","itemId":"i","index":0,"index":1}|})) );
    ( "deferred image detail and untagged input strict",
      is_error
        (A.deferred_image_input_of_json
           (parse
              ({|{"type":"image","imageRef":|} ^ image_ref_wire
             ^ {|,"detail":7}|})))
      && is_error
           (A.deferred_image_input_of_json
              (parse
                 ({|{"type":"image","imageRef":|} ^ image_ref_wire
                ^ {|,"detail":"huge"}|})))
      && is_error
           (A.deferred_image_input_of_json
              (parse
                 ({|{"type":"image","imageRef":|} ^ image_ref_wire
                ^ {|,"detail":"low","detail":"high"}|})))
      && is_error
           (A.thread_list_input_of_json (parse {|{"type":"bogus"}|}))
      && is_error (A.thread_list_input_of_json (parse {|42|}))
      && is_error
           (A.thread_list_input_of_json (parse {|{"type":"text"}|}))
      && is_error
           (A.thread_list_input_of_json
              (parse
                 {|{"type":"image","imageRef":{"turnId":"t","itemId":"i","index":-1}}|})) );
    ( "deferred user message content strict",
      is_error
        (A.deferred_image_payload_of_json
           (parse {|{"type":"userMessage","id":"m"}|}))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 {|{"type":"userMessage","id":"m","content":"x"}|}))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 {|{"type":"userMessage","id":"m","content":[{"type":"bogus"}]}|}))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 {|{"type":"userMessage","id":"m","clientId":7,"content":[]}|}))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 {|{"type":"userMessage","id":"m","id":"forged","content":[]}|})) );
    ( "deferred image generation scalar fields strict",
      is_error
        (A.deferred_image_payload_of_json
           (parse
              ({|{"type":"imageGeneration","id":"g","status":"completed","imageRef":|}
              ^ image_ref_wire
              ^ {|,"transparentBackground":"yes"}|})))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 ({|{"type":"imageGeneration","id":"g","status":"completed","imageRef":|}
                 ^ image_ref_wire ^ {|,"savedPath":"relative.png"}|})))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 ({|{"type":"imageGeneration","id":"g","status":"completed","imageRef":|}
                 ^ image_ref_wire ^ {|,"savedPath":7}|})))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 ({|{"type":"imageGeneration","id":"g","status":"completed","imageRef":|}
                 ^ image_ref_wire ^ {|,"savedPathDisplay":7}|})))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 ({|{"type":"imageGeneration","id":"g","status":7,"imageRef":|}
                 ^ image_ref_wire ^ {|}|})))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 ({|{"type":"imageGeneration","id":"g","status":"completed","imageRef":|}
                 ^ image_ref_wire ^ {|,"generationId":7}|}))) );
    ( "deferred image generation nested fields strict",
      is_error
        (A.deferred_image_payload_of_json
           (parse
              ({|{"type":"imageGeneration","id":"g","status":"completed","imageRef":|}
              ^ image_ref_wire ^ {|,"inputImages":"x"}|})))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 ({|{"type":"imageGeneration","id":"g","status":"completed","imageRef":|}
                 ^ image_ref_wire
                 ^ {|,"inputImages":[{"path":7,"sha256":"abc"}]}|})))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 ({|{"type":"imageGeneration","id":"g","status":"completed","imageRef":|}
                 ^ image_ref_wire ^ {|,"imageMetadata":[]}|})))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 ({|{"type":"imageGeneration","id":"g","status":"completed","imageRef":|}
                 ^ image_ref_wire
                 ^ {|,"failure":{"type":"forged","limitId":"l","resetsAt":null}}|})))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 ({|{"type":"imageGeneration","id":"g","status":"completed","imageRef":|}
                 ^ image_ref_wire
                 ^ {|,"failure":{"type":"usageLimitExceeded","limitId":7,"resetsAt":null}}|})))
      && is_error
           (A.deferred_image_payload_of_json
              (parse
                 ({|{"type":"imageGeneration","id":"g","status":"completed","imageRef":|}
                 ^ image_ref_wire
                 ^ {|,"savedPathUri":"https://example.invalid/i.png"}|}))) );
    ( "thread list item and entry shape strict",
      is_error (A.thread_list_item_of_json (parse {|42|}))
      && is_error (A.thread_list_item_of_json (parse {|{}|}))
      && is_error
           (A.thread_list_item_of_json
              (parse
                 {|{"type":"imageGeneration","id":"g","status":"completed","imageRef":{"turnId":"t","itemId":"i","index":-1}}|}))
      && is_error (A.thread_list_entry_of_json (parse {|42|}))
      && is_error (A.thread_list_entry_of_json (parse {|{}|}))
      && is_error
           (A.thread_list_entry_of_json
              (parse
                 {|{"turnId":7,"item":{"type":"agentMessage","id":"m","text":"hi"}}|}))
      && is_error
           (A.thread_list_entry_of_json
              (parse
                 {|{"turnId":"t","item":{"type":"agentMessage","id":"m","text":"hi"},"outputDeferred":"yes"}|}))
      && is_error
           (A.thread_list_entry_of_json
              (parse
                 {|{"turnId":"t","item":{"type":"agentMessage","id":"m","text":"hi"},"startedAtMs":"now"}|})) );
    ( "thread list turn and metadata page strict",
      is_ok
        (A.thread_list_turn_of_json
           (parse
              {|{"id":"u","items":[],"status":"completed","metadata":{"data":[],"nextCursor":null}}|}))
      && is_error (A.thread_list_turn_of_json (parse {|42|}))
      && is_error
           (A.thread_list_turn_of_json
              (parse {|{"items":[],"status":"completed"}|}))
      && is_error
           (A.thread_list_turn_of_json
              (parse
                 {|{"id":"u","items":[],"status":"completed","metadata":7}|}))
      && is_error
           (A.thread_list_turn_of_json
              (parse
                 {|{"id":"u","items":[],"status":"completed","metadata":{"data":"x"}}|}))
      && is_error
           (A.thread_list_turn_of_json
              (parse
                 {|{"id":"u","items":[],"status":"completed","metadata":{"data":[],"nextCursor":7}}|}))
      && is_error
           (A.thread_list_turn_of_json
              (parse
                 {|{"id":"u","items":[],"status":"completed","metadata":null,"metadata":null}|})) );
    ( "saved config nested duplicate fields strict",
      is_error
        (A.user_saved_config_of_json
           (parse
              {|{"tools":{"webSearch":true,"webSearch":false}}|}))
      && is_error
           (A.user_saved_config_of_json
              (parse
                 {|{"sandboxSettings":{},"sandboxSettings":{}}|}))
      && is_error
           (A.user_saved_config_of_json
              (parse
                 {|{"approvalPolicy":"never","approvalPolicy":"on-request"}|}))
      && is_error
           (A.tools_of_json
              (parse {|{"webSearch":true,"webSearch":false}|})) );
    ( "already strict enums and empty params non object",
      is_error (A.config_write_error_code_of_string "forged")
      && is_error (A.forced_login_method_of_string "oauth")
      && is_error (A.guardian_command_source_of_string "unified_exec")
      && is_error
           (A.mcp_server_refresh_params_of_json (parse {|[]|}))
      && is_error
           (A.agent_message_delta_extension_of_json (parse {|null|}))
      && is_error
           (A.forced_chatgpt_workspace_ids_of_json (parse {|7|}))
      && is_error
           (A.guardian_request_permissions_review_action_of_json
              (parse {|{"permissions":null}|})) );
  ]

let check_count = List.length checks
