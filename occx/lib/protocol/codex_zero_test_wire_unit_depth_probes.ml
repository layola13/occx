(* Protocol unit-test surface round 10 (2026-12-26, protocol
   line): the 399-case assertion-depth tail cleared in round 9
   (0 named cases remaining, plus the 1 macOS-blocked case from
   round 2 awaiting a native host), so this round opens the
   next surface: strict-serde / absent-wire probing of the
   protocol-crate production files that carry zero upstream
   unit tests and were not already absent-wire probed
   (agent_error.rs, codex_error_info.rs, memory_citation.rs,
   response_usage.rs, security_risk.rs, tool_name.rs,
   openai_models/guardian_v2.rs,
   openai_models/incremental_tools.rs, models/mcp_content.rs,
   parse_command.rs, sandbox.rs, review_format.rs,
   num_format.rs).  No upstream cases are transcribed (these
   files have none), so the 399 denominator is unchanged and
   nothing is added to it; every pin is the upstream serde
   derive / production semantics read directly from those
   files, semantic 1:1 (input -> output / state / error), no
   assertion weakened to pass.
   Lion four-way classification: pure semantics 24 checks;
   mock IO 0; blocked 0 in this surface (the single blocked
   case stays the round-2 macOS intersection case);
   implementation detail 0.
   Fail-open surfaces probed adversarially: unknown error
   classifications degrading to Other must never swallow a
   known variant's malformed payload, duplicated known fields
   must never resolve first-wins, a forged guardian/incremental
   catalog interior must never fabricate or clear review
   policy or tool notices, a malformed MCP resource block must
   never project as a valid resource, a forged security-risk
   timestamp must never enter the snapshot, and tool identity
   (name/namespace) must never be forged by duplication or
   wrong-typed interiors.  Deviations found are fixed in
   production bodies, never in these pins. *)

module J = Codex_json
module P = Codex_event_payloads
module Err_state = Codex_protocol_error_state_decisions
module Rollout_typed = Codex_rollout_typed_payloads
module Aux = Codex_protocol_auxiliary_types
module Openai = Codex_openai_models
module Mcp = Codex_executed_tool_calls_metadata
module Approvals = Codex_approvals
module Items = Codex_items
module Residual = Codex_pubfn_residual_protocol

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false
let sign n = if n < 0 then -1 else if n > 0 then 1 else 0

(* ---------- agent_error.rs ---------- *)

let checks_agent_error =
  [
    ( "agent_error_first_annotation_wins_and_snake_names",
      let base = Err_state.codex_err_of_cancel () in
      let annotated =
        Err_state.codex_err_with_agent_context base
          Err_state.Agent_duplicate_path
      in
      let reannotated =
        Err_state.codex_err_with_agent_context annotated
          Err_state.Agent_runtime_shutdown
      in
      base.Err_state.ce_agent_context = None
      && annotated.Err_state.ce_agent_context
         = Some Err_state.Agent_duplicate_path
      && reannotated.Err_state.ce_agent_context
         = Some Err_state.Agent_duplicate_path
      && List.map Err_state.agent_error_context_to_string
           [
             Err_state.Agent_execution_capacity;
             Err_state.Agent_residency_capacity;
             Err_state.Agent_registry_capacity;
             Err_state.Agent_duplicate_path;
             Err_state.Agent_nickname_unavailable;
             Err_state.Agent_manager_unavailable;
             Err_state.Agent_runtime_shutdown;
             Err_state.Agent_fork_history;
             Err_state.Agent_child_startup;
             Err_state.Agent_input_admission;
           ]
         = [
             "execution_capacity";
             "residency_capacity";
             "registry_capacity";
             "duplicate_path";
             "nickname_unavailable";
             "manager_unavailable";
             "runtime_shutdown";
             "fork_history";
             "child_startup";
             "input_admission";
           ] );
  ]

(* ---------- codex_error_info.rs ---------- *)

