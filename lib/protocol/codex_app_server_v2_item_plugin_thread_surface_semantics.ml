(* Shallow-pin deepening round 17 (2026-12-25), protocol
   line: executable semantic 1:1 pins for the remaining 67
   Registered_semantics cases of app-server-protocol
   protocol/v2/tests.rs
   (answer_moderation_preserves_the_display_instruction ..
   an_undated_live_voice_item_preserves_its_wire_shape),
   which completes that file. Each check is named by its
   upstream test fn and transcribes that test's assertion
   semantics against the production bodies in
   Codex_app_server_v2_item_plugin_codecs and
   Codex_app_server_v2_thread_turn_codecs (plus the
   round-15/16 wire codecs and the TurnItem ->
   ThreadItemPayload conversion in
   Codex_app_server_event_mapping). Modelled deltas pinned
   at their observable surface, as in prior rounds: typed
   values are their normalized camelCase wire JSON, core
   values are their snake_case wire JSON, absolute-path
   fixtures are native paths on this host, generated
   ThreadIds are fixed UUID strings, and JSON equality is
   canonical. Absent-vs-null is asserted where upstream
   serde skips or older-server defaults fill. Deviations
   found by these pins are fixed in the production bodies,
   not in the pins (see COVERAGE.md round 17).
   ococ overlap (registered only, per standing rule): ococ
   has no codex app-server v2 wire surface; nothing
   reused. *)

module J = Codex_json
module W = Codex_app_server_v2_wire_codecs
module C = Codex_app_server_v2_item_plugin_codecs
module T = Codex_app_server_v2_thread_turn_codecs
module Mapping = Codex_app_server_event_mapping

let all cases = List.for_all (fun ok -> ok) cases

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let rec canonical = function
  | J.Object fields ->
      J.Object
        (List.sort (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (key, value) -> (key, canonical value)) fields))
  | J.Array values -> J.Array (List.map canonical values)
  | other -> other

let json_eq a b = canonical a = canonical b
let ok_json = function Ok value -> value | Error _ -> J.Null
let is_error = function Error _ -> true | Ok _ -> false

let field json key =
  match J.find key json with Some value -> value | None -> J.Null

let has_field json key =
  match J.find key json with Some _ -> true | None -> false

let round_trip codec text =
  let value = parse text in
  json_eq (ok_json (codec value)) value

