(* Upstream unit-test surface, sixteenth round (tools
   line): core/src/tools/runtimes/mod_tests.rs (27 of 35
   named cases, 28 expansions) and the inline
   prepare_powershell_command_tests in runtimes/mod.rs
   (8 named cases, 13 expansions) truly run semantic 1:1
   against the production bodies in
   codex_core_tools_sandbox_runtime_semantics.ml
   (Runtimes) and codex_network_proxy_env.ml (new this
   round: PROXY_ENV_KEYS / CUSTOM_CA_ENV_KEYS /
   strip_managed_proxy_env / brokered marker key
   derivation, previously caller seams).  Rewritten shell
   commands are really executed, as upstream does.
   Assertions are upstream-verbatim; a failure means the
   production body deviates, not the assertion.  The one
   fixture adaptation: CODEX_VERSION carries a literal
   test value instead of env!("CARGO_PKG_VERSION"), set
   and asserted identically.  Blocked (frozen, not
   fake-pinned): capture_reports_proxy_setup_errors_for_
   the_requested_environment, explicit_escalation_
   prepares_exec_without_managed_network,
   snapshot_wrapper_preserves_readonly_dummy_credentials
   and snapshot_wrapper_replays_dummy_and_preserves_
   unbrokered_credentials (live NetworkProxy / sandbox
   attempt stack), capture_preserves_the_proxy_
   environment_bound_by_build_exec_request and the three
   maybe_wrap_shell_lc_with_snapshot_*_git_ssh_command
   cases (cfg macos).  Lion classification is registered
   in DIFFERENTIAL_SCAN_VERDICTS.md. *)

module S = Codex_tools.Codex_core_tools_sandbox_runtime_semantics
module R = S.Runtimes
module Proxy_env = Codex_tools.Codex_network_proxy_env
module Snapshot = Codex_tools.Codex_shell_snapshot_body

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let contains haystack needle =
  let nlen = String.length needle in
  let hlen = String.length haystack in
  let rec go i =
    i + nlen <= hlen && (String.sub haystack i nlen = needle || go (i + 1))
  in
  nlen = 0 || go 0

let ends_with s suffix =
  let slen = String.length s in
  let xlen = String.length suffix in
  slen >= xlen && String.sub s (slen - xlen) xlen = suffix

(* ---- temp snapshot fixtures ---- *)

let counter = ref 0

let temp_dir () =
  incr counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-ut16-tools-%d-%d" (Unix.getpid ()) !counter)
  in
  Unix.mkdir dir 0o700;
  dir

let write_snapshot dir contents =
  let path = Filename.concat dir "snapshot.sh" in
  let oc = open_out path in
  output_string oc contents;
  close_out oc;
  path

let snapshot_in contents =
  let dir = temp_dir () in
  (dir, write_snapshot dir contents)

(* ---- process running with a controlled environment ---- *)

type output = { status : int option; stdout : string; stderr : string }

let read_file path =
  let ic = open_in path in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_channel buf ic 4096
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

(* Inherited environment minus every key these cases
   manipulate, so a proxy/codex variable in the outer
   environment cannot leak into a case. *)
let scrubbed_keys =
  Proxy_env.proxy_env_keys ~windows:false
  @ Proxy_env.custom_ca_env_keys
  @ [
      "GIT_SSH_COMMAND";
      "CODEX_SESSION_ID";
      "CODEX_THREAD_ID";
      "CODEX_TOOL_CALL_ID";
      "CODEX_VERSION";
      "CODEX_PERMISSION_PROFILE";
      "CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS";
      "CODEX_PLUGIN_METRICS_OUTPUT";
      "TEST_ENV_SNAPSHOT";
      "SNAPSHOT_ONLY";
      "OPENAI_API_KEY";
      "CODEX_TEST_UNSET_OVERRIDE";
      "BASH_ENV";
      "ENV";
      "ZDOTDIR";
    ]

let base_env =
  Unix.environment ()
  |> Array.to_list
  |> List.filter_map (fun entry ->
         match String.index_opt entry '=' with
         | Some i ->
             let key = String.sub entry 0 i in
             if List.mem key scrubbed_keys then None
             else
               Some
                 ( key,
                   String.sub entry (i + 1)
                     (String.length entry - i - 1) )
         | None -> None)

let run ?(sets = []) ?(removes = []) command =
  let env =
    base_env
    |> List.filter (fun (key, _) ->
           (not (List.mem_assoc key sets)) && not (List.mem key removes))
    |> fun env -> env @ sets
  in
  let dir = temp_dir () in
  let out_path = Filename.concat dir "stdout" in
  let err_path = Filename.concat dir "stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_CREAT ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_CREAT ] 0o600 in
  let null_fd = Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0 in
  let env_array =
    env |> List.map (fun (k, v) -> k ^ "=" ^ v) |> Array.of_list
  in
  let pid =
    Unix.create_process_env (List.hd command) (Array.of_list command)
      env_array null_fd out_fd err_fd
  in
  Unix.close out_fd;
  Unix.close err_fd;
  Unix.close null_fd;
  let _, status = Unix.waitpid [] pid in
  let status =
    match status with
    | Unix.WEXITED code -> Some code
    | Unix.WSIGNALED _ | Unix.WSTOPPED _ -> None
  in
  { status; stdout = read_file out_path; stderr = read_file err_path }

let wrap ?(explicit_env_overrides = []) ?(env = [])
    ?(prepends = R.runtime_path_prepends_default) ~shell_type ~shell_path
    snapshot command =
  R.maybe_wrap_shell_lc_with_snapshot ~windows:false
    ~snapshot_exists:Sys.file_exists
    ~brokered_credential_env_keys:(fun _ -> [])
    command ~session_shell_type:shell_type ~session_shell_path:shell_path
    (Some snapshot) ~explicit_env_overrides env prepends

let env_get env key = List.assoc_opt key env

