(* Shallow-pin deepening round 5 (2026-12-24), protocol line:
   executable semantic 1:1 pins for the last 62 upstream unit
   tests the completeness round only registered as
   Registered_semantics in the protocol crate (account,
   agent_path, approvals, auth, capabilities, config_types,
   context_window_id, conversation_start_params, items, mcp,
   models/configuration_update, models/item_metadata,
   openai_models/{access_programs,catalog_selection,guardian,
   memento_v2,plugins,reasoning_effort},
   permission_profile_snapshot, realtime, request_country,
   session_id, shell_environment, thread_id). Each check is
   named by its upstream test fn and transcribes that test's
   assertion semantics against the production bodies.
   Platform cfg arms (Windows shell-environment core/override/
   tool-call-id semantics) pin the same production bodies
   through their convention-parameterized entries on Linux.
   Deviations found by these pins were fixed in the production
   bodies, not in the pins (see COVERAGE.md round 5). *)

module J = Codex_json
module Plan = Codex_auth_account_plan_types
module Aux = Codex_protocol_auxiliary_types
module Cfg = Codex_config_types
module Models = Codex_models
module Openai = Codex_openai_models
module P = Codex_event_payloads
module Proto = Codex_protocol_types
module Items = Codex_items
module Proj = Codex_response_item_content_projection
module Catalog = Codex_model_catalog_precision
module Policy = Codex_permissions_policy_queries
module Residual = Codex_pubfn_residual_protocol
module Uri = Codex_path_uri
module Ids = Codex_ids

let parse s = J.of_string s

let rec canon = function
  | J.Object fields ->
      J.Object
        (List.sort (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, canon v)) fields))
  | J.Array xs -> J.Array (List.map canon xs)
  | v -> v

let eq_json a b = canon a = canon b

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    if i + ln > lh then false
    else if String.sub hay i ln = needle then true
    else go (i + 1)
  in
  ln = 0 || go 0

let repeat s n =
  let buf = Buffer.create (String.length s * n) in
  for _ = 1 to n do
    Buffer.add_string buf s
  done;
  Buffer.contents buf

let sorted_env env = List.sort compare env

(* ---------- account.rs / auth.rs plan types ---------- *)

let checks_plan =
  let open Plan in
  [
    ( "business_plan_types_use_expected_wire_names",
      List.for_all
        (fun (plan, wire) ->
          J.to_string (account_plan_type_to_json plan)
          = "\"" ^ wire ^ "\""
          && account_plan_type_of_json (J.String wire) = Some plan)
        [ (Account_self_serve_business_pro_lite,
           "self_serve_business_prolite");
          (Account_self_serve_business_usage_based,
           "self_serve_business_usage_based");
          (Account_enterprise_cbp_usage_based,
           "enterprise_cbp_usage_based");
          (Account_enterprise_cbp_automation,
           "enterprise_cbp_automation");
          (Account_ent26, "ent26");
          (Account_pro_lite, "prolite") ] );
    ( "plan_family_helpers_group_business_variants_with_existing_plans",
      account_plan_is_team_like Account_team
      && account_plan_is_team_like
           Account_self_serve_business_pro_lite
      && account_plan_is_team_like
           Account_self_serve_business_usage_based
      && not (account_plan_is_team_like Account_business)
      && not (account_plan_is_team_like Account_ent26)
      && account_plan_is_business_like Account_business
      && account_plan_is_business_like Account_ent26
      && account_plan_is_business_like
           Account_enterprise_cbp_automation
      && account_plan_is_business_like
           Account_enterprise_cbp_usage_based
      && not (account_plan_is_business_like Account_team) );
    ( "workspace_account_helper_includes_business_workspace_plans",
      List.for_all account_plan_is_workspace_account
        [ Account_team; Account_self_serve_business_pro_lite;
          Account_self_serve_business_usage_based; Account_business;
          Account_ent26; Account_enterprise_cbp_automation;
          Account_enterprise_cbp_usage_based; Account_enterprise;
          Account_edu; Account_edu_plus; Account_edu_pro ]
      && List.for_all
           (fun known ->
             known_plan_is_workspace_account known
             && account_plan_is_workspace_account
                  (account_plan_of_known_plan known))
           [ Known_sci; Known_sci_plus ]
      && not (account_plan_is_workspace_account Account_pro) );
    ( "auth_plan_type_converts_to_account_plan_type",
      List.for_all
        (fun (auth, account) ->
          account_plan_of_auth_plan_type auth = account)
        [ ( Auth_plan_known Known_self_serve_business_pro_lite,
            Account_self_serve_business_pro_lite );
          ( Auth_plan_known Known_enterprise_cbp_usage_based,
            Account_enterprise_cbp_usage_based );
          ( Auth_plan_known Known_enterprise_cbp_automation,
            Account_enterprise_cbp_automation );
          (Auth_plan_known Known_ent26, Account_ent26);
          (Auth_plan_known Known_enterprise, Account_enterprise);
          (Auth_plan_unknown "mystery-tier", Account_unknown) ] );
    ( "industry_consumption_plans_keep_their_skus_as_workspaces",
      List.for_all
        (fun (raw, known) ->
          let auth = auth_plan_type_from_raw_value raw in
          let account = account_plan_of_auth_plan_type auth in
          auth = Auth_plan_known known
          && known_plan_is_workspace_account known
          && known_plan_display_name known = "Enterprise"
          && account_plan_is_workspace_account account
          && account_plan_is_business_like account
          && account_plan_supports_thread_usage account
          && account_plan_has_native_usd_thread_usage account
          && account_plan_type_to_json account = J.String raw
          && account_plan_type_of_json (J.String raw) = Some account)
        [ ("hc_consumption", Known_hc_consumption);
          ("law", Known_law);
          ("finserv", Known_fin_serv) ]
      && account_plan_has_native_usd_thread_usage Account_ent26
      && not
           (account_plan_has_native_usd_thread_usage
              Account_enterprise) );
    ( "plan_type_deserializes_raw_aliases",
      auth_plan_type_of_json (J.String "hc")
      = Some (Auth_plan_known Known_enterprise)
      && auth_plan_type_of_json (J.String "education")
         = Some (Auth_plan_known Known_edu)
      && auth_plan_type_of_json
           (J.String "enterprise_cbp_automation")
         = Some (Auth_plan_known Known_enterprise_cbp_automation)
      && List.for_all
           (fun (raw, known) ->
             auth_plan_type_from_raw_value raw
             = Auth_plan_known known
             && auth_plan_type_of_json (J.String raw)
                = Some (Auth_plan_known known)
             && known_plan_raw_value known = raw)
           [ ("promax", Known_pro_max);
             ("hc_consumption", Known_hc_consumption);
             ("law", Known_law);
             ("finserv", Known_fin_serv);
             ("edu_plus", Known_edu_plus);
             ("edu_pro", Known_edu_pro);
             ("sci", Known_sci);
             ("sci_plus", Known_sci_plus) ] );
  ]

