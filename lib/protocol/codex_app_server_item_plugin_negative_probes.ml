(* Protocol round 79: adversarial negative probes over the
   app-server v2 item/plugin wire codecs (protocol/v2
   plugin.rs skills/marketplace/plugin params, entries,
   interface, source, share surface and summary / item.rs
   ThreadItemPayload agent/user/mcp/sub-agent shapes,
   McpToolCallAppContext, dynamic-tool result, call params
   and content items / hook.rs HookHandlerMetadata /
   shared.rs CodexErrorInfo, plus the core
   AgentMessageModeration display contract in
   protocol items/display.rs). Primary occurrence census
   is complete; rounds 75-78 closed the envelope, v2
   payload, app-server wire and exec/policy/MCP wire, but
   these round-17 decoders were only exercised by positive
   surface semantics, so a forged wire was honoured:
   normalize_specs is type-blind, so required/optional
   String, bool, Vec<String> and i64 fields kept wrong
   types verbatim (installed:"yes", pluginName:7,
   keywords:[7]), phase/delivery/mcp status enums were
   never validated, AsyncUserInputQuestion ignored fields
   although upstream is deny_unknown_fields, memory
   citation line numbers accepted values past u32, and
   the hand-written moderation/display/wellbeing/dynamic
   -result decoders read duplicate known fields
   first-spelling-won (serde derived structs and
   internally tagged variants error on duplicates --
   provenance forgery: a second moderated/mode/success
   spelling was silently dropped), wellbeing scores kept
   duplicate BTreeMap keys verbatim, and a null JsonValue
   arguments was rejected although upstream accepts it
   (the one fail-closed deviation). Each probe is a wire
   that necessarily violates an upstream serde constraint
   (or a control pinning an upstream default /
   degradation) and asserts interception on the main
   decode path of each codec, plus the gate sub-path.
   Controls pin upstream semantics: no
   deny_unknown_fields outside AsyncUserInputQuestion
   (unknown and duplicate-unknown fields ignored,
   variant-foreign fields dropped), Option fields absent
   or null are None, availability defaults to AVAILABLE
   with the ENABLED alias, disabledReason unknown strings
   read as unknown (serde other), CodexErrorInfo unknown
   or malformed structured wires read as other (untagged
   catchall), an unreadable display leaves the answer
   moderated and an invalid wellbeing list is dropped
   without discarding the block, structuredContent counts
   by presence even when null, arguments is any JsonValue,
   reasoningEffort is a custom string, and wellbeing
   scores are a BTreeMap (duplicate keys last-wins,
   sorted). Registered divergences, not probed as
   upstream-accept: ThreadItemPayload variants beyond
   agent/user/mcp/sub-agent are carried verbatim, and
   inner record types beyond the validated scalar/vec
   shapes (McpToolCallResult) are carried verbatim, and
   duplicate fields inside the Value-carried display /
   wellbeing payloads degrade (moderated / dropped)
   rather than collapsing last-wins as serde_json Value
   parsing would.
   ococ overlap registered only; nothing reused. *)

module J = Codex_json
module P = Codex_app_server_v2_item_plugin_codecs

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* item/plugin decoders *)
  | Gate_connected_round79

let wiring_registry =
  [
    ("check_no_duplicates in moderation/display/result decoders",
     Reached_inside_protocol);
    ("agent_message_moderation_of_json", Reached_inside_protocol);
    ("agent_message_display_of_json", Reached_inside_protocol);
    ("thread_item_payload_of_json", Reached_inside_protocol);
    ("mcp_tool_call_app_context_of_json", Reached_inside_protocol);
    ("message_file_environment_of_json", Reached_inside_protocol);
    ("hook_handler_metadata_of_json", Reached_inside_protocol);
    ("skills_list_params_of_json", Reached_inside_protocol);
    ("marketplace_add_params_of_json", Reached_inside_protocol);
    ("marketplace_upgrade_response_of_json", Reached_inside_protocol);
    ("plugin_source_of_json", Reached_inside_protocol);
    ("plugin_interface_of_json", Reached_inside_protocol);
    ("plugin_summary_of_json", Reached_inside_protocol);
    ("plugin_marketplace_entry_of_json", Reached_inside_protocol);
    ("plugin_list_params_of_json", Reached_inside_protocol);
    ("plugin_read_params_of_json", Reached_inside_protocol);
    ("plugin_share_save_params_of_json", Reached_inside_protocol);
    ("plugin_share_checkout_response_of_json",
     Reached_inside_protocol);
    ("codex_error_info_of_json", Reached_inside_protocol);
    ("dynamic_tool_call_result_of_json", Reached_inside_protocol);
    ("dynamic_tool_call_params_of_json", Reached_inside_protocol);
    ("item_plugin_gate", Gate_connected_round79);
  ]