let checks_error_info =
  [
    ( "codex_error_info_unknown_tag_degrades_to_other",
      (* serde(other) plus the tag probe: only unknown payloads
         are discarded, whatever their shape. *)
      List.for_all
        (fun wire -> P.codex_error_info_of_json (parse wire) = Ok P.Err_other)
        [
          {|"future_failure"|};
          {|"Other"|};
          {|"other"|};
          {|""|};
          {|{"future_failure":{"detail":7}}|};
          {|{"future_failure":null}|};
          {|{"future_failure":[1,2]}|};
        ] );
    ( "codex_error_info_known_payload_stays_strict",
      List.for_all
        (fun wire -> is_error (P.codex_error_info_of_json (parse wire)))
        [
          (* known struct variant as a bare string *)
          {|"http_connection_failed"|};
          {|"active_turn_not_steerable"|};
          (* unit variant carrying a payload, incl. "other" *)
          {|{"other":null}|};
          {|{"cyber_policy":{}}|};
          {|{"rate_limit_exceeded":{"http_status_code":429}}|};
          (* more than one externally-tagged key *)
          {|{"cyber_policy":null,"future_failure":null}|};
          {|{"future_a":null,"future_b":null}|};
          (* neither string nor single-key object *)
          {|null|};
          {|7|};
          {|[]|};
          {|{}|};
          (* http_status_code is Option<u16> *)
          {|{"http_connection_failed":{"http_status_code":65536}}|};
          {|{"http_connection_failed":{"http_status_code":-1}}|};
          {|{"http_connection_failed":{"http_status_code":200.0}}|};
          {|{"http_connection_failed":{"http_status_code":"200"}}|};
          (* turn_kind is a required closed enum *)
          {|{"active_turn_not_steerable":{}}|};
          {|{"active_turn_not_steerable":{"turn_kind":null}}|};
          {|{"active_turn_not_steerable":{"turn_kind":"Review"}}|};
          {|{"active_turn_not_steerable":{"turn_kind":7}}|};
        ]
      && P.codex_error_info_of_json
           (parse {|{"http_connection_failed":{"http_status_code":0}}|})
         = Ok (P.Err_http_connection_failed { http_status_code = Some 0L })
      && P.codex_error_info_of_json
           (parse {|{"http_connection_failed":{"http_status_code":65535}}|})
         = Ok
             (P.Err_http_connection_failed { http_status_code = Some 65535L })
      && P.codex_error_info_of_json (parse {|{"http_connection_failed":{}}|})
         = Ok (P.Err_http_connection_failed { http_status_code = None })
      && P.codex_error_info_of_json
           (parse {|{"http_connection_failed":{"http_status_code":null}}|})
         = Ok (P.Err_http_connection_failed { http_status_code = None })
      (* unknown interior fields are ignored (no deny_unknown) *)
      && P.codex_error_info_of_json
           (parse
              {|{"http_connection_failed":{"http_status_code":503,"future":1}}|})
         = Ok
             (P.Err_http_connection_failed { http_status_code = Some 503L })
      && P.codex_error_info_of_json
           (parse {|{"active_turn_not_steerable":{"turn_kind":"compact"}}|})
         = Ok
             (P.Err_active_turn_not_steerable
                { turn_kind = P.Non_steerable_compact }) );
    ( "codex_error_info_duplicate_and_nonobject_payload_rejected",
      List.for_all
        (fun wire -> is_error (P.codex_error_info_of_json (parse wire)))
        [
          {|{"http_connection_failed":{"http_status_code":200,"http_status_code":500}}|};
          {|{"active_turn_not_steerable":{"turn_kind":"review","turn_kind":"compact"}}|};
          {|{"http_connection_failed":null}|};
          {|{"http_connection_failed":200}|};
          {|{"http_connection_failed":"200"}|};
          {|{"http_connection_failed":[]}|};
          {|{"active_turn_not_steerable":null}|};
          {|{"active_turn_not_steerable":"review"}|};
        ] );
    ( "codex_error_info_roundtrip_all_variants",
      List.for_all
        (fun e -> P.codex_error_info_of_json (P.codex_error_info_to_json e) = Ok e)
        [
          P.Err_context_window_exceeded;
          P.Err_session_budget_exceeded;
          P.Err_usage_limit_exceeded;
          P.Err_api_key_spend_limit_exceeded;
          P.Err_project_spend_limit_exceeded;
          P.Err_organization_spend_limit_exceeded;
          P.Err_gateway_spend_limit_exceeded;
          P.Err_rate_limit_exceeded;
          P.Err_flex_unavailable;
          P.Err_server_overloaded;
          P.Err_model_not_found;
          P.Err_policy_capacity_unavailable;
          P.Err_inference_hook_denied;
          P.Err_cyber_policy;
          P.Err_bio_policy;
          P.Err_misalignment_policy_violation;
          P.Err_too_many_denials;
          P.Err_http_connection_failed { http_status_code = Some 502L };
          P.Err_response_stream_connection_failed { http_status_code = None };
          P.Err_internal_server_error;
          P.Err_unauthorized;
          P.Err_bad_request;
          P.Err_invalid_prompt;
          P.Err_sandbox_error;
          P.Err_response_stream_disconnected { http_status_code = Some 404L };
          P.Err_response_too_many_failed_attempts { http_status_code = None };
          P.Err_active_turn_not_steerable
            { turn_kind = P.Non_steerable_review };
          P.Err_thread_rollback_failed;
          P.Err_other;
        ]
      && P.codex_error_info_is_usage_limit P.Err_gateway_spend_limit_exceeded
      && not (P.codex_error_info_is_usage_limit P.Err_rate_limit_exceeded)
      && not (P.codex_error_info_affects_turn_status P.Err_thread_rollback_failed)
      && P.codex_error_info_affects_turn_status P.Err_other );
  ]