(* ---- explicit escalation env (mod_tests.rs) ---- *)

let escalated env =
  R.exec_env_for_sandbox_permissions ~windows:false ~macos:false
    ~managed_ca_dir:None env R.Require_escalated

(* explicit_escalation_preserves_user_ca_env *)
let () =
  let env =
    escalated
      [
        (Proxy_env.proxy_active_env_key, "1");
        ("SSL_CERT_FILE", "/tmp/custom-ca.pem");
      ]
  in
  check "explicit escalation preserves user CA env"
    (env_get env "SSL_CERT_FILE" = Some "/tmp/custom-ca.pem")

(* explicit_escalation_keeps_user_proxy_env_without_codex_marker *)
let () =
  let env =
    escalated
      [ ("HTTP_PROXY", "http://user.proxy:8080"); ("CUSTOM_ENV", "kept") ]
  in
  check "explicit escalation keeps user proxy env without codex marker"
    (env_get env "HTTP_PROXY" = Some "http://user.proxy:8080"
    && env_get env "CUSTOM_ENV" = Some "kept")

(* ---- RuntimePathPrepends (mod_tests.rs) ---- *)

(* runtime_path_prepends_records_runtime_path_prepend *)
let () =
  let prepends, env =
    R.runtime_path_prepends_prepend R.runtime_path_prepends_default
      [ ("PATH", "/usr/bin:/bin") ] "/package/codex-path"
  in
  check "runtime path prepends records runtime path prepend"
    (env_get env "PATH" = Some "/package/codex-path:/usr/bin:/bin"
    && prepends.R.entries = [ "/package/codex-path" ])

(* runtime_path_prepends_drops_empty_path_entries *)
let () =
  let prepends, env =
    R.runtime_path_prepends_prepend R.runtime_path_prepends_default
      [ ("PATH", ":/usr/bin:/package/codex-path::/bin:") ]
      "/package/codex-path"
  in
  check "runtime path prepends drops empty path entries"
    (env_get env "PATH" = Some "/package/codex-path:/usr/bin:/bin"
    && prepends.R.entries = [ "/package/codex-path" ])

(* runtime_path_prepends_ignores_empty_path_entry *)
let () =
  let prepends, env =
    R.runtime_path_prepends_prepend R.runtime_path_prepends_default
      [ ("PATH", "/usr/bin:/bin") ] ""
  in
  check "runtime path prepends ignores empty path entry"
    (env_get env "PATH" = Some "/usr/bin:/bin"
    && prepends = R.runtime_path_prepends_default)

(* ---- maybe_wrap bootstrap shapes (mod_tests.rs) ---- *)

let bootstrap_case name shell_type shell_path command expected0 expected_exec =
  let _, snapshot = snapshot_in "# Snapshot file\n" in
  let rewritten =
    wrap ~shell_type ~shell_path snapshot command
  in
  check name
    (List.nth rewritten 0 = expected0
    && List.nth rewritten 1 = "-c"
    && contains (List.nth rewritten 2) "if . '"
    && contains (List.nth rewritten 2) expected_exec)

(* maybe_wrap_shell_lc_with_snapshot_bootstraps_in_user_shell *)
let () =
  bootstrap_case "maybe_wrap bootstraps in user shell" R.Zsh "/bin/zsh"
    [ "/bin/bash"; "-lc"; "echo hello" ] "/bin/zsh"
    "exec '/bin/bash' -c 'echo hello'"

(* maybe_wrap_shell_lc_with_snapshot_uses_bash_bootstrap_shell *)
let () =
  bootstrap_case "maybe_wrap uses bash bootstrap shell" R.Bash "/bin/bash"
    [ "/bin/zsh"; "-lc"; "echo hello" ] "/bin/bash"
    "exec '/bin/zsh' -c 'echo hello'"

(* maybe_wrap_shell_lc_with_snapshot_uses_sh_bootstrap_shell *)
let () =
  bootstrap_case "maybe_wrap uses sh bootstrap shell" R.Sh "/bin/sh"
    [ "/bin/bash"; "-lc"; "echo hello" ] "/bin/sh"
    "exec '/bin/bash' -c 'echo hello'"

(* maybe_wrap_shell_lc_with_snapshot_escapes_single_quotes *)
let () =
  let _, snapshot = snapshot_in "# Snapshot file\n" in
  let rewritten =
    wrap ~shell_type:R.Zsh ~shell_path:"/bin/zsh" snapshot
      [ "/bin/bash"; "-lc"; "echo 'hello'" ]
  in
  check "maybe_wrap escapes single quotes"
    (contains (List.nth rewritten 2)
       "exec '/bin/bash' -c 'echo '\"'\"'hello'\"'\"''")

(* maybe_wrap_shell_lc_with_snapshot_preserves_trailing_args *)
let () =
  let _, snapshot = snapshot_in "# Snapshot file\n" in
  let rewritten =
    wrap ~shell_type:R.Zsh ~shell_path:"/bin/zsh" snapshot
      [
        "/bin/bash";
        "-lc";
        "printf '%s %s' \"$0\" \"$1\"";
        "arg0";
        "arg1";
      ]
  in
  check "maybe_wrap preserves trailing args"
    (contains (List.nth rewritten 2)
       "exec '/bin/bash' -c 'printf '\"'\"'%s %s'\"'\"' \"$0\" \"$1\"' 'arg0' 'arg1'")

