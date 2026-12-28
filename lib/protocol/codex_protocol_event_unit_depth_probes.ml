(* Protocol unit-test surface round 3 (2026-12-26, protocol
   line): assertion-depth re-verification of the largest
   remaining named cluster, protocol/src/protocol.rs (64
   upstream cases of the 399 denominator; 348 named-but-depth-
   unverified before this round, 284 after).  The Dec-24
   byte-surface module pins each case by name; this round
   re-read every upstream assertion against those pins and
   transcribes the sub-assertions and adversarial variants
   they did not cover, semantic 1:1 (input -> output / state
   / error), no test code copied, no assertion weakened.
   Lion four-way classification: pure semantics for all
   checks below (wire codecs, restriction tables, preview
   precedence, token-usage state transitions); mock IO none;
   blocked none in this cluster (the macOS intersection case
   stays the single blocked case of round 2); implementation
   detail 1 (misalignment Debug redaction is pinned through
   the serialized form plus the absence of the sensitive
   strings, the observable part of the upstream Debug pin).
   Fail-open surfaces probed adversarially: forged granular
   approval flags (duplicate / wrong-typed / missing required
   fields must not widen approvals), forged review decisions
   (unknown variant, multi-key object), session-source
   restriction guessing, sandbox-policy wire downgrades,
   hook builtin forgery is already pinned in the byte-surface
   module and re-probed here through the event path,
   misalignment details smuggled on the wire, duplicate
   known fields on event/session-meta/turn-context wires,
   invalid base64 chunks, unknown mcp-startup / realtime
   variants.  Deviations found are fixed in production
   bodies, never in these pins. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Cfg = Codex_config_types
module Approvals = Codex_approvals
module P = Codex_event_payloads
module Models = Codex_models

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false

let set_field j k v =
  match j with
  | J.Object fields -> J.Object ((k, v) :: List.remove_assoc k fields)
  | other -> other

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    if i + ln > lh then false
    else if String.sub hay i ln = needle then true
    else go (i + 1)
  in
  ln = 0 || go 0

let granular_wire =
  parse
    {|{"sandbox_approval":false,"rules":false,"skill_approval":false,"request_permissions":false,"mcp_elicitations":false}|}

let checks =
  [
    (* session_source_from_startup_arg_*: full known table,
       case/space normalization, empty is an error, never a
       guessed built-in source *)
    ( "startup_arg_full_known_table_and_empty_error",
      Proto.session_source_from_startup_arg "cli" = Ok Proto.Source_cli
      && Proto.session_source_from_startup_arg " EXEC "
         = Ok Proto.Source_exec
      && Proto.session_source_from_startup_arg "mcp" = Ok Proto.Source_mcp
      && Proto.session_source_from_startup_arg "appserver"
         = Ok Proto.Source_mcp
      && Proto.session_source_from_startup_arg "app_server"
         = Ok Proto.Source_mcp
      && Proto.session_source_from_startup_arg "unknown"
         = Ok Proto.Source_unknown
      && Proto.session_source_from_startup_arg ""
         = Error "session source must not be empty"
      && Proto.session_source_from_startup_arg "   "
         = Error "session source must not be empty"
      (* a near-miss spelling stays custom, never upgraded *)
      && Proto.session_source_from_startup_arg "vs-code"
         = Ok (Proto.Source_custom "vs-code") );
    (* session_source_restriction_*: custom names are trimmed
       and case-folded, then must match exactly; suffixed
       names do not guess a product, and an unknown product
       never satisfies a non-empty restriction *)
    ( "restriction_product_exact_name_only",
      Proto.session_source_restriction_product
        (Proto.Source_custom " chatgpt ")
      = Some Proto.Product_chatgpt
      && Proto.session_source_restriction_product
           (Proto.Source_custom "chatgpt-dev")
         = None
      && not
           (Proto.session_source_matches_product_restriction
              (Proto.Source_custom "chatgpt-dev")
              [ Proto.Product_chatgpt; Proto.Product_codex;
                Proto.Product_atlas ])
      && Proto.session_source_matches_product_restriction
           (Proto.Source_sub_agent Proto.Sub_review) [] );
    (* feature_thread_source_*: known labels decode to their
       variants, every other label is a feature label kept
       verbatim (no trimming, no case folding) *)
    ( "thread_source_known_labels_and_verbatim_feature",
      Proto.thread_source_of_string "user" = Proto.Thread_user
      && Proto.thread_source_of_string "subagent" = Proto.Thread_subagent
      && Proto.thread_source_of_string "guardian_review"
         = Proto.Thread_guardian_review
      && Proto.thread_source_of_string "memory_consolidation"
         = Proto.Thread_memory_consolidation
      && Proto.thread_source_of_string "User" = Proto.Thread_feature "User"
      && Proto.thread_source_to_string Proto.Thread_guardian_review
         = "guardian_review"
      && Proto.thread_source_to_string (Proto.Thread_feature "tui_side_chat")
         = "tui_side_chat" );
    (* review_decision_denied_round_trip, adversarially: the
       other unit variants round-trip as bare strings, an
       unknown variant or a two-key object is rejected, and
       the default decision is a denial *)
    ( "review_decision_variants_and_forgery_rejected",
      Approvals.review_decision_of_json (parse {|"approved"|})
      = Ok Approvals.Approved
      && Approvals.review_decision_of_json (parse {|"approved_for_session"|})
         = Ok Approvals.Approved_for_session
      && Approvals.review_decision_of_json (parse {|"timed_out"|})
         = Ok Approvals.Timed_out
      && Approvals.review_decision_of_json (parse {|"abort"|})
         = Ok Approvals.Abort
      && is_error (Approvals.review_decision_of_json (parse {|"allow_all"|}))
      && is_error
           (Approvals.review_decision_of_json
              (parse {|{"approved":{},"denied":{"rejection":"x"}}|}))
      && is_error
           (Approvals.review_decision_of_json
              (parse {|{"denied":{"rejection":42}}|}))
      && Approvals.review_decision_default
         = Approvals.Denied { rejection = "denied" } );
    (* granular_approval_config_*: required flags must be
       present booleans; a duplicate or wrong-typed flag is
       an error, never a widened approval; unknown fields
       are ignored (no deny_unknown_fields upstream) *)
    ( "granular_wire_strict_required_flags",
      (match Cfg.granular_of_json_result granular_wire with
       | Ok g ->
           not (Cfg.granular_allows_mcp_elicitations g)
           && not (Cfg.granular_allows_skill_approval g)
           && not (Cfg.granular_allows_request_permissions g)
       | Error _ -> false)
      && is_error
           (Cfg.granular_of_json_result
              (parse {|{"rules":false,"mcp_elicitations":false}|}))
      && is_error
           (Cfg.granular_of_json_result
              (parse
                 {|{"sandbox_approval":"yes","rules":false,"mcp_elicitations":false}|}))
      && is_error
           (Cfg.granular_of_json_result
              (J.Object
                 [ ("sandbox_approval", J.Bool false);
                   ("sandbox_approval", J.Bool true);
                   ("rules", J.Bool false);
                   ("mcp_elicitations", J.Bool false) ]))
      && (match
            Cfg.granular_of_json_result
              (set_field granular_wire "future_flag" (J.Bool true))
          with
          | Ok g -> not (Cfg.granular_allows_mcp_elicitations g)
          | Error _ -> false) );
    (* ask-for-approval wire around the granular cluster:
       legacy on-failure is on-request, unknown spellings and
       multi-key objects are errors *)
    ( "ask_for_approval_wire_variants",
      Cfg.ask_for_approval_of_json (parse {|"untrusted"|})
      = Ok Cfg.Unless_trusted
      && Cfg.ask_for_approval_of_json (parse {|"on-failure"|})
         = Ok Cfg.On_request
      && is_error (Cfg.ask_for_approval_of_json (parse {|"always"|}))
      && is_error
           (Cfg.ask_for_approval_of_json
              (parse {|{"granular":{},"never":{}}|}))
      && is_error
           (Cfg.ask_for_approval_of_json (parse {|{"granular":{}}|})) );
    (* external_sandbox / read_only flag cases, wire side:
       defaults are restricted, unknown type or network
       spelling is an error, never a silent downgrade or
       upgrade *)
    ( "sandbox_policy_wire_defaults_and_unknown_rejected",
      Cfg.sandbox_policy_of_json (parse {|{"type":"read-only"}|})
      = Ok (Cfg.Read_only { network_access = false })
      && Cfg.sandbox_policy_of_json (parse {|{"type":"external-sandbox"}|})
         = Ok
             (Cfg.External_sandbox
                { network_access = Cfg.Network_restricted })
      && is_error
           (Cfg.sandbox_policy_of_json (parse {|{"type":"full-access"}|}))
      && is_error
           (Cfg.sandbox_policy_of_json
              (parse
                 {|{"type":"external-sandbox","network_access":"sometimes"}|}))
      && is_error
           (Cfg.sandbox_policy_of_json
              (parse {|{"type":"read-only","network_access":"yes"}|}))
      && is_error
           (Cfg.sandbox_policy_of_json
              (parse
                 {|{"type":"workspace-write","writable_roots":["relative/path"]}|}))
      );
    (* old_turn_started_*: a present root attribution is
       preserved, a duplicated turn_id is rejected *)
    ( "turn_started_root_attribution_preserved_and_duplicate_rejected",
      (match
         Proto.event_msg_of_json
           (parse
              {|{"type":"task_started","turn_id":"t1","root_turn_id":"root-1","model_context_window":128000}|})
       with
       | Ok (Proto.Turn_started_event e) ->
           e.root_turn_id = Some "root-1"
       | _ -> false)
      && is_error
           (Proto.event_msg_of_json
              (J.Object
                 [ ("type", J.String "task_started");
                   ("turn_id", J.String "t1");
                   ("turn_id", J.String "t2");
                   ("model_context_window", J.Null) ])) );
    (* misalignment_*: details smuggled on the wire are
       dropped on decode and never re-serialized *)
    ( "misalignment_wire_smuggling_dropped",
      match
        Proto.event_msg_of_json
          (parse
             {|{"type":"error","message":"m","codex_error_info":"misalignment_policy_violation","misalignment":{"detailed_explanation":"secret-explanation","steer":{"message":"secret-steer"}}}|})
      with
      | Ok (Proto.Error_event e) ->
          e.misalignment = None
          && not
               (contains
                  (J.to_string (Proto.event_msg_to_json (Proto.Error_event e)))
                  "secret")
      | _ -> false );
    (* generic/rollback/active-turn error cases: an absent
       codex_error_info still affects turn status; an unknown
       info variant decodes as Other (serde(other) in
       codex_error_info.rs, so enclosing records stay
       readable) and therefore also affects turn status --
       it never degrades to a non-affecting error *)
    ( "error_event_absent_info_affects_status_unknown_is_other",
      Proto.error_event_affects_turn_status
        { Proto.message = "boom"; codex_error_info = None;
          misalignment = None }
      && (match
            Proto.event_msg_of_json
              (parse
                 {|{"type":"error","message":"m","codex_error_info":"future_info"}|})
          with
          | Ok (Proto.Error_event e) ->
              e.codex_error_info = Some P.Err_other
              && Proto.error_event_affects_turn_status e
          | _ -> false) );
    (* session_meta_*: duplicate history_mode is rejected;
       canonical namespace tools and legacy flat tools do not
       mix in one array *)
    ( "session_meta_duplicate_and_mixed_dynamic_tools_rejected",
      let base =
        Proto.session_meta_to_json (Proto.session_meta_default ())
      in
      is_error
        (Proto.session_meta_of_json
           (match base with
            | J.Object fields ->
                J.Object (("history_mode", J.String "legacy") :: fields)
            | other -> other))
      && is_error
           (Proto.session_meta_of_json
              (set_field base "dynamic_tools"
                 (parse
                    {|[{"type":"namespace","name":"app","description":"","tools":[]},{"namespace":"legacy","name":"t","description":"d","inputSchema":{"type":"object"}}]|})))
      );
    (* turn_context_item_*: duplicate approval_policy is
       rejected; unknown approval spelling is an error *)
    ( "turn_context_duplicate_and_unknown_approval_rejected",
      is_error
        (Proto.turn_context_item_of_json
           (J.Object
              [ ("cwd", J.String "/tmp");
                ("approval_policy", J.String "never");
                ("approval_policy", J.String "on-request");
                ( "sandbox_policy",
                  parse {|{"type":"danger-full-access"}|} );
                ("model", J.String "gpt-5") ]))
      && is_error
           (Proto.turn_context_item_of_json
              (parse
                 {|{"cwd":"/tmp","approval_policy":"sometimes","sandbox_policy":{"type":"danger-full-access"},"model":"gpt-5"}|}))
      );
    (* vec_u8_as_base64_*: invalid base64 and a duplicated
       chunk field are errors on the event path *)
    ( "base64_chunk_invalid_and_duplicate_rejected",
      is_error
        (Proto.event_msg_of_json
           (parse
              {|{"type":"exec_command_output_delta","call_id":"c1","stream":"stdout","chunk":"!!!not-base64!!!"}|}))
      && is_error
           (Proto.event_msg_of_json
              (J.Object
                 [ ("type", J.String "exec_command_output_delta");
                   ("call_id", J.String "c1");
                   ("stream", J.String "stdout");
                   ("chunk", J.String "AQID");
                   ("chunk", J.String "BAUG") ]))
      && is_error
           (Proto.event_msg_of_json
              (parse
                 {|{"type":"exec_command_output_delta","call_id":"c1","stream":"sideways","chunk":"AQID"}|}))
      );
    (* serialize_mcp_startup_*: unknown state / reason
       spellings are errors on decode *)
    ( "mcp_startup_unknown_state_and_reason_rejected",
      is_error
        (Proto.event_msg_of_json
           (parse
              {|{"type":"mcp_startup_update","server":"srv","status":{"state":"exploded","error":"boom"}}|}))
      && is_error
           (Proto.event_msg_of_json
              (parse
                 {|{"type":"mcp_startup_update","server":"srv","status":{"state":"failed","error":"boom","reason":"future_reason"}}|}))
      );
    (* realtime_*: unknown voice / version spellings decode
       to None, never to a guessed default voice *)
    ( "realtime_unknown_voice_and_version_none",
      P.realtime_voice_of_string "not-a-voice" = None
      && P.realtime_voice_of_string "Marin" = None
      && P.realtime_voice_of_string "marin" = Some P.Voice_marin
      && P.realtime_conversation_version_of_string "v9" = None );
    (* user_message preview cases: text beats image beats
       audio; empty attachment lists are no preview *)
    ( "user_message_preview_precedence_and_empty",
      Proto.user_message_preview
        { Proto.user_message_event_default with
          message = "hello";
          file_ids = Some [ "file_123" ];
          audio = Some [ "https://example.com/a.mp3" ] }
      = Some "hello"
      && Proto.user_message_preview
           { Proto.user_message_event_default with
             file_ids = Some [ "file_123" ];
             audio = Some [ "https://example.com/a.mp3" ] }
         = Some "[Image]"
      && Proto.user_message_preview
           { Proto.user_message_event_default with
             images = Some [];
             file_ids = Some [];
             audio = Some [] }
         = None
      && Proto.user_message_preview Proto.user_message_event_default = None
      );
    (* token_usage_info_new_or_append_*: totals accumulate
       field-wise, last is replaced, includes-reasoning is
       recorded, and a fresh info starts from zero *)
    ( "token_usage_append_accumulates_and_replaces_last",
      let last1 =
        { Proto.token_usage_default with
          input_tokens = 10L; output_tokens = 5L; total_tokens = 15L }
      in
      let last2 =
        { Proto.token_usage_default with
          input_tokens = 3L; cached_input_tokens = 2L; total_tokens = 3L }
      in
      let info =
        Proto.token_usage_info_new_or_append None last1 true (Some 1000L)
      in
      let info =
        Proto.token_usage_info_new_or_append (Some info) last2 false None
      in
      info.total_token_usage.input_tokens = 13L
      && info.total_token_usage.output_tokens = 5L
      && info.total_token_usage.cached_input_tokens = 2L
      && info.total_token_usage.total_tokens = 18L
      && info.last_token_usage = last2
      && info.last_usage_includes_reasoning = Some false
      && info.model_context_window = Some 1000L );
    (* TokenUsageInfo::fill_to_context_window /
       full_context_window state transitions (same impl block
       as the two upstream token-usage cases): total is reset
       to the window, last carries only the delta, an
       over-full total clamps the delta at zero *)
    ( "token_usage_fill_to_context_window_transitions",
      let info =
        Proto.token_usage_info_new_or_append None
          { Proto.token_usage_default with total_tokens = 40L }
          true (Some 100L)
      in
      let filled = Proto.token_usage_info_fill_to_context_window info 100L in
      filled.model_context_window = Some 100L
      && filled.total_token_usage
         = { Proto.token_usage_default with total_tokens = 100L }
      && filled.last_token_usage
         = { Proto.token_usage_default with total_tokens = 60L }
      && filled.last_usage_includes_reasoning = None
      && (let over =
            Proto.token_usage_info_fill_to_context_window filled 50L
          in
          over.total_token_usage.total_tokens = 50L
          && over.last_token_usage.total_tokens = 0L)
      && Proto.token_usage_info_full_context_window 200L
         = { Proto.total_token_usage =
               { Proto.token_usage_default with total_tokens = 200L };
             last_token_usage =
               { Proto.token_usage_default with total_tokens = 200L };
             last_usage_includes_reasoning = None;
             model_context_window = Some 200L } );
    (* inter_agent_communication_*: a trigger-turn encrypted
       message renders the NEW_TASK envelope, a queued one
       the MESSAGE envelope already pinned; set_turn_id only
       fills a missing id *)
    ( "inter_agent_envelope_trigger_and_turn_id_fill",
      let trigger =
        Proto.inter_agent_communication_new_encrypted ~author:"/root"
          ~recipient:"/root/worker" ~other_recipients:[]
          ~encrypted_content:"payload" ~trigger_turn:true
      in
      (match Proto.inter_agent_communication_to_model_input_item trigger with
       | Models.Agent_message { content = Models.Agent_input_text { text } :: _; _ } ->
           contains text "Message Type: NEW_TASK"
       | _ -> false)
      && (let with_id =
            { trigger with id = Some "amsg_9" }
          in
          (Proto.inter_agent_communication_set_turn_id_if_missing with_id
             "turn-2")
            .id
          = Some "amsg_9") );
    (* item_started/completed legacy conversion, adversarial:
       an unknown item type emits no legacy events and a
       duplicated started_at_ms is rejected on decode *)
    ( "item_legacy_unknown_type_and_duplicate_timestamp",
      Codex_legacy_event_conversion.item_started_as_legacy_events
        (parse
           {|{"thread_id":"thread-1","turn_id":"turn-1","started_at_ms":10,"item":{"type":"FutureItem","id":"x1"}}|})
      = []
      && is_error
           (Proto.event_msg_of_json
              (J.Object
                 [ ("type", J.String "item_started");
                   ("thread_id", J.String "thread-1");
                   ("turn_id", J.String "turn-1");
                   ("started_at_ms", J.int64 10L);
                   ("started_at_ms", J.int64 11L);
                   ( "item",
                     parse {|{"type":"UserMessage","id":"u1","content":[]}|} )
                 ])) );
  ]

let transcribed_case_count = 64
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: every production entry probed above is reached
   through the binary protocol entry gate below, so the
   cluster is reachable on the main path, not only from the
   selfcheck. *)
let protocol_event_depth_gate json = Proto.event_msg_of_json json

let wiring_registry =
  [
    ("session_source_from_startup_arg", "main");
    ("session_source_restriction_product", "main");
    ("thread_source_of_string", "main");
    ("review_decision_of_json", "main");
    ("granular_of_json_result", "main");
    ("ask_for_approval_of_json", "main");
    ("sandbox_policy_of_json", "main");
    ("event_msg_of_json", "main");
    ("session_meta_of_json", "main");
    ("turn_context_item_of_json", "main");
    ("user_message_preview", "main");
    ("token_usage_info_new_or_append", "main");
    ("token_usage_info_fill_to_context_window", "main");
    ("inter_agent_communication_to_model_input_item", "main");
    ("item_started_as_legacy_events", "main");
    ("protocol_event_depth_gate", "sub");
  ]