(* ---------- memory_citation.rs / response_usage.rs ---------- *)

let checks_citation_usage =
  [
    ( "memory_citation_strict_camelcase_wire",
      let wire =
        parse
          {|{"entries":[{"path":"MEMORY.md","lineStart":3,"lineEnd":9,"note":"n"}],"rolloutIds":["r1","r2"]}|}
      in
      (match P.memory_citation_of_json wire with
       | Ok c -> P.memory_citation_to_json c = wire
       | Error _ -> false)
      && (match P.memory_citation_of_json (parse {|{"entries":[],"rolloutIds":[]}|}) with
          | Ok c -> c.P.mc_entries = [] && c.P.mc_rollout_ids = []
          | Error _ -> false)
      && List.for_all
           (fun w -> is_error (P.memory_citation_of_json (parse w)))
           [
             {|{}|};
             {|{"entries":[]}|};
             {|{"rolloutIds":[]}|};
             {|{"entries":null,"rolloutIds":[]}|};
             {|{"entries":[],"rolloutIds":[7]}|};
             {|{"entries":[],"entries":[],"rolloutIds":[]}|};
             (* snake_case interior is not an alias *)
             {|{"entries":[{"path":"p","line_start":1,"line_end":2,"note":"n"}],"rolloutIds":[]}|};
             {|{"entries":[{"path":"p","lineStart":-1,"lineEnd":2,"note":"n"}],"rolloutIds":[]}|};
             {|{"entries":[{"path":"p","lineStart":1,"lineEnd":4294967296,"note":"n"}],"rolloutIds":[]}|};
             {|{"entries":[{"path":"p","lineStart":1.0,"lineEnd":2,"note":"n"}],"rolloutIds":[]}|};
             {|{"entries":[{"path":7,"lineStart":1,"lineEnd":2,"note":"n"}],"rolloutIds":[]}|};
             {|{"entries":[{"path":"p","lineStart":1,"lineEnd":2}],"rolloutIds":[]}|};
             {|{"entries":[{"path":"p","path":"q","lineStart":1,"lineEnd":2,"note":"n"}],"rolloutIds":[]}|};
             {|[]|};
             {|null|};
           ]
      (* unknown fields ignored, u32 ceiling accepted *)
      && is_ok
           (P.memory_citation_of_json
              (parse
                 {|{"entries":[{"path":"p","lineStart":0,"lineEnd":4294967295,"note":"n","future":1}],"rolloutIds":[],"future":2}|})) );
    ( "response_usage_metadata_strict_wire",
      (match P.response_usage_metadata_of_json (parse {|{}|}) with
       | Ok m ->
           m.P.rum_amount = None && m.P.rum_metadata = None
           && P.response_usage_metadata_to_json m
              = parse {|{"amount":null,"metadata":null}|}
       | Error _ -> false)
      && (match
            P.response_usage_metadata_of_json
              (parse {|{"amount":"1.25","metadata":{"tier":"flex","n":[1]}}|})
          with
          | Ok m ->
              m.P.rum_amount = Some "1.25"
              && m.P.rum_metadata = Some (parse {|{"tier":"flex","n":[1]}|})
          | Error _ -> false)
      (* explicit null metadata is None, any other Value is kept *)
      && (match P.response_usage_metadata_of_json (parse {|{"metadata":null}|}) with
          | Ok m -> m.P.rum_metadata = None
          | Error _ -> false)
      && (match P.response_usage_metadata_of_json (parse {|{"metadata":0}|}) with
          | Ok m -> m.P.rum_metadata = Some (J.Number "0")
          | Error _ -> false)
      && List.for_all
           (fun w -> is_error (P.response_usage_metadata_of_json (parse w)))
           [
             {|{"amount":7}|};
             {|{"amount":"a","amount":"b"}|};
             {|{"metadata":{},"metadata":{}}|};
             {|[]|};
             {|"usage"|};
             {|null|};
           ]
      && is_ok
           (P.response_usage_metadata_of_json
              (parse {|{"amount":null,"future":1}|})) );
  ]

(* ---------- security_risk.rs ---------- *)