(* ---------- agent_path.rs ---------- *)

let checks_agent_path =
  [
    ( "root_has_expected_name",
      Aux.agent_path_root = "/root"
      && Aux.agent_path_name Aux.agent_path_root = "root"
      && Aux.agent_path_is_root Aux.agent_path_root );
    ( "morpheus_has_expected_name",
      Aux.agent_path_morpheus = "/morpheus"
      && Aux.agent_path_name Aux.agent_path_morpheus = "morpheus"
      && not (Aux.agent_path_is_root Aux.agent_path_morpheus) );
    ( "join_builds_child_paths",
      match Aux.agent_path_join Aux.agent_path_root "researcher" with
      | Ok child ->
          child = "/root/researcher"
          && Aux.agent_path_name child = "researcher"
      | Error _ -> false );
    ( "resolve_supports_relative_and_absolute_references",
      match Aux.agent_path_from_string "/root/researcher" with
      | Error _ -> false
      | Ok current ->
          Aux.agent_path_resolve current "worker"
          = Aux.agent_path_from_string "/root/researcher/worker"
          && Aux.agent_path_resolve current "/root/other"
             = Aux.agent_path_from_string "/root/other" );
    ( "invalid_names_and_paths_are_rejected",
      Aux.agent_path_join Aux.agent_path_root "BadName"
      = Error
          "agent_name must use only lowercase letters, digits, and \
           underscores"
      && Aux.agent_path_from_string "/not-root"
         = Error
             "absolute agent paths must start with `/root` or be \
              `/morpheus`"
      && Aux.agent_path_resolve Aux.agent_path_root "../sibling"
         = Error "agent_name `..` is reserved" );
  ]

(* ---------- approvals.rs guardian action ---------- *)

let checks_approvals =
  [
    ( "guardian_assessment_action_deserializes_command_shape",
      P.guardian_assessment_action_of_json
        (parse
           {|{"type":"command","source":"shell","command":"rm -rf /tmp/guardian","cwd":"/tmp"}|})
      = Ok
          (P.Guardian_command
             { source = P.Guardian_shell;
               command = "rm -rf /tmp/guardian";
               cwd = "/tmp" }) );
    ( "guardian_assessment_action_round_trips_execve_shape",
      let value =
        parse
          {|{"type":"execve","source":"shell","program":"/bin/rm","argv":["/usr/bin/rm","-f","/tmp/file.sqlite"],"cwd":"/tmp"}|}
      in
      match P.guardian_assessment_action_of_json value with
      | Error _ -> false
      | Ok action ->
          eq_json (P.guardian_assessment_action_to_json action) value
          && action
             = P.Guardian_execve
                 { source = P.Guardian_shell;
                   program = "/bin/rm";
                   argv =
                     [ "/usr/bin/rm"; "-f"; "/tmp/file.sqlite" ];
                   cwd = "/tmp" } );
  ]

(* ---------- capabilities.rs ---------- *)

let checks_capabilities =
  [
    ( "environment_capability_root_accepts_foreign_file_uri",
      match
        Proto.selected_capability_root_of_json
          (parse
             {|{"id":"selected-demo","location":{"type":"environment","environmentId":"executor-test","path":"file:///C:/plugins/demo"}}|})
      with
      | Error _ -> false
      | Ok root ->
          root
          = { Proto.root_id = "selected-demo";
              location =
                Proto.Capability_environment
                  { environment_id = "executor-test";
                    path = "file:///C:/plugins/demo" } }
          && (match
                ( Uri.path_uri_parse "file:///C:/plugins/demo",
                  match root.Proto.location with
                  | Proto.Capability_environment { path; _ } ->
                      Uri.path_uri_parse path )
              with
              | Ok expected, Ok actual -> expected = actual
              | _ -> false) );
  ]

(* ---------- config_types.rs ---------- *)

