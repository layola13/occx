(* Shallow-pin deepening round (2026-12-24), protocol line:
   executable semantic 1:1 pins for the model byte surface --
   every upstream unit test in protocol/src/models.rs (63) and
   protocol/src/openai_models.rs (42) that the completeness
   round only registered as Registered_semantics. Each check
   is named by its upstream test fn and transcribes that
   test's assertion semantics against the production bodies
   (Codex_models, Codex_openai_models,
   Codex_response_item_content_projection,
   Codex_executed_tool_calls_metadata,
   Codex_permissions_policy_queries,
   Codex_permissions_instructions_composition,
   Codex_model_catalog_precision). Byte-surface pins compare
   exact serialized text where upstream pins field order /
   skip_serializing_if / null-vs-absent; value pins compare
   canonical JSON (object keys sorted) where upstream compares
   serde_json::Value. Deviations found by these pins were
   fixed in the production bodies, not in the pins:
   DEFAULT_IMAGE_DETAIL high (was auto), PermissionProfile
   legacy rollout deserialize, NonZeroUsize glob depth
   rejection, from_runtime_permissions enforcement semantics,
   ModelMessages-tree null fields, request_permissions_tool
   alias, intelligent_ui_instructions DefaultOnError,
   unknown tool_mode omission, malformed retirement_at
   omission, legacy base_instructions always emitted,
   ModelInfo upstream field order and non-skipped bools. *)

module J = Codex_json
module Models = Codex_models
module Openai = Codex_openai_models
module Cfg = Codex_config_types
module Proj = Codex_response_item_content_projection
module Mcp = Codex_executed_tool_calls_metadata
module Prec = Codex_model_catalog_precision
module Policy = Codex_permissions_policy_queries
module Comp = Codex_permissions_instructions_composition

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

let item_of s =
  match Models.response_item_of_json (parse s) with
  | Ok item -> item
  | Error e -> failwith ("response_item_of_json: " ^ e)

let item_bytes s = bytes (Models.response_item_to_json (item_of s))

let msg_item ?(passthrough = None) () =
  Models.Message
    { encrypted_content = None;
      status = None;
      id = None;
      role = "user";
      content = [ Models.Input_text { text = "hello" } ];
      phase = None;
      passthrough }

let passthrough_turn turn_id =
  Some { Models.passthrough_default with pt_turn_id = Some turn_id }

let ctr content structured is_error =
  { Proj.ctr_content = content;
    ctr_structured_content = structured;
    ctr_is_error = is_error;
    ctr_meta = None }

let fco_text text = Models.Fco_input_text { text }

let fco_image url detail =
  Models.Fco_input_image { image = Models.Image_inline url; detail }

let payload_items payload =
  match payload.Models.body with
  | Models.Fco_content_items items -> Some items
  | Models.Fco_text _ -> None

let probe = Policy.host_metadata_probe

(* ---------- models.rs ---------- *)