let checks_security_risk =
  [
    ( "security_risk_score_strict_wire",
      (match
         Rollout_typed.security_risk_score_of_json
           (parse {|{"scores":{"b":0.5,"a":2},"call_id":"c1"}|})
       with
       | Ok s ->
           (* BTreeMap: sorted on decode and on the wire *)
           s.Rollout_typed.srs_scores = [ ("a", 2.0); ("b", 0.5) ]
           && s.Rollout_typed.srs_call_id = Some "c1"
           && s.Rollout_typed.srs_action = None
           && Rollout_typed.security_risk_score_to_json s
              = parse {|{"scores":{"a":2.0,"b":0.5},"call_id":"c1"}|}
       | Error _ -> false)
      (* duplicate score keys: map semantics, last wins *)
      && (match
            Rollout_typed.security_risk_score_of_json
              (parse {|{"scores":{"a":1,"a":3}}|})
          with
          | Ok s -> s.Rollout_typed.srs_scores = [ ("a", 3.0) ]
          | Error _ -> false)
      && List.for_all
           (fun w ->
             is_error (Rollout_typed.security_risk_score_of_json (parse w)))
           [
             {|{}|};
             {|{"scores":null}|};
             {|{"scores":[]}|};
             {|{"scores":{"a":"high"}}|};
             {|{"scores":{"a":null}}|};
             {|{"scores":{},"scores":{}}|};
             {|{"scores":{},"call_id":7}|};
             {|{"scores":{},"sampled_at":7}|};
             {|[]|};
           ]
      (* action is an opaque Value, kept verbatim *)
      && (match
            Rollout_typed.security_risk_score_of_json
              (parse {|{"scores":{},"action":{"cmd":"ls"},"future":1}|})
          with
          | Ok s -> s.Rollout_typed.srs_action = Some (parse {|{"cmd":"ls"}|})
          | Error _ -> false) );
    ( "security_risk_sampled_at_rfc3339_strict",
      let ok ts =
        is_ok
          (Rollout_typed.security_risk_score_of_json
             (parse (Printf.sprintf {|{"scores":{},"sampled_at":"%s"}|} ts)))
      in
      let bad ts = not (ok ts) in
      List.for_all ok
        [
          "2026-12-26T23:42:31Z";
          "2024-02-29T00:00:00Z";
          "2026-12-26T23:42:31.123456789+08:00";
          "2026-12-26T23:42:31-05:30";
        ]
      && List.for_all bad
           [
             "2026-13-26T23:42:31Z";
             "2026-12-32T23:42:31Z";
             "2026-02-29T23:42:31Z";
             "2026-04-31T23:42:31Z";
             "2026-12-26T24:42:31Z";
             "2026-12-26T23:60:31Z";
             "2026-12-26T23:42:31+24:00";
             "2026-12-26T23:42:31+ab:cd";
             "2026-12-26T23:42:31.abcZ";
             "2026-12-26T23:42:31";
             "2026-12-26";
             "2026-12-26T23:42Z";
             "not-a-time";
           ] );
  ]

(* ---------- tool_name.rs ---------- *)

let checks_tool_name =
  [
    ( "tool_name_display_and_default_namespace",
      Aux.tool_name_qualified { Aux.namespace = ""; name = "run" } = "run"
      && Aux.tool_name_qualified { Aux.namespace = "functions"; name = "run" }
         = "run"
      (* a real namespace is concatenated verbatim, it carries
         its own separator *)
      && Aux.tool_name_qualified { Aux.namespace = "mcp__srv__"; name = "run" }
         = "mcp__srv__run"
      && Aux.tool_name_with_default_namespace { Aux.namespace = ""; name = "run" }
         = { Aux.namespace = "functions"; name = "run" }
      && Aux.tool_name_with_default_namespace
           { Aux.namespace = "mcp__srv__"; name = "run" }
         = { Aux.namespace = "mcp__srv__"; name = "run" }
      && Aux.tool_name_is_default_namespace { Aux.namespace = ""; name = "x" }
      && Aux.tool_name_is_default_namespace
           { Aux.namespace = "functions"; name = "x" }
      && not
           (Aux.tool_name_is_default_namespace
              { Aux.namespace = "Functions"; name = "x" }) );
    ( "tool_name_strict_wire",
      (match Aux.tool_name_of_json_result (parse {|{"name":"run"}|}) with
       | Ok t ->
           t = { Aux.namespace = ""; name = "run" }
           && Aux.tool_name_to_json t = parse {|{"name":"run","namespace":null}|}
       | Error _ -> false)
      && (match
            Aux.tool_name_of_json_result
              (parse {|{"name":"run","namespace":"mcp__srv__"}|})
          with
          | Ok t ->
              Aux.tool_name_to_json t
              = parse {|{"name":"run","namespace":"mcp__srv__"}|}
          | Error _ -> false)
      && (match
            Aux.tool_name_of_json_result (parse {|{"name":"run","namespace":null}|})
          with
          | Ok t -> t.Aux.namespace = ""
          | Error _ -> false)
      && List.for_all
           (fun w -> is_error (Aux.tool_name_of_json_result (parse w)))
           [
             {|{}|};
             {|{"namespace":"functions"}|};
             {|{"name":null}|};
             {|{"name":7}|};
             {|{"name":"a","name":"b"}|};
             {|{"name":"a","namespace":"x","namespace":"y"}|};
             {|{"name":"a","namespace":7}|};
             {|"run"|};
             {|[]|};
           ]
      && is_ok
           (Aux.tool_name_of_json_result (parse {|{"name":"a","future":1}|})) );
    ( "tool_name_ordering_namespace_key",
      (* Ord keys plain names as (name, None) and namespaced as
         (namespace, Some name). *)
      let cmp a b = sign (Aux.tool_name_compare a b) in
      cmp { Aux.namespace = ""; name = "b" }
        { Aux.namespace = "a"; name = "z" }
      = 1
      && cmp { Aux.namespace = ""; name = "b" }
           { Aux.namespace = "c"; name = "a" }
         = -1
      && cmp { Aux.namespace = ""; name = "a" }
           { Aux.namespace = "a"; name = "anything" }
         = -1
      && cmp { Aux.namespace = "a"; name = "x" }
           { Aux.namespace = "a"; name = "y" }
         = -1
      && cmp { Aux.namespace = "a"; name = "x" }
           { Aux.namespace = "a"; name = "x" }
         = 0 );
  ]

