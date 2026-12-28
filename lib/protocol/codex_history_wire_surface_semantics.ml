(* Shallow-pin deepening round 9 (2026-12-24), protocol line:
   history crate tests.rs wire surface (29 cases); see
   Codex_history_retained_surface_semantics for the round header,
   modelled deltas and shared helpers. *)

module S = Codex_history_retained_surface_semantics
module J = Codex_json
module H = Codex_history
module T = Codex_rollout_typed_payloads
module R = Codex_rollout
module Models = Codex_models
module Proto = Codex_protocol_types
module P = Codex_event_payloads

let all = S.all
let parse = S.parse
let json_eq = S.json_eq
let field = S.field
let field2 = S.field2
let index = S.index
let contains = S.contains
let make_ids = S.make_ids
let rum = S.rum
let record = S.record
let record_assistant = S.record_assistant
let restore = S.restore
let checkpoint_roundtrip = S.checkpoint_roundtrip
let response_message = S.response_message
let envelope_new = S.envelope_new
let typed_roundtrip = S.typed_roundtrip

(* ---- tests.rs ---- *)

let thread_settings_snapshot disabled_plugin_ids =
  let wire =
    J.obj
      [ ("model", J.some (J.String "gpt-5"));
        ("model_provider_id", J.some (J.String "openai"));
        ("approval_policy", J.some (J.String "never"));
        ("approvals_reviewer", J.some (J.String "user"));
        ("permission_profile",
         J.some
           (Models.permission_profile_to_json
              (Models.permission_profile_read_only ())));
        ("cwd", J.some (J.String (Sys.getcwd ())));
        ("collaboration_mode",
         J.some
           (parse
              {|{"mode":"default","settings":{"model":"gpt-5","reasoning_effort":null,"developer_instructions":null}}|}));
        ("disabled_plugin_ids",
         J.some (J.Array (List.map (fun id -> J.String id) disabled_plugin_ids))) ]
  in
  match P.thread_settings_snapshot_of_json wire with
  | Ok snapshot -> snapshot
  | Error _ -> assert false

let thread_settings_item thread_id snapshot =
  R.Item_event_msg
    { event =
        Proto.ThreadSettingsApplied_event
          { thread_id; thread_settings = snapshot; extra = [] };
      rejected_audio_file_ids = [] }

let turn_context_item disabled_plugin_ids =
  let wire =
    J.obj
      [ ("cwd", J.some (J.String (Sys.getcwd ())));
        ("approval_policy", J.some (J.String "never"));
        ("sandbox_policy", J.some (parse {|{"type":"danger-full-access"}|}));
        ("model", J.some (J.String "gpt-5"));
        ("summary", J.some (J.String "auto")) ]
  in
  match Proto.turn_context_item_of_json wire with
  | Ok context -> R.Item_turn_context { context with disabled_plugin_ids }
  | Error _ -> assert false