let models_checks =
  [
    ( "base_instructions_preserve_provenance_and_accept_legacy_rollouts",
      let legacy =
        Models.base_instructions_of_json (parse {|{"text":"legacy instructions"}|})
      in
      legacy = Ok { Models.text = "legacy instructions"; provenance = None }
      && List.for_all
           (fun provenance ->
             let bi =
               { Models.text = "persisted instructions";
                 provenance = Some provenance }
             in
             Models.base_instructions_of_json (Models.base_instructions_to_json bi)
             = Ok bi)
           [ Models.Provenance_custom;
             Models.Provenance_model { model = "gpt-5.2" } ]
      && bytes
           (Models.base_instructions_to_json
              { Models.text = "t"; provenance = None })
         = {|{"text":"t"}|} );
    ( "plaintext_agent_message_content_rejects_mixed_encrypted_content",
      Models.plaintext_agent_message_content
        [ Models.Agent_input_text { text = "Message Type: MESSAGE\nPayload:\n" };
          Models.Agent_encrypted_content { encrypted_content = "encrypted-payload" } ]
      = None );
    ( "response_input_message_conversion_preserves_phase",
      List.for_all
        (fun phase ->
          let input =
            Proj.Input_message
              { role = "assistant";
                content =
                  [ Models.Output_text
                      { text = "answer text"; annotations = None; logprobs = None } ];
                phase }
          in
          let wire = Proj.response_input_item_to_json input in
          match Proj.response_input_item_of_json wire with
          | Error _ -> false
          | Ok restored ->
              let item = Proj.response_item_of_response_input_item restored in
              let expected =
                Models.Message
                  { encrypted_content = None;
                    status = None;
                    id = None;
                    role = "assistant";
                    content =
                      [ Models.Output_text
                          { text = "answer text";
                            annotations = None;
                            logprobs = None } ];
                    phase;
                    passthrough = None }
              in
              item = expected
              && Models.response_item_of_json (Models.response_item_to_json item)
                 = Ok expected)
        [ None;
          Some Models.Phase_commentary;
          Some Models.Phase_partial_answer;
          Some Models.Phase_final_answer ] );
    ( "response_item_passthrough_metadata_round_trips_and_stamps_turn_ids",
      let item = msg_item ~passthrough:(passthrough_turn "turn-1") () in
      let round_trip = item_of (bytes (Models.response_item_to_json item)) in
      let unknown =
        item_of
          {|{"type":"message","role":"user","content":[{"type":"input_text","text":"hello"}],"internal_chat_message_metadata_passthrough":{"turn_id":"turn-1","other":"ignored"}}|}
      in
      let with_calls =
        Proj.map_passthrough item (function
          | Some p ->
              Some
                { p with
                  Models.pt_executed_tool_calls =
                    Some
                      [ { Models.call_name = "test_tool";
                          call_arguments =
                            Models.Args_raw (parse {|{"value":1}|});
                          tool_result_sources = None;
                          tool_result_metadata = None } ] }
          | None -> None)
      in
      let serialized = Models.response_item_to_json with_calls in
      let executed =
        match J.find "internal_chat_message_metadata_passthrough" serialized with
        | Some p -> J.find "executed_tool_calls" p
        | None -> None
      in
      let deserialized = item_of (bytes serialized) in
      let cleared =
        Proj.set_turn_id_if_missing
          (Proj.map_passthrough with_calls (function
             | Some p -> Some { p with Models.pt_executed_tool_calls = None }
             | None -> None))
          "turn-2"
      in
      let empty_turn =
        Proj.set_turn_id_if_missing
          (msg_item ~passthrough:(passthrough_turn "") ())
          "turn-1"
      in
      let stamped =
        let i = msg_item () in
        let i = Proj.set_create_time_if_missing i "123" in
        let i = Proj.set_turn_id_if_missing i "" in
        let i = Proj.set_turn_id_if_missing i "turn-1" in
        Proj.set_create_time_if_missing i "456"
      in
      let other =
        Proj.set_turn_id_if_missing (Models.Other_item (parse {|{"type":"x"}|}))
          "turn-1"
      in
      round_trip = item && unknown = item
      && executed = Some (parse {|[{"name":"test_tool","arguments":{"value":1}}]|})
      && Proj.turn_id deserialized = Some "turn-1"
      && (match Proj.internal_chat_message_metadata_passthrough deserialized with
          | Some p -> p.Models.pt_executed_tool_calls = None
          | None -> false)
      && Proj.turn_id cleared = Some "turn-1"
      && Proj.turn_id empty_turn = Some "turn-1"
      && Proj.internal_chat_message_metadata_passthrough stamped
         = Some
             { Models.passthrough_default with
               pt_turn_id = Some "turn-1";
               pt_create_time = Some "123" }
      && Proj.turn_id other = None );
    ( "response_item_id_getter_and_setter",
      let item = msg_item () in
      let with_id = Proj.set_id item (Some "msg_test") in
      let additional =
        Models.Additional_tools { id = None; role = "developer"; tools = [] }
      in
      Proj.id item = None
      && Proj.id with_id = Some "msg_test"
      && Proj.id (Proj.set_id with_id None) = None
      && Proj.id (Proj.set_id additional (Some "at_test")) = Some "at_test" );
    ( "image_detail_roundtrips_all_wire_values",
      Models.image_detail_of_string "auto" = Some Models.Detail_auto
      && Models.image_detail_of_string "low" = Some Models.Detail_low
      && Models.image_detail_to_string Models.Detail_auto = "auto"
      && Models.image_detail_to_string Models.Detail_low = "low"
      && Models.content_item_of_json
           (parse
              {|{"type":"input_image","image_url":"data:image/png;base64,abc","detail":"auto"}|})
         = Ok
             (Models.Input_image
                { image = Models.Image_inline "data:image/png;base64,abc";
                  detail = Some Models.Detail_auto }) );
    ( "sandbox_permissions_helpers_match_documented_semantics",
      List.for_all
        (fun (perm, escalated, override_, additional) ->
          Policy.requires_escalated_permissions perm = escalated
          && Policy.requests_sandbox_override perm = override_
          && Policy.uses_additional_permissions perm = additional)
        [ (Policy.Use_default, false, false, false);
          (Policy.Require_escalated, true, true, false);
          (Policy.With_additional_permissions, false, true, true) ] );
    ( "convert_mcp_content_to_items_preserves_data_urls",
      Mcp.convert_mcp_content_to_items
        [ parse
            {|{"type":"image","data":"data:image/png;base64,Zm9v","mimeType":"image/png"}|} ]
      = [ Mcp.Fco_input_image
            { image_url = "data:image/png;base64,Zm9v"; detail = Some "high" } ] );
    ( "response_item_parses_image_generation_call",
      item_of
        {|{"id":"ig_123","type":"image_generation_call","status":"completed","revised_prompt":"A small blue square","result":"Zm9v"}|}
      = Models.Image_generation_call
          { encrypted_content = None;
            id = Some "ig_123";
            status = "completed";
            revised_prompt = Some "A small blue square";
            result = "Zm9v";
            passthrough = None } );
    ( "response_item_parses_image_generation_call_without_revised_prompt",
      item_of
        {|{"id":"ig_123","type":"image_generation_call","status":"completed","result":"Zm9v"}|}
      = Models.Image_generation_call
          { encrypted_content = None;
            id = Some "ig_123";
            status = "completed";
            revised_prompt = None;
            result = "Zm9v";
            passthrough = None } );
    ( "additional_permission_profile_is_empty_when_all_fields_are_none",
      Models.additional_profile_is_empty Models.additional_profile_empty );
    ( "additional_permission_profile_is_not_empty_when_field_is_present_but_nested_empty",
      not
        (Models.additional_profile_is_empty
           { Models.add_network = Some { Models.net_enabled = None };
             add_file_system = None }) );
    ( "permission_profile_round_trip_preserves_glob_scan_max_depth",
      let policy =
        { (Models.fs_policy_restricted
             [ Models.fs_entry (Models.Fs_glob_pattern "**/*.env") Models.Access_deny ])
          with
          Models.glob_scan_max_depth = Some 2 }
      in
      let profile =
        Models.permission_profile_from_runtime_permissions policy
          Models.Network_restricted
      in
      Policy.profile_file_system_policy profile = policy );
    ( "permission_profile_round_trip_preserves_ambiguous_native_denies",
      let policy =
        Models.fs_policy_restricted
          [ Models.fs_entry (Models.Fs_special Models.Special_root)
              Models.Access_read;
            Models.fs_entry (Models.Fs_path "/C:/secret") Models.Access_deny ]
      in
      let profile =
        Models.permission_profile_from_runtime_permissions policy
          Models.Network_restricted
      in
      Models.permission_profile_of_json (Models.permission_profile_to_json profile)
      = Ok profile );
    ( "permission_profile_deserializes_legacy_rollout_shape",
      Models.permission_profile_of_json
        (parse
           {|{"network":{"enabled":true},"file_system":{"entries":[{"path":{"type":"special","value":{"kind":"root"}},"access":"write"}],"glob_scan_max_depth":2}}|})
      = Ok
          (Models.Permission_managed
             { file_system =
                 Models.Managed_restricted
                   { entries =
                       [ Models.fs_entry
                           (Models.Fs_special Models.Special_root)
                           Models.Access_write ];
                     glob_scan_max_depth = Some 2 };
               network = Models.Network_enabled }) );
    ( "permission_profile_presets_match_legacy_defaults",
      Policy.profile_to_legacy_sandbox_policy
        (Models.permission_profile_read_only ()) "/tmp"
      = Ok (Cfg.Read_only { network_access = false })
      && Policy.profile_to_legacy_sandbox_policy
           (Policy.profile_workspace_write probe [] Models.Network_restricted
              false false)
           "/tmp"
         = Ok
             (Cfg.Workspace_write
                { writable_roots = [];
                  network_access = false;
                  exclude_tmpdir_env_var = false;
                  exclude_slash_tmp = false }) );
    ( "permission_profile_round_trip_preserves_disabled_sandbox",
      let profile =
        Policy.profile_from_legacy_sandbox_policy_for_cwd probe
          Cfg.Danger_full_access "/tmp"
      in
      profile = Models.Permission_disabled
      && Policy.profile_to_legacy_sandbox_policy profile "/tmp"
         = Ok Cfg.Danger_full_access
      && Policy.to_runtime_permissions profile
         = (Models.fs_policy_unrestricted, Models.Network_enabled) );
    ( "disabled_permission_profile_ignores_runtime_network_policy",
      Models.permission_profile_from_runtime_permissions_with_enforcement
        Models.Enforce_disabled Models.fs_policy_unrestricted
        Models.Network_restricted
      = Models.Permission_disabled );
    ( "permission_profile_from_runtime_permissions_preserves_external_sandbox",
      let profile =
        Models.permission_profile_from_runtime_permissions
          Models.fs_policy_external Models.Network_restricted
      in
      profile
      = Models.Permission_external { network = Models.Network_restricted }
      && Models.permission_profile_from_runtime_permissions_with_enforcement
           Models.Enforce_managed Models.fs_policy_external
           Models.Network_restricted
         = profile );
    ( "permission_profile_from_runtime_permissions_preserves_unrestricted_managed_network",
      let profile =
        Models.permission_profile_from_runtime_permissions_with_enforcement
          Models.Enforce_external Models.fs_policy_unrestricted
          Models.Network_restricted
      in
      profile
      = Models.Permission_managed
          { file_system = Models.Managed_unrestricted;
            network = Models.Network_restricted }
      && Policy.to_runtime_permissions profile
         = (Models.fs_policy_unrestricted, Models.Network_restricted)
      (* plain from_runtime is Managed enforcement: unrestricted +
         enabled does not collapse to Disabled *)
      && Models.permission_profile_from_runtime_permissions
           Models.fs_policy_unrestricted Models.Network_enabled
         = Models.Permission_managed
             { file_system = Models.Managed_unrestricted;
               network = Models.Network_enabled } );
    ( "permission_profile_round_trip_preserves_external_sandbox",
      let sandbox =
        Cfg.External_sandbox { network_access = Cfg.Network_restricted }
      in
      let profile =
        Policy.profile_from_legacy_sandbox_policy_for_cwd probe sandbox "/tmp"
      in
      profile
      = Models.Permission_external { network = Models.Network_restricted }
      && Policy.profile_to_legacy_sandbox_policy profile "/tmp" = Ok sandbox
      && Policy.to_runtime_permissions profile
         = (Models.fs_policy_external, Models.Network_restricted) );
    ( "file_system_permissions_with_glob_scan_depth_uses_canonical_json",
      let perms =
        { Models.fsp_entries =
            [ Models.fs_entry (Models.Fs_path "/tmp/allowed") Models.Access_read ];
          fsp_glob_scan_max_depth = Some 2 }
      in
      let serialized = Models.fsp_to_json perms in
      J.find "read" serialized = None
      && J.find "write" serialized = None
      && J.find "glob_scan_max_depth" serialized = Some (J.int 2)
      && J.find "entries" serialized <> None
      && Models.fsp_of_json serialized = Ok perms );
    ( "file_system_permissions_rejects_zero_glob_scan_depth",
      match
        Models.fsp_of_json (parse {|{"entries":[],"glob_scan_max_depth":0}|})
      with
      | Error _ -> true
      | Ok _ -> false );
  ]

