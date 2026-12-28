(* Provider unit-test surface, round two registry.
   Semantic 1:1 pins for upstream assertion clusters beyond the
   222 cases registered in UNIT-TEST-VERDICT.md (denominator
   1,254).  Lion four-class split for this round: pure semantic
   (model_info, collaboration presets, chatgpt hosts, openai
   endpoints, header map, retry-after, rate limits, azure
   detection, oauth error/diagnostics), mock IO (offline model
   info overrides, read_api_key chunk reader), blocked (none in
   this round; the header-map sensitive-bit and Debug-format
   arms have no occx representation and are registered as
   implementation detail in the verdict), implementation
   detail (those two arms only).  Every probe drives production
   code with synthetic values only; negative rows (suffix
   tricks, untrusted origins, invalid advice, invalid key
   bytes) are permanent.  The two safety-buffering probes are
   re-pins of cases already counted in the first 118 and are
   not in registry_count. *)

module G = Codex_gateway_discovery
module M = Codex_models
module MR = Codex_models_refresh
module I = Codex_instructions
module H = Codex_http_client
module R = Codex_retry
module E = Codex_api_endpoints
module Rt = Codex_provider_runtime
module L = Codex_login_flow
module U = Codex_encoding_utilities
module J = Codex_json
module P = Codex_responses_proxy

let registry_count = 35

let contains haystack needle = U.contains_substring haystack needle

let default_config : MR.models_manager_config =
  {
    model_context_window = None;
    model_auto_compact_token_limit = None;
    tool_output_token_limit = None;
    base_instructions = None;
    personality = None;
    model_catalog = None;
  }

let with_template model template =
  let fields =
    match model.M.model_messages with
    | Some (J.Obj fields) -> List.remove_assoc "instructions_template" fields
    | _ -> []
  in
  {
    model with
    M.model_messages =
      Some (J.obj (("instructions_template", J.str template) :: fields));
  }

let template_of model =
  Option.bind model.M.model_messages (J.get_string "instructions_template")

(* ---------- models-manager model_info (7, pure semantic) ---------- *)

