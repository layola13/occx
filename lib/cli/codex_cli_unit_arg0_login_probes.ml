(* Cli unit-test surface, sixth executable-pinning round
   (2026-12-26; upstream 52baeae).  Cluster: arg0/src
   (lib.rs + janitor_tests.rs), cli login pure surface
   (login.rs device-code prompt + safe_format_key,
   login_status_tests workload identity), mcp_login_tests
   callback line, wsl_paths, daemon_install_tests.

   Registry (cli line only, no cross-track sum):
   - Denominator 447; pinned before: 307; remaining was 140.
   - This round: +21 pinned executably -- arg0 10/14
     (linux_sandbox alias preference, package PATH prepend
     order, temporary-home warning exact, package PATH
     survives alias failure, guard keeps aliases alive
     until main returns, helper cleanup isolation across
     platform/legacy roots, janitor no-lock/held-lock/
     unlocked-lock, janitor keeps cleaning after a lock
     error), login 6 (config-server device-code prompt,
     formats_long_key, short_key_returns_stars, workload
     identity chatgpt+email / chatgpt no email / api),
     mcp_login 2/2 (CRLF + EOF callback, bounded callback
     with non-exposing errors), wsl_paths 2/2,
     daemon_install 1/1 (running-daemon replacement
     prompt exact).  Cumulative pinned: 328 of 447.
     Remaining: 119.
   - Blocked, not fake-pinned, in cluster: arg0 windows
     batch alias 2 + janitor windows removal/open-lock 2
     (windows platform), login logout config-server 2
     (ConfigBuilder + cloud-config auth manager, config/
     provider tracks), clears_existing_auth_before_login
     + login_storage 2 (codex-login auth store / keyring
     backend, provider track).  9 blocked this cluster.
   - Lion classes: pure semantics (login/wsl/daemon
     wording, PATH ordering, callback bound), mock-IO at
     production seams (alias-prepare callback failure),
     real filesystem + flock janitor/alias fixtures.
   - Parameter differentials pinned alongside: alias vs
     current-exe fallback, package dir present/absent,
     restart_required on/off, email present/absent,
     callback at/over the 64 KiB bound, drive letter and
     separator forms, sibling-prefix home not rejected.

   Assertions are upstream input -> output/status/error
   semantics 1:1, never loosened. *)

open Codex_cli_parse

module A = Arg0
module S = Subcommand_logic

let temp_dir () =
  let base = Filename.get_temp_dir_name () in
  let rec go attempt =
    let path =
      Printf.sprintf "%s/occx-ut6-cli-%d-%d" base (Unix.getpid ()) attempt
    in
    try
      Unix.mkdir path 0o700;
      path
    with Unix.Unix_error (Unix.EEXIST, _, _) -> go (attempt + 1)
  in
  go 0

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

let mkdir_all path =
  let rec go p =
    if p = "" || p = "/" || Sys.file_exists p then ()
    else (
      go (Filename.dirname p);
      try Unix.mkdir p 0o777 with Unix.Unix_error (Unix.EEXIST, _, _) -> ())
  in
  go path

let split_path value = String.split_on_char ':' value

