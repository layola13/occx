(* Cli unit-test surface, executable-pinning expansion:
   doctor/output cluster (2026-12-26; upstream 52baeae).

   Registry (cli line only, no cross-track sum):
   - Denominator: 447 upstream unit tests in cli/src (357),
     exec/src (76) and arg0/src (14), independently recounted
     this round (359 #[test] + 88 #[tokio::test], 49 files).
     Assertion semantics for all 447 were transcribed in the
     completeness rounds (codex_cli_unit_assertion_registry).
   - Executably pinned before this round: 34 (fix round 16
     subset in codex_cli_selftest).
   - In flight in parallel (not this module): exec cli_tests
     14 + exec main_tests 2 + exec_args 1 + exec_server_args 1
     + config_override_args 6 (one partial, config-track half
     blocked) = 24 cases.
   - This round: +11 doctor/output.rs cases pinned below
     (redact_detail x6, missing-env json/text, detail-value
     colour, update-note styling, colour emission, copyable
     no-colour identity).  Cumulative pinned or in flight:
     34 + 24 + 11 = 69 of 447.
   - Exclusions / long tail (registered, not fake-pinned):
     378 cases remain assertion-transcribed only, including
     platform-gated cases (cfg target_os 8, unix 3, windows 3
     gates), 1 #[ignore], and the async/network/filesystem
     heavy remainder of the 88 tokio cases.  Snapshot-only
     render cases stay with the insta registries.
   - Version drift: oracle 0.164.0-alpha.9 vs source 52baeae
     differences are registered in COVERAGE.md and are not
     counted as true differences here.
   - ococ overlap: none (ococ has no codex doctor surface);
     registration only, no link.

   Semantics are input -> output/error 1:1; no upstream test
   code transcribed.  Negative probes are resident: every
   redaction case also pins a neighbouring preserved form. *)

open Codex_cli_parse

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let detailed_color : Doctor.human_output_options =
  { show_details = true; show_all = false; ascii = false; color_enabled = true }

let detailed_no_color : Doctor.human_output_options =
  { detailed_color with color_enabled = false }

let summary_color : Doctor.human_output_options =
  { show_details = false; show_all = false; ascii = false; color_enabled = true }

let redact = Doctor.redact_detail

let probes () =
  [
    ( "redact_detail_distinguishes_database_paths_from_field_labels",
      List.map redact
        [
          "C:\\doctor-secret-sqlite\\logs_2.sqlite database failed \
           integrity check";
          "C:/doctor-secret-sqlite/logs_2.sqlite database failed \
           integrity check";
          "/tmp/doctor-secret-sqlite/logs_2.sqlite database failed \
           integrity check";
          "log database: C:\\doctor-secret-sqlite\\logs_2.sqlite";
        ]
      = [
          "<redacted>";
          "<redacted>";
          "<redacted>";
          "log database: <redacted>";
        ]
      (* negative: a plain label without a path survives *)
      && redact "log database: ok" = "log database: ok" );
    ( "redact_detail_sanitizes_urls",
      redact
        "reachability failed: \
         https://user:pass@example.com/mcp?x=abc#frag (connect failed)"
      = "reachability failed: https://example.com/mcp (connect failed)"
      && redact "reachability failed: https://example.com/mcp (ok)"
         = "reachability failed: https://example.com/mcp (ok)" );
    ( "redact_detail_sanitizes_secret_url_path_segments",
      redact "reachability failed: https://example.com/mcp/abc123xyz"
      = "reachability failed: https://example.com/mcp/<redacted>"
      && redact "reachability failed: https://example.com/mcp"
         = "reachability failed: https://example.com/mcp" );
    ( "redact_detail_preserves_env_var_names",
      redact "auth env vars present: OPENAI_API_KEY, CODEX_API_KEY"
      = "auth env vars present: OPENAI_API_KEY, CODEX_API_KEY" );
    ( "redact_detail_preserves_missing_env_diagnostics",
      let prefixes = [ "env var"; "bearer token env var"; "header env var" ] in
      let cases =
        [
          ("DOCS_TOKEN", "DOCS_TOKEN");
          ("docs_token", "docs_token");
          ("", "<redacted>");
          ("TOKEN: SYNTHETIC_CREDENTIAL", "<redacted>");
          ("ASIAABCDEFGHIJKLMNOP", "<redacted>");
          ("eyJhbGciOiJIUzI1NiJ9.synthetic.signature", "<redacted>");
        ]
      in
      List.for_all
        (fun prefix ->
          List.for_all
            (fun (variable, expected) ->
              redact
                (Printf.sprintf "demo-server: %s %s is not set" prefix
                   variable)
              = Printf.sprintf "demo-server: %s %s is not set" prefix
                  expected)
            cases)
        prefixes
      && redact
           "demo: command not found (helper --token \
            SYNTHETIC_CREDENTIAL is not set)"
         = "demo: <redacted>"
      && redact "https://user:pass@example.com: env var DOCS_TOKEN is not set"
         = "https://example.com: env var DOCS_TOKEN is not set" );
    ( "redact_detail_preserves_secret_presence_booleans",
      redact "stored ChatGPT tokens: true" = "stored ChatGPT tokens: true"
      && redact "stored ChatGPT tokens: false"
         = "stored ChatGPT tokens: false"
      (* negative: an actual token value is not preserved *)
      && redact "stored ChatGPT tokens: sk-syntheticvalue"
         <> "stored ChatGPT tokens: sk-syntheticvalue" );
    ( "missing_env_diagnostics_in_json_and_text",
      let check =
        Doctor.with_details
          (Doctor.check ~id:"mcp.config" ~category:"mcp"
             ~status:Doctor.Warning ~summary:"missing inputs")
          [
            "demo: bearer token env var DOCS_TOKEN is not set";
            "DEMO: header env var DOCS_SECRET is not set";
            "stdio: env var DOCS_TOKEN is not set";
            "npm:@modelcontextprotocol/server-sequential.thinking: env \
             var DOCS_TOKEN is not set";
          ]
      in
      let json = Doctor.check_to_json check in
      contains json "\"demo\": \"bearer token env var DOCS_TOKEN is not set\""
      && contains json "\"DEMO\": \"header env var DOCS_SECRET is not set\""
      && contains json "\"stdio\": \"env var DOCS_TOKEN is not set\""
      && contains json "server-sequential.thinking"
      && contains
           (Doctor.render_human_report_opts detailed_no_color
              (Doctor.report_from_checks ~generated_at:"0s since unix epoch"
                 ~codex_version:"0.0.0" [ check ]))
           "DOCS_TOKEN is not set" );
    ( "detail_value_colors_inline_statuses_and_low_signal_values",
      let rendered =
        Doctor.style_detail_text detailed_color Doctor.D_ok
          "npm: no \xc2\xb7 commit unknown \xc2\xb7 integrity ok \xc2\xb7 \
           ~/code/codex/target/debug/codex \xc2\xb7 <redacted>"
      in
      contains rendered "npm: \x1b[38;5;240mno"
      && contains rendered "\x1b[38;5;240munknown"
      && contains rendered "\x1b[38;5;10mok"
      && contains rendered "\x1b[38;5;117m~/code/codex/target/debug/codex"
      && contains rendered "\x1b[38;5;244m"
      (* negative: no-colour rendering is the identity *)
      && Doctor.style_detail_text detailed_no_color Doctor.D_ok
           "npm: no"
         = "npm: no" );
    ( "update_note_emphasizes_available_version_and_dims_context",
      let rendered =
        Doctor.style_note_summary detailed_color
          {
            Doctor.note_status = Doctor.D_update;
            note_name = "updates";
            note_summary =
              "0.130.0 available (current 0.0.0, dismissed 0.128.0)";
          }
      in
      contains rendered "\x1b[38;5;220m0.130.0 available"
      && contains rendered "\x1b[2m(current 0.0.0, dismissed 0.128.0)" );
    ( "render_human_report_can_emit_color",
      let report =
        Doctor.report_from_checks ~generated_at:"0s since unix epoch"
          ~codex_version:"0.0.0"
          [
            Doctor.check ~id:"system.environment" ~category:"system"
              ~status:Doctor.Ok_status ~summary:"OS language en-US";
          ]
      in
      contains (Doctor.render_human_report_opts summary_color report) "\x1b["
      (* negative: colour disabled emits no escape *)
      && not
           (contains
              (Doctor.render_human_report_opts
                 { summary_color with color_enabled = false }
                 report)
              "\x1b[") );
    ( "copyable_items_use_check_status",
      let description =
        "/tmp/logs_2.sqlite, ~/goals_1.sqlite integrity check; try \
         --summary or `codex doctor`"
      in
      let details =
        "see ./logs, ../goals. C:\\logs, D:/goals. http://localhost:8080: \
         https://example.com; wss://example.com) and `/tmp/my \
         data/logs_2.sqlite`"
      in
      List.for_all
        (fun status ->
          let check =
            Doctor.with_details
              (Doctor.check ~id:"state.paths" ~category:"state" ~status
                 ~summary:description)
              [ "locations: " ^ details ]
          in
          let display = Doctor.display_status_of_check check in
          Doctor.style_description detailed_no_color display description
          = description
          && Doctor.style_detail_text detailed_no_color display details
             = details)
        [ Doctor.Ok_status; Doctor.Warning; Doctor.Fail ] );
  ]
