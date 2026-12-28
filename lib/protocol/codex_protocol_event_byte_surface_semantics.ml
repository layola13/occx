(* Shallow-pin deepening round 2 (2026-12-24), protocol line:
   executable semantic 1:1 pins for the protocol event byte
   surface -- every upstream unit test in
   protocol/src/protocol.rs (64) that the completeness round only
   registered as Registered_semantics. Each check is named by its
   upstream test fn and transcribes that test's assertion
   semantics against the production bodies (Codex_protocol_types,
   Codex_config_types, Codex_approvals, Codex_event_payloads,
   Codex_legacy_event_conversion,
   Codex_permissions_policy_queries, Codex_generated_schema).
   Byte-surface pins compare exact serialized text where upstream
   pins field order / skip_serializing_if / null-vs-absent; value
   pins compare canonical JSON (object keys sorted) where
   upstream compares serde_json::Value. Deviations found by these
   pins were fixed in the production bodies, not in the pins:
   legacy flat dynamic_tools grouping in SessionMeta decode
   (namespace grouping, defer_loading from exposeToContext,
   canonical/legacy mixing rejected), unknown history_mode
   rejected, TurnContextItem split file_system_sandbox_policy
   honoured under legacy enforcement/network with malformed-split
   fallback to restricted-empty, ItemStartedEvent started_at_ms
   required, typed SessionSource restriction product, typed
   InterAgentCommunication conversions, typed SandboxPolicy /
   GranularApprovalConfig accessors, SandboxPolicy writable
   roots, and legacy user-message local_images/local_audio/
   text_elements always emitted. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Cfg = Codex_config_types
module Models = Codex_models
module Approvals = Codex_approvals
module P = Codex_event_payloads
module Legacy = Codex_legacy_event_conversion
module Policy = Codex_permissions_policy_queries
module Enforcement = Codex_permissions_enforcement
module Schema = Codex_generated_schema

let parse s = J.of_string s

let rec canon = function
  | J.Object fields ->
      J.Object
        (List.sort (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, canon v)) fields))
  | J.Array xs -> J.Array (List.map canon xs)
  | v -> v

let eq_json a b = canon a = canon b
let eq_str a s = eq_json a (parse s)
let bytes j = J.to_string j
let field j k = J.find k j
let str_field j k = J.opt_string j k

let set_field j k v =
  match j with
  | J.Object fields -> J.Object ((k, v) :: List.remove_assoc k fields)
  | other -> other

let remove_field j k =
  match j with
  | J.Object fields -> J.Object (List.remove_assoc k fields)
  | other -> other

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    if i + ln > lh then false
    else if String.sub hay i ln = needle then true
    else go (i + 1)
  in
  ln = 0 || go 0

(* Unique scratch dir under /tmp for the filesystem-policy pins;
   upstream uses TempDir + canonicalize (identity on Linux /tmp). *)
let scratch name =
  let base =
    match Sys.getenv_opt "TMPDIR" with
    | Some dir when dir <> "" -> dir
    | _ -> "/tmp"
  in
  let dir =
    Printf.sprintf "%s/occx-protocol-byte-%d-%s" base (Unix.getpid ()) name
  in
  let rec mkdir_p path =
    if path <> "" && path <> "/" && not (Sys.file_exists path) then begin
      mkdir_p (Filename.dirname path);
      try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
    end
  in
  mkdir_p dir;
  dir

let mkdir path =
  if not (Sys.file_exists path) then Unix.mkdir path 0o755

let probe = Policy.host_metadata_probe

let fs_entry path access = Models.fs_entry path access
let special value = Models.Fs_special value

let restricted entries = Models.fs_policy_restricted entries

let sorted_writable roots =
  roots
  |> List.map (fun (r : Enforcement.writable_root) ->
         (r.wr_root, List.sort String.compare r.wr_read_only_subpaths))
  |> List.sort (fun (a, _) (b, _) -> String.compare a b)

let granular sandbox_approval rules skill_approval request_permissions
    mcp_elicitations : Cfg.granular_approval_config =
  { sandbox_approval; rules; skill_approval; request_permissions;
    mcp_elicitations }

let started item =
  parse
    (Printf.sprintf
       {|{"thread_id":"thread-1","turn_id":"turn-1","started_at_ms":10,"item":%s}|}
       item)

let completed item =
  parse
    (Printf.sprintf
       {|{"thread_id":"thread-1","turn_id":"turn-1","started_at_ms":10,"completed_at_ms":20,"item":%s}|}
       item)

let mcp_item status extra =
  Printf.sprintf
    {|{"type":"McpToolCall","id":"mcp-1","server":"server","tool":"tool","arguments":{"arg":"value"},"connector_id":"connector","mcp_app_resource_uri":"app://connector","link_id":"link_123","app_name":"Calendar","action_name":"create_event","plugin_id":"sample@test","status":"%s"%s}|}
    status extra

let mcp_fields_ok ev =
  str_field ev "turn_id" = Some "turn-1"
  && str_field ev "call_id" = Some "mcp-1"
  && (match field ev "invocation" with
      | Some inv ->
          str_field inv "server" = Some "server"
          && str_field inv "tool" = Some "tool"
      | None -> false)
  && str_field ev "connector_id" = Some "connector"
  && str_field ev "mcp_app_resource_uri" = Some "app://connector"
  && str_field ev "link_id" = Some "link_123"
  && str_field ev "app_name" = Some "Calendar"
  && str_field ev "action_name" = Some "create_event"
  && str_field ev "plugin_id" = Some "sample@test"

let error_event message info : Proto.error_event =
  { message; codex_error_info = info; misalignment = None }