let checks_tests_wire =
  [ ( "legacy_audio_rejection_survives_rollout_rewriting_without_exposing_ids_in_events",
      let wire =
        parse
          {|{"type":"event_msg","payload":{"type":"task_complete","turn_id":"turn-1","last_agent_message":null,"error":{"message":"Invalid recording","codex_error_info":"bad_request","rejected_audio_file_ids":["file_audio"]}}}|}
      in
      match T.rollout_item_typed_of_json wire with
      | Ok (T.Typed_event_msg { rejected_audio_file_ids; _ } as item) ->
          rejected_audio_file_ids = [ "file_audio" ]
          && (match T.rollout_item_typed_to_json item with
              | Ok encoded -> json_eq encoded wire
              | Error _ -> false)
          && (match T.rollout_item_typed_event_msg item with
              | Some event ->
                  let expected =
                    parse
                      {|{"type":"task_complete","turn_id":"turn-1","last_agent_message":null,"error":{"message":"Invalid recording","codex_error_info":"bad_request"}}|}
                  in
                  json_eq (Proto.event_msg_to_json event) expected
              | None -> false)
      | _ -> false );
    ( "accepted_realtime_input_projects_from_the_canonical_response_item",
      let item =
        Models.Message
          { encrypted_content = None; status = None;
            id = Some "msg_input_123"; role = "user";
            content = [ Models.Input_text { text = "use the smaller logo" } ];
            phase = None;
            passthrough =
              Models.passthrough_set_turn_id_if_missing None "turn-1" }
      in
      let rollout =
        T.Typed_response_item
          { rie_item = item; rie_id_allocation = None;
            rie_metadata =
              Some
                { T.codex_harness_metadata_default with
                  chm_realtime_handoff =
                    Some
                      { rhm_event_id = "receipt-1";
                        rhm_realtime_session_id = "call-1";
                        rhm_observed_at_ms = 42L;
                        rhm_handoff_id = "handoff-1";
                        rhm_mode = P.Realtime_handoff_start;
                        rhm_source_event_ids = [ "frame-1" ] } } }
      in
      match T.rollout_item_typed_to_json rollout with
      | Error _ -> false
      | Ok persisted ->
          field persisted "type" = J.String "response_item"
          && field2 (field persisted "payload") "content" "x" = J.Null
          && field (index (field (field persisted "payload") "content") 0)
               "text"
             = J.String "use the smaller logo"
          && field2 (field persisted "metadata") "realtime_handoff" "event_id"
             = J.String "receipt-1"
          && (match T.rollout_item_typed_of_json persisted with
              | Ok restored ->
                  T.rollout_item_typed_realtime_item restored
                  = Some
                      { P.ri_id = "receipt-1";
                        ri_realtime_session_id = "call-1";
                        ri_observed_at_ms = Some 42L;
                        ri_content =
                          P.Realtime_turn_input_accepted
                            { handoff_id = "handoff-1"; turn_id = "turn-1";
                              mode = P.Realtime_handoff_start;
                              source_event_ids = [ "frame-1" ];
                              input_item_id = "msg_input_123";
                              input = "use the smaller logo" } }
              | Error _ -> false) );
    ( "transcript_chunk_projects_from_its_only_model_input",
      let item =
        Models.Message
          { encrypted_content = None; status = None; id = Some "msg_chunk";
            role = "user";
            content = [ Models.Input_text { text = "user: hello" } ];
            phase = None;
            passthrough =
              Models.passthrough_set_turn_id_if_missing None "turn-1" }
      in
      let rollout =
        T.Typed_response_item
          { rie_item = item; rie_id_allocation = None;
            rie_metadata =
              Some
                { T.codex_harness_metadata_default with
                  chm_realtime_session_input =
                    Some
                      { rsim_event_id = "receipt-1";
                        rsim_realtime_session_id = "call-1";
                        rsim_observed_at_ms = 42L;
                        rsim_source_event_ids = [ "frame-1" ] } } }
      in
      match T.rollout_item_typed_to_json rollout with
      | Error _ -> false
      | Ok persisted ->
          field persisted "type" = J.String "response_item"
          && field (index (field (field persisted "payload") "content") 0)
               "text"
             = J.String "user: hello"
          && T.rollout_item_typed_realtime_item rollout
             = Some
                 { P.ri_id = "receipt-1";
                   ri_realtime_session_id = "call-1";
                   ri_observed_at_ms = Some 42L;
                   ri_content =
                     P.Realtime_session_input_saved
                       { reason = P.Session_input_chunk;
                         source_event_ids = [ "frame-1" ];
                         input_item_id = "msg_chunk";
                         input = "user: hello" } } );
    ( "latest_thread_settings_preserve_owned_updates_and_clears",
      let thread_id = "thread-owned" in
      let ancestor_id = "thread-ancestor" in
      let policy : P.guardian_retention_policy =
        { assistant_record_bytes = Some 4_096L; user_record_bytes = None }
      in
      let selected =
        { (thread_settings_snapshot [ "example@marketplace" ]) with
          P.tss_guardian_retention = Some policy }
      in
      let cleared = thread_settings_snapshot [] in
      let foreign_items =
        [ thread_settings_item (Some ancestor_id) selected;
          thread_settings_item None selected ]
      in
      let saved_wire =
        R.rollout_item_to_json (thread_settings_item (Some thread_id) selected)
      in
      let history =
        (match R.rollout_item_of_json saved_wire with
         | Ok item -> [ item ]
         | Error _ -> [])
        @ foreign_items
      in
      let history =
        history @ [ thread_settings_item (Some thread_id) cleared ]
        @ foreign_items
        @ [ turn_context_item (Some selected.P.tss_disabled_plugin_ids) ]
      in
      H.latest_disabled_plugin_ids_full foreign_items thread_id = None
      && H.latest_disabled_plugin_ids_full
           (List.filteri (fun i _ -> i < 3) history) thread_id
         = Some selected.P.tss_disabled_plugin_ids
      && H.message_retention_saved
           (List.filteri (fun i _ -> i < 3) history) thread_id
         = Some
             { H.retention_thread_id = thread_id;
               retention_policy =
                 { assistant_record_bytes = Some 4_096;
                   user_record_bytes = None } }
      && H.latest_disabled_plugin_ids_full history thread_id
         = Some cleared.P.tss_disabled_plugin_ids
      && H.message_retention_saved history thread_id = None );
    ( "latest_disabled_plugin_ids_falls_back_only_to_latest_turn_context",
      let thread_id = "thread-fallback" in
      let selected = [ "example@marketplace" ] in
      let history = [ turn_context_item (Some selected) ] in
      let history =
        history
        @ [ thread_settings_item (Some "thread-other")
              (thread_settings_snapshot []) ]
      in
      let cleared = [] in
      let history = history @ [ turn_context_item (Some cleared) ] in
      let history = history @ [ turn_context_item None ] in
      H.latest_disabled_plugin_ids_full [ List.hd history ] thread_id
      = Some selected
      && H.latest_disabled_plugin_ids_full
           (List.filteri (fun i _ -> i < 2) history) thread_id
         = Some selected
      && H.latest_disabled_plugin_ids_full
           (List.filteri (fun i _ -> i < 3) history) thread_id
         = Some cleared
      && H.latest_disabled_plugin_ids_full history thread_id = None );
    ( "older_thread_settings_snapshot_defaults_disabled_plugins_to_empty",
      let expected = thread_settings_snapshot [] in
      let legacy =
        match P.thread_settings_snapshot_to_json expected with
        | J.Object fields ->
            J.Object
              (List.filter (fun (key, _) -> key <> "disabled_plugin_ids") fields)
        | other -> other
      in
      match P.thread_settings_snapshot_of_json legacy with
      | Ok snapshot -> snapshot = expected
      | Error _ -> false );
    ( "response_item_envelope_accessors_preserve_item",
      let expected_item =
        Models.Message
          { encrypted_content = None; status = None; id = None; role = "user";
            content = [ Models.Input_text { text = "hello" } ]; phase = None;
            passthrough = None }
      in
      let envelope = envelope_new expected_item in
      let replacement_item =
        Models.Message
          { encrypted_content = None; status = None; id = None;
            role = "assistant";
            content =
              [ Models.Output_text
                  { text = "goodbye"; annotations = None; logprobs = None } ];
            phase = None; passthrough = None }
      in
      let envelope = { envelope with T.rie_item = replacement_item } in
      envelope_new expected_item = envelope_new expected_item
      && envelope.T.rie_item = replacement_item );
    ( "response_item_rollout_line_preserves_shape",
      let legacy_line =
        parse
          {|{"timestamp":"2025-01-03T12:00:00.000Z","ordinal":7,"type":"response_item","payload":{"type":"message","role":"user","content":[{"type":"input_text","text":"hello"}]}}|}
      in
      match R.decode_rollout_line legacy_line with
      | Ok line ->
          (match line.item with
           | R.Item_response_item { item = Models.Message _; metadata = None } ->
               true
           | _ -> false)
          && json_eq (R.rollout_line_to_json line) legacy_line
      | Error _ -> false );
    ( "rollout_ids_preserve_allocations_but_responses_ids_are_strings",
      let cases =
        [ ("msg_item042", None);
          ( "msg_item042",
            Some
              (parse
                 {|{"prefix":"msg","salt":"item","ordinal":9,"value":42}|}) );
          ( "item042_2",
            Some
              (parse
                 {|{"salt":"item","ordinal":17,"value":42,"suffix":"_2"}|}) );
          ( "provider-output-2",
            Some (parse {|{"salt":"item","ordinal":17,"value":42}|}) ) ]
      in
      all
        (List.map
           (fun (rendered, allocation) ->
             let with_allocation payload =
               match (payload, allocation) with
               | J.Object fields, Some allocation ->
                   J.Object (fields @ [ ("id_allocation", allocation) ])
               | other, _ -> other
             in
             let raw =
               J.obj
                 [ ("type", J.some (J.String "message"));
                   ("role", J.some (J.String "assistant"));
                   ("content", J.some (J.Array []));
                   ("id", J.some (J.String rendered)) ]
             in
             let payload = with_allocation raw in
             let wire =
               J.obj
                 [ ("type", J.some (J.String "response_item"));
                   ("payload", J.some payload) ]
             in
             let response_ok =
               match typed_roundtrip wire with
               | Some (T.Typed_response_item envelope, encoded) ->
                   json_eq encoded wire
                   && field (Models.response_item_to_json envelope.rie_item) "id"
                      = J.String rendered
                   && json_eq
                        (match envelope.rie_id_allocation with
                         | Some alloc -> P.allocation_to_json alloc
                         | None -> J.Null)
                        (match allocation with
                         | Some alloc -> alloc
                         | None -> J.Null)
                   && json_eq (Models.response_item_to_json envelope.rie_item) raw
                   && (match Models.response_item_of_json payload with
                       | Ok caller_item ->
                           field (Models.response_item_to_json caller_item) "id"
                           = J.String rendered
                           && J.find "id_allocation"
                                (Models.response_item_to_json caller_item)
                              = None
                       | Error _ -> false)
               | _ -> false
             in
             let raw_message =
               J.obj
                 [ ("author", J.some (J.String "/root"));
                   ("recipient", J.some (J.String "/root/child"));
                   ("other_recipients", J.some (J.Array []));
                   ("content", J.some (J.String "hello"));
                   ("trigger_turn", J.some (J.Bool false));
                   ("id", J.some (J.String rendered)) ]
             in
             let agent_wire =
               J.obj
                 [ ("type", J.some (J.String "inter_agent_communication"));
                   ("payload", J.some (with_allocation raw_message)) ]
             in
             let agent_ok =
               match typed_roundtrip agent_wire with
               | Some
                   ( T.Typed_inter_agent_communication { communication; _ },
                     encoded ) ->
                   json_eq encoded agent_wire
                   && json_eq
                        (Proto.inter_agent_communication_to_json communication)
                        raw_message
               | _ -> false
             in
             let stored_id =
               match allocation with
               | Some allocation ->
                   J.obj
                     [ ("id", J.some (J.String rendered));
                       ("id_allocation", J.some allocation) ]
               | None -> J.String rendered
             in
             let source =
               J.obj
                 [ ("id",
                    J.some
                      (parse
                         {|{"message_id":"message","turn_id":"turn","role":"assistant"}|}));
                   ("revision", J.some stored_id);
                   ("complete", J.some (J.Bool true)) ]
             in
             let metadata_wire =
               J.obj
                 [ ("guardian_review_ids", J.some (J.Array [ stored_id ]));
                   ("retained_source", J.some source);
                   ("guardian_sources", J.some (J.Array [ source ])) ]
             in
             let metadata_ok =
               match T.codex_harness_metadata_of_json metadata_wire with
               | Ok metadata ->
                   let saved = T.codex_harness_metadata_to_json metadata in
                   json_eq (field saved "guardian_review_ids")
                     (J.Array [ stored_id ])
                   && json_eq (field saved "retained_source") source
                   && json_eq (field saved "guardian_sources")
                        (J.Array [ source ])
               | Error _ -> false
             in
             let compacted_wire =
               J.obj
                 [ ("message", J.some (J.String "summary"));
                   ("replacement_history", J.some (J.Array [ payload ]));
                   ("guardian_history", J.some (J.Array [ payload ])) ]
             in
             let compacted_ok =
               match T.compacted_item_typed_of_json compacted_wire with
               | Ok compacted ->
                   let checkpoint = T.compacted_item_typed_to_json compacted in
                   json_eq (index (field checkpoint "replacement_history") 0)
                     payload
                   && json_eq (index (field checkpoint "guardian_history") 0)
                        payload
               | Error _ -> false
             in
             response_ok && agent_ok && metadata_ok && compacted_ok)
           cases) ) ]

