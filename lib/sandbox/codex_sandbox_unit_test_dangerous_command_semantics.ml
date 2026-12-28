(* Sandbox unit-test twelfth round: new surface beyond the
   network-proxy census (machine recount: network-proxy 426
   unique test names, the round-11 series count of 424 missed
   two config.rs credential-broker environment tests; both
   pinned here, absent-by-name 2 -> 0).  Plus shell-command
   command_safety, the dangerous-command classifier this track
   owns: is_dangerous_command.rs 7/7 and
   windows_dangerous_commands.rs 40/40 absent by name before
   this round, pinned by name semantic 1:1, and the last
   guardian-context absent name (audio_transcripts.rs 1).
   50 checks total.  Production bodies run: the guardian
   composition (exec + shell-literal + windows arm),
   Codex_mount_projection_policy.is_dangerous_command_windows,
   Codex_proxy_config_dial_policy configure/set broker,
   Codex_credential_broker_environment_semantics provider-key
   predicate and context capture, remote admissibility, and
   collect_audio_transcript.  Windows arms via decision input
   (C, platform_verified = false); the ambiguous-environment
   test is cfg(windows) upstream, the non-unicode test runs a
   real forked child with non-UTF-8 process environment bytes.
   bash.rs/parse_command.rs/powershell.rs test names stay the
   tools line's surface, registered not claimed; windows-
   sandbox-rs 128 absent by name stay platform blocked.
   Hook-trust marker probe resident round 5.  ococ: no
   dangerous-command classifier, no network proxy. *)
let platform_verified = false
let pinned_count = 50
let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("windows-sandbox-rs tests absent by name", 128,
     "blocked-platform");
    ("hook engine wiring to trust gate (main and sub paths)", 1,
     "registered-residual");
    ("sandbox -P profile wiring", 1, "registered-residual");
    ("approved-hosts decider/remote transport", 1,
     "registered-residual") ]
module D = Codex_dangerous_command
module G = Codex_guardian_denial_enforcement_semantics
module M = Codex_mount_projection_policy
module Cfg = Codex_proxy_config_dial_policy
module Env = Codex_credential_broker_environment_semantics
module Up = Codex_proxy_upstream_policy
module Hist = Codex_guardian_context_history_reviews_semantics
module T = Codex_guardian_transcript

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

(* ---- is_dangerous_command.rs (7) ---- *)

let check_rm_rf_is_dangerous () =
  G.dangerous_command_match [ "rm"; "-rf"; "/" ] = Some G.Forced_rm

let check_rm_f_is_dangerous () =
  G.dangerous_command_match [ "rm"; "-f"; "/" ] = Some G.Forced_rm

let check_forced_rm_variants_are_dangerous () =
  List.for_all
    (fun command ->
      G.dangerous_command_match command = Some G.Forced_rm)
    [ [ "/bin/rm"; "-fr"; "/tmp/example" ];
      [ "rm"; "-r"; "-f"; "/tmp/example" ];
      [ "rm"; "--force"; "/tmp/example" ];
      [ "rm"; "/tmp/example"; "-f" ];
      [ "sudo"; "rm"; "-rf"; "/tmp/example" ];
      [ "env"; "TARGET=/tmp/example"; "rm"; "-rf"; "/tmp/example" ] ]

let check_deeply_nested_command_wrappers_fail_closed () =
  let command depth =
    List.init depth (fun _ -> "env") @ [ "rm"; "-rf"; "/tmp/example" ]
  in
  G.dangerous_command_match
    (command D.max_dangerous_command_wrapper_depth)
  = Some G.Forced_rm
  && G.dangerous_command_match
       (command (D.max_dangerous_command_wrapper_depth + 1))
     = Some G.Other

