(* Unit-test transcription: codex-api/src/api_bridge_tests.rs
   (upstream 52baeae), semantic 1:1 against map_api_error /
   TransportError::Http mapping.  Each check below pins one or
   more upstream test fns by name in its label; negative rows
   (generic/other-code/unparseable/blank) are permanent probes.
   Retry-After deadline/elapsed-advice cases
   (http_policy_capacity_*, map_api_error_preserves_retry_delay,
   http_retry_deadline_*, route_rate_limit_* advice arm) need
   the paused-clock RetryAfter deadline surface occx does not
   expose at this boundary: registered blocked in
   UNIT-TEST-VERDICT.md, subreason arm pinned here. *)

module E = Codex_api_error
module R = Codex_retry

let map_http ?(headers = []) status body =
  E.map_transport_http ~status ~headers ~body ()

let retryable err =
  E.retry_delay_ms err ~retry_count:1 ~server_retry_after_ms:None <> None

let tag = function
  | E.Err_server_overloaded -> "server_overloaded"
  | E.Err_policy_capacity_unavailable -> "policy_capacity"
  | E.Err_rate_limit_exceeded _ -> "rate_limit_exceeded"
  | E.Err_unexpected_status _ -> "unexpected_status"
  | E.Err_workspace_access_denied _ -> "workspace_access_denied"
  | E.Err_model_not_found _ -> "model_not_found"
  | E.Err_session_budget_exceeded -> "session_budget"
  | E.Err_quota_exceeded -> "quota"
  | E.Err_usage_limit_reached _ -> "usage_limit"
  | E.Err_spend_limit_exceeded E.Api_key_scope -> "spend_api_key"
  | E.Err_spend_limit_exceeded E.Project_scope -> "spend_project"
  | E.Err_spend_limit_exceeded E.Organization_scope -> "spend_org"
  | E.Err_gateway_spend_limit_exceeded _ -> "gateway_spend"
  | E.Err_retry_limit _ -> "retry_limit"
  | E.Err_invalid_request _ -> "invalid_request"
  | E.Err_invalid_prompt _ -> "invalid_prompt"
  | E.Err_inference_hook_denied _ -> "inference_hook_denied"
  | E.Err_content_policy_violation _ -> "content_policy"
  | E.Err_cyber_policy _ -> "cyber_policy"
  | E.Err_bio_policy _ -> "bio_policy"
  | E.Err_misalignment_policy_violation _ -> "misalignment"
  | E.Err_strong_session_required _ -> "strong_session"
  | E.Err_content_filter -> "content_filter"
  | _ -> "other"

let err_body code =
  Printf.sprintf {|{"error":{"code":"%s","message":"retry later"}}|} code