let model_info_probes =
  let unknown () = G.model_info_from_slug_bundled "unknown-model" in
  [
    ( "base_instruction_override_is_literal_and_preserves_catalog_messages",
      let override_instructions = "override {{ personality }}\n# Personality\nKeep me" in
      let messages =
        J.obj
          [
            ("instructions_template", J.str "template");
            ("persistent_instructions", J.str "Follow up on the active task.");
            ( "apps",
              J.obj
                [ ("usage_instructions", J.str "Catalog Apps instructions.") ]
            );
            ( "tools",
              J.obj
                [
                  ( "send_user_message_async",
                    J.obj
                      [
                        ( "description",
                          J.str "Catalog async message description." );
                      ] );
                  ( "multi_agent",
                    J.obj
                      [
                        ( "spawn_agent",
                          J.obj
                            [
                              ( "description",
                                J.str "Catalog spawn description." );
                            ] );
                      ] );
                ] );
            ( "approvals",
              J.obj
                [
                  ("on_request", J.str "user approvals");
                  ("on_request_auto_review", J.str "auto approvals");
                  ("never", J.str "never approvals");
                  ("unless_trusted", J.str "unless-trusted approvals");
                  ( "granular",
                    J.obj
                      [
                        ("intro", J.str "Catalog: {{ policy }}");
                        ("prompted_categories", J.str "Allowed: {{ categories }}");
                        ("rejected_categories", J.str "Denied: {{ categories }}");
                      ] );
                ] );
            ( "collaboration_modes",
              J.obj
                [
                  ("initial", J.str "initial instructions");
                  ("default", J.str "default instructions");
                  ("plan", J.str "plan instructions");
                ] );
            ( "auto_review",
              J.obj
                [
                  ("policy", J.str "review policy");
                  ("policy_template", J.str "review policy template");
                  ("rejection_instructions", J.str "rejection instructions");
                  ("timeout_instructions", J.str "");
                ] );
            ( "permissions",
              J.obj
                [
                  ("danger_full_access", J.str "danger");
                  ("workspace_write", J.str "");
                ] );
            ( "multi_agent",
              J.obj
                [
                  ( "role",
                    J.obj
                      [
                        ("root", J.str "root base");
                        ("subagent", J.str "subagent base");
                      ] );
                  ( "mode",
                    J.obj
                      [
                        ("explicit", J.str "explicit mode");
                        ("proactive", J.str "proactive mode");
                        ("hint_text", J.str "mode hint");
                      ] );
                ] );
            ( "token_budget",
              J.obj
                [
                  ("enabled", J.bool false);
                  ("reminder_threshold_tokens", J.int 128);
                  ("reminder_message_template", J.str "budget reminder");
                  ("guidance_message", J.str "budget guidance");
                  ("auto_compact_fallback_prompt", J.str "compact prompt");
                  ("auto_compact_fallback_buffer_tokens", J.int 64);
                ] );
            ( "confirmation_policies",
              J.obj
                [
                  ( "browser_use",
                    J.str "# Browser policy\n\n{{literal_markdown}}\n" );
                  ( "computer_use",
                    J.str "  # Native policy\r\n\n${native_markdown}\n" );
                ] );
            ( "guardian_v2",
              J.obj
                [ ("classifier_instructions", J.str "Guardian experiment") ] );
          ]
      in
      let model = { (unknown ()) with M.model_messages = Some messages } in
      let config =
        {
          default_config with
          base_instructions = Some override_instructions;
          personality = Some "none";
        }
      in
      let updated = G.with_config_overrides model config in
      I.render_model_instructions updated = override_instructions
      &&
      match updated.M.model_messages with
      | Some (J.Obj fields) ->
          List.for_all
            (fun (key, value) ->
              key = "instructions_template"
              || List.assoc_opt key fields = Some value)
            (match messages with J.Obj fs -> fs | _ -> [])
      | _ -> false );
    ( "personality_none_strips_catalog_instruction_sources_through_the_next_h1",
      let config = { default_config with personality = Some "none" } in
      List.for_all
        (fun (instructions, expected) ->
          let model =
            {
              (with_template (unknown ()) instructions) with
              M.model_messages =
                Some
                  (J.obj
                     [
                       ("instructions_template", J.str instructions);
                       ("persistent_instructions", J.str "");
                       ( "approvals",
                         J.obj [ ("on_request", J.str "user approvals") ] );
                     ]);
            }
          in
          let updated = G.with_config_overrides model config in
          template_of updated = Some expected
          && Option.bind updated.M.model_messages
               (J.get_string "persistent_instructions")
             = Some "")
        [
          ( "Intro\n\n# Personality\n\nRemove me\n\n## Writing Style\n\nRemove me too\n\n# Safety\n\nKeep me",
            "Intro\n\n# Safety\n\nKeep me" );
          ("Intro\n\n# Personality\n\nRemove me", "Intro\n\n");
          ( "Intro\n\n## Personality\n\nKeep me",
            "Intro\n\n## Personality\n\nKeep me" );
          ( "Intro\n\n# Personality \n\nKeep me",
            "Intro\n\n# Personality \n\nKeep me" );
          ( "Intro\r\n\r\n# Personality\r\n\r\nRemove me\r\n\r\n## Writing Style\r\n\r\nRemove me too\r\n\r\n# General\r\n\r\nKeep me",
            "Intro\r\n\r\n# General\r\n\r\nKeep me" );
        ] );
    ( "baked_personality_section_is_preserved_without_explicit_none",
      let instructions = "Intro\n# Personality\nKeep me\n# General\nKeep me too" in
      List.for_all
        (fun personality ->
          let model = with_template (unknown ()) instructions in
          I.render_model_instructions
            (G.with_config_overrides model
               { default_config with personality })
          = instructions)
        [ None; Some "friendly"; Some "pragmatic" ] );
    ( "explicit_empty_base_instructions_stay_empty_with_personality_none",
      let model =
        with_template (unknown ()) "Intro\n# Personality\nRemove me"
      in
      let updated =
        G.with_config_overrides model
          {
            default_config with
            base_instructions = Some "";
            personality = Some "none";
          }
      in
      template_of updated = Some "" && I.render_model_instructions updated = ""
    );
    ( "unknown_model_uses_builtin_instruction_template",
      I.render_model_instructions (unknown ())
      = Codex_base_instructions_data.base_instructions );
    ( "model_context_window_override_clamps_to_max_context_window",
      let model =
        {
          (unknown ()) with
          M.context_window = Some 273_000L;
          max_context_window = Some 400_000L;
        }
      in
      let updated =
        G.with_config_overrides model
          { default_config with model_context_window = Some 500_000L }
      in
      updated.M.context_window = Some 400_000L
      && updated.M.max_context_window = Some 400_000L
      && updated.M.slug = model.M.slug );
    ( "model_context_window_uses_model_value_without_override",
      let model =
        {
          (unknown ()) with
          M.context_window = Some 273_000L;
          max_context_window = Some 400_000L;
        }
      in
      let updated = G.with_config_overrides model default_config in
      updated.M.context_window = Some 273_000L
      && template_of updated = template_of model );
  ]