let check_forced_rm_in_complex_shell_syntax_is_dangerous () =
  List.for_all
    (fun script ->
      G.dangerous_command_match [ "bash"; "-lc"; script ]
      = Some G.Forced_rm)
    [ "printf x | rm -rf /tmp/example";
      "if test -d /tmp/example; then rm --force /tmp/example; fi";
      "rm -rf \"$TARGET\" >/dev/null";
      "for target in /tmp/a /tmp/b; do rm -r -f \"$target\"; done";
      "echo \"$(rm -rf /tmp/example)\"";
      "bash -c 'rm -rf /tmp/example'";
      "trap 'rm -rf /tmp/example' EXIT";
      "for a in '-C5a25KeRr' '--' '--json' '--bogus'; do \
       HOME=$(mktemp -d) MDE_URL=http://127.0.0.1:1 MDE_TOKEN=x \
       node cli/mde.cjs ls \"$a\" >/tmp/mde-review-out \
       2>/tmp/mde-review-err; code=$?; printf '%s\\t%s\\t%s\\n' \
       \"$a\" \"$code\" \"$(tr '\\n' ' ' </tmp/mde-review-err)\"; \
       rm -rf \"$HOME\"; done" ]

let check_non_forced_or_non_literal_rm_is_not_dangerous () =
  List.for_all
    (fun command -> G.dangerous_command_match command = None)
    [ [ "rm"; "-r"; "/tmp/example" ];
      [ "rm"; "--"; "-f" ];
      [ "bash"; "-lc"; "echo 'rm -rf /tmp/example'" ];
      [ "bash"; "-lc"; "cmd=rm; $cmd -rf /tmp/example" ];
      [ "bash"; "-lc"; "if then rm -rf /tmp/example" ];
      [ "env"; "TARGET=/tmp/example"; "rm"; "-r"; "/tmp/example" ];
      [ "bash"; "-lc"; "trap 'echo rm -rf /tmp/example' EXIT" ] ]

let check_direct_powershell_words_return_other_match_on_windows () =
  let command = [ "Remove-Item"; "test"; "-Force" ] in
  (* upstream cfg!(windows) arm via decision input; host is
     Posix here, so the host arm must return None *)
  G.dangerous_powershell_words_match command G.Windows = Some G.Other
  && G.dangerous_powershell_words_match command D.host_platform = None

(* ---- windows_dangerous_commands.rs (40) ---- *)

(* Each entry asserts the upstream entry point and the guardian
   composition agree: dangerous = Other, benign = None. *)