(* maybe_wrap_shell_lc_with_snapshot_reuses_brokered_session_zsh *)
let () =
  let _, snapshot = snapshot_in "# Snapshot file\n" in
  let copy_key =
    Snapshot.snapshot_brokered_value_env_prefix ^ "OPENAI_API_KEY"
  in
  let env =
    [
      (Proxy_env.credential_broker_active_env_key, "1");
      (copy_key, "dummy-openai-key");
    ]
  in
  List.iter
    (fun (flag, expected_flag) ->
      let command =
        [
          "/bin/zsh";
          flag;
          "printf '%s %s' \"$0\" \"$1\"";
          "arg0";
          "arg1";
        ]
      in
      let rewritten =
        wrap ~env ~shell_type:R.Zsh ~shell_path:"/bin/zsh" snapshot command
      in
      check
        ("maybe_wrap reuses brokered session zsh " ^ flag)
        (List.nth rewritten 0 = "/bin/zsh"
        && List.nth rewritten 1 = expected_flag
        && contains (List.nth rewritten 2)
             (Printf.sprintf "if . '%s' >/dev/null 2>&1; then :; fi"
                (R.shell_single_quote snapshot))
        && ends_with (List.nth rewritten 2) (List.nth command 2)
        && contains (List.nth rewritten 2)
             (Printf.sprintf "unset %s || exit 1" copy_key)
        && not (contains (List.nth rewritten 2) "exec '/bin/zsh'")
        && List.filteri (fun i _ -> i >= 3) rewritten
           = [ "arg0"; "arg1" ]))
    [ ("-c", "-fc"); ("-lc", "-lfc") ]

(* ---- maybe_wrap executed restores (mod_tests.rs) ---- *)

(* maybe_wrap_shell_lc_with_snapshot_restores_explicit_override_precedence *)
let () =
  let _, snapshot =
    snapshot_in
      "# Snapshot file\nexport TEST_ENV_SNAPSHOT=global\nexport SNAPSHOT_ONLY=from_snapshot\n"
  in
  let rewritten =
    wrap
      ~explicit_env_overrides:[ ("TEST_ENV_SNAPSHOT", "worktree") ]
      ~env:[ ("TEST_ENV_SNAPSHOT", "worktree") ]
      ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
      [
        "/bin/bash";
        "-lc";
        "printf '%s|%s' \"$TEST_ENV_SNAPSHOT\" \"${SNAPSHOT_ONLY-unset}\"";
      ]
  in
  let output = run ~sets:[ ("TEST_ENV_SNAPSHOT", "worktree") ] rewritten in
  check "maybe_wrap restores explicit override precedence"
    (output.status = Some 0 && output.stdout = "worktree|from_snapshot")

(* maybe_wrap_shell_lc_with_snapshot_restores_codex_metadata_from_env *)
let () =
  let _, snapshot =
    snapshot_in
      "# Snapshot file\nexport CODEX_THREAD_ID='parent-thread'\nexport CODEX_TOOL_CALL_ID='parent-call'\nexport CODEX_VERSION='old-version'\n"
  in
  let env =
    [
      ("CODEX_THREAD_ID", "nested-thread");
      ("CODEX_TOOL_CALL_ID", "nested-call");
      ("CODEX_VERSION", "test-version");
    ]
  in
  let rewritten =
    wrap ~env ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
      [
        "/bin/bash";
        "-lc";
        "printf '%s|%s|%s' \"$CODEX_THREAD_ID\" \"$CODEX_TOOL_CALL_ID\" \"$CODEX_VERSION\"";
      ]
  in
  let output = run ~sets:env rewritten in
  check "maybe_wrap restores codex metadata from env"
    (output.status = Some 0
    && output.stdout = "nested-thread|nested-call|test-version")

(* maybe_wrap_shell_lc_with_snapshot_restores_permission_profile_from_env *)
let () =
  let _, snapshot =
    snapshot_in
      "# Snapshot file\nexport CODEX_PERMISSION_PROFILE='parent-profile'\n"
  in
  let rewritten =
    wrap
      ~env:[ ("CODEX_PERMISSION_PROFILE", "current-profile") ]
      ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
      [ "/bin/bash"; "-lc"; "printenv CODEX_PERMISSION_PROFILE" ]
  in
  let output =
    run ~sets:[ ("CODEX_PERMISSION_PROFILE", "current-profile") ] rewritten
  in
  check "maybe_wrap restores permission profile from env"
    (output.status = Some 0 && output.stdout = "current-profile\n")

(* maybe_wrap_shell_lc_with_snapshot_unsets_absent_metadata (2 expansions) *)
let () =
  List.iter
    (fun key ->
      let _, snapshot =
        snapshot_in
          (Printf.sprintf "# Snapshot file\nexport %s='stale-value'\n" key)
      in
      let rewritten =
        wrap ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
          [ "/bin/bash"; "-lc"; "printenv " ^ key ]
      in
      let output = run ~removes:[ key ] rewritten in
      check
        ("maybe_wrap unsets absent metadata " ^ key)
        (output.status = Some 1 && output.stdout = ""))
    [ "CODEX_PERMISSION_PROFILE"; "CODEX_TOOL_CALL_ID" ]

(* maybe_wrap_shell_lc_with_snapshot_restores_apply_patch_rollout_state *)
let () =
  let _, snapshot =
    snapshot_in
      "# Snapshot file\nexport CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS='stale'\n"
  in
  let command =
    [
      "/bin/bash";
      "-lc";
      "printenv CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS";
    ]
  in
  let rewritten =
    wrap
      ~env:[ ("CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS", "1") ]
      ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot command
  in
  let output =
    run ~sets:[ ("CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS", "1") ] rewritten
  in
  check "maybe_wrap restores apply patch rollout state present"
    (output.status = Some 0 && output.stdout = "1\n");
  let rewritten =
    wrap ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot command
  in
  let output =
    run ~removes:[ "CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS" ] rewritten
  in
  check "maybe_wrap restores apply patch rollout state absent"
    (output.status = Some 1 && output.stdout = "")