let checks_config =
  let open Cfg in
  [
    ( "web_search_mode_restrictions_never_expand_either_mode",
      let modes =
        [ Web_search_disabled; Web_search_cached; Web_search_indexed;
          Web_search_live ]
      in
      let expected =
        [ [ Web_search_disabled; Web_search_disabled;
            Web_search_disabled; Web_search_disabled ];
          [ Web_search_disabled; Web_search_cached;
            Web_search_cached; Web_search_cached ];
          [ Web_search_disabled; Web_search_cached;
            Web_search_indexed; Web_search_indexed ];
          [ Web_search_disabled; Web_search_cached;
            Web_search_indexed; Web_search_live ] ]
      in
      List.for_all2
        (fun parent row ->
          List.for_all2
            (fun requested want ->
              web_search_restrict_to parent requested = want)
            modes row)
        modes expected );
    ( "apply_mask_can_clear_optional_fields",
      let mode =
        { mode = Mode_default;
          settings =
            { model = "gpt-5.2-codex";
              reasoning_effort = Some Effort_high;
              developer_instructions = Some "stay focused" } }
      in
      let mask =
        { cmm_name = "Clear";
          cmm_mode = None;
          cmm_model = None;
          cmm_reasoning_effort = Some None;
          cmm_developer_instructions = Some None }
      in
      collaboration_mode_apply_mask mode mask
      = { mode = Mode_default;
          settings =
            { model = "gpt-5.2-codex";
              reasoning_effort = None;
              developer_instructions = None } } );
    ( "mode_kind_deserializes_alias_values_to_default",
      List.for_all
        (fun alias -> mode_kind_of_string alias = Ok Mode_default)
        [ "code"; "pair_programming"; "execute"; "custom" ] );
    ( "approvals_reviewer_serializes_auto_review_and_accepts_legacy_guardian_subagent",
      approvals_reviewer_to_string Reviewer_user = "user"
      && J.to_string (approvals_reviewer_to_json Reviewer_user)
         = "\"user\""
      && J.to_string (approvals_reviewer_to_json Reviewer_auto_review)
         = "\"auto_review\""
      && List.for_all
           (fun (value, expected) ->
             approvals_reviewer_of_json (J.String value) = Ok expected)
           [ ("user", Reviewer_user);
             ("auto_review", Reviewer_auto_review);
             ("guardian_subagent", Reviewer_auto_review) ] );
    ( "profile_v2_name_rejects_paths_and_empty_names",
      profile_v2_name_of_string "../foo"
      = Error { pvn_value = "../foo" }
      && profile_v2_name_of_string "" = Error { pvn_value = "" } );
    ( "tui_visible_collaboration_modes_match_mode_kind_visibility",
      tui_visible_collaboration_modes = [ Mode_default; Mode_plan ]
      && List.for_all mode_kind_is_tui_visible
           tui_visible_collaboration_modes );
    ( "web_search_location_merge_prefers_overlay_values",
      let base =
        { wsl_country = Some "US";
          wsl_region = Some "CA";
          wsl_city = None;
          wsl_timezone = Some "America/Los_Angeles" }
      in
      let overlay =
        { wsl_country = None;
          wsl_region = Some "WA";
          wsl_city = Some "Seattle";
          wsl_timezone = None }
      in
      web_search_location_merge base overlay
      = { wsl_country = Some "US";
          wsl_region = Some "WA";
          wsl_city = Some "Seattle";
          wsl_timezone = Some "America/Los_Angeles" } );
    ( "web_search_tool_config_merge_prefers_overlay_values",
      let base =
        { wstc_context_size = Some Web_search_context_low;
          wstc_allowed_domains = Some [ "openai.com" ];
          wstc_location =
            Some
              { wsl_country = Some "US";
                wsl_region = Some "CA";
                wsl_city = None;
                wsl_timezone = Some "America/Los_Angeles" } }
      in
      let overlay =
        { wstc_context_size = Some Web_search_context_high;
          wstc_allowed_domains = None;
          wstc_location =
            Some
              { wsl_country = None;
                wsl_region = Some "WA";
                wsl_city = Some "Seattle";
                wsl_timezone = None } }
      in
      web_search_tool_config_merge base overlay
      = { wstc_context_size = Some Web_search_context_high;
          wstc_allowed_domains = Some [ "openai.com" ];
          wstc_location =
            Some
              { wsl_country = Some "US";
                wsl_region = Some "WA";
                wsl_city = Some "Seattle";
                wsl_timezone = Some "America/Los_Angeles" } } );
  ]

(* ---------- context_window_id / conversation start / realtime /
   request_country ---------- *)

let checks_realtime_country =
  [
    ( "restores_allocations_from_the_window_generator",
      (* The generator allocation shape: salt + ordinal + value;
         only the "window" salt restores as a context window. *)
      let window =
        P.Window_generated
          { P.mfi_salt = "window"; mfi_ordinal = 0L; mfi_value = 1L }
      in
      let item =
        P.Window_generated
          { P.mfi_salt = "item"; mfi_ordinal = 0L; mfi_value = 1L }
      in
      P.context_window_id_validated window = Some window
      && P.context_window_id_validated item = None );
    ( "realtime_start_debug_redacts_text_and_transport",
      let secret = "credential-bearing-content" in
      let params =
        { Proto.csp_client_managed_handoffs = false;
          csp_delegation_ack_filler = None;
          csp_flush_transcript_tail_on_session_end = false;
          csp_codex_responses_as_items = false;
          csp_codex_response_item_prefix = Some secret;
          csp_codex_response_handoff_mode = P.Handoff_thinking;
          csp_backend_reasoning_status = false;
          csp_codex_response_handoff_channel_prefixes =
            Some [ (secret, [ secret ]) ];
          csp_model = Some secret;
          csp_output_modality = Proto.Realtime_output_audio;
          csp_include_startup_context = true;
          csp_initial_items =
            [ { Proto.ctp_text = secret;
                ctp_role = Proto.Text_role_developer } ];
          csp_realtime_start_instructions = Some secret;
          csp_realtime_end_instructions = Some secret;
          csp_prompt = Some (Some secret);
          csp_realtime_session_id = Some secret;
          csp_voice_session_id = Some secret;
          csp_transport = None;
          csp_version = Some P.Realtime_v3 }
      in
      List.for_all
        (fun transport ->
          let rendered =
            Proto.conversation_start_params_debug
              { params with Proto.csp_transport = Some transport }
          in
          rendered
          = "ConversationStartParams { output_modality: Audio, \
             initial_items_count: 1, version: Some(V3), .. }"
          && not (contains rendered secret))
        [ Proto.Transport_existing_call
            { call_id = secret;
              sideband_base_url =
                Some "wss://example.test/?token=<redacted>" };
          Proto.Transport_webrtc { sdp = secret } ] );
    ( "frame_roundtrips_and_requires_a_voice_payload",
      let frame =
        parse
          {|{"id":"speech","realtime_session_id":"voice","observed_at_ms":1050,"type":"frame","channels":{"voice_transcript":{"role":"assistant","text":"hello"}}}|}
      in
      (match P.realtime_item_of_json frame with
       | Ok item -> eq_json (P.realtime_item_to_json item) frame
       | Error _ -> false)
      && (match
            P.realtime_item_of_json
              (parse
                 {|{"id":"speech","realtime_session_id":"voice","observed_at_ms":1050,"type":"frame","channels":{}}|})
          with
          | Error _ -> true
          | Ok _ -> false) );
    ( "request_country_preserves_tor_marker",
      match Proto.request_country_from_iso_code " t1 " with
      | Ok country -> Proto.request_country_to_json country = J.String "T1"
      | Error _ -> false );
    ( "request_country_rejects_malformed_values",
      List.for_all
        (fun malformed ->
          match Proto.request_country_from_iso_code malformed with
          | Error _ -> true
          | Ok _ -> false)
        [ ""; "D"; "USA"; "D1"; "T2"; "D\xc3\x89"; "D E"; "DE\nX" ] );
  ]

