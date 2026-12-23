(* Cli adjacent-crate unit-test bodies (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36
   CST).

   Upstream sources (52baeae), transcribed 1:1 as data +
   decision functions; earlier rounds inventoried these
   files and test names only
   (codex_cli_adjacent_inventory) while transcribing the
   bodies under test (codex_cli_websocket_tunnel_auth,
   codex_cli_utils_options, codex_cli_execpolicy_bodies):
   - websocket-auth/src/auth_tests.rs (288 lines, 14)
   - tcp-tunnel/src/ssh_tests.rs (112, 3)
   - tcp-tunnel/src/transport_tests.rs (367, 6, one
     ignored linux real-ssh case)
   - tcp-tunnel/src/http2_tests.rs (282, 4)
   - tcp-tunnel/src/websocket_tests.rs (299, 5)
   - utils/cli/src/shared_options_tests.rs (30, 2)
   - utils/cli/src/override_usage_tests.rs (87, 4)
   - execpolicy/src/sandbox_migration_tests.rs (58, 1)
   Nothing here opens a socket or runs a peer; the
   H2/H3/WebSocket peer shapes are the differential
   loop's replay contract after the hard rule.

   Reuse: ococ lib/cli.ml / lib/json.ml / sqrequest
   checked -- opencode/Bun shapes, no codex tunnel/auth
   wording, nothing carried verbatim per lion criterion;
   copy-style reuse only, no link to ocaml_opencode_lib.
   In-library reuse: Codex_cli_websocket_tunnel_auth
   decision tables, Codex_cli_utils_options override
   semantics, Codex_cli_adjacent_inventory name table.
   Credential note: synthetic fixture tokens only, copied
   1:1 into code per the copy rule; values stay out of
   reports.  New-write share: 100%. *)

(* ---- websocket-auth/src/auth_tests.rs ---- *)

(* signed_token helper: HS256 JWT, URL_SAFE_NO_PAD
   segments, header {"alg":"HS256","typ":"JWT"},
   HMAC-SHA256 over header.claims. *)
let jwt_header_json = "{\"alg\":\"HS256\",\"typ\":\"JWT\"}"
let jwt_alg_none_header_json = "{\"alg\":\"none\",\"typ\":\"JWT\"}"
let jwt_segment_encoding = "URL_SAFE_NO_PAD"

(* detects_unauthenticated_non_loopback_listener rows:
   (addr, policy mode, expected). *)
let unauthenticated_listener_rows =
  [
    ("0.0.0.0:8765", "default", true);
    ("127.0.0.1:8765", "default", false);
    ("0.0.0.0:8765", "capability-token zero hash", false);
  ]

type ws_args_case = {
  wa_name : string;
  wa_ws_auth : string option;
  wa_token_file : string option;
  wa_token_sha256 : string option;
  wa_shared_secret_file : string option;
  wa_issuer : string option;
  wa_audience : string option;
  wa_outcome : string; (* ok | err substring *)
}