(* ---------- collaboration mode presets (2, pure semantic) ---------- *)

let collaboration_probes =
  let presets = G.bundled_collaboration_mode_presets () in
  [
    ( "preset_names_use_mode_display_names",
      match presets with
      | [ plan; default ] ->
          plan.G.mask_name = "Plan" && default.G.mask_name = "Default"
          && plan.G.mask_model = None && default.G.mask_model = None
          && plan.G.mask_reasoning_effort = Some (Some M.Medium)
          && default.G.mask_reasoning_effort = None
      | _ -> false );
    ( "default_mode_instructions_follow_user_input_tool_availability",
      match presets with
      | [ _; default ] -> (
          match default.G.mask_developer_instructions with
          | Some (Some instructions) ->
              contains instructions
                "Use the `request_user_input` tool only when it is listed in \
                 the available tools"
              && contains instructions
                   "Ask the user directly with one concise plain-text question"
          | _ -> false)
      | _ -> false );
  ]

(* ---------- offline model info overrides (2, mock IO upstream) ---------- *)

let override_probes =
  [
    ( "offline_model_info_without_tool_output_override",
      let info =
        (G.construct_model_info_bundled "unknown-model" None default_config)
          .G.catalog_model_info
      in
      info.M.truncation_policy = { M.mode = M.Bytes; limit = 10_000L } );
    ( "offline_model_info_with_tool_output_override",
      match M.bundled_models () with
      | Error _ -> false
      | Ok candidates ->
          let info =
            (G.construct_model_info_from_candidates
               ~base_instructions:G.bundled_base_instructions "gpt-5.5"
               candidates MR.Bundled_origin
               { default_config with tool_output_token_limit = Some 123 })
              .G.catalog_model_info
          in
          info.M.truncation_policy = { M.mode = M.Tokens; limit = 123L } );
  ]

(* ---------- http-client hosts / endpoints / header map / retry-after ---------- *)