let models_checks_2 =
  [
    ( "convert_mcp_content_to_items_builds_data_urls_when_missing_prefix",
      Mcp.convert_mcp_content_to_items
        [ parse {|{"type":"image","data":"Zm9v","mimeType":"image/png"}|} ]
      = [ Mcp.Fco_input_image
            { image_url = "data:image/png;base64,Zm9v"; detail = Some "high" } ] );
    ( "tool_audio_references_round_trip_in_the_responses_wire_shape",
      List.for_all
        (fun wire ->
          match Models.fco_item_of_json (parse wire) with
          | Ok item -> eq_str (Models.fco_item_to_json item) wire
          | Error _ -> false)
        [ {|{"type":"input_audio","audio_url":"data:audio/wav;base64,QQ=="}|};
          {|{"type":"input_audio","file_id":"file-clip"}|} ] );
    ( "convert_mcp_audio_content_builds_data_urls_and_preserves_existing_data_urls",
      Mcp.convert_mcp_content_to_items
        [ parse
            {|{"type":"audio","data":"Zm9v","mimeType":"audio/wav","_meta":{"source":"microphone"}}|};
          parse
            {|{"type":"audio","data":"data:audio/ogg;base64,YmFy","mimeType":"audio/ogg"}|} ]
      = [ Mcp.Fco_input_audio "data:audio/wav;base64,Zm9v";
          Mcp.Fco_input_audio "data:audio/ogg;base64,YmFy" ] );
    ( "convert_mcp_content_to_items_converts_text_without_media",
      Mcp.convert_mcp_content_to_items
        [ parse {|{"type":"text","text":"hello"}|} ]
      = [ Mcp.Fco_input_text "hello" ] );
    ( "function_call_output_content_items_to_text_joins_text_segments",
      Models.fco_content_items_to_text
        [ fco_text "line 1";
          fco_image "data:image/png;base64,AAA" (Some Models.Detail_high);
          fco_text "line 2" ]
      = Some "line 1\nline 2" );
    ( "function_call_output_content_items_to_text_ignores_blank_text_and_media",
      Models.fco_content_items_to_text
        [ fco_text "   ";
          fco_image "data:image/png;base64,AAA" (Some Models.Detail_high);
          Models.Fco_input_audio
            { audio = Models.Audio_inline "data:audio/wav;base64,AAA" };
          Models.Fco_encrypted_content { encrypted_content = "enc_opaque" } ]
      = None );
    ( "function_call_output_body_to_text_returns_plain_text_content",
      Models.fco_body_to_text (Models.Fco_text "ok") = Some "ok" );
    ( "function_call_output_body_to_text_uses_content_item_fallback",
      Models.fco_body_to_text
        (Models.Fco_content_items
           [ fco_text "line 1";
             fco_image "data:image/png;base64,AAA" (Some Models.Detail_high) ])
      = Some "line 1" );
    ( "function_call_deserializes_optional_namespace",
      item_of
        {|{"type":"function_call","name":"mcp__codex_apps__gmail_get_recent_emails","namespace":"mcp__codex_apps__gmail","arguments":"{\"top_k\":5}","call_id":"call-1"}|}
      = Models.Function_call
          { encrypted_content = None;
            status = None;
            id = None;
            name = "mcp__codex_apps__gmail_get_recent_emails";
            namespace = Some "mcp__codex_apps__gmail";
            arguments = {|{"top_k":5}|};
            encrypted_function_args = None;
            call_id = "call-1";
            passthrough = None } );
    ( "paired_function_call_output_preserves_existing_wire_shape",
      let wire =
        {|{"type":"function_call_output","call_id":"call-1","output":"done"}|}
      in
      item_of wire
      = Models.Function_call_output
          { id = None;
            call_id = Some "call-1";
            name = None;
            namespace = None;
            output = Models.fco_from_text "done";
            passthrough = None }
      && eq_str (Models.response_item_to_json (item_of wire)) wire );
    ( "named_unpaired_function_call_output_round_trips_without_call_id",
      let wire =
        {|{"type":"function_call_output","name":"notifications","namespace":"slack","output":"Alice mentioned you."}|}
      in
      item_of wire
      = Models.Function_call_output
          { id = None;
            call_id = None;
            name = Some "notifications";
            namespace = Some "slack";
            output = Models.fco_from_text "Alice mentioned you.";
            passthrough = None }
      && eq_str (Models.response_item_to_json (item_of wire)) wire );
    ( "function_call_preserves_empty_encrypted_function_args",
      let wire =
        {|{"type":"function_call","name":"spawn_agent","namespace":"collaboration","arguments":"{\"message\":\"hello\",\"task_name\":\"worker\"}","encrypted_function_args":[],"call_id":"call-1"}|}
      in
      eq_str (Models.response_item_to_json (item_of wire)) wire );
    ( "render_command_prefix_list_sorts_by_len_then_total_len_then_alphabetical",
      Comp.format_allow_prefixes
        [ [ "b"; "zz" ]; [ "aa" ]; [ "b" ]; [ "a"; "b"; "c" ]; [ "a" ];
          [ "b"; "a" ] ]
      = Some
          "- [\"a\"]\n- [\"b\"]\n- [\"aa\"]\n- [\"b\", \"a\"]\n- [\"b\", \"zz\"]\n\
           - [\"a\", \"b\", \"c\"]" );
    ( "render_command_prefix_list_limits_output_to_max_prefixes",
      let prefixes =
        List.init (Comp.max_rendered_prefixes + 5) (fun i ->
            [ Printf.sprintf "%03d" i ])
      in
      match Comp.format_allow_prefixes prefixes with
      | Some output ->
          let marker = Comp.truncated_prefixes_marker in
          String.length output >= String.length marker
          && String.sub output
               (String.length output - String.length marker)
               (String.length marker)
             = marker
          && List.length (String.split_on_char '\n' output)
             = Comp.max_rendered_prefixes + 1
          (* upstream lines().count() = MAX_RENDERED_PREFIXES + 1 *)
      | None -> false );
    ( "format_allow_prefixes_limits_output",
      let prefixes =
        List.init 200 (fun i ->
            [ Printf.sprintf "tool-%03d" i; String.make 500 'x' ])
      in
      match Comp.format_allow_prefixes prefixes with
      | Some output ->
          String.length output
          <= Comp.max_allow_prefix_text_bytes
             + String.length Comp.truncated_prefixes_marker
      | None -> false );
    ( "serializes_success_as_plain_string",
      let json =
        Proj.response_input_item_to_json
          (Proj.Input_function_call_output
             { call_id = "call1"; output = Models.fco_from_text "ok" })
      in
      J.find "output" json = Some (J.String "ok") );
    ( "serializes_failure_as_string",
      let json =
        Proj.response_input_item_to_json
          (Proj.Input_function_call_output
             { call_id = "call1";
               output =
                 { Models.body = Models.Fco_text "bad"; success = Some false } })
      in
      J.find "output" json = Some (J.String "bad") );
    ( "converts_unstructured_mcp_content_to_items",
      let content =
        [ parse {|{"type":"text","text":"caption"}|};
          parse {|{"type":"resource_link","uri":"file:///notes.txt","name":"notes"}|};
          parse {|{"type":"audio","mimeType":"audio/wav"}|} ]
      in
      let result = ctr content (Some J.Null) (Some false) in
      Proj.as_function_call_output_payload result Proj.Prefer_structured
      = { Models.body =
            Models.Fco_content_items
              [ fco_text "caption";
                fco_text (bytes (List.nth content 1));
                fco_text (bytes (List.nth content 2)) ];
          success = Some true } );
    ( "preserves_structured_and_unstructured_mcp_content",
      let result =
        ctr
          [ parse {|{"type":"text","text":"{\"changed\":true}"}|};
            parse {|{"type":"image","data":"before","mimeType":"image/png"}|};
            parse {|{"type":"text","text":"The page changed"}|};
            parse {|{"type":"image","data":"after","mimeType":"image/png"}|};
            parse {|{"type":"text","text":"{ \"changed\": true }"}|};
            parse {|{"type":"audio","data":"clip","mimeType":"audio/wav"}|} ]
          (Some (parse {|{"changed":true}|}))
          (Some false)
      in
      Proj.as_function_call_output_payload result Proj.Prefer_structured
      = { Models.body = Models.Fco_text {|{"changed":true}|};
          success = Some true }
      && Proj.as_function_call_output_payload result Proj.Preserve_both
         = { Models.body =
               Models.Fco_content_items
                 [ fco_text {|{"changed":true}|};
                   fco_image "data:image/png;base64,before"
                     (Some Models.Detail_high);
                   fco_text "The page changed";
                   fco_image "data:image/png;base64,after"
                     (Some Models.Detail_high);
                   Models.Fco_input_audio
                     { audio = Models.Audio_inline "data:audio/wav;base64,clip" } ];
             success = Some true } );
    ( "equivalent_mcp_json_fallbacks_leave_a_text_payload",
      let structured = parse {|{"a":1,"b":[true]}|} in
      let result =
        ctr
          [ parse {|{"type":"text","text":"{\"a\":1,\"b\":[true]}"}|};
            parse {|{"type":"text","text":"{ \"b\": [true], \"a\": 1.0 }"}|} ]
          (Some structured) None
      in
      Proj.as_function_call_output_payload result Proj.Preserve_both
      = { Models.body = Models.Fco_text (bytes structured);
          success = Some true } );
    ( "mixed_mcp_output_keeps_distinct_or_annotated_text_and_errors",
      let copy = {|{"n":1}|} in
      List.for_all
        (fun (block, is_error) ->
          let text = Option.value (J.opt_string block "text") ~default:"" in
          let result =
            ctr [ block ] (Some (parse {|{"n":1}|})) (Some is_error)
          in
          Proj.as_function_call_output_payload result Proj.Preserve_both
          = { Models.body =
                Models.Fco_content_items [ fco_text copy; fco_text text ];
              success = Some (not is_error) })
        [ (parse {|{"type":"text","text":"{\"n\":2}"}|}, false);
          (parse {|{"type":"text","text":"{\"n\":1.00000000000000001}"}|}, false);
          (parse {|{"type":"text","text":"{\"n\":2,\"n\":1}"}|}, false);
          (parse {|{"type":"text","text":"{\"n\":1} notes"}|}, false);
          (parse {|{"type":"text","text":"{\"n\":1}","annotations":{}}|}, false);
          (parse {|{"type":"text","text":"{\"n\":1}","_meta":{}}|}, false);
          (parse {|{"type":"text","text":"{\"n\":1}"}|}, true) ] );
    ( "serializes_image_outputs_as_array",
      let payload =
        Proj.into_function_call_output_payload
          (ctr
             [ parse {|{"type":"text","text":"caption"}|};
               parse {|{"type":"image","data":"BASE64","mimeType":"image/png"}|} ]
             None (Some false))
      in
      payload.Models.success = Some true
      && payload_items payload
         = Some
             [ fco_text "caption";
               fco_image "data:image/png;base64,BASE64"
                 (Some Models.Detail_high) ]
      && (match
            J.find "output"
              (Proj.response_input_item_to_json
                 (Proj.Input_function_call_output
                    { call_id = "call1"; output = payload }))
          with
          | Some (J.Array _) -> true
          | _ -> false) );
    ( "serializes_audio_outputs_as_array",
      let payload =
        Proj.into_function_call_output_payload
          (ctr
             [ parse {|{"type":"text","text":"caption"}|};
               parse {|{"type":"audio","data":"BASE64","mimeType":"audio/wav"}|} ]
             None (Some false))
      in
      payload
      = { Models.body =
            Models.Fco_content_items
              [ fco_text "caption";
                Models.Fco_input_audio
                  { audio =
                      Models.Audio_inline "data:audio/wav;base64,BASE64" } ];
          success = Some true }
      && eq_str
           (Proj.response_input_item_to_json
              (Proj.Input_function_call_output
                 { call_id = "call1"; output = payload }))
           {|{"type":"function_call_output","call_id":"call1","output":[{"type":"input_text","text":"caption"},{"type":"input_audio","audio_url":"data:audio/wav;base64,BASE64"}]}|} );
    ( "serializes_custom_tool_image_outputs_as_array",
      let json =
        Proj.response_input_item_to_json
          (Proj.Input_custom_tool_call_output
             { call_id = "call1";
               name = None;
               output =
                 Models.fco_from_content_items
                   [ fco_image "data:image/png;base64,BASE64"
                       (Some Models.Detail_high) ] })
      in
      match J.find "output" json with
      | Some (J.Array _) -> J.find "name" json = None
      | _ -> false );
    ( "serializes_encrypted_function_output_content_as_array",
      let result =
        ctr
          [ parse
              {|{"type":"text","text":"enc_opaque","_meta":{"codex/encryptedContent":true}}|} ]
          (Some (parse {|{"result":"private"}|}))
          (Some false)
      in
      eq_str
        (Proj.response_input_item_to_json
           (Proj.Input_function_call_output
              { call_id = "call1";
                output =
                  Proj.as_function_call_output_payload result Proj.Preserve_both }))
        {|{"type":"function_call_output","call_id":"call1","output":[{"type":"encrypted_content","encrypted_content":"enc_opaque"}]}|} );
    ( "preserves_existing_image_data_urls",
      let urls =
        [ "data:image/png;base64,BASE64"; "DaTa:image/png;base64,BASE64" ]
      in
      let payload =
        Proj.into_function_call_output_payload
          (ctr
             (List.map
                (fun url ->
                  parse
                    (Printf.sprintf
                       {|{"type":"image","data":%s,"mimeType":"image/png"}|}
                       (bytes (J.String url))))
                urls)
             None (Some false))
      in
      payload_items payload
      = Some
          (List.map
             (fun url -> fco_image url (Some Models.Detail_high))
             urls) );
    ( "preserves_original_detail_metadata_on_mcp_images",
      payload_items
        (Proj.into_function_call_output_payload
           (ctr
              [ parse
                  {|{"type":"image","data":"BASE64","mimeType":"image/png","_meta":{"codex/imageDetail":"original"}}|} ]
              None (Some false)))
      = Some
          [ fco_image "data:image/png;base64,BASE64"
              (Some Models.Detail_original) ] );
    ( "preserves_standard_detail_metadata_on_mcp_images",
      payload_items
        (Proj.into_function_call_output_payload
           (ctr
              [ parse
                  {|{"type":"image","data":"BASE64","mimeType":"image/png","_meta":{"codex/imageDetail":"high"}}|} ]
              None (Some false)))
      = Some
          [ fco_image "data:image/png;base64,BASE64" (Some Models.Detail_high) ] );
    ( "deserializes_array_payload_into_items",
      match
        Models.fco_payload_of_json
          (parse
             {|[{"type":"input_text","text":"note"},{"type":"input_image","image_url":"data:image/png;base64,XYZ"}]|})
      with
      | Ok payload ->
          payload.Models.success = None
          && payload.Models.body
             = Models.Fco_content_items
                 [ fco_text "note";
                   fco_image "data:image/png;base64,XYZ" None ]
          && bytes (Models.fco_payload_to_json payload)
             = {|[{"type":"input_text","text":"note"},{"type":"input_image","image_url":"data:image/png;base64,XYZ"}]|}
      | Error _ -> false );
    ( "deserializes_encrypted_array_payload_into_items",
      match
        Models.fco_payload_of_json
          (parse {|[{"type":"encrypted_content","encrypted_content":"enc_opaque"}]|})
      with
      | Ok payload ->
          payload.Models.success = None
          && payload.Models.body
             = Models.Fco_content_items
                 [ Models.Fco_encrypted_content
                     { encrypted_content = "enc_opaque" } ]
          && bytes (Models.fco_payload_to_json payload)
             = {|[{"type":"encrypted_content","encrypted_content":"enc_opaque"}]|}
      | Error _ -> false );
    ( "deserializes_compaction_alias",
      item_of {|{"type":"compaction_summary","encrypted_content":"abc"}|}
      = Models.Compaction
          { id = None; encrypted_content = "abc"; passthrough = None } );
    ( "deserializes_context_compaction",
      item_of {|{"type":"context_compaction","encrypted_content":"abc"}|}
      = Models.Context_compaction
          { id = None; encrypted_content = Some "abc"; passthrough = None } );
    ( "serializes_compaction_trigger_without_payload",
      eq_str (Models.response_item_to_json Models.Compaction_trigger)
        {|{"type":"compaction_trigger"}|} );
    ( "deserializes_compaction_trigger_without_payload",
      item_of {|{"type":"compaction_trigger"}|} = Models.Compaction_trigger );
    ( "deserializes_legacy_ghost_snapshot_as_other",
      match
        item_of
          {|{"type":"ghost_snapshot","ghost_commit":{"id":"ghost-1","parent":null,"preexisting_untracked_files":[],"preexisting_untracked_dirs":[]}}|}
      with
      | Models.Other_item _ -> true
      | _ -> false );
    ( "roundtrips_web_search_call_actions",
      List.for_all
        (fun (wire, id, action, status) ->
          let parsed = item_of wire in
          parsed
          = Models.Web_search_call
              { encrypted_content = None;
                id;
                status;
                action;
                passthrough = None }
          && eq_str (Models.response_item_to_json parsed) wire)
        [ ( {|{"type":"web_search_call","status":"completed","action":{"type":"search","query":"weather seattle","queries":["weather seattle","seattle weather now"]}}|},
            None,
            Some
              (Models.Web_search
                 { query = Some "weather seattle";
                   queries =
                     Some [ "weather seattle"; "seattle weather now" ] }),
            Some "completed" );
          ( {|{"type":"web_search_call","status":"open","action":{"type":"open_page","url":"https://example.com"}}|},
            None,
            Some (Models.Web_open_page { url = Some "https://example.com" }),
            Some "open" );
          ( {|{"type":"web_search_call","status":"in_progress","action":{"type":"find_in_page","url":"https://example.com/docs","pattern":"installation"}}|},
            None,
            Some
              (Models.Web_find_in_page
                 { url = Some "https://example.com/docs";
                   pattern = Some "installation" }),
            Some "in_progress" );
          ( {|{"type":"web_search_call","status":"in_progress","id":"ws_partial"}|},
            Some "ws_partial", None, Some "in_progress" ) ] );
    ( "tool_search_call_roundtrips",
      let wire =
        {|{"type":"tool_search_call","call_id":"search-1","execution":"client","arguments":{"query":"calendar create","limit":1}}|}
      in
      item_of wire
      = Models.Tool_search_call
          { encrypted_content = None;
            id = None;
            call_id = Some "search-1";
            status = None;
            execution = "client";
            arguments = parse {|{"query":"calendar create","limit":1}|};
            passthrough = None }
      && eq_str (Models.response_item_to_json (item_of wire)) wire );
    ( "tool_search_output_roundtrips",
      let tools =
        [ parse
            {|{"type":"function","name":"mcp__codex_apps__calendar_create_event","description":"Create a calendar event.","defer_loading":true,"parameters":{"type":"object","properties":{"title":{"type":"string"}},"required":["title"],"additionalProperties":false}}|} ]
      in
      let input =
        Proj.Input_tool_search_output
          { call_id = "search-1";
            status = "completed";
            execution = "client";
            tools }
      in
      Proj.response_item_of_response_input_item input
      = Models.Tool_search_output
          { id = None;
            call_id = Some "search-1";
            status = "completed";
            execution = "client";
            tools;
            passthrough = None }
      && eq_str (Proj.response_input_item_to_json input)
           {|{"type":"tool_search_output","call_id":"search-1","status":"completed","execution":"client","tools":[{"type":"function","name":"mcp__codex_apps__calendar_create_event","description":"Create a calendar event.","defer_loading":true,"parameters":{"type":"object","properties":{"title":{"type":"string"}},"required":["title"],"additionalProperties":false}}]}|} );
    ( "tool_search_server_items_allow_null_call_id",
      item_of
        {|{"type":"tool_search_call","execution":"server","call_id":null,"status":"completed","arguments":{"paths":["crm"]}}|}
      = Models.Tool_search_call
          { encrypted_content = None;
            id = None;
            call_id = None;
            status = Some "completed";
            execution = "server";
            arguments = parse {|{"paths":["crm"]}|};
            passthrough = None }
      && item_of
           {|{"type":"tool_search_output","execution":"server","call_id":null,"status":"completed","tools":[]}|}
         = Models.Tool_search_output
             { id = None;
               call_id = None;
               status = "completed";
               execution = "server";
               tools = [];
               passthrough = None } );
    ( "local_image_open_tag_preserves_path",
      Proj.local_image_open_tag_text_with_path 1 "/tmp/a&\"<b>.png"
      = "<image name=[Image #1] path=\"/tmp/a&\"<b>.png\">" );
  ]

