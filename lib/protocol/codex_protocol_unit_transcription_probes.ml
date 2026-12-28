(* Protocol unit-test transcription (2026-12-26, protocol
   line): upstream protocol-crate #[test] cases whose
   assertion semantics (input -> output/state/error/golden)
   are directly executable against the transcribed
   production surface, chosen from clusters the protocol
   selfcheck did not pin by name (agent_path, config_types,
   account/auth plan types, session/thread ids,
   response_item_id) plus the two exec_output cases only
   partially pinned there. Semantic 1:1 only: each check
   below is one upstream test case with its assertions
   re-expressed against occx production functions; no test
   code copied. A trailing negative-probe section pins
   near-miss rejections around the same surfaces so a
   future loosening fails loudly. Blocked (not transcribed,
   not fake-converted): none in this batch; every selected
   case runs in-process with no host/async dependency. *)

module J = Codex_json
module Cfg = Codex_config_types
module Aux = Codex_protocol_auxiliary_types
module Plan = Codex_auth_account_plan_types
module Ids = Codex_ids
module Ev = Codex_event_payloads
module Models = Codex_models

let is_error = function Error _ -> true | Ok _ -> false

(* ---- agent_path.rs (5 cases) ---- *)

let agent_path_checks =
  [
    ( "agent_path root_has_expected_name",
      Aux.agent_path_root = "/root"
      && Aux.agent_path_name Aux.agent_path_root = "root"
      && Aux.agent_path_is_root Aux.agent_path_root );
    ( "agent_path morpheus_has_expected_name",
      Aux.agent_path_morpheus = "/morpheus"
      && Aux.agent_path_name Aux.agent_path_morpheus = "morpheus"
      && not (Aux.agent_path_is_root Aux.agent_path_morpheus) );
    ( "agent_path join_builds_child_paths",
      Aux.agent_path_join Aux.agent_path_root "researcher"
      = Ok "/root/researcher"
      && Aux.agent_path_name "/root/researcher" = "researcher" );
    ( "agent_path resolve_supports_relative_and_absolute_references",
      Aux.agent_path_resolve "/root/researcher" "worker"
      = Ok "/root/researcher/worker"
      && Aux.agent_path_resolve "/root/researcher" "/root/other"
         = Ok "/root/other" );
    ( "agent_path invalid_names_and_paths_are_rejected",
      Aux.agent_path_join Aux.agent_path_root "BadName"
      = Error
          "agent_name must use only lowercase letters, digits, and underscores"
      && Aux.agent_path_from_string "/not-root"
         = Error
             "absolute agent paths must start with `/root` or be `/morpheus`"
      && Aux.agent_path_resolve Aux.agent_path_root "../sibling"
         = Error "agent_name `..` is reserved" );
  ]

(* ---- config_types.rs (8 cases) ---- *)

