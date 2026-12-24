(* Shallow-pin deepening round 16 (2026-12-25), protocol
   line: executable semantic 1:1 pins for the next 50
   Registered_semantics cases of app-server-protocol
   protocol/v2/tests.rs
   (command_exec_write_round_trips_close_only_payload ..
   audio_references_round_trip_through_core_and_json).
   Each check is named by its upstream test fn and
   transcribes that test's assertion semantics against the
   production bodies in
   Codex_app_server_v2_exec_policy_mcp_codecs (plus the
   round-15 wire codecs and core config types).
   Modelled deltas pinned at their observable surface, as in
   prior rounds: typed values are their normalized camelCase
   wire JSON, core policies are the typed OCaml records,
   absolute-path fixtures are native paths on this host, the
   tempdir workspace root is a scratch directory created for
   the pin (with its .git metadata dir, as upstream), and
   JSON equality is canonical. Absent-vs-null is asserted
   where upstream serde skips or older-server defaults fill.
   Deviations found by these pins are fixed in the
   production bodies, not in the pins (see COVERAGE.md
   round 16).
   ococ overlap (registered only, per standing rule): ococ
   has no codex app-server v2 wire surface; nothing reused. *)

module J = Codex_json
module W = Codex_app_server_v2_wire_codecs
module C = Codex_app_server_v2_exec_policy_mcp_codecs
module Cfg = Codex_config_types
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
let ok_json = function Ok value -> value | Error _ -> J.Null
let is_error = function Error _ -> true | Ok _ -> false

let field json key =
  match J.find key json with Some value -> value | None -> J.Null

let round_trip codec text =
  let value = parse text in
  all [ json_eq (ok_json (codec value)) value ]

let granular sandbox rules skill request mcp =
  Cfg.Granular
    { Cfg.sandbox_approval = sandbox; rules; skill_approval = skill;
      request_permissions = request; mcp_elicitations = mcp }

let granular_json sandbox rules skill request mcp =
  Printf.sprintf
    {|{"granular":{"sandbox_approval":%b,"rules":%b,"skill_approval":%b,"request_permissions":%b,"mcp_elicitations":%b}}|}
    sandbox rules skill request mcp