(* ---------- openai_models.rs ---------- *)

let messages_of s = Openai.model_messages_of_json (parse s)
let messages_bytes m = bytes (Openai.model_messages_to_json m)

let default_messages_bytes =
  {|{"instructions_template":null,"approvals":null,"collaboration_modes":null,"auto_review":null,"permissions":null,"multi_agent":null}|}

let with_template template =
  Some
    { Prec.model_messages_default with
      Openai.instructions_template = template }

let openai_checks =
  [
    ( "legacy_shell_model_metadata_deserializes_as_unified_exec",
      List.for_all
        (fun legacy ->
          Openai.config_shell_tool_type_of_string legacy
          = Openai.Shell_unified_exec)
        [ "default"; "local"; "shell_command" ]
      && Openai.config_shell_tool_type_to_string Openai.Shell_unified_exec
         = "unified_exec" );
    ( "model_messages_deserialize_without_optional_sections",
      messages_of {|{"instructions_template":null,"persistent_instructions":null}|}
      = Prec.model_messages_default
      && messages_bytes Prec.model_messages_default = default_messages_bytes );
    ( "model_messages_share_text_across_fields_and_decodes",
      (* CodexCachedStr interning is a storage property; the byte
         surface is that both decodes carry the identical text. *)
      let text = "Use the same instructions across models.\n" in
      let first =
        messages_of
          (bytes
             (J.obj
                [ ("instructions_template", J.some (J.String text)) ]))
      in
      let second =
        messages_of
          (bytes
             (J.obj
                [ ( "confirmation_policies",
                    J.some
                      (J.obj [ ("browser_use", J.some (J.String text)) ]) ) ]))
      in
      first.Openai.instructions_template = Some text
      && (match second.Openai.confirmation_policies with
          | Some policies -> policies.Openai.browser_use = Some text
          | None -> false) );
    ( "apps_messages_preserve_nullable_and_literal_wire_values",
      List.for_all
        (fun apps ->
          let messages =
            Openai.model_messages_of_json
              (J.obj [ ("apps", J.some apps) ])
          in
          let serialized = Openai.model_messages_to_json messages in
          let expected =
            match apps with
            | J.Null -> parse default_messages_bytes
            | _ ->
                let apps' =
                  match J.find "usage_instructions" apps with
                  | Some (J.String _) -> apps
                  | _ -> parse {|{}|}
                in
                (match parse default_messages_bytes with
                 | J.Object fields ->
                     J.Object (("apps", apps') :: fields)
                 | v -> v)
          in
          eq_json serialized expected)
        [ J.Null;
          parse {|{}|};
          parse {|{"usage_instructions":null}|};
          parse {|{"usage_instructions":""}|};
          parse "{\"usage_instructions\":\" \\r\\n\\t\"}";
          parse "{\"usage_instructions\":\"  {{literal}}\\r\\n\"}";
          J.obj
            [ ( "usage_instructions",
                J.some
                  (J.String
                     (String.concat "" (List.init 501 (fun _ -> "\xc3\xa9")))) )
            ] ] );
    ( "send_user_message_async_description_preserves_missing_null_and_empty_values",
      List.for_all
        (fun (wire, expected_desc, tools_present) ->
          let messages = messages_of wire in
          let serialized = Openai.model_messages_to_json messages in
          let desc =
            match messages.Openai.tools with
            | Some tools -> (
                match tools.Openai.send_user_message_async with
                | Some tool -> tool.Openai.description
                | None -> None)
            | None -> None
          in
          let tools_json = J.find "tools" serialized in
          desc = expected_desc
          && (tools_json <> None) = tools_present
          &&
          match tools_present, expected_desc with
          | true, Some d ->
              (match tools_json with
               | Some t ->
                   J.find "send_user_message_async" t
                   = Some
                       (J.obj [ ("description", J.some (J.String d)) ])
               | None -> false)
          | true, None ->
              (match tools_json with
               | Some t ->
                   J.find "send_user_message_async" t = Some (parse {|{}|})
                   || J.find "send_user_message_async" t = None
               | None -> false)
          | false, _ -> true)
        [ ({|{}|}, None, false);
          ({|{"tools":null}|}, None, false);
          ({|{"tools":{}}|}, None, true);
          ({|{"tools":{"send_user_message_async":null}}|}, None, true);
          ({|{"tools":{"send_user_message_async":{}}}|}, None, true);
          ( {|{"tools":{"send_user_message_async":{"description":null}}}|},
            None, true );
          ( {|{"tools":{"send_user_message_async":{"description":""}}}|},
            Some "", true );
          ( {|{"tools":{"send_user_message_async":{"description":"Catalog description"}}}|},
            Some "Catalog description", true ) ] );
    ( "spawn_agent_messages_preserve_sparse_and_empty_values",
      List.for_all
        (fun (wire, expected) ->
          let tools = Openai.tool_messages_of_json (parse wire) in
          eq_str (Openai.tool_messages_to_json tools) expected
          && Openai.tool_messages_of_json (parse expected) = tools)
        [ ({|{}|}, {|{}|});
          ({|{"multi_agent":null}|}, {|{}|});
          ({|{"multi_agent":{"spawn_agent":null}}|}, {|{"multi_agent":{}}|});
          ( {|{"multi_agent":{"spawn_agent":{"description":null}}}|},
            {|{"multi_agent":{"spawn_agent":{}}}|} );
          ( {|{"multi_agent":{"spawn_agent":{"description":"Catalog spawn"}}}|},
            {|{"multi_agent":{"spawn_agent":{"description":"Catalog spawn"}}}|} );
          ( {|{"multi_agent":{"spawn_agent":{"description":""}}}|},
            {|{"multi_agent":{"spawn_agent":{"description":""}}}|} ) ] );
    ( "approval_messages_preserve_missing_and_empty_values",
      let messages =
        messages_of
          {|{"instructions_template":null,"approvals":{"on_request":"","never":"","request_permissions":"","auto_review_suffix":null}}|}
      in
      (match messages.Openai.approvals with
       | Some a ->
           a.Openai.on_request = Some ""
           && a.Openai.request_permissions = Some ""
           && a.Openai.on_request_auto_review = None
           && a.Openai.never = Some ""
           && a.Openai.unless_trusted = None
           && a.Openai.granular = None
       | None -> false)
      && List.for_all
           (fun field ->
             List.for_all
               (fun heading ->
                 let approvals =
                   Openai.approval_messages_of_json
                     (J.obj [ (field, J.some heading) ])
                 in
                 let expected =
                   match heading with
                   | J.Null ->
                       {|{"on_request":null,"on_request_auto_review":null,"never":null,"unless_trusted":null}|}
                   | J.String h ->
                       Printf.sprintf
                         {|{"on_request":null,"on_request_auto_review":null,"never":null,"unless_trusted":null,"request_permissions":%s}|}
                         (bytes (J.String h))
                   | _ -> ""
                 in
                 bytes (Openai.approval_messages_to_json approvals) = expected)
               [ J.Null; J.String ""; J.String "Permission requests" ])
           [ "request_permissions"; "request_permissions_tool" ]
      && List.for_all
           (fun (granular, expected_granular) ->
             let messages =
               Openai.model_messages_of_json
                 (J.obj
                    [ ( "approvals",
                        J.some
                          (J.obj
                             [ ("on_request", J.some (J.String "existing override"));
                               ("granular", J.some granular) ]) ) ])
             in
             match messages.Openai.approvals with
             | Some a ->
                 let roundtrip = Openai.approval_messages_to_json a in
                 let expected =
                   match expected_granular with
                   | None ->
                       parse
                         {|{"on_request":"existing override","on_request_auto_review":null,"never":null,"unless_trusted":null}|}
                   | Some g ->
                       (match
                          parse
                            {|{"on_request":"existing override","on_request_auto_review":null,"never":null,"unless_trusted":null}|}
                        with
                        | J.Object fields ->
                            J.Object (fields @ [ ("granular", g) ])
                        | v -> v)
                 in
                 eq_json roundtrip expected
             | None -> false)
           [ (J.Null, None);
             (parse {|{}|}, Some (parse {|{}|}));
             ( parse
                 {|{"intro":null,"prompted_categories":null,"rejected_categories":null}|},
               Some (parse {|{}|}) );
             (parse {|{"intro":""}|}, Some (parse {|{"intro":""}|}));
             ( parse
                 {|{"intro":"Catalog: {{ policy }}","prompted_categories":"Allowed: {{ categories }}","rejected_categories":"Denied: {{ categories }}"}|},
               Some
                 (parse
                    {|{"intro":"Catalog: {{ policy }}","prompted_categories":"Allowed: {{ categories }}","rejected_categories":"Denied: {{ categories }}"}|})
             ) ] );
    ( "auto_review_messages_preserve_missing_and_empty_values",
      let missing =
        messages_of
          {|{"instructions_template":null,"auto_review":{"policy":"policy"}}|}
      in
      let empty =
        messages_of
          {|{"instructions_template":null,"auto_review":{"policy":"policy","policy_template":"","node_repl_policy":"","rejection_instructions":"","timeout_instructions":""}}|}
      in
      (match missing.Openai.auto_review with
       | Some a ->
           a.Openai.deny_threshold_basis_points = None
           && a.Openai.policy = Some "policy"
           && a.Openai.policy_template = None
           && a.Openai.node_repl_policy = None
           && a.Openai.rejection_instructions = None
           && a.Openai.timeout_instructions = None
       | None -> false)
      && (match empty.Openai.auto_review with
          | Some a ->
              a.Openai.policy = Some "policy"
              && a.Openai.policy_template = Some ""
              && a.Openai.node_repl_policy = Some ""
              && a.Openai.rejection_instructions = Some ""
              && a.Openai.timeout_instructions = Some ""
          | None -> false) );
    ( "permission_messages_preserve_missing_and_empty_values",
      let messages =
        messages_of
          {|{"instructions_template":null,"permissions":{"workspace_write":""}}|}
      in
      match messages.Openai.permissions with
      | Some p ->
          p.Openai.danger_full_access = None
          && p.Openai.workspace_write = Some ""
          && p.Openai.read_only = None
          && p.Openai.approved_prefixes = None
      | None -> false );
    ( "permission_messages_preserve_sparse_wire_values",
      List.for_all
        (fun wire ->
          let messages =
            Openai.permission_messages_of_json (parse wire)
          in
          let input = parse wire in
          let expected =
            let base =
              [ ("danger_full_access", J.Null);
                ("workspace_write", J.Null);
                ("read_only", J.Null) ]
            in
            let extra =
              List.filter_map
                (fun key ->
                  match J.find key input with
                  | Some (J.String _ as v) -> Some (key, v)
                  | _ -> None)
                [ "approved_command_prefix_saved"; "approved_prefixes";
                  "writable_root"; "writable_roots"; "omitted_paths";
                  "denied_reads" ]
            in
            J.Object (base @ extra)
          in
          eq_json (Openai.permission_messages_to_json messages) expected)
        [ {|{}|};
          {|{"approved_command_prefix_saved":null}|};
          {|{"approved_command_prefix_saved":""}|};
          {|{"approved_command_prefix_saved":"Saved","approved_prefixes":"Allowed: {{ approved_prefixes }}"}|};
          {|{"writable_root":null,"writable_roots":null}|};
          {|{"writable_root":"","writable_roots":"Roots: {{ roots }}."}|};
          {|{"omitted_paths":null,"denied_reads":null}|};
          {|{"omitted_paths":"","denied_reads":"Blocked:\n{{ denied_reads }}"}|} ] );
    ( "multi_agent_messages_preserve_missing_and_empty_values",
      let messages =
        messages_of
          {|{"instructions_template":null,"multi_agent":{"role":{"root":"","subagent":"subagent base"},"mode":{"explicit":"explicit mode","proactive":"","hint_text":""}}}|}
      in
      match messages.Openai.multi_agent with
      | Some m ->
          (match m.Openai.role with
           | Some r ->
               r.Openai.root = Some "" && r.Openai.subagent = Some "subagent base"
           | None -> false)
          && (match m.Openai.mode with
              | Some mode ->
                  mode.Openai.explicit = Some "explicit mode"
                  && mode.Openai.proactive = Some ""
                  && mode.Openai.hint_text = Some ""
              | None -> false)
      | None -> false );
    ( "collaboration_mode_messages_preserve_missing_and_empty_values",
      let messages =
        messages_of
          {|{"instructions_template":"legacy catalog instructions","instructions_variables":{"personality_default":"default","personality_friendly":"friendly","personality_pragmatic":"pragmatic"},"collaboration_modes":{"default":""}}|}
      in
      messages.Openai.instructions_template
      = Some "legacy catalog instructions"
      && (match messages.Openai.collaboration_modes with
          | Some c ->
              c.Openai.initial = None && c.Openai.default = Some ""
              && c.Openai.plan = None
          | None -> false)
      && Openai.model_messages_of_json (Openai.model_messages_to_json messages)
         = messages );
    ( "reasoning_effort_accepts_known_and_custom_values",
      Cfg.reasoning_effort_of_string "high" = Ok Cfg.Effort_high
      && Cfg.reasoning_effort_of_string "max" = Ok Cfg.Effort_max
      && Cfg.reasoning_effort_of_string "ultra" = Ok Cfg.Effort_ultra
      && Cfg.reasoning_effort_of_string "persistent" = Ok Cfg.Effort_persistent
      && Cfg.reasoning_effort_of_string "future"
         = Ok (Cfg.Effort_custom "future")
      && Cfg.reasoning_effort_of_json (parse {|"future"|})
         = Ok (Cfg.Effort_custom "future")
      && bytes (Cfg.reasoning_effort_to_json (Cfg.Effort_custom "future"))
         = {|"future"|}
      && bytes (Cfg.reasoning_effort_to_json Cfg.Effort_max) = {|"max"|}
      && bytes (Cfg.reasoning_effort_to_json Cfg.Effort_ultra) = {|"ultra"|}
      && bytes (Cfg.reasoning_effort_to_json Cfg.Effort_persistent)
         = {|"persistent"|}
      && Cfg.reasoning_effort_to_string (Cfg.Effort_custom "future")
         = "future" );
    ( "reasoning_effort_rejects_empty_values",
      Cfg.reasoning_effort_of_string ""
      = Error "reasoning_effort must not be empty" );
    ( "reasoning_effort_json_schema_is_an_open_string",
      Cfg.reasoning_effort_schema_name = "ReasoningEffort"
      && eq_str Cfg.reasoning_effort_json_schema
           {|{"type":"string","description":"A non-empty reasoning effort value advertised by the model.","minLength":1}|} );
  ]

let set_field json key value =
  match json with
  | J.Object fields ->
      J.Object
        (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields
         @ if List.mem_assoc key fields then [] else [ (key, value) ])
  | v -> v

let remove_field json key =
  match json with
  | J.Object fields ->
      J.Object (List.filter (fun (k, _) -> k <> key) fields)
  | v -> v

let model_json_with messages =
  Openai.model_info_with_legacy_base_to_json (Prec.test_model messages)

let decode_models entries =
  Prec.deserialize_model_infos_with_legacy_base_json (J.Array entries)

let openai_checks_2 =
  [
    ( "models_response_promotes_legacy_base_instructions",
      let value =
        set_field (model_json_with None) "base_instructions"
          (J.String "legacy instructions")
      in
      match decode_models [ value ] with
      | Ok [ model ] ->
          model.Openai.model_messages
          = with_template (Some "legacy instructions")
          && J.find "base_instructions"
               (Openai.model_info_with_legacy_base_to_json model)
             = Some (J.String "legacy instructions")
      | _ -> false );
    ( "models_response_rejects_model_without_instruction_source",
      let value = remove_field (model_json_with None) "base_instructions" in
      decode_models [ value ]
      = Error
          "model `test-model` is missing both `base_instructions` and \
           `model_messages.instructions_template`" );
    ( "models_response_serializes_literal_legacy_base_instructions",
      List.for_all
        (fun (template, expected) ->
          J.find "base_instructions"
            (model_json_with (with_template template))
          = Some (J.String expected))
        [ (Some "before {{ personality }} after",
           "before {{ personality }} after");
          (Some "", "");
          (None, "") ] );
    ( "persistent_deadline_renewal_requires_a_positive_catalog_interval",
      List.for_all
        (fun (duration, interval, expected) ->
          let value =
            J.obj
              ([ ("instructions", J.some (J.String "Check the report."));
                 ( "deadline_template",
                   J.some (J.String "Finish by {{ deadline }}.") );
                 ("budget_seconds", J.some (J.int duration)) ]
               @
               match interval with
               | Some seconds ->
                   [ ("refresh_interval_seconds", J.some (J.int seconds)) ]
               | None -> [])
          in
          let budget = Openai.persistent_turn_budget_of_json value in
          Openai.persistent_turn_budget_effective_refresh budget = expected
          && eq_json (Openai.persistent_turn_budget_to_json budget) value
          &&
          match interval with
          | Some _ -> true
          | None ->
              Openai.persistent_turn_budget_of_json
                (set_field value "refresh_interval_seconds" J.Null)
              = budget)
        [ (86400, None, None); (86400, Some 0, None);
          (3600, Some 900, Some 900L) ] );
    ( "models_response_ignores_a_malformed_intelligent_ui_guide",
      let catalog =
        Prec.test_model (with_template (Some "Keep the model instructions."))
      in
      let value = Openai.model_info_with_legacy_base_to_json catalog in
      let messages_json =
        match J.find "model_messages" value with
        | Some m ->
            set_field m "intelligent_ui_instructions"
              (parse {|{"unexpected":"object"}|})
        | None -> J.Null
      in
      let value = set_field value "model_messages" messages_json in
      decode_models [ value ] = Ok [ catalog ] );
    ( "models_response_prefers_template_and_preserves_message_siblings",
      let messages =
        { Prec.model_messages_default with
          Openai.async_compaction =
            Some
              { Openai.before_suffix = Some "Later events follow.";
                after_suffix = Some "Continue from the latest event.";
                extra = [] };
          apps =
            Some
              { Openai.usage_instructions = Some "Literal Apps {{guidance}}";
                extra = [] };
          content_filter_guidance = Some "Offer a permitted alternative.";
          persistent_instructions = Some "Persistent catalog instructions";
          persistent_turn_budget =
            Some
              { Openai.instructions = "Check the report.";
                deadline_template = "Finish by {{ deadline }}.";
                budget_seconds = 3600L;
                refresh_interval_seconds = Some 1800L;
                extra = [] };
          confirmation_policies =
            Some
              { Openai.browser_use =
                  Some "# Browser confirmations\n\nKeep {{literal_markdown}}.\n";
                computer_use =
                  Some "  # Native confirmations\r\n\nKeep ${native_markdown}.\n";
                extra = [] };
          intelligent_ui_instructions =
            Some "Use interactive controls when helpful." }
      in
      let value =
        Openai.model_info_with_legacy_base_to_json
          (Prec.test_model (Some messages))
      in
      let confirmation =
        match J.find "model_messages" value with
        | Some m -> J.find "confirmation_policies" m
        | None -> None
      in
      let legacy =
        set_field value "base_instructions" (J.String "legacy instructions")
      in
      let promoted =
        match decode_models [ legacy ] with
        | Ok [ model ] ->
            model.Openai.model_messages
            = Some
                { messages with
                  Openai.instructions_template = Some "legacy instructions" }
        | _ -> false
      in
      let canonical =
        { Prec.model_messages_default with
          Openai.persistent_instructions = Some "";
          instructions_template = Some "canonical instructions" }
      in
      let value2 =
        set_field
          (Openai.model_info_with_legacy_base_to_json
             (Prec.test_model (Some canonical)))
          "base_instructions" (J.String "legacy instructions")
      in
      confirmation
      = Some
          (parse
             {|{"browser_use":"# Browser confirmations\n\nKeep {{literal_markdown}}.\n","computer_use":"  # Native confirmations\r\n\nKeep ${native_markdown}.\n"}|})
      && promoted
      && (match decode_models [ value2 ] with
          | Ok [ model ] -> model.Openai.model_messages = Some canonical
          | _ -> false) );
    ( "model_info_defaults_availability_nux_to_none_when_omitted",
      match
        Openai.model_info_of_json
          (parse
             {|{"slug":"test-model","display_name":"Test Model","description":null,"supported_reasoning_levels":[],"shell_type":"unified_exec","visibility":"list","supported_in_api":true,"priority":1,"upgrade":null,"model_messages":null,"default_reasoning_summary":"auto","support_verbosity":false,"default_verbosity":null,"apply_patch_tool_type":null,"truncation_policy":{"mode":"bytes","limit":10000},"supports_image_detail_original":false,"context_window":null,"auto_compact_token_limit":null,"effective_context_window_percent":95,"experimental_supported_tools":[]}|})
      with
      | Error _ -> false
      | Ok model ->
          model.Openai.availability_nux = None
          && model.Openai.input_modalities
             = [ Openai.Modality_text; Openai.Modality_image ]
          && model.Openai.skill_catalog_layout = None
          && not model.Openai.include_skills_usage_instructions
          && not model.Openai.include_plugin_usage_instructions
          && model.Openai.include_apps_usage_instructions
          && model.Openai.supports_reasoning_summary_parameter
          && not model.Openai.supports_image_detail_original
          && model.Openai.web_search_tool_type = Openai.Web_search_text
          && not model.Openai.supports_search_tool
          && not model.Openai.defer_environment_context
          && not model.Openai.supports_experimental_context
          && not model.Openai.use_responses_lite
          && not model.Openai.supports_reasoning_effort_updates
          && not model.Openai.node_repl_auto_review_required
          && not model.Openai.node_repl_disabled
          && model.Openai.comp_hash = None
          && model.Openai.auto_review_model_override = None
          && model.Openai.tool_mode = None
          && model.Openai.multi_agent_reasoning_effort = None );
    ( "model_info_preserves_independent_skill_tool_options",
      let base = Prec.test_model None in
      let catalog =
        set_field
          (set_field (Openai.model_info_to_json base) "defer_skill_tools"
             J.Null)
          "short_skill_tool_descriptions" J.Null
      in
      Openai.model_info_of_json catalog = Ok base
      && List.for_all
           (fun (defer, short) ->
             let model =
               { base with
                 Openai.defer_skill_tools = defer;
                 short_skill_tool_descriptions = short }
             in
             let json = Openai.model_info_to_json model in
             J.find "defer_skill_tools" json
             = Option.map (fun b -> J.Bool b) defer
             && J.find "short_skill_tool_descriptions" json
                = Option.map (fun b -> J.Bool b) short
             && Openai.model_info_of_json json = Ok model)
           [ (None, None); (Some true, None); (None, Some false);
             (Some false, Some true) ] );
    ( "model_info_round_trips_skill_catalog_layout",
      let json = Openai.model_info_to_json (Prec.test_model None) in
      J.find "skill_catalog_layout" json = None
      && List.for_all
           (fun value ->
             match
               Openai.model_info_of_json
                 (set_field json "skill_catalog_layout" (J.String value))
             with
             | Ok model ->
                 model.Openai.skill_catalog_layout = Some value
                 && J.find "skill_catalog_layout"
                      (Openai.model_info_to_json model)
                    = Some (J.String value)
             | Error _ -> false)
           [ "legacy"; "descriptions"; "descriptions_and_names" ] );
    ( "model_info_preserves_multi_agent_code_mode_presence",
      let base = Prec.test_model None in
      let base_json = Openai.model_info_to_json base in
      J.find "multi_agent_tools_in_code_mode" base_json = None
      && Openai.model_info_of_json base_json = Ok base
      && List.for_all
           (fun value ->
             let json =
               set_field base_json "multi_agent_tools_in_code_mode"
                 (match value with
                  | None -> J.Null
                  | Some b -> J.Bool b)
             in
             Openai.model_info_of_json json
             = Ok { base with Openai.multi_agent_tools_in_code_mode = value })
           [ None; Some false; Some true ] );
    ( "model_info_preserves_code_mode_all_tools_schema_presence",
      let base = Prec.test_model None in
      let base_json = Openai.model_info_to_json base in
      J.find "code_mode_all_tools_schema" base_json = None
      && List.for_all
           (fun value ->
             let json =
               set_field base_json "code_mode_all_tools_schema"
                 (match value with
                  | None -> J.Null
                  | Some b -> J.Bool b)
             in
             Openai.model_info_of_json json
             = Ok { base with Openai.code_mode_all_tools_schema = value })
           [ None; Some false; Some true ] );
    ( "model_info_preserves_pathless_host_skills_override",
      let base = Prec.test_model None in
      List.for_all
        (fun value ->
          let model = { base with Openai.pathless_host_skills = value } in
          let json = Openai.model_info_to_json model in
          J.find "pathless_host_skills" json
          = Option.map (fun b -> J.Bool b) value
          && Openai.model_info_of_json json = Ok model)
        [ None; Some false; Some true ] );
    ( "model_info_deserializes_multi_agent_reasoning_effort",
      match
        Openai.model_info_of_json
          (set_field
             (Openai.model_info_to_json (Prec.test_model None))
             "multi_agent_reasoning_effort" (J.String "high"))
      with
      | Ok model ->
          model.Openai.multi_agent_reasoning_effort = Some Cfg.Effort_high
      | Error _ -> false );
    ( "model_info_deserializes_optional_upgrade_retirement_at",
      let base = Openai.model_info_to_json (Prec.test_model None) in
      let with_upgrade retirement =
        let upgrade =
          J.obj
            ([ ("model", J.some (J.String "replacement-model"));
               ( "migration_markdown",
                 J.some (J.String "Use the replacement model.") ) ]
             @
             match retirement with
             | None -> []
             | Some v -> [ ("retirement_at", J.some v) ])
        in
        match Openai.model_info_of_json (set_field base "upgrade" upgrade) with
        | Ok model -> (
            match model.Openai.upgrade with
            | Some u -> u.Openai.retirement_at
            | None -> Some "<missing upgrade>")
        | Error _ -> Some "<error>"
      in
      with_upgrade None = None
      && with_upgrade (Some J.Null) = None
      && with_upgrade (Some (J.String "2030-01-01T00:00:00Z"))
         = Some "2030-01-01T00:00:00Z"
      && with_upgrade (Some (J.String "not-a-timestamp")) = None );
    ( "model_info_preserves_explicit_apps_guidance_opt_out",
      let value = Openai.model_info_to_json (Prec.test_model None) in
      J.find "include_apps_usage_instructions" value = Some (J.Bool false)
      && (match Openai.model_info_of_json value with
          | Ok model -> not model.Openai.include_apps_usage_instructions
          | Error _ -> false) );
    ( "model_info_deserializes_known_tool_mode",
      match
        Openai.model_info_of_json
          (set_field
             (Openai.model_info_to_json (Prec.test_model None))
             "tool_mode" (J.String "code_mode_only"))
      with
      | Ok model -> model.Openai.tool_mode = Some "code_mode_only"
      | Error _ -> false );
    ( "model_info_treats_unknown_tool_mode_as_omitted",
      match
        Openai.model_info_of_json
          (set_field
             (Openai.model_info_to_json (Prec.test_model None))
             "tool_mode" (J.String "future_tool_mode"))
      with
      | Ok model ->
          model.Openai.tool_mode = None
          && J.find "tool_mode" (Openai.model_info_to_json model) = None
      | Error _ -> false );
    ( "model_info_treats_unknown_multi_agent_version_as_omitted",
      match
        Openai.model_info_of_json
          (set_field
             (Openai.model_info_to_json (Prec.test_model None))
             "multi_agent_version" (J.String "future_multi_agent_version"))
      with
      | Ok model -> model.Openai.multi_agent_version = None
      | Error _ -> false );
    ( "resolved_context_window_prefers_context_window",
      Openai.model_resolved_context_window
        { (Prec.test_model None) with
          Openai.context_window = Some 273_000L;
          max_context_window = Some 400_000L }
      = Some 273_000L );
    ( "resolved_context_window_falls_back_to_max_context_window",
      let model =
        { (Prec.test_model None) with
          Openai.context_window = None;
          max_context_window = Some 400_000L }
      in
      Openai.model_resolved_context_window model = Some 400_000L
      && Openai.model_usable_context_window model = Some 380_000L
      && Openai.model_auto_compact_token_limit model = Some 360_000L );
    ( "model_context_window_limits_preserve_their_distinct_meanings",
      let model =
        { (Prec.test_model None) with
          Openai.context_window = Some 272_000L;
          max_context_window = Some 400_000L;
          auto_compact_token_limit = Some 250_000L;
          effective_context_window_percent = 95L }
      in
      ( Openai.model_resolved_context_window model,
        Openai.model_usable_context_window model,
        Openai.model_auto_compact_token_limit model )
      = (Some 272_000L, Some 258_400L, Some 244_800L) );
    ( "model_preset_preserves_availability_nux",
      let preset =
        Prec.model_preset_of_model_info
          { (Prec.test_model None) with
            Openai.availability_nux = Some "Try Spark.";
            additional_speed_tiers = [ Openai.speed_tier_fast ];
            default_service_tier = Some "priority";
            service_tiers = [] }
      in
      preset.Openai.availability_nux = Some "Try Spark."
      && Prec.model_preset_supports_fast_mode preset
      && preset.Openai.default_service_tier = Some "priority" );
    ( "model_access_programs_preserve_explicit_selection_availability",
      let base = Openai.model_info_to_json (Prec.test_model None) in
      let decode metadata =
        let json =
          match metadata with
          | None -> base
          | Some v -> set_field base "available_access_programs" v
        in
        match Openai.model_info_of_json json with
        | Ok model -> model.Openai.available_access_programs
        | Error _ -> None
      in
      let programs cyber availability unknown =
        Some
          { Openai.cyber_programs = cyber;
            daybreak_availability = availability;
            has_unknown_cyber_programs = unknown }
      in
      let known =
        [ Codex_protocol_types.Cyber_standard;
          Codex_protocol_types.Cyber_daybreak_blue;
          Codex_protocol_types.Cyber_daybreak_red ]
      in
      decode None = None
      && decode (Some J.Null) = None
      && decode (Some (parse {|{"cyber":[]}|}))
         = programs [] Openai.Daybreak_default false
      && decode
           (Some
              (parse
                 {|{"cyber":["standard","daybreak_blue","future_program","daybreak_red"]}|}))
         = programs known Openai.Daybreak_default true
      && List.for_all
           (fun (availability, expected) ->
             decode
               (Some
                  (J.obj
                     [ ( "cyber",
                         J.some
                           (J.Array
                              (List.map
                                 (fun s -> J.String s)
                                 [ "standard"; "daybreak_blue";
                                   "future_program"; "daybreak_red" ])) );
                       ("daybreak_availability", J.some (J.String availability)) ]))
             = programs known expected true)
           [ ("available", Openai.Daybreak_available);
             ("enrollment_required", Openai.Daybreak_enrollment_required);
             ("unavailable_for_model", Openai.Daybreak_unavailable_for_model);
             ("default", Openai.Daybreak_default);
             ("future_status", Openai.Daybreak_default) ]
      && (let model =
            { (Prec.test_model None) with
              Openai.available_access_programs =
                programs known Openai.Daybreak_default true }
          in
          (Prec.model_preset_of_model_info model)
            .Openai.available_access_programs
          = model.Openai.available_access_programs) );
    ( "model_preset_supports_fast_mode_from_service_tiers",
      Prec.model_preset_supports_fast_mode
        (Prec.model_preset_of_model_info
           { (Prec.test_model None) with
             Openai.service_tiers =
               [ { Openai.id = "priority";
                   name = "Fast";
                   description = "Priority processing." } ] }) );
    ( "service_tier_for_request_omits_explicit_default_tier",
      Prec.model_info_service_tier_for_request
        { (Prec.test_model None) with
          Openai.default_service_tier = Some "priority";
          service_tiers =
            [ { Openai.id = "priority";
                name = "Fast";
                description = "Priority processing." } ] }
        (Some Prec.service_tier_default_request_value)
      = None );
    ( "service_tier_for_request_preserves_flex_without_catalog_support",
      Prec.model_info_service_tier_for_request
        { (Prec.test_model None) with Openai.service_tiers = [] }
        (Some "flex")
      = Some "flex" );
    ( "service_tier_for_request_filters_unsupported_tiers",
      let model =
        { (Prec.test_model None) with
          Openai.default_service_tier = Some "priority";
          service_tiers =
            [ { Openai.id = "priority";
                name = "Fast";
                description = "Priority processing." } ] }
      in
      Prec.model_info_service_tier_for_request model (Some "priority")
      = Some "priority"
      && Prec.model_info_service_tier_for_request model (Some "unsupported")
         = None
      && Prec.model_info_service_tier_for_request model None = None );
  ]

let checks = models_checks @ models_checks_2 @ openai_checks @ openai_checks_2

let check_count = List.length checks