let compacted_typed_default : T.compacted_item_typed =
  { T.cit_message = "summary";
    T.cit_replacement_history = None;
    T.cit_guardian_history = None;
    T.cit_retained_context = None;
    T.cit_mcp_resource_origins = None;
    T.cit_window_number = None;
    T.cit_first_window_id = None;
    T.cit_previous_window_id = None;
    T.cit_window_id = None;
    T.cit_compaction_response_id = None;
    T.cit_latest_token_usage_record = None;
    T.cit_resume_metadata = None }

let checks_tests_envelope =
  [ ( "delivered_assistant_rollout_survives_an_earlier_read_and_rewrite",
      all
        (List.map
           (fun complete ->
             let ids = make_ids () in
             let original =
               H.Event_delivered_assistant_message
                 { message =
                     rum ~turn_id:"root-turn"
                       ~message_id:(Some "code-cell:message")
                       ~text:"May I deploy staging?" ~complete ();
                   acceptance_order = 7L;
                   retained_source = None }
             in
             let live, recorded, original =
               H.rc_record_and_capture H.retained_context_default
                 ~next_revision:ids original
             in
             let wire =
               match
                 T.rollout_item_typed_to_json (T.Typed_retained_context original)
               with
               | Ok wire -> wire
               | Error _ -> J.Null
             in
             (* Earlier reader: response_item payload + harness metadata. *)
             let payload = field wire "payload" in
             let metadata = field wire "metadata" in
             let text =
               field (index (field payload "content") 0) "text"
             in
             let text = match text with J.String text -> text | _ -> "" in
             let earlier_ok =
               field wire "type" = J.String "response_item"
               && field payload "role" = J.String "assistant"
               && J.find "phase" payload = None
               && field metadata "user_input_order" = J.int64 7L
               && (if complete then text = "May I deploy staging?"
                   else
                     (not (contains text "deploy staging"))
                     && contains text "unavailable")
             in
             let turn_id =
               match
                 J.find "internal_chat_message_metadata_passthrough" payload
               with
               | Some passthrough -> J.opt_string passthrough "turn_id"
               | None -> None
             in
             let earlier_checkpoint =
               record_assistant H.retained_context_default (make_ids ())
                 (rum ~turn_id:(Option.value turn_id ~default:"")
                    ~message_id:(J.opt_string payload "id") ~text
                    ~complete:true ())
                 (H.Source_local (J.opt_int64 metadata "user_input_order"))
             in
             let rewritten_checkpoint = checkpoint_roundtrip earlier_checkpoint in
             let restored_checkpoint =
               restore H.retained_context_default (Some rewritten_checkpoint)
             in
             let preserved =
               List.find_map
                 (function
                   | _, H.Entry_assistant_message message ->
                       Some message.rum_text
                   | _ -> None)
                 (H.rc_ordered_entries restored_checkpoint)
             in
             let restored_event =
               match T.rollout_item_typed_of_json wire with
               | Ok (T.Typed_retained_context event) -> Some event
               | _ -> None
             in
             let replayed, replayed_ok =
               match restored_event with
               | Some event ->
                   let ctx, ok, _ =
                     record H.retained_context_default (make_ids ()) event
                   in
                   (ctx, ok)
               | None -> (H.retained_context_default, false)
             in
             recorded && earlier_ok && preserved = Some text
             && restored_event = Some original && replayed_ok
             && replayed = live)
           [ true; false ]) );
    ( "response_item_envelope_stores_metadata_beside_rollout_payload",
      let response_item = response_message "developer" in
      let handoff : T.guardian_mcp_handoff = { gmh_recipient = None } in
      let metadata =
        { T.codex_harness_metadata_default with
          chm_history_sequence = Some 9L;
          chm_sampled_through_sequence = Some 7L;
          chm_file_audio_transcripts = [ ("file-audio", "recorded speech") ];
          chm_guardian_mcp_handoff = Some handoff;
          chm_client_authored = true;
          chm_history_truncation_token_limit = Some 20_000L;
          chm_inherited_user_message = true }
      in
      let line_wire =
        J.obj
          [ ("timestamp", J.some (J.String "2025-01-03T12:00:00.000Z"));
            ("ordinal", J.some (J.int64 7L));
            ("type", J.some (J.String "response_item"));
            ("payload", J.some (Models.response_item_to_json response_item));
            ("metadata", J.some (T.codex_harness_metadata_to_json metadata)) ]
      in
      let expected =
        J.obj
          [ ("timestamp", J.some (J.String "2025-01-03T12:00:00.000Z"));
            ("ordinal", J.some (J.int64 7L));
            ("type", J.some (J.String "response_item"));
            ("payload", J.some (Models.response_item_to_json response_item));
            ("metadata",
             J.some
               (parse
                  {|{"history_sequence":9,"sampled_through_sequence":7,"file_audio_transcripts":{"file-audio":"recorded speech"},"guardian_mcp_handoff":{},"client_authored":true,"fallback_token_limit_override":20000,"inherited_user_message":true}|})) ]
      in
      json_eq line_wire expected
      && J.find "metadata" (field line_wire "payload") = None
      && (match
            T.rollout_item_typed_of_json
              (J.obj
                 [ ("type", J.some (J.String "response_item"));
                   ("payload", J.some (field line_wire "payload"));
                   ("metadata", J.some (field line_wire "metadata")) ])
          with
          | Ok (T.Typed_response_item envelope) ->
              envelope.rie_metadata = Some metadata
          | _ -> false) );
    ( "response_item_envelope_preserves_harness_authored_configuration_provenance",
      let response_item =
        Models.Configuration_update
          { reasoning = { Models.reasoning_effort = "high" } }
      in
      let metadata =
        { T.codex_harness_metadata_default with
          chm_harness_authored_configuration = true }
      in
      let rollout =
        T.Typed_response_item
          { rie_item = response_item; rie_id_allocation = None;
            rie_metadata = Some metadata }
      in
      match T.rollout_item_typed_to_json rollout with
      | Error _ -> false
      | Ok serialized ->
          json_eq serialized
            (parse
               {|{"type":"response_item","payload":{"type":"configuration_update","reasoning":{"effort":"high"}},"metadata":{"client_authored":false,"harness_authored_configuration":true}}|})
          && (match T.rollout_item_typed_of_json serialized with
              | Ok (T.Typed_response_item envelope) ->
                  envelope.rie_item = response_item
                  && envelope.rie_metadata = Some metadata
              | _ -> false) );
    ( "response_item_envelope_ignores_unknown_harness_metadata_fields",
      let line =
        parse
          {|{"timestamp":"2025-01-03T12:00:00.000Z","ordinal":7,"type":"response_item","payload":{"type":"message","role":"user","content":[{"type":"input_text","text":"hello"}]},"metadata":{"future_field":"value"}}|}
      in
      let item_wire =
        J.obj
          [ ("type", J.some (field line "type"));
            ("payload", J.some (field line "payload"));
            ("metadata", J.some (field line "metadata")) ]
      in
      let compacted_wire =
        J.obj
          [ ("message", J.some (J.String "summary"));
            ("replacement_history",
             J.some
               (J.Array
                  [ Models.response_item_to_json (response_message "user") ]));
            ("replacement_history_metadata",
             J.some (J.Array [ parse {|{"future_field":"value"}|} ])) ]
      in
      (match T.rollout_item_typed_of_json item_wire with
       | Ok (T.Typed_response_item envelope) ->
           envelope.rie_metadata = Some T.codex_harness_metadata_default
       | _ -> false)
      && (match T.compacted_item_typed_of_json compacted_wire with
          | Ok { T.cit_replacement_history = Some (envelope :: _); _ } ->
              envelope.rie_metadata = Some T.codex_harness_metadata_default
          | _ -> false) );
    ( "response_item_replacement_history_accepts_legacy_shape",
      let legacy_item =
        parse
          {|{"message":"summary","replacement_history":[{"type":"message","role":"user","content":[{"type":"input_text","text":"hello"}]}]}|}
      in
      match T.compacted_item_typed_of_json legacy_item with
      | Ok compacted ->
          (match compacted.cit_replacement_history with
           | Some [ envelope ] ->
               (match envelope.rie_item with
                | Models.Message _ -> true
                | _ -> false)
               && envelope.rie_metadata = None
           | _ -> false)
          && json_eq (T.compacted_item_typed_to_json compacted)
               (parse
                  {|{"message":"summary","replacement_history":[{"type":"message","role":"user","content":[{"type":"input_text","text":"hello"}]}],"compaction_response_id":null,"latest_token_usage_record":null}|})
      | Error _ -> false );
    ( "compacted_replacement_history_stores_metadata_in_an_aligned_sidecar",
      let developer_message = response_message "developer" in
      let compaction_item =
        Models.Compaction
          { id = None; encrypted_content = "opaque"; passthrough = None }
      in
      let item =
        { compacted_typed_default with
          T.cit_replacement_history =
            Some
              [ { rie_item = developer_message; rie_id_allocation = None;
                  rie_metadata =
                    Some
                      { T.codex_harness_metadata_default with
                        chm_client_authored = true } };
                envelope_new compaction_item ] }
      in
      let serialized = T.compacted_item_typed_to_json item in
      let expected =
        J.obj
          [ ("message", J.some (J.String "summary"));
            ("replacement_history",
             J.some
               (J.Array
                  [ Models.response_item_to_json developer_message;
                    Models.response_item_to_json compaction_item ]));
            ("replacement_history_metadata",
             J.some
               (J.Array
                  [ parse {|{"client_authored":true}|};
                    parse {|{"client_authored":false}|} ]));
            ("compaction_response_id", J.some J.Null);
            ("latest_token_usage_record", J.some J.Null) ]
      in
      json_eq serialized expected
      && (match T.compacted_item_typed_of_json serialized with
          | Ok restored ->
              restored.cit_replacement_history
              = Some
                  [ { rie_item = developer_message; rie_id_allocation = None;
                      rie_metadata =
                        Some
                          { T.codex_harness_metadata_default with
                            chm_client_authored = true } };
                    { rie_item = compaction_item; rie_id_allocation = None;
                      rie_metadata = Some T.codex_harness_metadata_default } ]
          | Error _ -> false) );
    ( "compacted_resume_metadata_presence_round_trips_empty_values",
      let resume_metadata : H.compaction_resume_metadata_full =
        { crm_next_item_ordinal = None;
          crm_rejected_audio_file_ids = [];
          crm_spawn_environment_grant = None;
          crm_dynamic_tools = None;
          crm_observation_clock_floor_ms = None;
          crm_multi_agent_version = None;
          crm_last_started_turn_id = None;
          crm_turn_attribution = None;
          crm_previous_turn_settings = None }
      in
      let item =
        { compacted_typed_default with
          T.cit_resume_metadata = Some resume_metadata }
      in
      let serialized = T.compacted_item_typed_to_json item in
      json_eq (field serialized "resume_metadata")
        (H.compaction_resume_metadata_full_to_json resume_metadata)
      && (match T.compacted_item_typed_of_json serialized with
          | Ok restored -> restored = item
          | Error _ -> false) );
    ( "compacted_replacement_history_rejects_misaligned_metadata",
      let malformed_items =
        [ J.obj
            [ ("message", J.some (J.String "summary"));
              ("replacement_history",
               J.some
                 (J.Array
                    [ Models.response_item_to_json (response_message "user") ]));
              ("replacement_history_metadata", J.some (J.Array [])) ];
          J.obj
            [ ("message", J.some (J.String "summary"));
              ("replacement_history",
               J.some
                 (J.Array
                    [ Models.response_item_to_json (response_message "user") ]));
              ("replacement_history_metadata",
               J.some (J.Array [ J.obj []; J.obj [] ])) ];
          J.obj
            [ ("message", J.some (J.String "summary"));
              ("replacement_history_metadata", J.some (J.Array [ J.obj [] ])) ] ]
      in
      all
        (List.map
           (fun malformed ->
             match T.compacted_item_typed_of_json malformed with
             | Error message -> contains message "replacement_history_metadata"
             | Ok _ -> false)
           malformed_items) );
    ( "compacted_metadata_remains_compatible_with_legacy_response_item_readers",
      let response_item = response_message "developer" in
      let envelope =
        { (envelope_new response_item) with
          T.rie_metadata =
            Some
              { T.codex_harness_metadata_default with
                chm_client_authored = true } }
      in
      let response_line =
        match T.rollout_item_typed_to_json (T.Typed_response_item envelope) with
        | Ok wire -> wire
        | Error _ -> J.Null
      in
      (* Legacy reader: payload alone is the raw response item. *)
      let legacy_response =
        Models.response_item_of_json (field response_line "payload")
      in
      let checkpoint = [ envelope ] in
      let checkpoint_wire =
        J.Array
          (List.map
             (fun e ->
               match
                 T.item_payload_to_json (e.T.rie_item, e.T.rie_id_allocation)
               with
               | J.Object fields ->
                   J.Object
                     (fields
                     @ (match e.T.rie_metadata with
                        | Some metadata ->
                            [ ("guardian_metadata",
                               T.codex_harness_metadata_to_json metadata) ]
                        | None -> []))
               | other -> other)
             checkpoint)
      in
      let resume_metadata : H.compaction_resume_metadata_full =
        { crm_next_item_ordinal = None;
          crm_rejected_audio_file_ids = [];
          crm_spawn_environment_grant = None;
          crm_dynamic_tools = None;
          crm_observation_clock_floor_ms = None;
          crm_multi_agent_version = Some Proto.Multi_v2;
          crm_last_started_turn_id = Some "turn-1";
          crm_turn_attribution = None;
          crm_previous_turn_settings = None }
      in
      let compacted_line =
        match
          T.rollout_item_typed_to_json
            (T.Typed_compacted
               { compacted_typed_default with
                 T.cit_replacement_history = Some [ envelope ];
                 T.cit_guardian_history = Some checkpoint;
                 T.cit_mcp_resource_origins =
                   Some
                     { T.mroc_origins = []; mroc_turns = [];
                       mroc_current_turn_id = None };
                 T.cit_resume_metadata = Some resume_metadata })
        with
        | Ok wire -> wire
        | Error _ -> J.Null
      in
      legacy_response = Ok response_item
      && (match checkpoint_wire with
          | J.Array [ entry ] ->
              let item_fields =
                match entry with
                | J.Object fields ->
                    J.Object
                      (List.filter
                         (fun (key, _) -> key <> "guardian_metadata")
                         fields)
                | other -> other
              in
              Models.response_item_of_json item_fields = Ok response_item
          | _ -> false)
      && (match
            T.compacted_item_typed_of_json
              (J.obj
                 [ ("message", J.some (J.String "summary"));
                   ("guardian_history",
                    J.some
                      (J.Array
                         [ Models.response_item_to_json response_item ])) ])
          with
          | Ok compacted ->
              compacted.cit_guardian_history = Some [ envelope_new response_item ]
          | Error _ -> false)
      && (match T.rollout_item_typed_of_json compacted_line with
          | Ok (T.Typed_compacted restored) ->
              restored.cit_guardian_history = Some checkpoint
          | _ -> false)
      && (match field compacted_line "payload" with
          | J.Object _ as payload ->
              (match field payload "replacement_history" with
               | J.Array [ entry ] ->
                   Models.response_item_of_json entry = Ok response_item
               | _ -> false)
          | _ -> false) );
    ( "uploaded_audio_round_trips_in_canonical_message_content",
      let message =
        Models.Message
          { encrypted_content = None; status = None; id = None; role = "user";
            content =
              [ Models.Input_text { text = "hello" };
                Models.Input_audio
                  { audio =
                      Models.Audio_inline "data:audio/wav;base64,aGVsbG8=" };
                Models.Input_audio
                  { audio = Models.Audio_file "file_audio" };
                Models.Input_text { text = "after audio" } ];
            phase = None; passthrough = None }
      in
      let envelope = envelope_new message in
      let expected_content =
        parse
          {|[{"type":"input_text","text":"hello"},{"type":"input_audio","audio_url":"data:audio/wav;base64,aGVsbG8="},{"type":"input_audio","file_id":"file_audio"},{"type":"input_text","text":"after audio"}]|}
      in
      let with_duration content =
        match content with
        | J.Array [ a; b; J.Object fields; d ] ->
            J.Array [ a; b; J.Object (fields @ [ ("duration_ms", J.int 1_000) ]); d ]
        | other -> other
      in
      let response = T.Typed_response_item envelope in
      let compacted =
        T.Typed_compacted
          { compacted_typed_default with
            T.cit_message = "";
            T.cit_replacement_history = Some [ envelope ];
            T.cit_guardian_history = Some [ envelope ] }
      in
      all
        (List.map
           (fun (item, paths) ->
             match T.rollout_item_typed_to_json item with
             | Error _ -> false
             | Ok serialized ->
                 let contents =
                   List.map
                     (fun path ->
                       match path with
                       | `Payload ->
                           field (field serialized "payload") "content"
                       | `Replacement ->
                           field
                             (index
                                (field (field serialized "payload")
                                   "replacement_history")
                                0)
                             "content"
                       | `Guardian ->
                           field
                             (index
                                (field (field serialized "payload")
                                   "guardian_history")
                                0)
                             "content")
                     paths
                 in
                 List.for_all (fun content -> json_eq content expected_content)
                   contents
                 &&
                 let mutated =
                   match (item, serialized) with
                   | T.Typed_response_item _, J.Object fields ->
                       let payload =
                         match field serialized "payload" with
                         | J.Object payload_fields ->
                             J.Object
                               (List.map
                                  (fun (key, value) ->
                                    if key = "content" then
                                      (key, with_duration value)
                                    else (key, value))
                                  payload_fields)
                         | other -> other
                       in
                       J.Object
                         (List.map
                            (fun (key, value) ->
                              if key = "payload" then (key, payload)
                              else (key, value))
                            fields)
                   | T.Typed_compacted _, J.Object fields ->
                       let payload =
                         match field serialized "payload" with
                         | J.Object payload_fields ->
                             J.Object
                               (List.map
                                  (fun (key, value) ->
                                    if
                                      key = "replacement_history"
                                      || key = "guardian_history"
                                    then
                                      ( key,
                                        match value with
                                        | J.Array [ J.Object entry_fields ] ->
                                            J.Array
                                              [ J.Object
                                                  (List.map
                                                     (fun (k, v) ->
                                                       if k = "content" then
                                                         (k, with_duration v)
                                                       else (k, v))
                                                     entry_fields) ]
                                        | other -> other )
                                    else (key, value))
                                  payload_fields)
                         | other -> other
                       in
                       J.Object
                         (List.map
                            (fun (key, value) ->
                              if key = "payload" then (key, payload)
                              else (key, value))
                            fields)
                   | _ -> serialized
                 in
                 (match T.rollout_item_typed_of_json mutated with
                  | Ok restored -> restored = item
                  | Error _ -> false))
           [ (response, [ `Payload ]);
             (compacted, [ `Replacement; `Guardian ]) ]) ) ]

