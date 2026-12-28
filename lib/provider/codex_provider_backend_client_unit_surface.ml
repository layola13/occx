(* Provider unit-test surface, backend-client main-path
   cluster registry.  Semantic 1:1 pins beyond the 509 cases
   registered in UNIT-TEST-VERDICT.md (denominator 1,254):
   client.rs (13), types.rs workspace messages (1),
   analytics_tests.rs (4), chatgpt_turn_cost_tests.rs (4),
   plan_history_tests.rs (1), profile_tests.rs (1),
   rate_limit_resets_tests.rs (2), task_usage_tests.rs (2),
   thread_usage_tests.rs (8) and turn_usage.rs tests (2).
   Lion four-class split: pure semantic 14 (plan/reached
   mapping, snapshot preference, paths and payloads, visible
   totals, decimal credit ordering, workspace message and
   reset payload decoding), mock IO 24 (injected transport
   seam driving the production client entries, the wiremock
   role upstream), blocked 0, implementation detail 0.
   client_request_tests.rs (12) and runtime_auth_tests.rs (7)
   remain for a later round.  Negative rows are permanent:
   another report's analytics shape and another thread's
   usage are rejected without echoing the body, provider
   headers never override client auth or account, invalid
   batches fail before any HTTP, and absence of
   ordinary_usage_allowed is not permission.  Synthetic
   values only. *)

module B = Codex_backend
module C = Codex_backend_client
module A = Codex_backend_analytics
module J = Codex_json

let registry_count = 38

let safe probe = try probe () with _ -> false

let header headers name =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = String.lowercase_ascii name then Some v
      else None)
    headers

let contains text sub =
  let n = String.length text and m = String.length sub in
  let rec go i = i + m <= n && (String.sub text i m = sub || go (i + 1)) in
  go 0

let json_of text =
  match J.of_string text with Ok json -> json | Error _ -> J.Null

(* Mock transport: records every request, answers through the
   supplied handler. *)
let mock handler =
  let requests = ref [] in
  let send request =
    requests := !requests @ [ request ];
    Ok (handler request)
  in
  (requests, send)

let ok_json body = { C.status = 200; content_type = "application/json"; body }

let client_of send base_url =
  C.make_client ~base_url ~send ()

let snapshot_payload text =
  match C.rate_limit_snapshots_from_payload (json_of text) with
  | Ok snapshots -> snapshots
  | Error _ -> []

