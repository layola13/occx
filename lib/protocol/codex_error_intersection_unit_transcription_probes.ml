(* Protocol unit-test transcription round 2 (2026-12-26,
   protocol line): the protocol-crate upstream #[test] cases
   whose names no semantics/probes module pinned yet --
   error_tests.rs (33), exec_output_tests.rs (the 6 not
   named by round 1), request_user_input_tests.rs (2) and
   permission_profile_intersection_tests.rs (10); 51 cases
   of the registered 399 denominator, no denominator
   change.  Lion four-way classification: pure semantics
   (error wording/retry tables, exec-output decoding,
   request-user-input wire defaults, the first five
   intersection cases over materialized profiles), mock IO
   (to_error_event http source carried as display+status;
   intersection symlink/resume/slash-tmp cases run against
   real temp dirs and symlinks on this Linux host, the
   deterministic core upstream asserts), blocked
   (macos_system_path_aliases_*: cfg(target_os = "macos")
   seatbelt alias semantics, registered below, not
   fake-converted on Linux), implementation detail
   (codex_err_debug_preserves_legacy_shape: Debug shape,
   pinned verbatim because upstream pins it).
   Semantic 1:1 only: each check is one upstream case with
   its assertions re-expressed against occx production
   functions; no test code copied, no assertion weakened
   to pass.  Deviations are fixed in production bodies or
   frozen as failure clusters in COVERAGE.md, fail-open
   first. *)

module J = Codex_json
module Models = Codex_models
module Aux = Codex_protocol_auxiliary_types
module Err = Codex_protocol_error_state_decisions
module Proto = Codex_protocol_types
module P = Codex_event_payloads
module Mat = Codex_permissions_materialization
module Enf = Codex_permissions_enforcement

let is_error = function Error _ -> true | Ok _ -> false

(* ---- error_tests.rs (33 cases) ---- *)

let now0 = 1704067200.0 (* 2024-01-01T00:00:00Z *)
let base_reset = 1704067200L

let rate_limit_snapshot ?limit_name () : Proto.rate_limit_snapshot =
  { limit_id = limit_name;
    limit_name;
    normal_model_slug = None;
    primary =
      Some
        { Proto.used_percent = 50.0; window_minutes = Some 60L;
          resets_at = Some (Int64.add base_reset 3600L) };
    secondary =
      Some
        { Proto.used_percent = 30.0; window_minutes = Some 120L;
          resets_at = Some (Int64.add base_reset 7200L) };
    credits = None;
    individual_limit = None;
    spend_control_reached = None;
    plan_type = None;
    rate_limit_reached_type = None }

let usage ?plan ?resets_at ?promo ?reached ?limit_name () =
  Err.usage_limit_reached_error_to_string ~now:now0
    { Err.ulre_plan_type =
        Option.map (fun p -> Err.Auth_plan_known p) plan;
      ulre_resets_at = resets_at;
      ulre_limit_window_minutes = None;
      ulre_rate_limits = Some (rate_limit_snapshot ?limit_name ());
      ulre_promo_message = promo;
      ulre_rate_limit_reached_type = reached }

let expected_at resets_at =
  Err.format_retry_timestamp ~now:now0 resets_at

let unexpected ~status ~body ?user_message ?url ?cf_ray ?request_id
    ?identity_authorization_error ?identity_error_code () =
  Err.unexpected_response_error_to_string
    { Err.ure_status = status;
      ure_body = body;
      ure_user_message = user_message;
      ure_url = url;
      ure_cf_ray = cf_ray;
      ure_request_id = request_id;
      ure_identity_authorization_error = identity_authorization_error;
      ure_identity_error_code = identity_error_code }

let sandbox_denied_ui ~exit_code ~stdout ~stderr ~aggregated ~duration_ms =
  let output =
    { Err.etco_exit_code = exit_code;
      etco_stdout = Err.stream_output_new stdout;
      etco_stderr = Err.stream_output_new stderr;
      etco_aggregated_output = Err.stream_output_new aggregated;
      etco_duration_ms = duration_ms;
      etco_timed_out = false }
  in
  Err.get_error_message_ui ~now:now0
    (Err.codex_err_new
       (Err.Details_sandbox
          (Err.Sandbox_denied
             { output; network_policy_decision = None })))

let retry_after delay =
  match Err.retry_after_from_delay ~now:now0 delay with
  | Some ra -> ra
  | None -> failwith "retry deadline"