(* ---------- items.rs ---------- *)

let checks_items =
  [
    ( "sleep_extension_item_preserves_type_and_kind",
      eq_json
        (Items.turn_item_to_json
           (Items.Item_extension
              (P.Extension_sleep
                 { P.sleep_id = "sleep-1"; sleep_duration_ms = 1000L })))
        (parse
           {|{"type":"Extension","kind":"clock.sleep","id":"sleep-1","durationMs":1000}|}) );
    ( "user_message_item_extracts_audio_attachments",
      let item =
        Items.user_message_item_new
          [ Models.User_text
              { text = "transcribe these"; text_elements = [] };
            Models.User_audio
              { audio =
                  Models.Audio_inline
                    "https://example.com/remote.mp3" };
            Models.User_audio
              { audio = Models.Audio_file "file_audio" };
            Models.User_local_audio { path = "local.wav" } ]
      in
      Items.user_message_item_audio_urls item
      = [ "https://example.com/remote.mp3" ]
      && Items.user_message_item_local_audio_paths item = [ "local.wav" ]
      && Items.user_message_item_audio_references item
         = Some [ Models.Audio_file "file_audio" ]
      && Items.user_message_item_audio_order item
         = [ P.User_audio_inline; P.User_audio_file ] );
    ( "plugin_relative_paths_use_safe_wire_shape",
      Items.is_safe_plugin_relative_path "scripts/run.py"
      && List.for_all
           (fun path -> not (Items.is_safe_plugin_relative_path path))
           [ "";
             "/home/user/.codex/plugins/cache/sample/scripts/run.py";
             "C:/Users/user/.codex/plugins/cache/sample/scripts/run.py";
             "scripts/C:/run.py";
             "\\\\server\\share\\sample\\scripts\\run.py";
             "scripts\\run.py";
             "scripts//run.py";
             "scripts/./run.py";
             "scripts/../run.py" ] );
    ( "hook_prompt_roundtrips_multiple_fragments",
      let original =
        [ Items.hook_prompt_fragment_from_single_hook
            "Retry with care & joy." "hook-run-1";
          Items.hook_prompt_fragment_from_single_hook
            "Then summarize cleanly." "hook-run-2" ]
      in
      match Items.build_hook_prompt_message original with
      | Some (Models.Message { content; _ }) -> (
          match Items.parse_hook_prompt_message None content with
          | Some parsed -> parsed.Items.hpi_fragments = original
          | None -> false)
      | _ -> false );
    ( "hook_prompt_parses_legacy_single_hook_run_id",
      Items.parse_hook_prompt_fragment
        "<hook_prompt hook_run_id=\"hook-run-1\">Retry with \
         tests.</hook_prompt>"
      = Some
          { Items.hpf_text = "Retry with tests.";
            hpf_hook_run_id = "hook-run-1";
            hpf_metadata =
              { Models.provenance = Models.Provenance_unknown } } );
  ]

(* ---------- mcp.rs ---------- *)

let checks_mcp =
  [
    ( "node_repl_backed_tool_recognizes_namespaces_and_legacy_names",
      List.for_all
        (fun (name, namespace, expected) ->
          Openai.is_node_repl_backed_tool ~name ~namespace = expected)
        [ ("read_file", Some "mcp__node_repl", true);
          ("read_file", Some "mcp__node_repl__", true);
          ("read_file", Some "node_repl", true);
          ("read_file", Some "node_repl__", true);
          ("read_file", Some "mcp__cua_repl", true);
          ("read_file", Some "mcp__cua_repl__", true);
          ("read_file", Some "cua_repl", true);
          ("read_file", Some "cua_repl__", true);
          ("read_file", Some "node_repl_", false);
          ("read_file", Some "cua_repl_", false);
          ("read_file", Some "mcp__node_repl____", false);
          ("read_file", Some "mcp__cua_repl____", false);
          ("mcp__node_repl__js", None, true);
          ("node_repl__js", None, true);
          ("mcp__cua_repl__js", None, true);
          ("cua_repl__js", None, true);
          ("mcp__node_repl__js", Some "other", false);
          ("mcp__cua_repl__js", Some "other", false);
          ("mcp__node_repl_other__js", None, false);
          ("mcp__cua_repl_other__js", None, false) ] );
    ( "client_mcp_extensions_for_mcp_servers_excludes_client_only_extensions",
      let openai_form_settings = parse {|{"version":1}|} in
      let app_ui_settings = parse {|{"mimeTypes":["text/html"]}|} in
      let future_settings = parse {|{"version":2}|} in
      Residual.for_mcp_servers
        [ (Aux.openai_form_extension_id, openai_form_settings);
          (Aux.mcp_app_ui_extension_id, app_ui_settings);
          (Aux.openai_standard_form_input_extension_id, parse "{}");
          ("example/future-server-extension", future_settings) ]
      = [ (Aux.openai_form_extension_id, openai_form_settings);
          (Aux.mcp_app_ui_extension_id, app_ui_settings);
          ("example/future-server-extension", future_settings) ] );
    ( "resource_size_deserializes_without_narrowing",
      let size_of json =
        match Aux.mcp_resource_from_mcp_value (parse json) with
        | Ok resource -> Some resource.Aux.mr_size
        | Error _ -> None
      in
      size_of {|{"name":"big","uri":"file:///tmp/big","size":5000000000}|}
      = Some (Some 5000000000L)
      && size_of
           {|{"name":"negative","uri":"file:///tmp/negative","size":-1}|}
         = Some (Some (-1L))
      && size_of
           {|{"name":"too_big_for_i64","uri":"file:///tmp/too_big_for_i64","size":18446744073709551615}|}
         = Some None );
  ]