let checks_tests_variants =
  [ ( "rollout_item_variants_preserve_existing_payload_shapes",
      let cwd = Sys.getcwd () in
      let foreign_file_system =
        Models.fs_policy_restricted
          [ Models.fs_entry (Models.Fs_path "file:///C:/workspace/foreign")
              Models.Access_write ]
      in
      let denied_file_system =
        Models.fs_policy_restricted
          [ Models.fs_entry (Models.Fs_glob_pattern "**/private/**")
              Models.Access_deny ]
      in
      let session_meta = Proto.session_meta_default () in
      let turn_context_wire turn_id sandbox_policy permission_profile
          file_system_sandbox_policy model summary =
        J.obj
          ([ ("type", J.some (J.String "turn_context"));
             ("payload",
              J.some
                (J.obj
                   ([ ("turn_id", J.opt (fun v -> J.String v) turn_id);
                      ("cwd", J.some (J.String cwd));
                      ("approval_policy", J.some (J.String "never"));
                      ("sandbox_policy", J.some sandbox_policy);
                      ("permission_profile", J.some permission_profile) ]
                   @ (match file_system_sandbox_policy with
                      | Some policy ->
                          [ ("file_system_sandbox_policy", J.some policy) ]
                      | None -> [])
                   @ [ ("model", J.some (J.String model)) ]
                   @ (match summary with
                      | Some summary -> [ ("summary", J.some (J.String summary)) ]
                      | None -> [])))) ])
      in
      let usage =
        parse
          {|{"input_tokens":10,"cached_input_tokens":2,"cache_write_input_tokens":0,"output_tokens":3,"reasoning_output_tokens":1,"total_tokens":13}|}
      in
      let fixtures =
        [ J.obj
            [ ("type", J.some (J.String "session_meta"));
              ("payload",
               J.some
                 (Proto.session_meta_line_to_json
                    { Proto.meta = session_meta; git = None })) ];
          J.obj
            [ ("type", J.some (J.String "response_item"));
              ("payload",
               J.some
                 (Models.response_item_to_json (response_message "user"))) ];
          parse
            {|{"type":"inter_agent_communication","payload":{"author":"/root","recipient":"/root/child","other_recipients":[],"content":"hello","trigger_turn":false}}|};
          parse
            {|{"type":"inter_agent_communication_metadata","payload":{"trigger_turn":true}}|};
          parse
            {|{"type":"compacted","payload":{"message":"summary","compaction_response_id":null,"latest_token_usage_record":null}}|};
          turn_context_wire None
            (parse {|{"type":"danger-full-access"}|})
            (Models.permission_profile_to_json Models.Permission_disabled)
            None "gpt-5" (Some "auto");
          turn_context_wire (Some "interrupted-turn")
            (parse
               {|{"type":"workspace-write","network_access":false,"exclude_tmpdir_env_var":true,"exclude_slash_tmp":true}|})
            (Models.permission_profile_to_json
               (Models.permission_profile_from_runtime_permissions
                  foreign_file_system Models.Network_restricted))
            (Some (Models.fs_policy_to_json foreign_file_system))
            "gpt-5" (Some "auto");
          turn_context_wire None (parse {|{"type":"read-only"}|})
            (Models.permission_profile_to_json
               (Models.permission_profile_from_runtime_permissions
                  denied_file_system Models.Network_restricted))
            (Some (Models.fs_policy_to_json denied_file_system))
            "gpt-5" None;
          J.obj
            [ ("type", J.some (J.String "token_usage_record"));
              ("payload",
               J.some
                 (J.obj
                    [ ("thread_id",
                       J.some
                         (J.String "0195cda5-433d-7f9a-9d7b-a9f15b60c2e2"));
                      ("turn_id", J.some (J.String "turn-1"));
                      ("session_id",
                       J.some
                         (J.String "0195cda5-433d-7f9a-9d7b-a9f15b60c2e2"));
                      ("root_turn_id", J.some (J.String "turn-1"));
                      ("response_id", J.some (J.String "response-1"));
                      ("usage", J.some usage);
                      ("turn_token_usage", J.some usage);
                      ("thread_token_usage", J.some usage) ])) ];
          parse
            {|{"type":"world_state","payload":{"full":true,"state":{"cwd":"/tmp"}}}|};
          parse
            {|{"type":"security_risk_score","payload":{"scores":{"action_risk":0.92,"data_exfiltration":0.31}}}|};
          parse
            {|{"type":"event_msg","payload":{"type":"warning","message":"heads up"}}|};
          parse
            {|{"type":"retained_context","payload":{"type":"verified_answer","turn_id":"turn-1","call_id":"ask-1","questions":[{"question":"Publish?","answer":"Only privately."}]}}|};
          parse
            {|{"type":"realtime_item","payload":{"id":"segment-1","realtime_session_id":"session-1","type":"transcript_segment","role":"assistant","text":"hello"}}|} ]
      in
      all
        (List.map
           (fun expected ->
             match T.rollout_item_typed_of_json expected with
             | Error _ -> false
             | Ok (T.Typed_turn_context context) ->
                 (* Compatibility fields are caller-supplied (documented
                    delta in Codex_rollout_typed_payloads). *)
                 let payload = field expected "payload" in
                 let encoded_payload =
                   T.turn_context_wire_to_json
                     ~sandbox_policy:(field payload "sandbox_policy")
                     ?file_system_sandbox_policy:
                       (J.find "file_system_sandbox_policy" payload)
                     context
                 in
                 json_eq
                   (J.obj
                      [ ("type", J.some (J.String "turn_context"));
                        ("payload", J.some encoded_payload) ])
                   expected
             | Ok item -> (
                 match T.rollout_item_typed_to_json item with
                 | Ok encoded -> json_eq encoded expected
                 | Error _ -> false))
           fixtures) );
    ( "rollout_item_schema_matches_tagged_payload_and_sibling_metadata",
      let schema = T.rollout_item_schema in
      let variants =
        match field schema "oneOf" with J.Array variants -> variants | _ -> []
      in
      let required_contains variant name =
        match field variant "required" with
        | J.Array required -> List.mem (J.String name) required
        | _ -> false
      in
      let response_item =
        List.find_opt
          (fun variant ->
            json_eq
              (field (field (field variant "properties") "type") "enum")
              (J.Array [ J.String "response_item" ]))
          variants
      in
      match response_item with
      | None -> false
      | Some response_item ->
          let payload_ref =
            J.opt_string (field (field response_item "properties") "payload")
              "$ref"
          in
          let payload =
            match payload_ref with
            | Some reference ->
                let name =
                  String.sub reference 14 (String.length reference - 14)
                in
                field (field schema "definitions") name
            | None -> J.Null
          in
          let compacted = field (field schema "definitions") "CompactedItem" in
          List.length variants = 13
          && List.for_all
               (fun variant ->
                 required_contains variant "type"
                 && required_contains variant "payload")
               variants
          && J.find "metadata" (field response_item "properties") <> None
          && J.find "id_allocation" (field payload "properties") <> None
          && json_eq
               (field
                  (field (field compacted "properties") "replacement_history")
                  "items")
               (J.obj
                  [ ("$ref",
                     J.some (J.String (Option.value payload_ref ~default:""))) ])
          && json_eq
               (field
                  (field (field compacted "properties")
                     "replacement_history_metadata")
                  "items")
               (parse {|{"$ref":"#/definitions/CodexHarnessMetadata"}|})
          && not (required_contains compacted "replacement_history")
          && not (required_contains compacted "replacement_history_metadata") );
    ( "compacted_item_serializes_window_number_and_id",
      let item =
        { compacted_typed_default with
          T.cit_window_number = Some 3L;
          T.cit_first_window_id =
            H.context_window_id_parse "019b3f6e-0000-7000-8000-000000000001";
          T.cit_previous_window_id =
            H.context_window_id_parse "019b3f6e-0000-7000-8000-000000000002";
          T.cit_window_id =
            H.context_window_id_parse "019b3f6e-7a10-7cc3-8b6e-1d09e2f7a001" }
      in
      json_eq (T.compacted_item_typed_to_json item)
        (parse
           {|{"message":"summary","window_number":3,"first_window_id":"019b3f6e-0000-7000-8000-000000000001","previous_window_id":"019b3f6e-0000-7000-8000-000000000002","window_id":"019b3f6e-7a10-7cc3-8b6e-1d09e2f7a001","compaction_response_id":null,"latest_token_usage_record":null}|}) );
    ( "model_id_ordinals_resume_at_the_checkpoint_and_advance_for_local_items",
      let record ordinal =
        Printf.sprintf
          {|{"type":"response_item","payload":{"type":"message","role":"assistant","content":[],"id":"external","id_allocation":{"salt":"item","ordinal":%d,"value":3}}}|}
          ordinal
        |> parse
      in
      let source ordinal =
        Printf.sprintf
          {|{"id":{"turn_id":"turn","message_id":"external","role":"assistant"},"revision":{"id":"retained_item007","id_allocation":{"prefix":"retained","salt":"item","ordinal":%d,"value":7}},"complete":true}|}
          ordinal
        |> parse
      in
      let tail =
        match record 24 with
        | J.Object fields ->
            J.Object
              (fields
              @ [ ("metadata",
                   J.obj
                     [ ("retained_source", J.some (source 25));
                       ("guardian_sources", J.some (J.Array [ source 300 ]));
                       ("guardian_review_ids",
                        J.some
                          (J.Array
                             [ parse
                                 {|{"id":"review_item008","id_allocation":{"prefix":"review","salt":"item","ordinal":301,"value":8}}|} ])) ]) ])
        | other -> other
      in
      let compacted =
        J.obj
          [ ("type", J.some (J.String "compacted"));
            ("payload",
             J.some
               (J.obj
                  [ ("message", J.some (J.String ""));
                    ("window_number", J.some (J.int 4));
                    ("window_id",
                     J.some
                       (parse {|{"salt":"window","ordinal":4,"value":812}|}));
                    ("replacement_history",
                     J.some (J.Array [ field (record 8) "payload" ]));
                    ("resume_metadata",
                     J.some (parse {|{"next_item_ordinal":24,"multi_agent_version":null,"last_started_turn_id":null,"previous_turn_settings":null}|})) ])) ]
      in
      let decode wire =
        match R.rollout_item_of_json wire with Ok item -> item | Error _ -> assert false
      in
      let records = List.map decode [ record 19; compacted; tail ] in
      let stamped_next, stamped = H.stamp_item_ordinals_full 25L records in
      H.next_model_id_ordinals_full [] = (0L, 0L)
      && H.next_model_id_ordinals_full [ List.nth records 1 ] = (24L, 5L)
      && H.next_model_id_ordinals_full (List.tl records) = (26L, 5L)
      && H.next_model_id_ordinals_full records = (26L, 5L)
      && stamped_next = 26L
      && H.next_model_id_ordinals_full [ List.nth stamped 1 ] = (25L, 5L) );
    ( "structured_window_ids_round_trip_in_session_metadata_and_compaction",
      let uuid = "019020ef-10ff-7000-8000-000000000001" in
      let meta =
        P.session_context_window_of_json
          (J.obj [ ("window_id", J.some (J.String uuid)) ])
      in
      let first = parse {|{"salt":"window","ordinal":0,"value":42}|} in
      let previous = parse {|{"salt":"window","ordinal":1,"value":456}|} in
      let current = parse {|{"salt":"window","ordinal":2,"value":7}|} in
      let header = J.obj [ ("window_id", J.some first) ] in
      let structured_meta = P.session_context_window_of_json header in
      let compacted_wire =
        J.obj
          [ ("message", J.some (J.String "summary"));
            ("window_number", J.some (J.int 2));
            ("first_window_id", J.some first);
            ("previous_window_id", J.some previous);
            ("window_id", J.some current) ]
      in
      (match meta with
       | Some meta -> (
           match H.context_window_id_validated meta.P.scw_window_id with
           | Some id ->
               H.context_window_id_to_string id = uuid
               && H.context_window_id_allocation id = None
           | None -> false)
       | None -> false)
      && (match structured_meta with
          | Some meta ->
              H.context_window_id_to_string meta.P.scw_window_id = "window042"
              && json_eq (P.session_context_window_to_json meta) header
          | None -> false)
      && (match T.compacted_item_typed_of_json compacted_wire with
          | Ok item ->
              let id =
                Option.bind item.cit_window_id H.context_window_id_validated
              in
              (match id with
               | Some id ->
                   H.context_window_id_to_string id = "window007"
                   && (match H.context_window_id_allocation id with
                       | Some allocation -> allocation.P.mfi_ordinal = 2L
                       | None -> false)
               | None -> false)
              &&
              let wire = T.compacted_item_typed_to_json item in
              json_eq (field wire "first_window_id") first
              && json_eq (field wire "previous_window_id") previous
              && json_eq (field wire "window_id") current
          | Error _ -> false) );
    ( "compacted_item_migrates_legacy_numeric_window_id",
      match
        T.compacted_item_typed_of_json
          (parse {|{"message":"summary","window_id":3}|})
      with
      | Ok item ->
          item
          = { compacted_typed_default with T.cit_window_number = Some 3L }
      | Error _ -> false );
    ( "copied_history_uses_persisted_history_mode",
      let thread_id = "00000000-0000-0000-0000-000000000001" in
      let session_meta =
        R.Item_session_meta
          { Proto.meta =
              { (Proto.session_meta_default ()) with
                session_id = thread_id; id = thread_id;
                history_mode = Proto.History_legacy };
            git = None }
      in
      H.initial_history_get_history_mode
        (R.Initial_resumed
           { conversation_id = thread_id; history = [ session_meta ];
             rollout_path = None })
        Proto.History_paginated
      = Proto.History_legacy
      && H.initial_history_get_history_mode
           (R.Initial_forked [ session_meta ]) Proto.History_paginated
         = Proto.History_legacy
      && H.initial_history_get_history_mode R.Initial_new
           Proto.History_paginated
         = Proto.History_paginated
      && H.initial_history_get_history_mode
           (R.Initial_resumed
              { conversation_id = thread_id; history = [];
                rollout_path = None })
           Proto.History_paginated
         = Proto.History_paginated );
    ( "multi_agent_version_uses_newest_present_session_meta_value",
      let thread_id = "67e55044-10b1-426f-9247-bb680e5fe0c8" in
      let meta multi_agent_version =
        R.Item_session_meta
          { Proto.meta =
              { (Proto.session_meta_default ()) with
                session_id = thread_id; id = thread_id; multi_agent_version };
            git = None }
      in
      H.multi_agent_version_from_items
        [ meta (Some Proto.Multi_v2); meta None ] (Some thread_id)
      = Some Proto.Multi_v2 );
    ( "multi_agent_version_uses_compaction_metadata_without_turn_context",
      let compacted =
        match
          R.rollout_item_of_json
            (parse
               {|{"type":"compacted","payload":{"message":"summary","replacement_history":[],"window_number":1,"resume_metadata":{"multi_agent_version":"v2","last_started_turn_id":null,"previous_turn_settings":null}}}|})
        with
        | Ok item -> item
        | Error _ -> assert false
      in
      H.initial_history_get_multi_agent_version (R.Initial_forked [ compacted ])
      = Some Proto.Multi_v2 );
    ( "dynamic_tools_updates_survive_replay_and_explicit_clear",
      let tool name : Proto.dynamic_tool_spec =
        Proto.Dynamic_function
          { name; description = "Check the release.";
            input_schema = parse {|{"type":"object","properties":{}}|};
            output_schema = None; defer_loading = false }
      in
      let thread_id = "00000000-0000-7000-8000-0000000000d1" in
      let session_meta =
        R.Item_session_meta
          { Proto.meta =
              { (Proto.session_meta_default ()) with
                id = thread_id; dynamic_tools = Some [ tool "check_release" ] };
            git = None }
      in
      let replacement = tool "check_deployment" in
      let checkpoint owner tools =
        match
          R.rollout_item_of_json
            (J.obj
               [ ("type", J.some (J.String "compacted"));
                 ("payload",
                  J.some
                    (J.obj
                       [ ("message", J.some (J.String "summary"));
                         ("replacement_history", J.some (J.Array []));
                         ("window_number", J.some (J.int 1));
                         ("resume_metadata",
                          J.some
                            (J.obj
                               [ ("multi_agent_version", J.some J.Null);
                                 ("last_started_turn_id", J.some J.Null);
                                 ("previous_turn_settings", J.some J.Null);
                                 ("dynamic_tools",
                                  J.some
                                    (J.obj
                                       [ ("thread_id",
                                          J.some (J.String owner));
                                         ("tools",
                                          J.some
                                            (J.Array
                                               (List.map
                                                  Proto.dynamic_tool_spec_to_json
                                                  tools))) ])) ])) ])) ])
        with
        | Ok item -> item
        | Error _ -> assert false
      in
      let items =
        ref [ session_meta; checkpoint "00000000-0000-7000-8000-0000000000f1" [ replacement ] ]
      in
      let initial_ok =
        H.latest_dynamic_tools_full !items = Some [ tool "check_release" ]
      in
      let replay items =
        List.filter_map
          (fun item ->
            match R.rollout_item_of_json (R.rollout_item_to_json item) with
            | Ok item -> Some item
            | Error _ -> None)
          items
      in
      initial_ok
      && all
           (List.concat_map
              (fun expected ->
                List.map
                  (fun item ->
                    items :=
                      !items
                      @ [ checkpoint thread_id [ tool "check_release" ]; item;
                          session_meta;
                          R.Item_dynamic_tools_updated
                            { thread_id = "00000000-0000-7000-8000-0000000000f1";
                              tools = [ tool "check_release" ] };
                          checkpoint "00000000-0000-7000-8000-0000000000f1" [ tool "check_release" ] ];
                    let replayed = replay !items in
                    H.initial_history_get_dynamic_tools
                      (R.Initial_forked replayed)
                    = Some expected
                    && H.initial_history_get_dynamic_tools
                         (R.Initial_resumed
                            { conversation_id = thread_id;
                              history = replayed; rollout_path = None })
                       = Some expected)
                  [ checkpoint thread_id expected;
                    R.Item_dynamic_tools_updated
                      { thread_id; tools = expected } ])
              [ [ replacement ]; [] ]) ) ]

let checks = checks_tests_wire @ checks_tests_envelope @ checks_tests_variants

let check_count = List.length checks