(* maybe_wrap_shell_lc_with_snapshot_restores_reserved_metrics_output_env *)
let () =
  let _, snapshot =
    snapshot_in
      "# Snapshot file\nexport CODEX_PLUGIN_METRICS_OUTPUT='/stale/path'\n"
  in
  List.iter
    (fun (live_value, expected) ->
      let env =
        match live_value with
        | Some value -> [ ("CODEX_PLUGIN_METRICS_OUTPUT", value) ]
        | None -> []
      in
      let rewritten =
        wrap ~env ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
          [
            "/bin/bash";
            "-lc";
            "printf '%s' \"${CODEX_PLUGIN_METRICS_OUTPUT-unset}\"";
          ]
      in
      let output =
        match live_value with
        | Some value ->
            run ~sets:[ ("CODEX_PLUGIN_METRICS_OUTPUT", value) ] rewritten
        | None -> run ~removes:[ "CODEX_PLUGIN_METRICS_OUTPUT" ] rewritten
      in
      check
        ("maybe_wrap restores reserved metrics output env " ^ expected)
        (output.status = Some 0 && output.stdout = expected))
    [ (None, "unset"); (Some "/private/path", "/private/path") ]

(* maybe_wrap_shell_lc_with_snapshot_restores_proxy_env_from_process_env *)
let () =
  let _, snapshot =
    snapshot_in
      "# Snapshot file\nexport PIP_PROXY='http://127.0.0.1:8080'\nexport HTTP_PROXY='http://127.0.0.1:8080'\nexport http_proxy='http://127.0.0.1:8080'\nexport GIT_SSH_COMMAND='ssh -o ProxyCommand=stale'\n"
  in
  let rewritten =
    wrap ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
      [
        "/bin/bash";
        "-lc";
        "printf '%s\\n%s\\n%s\\n%s' \"$PIP_PROXY\" \"$HTTP_PROXY\" \"$http_proxy\" \"$GIT_SSH_COMMAND\"";
      ]
  in
  let output =
    run
      ~sets:
        [
          (Proxy_env.proxy_active_env_key, "1");
          ("PIP_PROXY", "http://127.0.0.1:4321");
          ("HTTP_PROXY", "http://127.0.0.1:4321");
          ("http_proxy", "http://127.0.0.1:4321");
          ("GIT_SSH_COMMAND", "ssh -o ProxyCommand=fresh");
        ]
      rewritten
  in
  check "maybe_wrap restores proxy env from process env"
    (output.status = Some 0
    && output.stdout
       = "http://127.0.0.1:4321\nhttp://127.0.0.1:4321\nhttp://127.0.0.1:4321\nssh -o ProxyCommand=stale")

(* maybe_wrap_shell_lc_with_snapshot_keeps_user_proxy_env_when_proxy_inactive *)
let () =
  let _, snapshot =
    snapshot_in "# Snapshot file\nexport HTTP_PROXY='http://user.proxy:8080'\n"
  in
  let rewritten =
    wrap ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
      [ "/bin/bash"; "-lc"; "printf '%s' \"$HTTP_PROXY\"" ]
  in
  let output =
    run ~removes:(Proxy_env.proxy_env_keys ~windows:false) rewritten
  in
  check "maybe_wrap keeps user proxy env when proxy inactive"
    (output.status = Some 0 && output.stdout = "http://user.proxy:8080")

(* maybe_wrap_shell_lc_with_snapshot_restores_live_env_when_snapshot_proxy_active *)
let () =
  let _, snapshot =
    snapshot_in
      (Printf.sprintf
         "# Snapshot file\nexport %s='1'\nexport PIP_PROXY='http://127.0.0.1:8080'\nexport HTTP_PROXY='http://127.0.0.1:8080'\n"
         Proxy_env.proxy_active_env_key)
  in
  let rewritten =
    wrap
      ~env:[ ("HTTP_PROXY", "http://user.proxy:8080") ]
      ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
      [
        "/bin/bash";
        "-lc";
        Printf.sprintf
          "if [ \"${PIP_PROXY+x}\" = x ]; then printf 'pip:%%s\\n' \"$PIP_PROXY\"; else printf 'pip:unset\\n'; fi; printf 'http:%%s\\n' \"$HTTP_PROXY\"; if [ \"${%s+x}\" = x ]; then printf 'active:%%s' \"$%s\"; else printf 'active:unset'; fi"
          Proxy_env.proxy_active_env_key Proxy_env.proxy_active_env_key;
      ]
  in
  let output =
    run
      ~sets:[ ("HTTP_PROXY", "http://user.proxy:8080") ]
      ~removes:[ "PIP_PROXY"; Proxy_env.proxy_active_env_key ]
      rewritten
  in
  check "maybe_wrap restores live env when snapshot proxy active"
    (output.status = Some 0
    && output.stdout = "pip:unset\nhttp:http://user.proxy:8080\nactive:unset")

(* maybe_wrap_shell_lc_with_snapshot_keeps_snapshot_path_without_override *)
let () =
  let _, snapshot =
    snapshot_in "# Snapshot file\nexport PATH='/snapshot/bin'\n"
  in
  let rewritten =
    wrap ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
      [ "/bin/bash"; "-lc"; "printf '%s' \"$PATH\"" ]
  in
  let output = run rewritten in
  check "maybe_wrap keeps snapshot path without override"
    (output.status = Some 0 && output.stdout = "/snapshot/bin")

(* maybe_wrap_shell_lc_with_snapshot_applies_explicit_path_override *)
let () =
  let _, snapshot =
    snapshot_in "# Snapshot file\nexport PATH='/snapshot/bin'\n"
  in
  let rewritten =
    wrap
      ~explicit_env_overrides:[ ("PATH", "/worktree/bin") ]
      ~env:[ ("PATH", "/worktree/bin") ]
      ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
      [ "/bin/bash"; "-lc"; "printf '%s' \"$PATH\"" ]
  in
  let output = run ~sets:[ ("PATH", "/worktree/bin") ] rewritten in
  check "maybe_wrap applies explicit path override"
    (output.status = Some 0 && output.stdout = "/worktree/bin")