let config_types_checks =
  let open Cfg in
  let modes =
    [ Web_search_disabled; Web_search_cached; Web_search_indexed;
      Web_search_live ]
  in
  let expected =
    [
      [ Web_search_disabled; Web_search_disabled; Web_search_disabled;
        Web_search_disabled ];
      [ Web_search_disabled; Web_search_cached; Web_search_cached;
        Web_search_cached ];
      [ Web_search_disabled; Web_search_cached; Web_search_indexed;
        Web_search_indexed ];
      [ Web_search_disabled; Web_search_cached; Web_search_indexed;
        Web_search_live ];
    ]
  in
  let location_base =
    { wsl_country = Some "US"; wsl_region = Some "CA"; wsl_city = None;
      wsl_timezone = Some "America/Los_Angeles" }
  in
  let location_overlay =
    { wsl_country = None; wsl_region = Some "WA";
      wsl_city = Some "Seattle"; wsl_timezone = None }
  in
  let location_merged =
    { wsl_country = Some "US"; wsl_region = Some "WA";
      wsl_city = Some "Seattle";
      wsl_timezone = Some "America/Los_Angeles" }
  in
  [
    ( "config_types web_search_mode_restrictions_never_expand_either_mode",
      List.for_all2
        (fun parent row ->
          List.for_all2
            (fun requested want -> web_search_restrict_to parent requested = want)
            modes row)
        modes expected );
    ( "config_types apply_mask_can_clear_optional_fields",
      let mode =
        { mode = Mode_default;
          settings =
            { model = "gpt-5.2-codex";
              reasoning_effort = Some Effort_high;
              developer_instructions = Some "stay focused" } }
      in
      let mask =
        { cmm_name = "Clear"; cmm_mode = None; cmm_model = None;
          cmm_reasoning_effort = Some None;
          cmm_developer_instructions = Some None }
      in
      collaboration_mode_apply_mask mode mask
      = { mode = Mode_default;
          settings =
            { model = "gpt-5.2-codex"; reasoning_effort = None;
              developer_instructions = None } } );
    ( "config_types mode_kind_deserializes_alias_values_to_default",
      List.for_all
        (fun alias -> mode_kind_of_string alias = Ok Mode_default)
        [ "code"; "pair_programming"; "execute"; "custom" ] );
    ( "config_types approvals_reviewer_serializes_auto_review_and_accepts_legacy_guardian_subagent",
      approvals_reviewer_to_string Reviewer_user = "user"
      && J.to_string (approvals_reviewer_to_json Reviewer_user) = "\"user\""
      && J.to_string (approvals_reviewer_to_json Reviewer_auto_review)
         = "\"auto_review\""
      && approvals_reviewer_of_string "user" = Ok Reviewer_user
      && approvals_reviewer_of_string "auto_review" = Ok Reviewer_auto_review
      && approvals_reviewer_of_string "guardian_subagent"
         = Ok Reviewer_auto_review );
    ( "config_types profile_v2_name_rejects_paths_and_empty_names",
      profile_v2_name_of_string "../foo" = Error { pvn_value = "../foo" }
      && profile_v2_name_of_string "" = Error { pvn_value = "" } );
    ( "config_types tui_visible_collaboration_modes_match_mode_kind_visibility",
      tui_visible_collaboration_modes = [ Mode_default; Mode_plan ]
      && List.for_all mode_kind_is_tui_visible
           tui_visible_collaboration_modes );
    ( "config_types web_search_location_merge_prefers_overlay_values",
      web_search_location_merge location_base location_overlay
      = location_merged );
    ( "config_types web_search_tool_config_merge_prefers_overlay_values",
      let base =
        { wstc_context_size = Some Web_search_context_low;
          wstc_allowed_domains = Some [ "openai.com" ];
          wstc_location = Some location_base }
      in
      let overlay =
        { wstc_context_size = Some Web_search_context_high;
          wstc_allowed_domains = None;
          wstc_location = Some location_overlay }
      in
      web_search_tool_config_merge base overlay
      = { wstc_context_size = Some Web_search_context_high;
          wstc_allowed_domains = Some [ "openai.com" ];
          wstc_location = Some location_merged } );
  ]

(* ---- account.rs (5) + auth.rs (1) ---- *)

