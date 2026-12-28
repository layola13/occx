(* Provider unit-test surface, round four registry.
   Semantic 1:1 pins for the codex-api SSE responses cluster
   beyond the 304 cases registered in UNIT-TEST-VERDICT.md
   (denominator 1,254): the unregistered remainder of
   sse/responses.rs tests (24) plus sse/responses_error_tests.rs
   (16).  Lion four-class split: pure semantic 31 (event/item
   parsing, usage, failed/error classification, cyber fallback
   hint gating, audio/policy-capacity/retry-advice tables,
   header-event shaping), mock IO 9 (decoder sequences driving
   Codex_sse.parse_sse_text / feed: terminal ends stream,
   advisory cyber hold + matching terminal, keep-open forms,
   safety notifications interleaved with response events),
   blocked 1 arm (the 3s advisory-hold timer expiry inside
   cyber_fallback_requires_the_matching_terminal: async clock
   surface; its sequence/flush arms pin here, the deadline
   itself is registered in the verdict), implementation
   detail 2 arms (TokenUsage budget units ride the Completed
   usage_metadata JSON at this boundary; spawn upstream
   request id reads through preferred_request_id).
   Every probe drives production entry points (parse_sse_text,
   process_event via the decoder, usage_of_json, header_events,
   model_refresh_hint, map_api_error, map_transport_http,
   retry_delay_ms) with synthetic values only.  Negative rows
   are permanent: ambiguous/partial cyber failures lose the
   fallback hint, retry headers never revive terminal errors,
   malformed misalignment details keep the fatal error. *)

module S = Codex_sse
module E = Codex_api_error
module J = Codex_json
module T = Codex_transport

let registry_count = 40

let run payloads =
  S.parse_sse_text
    (String.concat "" (List.map (fun p -> "data: " ^ p ^ "\n\n") payloads))

let err1 payload =
  match run [ payload ] with [ Error e ] -> Some e | _ -> None

let completed = {|{"type":"response.completed","response":{"id":"resp1"}}|}

let names events =
  List.map
    (function Ok e -> S.event_name e | Error _ -> "error")
    events

(* process_responses_event alone (upstream stream_cyber_context
   shape): the advisory hold lives in the stream loop, not here *)
let process1 payload =
  match J.of_string payload with
  | Ok json -> (
      match S.stream_event_of_json json with
      | Some ev -> (
          match S.process_event ev with Error e -> Some e | Ok _ -> None)
      | None -> None)
  | Error _ -> None

let cyber_ctx = function
  | Some (E.Cyber_policy { context; _ }) -> Some context
  | _ -> None

let fallback_of payload =
  match cyber_ctx (err1 payload) with
  | Some c -> c.E.fallback
  | None -> Some (J.str "not-cyber")

let hint = Some (J.str "daybreak_blue_v1")

let retry_delay e =
  let details, retry_after = E.map_api_error e in
  E.retry_delay_ms details ~retry_count:1
    ~server_retry_after_ms:
      (Option.map (fun s -> int_of_float (s *. 1000.0)) retry_after)

let retry_after_s e = snd (E.map_api_error e)

let failed code extra =
  Printf.sprintf
    {|{"type":"response.failed","response":{"error":{"code":"%s"%s}}}|}
    code extra

let error_form code extra =
  Printf.sprintf {|{"type":"error","error":{"code":"%s"%s}}|} code extra

(* ---------- responses.rs remainder (24) ---------- *)