(* Gate sub-path: a plugin summary off the wire is only
   honoured (installed/enabled provenance) when it parses
   strictly end to end. *)
let item_plugin_gate json = P.plugin_summary_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let summary extra =
  parse
    ({|{"id":"p-1","name":"Gmail","source":{"type":"remote"},"installed":true,"enabled":true,"installPolicy":"AVAILABLE","authPolicy":"ON_USE"|}
    ^ extra ^ "}")

let checks =
  [
    (* ---- controls: upstream defaults / degradations ---- *)
    ( "valid plugin, item, hook and dynamic wires roundtrip",
      is_ok (P.plugin_summary_of_json (summary ""))
      && is_ok
           (P.plugin_interface_of_json
              (parse
                 {|{"capabilities":["read"],"screenshots":[],"screenshotUrls":[]}|}))
      && is_ok
           (P.thread_item_payload_of_json
              (parse
                 {|{"type":"agentMessage","id":"i-1","text":"hi","phase":"final_answer","delivery":"async"}|}))
      && is_ok
           (P.thread_item_payload_of_json
              (parse
                 {|{"type":"mcpToolCall","id":"i-1","server":"s","tool":"t","status":"completed","arguments":null}|}))
      && is_ok
           (P.hook_handler_metadata_of_json
              (parse {|{"handlerType":"command","command":"echo"}|}))
      && is_ok
           (P.dynamic_tool_call_params_of_json
              (parse
                 {|{"threadId":"t-1","turnId":"u-1","callId":"c-1","tool":"lookup","arguments":7}|})) );
    ( "unknown and duplicate-unknown fields ignored, foreign dropped",
      is_ok
        (P.plugin_read_params_of_json
           (parse
              {|{"pluginName":"gmail","futureField":1,"futureField":2}|}))
      && is_ok
           (P.plugin_source_of_json
              (parse {|{"type":"remote","url":"https://example.com"}|}))
      && is_ok
           (P.hook_handler_metadata_of_json
              (parse {|{"handlerType":"prompt","command":"ignored"}|}))
      && is_ok
           (P.agent_message_moderation_of_json
              (parse {|{"moderated":true,"futureField":1}|})) );
    ( "option fields absent or null read as none",
      is_ok (P.marketplace_upgrade_params_of_json (parse {|{}|}))
      && is_ok
           (P.marketplace_upgrade_params_of_json
              (parse {|{"marketplaceName":null}|}))
      && is_ok
           (P.plugin_summary_of_json
              (summary {|,"remotePluginId":null,"installedAt":null|}))
      && is_ok
           (P.plugin_share_context_of_json
              (parse {|{"remotePluginId":"r-1","shareUrl":null}|})) );
    ( "availability default and alias, disabled reason other",
      (match P.plugin_summary_of_json (summary "") with
       | Ok normalized ->
           J.find "availability" normalized = Some (J.String "AVAILABLE")
           && J.find "keywords" normalized = Some (J.Array [])
       | Error _ -> false)
      && is_ok
           (P.plugin_summary_of_json
              (summary {|,"availability":"ENABLED"|}))
      && (match
            P.plugin_summary_of_json
              (summary {|,"disabledReason":"brand_new_reason"|})
          with
          | Ok normalized ->
              J.find "disabledReason" normalized
              = Some (J.String "unknown")
          | Error _ -> false)
      && is_ok
           (P.skills_list_params_of_json
              (parse {|{"cwds":[],"forceReload":false}|})) );
    ( "moderation degradation keeps the answer restricted",
      (match
         P.agent_message_moderation_of_json
           (parse
              {|{"moderated":false,"display":{"version":2,"mode":"show","trustedContacts":"skip"}}|})
       with
       | Ok normalized ->
           J.find "moderated" normalized = Some (J.Bool true)
           && J.find "display" normalized = Some J.Null
       | Error _ -> false)
      && (match
            P.agent_message_moderation_of_json
              (parse
                 {|{"moderated":true,"promptWellbeingResults":[{"inputItemId":7}]}|})
          with
          | Ok normalized ->
              J.find "moderated" normalized = Some (J.Bool true)
              && J.find "promptWellbeingResults" normalized = Some J.Null
          | Error _ -> false)
      && is_ok
           (P.agent_message_display_of_json
              (parse
                 {|{"version":1,"mode":"block","reason":{"kind":"cyber"}}|})) );
    ( "codex error info other catchall and valid http shape",
      P.codex_error_info_of_json (parse {|"brandNewError"|})
      = Ok (J.String "other")
      && P.codex_error_info_of_json
           (parse {|{"httpConnectionFailed":{"httpStatusCode":99999}}|})
         = Ok (J.String "other")
      && is_ok
           (P.codex_error_info_of_json
              (parse {|{"httpConnectionFailed":{"httpStatusCode":503}}|}))
      && is_ok (P.codex_error_info_of_json (parse {|"unauthorized"|})) );
    ( "dynamic result presence counts and error requires failure",
      is_ok
        (P.dynamic_tool_call_result_of_json
           (parse {|{"structuredContent":null,"success":true}|}))
      && is_ok
           (P.dynamic_tool_call_result_of_json
              (parse {|{"errorMessage":"boom","success":false}|}))
      && is_error
           (P.dynamic_tool_call_result_of_json
              (parse {|{"errorMessage":"boom","success":true}|}))
      && is_ok
           (P.thread_item_payload_of_json
              (parse
                 {|{"type":"subAgentActivity","model":"m","reasoningEffort":"custom-effort","id":"i-1","kind":"started","agentThreadId":"t-1","agentPath":"/root"}|})) );
    ( "wellbeing scores btreemap duplicate keys last wins sorted",
      match
        P.prompt_wellbeing_result_of_json
          (parse
             {|{"inputItemId":"i-1","scores":{"b":1,"a":2,"b":3},"labels":[]}|})
      with
      | Ok normalized -> (
          match J.find "scores" normalized with
          | Some (J.Object entries) ->
              entries
              = [ ("a", J.Number "2"); ("b", J.Number "3") ]
          | _ -> false)
      | Error _ -> false );
    (* ---- adversarial: provenance forgery via duplicates ---- *)
    ( "duplicate moderation, display, annotation and block fields",
      is_error
        (P.agent_message_moderation_of_json
           (parse {|{"moderated":false,"moderated":true}|}))
      && is_error
           (P.agent_message_display_of_json
              (parse
                 {|{"version":1,"mode":"show","mode":"hide","trustedContacts":"skip"}|}))
      && is_error
           (P.answer_annotation_of_json
              (parse
                 {|{"kind":"wellbeingHelpline","subject":"answer","subject":"prompt"}|}))
      && is_error
           (P.block_reason_of_json
              (parse
                 {|{"kind":"protection","protectionType":"a","protectionType":"forged"}|})) );
    ( "duplicate wellbeing and dynamic result fields rejected",
      is_error
        (P.prompt_wellbeing_result_of_json
           (parse
              {|{"inputItemId":"i-1","inputItemId":"forged","scores":{},"labels":[]}|}))
      && is_error
           (P.dynamic_tool_call_result_of_json
              (parse
                 {|{"errorMessage":"boom","success":false,"success":true}|}))
      && is_error
           (P.dynamic_tool_call_result_of_json
              (parse
                 {|{"structuredContent":1,"structuredContent":2,"success":true}|})) );
    (* ---- adversarial: forged scalar / vec shapes ---- *)
    ( "plugin summary scalar shapes rejected",
      is_error
        (P.plugin_summary_of_json
           (parse
              {|{"id":7,"name":"Gmail","source":{"type":"remote"},"installed":true,"enabled":true,"installPolicy":"AVAILABLE","authPolicy":"ON_USE"}|}))
      && is_error
           (P.plugin_summary_of_json
              (parse
                 {|{"id":"p-1","name":"Gmail","source":{"type":"remote"},"installed":"yes","enabled":true,"installPolicy":"AVAILABLE","authPolicy":"ON_USE"}|}))
      && is_error
           (P.plugin_summary_of_json
              (parse
                 {|{"id":"p-1","name":7,"source":{"type":"remote"},"installed":true,"enabled":"yes","installPolicy":"AVAILABLE","authPolicy":"ON_USE"}|})) );
    ( "plugin summary vec and option scalar shapes rejected",
      is_error (P.plugin_summary_of_json (summary {|,"keywords":[7]|}))
      && is_error
           (P.plugin_summary_of_json
              (summary {|,"eligiblePlanTypes":"pro"|}))
      && is_error
           (P.plugin_summary_of_json (summary {|,"installedAt":"now"|}))
      && is_error
           (P.plugin_summary_of_json
              (summary {|,"mustShowInstallationInterstitial":"yes"|}))
      && is_error
           (P.plugin_summary_of_json (summary {|,"remotePluginId":7|})) );
    ( "plugin interface shapes rejected",
      is_error
        (P.plugin_interface_of_json
           (parse
              {|{"capabilities":"read","screenshots":[],"screenshotUrls":[]}|}))
      && is_error
           (P.plugin_interface_of_json
              (parse
                 {|{"capabilities":[7],"screenshots":[],"screenshotUrls":[]}|}))
      && is_error
           (P.plugin_interface_of_json
              (parse
                 {|{"capabilities":[],"screenshots":[],"screenshotUrls":[7]}|}))
      && is_error
           (P.plugin_interface_of_json
              (parse
                 {|{"displayName":7,"capabilities":[],"screenshots":[],"screenshotUrls":[],"defaultPrompt":"hi"}|})) );
    ( "plugin source and share shapes rejected",
      is_error
        (P.plugin_source_of_json (parse {|{"type":"git","url":7}|}))
      && is_error
           (P.plugin_source_of_json
              (parse {|{"type":"npm","package":"pkg","version":7}|}))
      && is_error
           (P.plugin_share_target_of_json
              (parse
                 {|{"principalType":"user","principalId":7,"role":"reader"}|}))
      && is_error
           (P.plugin_share_context_of_json
              (parse
                 {|{"remotePluginId":"r-1","canPublishToWorkspace":"yes"}|}))
      && is_error
           (P.plugin_share_principal_of_json
              (parse
                 {|{"principalType":"user","principalId":"u-1","role":"owner","name":7}|})) );
    ( "marketplace and skills shapes rejected",
      is_error
        (P.marketplace_add_params_of_json (parse {|{"source":7}|}))
      && is_error
           (P.marketplace_add_params_of_json
              (parse {|{"source":"s","sparsePaths":[7]}|}))
      && is_error (P.skills_list_params_of_json (parse {|{"cwds":[7]}|}))
      && is_error
           (P.marketplace_upgrade_response_of_json
              (parse
                 {|{"selectedMarketplaces":[7],"upgradedRoots":[],"errors":[]}|}))
      && is_error
           (P.marketplace_upgrade_response_of_json
              (parse
                 {|{"selectedMarketplaces":[],"upgradedRoots":[],"errors":[{"marketplaceName":"m","message":7}]}|})) );
    ( "plugin params shapes rejected",
      is_error
        (P.plugin_read_params_of_json (parse {|{"pluginName":7}|}))
      && is_error
           (P.plugin_install_params_of_json
              (parse {|{"pluginName":"gmail","installAttemptId":7}|}))
      && is_error
           (P.plugin_uninstall_params_of_json (parse {|{"pluginId":7}|}))
      && is_error
           (P.plugin_skill_read_params_of_json
              (parse
                 {|{"remoteMarketplaceName":"m","remotePluginId":"r-1","skillName":7}|}))
      && is_error
           (P.plugin_installed_params_of_json
              (parse {|{"installSuggestionPluginNames":[7]}|})) );
    ( "plugin share params and response shapes rejected",
      is_error
        (P.plugin_share_save_params_of_json
           (parse {|{"pluginPath":"/tmp/p","remotePluginId":7}|}))
      && is_error
           (P.plugin_share_save_response_of_json
              (parse
                 {|{"remotePluginId":"r-1","shareUrl":7}|}))
      && is_error
           (P.plugin_share_checkout_response_of_json
              (parse
                 {|{"remotePluginId":"r-1","pluginId":"p-1","pluginName":7,"pluginPath":"/tmp/p","marketplaceName":"m","marketplacePath":"/tmp/m.json"}|}))
      && is_error
           (P.plugin_share_update_targets_params_of_json
              (parse
                 {|{"remotePluginId":"r-1","discoverability":"LISTED","shareTargets":"all"}|})) );
    ( "agent message shapes and forged enums rejected",
      is_error
        (P.thread_item_payload_of_json
           (parse {|{"type":"agentMessage","id":7,"text":"hi"}|}))
      && is_error
           (P.thread_item_payload_of_json
              (parse {|{"type":"agentMessage","id":"i-1","text":7}|}))
      && is_error
           (P.thread_item_payload_of_json
              (parse
                 {|{"type":"agentMessage","id":"i-1","text":"hi","phase":"forged"}|}))
      && is_error
           (P.thread_item_payload_of_json
              (parse
                 {|{"type":"agentMessage","id":"i-1","text":"hi","delivery":"forged"}|})) );
    ( "memory citation, question and file environment shapes",
      is_error
        (P.thread_item_payload_of_json
           (parse
              {|{"type":"agentMessage","id":"i-1","text":"hi","memoryCitation":{"entries":[{"path":"M.md","lineStart":4294967296,"lineEnd":2,"note":"n"}],"threadIds":[]}}|}))
      && is_error
           (P.thread_item_payload_of_json
              (parse
                 {|{"type":"agentMessage","id":"i-1","text":"hi","questions":[{"title":"Which?","options":[7]}]}|}))
      && is_error
           (P.thread_item_payload_of_json
              (parse
                 {|{"type":"agentMessage","id":"i-1","text":"hi","questions":[{"title":"Which?","options":null,"forged":1}]}|}))
      && is_error
           (P.message_file_environment_of_json
              (parse
                 {|{"environmentId":7,"workspaceRoots":["/tmp"]}|}))
      && is_error
           (P.message_file_environment_of_json
              (parse
                 {|{"environmentId":"e-1","workspaceRoots":[7]}|})) );
    ( "user message and mcp tool call shapes rejected",
      is_error
        (P.thread_item_payload_of_json
           (parse
              {|{"type":"userMessage","id":"i-1","clientId":7,"content":[]}|}))
      && is_error
           (P.thread_item_payload_of_json
              (parse
                 {|{"type":"mcpToolCall","id":"i-1","server":7,"tool":"t","status":"completed","arguments":{}}|}))
      && is_error
           (P.thread_item_payload_of_json
              (parse
                 {|{"type":"mcpToolCall","id":"i-1","server":"s","tool":"t","status":"forged","arguments":{}}|}))
      && is_error
           (P.thread_item_payload_of_json
              (parse
                 {|{"type":"mcpToolCall","id":"i-1","server":"s","tool":"t","status":"completed","arguments":{},"readOnlyHint":"yes","durationMs":"5"}|})) );
    ( "mcp app context, error, ui and sub-agent shapes rejected",
      is_error
        (P.mcp_tool_call_app_context_of_json
           (parse {|{"connectorId":7}|}))
      && is_error
           (P.thread_item_payload_of_json
              (parse
                 {|{"type":"mcpToolCall","id":"i-1","server":"s","tool":"t","status":"failed","arguments":{},"error":{"message":7}}|}))
      && is_error
           (P.thread_item_payload_of_json
              (parse
                 {|{"type":"mcpToolCall","id":"i-1","server":"s","tool":"t","status":"completed","arguments":{},"mcpAppUi":{"resourceUri":"app://x","preferredModelDisplayMode":"forged"}}|}))
      && is_error
           (P.thread_item_payload_of_json
              (parse
                 {|{"type":"subAgentActivity","model":7,"id":"i-1","kind":"started","agentThreadId":"t-1","agentPath":"/root"}|})) );
    ( "hook handler and dynamic tool shapes rejected",
      is_error
        (P.hook_handler_metadata_of_json
           (parse {|{"handlerType":"command","command":7}|}))
      && is_error
           (P.hook_handler_metadata_of_json
              (parse {|{"handlerType":"mcpTool","server":"s","tool":7}|}))
      && is_error
           (P.dynamic_tool_call_params_of_json
              (parse
                 {|{"threadId":7,"turnId":"u-1","callId":"c-1","tool":"lookup","arguments":{}}|}))
      && is_error
           (P.dynamic_tool_call_output_content_item_of_json
              (parse {|{"type":"inputText","text":7}|}))
      && is_error
           (P.dynamic_tool_call_output_content_item_of_json
              (parse {|{"type":"inputImage","imageUrl":7}|})) );
    (* ---- adversarial: already-strict paths, pinned ---- *)
    ( "required fields missing or forged to null rejected",
      is_error
        (P.plugin_read_params_of_json (parse {|{"pluginName":null}|}))
      && is_error (P.plugin_summary_of_json (parse {|{"id":"p-1"}|}))
      && is_error
           (P.thread_item_payload_of_json
              (parse {|{"type":"agentMessage","id":"i-1"}|}))
      && is_error
           (P.dynamic_tool_call_result_of_json
              (parse {|{"structuredContent":1}|})) );
    ( "non-object wires rejected by item plugin structs",
      is_error (P.plugin_summary_of_json (parse {|[]|}))
      && is_error (P.skills_list_params_of_json (parse {|"x"|}))
      && is_error (P.agent_message_moderation_of_json (parse {|[]|}))
      && is_error (P.dynamic_tool_call_result_of_json (parse {|[]|}))
      && is_error (P.plugin_share_list_params_of_json J.Null) );
    ( "forged enum spellings rejected",
      is_error
        (P.plugin_summary_of_json
           (parse
              {|{"id":"p-1","name":"Gmail","source":{"type":"remote"},"installed":true,"enabled":true,"installPolicy":"FORGED","authPolicy":"ON_USE"}|}))
      && is_error
           (P.plugin_share_target_of_json
              (parse
                 {|{"principalType":"forged","principalId":"u-1","role":"reader"}|}))
      && is_error
           (P.plugin_summary_of_json (summary {|,"availability":7|}))
      && is_error
           (P.plugin_summary_of_json (summary {|,"disabledReason":7|})) );
    ( "duplicate known fields rejected on spec decoders",
      is_error
        (P.plugin_summary_of_json
           (parse
              {|{"id":"p-1","id":"forged","name":"Gmail","source":{"type":"remote"},"installed":true,"enabled":true,"installPolicy":"AVAILABLE","authPolicy":"ON_USE"}|}))
      && is_error
           (P.plugin_source_of_json
              (parse {|{"type":"remote","type":"local","path":"/tmp"}|}))
      && is_error
           (P.hook_handler_metadata_of_json
              (parse
                 {|{"handlerType":"prompt","handlerType":"agent"}|}))
      && is_error
           (P.dynamic_tool_call_params_of_json
              (parse
                 {|{"threadId":"t-1","threadId":"forged","turnId":"u-1","callId":"c-1","tool":"lookup","arguments":{}}|})) );
  ]

let check_count = List.length checks