let run check =
  (* map_api_error_preserves_content_filter_retry_and_public_error
     + map_api_error_preserves_typed_errors *)
  check
    "utest api_bridge content_filter and typed errors preserved"
    (let err, _ = E.map_api_error E.Content_filter in
     tag err = "content_filter" && retryable err
     && E.codex_err_to_string err
        = "stream disconnected before completion: Incomplete response \
           returned, reason: content_filter"
     && List.for_all
          (fun (api, expected) ->
            let err, _ = E.map_api_error api in
            tag err = expected
            && E.codex_err_to_string err = "This request was rejected."
            && not (retryable err))
          [
            ( E.Inference_hook_denied
                { message = "This request was rejected." },
              "inference_hook_denied" );
            (E.Bio_policy { message = "This request was rejected." },
             "bio_policy");
            ( E.Invalid_prompt { message = "This request was rejected." },
              "invalid_prompt" );
          ]);
  (* map_http_error_classifies_provider_codes *)
  check "utest api_bridge http provider code classification table"
    (List.for_all
       (fun (status, code, expected, can_retry) ->
         let err, _ = map_http status (err_body code) in
         tag err = expected && retryable err = can_retry
         &&
         match err with
         | E.Err_model_not_found { status = s; _ } -> s = Some status
         | _ -> true)
       [
         (503, "server_is_overloaded", "server_overloaded", false);
         (503, "slow_down", "rate_limit_exceeded", true);
         (503, "unknown_error", "unexpected_status", true);
         (400, "model_not_found", "model_not_found", false);
         (400, "budget_reached", "session_budget", false);
         (403, "model_not_found", "model_not_found", false);
         (404, "model_not_found", "model_not_found", false);
         (404, "resource_not_found", "unexpected_status", true);
       ]);
  (* map_api_error_maps_cyber_policy_from_400_body,
     _maps_wrapped_websocket_cyber_policy_from_400_body,
     _uses_cyber_policy_fallback_for_missing_message *)
  check "utest api_bridge cyber policy 400 wrapped and fallback"
    (let msg status body =
       match fst (map_http status body) with
       | E.Err_cyber_policy { message; _ } -> Some message
       | _ -> None
     in
     msg 400
       {|{"error":{"message":"This request has been flagged for potentially high-risk cyber activity.","type":"invalid_request","param":null,"code":"cyber_policy"}}|}
     = Some
         "This request has been flagged for potentially high-risk cyber \
          activity."
     && msg 400
          {|{"type":"error","status":400,"error":{"message":"This websocket request was flagged.","type":"invalid_request","code":"cyber_policy"}}|}
        = Some "This websocket request was flagged."
     && msg 400 {|{"error":{"code":"cyber_policy"}}|}
        = Some
            "This request has been flagged for possible cybersecurity risk."
     (* negative: cyber code at 403 is not the cyber arm *)
     && msg 403 {|{"error":{"code":"cyber_policy","message":"x"}}|} = None);
  (* map_api_error_maps_http_and_wrapped_websocket_typed_errors:
     5 codes x wrapped/plain x message present/missing/empty/blank *)
  check "utest api_bridge http wrapped typed errors message fallback"
    (List.for_all
       (fun (status, code, expected, fallback) ->
         List.for_all
           (fun wrapped ->
             List.for_all
               (fun (message, expected_message) ->
                 let inner =
                   match message with
                   | None -> Printf.sprintf {|"code":"%s"|} code
                   | Some m ->
                       Printf.sprintf {|"code":"%s","message":"%s"|} code m
                 in
                 let body =
                   if wrapped then
                     Printf.sprintf
                       {|{"type":"error","status":%d,"error":{%s}}|} status
                       inner
                   else Printf.sprintf {|{"error":{%s}}|} inner
                 in
                 let err, _ = map_http status body in
                 tag err = expected
                 && E.codex_err_to_string err = expected_message
                 && not (retryable err))
               [
                 (Some "This request was rejected.",
                  "This request was rejected.");
                 (None, fallback);
                 (Some "", fallback);
                 (Some "  ", fallback);
               ])
           [ false; true ])
       [
         ( 400, "content_policy_violation", "content_policy",
           "The input was rejected by the content policy." );
         ( 400, "bio_policy", "bio_policy",
           "This content was flagged for possible biological risk." );
         (400, "invalid_prompt", "invalid_prompt", "Invalid request.");
         ( 403, "inference_hook_denied", "inference_hook_denied",
           "Your workspace inference hook blocked this request." );
         ( 403, "daybreak_red_strong_session_required", "strong_session",
           "Sign in again with a passkey or SSO, then reconnect the app and \
            retry." );
       ]);
  (* map_api_error_retains_only_the_catalog_miss_subreason +
     map_api_error_preserves_the_unsupported_value_subreason *)
  check "utest api_bridge catalog miss and unsupported value subreasons"
    (List.for_all
       (fun (status, subreason, expected) ->
         let body =
           Printf.sprintf
             {|{"error":{"code":"model_not_found","message":"model_not_in_accessible_catalog","subreason":%s}}|}
             (match subreason with
              | None -> "null"
              | Some s -> Printf.sprintf {|"%s"|} s)
         in
         let err, _ = map_http status body in
         match err with
         | E.Err_model_not_found { message; subreason = got; _ } ->
             message = "model_not_in_accessible_catalog"
             && got = expected && not (retryable err)
         | _ -> false)
       [
         (400, Some "model_not_in_accessible_catalog",
          Some E.Model_not_in_accessible_catalog);
         (400, None, None);
         (400, Some "unrecognized_reason", None);
         (404, Some "model_not_in_accessible_catalog", None);
       ]
     && List.for_all
          (fun (status, typ, code, param, expected) ->
            let body =
              Printf.sprintf
                {|{"error":{"type":"%s","code":"%s","message":"Unsupported value"%s}}|}
                typ code
                (match param with
                 | None -> ""
                 | Some p -> Printf.sprintf {|,"param":"%s"|} p)
            in
            let err, subreason = map_http status body in
            subreason = expected
            &&
            if status = 400 then
              tag err = "invalid_request"
              && E.codex_err_to_string err = body
              && not (retryable err)
            else true)
          [
            (400, "invalid_request_error", "unsupported_value",
             Some "text.verbosity", Some E.Unsupported_value);
            (400, "invalid_request_error", "unsupported_value", None,
             Some E.Unsupported_value);
            (400, "invalid_request_error", "invalid_value", None, None);
            (400, "server_error", "unsupported_value", None, None);
            (403, "invalid_request_error", "unsupported_value", None, None);
          ]);
  (* misalignment 400/403, details 403, wrapped details,
     other-400-generic negative probe *)
  check "utest api_bridge misalignment arms details and generic 400"
    (let plain status =
       fst
         (map_http status
            {|{"error":{"message":"This request violated the misalignment policy.","type":"invalid_request_error","code":"misalignment_policy_violation"}}|})
     in
     List.for_all
       (fun status ->
         match plain status with
         | E.Err_misalignment_policy_violation { message; misalignment } ->
             message = "This request violated the misalignment policy."
             && misalignment = None
             && not (retryable (plain status))
         | _ -> false)
       [ 400; 403 ]
     && (let details_of body =
           match fst (map_http 403 body) with
           | E.Err_misalignment_policy_violation { message; misalignment } ->
               Some (message, misalignment)
           | _ -> None
         in
         let want error_type =
           Some
             {
               E.error_type = Some error_type;
               review_target = Some " RB/opaque== ";
               detailed_explanation =
                 Some "The agent attempted an external transfer.";
               steer_message = Some "Do not transfer the user's files.";
             }
         in
         details_of
           {|{"error":{"message":"This request violated the misalignment policy.","code":"misalignment_policy_violation","misalignment":{"error_type":"unauthorized_data_transfer","review_target":" RB/opaque== ","detailed_explanation":"The agent attempted an external transfer.","steer":{"message":"Do not transfer the user's files."}}}}|}
         = Some
             ( "This request violated the misalignment policy.",
               want "unauthorized_data_transfer" )
         && details_of
              {|{"type":"error","status":403,"error":{"message":"This websocket request violated the misalignment policy.","code":"misalignment_policy_violation","misalignment":{"error_type":"future_safety_category","review_target":" RB/opaque== ","detailed_explanation":"The agent attempted an external transfer.","steer":{"message":"Do not transfer the user's files."}}}}|}
            = Some
                ( "This websocket request violated the misalignment policy.",
                  want "future_safety_category" ))
     && List.for_all
          (fun code ->
            let body =
              Printf.sprintf
                {|{"error":{"message":"Some other bad request.","code":"%s"}}|}
                code
            in
            match fst (map_http 400 body) with
            | E.Err_invalid_request message -> message = body
            | _ -> false)
          [ "invalid_request"; "some_other_policy" ]);
  (* map_api_error_attributes_only_coded_request_authorization_denials *)
  check "utest api_bridge request authorization denied attribution"
    (let provider =
       {|{"type":"invalid_request_error","code":"request_authorization_denied","message":"The request could not be authorized"}|}
     in
     List.for_all
       (fun (status, body, expected) ->
         let err, subreason = map_http status body in
         subreason = expected
         &&
         match err with
         | E.Err_unexpected_status r -> r.status = status && r.body = body
         | _ -> false)
       [
         ( 403,
           Printf.sprintf
             {|{"detail":"The request could not be authorized","error":%s}|}
             provider,
           Some E.Request_authorization_denied );
         ( 403,
           Printf.sprintf {|{"type":"error","status":403,"error":%s}|}
             provider,
           Some E.Request_authorization_denied );
         (403, {|{"detail":"Forbidden"}|}, None);
         (403, {|{"detail":"The request could not be authorized"}|}, None);
         ( 401,
           Printf.sprintf
             {|{"detail":"The request could not be authorized","error":%s}|}
             provider,
           None );
       ]);
  (* map_api_error_distinguishes_http_quota_errors_from_rate_limits
     + route_rate_limit subreason arm (advice arm blocked, header) *)
  check "utest api_bridge quota versus rate limit table"
    (List.for_all
       (fun (error, expected) ->
         let err, _ =
           map_http 429 (Printf.sprintf {|{"error":%s}|} error)
         in
         tag err = expected)
       [
         ({|{"type":"usage_limit_reached","code":"different_code"}|},
          "usage_limit");
         ({|{"type":"insufficient_quota","code":"spend_limit_reached"}|},
          "quota");
         ({|{"type":"insufficient_quota"}|}, "quota");
         ({|{"code":"insufficient_quota"}|}, "quota");
         ({|{"code":"credit_balance_exhausted"}|}, "quota");
         ( {|{"type":"insufficient_quota","code":"api_key_spend_limit_exceeded"}|},
           "spend_api_key" );
         ( {|{"type":"insufficient_quota","code":"organization_spend_limit_exceeded"}|},
           "spend_org" );
         ( {|{"type":"insufficient_quota","code":"project_spend_limit_exceeded"}|},
           "spend_project" );
         ({|{"code":"organization_usage_limit_exceeded"}|}, "quota");
         ({|{"type":"rate_limit_error","code":"rate_limit_exceeded"}|},
          "retry_limit");
         ({|{"type":"rate_limit_error","code":"slow_down"}|}, "retry_limit");
       ]
     && (let route code =
           let body =
             match code with
             | None -> {|{"detail":"Rate limit exceeded"}|}
             | Some c ->
                 Printf.sprintf
                   {|{"detail":"Rate limit exceeded","error":{"code":"%s","message":"Rate limit exceeded"}}|}
                   c
           in
           map_http ~headers:[ ("x-request-id", "gateway-request") ] 429 body
         in
         snd (route None) = None
         && (let err, sub = route (Some "route_rate_limit_exceeded") in
             tag err = "retry_limit"
             && sub = Some E.Route_rate_limit_exceeded)
         && snd (route (Some "rate_limit_exceeded")) = None));
  (* gateway_spend_limit_preserves_guidance_and_optional_rate_limits *)
  check "utest api_bridge gateway spend limit guidance and snapshot"
    (let gateway message headers =
       let body =
         Printf.sprintf
           {|{"error":{"type":"usage_limit_reached","code":"spend_limit_reached","resets_at":"end of month"%s}}|}
           (match message with
            | None -> ""
            | Some m -> Printf.sprintf {|,"message":"%s"|} m)
       in
       fst (map_http ~headers 429 body)
     in
     (match
        gateway (Some "Request access at https://example.com/budget")
          [ ("x-codex-rate-limit-reached-type",
             "workspace_owner_usage_limit_reached") ]
      with
      | E.Err_gateway_spend_limit_exceeded { message; rate_limits } ->
          message = "Request access at https://example.com/budget"
          && (match rate_limits with
              | Some s ->
                  s.R.rate_limit_reached_type
                  = Some "workspace_owner_usage_limit_reached"
              | None -> false)
      | _ -> false)
     && List.for_all
          (fun message ->
            match
              gateway message [ ("content-type", "application/json") ]
            with
            | E.Err_gateway_spend_limit_exceeded { message; rate_limits } ->
                message
                = "You've reached your spend limit. Contact your \
                   administrator for more access."
                && rate_limits = None
            | _ -> false)
          [ None; Some "  \\n" ]);
  (* usage-limit window / limit_name / no-fallback / reached-type
     snapshot copy / unparseable reached-type negative probes *)
  check "utest api_bridge usage limit window name reached snapshot"
    (List.for_all
       (fun (window, expected) ->
         let body =
           Printf.sprintf
             {|{"error":{"type":"usage_limit_reached","plan_type":"pro"%s}}|}
             (match window with
              | None -> ""
              | Some w -> Printf.sprintf {|,"limit_window_minutes":%s|} w)
         in
         match fst (map_http 429 body) with
         | E.Err_usage_limit_reached { limit_window_minutes; _ } ->
             limit_window_minutes = expected
         | _ -> false)
       [
         (None, None);
         (Some "null", None);
         (Some "300", Some 300);
         (Some "10080", Some 10080);
         (Some "-1", None);
         (Some "65536", None);
         (Some {|"300"|}, None);
         (Some {|{"minutes":300}|}, None);
       ]
     && (let usage headers =
           fst
             (map_http ~headers 429
                {|{"error":{"type":"usage_limit_reached","plan_type":"pro"}}|})
         in
         (match
            usage
              [
                ("x-codex-active-limit", "codex_other");
                ("x-codex-other-limit-name", "codex_other");
              ]
          with
          | E.Err_usage_limit_reached { limit_name; _ } ->
              limit_name = Some "codex_other"
          | _ -> false)
         && (match usage [ ("x-codex-active-limit", "codex_other") ] with
             | E.Err_usage_limit_reached { limit_name; _ } ->
                 limit_name = None
             | _ -> false)
         && List.for_all
              (fun (active, expected_id) ->
                let headers =
                  (match active with
                   | None -> []
                   | Some a -> [ ("x-codex-active-limit", a) ])
                  @ [
                      ("x-codex-credits-has-credits", "true");
                      ("x-codex-credits-unlimited", "false");
                      ("x-codex-credits-balance", "");
                      ( "x-codex-rate-limit-reached-type",
                        "workspace_member_usage_limit_reached" );
                    ]
                in
                (match usage headers with
                 | E.Err_usage_limit_reached
                     { rate_limit_reached_type; _ } ->
                     rate_limit_reached_type
                     = Some "workspace_member_usage_limit_reached"
                 | _ -> false)
                &&
                match R.parse_rate_limit_for_limit headers active with
                | Some s ->
                    s.R.limit_id = Some expected_id
                    && (match s.R.credits with
                        | Some c ->
                            c.R.has_credits && not c.R.unlimited
                            && c.R.balance = None
                        | None -> false)
                | None -> false)
              [ (None, "codex"); (Some "codex_other", "codex_other") ]
         && List.for_all
              (fun value ->
                match
                  usage [ ("x-codex-rate-limit-reached-type", value) ]
                with
                | E.Err_usage_limit_reached
                    { rate_limit_reached_type; _ } ->
                    rate_limit_reached_type = None
                | _ -> false)
              [ "future_rate_limit_reached_type"; "\xff" ]));
  (* only_an_explicit_workspace_403_stops_retries (full table) *)
  check "utest api_bridge explicit workspace 403 table"
    (let provider = {|{"error":{"code":"invalid_workspace_selected"}}|} in
     let detail = {|{"detail":{"code":"invalid_workspace_selected"}}|} in
     let denied = {|{"detail":{"code":"codex_workspace_access_denied"}}|} in
     let other = {|{"detail":{"code":"route_rate_limited"}}|} in
     let header =
       ("x-error-json", Codex_age.b64_encode_padded provider)
     in
     List.for_all
       (fun (status, body, with_header, terminal) ->
         let headers =
           ("x-request-id", "req-403")
           :: (if with_header then [ header ] else [])
         in
         let err, _ = map_http ~headers status body in
         (tag err = "workspace_access_denied") = terminal
         && (not (retryable err)) = terminal
         && Codex_encoding_utilities.contains_substring
              (E.codex_err_to_string err) "req-403")
       [
         (403, detail, false, true);
         (403, denied, false, true);
         (503, denied, false, false);
         (403, provider, false, true);
         (403, "", true, true);
         (403, "", false, false);
         (403, "invalid_workspace_selected", false, false);
         (403, other, true, false);
         (401, detail, true, false);
       ]);
  (* map_api_error_extracts_identity_auth_details_from_headers +
     runtime_auth_denials_stop_retries_without_losing_http_diagnostics *)
  check "utest api_bridge identity headers and runtime auth denials"
    ((match
        fst
          (map_http
             ~headers:
               [
                 ("x-request-id", "req-401");
                 ("cf-ray", "ray-401");
                 ( "x-openai-authorization-error",
                   "missing_authorization_header" );
                 ( "x-error-json",
                   Codex_age.b64_encode_padded
                     {|{"error":{"code":"token_expired"}}|} );
               ]
             401 {|{"detail":"Unauthorized"}|})
      with
      | E.Err_unexpected_status r ->
          r.request_id = Some "req-401" && r.cf_ray = Some "ray-401"
          && r.identity_authorization_error
             = Some "missing_authorization_header"
          && r.identity_error_code = Some "token_expired"
      | _ -> false)
     && List.for_all
          (fun (status, code, can_retry) ->
            List.for_all
              (fun in_header ->
                let details =
                  Printf.sprintf {|{"error":{"code":"%s"}}|} code
                in
                let headers, body =
                  if in_header then
                    ( [
                        ("x-request-id", "request-runtime");
                        ( "x-error-json",
                          Codex_age.b64_encode_padded details );
                      ],
                      {|{"detail":"Unauthorized"}|} )
                  else ([ ("x-request-id", "request-runtime") ], details)
                in
                let err, _ = map_http ~headers status body in
                retryable err = can_retry
                &&
                match err with
                | E.Err_unexpected_status r ->
                    r.body = body && r.status = status
                    && r.request_id = Some "request-runtime"
                | _ -> false)
              [ false; true ])
          [
            (403, "runtime_assertion_invalid", false);
            (403, "runtime_instance_paused", false);
            (403, "runtime_instance_revoked", false);
            (401, "invalid_agent_instance_assertion", false);
            (503, "runtime_verification_unavailable", true);
            (503, "agent_instance_authentication_unavailable", true);
            (401, "token_expired", true);
            (403, "ordinary_policy_denial", true);
          ])