let error_checks =
  let open Err in
  [
    ( "error codex_err_debug_preserves_legacy_shape",
      let actual =
        List.map
          (codex_err_debug ~now:now0)
          [ codex_err_new Details_timeout;
            codex_err_new (Details_stream "disconnected");
            codex_err_with_retry_after
              (codex_err_new (Details_stream "retry later"))
              (retry_after 2.0);
            codex_err_with_retry_after
              (codex_err_new Details_internal_server_error)
              (retry_after 3.0) ]
      in
      actual
      = [ "Timeout"; "Stream(\"disconnected\", None)";
          "Stream(\"retry later\", Some(2s))";
          "InternalServerError" ] );
    ( "error retryability_preserves_error_details_distinctions",
      let unexpected_429 =
        { ure_status = 429; ure_body = ""; ure_user_message = None;
          ure_url = None; ure_cf_ray = None; ure_request_id = None;
          ure_identity_authorization_error = None;
          ure_identity_error_code = None }
      in
      let cases =
        [ (codex_err_new Details_server_overloaded, false);
          (codex_err_new Details_content_filter, true);
          ( codex_err_new
              (Details_rate_limit_exceeded "retry later"),
            true );
          ( codex_err_new
              (Details_retry_limit
                 { rlre_status = 429; rlre_request_id = None }),
            false );
          (codex_err_new (Details_unexpected_status unexpected_429), true);
          ( codex_err_new
              (Details_tool_collision "functions.update_plan"),
            false );
          (codex_err_new Details_internal_server_error, true) ]
      in
      List.for_all
        (fun (err, expected) ->
          (codex_err_retry_delay_ms ~now:now0 ~jitter:1.0 err 1 <> None)
          = expected)
        cases );
    ( "error retry_delay_distinguishes_server_advice_backoff_and_terminal_errors",
      let error = codex_err_new Details_internal_server_error in
      let in_range count lo hi =
        List.for_all
          (fun jitter ->
            match codex_err_retry_delay_ms ~now:now0 ~jitter error count with
            | Some delay -> delay >= lo && delay < hi
            | None -> false)
          [ 0.9; 0.99; 1.0; 1.09 ]
      in
      in_range 1 180 220 && in_range 3 720 880
      && codex_err_server_retry_delay_ms ~now:now0 error = None
      &&
      let advised =
        codex_err_with_retry_after error (retry_after 0.0)
      in
      codex_err_retry_delay_ms ~now:now0 ~jitter:1.0 advised 1 = Some 0
      && codex_err_retry_delay_ms ~now:now0 ~jitter:1.0 advised 3
         = Some 0
      && codex_err_server_retry_delay_ms ~now:now0 advised = Some 0
      &&
      let terminal =
        codex_err_with_retry_after
          (codex_err_new Details_quota_exceeded) (retry_after 0.0)
      in
      codex_err_retry_delay_ms ~now:now0 ~jitter:1.0 terminal 1 = None
      && codex_err_server_retry_delay_ms ~now:now0 terminal = Some 0 );
    ( "error usage_limit_reached_error_formats_plus_plan",
      usage ~plan:Proto.Plan_plus ()
      = "You\226\128\153ve hit your usage limit. Upgrade to Pro \
         (https://chatgpt.com/explore/pro), visit \
         https://chatgpt.com/settings/usage to purchase more credits \
         or try again later." );
    ( "error usage_limit_reached_error_formats_rate_limit_reached_types",
      let cases =
        [ ( Proto.Rate_limit_reached,
            "You\226\128\153ve hit your usage limit. Upgrade to Pro \
             (https://chatgpt.com/explore/pro), visit \
             https://chatgpt.com/settings/usage to purchase more \
             credits or try again later." );
          ( Proto.Workspace_owner_credits_depleted,
            "Your workspace is out of credits. Add credits to \
             continue." );
          ( Proto.Workspace_member_credits_depleted,
            "Your workspace is out of credits. Ask your workspace \
             owner to refill in order to continue." );
          ( Proto.Workspace_owner_usage_limit_reached,
            "You hit your spend cap set in your workspace. Increase \
             your spend cap to continue." );
          ( Proto.Workspace_member_usage_limit_reached,
            "You hit your spend cap set by the owner of your \
             workspace. Ask an owner to increase your spend cap to \
             continue." ) ]
      in
      List.for_all
        (fun (reached, expected) ->
          usage ~plan:Proto.Plan_plus ~reached () = expected)
        cases );
    ( "error server_overloaded_maps_to_protocol",
      codex_err_to_codex_protocol_error
        (codex_err_new Details_server_overloaded)
      = P.Err_server_overloaded );
    ( "error sandbox_denied_uses_aggregated_output_when_stderr_empty",
      sandbox_denied_ui ~exit_code:77 ~stdout:"" ~stderr:""
        ~aggregated:"aggregate detail" ~duration_ms:10L
      = "aggregate detail" );
    ( "error sandbox_denied_reports_both_streams_when_available",
      sandbox_denied_ui ~exit_code:9 ~stdout:"stdout detail"
        ~stderr:"stderr detail" ~aggregated:"" ~duration_ms:10L
      = "stderr detail\nstdout detail" );
    ( "error sandbox_denied_reports_stdout_when_no_stderr",
      sandbox_denied_ui ~exit_code:11 ~stdout:"stdout only" ~stderr:""
        ~aggregated:"" ~duration_ms:8L
      = "stdout only" );
    ( "error to_error_event_handles_response_stream_failed",
      let err =
        codex_err_new
          (Details_response_stream_failed
             { rsf_source =
                 { hes_display =
                     "HTTP status client error (429 Too Many \
                      Requests) for url (http://example.com/)";
                   hes_status = Some 429 };
               rsf_request_id = Some "req-123" })
      in
      let event = codex_err_to_error_event ~now:now0 err (Some "prefix") in
      event.ee_message
      = "prefix: Error while reading the server response: HTTP status \
         client error (429 Too Many Requests) for url \
         (http://example.com/), request id: req-123"
      && event.ee_codex_error_info
         = Some
             (P.Err_response_stream_connection_failed
                { http_status_code = Some 429L }) );
    ( "error sandbox_denied_reports_exit_code_when_no_output_available",
      sandbox_denied_ui ~exit_code:13 ~stdout:"" ~stderr:""
        ~aggregated:"" ~duration_ms:5L
      = "command failed inside sandbox with exit code 13" );
    ( "error usage_limit_reached_error_formats_free_plan",
      usage ~plan:Proto.Plan_free ()
      = "You\226\128\153ve hit your usage limit. Upgrade to Plus to \
         continue using Codex (https://chatgpt.com/explore/plus), or \
         try again later." );
    ( "error usage_limit_reached_error_formats_go_plan",
      usage ~plan:Proto.Plan_go ()
      = "You\226\128\153ve hit your usage limit. Upgrade to Plus to \
         continue using Codex (https://chatgpt.com/explore/plus), or \
         try again later." );
    ( "error usage_limit_reached_error_formats_default_when_none",
      usage ()
      = "You\226\128\153ve hit your usage limit. Try again later." );
    ( "error usage_limit_reached_error_formats_team_plan",
      let resets_at = Int64.add base_reset 3600L in
      usage ~plan:Proto.Plan_team ~resets_at ()
      = Printf.sprintf
          "You\226\128\153ve hit your usage limit. To get more access \
           now, send a request to your admin or try again at %s."
          (expected_at resets_at) );
    ( "error usage_limit_reached_error_formats_business_plan_without_reset",
      List.for_all
        (fun plan ->
          usage ~plan ()
          = "You\226\128\153ve hit your usage limit. To get more \
             access now, send a request to your admin or try again \
             later.")
        [ Proto.Plan_business; Proto.Plan_ent26;
          Proto.Plan_hc_consumption; Proto.Plan_law; Proto.Plan_finserv;
          Proto.Plan_enterprise_cbp_automation ] );
    ( "error usage_limit_reached_error_formats_self_serve_business_prolite_plan",
      usage ~plan:Proto.Plan_self_serve_business_prolite ()
      = "You\226\128\153ve hit your usage limit. To get more access \
         now, send a request to your admin or try again later." );
    ( "error usage_limit_reached_error_formats_self_serve_business_usage_based_plan",
      usage ~plan:Proto.Plan_self_serve_business_usage_based ()
      = "You\226\128\153ve hit your usage limit. To get more access \
         now, send a request to your admin or try again later." );
    ( "error usage_limit_reached_error_formats_enterprise_cbp_usage_based_plan",
      usage ~plan:Proto.Plan_enterprise_cbp_usage_based ()
      = "You\226\128\153ve hit your usage limit. To get more access \
         now, send a request to your admin or try again later." );
    ( "error usage_limit_reached_error_formats_default_for_other_plans",
      List.for_all
        (fun plan ->
          usage ~plan ()
          = "You\226\128\153ve hit your usage limit. Try again later.")
        [ Proto.Plan_enterprise; Proto.Plan_edu; Proto.Plan_edu_plus;
          Proto.Plan_edu_pro ] );
    ( "error usage_limit_reached_error_formats_pro_plan_with_reset",
      let resets_at = Int64.add base_reset 3600L in
      usage ~plan:Proto.Plan_pro ~resets_at ()
      = Printf.sprintf
          "You\226\128\153ve hit your usage limit. Visit \
           https://chatgpt.com/settings/usage to purchase more \
           credits or try again at %s."
          (expected_at resets_at) );
    ( "error usage_limit_reached_error_hides_upsell_for_non_codex_limit_name",
      let resets_at = Int64.add base_reset 3600L in
      usage ~plan:Proto.Plan_plus ~resets_at
        ~promo:
          "Visit https://chatgpt.com/settings/usage to purchase more \
           credits"
        ~limit_name:"codex_other" ()
      = Printf.sprintf
          "You\226\128\153ve hit your usage limit for codex_other. \
           Switch to another model now, or try again at %s."
          (expected_at resets_at) );
    ( "error usage_limit_reached_includes_minutes_when_available",
      let resets_at = Int64.add base_reset 300L in
      usage ~resets_at ()
      = Printf.sprintf
          "You\226\128\153ve hit your usage limit. Try again at %s."
          (expected_at resets_at) );
    ( "error unexpected_status_non_html_is_unchanged",
      unexpected ~status:403 ~body:"plain text error"
        ~url:"http://example.com/plain" ()
      = "unexpected status 403 Forbidden: plain text error, url: \
         http://example.com/plain" );
    ( "error unexpected_status_uses_user_message_and_preserves_response_context",
      unexpected ~status:401 ~body:"provider-specific response"
        ~user_message:"Provider-specific guidance"
        ~url:"https://example.com/v1/responses"
        ~request_id:"req-provider" ()
      = "Provider-specific guidance, url: \
         https://example.com/v1/responses, request id: req-provider" );
    ( "error unexpected_status_prefers_error_message_when_present",
      unexpected ~status:401
        ~body:
          "{\"error\":{\"message\":\"Workspace is not authorized in \
           this region.\"},\"status\":401}"
        ~url:"https://chatgpt.com/backend-api/codex/responses"
        ~request_id:"req-123" ()
      = "unexpected status 401 Unauthorized: Workspace is not \
         authorized in this region., url: \
         https://chatgpt.com/backend-api/codex/responses, request id: \
         req-123" );
    ( "error unexpected_status_truncates_long_body_with_ellipsis",
      let max_bytes = Err.unexpected_response_body_max_bytes in
      unexpected ~status:502
        ~body:(String.make (max_bytes + 10) 'x')
        ~url:"http://example.com/long" ~request_id:"req-long" ()
      = Printf.sprintf
          "unexpected status 502 Bad Gateway: %s..., url: \
           http://example.com/long, request id: req-long"
          (String.make max_bytes 'x') );
    ( "error unexpected_status_includes_cf_ray_and_request_id",
      unexpected ~status:401 ~body:"plain text error"
        ~url:"https://chatgpt.com/backend-api/codex/responses"
        ~cf_ray:"9c81f9f18f2fa49d-LHR" ~request_id:"req-xyz" ()
      = "unexpected status 401 Unauthorized: plain text error, url: \
         https://chatgpt.com/backend-api/codex/responses, cf-ray: \
         9c81f9f18f2fa49d-LHR, request id: req-xyz" );
    ( "error unexpected_status_includes_identity_auth_details",
      unexpected ~status:401 ~body:"plain text error"
        ~url:"https://chatgpt.com/backend-api/codex/models"
        ~cf_ray:"cf-ray-auth-401-test" ~request_id:"req-auth"
        ~identity_authorization_error:"missing_authorization_header"
        ~identity_error_code:"token_expired" ()
      = "unexpected status 401 Unauthorized: plain text error, url: \
         https://chatgpt.com/backend-api/codex/models, cf-ray: \
         cf-ray-auth-401-test, request id: req-auth, auth error: \
         missing_authorization_header, auth error code: \
         token_expired" );
    ( "error usage_limit_reached_includes_hours_and_minutes",
      let resets_at = Int64.add base_reset (Int64.of_int (3 * 3600 + 32 * 60)) in
      usage ~plan:Proto.Plan_plus ~resets_at ()
      = Printf.sprintf
          "You\226\128\153ve hit your usage limit. Upgrade to Pro \
           (https://chatgpt.com/explore/pro), visit \
           https://chatgpt.com/settings/usage to purchase more \
           credits or try again at %s."
          (expected_at resets_at) );
    ( "error usage_limit_reached_includes_days_hours_minutes",
      let resets_at =
        Int64.add base_reset
          (Int64.of_int (2 * 86400 + 3 * 3600 + 5 * 60))
      in
      usage ~resets_at ()
      = Printf.sprintf
          "You\226\128\153ve hit your usage limit. Try again at %s."
          (expected_at resets_at) );
    ( "error usage_limit_reached_less_than_minute",
      let resets_at = Int64.add base_reset 30L in
      usage ~resets_at ()
      = Printf.sprintf
          "You\226\128\153ve hit your usage limit. Try again at %s."
          (expected_at resets_at) );
    ( "error usage_limit_reached_with_promo_message",
      let resets_at = Int64.add base_reset 30L in
      usage ~resets_at
        ~promo:
          "To continue using Codex, start a free trial of <PLAN> today"
        ()
      = Printf.sprintf
          "You\226\128\153ve hit your usage limit. To continue using \
           Codex, start a free trial of <PLAN> today, or try again \
           at %s."
          (expected_at resets_at) );
  ]