let http_probes =
  [
    ( "recognizes_chatgpt_hosts_without_suffix_tricks",
      List.for_all H.is_allowed_chatgpt_host
        [
          "chatgpt.com";
          "foo.chatgpt.com";
          "staging.chatgpt.com";
          "chat.openai.com";
          "chatgpt-staging.com";
          "api.chatgpt-staging.com";
        ]
      && List.for_all
           (fun host -> not (H.is_allowed_chatgpt_host host))
           [
             "evilchatgpt.com";
             "chatgpt.com.evil.example";
             "api.openai.com";
             "foo.chat.openai.com";
           ] );
    ( "unsupported_openai_origins_are_distinct_from_other_providers",
      List.for_all
        (fun destination ->
          H.classify_openai_api_url destination = H.Unsupported)
        [
          "https://unknown.api.openai.com/v1";
          "https://api.openai.com../v1";
          "https://api.openai.com:8443/v1";
          "http://api.openai.com/v1";
          "https://user@api.openai.com/v1";
          "https://other.openai.org/v1";
        ]
      && List.for_all
           (fun destination -> H.classify_openai_api_url destination = H.Other)
           [
             "https://api.openai.com.example.test/v1";
             "https://example.test/v1";
             "http://127.0.0.1:8080/v1";
           ] );
    ( "runtime_credentials_require_a_trusted_https_origin",
      List.for_all H.is_openai_api_url
        [
          "https://api.openai.com/v1";
          "https://api.openai.com.:443/v1";
          "https://gov.api.openai.com/v1";
          "https://eu.api.openai.com/v1";
          "https://us.api.openai.com/v1";
          "https://au.api.openai.com/v1";
          "https://ca.api.openai.com/v1";
          "https://jp.api.openai.com/v1";
          "https://in.api.openai.com/v1";
          "https://sg.api.openai.com/v1";
          "https://kr.api.openai.com/v1";
          "https://gb.api.openai.com/v1";
          "https://ae.api.openai.com/v1";
          "https://mtls.api.openai.com/v1";
          "https://mtls-us.api.openai.com/v1";
          "https://mtls-eu.api.openai.com/v1";
          "https://api.openai.org/v1";
          "https://api.openai-staging.com/v1";
          "https://chatgpt.com/backend-api";
          "https://chat.openai.com/backend-api";
          "https://us.chatgpt.com/backend-api";
          "https://chatgpt-staging.com/backend-api";
          "https://us.chatgpt-staging.com/backend-api";
        ]
      && List.for_all
           (fun destination -> not (H.is_openai_api_url destination))
           [
             "http://api.openai.com/v1";
             "https://api.openai.com:8443/v1";
             "https://user@api.openai.com/v1";
             "https://user:password@chatgpt.com/backend-api";
             "https://api.openai.com.example.test/v1";
             "https://eu.api.openai.com.example.test/v1";
             "https://unknown.api.openai.com/v1";
             "https://evilchatgpt.com/backend-api";
             "https://chatgpt.com.example.test/backend-api";
             "https://foo.chat.openai.com/backend-api";
             "http://127.0.0.1:8080/v1";
             "https://example.test/v1";
           ] );
    ( "summary_formats_only_available_ids",
      (* The sensitive-bit arm has no occx header representation;
         the unreadable-value and unrelated-header arms pin here. *)
      H.request_id_summary [ ("x-request-id", "\xff") ] = "none"
      && H.request_id_summary
           [
             ("x-request-id", "\xff");
             ("x-ms-request-id", "ms");
             ("cf-ray", "ray");
             ("authorization", "bearer");
           ]
         = "x-ms-request-id: ms, cf-ray: ray" );
    ( "empty_request_id_falls_back_to_oai_request_id",
      let headers =
        [ ("x-request-id", ""); ("x-oai-request-id", "secondary") ]
      in
      H.preferred_request_id headers = Some "secondary"
      && H.request_id_summary headers = "x-oai-request-id: secondary" );
    ( "delta_seconds_count_down_to_zero",
      let now = 1_000_000L in
      match
        R.retry_after_from_headers ~now_epoch_ms:now
          [ ("retry-after", "10") ]
      with
      | None -> false
      | Some advice ->
          advice.R.deadline_epoch_ms = Int64.add now 10_000L
          && R.retry_after_remaining_delay_ms ~now_epoch_ms:now advice
             = 10_000L
          && R.retry_after_remaining_delay_ms
               ~now_epoch_ms:(Int64.add now 4_000L) advice
             = 6_000L
          && R.retry_after_remaining_delay_ms
               ~now_epoch_ms:(Int64.add now 11_000L) advice
             = 0L );
    ( "http_dates_and_invalid_advice",
      let remaining now value =
        Option.map
          (R.retry_after_remaining_delay_ms ~now_epoch_ms:now)
          (R.parse_retry_after_header ~now_epoch_ms:now value)
      in
      remaining 0L "Thu, 01 Jan 1970 00:01:00 GMT" = Some 60_000L
      && (match R.parse_retry_after_header ~now_epoch_ms:0L
                  "Thu, 01 Jan 1970 00:01:00 GMT" with
          | Some advice ->
              R.retry_after_remaining_delay_ms ~now_epoch_ms:3_000L advice
              = 57_000L
          | None -> false)
      && List.for_all
           (fun value -> remaining 0L value = Some 0L)
           [ "0"; "Thu, 01 Jan 1970 00:00:00 GMT" ]
      && List.for_all
           (fun value -> remaining 0L value = None)
           [ ""; "-1"; "+1"; "1.5"; "invalid"; "18446744073709551615" ] );
  ]