let checks =
  [
    ( "command_exec_write_round_trips_close_only_payload",
      round_trip C.command_exec_write_params_of_json
        {|{"processId":"proc-7","deltaBase64":null,"closeStdin":true}|} );
    ( "command_exec_terminate_round_trips",
      round_trip C.command_exec_terminate_params_of_json
        {|{"processId":"proc-8"}|} );
    ( "command_exec_params_round_trip_with_size",
      round_trip W.command_exec_params_of_json
        {|{"command":["top"],"processId":"pty-1","tty":true,"outputBytesCap":null,"timeoutMs":null,"cwd":null,"env":null,"size":{"rows":40,"cols":120},"sandboxPolicy":null,"permissionProfile":null}|}
    );
    ( "command_exec_resize_round_trips",
      round_trip C.command_exec_resize_params_of_json
        {|{"processId":"proc-9","size":{"rows":50,"cols":160}}|} );
    ( "command_exec_output_delta_round_trips",
      round_trip C.command_exec_output_delta_notification_of_json
        {|{"processId":"proc-1","stream":"stdout","deltaBase64":"AQI=","capReached":false}|}
    );
    ( "process_control_params_round_trip",
      all
        [ round_trip C.process_write_stdin_params_of_json
            {|{"processHandle":"proc-7","deltaBase64":null,"closeStdin":true}|};
          round_trip C.process_resize_pty_params_of_json
            {|{"processHandle":"proc-7","size":{"rows":50,"cols":160}}|};
          round_trip C.process_kill_params_of_json
            {|{"processHandle":"proc-7"}|} ] );
    ( "process_notifications_round_trip",
      let exited =
        parse
          {|{"processHandle":"proc-1","exitCode":0,"outputDrainTimedOut":true,"stdout":"out","stdoutCapReached":false,"stderr":"err","stderrCapReached":true}|}
      in
      let legacy =
        J.Object
          (List.filter
             (fun (key, _) -> key <> "outputDrainTimedOut")
             (W.fields_of exited))
      in
      all
        [ round_trip C.process_output_delta_notification_of_json
            {|{"processHandle":"proc-1","stream":"stdout","deltaBase64":"AQI=","capReached":false}|};
          json_eq (ok_json (C.process_exited_notification_of_json exited))
            exited;
          field
            (ok_json (C.process_exited_notification_of_json legacy))
            "outputDrainTimedOut"
          = J.Null ] );
    ( "command_execution_output_delta_round_trips",
      round_trip C.command_execution_output_delta_notification_of_json
        "{\"threadId\":\"thread-1\",\"turnId\":\"turn-1\",\"itemId\":\"item-1\",\"delta\":\"\239\191\189a\\n\"}"
    );
    ( "sandbox_policy_round_trips_external_sandbox_network_access",
      let v2 =
        C.Sandbox_external_sandbox { network_access = C.Network_enabled }
      in
      match C.sandbox_policy_try_to_core v2 with
      | Ok core ->
          core
          = Cfg.External_sandbox { network_access = Cfg.Network_enabled }
          && C.sandbox_policy_of_core core = v2
      | Error _ -> false );
    ( "sandbox_policy_round_trips_read_only_network_access",
      let v2 = C.Sandbox_read_only { network_access = true } in
      match C.sandbox_policy_try_to_core v2 with
      | Ok core ->
          core = Cfg.Read_only { network_access = true }
          && C.sandbox_policy_of_core core = v2
      | Error _ -> false );
    ( "ask_for_approval_granular_round_trips_request_permissions_flag",
      let v2 = granular true false false true false in
      C.ask_for_approval_to_core v2 = v2
      && C.ask_for_approval_of_core (C.ask_for_approval_to_core v2) = v2
      && json_eq (C.ask_for_approval_to_json v2)
           (parse (granular_json true false false true false)) );
    ( "ask_for_approval_granular_defaults_missing_optional_flags_to_false",
      C.ask_for_approval_of_json
        (parse
           {|{"granular":{"sandbox_approval":true,"rules":false,"mcp_elicitations":true}}|})
      = Ok (granular true false false false true) );
    ( "ask_for_approval_granular_is_marked_experimental",
      C.ask_for_approval_experimental_reason
        (granular true false false false true)
      = Some "askForApproval.granular"
      && C.ask_for_approval_experimental_reason Cfg.On_request = None );
    ( "config_granular_approval_policy_is_marked_experimental",
      C.config_experimental_reason
        (parse
           (Printf.sprintf {|{"approval_policy":%s}|}
              (granular_json false true false false true)))
      = Some "askForApproval.granular" );
    ( "config_approvals_reviewer_is_marked_experimental",
      C.config_experimental_reason
        (parse {|{"approvals_reviewer":"auto_review"}|})
      = Some "config/read.approvalsReviewer" );
    ( "config_requirements_granular_allowed_approval_policy_is_marked_experimental",
      C.config_requirements_experimental_reason
        (parse
           (Printf.sprintf {|{"allowedApprovalPolicies":[%s]}|}
              (granular_json true true false false false)))
      = Some "askForApproval.granular" );
    ( "config_requirements_read_defaults_allow_local_for_older_servers",
      let response =
        ok_json
          (C.config_requirements_read_response_of_json
             (parse {|{"requirements":{"allowRemoteControl":false}}|}))
      in
      field (field response "requirements") "allowLocal" = J.Bool true );
    ( "config_requirements_read_accepts_foreign_path_uris",
      let response =
        ok_json
          (C.config_requirements_read_response_of_json
             (parse
                {|{"requirements":{"sqliteHome":"file:///C:/Users/alice/.codex/state","logDir":"file:///C:/Users/alice/.codex/logs","modelCatalogJson":"file:///C:/Users/alice/.codex/models.json"}}|}))
      in
      let requirements = field response "requirements" in
      all
        (List.map
           (fun (name, uri) ->
             field requirements name = J.String uri
             &&
             match Path_uri.path_uri_parse uri with
             | Ok parsed -> Path_uri.path_uri_to_string parsed = uri
             | Error _ -> false)
           [ ("sqliteHome", "file:///C:/Users/alice/.codex/state");
             ("logDir", "file:///C:/Users/alice/.codex/logs");
             ( "modelCatalogJson",
               "file:///C:/Users/alice/.codex/models.json" ) ]) );
    ( "client_request_thread_start_granular_approval_policy_is_marked_experimental",
      C.client_request_experimental_reason "ThreadStart"
        (parse
           (Printf.sprintf {|{"approvalPolicy":%s}|}
              (granular_json true false false true false)))
      = Some "askForApproval.granular" );
    ( "client_request_thread_resume_granular_approval_policy_is_marked_experimental",
      C.client_request_experimental_reason "ThreadResume"
        (parse
           (Printf.sprintf
              {|{"threadId":"thr_123","approvalPolicy":%s}|}
              (granular_json false true false false true)))
      = Some "askForApproval.granular" );
    ( "client_request_thread_fork_granular_approval_policy_is_marked_experimental",
      C.client_request_experimental_reason "ThreadFork"
        (parse
           (Printf.sprintf
              {|{"threadId":"thr_456","approvalPolicy":%s}|}
              (granular_json true false false false true)))
      = Some "askForApproval.granular" );
    ( "client_request_turn_start_granular_approval_policy_is_marked_experimental",
      C.client_request_experimental_reason "TurnStart"
        (parse
           (Printf.sprintf
              {|{"threadId":"thr_123","input":[],"approvalPolicy":%s}|}
              (granular_json false true false false true)))
      = Some "askForApproval.granular" );
    ( "mcp_server_elicitation_response_round_trips_rmcp_result",
      let rmcp = parse {|{"action":"accept","content":{"confirmed":true}}|} in
      let v2 = ok_json (C.elicitation_response_of_rmcp_result rmcp) in
      all
        [ json_eq v2
            (parse
               {|{"action":"accept","content":{"confirmed":true},"_meta":null}|});
          json_eq (ok_json (C.rmcp_result_of_elicitation_response v2)) rmcp
        ] );
    ( "mcp_server_elicitation_request_from_core_url_request",
      json_eq
        (ok_json
           (C.elicitation_request_of_core_json
              (parse
                 {|{"mode":"url","message":"Finish sign-in","url":"https://example.com/complete","elicitation_id":"elicitation-123"}|})))
        (parse
           {|{"mode":"url","_meta":null,"message":"Finish sign-in","url":"https://example.com/complete","elicitationId":"elicitation-123"}|})
    );
    ( "mcp_server_user_verification_metadata_round_trips_from_core",
      all
        (List.map
           (fun meta ->
             let wire =
               J.Object
                 ([ ("mode", J.String "openai/userVerification");
                    ("title", J.String "Approve");
                    ("description", J.String "Review operation");
                    ("challenge", J.String "AQID") ]
                 @
                 match meta with
                 | None -> []
                 | Some meta -> [ ("_meta", meta) ])
             in
             let expected =
               J.Object
                 [ ("mode", J.String "openai/userVerification");
                   ( "_meta",
                     match meta with Some meta -> meta | None -> J.Null );
                   ("title", J.String "Approve");
                   ("description", J.String "Review operation");
                   ("challenge", J.String "AQID") ]
             in
             all
               [ json_eq
                   (ok_json (C.elicitation_request_of_core_json wire))
                   expected;
                 json_eq (ok_json (C.elicitation_request_of_json wire))
                   expected;
                 json_eq
                   (ok_json (C.elicitation_request_to_json expected))
                   expected ])
           [ None;
             Some (parse {|{"example/display":{"label":"Operation"}}|}) ])
    );
    ( "mcp_server_elicitation_request_from_core_form_request",
      json_eq
        (ok_json
           (C.elicitation_request_of_core_json
              (parse
                 {|{"mode":"form","message":"Allow this request?","requested_schema":{"type":"object","properties":{"confirmed":{"type":"boolean"}},"required":["confirmed"]}}|})))
        (parse
           {|{"mode":"form","_meta":null,"message":"Allow this request?","requestedSchema":{"type":"object","properties":{"confirmed":{"type":"boolean"}},"required":["confirmed"]}}|})
    );
    ( "mcp_server_elicitation_request_from_core_openai_form_request",
      let schema =
        {|{"type":"object","properties":{"template":{"type":"openai/imagePicker","title":"Template","items":[{"id":"monthly-review","title":"Monthly review","image":"data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciLz4="}]}},"required":["template"]}|}
      in
      json_eq
        (ok_json
           (C.elicitation_request_of_core_json
              (parse
                 (Printf.sprintf
                    {|{"mode":"openai/form","message":"Choose a report","requested_schema":%s}|}
                    schema))))
        (parse
           (Printf.sprintf
              {|{"mode":"openai/form","_meta":null,"message":"Choose a report","requestedSchema":%s}|}
              schema)) );
    ( "mcp_elicitation_schema_matches_mcp_2025_11_25_primitives",
      let input =
        parse
          {|{"$schema":"https://json-schema.org/draft/2020-12/schema","type":"object","properties":{"email":{"type":"string","title":"Email","description":"Work email address","format":"email","default":"dev@example.com"},"count":{"type":"integer","title":"Count","description":"How many items to create","minimum":1,"maximum":5,"default":3},"confirmed":{"type":"boolean","title":"Confirm","description":"Approve the pending action","default":true},"legacyChoice":{"type":"string","title":"Action","description":"Legacy titled enum form","enum":["allow","deny"],"enumNames":["Allow","Deny"],"default":"allow"}},"required":["email","confirmed"]}|}
      in
      let kind_of name =
        match
          C.elicitation_primitive_schema_of_json
            (field (field input "properties") name)
        with
        | Ok (kind, _) -> kind
        | Error _ -> ""
      in
      all
        [ json_eq (ok_json (C.elicitation_schema_of_json input)) input;
          kind_of "email" = "string";
          kind_of "count" = "number";
          kind_of "confirmed" = "boolean";
          kind_of "legacyChoice" = "enumLegacy" ] );
    ( "mcp_elicitation_preserves_integer_and_number_schema_wire_values",
      all
        (List.map
           (fun (input, expected) ->
             json_eq
               (ok_json
                  (C.elicitation_primitive_schema_to_json (parse input)))
               (parse expected))
           [ ( {|{"type":"integer","minimum":-9223372036854775807,"maximum":18446744073709551615,"default":9007199254740993}|},
               {|{"type":"integer","minimum":-9223372036854775807,"maximum":18446744073709551615,"default":9007199254740993}|}
             );
             ( {|{"type":"number","minimum":1.0,"maximum":99.0,"default":30.0}|},
               {|{"type":"number","minimum":1.0,"maximum":99.0,"default":30.0}|}
             );
             ( {|{"type":"integer","minimum":1.5,"maximum":99.0,"default":30.0}|},
               {|{"type":"integer","minimum":1.5,"maximum":99,"default":30}|}
             ) ]) );
    ( "mcp_server_elicitation_request_rejects_null_core_form_schema",
      is_error
        (C.elicitation_request_of_core_json
           (parse
              {|{"mode":"form","_meta":{"persist":"session"},"message":"Allow this request?","requested_schema":null}|}))
    );
    ( "mcp_server_elicitation_request_rejects_invalid_core_form_schema",
      is_error
        (C.elicitation_request_of_core_json
           (parse
              {|{"mode":"form","message":"Allow this request?","requested_schema":{"type":"object","properties":{"confirmed":{"type":"object"}}}}|}))
    );
    ( "mcp_server_elicitation_response_serializes_nullable_content",
      json_eq
        (ok_json
           (C.elicitation_response_to_json
              (parse {|{"action":"decline","content":null,"_meta":null}|})))
        (parse {|{"action":"decline","content":null,"_meta":null}|}) );
    ( "mcp_server_status_serializes_absent_server_info_as_null",
      round_trip C.list_mcp_server_status_response_of_json
        {|{"data":[{"name":"not-ready","environmentId":null,"runtimeStatus":null,"pluginId":null,"httpOrigin":null,"httpUrl":null,"serverInfo":null,"serverCapabilities":null,"toolListMeta":null,"tools":{},"toolsError":null,"resources":[],"resourceTemplates":[],"authStatus":"unknown"}],"nextCursor":null}|}
    );
    ( "mcp_server_status_accepts_older_inventory_without_runtime_status",
      json_eq
        (ok_json
           (C.mcp_server_status_of_json
              (parse
                 {|{"name":"older-server","pluginId":null,"serverInfo":null,"tools":{},"resources":[],"resourceTemplates":[],"authStatus":"unknown"}|})))
        (parse
           {|{"name":"older-server","environmentId":null,"runtimeStatus":null,"pluginId":null,"httpOrigin":null,"httpUrl":null,"serverInfo":null,"serverCapabilities":null,"toolListMeta":null,"tools":{},"toolsError":null,"resources":[],"resourceTemplates":[],"authStatus":"unknown"}|})
    );
    ( "mcp_server_status_updated_accepts_missing_thread_id_and_duration",
      json_eq
        (ok_json
           (C.mcp_server_status_updated_notification_of_json
              (parse
                 {|{"name":"optional_broken","status":"failed","error":"handshake failed"}|})))
        (parse
           {|{"threadId":null,"name":"optional_broken","environmentId":null,"status":"failed","durationMs":null,"error":"handshake failed","failureReason":null}|})
    );
    ( "mcp_server_status_updated_serializes_failure_reason_and_duration",
      json_eq
        (ok_json
           (C.mcp_server_status_updated_server_notification
              (parse
                 {|{"threadId":"thread-1","name":"expired-oauth","environmentId":"remote","status":"failed","durationMs":482,"error":"OAuth credentials expired","failureReason":"reauthenticationRequired"}|})))
        (parse
           {|{"method":"mcpServer/startupStatus/updated","params":{"threadId":"thread-1","name":"expired-oauth","environmentId":"remote","status":"failed","durationMs":482,"error":"OAuth credentials expired","failureReason":"reauthenticationRequired"}}|})
    );
    ( "mcp_server_status_serializes_absent_server_info_metadata_as_null",
      round_trip C.list_mcp_server_status_response_of_json
        {|{"data":[{"name":"initialized","environmentId":null,"runtimeStatus":null,"pluginId":"lookup@test","httpOrigin":null,"httpUrl":null,"serverCapabilities":null,"toolListMeta":null,"serverInfo":{"name":"lookup-server","title":null,"version":"1.0.0","description":null,"icons":null,"websiteUrl":null},"tools":{},"toolsError":null,"resources":[],"resourceTemplates":[],"authStatus":"unsupported"}],"nextCursor":null}|}
    );
    ( "sandbox_policy_round_trips_workspace_write_access",
      let root =
        Filename.concat (Filename.get_temp_dir_name ())
          ("occx-r16-workspace-" ^ string_of_int (Unix.getpid ()))
      in
      (try Unix.mkdir root 0o700 with Unix.Unix_error _ -> ());
      (try Unix.mkdir (Filename.concat root ".git") 0o700
       with Unix.Unix_error _ -> ());
      let v2 =
        C.Sandbox_workspace_write
          { writable_roots = [ root; root ]; network_access = true;
            exclude_tmpdir_env_var = false; exclude_slash_tmp = false }
      in
      let core_ok =
        match C.sandbox_policy_try_to_core v2 with
        | Ok core ->
            core
            = Cfg.Workspace_write
                { writable_roots = [ root; root ]; network_access = true;
                  exclude_tmpdir_env_var = false; exclude_slash_tmp = false }
            && C.sandbox_policy_of_core core = v2
        | Error _ -> false
      in
      let template_ok =
        match C.sandbox_policy_permission_profile_template v2 with
        | Ok template ->
            (not
               (List.exists
                  (fun entry ->
                    entry.W.core_entry_access = W.Access_read
                    &&
                    match entry.W.core_entry_path with
                    | W.Core_path _ -> true
                    | _ -> false)
                  template.C.template_entries))
            &&
            (match
               C.legacy_sandbox_policy_template_of_permission_profile_template
                 template
             with
             | Ok legacy -> legacy = v2
             | Error _ -> false)
        | Error _ -> false
      in
      core_ok && template_ok );
    ( "sandbox_policy_template_preserves_foreign_writable_roots",
      let root = "C:\\extra" in
      match
        C.sandbox_policy_of_json
          (J.Object
             [ ("type", J.String "workspaceWrite");
               ("writableRoots", J.Array [ J.String root ]) ])
      with
      | Ok policy -> (
          match C.sandbox_policy_permission_profile_template policy with
          | Ok template ->
              let expected_uri =
                match
                  Path_uri.legacy_app_path_string_to_inferred_path_uri
                    (Path_uri.legacy_app_path_string_from_string root)
                with
                | Some uri -> uri
                | None -> Path_uri.from_abs_path "/extra"
              in
              List.exists
                (fun entry ->
                  entry.W.core_entry_access = W.Access_write
                  && entry.W.core_entry_path = W.Core_path expected_uri)
                template.C.template_entries
          | Error _ -> false)
      | Error _ -> false );
    ( "sandbox_policy_rejects_home_relative_writable_roots_for_enforcement",
      match
        C.sandbox_policy_of_json
          (parse
             {|{"type":"workspaceWrite","writableRoots":["~/extra"]}|})
      with
      | Ok policy -> (
          match C.sandbox_policy_try_to_core policy with
          | Error error -> error.W.error_kind = "InvalidInput"
          | Ok _ -> false)
      | Error _ -> false );
    ( "sandbox_policy_deserializes_legacy_read_only_full_access_field",
      C.sandbox_policy_of_json
        (parse
           {|{"type":"readOnly","access":{"type":"fullAccess"},"networkAccess":true}|})
      = Ok (C.Sandbox_read_only { network_access = true }) );
    ( "sandbox_policy_deserializes_legacy_workspace_write_full_access_field",
      C.sandbox_policy_of_json
        (parse
           {|{"type":"workspaceWrite","writableRoots":["/workspace"],"readOnlyAccess":{"type":"fullAccess"},"networkAccess":true,"excludeTmpdirEnvVar":true,"excludeSlashTmp":true}|})
      = Ok
          (C.Sandbox_workspace_write
             { writable_roots = [ "/workspace" ]; network_access = true;
               exclude_tmpdir_env_var = true; exclude_slash_tmp = true }) );
    ( "sandbox_policy_rejects_legacy_read_only_restricted_access_field",
      match
        C.sandbox_policy_of_json
          (parse
             {|{"type":"readOnly","access":{"type":"restricted","includePlatformDefaults":false,"readableRoots":[]}}|})
      with
      | Error message ->
          let needle = "readOnly.access" in
          let rec contains i =
            i + String.length needle <= String.length message
            && (String.sub message i (String.length needle) = needle
               || contains (i + 1))
          in
          contains 0
      | Ok _ -> false );
    ( "sandbox_policy_rejects_legacy_workspace_write_restricted_read_access_field",
      match
        C.sandbox_policy_of_json
          (parse
             {|{"type":"workspaceWrite","writableRoots":[],"readOnlyAccess":{"type":"restricted","includePlatformDefaults":false,"readableRoots":[]},"networkAccess":false,"excludeTmpdirEnvVar":false,"excludeSlashTmp":false}|})
      with
      | Error message ->
          let needle = "workspaceWrite.readOnlyAccess" in
          let rec contains i =
            i + String.length needle <= String.length message
            && (String.sub message i (String.length needle) = needle
               || contains (i + 1))
          in
          contains 0
      | Ok _ -> false );
    ( "automatic_approval_review_deserializes_aborted_status",
      round_trip C.guardian_approval_review_of_json
        {|{"status":"aborted","riskLevel":null,"userAuthorization":null,"rationale":null}|}
    );
    ( "guardian_approval_review_action_round_trips_foreign_command_path",
      round_trip C.guardian_approval_review_action_of_json
        {|{"type":"command","source":"shell","command":"Remove-Item C:\\workspace\\example.sqlite","cwd":"C:\\workspace"}|}
    );
    ( "guardian_stdin_review_action_round_trips_native_and_foreign_paths",
      all
        (List.map
           (fun (cwd_uri, cwd_native) ->
             let action =
               ok_json
                 (C.guardian_write_stdin_action_of_core
                    ~approval_id:"stdin-approval" ~process_id:"42"
                    ~stdin:"yes\n" ~cwd_uri)
             in
             let expected =
               J.Object
                 [ ("type", J.String "writeStdin");
                   ("approvalId", J.String "stdin-approval");
                   ("processId", J.String "42");
                   ("stdin", J.String "yes\n");
                   ("cwd", J.String cwd_native) ]
             in
             all
               [ json_eq action expected;
                 json_eq
                   (ok_json
                      (C.guardian_approval_review_action_of_json expected))
                   action;
                 C.guardian_write_stdin_core_cwd_uri action = Ok cwd_uri ])
           [ ("file:///home/alice/repo", "/home/alice/repo");
             ( "file:///C:/Users/Alice%20Smith/repo",
               "C:\\Users\\Alice Smith\\repo" );
             ("file://server/share/repo", "\\\\server\\share\\repo") ]) );
    ( "network_requirements_deserializes_legacy_fields",
      json_eq
        (ok_json
           (C.network_requirements_of_json
              (parse
                 {|{"allowedDomains":["api.openai.com"],"deniedDomains":["blocked.example.com"],"allowUnixSockets":["/tmp/proxy.sock"]}|})))
        (parse
           {|{"enabled":null,"httpPort":null,"socksPort":null,"allowUpstreamProxy":null,"dangerouslyAllowNonLoopbackProxy":null,"dangerouslyAllowAllUnixSockets":null,"domains":null,"reviewDomains":null,"managedAllowedDomainsOnly":null,"allowedDomains":["api.openai.com"],"deniedDomains":["blocked.example.com"],"unixSockets":null,"allowUnixSockets":["/tmp/proxy.sock"],"allowLocalBinding":null}|})
    );
    ( "network_requirements_serializes_canonical_and_legacy_fields",
      round_trip C.network_requirements_of_json
        {|{"enabled":true,"httpPort":8080,"socksPort":1080,"allowUpstreamProxy":false,"dangerouslyAllowNonLoopbackProxy":false,"dangerouslyAllowAllUnixSockets":true,"domains":{"api.openai.com":"allow","blocked.example.com":"deny"},"reviewDomains":["api.openai.com"],"managedAllowedDomainsOnly":true,"allowedDomains":["api.openai.com"],"deniedDomains":["blocked.example.com"],"unixSockets":{"/tmp/ignored.sock":"deny","/tmp/proxy.sock":"allow"},"allowUnixSockets":["/tmp/proxy.sock"],"allowLocalBinding":true}|}
    );
    ( "audio_references_round_trip_through_core_and_json",
      all
        (List.map
           (fun wire ->
             let input = ok_json (C.user_input_audio_of_json (parse wire)) in
             json_eq
               (ok_json
                  (C.user_input_audio_of_core
                     (ok_json (C.user_input_audio_into_core input))))
               (parse wire))
           [ {|{"type":"audio","url":"data:audio/wav;base64,AAA"}|};
             {|{"type":"audio","fileId":"file_audio"}|} ])
      && json_eq
           (ok_json
              (C.user_input_audio_of_core
                 (ok_json
                    (C.user_input_audio_into_core
                       (ok_json
                          (C.user_input_audio_of_json
                             (parse
                                {|{"type":"audio","fileId":"file_audio","durationMs":1000}|})))))))
           (parse {|{"type":"audio","fileId":"file_audio"}|}) );
  ]

let check_count = List.length checks