(* ---- exec_output_tests.rs (6 cases not named by round 1;
   test_smart_decoding_improves_over_lossy_utf8 and
   test_pure_latin1_shell_output were round 1) ---- *)

let decode_shell_output bytes = Aux.bytes_to_string_smart bytes

let exec_output_checks =
  [
    ( "exec_output test_utf8_shell_output",
      decode_shell_output
        "\208\191\209\128\208\184\208\188\208\181\209\128"
      = "\208\191\209\128\208\184\208\188\208\181\209\128" );
    ( "exec_output test_cp1251_shell_output",
      decode_shell_output "\239\240\232\236\229\240"
      = "\208\191\209\128\208\184\208\188\208\181\209\128" );
    ( "exec_output test_cp866_shell_output",
      decode_shell_output "\175\224\168\172\165\224"
      = "\208\191\209\128\208\184\208\188\208\181\209\128" );
    ( "exec_output test_windows_1252_smart_decoding",
      decode_shell_output "\147\148 test \150 dash"
      = "\226\128\156\226\128\157 test \226\128\147 dash" );
    ( "exec_output test_mixed_ascii_and_legacy_encoding",
      decode_shell_output "Output: caf\233" = "Output: caf\195\169" );
    ( "exec_output test_invalid_bytes_still_fall_back_to_lossy",
      decode_shell_output "\255\254\253"
      = "\239\191\189\239\191\189\239\191\189" );
  ]