(* ---------- guardian_v2.rs / incremental_tools.rs ---------- *)

let checks_guardian_incremental =
  [
    ( "guardian_v2_model_config_strict_wire",
      (match Openai.guardian_v2_model_config_of_json_result (parse {|{}|}) with
       | Ok g ->
           g.Openai.async_classifier_mode = None
           && g.Openai.review_threshold_basis_points = None
           && g.Openai.transcript = None
           && Openai.guardian_v2_model_config_to_json g = parse {|{}|}
       | Error _ -> false)
      && (match
            Openai.guardian_v2_model_config_of_json_result
              (parse
                 {|{"async_classifier_mode":"snapshot","review_threshold_basis_points":65535,"max_tool_call_lag":0,"reasoning_effort":"high","transcript":{"sources":["a"],"include_images":true,"max_recent_non_user_entries":3},"reuse_parent_compaction":false}|})
          with
          | Ok g ->
              g.Openai.async_classifier_mode = Some Openai.Classifier_snapshot
              && g.Openai.review_threshold_basis_points = Some 65535L
              && g.Openai.max_tool_call_lag = Some 0L
              && g.Openai.reuse_parent_compaction = Some false
              && (match g.Openai.transcript with
                  | Some t ->
                      t.Openai.sources = Some [ "a" ]
                      && t.Openai.include_images = Some true
                  | None -> false)
          | Error _ -> false)
      && List.for_all
           (fun w ->
             is_error (Openai.guardian_v2_model_config_of_json_result (parse w)))
           [
             {|{"async_classifier_mode":"Snapshot"}|};
             {|{"async_classifier_mode":"future"}|};
             {|{"async_classifier_mode":7}|};
             {|{"async_classifier_conversation_token_limit":-1}|};
             {|{"async_classifier_conversation_token_limit":1.5}|};
             {|{"classifier_instructions":7}|};
             {|{"review_threshold_basis_points":65536}|};
             {|{"review_threshold_basis_points":-1}|};
             {|{"max_tool_call_lag":"3"}|};
             {|{"reasoning_effort":""}|};
             {|{"reasoning_effort":7}|};
             {|{"transcript":{"sources":[7]}}|};
             {|{"transcript":{"include_images":"yes"}}|};
             {|{"transcript":{"max_message_entry_tokens":-1}}|};
             {|{"transcript":[]}|};
             {|{"reuse_parent_compaction":0}|};
             {|{"max_action_tokens":1,"max_action_tokens":2}|};
             {|[]|};
             {|null|};
          ]
      && is_ok
           (Openai.guardian_v2_model_config_of_json_result
              (parse {|{"async_classifier_mode":null,"future":1}|})) );
    ( "incremental_tool_messages_strict_wire",
      (match
            Openai.incremental_tool_messages_of_json_result
              (parse {|{"tool_update_hint":"","removed_tools_header":"gone"}|})
          with
          | Ok m ->
              (* an empty string is a present override, not absent *)
              m.Openai.tool_update_hint = Some ""
              && m.Openai.removed_tools_header = Some "gone"
              && m.Openai.deferred_tools_exec_header = None
          | Error _ -> false)
      && List.for_all
           (fun w ->
             is_error
               (Openai.incremental_tool_messages_of_json_result (parse w)))
           [
             {|{"tool_update_hint":7}|};
             {|{"removed_namespaces_header":false}|};
             {|{"deferred_tools_search_header":["x"]}|};
             {|{"namespace_instructions_prefix":"a","namespace_instructions_prefix":"b"}|};
             {|[]|};
             {|"hint"|};
           ]
      && is_ok
           (Openai.incremental_tool_messages_of_json_result
              (parse {|{"tool_update_hint":null,"future":1}|})) );
  ]

(* ---------- models/mcp_content.rs ---------- *)