(* run_snapshot_path_probe_with_runtime_path_prepend fixture *)
let run_snapshot_path_probe explicit_env_overrides =
  let dir, snapshot =
    snapshot_in "# Snapshot file\nexport PATH='/snapshot/bin'\n"
  in
  let package_path_dir = Filename.concat dir "codex-path" in
  let prepends, env =
    R.runtime_path_prepends_prepend R.runtime_path_prepends_default
      [ ("PATH", "/worktree/bin") ] package_path_dir
  in
  let rewritten =
    wrap ~explicit_env_overrides ~env ~prepends ~shell_type:R.Bash
      ~shell_path:"/bin/bash" snapshot
      [ "/bin/bash"; "-lc"; "printf '%s' \"$PATH\"" ]
  in
  let path = Option.get (env_get env "PATH") in
  let output = run ~sets:[ ("PATH", path) ] rewritten in
  (output, package_path_dir)

(* maybe_wrap_shell_lc_with_snapshot_preserves_package_path_prepend *)
let () =
  let output, package_path_dir = run_snapshot_path_probe [] in
  check "maybe_wrap preserves package path prepend"
    (output.status = Some 0
    && output.stdout = package_path_dir ^ ":/snapshot/bin")

(* maybe_wrap_shell_lc_with_snapshot_applies_runtime_path_prepend_after_explicit_path_override *)
let () =
  let output, package_path_dir =
    run_snapshot_path_probe [ ("PATH", "/worktree/bin") ]
  in
  check "maybe_wrap applies runtime path prepend after explicit path override"
    (output.status = Some 0
    && output.stdout = package_path_dir ^ ":/worktree/bin")

(* maybe_wrap_shell_lc_with_snapshot_does_not_embed_override_values_in_argv *)
let () =
  let _, snapshot =
    snapshot_in "# Snapshot file\nexport OPENAI_API_KEY='snapshot-value'\n"
  in
  let rewritten =
    wrap
      ~explicit_env_overrides:
        [
          ("OPENAI_API_KEY", "super-secret-value");
          ("openai_identity_token_file", "/run/identity-token");
        ]
      ~env:[ ("OPENAI_API_KEY", "super-secret-value") ]
      ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
      [ "/bin/bash"; "-lc"; "printf '%s' \"$OPENAI_API_KEY\"" ]
  in
  check "maybe_wrap does not embed override values in argv"
    (not (contains (List.nth rewritten 2) "super-secret-value"));
  check "maybe_wrap does not embed non-inheritable override name in argv"
    (not (contains (List.nth rewritten 2) "openai_identity_token_file"));
  let output =
    run ~sets:[ ("OPENAI_API_KEY", "super-secret-value") ] rewritten
  in
  check "maybe_wrap override value still restored from process env"
    (output.status = Some 0 && output.stdout = "super-secret-value")

(* maybe_wrap_shell_lc_with_snapshot_preserves_unset_override_variables *)
let () =
  let _, snapshot =
    snapshot_in
      "# Snapshot file\nexport CODEX_TEST_UNSET_OVERRIDE='snapshot-value'\n"
  in
  let rewritten =
    wrap
      ~explicit_env_overrides:
        [ ("CODEX_TEST_UNSET_OVERRIDE", "worktree-value") ]
      ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
      [
        "/bin/bash";
        "-lc";
        "if [ \"${CODEX_TEST_UNSET_OVERRIDE+x}\" = x ]; then printf 'set:%s' \"$CODEX_TEST_UNSET_OVERRIDE\"; else printf 'unset'; fi";
      ]
  in
  let output = run ~removes:[ "CODEX_TEST_UNSET_OVERRIDE" ] rewritten in
  check "maybe_wrap preserves unset override variables"
    (output.status = Some 0 && output.stdout = "unset")

(* brokered_credential_exports_stop_when_startup_makes_credential_readonly *)
let () =
  let copy_key =
    Snapshot.snapshot_brokered_value_env_prefix ^ "OPENAI_API_KEY"
  in
  let restore =
    Snapshot.build_brokered_credential_exports
      [ (copy_key, "dummy-openai-key") ] ~remove_copies:true
  in
  let probe name script sets expected =
    let output = run ~sets [ "/bin/bash"; "-c"; script ] in
    check name (output.status = Some 0 && output.stdout = expected);
    output
  in
  ignore
    (probe "brokered exports unset credential stays unset"
       (Printf.sprintf
          "unset OPENAI_API_KEY\n%s\nprintf '%%s|%%s' \"${OPENAI_API_KEY-unset}\" \"${%s-unset}\""
          restore copy_key)
       [ (copy_key, "dummy-openai-key") ] "unset|unset");
  ignore
    (probe "brokered exports empty credential stays empty"
       (Printf.sprintf
          "OPENAI_API_KEY=\n%s\nprintf '%%s|%%s' \"$OPENAI_API_KEY\" \"${%s-unset}\""
          restore copy_key)
       [ (copy_key, "dummy-openai-key") ] "|unset");
  ignore
    (probe "brokered exports unchanged readonly dummy kept"
       (Printf.sprintf
          "readonly OPENAI_API_KEY=dummy-openai-key\n%s\nprintf '%%s|%%s' \"$OPENAI_API_KEY\" \"${%s-unset}\""
          restore copy_key)
       [ (copy_key, "dummy-openai-key") ] "dummy-openai-key|unset");
  let xtrace =
    probe "brokered exports xtrace restores dummy"
      (Printf.sprintf
         "OPENAI_API_KEY=real-openai-key\nset -x\n%s\nset +x\nprintf '%%s|%%s' \"$OPENAI_API_KEY\" \"${%s-unset}\""
         restore copy_key)
      [ (copy_key, "dummy-openai-key") ] "dummy-openai-key|unset"
  in
  check "brokered exports xtrace never leaks real credential"
    (not (contains xtrace.stderr "real-openai-key"));
  let unset_marker_key =
    Snapshot.snapshot_brokered_unset_env_prefix ^ "OPENAI_API_KEY"
  in
  let unset_restore =
    Snapshot.build_brokered_credential_exports
      [ (unset_marker_key, "1") ] ~remove_copies:true
  in
  ignore
    (probe "brokered exports readonly empty unset marker kept"
       (Printf.sprintf
          "readonly OPENAI_API_KEY=\n%s\nprintf '%%s|%%s' \"$OPENAI_API_KEY\" \"${%s-unset}\""
          unset_restore unset_marker_key)
       [ (unset_marker_key, "1") ] "|unset");
  let output =
    run
      ~sets:[ (copy_key, "dummy-openai-key") ]
      [
        "/bin/bash";
        "-c";
        Printf.sprintf
          "readonly OPENAI_API_KEY=real-openai-key\n%s\nprintf should-not-run"
          restore;
      ]
  in
  check "brokered exports readonly real credential stops command"
    (output.status <> Some 0 && output.stdout = "")