let ws_args_cases =
  [
    {
      wa_name = "capability_token_args_require_token_file_or_hash";
      wa_ws_auth = Some "capability-token";
      wa_token_file = None;
      wa_token_sha256 = None;
      wa_shared_secret_file = None;
      wa_issuer = None;
      wa_audience = None;
      (* error contains both flag names *)
      wa_outcome = "err:--ws-token-file+--ws-token-sha256";
    };
    {
      wa_name = "capability_token_args_accept_token_hash";
      wa_ws_auth = Some "capability-token";
      wa_token_file = None;
      wa_token_sha256 = Some "\"ab\" repeated 32";
      wa_shared_secret_file = None;
      wa_issuer = None;
      wa_audience = None;
      wa_outcome = "ok:token_sha256=[0xab;32]";
    };
    {
      wa_name = "capability_token_args_reject_multiple_token_sources";
      wa_ws_auth = Some "capability-token";
      wa_token_file = Some "/tmp/token";
      wa_token_sha256 = Some "\"ab\" repeated 32";
      wa_shared_secret_file = None;
      wa_issuer = None;
      wa_audience = None;
      wa_outcome = "err:mutually exclusive";
    };
    {
      wa_name = "capability_token_args_reject_malformed_token_hash";
      wa_ws_auth = Some "capability-token";
      wa_token_file = None;
      wa_token_sha256 = Some "not-a-sha256";
      wa_shared_secret_file = None;
      wa_issuer = None;
      wa_audience = None;
      wa_outcome = "err:64-character hex";
    };
    {
      wa_name = "signed_bearer_args_require_mode_when_mode_specific_flags_are_set";
      wa_ws_auth = None;
      wa_token_file = None;
      wa_token_sha256 = None;
      wa_shared_secret_file = Some "/tmp/secret";
      wa_issuer = None;
      wa_audience = None;
      wa_outcome = "err:websocket auth flags require";
    };
    {
      (* issuer trimmed, blank audience dropped, clock
         skew defaults to DEFAULT_MAX_CLOCK_SKEW_SECONDS *)
      wa_name = "signed_bearer_args_default_clock_skew_and_trim_optional_claims";
      wa_ws_auth = Some "signed-bearer-token";
      wa_token_file = None;
      wa_token_sha256 = None;
      wa_shared_secret_file = Some "/tmp/secret";
      wa_issuer = Some " issuer ";
      wa_audience = Some "   ";
      wa_outcome = "ok:issuer=issuer,audience=None,skew=default";
    };
  ]

(* capability_token_hash_policy_authorizes_matching_
   bearer_token: policy hash is sha256 of the fixture
   token; matching bearer authorizes, wrong bearer is
   401 UNAUTHORIZED.  Fixture values copied 1:1. *)
let capability_fixture_token = "super-secret-token"
let capability_wrong_token = "wrong-token"
let unauthorized_status = 401

type jwt_case = {
  jwt_name : string;
  jwt_claims : string; (* shape, exp relative to now *)
  jwt_issuer : string option;
  jwt_audience : string option;
  jwt_max_clock_skew_seconds : int;
  jwt_outcome : string;
}

let jwt_cases =
  [
    {
      (* tamper: ".eyJleHAi" replaced by ".eyJleHBi" *)
      jwt_name = "signed_bearer_token_verification_rejects_tampering";
      jwt_claims = "{\"exp\":now+60}";
      jwt_issuer = None;
      jwt_audience = None;
      jwt_max_clock_skew_seconds = 30;
      jwt_outcome = "err:401";
    };
    {
      jwt_name = "signed_bearer_token_verification_accepts_valid_token";
      jwt_claims = "{\"exp\":now+60,\"iss\":\"issuer\",\"aud\":\"audience\"}";
      jwt_issuer = Some "issuer";
      jwt_audience = Some "audience";
      jwt_max_clock_skew_seconds = 30;
      jwt_outcome = "ok";
    };
    {
      jwt_name = "signed_bearer_token_verification_accepts_multiple_audiences";
      jwt_claims =
        "{\"exp\":now+60,\"aud\":[\"other-audience\",\"audience\"]}";
      jwt_issuer = None;
      jwt_audience = Some "audience";
      jwt_max_clock_skew_seconds = 30;
      jwt_outcome = "ok";
    };
    {
      (* alg none, empty signature segment, 32-byte
         fixture secret *)
      jwt_name = "signed_bearer_token_verification_rejects_alg_none_tokens";
      jwt_claims = "{\"exp\":now+60}";
      jwt_issuer = None;
      jwt_audience = None;
      jwt_max_clock_skew_seconds = 30;
      jwt_outcome = "err:401";
    };
    {
      jwt_name = "signed_bearer_token_verification_rejects_missing_exp";
      jwt_claims = "{\"iss\":\"issuer\"}";
      jwt_issuer = None;
      jwt_audience = None;
      jwt_max_clock_skew_seconds = 30;
      jwt_outcome = "err:401";
    };
  ]