let checks_1 =
  [
    ( "old_turn_started_records_have_no_root_attribution",
      match
        Proto.event_msg_of_json
          (parse
             {|{"type":"task_started","turn_id":"old-turn","model_context_window":null}|})
      with
      | Ok (Proto.Turn_started_event e) -> e.root_turn_id = None
      | _ -> false );
    ( "review_decision_denied_round_trip",
      let decision = Approvals.Denied { rejection = "denied reason" } in
      eq_str (Approvals.review_decision_to_json decision)
        {|{"denied":{"rejection":"denied reason"}}|}
      && Approvals.review_decision_of_json
           (parse {|{"denied":{"rejection":"denied reason"}}|})
         = Ok decision );
    ( "hook_builtin_classification_stays_internal",
      let wire =
        parse
          {|{"id":"cleanup-hook","event_name":"stop","handler_type":"mcp_tool","execution_mode":"sync","scope":"turn","source_path":"/tmp/hooks.json","source":"plugin","display_order":0,"status":"completed","status_message":null,"started_at":10,"completed_at":11,"duration_ms":1000,"entries":[]}|}
      in
      match P.hook_run_summary_of_json wire with
      | Error _ -> false
      | Ok run ->
          (not run.hrs_builtin)
          && eq_json
               (P.hook_run_summary_to_json { run with hrs_builtin = true })
               wire
          && (match
                P.hook_run_summary_of_json
                  (set_field wire "builtin" (J.Bool true))
              with
              | Ok untrusted -> not untrusted.hrs_builtin
              | Error _ -> false)
          (* schemars properties + ts-rs decl carry no builtin *)
          && not
               (List.exists
                  (fun (f : Schema.field_mapping) ->
                    f.owner = "HookRunSummary" && f.ts_field = "builtin")
                  Schema.field_mappings)
          && List.exists
               (fun (f : Schema.field_mapping) -> f.owner = "HookRunSummary")
               Schema.field_mappings );
    ( "feature_thread_source_serializes_as_its_app_owned_label",
      Proto.thread_source_to_string (Proto.Thread_feature "automation")
      = "automation"
      && Proto.thread_source_of_string "automation"
         = Proto.Thread_feature "automation" );
    ( "session_meta_normalizes_legacy_dynamic_tools",
      let value =
        set_field
          (Proto.session_meta_to_json (Proto.session_meta_default ()))
          "dynamic_tools"
          (parse
             {|[{"namespace":"legacy_app","name":"lookup_ticket","description":"Look up a ticket","inputSchema":{"type":"object","properties":{}},"exposeToContext":false},{"namespace":"legacy_app","name":"update_ticket","description":"Update a ticket","inputSchema":{"type":"object","properties":{}},"deferLoading":false,"exposeToContext":false}]|})
      in
      match Proto.session_meta_of_json value with
      | Ok meta ->
          meta.dynamic_tools
          = Some
              [ Proto.Dynamic_namespace
                  { name = "legacy_app";
                    description = "";
                    tools =
                      [ { Proto.name = "lookup_ticket";
                          description = "Look up a ticket";
                          input_schema =
                            parse {|{"type":"object","properties":{}}|};
                          output_schema = None;
                          defer_loading = true };
                        { Proto.name = "update_ticket";
                          description = "Update a ticket";
                          input_schema =
                            parse {|{"type":"object","properties":{}}|};
                          output_schema = None;
                          defer_loading = false } ] } ]
      | Error _ -> false );
    ( "session_source_from_startup_arg_maps_known_values",
      Proto.session_source_from_startup_arg "vscode" = Ok Proto.Source_vscode
      && Proto.session_source_from_startup_arg "app-server"
         = Ok Proto.Source_mcp );
    ( "inter_agent_communication_response_input_item_preserves_commentary_phase",
      let communication =
        Proto.inter_agent_communication_set_turn_id_if_missing
          { Proto.id = Some "amsg_1";
            author = "/root";
            recipient = "/root/reviewer";
            other_recipients = [ "/root/worker" ];
            content = "review the diff";
            encrypted_content = None;
            passthrough = None;
            trigger_turn = true }
          "turn-1"
      in
      let role, content, phase =
        Proto.inter_agent_communication_to_response_input_item communication
      in
      let serialized =
        { communication with id = None; passthrough = None }
      in
      role = "assistant" && phase = Some Models.Phase_commentary
      && content
         = [ Models.Output_text
               { text =
                   bytes
                     (Proto.inter_agent_communication_to_json serialized);
                 annotations = None;
                 logprobs = None } ] );
    ( "queued_encrypted_inter_agent_communication_renders_message_envelope",
      let communication =
        Proto.inter_agent_communication_new_encrypted ~author:"/root/worker"
          ~recipient:"/root" ~other_recipients:[]
          ~encrypted_content:"encrypted payload" ~trigger_turn:false
      in
      Proto.inter_agent_communication_to_model_input_item communication
      = Models.Agent_message
          { id = None;
            author = "/root/worker";
            recipient = "/root";
            content =
              [ Models.Agent_input_text
                  { text =
                      "Message Type: MESSAGE\nTask name: /root\nSender: \
                       /root/worker\nPayload:\n" };
                Models.Agent_encrypted_content
                  { encrypted_content = "encrypted payload" } ];
            passthrough = None } );
    ( "session_source_from_startup_arg_normalizes_custom_values",
      Proto.session_source_from_startup_arg "atlas"
      = Ok (Proto.Source_custom "atlas")
      && Proto.session_source_from_startup_arg " Atlas "
         = Ok (Proto.Source_custom "atlas") );
    ( "session_source_restriction_product_defaults_non_subagent_sources_to_codex",
      List.for_all
        (fun source ->
          Proto.session_source_restriction_product source
          = Some Proto.Product_codex)
        [ Proto.Source_cli; Proto.Source_vscode; Proto.Source_exec;
          Proto.Source_mcp; Proto.Source_unknown ] );
    ( "session_source_restriction_product_does_not_guess_subagent_products",
      Proto.session_source_restriction_product
        (Proto.Source_sub_agent Proto.Sub_review)
      = None
      && Proto.session_source_restriction_product
           (Proto.Source_internal Proto.Internal_memory_consolidation)
         = None );
    ( "session_source_restriction_product_maps_custom_sources_to_products",
      Proto.session_source_restriction_product (Proto.Source_custom "chatgpt")
      = Some Proto.Product_chatgpt
      && Proto.session_source_restriction_product
           (Proto.Source_custom "ATLAS")
         = Some Proto.Product_atlas
      && Proto.session_source_restriction_product (Proto.Source_custom "codex")
         = Some Proto.Product_codex
      && Proto.session_source_restriction_product
           (Proto.Source_custom "atlas-dev")
         = None );
    ( "session_source_matches_product_restriction",
      Proto.session_source_matches_product_restriction
        (Proto.Source_custom "chatgpt") [ Proto.Product_chatgpt ]
      && not
           (Proto.session_source_matches_product_restriction
              (Proto.Source_custom "chatgpt") [ Proto.Product_codex ])
      && Proto.session_source_matches_product_restriction Proto.Source_vscode
           [ Proto.Product_codex ]
      && not
           (Proto.session_source_matches_product_restriction
              (Proto.Source_custom "atlas-dev") [ Proto.Product_atlas ])
      && Proto.session_source_matches_product_restriction
           (Proto.Source_custom "atlas-dev") [] );
    ( "external_sandbox_reports_full_access_flags",
      let restricted =
        Cfg.External_sandbox { network_access = Cfg.Network_restricted }
      in
      let enabled =
        Cfg.External_sandbox { network_access = Cfg.Network_enabled }
      in
      Cfg.sandbox_policy_has_full_disk_write_access restricted
      && not (Cfg.sandbox_policy_has_full_network_access restricted)
      && Cfg.sandbox_policy_has_full_disk_write_access enabled
      && Cfg.sandbox_policy_has_full_network_access enabled );
    ( "read_only_reports_network_access_flags",
      not
        (Cfg.sandbox_policy_has_full_network_access
           (Cfg.sandbox_policy_new_read_only_policy ()))
      && Cfg.sandbox_policy_has_full_network_access
           (Cfg.Read_only { network_access = true }) );
    ( "granular_approval_config_mcp_elicitation_flag_is_field_driven",
      Cfg.granular_allows_mcp_elicitations
        (granular false false false false true)
      && not
           (Cfg.granular_allows_mcp_elicitations
              (granular false false false false false)) );
    ( "granular_approval_config_skill_approval_flag_is_field_driven",
      Cfg.granular_allows_skill_approval
        (granular false false true false false)
      && not
           (Cfg.granular_allows_skill_approval
              (granular false false false false false)) );
    ( "granular_approval_config_request_permissions_flag_is_field_driven",
      Cfg.granular_allows_request_permissions
        (granular false false false true false)
      && not
           (Cfg.granular_allows_request_permissions
              (granular false false false false false)) );
    ( "granular_approval_config_defaults_missing_optional_flags_to_false",
      Cfg.granular_of_json
        (parse
           {|{"sandbox_approval":true,"rules":false,"mcp_elicitations":true}|})
      = granular true false false false true );
  ]