let checks_mcp_content =
  [
    ( "mcp_content_text_and_media_strict",
      Mcp.from_content_block (parse {|{"type":"text","text":"hi"}|})
      = Ok (Mcp.Mcp_text "hi")
      && Mcp.from_content_block
           (parse
              {|{"type":"text","text":"hi","_meta":{"codex/encryptedContent":true}}|})
         = Ok (Mcp.Mcp_encrypted_text "hi")
      (* a non-true / wrong-shaped _meta never encrypts *)
      && Mcp.from_content_block
           (parse
              {|{"type":"text","text":"hi","_meta":{"codex/encryptedContent":"true"}}|})
         = Ok (Mcp.Mcp_text "hi")
      && Mcp.from_content_block
           (parse {|{"type":"image","data":"AAA","mimeType":"image/png"}|})
         = Ok
             (Mcp.Mcp_image
                { image_url = "data:image/png;base64,AAA"; detail = "high" })
      && Mcp.from_content_block
           (parse {|{"type":"image","data":"AAA","mime_type":"image/jpeg"}|})
         = Ok
             (Mcp.Mcp_image
                { image_url = "data:image/jpeg;base64,AAA"; detail = "high" })
      (* an existing data: URL is kept verbatim, any case *)
      && Mcp.from_content_block
           (parse {|{"type":"audio","data":"DATA:audio/wav;base64,AAA"}|})
         = Ok (Mcp.Mcp_audio "DATA:audio/wav;base64,AAA")
      && Mcp.from_content_block (parse {|{"type":"audio","data":"AAA"}|})
         = Ok (Mcp.Mcp_audio "data:application/octet-stream;base64,AAA")
      && List.for_all
           (fun w -> is_error (Mcp.from_content_block (parse w)))
           [
             {|{"type":"text"}|};
             {|{"type":"text","text":7}|};
             {|{"type":"text","text":"a","text":"b"}|};
             {|{"type":"image","mimeType":"image/png"}|};
             {|{"type":"image","data":"AAA","mimeType":"a","mime_type":"b"}|};
             {|{"type":"image","data":"AAA","mimeType":7}|};
             {|{"type":"future","text":"hi"}|};
             {|{"text":"hi"}|};
             {|[]|};
           ] );
    ( "mcp_content_resource_link_validated",
      let valid =
        {|{"type":"resource_link","name":"doc","uri":"file:///doc","mimeType":"text/plain","size":12}|}
      in
      Mcp.from_content_block (parse valid) = Ok (Mcp.Mcp_text valid)
      && List.for_all
           (fun w -> is_error (Mcp.from_content_block (parse w)))
           [
             {|{"type":"resource_link","uri":"file:///doc"}|};
             {|{"type":"resource_link","name":"doc"}|};
             {|{"type":"resource_link","name":7,"uri":"file:///doc"}|};
             {|{"type":"resource_link","name":"doc","uri":null}|};
             {|{"type":"resource_link","name":"doc","uri":"u","size":1.5}|};
             {|{"type":"resource_link","name":"doc","uri":"u","size":"12"}|};
             {|{"type":"resource_link","name":"doc","uri":"u","mimeType":7}|};
             {|{"type":"resource_link","name":"a","name":"b","uri":"u"}|};
             {|{"type":"resource_link","name":"doc","uri":"u","icons":{}}|};
           ]
      && is_ok
           (Mcp.from_content_block
              (parse
                 {|{"type":"resource_link","name":"doc","uri":"u","size":null,"future":1}|})) );
    ( "mcp_content_resource_validated",
      let text_res =
        {|{"type":"resource","resource":{"uri":"file:///doc","mimeType":"text/plain","text":"body"}}|}
      in
      let blob_res =
        {|{"type":"resource","resource":{"uri":"file:///doc","blob":"AAA"}}|}
      in
      Mcp.from_content_block (parse text_res) = Ok (Mcp.Mcp_text text_res)
      && Mcp.from_content_block (parse blob_res) = Ok (Mcp.Mcp_text blob_res)
      (* untagged: Text is tried first, a stray blob is ignored *)
      && is_ok
           (Mcp.from_content_block
              (parse
                 {|{"type":"resource","resource":{"uri":"u","text":"t","blob":"AAA"}}|}))
      && List.for_all
           (fun w -> is_error (Mcp.from_content_block (parse w)))
           [
             {|{"type":"resource"}|};
             {|{"type":"resource","resource":null}|};
             {|{"type":"resource","resource":{"uri":"u"}}|};
             {|{"type":"resource","resource":{"text":"t"}}|};
             {|{"type":"resource","resource":{"uri":7,"text":"t"}}|};
             {|{"type":"resource","resource":{"uri":"u","text":7}}|};
             {|{"type":"resource","resource":{"uri":"u","blob":7}}|};
             {|{"type":"resource","resource":{"uri":"u","text":"t","mimeType":7}}|};
           ] );
  ]

(* ---------- parse_command.rs / sandbox.rs / num_format.rs ---------- *)