let windows_cases =
  [ ("powershell_start_process_url_is_dangerous",
     [ "powershell"; "-NoLogo"; "-Command";
       "Start-Process 'https://example.com'" ], true);
    ("powershell_start_process_url_with_trailing_semicolon_is_dangerous",
     [ "powershell"; "-Command";
       "Start-Process('https://example.com');" ], true);
    ("powershell_start_process_local_is_not_flagged",
     [ "powershell"; "-Command"; "Start-Process notepad.exe" ], false);
    ("cmd_start_with_url_is_dangerous",
     [ "cmd"; "/c"; "start"; "https://example.com" ], true);
    ("msedge_with_url_is_dangerous",
     [ "msedge.exe"; "https://example.com" ], true);
    ("explorer_with_directory_is_not_flagged",
     [ "explorer.exe"; "." ], false);
    ("powershell_remove_item_force_is_dangerous",
     [ "powershell"; "-Command"; "Remove-Item test -Force" ], true);
    ("powershell_remove_item_recurse_force_is_dangerous",
     [ "powershell"; "-Command"; "Remove-Item test -Recurse -Force" ],
     true);
    ("powershell_ri_alias_force_is_dangerous",
     [ "pwsh"; "-Command"; "ri test -Force" ], true);
    ("powershell_remove_item_without_force_is_not_flagged",
     [ "powershell"; "-Command"; "Remove-Item test" ], false);
    ("cmd_del_force_is_dangerous",
     [ "cmd"; "/c"; "del"; "/f"; "test.txt" ], true);
    ("cmd_erase_force_is_dangerous",
     [ "cmd"; "/c"; "erase"; "/f"; "test.txt" ], true);
    ("cmd_del_without_force_is_not_flagged",
     [ "cmd"; "/c"; "del"; "test.txt" ], false);
    ("cmd_rd_recursive_is_dangerous",
     [ "cmd"; "/c"; "rd"; "/s"; "/q"; "test" ], true);
    ("cmd_rd_without_quiet_is_not_flagged",
     [ "cmd"; "/c"; "rd"; "/s"; "test" ], false);
    ("cmd_rmdir_recursive_is_dangerous",
     [ "cmd"; "/c"; "rmdir"; "/s"; "/q"; "test" ], true);
    ("powershell_remove_item_path_recurse_force_is_dangerous",
     [ "powershell"; "-Command";
       "Remove-Item -Path 'test' -Recurse -Force" ], true);
    ("powershell_remove_item_force_with_semicolon_is_dangerous",
     [ "powershell"; "-Command";
       "Remove-Item test -Force; Write-Host done" ], true);
    ("powershell_remove_item_force_inside_block_is_dangerous",
     [ "powershell"; "-Command";
       "if ($true) { Remove-Item test -Force}" ], true);
    ("powershell_remove_item_force_inside_brackets_is_dangerous",
     [ "powershell"; "-Command";
       "[void]( Remove-Item test -Force)]" ], true);
    ("cmd_del_path_containing_f_is_not_flagged",
     [ "cmd"; "/c"; "del"; "C:/foo/bar.txt" ], false);
    ("cmd_rd_path_containing_s_is_not_flagged",
     [ "cmd"; "/c"; "rd"; "C:/source" ], false);
    ("cmd_bypass_chained_del_is_dangerous",
     [ "cmd"; "/c"; "echo"; "hello"; "&"; "del"; "/f"; "file.txt" ],
     true);
    ("powershell_chained_no_space_is_dangerous",
     [ "powershell"; "-Command";
       "Write-Host hi;Remove-Item -Force C:\\tmp" ], true);
    ("powershell_comma_separated_is_dangerous",
     [ "powershell"; "-Command"; "del,-Force,C:\\foo" ], true);
    ("cmd_echo_del_is_not_dangerous",
     [ "cmd"; "/c"; "echo"; "del"; "/f" ], false);
    ("cmd_del_single_string_argument_is_dangerous",
     [ "cmd"; "/c"; "del /f file.txt" ], true);
    ("cmd_del_chained_single_string_argument_is_dangerous",
     [ "cmd"; "/c"; "echo hello & del /f file.txt" ], true);
    ("cmd_chained_no_space_del_is_dangerous",
     [ "cmd"; "/c"; "echo hi&del /f file.txt" ], true);
    ("cmd_chained_andand_no_space_del_is_dangerous",
     [ "cmd"; "/c"; "echo hi&&del /f file.txt" ], true);
    ("cmd_chained_oror_no_space_del_is_dangerous",
     [ "cmd"; "/c"; "echo hi||del /f file.txt" ], true);
    ("cmd_start_url_single_string_is_dangerous",
     [ "cmd"; "/c"; "start https://example.com" ], true);
    ("cmd_chained_no_space_rmdir_is_dangerous",
     [ "cmd"; "/c"; "echo hi&rmdir /s /q testdir" ], true);
    ("cmd_del_force_uppercase_flag_is_dangerous",
     [ "cmd"; "/c"; "DEL"; "/F"; "file.txt" ], true);
    ("cmdexe_r_del_force_is_dangerous",
     [ "cmd.exe"; "/r"; "del"; "/f"; "file.txt" ], true);
    ("cmd_start_quoted_url_single_string_is_dangerous",
     [ "cmd"; "/c"; "start \"https://example.com\"" ], true);
    ("cmd_start_title_then_url_is_dangerous",
     [ "cmd"; "/c"; "start \"\" https://example.com" ], true);
    ("powershell_rm_alias_force_is_dangerous",
     [ "powershell"; "-Command"; "rm test -Force" ], true);
    ("powershell_benign_force_separate_command_is_not_dangerous",
     [ "powershell"; "-Command";
       "Get-ChildItem -Force; Remove-Item test" ], false) ]