(* validate_signed_bearer_secret_rejects_short_secret:
   /tmp/secret with a 9-byte fixture -> InvalidInput,
   "must be at least 32 bytes". *)
let short_secret_case =
  ("/tmp/secret", "too-short", "InvalidInput", "must be at least 32 bytes")

let websocket_auth_test_names =
  [
    "detects_unauthenticated_non_loopback_listener";
    "capability_token_args_require_token_file_or_hash";
    "capability_token_args_accept_token_hash";
    "capability_token_args_reject_multiple_token_sources";
    "capability_token_args_reject_malformed_token_hash";
    "capability_token_hash_policy_authorizes_matching_bearer_token";
    "signed_bearer_args_require_mode_when_mode_specific_flags_are_set";
    "signed_bearer_args_default_clock_skew_and_trim_optional_claims";
    "signed_bearer_token_verification_rejects_tampering";
    "signed_bearer_token_verification_accepts_valid_token";
    "signed_bearer_token_verification_accepts_multiple_audiences";
    "signed_bearer_token_verification_rejects_alg_none_tokens";
    "signed_bearer_token_verification_rejects_missing_exp";
    "validate_signed_bearer_secret_rejects_short_secret";
  ]

(* ---- tcp-tunnel/src/ssh_tests.rs ---- *)

(* routes_oauth_and_legacy_without_ambiguous_authority.
   OAuth arm: CONNECT to the gateway authority with
   environment/port headers and a sensitive authorization
   header.  Legacy arm: bare target authority, no
   headers.  Ambiguous combinations fail clap parsing. *)
let ssh_oauth_argv =
  [ "tcp-tunnel"; "--environment-id"; "ccarenv_test"; "--port"; "2222" ]

let ssh_oauth_request =
  ( "CONNECT",
    "codex-portals.api.openai.com:443",
    [ ("x-portals-environment-id", "ccarenv_test");
      ("x-portals-port", "2222") ],
    "authorization sensitive" )

let ssh_legacy_argv =
  [ "tcp-tunnel"; "--token-file"; "/private/token"; "--target"; "10.0.0.1:22" ]

let ssh_legacy_destination = ("10.0.0.1:22", "headers empty")

let ssh_ambiguous_argv =
  [
    [ "tcp-tunnel"; "--target"; "10.0.0.1:22" ];
    [
      "tcp-tunnel"; "--environment-id"; "env"; "--target"; "10.0.0.1:22";
      "--token-file"; "/private/token";
    ];
  ]

(* rejects_bad_origin_and_route_before_loading_
   credentials: gateway validation precedes credential
   lookup (the lookup future panics if polled) and stdout
   stays empty.  Rows: (proxy url, environment id). *)
let ssh_bad_origin_rows =
  [
    ("PUBLIC_GATEWAY", "bad\r\nvalue");
    ("https://codex-portals.api.openai.com.attacker.net", "valid");
    ("https://codex-portals.api.openai.com:4443", "valid");
  ]

let ssh_credential_lookup_panic =
  "credential lookup before gateway validation"

(* rejects_invalid_credentials_and_sanitizes_peer_errors:
   oauth_bearer rejects each fixture; safe_tunnel_error
   strips peer text but keeps a Rejected status code. *)
let oauth_bearer_rejected_tokens =
  [ ""; "="; "private=secret"; "private\r\nvalue"; "private secret" ]

let safe_tunnel_error_rows =
  [
    ("peer supplied secret", "does not contain secret");
    ("Rejected(403)", "contains 403");
  ]

let ssh_test_names =
  [
    "routes_oauth_and_legacy_without_ambiguous_authority";
    "rejects_bad_origin_and_route_before_loading_credentials";
    "rejects_invalid_credentials_and_sanitizes_peer_errors";
  ]