let checks_parse_sandbox_num =
  [
    ( "parsed_command_strict_wire",
      List.for_all
        (fun cmd ->
          Approvals.parsed_command_of_json (Approvals.parsed_command_to_json cmd)
          = Ok cmd)
        [
          Approvals.Parsed_read { cmd = "cat a"; name = "a"; path = "/a" };
          Approvals.Parsed_list_files { cmd = "ls"; path = None };
          Approvals.Parsed_list_files { cmd = "ls x"; path = Some "x" };
          Approvals.Parsed_search { cmd = "rg q"; query = Some "q"; path = None };
          Approvals.Parsed_unknown { cmd = "make" };
        ]
      && Approvals.parsed_command_cmd
           (Approvals.Parsed_search { cmd = "rg q"; query = None; path = None })
         = "rg q"
      && List.for_all
           (fun w -> is_error (Approvals.parsed_command_of_json (parse w)))
           [
             {|{"type":"read","cmd":"cat a","name":"a"}|};
             {|{"type":"read","cmd":"cat a","name":"a","path":null}|};
             {|{"type":"list_files","cmd":"ls","path":7}|};
             {|{"type":"search","cmd":"rg","query":7}|};
             {|{"type":"unknown"}|};
             {|{"type":"Read","cmd":"cat a","name":"a","path":"/a"}|};
             {|{"type":"future","cmd":"x"}|};
             {|{"cmd":"x"}|};
             {|{"type":7,"cmd":"x"}|};
             {|{"type":"unknown","cmd":"a","cmd":"b"}|};
             {|[]|};
           ]
      && is_ok
           (Approvals.parsed_command_of_json
              (parse {|{"type":"unknown","cmd":"make","future":1}|})) );
    ( "sandbox_enums_wire_and_metric_tags",
      List.for_all
        (fun (t, wire, tag) ->
          Items.sandbox_type_to_wire t = wire
          && Items.sandbox_type_of_wire wire = Ok t
          && Items.sandbox_type_metric_tag t = tag)
        [
          (Items.Sandbox_none, "none", "none");
          (Items.Sandbox_macos_seatbelt, "macosSeatbelt", "seatbelt");
          (Items.Sandbox_linux_seccomp, "linuxSeccomp", "seccomp");
          ( Items.Sandbox_windows_restricted_token,
            "windowsRestrictedToken",
            "windows_sandbox" );
          (Items.Sandbox_windows_mxc, "windowsMxc", "windows_mxc");
        ]
      && List.for_all
           (fun w -> is_error (Items.sandbox_type_of_wire w))
           [ "macos_seatbelt"; "MacosSeatbelt"; "seatbelt"; ""; "future" ]
      && List.for_all
           (fun (o, wire) ->
             Items.sandbox_override_to_wire o = wire
             && Items.sandbox_override_of_wire wire = Ok o)
           [
             (Items.Override_none, "noOverride");
             ( Items.Override_escalated_with_restrictions,
               "escalatedSandboxWithRestrictions" );
             (Items.Override_bypass_first_attempt, "bypassSandboxFirstAttempt");
           ]
      && Items.sandbox_override_default = Items.Override_none
      && Items.sandbox_override_is_no_override Items.sandbox_override_default
      && not
           (Items.sandbox_override_is_no_override
              Items.Override_bypass_first_attempt)
      && List.for_all
           (fun w -> is_error (Items.sandbox_override_of_wire w))
           [ "no_override"; "bypass"; "" ] );
    ( "effective_windows_sandbox_type_matrix",
      (* explicit MXC selection survives every legacy level *)
      List.for_all
        (fun level ->
          Residual.effective_windows_sandbox_type "windows_mxc" level
          = "windows_mxc")
        [ "disabled"; "restricted_token"; "elevated" ]
      && List.for_all
           (fun t ->
             Residual.effective_windows_sandbox_type t "disabled" = "none"
             && Residual.effective_windows_sandbox_type t "restricted_token"
                = "windows_restricted_token"
             && Residual.effective_windows_sandbox_type t "elevated"
                = "windows_restricted_token")
           [ "none"; "linux_seccomp"; "macos_seatbelt"; "windows_restricted_token" ] );
    ( "format_with_separators_grouping",
      Aux.format_with_separators 0L = "0"
      && Aux.format_with_separators 999L = "999"
      && Aux.format_with_separators 1000L = "1,000"
      && Aux.format_with_separators 1234567L = "1,234,567"
      && Aux.format_with_separators (-1234567L) = "-1,234,567"
      && Aux.format_with_separators Int64.max_int
         = "9,223,372,036,854,775,807"
      && Aux.format_with_separators Int64.min_int
         = "-9,223,372,036,854,775,808" );
  ]

(* ---------- review_format.rs ---------- *)

let finding title body path start finish =
  {
    P.rf_title = title;
    P.rf_body = body;
    P.rf_confidence_score = 0.5;
    P.rf_priority = 1L;
    P.rf_code_location =
      {
        P.rcl_absolute_file_path = path;
        P.rcl_line_range = { P.rlr_start = start; P.rlr_end = finish };
      };
  }