(* ---------- models/configuration_update + item_metadata ---------- *)

let message_item passthrough =
  Models.Message
    { encrypted_content = None;
      status = None;
      id = None;
      role = "user";
      content = [ Models.Input_text { text = "hello" } ];
      phase = None;
      passthrough }

let message_item_json metadata =
  J.obj
    [ ("type", J.some (J.String "message"));
      ("role", J.some (J.String "user"));
      ( "content",
        J.some
          (J.Array
             [ parse {|{"type":"input_text","text":"hello"}|} ]) );
      ("internal_chat_message_metadata_passthrough", J.some metadata) ]

let checks_models =
  [
    ( "configuration_update_round_trips_without_message_fields",
      let value =
        parse
          {|{"type":"configuration_update","reasoning":{"effort":"high"}}|}
      in
      match Models.response_item_of_json value with
      | Error _ -> false
      | Ok item ->
          item
          = Models.Configuration_update
              { reasoning = { Models.reasoning_effort = "high" } }
          &&
          let item = Proj.set_id item (Some "configuration-id") in
          let item = Proj.set_turn_id_if_missing item "turn-id" in
          let item = Proj.set_create_time_if_missing item "123" in
          Proj.id item = None && Proj.id_prefix item = None
          && Proj.turn_id item = None
          && eq_json (Models.response_item_to_json item) value );
    ( "configuration_update_preserves_model_defined_effort",
      let value =
        parse
          {|{"type":"configuration_update","reasoning":{"effort":"model-specific"}}|}
      in
      match Models.response_item_of_json value with
      | Error _ -> false
      | Ok item ->
          item
          = Models.Configuration_update
              { reasoning =
                  { Models.reasoning_effort = "model-specific" } }
          && eq_json (Models.response_item_to_json item) value );
    ( "content_kinds_round_trip_without_restricting_future_values",
      let item =
        message_item
          (Some
             { Models.passthrough_default with
               pt_turn_id = Some "turn-1";
               pt_content_item_kinds = Some [ "future_content_kind" ] })
      in
      let serialized = Models.response_item_to_json item in
      eq_json serialized
        (parse
           {|{"type":"message","role":"user","content":[{"type":"input_text","text":"hello"}],"internal_chat_message_metadata_passthrough":{"turn_id":"turn-1","content_item_kinds":["future_content_kind"]}}|})
      && Models.response_item_of_json serialized = Ok item );
    ( "malformed_content_kinds_do_not_prevent_loading_response_item",
      let expected =
        message_item
          (Some
             { Models.passthrough_default with
               pt_turn_id = Some "turn-1" })
      in
      List.for_all
        (fun malformed ->
          Models.response_item_of_json
            (message_item_json
               (J.obj
                  [ ("turn_id", J.some (J.String "turn-1"));
                    ("content_item_kinds", J.some malformed) ]))
          = Ok expected)
        [ J.String "user_text";
          parse {|{"kind":"user_text"}|};
          J.Array [ J.String "user_text"; J.Number "123" ] ] );
    ( "malformed_content_token_counts_do_not_prevent_loading_response_item",
      let expected = message_item (Some Models.passthrough_default) in
      List.for_all
        (fun value ->
          Models.response_item_of_json
            (message_item_json
               (J.obj [ ("content_token_count", J.some value) ]))
          = Ok expected)
        [ J.Number "-1"; J.Bool true; J.Number "1.5";
          J.String "4"; J.Null ] );
    ( "content_token_counts_are_not_replayed_into_requests",
      match
        Models.response_item_of_json
          (message_item_json
             (parse {|{"turn_id":"turn-1","content_token_count":23}|}))
      with
      | Ok
          (Models.Message
             { passthrough = Some metadata; _ } as item) ->
          metadata.Models.pt_content_token_count = Some 23L
          &&
          let encoded = Models.response_item_to_json item in
          (match
             J.find "internal_chat_message_metadata_passthrough" encoded
           with
           | Some passthrough ->
               eq_json passthrough (parse {|{"turn_id":"turn-1"}|})
           | None -> false)
      | _ -> false );
  ]

(* ---------- openai_models submodules ---------- *)