let contains haystack needle =
  let n = String.length needle and m = String.length haystack in
  let rec go i =
    i + n <= m && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let checks =
  [
    ( "answer_moderation_preserves_the_display_instruction",
      all
        (List.map
           (fun display ->
             let moderated = display <> "null" in
             let stored =
               parse
                 (Printf.sprintf
                    {|{"moderated":%b,"display":%s,"promptWellbeingResults":null}|}
                    moderated display)
             in
             let with_extra =
               if moderated then
                 (* additionalV1Field inside display is dropped *)
                 let text =
                   Printf.sprintf
                     {|{"moderated":true,"display":%s}|} display
                 in
                 let json = parse text in
                 let display_json = field json "display" in
                 let display_json =
                   match display_json with
                   | J.Object fields ->
                       J.Object
                         (fields @ [ ("additionalV1Field", J.Bool true) ])
                   | other -> other
                 in
                 J.Object
                   [ ("moderated", J.Bool true);
                     ("display", display_json) ]
               else parse {|{"moderated":false,"display":null}|}
             in
             let core =
               ok_json (C.core_agent_message_moderation_of_json with_extra)
             in
             json_eq (C.agent_message_moderation_of_core core) stored)
           [ "null";
             {|{"version":1,"mode":"show","trustedContacts":"check","annotation":{"kind":"wellbeingHelpline","subject":"prompt"}}|};
             {|{"version":1,"mode":"hide","replacement":{"kind":"wellbeingPromptHelpline"}}|};
             {|{"version":1,"mode":"block","reason":{"kind":"protection","protectionType":"omnimod"}}|};
             {|{"version":1,"mode":"block","reason":{"kind":"cyber","trustedAccess":false}}|}
           ]) );
    ( "prompt_wellbeing_results_round_trip_with_or_without_display",
      all
        (List.map
           (fun display ->
             let stored =
               parse
                 (Printf.sprintf
                    {|{"moderated":true,"display":%s,"promptWellbeingResults":[{"inputItemId":"msg_input_1","labels":[],"scores":{"U-S4":0.1}}]}|}
                    display)
             in
             let core =
               ok_json (C.core_agent_message_moderation_of_json stored)
             in
             let decision =
               ok_json (C.agent_message_moderation_of_json core)
             in
             json_eq decision stored)
           [ {|{"version":1,"mode":"show","trustedContacts":"check"}|};
             "null" ]) );
    ( "agent_message_without_a_saved_cwd_preserves_its_workspace_roots",
      let message =
        ok_json
          (C.thread_item_payload_of_json
             (parse
                {|{"type":"agentMessage","id":"previous","text":"Older reply","fileEnvironment":{"environmentId":"remote","workspaceRoots":["/repo"]}}|}))
      in
      json_eq (field message "fileEnvironment")
        (parse
           {|{"environmentId":"remote","cwd":null,"workspaceRoots":["/repo"]}|})
    );
    ( "core_turn_item_into_thread_item_converts_supported_variants",
      let payload_of core =
        Mapping.thread_item_payload_of_turn_item (parse core)
      in
      let user =
        payload_of
          {|{"type":"UserMessage","id":"user-1","client_id":"client-message-1","content":[{"type":"text","text":"hello","text_elements":[]},{"type":"image","image_url":"https://example.com/image.png","detail":"original"},{"type":"local_image","path":"local/image.png","detail":"original"},{"type":"audio","audio_url":"data:audio/wav;base64,AAA"},{"type":"audio","file_id":"file_audio"},{"type":"local_audio","path":"local/audio.mp3"},{"type":"skill","name":"skill-creator","path":"/repo/.codex/skills/skill-creator/SKILL.md"},{"type":"mention","name":"Demo App","path":"app://demo-app"}]}|}
      in
      let agent =
        payload_of
          {|{"type":"AgentMessage","id":"agent-1","content":[{"type":"Text","text":"Hello "},{"type":"Text","text":"world"}]}|}
      in
      let agent_with_phase =
        payload_of
          {|{"type":"AgentMessage","moderation":{"moderated":true},"id":"agent-2","content":[{"type":"Text","text":"final"}],"phase":"final_answer","memory_citation":{"entries":[{"path":"MEMORY.md","line_start":1,"line_end":2,"note":"summary"}],"rollout_ids":["rollout-1"]}}|}
      in
      let async_item =
        payload_of
          {|{"type":"AgentMessage","id":"async-1","content":[{"type":"Text","text":"Which?"}],"phase":"final_answer","delivery":"async","questions":[{"title":"Which?","options":null}],"file_environment":{"environment_id":"desktop","cwd":"C:\\analysis\\data","workspace_roots":["C:\\analysis"]}}|}
      in
      let async_wire =
        parse
          {|{"type":"agentMessage","id":"async-1","text":"Which?","phase":"final_answer","moderation":null,"memoryCitation":null,"delivery":"async","questions":[{"title":"Which?","options":null}],"fileEnvironment":{"environmentId":"desktop","cwd":"C:\\analysis\\data","workspaceRoots":["C:\\analysis"]}}|}
      in
      let old_item =
        ok_json
          (C.thread_item_payload_of_json
             (parse
                {|{"type":"agentMessage","id":"old-1","text":"An old message"}|}))
      in
      let reasoning =
        payload_of
          {|{"type":"Reasoning","id":"reasoning-1","summary_text":["line one","line two"],"raw_content":[]}|}
      in
      let command_core =
        parse
          {|{"type":"CommandExecution","executor_environment_id":"launch-environment","id":"exec-1","plugin_id":"sample@openai-curated","script_path":"scripts/run.py","process_id":"pid-1","command":["git","-c","http.extraHeader=Authorization: Bearer abcdefghijklmnop","-c","http.extraHeader=X-Trace:example","push"],"cwd":"file:///tmp","parsed_cmd":[{"type":"unknown","cmd":"git -c 'http.extraHeader=Authorization: Bearer abcdefghijklmnop' -c http.extraHeader=X-Trace:example push"}],"source":"agent","status":"completed","aggregated_output":"done\n","exit_code":0,"duration":{"secs":0,"nanos":5000000}}|}
      in
      let command =
        Mapping.thread_item_payload_of_turn_item command_core
      in
      let dynamic =
        payload_of
          {|{"type":"DynamicToolCall","id":"dynamic-1","namespace":"apps","tool":"lookup","arguments":{"id":"123"},"status":"completed","content_items":[{"type":"inputText","text":"ok"},{"type":"inputImage","image_url":"data:image/png;base64,AAA"},{"type":"inputAudio","audio_url":"data:audio/wav;base64,YXVkaW8="}],"success":true,"duration":{"secs":0,"nanos":5000000}}|}
      in
      let sender = "00000000-0000-0000-0000-000000000001" in
      let receiver = "00000000-0000-0000-0000-000000000002" in
      let collab =
        payload_of
          (Printf.sprintf
             {|{"type":"CollabAgentToolCall","id":"collab-1","tool":"send_input","status":"completed","sender_thread_id":"%s","receiver_thread_ids":["%s"],"receiver_agents":[],"prompt":"continue","agents_states":{"%s":{"completed":null}}}|}
             sender receiver receiver)
      in
      let activity =
        payload_of
          (Printf.sprintf
             {|{"type":"SubAgentActivity","model":"gpt-5","reasoning_effort":"high","id":"activity-1","kind":"started","agent_thread_id":"%s","agent_path":"/root/worker"}|}
             receiver)
      in
      let old_activity =
        payload_of
          (Printf.sprintf
             {|{"type":"SubAgentActivity","id":"old-activity","kind":"started","agent_thread_id":"%s","agent_path":"/root/worker"}|}
             receiver)
      in
      let old_wire_activity =
        ok_json
          (C.thread_item_payload_of_json
             (parse
                (Printf.sprintf
                   {|{"type":"subAgentActivity","id":"old-activity","kind":"started","agentThreadId":"%s","agentPath":"/root/worker"}|}
                   receiver)))
      in
      let search =
        payload_of
          {|{"type":"WebSearch","id":"search-1","query":"docs","action":{"type":"search","query":"docs"},"results":[{"type":"text_result","ref_id":"turn0search0","url":"https://example.com/docs"}]}|}
      in
      let expected_search =
        parse
          {|{"type":"webSearch","id":"search-1","query":"docs","action":{"type":"search","query":"docs","queries":null},"results":[{"type":"text_result","ref_id":"turn0search0","url":"https://example.com/docs"}]}|}
      in
      let extension_search =
        payload_of
          {|{"kind":"web.search","id":"search-1","query":"docs","action":{"type":"search","query":"docs","queries":null},"results":[{"type":"text_result","ref_id":"turn0search0","url":"https://example.com/docs"}]}|}
      in
      let image_view =
        payload_of
          {|{"type":"ImageView","id":"view-image-1","path":"file:///tmp/view-image.png"}|}
      in
      let file_change =
        payload_of
          {|{"type":"FileChange","id":"patch-1","changes":{"README.md":{"type":"add","content":"hello\n"}},"status":"completed","stdout":"Done!","stderr":""}|}
      in
      let mcp =
        payload_of
          {|{"type":"McpToolCall","id":"mcp-1","server":"server","environment_id":"remote","tool":"tool","arguments":{"arg":"value"},"connector_id":"calendar","mcp_app_resource_uri":"app://connector","link_id":"link_calendar","app_name":"Calendar","action_name":"create_event","plugin_id":"sample@test","read_only_hint":true,"status":"in_progress"}|}
      in
      let mcp_completed =
        payload_of
          {|{"type":"McpToolCall","id":"mcp-2","server":"server","tool":"tool","arguments":null,"read_only_hint":false,"status":"completed","result":{"content":[{"type":"text","text":"ok"}],"structured_content":{"ok":true},"is_error":false,"meta":{"trace":"1"}},"duration":{"secs":0,"nanos":42000000}}|}
      in
      all
        [ json_eq user
            (parse
               {|{"type":"userMessage","id":"user-1","clientId":"client-message-1","content":[{"type":"text","text":"hello","textElements":[]},{"type":"image","url":"https://example.com/image.png","detail":"original"},{"type":"localImage","path":"local/image.png","detail":"original"},{"type":"audio","url":"data:audio/wav;base64,AAA"},{"type":"audio","fileId":"file_audio"},{"type":"localAudio","path":"local/audio.mp3"},{"type":"skill","name":"skill-creator","path":"/repo/.codex/skills/skill-creator/SKILL.md"},{"type":"mention","name":"Demo App","path":"app://demo-app"}]}|});
          field agent "moderation" = J.Null;
          json_eq agent
            (parse
               {|{"type":"agentMessage","moderation":null,"id":"agent-1","text":"Hello world","phase":null,"memoryCitation":null,"delivery":null,"questions":null,"fileEnvironment":null}|});
          json_eq agent_with_phase
            (parse
               {|{"type":"agentMessage","moderation":{"promptWellbeingResults":null,"moderated":true,"display":null},"id":"agent-2","text":"final","phase":"final_answer","memoryCitation":{"entries":[{"path":"MEMORY.md","lineStart":1,"lineEnd":2,"note":"summary"}],"threadIds":["rollout-1"]},"delivery":null,"questions":null,"fileEnvironment":null}|});
          json_eq async_item async_wire;
          json_eq
            (ok_json (C.thread_item_payload_of_json async_wire))
            async_item;
          field old_item "questions" = J.Null
          && field old_item "fileEnvironment" = J.Null;
          json_eq reasoning
            (parse
               {|{"type":"reasoning","id":"reasoning-1","summary":["line one","line two"],"content":[]}|});
          not
            (contains
               (J.to_string
                  (Mapping.core_turn_item_to_json command_core))
               "launch-environment");
          not (contains (J.to_string command) "launch-environment");
          json_eq command
            (parse
               {|{"type":"commandExecution","id":"exec-1","pluginId":"sample@openai-curated","scriptPath":"scripts/run.py","command":"git -c 'http.extraHeader=Authorization: Bearer [REDACTED_SECRET]' -c 'http.extraHeader=X-Trace:example' push","cwd":"/tmp","processId":"pid-1","source":"agent","status":"completed","commandActions":[{"type":"unknown","command":"git -c 'http.extraHeader=Authorization: Bearer [REDACTED_SECRET]' -c http.extraHeader=X-Trace:example push"}],"aggregatedOutput":"done\n","exitCode":0,"durationMs":5}|});
          json_eq dynamic
            (parse
               {|{"type":"dynamicToolCall","id":"dynamic-1","namespace":"apps","tool":"lookup","arguments":{"id":"123"},"status":"completed","contentItems":[{"type":"inputText","text":"ok"},{"type":"inputImage","imageUrl":"data:image/png;base64,AAA"},{"type":"inputAudio","audioUrl":"data:audio/wav;base64,YXVkaW8="}],"success":true,"durationMs":5}|});
          json_eq collab
            (parse
               (Printf.sprintf
                  {|{"type":"collabAgentToolCall","id":"collab-1","tool":"sendInput","status":"completed","senderThreadId":"%s","receiverThreadIds":["%s"],"prompt":"continue","model":null,"reasoningEffort":null,"agentsStates":{"%s":{"status":"completed","message":null}}}|}
                  sender receiver receiver));
          json_eq activity
            (parse
               (Printf.sprintf
                  {|{"type":"subAgentActivity","model":"gpt-5","reasoningEffort":"high","id":"activity-1","kind":"started","agentThreadId":"%s","agentPath":"/root/worker"}|}
                  receiver));
          json_eq old_activity old_wire_activity;
          json_eq search expected_search;
          json_eq extension_search expected_search;
          json_eq image_view
            (parse
               {|{"type":"imageView","id":"view-image-1","path":"/tmp/view-image.png","pathUri":null}|});
          json_eq file_change
            (parse
               {|{"type":"fileChange","id":"patch-1","changes":[{"path":"README.md","pathUri":null,"kind":{"type":"add"},"diff":"hello\n"}],"status":"completed"}|});
          json_eq mcp
            (parse
               {|{"type":"mcpToolCall","id":"mcp-1","server":"server","environmentId":"remote","tool":"tool","status":"inProgress","arguments":{"arg":"value"},"appContext":{"connectorId":"calendar","linkId":"link_calendar","resourceUri":"app://connector","appName":"Calendar","actionName":"create_event"},"mcpAppResourceUri":"app://connector","mcpAppUi":null,"pluginId":"sample@test","readOnlyHint":true,"result":null,"error":null,"durationMs":null}|});
          json_eq mcp_completed
            (parse
               {|{"type":"mcpToolCall","id":"mcp-2","server":"server","environmentId":null,"tool":"tool","status":"completed","arguments":null,"appContext":null,"mcpAppUi":null,"pluginId":null,"readOnlyHint":false,"result":{"content":[{"type":"text","text":"ok"}],"structuredContent":{"ok":true},"meta":{"trace":"1"}},"error":null,"durationMs":42}|})
        ] );
    ( "unsupported_answer_display_leaves_the_answer_restricted",
      all
        (List.map
           (fun display ->
             let parsed =
               ok_json
                 (C.agent_message_moderation_of_json
                    (parse
                       (Printf.sprintf
                          {|{"moderated":false,"display":%s}|} display)))
             in
             field parsed "moderated" = J.Bool true
             && field parsed "display" = J.Null)
           [ {|{"version":2,"mode":"show","trustedContacts":"skip"}|};
             {|{"version":1,"mode":"unknown"}|} ]) );
    ( "mcp_tool_call_app_context_serializes_connector_id",
      round_trip C.thread_item_payload_of_json
        {|{"type":"mcpToolCall","id":"mcp-1","server":"codex_apps","environmentId":null,"tool":"calendar.create_event","status":"inProgress","arguments":{},"appContext":{"connectorId":"calendar","linkId":"link_calendar","resourceUri":"app://connector","appName":"Calendar","actionName":"create_event"},"mcpAppResourceUri":"app://connector","mcpAppUi":null,"pluginId":null,"readOnlyHint":false,"result":null,"error":null,"durationMs":null}|}
    );
    ( "mcp_tool_call_app_context_serializes_missing_mixed_version_fields_as_null",
      round_trip C.mcp_tool_call_app_context_of_json
        {|{"connectorId":"calendar","linkId":null,"resourceUri":null,"appName":null,"actionName":null}|}
    );
    ( "user_input_image_references_round_trip_with_stable_wire_shapes",
      all
        [ round_trip C.user_input_of_json
            {|{"type":"image","url":"data:image/png;base64,AAA","detail":"high"}|};
          round_trip C.user_input_of_json
            {|{"type":"image","fileId":"file_123","detail":"original"}|}
        ] );
    ( "file_image_user_input_converts_both_directions",
      let app =
        parse {|{"type":"image","fileId":"file_123","detail":"high"}|}
      in
      let core =
        parse {|{"type":"image","file_id":"file_123","detail":"high"}|}
      in
      json_eq (ok_json (C.user_input_into_core app)) core
      && json_eq (ok_json (C.user_input_of_core core)) app );
    ( "user_input_into_core_preserves_media_fields",
      all
        [ json_eq
            (ok_json
               (C.user_input_into_core
                  (parse
                     {|{"type":"image","url":"https://example.com/image.png","detail":"original"}|})))
            (parse
               {|{"type":"image","image_url":"https://example.com/image.png","detail":"original"}|});
          json_eq
            (ok_json
               (C.user_input_into_core
                  (parse
                     {|{"type":"localImage","path":"local/image.png","detail":"original"}|})))
            (parse
               {|{"type":"local_image","path":"local/image.png","detail":"original"}|});
          json_eq
            (ok_json
               (C.user_input_into_core
                  (parse
                     {|{"type":"audio","url":"data:audio/wav;base64,AAA"}|})))
            (parse
               {|{"type":"audio","audio_url":"data:audio/wav;base64,AAA"}|});
          json_eq
            (ok_json
               (C.user_input_into_core
                  (parse
                     {|{"type":"localAudio","path":"local/audio.mp3"}|})))
            (parse {|{"type":"local_audio","path":"local/audio.mp3"}|})
        ] );
    ( "hook_handler_metadata_only_exposes_async_for_commands",
      all
        [ round_trip C.hook_handler_metadata_of_json
            {|{"handlerType":"command","command":"echo hello","async":true}|};
          json_eq
            (ok_json
               (C.hook_handler_metadata_of_json
                  (parse
                     {|{"handlerType":"command","command":"echo hello"}|})))
            (parse
               {|{"handlerType":"command","command":"echo hello","async":false}|});
          round_trip C.hook_handler_metadata_of_json
            {|{"handlerType":"mcpTool","server":"security","tool":"scan"}|}
        ] );
    ( "skills_list_params_serialization_uses_force_reload",
      all
        [ json_eq
            (ok_json
               (C.skills_list_params_of_json
                  (parse {|{"cwds":[],"forceReload":false}|})))
            (parse {|{}|});
          round_trip C.skills_list_params_of_json
            {|{"cwds":["/repo"],"forceReload":true}|} ] );
    ( "skills_extra_roots_set_params_serialization_uses_extra_roots",
      round_trip C.skills_extra_roots_set_params_of_json
        {|{"extraRoots":["/tmp/skills"]}|} );
    ( "skills_extra_roots_set_params_rejects_relative_roots",
      is_error
        (C.skills_extra_roots_set_params_of_json
           (parse {|{"extraRoots":["relative/path"]}|})) );
    ( "plugin_source_serializes_local_git_npm_and_remote_variants",
      all
        [ round_trip C.plugin_source_of_json
            {|{"type":"local","path":"/plugins/linear"}|};
          round_trip C.plugin_source_of_json
            {|{"type":"git","url":"https://github.com/openai/example.git","path":"plugins/example","refName":"main","sha":"abc123"}|};
          round_trip C.plugin_source_of_json
            {|{"type":"npm","package":"@acme/plugin","version":"^1.2.0","registry":"https://npm.example.com"}|};
          round_trip C.plugin_source_of_json {|{"type":"remote"}|} ] );
    ( "marketplace_add_params_serialization_uses_optional_ref_name_and_sparse_paths",
      all
        [ round_trip C.marketplace_add_params_of_json
            {|{"source":"owner/repo","refName":null,"sparsePaths":null}|};
          round_trip C.marketplace_add_params_of_json
            {|{"source":"owner/repo","refName":"main","sparsePaths":["plugins/foo"]}|}
        ] );
    ( "marketplace_upgrade_params_serialization_uses_optional_marketplace_name",
      all
        [ round_trip C.marketplace_upgrade_params_of_json
            {|{"marketplaceName":null}|};
          json_eq
            (ok_json (C.marketplace_upgrade_params_of_json (parse "{}")))
            (parse {|{"marketplaceName":null}|});
          round_trip C.marketplace_upgrade_params_of_json
            {|{"marketplaceName":"debug"}|} ] );
    ( "plugin_marketplace_entry_serializes_remote_only_path_as_null",
      round_trip C.plugin_marketplace_entry_of_json
        {|{"name":"openai-curated-remote","path":null,"interface":null,"plugins":[]}|}
    );
    ( "plugin_interface_serializes_local_paths_and_remote_urls_separately",
      round_trip C.plugin_interface_of_json
        {|{"displayName":"Linear","shortDescription":null,"longDescription":null,"developerName":null,"category":"Productivity","capabilities":[],"websiteUrl":null,"privacyPolicyUrl":null,"termsOfServiceUrl":null,"defaultPrompt":null,"brandColor":null,"composerIcon":"/plugins/linear/icon.png","composerIconUrl":"https://example.com/linear/icon.png","logo":null,"logoDark":"/plugins/linear/logo-dark.png","logoUrl":"https://example.com/linear/logo.png","logoUrlDark":"https://example.com/linear/logo-dark.png","screenshots":[],"screenshotUrls":["https://example.com/linear/screenshot.png"]}|}
    );
    ( "plugin_list_params_ignore_removed_force_remote_sync_field",
      json_eq
        (ok_json
           (C.plugin_list_params_of_json
              (parse {|{"cwds":null,"forceRemoteSync":true}|})))
        (parse {|{"cwds":null,"marketplaceKinds":null}|}) );
    ( "plugin_list_params_deserializes_force_refetch",
      json_eq
        (ok_json
           (C.plugin_list_params_of_json
              (parse {|{"forceRefetch":true}|})))
        (parse
           {|{"cwds":null,"marketplaceKinds":null,"forceRefetch":true}|})
    );
    ( "plugin_list_params_serializes_marketplace_kind_filter",
      round_trip C.plugin_list_params_of_json
        {|{"cwds":null,"marketplaceKinds":["local","vertical","workspace-directory","shared-with-me","created-by-me-remote"]}|}
    );
    ( "plugin_installed_params_serializes_install_suggestion_names",
      round_trip C.plugin_installed_params_of_json
        {|{"cwds":null,"installSuggestionPluginNames":["computer-use","chrome"]}|}
    );
    ( "plugin_read_params_serialization_uses_install_source_fields",
      all
        [ round_trip C.plugin_read_params_of_json
            {|{"marketplacePath":"/plugins/marketplace.json","remoteMarketplaceName":null,"pluginName":"gmail"}|};
          json_eq
            (ok_json
               (C.plugin_read_params_of_json
                  (parse
                     {|{"marketplacePath":"/plugins/marketplace.json","pluginName":"gmail","forceRemoteSync":true}|})))
            (parse
               {|{"marketplacePath":"/plugins/marketplace.json","remoteMarketplaceName":null,"pluginName":"gmail"}|});
          json_eq
            (ok_json
               (C.plugin_read_params_of_json
                  (parse
                     {|{"remoteMarketplaceName":"openai-curated-remote","pluginName":"gmail"}|})))
            (parse
               {|{"marketplacePath":null,"remoteMarketplaceName":"openai-curated-remote","pluginName":"gmail"}|})
        ] );
    ( "plugin_install_params_serialization_omits_force_remote_sync",
      all
        [ round_trip C.plugin_install_params_of_json
            {|{"marketplacePath":"/plugins/marketplace.json","remoteMarketplaceName":null,"installAttemptId":"94c79f7b-cceb-4415-9a3e-b51b2f718d43","pluginName":"gmail"}|};
          json_eq
            (ok_json
               (C.plugin_install_params_of_json
                  (parse
                     {|{"marketplacePath":"/plugins/marketplace.json","pluginName":"gmail","forceRemoteSync":true}|})))
            (parse
               {|{"marketplacePath":"/plugins/marketplace.json","remoteMarketplaceName":null,"installAttemptId":null,"pluginName":"gmail"}|});
          json_eq
            (ok_json
               (C.plugin_install_params_of_json
                  (parse
                     {|{"remoteMarketplaceName":"openai-curated-remote","pluginName":"gmail","forceRemoteSync":true}|})))
            (parse
               {|{"marketplacePath":null,"remoteMarketplaceName":"openai-curated-remote","installAttemptId":null,"pluginName":"gmail"}|})
        ] );
    ( "plugin_skill_read_params_serialization_uses_remote_plugin_id",
      round_trip C.plugin_skill_read_params_of_json
        {|{"remoteMarketplaceName":"openai-curated-remote","remotePluginId":"plugins~Plugin_00000000000000000000000000000000","skillName":"plan-work"}|}
    );
    ( "plugin_share_params_and_response_serialization_use_camel_case_fields",
      all
        [ round_trip C.plugin_share_save_params_of_json
            {|{"pluginPath":"/plugins/gmail","remotePluginId":null,"discoverability":null,"shareTargets":null}|};
          round_trip C.plugin_share_save_params_of_json
            {|{"pluginPath":"/plugins/gmail","remotePluginId":"plugins~Plugin_00000000000000000000000000000000","discoverability":"PRIVATE","shareTargets":[{"principalType":"user","principalId":"user-1","role":"reader"},{"principalType":"group","principalId":"group-1","role":"reader"}]}|};
          round_trip C.plugin_share_save_response_of_json
            {|{"remotePluginId":"plugins~Plugin_00000000000000000000000000000000","shareUrl":"","canPublishToWorkspace":true}|};
          round_trip C.plugin_share_update_targets_params_of_json
            {|{"remotePluginId":"plugins~Plugin_00000000000000000000000000000000","discoverability":"UNLISTED","shareTargets":[{"principalType":"group","principalId":"group-1","role":"editor"}]}|};
          round_trip C.plugin_share_update_targets_response_of_json
            {|{"principals":[{"principalType":"user","principalId":"user-1","role":"owner","name":"Gavin"}],"discoverability":"UNLISTED"}|};
          json_eq
            (ok_json (C.plugin_share_list_params_of_json (parse "{}")))
            (parse "{}");
          round_trip C.plugin_share_checkout_params_of_json
            {|{"remotePluginId":"plugins~Plugin_00000000000000000000000000000000"}|};
          round_trip C.plugin_share_checkout_response_of_json
            {|{"remotePluginId":"plugins~Plugin_00000000000000000000000000000000","pluginId":"gmail@codex-curated","pluginName":"gmail","pluginPath":"/Users/me/plugins/gmail","marketplaceName":"codex-curated","marketplacePath":"/Users/me/.agents/plugins/marketplace.json","remoteVersion":"1.2.3"}|};
          round_trip C.plugin_share_delete_params_of_json
            {|{"remotePluginId":"plugins~Plugin_00000000000000000000000000000000"}|}
        ] );
    ( "plugin_share_list_response_serializes_share_items",
      round_trip C.plugin_share_list_response_of_json
        {|{"data":[{"plugin":{"id":"gmail@openai-curated-remote","remotePluginId":"plugins~Plugin_00000000000000000000000000000000","version":null,"localVersion":null,"name":"gmail","shareContext":null,"source":{"type":"remote"},"installed":false,"installedAt":null,"enabled":false,"installPolicy":"AVAILABLE","installPolicySource":"WORKSPACE_SETTING","mustShowInstallationInterstitial":null,"authPolicy":"ON_USE","availability":"AVAILABLE","disabledReason":null,"eligiblePlanTypes":null,"interface":null,"keywords":[]},"localPluginPath":null}]}|}
    );
    ( "plugin_summary_defaults_missing_availability_to_available",
      let summary =
        ok_json
          (C.plugin_summary_of_json
             (parse
                {|{"id":"plugins~Plugin_00000000000000000000000000000000","name":"gmail","source":{"type":"remote"},"installed":false,"enabled":false,"installPolicy":"AVAILABLE","authPolicy":"ON_USE","interface":null}|}))
      in
      all
        [ field summary "availability" = J.String "AVAILABLE";
          field summary "installedAt" = J.Null;
          field summary "localVersion" = J.Null;
          field summary "shareContext" = J.Null;
          field summary "mustShowInstallationInterstitial" = J.Null;
          field summary "disabledReason" = J.Null;
          field summary "eligiblePlanTypes" = J.Null ] );
    ( "plugin_summary_round_trips_plan_eligibility_metadata",
      let value =
        parse
          {|{"id":"gmail@openai-curated-remote","remotePluginId":"plugins~Plugin_00000000000000000000000000000000","version":null,"localVersion":null,"name":"gmail","shareContext":null,"source":{"type":"remote"},"installed":false,"installedAt":null,"enabled":false,"installPolicy":"NOT_AVAILABLE","installPolicySource":null,"mustShowInstallationInterstitial":null,"authPolicy":"ON_USE","availability":"DISABLED_BY_ADMIN","disabledReason":"plan_not_eligible","eligiblePlanTypes":["plus","pro","enterprise_cbp_automation"],"interface":null,"keywords":[]}|}
      in
      let summary = ok_json (C.plugin_summary_of_json value) in
      field summary "disabledReason" = J.String "plan_not_eligible"
      && json_eq summary value );
    ( "plugin_availability_deserializes_enabled_alias",
      let availability =
        ok_json (C.plugin_availability_of_json (J.String "ENABLED"))
      in
      availability = J.String "AVAILABLE"
      && ok_json (C.plugin_availability_to_json availability)
         = J.String "AVAILABLE" );
    ( "plugin_uninstall_params_serialization_omits_force_remote_sync",
      all
        (List.concat_map
           (fun plugin_id ->
             [ round_trip C.plugin_uninstall_params_of_json
                 (Printf.sprintf {|{"pluginId":"%s"}|} plugin_id);
               json_eq
                 (ok_json
                    (C.plugin_uninstall_params_of_json
                       (parse
                          (Printf.sprintf
                             {|{"pluginId":"%s","forceRemoteSync":true}|}
                             plugin_id))))
                 (parse (Printf.sprintf {|{"pluginId":"%s"}|} plugin_id))
             ])
           [ "gmail@openai-curated"; "plugins~Plugin_gmail" ]) );
    ( "marketplace_remove_response_serializes_nullable_installed_root",
      all
        [ round_trip C.marketplace_remove_response_of_json
            {|{"marketplaceName":"debug","installedRoot":"/tmp/marketplaces/debug"}|};
          round_trip C.marketplace_remove_response_of_json
            {|{"marketplaceName":"debug","installedRoot":null}|} ] );
    ( "marketplace_upgrade_response_serializes_camel_case_fields",
      round_trip C.marketplace_upgrade_response_of_json
        {|{"selectedMarketplaces":["debug"],"upgradedRoots":["/tmp/marketplaces/debug"],"errors":[{"marketplaceName":"broken","message":"failed to clone"}]}|}
    );
    ( "codex_error_info_serializes_http_status_code_in_camel_case",
      json_eq
        (ok_json
           (C.codex_error_info_of_core
              (parse
                 {|{"response_too_many_failed_attempts":{"http_status_code":401}}|})))
        (parse
           {|{"responseTooManyFailedAttempts":{"httpStatusCode":401}}|})
    );
    ( "core_error_info_converts_to_camel_case",
      all
        (List.map
           (fun (core, expected) ->
             let converted =
               ok_json (C.codex_error_info_of_core (J.String core))
             in
             converted = J.String expected
             && ok_json (C.codex_error_info_of_json converted)
                = converted)
           [ ("api_key_spend_limit_exceeded", "apiKeySpendLimitExceeded");
             ( "project_spend_limit_exceeded",
               "projectSpendLimitExceeded" );
             ( "organization_spend_limit_exceeded",
               "organizationSpendLimitExceeded" );
             ( "gateway_spend_limit_exceeded",
               "gatewaySpendLimitExceeded" );
             ("usage_limit_exceeded", "usageLimitExceeded");
             ("policy_capacity_unavailable", "policyCapacityUnavailable");
             ("cyber_policy", "cyberPolicy");
             ("inference_hook_denied", "inferenceHookDenied");
             ("bio_policy", "bioPolicy"); ("invalid_prompt", "other");
             ("flex_unavailable", "flexUnavailable");
             ("rate_limit_exceeded", "rateLimitExceeded") ]) );
    ( "codex_error_info_other_round_trips_as_string",
      ok_json (C.codex_error_info_to_json (J.String "other"))
      = J.String "other"
      && ok_json (C.codex_error_info_of_json (J.String "other"))
         = J.String "other" );
    ( "codex_error_info_deserializes_unknown_string_as_other",
      ok_json (C.codex_error_info_of_json (J.String "futureError"))
      = J.String "other" );
    ( "codex_error_info_deserializes_unknown_object_as_other",
      ok_json
        (C.codex_error_info_of_json
           (parse
              {|{"futureError":{"detail":"unknown","retryAfterSeconds":30}}|}))
      = J.String "other" );
    ( "codex_error_info_deserializes_known_object_without_falling_back",
      json_eq
        (ok_json
           (C.codex_error_info_of_json
              (parse {|{"httpConnectionFailed":{"httpStatusCode":503}}|})))
        (parse {|{"httpConnectionFailed":{"httpStatusCode":503}}|}) );
    ( "codex_error_info_rejects_unsupported_wire_shapes",
      all
        (List.map
           (fun value -> is_error (C.codex_error_info_of_json value))
           [ J.Null; J.Bool true; J.Number "42"; J.Array [] ]) );
    ( "codex_error_info_serializes_active_turn_not_steerable_turn_kind_in_camel_case",
      json_eq
        (ok_json
           (C.codex_error_info_of_core
              (parse
                 {|{"active_turn_not_steerable":{"turn_kind":"review"}}|})))
        (parse {|{"activeTurnNotSteerable":{"turnKind":"review"}}|}) );
    ( "dynamic_tool_native_wire_round_trip",
      all
        (List.map
           (fun wire_text ->
             let wire = parse wire_text in
             let extended =
               match wire with
               | J.Object fields ->
                   J.Object
                     (fields
                     @ [ ( "_meta",
                           parse {|{"client":"extension"}|} ) ])
               | other -> other
             in
             let response =
               ok_json (C.dynamic_tool_call_result_of_json extended)
             in
             let wire_keys =
               match wire with
               | J.Object fields -> List.map fst fields
               | _ -> []
             in
             json_eq response wire
             && List.exists
                  (fun required ->
                    List.length required = List.length wire_keys
                    && List.for_all
                         (fun key -> List.mem key wire_keys)
                         required)
                  C.dynamic_tool_call_result_schema_required_field_sets)
           [ {|{"success":true,"structuredContent":{"threads":[{"id":"🌿","text":"a\n\"b"}]}}|};
             {|{"success":true,"structuredContent":[]}|};
             {|{"success":true,"structuredContent":{}}|};
             {|{"success":true,"structuredContent":null}|};
             {|{"success":false,"errorMessage":"History unavailable"}|};
             {|{"success":true,"contentItems":[]}|} ]) );
    ( "dynamic_tool_wire_rejects_ambiguous_results_and_inconsistent_errors",
      all
        (List.map
           (fun wire ->
             is_error (C.dynamic_tool_call_result_of_json (parse wire)))
           [ {|{"success":true,"contentItems":[],"structuredContent":null}|};
             {|{"success":true,"contentItems":[],"errorMessage":null}|};
             {|{"success":false,"contentItems":null,"structuredContent":{}}|};
             {|{"success":true,"_meta":{}}|};
             {|{"success":true,"structuredContent":{},"errorMessage":"error"}|};
             {|{"success":false,"contentItems":[],"errorMessage":"error"}|};
             {|{"success":true,"errorMessage":"error"}|} ]) );
    ( "dynamic_tool_call_advertises_native_result_format",
      let without_format =
        parse
          {|{"threadId":"t","turnId":"u","callId":"c","namespace":null,"tool":"lookup","arguments":{}}|}
      in
      let params =
        ok_json (C.dynamic_tool_call_params_of_json without_format)
      in
      let with_format =
        C.dynamic_tool_call_params_with_supported_result_format params
          (Some "structuredContent")
      in
      json_eq params without_format
      && json_eq
           (ok_json (C.dynamic_tool_call_params_of_json with_format))
           (parse
              {|{"threadId":"t","turnId":"u","callId":"c","namespace":null,"tool":"lookup","arguments":{},"supportedResultFormat":"structuredContent"}|})
    );
    ( "dynamic_tool_response_serializes_content_items",
      round_trip C.dynamic_tool_call_response_of_json
        {|{"contentItems":[{"type":"inputText","text":"dynamic-ok"}],"success":true}|}
    );
    ( "dynamic_tool_response_serializes_text_image_and_audio_content_items",
      round_trip C.dynamic_tool_call_response_of_json
        {|{"contentItems":[{"type":"inputText","text":"dynamic-ok"},{"type":"inputImage","imageUrl":"data:image/png;base64,AAA"},{"type":"inputAudio","audioUrl":"data:audio/wav;base64,YXVkaW8="}],"success":true}|}
    );
    ( "thread_start_params_preserve_explicit_null_service_tier",
      let params =
        ok_json
          (T.thread_start_params_of_json (parse {|{"serviceTier":null}|}))
      in
      let without =
        ok_json (T.thread_start_params_of_json (parse "{}"))
      in
      has_field params "serviceTier"
      && field params "serviceTier" = J.Null
      && not (has_field without "serviceTier") );
    ( "thread_lifecycle_responses_default_missing_optional_fields",
      let cwd = "D:\\repo" in
      let response =
        parse
          (Printf.sprintf
             {|{"thread":{"id":"thread-id","sessionId":"thread-id","forkedFromId":null,"preview":"","ephemeral":false,"modelProvider":"openai","createdAt":1,"updatedAt":1,"status":{"type":"idle"},"path":null,"cwd":%S,"cliVersion":"0.0.0","source":"exec","agentNickname":null,"agentRole":null,"gitInfo":null,"name":null,"turns":[]},"model":"gpt-5","modelProvider":"openai","serviceTier":null,"cwd":%S,"approvalPolicy":"on-request","approvalsReviewer":"user","runtimeWorkspaceRoots":[%S],"sandbox":{"type":"workspaceWrite","writableRoots":[%S]},"reasoningEffort":null}|}
             cwd cwd cwd cwd)
      in
      let start = ok_json (T.thread_start_response_of_json response) in
      let resume = ok_json (W.thread_resume_response_of_json response) in
      let fork = ok_json (T.thread_fork_response_of_json response) in
      let with_foreign =
        match response with
        | J.Object fields ->
            J.Object
              (fields
              @ [ ( "instructionSources",
                    J.Array [ J.String "C:\\workspace\\AGENTS.md" ] ) ])
        | other -> other
      in
      let start_foreign =
        ok_json (T.thread_start_response_of_json with_foreign)
      in
      let resume_foreign =
        ok_json (W.thread_resume_response_of_json with_foreign)
      in
      let fork_foreign =
        ok_json (T.thread_fork_response_of_json with_foreign)
      in
      all
        (List.map
           (fun encoded ->
             field (field encoded "thread") "cwd" = J.String cwd
             && field encoded "cwd" = J.String cwd
             && field encoded "runtimeWorkspaceRoots"
                = J.Array [ J.String cwd ]
             && field (field encoded "sandbox") "writableRoots"
                = J.Array [ J.String cwd ])
           [ start; resume; fork ]
        @ [ field start "instructionSources" = J.Array [];
            field (field start "thread") "parentThreadId" = J.Null;
            field (field start "thread") "recencyAt" = J.Null;
            field resume "instructionSources" = J.Array [];
            field fork "instructionSources" = J.Array [];
            field start "activePermissionProfile" = J.Null;
            field resume "activePermissionProfile" = J.Null;
            field resume "initialTurnsPage" = J.Null;
            field fork "activePermissionProfile" = J.Null;
            field start "multiAgentMode"
            = J.String "explicitRequestOnly";
            field resume "multiAgentMode"
            = J.String "explicitRequestOnly";
            field fork "multiAgentMode"
            = J.String "explicitRequestOnly" ]
        @ List.map
            (fun encoded ->
              field encoded "instructionSources"
              = J.Array [ J.String "C:\\workspace\\AGENTS.md" ]
              && T.response_instruction_source_path_uris encoded
                 = [ "file:///C:/workspace/AGENTS.md" ])
            [ start_foreign; resume_foreign; fork_foreign ]) );
    ( "thread_recency_sort_key_serializes_as_snake_case",
      ok_json (T.thread_sort_key_to_json "recencyAt")
      = J.String "recency_at" );
    ( "turn_start_params_preserve_explicit_null_service_tier",
      let params =
        ok_json
          (T.turn_start_params_of_json
             (parse
                {|{"threadId":"thread_123","input":[],"serviceTier":null}|}))
      in
      let without =
        ok_json
          (T.turn_start_params_of_json
             (parse {|{"threadId":"thread_123","input":[]}|}))
      in
      has_field params "serviceTier"
      && field params "serviceTier" = J.Null
      && not (has_field without "serviceTier") );
    ( "model_access_programs_preserve_availability_across_wire_formats",
      let cases =
        [ ("available", "available", "available");
          ("enrollment_required", "enrollmentRequired",
           "enrollmentRequired");
          ("unavailable_for_model", "unavailableForModel",
           "unavailableForModel");
          ("default", "default", "default");
          ("future_status", "futureStatus", "default") ]
      in
      all
        (List.map
           (fun (core_availability, app_availability, normalized) ->
             let core =
               ok_json
                 (T.core_model_access_programs_of_json
                    (parse
                       (Printf.sprintf
                          {|{"cyber":["standard","daybreak_blue","daybreak_red"],"daybreak_availability":%S}|}
                          core_availability)))
             in
             let app =
               ok_json
                 (T.model_access_programs_of_json
                    (parse
                       (Printf.sprintf
                          {|{"cyber":["standard","daybreakBlue","daybreakRed"],"daybreakAvailability":%S}|}
                          app_availability)))
             in
             json_eq (ok_json (T.model_access_programs_of_core core)) app
             && json_eq
                  (ok_json
                     (T.core_model_access_programs_of_model_access_programs
                        app))
                  core
             && json_eq app
                  (parse
                     (Printf.sprintf
                        {|{"cyber":["standard","daybreakBlue","daybreakRed"],"daybreakAvailability":%S}|}
                        normalized)))
           cases)
      &&
      let legacy_core =
        ok_json
          (T.core_model_access_programs_of_json
             (parse {|{"cyber":["standard","daybreak_blue"]}|}))
      in
      let legacy_app =
        ok_json
          (T.model_access_programs_of_json
             (parse {|{"cyber":["standard","daybreakBlue"]}|}))
      in
      json_eq (ok_json (T.model_access_programs_of_core legacy_core))
        legacy_app
      && json_eq
           (ok_json
              (T.core_model_access_programs_of_model_access_programs
                 legacy_app))
           legacy_core
      && json_eq legacy_app
           (parse
              {|{"cyber":["standard","daybreakBlue"],"daybreakAvailability":"default"}|})
    );
    ( "turn_start_cyber_access_program_uses_separate_wire_formats",
      all
        (List.map
           (fun (app_value, core_value) ->
             let params =
               ok_json
                 (T.turn_start_params_of_json
                    (parse
                       (Printf.sprintf
                          {|{"threadId":"thread_123","input":[],"cyberAccessProgram":%S}|}
                          app_value)))
             in
             field params "cyberAccessProgram" = J.String app_value
             && ok_json (T.cyber_access_program_to_core app_value)
                = J.String core_value)
           [ ("standard", "standard"); ("daybreakBlue", "daybreak_blue");
             ("daybreakRed", "daybreak_red") ]) );
    ( "turn_start_params_round_trip_multi_agent_mode",
      let params =
        ok_json
          (T.turn_start_params_of_json
             (parse
                {|{"threadId":"thread_123","input":[],"multiAgentMode":"proactive"}|}))
      in
      field params "multiAgentMode" = J.String "proactive"
      && T.turn_start_params_experimental_reason params
         = Some "turn/start.multiAgentMode" );
    ( "thread_start_params_round_trip_multi_agent_mode",
      let params =
        ok_json
          (T.thread_start_params_of_json
             (parse {|{"multiAgentMode":"proactive"}|}))
      in
      field params "multiAgentMode" = J.String "proactive"
      && T.thread_start_params_experimental_reason params
         = Some "thread/start.multiAgentMode" );
    ( "thread_settings_update_params_preserve_explicit_null_service_tier",
      let params =
        ok_json
          (T.thread_settings_update_params_of_json
             (parse {|{"threadId":"thread_123","serviceTier":null}|}))
      in
      let without =
        ok_json
          (T.thread_settings_update_params_of_json
             (parse {|{"threadId":"thread_123"}|}))
      in
      has_field params "serviceTier"
      && field params "serviceTier" = J.Null
      && not (has_field without "serviceTier") );
    ( "thread_start_disables_implicit_project_trust_only_when_requested",
      all
        (List.map
           (fun input ->
             let params =
               ok_json (T.thread_start_params_of_json (parse input))
             in
             let default =
               ok_json (T.thread_start_params_of_json (parse "{}"))
             in
             json_eq params default
             && T.thread_start_params_experimental_reason params = None
             && not (has_field params "disableImplicitProjectTrust"))
           [ "{}"; {|{"disableImplicitProjectTrust":false}|} ])
      &&
      let params =
        ok_json
          (T.thread_start_params_of_json
             (parse
                {|{"disableImplicitProjectTrust":true,"sessionStartSource":"clear"}|}))
      in
      field params "disableImplicitProjectTrust" = J.Bool true
      && field params "sessionStartSource" = J.String "clear"
      && T.thread_start_params_experimental_reason params
         = Some "thread/start.disableImplicitProjectTrust" );
    ( "thread_settings_update_params_preserve_field_level_experimental_gates",
      let reason_of text =
        T.thread_settings_update_params_experimental_reason
          (ok_json
             (T.thread_settings_update_params_of_json (parse text)))
      in
      all
        [ reason_of {|{"threadId":"thread_123","permissions":":workspace"}|}
          = Some "thread/settings/update.permissions";
          reason_of
            {|{"threadId":"thread_123","approvalPolicy":{"granular":{"sandbox_approval":true,"rules":true,"skill_approval":false,"request_permissions":false,"mcp_elicitations":true}}}|}
          = Some "askForApproval.granular";
          reason_of
            {|{"threadId":"thread_123","collaborationMode":{"mode":"plan","settings":{"model":"mock-model","reasoning_effort":null,"developer_instructions":null}}}|}
          = Some "thread/settings/update.collaborationMode" ] );
    ( "turn_start_params_round_trip_environments",
      let cwd = "C:\\workspace" in
      let params =
        ok_json
          (T.turn_start_params_of_json
             (parse
                (Printf.sprintf
                   {|{"threadId":"thread_123","input":[],"environments":[{"environmentId":"local","cwd":%S,"runtimeWorkspaceRoots":[%S]}]}|}
                   cwd cwd)))
      in
      json_eq (field params "environments")
        (parse
           (Printf.sprintf
              {|[{"environmentId":"local","cwd":%S,"runtimeWorkspaceRoots":[%S]}]|}
              cwd cwd))
      && T.turn_start_params_experimental_reason params
         = Some "turn/start.environments" );
    ( "turn_start_params_preserve_empty_environments",
      let params =
        ok_json
          (T.turn_start_params_of_json
             (parse
                {|{"threadId":"thread_123","input":[],"environments":[]}|}))
      in
      field params "environments" = J.Array []
      && T.turn_start_params_experimental_reason params
         = Some "turn/start.environments" );
    ( "turn_start_params_treat_null_or_omitted_environments_as_default",
      all
        (List.map
           (fun input ->
             let params =
               ok_json (T.turn_start_params_of_json (parse input))
             in
             field params "environments" = J.Null
             && T.turn_start_params_experimental_reason params = None)
           [ {|{"threadId":"thread_123","input":[],"environments":null}|};
             {|{"threadId":"thread_123","input":[]}|} ]) );
    ( "realtime_append_text_defaults_role_to_user",
      json_eq
        (ok_json
           (T.thread_realtime_append_text_params_of_json
              (parse {|{"threadId":"thread_123","text":"hello"}|})))
        (parse
           {|{"threadId":"thread_123","text":"hello","role":"user"}|}) );
    ( "realtime_start_omitted_initial_items_remain_none",
      let params =
        ok_json
          (T.thread_realtime_start_params_of_json
             (parse
                {|{"threadId":"thread_123","outputModality":"audio"}|}))
      in
      field params "initialItems" = J.Null );
    ( "realtime_start_deserializes_client_handoff_channel_prefixes",
      let params =
        ok_json
          (T.thread_realtime_start_params_of_json
             (parse
                {|{"threadId":"thread_123","outputModality":"audio","codexResponseHandoffChannelPrefixes":{"analysis":["[THINKING]"],"commentary":["[PROGRESS]","[UPDATE]"],"final":["[DONE]"]}}|}))
      in
      json_eq (field params "codexResponseHandoffChannelPrefixes")
        (parse
           {|{"analysis":["[THINKING]"],"commentary":["[PROGRESS]","[UPDATE]"],"final":["[DONE]"]}|})
    );
    ( "tool_request_user_input_params_default_legacy_missing_is_blocking_to_true",
      json_eq
        (ok_json
           (T.tool_request_user_input_params_of_json
              (parse
                 {|{"threadId":"thread-1","turnId":"turn-1","itemId":"call-1","questions":[{"id":"q1","header":"Confirm","question":"Continue?","options":[{"label":"Yes","description":"Continue."}]}],"autoResolutionMs":60000}|})))
        (parse
           {|{"threadId":"thread-1","turnId":"turn-1","itemId":"call-1","questions":[{"id":"q1","header":"Confirm","question":"Continue?","isOther":false,"isSecret":false,"options":[{"label":"Yes","description":"Continue."}]}],"isBlocking":true,"autoResolutionMs":60000}|})
    );
    ( "feedback_paths_preserve_native_wire_spelling_before_host_validation",
      all
        (List.map
           (fun path ->
             let request =
               ok_json
                 (T.feedback_save_params_of_json
                    (parse
                       (Printf.sprintf
                          {|{"classification":"bug","savePath":%S}|} path)))
             in
             let response =
               ok_json
                 (T.feedback_save_response_of_json
                    (parse
                       (Printf.sprintf
                          {|{"threadId":"synthetic","savedPath":%S,"promptHash":null}|}
                          path)))
             in
             field request "savePath" = J.String path
             && field response "savedPath" = J.String path)
           [ "/tmp/feedback.zip"; "C:\\Users\\test\\feedback.zip";
             "\\\\server\\share\\feedback.zip"; "relative.zip" ]) );
    ( "an_undated_live_voice_item_preserves_its_wire_shape",
      round_trip T.thread_realtime_item_of_json
        {|{"id":"speech","realtimeSessionId":"voice","type":"transcriptSegment","role":"assistant","text":"hello"}|}
    );
  ]

let check_count = List.length checks