let check_powershell_start_process_mixed_case_urls_are_dangerous () =
  List.for_all
    (fun script ->
      M.is_dangerous_command_windows
        [ "powershell"; "-Command"; script ]
      && G.dangerous_command_match_for_platform
           [ "powershell"; "-Command"; script ] G.Windows
         = Some G.Other)
    [ "Start-Process('HTTP://example.com');";
      "Start-Process('hTtPs://example.com');" ]

let windows_checks =
  List.map
    (fun (name, command, expected) ->
      ( name,
        M.is_dangerous_command_windows command = expected
        && G.dangerous_command_match_for_platform command G.Windows
           = (if expected then Some G.Other else None) ))
    windows_cases
  @ [ ( "powershell_start_process_mixed_case_urls_are_dangerous",
        check_powershell_start_process_mixed_case_urls_are_dangerous ()
      ) ]

(* ---- network-proxy config.rs credential-broker environment (2) ---- *)

(* from_effective_config projection (remote_config.rs): the
   transported fields, refused when MITM/broker/hooks/CA would
   travel.  Harness shape only; admissibility is production. *)
let remote_projection (cfg : Cfg.proxy_config) =
  match
    Up.remote_config_admissible ~enabled:cfg.Cfg.cfg_enabled
      ~mitm:cfg.Cfg.cfg_mitm
      ~credential_broker:cfg.Cfg.cfg_credential_broker
      ~plaintext_credential_injection:
        cfg.Cfg.cfg_dangerously_allow_plaintext_credential_injection
      ~mitm_hook_count:(List.length cfg.Cfg.cfg_mitm_hooks)
      ~mitm_ca_present:(cfg.Cfg.cfg_mitm_ca <> None)
  with
  | Error _ as error -> error
  | Ok () ->
      Ok
        ( cfg.Cfg.cfg_enabled, cfg.Cfg.cfg_enable_socks5,
          cfg.Cfg.cfg_transparent_tcp, cfg.Cfg.cfg_enable_socks5_udp,
          cfg.Cfg.cfg_allow_upstream_proxy,
          Option.value cfg.Cfg.cfg_dangerously_allow_all_unix_sockets
            ~default:false,
          cfg.Cfg.cfg_mode, cfg.Cfg.cfg_domains,
          cfg.Cfg.cfg_review_domains, cfg.Cfg.cfg_unix_sockets,
          Cfg.allow_local_binding cfg )

let check_ambiguous_credential_environment_preserves_remote_proxy_support
    () =
  let config =
    { Cfg.default_proxy_config with Cfg.cfg_enabled = true }
  in
  let expected = remote_projection config in
  let brokered = Cfg.set_credential_broker_enabled config true in
  let environment =
    [ ("GH_HOST", "first.example"); ("gh_host", "second.example") ]
  in
  (* cfg(windows) upstream: conflicting case-insensitive provider
     keys disable brokerage, MITM it enabled is restored off, and
     the remote projection is exactly the pre-broker one *)
  let configured, warning, captured =
    Cfg.configure_credential_broker_environment ~windows:true
      ~is_provider_key:
        (Env.is_credential_broker_provider_env_key ~on_windows:true)
      brokered environment
  in
  let windows_arm =
    expected <> Error ""
    && remote_projection configured = expected
    && not configured.Cfg.cfg_credential_broker
    && not configured.Cfg.cfg_mitm
    && warning = Some Cfg.ambiguous_windows_warning
    && not captured
  in
  (* non-windows contrast: brokerage stays on and the remote
     projection is refused, never silently transported *)
  let posix_configured, posix_warning, posix_captured =
    Cfg.configure_credential_broker_environment ~windows:false
      ~is_provider_key:
        (Env.is_credential_broker_provider_env_key ~on_windows:false)
      brokered environment
  in
  windows_arm && posix_configured.Cfg.cfg_credential_broker
  && posix_warning = None && posix_captured
  && (match remote_projection posix_configured with
      | Error _ -> true
      | Ok _ -> false)

