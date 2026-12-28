(* Cli unit-test surface, twenty-first executable-pinning
   round (2026-12-27; upstream 52baeae).  Cli denominator
   447 closed 447/447 (round 14); adjacent utils/cli 28/28
   (round 15), websocket-auth 14/14 (round 18), execpolicy
   38/38 (rounds 19-20), separate calibers, never mixed.
   This round opens exec-server-cli adjacent unit tests
   (38: config 9, args 11, auth 12, credential 5,
   telemetry 1) and pins config_tests.rs +
   exec_server_args_tests.rs = 20 executably against the
   standalone ExecServerCli spec and the command/config
   decision bodies.  Expectations are upstream semantics
   1:1, assertions never loosened.  Lion classes: A pure
   parse/validate/host/JWT semantics; B reconcile gates
   over classified config/runtime inputs (config load and
   runtime setup bodies are other tracks'); C/D none.
   Skip count: 0. *)

open Codex_cli_parse

module W = Websocket_tunnel_auth

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

(* Deterministic env for the two env-backed flags. *)
let () =
  Unix.putenv "CODEX_EXEC_SERVER_EXIT_ON_STDIN_CLOSE" "false";
  Unix.putenv "CODEX_EXEC_SERVER_PROXY_PRIVATE_IPS_VIA_UPSTREAM" "false"

let parse_standalone argv =
  Clap.parse Spec.standalone_exec_server_command argv

let parsed_command argv =
  match parse_standalone argv with
  | Clap.Parsed m -> Some (W.exec_server_command_of_matches m, m)
  | _ -> None

(* clap ErrorKind classification from rendered error text *)
let error_kind argv =
  match parse_standalone argv with
  | Clap.Error msg ->
      if contains msg "the following required arguments were not provided"
      then Some "MissingRequiredArgument"
      else if contains msg "cannot be used with" then
        Some "ArgumentConflict"
      else if contains msg "invalid value" then Some "InvalidValue"
      else Some ("other:" ^ msg)
  | _ -> None

let remote_args =
  [ "--remote"; "https://registry.example.com"; "--environment-id"; "env-1" ]

(* independent base64url-no-pad encode for JWT fixtures *)
let b64url s =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
  in
  let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then (
      let a = Char.code s.[i] in
      let b = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      if i + 1 < n then
        Buffer.add_char buf alphabet.[((b land 15) lsl 2) lor (c lsr 6)];
      if i + 2 < n then Buffer.add_char buf alphabet.[c land 63];
      go (i + 3))
  in
  go 0;
  Buffer.contents buf

let jwt_of_payload payload =
  b64url "{\"alg\":\"HS256\",\"typ\":\"JWT\"}"
  ^ "." ^ b64url payload ^ "." ^ b64url "signature"

let account_token =
  jwt_of_payload
    "{\"https://api.openai.com/auth\":{\"chatgpt_account_id\":\"alderaan\"}}"

let probes () =
  let cases = ref [] in
  let add name ok = cases := (name, ok) :: !cases in
  (* ---- config_tests.rs ---- *)
  (* executor_reconcile_ignores_trusted_project_settings:
     startup sees trusted project (or cli override);
     executor reconcile ignores project, follows home
     (or cli override) *)
  List.iter
    (fun (enabled, cli_override) ->
      let startup =
        W.reconcile_plugins_enabled ~home:enabled ~project:(not enabled)
          ~cli_override ~executor:false
      in
      let executor_plugins =
        W.reconcile_plugins_enabled ~home:enabled ~project:(not enabled)
          ~cli_override ~executor:true
      in
      let reconcile_some =
        W.executor_plugin_config_enabled
          {
            W.eri_has_project_layer = true;
            eri_account_config_load_ok = true;
            eri_plugins_enabled = executor_plugins;
            eri_config_server_applied_ok = true;
            eri_runtime_setup_ok = true;
          }
      in
      add
        (Printf.sprintf
           "reconcile ignores trusted project home=%b override=%s" enabled
           (match cli_override with
           | Some v -> string_of_bool v
           | None -> "none"))
        (startup = Option.value cli_override ~default:(not enabled)
        && reconcile_some = Option.value cli_override ~default:enabled))
    [ (true, None); (false, None); (false, Some true) ];
  add "reconcile project rebuild failure disables, no downgrade"
    (not
       (W.executor_plugin_config_enabled
          {
            W.eri_has_project_layer = true;
            eri_account_config_load_ok = false;
            eri_plugins_enabled = true;
            eri_config_server_applied_ok = true;
            eri_runtime_setup_ok = true;
          }));
  add "reconcile no project layer ignores rebuild result"
    (W.executor_plugin_config_enabled
       {
         W.eri_has_project_layer = false;
         eri_account_config_load_ok = false;
         eri_plugins_enabled = true;
         eri_config_server_applied_ok = true;
         eri_runtime_setup_ok = true;
       });
  (* executor_reconcile_requires_runtime_setup_for_both_
     assertion_modes: dual_header and assertion_only both
     reconcile with runtime setup; unusable installation_id
     (runtime setup failure) disables both *)
  List.iter
    (fun mode ->
      let base =
        {
          W.eri_has_project_layer = false;
          eri_account_config_load_ok = true;
          eri_plugins_enabled = true;
          eri_config_server_applied_ok = true;
          eri_runtime_setup_ok = true;
        }
      in
      add
        ("reconcile requires runtime setup " ^ mode)
        (W.executor_plugin_config_enabled base
        && not
             (W.executor_plugin_config_enabled
                { base with eri_runtime_setup_ok = false })))
    [ "dual_header"; "assertion_only" ];
  (* executor_reconcile_waits_for_required_managed_
     configuration *)
  add "reconcile waits for required managed configuration"
    (W.executor_plugin_config_enabled
       {
         W.eri_has_project_layer = false;
         eri_account_config_load_ok = true;
         eri_plugins_enabled = true;
         eri_config_server_applied_ok = true;
         eri_runtime_setup_ok = true;
       }
    && not
         (W.executor_plugin_config_enabled
            {
              W.eri_has_project_layer = false;
              eri_account_config_load_ok = true;
              eri_plugins_enabled = true;
              eri_config_server_applied_ok = false;
              eri_runtime_setup_ok = true;
            }));
  add "reconcile plugins disabled is none even if all else ok"
    (not
       (W.executor_plugin_config_enabled
          {
            W.eri_has_project_layer = false;
            eri_account_config_load_ok = true;
            eri_plugins_enabled = false;
            eri_config_server_applied_ok = true;
            eri_runtime_setup_ok = true;
          }));
  (* exec_server_remote_auth_accepts_api_key_auth +
     mode neighbours *)
  add "remote auth accepts api key auth"
    (W.is_supported_remote_auth_mode W.Auth_api_key);
  add "remote auth accepts chatgpt modes"
    (W.is_supported_remote_auth_mode W.Auth_chatgpt
    && W.is_supported_remote_auth_mode W.Auth_chatgpt_auth_tokens
    && W.is_supported_remote_auth_mode W.Auth_personal_access_token);
  add "remote auth rejects agent identity and bedrock modes"
    (not (W.is_supported_remote_auth_mode W.Auth_agent_identity)
    && not (W.is_supported_remote_auth_mode W.Auth_headers)
    && not (W.is_supported_remote_auth_mode W.Auth_bedrock_api_key)
    && not (W.is_supported_remote_auth_mode W.Auth_bedrock_access_keys));
  (* exec_server_remote_api_key_auth_accepts_https_openai_
     domains / accepts_http_loopback / rejects_http_openai_
     domain / rejects_suffix_spoof *)
  let host_ok url = W.validate_api_key_remote_host_url url = Ok () in
  let restricted_msg =
    "remote exec-server API-key authentication is restricted to HTTPS \
     openai.com and openai.org hosts and subdomains or loopback hosts"
  in
  let host_err url = W.validate_api_key_remote_host_url url = Error restricted_msg in
  List.iter
    (fun url -> add ("api key host accepts " ^ url) (host_ok url))
    [
      "https://openai.com/api";
      "https://service.openai.com/api";
      "https://openai.org/api";
      "https://service.openai.org/api";
      "http://localhost:8098/api";
      "http://127.0.0.1:8098/api";
      "http://[::1]:8098/api";
    ];
  List.iter
    (fun url -> add ("api key host rejects " ^ url) (host_err url))
    [
      "http://service.openai.com/api";
      "http://service.openai.org/api";
      "https://service.openai.org.evil.example/api";
    ];
  (* host neighbours: case, userinfo, ports, spoofs,
     loopback spellings, schemes *)
  List.iter
    (fun url -> add ("api key host neighbour accepts " ^ url) (host_ok url))
    [
      "https://SERVICE.OpenAI.COM/api";
      "HTTPS://openai.com/api";
      "https://user:pass@service.openai.com:8443/api";
      "https://evil.example@service.openai.com/api";
      "http://LOCALHOST/api";
      "http://127.0.0.2/api";
      "http://127.1/api";
      "http://0x7f.1/api";
      "http://[0:0:0:0:0:0:0:1]/api";
      "https://localhost/api";
      "https://127.0.0.1/api";
    ];
  List.iter
    (fun url -> add ("api key host neighbour rejects " ^ url) (host_err url))
    [
      "https://openai.com.evil.example/api";
      "https://notopenai.com/api";
      "https://service.openai.com@evil.example/api";
      "http://sub.localhost/api";
      "http://0.0.0.0/api";
      "http://[::]/api";
      "http://[fe80::1]/api";
      "ftp://openai.com/api";
      "ws://openai.com/api";
      "https://chatgpt.com/api";
      "https://openai.com./api";
      "https://service.openai.com./api";
    ];
  add "api key host invalid url wording"
    (match W.validate_api_key_remote_host_url "not a url" with
    | Error msg ->
        contains msg "invalid remote exec-server registration URL: "
    | Ok () -> false);
  add "api key host missing host wording"
    (W.validate_api_key_remote_host_url "foo:openai.com"
    = Error "remote exec-server registration URL must include a host");
  add "api key host invalid port wording"
    (W.validate_api_key_remote_host_url "https://openai.com:99999/api"
    = Error
        "invalid remote exec-server registration URL: invalid port number");
  add "api key host invalid ipv4 wording"
    (W.validate_api_key_remote_host_url "http://127.0.0.256/api"
    = Error
        "invalid remote exec-server registration URL: invalid IPv4 address");
  (* stdin_chatgpt_account_must_match_the_token_claim *)
  let stdin_ok line account =
    match W.chatgpt_auth_from_line line account with
    | Ok auth -> Some auth.W.csa_account_id
    | Error _ -> None
  in
  add "stdin account from claim when no flag"
    (stdin_ok (account_token ^ "\n") None = Some "alderaan");
  add "stdin account matching flag accepted"
    (stdin_ok (account_token ^ "\n") (Some "alderaan") = Some "alderaan");
  add "stdin account mismatch rejected exact wording"
    (W.chatgpt_auth_from_line (account_token ^ "\n") (Some "endor")
    = Error "--chatgpt-account-id does not match the token");
  add "stdin empty claims token rejected without account"
    (match W.chatgpt_auth_from_line "e30.e30.c2ln\n" None with
    | Error _ -> true
    | Ok _ -> false);
  add "stdin token without newline rejected"
    (W.chatgpt_auth_from_line account_token None
    = Error
        "expected a bounded, newline-terminated ChatGPT access token");
  (* stdin neighbours *)
  add "stdin crlf line accepted"
    (stdin_ok (account_token ^ "\r\n") None = Some "alderaan");
  add "stdin no-claim token with flag gets unknown plan"
    (match
       W.chatgpt_auth_from_line
         (jwt_of_payload "{}" ^ "\n")
         (Some "alderaan")
     with
    | Ok auth ->
        auth.W.csa_account_id = "alderaan"
        && auth.W.csa_plan_override = Some "unknown"
    | Error _ -> false);
  add "stdin claimed token has no plan override"
    (match W.chatgpt_auth_from_line (account_token ^ "\n") None with
    | Ok auth -> auth.W.csa_plan_override = None
    | Error _ -> false);
  add "stdin empty line invalid token"
    (W.chatgpt_auth_from_line "\n" None
    = Error "invalid ChatGPT access token");
  add "stdin space in token invalid"
    (W.chatgpt_auth_from_line "abc def.ghi.jkl\n" None
    = Error "invalid ChatGPT access token");
  add "stdin two-segment token invalid"
    (W.chatgpt_auth_from_line "e30.e30\n" None
    = Error "invalid ChatGPT access token");
  add "stdin fourth segment ignored upstream"
    (stdin_ok (account_token ^ ".extra\n") None = Some "alderaan");
  add "stdin non-string account claim invalid"
    (W.chatgpt_auth_from_line
       (jwt_of_payload
          "{\"https://api.openai.com/auth\":{\"chatgpt_account_id\":42}}"
       ^ "\n")
       None
    = Error "invalid ChatGPT access token");
  add "stdin duplicate auth claim invalid"
    (W.chatgpt_auth_from_line
       (jwt_of_payload
          "{\"https://api.openai.com/auth\":{},\"https://api.openai.com/auth\":{}}"
       ^ "\n")
       None
    = Error "invalid ChatGPT access token");
  add "stdin supplied account with space invalid account id"
    (W.chatgpt_auth_from_line (jwt_of_payload "{}" ^ "\n") (Some "a b")
    = Error "invalid ChatGPT account ID");
  add "stdin no claim no flag wording"
    (W.chatgpt_auth_from_line (jwt_of_payload "{}" ^ "\n") None
    = Error "token has no ChatGPT account ID; supply --chatgpt-account-id");
  (* ---- exec_server_args_tests.rs ---- *)
  (* exec_server_defaults_preserve_local_and_noise_modes *)
  List.iteri
    (fun i argv ->
      add
        (Printf.sprintf "defaults preserve local/noise row %d" i)
        (match parsed_command argv with
        | Some (cmd, _) ->
            cmd.W.esc_remote_transport = W.Noise_transport
            && not cmd.W.esc_aws_sigv4
            && not cmd.W.esc_executor_credential_stdin
            && W.validate_remote_transport cmd = Ok ()
        | None -> false))
    [
      [];
      [ "--listen"; "stdio" ];
      remote_args;
      remote_args
      @ [ "--remote-transport"; "noise"; "--use-agent-identity-auth" ];
    ];
  add "defaults aws service and concurrent requests"
    (match parsed_command [] with
    | Some (cmd, _) ->
        cmd.W.esc_aws_service = "execute-api"
        && cmd.W.esc_concurrent_requests = 32
        && cmd.W.esc_linux_sandbox_pid_namespace = "isolate"
    | None -> false);
  (* remote_forwarder_skips_cloud_config *)
  add "remote forwarder skips cloud config"
    (match
       parsed_command
         ([ "forward"; "--connect"; "ws://localhost:8765" ] @ remote_args)
     with
    | Some (cmd, _) ->
        not (W.should_load_cloud_config cmd)
        && (match
              W.validate_remote_transport
                { cmd with esc_chatgpt_token_stdin = true }
            with
           | Error _ -> true
           | Ok () -> false)
    | None -> false);
  add "cloud config load matrix"
    (let base =
       {
         W.exec_server_command_default with
         esc_remote = Some "https://registry.example.com";
       }
     in
     W.should_load_cloud_config base
     && not
          (W.should_load_cloud_config
             { base with esc_executor_credential_stdin = true })
     && not
          (W.should_load_cloud_config
             { base with esc_registration_bearer_stdin = true })
     && not (W.should_load_cloud_config { base with esc_aws_sigv4 = true })
     && not
          (W.should_load_cloud_config
             { base with esc_use_agent_identity_auth = true })
     && not
          (W.should_load_cloud_config
             { W.exec_server_command_default with esc_remote = None }));
  (* exec_server_parses_direct_aws_options *)
  List.iteri
    (fun i (options, expected) ->
      add
        (Printf.sprintf "parses direct aws options row %d" i)
        (match
           parsed_command
             (remote_args
             @ [ "--remote-transport"; "direct"; "--aws-sigv4" ]
             @ options)
         with
        | Some (cmd, _) ->
            cmd.W.esc_remote = Some "https://registry.example.com"
            && cmd.W.esc_environment_id = Some "env-1"
            && cmd.W.esc_remote_transport = W.Direct_transport
            && not (W.should_load_cloud_config cmd)
            && cmd.W.esc_aws_sigv4
            && ( cmd.W.esc_aws_profile,
                 cmd.W.esc_aws_region,
                 cmd.W.esc_aws_service )
               = expected
            && W.validate_remote_transport cmd = Ok ()
        | None -> false))
    [
      ([], (None, None, "execute-api"));
      ( [
          "--aws-profile";
          "development";
          "--aws-region";
          "us-west-2";
          "--aws-service";
          "bedrock-mantle";
        ],
        (Some "development", Some "us-west-2", "bedrock-mantle") );
    ];
  (* exec_server_parses_executor_credential_options *)
  List.iteri
    (fun i options ->
      add
        (Printf.sprintf "parses executor credential options row %d" i)
        (match parsed_command (remote_args @ options) with
        | Some (cmd, _) ->
            cmd.W.esc_executor_credential_stdin
            && W.validate_remote_transport cmd = Ok ()
        | None -> false))
    [
      [ "--executor-credential-stdin" ];
      [ "--executor-credential-stdin"; "--exit-on-stdin-close" ];
    ];
  (* exec_server_rejects_missing_or_conflicting_remote_
     options *)
  List.iteri
    (fun i (options, kind) ->
      add
        (Printf.sprintf "rejects missing/conflicting row %d %s" i kind)
        (error_kind (remote_args @ options) = Some kind))
    [
      ([ "--remote-transport"; "direct" ], "MissingRequiredArgument");
      ([ "--aws-profile"; "development" ], "MissingRequiredArgument");
      ([ "--aws-region"; "us-west-2" ], "MissingRequiredArgument");
      ([ "--aws-service"; "execute-api" ], "MissingRequiredArgument");
      ( [
          "--remote-transport";
          "direct";
          "--aws-sigv4";
          "--use-agent-identity-auth";
        ],
        "ArgumentConflict" );
      ( [ "--executor-credential-stdin"; "--use-agent-identity-auth" ],
        "ArgumentConflict" );
      ( [ "--executor-credential-stdin"; "--registration-bearer-stdin" ],
        "ArgumentConflict" );
      ( [ "--chatgpt-token-stdin"; "--executor-credential-stdin" ],
        "ArgumentConflict" );
      ( [ "--chatgpt-token-stdin"; "--registration-bearer-stdin" ],
        "ArgumentConflict" );
      ( [
          "--executor-credential-stdin";
          "--remote-transport";
          "direct";
          "--aws-sigv4";
        ],
        "ArgumentConflict" );
      ([ "--remote-transport"; "unsupported" ], "InvalidValue");
    ];
  (* exec_server_transport_and_aws_options_require_
     registration_arguments *)
  List.iteri
    (fun i options ->
      add
        (Printf.sprintf "transport/aws require registration row %d" i)
        (error_kind options = Some "MissingRequiredArgument"))
    [
      [ "--remote-transport"; "noise" ];
      [ "--remote-transport"; "direct"; "--aws-sigv4" ];
      [ "--aws-sigv4" ];
      [ "--executor-credential-stdin" ];
      [
        "--remote";
        "https://registry.example.com";
        "--remote-transport";
        "direct";
        "--aws-sigv4";
      ];
    ];
  (* exec_server_sigv4_does_not_enable_aws_auth_for_noise:
     validation runs before startup/credential loading *)
  List.iteri
    (fun i options ->
      add
        (Printf.sprintf "sigv4 does not enable aws auth for noise %d" i)
        (match
           parsed_command (remote_args @ [ "--aws-sigv4" ] @ options)
         with
        | Some (cmd, _) ->
            W.validate_remote_transport cmd
            = Error "--aws-sigv4 requires --remote-transport direct"
        | None -> false))
    [ []; [ "--remote-transport"; "noise" ] ];
  add "direct without sigv4 rejected at validate seam"
    (W.validate_remote_transport
       {
         W.exec_server_command_default with
         esc_remote = Some "https://registry.example.com";
         esc_remote_transport = W.Direct_transport;
       }
    = Error "--remote-transport direct requires --aws-sigv4");
  add "registration plus credential pair rechecked in validate"
    (W.validate_remote_transport
       {
         W.exec_server_command_default with
         esc_registration_bearer_stdin = true;
         esc_executor_credential_stdin = true;
       }
    = Error
        "--registration-bearer-stdin cannot be used with \
         --executor-credential-stdin");
  (* exec_server_direct_forwarding_remains_rejected *)
  add "direct forwarding remains rejected"
    (match
       parsed_command
         ([
            "forward";
            "--connect";
            "ws://127.0.0.1:8765";
          ]
         @ remote_args
         @ [
             "--remote-transport";
             "direct";
             "--aws-sigv4";
             "--aws-profile";
             "development";
             "--aws-region";
             "us-west-2";
             "--aws-service";
             "bedrock-mantle";
           ])
     with
    | Some (cmd, _) ->
        ( cmd.W.esc_remote_transport,
          cmd.W.esc_aws_sigv4,
          cmd.W.esc_aws_profile,
          cmd.W.esc_aws_region,
          cmd.W.esc_aws_service )
        = ( W.Direct_transport,
            true,
            Some "development",
            Some "us-west-2",
            "bedrock-mantle" )
        && W.validate_remote_transport cmd
           = Error "direct exec-server transport does not support forwarding"
    | None -> false);
  (* exec_server_forward_parses_shared_remote_options *)
  add "forward parses shared remote options"
    (match
       parsed_command
         [
           "forward";
           "--connect";
           "ws://127.0.0.1:8765";
           "--remote";
           "https://example.openai.com";
           "--environment-id";
           "env-1";
           "--name";
           "forwarded";
           "--strict-config";
           "--use-agent-identity-auth";
         ]
     with
    | Some (cmd, _) ->
        cmd.W.esc_forward_connect = Some "ws://127.0.0.1:8765"
        && cmd.W.esc_remote = Some "https://example.openai.com"
        && cmd.W.esc_environment_id = Some "env-1"
        && cmd.W.esc_name = Some "forwarded"
        && cmd.W.esc_strict_config
        && cmd.W.esc_use_agent_identity_auth
    | None -> false);
  (* clap global-flag quirk (oracle-pinned earlier):
     globals supplied before forward live on the parent
     matcher and do not satisfy forward requirements;
     validate_remote_transport rechecks the conflict pair
     for the same reason *)
  add "forward globals before subcommand do not satisfy requires"
    (error_kind
       (remote_args
       @ [ "forward"; "--connect"; "ws://127.0.0.1:8765" ])
    = Some "MissingRequiredArgument");
  add "standalone config overrides flatten parses"
    (match
       parsed_command [ "-c"; "features.plugins=true"; "--listen"; "stdio" ]
     with
    | Some (_, m) ->
        Clap.get_all m "raw_overrides" = [ "features.plugins=true" ]
    | None -> false);
  (* standalone_help_documents_executor_options *)
  let help =
    Clap.render_help ~width:80 ~long:true
      ~hide_env_values:
        [ "exit_on_stdin_close"; "proxy_private_ips_via_upstream" ]
      Spec.standalone_exec_server_command
  in
  let trim_end_lines text =
    String.concat "\n"
      (List.map
         (fun line ->
           let n = ref (String.length line) in
           while
             !n > 0
             && (line.[!n - 1] = ' ' || line.[!n - 1] = '\t'
                 || line.[!n - 1] = '\r')
           do
             decr n
           done;
           String.sub line 0 !n)
         (String.split_on_char '\n' text))
  in
  let expected_help =
  "[EXPERIMENTAL] Run the standalone exec-server service\n"
  ^ "\n"
  ^ "Usage: codex-exec-server [OPTIONS] [COMMAND]\n"
  ^ "\n"
  ^ "Commands:\n"
  ^ "  forward  Register an existing WebSocket exec-server as a remote environment\n"
  ^ "  help     Print this message or the help of the given subcommand(s)\n"
  ^ "\n"
  ^ "Options:\n"
  ^ "  -c, --config <key=value>\n"
  ^ "          Deprecated. Override a legacy configuration key.\n"
  ^ "\n"
  ^ "          Prefer a dedicated flag or set the key in `config.toml`. Use dotted\n"
  ^ "          paths for nested keys. Values are parsed as TOML or, if parsing fails,\n"
  ^ "          as literal strings.\n"
  ^ "\n"
  ^ "      --strict-config\n"
  ^ "          Error out when config.toml contains fields that are not recognized by\n"
  ^ "          this version of Codex\n"
  ^ "\n"
  ^ "      --linux-sandbox-pid-namespace <MODE>\n"
  ^ "          Linux PID namespace: isolate (default) or inherit. Inherit allows\n"
  ^ "          signals to other same-UID processes; enable only when provisioning a\n"
  ^ "          dedicated environment\n"
  ^ "\n"
  ^ "          [default: isolate]\n"
  ^ "\n"
  ^ "      --linux-sandbox-transparent-tcp\n"
  ^ "          Route managed Linux sandbox TCP through the SOCKS proxy\n"
  ^ "\n"
  ^ "      --tcp-upstream-proxy <HOST:PORT>\n"
  ^ "          Require this HTTP CONNECT proxy for raw TCP from the managed SOCKS\n"
  ^ "          listener\n"
  ^ "\n"
  ^ "      --proxy-private-ips-via-upstream\n"
  ^ "          Allow permitted private IP destinations to use the configured upstream\n"
  ^ "          proxy. If no valid upstream proxy applies to the request protocol,\n"
  ^ "          connect directly. Loopback stays local. This flag does not require\n"
  ^ "          upstream routing\n"
  ^ "\n"
  ^ "          [env: CODEX_EXEC_SERVER_PROXY_PRIVATE_IPS_VIA_UPSTREAM]\n"
  ^ "\n"
  ^ "      --concurrent-requests <COUNT>\n"
  ^ "          Concurrent requests per connection. Use 1 for sequential processing\n"
  ^ "\n"
  ^ "          [default: 32]\n"
  ^ "\n"
  ^ "      --listen <URL>\n"
  ^ "          Transport endpoint URL. Supported values: `ws://IP:PORT` (default),\n"
  ^ "          `stdio`, `stdio://`, `stdio-mux`\n"
  ^ "\n"
  ^ "      --ws-auth <MODE>\n"
  ^ "          Authentication mode for incoming WebSocket connections\n"
  ^ "\n"
  ^ "          [possible values: capability-token, signed-bearer-token]\n"
  ^ "\n"
  ^ "      --ws-token-file <PATH>\n"
  ^ "          Absolute path to the capability-token file\n"
  ^ "\n"
  ^ "      --ws-token-sha256 <HEX>\n"
  ^ "          Hex-encoded SHA-256 digest of the capability token\n"
  ^ "\n"
  ^ "      --ws-shared-secret-file <PATH>\n"
  ^ "          Absolute path to the shared secret file for signed JWT bearer tokens\n"
  ^ "\n"
  ^ "      --ws-issuer <ISSUER>\n"
  ^ "          Expected issuer for signed JWT bearer tokens\n"
  ^ "\n"
  ^ "      --ws-audience <AUDIENCE>\n"
  ^ "          Expected audience for signed JWT bearer tokens\n"
  ^ "\n"
  ^ "      --ws-max-clock-skew-seconds <SECONDS>\n"
  ^ "          Maximum clock skew when validating signed JWT bearer tokens\n"
  ^ "\n"
  ^ "      --remote <URL>\n"
  ^ "          Register this exec-server as a remote environment using the given base\n"
  ^ "          URL\n"
  ^ "\n"
  ^ "      --remote-transport <REMOTE_TRANSPORT>\n"
  ^ "          Transport used for the remote executor connection\n"
  ^ "\n"
  ^ "          [default: noise]\n"
  ^ "          [possible values: noise, direct]\n"
  ^ "\n"
  ^ "      --environment-id <ID>\n"
  ^ "          Environment id to attach to when registering remotely\n"
  ^ "\n"
  ^ "      --name <NAME>\n"
  ^ "          Human-readable environment name\n"
  ^ "\n"
  ^ "      --use-agent-identity-auth\n"
  ^ "          Use Agent Identity auth from CODEX_ACCESS_TOKEN for remote\n"
  ^ "          registration\n"
  ^ "\n"
  ^ "      --registration-bearer-stdin\n"
  ^ "          Read one registration bearer from stdin\n"
  ^ "\n"
  ^ "      --executor-credential-stdin\n"
  ^ "          Read rotating executor credentials from stdin; exit when the pipe\n"
  ^ "          closes\n"
  ^ "\n"
  ^ "      --chatgpt-token-stdin\n"
  ^ "          Read a ChatGPT access token from stdin for HTTPS registration\n"
  ^ "\n"
  ^ "      --chatgpt-account-id <ID>\n"
  ^ "          ChatGPT account ID. Must match the token's account claim when present\n"
  ^ "\n"
  ^ "      --aws-sigv4\n"
  ^ "          Sign Direct registration and WebSocket handshake requests with AWS\n"
  ^ "          SigV4\n"
  ^ "\n"
  ^ "      --aws-profile <PROFILE>\n"
  ^ "          AWS profile used for SigV4 authentication\n"
  ^ "\n"
  ^ "      --aws-region <REGION>\n"
  ^ "          AWS signing region. Uses the SDK region chain when omitted\n"
  ^ "\n"
  ^ "      --aws-service <SERVICE>\n"
  ^ "          AWS signing service\n"
  ^ "\n"
  ^ "          [default: execute-api]\n"
  ^ "\n"
  ^ "      --exit-on-stdin-close\n"
  ^ "          Exit when the parent-owned standard-input pipe closes\n"
  ^ "\n"
  ^ "          [env: CODEX_EXEC_SERVER_EXIT_ON_STDIN_CLOSE]\n"
  ^ "\n"
  ^ "  -h, --help\n"
  ^ "          Print help (see a summary with '-h')\n"
  ^ "\n"
  ^ "  -V, --version\n"
  ^ "          Print version"
  in
  add "standalone help documents executor options exact snapshot"
    (trim_end_lines (String.trim help) = expected_help);
  (* inbound_noise_requires_registered_noise_transport *)
  add "inbound noise listener accepted with remote noise"
    (match
       parsed_command (remote_args @ [ "--listen"; "ws://0.0.0.0:9001" ])
     with
    | Some (cmd, _) ->
        cmd.W.esc_listen = Some "ws://0.0.0.0:9001"
        && W.validate_remote_transport cmd = Ok ()
    | None -> false);
  add "inbound listener rejected with direct transport"
    (match
       parsed_command
         (remote_args
         @ [
             "--remote-transport";
             "direct";
             "--aws-sigv4";
             "--listen";
             "ws://0.0.0.0:9001";
           ])
     with
    | Some (cmd, _) -> (
        match W.validate_remote_transport cmd with
        | Error _ -> true
        | Ok () -> false)
    | None -> false);
  (* listen neighbours *)
  let listen_case listen forward =
    W.validate_remote_transport
      {
        W.exec_server_command_default with
        esc_remote = Some "https://registry.example.com";
        esc_listen = Some listen;
        esc_forward_connect = forward;
      }
  in
  add "remote listen hostname rejected"
    (listen_case "ws://localhost:9001" None
    = Error
        "remote --listen requires ws://IP:PORT, Noise transport, and no \
         forward");
  add "remote listen ipv6 accepted"
    (listen_case "ws://[::1]:9001" None = Ok ());
  add "remote listen stdio rejected with remote"
    (match listen_case "stdio" None with Error _ -> true | Ok () -> false);
  add "remote listen rejected with forward"
    (match listen_case "ws://0.0.0.0:9001" (Some "ws://127.0.0.1:8765") with
    | Error _ -> true
    | Ok () -> false);
  add "local listen unrestricted by remote rule"
    (W.validate_remote_transport
       {
         W.exec_server_command_default with
         esc_listen = Some "stdio";
       }
    = Ok ());
  add "socket addr leading zero octet rejected"
    (not (W.socket_addr_valid "010.0.0.1:9001")
    && W.socket_addr_valid "0.0.0.0:9001"
    && W.socket_addr_valid "[fe80::1%3]:9001"
    && not (W.socket_addr_valid "[::ffff:1.2.3.256]:9001")
    && not (W.socket_addr_valid "1.2.3.4:65536"));
  List.rev !cases