(* ---------- codex-api rate limits / safety / azure (pure semantic) ---------- *)

let api_probes =
  [
    ( "parse_rate_limit_for_limit_defaults_to_codex_headers",
      match
        R.parse_rate_limit_for_limit
          [
            ("x-codex-primary-used-percent", "12.5");
            ("x-codex-primary-window-minutes", "60");
            ("x-codex-primary-reset-at", "1704069000");
          ]
          None
      with
      | Some snapshot ->
          snapshot.R.limit_id = Some "codex"
          && snapshot.R.limit_name = None
          && snapshot.R.primary
             = Some
                 {
                   R.used_percent = 12.5;
                   window_minutes = Some 60L;
                   resets_at = Some 1704069000L;
                 }
      | None -> false );
    ( "parse_rate_limit_for_limit_reads_secondary_headers",
      match
        R.parse_rate_limit_for_limit
          [
            ("x-codex-secondary-primary-used-percent", "80");
            ("x-codex-secondary-primary-window-minutes", "1440");
            ("x-codex-secondary-primary-reset-at", "1704074400");
          ]
          (Some "codex_secondary")
      with
      | Some snapshot ->
          snapshot.R.limit_id = Some "codex_secondary"
          && snapshot.R.limit_name = None
          && snapshot.R.primary
             = Some
                 {
                   R.used_percent = 80.0;
                   window_minutes = Some 1440L;
                   resets_at = Some 1704074400L;
                 }
          && snapshot.R.secondary = None
      | None -> false );
    ( "parse_rate_limit_for_limit_prefers_limit_name_header",
      match
        R.parse_rate_limit_for_limit
          [
            ("x-codex-bengalfox-primary-used-percent", "80");
            ("x-codex-bengalfox-limit-name", "gpt-5.2-codex-sonic");
          ]
          (Some "codex_bengalfox")
      with
      | Some snapshot ->
          snapshot.R.limit_id = Some "codex_bengalfox"
          && snapshot.R.limit_name = Some "gpt-5.2-codex-sonic"
      | None -> false );
    ( "parse_all_rate_limits_reads_all_limit_families",
      match
        R.parse_all_rate_limits
          [
            ("x-codex-primary-used-percent", "12.5");
            ("x-codex-secondary-primary-used-percent", "80");
          ]
      with
      | [ first; second ] ->
          first.R.limit_id = Some "codex"
          && second.R.limit_id = Some "codex_secondary"
          && first.R.limit_name = None && second.R.limit_name = None
      | _ -> false );
    ( "parse_all_rate_limits_includes_default_codex_snapshot",
      match R.parse_all_rate_limits [] with
      | [ snapshot ] ->
          snapshot.R.limit_id = Some "codex"
          && snapshot.R.limit_name = None && snapshot.R.primary = None
          && snapshot.R.secondary = None && snapshot.R.credits = None
      | _ -> false );
    ( "detects_azure_responses_base_urls",
      List.for_all
        (fun base_url ->
          Rt.is_azure_responses_provider ~name:"test" ~base_url:(Some base_url))
        [
          "https://foo.openai.azure.com/openai";
          "https://foo.openai.azure.us/openai/deployments/bar";
          "https://foo.cognitiveservices.azure.cn/openai";
          "https://foo.aoai.azure.com/openai";
          "https://foo.openai.azure-api.net/openai";
          "https://foo.z01.azurefd.net/";
        ]
      && Rt.is_azure_responses_provider ~name:"Azure"
           ~base_url:(Some "https://example.com")
      && List.for_all
           (fun base_url ->
             not
               (Rt.is_azure_responses_provider ~name:"test"
                  ~base_url:(Some base_url)))
           [
             "https://api.openai.com/v1";
             "https://example.com/openai";
             "https://myproxy.azurewebsites.net/openai";
           ] );
  ]