let checks_2 =
  [
    ( "restricted_file_system_policy_reports_full_access_from_root_entries",
      let read_only =
        restricted [ fs_entry (special Models.Special_root) Models.Access_read ]
      in
      let writable =
        restricted
          [ fs_entry (special Models.Special_root) Models.Access_write ]
      in
      Policy.has_full_disk_read_access read_only
      && not (Policy.has_full_disk_write_access read_only)
      && not (Policy.include_platform_defaults read_only)
      && Policy.has_full_disk_read_access writable
      && Policy.has_full_disk_write_access writable );
    ( "restricted_file_system_policy_treats_root_with_carveouts_as_scoped_access",
      let cwd = scratch "root-carveout" in
      let blocked = cwd ^ "/blocked" in
      let policy =
        restricted
          [ fs_entry (special Models.Special_root) Models.Access_write;
            fs_entry (Models.Fs_path blocked) Models.Access_deny ]
      in
      let writable = Policy.get_writable_roots_with_cwd policy cwd in
      (not (Policy.has_full_disk_read_access policy))
      && not (Policy.has_full_disk_write_access policy)
      && Policy.get_readable_roots_with_cwd policy cwd = [ "/" ]
      && Policy.get_unreadable_roots_with_cwd policy cwd = [ blocked ]
      && List.length writable = 1
      && (List.hd writable).wr_root = "/"
      && List.mem blocked (List.hd writable).wr_read_only_subpaths );
    ( "restricted_file_system_policy_derives_effective_paths",
      let cwd = scratch "effective-paths" in
      mkdir (cwd ^ "/.agents");
      mkdir (cwd ^ "/.codex");
      let secret = cwd ^ "/secret" in
      let policy =
        restricted
          [ fs_entry (special Models.Special_minimal) Models.Access_read;
            fs_entry
              (special (Models.Special_project_roots { subpath = None }))
              Models.Access_write;
            fs_entry (Models.Fs_path secret) Models.Access_deny ]
      in
      let writable = Policy.get_writable_roots_with_cwd policy cwd in
      (not (Policy.has_full_disk_read_access policy))
      && not (Policy.has_full_disk_write_access policy)
      && Policy.include_platform_defaults policy
      && Policy.get_readable_roots_with_cwd policy cwd = [ cwd ]
      && Policy.get_unreadable_roots_with_cwd policy cwd = [ secret ]
      && List.length writable = 1
      && (List.hd writable).wr_root = cwd
      && List.mem secret (List.hd writable).wr_read_only_subpaths
      && List.mem (cwd ^ "/.agents") (List.hd writable).wr_read_only_subpaths
      && List.mem (cwd ^ "/.codex") (List.hd writable).wr_read_only_subpaths );
    ( "restricted_file_system_policy_treats_read_entries_as_read_only_subpaths",
      let cwd = scratch "read-subpaths" in
      let docs = cwd ^ "/docs" in
      let docs_public = cwd ^ "/docs/public" in
      let policy =
        restricted
          [ fs_entry
              (special (Models.Special_project_roots { subpath = None }))
              Models.Access_write;
            fs_entry (Models.Fs_path docs) Models.Access_read;
            fs_entry (Models.Fs_path docs_public) Models.Access_write ]
      in
      (not (Policy.has_full_disk_write_access policy))
      && sorted_writable (Policy.get_writable_roots_with_cwd policy cwd)
         = [ (cwd, [ cwd ^ "/.codex"; docs ]); (docs_public, []) ] );
    ( "file_system_policy_rejects_legacy_bridge_for_non_workspace_writes",
      let policy =
        restricted [ fs_entry (Models.Fs_path "/tmp") Models.Access_write ]
      in
      match
        Policy.to_legacy_sandbox_policy policy Models.Network_restricted
          "/tmp/workspace"
      with
      | Error msg ->
          contains msg "filesystem writes outside the workspace root"
      | Ok _ -> false );
    ( "legacy_sandbox_policy_semantics_survive_split_bridge",
      let cwd = scratch "legacy-bridge" in
      let writable_root = cwd ^ "/writable" in
      let policies =
        [ Cfg.Danger_full_access;
          Cfg.External_sandbox { network_access = Cfg.Network_restricted };
          Cfg.External_sandbox { network_access = Cfg.Network_enabled };
          Cfg.Read_only { network_access = false };
          Cfg.Workspace_write
            { writable_roots = [];
              network_access = false;
              exclude_tmpdir_env_var = true;
              exclude_slash_tmp = true };
          Cfg.Workspace_write
            { writable_roots = [ writable_root ];
              network_access = true;
              exclude_tmpdir_env_var = false;
              exclude_slash_tmp = true } ]
      in
      let allows_read policy _path =
        Cfg.sandbox_policy_has_full_disk_read_access policy
      in
      let allows_write policy path =
        Cfg.sandbox_policy_has_full_disk_write_access policy
        || List.exists
             (fun root -> Policy.writable_root_is_path_writable root path)
             (Policy.sandbox_policy_get_writable_roots_with_cwd probe policy
                cwd)
      in
      let probe_paths policy =
        cwd
        :: List.concat_map
             (fun (r : Enforcement.writable_root) ->
               r.wr_root :: r.wr_read_only_subpaths)
             (Policy.sandbox_policy_get_writable_roots_with_cwd probe policy
                cwd)
      in
      List.for_all
        (fun expected ->
          let network =
            if Cfg.sandbox_policy_has_full_network_access expected then
              Models.Network_enabled
            else Models.Network_restricted
          in
          match
            Policy.to_legacy_sandbox_policy
              (Policy.from_legacy_sandbox_policy_for_cwd probe expected cwd)
              network cwd
          with
          | Error _ -> false
          | Ok actual ->
              Cfg.sandbox_policy_has_full_disk_read_access actual
              = Cfg.sandbox_policy_has_full_disk_read_access expected
              && Cfg.sandbox_policy_has_full_disk_write_access actual
                 = Cfg.sandbox_policy_has_full_disk_write_access expected
              && Cfg.sandbox_policy_has_full_network_access actual
                 = Cfg.sandbox_policy_has_full_network_access expected
              && List.for_all
                   (fun path ->
                     allows_read actual path = allows_read expected path
                     && allows_write actual path = allows_write expected path)
                   (probe_paths expected @ probe_paths actual))
        policies );
    ( "item_started_event_from_web_search_emits_begin_event",
      match
        Legacy.item_started_as_legacy_events
          (started
             {|{"type":"WebSearch","id":"search-1","query":"find docs","action":{"type":"search","query":"find docs"}}|})
      with
      | [ ev ] ->
          str_field ev "type" = Some "web_search_begin"
          && str_field ev "call_id" = Some "search-1"
      | _ -> false );
    ( "item_started_event_from_non_web_search_emits_no_legacy_events",
      Legacy.item_started_as_legacy_events
        (started {|{"type":"UserMessage","id":"u1","content":[]}|})
      = [] );
    ( "item_started_event_from_image_generation_emits_begin_event",
      match
        Legacy.item_started_as_legacy_events
          (started
             {|{"type":"ImageGeneration","id":"ig-1","status":"in_progress","result":""}|})
      with
      | [ ev ] ->
          str_field ev "type" = Some "image_generation_begin"
          && str_field ev "call_id" = Some "ig-1"
      | _ -> false );
    ( "item_started_event_from_file_change_emits_patch_begin_event",
      match
        Legacy.item_started_as_legacy_events
          (started
             {|{"type":"FileChange","id":"patch-1","changes":{"new.txt":{"type":"add","content":"hello"}},"auto_approved":true}|})
      with
      | [ ev ] ->
          str_field ev "type" = Some "patch_apply_begin"
          && str_field ev "call_id" = Some "patch-1"
          && str_field ev "turn_id" = Some "turn-1"
          && field ev "auto_approved" = Some (J.Bool true)
          && (match field ev "changes" with
              | Some changes -> field changes "new.txt" <> None
              | None -> false)
      | _ -> false );
    ( "item_started_event_from_mcp_tool_call_emits_begin_event",
      match
        Legacy.item_started_as_legacy_events
          (started (mcp_item "in_progress" {|,"read_only_hint":false|}))
      with
      | [ ev ] ->
          str_field ev "type" = Some "mcp_tool_call_begin"
          && mcp_fields_ok ev
          && field ev "read_only_hint" = Some (J.Bool false)
      | _ -> false );
    ( "item_completed_event_from_image_generation_emits_end_event",
      match
        Legacy.item_completed_as_legacy_events
          (completed
             {|{"type":"ImageGeneration","id":"ig-1","status":"completed","revised_prompt":"A tiny blue square","result":"Zm9v","saved_path":"/tmp/ig-1.png"}|})
          false
      with
      | [ ev ] ->
          str_field ev "type" = Some "image_generation_end"
          && str_field ev "call_id" = Some "ig-1"
          && str_field ev "status" = Some "completed"
          && str_field ev "revised_prompt" = Some "A tiny blue square"
          && str_field ev "result" = Some "Zm9v"
          && str_field ev "saved_path" = Some "/tmp/ig-1.png"
      | _ -> false );
    ( "item_completed_event_from_file_change_emits_patch_end_event",
      match
        Legacy.item_completed_as_legacy_events
          (completed
             {|{"type":"FileChange","id":"patch-1","changes":{"new.txt":{"type":"add","content":"hello"}},"status":"completed","stdout":"Done!","stderr":""}|})
          false
      with
      | [ ev ] ->
          str_field ev "type" = Some "patch_apply_end"
          && str_field ev "call_id" = Some "patch-1"
          && str_field ev "turn_id" = Some "turn-1"
          && str_field ev "stdout" = Some "Done!"
          && field ev "success" = Some (J.Bool true)
          && str_field ev "status" = Some "completed"
          && (match field ev "changes" with
              | Some changes -> field changes "new.txt" <> None
              | None -> false)
      | _ -> false );
    ( "item_completed_event_from_mcp_tool_call_emits_end_event",
      match
        Legacy.item_completed_as_legacy_events
          (completed
             (mcp_item "completed"
                {|,"result":{"content":[{"type":"text","text":"ok"}],"isError":false},"duration":{"secs":0,"nanos":42000000}|}))
          false
      with
      | [ ev ] ->
          str_field ev "type" = Some "mcp_tool_call_end"
          && mcp_fields_ok ev
          && eq_str (Option.value (field ev "duration") ~default:J.Null)
               {|{"secs":0,"nanos":42000000}|}
          && (match field ev "result" with
              | Some result -> (
                  match field result "Ok" with
                  | Some ok -> field ok "isError" = Some (J.Bool false)
                  | None -> false)
              | None -> false)
      | _ -> false );
    ( "command_execution_item_lifecycle_emits_legacy_exec_events",
      let item status extra =
        Printf.sprintf
          {|{"type":"CommandExecution","id":"exec-1","plugin_id":"sample@openai-curated","script_path":"scripts/run.py","process_id":"pid-1","command":["echo","done"],"cwd":"/tmp","parsed_cmd":[{"type":"unknown","cmd":"echo done"}],"source":"agent","status":"%s"%s}|}
          status extra
      in
      (match
         Legacy.item_started_as_legacy_events
           (started (item "in_progress" ""))
       with
       | [ ev ] ->
           str_field ev "type" = Some "exec_command_begin"
           && str_field ev "call_id" = Some "exec-1"
           && str_field ev "plugin_id" = Some "sample@openai-curated"
           && str_field ev "script_path" = Some "scripts/run.py"
           && str_field ev "turn_id" = Some "turn-1"
           && field ev "started_at_ms" = Some (J.int64 10L)
       | _ -> false)
      &&
      match
        Legacy.item_completed_as_legacy_events
          (completed
             (item "completed"
                {|,"aggregated_output":"done\n","exit_code":0,"duration":{"secs":0,"nanos":5000000}|}))
          false
      with
      | [ ev ] ->
          str_field ev "type" = Some "exec_command_end"
          && str_field ev "call_id" = Some "exec-1"
          && str_field ev "plugin_id" = Some "sample@openai-curated"
          && str_field ev "script_path" = Some "scripts/run.py"
          && str_field ev "turn_id" = Some "turn-1"
          && field ev "completed_at_ms" = Some (J.int64 20L)
          && str_field ev "aggregated_output" = Some "done\n"
      | _ -> false );
    ( "dynamic_tool_call_item_lifecycle_emits_legacy_dynamic_tool_events",
      let item status extra =
        Printf.sprintf
          {|{"type":"DynamicToolCall","id":"dynamic-1","namespace":"apps","tool":"lookup","arguments":{"id":"123"},"status":"%s"%s}|}
          status extra
      in
      (match
         Legacy.item_started_as_legacy_events
           (started (item "in_progress" ""))
       with
       | [ ev ] ->
           str_field ev "type" = Some "dynamic_tool_call_request"
           && str_field ev "call_id" = Some "dynamic-1"
           && str_field ev "turn_id" = Some "turn-1"
           && field ev "started_at_ms" = Some (J.int64 10L)
       | _ -> false)
      &&
      match
        Legacy.item_completed_as_legacy_events
          (completed
             (item "completed"
                {|,"content_items":[{"type":"input_text","text":"ok"}],"success":true,"duration":{"secs":0,"nanos":5000000}|}))
          false
      with
      | [ ev ] ->
          str_field ev "type" = Some "dynamic_tool_call_response"
          && str_field ev "call_id" = Some "dynamic-1"
          && str_field ev "turn_id" = Some "turn-1"
          && field ev "completed_at_ms" = Some (J.int64 20L)
          && field ev "success" = Some (J.Bool true)
      | _ -> false );
    ( "review_mode_item_completion_emits_legacy_events_with_ids",
      (match
         Legacy.item_completed_as_legacy_events
           (completed
              {|{"type":"EnteredReviewMode","id":"entered-review","target":{"type":"custom","instructions":"review this"},"user_facing_hint":"Review requested."}|})
           false
       with
       | [ ev ] ->
           str_field ev "type" = Some "entered_review_mode"
           && (match field ev "target" with
               | Some target ->
                   str_field target "instructions" = Some "review this"
               | None -> false)
           && str_field ev "user_facing_hint" = Some "Review requested."
           && str_field ev "turn_id" = Some "turn-1"
           && str_field ev "item_id" = Some "entered-review"
       | _ -> false)
      &&
      match
        Legacy.item_completed_as_legacy_events
          (completed
             {|{"type":"ExitedReviewMode","id":"exited-review","review_output":{"findings":[],"overall_correctness":"","overall_explanation":"Looks good.","overall_confidence_score":0.0}}|})
          false
      with
      | [ ev ] ->
          str_field ev "type" = Some "exited_review_mode"
          && str_field ev "turn_id" = Some "turn-1"
          && str_field ev "item_id" = Some "exited-review"
          && (match field ev "review_output" with
              | Some output ->
                  str_field output "overall_explanation" = Some "Looks good."
              | None -> false)
      | _ -> false );
    ( "item_started_event_requires_started_at_ms",
      let value =
        Proto.event_msg_to_json
          (Proto.ItemStarted_event
             { thread_id = "thread-1";
               turn_id = "turn-1";
               item =
                 Codex_items.Item_user_message
                   { umi_id = "u1"; umi_client_id = None; umi_content = [] };
               started_at_ms = 123L;
               extra = [] })
      in
      match Proto.event_msg_of_json (remove_field value "started_at_ms") with
      | Error _ -> true
      | Ok _ -> false );
    ( "item_completed_event_defaults_missing_completed_at_ms",
      let value =
        Proto.event_msg_to_json
          (Proto.ItemCompleted_event
             { thread_id = "thread-1";
               turn_id = "turn-1";
               item =
                 Codex_items.Item_user_message
                   { umi_id = "u1"; umi_client_id = None; umi_content = [] };
               content_token_count = None;
               started_at_ms = None;
               completed_at_ms = 123L;
               extra = [] })
      in
      match Proto.event_msg_of_json (remove_field value "completed_at_ms") with
      | Ok (Proto.ItemCompleted_event e) ->
          e.started_at_ms = None && e.completed_at_ms = 0L
      | _ -> false );
    ( "review_mode_events_deserialize_legacy_payloads",
      (match
         Proto.event_msg_of_json
           (parse
              {|{"type":"entered_review_mode","target":{"type":"custom","instructions":"review this"},"user_facing_hint":"hint"}|})
       with
       | Ok (Proto.EnteredReviewMode_event e) ->
           e.turn_id = None && e.item_id = None
       | _ -> false)
      &&
      match
        Proto.event_msg_of_json
          (parse {|{"type":"exited_review_mode","review_output":null}|})
      with
      | Ok (Proto.ExitedReviewMode_event e) ->
          e.turn_id = None && e.item_id = None
      | _ -> false );
  ]