(* ---- request_user_input_tests.rs (2 cases) ---- *)

let request_user_input_checks =
  [
    ( "request_user_input request_user_input_event_defaults_legacy_missing_is_blocking_to_true",
      match
        J.of_string_result
          "{\"call_id\":\"call-1\",\"turn_id\":\"turn-1\",\
           \"questions\":[{\"id\":\"q1\",\"header\":\"Confirm\",\
           \"question\":\"Continue?\",\"options\":[{\"label\":\"Yes\",\
           \"description\":\"Continue.\"}]}],\
           \"autoResolutionMs\":60000}"
      with
      | Error _ -> false
      | Ok json -> (
          match Proto.request_user_input_event_of_json_result json with
          | Error _ -> false
          | Ok event ->
              event.Proto.reply_id = None
              && event.Proto.call_id = "call-1"
              && event.Proto.turn_id = "turn-1"
              && event.Proto.is_blocking
              && event.Proto.auto_resolution_ms = Some 60000L
              &&
              match event.Proto.questions with
              | [ q ] ->
                  q.P.ruiq_id = "q1" && q.P.ruiq_header = "Confirm"
                  && q.P.ruiq_question = "Continue?"
                  && not q.P.ruiq_is_other && not q.P.ruiq_is_secret
                  &&
                  (match q.P.ruiq_options with
                   | Some [ option ] ->
                       option.P.ruiqo_label = "Yes"
                       && option.P.ruiqo_description = "Continue."
                   | _ -> false)
              | _ -> false) );
    ( "request_user_input live_reply_ids_do_not_cross_the_wire",
      let id = "550e8400-e29b-41d4-a716-446655440000" in
      let parse text =
        match J.of_string_result text with
        | Ok json -> Some json
        | Error _ -> None
      in
      match
        ( parse
            (Printf.sprintf
               "{\"call_id\":\"q\",\"turn_id\":\"turn\",\
                \"questions\":[],\"reply_id\":\"%s\"}"
               id),
          parse
            (Printf.sprintf
               "{\"call_id\":\"p\",\"turn_id\":\"turn\",\
                \"permissions\":{},\"started_at_ms\":0,\
                \"reply_id\":\"%s\"}"
               id) )
      with
      | Some question_json, Some permissions_json -> (
          match
            ( Proto.request_user_input_event_of_json_result
                question_json,
              Proto.request_permissions_event_of_json_result
                permissions_json )
          with
          | Ok question, Ok permissions ->
              question.Proto.reply_id = None
              && permissions.Proto.reply_id = None
              &&
              let question_wire =
                J.obj
                  (Proto.request_user_input_event_fields
                     { question with Proto.reply_id = Some id })
              in
              let permissions_wire =
                J.obj
                  (Proto.request_permissions_event_fields
                     { permissions with Proto.reply_id = Some id })
              in
              J.find "reply_id" question_wire = None
              && J.find "reply_id" permissions_wire = None
          | _ -> false)
      | _ -> false );
  ]