let probes () =
  let results = ref [] in
  let add name ok = results := (name, ok) :: !results in

  (* arg0 linux_sandbox_exe_path_prefers_codex_linux_sandbox_alias:
     alias wins over current exe; without an alias the current
     exe is the fallback (parameter differential). *)
  add "arg0 linux sandbox exe prefers alias"
    (let alias = "/tmp/arg0-session/codex-linux-sandbox" in
     A.linux_sandbox_exe_path
       {
         A.empty_dispatch_paths with
         codex_self_exe = Some "/usr/bin/codex";
         codex_linux_sandbox_exe = Some alias;
       }
       ~current_exe:(Some "/usr/bin/codex")
     = Some alias
     && A.linux_sandbox_exe_path A.empty_dispatch_paths
          ~current_exe:(Some "/usr/bin/codex")
        = Some "/usr/bin/codex"
     && A.linux_sandbox_exe_path A.empty_dispatch_paths ~current_exe:None
        = None);

  (* arg0 path_env_can_prepend_package_path_before_arg0_alias_dir:
     alias dir first, then package codex-path dir, then the
     pre-existing PATH; no package dir leaves PATH untouched. *)
  add "arg0 package path prepends before alias dir order"
    (let existing = "/existing-bin" in
     let package_path =
       A.path_env_with_package_path_dir ~package_path_dir:(Some "/pkg/codex-path")
         (Some existing)
     in
     package_path = Some "/pkg/codex-path:/existing-bin"
     && split_path
          (A.path_env_with_entry ~entry:"/arg0" package_path)
        = [ "/arg0"; "/pkg/codex-path"; "/existing-bin" ]
     && A.path_env_with_package_path_dir ~package_path_dir:None
          (Some existing)
        = None
     && A.path_env_with_package_path_dir ~package_path_dir:(Some "/pkg/codex-path")
          None
        = Some "/pkg/codex-path");

  (* arg0 temporary_codex_home_warning_explains_how_to_fix_path:
     InvalidInput kind and the exact snapshot wording; a
     sibling sharing only a string prefix is not under the
     temp root (parameter differential). *)
  add "arg0 temporary codex home warning exact"
    (A.validate_codex_home_for_aliases ~codex_home:"/system-temp/codex"
       ~temp_root:"/system-temp"
     = Error
         ( `Invalid_input,
           "Cannot create Codex helper binaries because CODEX_HOME resolves \
            to \"/system-temp/codex\" under the system temporary directory \
            \"/system-temp\". Set CODEX_HOME to an existing writable \
            directory outside the system temporary directory." )
     && A.validate_codex_home_for_aliases ~codex_home:"/system-temp-other/codex"
          ~temp_root:"/system-temp"
        = Ok ()
     && A.validate_codex_home_for_aliases ~codex_home:"/home/user/.codex"
          ~temp_root:"/system-temp"
        = Ok ());

  (* arg0 package_path_survives_arg0_alias_setup_failure: the
     alias preparer receives the package PATH, and on failure
     the guard is absent but the package PATH still installs. *)
  add "arg0 package path survives alias setup failure"
    (let seen = ref None in
     let guard, updated =
       A.prepare_path_env_var_with_aliases
         ~package_path_dir:(Some "/pkg/codex-path")
         ~existing_path:(Some "/existing-bin")
         (fun path_for_aliases ->
           seen := path_for_aliases;
           Error "alias setup failed")
     in
     guard = None
     && !seen = Some "/pkg/codex-path:/existing-bin"
     && updated = Some "/pkg/codex-path:/existing-bin"
     &&
     let guard2, updated2 =
       A.prepare_path_env_var_with_aliases ~package_path_dir:None
         ~existing_path:(Some "/existing-bin")
         (fun _ -> Error "alias setup failed")
     in
     guard2 = None && updated2 = None);

  (* arg0 run_main_with_arg0_guard_keeps_aliases_alive_until_main_
     returns + helper_cleanup_is_isolated_from_other_platforms_
     and_legacy_clients: real alias preparation in a temp home;
     stale own-root dir removed, foreign/legacy roots kept,
     legacy janitor run cannot remove the live helper, and the
     guard releases the session dir only after main returns. *)
  add "arg0 guard lifetime and cleanup isolation"
    (let home = temp_dir () in
     let temporary = home ^ "/tmp" in
     let own_root = temporary ^ "/arg0-linux" in
     let foreign_root = temporary ^ "/arg0-windows" in
     let legacy_root = temporary ^ "/arg0" in
     List.iter
       (fun root ->
         let stale = root ^ "/codex-arg0-existing" in
         mkdir_all stale;
         write_file (stale ^ "/.lock") "";
         write_file (stale ^ "/helper") "keep foreign helpers")
       [ own_root; foreign_root; legacy_root ];
     match
       A.prepare_aliases_in_home ~codex_home:home ~os:"linux"
         ~current_exe:Sys.executable_name ~existing_path:None
     with
     | Error _ -> false
     | Ok guard ->
         let alias_dir = guard.A.alias_dir in
         let helper = alias_dir ^ "/apply_patch" in
         let isolated =
           (not (Sys.file_exists (own_root ^ "/codex-arg0-existing")))
           && read_file (foreign_root ^ "/codex-arg0-existing/helper")
              = "keep foreign helpers"
           && read_file (legacy_root ^ "/codex-arg0-existing/helper")
              = "keep foreign helpers"
           && A.janitor_cleanup ~temp_root:legacy_root = Ok ()
           && Sys.file_exists helper
           && read_file (foreign_root ^ "/codex-arg0-existing/helper")
              = "keep foreign helpers"
           && guard.A.updated_path_env = alias_dir
           && guard.A.guard_paths.A.codex_linux_sandbox_exe
              = Some (alias_dir ^ "/codex-linux-sandbox")
         in
         let alive_during =
           A.run_main_with_arg0_guard ~os:"linux" (Some guard)
             ~current_exe:(Some "/usr/bin/codex") (fun paths ->
               Sys.file_exists helper
               && paths.A.codex_self_exe = Some "/usr/bin/codex"
               && paths.A.codex_linux_sandbox_exe
                  = Some (alias_dir ^ "/codex-linux-sandbox")
               && paths.A.main_execve_wrapper_exe = None)
         in
         isolated && alive_during && not (Sys.file_exists alias_dir));

  (* arg0 janitor_skips_dirs_without_lock_file /
     janitor_skips_dirs_with_held_lock /
     janitor_removes_dirs_with_unlocked_lock: the held lock is
     a real flock on a separate open file description, exactly
     like upstream File::try_lock. *)
  add "arg0 janitor lock states"
    (let root = temp_dir () in
     let no_lock = root ^ "/no-lock" in
     let locked = root ^ "/locked" in
     let stale = root ^ "/stale" in
     List.iter (fun dir -> Unix.mkdir dir 0o777) [ no_lock; locked; stale ];
     write_file (locked ^ "/.lock") "";
     write_file (stale ^ "/.lock") "";
     let held_fd = Unix.openfile (locked ^ "/.lock") [ Unix.O_RDWR ] 0 in
     let locked_ok = A.try_lock_exclusive held_fd in
     let result = A.janitor_cleanup ~temp_root:root in
     let kept =
       result = Ok () && Sys.file_exists no_lock && Sys.file_exists locked
       && not (Sys.file_exists stale)
     in
     Unix.close held_fd;
     let after_release =
       A.janitor_cleanup ~temp_root:root = Ok ()
       && (not (Sys.file_exists locked))
       && Sys.file_exists no_lock
     in
     locked_ok && kept && after_release);

  (* janitor_tests janitor_keeps_cleaning_after_a_lock_error:
     a .lock that is a directory errors, the other stale dirs
     are still removed, and only the broken dir remains. *)
  add "arg0 janitor keeps cleaning after lock error"
    (let root = temp_dir () in
     List.iter
       (fun name -> Unix.mkdir (root ^ "/" ^ name) 0o777)
       [ "one"; "two"; "three" ];
     let entries = Sys.readdir root in
     let broken = root ^ "/" ^ entries.(0) in
     Unix.mkdir (broken ^ "/.lock") 0o777;
     Array.iter
       (fun name ->
         let path = root ^ "/" ^ name in
         if path <> broken then (
           write_file (path ^ "/.lock") "";
           write_file (path ^ "/helper") "stale helper"))
       entries;
     match A.janitor_cleanup ~temp_root:root with
     | Ok () -> false
     | Error _ ->
         let remaining = Sys.readdir root in
         Array.length remaining = 1 && root ^ "/" ^ remaining.(0) = broken);

  (* login config_server_device_code_prompt_shows_verification_
     url_and_code: both snapshot wordings exact. *)
  add "login config server device code prompt"
    (S.config_server_sign_in_message "https://login.example/authorize"
     = "To sign in to the config server, open https://login.example/authorize"
     && S.config_server_device_code_message
          ~verification_uri:"https://login.example/device" ~user_code:"ABCD-EFGH"
        = "To sign in to the config server, open https://login.example/device \
           and enter code ABCD-EFGH.");

  (* login formats_long_key / short_key_returns_stars, with the
     13/14 length boundary and non-ASCII differential. *)
  add "login safe format key"
    (S.safe_format_key "sk-proj-1234567890ABCDE" = "sk-proj-***ABCDE"
     && S.safe_format_key "sk-proj-12345" = "***"
     && S.safe_format_key "1234567890123" = "***"
     && S.safe_format_key "12345678901234" = "12345678***01234"
     && S.safe_format_key "sk-proj-1234567890\xc3\xa9BCDE" = "***");

  (* login_status workload identity snapshots: chatgpt with
     and without email, api service account. *)
  add "login workload identity status lines"
    (S.workload_identity_status_lines
       (Some
          (`Chatgpt
             {
               S.principal_id = "user-one";
               workspace_id = "workspace-one";
               email = Some "service@example.com";
             }))
     = [
         "Logged in using workload identity";
         "ChatGPT principal ID: user-one";
         "Workspace ID: workspace-one";
         "Account email: service@example.com";
       ]
     && S.workload_identity_status_lines
          (Some
             (`Chatgpt
                {
                  S.principal_id = "user-one";
                  workspace_id = "workspace-one";
                  email = None;
                }))
        = [
            "Logged in using workload identity";
            "ChatGPT principal ID: user-one";
            "Workspace ID: workspace-one";
          ]
     && S.workload_identity_status_lines
          (Some
             (`Api
                {
                  S.service_account_id = "service-account-one";
                  project_id = "project-one";
                }))
        = [
            "Logged in using workload identity";
            "API service account ID: service-account-one";
            "API project ID: project-one";
          ]);

  (* mcp_login callback_line_accepts_crlf_and_eof_after_input. *)
  add "mcp login callback crlf and eof"
    (S.read_callback_line "https://example.test/callback?code=abc\r\n"
     = Ok "https://example.test/callback?code=abc"
     && S.read_callback_line "https://example.test/callback?code=abc"
        = Ok "https://example.test/callback?code=abc"
     && S.read_callback_line "https://example.test/callback?code=abc\n"
        = Ok "https://example.test/callback?code=abc");

  (* mcp_login callback_line_is_bounded_and_does_not_expose_
     input_in_errors: at-bound accepted, over-bound / empty /
     invalid UTF-8 errors exact and input-free. *)
  add "mcp login callback bounded no expose"
    (let maximum = String.make S.max_callback_bytes 's' in
     S.read_callback_line (maximum ^ "\r\n") = Ok maximum
     && S.read_callback_line (String.make (S.max_callback_bytes + 1) 's')
        = Error "OAuth callback URL exceeds 64 KiB"
     && S.read_callback_line ""
        = Error "No OAuth callback URL received before input closed"
     && S.read_callback_line "sensitive\xff"
        = Error "OAuth callback URL must be valid UTF-8"
     && S.max_callback_bytes = 64 * 1024);

  (* wsl_paths win_to_wsl_basic / normalize_is_noop_on_unix_
     paths, with is_wsl on/off differential. *)
  add "wsl paths basic and normalize noop"
    (S.win_path_to_wsl "C:\\Temp\\codex.zip" = Some "/mnt/c/Temp/codex.zip"
     && S.win_path_to_wsl "D:/Work/codex.tgz" = Some "/mnt/d/Work/codex.tgz"
     && S.win_path_to_wsl "/home/user/codex" = None
     && S.normalize_for_wsl ~is_wsl:false "/home/u/x" = "/home/u/x"
     && S.normalize_for_wsl ~is_wsl:true "/home/u/x" = "/home/u/x"
     && S.normalize_for_wsl ~is_wsl:true "C:\\Temp\\x" = "/mnt/c/Temp/x"
     && S.normalize_for_wsl ~is_wsl:false "C:\\Temp\\x" = "C:\\Temp\\x");

  (* daemon_install running_daemon_replacement_prompt: exact
     snapshot; restart line drops when not required and the
     installed version falls back to unknown. *)
  add "daemon install replacement prompt exact"
    (S.describe_daemon_install ~installed_version:(Some "0.152.0")
       ~version:"0.0.0" ~source:"/cli/package"
       ~destination:"/home/packages/app-server-daemon" ~restart_required:true
     = "Replace installed daemon version 0.152.0 with CLI version 0.0.0 from \
        /cli/package.\n\
        The daemon package will be installed in \
        /home/packages/app-server-daemon.\n\
        The selected package will be pinned. Run `codex app-server daemon \
        update` to return to production updates.\n\
        The running daemon will restart; active or queued work may be \
        interrupted."
     && S.describe_daemon_install ~installed_version:None ~version:"0.0.0"
          ~source:"/cli/package"
          ~destination:"/home/packages/app-server-daemon"
          ~restart_required:false
        = "Replace installed daemon version unknown with CLI version 0.0.0 \
           from /cli/package.\n\
           The daemon package will be installed in \
           /home/packages/app-server-daemon.\n\
           The selected package will be pinned. Run `codex app-server daemon \
           update` to return to production updates.");

  List.rev !results