let checks_openai =
  [
    ( "unknown_programs_do_not_hide_known_choices_or_change_the_wire_shape",
      let programs =
        Openai.model_access_programs_of_json
          (parse
             {|{"cyber":["standard","future_program"],"daybreak_availability":"unavailable_for_model","has_unknown_cyber_programs":false}|})
      in
      programs.Openai.has_unknown_cyber_programs
      && Openai.access_programs_standard programs
         = Some Proto.Cyber_standard
      && Openai.access_programs_daybreak programs = None
      && eq_json (Openai.model_access_programs_to_json programs)
           (parse
              {|{"cyber":["standard"],"daybreak_availability":"unavailable_for_model"}|}) );
    ( "selects_only_advertised_programs_with_blue_preferred",
      List.for_all
        (fun (cyber, expected_daybreak, expected_standard) ->
          List.for_all
            (fun availability ->
              let programs =
                { Openai.cyber_programs = cyber;
                  daybreak_availability = availability;
                  has_unknown_cyber_programs = false }
              in
              Openai.access_programs_daybreak programs
              = expected_daybreak
              && Openai.access_programs_standard programs
                 = expected_standard
              && Openai.access_programs_select_saved programs
                   (Openai.saved_daybreak_choice_of_bool (Some true))
                 = expected_daybreak
              && Openai.access_programs_select_saved programs
                   (Openai.saved_daybreak_choice_of_bool (Some false))
                 = expected_standard
              && Openai.access_programs_select_saved programs
                   (Openai.saved_daybreak_choice_of_bool None)
                 = None)
            [ Openai.Daybreak_available;
              Openai.Daybreak_enrollment_required;
              Openai.Daybreak_unavailable_for_model;
              Openai.Daybreak_default ])
        [ ( [ Proto.Cyber_standard; Proto.Cyber_daybreak_red;
              Proto.Cyber_daybreak_blue ],
            Some Proto.Cyber_daybreak_blue,
            Some Proto.Cyber_standard );
          ([ Proto.Cyber_daybreak_red ],
           Some Proto.Cyber_daybreak_red, None);
          ([ Proto.Cyber_standard ], None, Some Proto.Cyber_standard);
          ([], None, None) ] );
    ( "selects_hidden_models_but_only_suggests_visible_names_in_catalog_order",
      let preset slug visibility =
        Catalog.model_preset_of_model_info
          { (Catalog.test_model None) with
            Openai.slug = slug;
            visibility }
      in
      let models =
        [ preset "hidden" Openai.Visibility_hide;
          preset "second" Openai.Visibility_list;
          preset "first" Openai.Visibility_list;
          preset "last" Openai.Visibility_list ]
      in
      Catalog.find_model models "hidden" 2 = Ok (List.nth models 0)
      && Catalog.find_model models "missing" 2
         = Error [ "second"; "first" ] );
    ( "accepts_exactly_the_advertised_efforts",
      let supported =
        [ Cfg.Effort_high; Cfg.Effort_persistent;
          Cfg.Effort_custom "future" ]
      in
      List.for_all
        (fun effort ->
          Catalog.ensure_reasoning_effort_supported "test" supported
            effort
          = Ok ())
        supported
      && Catalog.ensure_reasoning_effort_supported "test" supported
           Cfg.Effort_low
         = Error
             "Reasoning effort `low` is not supported for model \
              `test`. Supported reasoning efforts: high, persistent, \
              future"
      && Catalog.ensure_reasoning_effort_supported "test" []
           Cfg.Effort_persistent
         = Error
             "Reasoning effort `persistent` is not supported for \
              model `test`. Supported reasoning efforts: " );
    ( "guardian_policy_is_optional_and_tolerates_future_config",
      let model = Catalog.test_model None in
      let wire = Openai.model_info_to_json model in
      J.find "guardian" wire = None
      && Openai.model_info_of_json wire = Ok model
      &&
      let wire =
        match wire with
        | J.Object fields ->
            J.Object
              (fields
              @ [ ( "guardian",
                    parse
                      {|{"computer_use":"adaptive","shell":"future_mode","future_scope":{"version":2},"mcp":null,"permissions":"adaptive"}|}
                  ) ])
        | other -> other
      in
      match Openai.model_info_of_json wire with
      | Error _ -> false
      | Ok model ->
          model.Openai.guardian
          = Some
              { Openai.guardian_policy_default with
                gp_computer_use = Some Openai.Guardian_adaptive;
                gp_shell = Some Openai.Guardian_unknown;
                gp_permissions = Some Openai.Guardian_adaptive }
          && Openai.model_computer_use_review_required model
          && Openai.model_guardian_review_mode model Openai.Scope_mcp
             = Some Openai.Guardian_disabled );
    ( "guardian_policy_overrides_the_legacy_cua_bit_only_when_present",
      let model =
        { (Catalog.test_model None) with
          Openai.node_repl_auto_review_required = true }
      in
      Openai.model_computer_use_review_required model
      && not
           (Openai.model_computer_use_review_required
              { model with
                Openai.guardian = Some Openai.guardian_policy_default })
      && Openai.model_computer_use_review_required
           { model with
             Openai.guardian =
               Some
                 { Openai.guardian_policy_default with
                   gp_computer_use =
                     Some Openai.Guardian_synchronous } } );
    ( "permission_scope_recognizes_current_and_legacy_tool_names",
      List.for_all
        (fun namespace ->
          Openai.guardian_scope_for_tool ~namespace
            ~name:"request_permissions"
          = Some Openai.Scope_permissions)
        [ Some "permissions"; None; Some "functions" ]
      && Openai.guardian_scope_for_tool ~namespace:(Some "other")
           ~name:"request_permissions"
         = None );
    ( "memento_catalog_round_trip_preserves_sparse_tools_and_explicit_empty",
      List.for_all
        (fun tools ->
          let messages =
            Openai.model_messages_of_json
              (J.obj [ ("tools", J.some tools) ])
          in
          match messages.Openai.tools with
          | Some tools' ->
              eq_json (Openai.tool_messages_to_json tools') tools
          | None -> false)
        [ parse "{}";
          parse
            {|{"history":{"namespace_description":"","read_item":{"description":"","parameters":"not JSON"}},"notes":{"read_file":{"parameters":"{}"}},"context_management":{"new_context":{"description":"catalog"}}}|} ] );
    ( "plugin_messages_preserve_sparse_nested_and_literal_wire_values",
      let default_wire =
        Openai.model_messages_to_json
          (Openai.model_messages_of_json (J.Object []))
      in
      List.for_all
        (fun plugins ->
          let messages =
            Openai.model_messages_of_json
              (J.obj [ ("plugins", J.some plugins) ])
          in
          let expected =
            match (default_wire, plugins) with
            | J.Object fields, J.Null -> J.Object fields
            | J.Object fields, _ ->
                J.Object
                  (List.map
                     (fun (k, v) ->
                       if k = "plugins" then (k, plugins) else (k, v))
                     fields
                  @
                  if List.mem_assoc "plugins" fields then []
                  else [ ("plugins", plugins) ])
            | other, _ -> other
          in
          eq_json (Openai.model_messages_to_json messages) expected)
        [ J.Null;
          parse "{}";
          parse {|{"generic":{},"selected":{},"recommendations":{}}|};
          J.obj
            [ ( "generic",
                J.some
                  (J.obj
                     [ ("intro", J.some (J.String ""));
                       ( "usage_instructions",
                         J.some (J.String " \r\n\t") ) ]) );
              ( "selected",
                J.some
                  (J.obj
                     [ ("intro", J.some (J.String "  {{ plugin_name }}\r\n"));
                       ( "search_tools",
                         J.some (J.String "literal {{braces}}") );
                       ( "skill_namespace",
                         J.some (J.String "{{ skill_namespace }}") );
                       ("apps", J.some (J.String "{{ apps }}"));
                       ( "mcp_servers",
                         J.some (J.String "{{ mcp_servers }}") );
                       ( "closing",
                         J.some (J.String (repeat "\xc3\xa9" 251)) );
                       ("omitted", J.some (J.String "omitted")) ]) );
              ( "recommendations",
                J.some
                  (J.obj
                     [ ("intro", J.some (J.String "recommendations")) ]) )
            ] ] );
    ( "resolves_ultra_using_model_override_and_supported_fallbacks",
      List.for_all
        (fun (supported, multi_agent_effort, expected) ->
          let model =
            { (Catalog.test_model None) with
              Openai.supported_reasoning_levels =
                List.map
                  (fun effort ->
                    { Openai.effort; description = "" })
                  supported;
              multi_agent_reasoning_effort = multi_agent_effort }
          in
          Catalog.model_info_resolve_reasoning_effort model
            Cfg.Effort_ultra
          = expected)
        [ ( [ Cfg.Effort_high; Cfg.Effort_max; Cfg.Effort_ultra ],
            Some Cfg.Effort_high, Cfg.Effort_high );
          ( [ Cfg.Effort_high; Cfg.Effort_max; Cfg.Effort_ultra ],
            None, Cfg.Effort_max );
          ( [ Cfg.Effort_high; Cfg.Effort_xhigh; Cfg.Effort_ultra ],
            None, Cfg.Effort_xhigh );
          ( [ Cfg.Effort_high; Cfg.Effort_xhigh; Cfg.Effort_ultra ],
            Some Cfg.Effort_ultra, Cfg.Effort_xhigh );
          ( [ Cfg.Effort_high; Cfg.Effort_xhigh; Cfg.Effort_ultra ],
            Some Cfg.Effort_low, Cfg.Effort_xhigh );
          ([], None, Cfg.Effort_medium) ] );
    ( "preserves_native_efforts_and_translates_persistent_mode",
      let model = Catalog.test_model None in
      List.for_all
        (fun effort ->
          Catalog.model_info_resolve_reasoning_effort model effort
          = effort)
        [ Cfg.Effort_low; Cfg.Effort_medium; Cfg.Effort_high;
          Cfg.Effort_max; Cfg.Effort_custom "future-effort" ]
      && Catalog.model_info_resolve_reasoning_effort model
           Cfg.Effort_persistent
         = Cfg.Effort_custom "disabled" );
  ]

(* ---------- permission_profile_snapshot / ids ---------- *)

let checks_snapshot_ids =
  [
    ( "executor_profile_root_case_changes_update_snapshot",
      List.for_all
        (fun (first, second) ->
          let snapshot root =
            match Uri.path_uri_parse root with
            | Error _ -> None
            | Ok uri ->
                Some
                  (Policy.snapshot_active_with_profile_workspace_roots
                     (Policy.permission_profile_read_only ())
                     (Policy.active_permission_profile_new "executor")
                     [ Policy.profile_workspace_root_of_uri
                         (Uri.path_uri_to_string uri) ])
          in
          match (snapshot first, snapshot second) with
          | Some a, Some b -> a <> b
          | _ -> false)
        [ ("file:///C:/Work/Project", "file:///C:/work/project");
          ( "file://server/share/Project",
            "file://server/share/project" ) ] );
    ( "test_session_id_default_is_not_zeroes",
      Ids.session_id_default () <> Ids.nil_uuid );
    ( "converts_to_and_from_thread_id",
      let thread_id = Ids.Thread_id.new_id () in
      let session_id = Ids.thread_to_session thread_id in
      Ids.session_to_thread session_id = thread_id );
    ( "test_thread_id_default_is_not_zeroes",
      Ids.thread_id_default () <> Ids.nil_uuid );
  ]

(* ---------- shell_environment.rs ---------- *)

let shell_policy ~inherit_mode ~set_values =
  { Aux.shell_environment_policy_default with
    sep_inherit = inherit_mode;
    sep_ignore_default_excludes = true;
    sep_set = set_values }

let run_env_child env =
  let prog =
    if Sys.file_exists "/usr/bin/env" then "/usr/bin/env"
    else "/bin/env"
  in
  let env_array =
    Array.of_list (List.map (fun (k, v) -> k ^ "=" ^ v) env)
  in
  try
    let channel, stdin_channel, stderr_channel =
      Unix.open_process_args_full prog [| prog |] env_array
    in
    let buf = Buffer.create 1024 in
    (try
       while true do
         Buffer.add_string buf (input_line channel);
         Buffer.add_char buf '\n'
       done
     with End_of_file -> ());
    match
      Unix.close_process_full (channel, stdin_channel, stderr_channel)
    with
    | Unix.WEXITED 0 -> Some (Buffer.contents buf)
    | _ -> None
  with Unix.Unix_error _ -> None

let checks_shell =
  [
    ( "core_inherit_preserves_windows_startup_vars_case_insensitively",
      let vars =
        [ ("Shell", "C:\\Program Files\\Git\\bin\\bash.exe");
          ("SystemRoot", "C:\\Windows");
          ("WinDir", "C:\\Windows");
          ("AppData", "C:\\Users\\codex\\AppData\\Roaming");
          ("TmpDir", "C:\\Temp\\custom");
          ("OPENAI_API_KEY", "secret") ]
      in
      let policy =
        shell_policy ~inherit_mode:Aux.Inherit_core ~set_values:[]
      in
      sorted_env
        (Aux.populate_env_for_platform ~is_windows:true vars policy
           None)
      = sorted_env
          [ ("Shell", "C:\\Program Files\\Git\\bin\\bash.exe");
            ("SystemRoot", "C:\\Windows");
            ("WinDir", "C:\\Windows");
            ("AppData", "C:\\Users\\codex\\AppData\\Roaming");
            ("TmpDir", "C:\\Temp\\custom") ]
      &&
      let policy =
        shell_policy ~inherit_mode:Aux.Inherit_all
          ~set_values:[ ("gh_host", "github.trusted.example") ]
      in
      Aux.populate_env_for_platform ~is_windows:true
        [ ("GH_HOST", "github.stale.example") ]
        policy None
      = [ ("gh_host", "github.trusted.example") ] );
    ( "create_env_inserts_pathext_on_windows_when_missing",
      let policy =
        shell_policy ~inherit_mode:Aux.Inherit_none ~set_values:[]
      in
      Residual.create_env_from_vars ~is_windows:true [] policy None
      = [ ("PATHEXT", ".COM;.EXE;.BAT;.CMD") ] );
    ( "core_inherit_preserves_non_windows_core_vars_case_insensitively",
      let vars =
        [ ("path", "/usr/bin");
          ("home", "/home/codex");
          ("TmpDir", "/tmp/custom");
          ("OPENAI_API_KEY", "secret") ]
      in
      let policy =
        shell_policy ~inherit_mode:Aux.Inherit_core ~set_values:[]
      in
      sorted_env (Aux.populate_env vars policy None)
      = sorted_env
          [ ("path", "/usr/bin");
            ("home", "/home/codex");
            ("TmpDir", "/tmp/custom") ] );
    ( "tool_call_id_replaces_platform_equivalent_names",
      let representable =
        "exec-\xe9\x9b\xaa-" ^ repeat "x" 512
      in
      List.for_all
        (fun (call_id, expected_call) ->
          let env =
            [ ("CODEX_TOOL_CALL_ID", "stale-call");
              ("Codex_Tool_Call_Id", "mixed-case-call");
              ("codex_tool_call_id", "lowercase-call");
              ("OTHER", "unchanged") ]
          in
          let posix_expected =
            [ ("OTHER", "unchanged");
              ("Codex_Tool_Call_Id", "mixed-case-call");
              ("codex_tool_call_id", "lowercase-call") ]
            @ (match expected_call with
               | Some call -> [ ("CODEX_TOOL_CALL_ID", call) ]
               | None -> [])
          in
          let windows_expected =
            [ ("OTHER", "unchanged") ]
            @ (match expected_call with
               | Some call -> [ ("CODEX_TOOL_CALL_ID", call) ]
               | None -> [])
          in
          sorted_env
            (Aux.set_tool_call_id_env_var_for_platform
               ~is_windows:false env call_id)
          = sorted_env posix_expected
          && sorted_env
               (Aux.set_tool_call_id_env_var_for_platform
                  ~is_windows:true env call_id)
             = sorted_env windows_expected)
        [ (None, None);
          (Some "", Some "");
          (Some "invalid\x00call", None);
          (Some "current-call", Some "current-call");
          (Some representable, Some representable) ] );
    ( "non_inheritable_environment_is_removed_after_policy_overrides",
      let vars =
        [ ("SAFE", "inherited");
          ("codex_guardian_decisions_api_key",
           "synthetic-inherited-key");
          ("node_repl_auth_token", "inherited-token");
          ("OPENAI_IDENTITY_TOKEN_SOURCE", "spiffe");
          ("openai_spiffe_audience", "codex-test");
          ("OpenAI_Spiffe_Id", "spiffe://example.org/workload");
          ("openai_federation_rule_id", "inherited-rule");
          ( "OPENAI_WORKLOAD_IDENTITY_CONTEXT",
            "{\"instance_id\":\"box-one\"}" );
          ("codex_exec_server_noise_auth_token",
           "inherited-noise-token") ]
      in
      let policy =
        shell_policy ~inherit_mode:Aux.Inherit_all
          ~set_values:
            [ ("SAFE", "override");
              ( "CODEX_GUARDIAN_DECISIONS_API_KEY",
                "synthetic-override-key" );
              ("Node_Repl_Auth_Token", "configured-token");
              ("OpenAI_Identity_Token_File", "/run/identity-token");
              ( "Codex_Exec_Server_Noise_Auth_Token",
                "configured-noise-token" ) ]
      in
      Aux.populate_env vars policy None = [ ("SAFE", "override") ] );
    ( "command_scrubber_removes_names_from_real_child_environment",
      (* Inherited process env plus explicit command overrides,
         scrubbed, then read back from a real child process. *)
      let inherited =
        [ ("Codex_Guardian_Decisions_Api_Key",
           "synthetic-inherited-key");
          ("Node_Repl_Auth_Token", "inherited-token");
          ("OpenAI_Federation_Rule_Id", "inherited-rule");
          ( "OpenAI_Workload_Identity_Context",
            "{\"instance_id\":\"box-one\"}" );
          ("Codex_Exec_Server_Noise_Auth_Token",
           "inherited-noise-token") ]
      in
      let configured =
        [ ("NODE_REPL_AUTH_TOKEN", "configured-token");
          ("openai_identity_token_file", "/run/identity-token");
          ( Aux.codex_exec_server_noise_auth_token_env_var,
            "configured-noise-token" );
          ("CODEX_GUARDIAN_DECISIONS_API_KEY",
           "synthetic-override-key");
          ("SAFE", "value") ]
      in
      let command_env =
        List.fold_left
          (fun acc (key, value) ->
            List.filter (fun (k, _) -> k <> key) acc
            @ [ (key, value) ])
          inherited configured
      in
      let scrubbed = Aux.scrub_non_inheritable_env_vars command_env in
      match run_env_child scrubbed with
      | None -> false
      | Some output ->
          let names =
            String.split_on_char '\n' output
            |> List.filter_map (fun line ->
                   match String.index_opt line '=' with
                   | Some i -> Some (String.sub line 0 i)
                   | None -> None)
          in
          List.mem "SAFE" names
          && List.for_all
               (fun name -> not (Aux.is_non_inheritable_env_var name))
               names );
  ]

let checks =
  checks_plan @ checks_agent_path @ checks_approvals
  @ checks_capabilities @ checks_config @ checks_realtime_country
  @ checks_items @ checks_mcp @ checks_models @ checks_openai
  @ checks_snapshot_ids @ checks_shell

let check_count = List.length checks