let plan_checks =
  let open Plan in
  [
    ( "account business_plan_types_use_expected_wire_names",
      List.for_all
        (fun (plan, wire) ->
          J.to_string (account_plan_type_to_json plan)
          = "\"" ^ wire ^ "\""
          && account_plan_type_of_wire wire = plan)
        [ (Account_self_serve_business_pro_lite,
           "self_serve_business_prolite");
          (Account_self_serve_business_usage_based,
           "self_serve_business_usage_based");
          (Account_enterprise_cbp_usage_based,
           "enterprise_cbp_usage_based");
          (Account_enterprise_cbp_automation,
           "enterprise_cbp_automation");
          (Account_ent26, "ent26"); (Account_pro_lite, "prolite") ] );
    ( "account plan_family_helpers_group_business_variants_with_existing_plans",
      account_plan_is_team_like Account_team
      && account_plan_is_team_like Account_self_serve_business_pro_lite
      && account_plan_is_team_like Account_self_serve_business_usage_based
      && not (account_plan_is_team_like Account_business)
      && not (account_plan_is_team_like Account_ent26)
      && account_plan_is_business_like Account_business
      && account_plan_is_business_like Account_ent26
      && account_plan_is_business_like Account_enterprise_cbp_automation
      && account_plan_is_business_like Account_enterprise_cbp_usage_based
      && not (account_plan_is_business_like Account_team) );
    ( "account workspace_account_helper_includes_business_workspace_plans",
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
    ( "account auth_plan_type_converts_to_account_plan_type",
      List.for_all
        (fun (known, account) ->
          account_plan_of_auth_plan_type (Auth_plan_known known) = account)
        [ (Known_self_serve_business_pro_lite,
           Account_self_serve_business_pro_lite);
          (Known_enterprise_cbp_usage_based,
           Account_enterprise_cbp_usage_based);
          (Known_enterprise_cbp_automation,
           Account_enterprise_cbp_automation);
          (Known_ent26, Account_ent26);
          (Known_enterprise, Account_enterprise) ]
      && account_plan_of_auth_plan_type (Auth_plan_unknown "mystery-tier")
         = Account_unknown );
    ( "account industry_consumption_plans_keep_their_skus_as_workspaces",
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
          && account_plan_type_of_wire raw = account)
        [ ("hc_consumption", Known_hc_consumption); ("law", Known_law);
          ("finserv", Known_fin_serv) ]
      && account_plan_has_native_usd_thread_usage Account_ent26
      && not (account_plan_has_native_usd_thread_usage Account_enterprise) );
    ( "auth plan_type_deserializes_raw_aliases",
      auth_plan_type_of_wire "hc" = Auth_plan_known Known_enterprise
      && auth_plan_type_of_wire "education" = Auth_plan_known Known_edu
      && auth_plan_type_of_wire "enterprise_cbp_automation"
         = Auth_plan_known Known_enterprise_cbp_automation
      && List.for_all
           (fun (raw, known) ->
             auth_plan_type_from_raw_value raw = Auth_plan_known known
             && auth_plan_type_of_wire raw = Auth_plan_known known
             && known_plan_raw_value known = raw)
           [ ("promax", Known_pro_max);
             ("hc_consumption", Known_hc_consumption);
             ("law", Known_law); ("finserv", Known_fin_serv);
             ("edu_plus", Known_edu_plus); ("edu_pro", Known_edu_pro);
             ("sci", Known_sci); ("sci_plus", Known_sci_plus) ] );
  ]

(* ---- session_id.rs (2) + thread_id.rs (1) ---- *)

let id_checks =
  [
    ( "session_id test_session_id_default_is_not_zeroes",
      Ids.session_id_default () <> Ids.nil_uuid );
    ( "session_id converts_to_and_from_thread_id",
      let thread_id = Ids.Thread_id.new_id () in
      let session_id = Ids.thread_to_session thread_id in
      Ids.session_to_thread session_id = thread_id
      && Ids.Session_id.to_string session_id
         = Ids.Thread_id.to_string thread_id );
    ( "thread_id test_thread_id_default_is_not_zeroes",
      Ids.thread_id_default () <> Ids.nil_uuid );
  ]

(* ---- response_item_id_tests.rs (5) ---- *)

