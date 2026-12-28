(* Shallow-pin deepening round 15 (2026-12-25), protocol line:
   executable semantic 1:1 pins for the first 50
   Registered_semantics cases of app-server-protocol
   protocol/v2/tests.rs (managed_hooks_requirements ..
   command_exec_params_round_trips_env_overrides_and_unsets).
   Each check is named by its upstream test fn and transcribes
   that test's assertion semantics against the production bodies
   in Codex_app_server_v2_wire_codecs.
   Modelled deltas pinned at their observable surface, as in
   prior rounds: typed values are their normalized camelCase
   wire JSON, core permission values are the typed records over
   Codex_path_uri, absolute-path fixtures are the /tmp-style
   paths upstream test_path_buf constructs on this host, and
   JSON equality is canonical (object field order is not
   observable in serde_json::Value). Absent-vs-null is asserted
   where upstream serde skips or double-options distinguish.
   Deviations found by these pins are fixed in the production
   bodies, not in the pins (see COVERAGE.md round 15).
   ococ overlap (registered only, per standing rule): ococ has
   no codex app-server v2 wire surface; nothing reused. *)

module J = Codex_json
module W = Codex_app_server_v2_wire_codecs
module Path_uri = Codex_path_uri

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

let field json key =
  match J.find key json with Some value -> value | None -> J.Null

let absent json key = J.find key json = None

let ok_json = function Ok value -> value | Error _ -> J.Null
let is_error = function Error _ -> true | Ok _ -> false

let remove_field json key =
  J.Object (List.filter (fun (k, _) -> k <> key) (W.fields_of json))

let set_field json key value =
  J.Object
    ((key, value)
    :: List.filter (fun (k, _) -> k <> key) (W.fields_of json))