let checks_3 =
  [
    ( "rollback_failed_error_does_not_affect_turn_status",
      not
        (Proto.error_event_affects_turn_status
           (error_event "rollback failed"
              (Some P.Err_thread_rollback_failed))) );
    ( "active_turn_not_steerable_error_does_not_affect_turn_status",
      not
        (Proto.error_event_affects_turn_status
           (error_event "cannot steer a review turn"
              (Some
                 (P.Err_active_turn_not_steerable
                    { turn_kind = P.Non_steerable_review })))) );
    ( "generic_error_affects_turn_status",
      Proto.error_event_affects_turn_status
        (error_event "generic" (Some P.Err_other)) );
    ( "misalignment_explanation_and_steer_are_never_serialized_into_error_events",
      let event : Proto.error_event =
        { message = "This request violated the misalignment policy.";
          codex_error_info = Some P.Err_misalignment_policy_violation;
          misalignment =
            Some
              { P.med_error_type = Some "unauthorized_data_transfer";
                med_detailed_explanation =
                  Some "Sensitive customer explanation";
                med_review_target = Some "sensitive-review-target";
                med_steer =
                  Some { P.steer_message = "Sensitive customer steering" } } }
      in
      let serialized =
        Proto.event_msg_to_json (Proto.Error_event event)
      in
      eq_str serialized
        {|{"type":"error","message":"This request violated the misalignment policy.","codex_error_info":"misalignment_policy_violation"}|}
      && (match Proto.event_msg_of_json serialized with
          | Ok (Proto.Error_event restored) -> restored.misalignment = None
          | _ -> false)
      && not (contains (bytes serialized) "Sensitive customer explanation")
      && not (contains (bytes serialized) "Sensitive customer steering")
      && not (contains (bytes serialized) "sensitive-review-target") );
    ( "realtime_conversation_started_event_uses_realtime_session_id",
      eq_str
        (J.obj
           (Proto.realtime_conversation_started_event_fields
              { realtime_session_id = Some "conv_1";
                version = P.Realtime_v2;
                extra = [] }))
        {|{"realtime_session_id":"conv_1","version":"v2"}|} );
    ( "realtime_voice_list_is_stable",
      let builtin = P.realtime_voices_list_builtin in
      builtin
      = { builtin with
          P.voices_v1 =
            [ P.Voice_juniper; P.Voice_maple; P.Voice_spruce; P.Voice_ember;
              P.Voice_vale; P.Voice_breeze; P.Voice_arbor; P.Voice_sol;
              P.Voice_cove ];
          voices_v2 =
            [ P.Voice_alloy; P.Voice_ash; P.Voice_ballad; P.Voice_coral;
              P.Voice_echo; P.Voice_sage; P.Voice_shimmer; P.Voice_verse;
              P.Voice_marin; P.Voice_cedar ];
          voices_default_v1 = P.Voice_cove;
          voices_default_v2 = P.Voice_marin } );
    ( "user_input_text_serializes_empty_text_elements",
      eq_str
        (Models.user_input_to_json
           (Models.User_text { text = "hello"; text_elements = [] }))
        {|{"type":"text","text":"hello","text_elements":[]}|} );
    ( "user_message_event_serializes_empty_metadata_vectors",
      eq_str
        (remove_field
           (Proto.event_msg_to_json
              (Proto.User_message_event
                 { Proto.user_message_event_default with message = "hello" }))
           "type")
        {|{"message":"hello","local_images":[],"local_audio":[],"text_elements":[]}|} );
    ( "user_message_event_deserializes_without_image_detail_fields",
      match
        Proto.event_msg_of_json
          (parse
             {|{"type":"user_message","message":"hello","images":["https://example.com/image.png"],"local_images":["/tmp/local.png"],"text_elements":[]}|})
      with
      | Ok (Proto.User_message_event e) ->
          e.message = "hello"
          && e.images = Some [ "https://example.com/image.png" ]
          && e.image_details = []
          && e.file_ids = None
          && e.file_id_details = []
          && e.image_order = []
          && e.local_images = [ "/tmp/local.png" ]
          && e.local_image_details = []
          && e.audio = None
          && e.local_audio = []
          && e.text_elements = []
      | _ -> false );
    ( "user_message_item_legacy_event_preserves_attachments",
      let item =
        parse
          {|{"type":"UserMessage","id":"u1","client_id":"client-message-1","content":[{"type":"image","image_url":"https://example.com/first.png","detail":"original"},{"type":"image","file_id":"file_123","detail":"low"},{"type":"image","image_url":"https://example.com/second.png"},{"type":"local_image","path":"/tmp/local.png","detail":"original"},{"type":"audio","audio_url":"https://example.com/remote.mp3"},{"type":"audio","file_id":"file_audio"},{"type":"local_audio","path":"/tmp/local.wav"}]}|}
      in
      let ev = Legacy.user_message_as_legacy_event item in
      eq_str (Option.value (field ev "images") ~default:J.Null)
        {|["https://example.com/first.png","https://example.com/second.png"]|}
      && str_field ev "client_id" = Some "client-message-1"
      && eq_str (Option.value (field ev "image_details") ~default:J.Null)
           {|["original"]|}
      && eq_str (Option.value (field ev "file_ids") ~default:J.Null)
           {|["file_123"]|}
      && eq_str (Option.value (field ev "file_id_details") ~default:J.Null)
           {|["low"]|}
      && eq_str (Option.value (field ev "image_order") ~default:J.Null)
           {|["inline","file","inline"]|}
      && eq_str (Option.value (field ev "local_images") ~default:J.Null)
           {|["/tmp/local.png"]|}
      && eq_str
           (Option.value (field ev "local_image_details") ~default:J.Null)
           {|["original"]|}
      && eq_str (Option.value (field ev "audio") ~default:J.Null)
           {|["https://example.com/remote.mp3"]|}
      && eq_str (Option.value (field ev "local_audio") ~default:J.Null)
           {|["/tmp/local.wav"]|}
      && eq_str (Option.value (field ev "audio_references") ~default:J.Null)
           {|[{"file_id":"file_audio"}]|}
      && eq_str (Option.value (field ev "audio_order") ~default:J.Null)
           {|["inline","file"]|}
      (* earlier readers ignore audio_order, retain inline audio *)
      && eq_str (Option.value (field ev "audio") ~default:J.Null)
           {|["https://example.com/remote.mp3"]|} );
    ( "audio_only_user_message_has_placeholder_preview",
      List.for_all
        (fun e -> Proto.user_message_preview e = Some "[Audio]")
        [ { Proto.user_message_event_default with
            audio = Some [ "https://example.com/remote.mp3" ] };
          { Proto.user_message_event_default with
            audio_references = Some [ Models.Audio_file "file_audio" ] } ] );
    ( "file_only_user_message_has_placeholder_preview",
      Proto.user_message_preview
        { Proto.user_message_event_default with
          file_ids = Some [ "file_123" ] }
      = Some "[Image]" );
    ( "turn_complete_event_deserializes_without_client_turn_id",
      match
        Proto.event_msg_of_json
          (parse {|{"type":"task_complete","turn_id":"turn-1"}|})
      with
      | Ok (Proto.Turn_complete_event e) ->
          e.turn_id = "turn-1" && e.client_turn_id = None
      | _ -> false );
    ( "turn_aborted_event_deserializes_without_turn_id",
      match
        Proto.event_msg_of_json
          (parse {|{"type":"turn_aborted","reason":"interrupted"}|})
      with
      | Ok (Proto.Turn_aborted_event e) ->
          e.turn_id = None && e.root_turn_id = None
          && e.client_turn_id = None && e.reason = Proto.Abort_interrupted
      | _ -> false );
    ( "session_meta_defaults_legacy_history_mode",
      match
        Proto.session_meta_of_json
          (parse
             {|{"session_id":"00000000-0000-0000-0000-000000000001","id":"00000000-0000-0000-0000-000000000001","timestamp":"2026-01-01T00:00:00Z","cwd":"/tmp","originator":"codex","cli_version":"0.0.0","model_provider":null,"base_instructions":null}|})
      with
      | Error _ -> false
      | Ok meta ->
          meta.history_mode = Proto.History_legacy
          && meta.history_base = None
          && meta.forked_from_ordinal_exclusive = None
          && (let serialized = Proto.session_meta_to_json meta in
              field serialized "forked_from_ordinal_exclusive" = None
              && str_field serialized "history_mode" = Some "legacy"
              &&
              match
                Proto.session_meta_of_json
                  (set_field serialized "history_mode" (J.String "future"))
              with
              | Error _ -> true
              | Ok _ -> false) );
    ( "turn_context_item_deserializes_without_summary",
      match
        Proto.turn_context_item_of_json
          (parse
             {|{"cwd":"/tmp","approval_policy":"never","sandbox_policy":{"type":"danger-full-access"},"model":"gpt-5"}|})
      with
      | Ok item ->
          item.summary = None
          && item.permission_profile = Some Models.Permission_disabled
          && item.comp_hash = None
          && field (Proto.turn_context_item_to_json item) "summary" = None
      | Error _ -> false );
    ( "turn_context_item_deserializes_legacy_on_failure_as_on_request",
      match
        Proto.turn_context_item_of_json
          (parse
             {|{"cwd":"/tmp","approval_policy":"on-failure","sandbox_policy":{"type":"danger-full-access"},"model":"gpt-5","summary":"auto"}|})
      with
      | Ok item -> item.approval_policy = Cfg.On_request
      | Error _ -> false );
    ( "turn_context_item_normalizes_legacy_permissions_and_writes_profile_only",
      let file_system =
        restricted
          [ fs_entry
              (Models.Fs_glob_pattern "/tmp/private/**/*.txt")
              Models.Access_deny ]
      in
      let profile =
        Models.permission_profile_from_runtime_permissions file_system
          Models.Network_enabled
      in
      let legacy =
        parse
          (Printf.sprintf
             {|{"cwd":"/tmp","approval_policy":"never","sandbox_policy":{"type":"danger-full-access"},"file_system_sandbox_policy":%s,"model":"gpt-5","summary":"none"}|}
             (bytes (Models.fs_policy_to_json file_system)))
      in
      match Proto.turn_context_item_of_json legacy with
      | Error _ -> false
      | Ok item ->
          item.permission_profile = Some profile
          && eq_json (Proto.turn_context_item_to_json item)
               (parse
                  (Printf.sprintf
                     {|{"cwd":"/tmp","approval_policy":"never","permission_profile":%s,"model":"gpt-5","summary":"none"}|}
                     (bytes (Models.permission_profile_to_json profile))))
          && (match
                Proto.turn_context_item_of_json
                  (Proto.turn_context_item_to_json item)
              with
              | Ok again -> again = item
              | Error _ -> false)
          && (let malformed =
                set_field legacy "file_system_sandbox_policy"
                  (parse
                     {|{"kind":"restricted","entries":[{"path":{"type":"path","path":"://"},"access":"deny"}]}|})
              in
              (match Proto.turn_context_item_of_json malformed with
               | Ok malformed_item ->
                   malformed_item.permission_profile
                   = Some
                       (Models.permission_profile_from_runtime_permissions
                          (restricted []) Models.Network_enabled)
               | Error _ -> false)
              &&
              match
                Proto.turn_context_item_of_json
                  (set_field malformed "permission_profile"
                     (Models.permission_profile_to_json profile))
              with
              | Ok with_profile -> with_profile = item
              | Error _ -> false)
          && (match
                Proto.turn_context_item_of_json
                  (remove_field (Proto.turn_context_item_to_json item)
                     "permission_profile")
              with
              | Error _ -> true
              | Ok _ -> false) );
    ( "serialize_event",
      let permission_profile = Models.permission_profile_read_only () in
      let event : Proto.event =
        { id = "1234";
          msg =
            Proto.Session_configured_event
              { session_id = "67e55044-10b1-426f-9247-bb680e5fe0c7";
                thread_id = "67e55044-10b1-426f-9247-bb680e5fe0c8";
                forked_from_id = None;
                parent_thread_id = None;
                thread_source = None;
                thread_name = None;
                model = "codex-mini-latest";
                model_provider_id = "openai";
                service_tier = None;
                approval_policy = Cfg.Never;
                approvals_reviewer = Cfg.Reviewer_user;
                permission_profile;
                active_permission_profile = None;
                cwd = "/home/user/project";
                reasoning_effort = Some Cfg.Effort_medium;
                network_proxy = None;
                rollout_path = Some "/tmp/rollout.jsonl";
                extra = [] } }
      in
      eq_json (Proto.event_to_json event)
        (parse
           (Printf.sprintf
              {|{"id":"1234","msg":{"type":"session_configured","session_id":"67e55044-10b1-426f-9247-bb680e5fe0c7","thread_id":"67e55044-10b1-426f-9247-bb680e5fe0c8","model":"codex-mini-latest","model_provider_id":"openai","approval_policy":"never","approvals_reviewer":"user","permission_profile":%s,"cwd":"/home/user/project","reasoning_effort":"medium","rollout_path":"/tmp/rollout.jsonl"}}|}
              (bytes (Models.permission_profile_to_json permission_profile)))) );
    ( "deserialize_legacy_session_configured_event_uses_sandbox_policy",
      match
        Proto.event_msg_of_json
          (parse
             {|{"type":"session_configured","session_id":"67e55044-10b1-426f-9247-bb680e5fe0c8","model":"codex-mini-latest","model_provider_id":"openai","approval_policy":"never","approvals_reviewer":"user","sandbox_policy":{"type":"read-only"},"cwd":"/home/user/project"}|})
      with
      | Ok (Proto.Session_configured_event e) ->
          e.permission_profile = Models.permission_profile_read_only ()
      | _ -> false );
    ( "vec_u8_as_base64_serialization_and_deserialization",
      let event : Proto.exec_command_output_delta_event =
        { call_id = "call21";
          stream = P.Stream_stdout;
          chunk = "\001\002\003\004\005";
          extra = [] }
      in
      let serialized =
        bytes (J.obj (Proto.exec_command_output_delta_event_fields event))
      in
      serialized
      = {|{"call_id":"call21","stream":"stdout","chunk":"AQIDBAU="}|}
      && Proto.exec_command_output_delta_event_of_json (parse serialized)
         = event );
    ( "serialize_mcp_startup_update_event",
      let value =
        Proto.event_to_json
          { id = "init";
            msg =
              Proto.McpStartupUpdate_event
                { server = "srv";
                  environment_id = None;
                  status =
                    P.Mcp_startup_failed
                      { error = "boom";
                        reason = Some P.Mcp_reauthentication_required };
                  duration_ms = Some 1250L;
                  extra = [] } }
      in
      match field value "msg" with
      | Some msg ->
          str_field msg "type" = Some "mcp_startup_update"
          && str_field msg "server" = Some "srv"
          && field msg "duration_ms" = Some (J.int64 1250L)
          && (match field msg "status" with
              | Some status ->
                  str_field status "state" = Some "failed"
                  && str_field status "error" = Some "boom"
                  && str_field status "reason"
                     = Some "reauthentication_required"
              | None -> false)
      | None -> false );
    ( "serialize_mcp_startup_complete_event",
      let value =
        Proto.event_to_json
          { id = "init";
            msg =
              Proto.McpStartupComplete_event
                { ready = [ "a" ];
                  failed = [ { P.msf_server = "b"; msf_error = "bad" } ];
                  cancelled = [ "c" ];
                  extra = [] } }
      in
      match field value "msg" with
      | Some msg ->
          str_field msg "type" = Some "mcp_startup_complete"
          && eq_str (Option.value (field msg "ready") ~default:J.Null)
               {|["a"]|}
          && eq_str (Option.value (field msg "failed") ~default:J.Null)
               {|[{"server":"b","error":"bad"}]|}
          && eq_str (Option.value (field msg "cancelled") ~default:J.Null)
               {|["c"]|}
      | None -> false );
    ( "token_usage_info_new_or_append_updates_context_window_when_provided",
      let initial =
        Some
          { Proto.total_token_usage = Proto.token_usage_default;
            last_token_usage = Proto.token_usage_default;
            last_usage_includes_reasoning = None;
            model_context_window = Some 258400L }
      in
      let last =
        { Proto.token_usage_default with
          input_tokens = 10L;
          total_tokens = 10L }
      in
      (Proto.token_usage_info_new_or_append initial last true (Some 128000L))
        .model_context_window
      = Some 128000L );
    ( "token_usage_info_new_or_append_preserves_context_window_when_not_provided",
      let initial =
        Some
          { Proto.total_token_usage = Proto.token_usage_default;
            last_token_usage = Proto.token_usage_default;
            last_usage_includes_reasoning = None;
            model_context_window = Some 258400L }
      in
      let last =
        { Proto.token_usage_default with
          input_tokens = 10L;
          total_tokens = 10L }
      in
      (Proto.token_usage_info_new_or_append initial last true None)
        .model_context_window
      = Some 258400L );
  ]

let checks = checks_1 @ checks_2 @ checks_3

let check_count = List.length checks