let response_item_id_checks =
  [
    ( "response_item_id creates_prefixed_ids_with_explicit_suffix",
      let id = Ev.response_item_id_with_suffix "msg" "test" in
      Ev.response_item_id_as_str id = "msg_test" );
    ( "response_item_id accepts_server_ids_verbatim",
      Ev.response_item_id_as_str (Ev.Item_id_text "legacy-id")
      = "legacy-id" );
    ( "response_item_id deserializes_arbitrary_ids_as_strings",
      (match Ev.response_item_id_of_json (J.String "legacy-id") with
       | Some id ->
           Ev.response_item_id_as_str id = "legacy-id"
           && J.to_string (Ev.response_item_id_to_json id)
              = "\"legacy-id\""
       | None -> false) );
    ( "response_item_id structured_ids_round_trip_but_raw_items_only_accept_strings",
      let model_id =
        Ev.model_facing_id_of_json
          (J.obj
             [ ("salt", J.some (J.String "item"));
               ("ordinal", J.some (J.int64 7L));
               ("value", J.some (J.int64 42L)) ])
      in
      match model_id with
      | None -> false
      | Some model_id ->
          let id = Ev.response_item_id_generated "msg" model_id in
          let stored = Ev.response_item_id_to_json id in
          J.to_string stored
          = "{\"id\":\"msg_item042\",\"id_allocation\":{\"prefix\":\"msg\",\"salt\":\"item\",\"ordinal\":7,\"value\":42}}"
          &&
          let stored2 =
            J.obj
              [ ("id", J.some (J.String "msg_item042_2"));
                ( "id_allocation",
                  J.some
                    (J.obj
                       [ ("prefix", J.some (J.String "msg"));
                         ("salt", J.some (J.String "item"));
                         ("ordinal", J.some (J.int64 7L));
                         ("value", J.some (J.int64 42L));
                         ("suffix", J.some (J.String "_2")) ]) ) ]
          in
          (match Ev.response_item_id_of_json stored2 with
           | None -> false
           | Some id2 ->
               Ev.response_item_id_as_str id2 = "msg_item042_2"
               && Ev.response_item_id_to_json id2 = stored2
               &&
               let raw_object_id =
                 J.obj
                   [ ("type", J.some (J.String "message"));
                     ("role", J.some (J.String "assistant"));
                     ("content", J.some (J.Array []));
                     ("id", J.some stored2) ]
               in
               is_error (Models.response_item_of_json raw_object_id)
               &&
               let raw_string_id =
                 J.obj
                   [ ("type", J.some (J.String "message"));
                     ("role", J.some (J.String "assistant"));
                     ("content", J.some (J.Array []));
                     ("id", J.some (J.String "msg_item042_2")) ]
               in
               (match Models.response_item_of_json raw_string_id with
                | Ok (Models.Message { id = Some item_id; _ }) ->
                    item_id = "msg_item042_2"
                    && Ev.response_item_id_allocation
                         (Ev.Item_id_text item_id)
                       = None
                    && J.to_string
                         (Models.response_item_to_json
                            (match
                               Models.response_item_of_json raw_string_id
                             with
                             | Ok item -> item
                             | Error _ -> Models.Message
                                            { encrypted_content = None;
                                              status = None; id = None;
                                              role = ""; content = [];
                                              phase = None;
                                              passthrough = None }))
                       = "{\"type\":\"message\",\"id\":\"msg_item042_2\",\"role\":\"assistant\",\"content\":[]}"
                | _ -> false)) );
    ( "response_item_id recognizes_non_empty_prefix_and_suffix",
      List.for_all
        (fun (value, expected) ->
          match Ev.response_item_id_of_json (J.String value) with
          | Some id -> Ev.response_item_id_is_prefixed id = expected
          | None -> false)
        [ ("msg_test", true); ("legacy-id", false); ("", false);
          ("_test", false); ("msg_", false) ] );
  ]

(* ---- exec_output_tests.rs: the two cases only partially
   pinned in the selfcheck (pure Latin-1, smart-vs-lossy) ---- *)