let checks =
  [
    ( "managed_hooks_requirements_default_interrupt_to_empty",
      let input =
        parse
          {|{"managedDir":null,"windowsManagedDir":null,"PreToolUse":[],"PermissionRequest":[],"PostToolUse":[],"PreCompact":[],"PostCompact":[],"SessionStart":[],"SessionEnd":[],"UserPromptSubmit":[],"SubagentStart":[],"SubagentStop":[],"Stop":[]}|}
      in
      let parsed = ok_json (W.managed_hooks_requirements_of_json input) in
      all
        [ json_eq (field parsed "Interrupt") (J.Array []);
          json_eq (field parsed "PreModelRequest") (J.Array []);
          json_eq (field parsed "PostModelRequest") (J.Array []);
          json_eq (ok_json (W.managed_hooks_requirements_to_json parsed)) parsed
        ] );
    ( "mcp_oauth_login_response_accepts_older_servers_without_login_id",
      let parsed =
        ok_json
          (W.mcp_server_oauth_login_response_of_json
             (parse {|{"authorizationUrl":"https://example.com/authorize"}|}))
      in
      json_eq parsed
        (parse
           {|{"authorizationUrl":"https://example.com/authorize","loginId":null}|})
    );
    ( "external_agent_config_detect_response_defaults_connectors_for_older_servers",
      let parsed =
        ok_json
          (W.external_agent_config_detect_response_of_json
             (parse {|{"items":[]}|}))
      in
      json_eq parsed (parse {|{"items":[],"connectors":[]}|}) );
    ( "thread_background_terminals_list_response_round_trips_foreign_paths",
      all
        (List.map
           (fun (uri, expected_cwd) ->
             let cwd =
               match W.legacy_path_string_of_path_uri_string uri with
               | Ok cwd -> cwd
               | Error _ -> ""
             in
             let response =
               J.Object
                 [ ( "data",
                     J.Array
                       [ J.Object
                           [ ("itemId", J.String "item_123");
                             ("processId", J.String "42");
                             ("command", J.String "run server");
                             ("cwd", J.String cwd);
                             ("osPid", J.Null);
                             ("cpuPercent", J.Null);
                             ("rssKb", J.Null) ] ] );
                   ("nextCursor", J.Null) ]
             in
             let expected =
               J.Object
                 [ ( "data",
                     J.Array
                       [ J.Object
                           [ ("itemId", J.String "item_123");
                             ("processId", J.String "42");
                             ("command", J.String "run server");
                             ("cwd", J.String expected_cwd);
                             ("osPid", J.Null);
                             ("cpuPercent", J.Null);
                             ("rssKb", J.Null) ] ] );
                   ("nextCursor", J.Null) ]
             in
             all
               [ cwd = expected_cwd;
                 json_eq
                   (ok_json
                      (W.thread_background_terminals_list_response_to_json
                         response))
                   expected;
                 json_eq
                   (ok_json
                      (W.thread_background_terminals_list_response_of_json
                         expected))
                   response ])
           [ ("file:///home/alice/repo", "/home/alice/repo");
             ( "file:///C:/Users/Alice%20Smith/repo",
               "C:\\Users\\Alice Smith\\repo" );
             ("file://server/share/repo", "\\\\server\\share\\repo") ]) );
    ( "thread_sources_round_trip_as_scalar_labels",
      all
        (List.map
           (fun (source, label) ->
             let value = W.thread_source_to_json source in
             all
               [ json_eq value (J.String label);
                 W.thread_source_of_json value = Ok source;
                 W.thread_source_of_core_thread_source
                   (W.core_thread_source_of_thread_source source)
                 = source ])
           [ (W.Thread_source_user, "user");
             (W.Thread_source_subagent, "subagent");
             (W.Thread_source_guardian_review, "guardian_review");
             (W.Thread_source_feature "automation", "automation");
             (W.Thread_source_memory_consolidation, "memory_consolidation") ])
    );
    ( "approvals_reviewer_serializes_auto_review_and_accepts_legacy_guardian_subagent",
      all
        [ J.to_string (W.approvals_reviewer_to_json W.Approvals_reviewer_user)
          = "\"user\"";
          J.to_string
            (W.approvals_reviewer_to_json W.Approvals_reviewer_auto_review)
          = "\"auto_review\"";
          W.approvals_reviewer_of_json (J.String "user")
          = Ok W.Approvals_reviewer_user;
          W.approvals_reviewer_of_json (J.String "auto_review")
          = Ok W.Approvals_reviewer_auto_review;
          W.approvals_reviewer_of_json (J.String "guardian_subagent")
          = Ok W.Approvals_reviewer_auto_review ] );
    ( "turn_defaults_legacy_missing_items_view_to_full",
      let turn =
        ok_json
          (W.turn_of_json
             (parse
                {|{"id":"turn_123","items":[],"status":"completed","error":null,"startedAt":null,"completedAt":null,"durationMs":null}|}))
      in
      field turn "itemsView" = J.String "full" );
    ( "thread_turns_list_params_accepts_items_view",
      let params =
        ok_json
          (W.thread_turns_list_params_of_json
             (parse
                {|{"threadId":"thr_123","cursor":null,"limit":25,"sortDirection":"desc","itemsView":"notLoaded"}|}))
      in
      all
        [ field params "threadId" = J.String "thr_123";
          field params "itemsView" = J.String "notLoaded" ] );
    ( "thread_resume_params_accept_turns_page_bootstrap",
      let params =
        ok_json
          (W.thread_resume_params_of_json
             (parse
                {|{"threadId":"thr_123","initialTurnsPage":{"limit":25,"sortDirection":"asc","itemsView":"full"}}|}))
      in
      all
        [ field params "threadId" = J.String "thr_123";
          json_eq (field params "initialTurnsPage")
            (parse {|{"limit":25,"sortDirection":"asc","itemsView":"full"}|})
        ] );
    ( "thread_resume_response_round_trips_initial_turns_page",
      let thread =
        parse
          {|{"id":"thr_123","environments":[{"environmentId":"remote","cwd":"C:\\workspace","runtimeWorkspaceRoots":["C:\\workspace\\src"]}],"extra":null,"sessionId":"thr_123","forkedFromId":null,"attachedToThreadId":null,"parentThreadId":null,"preview":"","ephemeral":false,"section":{"id":"01984de2-8f74-7c91-a3b2-5c5e937cf318","name":"Pinned","appearance":null},"sectionEnteredAt":1,"projectId":null,"historyMode":"legacy","modelProvider":"openai","model":null,"reasoningEffort":null,"createdAt":1,"updatedAt":1,"recencyAt":1,"status":{"type":"idle"},"path":null,"cwd":"/tmp","cliVersion":"0.0.0","originator":"future_client","source":"exec","canAcceptDirectInput":null,"threadSource":null,"agentNickname":null,"agentRole":null,"gitInfo":null,"name":null,"daybreakEnabled":null,"daybreakProgramPropagationEnrolled":null,"turns":[]}|}
      in
      let response =
        J.Object
          [ ("thread", thread);
            ("model", J.String "gpt-5");
            ("modelProvider", J.String "openai");
            ("serviceTier", J.Null);
            ("disabledPluginIds", J.Array []);
            ("cwd", J.String "/tmp");
            ("runtimeWorkspaceRoots", J.Array []);
            ("instructionSources", J.Array []);
            ("approvalPolicy", J.String "onRequest");
            ("approvalsReviewer", J.String "user");
            ("sandbox", parse {|{"type":"dangerFullAccess"}|});
            ("activePermissionProfile", J.Null);
            ("reasoningEffort", J.Null);
            ("collaborationMode", J.Null);
            ("multiAgentMode", J.String "explicitRequestOnly");
            ( "initialTurnsPage",
              parse
                {|{"data":[],"nextCursor":"cursor_next","backwardsCursor":"cursor_back"}|}
            );
            ("turnsBackwardsCursor", J.String "turns_head");
            ("itemsBackwardsCursor", J.String "items_head");
            ("itemsRevision", J.String "items_revision") ]
      in
      let value = ok_json (W.thread_resume_response_to_json response) in
      let legacy_thread =
        List.fold_left remove_field (field value "thread")
          [ "section"; "sectionEnteredAt"; "projectId"; "environments";
            "originator" ]
      in
      let legacy = ok_json (W.thread_of_json legacy_thread) in
      let legacy_response = remove_field value "itemsRevision" in
      all
        [ field (field value "thread") "originator"
          = J.String "future_client";
          json_eq
            (field (field value "thread") "environments")
            (parse
               {|[{"environmentId":"remote","cwd":"C:\\workspace","runtimeWorkspaceRoots":["C:\\workspace\\src"]}]|});
          json_eq
            (field (field value "thread") "section")
            (parse
               {|{"id":"01984de2-8f74-7c91-a3b2-5c5e937cf318","name":"Pinned","appearance":null}|});
          field (field value "thread") "sectionEnteredAt" = J.int 1;
          field legacy "section" = J.Null;
          field legacy "sectionEnteredAt" = J.Null;
          field legacy "projectId" = J.Null;
          field legacy "environments" = J.Null;
          field legacy "originator" = J.Null;
          json_eq (field value "initialTurnsPage")
            (parse
               {|{"data":[],"nextCursor":"cursor_next","backwardsCursor":"cursor_back"}|});
          field value "turnsBackwardsCursor" = J.String "turns_head";
          field value "itemsBackwardsCursor" = J.String "items_head";
          field value "itemsRevision" = J.String "items_revision";
          field
            (ok_json (W.thread_resume_response_of_json legacy_response))
            "itemsRevision"
          = J.Null;
          json_eq (ok_json (W.thread_resume_response_of_json value)) response
        ] );
    ( "thread_turns_list_reads_older_response_without_items_revision",
      let expected =
        parse {|{"data":[],"nextCursor":null,"backwardsCursor":null}|}
      in
      let page = ok_json (W.thread_turns_list_response_of_json expected) in
      json_eq
        (ok_json (W.thread_turns_list_response_to_json page))
        (set_field expected "itemsRevision" J.Null) );
    ( "thread_items_list_round_trips",
      let params =
        parse
          {|{"threadId":"thr_123","turnId":"turn_456","cursor":"cursor_1","limit":50,"sortDirection":"asc"}|}
      in
      let cursors_ok =
        all
          (List.map
             (fun cursor ->
               let value = set_field params "cursor" cursor in
               json_eq
                 (ok_json (W.thread_items_list_params_of_json value))
                 value)
             [ J.String "cursor_1";
               parse {|{"type":"item","itemId":"item-1"}|};
               J.Null ])
      in
      let invalid_rejected =
        all
          (List.map
             (fun cursor ->
               is_error
                 (W.thread_items_list_params_of_json
                    (set_field params "cursor" cursor)))
             [ parse {|{"type":"other","itemId":"item-1"}|};
               parse {|{"type":"item"}|};
               parse {|{"type":"item","itemId":1}|};
               J.int 42 ])
      in
      let responses_ok =
        all
          (List.map
             (fun (started, completed) ->
               let opt_int = function
                 | Some n -> J.int64 n
                 | None -> J.Null
               in
               let response =
                 J.Object
                   [ ( "data",
                       J.Array
                         [ J.Object
                             [ ("turnId", J.String "turn_456");
                               ( "item",
                                 J.Object
                                   [ ("type", J.String "contextCompaction");
                                     ("id", J.String "item_1");
                                     ("startedAtMs", opt_int started);
                                     ("completedAtMs", opt_int completed) ] );
                               ("startedAtMs", opt_int started);
                               ("completedAtMs", opt_int completed) ] ] );
                     ("nextCursor", J.Null);
                     ("backwardsCursor", J.String "cursor_0") ]
               in
               all
                 [ json_eq
                     (ok_json (W.thread_items_list_response_to_json response))
                     response;
                   json_eq
                     (ok_json (W.thread_items_list_response_of_json response))
                     response ])
             [ (Some 1789855978123L, Some 1789855979456L);
               (Some 1789855978123L, None);
               (Some 1789855978123L, Some 1789855978123L);
               (None, None) ])
      in
      let without_turn =
        parse
          {|{"threadId":"thr_123","turnId":null,"cursor":null,"limit":null,"sortDirection":null}|}
      in
      all
        [ json_eq (ok_json (W.thread_items_list_params_to_json params)) params;
          cursors_ok;
          invalid_rejected;
          responses_ok;
          json_eq
            (ok_json (W.thread_items_list_params_to_json without_turn))
            without_turn;
          json_eq
            (ok_json
               (W.thread_items_list_params_of_json
                  (parse {|{"threadId":"thr_123"}|})))
            without_turn ] );
    ( "thread_list_params_accepts_single_cwd",
      let params =
        ok_json
          (W.thread_list_params_of_json (parse {|{"cwd":"/workspace"}|}))
      in
      all
        [ field params "cwd" = J.String "/workspace";
          absent params "useStateDbOnly" ] );
    ( "thread_list_params_accepts_multiple_cwds",
      let params =
        ok_json
          (W.thread_list_params_of_json
             (parse {|{"cwd":["/workspace","/other-workspace"]}|}))
      in
      json_eq (field params "cwd")
        (parse {|["/workspace","/other-workspace"]|}) );
    ( "thread_list_params_accepts_state_db_only_flag",
      let params =
        ok_json
          (W.thread_list_params_of_json (parse {|{"useStateDbOnly":true}|}))
      in
      field params "useStateDbOnly" = J.Bool true );
    ( "thread_list_params_accepts_section_id_filter",
      let with_id section_id =
        let params =
          ok_json
            (W.thread_list_params_of_json
               (J.Object [ ("sectionId", J.String section_id) ]))
        in
        all
          [ field params "sectionId" = J.String section_id;
            field (ok_json (W.thread_list_params_to_json params)) "sectionId"
            = J.String section_id ]
      in
      let unsectioned =
        ok_json (W.thread_list_params_of_json (parse {|{"sectionId":null}|}))
      in
      let omitted = ok_json (W.thread_list_params_of_json (parse {|{}|})) in
      all
        [ with_id "01984de2-8f74-7c91-a3b2-5c5e937cf318";
          with_id "01984de2-8f74-7c91-a3b2-5c5e937cf319";
          J.find "sectionId" unsectioned = Some J.Null;
          field (ok_json (W.thread_list_params_to_json unsectioned)) "sectionId"
          = J.Null;
          absent omitted "sectionId";
          absent (ok_json (W.thread_list_params_to_json omitted)) "sectionId" ]
    );
    ( "thread_section_list_params_and_response_round_trip",
      let legacy =
        ok_json
          (W.thread_section_of_json (parse {|{"id":"legacy","name":"Legacy"}|}))
      in
      let params =
        ok_json
          (W.thread_section_list_params_of_json
             (parse {|{"cursor":"section-cursor","limit":25}|}))
      in
      let response =
        parse
          {|{"data":[{"id":"01984de2-8f74-7c91-a3b2-5c5e937cf318","name":"Pinned","appearance":null}],"nextCursor":null}|}
      in
      all
        [ field legacy "appearance" = J.Null;
          json_eq params (parse {|{"cursor":"section-cursor","limit":25}|});
          json_eq
            (ok_json (W.thread_section_list_response_to_json response))
            response;
          json_eq
            (ok_json (W.thread_section_list_response_of_json response))
            response ] );
    ( "thread_section_updates_distinguish_omitted_and_cleared_appearance",
      let omitted =
        ok_json
          (W.thread_section_update_params_of_json
             (parse {|{"sectionId":"section","name":"Work"}|}))
      in
      let cleared =
        ok_json
          (W.thread_section_update_params_of_json
             (parse {|{"sectionId":"section","name":"Work","appearance":null}|}))
      in
      all [ absent omitted "appearance"; J.find "appearance" cleared = Some J.Null ]
    );
    ( "collab_agent_state_maps_interrupted_status",
      json_eq
        (W.collab_agent_state_of_core_agent_status W.Core_agent_interrupted)
        (parse {|{"status":"interrupted","message":null}|}) );
    ( "external_agent_config_plugins_details_round_trip",
      let item =
        ok_json
          (W.external_agent_config_migration_item_of_json
             (parse
                {|{"itemType":"PLUGINS","description":"Install supported plugins from Claude settings","cwd":"/repo","details":{"plugins":[{"marketplaceName":"team-marketplace","pluginNames":["asana"]}]}}|}))
      in
      all
        [ field item "itemType" = J.String "PLUGINS";
          field item "description"
          = J.String "Install supported plugins from Claude settings";
          field item "cwd" = J.String "/repo";
          json_eq (field (field item "details") "plugins")
            (parse
               {|[{"marketplaceName":"team-marketplace","pluginNames":["asana"]}]|});
          json_eq (field (field item "details") "skills") (J.Array []);
          absent (field item "details") "memory" ] );
    ( "external_agent_config_import_params_accept_legacy_plugin_details",
      let params =
        ok_json
          (W.external_agent_config_import_params_of_json
             (parse
                {|{"migrationItems":[{"itemType":"PLUGINS","description":"Install supported plugins from Claude settings","cwd":"/repo","details":{"plugins":[{"marketplaceName":"team-marketplace","pluginNames":["asana"]}]}}]}|}))
      in
      all
        [ field params "source" = J.Null;
          field params "providerId" = J.Null;
          field params "migrationSource" = J.Null;
          (match field params "migrationItems" with
           | J.Array [ item ] ->
               all
                 [ field item "itemType" = J.String "PLUGINS";
                   json_eq (field (field item "details") "plugins")
                     (parse
                        {|[{"marketplaceName":"team-marketplace","pluginNames":["asana"]}]|})
                 ]
           | _ -> false) ] );
    ( "command_execution_request_approval_localization_rejects_relative_additional_permission_paths",
      let params =
        ok_json
          (W.command_execution_request_approval_params_of_json
             (parse
                {|{"threadId":"thr_123","turnId":"turn_123","itemId":"call_123","startedAtMs":1,"command":"cat file","cwd":"/tmp","commandActions":null,"reason":null,"networkApprovalContext":null,"additionalPermissions":{"network":null,"fileSystem":{"read":["relative/path"],"write":null}},"proposedExecpolicyAmendment":null,"proposedNetworkPolicyAmendments":null,"availableDecisions":null}|}))
      in
      match
        W.core_additional_permission_profile_of_additional
          (field params "additionalPermissions")
      with
      | Error e -> e.W.error_kind = "InvalidInput"
      | Ok _ -> false );
    ( "permissions_request_approval_uses_request_permission_profile",
      let params =
        ok_json
          (W.permissions_request_approval_params_of_json
             (parse
                {|{"threadId":"thr_123","turnId":"turn_123","itemId":"call_123","environmentId":"remote","startedAtMs":1,"cwd":"/repo","reason":"Select a workspace root","permissions":{"network":{"enabled":true},"fileSystem":{"read":["/tmp/read-only"],"write":["/tmp/read-write"]}}}|}))
      in
      let expected_core =
        { W.core_add_network = Some { W.core_net_enabled = Some true };
          W.core_add_file_system =
            Some
              (W.core_file_system_permissions_from_read_write_roots
                 (Some [ "/tmp/read-only" ]) (Some [ "/tmp/read-write" ])) }
      in
      all
        [ field params "cwd" = J.String "/repo";
          field params "environmentId" = J.String "remote";
          json_eq (field params "permissions")
            (parse
               {|{"network":{"enabled":true},"fileSystem":{"read":["/tmp/read-only"],"write":["/tmp/read-write"]}}|});
          W.core_request_permission_profile_of_request
            (field params "permissions")
          = Ok expected_core ] );
    ( "permissions_request_approval_rejects_macos_permissions",
      match
        W.permissions_request_approval_params_of_json
          (parse
             {|{"threadId":"thr_123","turnId":"turn_123","itemId":"call_123","startedAtMs":1,"cwd":"/repo","reason":"Select a workspace root","permissions":{"network":null,"fileSystem":null,"macos":{"preferences":"read_only","automations":"none","launchServices":false,"accessibility":false,"calendar":false,"reminders":false,"contacts":"none"}}}|})
      with
      | Error message ->
          let needle = "unknown field `macos`" in
          let n = String.length message and m = String.length needle in
          let rec go i =
            i + m <= n && (String.sub message i m = needle || go (i + 1))
          in
          go 0
      | Ok _ -> false );
    ( "additional_file_system_permissions_preserves_canonical_entries",
      let core =
        { W.core_entries =
            [ W.core_entry (W.Core_special W.Core_special_root) W.Access_write;
              W.core_entry (W.Core_glob_pattern "**/*.env") W.Access_deny ];
          W.core_glob_scan_max_depth = Some 2 }
      in
      let permissions = W.additional_file_system_permissions_of_core core in
      let foreign_ok =
        all
          (List.map
             (fun path ->
               let uri =
                 match
                   Path_uri.legacy_app_path_string_to_inferred_path_uri
                     (Path_uri.legacy_app_path_string_from_string path)
                 with
                 | Some uri -> uri
                 | None -> Path_uri.from_abs_path "/invalid"
               in
               let core =
                 W.core_file_system_permissions_from_read_write_path_uris
                   (Some [ uri ]) None
               in
               let permissions =
                 W.additional_file_system_permissions_of_core core
               in
               all
                 [ json_eq (field permissions "read")
                     (J.Array [ J.String path ]);
                   (match field permissions "entries" with
                    | J.Array entries -> List.length entries = 1
                    | _ -> false);
                   W.core_file_system_permissions_of_additional permissions
                   = Ok core ])
             [ "C:\\workspace\\read-only"; "\\\\server\\share\\read-only" ])
      in
      all
        [ json_eq permissions
            (parse
               {|{"read":null,"write":null,"globScanMaxDepth":2,"entries":[{"path":{"type":"special","value":{"kind":"root"}},"access":"write"},{"path":{"type":"glob_pattern","pattern":"**/*.env"},"access":"deny"}]}|});
          W.core_file_system_permissions_of_additional permissions = Ok core;
          foreign_ok;
          (match
             W.core_file_system_permissions_of_additional
               (parse
                  {|{"read":["\\\\localhost\\share"],"write":null}|})
           with
           | Ok _ -> true
           | Error _ -> false) ] );
    ( "additional_file_system_permissions_populates_entries_for_legacy_roots",
      let core =
        W.core_file_system_permissions_from_read_write_roots
          (Some [ "/read-only" ]) (Some [ "/read-write" ])
      in
      let permissions = W.additional_file_system_permissions_of_core core in
      all
        [ json_eq permissions
            (parse
               {|{"read":["/read-only"],"write":["/read-write"],"entries":[{"path":{"type":"path","path":"/read-only"},"access":"read"},{"path":{"type":"path","path":"/read-write"},"access":"write"}]}|});
          W.core_file_system_permissions_of_additional permissions = Ok core ]
    );
      ( "additional_file_system_permissions_rejects_zero_glob_scan_depth",
      is_error
        (W.additional_file_system_permissions_of_json
           (parse
              {|{"read":null,"write":null,"globScanMaxDepth":0,"entries":[]}|}))
    );
    ( "legacy_current_working_directory_special_path_deserializes_as_project_roots",
      let special =
        ok_json
          (W.file_system_special_path_of_json
             (parse {|{"kind":"current_working_directory"}|}))
      in
      all
        [ json_eq special (parse {|{"kind":"project_roots","subpath":null}|});
          json_eq (ok_json (W.file_system_special_path_to_json special)) special
        ] );
    ( "permissions_request_approval_response_uses_granted_permission_profile_without_macos",
      let response =
        ok_json
          (W.permissions_request_approval_response_of_json
             (parse
                {|{"permissions":{"network":{"enabled":true},"fileSystem":{"read":["/tmp/read-only"],"write":["/tmp/read-write"]}}}|}))
      in
      let expected_core =
        { W.core_add_network = Some { W.core_net_enabled = Some true };
          W.core_add_file_system =
            Some
              (W.core_file_system_permissions_from_read_write_roots
                 (Some [ "/tmp/read-only" ]) (Some [ "/tmp/read-write" ])) }
      in
      all
        [ json_eq (field response "permissions")
            (parse
               {|{"network":{"enabled":true},"fileSystem":{"read":["/tmp/read-only"],"write":["/tmp/read-write"]}}|});
          W.core_additional_permission_profile_of_granted
            (field response "permissions")
          = Ok expected_core ] );
    ( "permissions_request_approval_response_defaults_scope_to_turn",
      let response =
        ok_json
          (W.permissions_request_approval_response_of_json
             (parse {|{"permissions":{}}|}))
      in
      all
        [ field response "scope" = J.String "turn";
          absent response "strictAutoReview" ] );
    ( "permissions_request_approval_response_accepts_strict_auto_review",
      let response =
        ok_json
          (W.permissions_request_approval_response_of_json
             (parse {|{"permissions":{},"strictAutoReview":true}|}))
      in
      field response "strictAutoReview" = J.Bool true );
    ( "permission_profile_selection_uses_id_string",
      let start =
        ok_json
          (W.thread_start_params_of_json
             (J.Object
                [ ( "permissions",
                    J.String W.built_in_permission_profile_workspace ) ]))
      in
      let turn =
        ok_json
          (W.turn_start_params_of_json
             (parse
                {|{"threadId":"thread-1","input":[],"permissions":"dev"}|}))
      in
      let command =
        ok_json
          (W.command_exec_params_of_json
             (parse
                {|{"command":["echo","hello"],"permissionProfile":"dev"}|}))
      in
      let resume =
        ok_json
          (W.thread_resume_params_of_json
             (J.Object
                [ ("threadId", J.String "thread-1");
                  ( "permissions",
                    J.String W.built_in_permission_profile_workspace ) ]))
      in
      let fork =
        ok_json
          (W.thread_fork_params_of_json
             (J.Object
                [ ("threadId", J.String "thread-1");
                  ( "permissions",
                    J.String W.built_in_permission_profile_workspace ) ]))
      in
      all
        [ W.built_in_permission_profile_workspace = ":workspace";
          field start "permissions" = J.String ":workspace";
          field turn "permissions" = J.String "dev";
          field command "permissionProfile" = J.String "dev";
          field resume "permissions" = J.String ":workspace";
          field fork "permissions" = J.String ":workspace" ] );
    ( "thread_path_params_deserialize_empty_path_as_none",
      let resume =
        ok_json
          (W.thread_resume_params_of_json
             (parse {|{"threadId":"thread-1","path":""}|}))
      in
      let fork =
        ok_json
          (W.thread_fork_params_of_json
             (parse {|{"threadId":"thread-1","path":""}|}))
      in
      let resume_with_path =
        ok_json
          (W.thread_resume_params_of_json
             (parse
                {|{"threadId":"thread-1","path":"/tmp/resume-thread.jsonl"}|}))
      in
      all
        [ field resume "path" = J.Null;
          field fork "path" = J.Null;
          field resume_with_path "path"
          = J.String "/tmp/resume-thread.jsonl" ] );
    ( "thread_fork_last_turn_id_round_trips",
      let params =
        ok_json
          (W.thread_fork_params_of_json
             (parse {|{"threadId":"thread-1","lastTurnId":"turn-2"}|}))
      in
      let omitted =
        ok_json
          (W.thread_fork_params_to_json (parse {|{"threadId":"thread-1"}|}))
      in
      all
        [ field params "lastTurnId" = J.String "turn-2";
          field (ok_json (W.thread_fork_params_to_json params)) "lastTurnId"
          = J.String "turn-2";
          field omitted "lastTurnId" = J.Null ] );
    ( "fs_get_metadata_response_round_trips_minimal_fields",
      let response =
        parse
          {|{"isDirectory":false,"isFile":true,"isSymlink":false,"createdAtMs":123,"modifiedAtMs":456,"sizeBytes":5}|}
      in
      let legacy =
        ok_json
          (W.fs_get_metadata_response_of_json (remove_field response "sizeBytes"))
      in
      all
        [ json_eq (ok_json (W.fs_get_metadata_response_to_json response))
            response;
          json_eq (ok_json (W.fs_get_metadata_response_of_json response))
            response;
          field legacy "sizeBytes" = J.Null;
          json_eq legacy (set_field response "sizeBytes" J.Null) ] );
    ( "fs_read_file_response_round_trips_base64_data",
      let response = parse {|{"dataBase64":"aGVsbG8="}|} in
      all
        [ json_eq (ok_json (W.fs_read_file_response_to_json response)) response;
          json_eq (ok_json (W.fs_read_file_response_of_json response)) response
        ] );
    ( "fs_read_file_params_round_trip",
      let params = parse {|{"path":"/tmp/example.txt"}|} in
      all
        [ json_eq (ok_json (W.fs_read_file_params_to_json params)) params;
          json_eq (ok_json (W.fs_read_file_params_of_json params)) params ] );
    ( "fs_create_directory_params_round_trip_with_default_recursive",
      let params = parse {|{"path":"/tmp/example","recursive":null}|} in
      all
        [ json_eq (ok_json (W.fs_create_directory_params_to_json params)) params;
          json_eq (ok_json (W.fs_create_directory_params_of_json params)) params
        ] );
    ( "fs_write_file_params_round_trip_with_base64_data",
      let params = parse {|{"path":"/tmp/example.bin","dataBase64":"AAE="}|} in
      all
        [ json_eq (ok_json (W.fs_write_file_params_to_json params)) params;
          json_eq (ok_json (W.fs_write_file_params_of_json params)) params ] );
    ( "fs_copy_params_round_trip_with_recursive_directory_copy",
      let params =
        parse
          {|{"sourcePath":"/tmp/source","destinationPath":"/tmp/destination","recursive":true}|}
      in
      all
        [ json_eq (ok_json (W.fs_copy_params_to_json params)) params;
          json_eq (ok_json (W.fs_copy_params_of_json params)) params ] );
    ( "thread_shell_command_params_round_trip",
      all
        (List.map
           (fun timeout ->
             let params =
               J.Object
                 [ ("threadId", J.String "thr_123");
                   ("command", J.String "printf 'hello world\\n'");
                   ("timeoutMs", timeout) ]
             in
             all
               [ json_eq
                   (ok_json (W.thread_shell_command_params_to_json params))
                   params;
                 json_eq
                   (ok_json (W.thread_shell_command_params_of_json params))
                   params ])
           [ J.Null; J.int 0; J.int 28800000 ]) );
    ( "thread_shell_command_params_without_timeout_remain_valid",
      let decoded =
        ok_json
          (W.thread_shell_command_params_of_json
             (parse {|{"threadId":"thr_123","command":"echo hello"}|}))
      in
      json_eq decoded
        (parse {|{"threadId":"thr_123","command":"echo hello","timeoutMs":null}|})
    );
    ( "thread_shell_command_response_round_trip",
      let response = parse {|{}|} in
      all
        [ json_eq (ok_json (W.thread_shell_command_response_to_json response))
            response;
          json_eq (ok_json (W.thread_shell_command_response_of_json response))
            response ] );
    ( "fs_changed_notification_round_trips",
      let notification =
        parse
          {|{"watchId":"0195ec6b-1d6f-7c2e-8c7a-56f2c4a8b9d1","changedPaths":["/tmp/repo/.git/HEAD","/tmp/repo/.git/FETCH_HEAD"]}|}
      in
      all
        [ json_eq (ok_json (W.fs_changed_notification_to_json notification))
            notification;
          json_eq (ok_json (W.fs_changed_notification_of_json notification))
            notification ] );
    ( "command_exec_params_default_optional_streaming_flags",
      let params =
        ok_json
          (W.command_exec_params_of_json
             (parse {|{"command":["ls","-la"],"timeoutMs":1000,"cwd":"/tmp"}|}))
      in
      json_eq params
        (parse
           {|{"command":["ls","-la"],"processId":null,"outputBytesCap":null,"timeoutMs":1000,"cwd":"/tmp","env":null,"size":null,"sandboxPolicy":null,"permissionProfile":null}|})
      && all
           (List.map (absent params)
              [ "tty"; "streamStdin"; "streamStdoutStderr";
                "disableOutputCap"; "disableTimeout" ]) );
    ( "command_exec_params_round_trips_disable_timeout",
      let value =
        parse
          {|{"command":["sleep","30"],"processId":"sleep-1","disableTimeout":true,"timeoutMs":null,"cwd":null,"env":null,"size":null,"sandboxPolicy":null,"permissionProfile":null,"outputBytesCap":null}|}
      in
      all
        [ json_eq (ok_json (W.command_exec_params_to_json value)) value;
          json_eq (ok_json (W.command_exec_params_of_json value)) value ] );
    ( "process_spawn_params_round_trips_without_sandbox_policy",
      let value =
        parse
          {|{"command":["sleep","30"],"processHandle":"sleep-1","cwd":"/readable","env":null,"size":null}|}
      in
      all
        [ json_eq (ok_json (W.process_spawn_params_to_json value)) value;
          json_eq (ok_json (W.process_spawn_params_of_json value)) value;
          absent value "sandboxPolicy" ] );
    ( "process_spawn_params_distinguish_omitted_null_and_value_limits",
      let base =
        parse
          {|{"command":["sleep","30"],"processHandle":"sleep-1","cwd":"/readable"}|}
      in
      let omitted = ok_json (W.process_spawn_params_of_json base) in
      let disabled =
        ok_json
          (W.process_spawn_params_of_json
             (parse
                {|{"command":["sleep","30"],"processHandle":"sleep-1","cwd":"/readable","outputBytesCap":null,"timeoutMs":null}|}))
      in
      let explicit =
        ok_json
          (W.process_spawn_params_of_json
             (parse
                {|{"command":["sleep","30"],"processHandle":"sleep-1","cwd":"/readable","outputBytesCap":123,"timeoutMs":456}|}))
      in
      all
        [ absent omitted "outputBytesCap";
          absent omitted "timeoutMs";
          J.find "outputBytesCap" disabled = Some J.Null;
          J.find "timeoutMs" disabled = Some J.Null;
          field explicit "outputBytesCap" = J.int 123;
          field explicit "timeoutMs" = J.int 456;
          json_eq
            (remove_field (remove_field disabled "outputBytesCap") "timeoutMs")
            omitted;
          field omitted "env" = J.Null;
          field omitted "size" = J.Null ] );
    ( "command_exec_params_round_trips_disable_output_cap",
      let value =
        parse
          {|{"command":["yes"],"processId":"yes-1","streamStdoutStderr":true,"outputBytesCap":null,"disableOutputCap":true,"timeoutMs":null,"cwd":null,"env":null,"size":null,"sandboxPolicy":null,"permissionProfile":null}|}
      in
      all
        [ json_eq (ok_json (W.command_exec_params_to_json value)) value;
          json_eq (ok_json (W.command_exec_params_of_json value)) value ] );
    ( "command_exec_params_round_trips_env_overrides_and_unsets",
      let value =
        parse
          {|{"command":["printenv","FOO"],"processId":"env-1","outputBytesCap":null,"timeoutMs":null,"cwd":null,"env":{"FOO":"override","BAR":"added","BAZ":null},"size":null,"sandboxPolicy":null,"permissionProfile":null}|}
      in
      all
        [ json_eq (ok_json (W.command_exec_params_to_json value)) value;
          json_eq (ok_json (W.command_exec_params_of_json value)) value ] );
  ]

let check_count = List.length checks