(* ---- prepare_powershell_command_tests (runtimes/mod.rs) ---- *)

let powershell command shell_type sandbox_requested windows_sandbox remote =
  R.prepare_powershell_command_for_windows_sandbox
    ~fallback_powershell_shell_for_windows_sandbox:(fun _ -> None)
    command shell_type sandbox_requested windows_sandbox remote

let store_pwsh =
  "C:\\Program Files\\WindowsApps\\Microsoft.PowerShell_7.6.4.0_x64__8wekyb3d8bbwe\\pwsh.exe"

(* inserts_no_profile_for_elevated_windows_sandbox *)
let () =
  check "powershell inserts no profile for elevated windows sandbox"
    (powershell
       [ "powershell.exe"; "-Command"; "Write-Output ok" ]
       (Some R.Powershell) true R.Selection_elevated false
     = [ "powershell.exe"; "-NoProfile"; "-Command"; "Write-Output ok" ])

(* inserts_no_profile_before_encoded_command *)
let () =
  check "powershell inserts no profile before encoded command"
    (powershell
       [
         "powershell.exe";
         "-EncodedCommand";
         "VwByAGkAdABlAC0ATwB1AHQAcAB1AHQAIABvAGsA";
       ]
       (Some R.Powershell) true R.Selection_elevated false
     = [
         "powershell.exe";
         "-NoProfile";
         "-EncodedCommand";
         "VwByAGkAdABlAC0ATwB1AHQAcAB1AHQAIABvAGsA";
       ])

(* preserves_existing_no_profile (2 expansions) *)
let () =
  List.iter
    (fun windows_sandbox ->
      let command =
        [ "pwsh.exe"; "-NoProfile"; "-Command"; "Write-Output ok" ]
      in
      check "powershell preserves existing no profile"
        (powershell command (Some R.Powershell) true windows_sandbox false
         = command))
    [ R.Selection_elevated; R.Selection_mxc ]

(* leaves_legacy_restricted_token_backend_alone *)
let () =
  let command = [ store_pwsh; "-Command"; "Write-Output ok" ] in
  check "powershell leaves legacy restricted token backend alone"
    (powershell command (Some R.Powershell) true
       R.Selection_restricted_token false
     = command)

(* leaves_unsandboxed_attempts_alone (2 expansions) *)
let () =
  List.iter
    (fun windows_sandbox ->
      let command = [ store_pwsh; "-Command"; "Write-Output ok" ] in
      check "powershell leaves unsandboxed attempts alone"
        (powershell command (Some R.Powershell) false windows_sandbox false
         = command))
    [ R.Selection_elevated; R.Selection_mxc ]

(* leaves_non_powershell_alone (2 expansions) *)
let () =
  List.iter
    (fun windows_sandbox ->
      let command = [ "/bin/bash"; "-lc"; "echo ok" ] in
      check "powershell leaves non powershell alone"
        (powershell command (Some R.Bash) true windows_sandbox false
         = command))
    [ R.Selection_elevated; R.Selection_mxc ]

(* local_sandboxed_powershell_uses_discovered_fallback (2 expansions) *)
let () =
  List.iter
    (fun (windows_sandbox, expected_args) ->
      let command = [ store_pwsh; "-Command"; "Write-Output ok" ] in
      let fallback_path = "C:\\Program Files\\PowerShell\\7\\pwsh.exe" in
      let rewritten =
        R.prepare_powershell_command_for_windows_sandbox_with_fallback
          ~find_fallback:(fun _ -> Some fallback_path)
          command (Some R.Powershell) true windows_sandbox false
      in
      check "powershell local sandboxed uses discovered fallback"
        (rewritten = fallback_path :: expected_args))
    [
      (R.Selection_elevated, [ "-NoProfile"; "-Command"; "Write-Output ok" ]);
      (R.Selection_mxc, [ "-Command"; "Write-Output ok" ]);
    ]

(* remote_sandboxed_powershell_keeps_remote_store_path (2 expansions) *)
let () =
  List.iter
    (fun (windows_sandbox, expected_args) ->
      let command = [ store_pwsh; "-Command"; "Write-Output ok" ] in
      let discovery_called = ref false in
      let rewritten =
        R.prepare_powershell_command_for_windows_sandbox_with_fallback
          ~find_fallback:(fun _ ->
            discovery_called := true;
            Some "C:\\Program Files\\PowerShell\\7\\pwsh.exe")
          command (Some R.Powershell) true windows_sandbox true
      in
      check "powershell remote keeps remote store path, no discovery"
        ((not !discovery_called) && rewritten = store_pwsh :: expected_args))
    [
      (R.Selection_elevated, [ "-NoProfile"; "-Command"; "Write-Output ok" ]);
      (R.Selection_mxc, [ "-Command"; "Write-Output ok" ]);
    ]

(* ---- resident negative probes ---- *)