let check_credential_broker_context_accepts_non_unicode_environment () =
  (* Upstream re-execs itself with non-UTF-8 env key and values;
     here a real forked child carries the same bytes in its
     process environment.  std::env::var fails on the non-unicode
     GH_HOST, so capture must drop it, never retain the hint. *)
  flush stdout;
  match Unix.fork () with
  | 0 ->
      let ok =
        try
          Unix.putenv "CODEX_TEST_NON_UNICODE_BROKER_CONTEXT" "\xff";
          Unix.putenv "\xfe" "unrelated";
          Unix.putenv "GH_HOST" "\xff";
          let config =
            Cfg.set_credential_broker_enabled
              Cfg.default_proxy_config true
          in
          let configured, warning, captured =
            Cfg.configure_credential_broker_environment
              ~windows:false
              ~is_provider_key:
                (Env.is_credential_broker_provider_env_key
                   ~on_windows:false)
              config []
          in
          let context =
            if captured then
              Env.capture_context ~on_windows:false
                ~configured_url_prefix_keys:[] ~overrides:[]
                ~process_env:(fun key ->
                  try Some (Unix.getenv key) with Not_found -> None)
            else []
          in
          configured.Cfg.cfg_credential_broker && warning = None
          && captured
          && not (List.mem_assoc "GH_HOST" context)
        with _ -> false
      in
      Unix._exit (if ok then 0 else 1)
  | pid -> (
      match Unix.waitpid [] pid with
      | _, Unix.WEXITED 0 -> true
      | _ -> false)

(* ---- guardian-context audio_transcripts.rs (1) ---- *)

let check_tool_audio_budget_omissions_are_visible_and_silence_is_ignored
    () =
  let options = Hist.conversation_transcript_options_default in
  let omitted =
    Hist.collect_audio_transcript
      (Hist.Audio_tool_output { call_id = "recordings"; text = None })
      options
  in
  let omitted_ok =
    match omitted with
    | Some entry ->
        entry.T.kind
        = T.Kind_tool_audio_transcript
            "tool audio transcript (call \"recordings\")"
        && (match entry.T.content with
            | T.Content_text text ->
                contains_sub text "reached its transcript budget"
            | _ -> false)
    | None -> false
  in
  omitted_ok
  && Hist.collect_audio_transcript
       (Hist.Audio_tool_output
          { call_id = "recordings"; text = Some "" })
       options
     = None

let checks =
  [ ("rm_rf_is_dangerous", check_rm_rf_is_dangerous ());
    ("rm_f_is_dangerous", check_rm_f_is_dangerous ());
    ("forced_rm_variants_are_dangerous",
     check_forced_rm_variants_are_dangerous ());
    ("deeply_nested_command_wrappers_fail_closed",
     check_deeply_nested_command_wrappers_fail_closed ());
    ("forced_rm_in_complex_shell_syntax_is_dangerous",
     check_forced_rm_in_complex_shell_syntax_is_dangerous ());
    ("non_forced_or_non_literal_rm_is_not_dangerous",
     check_non_forced_or_non_literal_rm_is_not_dangerous ());
    ("direct_powershell_words_return_other_match_on_windows",
     check_direct_powershell_words_return_other_match_on_windows ()) ]
  @ windows_checks
  @ [ ( "ambiguous_credential_environment_preserves_remote_proxy_support",
        check_ambiguous_credential_environment_preserves_remote_proxy_support
          () );
      ( "credential_broker_context_accepts_non_unicode_environment",
        check_credential_broker_context_accepts_non_unicode_environment
          () );
      ( "tool_audio_budget_omissions_are_visible_and_silence_is_ignored",
        check_tool_audio_budget_omissions_are_visible_and_silence_is_ignored
          () ) ]