(* ---- tcp-tunnel transport/http2/websocket peer cases ---- *)

(* Shared fixtures: tls_configs self-signed 127.0.0.1
   cert, ring provider, server ALPN [h3;h2], client
   ALPN [h2], roots = the generated cert only;
   target(address) authority pinned to 127.0.0.1:22;
   sockets() reserves one port for TCP+UDP with up to
   32 attempts, UDP nonblocking. *)
let tls_fixture_shape =
  [
    ("cert_sans", "[127.0.0.1]");
    ("provider", "rustls ring default");
    ("server_alpn", "[h3; h2]");
    ("client_alpn", "[h2]");
    ("client_roots", "generated cert only");
    ("target_authority", "127.0.0.1:22");
    ("socket_reserve_attempts", "32");
  ]

type tunnel_peer_case = {
  tp_name : string;
  tp_file : string;
  tp_mode : string; (* Auto | Connect | Websocket *)
  tp_timeout_secs : int option;
  tp_peer_shape : string;
  tp_outcome : string;
}

let tunnel_peer_cases =
  [
    {
      tp_name = "prefers_admitted_quic_without_opening_tcp";
      tp_file = "transport_tests.rs";
      tp_mode = "Auto";
      tp_timeout_secs = Some 5;
      tp_peer_shape =
        "H3 peer answers CONNECT; TCP listener must see no accept in 20ms";
      tp_outcome = "Tunnel::Http3";
    };
    {
      tp_name = "blocked_udp_uses_admitted_h2";
      tp_file = "transport_tests.rs";
      tp_mode = "Auto";
      tp_timeout_secs = None;
      tp_peer_shape = "UDP held unanswered; H2 peer answers CONNECT";
      tp_outcome = "Tunnel::Http2";
    };
    {
      tp_name = "quic_handshake_without_working_http3_does_not_defeat_h2";
      tp_file = "transport_tests.rs";
      tp_mode = "Auto";
      tp_timeout_secs = Some 3;
      tp_peer_shape =
        "QUIC accepts then never speaks H3; H2 peer answers CONNECT";
      tp_outcome = "Tunnel::Http2";
    };
    {
      tp_name = "admission_rejection_is_terminal";
      tp_file = "transport_tests.rs";
      tp_mode = "Auto";
      tp_timeout_secs = None;
      tp_peer_shape =
        "H3 peer rejects CONNECT 403; TCP must see no accept in 20ms";
      tp_outcome = "SetupError::Rejected(403)";
    };
    {
      tp_name = "setup_deadline_includes_connect_response";
      tp_file = "transport_tests.rs";
      tp_mode = "Auto";
      tp_timeout_secs = None;
      tp_peer_shape =
        "H3 and H2 peers accept CONNECT and never respond; outer budget \
         PROXY_CONNECT_TIMEOUT+2s";
      tp_outcome = "SetupError::Timeout";
    };
    {
      tp_name = "trusted_h2_requires_settings_and_certificate";
      tp_file = "http2_tests.rs";
      tp_mode = "Connect";
      tp_timeout_secs = Some 5;
      tp_peer_shape =
        "trusted cert connects; second arm server cert not in client roots";
      tp_outcome = "ok then err";
    };
    {
      tp_name = "forwards_interactive_data_and_rejects_before_upload";
      tp_file = "http2_tests.rs";
      tp_mode = "Connect";
      tp_timeout_secs = Some 15;
      tp_peer_shape =
        "status 200 and 403 arms; CONNECT authority/headers asserted; \
         192KiB upload byte 42, 192KiB download byte 81, kex prompt first";
      tp_outcome = "200 relays both ways; 403 Rejected before upload";
    };
    {
      tp_name = "reaches_third_address_while_two_tls_peers_stall";
      tp_file = "http2_tests.rs";
      tp_mode = "Connect";
      tp_timeout_secs = Some 2;
      tp_peer_shape = "first two addresses accept and stall; third serves H2";
      tp_outcome = "connected via third address";
    };
    {
      tp_name = "proxy_only_egress_keeps_gateway_credentials_inside_tls";
      tp_file = "http2_tests.rs";
      tp_mode = "Connect";
      tp_timeout_secs = Some 3;
      tp_peer_shape =
        "HTTP proxy CONNECT header <4096 bytes carries no authorization; \
         gateway inside TLS sees the bearer";
      tp_outcome = "admitted through proxy";
    };
    {
      tp_name =
        "blocked_h3_and_h2_fall_back_before_banner_and_preserve_half_close";
      tp_file = "websocket_tests.rs";
      tp_mode = "Auto";
      tp_timeout_secs = Some 5;
      tp_peer_shape =
        "H3 405, H2 403 with server Zscaler/6.2, then WS upgrade \
         /v1/tcp-tunnel portals-tcp-v1; banner, ping/pong, 256KiB cycle, \
         after-fin tail";
      tp_outcome = "websocket relay, half-close preserved";
    };
    {
      tp_name = "backend_eof_still_allows_upload";
      tp_file = "websocket_tests.rs";
      tp_mode = "Websocket";
      tp_timeout_secs = Some 5;
      tp_peer_shape =
        "empty binary frame (EOF) then ping; upload 256KiB still delivered; \
         close frame last";
      tp_outcome = "local read 0, upload intact";
    };
    {
      tp_name = "gateway_forbidden_does_not_retry";
      tp_file = "websocket_tests.rs";
      tp_mode = "Auto";
      tp_timeout_secs = None;
      tp_peer_shape = "H2 403 server envoy; no second accept in 100ms";
      tp_outcome = "SetupError::Rejected(403)";
    };
    {
      tp_name = "forced_websocket_verifies_tls_before_reading_credentials";
      tp_file = "websocket_tests.rs";
      tp_mode = "Websocket";
      tp_timeout_secs = None;
      tp_peer_shape =
        "untrusted cert, http/1.1 ALPN; credential future panics if polled";
      tp_outcome = "err before credentials";
    };
    {
      tp_name = "http1_only_upgrade_does_not_follow_redirects";
      tp_file = "websocket_tests.rs";
      tp_mode = "Auto";
      tp_timeout_secs = Some 4;
      tp_peer_shape =
        "GET /v1/tcp-tunnel answered 302 to wss redirect; no second accept \
         in 100ms";
      tp_outcome = "SetupError::UpgradeRejected(302)";
    };
  ]