let responses_probes =
  [
    ( "partial_answer_phase_survives_item_start_and_completion",
      let item phase content =
        Printf.sprintf
          {|{"id":"msg_partial","type":"message","role":"assistant","content":%s,"phase":"%s"}|}
          content phase
      in
      let events =
        run
          [
            Printf.sprintf
              {|{"type":"response.output_item.added","item":%s}|}
              (item "partial_answer" "[]");
            {|{"type":"response.output_text.delta","delta":"First result."}|};
            Printf.sprintf
              {|{"type":"response.output_item.done","item":%s}|}
              (item "partial_answer"
                 {|[{"type":"output_text","text":"First result."}]|});
            {|{"type":"response.completed","response":{"id":"resp1","end_turn":false}}|};
          ]
      in
      names events
      = [ "output_item_added"; "output_text_delta"; "output_item_done";
          "completed" ]
      &&
      match events with
      | [ Ok (S.Output_item_added added); Ok (S.Output_text_delta text);
          Ok (S.Output_item_done done_item);
          Ok (S.Completed { end_turn; _ }) ] ->
          J.get_string "phase" added = Some "partial_answer"
          && J.get_list "content" added = Some []
          && text = "First result."
          && J.get_string "phase" done_item = Some "partial_answer"
          && (match J.get_list "content" done_item with
             | Some [ c ] -> J.get_string "text" c = Some "First result."
             | _ -> false)
          && end_turn = Some false
      | _ -> false );
    ( "parses_cache_write_token_usage",
      match
        J.of_string
          {|{"input_tokens":100,"input_tokens_details":{"cached_tokens":40,"cache_write_tokens":60},"output_tokens":10,"output_tokens_details":{"reasoning_tokens":5},"total_tokens":110,"codex_rollout_budget_units":2.5}|}
      with
      | Ok usage -> (
          match S.usage_of_json usage with
          | Some u ->
              u.S.input_tokens = 100L && u.S.cached_input_tokens = 40L
              && u.S.cache_write_input_tokens = 60L
              && u.S.output_tokens = 10L
              && u.S.reasoning_output_tokens = 5L && u.S.total_tokens = 110L
              &&
              (* budget units survive on the Completed usage JSON *)
              (match
                 run
                  [
                    Printf.sprintf
                      {|{"type":"response.completed","response":{"id":"r","usage":%s}}|}
                      (J.to_string usage);
                  ]
              with
              | [ Ok (S.Completed { usage_metadata = Some meta; _ }) ] -> (
                  match J.get "metadata" meta with
                  | Some m -> (
                      match J.get "codex_rollout_budget_units" m with
                      | Some (J.Num n) -> float_of_string_opt n = Some 2.5
                      | _ -> false)
                  | None -> false)
               | _ -> false)
          | None -> false)
      | Error _ -> false );
    ( "parses_tool_search_call_items",
      let events =
        run
          [
            {|{"type":"response.output_item.done","item":{"type":"tool_search_call","call_id":"search-1","execution":"client","arguments":{"query":"calendar create","limit":1}}}|};
            completed;
          ]
      in
      names events = [ "output_item_done"; "completed" ]
      &&
      match events with
      | Ok (S.Output_item_done item) :: _ ->
          J.get_string "type" item = Some "tool_search_call"
          && J.get_string "call_id" item = Some "search-1"
          && J.get_string "execution" item = Some "client"
          && (match J.get "arguments" item with
             | Some args ->
                 J.get_string "query" args = Some "calendar create"
                 && J.get_int "limit" args = Some 1
             | None -> false)
      | _ -> false );
    ( "rate_limit_error_preserves_retry_delay",
      match
        err1
          {|{"type":"response.failed","sequence_number":3,"response":{"id":"resp_x","status":"failed","error":{"code":"rate_limit_exceeded","message":"Rate limit reached for gpt-5.1 in organization org-AAA on tokens per min (TPM): Limit 30000, Used 22999, Requested 12528. Please try again in 11.054s. Visit https://platform.openai.com/account/rate-limits to learn more."},"usage":null}}|}
      with
      | Some
          (E.Rate_limit_exceeded { message; retry_after_seconds }) ->
          message
          = "Rate limit reached for gpt-5.1 in organization org-AAA on \
             tokens per min (TPM): Limit 30000, Used 22999, Requested \
             12528. Please try again in 11.054s. Visit \
             https://platform.openai.com/account/rate-limits to learn more."
          && retry_after_seconds = Some 11.054
      | _ -> false );
    ( "failed_response_classification_uses_error_code",
      List.for_all
        (fun (code, message, rate_limited) ->
          match
            err1
              (Printf.sprintf
                 {|{"type":"response.failed","response":{"error":{"code":"%s","message":"%s"}}}|}
                 code message)
          with
          | Some (E.Rate_limit_exceeded { message = m; retry_after_seconds })
            when rate_limited ->
              m = message && retry_after_seconds = None
          | Some (E.Retryable { message = m; retry_after_seconds })
            when not rate_limited ->
              m = message && retry_after_seconds = None
          | _ -> false)
        [
          ("rate_limit_exceeded", "Temporary limit.", true);
          ("slow_down", "Temporary limit.", true);
          ("unknown_error", "Rate limit reached. Please try again in 1s.", false);
        ] );
    ( "statusless_policy_error_events_are_terminal",
      (match
         err1
           {|{"type":"error","sequence_number":0,"error":{"type":"invalid_request_error","code":"bio_policy","message":"policy rejection"}}|}
       with
      | Some (E.Bio_policy { message }) -> message = "policy rejection"
      | _ -> false)
      &&
      match
        err1
          {|{"type":"error","sequence_number":0,"error":{"type":"invalid_request_error","code":"cyber_policy","message":"policy rejection"}}|}
      with
      | Some (E.Cyber_policy { message; _ }) -> message = "policy rejection"
      | _ -> false );
    ( "statusless_policy_errors_exit_before_sse_idle_timeout",
      (* terminal error is emitted from the same feed and the
         decoder is finished: a later completed is not delivered *)
      List.for_all
        (fun code ->
          let decoder = S.create_decoder () in
          let first =
            S.feed decoder
              (Printf.sprintf
                 "data: {\"type\":\"error\",\"error\":{\"code\":\"%s\",\"message\":\"policy rejection\"}}\n\n"
                 code)
          in
          let second = S.feed decoder ("data: " ^ completed ^ "\n\n") in
          names first = [ "error" ] && second = [])
        [ "bio_policy"; "cyber_policy" ] );
    ( "cyber_policy_error_is_fatal",
      match
        err1
          {|{"type":"response.failed","response":{"id":"resp_fatal_cyber","status":"failed","error":{"code":"cyber_policy","message":"This request was flagged for cyber policy."}}}|}
      with
      | Some (E.Cyber_policy { message; _ }) ->
          message = "This request was flagged for cyber policy."
      | _ -> false );
    ( "misalignment_policy_violation_error_is_fatal",
      match
        err1
          {|{"type":"response.failed","response":{"id":"resp_fatal_misalignment","status":"failed","error":{"type":"invalid_request_error","code":"misalignment_policy_violation","message":"This request violated the misalignment policy."}}}|}
      with
      | Some (E.Misalignment_policy_violation { message; misalignment }) ->
          message = "This request violated the misalignment policy."
          && misalignment = None
      | _ -> false );
    ( "misalignment_policy_violation_uses_fallback_for_blank_message",
      List.for_all
        (fun message ->
          match
            err1
              (Printf.sprintf
                 {|{"type":"response.failed","response":{"id":"r","status":"failed","error":{"type":"invalid_request_error","code":"misalignment_policy_violation","message":"%s"}}}|}
                 message)
          with
          | Some (E.Misalignment_policy_violation { message = m; _ }) ->
              m
              = "This request was blocked due to a misalignment policy \
                 violation."
          | _ -> false)
        [ ""; "   " ] );
    ( "misalignment_policy_violation_preserves_public_continuation_details",
      match
        err1
          {|{"type":"response.failed","response":{"id":"r","status":"failed","error":{"code":"misalignment_policy_violation","message":"This request violated the misalignment policy.","misalignment":{"error_type":"future_safety_category","detailed_explanation":"The agent attempted an external transfer.","steer":{"message":"Do not transfer the user's files."}}}}}|}
      with
      | Some
          (E.Misalignment_policy_violation
             { message; misalignment = Some d }) ->
          message = "This request violated the misalignment policy."
          && d.E.error_type = Some "future_safety_category"
          && d.E.review_target = None
          && d.E.detailed_explanation
             = Some "The agent attempted an external transfer."
          && d.E.steer_message = Some "Do not transfer the user's files."
      | _ -> false );
    ( "malformed_misalignment_details_preserve_the_fatal_policy_error",
      match
        err1
          {|{"type":"response.failed","response":{"id":"r","status":"failed","error":{"code":"misalignment_policy_violation","message":"This request violated the misalignment policy.","misalignment":{"steer":{"message":42}}}}}|}
      with
      | Some (E.Misalignment_policy_violation { misalignment; _ }) ->
          misalignment = None
      | _ -> false );
    ( "content_policy_errors_without_type_preserve_their_classification",
      (match
         err1
           (failed "invalid_prompt"
              {|,"message":"Invalid prompt: we've limited access to this content for safety reasons."|})
       with
      | Some (E.Invalid_prompt { message }) ->
          message
          = "Invalid prompt: we've limited access to this content for \
             safety reasons."
      | _ -> false)
      &&
      match
        err1
          (failed "bio_policy"
             {|,"message":"This content was flagged for possible biological risk."|})
      with
      | Some (E.Bio_policy { message }) ->
          message = "This content was flagged for possible biological risk."
      | _ -> false );
    ( "incomplete_response_retains_partial_output_on_the_error",
      match
        err1
          {|{"type":"response.incomplete","response":{"id":"resp_1","incomplete_details":{"reason":"invalid_recipient"},"output":[{"type":"message","status":"completed"},{"type":"function_call","status":"incomplete","id":"fc_attempt","call_id":"attempt","name":"unknown","arguments":"{}"}]}}|}
      with
      | Some
          (E.Response_incomplete
             { reason; response_id; partial_output; _ }) ->
          reason = "invalid_recipient" && response_id = Some "resp_1"
          &&
          (match partial_output with
          | [ call ] ->
              J.get_string "type" call = Some "function_call"
              && J.get_string "call_id" call = Some "attempt"
          | _ -> false)
      | _ -> false );
    ( "typed_errors_handle_missing_or_blank_message",
      List.for_all
        (fun (code, fallback) ->
          List.for_all
            (fun message ->
              let extra =
                match message with
                | None -> ""
                | Some m -> Printf.sprintf {|,"message":"%s"|} m
              in
              let expected =
                match (code, message) with
                | "invalid_prompt", Some m -> m
                | _ -> fallback
              in
              match err1 (failed code extra) with
              | Some (E.Bio_policy { message = m }) when code = "bio_policy" ->
                  m = expected
              | Some (E.Invalid_prompt { message = m })
                when code = "invalid_prompt" ->
                  m = expected
              | _ -> false)
            [ None; Some ""; Some "  " ])
        [
          ( "bio_policy",
            "This content was flagged for possible biological risk." );
          ("invalid_prompt", "Invalid request.");
        ] );
    ( "table_driven_event_kinds",
      let completed_usage =
        {|{"type":"response.completed","response":{"id":"c","usage":{"input_tokens":0,"input_tokens_details":null,"output_tokens":0,"output_tokens_details":null,"total_tokens":0},"output":[]}}|}
      in
      List.for_all
        (fun (event, expected) ->
          names (run [ event; completed_usage ]) = expected)
        [
          ( {|{"type":"response.created","response":{}}|},
            [ "created"; "completed" ] );
          ( {|{"type":"response.output_item.done","item":{"type":"message","role":"assistant","content":[{"type":"output_text","text":"hi"}]}}|},
            [ "output_item_done"; "completed" ] );
          ( {|{"type":"response.new_tool_event","sequence_number":1}|},
            [ "completed" ] );
          ( {|{"type":"response.refusal.delta","delta":"no","sequence_number":1}|},
            [ "completed" ] );
          ( {|{"type":"response.mcp_call_arguments.delta","delta":"chunk","sequence_number":1}|},
            [ "completed" ] );
        ] );
    ( "etag_headers_preserve_scope_and_prefer_the_full_hint",
      (* upstream retains non-RateLimits events for this case *)
      let non_rate_limits headers =
        List.filter
          (function S.Rate_limits _ -> false | _ -> true)
          (T.header_events headers)
      in
      non_rate_limits [ ("x-model-etag", "row") ] = [ S.Model_etag "row" ]
      && non_rate_limits
           [ ("x-model-etag", "row"); ("x-models-etag", "catalog") ]
         = [ S.Models_etag "catalog" ]
      && S.model_refresh_hint [ ("x-model-etag", "row") ]
         = Some (S.Model_etag "row")
      && S.model_refresh_hint
           [ ("x-models-etag", "catalog"); ("x-model-etag", "row") ]
         = Some (S.Models_etag "catalog") );
    ( "spawn_response_stream_emits_header_events",
      E.preferred_request_id [ ("x-request-id", "req-1") ] = Some "req-1"
      && (match
            T.header_events
              [ ("x-request-id", "req-1"); ("openai-model", "gpt-5.3-codex") ]
          with
         | S.Server_model model :: _ -> model = "gpt-5.3-codex"
         | _ -> false) );
    ( "spawn_response_stream_ignores_model_verification_header",
      not
        (List.exists
           (function S.Model_verifications _ -> true | _ -> false)
           (T.header_events
              [
                ( "openai-verification-recommendation",
                  "trusted_access_for_cyber" );
              ]))
      && names (run [ completed ]) = [ "completed" ] );
    ( "process_sse_ignores_response_model_field_in_payload",
      names
        (run
           [
             {|{"type":"response.created","response":{"id":"resp-1","model":"gpt-5.3-codex"}}|};
             {|{"type":"response.completed","response":{"id":"resp-1","model":"gpt-5.3-codex"}}|};
           ])
      = [ "created"; "completed" ] );
    ( "process_sse_emits_server_model_from_response_headers_payload",
      let events =
        run
          [
            {|{"type":"response.created","response":{"id":"resp-1","headers":{"OpenAI-Model":"gpt-5.3-codex"}}}|};
            {|{"type":"response.completed","response":{"id":"resp-1"}}|};
          ]
      in
      names events = [ "server_model"; "created"; "completed" ]
      &&
      match events with
      | Ok (S.Server_model model) :: Ok (S.Created { response_id; _ }) :: _ ->
          model = "gpt-5.3-codex" && response_id = Some "resp-1"
      | _ -> false );
    ( "process_sse_emits_model_verification_field",
      let events =
        run
          [
            {|{"type":"response.metadata","sequence_number":1,"response_id":"resp-1","metadata":{"openai_verification_recommendation":["trusted_access_for_cyber"]}}|};
            {|{"type":"response.completed","response":{"id":"resp-1"}}|};
          ]
      in
      names events = [ "model_verifications"; "completed" ]
      &&
      match events with
      | Ok (S.Model_verifications vs) :: _ ->
          vs = [ S.Trusted_access_for_cyber ]
      | _ -> false );
    ( "process_sse_emits_turn_moderation_metadata_field",
      let events =
        run
          [
            {|{"type":"response.metadata","metadata":{"openai_chatgpt_moderation_metadata":{"presentation":"inline"}}}|};
            {|{"type":"response.completed","response":{"id":"resp-1"}}|};
          ]
      in
      names events = [ "turn_moderation_metadata"; "completed" ]
      &&
      match events with
      | Ok (S.Turn_moderation_metadata meta) :: _ ->
          J.get_string "presentation" meta = Some "inline"
      | _ -> false );
    ( "process_sse_emits_all_safety_buffering_notifications_without_dropping_response_events",
      let events =
        run
          [
            {|{"type":"response.created","response":{"id":"resp-1"},"safety_buffering":false}|};
            {|{"type":"response.output_text.delta","delta":"hello","safety_buffering":{"use_cases":["cyber"],"reasons":["user_risk"],"retry_model":"gpt-fast-wire"}}|};
            {|{"type":"response.output_text.delta","delta":" world","safety_buffering":{"use_cases":["cyber"],"reasons":["user_risk"]}}|};
            {|{"type":"response.completed","response":{"id":"resp-1"},"safety_buffering":{"use_cases":["cyber"],"reasons":["user_risk"]}}|};
          ]
      in
      names events
      = [ "created"; "safety_buffering"; "output_text_delta";
          "safety_buffering"; "output_text_delta"; "safety_buffering";
          "completed" ]
      &&
      match events with
      | _ :: Ok (S.Safety_buffering b) :: _ ->
          b.S.use_cases = [ "cyber" ] && b.S.reasons = [ "user_risk" ]
          && b.S.show_buffering_ui && b.S.faster_model = Some "gpt-fast-wire"
      | _ -> false );
  ]