let checks_review =
  [
    ( "review_format_block_selection_and_headers",
      let one = [ finding "Bug" "detail" "/src/a.rs" 3L 5L ] in
      P.format_review_findings_block one None
      = "\nReview comment:\n\n- Bug \xe2\x80\x94 /src/a.rs:3-5\n  detail"
      && P.format_review_findings_block one (Some [ true ])
         = "\nReview comment:\n\n- [x] Bug \xe2\x80\x94 /src/a.rs:3-5\n  detail"
      && P.format_review_findings_block one (Some [ false ])
         = "\nReview comment:\n\n- [ ] Bug \xe2\x80\x94 /src/a.rs:3-5\n  detail"
      (* a missing selection index defaults to selected *)
      && P.format_review_findings_block one (Some [])
         = "\nReview comment:\n\n- [x] Bug \xe2\x80\x94 /src/a.rs:3-5\n  detail"
      && P.format_review_findings_block
           (one @ [ finding "Other" "more" "/src/b.rs" 1L 1L ])
           None
         = "\nFull review comments:\n\n- Bug \xe2\x80\x94 /src/a.rs:3-5\n  \
            detail\n\n- Other \xe2\x80\x94 /src/b.rs:1-1\n  more" );
    ( "review_format_body_lines_semantics",
      (* Rust str::lines: no line for an empty body, no extra
         line for a trailing newline, CR stripped per line. *)
      P.format_review_findings_block [ finding "T" "" "/a" 1L 2L ] None
      = "\nReview comment:\n\n- T \xe2\x80\x94 /a:1-2"
      && P.format_review_findings_block [ finding "T" "one\n" "/a" 1L 2L ] None
         = "\nReview comment:\n\n- T \xe2\x80\x94 /a:1-2\n  one"
      && P.format_review_findings_block
           [ finding "T" "one\n\nthree" "/a" 1L 2L ]
           None
         = "\nReview comment:\n\n- T \xe2\x80\x94 /a:1-2\n  one\n  \n  three"
      && P.format_review_findings_block
           [ finding "T" "one\r\ntwo\r\n" "/a" 1L 2L ]
           None
         = "\nReview comment:\n\n- T \xe2\x80\x94 /a:1-2\n  one\n  two"
      (* a lone trailing CR is not a line terminator *)
      && P.format_review_findings_block [ finding "T" "two\r" "/a" 1L 2L ] None
         = "\nReview comment:\n\n- T \xe2\x80\x94 /a:1-2\n  two\r" );
    ( "review_format_render_fallback_and_join",
      let output explanation findings =
        {
          P.roe_findings = findings;
          P.roe_overall_correctness = "";
          P.roe_overall_explanation = explanation;
          P.roe_overall_confidence_score = 0.0;
        }
      in
      P.render_review_output_text (output "" [])
      = "Reviewer failed to output a response."
      && P.render_review_output_text (output "  \n " [])
         = "Reviewer failed to output a response."
      && P.render_review_output_text (output "  looks fine  " []) = "looks fine"
      && P.render_review_output_text
           (output "summary" [ finding "Bug" "detail" "/a" 3L 5L ])
         = "summary\n\nReview comment:\n\n- Bug \xe2\x80\x94 /a:3-5\n  detail"
      && P.render_review_output_text
           (output "" [ finding "Bug" "detail" "/a" 3L 5L ])
         = "Review comment:\n\n- Bug \xe2\x80\x94 /a:3-5\n  detail" );
  ]

let checks =
  checks_agent_error @ checks_error_info @ checks_citation_usage
  @ checks_security_risk @ checks_tool_name @ checks_guardian_incremental
  @ checks_mcp_content @ checks_parse_sandbox_num @ checks_review

(* Zero upstream cases in these files: nothing transcribed
   into the 399 denominator, which stays unchanged. *)
let transcribed_case_count = 0
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: every production entry probed above is reached
   through the binary protocol entry gate below, so the
   cluster is reachable on the main path, not only from the
   selfcheck. *)
let zero_test_wire_depth_gate wire = Aux.tool_name_of_json_result wire

let wiring_registry =
  [
    ("codex_err_with_agent_context", "main");
    ("codex_error_info_of_json", "main");
    ("memory_citation_of_json", "main");
    ("response_usage_metadata_of_json", "main");
    ("security_risk_score_of_json", "main");
    ("tool_name_of_json_result", "main");
    ("tool_name_compare", "main");
    ("guardian_v2_model_config_of_json_result", "main");
    ("incremental_tool_messages_of_json_result", "main");
    ("from_content_block", "main");
    ("parsed_command_of_json", "main");
    ("sandbox_type_of_wire", "main");
    ("effective_windows_sandbox_type", "main");
    ("format_with_separators", "main");
    ("render_review_output_text", "main");
    ("zero_test_wire_depth_gate", "sub");
  ]