let () =
  let _, snapshot = snapshot_in "# Snapshot file\n" in
  let command = [ "/bin/bash"; "-lc"; "echo hello" ] in
  (* Windows never wraps. *)
  check "probe windows wrap is a no-op"
    (R.maybe_wrap_shell_lc_with_snapshot ~windows:true
       ~snapshot_exists:Sys.file_exists
       ~brokered_credential_env_keys:(fun _ -> [])
       command ~session_shell_type:R.Bash ~session_shell_path:"/bin/bash"
       (Some snapshot) ~explicit_env_overrides:[] []
       R.runtime_path_prepends_default
     = command);
  (* No snapshot configured: no-op. *)
  check "probe no snapshot wrap is a no-op"
    (R.maybe_wrap_shell_lc_with_snapshot ~windows:false
       ~snapshot_exists:Sys.file_exists
       ~brokered_credential_env_keys:(fun _ -> [])
       command ~session_shell_type:R.Bash ~session_shell_path:"/bin/bash"
       None ~explicit_env_overrides:[] [] R.runtime_path_prepends_default
     = command);
  (* Missing snapshot file: no-op, never a fabricated source. *)
  check "probe missing snapshot wrap is a no-op"
    (wrap ~shell_type:R.Bash ~shell_path:"/bin/bash"
       "/nonexistent/occx-snapshot.sh" command
     = command);
  (* Short command: no-op. *)
  check "probe short command wrap is a no-op"
    (wrap ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
       [ "/bin/bash"; "-lc" ]
     = [ "/bin/bash"; "-lc" ]);
  (* Non-login flag without an active broker: no-op; the
     same flag wraps only when brokered. *)
  check "probe non-login flag unbrokered wrap is a no-op"
    (wrap ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
       [ "/bin/bash"; "-c"; "echo hello" ]
     = [ "/bin/bash"; "-c"; "echo hello" ]);
  check "probe non-login flag brokered wrap rewrites"
    (let rewritten =
       wrap
         ~env:[ (Proxy_env.credential_broker_active_env_key, "1") ]
         ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot
         [ "/bin/bash"; "-c"; "echo hello" ]
     in
     List.nth rewritten 1 = "-c"
     && contains (List.nth rewritten 2) "if . '");
  (* Escalation strips managed proxy keys and marked dummy
     credentials only under the marker; default permissions
     keep the managed environment intact. *)
  let managed_env =
    [
      (Proxy_env.proxy_active_env_key, "1");
      ("HTTP_PROXY", "http://127.0.0.1:4321");
      ("PIP_PROXY", "http://127.0.0.1:4321");
      (Proxy_env.credential_broker_active_env_key, "1");
      ( Proxy_env.brokered_credentials_env_key,
        "[[\"OPENAI_API_KEY\",\"dummy-openai-key\"]]" );
      ("OPENAI_API_KEY", "dummy-openai-key");
      ("CUSTOM_ENV", "kept");
    ]
  in
  let stripped = escalated managed_env in
  check "probe escalation strips managed proxy and dummy credential"
    (env_get stripped "HTTP_PROXY" = None
    && env_get stripped "PIP_PROXY" = None
    && env_get stripped Proxy_env.proxy_active_env_key = None
    && env_get stripped "OPENAI_API_KEY" = None
    && env_get stripped "CUSTOM_ENV" = Some "kept");
  check "probe default permissions keep managed env"
    (R.exec_env_for_sandbox_permissions ~windows:false ~macos:false
       ~managed_ca_dir:None managed_env R.Use_default
     = managed_env);
  check "probe additional permissions keep managed env"
    (R.exec_env_for_sandbox_permissions ~windows:false ~macos:false
       ~managed_ca_dir:None managed_env R.With_additional_permissions
     = managed_env);
  (* An unparseable broker marker strips managed keys but
     never a credential it cannot prove is a dummy. *)
  let unparseable =
    escalated
      [
        (Proxy_env.proxy_active_env_key, "1");
        (Proxy_env.brokered_credentials_env_key, "not json");
        ("OPENAI_API_KEY", "real-openai-key");
      ]
  in
  check "probe unparseable marker never strips real credential"
    (env_get unparseable "OPENAI_API_KEY" = Some "real-openai-key");
  (* A marked key whose value no longer equals the dummy
     is a real credential and survives. *)
  let rotated =
    escalated
      [
        (Proxy_env.proxy_active_env_key, "1");
        ( Proxy_env.brokered_credentials_env_key,
          "[[\"OPENAI_API_KEY\",\"dummy-openai-key\"]]" );
        ("OPENAI_API_KEY", "real-openai-key");
      ]
  in
  check "probe rotated credential survives escalation strip"
    (env_get rotated "OPENAI_API_KEY" = Some "real-openai-key");
  (* Managed CA bundle path is stripped only when the file
     contents hash to the bundle name (certs.rs); a user CA
     path, a same-named file with other contents, and a
     missing file are all kept. *)
  let ca_dir = temp_dir () in
  let bundle_contents = "-----BEGIN CERTIFICATE-----\nprobe\n" in
  let hash =
    Codex_tools.Codex_plugin_bundle.sha256_hex bundle_contents
  in
  let bundle_path =
    Filename.concat ca_dir ("ca-bundle-" ^ hash ^ ".pem")
  in
  let oc = open_out_bin bundle_path in
  output_string oc bundle_contents;
  close_out oc;
  let escalate_ca path =
    R.exec_env_for_sandbox_permissions ~windows:false ~macos:false
      ~managed_ca_dir:(Some ca_dir)
      [ (Proxy_env.proxy_active_env_key, "1"); ("SSL_CERT_FILE", path) ]
      R.Require_escalated
  in
  check "probe managed CA bundle stripped under its directory"
    (env_get (escalate_ca bundle_path) "SSL_CERT_FILE" = None);
  let forged_path =
    Filename.concat ca_dir ("ca-bundle-" ^ String.make 64 'a' ^ ".pem")
  in
  let oc = open_out_bin forged_path in
  output_string oc "user certificate, not the named bundle";
  close_out oc;
  check "probe same-named user CA file kept on hash mismatch"
    (env_get (escalate_ca forged_path) "SSL_CERT_FILE" = Some forged_path);
  let missing_path =
    Filename.concat ca_dir ("ca-bundle-" ^ String.make 64 'b' ^ ".pem")
  in
  check "probe missing CA bundle path kept"
    (env_get (escalate_ca missing_path) "SSL_CERT_FILE"
     = Some missing_path);
  check "probe managed CA path kept when directory unresolved"
    (env_get
       (escalated
          [
            (Proxy_env.proxy_active_env_key, "1");
            ("SSL_CERT_FILE", bundle_path);
          ])
       "SSL_CERT_FILE"
     = Some bundle_path);
  (* prepare_brokered_shell_snapshot_env gates: inactive
     broker or no snapshot leaves env untouched. *)
  let broker_env =
    [
      (Proxy_env.credential_broker_active_env_key, "1");
      ( Proxy_env.brokered_credentials_env_key,
        "[[\"OPENAI_API_KEY\",\"dummy-openai-key\"],[\"ABSENT_TOKEN\",\"dummy-absent\"],[\"GITHUB_TOKEN\",\"\"]]" );
      ("OPENAI_API_KEY", "dummy-openai-key");
      ("BASH_ENV", "/home/user/startup.sh");
      ("ZDOTDIR", "/home/user");
    ]
  in
  check "probe prepare brokered without snapshot is a no-op"
    (R.prepare_brokered_shell_snapshot_env ~windows:false broker_env None
       R.Zsh
     = broker_env);
  check "probe prepare brokered inactive is a no-op"
    (R.prepare_brokered_shell_snapshot_env ~windows:false
       [ ("BASH_ENV", "/home/user/startup.sh") ]
       (Some snapshot) R.Zsh
     = [ ("BASH_ENV", "/home/user/startup.sh") ]);
  let prepared =
    R.prepare_brokered_shell_snapshot_env ~windows:false broker_env
      (Some snapshot) R.Zsh
  in
  check "probe prepare brokered copies dummy, marks absent, parks startup"
    (env_get prepared
       (Snapshot.snapshot_brokered_value_env_prefix ^ "OPENAI_API_KEY")
     = Some "dummy-openai-key"
    && env_get prepared
         (Snapshot.snapshot_brokered_unset_env_prefix ^ "ABSENT_TOKEN")
       = Some "1"
    (* An empty dummy records no marker key upstream. *)
    && env_get prepared
         (Snapshot.snapshot_brokered_unset_env_prefix ^ "GITHUB_TOKEN")
       = None
    && env_get prepared "BASH_ENV" = None
    && env_get prepared R.snapshot_original_bash_env_env_key
       = Some "/home/user/startup.sh"
    && env_get prepared "ZDOTDIR" = Some "/dev/null"
    && env_get prepared R.snapshot_original_zdotdir_env_key
       = Some "/home/user");
  (* Runtime prepend re-prepend moves the entry to the
     front exactly once. *)
  let prepends, env =
    R.runtime_path_prepends_prepend R.runtime_path_prepends_default
      [ ("PATH", "/usr/bin:/bin") ] "/first"
  in
  let prepends, env =
    R.runtime_path_prepends_prepend prepends env "/second"
  in
  let prepends, env =
    R.runtime_path_prepends_prepend prepends env "/first"
  in
  check "probe runtime prepend re-prepend dedupes to front"
    (env_get env "PATH" = Some "/first:/second:/usr/bin:/bin"
    && prepends.R.entries = [ "/second"; "/first" ]);
  (* PowerShell gate negatives: empty command and an
     existing lowercase -noprofile are left alone. *)
  check "probe powershell empty command alone"
    (powershell [] (Some R.Powershell) true R.Selection_elevated false = []);
  check "probe powershell existing lowercase noprofile alone"
    (let command = [ "pwsh.exe"; "-noprofile"; "-Command"; "Write-Output ok" ] in
     powershell command (Some R.Powershell) true R.Selection_elevated false
     = command);
  check "probe powershell unknown shell type alone"
    (let command = [ "pwsh.exe"; "-Command"; "Write-Output ok" ] in
     powershell command None true R.Selection_elevated false = command);
  (* Invalid override variable names never reach argv. *)
  let rewritten =
    wrap
      ~explicit_env_overrides:[ ("BAD-NAME", "value"); ("9LIVES", "value") ]
      ~shell_type:R.Bash ~shell_path:"/bin/bash" snapshot command
  in
  check "probe invalid override names never reach argv"
    (not (contains (List.nth rewritten 2) "BAD-NAME")
    && not (contains (List.nth rewritten 2) "9LIVES"));
  (* Wiring: the real key lists are the production ones,
     not empty seams. *)
  check "probe proxy env keys wired"
    (List.mem "PIP_PROXY" (Proxy_env.proxy_env_keys ~windows:false)
    && List.mem "http_proxy" (Proxy_env.proxy_env_keys ~windows:false)
    && List.mem Proxy_env.proxy_active_env_key
         (Proxy_env.proxy_env_keys ~windows:false)
    && not
         (List.mem Proxy_env.windows_sandbox_proxy_ports_env_key
            (Proxy_env.proxy_env_keys ~windows:false))
    && List.mem Proxy_env.windows_sandbox_proxy_ports_env_key
         (Proxy_env.proxy_env_keys ~windows:true));
  check "probe custom CA env keys wired"
    (List.mem "SSL_CERT_FILE" Proxy_env.custom_ca_env_keys
    && List.length Proxy_env.custom_ca_env_keys = 11)

let () =
  Printf.printf "codex_runtime_snapshot_upstream_unit_test_selftest %d/%d\n%!"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