(* Re-pins, already counted in the first 118: not in registry_count. *)
let safety_repin_probes =
  [
    ( "reads_treatment_from_http_headers",
      E.safety_buffering_treatment_from_headers
        [
          ("x-codex-safety-buffering-enabled", "true");
          ("x-codex-safety-buffering-faster-model", "faster-model");
        ]
      = Some { E.faster_model = Some "faster-model" } );
    ( "buffering_enabled_header_does_not_gate_the_faster_model_fallback",
      E.safety_buffering_treatment_from_headers
        [
          ("x-codex-safety-buffering-enabled", "false");
          ("x-codex-safety-buffering-faster-model", "faster-model");
        ]
      = Some { E.faster_model = Some "faster-model" } );
  ]

(* ---------- login oauth error / diagnostics (pure semantic) ---------- *)

let oauth_probes =
  [
    ( "parses_standard_legacy_and_plain_text_rejections",
      List.for_all
        (fun (body, code, display) ->
          let detail = L.parse_token_error_detail ~secrets:[] body in
          detail.L.detail_error_code = code
          && L.token_error_detail_display detail = display)
        [
          ( "{\"error\":\"invalid_grant\",\"error_description\":\"refresh token expired\"}",
            Some "invalid_grant",
            "refresh token expired" );
          ( "{\"error\":{\"code\":\"proxy_auth_required\",\"message\":\"proxy authentication required\"}}",
            Some "proxy_auth_required",
            "proxy authentication required" );
          ( "{\"error\":\"temporarily_unavailable\"}",
            Some "temporarily_unavailable",
            "temporarily_unavailable" );
          ( "{\"code\":\"refresh_token_expired\"}",
            Some "refresh_token_expired",
            "{\"code\":\"refresh_token_expired\"}" );
          ( "{\"code\":\"configuration_error\",\"message\":\"Unknown tenant: acme\"}",
            Some "configuration_error",
            "{\"code\":\"configuration_error\",\"message\":\"Unknown tenant: acme\"}"
          );
          ( "{\"code\":\"configuration_error\",\"message\":\"top-level\",\"error_description\":\"description\",\"error\":{\"message\":\"nested\"}}",
            Some "configuration_error",
            "description" );
          ( "{\"code\":\"configuration_error\",\"message\":\"top-level\",\"error\":{\"message\":\"nested\"}}",
            Some "configuration_error",
            "nested" );
          ("service unavailable", None, "service unavailable");
          ("  ", None, "unknown error");
        ] );
    ( "redacts_plain_and_json_escaped_credentials",
      let secret = "secret-\"refresh\\token+&= /%" in
      let description = String.make 500 'x' ^ ": " ^ secret in
      let json fields = J.to_string (J.obj fields) in
      List.for_all
        (fun body ->
          let detail = L.parse_token_error_detail ~secrets:[ secret ] body in
          contains detail.L.detail_display_message "[REDACTED]"
          && not
               (contains
                  (L.token_error_detail_display detail
                  ^ " " ^ L.token_error_detail_debug detail)
                  "secret-"))
        [
          json [ ("error", J.str secret) ];
          json
            [
              ("error", J.str "temporarily_unavailable");
              ("error_description", J.str description);
            ];
          json [ ("unrecognized_field", J.str description) ];
          json
            [
              ("code", J.str "configuration_error");
              ("message", J.str description);
            ];
        ] );
    ( "sanitize_url_for_logging_preserves_only_safe_url_parts",
      List.for_all
        (fun (url, expected) -> U.sanitize_url_for_logging url = expected)
        [
          ( "https://user:pass@example.com/oauth/token?code=abc&redirect_uri=http%3A%2F%2Flocalhost%2Fcallback#secret",
            "https://example.com/oauth/token?code=%3Credacted%3E&redirect_uri=http%3A%2F%2Flocalhost%2Fcallback"
          );
          ( "https://example.com/base?TOKEN=<redacted>&env=prod",
            "https://example.com/base?TOKEN=<redacted>&env=prod" );
          ("not a URL", "<invalid-url>");
        ] );
  ]