(* CONNECT header assertions shared by the peer cases. *)
let tunnel_connect_headers =
  [
    ("x-portals-auth-mode", "oauth");
    ("x-portals-environment-id", "env_fixture / ccarenv_a");
    ("x-portals-port", "22");
    ("sec-websocket-protocol", "portals-tcp-v1");
  ]

let tunnel_payload_shapes =
  [
    ("interactive_upload", "192*1024 bytes of 42");
    ("interactive_download", "192*1024 bytes of 81");
    ("interactive_prompt", "kex");
    ("rejected_upload", "must not be forwarded");
    ("ws_banner", "SSH-2.0-test\r\n");
    ("ws_ping", "alive");
    ("ws_cycle_payload", "(0..=255) cycle, 256*1024 bytes");
    ("ws_tail", "after-fin");
    ("proxy_connect_response", "HTTP/1.1 200 Connection established\r\n\r\n");
  ]

(* real_ssh_delivery_over_http3: linux-only, ignored,
   multi_thread; env gate names only (values are the
   operator's fixture).  Two arms: wc -c over a
   1024*1024+17 byte upload expecting 1048593, and an
   early-exit remote expecting empty stdout; ssh argv
   pinned below with a 15s timeout wrapper. *)
let real_ssh_case =
  ( "real_ssh_delivery_over_http3",
    "linux, ignored: requires a local sshd fixture",
    [ "PORTALS_TEST_SSHD_PORT"; "PORTALS_TEST_KEY"; "PORTALS_TEST_PROXY";
      "USER" ],
    [ (false, "wc -c", 1048593); (true, "exit 0", 0) ] )

let real_ssh_argv_shape =
  [
    "timeout"; "15"; "ssh"; "-F"; "/dev/null"; "-T"; "-i"; "<key>"; "-o";
    "BatchMode=yes"; "-o"; "StrictHostKeyChecking=no"; "-o";
    "UserKnownHostsFile=/dev/null"; "-o"; "LogLevel=ERROR"; "-o";
    "ProxyCommand=python3 <proxy> <port>"; "<user>@localhost";
    "<remote command>";
  ]

let transport_test_names =
  [
    "prefers_admitted_quic_without_opening_tcp";
    "blocked_udp_uses_admitted_h2";
    "quic_handshake_without_working_http3_does_not_defeat_h2";
    "admission_rejection_is_terminal";
    "setup_deadline_includes_connect_response";
    "real_ssh_delivery_over_http3";
  ]

let http2_test_names =
  [
    "trusted_h2_requires_settings_and_certificate";
    "forwards_interactive_data_and_rejects_before_upload";
    "reaches_third_address_while_two_tls_peers_stall";
    "proxy_only_egress_keeps_gateway_credentials_inside_tls";
  ]

let websocket_test_names =
  [
    "blocked_h3_and_h2_fall_back_before_banner_and_preserve_half_close";
    "backend_eof_still_allows_upload";
    "gateway_forbidden_does_not_retry";
    "forced_websocket_verifies_tls_before_reading_credentials";
    "http1_only_upgrade_does_not_follow_redirects";
  ]

(* ---- utils/cli shared options + override usage ---- *)

(* Both worktree cases: inherit/apply sets worktree true
   and a later default root/subcommand never clears it. *)
let shared_options_cases =
  [
    ("inherits_worktree_from_root_without_clearing_subcommand_choice",
     "inherit_exec_root_options");
    ("applies_worktree_subcommand_override_without_clearing_root_choice",
     "apply_subcommand_overrides");
  ]

let worktree_merge ~current ~incoming = current || incoming

(* launch_counts_redact_dynamic_names_and_deduplicate_keys:
   raw overrides below; record(None,"resume","auto_start")
   emits one launch counter and per-key counters with
   dynamic segments masked, keys sorted; explicit_entries
   counts raw entries; record(Some false) emits nothing. *)
let override_usage_raw =
  [
    "model=private-model";
    "model=another-model";
    "mcp_servers.private-server.env.SECRET=<redacted>";
  ]

let override_usage_expected =
  (1, [ "mcp_servers._.env._"; "model" ], 3, "sole_daemon_exclusion=auto_start")

let override_opt_out_panic =
  "analytics opt-out must suppress all override metrics"

(* aliases_count_as_one_canonical_field: inline table and
   dotted key collapse to one canonical key, entries 2. *)
let override_alias_case =
  ( [ "agents={max_threads=4}";
      "agents.max_concurrent_threads_per_session=4" ],
    2,
    [ "agents.max_concurrent_threads_per_session" ] )

(* tui_migration_hint cases: personality alone -> None;
   migrating keys grouped in first-seen order with the
   log_dir path guidance appended; model alone -> the
   --model hint.  Hint strings verbatim. *)
let migration_hint_cases =
  [
    ([ "personality=pragmatic" ], None);
    ( [
        "personality=pragmatic";
        "agents={enabled=true}";
        "log_dir=private-path";
        "memories={use_memories=true,generate_memories=false}";
        "memories.use_memories=false";
      ],
      Some
        "-c/--config is deprecated for agents.enabled, \
         memories.use_memories, log_dir. Save defaults in config.toml. \
         Use an absolute path for log_dir. Relative paths start in the \
         folder containing config.toml." );
    ( [ "model=private-model"; "model=another-model" ],
      Some
        "-c/--config is deprecated for model. Use --model <MODEL> for new \
         conversations." );
  ]

let override_usage_test_names =
  [
    "launch_counts_redact_dynamic_names_and_deduplicate_keys";
    "aliases_count_as_one_canonical_field";
    "tui_migration_hint_groups_only_explicit_migrating_keys";
    "tui_model_hint_recommends_model_flag_for_new_conversations";
  ]

(* ---- execpolicy sandbox_migration_tests.rs ---- *)

(* removes_banned_allow_rules_once: banned prefixes below;
   allow rules for them are stripped case-insensitively
   (CMD.EXE /K, PWSH -EC, PwSh -F), prompt/deny and
   longer-prefix allow and network rules survive; marker
   file content "v1\n"; a second run is a no-op even
   after a banned allow rule is re-added. *)
let banned_prefixes =
  [ [ "cmd.exe"; "/k" ]; [ "git" ]; [ "pwsh"; "-ec" ]; [ "pwsh"; "-f" ] ]

let migration_policy_before =
  "prefix_rule(pattern=[\"git\"], decision=\"allow\")\n\
   prefix_rule(pattern=[\"git\"], decision=\"prompt\")\n\
   prefix_rule(pattern=[\"git\"], decision=\"deny\")\n\
   prefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\")\n\
   prefix_rule(pattern=[\"CMD.EXE\", \"/K\"], decision=\"allow\")\n\
   prefix_rule(pattern=[\"PWSH\", \"-EC\"], decision=\"allow\")\n\
   prefix_rule(pattern=[\"PwSh\", \"-F\"], decision=\"allow\")\n\
   network_rule(host=\"api.github.com\", protocol=\"https\", \
   decision=\"allow\")\n"

let migration_policy_after =
  "prefix_rule(pattern=[\"git\"], decision=\"prompt\")\n\
   prefix_rule(pattern=[\"git\"], decision=\"deny\")\n\
   prefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\")\n\
   network_rule(host=\"api.github.com\", protocol=\"https\", \
   decision=\"allow\")\n"

let migration_marker_content = "v1\n"
let migration_policy_path = "rules/default.rules"

let migration_second_run_policy =
  "prefix_rule(pattern=[\"git\"], decision=\"allow\")\n"

(* Decision rule the fixture pins: strip iff decision is
   allow and the pattern equals a banned prefix under
   ASCII case-insensitive comparison. *)
let migration_strips ~decision pattern =
  decision = "allow"
  && List.exists
       (fun banned ->
         List.length banned = List.length pattern
         && List.for_all2
              (fun a b ->
                String.lowercase_ascii a = String.lowercase_ascii b)
              banned pattern)
       banned_prefixes

let adjacent_unit_test_cases_check () =
  [
    ("14 websocket-auth tests", List.length websocket_auth_test_names = 14);
    ("3 ssh tests", List.length ssh_test_names = 3);
    ("6 transport tests", List.length transport_test_names = 6);
    ("4 http2 tests", List.length http2_test_names = 4);
    ("5 websocket tests", List.length websocket_test_names = 5);
    ("14 tunnel peer cases", List.length tunnel_peer_cases = 14);
    ( "worktree merge never clears",
      worktree_merge ~current:true ~incoming:false
      && worktree_merge ~current:false ~incoming:true );
    ( "migration strip rule",
      migration_strips ~decision:"allow" [ "CMD.EXE"; "/K" ]
      && not (migration_strips ~decision:"prompt" [ "git" ])
      && not (migration_strips ~decision:"allow" [ "git"; "status" ]) );
    ("6 ws args cases", List.length ws_args_cases = 6);
    ("5 jwt cases", List.length jwt_cases = 5);
  ]