let probes =
  [
    ( "map_plan_type_supports_business_variants",
      safe (fun () ->
          B.map_backend_plan_type "self_serve_business_prolite"
          = "self_serve_business_prolite"
          && B.map_backend_plan_type "self_serve_business_usage_based"
             = "self_serve_business_usage_based"
          && B.map_backend_plan_type "enterprise_cbp_usage_based"
             = "enterprise_cbp_usage_based"
          && B.map_backend_plan_type "enterprise_cbp_automation"
             = "enterprise_cbp_automation"
          && B.map_backend_plan_type "ent26" = "ent26"
          && B.map_backend_plan_type "hc_consumption" = "hc_consumption"
          && B.map_backend_plan_type "law" = "law"
          && B.map_backend_plan_type "finserv" = "finserv"
          && B.map_backend_plan_type "education" = "edu"
          && B.map_backend_plan_type "guest" = "unknown"
          && B.map_backend_plan_type "future_plan" = "unknown") );
    ( "usage_payload_maps_primary_and_additional_rate_limits",
      safe (fun () ->
          match
            snapshot_payload
              {|{"plan_type":"pro",
                 "rate_limit":{"allowed":true,"limit_reached":false,
                   "primary_window":{"used_percent":42,"limit_window_seconds":300,"reset_after_seconds":0,"reset_at":123},
                   "secondary_window":{"used_percent":84,"limit_window_seconds":3600,"reset_after_seconds":0,"reset_at":456}},
                 "additional_rate_limits":[{"limit_name":"codex_other","metered_feature":"codex_other",
                   "rate_limit":{"allowed":true,"limit_reached":false,
                     "primary_window":{"used_percent":70,"limit_window_seconds":900,"reset_after_seconds":0,"reset_at":789},
                     "secondary_window":null}}],
                 "credits":{"has_credits":true,"unlimited":false,"balance":"9.99"},
                 "spend_control":{"reached":false,"individual_limit":{"source":null,"unit":"usd","limit":"25000","used":"8000","remaining":"17000","used_percent":32,"remaining_percent":68,"reset_after_seconds":3600,"reset_at":789}},
                 "rate_limit_reached_type":{"type":"workspace_member_credits_depleted"}}|}
          with
          | [ primary; additional ] ->
              primary.C.limit_id = Some "codex"
              && primary.C.limit_name = None
              && Option.map (fun w -> w.C.used_percent) primary.C.primary
                 = Some 42.0
              && Option.map (fun (w : C.rate_limit_window) -> w.C.window_minutes) primary.C.primary
                 = Some (Some 5L)
              && Option.map (fun w -> w.C.used_percent) primary.C.secondary
                 = Some 84.0
              && primary.C.credits
                 = Some
                     {
                       C.has_credits = true;
                       unlimited = false;
                       balance = Some "9.99";
                     }
              && primary.C.plan_type = Some "pro"
              && primary.C.spend_control_reached = Some false
              && primary.C.rate_limit_reached_type
                 = Some "workspace_member_credits_depleted"
              && primary.C.individual_limit
                 = Some
                     {
                       C.unit = "usd";
                       limit = "25000";
                       used = "8000";
                       remaining_percent = 68L;
                       resets_at = 789L;
                     }
              && additional.C.limit_id = Some "codex_other"
              && additional.C.limit_name = Some "codex_other"
              && Option.map (fun w -> w.C.used_percent) additional.C.primary
                 = Some 70.0
              && additional.C.credits = None
              && additional.C.individual_limit = None
              && additional.C.spend_control_reached = None
              && additional.C.plan_type = Some "pro"
              && additional.C.rate_limit_reached_type = None
          | _ -> false) );
    ( "usage_payload_maps_zero_rate_limit_when_primary_absent",
      safe (fun () ->
          match
            snapshot_payload
              {|{"plan_type":"plus","additional_rate_limits":[{"limit_name":"codex_other","metered_feature":"codex_other","rate_limit":null}]}|}
          with
          | [ primary; additional ] ->
              primary.C.limit_id = Some "codex"
              && primary.C.limit_name = None && primary.C.primary = None
              && additional.C.limit_id = Some "codex_other"
              && additional.C.limit_name = Some "codex_other"
          | _ -> false) );
    ( "usage_payload_maps_spend_control_reached_without_individual_limit",
      safe (fun () ->
          match
            snapshot_payload
              {|{"plan_type":"enterprise_cbp_usage_based","spend_control":{"reached":true,"individual_limit":null}}|}
          with
          | [ snapshot ] ->
              snapshot.C.spend_control_reached = Some true
              && snapshot.C.individual_limit = None
          | _ -> false) );
    ( "preferred_snapshot_selection_matches_get_rate_limits_behavior",
      safe (fun () ->
          let snapshot limit_id used =
            {
              C.limit_id = Some limit_id;
              limit_name = Some limit_id;
              normal_model_slug = None;
              primary =
                Some
                  {
                    C.used_percent = used;
                    window_minutes = Some 60L;
                    resets_at = Some 1L;
                  };
              secondary = None;
              credits = None;
              individual_limit = None;
              spend_control_reached = None;
              plan_type = Some "pro";
              rate_limit_reached_type = None;
            }
          in
          let other = snapshot "codex_other" 90.0 in
          let codex = snapshot "codex" 10.0 in
          C.preferred_snapshot [ other; codex ] = Some codex
          && C.preferred_snapshot [ other ] = Some other
          && C.preferred_snapshot [] = None) );
    ( "usage_payload_maps_every_rate_limit_reached_type",
      safe (fun () ->
          List.for_all
            (fun (kind, expected) ->
              match
                snapshot_payload
                  (Printf.sprintf
                     {|{"plan_type":"plus","rate_limit_reached_type":{"type":"%s"}}|}
                     kind)
              with
              | [ snapshot ] ->
                  snapshot.C.rate_limit_reached_type = expected
              | _ -> false)
            [
              ("rate_limit_reached", Some "rate_limit_reached");
              ( "workspace_owner_credits_depleted",
                Some "workspace_owner_credits_depleted" );
              ( "workspace_member_credits_depleted",
                Some "workspace_member_credits_depleted" );
              ( "workspace_owner_usage_limit_reached",
                Some "workspace_owner_usage_limit_reached" );
              ( "workspace_member_usage_limit_reached",
                Some "workspace_member_usage_limit_reached" );
              ("unknown", None);
              ("future_kind", None);
            ]) );
    ( "usage_payload_preserves_absent_rate_limit_reached_type",
      safe (fun () ->
          match snapshot_payload {|{"plan_type":"plus"}|} with
          | [ snapshot ] -> snapshot.C.rate_limit_reached_type = None
          | _ -> false) );
    ( "add_credits_nudge_email_uses_expected_paths_and_bodies",
      safe (fun () ->
          let requests, send = mock (fun _ -> ok_json "{}") in
          let codex = client_of send "https://example.test" in
          let chatgpt = client_of send "https://chatgpt.com/backend-api" in
          C.send_add_credits_nudge_email_url codex
          = "https://example.test/api/codex/accounts/send_add_credits_nudge_email"
          && C.send_add_credits_nudge_email_url chatgpt
             = "https://chatgpt.com/backend-api/wham/accounts/send_add_credits_nudge_email"
          && C.send_add_credits_nudge_email codex "credits" = Ok ()
          && C.send_add_credits_nudge_email codex "usage_limit" = Ok ()
          &&
          match !requests with
          | [ first; second ] ->
              first.C.meth = "POST"
              && first.C.body = Some {|{"credit_type":"credits"}|}
              && second.C.body = Some {|{"credit_type":"usage_limit"}|}
              && header first.C.headers "content-type"
                 = Some "application/json"
          | _ -> false) );
    ( "token_usage_profile_uses_expected_paths",
      safe (fun () ->
          let _, send = mock (fun _ -> ok_json "{}") in
          C.token_usage_profile_url (client_of send "https://example.test")
          = "https://example.test/api/codex/profiles/me"
          && C.token_usage_profile_url
               (client_of send "https://chatgpt.com/backend-api")
             = "https://chatgpt.com/backend-api/wham/profiles/me") );
    ( "workspace_messages_uses_expected_paths",
      safe (fun () ->
          let _, send = mock (fun _ -> ok_json "{}") in
          C.workspace_messages_url (client_of send "https://example.test")
          = "https://example.test/api/codex/workspace-messages"
          && C.workspace_messages_url
               (client_of send "https://chatgpt.com/backend-api")
             = "https://chatgpt.com/backend-api/wham/workspace-messages") );
    ( "user_settings_request_uses_expected_paths_and_revalidates_cached_responses",
      safe (fun () ->
          let requests, send =
            mock (fun request ->
                if contains request.C.url "/backend-api/wham/" then
                  ok_json {|{"commit_attribution_enabled":false}|}
                else ok_json {|{"commit_attribution_enabled":true}|})
          in
          let codex = client_of send "https://example.test" in
          let chatgpt =
            client_of send "https://example.test/backend-api"
          in
          (match
             (C.get_user_settings codex, C.get_user_settings chatgpt)
           with
          | Ok first, Ok second ->
              first.C.commit_attribution_enabled
              && not second.C.commit_attribution_enabled
          | _ -> false)
          &&
          match !requests with
          | [ first; second ] ->
              first.C.url
              = "https://example.test/api/codex/settings/user"
              && second.C.url
                 = "https://example.test/backend-api/wham/settings/user"
              && List.for_all
                   (fun request ->
                     request.C.meth = "GET"
                     && header request.C.headers "cache-control"
                        = Some "no-cache, no-store")
                   !requests
          | _ -> false) );
    ( "user_settings_missing_attribution_policy_defaults_to_disabled",
      safe (fun () ->
          C.user_settings_of_json (json_of "{}")
          = Ok { C.commit_attribution_enabled = false }
          && C.user_settings_of_json
               (json_of {|{"commit_attribution_enabled":true}|})
             = Ok { C.commit_attribution_enabled = true }) );
    ( "authenticated_user_settings_client_uses_active_workspace_headers",
      safe (fun () ->
          let _, send = mock (fun _ -> ok_json "{}") in
          let client =
            C.make_client ~base_url:"https://chatgpt.com/backend-api"
              ~auth_headers:[ ("authorization", "Bearer synthetic-token") ]
              ~account_id:"workspace-123" ~send ()
          in
          let headers = C.headers client in
          header headers "authorization" = Some "Bearer synthetic-token"
          && header headers "chatgpt-account-id" = Some "workspace-123") );
    ( "workspace_messages_response_deserializes_messages",
      safe (fun () ->
          match
            C.workspace_messages_of_json
              (json_of
                 {|{"messages":[
                    {"message_id":"headline-id","message_type":"headline","message_body":"Headline body","created_at":"2026-06-14T00:00:00Z","archived_at":null},
                    {"message_id":"announcement-id","message_type":"announcement","message_body":"Announcement body","created_at":"2026-06-14T01:00:00Z","archived_at":null},
                    {"message_id":"unknown-id","message_type":"unknown","message_body":"Unknown body"}]}|})
          with
          | Ok [ headline; announcement; unknown ] ->
              headline.C.message_type = C.Headline
              && headline.C.created_at = Some "2026-06-14T00:00:00Z"
              && headline.C.archived_at = None
              && announcement.C.message_type = C.Announcement
              && unknown.C.message_type = C.Unknown_message_type
              && unknown.C.created_at = None
              && unknown.C.archived_at = None
          | _ -> false) );
    ( "account_analytics_uses_personal_daily_scope_and_plugin_contract",
      safe (fun () ->
          let requests, send =
            mock (fun _ ->
                ok_json
                  {|{"data":[{"date":"2026-01-03","plugin_usage_overviews":[{"plugin_id":null,"plugin_name":"example","marketplace":null,"display_name":"Example plugin","invocation_counts":12}]}]}|})
          in
          let client = client_of send "https://example.test" in
          (match
             A.get_account_analytics client (A.Plugins_report 10)
               ~start_date:"2026-01-03" ~end_date:"2026-01-09"
           with
          | Ok (A.Plugins_analytics analytics) -> (
              match analytics.A.plugins_data with
              | [ bucket ] -> (
                  bucket.A.bucket_date = "2026-01-03"
                  &&
                  match bucket.A.overviews with
                  | [ overview ] ->
                      overview.A.plugin_id = None
                      && overview.A.plugin_name = "example"
                      && overview.A.display_name = "Example plugin"
                      && overview.A.marketplace = None
                      && overview.A.invocation_counts = 12L
                  | _ -> false)
              | _ -> false)
          | _ -> false)
          &&
          match !requests with
          | [ request ] ->
              request.C.url
              = "https://example.test/api/codex/analytics/daily-plugin-usage-metrics?start_date=2026-01-03&end_date=2026-01-09&group_by=day&workspace_user=true&top_plugin_limit=10"
          | _ -> false) );
    ( "account_analytics_preserves_signed_credit_events",
      safe (fun () ->
          let requests, send =
            mock (fun _ ->
                ok_json
                  {|{"data":[{"date":"2026-01-03","product_surface":"cli","credit_amount":-0.004}]}|})
          in
          let client =
            C.with_path_style (client_of send "https://example.test")
              B.Chatgpt_api
          in
          (match
             A.get_account_analytics client A.Credits_report
               ~start_date:"2026-01-03" ~end_date:"2026-01-09"
           with
          | Ok (A.Credits_analytics [ event ]) ->
              event.A.event_date = "2026-01-03"
              && event.A.product_surface = "cli"
              && event.A.credit_amount = -0.004
              && event.A.usage_id = None
          | _ -> false)
          &&
          match !requests with
          | [ request ] ->
              request.C.url
              = "https://example.test/wham/usage/credit-usage-events"
          | _ -> false) );
    ( "account_analytics_rejects_another_reports_shape_without_logging_the_body",
      safe (fun () ->
          let _, send =
            mock (fun _ ->
                ok_json
                  {|{"data":[{"date":"2026-01-03","product_surface":"sensitive-value","credit_amount":10}]}|})
          in
          let client = client_of send "https://example.test" in
          match
            A.get_account_analytics client A.Messages_report
              ~start_date:"2026-01-03" ~end_date:"2026-01-09"
          with
          | Error error ->
              error.C.message = "Invalid analytics response."
              && not (contains error.C.message "sensitive-value")
          | Ok _ -> false) );
    ( "account_analytics_decodes_each_endpoint_and_accepts_new_string_values",
      safe (fun () ->
          let cases =
            [
              ( A.Usage_report,
                "usage/daily-token-usage-breakdown",
                {|{"data":[{"date":"2026-01-03","product_surface_usage_values":{"future_surface":1.0}}],"units":"future_unit"}|},
                fun response ->
                  match response with
                  | A.Usage_analytics analytics ->
                      analytics.A.units = Some "future_unit"
                      &&
                      (match analytics.A.usage_data with
                      | [ row ] ->
                          row.A.product_surface_usage_values
                          = [ ("future_surface", 1.0) ]
                      | _ -> false)
                  | _ -> false );
              ( A.Enterprise_credits "model",
                "usage/daily-workspace-user-credit-usage",
                {|{"data":[],"series":[],"breakdown":"model"}|},
                fun response ->
                  match response with
                  | A.Enterprise_credits_analytics analytics ->
                      analytics.A.breakdown = "model"
                      && analytics.A.enterprise_data = []
                      && analytics.A.series = []
                  | _ -> false );
              ( A.Messages_report,
                "analytics/daily-workspace-usage-counts",
                {|{"data":[]}|},
                fun response ->
                  match response with
                  | A.Messages_analytics analytics ->
                      analytics.A.messages_data = []
                  | _ -> false );
              ( A.Skills_report 10,
                "analytics/daily-skill-usage-metrics",
                {|{"data":[]}|},
                fun response ->
                  match response with
                  | A.Skills_analytics analytics ->
                      analytics.A.skills_data = []
                  | _ -> false );
              ( A.Workspace_credits,
                "usage/daily-workspace-user-token-usage-breakdown",
                {|{"data":[]}|},
                fun response ->
                  match response with
                  | A.Usage_analytics analytics ->
                      analytics.A.usage_data = []
                  | _ -> false );
              ( A.Enterprise_tokens,
                "usage/daily-workspace-user-token-usage-breakdown",
                {|{"data":[]}|},
                fun response ->
                  match response with
                  | A.Usage_analytics analytics ->
                      analytics.A.usage_data = []
                  | _ -> false );
            ]
          in
          List.for_all
            (fun (report, route, body, check) ->
              let requests, send = mock (fun _ -> ok_json body) in
              let client = client_of send "https://example.test" in
              match
                A.get_account_analytics client report
                  ~start_date:"2026-01-03" ~end_date:"2026-01-09"
              with
              | Ok response ->
                  check response
                  &&
                  (match !requests with
                  | [ request ] ->
                      contains request.C.url
                        ("https://example.test/api/codex/" ^ route ^ "?")
                  | _ -> false)
              | Error _ -> false)
            cases) );
    ( "plan_history_handles_unavailable_errors_and_approximation_default",
      safe (fun () ->
          let status = ref 404 in
          let requests, send =
            mock (fun _ ->
                {
                  C.status = !status;
                  content_type = "application/json";
                  body =
                    {|{"data_as_of":null,"coverage_start":null,"coverage_complete":false,"boundary_tolerance_seconds":null,"periods":[]}|};
                })
          in
          let client = client_of send "https://example.test" in
          let unavailable = C.get_plan_limit_history client in
          status := 503;
          let failed = C.get_plan_limit_history client in
          status := 200;
          let available = C.get_plan_limit_history client in
          unavailable = Ok None
          && (match failed with
             | Error error -> error.C.status = Some 503
             | Ok _ -> false)
          && (match available with
             | Ok (Some history) ->
                 history.C.data_as_of = None
                 && history.C.coverage_start = None
                 && not history.C.coverage_complete
                 && history.C.approximate
                 && history.C.boundary_tolerance_seconds = None
                 && history.C.periods = []
             | _ -> false)
          && List.for_all
               (fun request ->
                 request.C.url
                 = "https://example.test/api/codex/usage/plan_limit_history?days=7")
               !requests) );
    ( "profile_keeps_missing_zero_and_future_invocations_distinct",
      safe (fun () ->
          let body = ref {|{"stats":{}}|} in
          let requests, send = mock (fun _ -> ok_json !body) in
          let client = client_of send "https://example.test" in
          let empty_ok =
            match C.get_account_profile client with
            | Ok profile ->
                profile.C.profile = None && profile.C.metadata = None
                && profile.C.stats.C.tokens.C.lifetime_tokens = None
                && profile.C.stats.C.total_threads = None
                && profile.C.stats.C.top_invocations = None
            | Error _ -> false
          in
          body :=
            {|{"profile":{"display_name":"Test user","username":"test.user"},"metadata":{"stats_as_of":"2026-09-09","stats_error":"partial upstream data"},"stats":{"lifetime_tokens":142300000000,"peak_daily_tokens":7000000000,"longest_running_turn_sec":158760,"current_streak_days":158,"longest_streak_days":160,"daily_usage_buckets":[{"start_date":"2026-09-09","tokens":42}],"fast_mode_usage_percentage":37.5,"most_used_reasoning_effort":"high","most_used_reasoning_effort_percentage":26,"unique_skills_used":147,"total_skills_used":13190,"total_threads":0,"top_invocations":[{"type":"future_kind"},{"type":"skill","skill_name":"review","usage_count":12},{"type":"plugin","plugin_name":"github","usage_count":34}]}}|};
          let full_ok =
            match C.get_account_profile client with
            | Ok profile ->
                profile.C.stats.C.tokens.C.lifetime_tokens
                = Some 142300000000L
                && profile.C.stats.C.tokens.C.daily_usage_buckets
                   = Some [ { C.start_date = "2026-09-09"; tokens = 42L } ]
                && profile.C.stats.C.fast_mode_usage_percentage
                   = Some "37.5"
                && profile.C.stats.C.most_used_reasoning_effort_percentage
                   = Some "26"
                && profile.C.stats.C.total_threads = Some 0L
                &&
                (match profile.C.stats.C.top_invocations with
                | Some [ future; skill; plugin ] ->
                    future.C.kind = C.Unknown_kind
                    && future.C.usage_count = None
                    && skill.C.kind = C.Skill_kind
                    && skill.C.invocation_skill_name = Some "review"
                    && skill.C.usage_count = Some 12L
                    && plugin.C.kind = C.Plugin_kind
                    && plugin.C.invocation_plugin_name = Some "github"
                    && plugin.C.usage_count = Some 34L
                | _ -> false)
            | Error _ -> false
          in
          body := "private invalid payload";
          let invalid_ok =
            match C.get_account_profile client with
            | Error error ->
                error.C.message = "Invalid account profile response."
                && not (contains error.C.message "private")
            | Ok _ -> false
          in
          empty_ok && full_ok && invalid_ok
          && List.for_all
               (fun request ->
                 request.C.url
                 = "https://example.test/api/codex/profiles/me")
               !requests) );
    ( "chatgpt_turn_costs_use_workspace_auth_and_chatgpt_path",
      safe (fun () ->
          let requests, send =
            mock (fun _ ->
                ok_json
                  {|{"threads":[{"thread_id":"thread-a","turns":[{"turn_id":"turn-a","model":"gpt-5.6","estimated_usage_usd_micros":1250001,"native_usage_usd_micros":750000,"settled_response_ids":["resp-a","resp-b"]}]},{"thread_id":"thread-b","turns":[{"turn_id":"turn-b","estimated_usage_usd_micros":null,"native_usage_usd_micros":null,"settled_response_ids":null},{"turn_id":"turn-c","estimated_usage_usd_micros":0}]}]}|})
          in
          let client =
            C.make_client ~base_url:"https://example.test/backend-api"
              ~auth_headers:
                [ ("authorization", "Bearer synthetic-access-token") ]
              ~account_id:"account_id" ~send ()
          in
          (match
             C.query_chatgpt_turn_costs client
               [ ("thread-a", [ "turn-a" ]);
                 ("thread-b", [ "turn-b"; "turn-c" ]) ]
           with
          | Ok [ first; second ] -> (
              first.C.thread_id = "thread-a"
              &&
              match (first.C.turns, second.C.turns) with
              | [ turn_a ], [ turn_b; turn_c ] ->
                  turn_a.C.model = Some "gpt-5.6"
                  && turn_a.C.estimated_usage_usd_micros = Some 1250001L
                  && turn_a.C.native_usage_usd_micros = Some 750000L
                  && turn_a.C.settled_response_ids
                     = Some [ "resp-a"; "resp-b" ]
                  && turn_b.C.model = None
                  && turn_b.C.estimated_usage_usd_micros = None
                  && turn_b.C.native_usage_usd_micros = None
                  && turn_b.C.settled_response_ids = None
                  && turn_c.C.estimated_usage_usd_micros = Some 0L
                  && turn_c.C.native_usage_usd_micros = Some 0L
                  && turn_c.C.settled_response_ids = None
              | _ -> false)
          | _ -> false)
          &&
          match !requests with
          | [ request ] ->
              request.C.meth = "POST"
              && request.C.url
                 = "https://example.test/backend-api/wham/usage/thread-estimates/query"
              && header request.C.headers "authorization"
                 = Some "Bearer synthetic-access-token"
              && header request.C.headers "chatgpt-account-id"
                 = Some "account_id"
              && header request.C.headers "content-type"
                 = Some "application/json"
              && request.C.body
                 = Some
                     {|{"threads":[{"thread_id":"thread-a","turn_ids":["turn-a"]},{"thread_id":"thread-b","turn_ids":["turn-b","turn-c"]}],"include_settled_response_ids":true}|}
          | _ -> false) );
    ( "chatgpt_turn_costs_use_workspace_auth_and_codex_path",
      safe (fun () ->
          let requests, send = mock (fun _ -> ok_json {|{"threads":[]}|}) in
          let client =
            C.make_client ~base_url:"https://example.test"
              ~auth_headers:
                [ ("authorization", "Bearer synthetic-access-token") ]
              ~account_id:"account_id" ~send ()
          in
          C.query_chatgpt_turn_costs client [ ("thread-a", [ "turn-a" ]) ]
          = Ok []
          &&
          match !requests with
          | [ request ] ->
              request.C.url
              = "https://example.test/api/codex/usage/thread-estimates/query"
              && header request.C.headers "chatgpt-account-id"
                 = Some "account_id"
          | _ -> false) );
    ( "visible_turn_cost_requires_both_dollar_components",
      safe (fun () ->
          List.for_all
            (fun (converted, native, expected) ->
              let json =
                Printf.sprintf
                  {|{"turn_id":"turn-a","estimated_usage_usd_micros":%s,"native_usage_usd_micros":%s}|}
                  (match converted with
                  | Some value -> Int64.to_string value
                  | None -> "null")
                  (match native with
                  | Some value -> Int64.to_string value
                  | None -> "null")
              in
              match C.chatgpt_turn_cost_of_json (json_of json) with
              | Ok cost -> C.visible_total_usd_micros cost = expected
              | Error _ -> false)
            [
              (Some 0L, Some 4668L, Some 4668L);
              (Some 120L, Some 35L, Some 155L);
              (Some 120L, Some 0L, Some 120L);
              (Some 0L, Some 0L, Some 0L);
              (None, Some 35L, None);
              (Some 120L, None, None);
              (Some (-1L), Some 35L, None);
              (Some 120L, Some (-1L), None);
              (Some Int64.max_int, Some 1L, None);
            ]) );
    ( "settled_turn_cost_distinguishes_omitted_native_usd_from_null",
      safe (fun () ->
          let legacy =
            C.chatgpt_turn_cost_of_json
              (json_of
                 {|{"turn_id":"turn-a","estimated_usage_usd_micros":120,"settled_response_ids":["resp-a"]}|})
          in
          let unavailable =
            C.chatgpt_turn_cost_of_json
              (json_of
                 {|{"turn_id":"turn-a","estimated_usage_usd_micros":120,"settled_response_ids":["resp-a"],"native_usage_usd_micros":null}|})
          in
          match (legacy, unavailable) with
          | Ok legacy, Ok unavailable ->
              C.visible_total_usd_micros legacy = Some 120L
              && C.visible_total_usd_micros unavailable = None
          | _ -> false) );
    ( "thread_usage_contract_uses_expected_paths_and_payload",
      safe (fun () ->
          let _, send = mock (fun _ -> ok_json "{}") in
          C.thread_usage_url (client_of send "https://example.test")
          = "https://example.test/api/codex/usage/thread_usage/query"
          && C.thread_usage_url
               (client_of send "https://chatgpt.com/backend-api")
             = "https://chatgpt.com/backend-api/wham/usage/thread_usage/query"
          && J.to_string (C.thread_usage_request_body [ "thread-123" ])
             = {|{"thread_ids":["thread-123"]}|}) );
    ( "get_thread_usage_returns_requested_thread_totals",
      safe (fun () ->
          let requests, send =
            mock (fun _ ->
                ok_json
                  {|{"threads":[{"thread_id":"thread-123","estimated_usage_credits_micros":46000000,"estimated_usage_usd_micros":1820000,"native_usage_usd_micros":3250000,"groups":[{"model":"gpt-5.4","reasoning_effort":"high","speed":"fast","estimated_usage_credits_micros":46000000,"native_usage_usd_micros":3250000,"net_new_input_tokens":80,"cached_input_tokens":20,"input_tokens":100,"output_tokens":40,"total_tokens":140}]}]}|})
          in
          let client = client_of send "https://example.test" in
          (match C.get_thread_usage client "thread-123" with
          | Ok usage ->
              usage.C.usage_thread_id = "thread-123"
              && usage.C.estimated_usage_credits_micros = 46000000L
              && usage.C.estimated_usage_usd_micros = Some 1820000L
              && usage.C.usage_native_usd_micros = Some 3250000L
              &&
              (match usage.C.groups with
              | [ group ] ->
                  group.C.group_model = Some "gpt-5.4"
                  && group.C.reasoning_effort = Some "high"
                  && group.C.speed = Some "fast"
                  && group.C.group_credits_micros = 46000000L
                  && group.C.group_native_usd_micros = Some 3250000L
                  && group.C.net_new_input_tokens = Some 80L
                  && group.C.cached_input_tokens = Some 20L
                  && group.C.input_tokens = Some 100L
                  && group.C.output_tokens = Some 40L
                  && group.C.total_tokens = Some 140L
              | _ -> false)
          | Error _ -> false)
          &&
          match !requests with
          | [ request ] ->
              request.C.body = Some {|{"thread_ids":["thread-123"]}|}
          | _ -> false) );
    ( "get_thread_usage_accepts_credits_without_usd_estimate",
      safe (fun () ->
          let _, send =
            mock (fun _ ->
                ok_json
                  {|{"threads":[{"thread_id":"thread-123","estimated_usage_credits_micros":46000000,"estimated_usage_usd_micros":null}]}|})
          in
          match
            C.get_thread_usage (client_of send "https://example.test")
              "thread-123"
          with
          | Ok usage ->
              usage.C.estimated_usage_credits_micros = 46000000L
              && usage.C.estimated_usage_usd_micros = None
              && usage.C.usage_native_usd_micros = None
              && usage.C.groups = []
          | Error _ -> false) );
    ( "get_thread_usage_rejects_totals_for_another_thread",
      safe (fun () ->
          let _, send =
            mock (fun _ ->
                ok_json
                  {|{"threads":[{"thread_id":"another-thread","estimated_usage_credits_micros":1,"estimated_usage_usd_micros":1}]}|})
          in
          match
            C.get_thread_usage (client_of send "https://example.test")
              "thread-123"
          with
          | Error error -> contains error.C.message "unexpected threads"
          | Ok _ -> false) );
    ( "batch_usage_rejects_invalid_requests_before_http",
      safe (fun () ->
          let requests, send =
            mock (fun _ ->
                { C.status = 500; content_type = "text/plain"; body = "" })
          in
          let client = client_of send "https://example.test" in
          let too_many =
            List.init 101 (fun id -> Printf.sprintf "thread-%d" id)
          in
          List.for_all
            (fun ids ->
              match C.get_threads_usage client ids with
              | Error error ->
                  contains error.C.message
                    "1\226\128\147100 distinct thread IDs"
              | Ok _ -> false)
            [ []; [ "duplicate"; "duplicate" ]; too_many ]
          && !requests = []) );
    ( "batch_usage_rejects_duplicate_and_unrequested_response_rows",
      safe (fun () ->
          List.for_all
            (fun (returned, second_amount) ->
              let rows =
                List.mapi
                  (fun index thread_id ->
                    Printf.sprintf
                      {|{"thread_id":"%s","estimated_usage_credits_micros":%s}|}
                      thread_id
                      (if index = 0 then "1"
                       else
                         match second_amount with
                         | Some value -> string_of_int value
                         | None -> "null"))
                  returned
              in
              let _, send =
                mock (fun _ ->
                    ok_json
                      ("{\"threads\":[" ^ String.concat "," rows ^ "]}"))
              in
              match
                C.get_threads_usage
                  (client_of send "https://example.test")
                  [ "first"; "second" ]
              with
              | Error error ->
                  contains error.C.message "unexpected threads"
              | Ok _ -> false)
            [
              ([ "first"; "first" ], Some 1);
              ([ "first"; "first" ], None);
              ([ "first"; "unexpected" ], Some 1);
              ([ "first"; "unexpected" ], None);
            ]) );
    ( "thread_usage_preserves_unknown_and_zero_native_group_amounts",
      safe (fun () ->
          let _, send =
            mock (fun _ ->
                ok_json
                  {|{"threads":[{"thread_id":"thread-123","estimated_usage_credits_micros":0,"native_usage_usd_micros":null,"groups":[{"model":"legacy","estimated_usage_credits_micros":0},{"model":"unknown","estimated_usage_credits_micros":0,"native_usage_usd_micros":null},{"model":"zero","estimated_usage_credits_micros":0,"native_usage_usd_micros":0}]}]}|})
          in
          match
            C.get_thread_usage (client_of send "https://example.test")
              "thread-123"
          with
          | Ok usage ->
              usage.C.estimated_usage_credits_micros = 0L
              && usage.C.usage_native_usd_micros = None
              && List.map
                   (fun group ->
                     (group.C.group_model, group.C.group_native_usd_micros))
                   usage.C.groups
                 = [
                     (Some "legacy", None);
                     (Some "unknown", None);
                     (Some "zero", Some 0L);
                   ]
          | Error _ -> false) );
    ( "get_threads_usage_preserves_native_amounts_and_absence",
      safe (fun () ->
          let requests, send =
            mock (fun _ ->
                ok_json
                  {|{"threads":[{"thread_id":"priced","estimated_usage_credits_micros":46000000,"estimated_usage_usd_micros":2505000,"native_usage_usd_micros":3250000,"groups":[{"model":"test-model-a","reasoning_effort":"medium","speed":"standard","estimated_usage_credits_micros":12000000,"native_usage_usd_micros":750000},{"model":"test-model-b","reasoning_effort":"high","speed":"fast","estimated_usage_credits_micros":34000000,"native_usage_usd_micros":2500000}]},{"thread_id":"unknown","estimated_usage_credits_micros":7000000,"groups":[{"model":"legacy-model","estimated_usage_credits_micros":7000000}]}]}|})
          in
          let client = client_of send "https://example.test" in
          (match C.get_threads_usage client [ "priced"; "unknown" ] with
          | Ok [ priced; unknown ] ->
              priced.C.estimated_usage_usd_micros = Some 2505000L
              && priced.C.usage_native_usd_micros = Some 3250000L
              && List.map
                   (fun group -> group.C.group_native_usd_micros)
                   priced.C.groups
                 = [ Some 750000L; Some 2500000L ]
              && unknown.C.estimated_usage_credits_micros = 7000000L
              && unknown.C.estimated_usage_usd_micros = None
              && unknown.C.usage_native_usd_micros = None
              &&
              (match unknown.C.groups with
              | [ group ] ->
                  group.C.group_model = Some "legacy-model"
                  && group.C.group_native_usd_micros = None
              | _ -> false)
          | _ -> false)
          &&
          match !requests with
          | [ request ] ->
              request.C.body = Some {|{"thread_ids":["priced","unknown"]}|}
          | _ -> false) );
    ( "credits_preserve_precision_and_order_signed_decimal_strings",
      safe (fun () ->
          let amounts =
            [
              "1.000000000000000002";
              "-0.00025";
              "0";
              "1.000000000000000001";
              "1e-20";
              "-1E+3";
            ]
          in
          List.for_all
            (fun amount -> C.task_credits_of_string amount = Ok amount)
            amounts
          && List.sort C.task_credits_compare amounts
             = [
                 "-1E+3";
                 "-0.00025";
                 "0";
                 "1e-20";
                 "1.000000000000000001";
                 "1.000000000000000002";
               ]
          && List.for_all
               (fun invalid ->
                 match C.task_credits_of_string invalid with
                 | Error _ -> true
                 | Ok _ -> false)
               [ "NaN"; "inf"; "1..0"; ""; "1e999999999999" ]) );
    ( "task_queries_validate_request_groups_and_response_ownership",
      safe (fun () ->
          let query =
            {
              C.task_thread_id = "root";
              created_at = None;
              descendant_thread_ids = [ "child" ];
            }
          in
          let task_row id =
            Printf.sprintf
              {|{"thread_id":"%s","data_status":"available","usage_source":"plan_and_credits","five_hour_limit_percent":150.0,"weekly_limit_percent":0.0,"balance_usage_credits":"-0.000000000000000001","groups":[{"product_experience":"codex","model":"gpt-5.5","reasoning_effort":"high","speed":"standard","five_hour_limit_percent":150.25,"weekly_limit_percent":0.125,"balance_usage_credits":"0"}]}|}
              id
          in
          let ids = ref [ "root" ] in
          let requests, send =
            mock (fun _ ->
                ok_json
                  ("{\"data_as_of\":null,\"threads\":["
                  ^ String.concat "," (List.map task_row !ids)
                  ^ "]}"))
          in
          let client = client_of send "https://example.test" in
          let accepted =
            match C.get_task_usage client [ query ] with
            | Ok response -> (
                response.C.task_data_as_of = None
                &&
                match response.C.task_threads with
                | [ row ] ->
                    row.C.task_usage_thread_id = "root"
                    && row.C.data_status = "available"
                    && row.C.amounts.C.five_hour_limit_percent = Some 150.0
                    && row.C.amounts.C.weekly_limit_percent = Some 0.0
                    && row.C.amounts.C.balance_usage_credits
                       = Some "-0.000000000000000001"
                    &&
                    (match row.C.task_groups with
                    | [ group ] ->
                        group.C.group_amounts.C.five_hour_limit_percent
                        = Some 150.25
                        && group.C.group_amounts.C.weekly_limit_percent
                           = Some 0.125
                    | _ -> false)
                | _ -> false)
            | Error _ -> false
          in
          let request_ok =
            match !requests with
            | [ request ] ->
                request.C.url
                = "https://example.test/api/codex/usage/thread_usage/query_v2"
                && request.C.body
                   = Some
                       {|{"threads":[{"thread_id":"root","created_at":null,"descendant_thread_ids":["child"]}]}|}
            | _ -> false
          in
          let rejected =
            List.for_all
              (fun returned ->
                ids := returned;
                match C.get_task_usage client [ query ] with
                | Error error ->
                    contains error.C.message "Invalid task usage response."
                | Ok _ -> false)
              [ [ "other" ]; [ "root"; "root" ] ]
          in
          let before = List.length !requests in
          let invalid_requests =
            List.for_all
              (fun queries ->
                match C.get_task_usage client queries with
                | Error _ -> true
                | Ok _ -> false)
              [
                [];
                [ query; query ];
                [
                  {
                    query with
                    C.descendant_thread_ids =
                      List.init 1000 (fun n ->
                          Printf.sprintf "child-%d" n);
                  };
                ];
              ]
          in
          accepted && request_ok && rejected && invalid_requests
          && List.length !requests = before) );
    ( "ordinary_usage_permission_comes_from_backend_not_display_percent",
      safe (fun () ->
          List.for_all
            (fun (allowed, used_percent) ->
              let rate_limit =
                match allowed with
                | Some allowed ->
                    Printf.sprintf
                      {|{"allowed":%b,"limit_reached":%b,"primary_window":{"used_percent":%d,"limit_window_seconds":300,"reset_after_seconds":60,"reset_at":2000000000}}|}
                      allowed (not allowed) used_percent
                | None -> "null"
              in
              let requests, send =
                mock (fun _ ->
                    ok_json
                      (Printf.sprintf
                         {|{"plan_type":"plus","rate_limit":%s}|}
                         rate_limit))
              in
              let client = client_of send "https://example.test" in
              match C.get_rate_limits_with_reset_credits client with
              | Ok response ->
                  response.C.ordinary_usage_allowed = allowed
                  &&
                  (match !requests with
                  | [ request ] ->
                      request.C.url
                      = "https://example.test/api/codex/usage"
                  | _ -> false)
              | Error _ -> false)
            [ (Some true, 100); (Some false, 0); (None, 0) ]) );
    ( "rate_limit_reset_contract_uses_expected_paths_and_payloads",
      safe (fun () ->
          let _, send = mock (fun _ -> ok_json "{}") in
          let codex = client_of send "https://example.test" in
          let chatgpt = client_of send "https://chatgpt.com/backend-api" in
          C.rate_limit_status_url codex
          = "https://example.test/api/codex/usage"
          && C.rate_limit_reset_credits_url codex
             = "https://example.test/api/codex/rate-limit-reset-credits"
          && C.consume_rate_limit_reset_credit_url codex
             = "https://example.test/api/codex/rate-limit-reset-credits/consume"
          && C.rate_limit_status_url chatgpt
             = "https://chatgpt.com/backend-api/wham/usage"
          && C.rate_limit_reset_credits_url chatgpt
             = "https://chatgpt.com/backend-api/wham/rate-limit-reset-credits"
          && C.consume_rate_limit_reset_credit_url chatgpt
             = "https://chatgpt.com/backend-api/wham/rate-limit-reset-credits/consume"
          && J.to_string
               (C.consume_request_body ~redeem_request_id:"redeem-123"
                  ~credit_id:None)
             = {|{"redeem_request_id":"redeem-123"}|}
          && J.to_string
               (C.consume_request_body ~redeem_request_id:"redeem-456"
                  ~credit_id:(Some "credit-123"))
             = {|{"redeem_request_id":"redeem-456","credit_id":"credit-123"}|}
          && (match
                C.rate_limits_with_reset_credits_of_json
                  (json_of
                     {|{"plan_type":"plus","rate_limit_reset_credits":{"available_count":3}}|})
              with
             | Ok status ->
                 status.C.rate_limit_reset_credits
                 = Some { C.available_count = 3L }
             | Error _ -> false)
          && (match
                C.reset_credits_details_of_json
                  (json_of
                     {|{"credits":[{"id":"credit-1","reset_type":"codex_rate_limits","status":"available","granted_at":"2026-06-17T00:00:00Z","expires_at":"2026-07-17T00:00:00Z","redeem_started_at":null,"redeemed_at":null,"profile_image_url":"https://example.test/avatar.png","profile_user_id":"@friend","title":"Full reset (Weekly + 5 hr)","description":"Ready to redeem"},{"id":"credit-2","reset_type":"codex_rate_limits","status":"available","granted_at":"2026-06-18T00:00:00Z","expires_at":null}],"available_count":2,"total_earned_count":4}|})
              with
             | Ok details ->
                 details.C.available_count = 2L
                 &&
                 (match details.C.credits with
                 | [ first; second ] ->
                     first.C.id = "credit-1"
                     && first.C.expires_at
                        = Some "2026-07-17T00:00:00Z"
                     && first.C.title = Some "Full reset (Weekly + 5 hr)"
                     && first.C.description = Some "Ready to redeem"
                     && second.C.id = "credit-2"
                     && second.C.expires_at = None
                     && second.C.title = None
                     && second.C.description = None
                 | _ -> false)
             | Error _ -> false)
          && C.consume_response_of_json
               (json_of
                  {|{"code":"reset","credit":{"id":"ignored-by-cli"},"windows_reset":2}|})
             = Ok { C.code = C.Reset; windows_reset = 2L }) );
    ( "api_key_turn_cost_queries_use_api_key_auth_and_provider_scope",
      safe (fun () ->
          let requests, send =
            mock (fun _ ->
                ok_json
                  {|{"turns":[{"turn_id":"turn-priced","status":"priced","total_usd":"1.2500000001","event_count":2,"model":"gpt-5.6","speed":"fast","reasoning_effort":"high"},{"turn_id":"turn-response","status":"priced","total_usd":"0.5000000000","responses":[{"response_id":"resp-one","total_usd":"0.5000000000"}]}]}|})
          in
          let client =
            C.make_client ~base_url:"https://example.test/backend-api"
              ~auth_headers:[ ("authorization", "Bearer synthetic-api-key") ]
              ~send ()
          in
          (match
             C.query_api_key_turn_costs client
               ~turn_ids:[ "turn-priced"; "turn-response" ]
               ~provider_headers:
                 [
                   ("openai-organization", "org-test");
                   ("openai-project", "project-test");
                   ("authorization", "Bearer provider-override");
                   ("chatgpt-account-id", "provider-account");
                 ]
           with
          | Ok [ priced; response ] ->
              priced.C.api_status = "priced"
              && priced.C.api_total_usd = Some "1.2500000001"
              && priced.C.event_count = Some 2L
              && priced.C.responses = None
              && priced.C.api_model = Some "gpt-5.6"
              && response.C.api_total_usd = Some "0.5000000000"
              && response.C.event_count = None
              && response.C.responses
                 = Some [ ("resp-one", "0.5000000000") ]
          | _ -> false)
          &&
          (match !requests with
          | [ request ] ->
              request.C.url
              = "https://example.test/v1/analytics/codex/turn-costs"
              && header request.C.headers "authorization"
                 = Some "Bearer synthetic-api-key"
              && header request.C.headers "openai-organization"
                 = Some "org-test"
              && header request.C.headers "openai-project"
                 = Some "project-test"
              && header request.C.headers "chatgpt-account-id" = None
              && request.C.body
                 = Some {|{"turn_ids":["turn-priced","turn-response"]}|}
          | _ -> false)
          && C.api_key_turn_costs_url
               "https://chatgpt.com/backend-api?x=1#frag"
             = Ok "https://api.chatgpt.com/v1/analytics/codex/turn-costs"
          && C.api_key_turn_costs_url "https://chatgpt-staging.com:8443/x"
             = Ok
                 "https://api.chatgpt-staging.com:8443/v1/analytics/codex/turn-costs") );
    ( "custom_turn_cost_queries_apply_client_auth_after_provider_headers",
      safe (fun () ->
          let requests, send = mock (fun _ -> ok_json {|{"turns":[]}|}) in
          let client =
            C.with_chatgpt_account_id
              (C.make_client ~base_url:"https://example.test"
                 ~auth_headers:
                   [ ("authorization", "Bearer synthetic-api-key") ]
                 ~send ())
              "account-test"
          in
          C.query_api_key_turn_costs_at client
            ~url:"https://example.test/analytics/codex/turn-costs"
            ~turn_ids:[ "turn-one" ]
            ~provider_headers:
              [
                ("authorization", "Bearer provider-override");
                ("chatgpt-account-id", "provider-account-override");
              ]
          = Ok []
          &&
          match !requests with
          | [ request ] ->
              request.C.url
              = "https://example.test/analytics/codex/turn-costs"
              && header request.C.headers "authorization"
                 = Some "Bearer synthetic-api-key"
              && header request.C.headers "chatgpt-account-id"
                 = Some "account-test"
          | _ -> false) );
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all (fun (_, ok) -> ok) probes