(* ---------- responses-api-proxy read_api_key (8, mock IO) ---------- *)

let read_key chunks =
  let remaining = ref chunks in
  P.read_auth_header_with ~buffer_size:P.api_key_buffer_size
    ~read_chunk:(fun max_len ->
      match !remaining with
      | [] -> Ok ""
      | chunk :: rest ->
          remaining := rest;
          if String.length chunk <= max_len then Ok chunk
          else Ok (String.sub chunk 0 max_len))
    ~validate:P.validate_api_key_bytes
    ~buffer_full_error:
      (Printf.sprintf "API key is too large to fit in the %d-byte buffer"
         P.api_key_buffer_size)

let read_api_key_probes =
  let invalid_message =
    "API key may only contain ASCII letters, numbers, '-' or '_'"
  in
  [
    ("reads_key_with_no_newlines", read_key [ "sk-abc123" ] = Ok "Bearer sk-abc123");
    ( "reads_key_with_short_reads",
      read_key [ "sk-"; "abc"; "123\n" ] = Ok "Bearer sk-abc123" );
    ( "reads_key_and_trims_newlines",
      read_key [ "sk-abc123\r\n" ] = Ok "Bearer sk-abc123" );
    ( "errors_when_no_input_provided",
      match read_key [] with
      | Error message -> contains message "must be provided"
      | Ok _ -> false );
    ( "errors_when_buffer_filled",
      let capacity =
        P.api_key_buffer_size - String.length P.auth_header_prefix
      in
      match read_key [ String.make capacity 'a' ] with
      | Error message ->
          contains message
            (Printf.sprintf "API key is too large to fit in the %d-byte buffer"
               P.api_key_buffer_size)
      | Ok _ -> false );
    ( "propagates_io_error",
      P.read_auth_header_with ~buffer_size:P.api_key_buffer_size
        ~read_chunk:(fun _ -> Error "boom")
        ~validate:P.validate_api_key_bytes ~buffer_full_error:"full"
      = Error "boom" );
    ( "errors_on_invalid_utf8",
      match read_key [ "sk-abc\xff" ] with
      | Error message -> contains message invalid_message
      | Ok _ -> false );
    ( "errors_on_invalid_characters",
      List.for_all
        (fun data ->
          match read_key [ data ] with
          | Error message -> contains message invalid_message
          | Ok _ -> false)
        [ "sk-abc!23"; "sk.abc123"; "sk-abc+123"; "sk-abc=123" ] );
  ]

let probes =
  model_info_probes @ collaboration_probes @ override_probes @ http_probes
  @ api_probes @ oauth_probes @ read_api_key_probes @ safety_repin_probes

(* probes carries the two safety-buffering re-pins beyond the
   35 newly registered upstream cases. *)
let production_agrees () =
  List.length probes = registry_count + 2 && List.for_all snd probes