(* ---------- responses_error_tests.rs (16) ---------- *)

let cyber_error_json hint_json =
  Printf.sprintf {|{"code":"cyber_policy","message":"daybreak_blue_v1"%s}|}
    hint_json

let error_probes =
  [
    ( "cyber_fallback_requires_an_exact_provider_hint_across_transports",
      List.for_all
        (fun (hint_json, expected) ->
          let error = cyber_error_json hint_json in
          let http_details, _ =
            E.map_transport_http ~status:400 ~headers:[]
              ~body:(Printf.sprintf {|{"error":%s}|} error) ()
          in
          let http_fallback =
            match http_details with
            | E.Err_cyber_policy { context; _ } -> context.E.fallback
            | _ -> Some (J.str "not-cyber")
          in
          let standalone =
            match
              cyber_ctx
                (process1
                   (Printf.sprintf {|{"type":"error","error":%s}|} error))
            with
            | Some c -> c.E.fallback
            | None -> Some (J.str "not-cyber")
          in
          let failed_ctx =
            cyber_ctx
              (process1
                 (Printf.sprintf
                    {|{"type":"response.failed","response":{"id":"resp-a","status":"failed","error":%s,"access_programs":null,"output":[],"usage":{"input_tokens":8,"output_tokens":1,"total_tokens":9}}}|}
                    error))
          in
          http_fallback = expected && standalone = expected
          &&
          match failed_ctx with
          | Some c ->
              c.E.fallback = expected && c.E.response_id = Some "resp-a"
              && c.E.resolved_program = Some "standard"
              && (match c.E.token_usage with
                 | Some usage -> J.get_int "total_tokens" usage = Some 9
                 | None -> false)
          | None -> false)
        [
          ("", None);
          ({|,"codex_cyber_fallback":"future"|}, None);
          ({|,"codex_cyber_fallback":"daybreak_blue_v1","daybreak_recovery":{}|}, None);
          ({|,"codex_cyber_fallback":"daybreak_blue_v1"|}, hint);
        ]
      (* ambiguous HTTP envelope: recovery marker beside the
         error clears the hint *)
      &&
      let details, _ =
        E.map_transport_http ~status:400 ~headers:[]
          ~body:
            {|{"error":{"code":"cyber_policy","codex_cyber_fallback":"daybreak_blue_v1"},"daybreak_recovery":{}}|}
          ()
      in
      match details with
      | E.Err_cyber_policy { context; _ } -> context.E.fallback = None
      | _ -> false );
    ( "cyber_fallback_rejects_ambiguous_or_partially_executed_failures",
      List.for_all
        (fun response ->
          fallback_of
            (Printf.sprintf
               {|{"type":"response.failed","response":{%s,"error":{"code":"cyber_policy","codex_cyber_fallback":"daybreak_blue_v1"}}}|}
               response)
          = None)
        [
          {|"status":"failed","access_programs":null,"output":[]|};
          {|"id":"resp-a","access_programs":null,"output":[]|};
          {|"id":"resp-a","status":"failed","access_programs":null|};
          {|"id":"resp-a","status":"failed","output":[]|};
          {|"id":"resp-a","status":"failed","access_programs":{},"output":[]|};
          {|"id":"resp-a","status":"failed","access_programs":{"cyber":"daybreak_blue"},"output":[]|};
          {|"id":"resp-a","status":"failed","access_programs":null,"output":[{"type":"function_call"}]|};
          {|"id":"resp-a","status":"failed","access_programs":null,"output":[],"daybreak_recovery":{}|};
        ] );
    ( "cyber_fallback_requires_the_matching_terminal_and_accounts_for_its_usage_once",
      let error =
        {|{"code":"cyber_policy","codex_cyber_fallback":"daybreak_blue_v1"}|}
      in
      let first =
        Printf.sprintf {|{"type":"error","response_id":"a","error":%s}|} error
      in
      let terminal =
        Printf.sprintf
          {|{"type":"response.failed","response":{"id":"a","status":"failed","access_programs":null,"output":[],"error":%s,"usage":{"input_tokens":18,"output_tokens":0,"total_tokens":18}}}|}
          error
      in
      let created id =
        Printf.sprintf
          {|{"type":"response.created","response":{"id":"%s","access_programs":null}}|}
          id
      in
      let progress id =
        Printf.sprintf
          {|{"type":"response.in_progress","response":{"id":"%s","access_programs":{"cyber":"standard"},"output":[]}}|}
          id
      in
      let ctx_of_events payloads =
        match
          List.filter_map
            (function Error e -> Some e | Ok _ -> None)
            (run payloads)
        with
        | [ e ] -> cyber_ctx (Some e)
        | _ -> None
      in
      let matching =
        List.for_all
          (fun payloads ->
            match ctx_of_events payloads with
            | Some c ->
                c.E.fallback = hint && c.E.response_id = Some "a"
                && (match c.E.token_usage with
                   | Some usage -> J.get_int "total_tokens" usage = Some 18
                   | None -> false)
            | None -> false)
          [
            [ created "a"; progress "a"; first; terminal ];
            [ progress "a"; first; terminal ];
            [
              first;
              {|{"type":"responsesapi.websocket_timing","timing_metrics":{"response_id":"a"}}|};
              terminal;
            ];
            [ Printf.sprintf {|{"type":"error","error":%s}|} error; terminal ];
          ]
      in
      let foreign =
        List.for_all
          (fun payloads ->
            match ctx_of_events payloads with
            | Some c ->
                c.E.fallback = None && c.E.token_usage = None
                && c.E.resolved_program = None
            | None -> false)
          [
            [ created "b"; first; terminal ];
            [ created "b"; terminal ];
            [ created "b"; progress "a"; first; terminal ];
            [
              {|{"type":"response.in_progress","response":{"id":"b","access_programs":null}}|};
              first; terminal;
            ];
            [
              created "a";
              Printf.sprintf
                {|{"type":"error","error":%s,"response":null}|} error;
              terminal;
            ];
          ]
      in
      (* output before the advisory withholds the hint *)
      let withheld =
        List.for_all
          (fun output ->
            match ctx_of_events [ output; first; terminal ] with
            | Some c -> c.E.fallback = None
            | None -> false)
          [
            {|{"type":"response.in_progress","response":{"id":"a","access_programs":{"cyber":"daybreak_blue"}}}|};
            {|{"type":"response.function_call_arguments.delta","delta":"{"}|};
            {|{"type":"response.output_text.delta","delta":17}|};
            {|{"type":"response.output_item.added","item":{}}|};
            {|{"type":"response.future_action.done"}|};
          ]
      in
      (* advisory alone: flushed at EOF without the hint *)
      let alone =
        match ctx_of_events [ first ] with
        | Some c -> c.E.fallback = None
        | None -> false
      in
      matching && foreign && withheld && alone );
    ( "cyber_fallback_distinguishes_resolved_access_from_unknown_access",
      List.for_all
        (fun (response, expected) ->
          match
            run
              [
                Printf.sprintf
                  {|{"type":"response.created","response":{%s}}|} response;
              ]
          with
          | [ Ok (S.Created { cyber_access_program; _ }) ] ->
              cyber_access_program = expected
          | _ -> false)
        [
          ("", None);
          ({|"access_programs":null|}, Some S.Cyber_standard);
          ( {|"access_programs":{"cyber":"daybreak_blue"}|},
            Some S.Daybreak_blue );
        ] );
    ( "audio_validation_codes_map_to_non_retryable_audio_input_errors_on_all_transports",
      let combined = "The combined audio input is too large." in
      List.for_all
        (fun (code, message, expected) ->
          let detail =
            Printf.sprintf {|{"code":"%s","message":"%s","param":"input"}|}
              code message
          in
          let http_details, _ =
            E.map_transport_http ~status:400 ~headers:[]
              ~body:(Printf.sprintf {|{"error":%s}|} detail) ()
          in
          let http_ok =
            match http_details with
            | E.Err_invalid_audio_input { kind; message = m } ->
                kind = expected && m = message
                && E.retry_delay_ms http_details ~retry_count:1
                     ~server_retry_after_ms:None
                   = None
            | _ -> false
          in
          let stream_ok =
            List.for_all
              (fun payload ->
                match err1 payload with
                | Some (E.Invalid_audio_input { kind; message = m } as e) ->
                    kind = expected && m = message && retry_delay e = None
                | _ -> false)
              [
                Printf.sprintf {|{"type":"error","error":%s}|} detail;
                Printf.sprintf
                  {|{"type":"response.failed","response":{"error":%s}}|}
                  detail;
              ]
          in
          http_ok && stream_ok)
        [
          ("audio_too_large", combined, E.Combined_too_large);
          ("audio_too_large", "The audio input is too long.", E.Recording_too_long);
          ("audio_too_large", "The audio input is too large.", E.Recording);
          ( "audio_too_large",
            "Audio duration 1260.01 exceeds maximum duration of 1200.0.",
            E.Recording_too_long );
          ( "audio_too_large",
            "Audio must be less than 100.0 MB in size.",
            E.Recording );
          ( "audio_too_large",
            "Audio duration unknown exceeds maximum duration of 1200.0.",
            E.Unknown_size_limit );
          ( "audio_too_large",
            "The combined audio input is too large. Retry later.",
            E.Unknown_size_limit );
          ("audio_too_large", "Invalid recording.", E.Unknown_size_limit);
          ("invalid_audio", combined, E.Recording);
          ("audio_too_short", "Invalid recording.", E.Recording);
          ("invalid_audio", "Invalid recording.", E.Recording);
          ("invalid_audio_data", "Invalid recording.", E.Recording);
          ("invalid_audio_format", "Invalid recording.", E.Recording);
          ("missing_audio_sample_rate", "Invalid recording.", E.Recording);
        ] );
    ( "policy_capacity_classification_preserves_overload_retry_behavior",
      List.for_all
        (fun (code, error_type, is_policy) ->
          List.for_all
            (fun retry_after ->
              let headers =
                match retry_after with
                | Some v ->
                    Printf.sprintf {|,"headers":{"Retry-After":"%s"}|} v
                | None -> ""
              in
              match
                err1
                  (Printf.sprintf
                     {|{"type":"response.failed","response":{"error":{"type":%s,"code":"%s"%s}}}|}
                     error_type code headers)
              with
              | Some e ->
                  let details, _ = E.map_api_error e in
                  (match details with
                  | E.Err_policy_capacity_unavailable -> is_policy
                  | E.Err_server_overloaded -> not is_policy
                  | _ -> false)
                  && retry_delay e
                     = Option.map (fun _ -> 3000) retry_after
                  && E.codex_err_to_string details
                     = (if is_policy then
                          "Policy-restricted capacity is unavailable. \
                           Please try again later."
                        else
                          "Selected model is at capacity. Please try a \
                           different model.")
              | None -> false)
            [ Some "3"; None ])
        [
          ("policy_capacity_unavailable", "null", true);
          ("server_is_overloaded", {|"policy_error"|}, false);
          ("server_is_overloaded", "null", false);
        ] );
    ( "terminal_failure_with_retry_header_ends_stream_immediately",
      List.for_all
        (fun (code, classify) ->
          List.for_all
            (fun form ->
              let payload =
                form code
                  {|,"plan_type":42,"headers":{"retry-after":"300"}|}
              in
              match run [ payload; completed ] with
              | [ Error e ] -> classify e && retry_delay e = None
              | _ -> false)
            [ error_form; failed ])
        [
          ("flex_unavailable", fun e -> e = E.Flex_unavailable);
          ("budget_reached", fun e -> e = E.Session_budget_exceeded);
          ( "api_key_spend_limit_exceeded",
            fun e -> e = E.Spend_limit_exceeded E.Api_key_scope );
          ( "project_spend_limit_exceeded",
            fun e -> e = E.Spend_limit_exceeded E.Project_scope );
          ( "organization_spend_limit_exceeded",
            fun e -> e = E.Spend_limit_exceeded E.Organization_scope );
          ( "inference_hook_denied",
            fun e -> match e with E.Inference_hook_denied _ -> true | _ -> false );
          ("context_length_exceeded", fun e -> e = E.Context_window_exceeded);
          ( "invalid_access_program",
            fun e -> match e with E.Invalid_request _ -> true | _ -> false );
          ( "unsupported_access_program",
            fun e -> match e with E.Invalid_request _ -> true | _ -> false );
          ( "content_policy_violation",
            fun e ->
              match e with
              | E.Content_policy_violation { status = None; _ } -> true
              | _ -> false );
          ( "access_program_not_enabled",
            fun e ->
              match e with E.Access_program_not_enabled _ -> true | _ -> false );
        ] );
    ( "statusless_model_errors_have_no_http_status",
      List.for_all
        (fun payload ->
          match err1 payload with
          | Some (E.Model_not_found { status; _ }) -> status = None
          | _ -> false)
        [ error_form "model_not_found" ""; failed "model_not_found" "" ] );
    ( "rate_limit_plaintext_loses_to_valid_error_header",
      List.for_all
        (fun code ->
          List.for_all
            (fun (header, expected) ->
              let headers =
                match header with
                | Some v ->
                    Printf.sprintf {|,"headers":{"Retry-After":"%s"}|} v
                | None -> ""
              in
              match
                err1
                  (failed code
                     (Printf.sprintf
                        {|,"message":"Try again in 35 seconds."%s|} headers))
              with
              | Some e -> retry_after_s e = Some expected
              | None -> false)
            [
              (Some "2", 2.0);
              (Some "0", 0.0);
              (Some "Wed, 21 Oct 2015 07:28:00 GMT", 0.0);
              (Some "bad", 35.0);
              (None, 35.0);
            ])
        [ "rate_limit_exceeded"; "slow_down" ] );
    ( "streamed_retry_after_uses_http_header_validation",
      List.for_all
        (fun (headers, expected) ->
          match
            err1
              (failed "rate_limit_exceeded"
                 (Printf.sprintf
                    {|,"message":"Try again in 12 seconds.","headers":%s|}
                    headers))
          with
          | Some e -> retry_after_s e = Some expected
          | None -> false)
        [
          ({|{"retry-after":"\n5\n"}|}, 12.0);
          ({|{"retry-after":"\t5\t"}|}, 5.0);
          ({|{"Retry-After":"5","retry-after":"30"}|}, 30.0);
        ] );
    ( "retry_header_survives_other_failed_responses",
      List.for_all
        (fun (code, is_overloaded) ->
          match
            err1 (failed code {|,"headers":{"retry-after":"7"}|})
          with
          | Some e ->
              let details, _ = E.map_api_error e in
              (match details with
              | E.Err_server_overloaded -> is_overloaded
              | E.Err_stream _ -> not is_overloaded
              | _ -> false)
              && retry_after_s e = Some 7.0 && retry_delay e = Some 7000
          | None -> false)
        [
          ("server_is_overloaded", true);
          ("safety_violation", false);
          ("unknown_failure", false);
        ] );
    ( "retry_header_does_not_override_terminal_errors",
      List.for_all
        (fun code ->
          match err1 (failed code {|,"headers":{"retry-after":"1"}|}) with
          | Some e -> retry_delay e = None
          | None -> false)
        [ "insufficient_quota"; "cyber_policy"; "bio_policy" ] );
    ( "strong_session_required_ends_the_stream_with_sign_in_guidance",
      List.for_all
        (fun (message, expected) ->
          List.for_all
            (fun form ->
              match
                run
                  [
                    form "daybreak_red_strong_session_required"
                      (Printf.sprintf
                         {|,"message":"%s","headers":{"retry-after":"300"}|}
                         message);
                    completed;
                  ]
              with
              | [ Error (E.Strong_session_required { message = m } as e) ] ->
                  m = expected && retry_delay e = None
              | _ -> false)
            [ error_form; failed ])
        [
          ("Use your workspace SSO.", "Use your workspace SSO.");
          ( " ",
            "Sign in again with a passkey or SSO, then reconnect the app \
             and retry." );
        ] );
    ( "terminal_codes_exit_keep_open_sse_in_both_event_forms",
      List.for_all
        (fun (code, classify) ->
          List.for_all
            (fun form ->
              match
                run
                  [
                    form code
                      {|,"message":"Rejected.","headers":{"Retry-After":"7"}|};
                    completed;
                  ]
              with
              | [ Error e ] -> classify e && retry_delay e = None
              | _ -> false)
            [ error_form; failed ])
        [
          ( "audio_too_large",
            fun e ->
              match e with
              | E.Invalid_audio_input { kind = E.Unknown_size_limit; _ } ->
                  true
              | _ -> false );
          ( "audio_too_short",
            fun e ->
              match e with
              | E.Invalid_audio_input { kind = E.Recording; _ } -> true
              | _ -> false );
          ( "invalid_audio",
            fun e ->
              match e with
              | E.Invalid_audio_input { kind = E.Recording; _ } -> true
              | _ -> false );
          ( "invalid_audio_data",
            fun e ->
              match e with
              | E.Invalid_audio_input { kind = E.Recording; _ } -> true
              | _ -> false );
          ( "invalid_audio_format",
            fun e ->
              match e with
              | E.Invalid_audio_input { kind = E.Recording; _ } -> true
              | _ -> false );
          ( "missing_audio_sample_rate",
            fun e ->
              match e with
              | E.Invalid_audio_input { kind = E.Recording; _ } -> true
              | _ -> false );
          ( "model_not_found",
            fun e ->
              match e with
              | E.Model_not_found { status = None; _ } -> true
              | _ -> false );
          ("insufficient_quota", fun e -> e = E.Quota_exceeded);
          ("credit_balance_exhausted", fun e -> e = E.Quota_exceeded);
          ( "api_key_spend_limit_exceeded",
            fun e -> e = E.Spend_limit_exceeded E.Api_key_scope );
          ( "organization_spend_limit_exceeded",
            fun e -> e = E.Spend_limit_exceeded E.Organization_scope );
          ( "project_spend_limit_exceeded",
            fun e -> e = E.Spend_limit_exceeded E.Project_scope );
          ("usage_not_included", fun e -> e = E.Usage_not_included);
          ( "invalid_prompt",
            fun e -> match e with E.Invalid_prompt _ -> true | _ -> false );
          ( "misalignment_policy_violation",
            fun e ->
              match e with
              | E.Misalignment_policy_violation _ -> true
              | _ -> false );
        ] );
    ( "overload_advice_survives_keep_open_sse_in_both_event_forms",
      List.for_all
        (fun (code, is_policy) ->
          let forms_ok =
            List.for_all
              (fun (header, expected) ->
                let extra =
                  match header with
                  | Some v ->
                      Printf.sprintf {|,"headers":{"Retry-After":"%s"}|} v
                  | None -> ""
                in
                List.for_all
                  (fun form ->
                    match run [ form code extra; completed ] with
                    | [ Error e ] ->
                        let details, _ = E.map_api_error e in
                        (match details with
                        | E.Err_policy_capacity_unavailable -> is_policy
                        | E.Err_server_overloaded -> not is_policy
                        | _ -> false)
                        && retry_delay e = expected
                    | _ -> false)
                  [ error_form; failed ])
              [
                (Some "7", Some 7000);
                (Some "bad", None);
                (None, None);
              ]
          in
          (* error headers win over event headers; event headers
             are the fallback *)
          let precedence =
            (match
               err1
                 (Printf.sprintf
                    {|{"type":"error","headers":{"Retry-After":"9"},"error":{"code":"%s","headers":{"Retry-After":"3"}}}|}
                    code)
             with
            | Some e -> retry_delay e = Some 3000
            | None -> false)
            &&
            match
              err1
                (Printf.sprintf
                   {|{"type":"error","headers":{"Retry-After":"9"},"error":{"code":"%s"}}|}
                   code)
            with
            | Some e -> retry_delay e = Some 9000
            | None -> false
          in
          forms_ok && precedence)
        [
          ("server_is_overloaded", false);
          ("policy_capacity_unavailable", true);
        ] );
    ( "retryable_failed_response_preserves_advice_before_sse_eof",
      match
        run
          [
            failed "rate_limit_exceeded"
              {|,"message":"Try again in 35 seconds.","headers":{"Retry-After":"2"}|};
            completed;
          ]
      with
      | [ Error e ] -> retry_delay e = Some 2000
      | _ -> false );
  ]

let probes = responses_probes @ error_probes

let production_agrees () =
  List.length probes = registry_count && List.for_all snd probes