(* ---- permission_profile_intersection_tests.rs (10 cases;
   9 run here, 1 macOS-blocked registered) ---- *)

module Policy = Codex_permissions_policy_queries
module Root_projection = Codex_permissions_root_projection

let read = Models.Access_read
let write = Models.Access_write
let deny = Models.Access_deny

let scratch_counter = ref 0

let scratch name =
  incr scratch_counter;
  let base =
    match Sys.getenv_opt "TMPDIR" with
    | Some dir when dir <> "" -> dir
    | _ -> "/tmp"
  in
  let dir =
    Printf.sprintf "%s/occx-unit2-%d-%d-%s" base (Unix.getpid ())
      !scratch_counter name
  in
  let rec mkdir_p path =
    if path <> "" && path <> "/" && not (Sys.file_exists path) then begin
      mkdir_p (Filename.dirname path);
      try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
    end
  in
  mkdir_p dir;
  dir

let canonical path =
  match Enf.canonicalize_following_symlinks path with
  | Ok canonical -> canonical
  | Error _ -> path

let mkdir path =
  let rec mkdir_p p =
    if p <> "" && p <> "/" && not (Sys.file_exists p) then begin
      mkdir_p (Filename.dirname p);
      try Unix.mkdir p 0o755 with Unix.Unix_error _ -> ()
    end
  in
  mkdir_p path

(* Top-level checks run at module init in every process,
   including the read-only sandbox arm where TMPDIR is not
   writable: a failed scratch write must degrade the pin to
   false, never crash the process with Fatal error. *)
let write_file path contents =
  try
    let oc = open_out_bin path in
    output_string oc contents;
    close_out oc
  with Sys_error _ -> ()

let join = Aux.path_join

let managed entries =
  Models.permission_profile_from_runtime_permissions
    (Models.fs_policy_restricted entries) Models.Network_restricted

let entry path access = Models.fs_entry (Models.Fs_path path) access
let special value access = Models.fs_entry (Models.Fs_special value) access
let skipped path access = Models.fs_entry_skip_missing path access
let deny_glob pattern = Models.fs_entry (Models.Fs_glob_pattern pattern) deny
let root_read = special Models.Special_root read

let rooted root access entries =
  managed (root_read :: entry root access :: entries)

let workspace root network =
  let profile =
    Policy.profile_workspace_write Policy.host_metadata_probe [] network
      false true
  in
  let policy =
    Mat.materialize_project_roots_with_roots [ root ]
      (Models.permission_profile_file_system_policy profile)
  in
  Models.permission_profile_from_runtime_permissions policy network

let intersect left right cwd =
  Aux.intersect_permission_profiles ~cwd left right

let intersection left right cwd =
  match intersect left right cwd with
  | Ok profile -> profile
  | Error e ->
      failwith
        ("safe intersection: "
        ^ Aux.permission_intersection_error_to_string e)

let policy_of profile = Models.permission_profile_file_system_policy profile

let ctx cwd : Aux.policy_context =
  { ctx_cwd = cwd;
    ctx_workspace_roots = [ cwd ];
    ctx_user_home_dir = Sys.getenv_opt "HOME";
    ctx_temporary_directories = None }

let ctx_tmp cwd tmp : Aux.policy_context =
  { (ctx cwd) with ctx_temporary_directories = Some [ tmp ] }

(* Upstream can_write/read_local_path_with_cwd surface. *)
let can_write policy cwd path =
  Policy.can_write_local_path_with_cwd policy path cwd

let can_read policy cwd path =
  Policy.can_read_local_path_with_cwd policy path cwd

let is_unsupported = function
  | Error (Aux.Intersection_unsupported_path _) -> true
  | _ -> false

let guard f = try f () with _ -> false