let exec_output_checks =
  [
    ( "exec_output test_pure_latin1_shell_output",
      Aux.bytes_to_string_smart "caf\xE9" = "caf\xC3\xA9" );
    ( "exec_output test_smart_decoding_improves_over_lossy_utf8",
      let bytes = "\x93\x94 test \x96 dash" in
      let lossy = J.utf8_lossy bytes in
      let contains_replacement =
        let needle = "\xEF\xBF\xBD" in
        let rec go i =
          i + 3 <= String.length lossy
          && (String.sub lossy i 3 = needle || go (i + 1))
        in
        go 0
      in
      contains_replacement
      && Aux.bytes_to_string_smart bytes
         = "\xE2\x80\x9C\xE2\x80\x9D test \xE2\x80\x93 dash" );
  ]

(* ---- Negative probes: near-miss rejections around the
   transcribed surfaces (resident; not upstream cases) ---- *)

let negative_probe_checks =
  [
    ( "negative agent_path join reserved root segment",
      Aux.agent_path_join Aux.agent_path_root "root"
      = Error "agent_name `root` is reserved" );
    ( "negative agent_path join empty and slash names",
      is_error (Aux.agent_path_join Aux.agent_path_root "")
      && is_error (Aux.agent_path_join Aux.agent_path_root "a/b")
      && is_error (Aux.agent_path_join Aux.agent_path_root ".") );
    ( "negative agent_path trailing slash and morpheus child",
      is_error (Aux.agent_path_from_string "/root/")
      && is_error (Aux.agent_path_from_string "/morpheus/worker")
      && is_error (Aux.agent_path_from_string "root/worker")
      && is_error (Aux.agent_path_resolve Aux.agent_path_root "")
      && is_error (Aux.agent_path_resolve Aux.agent_path_root "worker/") );
    ( "negative config_types unknown wire values rejected",
      is_error (Cfg.mode_kind_of_string "pair-programming")
      && is_error (Cfg.approvals_reviewer_of_string "guardian")
      && is_error (Cfg.web_search_mode_of_string "cached_live")
      && is_error (Cfg.profile_v2_name_of_string "a/b")
      && is_error (Cfg.profile_v2_name_of_string "a.b")
      && is_error (Cfg.profile_v2_name_of_string "a b") );
    ( "negative plan unknown wire collapses, aliases stay auth-side",
      Plan.account_plan_type_of_wire "hc" = Plan.Account_unknown
      && Plan.account_plan_type_of_wire "education" = Plan.Account_unknown
      && Plan.account_plan_type_of_wire "mystery-tier"
         = Plan.Account_unknown
      && Plan.auth_plan_type_of_wire "HC"
         = Plan.Auth_plan_unknown "HC"
      && Plan.auth_plan_type_from_raw_value "HC"
         = Plan.Auth_plan_known Plan.Known_enterprise );
    ( "negative ids malformed uuid rejected, nil parses",
      is_error (Ids.Thread_id.from_string "not-a-uuid")
      && is_error (Ids.Session_id.from_string "")
      && Ids.Thread_id.from_string Ids.nil_uuid = Ok Ids.nil_uuid );
    ( "negative response_item_id malformed structured forms rejected",
      Ev.response_item_id_of_json (J.Number "7") = None
      && Ev.response_item_id_of_json
           (J.obj [ ("id", J.some (J.String "msg_item042")) ])
         = None
      && Ev.response_item_id_of_json
           (J.obj
              [ ("id", J.some (J.String "msg_item042"));
                ( "id_allocation",
                  J.some
                    (J.obj [ ("salt", J.some (J.String "item")) ]) ) ])
         = None );
  ]

let transcribed_case_count =
  List.length agent_path_checks + List.length config_types_checks
  + List.length plan_checks + List.length id_checks
  + List.length response_item_id_checks
  + List.length exec_output_checks

let checks =
  agent_path_checks @ config_types_checks @ plan_checks @ id_checks
  @ response_item_id_checks @ exec_output_checks
  @ negative_probe_checks

let check_count = List.length checks