let intersection_checks =
  [
    ( "intersection effective_workspace_intersection_preserves_network_metadata_and_temp",
      guard (fun () ->
          let root = canonical (scratch "ws") in
          let project = join root "project" in
          mkdir project;
          let gitdir = join root "external-gitdir" in
          mkdir gitdir;
          write_file (join project ".git") ("gitdir: " ^ gitdir);
          let authority = workspace root Models.Network_enabled in
          let requested_policy = policy_of (workspace project Models.Network_restricted) in
          let requested_policy =
            { requested_policy with
              Models.fs_entries =
                requested_policy.Models.fs_entries
                @ [ skipped (Models.Fs_path gitdir) read ] }
          in
          let requested =
            Models.permission_profile_from_runtime_permissions
              requested_policy Models.Network_restricted
          in
          let result = intersection authority requested project in
          let policy = policy_of result in
          let scratch_root = canonical (scratch "ws-tmp") in
          let context = ctx_tmp root scratch_root in
          List.map (Aux.resolve_access context policy)
            [ root; project; scratch_root ]
          = [ read; write; write ]
          && Models.permission_profile_network_policy result
             = Models.Network_restricted
          && List.mem (special Models.Special_tmpdir write)
               policy.Models.fs_entries
          && List.for_all
               (fun name ->
                 let protected = join project name in
                 not (can_write policy root protected)
                 && can_read policy root protected)
               [ ".git"; ".agents"; ".codex"; ".aws" ]
          && List.mem (skipped (Models.Fs_path gitdir) read)
               policy.Models.fs_entries
          &&
          let strict =
            rooted project write [ entry (join project ".git") read ]
          in
          let strict_policy =
            policy_of (intersection requested strict project)
          in
          List.mem (entry (join project ".git") read)
            strict_policy.Models.fs_entries) );
    ( "intersection exact_denies_nested_read_carveouts_and_reopened_writes_are_preserved",
      guard (fun () ->
          let root = canonical (scratch "denies") in
          let shared = join root "shared" in
          let editable = join shared "editable" in
          let left_secret = join shared "left-secret" in
          let right_secret = join shared "right-secret" in
          List.iter mkdir [ editable; left_secret; right_secret ];
          let with_depth depth profile =
            let policy = policy_of profile in
            Models.permission_profile_from_runtime_permissions
              { policy with Models.glob_scan_max_depth = Some depth }
              Models.Network_restricted
          in
          let left =
            with_depth 2
              (rooted root write
                 [ entry shared read; entry editable write;
                   entry left_secret deny; deny_glob "**/*.env" ])
          in
          let right =
            with_depth 4
              (rooted root write
                 [ entry shared write; entry editable write;
                   entry right_secret deny; deny_glob "**/*.token" ])
          in
          let result = intersection left right root in
          let policy = policy_of result in
          (match Aux.prepare_read_deny_matcher (ctx root) policy with
           | Error _ -> false
           | Ok matcher ->
               List.map (Aux.read_deny_matcher_matches matcher)
                 [ left_secret; right_secret;
                   join root "credentials.env";
                   join root "credentials.token" ]
               = [ true; true; true; true ])
          && List.map (Aux.resolve_access (ctx root) policy)
               [ root; shared; editable ]
             = [ write; read; write ]
          && policy.Models.glob_scan_max_depth = Some 4
          && List.mem (entry left_secret deny) policy.Models.fs_entries
          && result = intersection right left root
          &&
          let unbounded =
            rooted root write [ deny_glob "**/*.key" ]
          in
          (policy_of (intersection left unbounded root))
            .Models.glob_scan_max_depth
          = None) );
    ( "intersection temporary_directory_restrictions_fail_closed",
      guard (fun () ->
          let root = canonical (scratch "tmpdir") in
          let writable = workspace root Models.Network_restricted in
          List.for_all
            (fun access ->
              let restricted =
                rooted root write [ special Models.Special_tmpdir access ]
              in
              is_unsupported (intersect restricted writable root))
            [ read; deny ]) );
    ( "intersection identical_unrestricted_and_disabled_profiles_keep_existing_enforcement",
      guard (fun () ->
          let root = scratch "identical" in
          let readonly = Models.permission_profile_read_only () in
          let disabled = Models.Permission_disabled in
          intersection disabled readonly root = readonly
          && intersection readonly disabled root = readonly
          && intersection disabled disabled root = disabled
          &&
          let unrestricted =
            Models.permission_profile_from_runtime_permissions
              Models.fs_policy_unrestricted Models.Network_enabled
          in
          intersection unrestricted readonly root = readonly
          &&
          let minimal = managed [ special Models.Special_minimal read ] in
          intersection minimal minimal root = minimal
          &&
          let explicit = managed [ entry "/" read ] in
          not
            (Aux.has_full_disk_read_access (ctx root)
               (policy_of (intersection explicit explicit root)))) );
    ( "intersection unsupported_unresolved_and_optional_policy_shapes_fail_closed",
      guard (fun () ->
          let root = canonical (scratch "unsupported") in
          let readonly = Models.permission_profile_read_only () in
          let external_profile =
            Models.Permission_external { network = Models.Network_enabled }
          in
          intersect external_profile readonly root
          = Error Aux.Intersection_external_sandbox
          && intersect readonly external_profile root
             = Error Aux.Intersection_external_sandbox
          && is_unsupported
               (intersect (Models.permission_profile_workspace_write ())
                  readonly root)
          &&
          let minimal = managed [ special Models.Special_minimal read ] in
          intersect minimal readonly root
          = Error Aux.Intersection_platform_defaults
          &&
          let optional_write =
            rooted root write [ skipped (Models.Fs_path root) write ]
          in
          let invalid_glob =
            rooted root write [ deny_glob "**/[z-a]" ]
          in
          let optional_glob =
            rooted root write
              [ skipped (Models.Fs_glob_pattern "**/*.env") deny ]
          in
          let unresolved_glob =
            rooted root write
              [ deny_glob (Aux.project_roots_glob_pattern "**/*.env") ]
          in
          let duplicate_tmpdir =
            managed
              [ root_read; special Models.Special_tmpdir read;
                skipped (Models.Fs_special Models.Special_tmpdir) write ]
          in
          List.for_all
            (fun unsupported ->
              is_unsupported (intersect unsupported readonly root))
            [ optional_write; invalid_glob; optional_glob;
              unresolved_glob; duplicate_tmpdir ]
          && is_unsupported
               (intersect readonly readonly "relative/workspace")) );
    ( "intersection canonical_grants_cannot_escape_through_readable_or_writable_symlinks",
      guard (fun () ->
          let root = canonical (scratch "symlink") in
          let outside = canonical (scratch "symlink-outside") in
          let escaped = join root "escaped" in
          let inside = join root "inside" in
          let internal_alias = join root "internal-alias" in
          mkdir inside;
          Unix.symlink outside escaped;
          Unix.symlink inside internal_alias;
          let parent = rooted root write [] in
          let child = rooted escaped write [] in
          let policy = policy_of (intersection parent child root) in
          not (can_write policy root outside)
          &&
          let parent = managed [ entry root read ] in
          let child = managed [ entry escaped read ] in
          is_unsupported (intersect parent child root)
          &&
          let parent = rooted root write [] in
          let child = rooted internal_alias write [] in
          let policy = policy_of (intersection parent child root) in
          (* Linux arm upstream; macOS arm is the blocked case. *)
          can_write policy root inside
          && not
               (List.mem (entry internal_alias write)
                  policy.Models.fs_entries)) );
    ( "intersection resume_keeps_metadata_link_entries_without_sealing_siblings",
      guard (fun () ->
          let root = canonical (scratch "resume") in
          let project = join root "project" in
          let shared = join root "shared" in
          let settings = join shared "settings" in
          let bridge = join shared "~" in
          let pivot = join shared "pivot" in
          mkdir project;
          mkdir pivot;
          let source = join project ".codex" in
          let parent = rooted project write [ entry shared write ] in
          let child = rooted shared write [] in
          Unix.symlink settings source;
          let direct = intersection parent child project in
          let readonly = managed [ root_read ] in
          let reduced = intersection direct readonly project in
          Policy.profile_has_inherited_metadata reduced
          && intersection reduced child project = reduced
          &&
          let direct_policy =
            policy_of (intersection direct child project)
          in
          not (can_write direct_policy project settings)
          && can_write direct_policy project (join shared "sibling")
          &&
          let limited = managed [ entry shared write ] in
          let resumed =
            policy_of (intersection parent limited project)
          in
          Unix.symlink project settings;
          let reads = Policy.get_readable_roots_with_cwd resumed project in
          let reads_ok = reads = [ shared ] in
          Unix.unlink settings;
          reads_ok
          && let () = Unix.unlink source in
             let () = mkdir settings in
             let () = Unix.symlink "pivot/../settings" bridge in
             let () = Unix.symlink bridge source in
          let bounded = intersection parent child project in
          let limited =
            managed [ entry root read; entry shared write ]
          in
          List.for_all
            (fun profile ->
              let policy = policy_of profile in
              match
                Root_projection.resolve_for_enforcement policy project
                  Enf.Projection_native
              with
              | Error _ -> false
              | Ok resolved -> (
                  match resolved.Enf.rfp_writable_roots with
                  | grant :: _ ->
                      grant.Enf.wr_root = shared
                      && List.mem bridge grant.Enf.wr_protected_entries
                      && List.mem pivot grant.Enf.wr_protected_entries
                      && List.mem settings grant.Enf.wr_read_only_subpaths
                      && Policy.writable_root_is_path_writable grant
                           (join pivot "sibling")
                      && can_write policy project (join pivot "sibling")
                      && not (can_write policy project project)
                  | [] -> false))
            [ bounded; intersection child bounded project;
              intersection parent limited project ]
          &&
          let other = join root "other" in
          mkdir other;
          Unix.symlink "local" (join other ".agents");
          let writes = [ entry project write; entry shared write ] in
          let owner = rooted other write writes in
          let saved = managed writes in
          let grants profile =
            Root_projection
            .get_writable_roots_with_cwd_preserving_mutable_paths
              (policy_of (intersection profile saved project))
              project
          in
          grants owner = grants parent
          &&
          let reader = managed [ entry shared read ] in
          let narrow = intersection reader bounded project in
          intersection reader narrow project = narrow
          && let () = Unix.unlink source in
          let write_entry = entry project write in
          let local = managed [ write_entry ] in
          let with_metadata =
            managed
              [ write_entry; skipped (Models.Fs_path source) read ]
          in
          let read_only = intersection with_metadata readonly project in
          read_only = intersection local readonly project
          &&
          let kept =
            policy_of (intersection with_metadata local project)
          in
          Unix.symlink settings source;
          Policy.get_readable_roots_with_cwd kept project = [ project ]
          && not (can_write kept project source)
          &&
          let agents = join project ".agents" in
          mkdir agents;
          let common = entry agents read in
          let reader = managed [ common ] in
          let wider = managed [ common; entry shared read ] in
          List.for_all
            (fun authority ->
              Policy.get_readable_roots_with_cwd
                (policy_of (intersection authority reader project))
                project
              = [ agents ])
            [ readonly; wider ]
          &&
          (* Linux arm upstream. *)
          let src = join project "src" in
          mkdir src;
          Unix.rmdir agents;
          Unix.symlink shared agents;
          let base = special Models.Special_minimal read in
          let saved =
            managed [ base; entry src write; entry agents read ]
          in
          let owner = managed [ base; entry project write ] in
          is_unsupported (intersect owner saved project)
          && let () = Unix.unlink agents in
             let () = Unix.symlink src agents in
          can_read (policy_of (intersection owner saved project)) project
            src
          &&
          let nested_child = rooted shared write [ entry pivot write ] in
          let bounded = intersection nested_child child project in
          let policy = policy_of (intersection bounded child project) in
          not (can_write policy project (join pivot ".agents"))
          && can_write policy project (join pivot "sibling")
          &&
          let outside = canonical (scratch "resume-outside") in
          Unix.unlink source;
          let nested =
            managed [ entry root write; entry project write ]
          in
          let broad = managed [ entry root write ] in
          List.for_all
            (fun target ->
              (match target with
               | Some target -> Unix.symlink target source
               | None -> ());
              let result =
                policy_of (intersection nested broad root)
              in
              let ok =
                not (can_write result root source)
                && can_write result root (join project "ok")
                && not (can_read result root outside)
              in
              (match target with
               | Some _ -> Unix.unlink source
               | None -> ());
              ok)
            [ None; Some outside ]) );
    ( "intersection resume_protects_a_project_target_when_tmpdir_is_bound_at_launch",
      guard (fun () ->
          let root = canonical (scratch "tmpbind") in
          let project = join root "project" in
          let scratch_dir = join root "scratch" in
          let target = join scratch_dir "settings" in
          let current = join scratch_dir "current" in
          let source = join project ".codex" in
          mkdir project;
          mkdir scratch_dir;
          Unix.symlink "settings" current;
          let grant = special Models.Special_tmpdir write in
          let bind profile binding =
            let policy = policy_of profile in
            let policy =
              { policy with
                Models.fs_entries =
                  List.map
                    (fun e ->
                      if e = grant then entry binding write else e)
                    policy.Models.fs_entries }
            in
            match
              Root_projection.resolve_for_linux_mounts policy project
                (Some binding)
            with
            | Error _ -> None
            | Ok (resolved, _unassigned) ->
                let grants = resolved.Enf.rfp_writable_roots in
                if binding = root then
                  List.find_opt
                    (fun r -> r.Enf.wr_root = binding)
                    grants
                else begin
                  if binding = scratch_dir then begin
                    if resolved.Enf.rfp_has_full_disk_write_access then
                      failwith "full disk write";
                    if
                      List.exists
                        (fun r ->
                          Policy.writable_root_is_path_writable r project)
                        grants
                    then failwith "project writable via scratch"
                  end;
                  match
                    List.find_opt
                      (fun r -> r.Enf.wr_root = scratch_dir)
                      grants
                  with
                  | Some root_grant ->
                      if
                        not
                          (List.mem target
                             root_grant.Enf.wr_read_only_subpaths)
                      then failwith "target not read-only";
                      if
                        not
                          (Policy.writable_root_is_path_writable
                             root_grant (join scratch_dir "sibling"))
                      then failwith "sibling not writable";
                      Some root_grant
                  | None -> None
                end
          in
          let child = managed [ root_read; grant ] in
          let parent = rooted project write [ grant ] in
          let temp_only = managed [ grant ] in
          let policy = policy_of (intersection parent temp_only project) in
          not
            (List.mem project
               (Policy.get_readable_roots_with_cwd policy project))
          &&
          let gitdir = join root "admin" in
          mkdir gitdir;
          let gitfile = join project ".git" in
          write_file gitfile "gitdir: ../admin";
          let limited =
            managed
              [ root_read; grant; entry (join root "secret") deny;
                entry (join project ".aws") deny ]
          in
          List.for_all
            (fun saved ->
              let reduced = intersection parent saved project in
              let no_temp =
                intersection reduced (managed [ root_read ]) project
              in
              not (can_write (policy_of no_temp) project gitfile)
              &&
              match bind (intersection reduced saved project) root with
              | None -> false
              | Some ancestor ->
                  not
                    (Policy.writable_root_is_path_writable ancestor
                       source)
                  && not
                       (Policy.writable_root_is_path_writable ancestor
                          gitfile)
                  && not
                       (Policy.writable_root_is_path_writable ancestor
                          (join gitdir "config"))
                  && Policy.writable_root_is_path_writable ancestor
                       (join project "sibling"))
            [ child; limited; temp_only ]
          && let () = Unix.unlink gitfile in
             let () = Unix.symlink target source in
          let bounded =
            intersection
              (workspace project Models.Network_restricted)
              child project
          in
          List.for_all
            (fun profile -> bind profile scratch_dir <> None)
            [ bounded; intersection bounded child project ]
          && let () = Unix.unlink source in
             let () = Unix.symlink current source in
          let temp_with_reads = child in
          let parent =
            rooted project write [ entry scratch_dir write; grant ]
          in
          let child = rooted scratch_dir write [ grant ] in
          let bounded = intersection parent child project in
          let temp_only = intersection bounded temp_with_reads project in
          bind (intersection temp_only child project) scratch_dir <> None
          &&
          match bind bounded project with
          | None -> false
          | Some scratch_grant ->
              List.mem current scratch_grant.Enf.wr_read_only_subpaths) );
    ( "intersection shared_slash_tmp_compares_physical_grants_and_keeps_temp_provenance",
      guard (fun () ->
          let root = canonical (scratch "slashtmp") in
          let scratch_dir = join root "scratch" in
          let alias = join root "tmp" in
          let settings = join scratch_dir "settings" in
          mkdir settings;
          Unix.symlink scratch_dir alias;
          let grant = special Models.Special_slash_tmp write in
          let policy =
            Models.fs_policy_restricted
              [ root_read; grant; entry settings read ]
          in
          (* bind_slash_tmp: physical root of a symlinked /tmp. *)
          let policy =
            { policy with
              Models.fs_entries =
                List.map
                  (fun e ->
                    if e = grant then entry (canonical alias) write
                    else e)
                  policy.Models.fs_entries }
          in
          List.map (Aux.resolve_access (ctx root) policy)
            [ scratch_dir; settings; join scratch_dir "sibling" ]
          = [ write; read; write ]
          &&
          let left = rooted root write [ grant ] in
          let right = managed [ root_read; grant ] in
          let resumed = policy_of (intersection left right root) in
          List.mem grant resumed.Models.fs_entries
          &&
          let read_only = managed [ root_read ] in
          let revoked = policy_of (intersection right read_only root) in
          let tmp = canonical "/tmp" in
          List.exists
            (fun e ->
              match Models.fs_entry_inherited_metadata_source e with
              | Some source -> Filename.dirname source = tmp
              | None -> false)
            revoked.Models.fs_entries
          && not (can_write revoked root (join tmp "bin"))
          &&
          let broad =
            [ special Models.Special_root write; grant;
              entry "/etc" read ]
          in
          let narrower = broad @ [ entry settings read ] in
          let common =
            policy_of (intersection (managed broad) (managed narrower) root)
          in
          List.mem grant common.Models.fs_entries
          && not (can_write common root settings)
          && List.exists
               (fun e ->
                 Models.fs_entry_inherited_metadata_source e
                 = Some (join tmp ".git"))
               common.Models.fs_entries) );
  ]

(* Blocked, registered not run: macos_system_path_aliases_
   share_the_same_physical_permissions is
   cfg(target_os = "macos") (seatbelt /private alias); no
   Linux-host transcription, not fake-converted. *)
let blocked_case_count = 1

let transcribed_case_count =
  List.length error_checks + List.length exec_output_checks
  + List.length request_user_input_checks
  + List.length intersection_checks

let checks =
  error_checks @ exec_output_checks @ request_user_input_checks
  @ intersection_checks

let check_count = List.length checks
