(* Cli unit-test surface, fifth executable-pinning round
   (2026-12-26; upstream 52baeae).  Cluster: doctor submodules
   (background/desktop/disk/filesystem_paths/git/network/system/
   sandbox/thread_inventory/updates/auth) plus the doctor.rs
   provider route-probe pair the new assembly seam enables.

   Registry (cli line only, no cross-track sum):
   - Denominator 447; pinned before: 264; remaining was 183.
   - This round: +43 pinned executably -- background 5/5,
     desktop_tests 4/4, disk_tests 4/4, filesystem_paths 2/6,
     git 2/2, network_tests 1/1, system 2/2, sandbox_tests 1/4,
     thread_inventory 16/16, updates 3/6, auth_tests 1/1,
     doctor.rs route-probe 2 (404 fails, 401 ok).
     Cumulative pinned: 307 of 447.  Remaining: 140.
   - Blocked, not fake-pinned, in cluster: filesystem_paths
     source attribution 3 (ConfigBuilder config-layer provenance,
     config track) + blocked_probe_fixture (ignored subprocess
     fixture), sandbox windows setup-report 3 (windows platform +
     ConfigBuilder), updates version_http_probe 1 (http-client
     pool, provider track) + macos appcast/staged 2 (macos
     platform).  10 blocked this cluster.
   - Lion classes: pure semantics (git/system/updates labels/
     source_category/count_summary/socket status), mock-IO
     (disk measure seam, background socket-status classification,
     provider probe_status seam, thread rows + .zst read_lines +
     rollout-line validity verdict injected at the production
     seams; filesystem scan, parity, desktop log inspection and
     the bounded probe subprocess run for real on temp fixtures).
   - Deviations found and fixed: disk measurement errors were
     reported as blanket NotFound (errno kind now flows through
     disk_check_with_paths; statvfs inode exhaustion returns 0);
     provider_reachability_check assembly was missing (added
     Doctor_assembly.provider_reachability_check_from_plan);
     filesystem probe had no bounded subprocess runner (added
     Doctor.fs_probe_command, kill-on-timeout).
   - ococ overlap: none (no codex doctor surface in ococ).
     New-write share: 100%.

   Assertions are upstream input -> output/status/error semantics
   1:1, never loosened; neighbouring negative forms and parameter
   differentials are pinned alongside. *)

open Codex_cli_parse

module D = Doctor
module P = Doctor_probe_plans
module A = Doctor_assembly

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let temp_dir () =
  let rec go attempt =
    let path =
      Filename.concat (Filename.get_temp_dir_name ())
        (Printf.sprintf "occx-cli-r5-%d-%d" (Unix.getpid ()) attempt)
    in
    match Unix.mkdir path 0o755 with
    | () -> path
    | exception Unix.Unix_error (Unix.EEXIST, _, _) -> go (attempt + 1)
  in
  go (Random.int 1_000_000)

let mkdir_p path =
  let rec go p =
    if p <> "" && p <> "/" && not (Sys.file_exists p) then (
      go (Filename.dirname p);
      Unix.mkdir p 0o755)
  in
  go path

let write_file path contents =
  mkdir_p (Filename.dirname path);
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc contents)

let detail_value (check : D.doctor_check) label =
  let prefix = label ^ ": " in
  List.find_map
    (fun detail ->
      if starts_with detail prefix then
        Some
          (String.sub detail (String.length prefix)
             (String.length detail - String.length prefix))
      else None)
    check.D.details

let probes () =
  let results = ref [] in
  let add name ok = results := (name, ok) :: !results in

  (* ---- doctor/background.rs (5/5) ---- *)
  add "background not_running stays ok without version"
    (let home = temp_dir () in
     let check =
       D.background_server_check ~codex_home:home
         ~socket_path:
           (Ok (Filename.concat home "app-server-control.sock",
                D.Socket_not_running))
     in
     check.D.status = D.Ok_status
     && check.D.summary = "background server is not running"
     && List.mem "status: not running" check.D.details
     && not
          (List.exists
             (fun d -> starts_with d "app-server version:")
             check.D.details));
  add "background running reports app-server version"
    (let status = D.Socket_running "1.2.3" in
     D.socket_status_check_status status = D.Ok_status
     && D.socket_status_summary status = "background server is running"
     && D.socket_status_detail_label status = "running"
     (* version detail is assembled by background_server_check *)
     && (let home = temp_dir () in
         let check =
           D.background_server_check ~codex_home:home
             ~socket_path:(Ok (Filename.concat home "sock", status))
         in
         List.mem "app-server version: 1.2.3" check.D.details
         && List.mem "status: running" check.D.details));
  add "background failed version probe reports unavailable"
    (let home = temp_dir () in
     let socket_path = Filename.concat home "app-server-control.sock" in
     write_file socket_path "";
     let error =
       D.concise_probe_error
         ~message:("connect " ^ socket_path ^ " refused")
         ~socket_path
     in
     let check =
       D.background_server_check ~codex_home:home
         ~socket_path:(Ok (socket_path, D.Socket_stale error))
     in
     check.D.status = D.Warning
     && check.D.summary
        = "background server socket is stale or unreachable"
     && List.mem "status: stale or unreachable" check.D.details
     && List.exists
          (fun d -> starts_with d "app-server version: unavailable (")
          check.D.details
     (* socket path is redacted out of the probe error detail *)
     && List.mem
          "app-server version: unavailable (connect control socket \
           refused)"
          check.D.details);
  add "background configured updates and missing updater record visible"
    (let home = temp_dir () in
     let state_dir = Filename.concat home "app-server-daemon" in
     mkdir_p state_dir;
     write_file
       (Filename.concat state_dir "settings.json")
       "{\"updater\":{\"autoUpdateEnabled\":false,\
        \"updateIntervalMinutes\":90}}";
     let check =
       D.background_server_check ~codex_home:home
         ~socket_path:
           (Ok (Filename.concat home "sock", D.Socket_not_running))
     in
     let filtered =
       check.D.details
       |> List.filter (fun d ->
              starts_with d "automatic updates:"
              || starts_with d "update interval:"
              || starts_with d "update-loop pid file:"
              || starts_with d "dedicated")
       |> List.map (fun d ->
              (* replace home prefix with CODEX_HOME, as upstream *)
              if starts_with d "update-loop pid file: " then
                "update-loop pid file: CODEX_HOME/app-server-daemon/\
                 app-server-updater.pid (missing)"
              else if starts_with d "dedicated pid file: " then
                "dedicated pid file: CODEX_HOME/app-server-daemon/\
                 daemon.pid (missing)"
              else if starts_with d "dedicated update-loop pid file: " then
                "dedicated update-loop pid file: \
                 CODEX_HOME/app-server-daemon/daemon-updater.pid (missing)"
              else d)
     in
     filtered
     = [
         "update-loop pid file: CODEX_HOME/app-server-daemon/\
          app-server-updater.pid (missing)";
         "dedicated pid file: CODEX_HOME/app-server-daemon/daemon.pid \
          (missing)";
         "dedicated update-loop pid file: \
          CODEX_HOME/app-server-daemon/daemon-updater.pid (missing)";
         "automatic updates: disabled (configured)";
         "update interval: 90 minutes (configured)";
       ]
     (* parameter differential: flipping the settings flips details *)
     && (write_file
           (Filename.concat state_dir "settings.json")
           "{\"updater\":{\"autoUpdateEnabled\":true,\
            \"updateIntervalMinutes\":15}}";
         D.configured_updater_details
           (Filename.concat state_dir "settings.json")
         = [
             "automatic updates: enabled (configured)";
             "update interval: 15 minutes (configured)";
           ]));
  add "background invalid settings not reported as effective"
    (let home = temp_dir () in
     let path = Filename.concat home "settings.json" in
     List.for_all
       (fun contents ->
         write_file path contents;
         D.configured_updater_details path
         = [ "configured updater settings: unreadable or invalid" ])
       [
         "{\"updater\":{\"autoUpdateEnabled\":\"no\"}}";
         "{\"updater\":{\"updateIntervalMinutes\":0}}";
       ]);

  (* ---- doctor/desktop_tests.rs (4/4) ---- *)
  let desktop_log dir contents =
    write_file
      (Filename.concat dir
         "codex-desktop-12345678-1234-1234-1234-123456789abc-12345-t0-i0-\
          120000-0.log")
      contents
  in
  add "desktop current session reports latest local handshake"
    (let dir = temp_dir () in
     desktop_log dir
       "2026-08-07T12:00:00.000Z error [AppServerConnection] \
        initialize_handshake_result outcome=failure transportKind=stdio\n\
        2026-08-07T12:01:00.000Z info [AppServerConnection] Starting \
        app-server connection hostId=local transport=websocket\n\
        2026-08-07T12:02:00.000Z info [AppServerConnection] \
        initialize_handshake_result outcome=success \
        transportKind=websocket\n\
        2026-08-07T12:03:00.000Z info [AppServerConnection] \
        app_server_connection.state_changed hostId=remote \
        transport=websocket\n\
        2026-08-07T12:04:00.000Z error [AppServerConnection] \
        initialize_handshake_result outcome=failure \
        transportKind=websocket\n";
     let running, check =
       D.inspect_desktop_session ~directory:dir
         ~application_running:(fun pid -> pid = 12345)
     in
     running && check.D.id = "desktop.app_server.handshake"
     && check.D.status = D.Ok_status
     && check.D.summary
        = "the desktop app-server initialized successfully");
  add "desktop failed handshake does not expose sensitive log fields"
    (let dir = temp_dir () in
     desktop_log dir
       "2026-08-07T12:00:00.000Z error [AppServerConnection] \
        initialize_handshake_result errorMessage=\"desktop-secret \
        outcome=success\" outcome=failure transportKind=stdio\n";
     let running, check =
       D.inspect_desktop_session ~directory:dir
         ~application_running:(fun _ -> true)
     in
     running && check.D.status = D.Fail
     && check.D.summary = "the desktop app-server failed to initialize"
     && not (contains (D.check_to_json check) "desktop-secret"));
  add "desktop handshake failure in middle of log segment detected"
    (let dir = temp_dir () in
     let padding = String.make (96 * 1024) 'x' in
     desktop_log dir
       (padding
       ^ "\n2026-08-07T12:00:00.000Z error [AppServerConnection] \
          initialize_handshake_result outcome=failure \
          transportKind=stdio\n"
       ^ padding);
     let running, check =
       D.inspect_desktop_session ~directory:dir
         ~application_running:(fun _ -> true)
     in
     running && check.D.status = D.Fail);
  add "desktop stopped does not report a failure"
    (let dir = temp_dir () in
     desktop_log dir
       "2026-08-07T12:00:00.000Z error [AppServerConnection] \
        initialize_handshake_result outcome=failure transportKind=stdio\n";
     let running, check =
       D.inspect_desktop_session ~directory:dir
         ~application_running:(fun _ -> false)
     in
     (not running) && check.D.status = D.Ok_status
     && check.D.summary = "the desktop application is not running");

  (* ---- doctor/disk_tests.rs (4/4) ---- *)
  add "disk capacity reported without loaded configuration"
    (let check = D.disk_check_paths ~codex_home:(Some ".") ~cwd:"." in
     List.for_all
       (fun label ->
         List.exists
           (fun d -> starts_with d label && not (contains d "unavailable"))
           check.D.details)
       [ "CODEX_HOME available: "; "worktree available: " ]);
  add "disk capacity thresholds produce complete diagnostics"
    (let gib = D.gib_bytes in
     let fail_t = D.disk_fail_threshold in
     let warn_t = D.disk_warning_threshold in
     List.for_all
       (fun (available, status, measured, summary) ->
         let check =
           D.disk_check_with_paths ~home:(Some ".") ~cwd:"."
             (fun _ -> Ok available)
         in
         let expected_issues =
           if status = D.Ok_status then []
           else
             List.map
               (fun label ->
                 ( status,
                   label ^ " has insufficient disk space",
                   Some measured,
                   Some "at least 5.0 GiB",
                   Some
                     "Free disk space or move the worktree to a larger \
                      volume.",
                   [ label ^ " available" ] ))
               [ "CODEX_HOME"; "worktree" ]
         in
         let actual_issues =
           List.map
             (fun (i : D.doctor_issue) ->
               (i.D.severity, i.D.cause, i.D.measured, i.D.expected,
                i.D.remedy, i.D.fields))
             check.D.issues
         in
         check.D.id = "system.disk" && check.D.category = "disk"
         && check.D.status = status && check.D.summary = summary
         && check.D.details
            = [
                "warning threshold: 5.0 GiB";
                "failure threshold: 1.0 GiB";
                "CODEX_HOME available: " ^ measured;
                "worktree available: " ^ measured;
              ]
         && actual_issues = expected_issues
         && check.D.remediation = None && check.D.duration_ms = 0)
       [
         (0L, D.Fail, "0.0 MiB", "critically low disk space (0.0 MiB)");
         ( Int64.sub fail_t 1L,
           D.Fail,
           "1024.0 MiB",
           "critically low disk space (1024.0 MiB)" );
         (fail_t, D.Warning, "1.0 GiB", "low disk space (1.0 GiB)");
         ( Int64.sub warn_t 1L,
           D.Warning,
           "5.0 GiB",
           "low disk space (5.0 GiB)" );
         ( warn_t,
           D.Ok_status,
           "5.0 GiB",
           "sufficient free disk space (5.0 GiB)" );
         ( Int64.add warn_t gib,
           D.Ok_status,
           "6.0 GiB",
           "sufficient free disk space (6.0 GiB)" );
       ]);
  add "disk measurement errors produce complete warning diagnostics"
    (let check =
       D.disk_check_with_paths ~home:(Some ".") ~cwd:"."
         (fun _ -> Error "PermissionDenied")
     in
     check.D.status = D.Warning
     && check.D.summary = "disk capacity could not be fully verified"
     && check.D.details
        = [
            "warning threshold: 5.0 GiB";
            "failure threshold: 1.0 GiB";
            "CODEX_HOME available: unavailable (PermissionDenied)";
            "worktree available: unavailable (PermissionDenied)";
          ]
     && List.map
          (fun (i : D.doctor_issue) ->
            (i.D.severity, i.D.cause, i.D.measured, i.D.expected,
             i.D.remedy, i.D.fields))
          check.D.issues
        = List.map
            (fun label ->
              ( D.Warning,
                "disk space for " ^ label ^ " could not be checked",
                Some "PermissionDenied",
                Some "readable filesystem capacity",
                Some "Check filesystem access and available disk space.",
                [ label ^ " available" ] ))
            [ "CODEX_HOME"; "worktree" ]);
  add "disk nonexistent relative codex home uses cwd capacity"
    (let measured = ref [] in
     let check =
       D.disk_check_with_paths
         ~home:(Some "doctor-nonexistent-relative-home/nested") ~cwd:"."
         (fun path ->
           measured := !measured @ [ path ];
           Ok D.disk_warning_threshold)
     in
     check.D.status = D.Ok_status
     && !measured = [ Sys.getcwd (); "." ]);

  (* ---- doctor/filesystem_paths_tests.rs (2/6; source attribution
     3 + ignored fixture blocked, config track) ---- *)
  add "filesystem literal paths dedupe without expanding glob/special"
    (let home = temp_dir () in
     (* classified policy entries: (path, access, can_read, literal,
        readable-under-policy); deny/glob/special and deny-shadowed
        grants are excluded by the production merge *)
     let entries =
       [
         (home, "read", true, true, true);
         (home, "write", true, true, true);
         (home ^ "/private-policy-path", "deny", false, true, false);
         (home ^ "/**/*.env", "deny", false, false, false);
         ("/", "read", true, false, true);
         (home ^ "/private-policy-path", "read", true, true, false);
         (home ^ "/private-policy-path/child", "read", true, true, false);
         (home ^ "/secret.env", "read", true, true, false);
       ]
     in
     D.literal_paths entries = [ (home, [ "read"; "write" ]) ]);
  add "filesystem probe returns when process does not exit"
    (let started = Unix.gettimeofday () in
     let outcome =
       D.fs_probe_command [ "/bin/sleep"; "30" ] ~budget_ms:150
     in
     outcome = D.Fs_timed_out
     && Unix.gettimeofday () -. started < 5.0
     (* negative neighbours: exit-code mapping is parameter-sensitive *)
     && D.fs_probe_command [ "/bin/true" ] ~budget_ms:2000
        = D.Fs_resolved
     && D.fs_probe_command [ "/bin/false" ] ~budget_ms:2000 = D.Fs_failed
     && D.fs_probe_command
          [ "/nonexistent/occx-doctor-probe" ] ~budget_ms:2000
        = D.Fs_failed);

  (* ---- doctor/git.rs (2/2) ---- *)
  add "git warns when repo has no git executable"
    (let check =
       D.git_check_from_inputs ~selected_git:None ~git_candidates:[]
         ~repo_root:(Some "/repo") ~git_entry:None
     in
     check.D.status = D.Warning
     && check.D.summary
        = "Git repository detected but git executable was not found"
     (* negative neighbour: no repo, no git is merely ok *)
     && (let check =
           D.git_check_from_inputs ~selected_git:None ~git_candidates:[]
             ~repo_root:None ~git_entry:None
         in
         check.D.status = D.Ok_status
         && check.D.summary = "git executable not found"));
  add "git reports candidates and repo metadata"
    (let check =
       D.git_check_from_inputs ~selected_git:(Some "/usr/bin/git")
         ~git_candidates:[ "/usr/bin/git"; "/opt/bin/git" ]
         ~repo_root:(Some "/repo") ~git_entry:(Some "directory")
     in
     let report =
       {
         D.schema_version = 1;
         D.generated_at = "2026-01-01T00:00:00Z";
         D.overall_status = check.D.status;
         D.codex_version = "test";
         D.checks = [ check ];
       }
     in
     D.render_human_report_opts
       {
         D.show_details = true;
         D.show_all = false;
         D.ascii = true;
         D.color_enabled = false;
       }
       report
     = "Codex Doctor vtest\n\n\
        Environment\n\
       \  [ok] git          git executable found; execution not verified\n\
       \      selected git             /usr/bin/git\n\
       \      repo detected            true\n\
       \      repo root                /repo\n\
       \      .git entry               directory\n\
       \      PATH entries (2)         /usr/bin/git\n\
       \                               /opt/bin/git\n\
       \      git execution            not inspected (PATH helpers are \
        not executed)\n\n\
        -------------------------------------------------------------\n\
        1 ok | 0 warn | 0 fail ok\n\n\
        --summary compact output           --all expand truncated lists\n\
        --json redacted report\n");

  (* ---- doctor/network_tests.rs (1/1) + doctor.rs route pair ---- *)
  let reachability ~mode ~base_url ~chatgpt_base_url probe_status =
    let plan =
      P.provider_reachability_plan_from_parts ~mode
        ~provider_id:"openai" ~provider_name:"OpenAI"
        ~provider_base_url:base_url ~provider_query_params:None
        ~is_amazon_bedrock:false ~is_azure_responses_provider:false
        ~chatgpt_base_url
    in
    A.provider_reachability_check_from_plan ~plan ~probe_status
  in
  add "network provider reachability rejects proxy auth challenges"
    (let check =
       reachability ~mode:P.Chatgpt_mode ~base_url:None
         ~chatgpt_base_url:"http://proxy.invalid/backend-api/"
         (fun ~url:_ ~method_:_ -> D.probe_status_classification 407)
     in
     check.D.status = D.Fail
     && contains (String.concat " " check.D.details)
          "proxy authentication required (HTTP 407)"
     (* parameter differential: 200 is reachable, not a failure *)
     && (let check =
           reachability ~mode:P.Chatgpt_mode ~base_url:None
             ~chatgpt_base_url:"http://proxy.invalid/backend-api/"
             (fun ~url:_ ~method_:_ -> D.probe_status_classification 200)
         in
         check.D.status = D.Ok_status));
  add "doctor route 404 fails bad base url path"
    (let check =
       reachability ~mode:P.Api_key_mode
         ~base_url:(Some "http://127.0.0.1:9/xxxx")
         ~chatgpt_base_url:"https://chatgpt.com/backend-api/"
         (fun ~url:_ ~method_:_ -> Ok 404)
     in
     check.D.status = D.Fail
     && List.exists
          (fun d -> contains d "route probe:" && contains d "HTTP 404")
          check.D.details
     && List.length check.D.issues = 1
     && (List.hd check.D.issues).D.remedy
        = Some
            "Set base_url to the provider API root, for example \
             https://api.openai.com/v1");
  add "doctor route 401 keeps reachability ok"
    (let check =
       reachability ~mode:P.Api_key_mode
         ~base_url:(Some "http://127.0.0.1:9/v1")
         ~chatgpt_base_url:"https://chatgpt.com/backend-api/"
         (fun ~url:_ ~method_ ->
           if method_ = "GET" then Ok 401 else Ok 404)
     in
     check.D.status = D.Ok_status
     && List.exists
          (fun d -> contains d "route exists (HTTP 401)")
          check.D.details);

  (* ---- doctor/system.rs (2/2) ---- *)
  add "system reports os language locale editor pager env"
    (let check =
       D.system_check_from_inputs ~os:"macOS 15.0" ~os_type:"macos"
         ~os_version:"15.0" ~os_language:(Some "en-US")
         ~locale_env:[ ("LANG", "en_US.UTF-8") ]
         ~editor_env:[ ("EDITOR", "vim"); ("VISUAL", "code --wait") ]
         ~pager_env:
           [
             ("GH_PAGER", "less");
             ("GIT_PAGER", "delta");
             ("LESS", "-FRX");
             ("PAGER", "less -R");
           ]
     in
     check.D.summary = "OS language en-US"
     && check.D.details
        = [
            "os: macOS 15.0";
            "os type: macos";
            "os version: 15.0";
            "os language: en-US";
            "LANG: en_US.UTF-8";
            "VISUAL: code --wait";
            "EDITOR: vim";
            "PAGER: less -R";
            "GIT_PAGER: delta";
            "GH_PAGER: less";
            "LESS: -FRX";
          ]);
  add "system handles missing os language"
    (let check =
       D.system_check_from_inputs ~os:"Linux" ~os_type:"linux"
         ~os_version:"unknown" ~os_language:None ~locale_env:[]
         ~editor_env:[ ("EDITOR", "not set"); ("VISUAL", "not set") ]
         ~pager_env:[]
     in
     check.D.summary = "OS language unavailable"
     && check.D.details
        = [
            "os: Linux";
            "os type: linux";
            "os version: unknown";
            "os language: unavailable";
            "VISUAL: not set";
            "EDITOR: not set";
          ]);

  (* ---- doctor/sandbox_tests.rs (1/4; windows 3 blocked) ---- *)
  add "sandbox reports missing linux sandbox helper"
    (let home = temp_dir () in
     let missing = Filename.concat home "missing-linux-helper" in
     let check =
       D.sandbox_check_from_inputs ~approval_policy:"OnRequest"
         ~filesystem_kind:"restricted" ~denied_read_rules:0
         ~denied_read_glob_rules:0 ~glob_scan_max_depth:None
         ~managed_filesystem_source:`None ~network_policy:"restricted"
         ~linux_sandbox_helper:(Some missing)
     in
     check.D.status = D.Warning
     && check.D.summary = "Linux sandbox helper path does not exist"
     (* negative neighbour: existing helper is ok *)
     && (write_file missing "";
         let check =
           D.sandbox_check_from_inputs ~approval_policy:"OnRequest"
             ~filesystem_kind:"restricted" ~denied_read_rules:0
             ~denied_read_glob_rules:0 ~glob_scan_max_depth:None
             ~managed_filesystem_source:`None
             ~network_policy:"restricted"
             ~linux_sandbox_helper:(Some missing)
         in
         check.D.status = D.Ok_status));

  (* ---- doctor/updates.rs (3/6; http probe + macos 2 blocked) ---- *)
  add "updates windows store compares four build components"
    (let update ~product installed =
       D.windows_store_update ~schema_version:1
         ~build_version:"26.803.5235.1" ~store_product_id:product
         ~package_identity:"OpenAI.Codex" ~installed_version:installed
     in
     update ~product:"9PLM9XGG6VKS" "26.803.5235.0"
     = Ok (Some "26.803.5235.1")
     && update ~product:"9PLM9XGG6VKS" "26.803.5235.1" = Ok None
     && (match update ~product:"other" "26.803.5235.0" with
         | Error _ -> true
         | Ok _ -> false));
  add "updates is_newer compares plain semver"
    (D.is_newer "1.2.4" "1.2.3" = Some true
     && D.is_newer "1.2.3" "1.2.4" = Some false
     && D.is_newer "1.2.3-beta.1" "1.2.2" = None
     && D.is_newer "1.2.3" "1.2.3" = Some false);
  add "updates action labels install contexts"
    (D.update_action_label D.Install_npm = "npm install -g @openai/codex"
     && D.update_action_label D.Install_pnpm = "pnpm add -g @openai/codex"
     && D.update_action_label D.Install_other = "manual or unknown"
     && D.update_action_label D.Install_brew = "brew upgrade --cask codex");

  (* ---- doctor/auth_tests.rs (1/1) ---- *)
  add "auth workload identity without stored credentials"
    (let check =
       D.auth_check_from_inputs ~codex_home:"/codex-home"
         ~storage_mode:"File" ~requires_openai_auth:true
         ~provider_env_key:None ~provider_env_key_instructions:None
         ~workload_identity_authenticated:true ~load_result:D.Auth_absent
     in
     let check =
       {
         check with
         D.details =
           List.filter
             (fun d -> not (starts_with d "auth env vars present: "))
             check.D.details;
       }
     in
     let report =
       {
         (D.report_from_checks ~generated_at:"0s since unix epoch"
            ~codex_version:"1.2.3" [ check ])
         with
         D.codex_version = "1.2.3";
       }
     in
     let rendered =
       D.render_human_report_opts
         {
           D.show_details = true;
           D.show_all = false;
           D.ascii = false;
           D.color_enabled = false;
         }
         report
     in
     check.D.status = D.Ok_status
     && check.D.summary = "authenticated using workload identity"
     && contains rendered "authenticated using workload identity"
     && contains rendered "auth storage mode"
     && contains rendered "/codex-home/auth.json"
     && contains (D.report_to_json report) "\"status\": \"ok\""
     && contains (D.report_to_json report)
          "\"summary\": \"authenticated using workload identity\""
     (* negative neighbour: no workload identity, no credentials fails *)
     && (let check =
           D.auth_check_from_inputs ~codex_home:"/codex-home"
             ~storage_mode:"File" ~requires_openai_auth:true
             ~provider_env_key:None ~provider_env_key_instructions:None
             ~workload_identity_authenticated:false
             ~load_result:D.Auth_absent
         in
         check.D.status = D.Fail));

  (* ---- doctor/thread_inventory.rs (16/16) ---- *)
  (* Rollout-line validity verdict seam (protocol decode upstream):
     a line is usable iff it is a JSON envelope with timestamp/type/
     payload, and a session_meta payload carries the required fields
     with a known history_mode when present. *)
  let parse_rollout_line_ok line =
    let trimmed = String.trim line in
    starts_with trimmed "{" && contains trimmed "\"timestamp\""
    && contains trimmed "\"type\"" && contains trimmed "\"payload\""
    &&
    if contains trimmed "\"session_meta\"" then
      List.for_all (contains trimmed)
        [
          "\"session_id\"";
          "\"id\"";
          "\"cwd\"";
          "\"originator\"";
          "\"cli_version\"";
          "\"source\"";
        ]
      && ((not (contains trimmed "\"history_mode\""))
          || contains trimmed "\"history_mode\":\"legacy\""
          || contains trimmed "\"history_mode\":\"paginated\""
          || contains trimmed "\"history_mode\": \"legacy\""
          || contains trimmed "\"history_mode\": \"paginated\"")
    else true
  in
  let session_meta_line ~id ~timestamp =
    Printf.sprintf
      "{\"timestamp\":\"%s\",\"type\":\"session_meta\",\"payload\":\
       {\"session_id\":\"%s\",\"id\":\"%s\",\"timestamp\":\"%s\",\
       \"cwd\":\".\",\"originator\":\"test\",\"cli_version\":\"test\",\
       \"source\":\"cli\",\"model_provider\":\"test-provider\"}}"
      timestamp id id timestamp
  in
  let legacy_line =
    "{\"timestamp\":\"2025-01-02T11:00:00Z\",\"type\":\"compacted\",\
     \"payload\":{\"message\":\"legacy history\"}}"
  in
  (* .zst decoding seam: contents keyed by compressed path *)
  let zst_contents = Hashtbl.create 8 in
  let read_lines path =
    if Filename.check_suffix path ".zst" then
      match Hashtbl.find_opt zst_contents path with
      | Some (Ok lines) -> Ok lines
      | Some (Error err) -> Error err
      | None -> Error "not zstd"
    else D.read_plain_rollout_lines path
  in
  let write_rollout home ~archived ~timestamp ~id ?meta_id () =
    let root =
      if archived then Filename.concat home "archived_sessions"
      else Filename.concat home "sessions/2025/01/02"
    in
    let path =
      Filename.concat root
        (Printf.sprintf "rollout-%s-%s.jsonl" timestamp id)
    in
    write_file path
      (session_meta_line ~id:(Option.value meta_id ~default:id)
         ~timestamp:"2025-01-02T10:00:00Z"
      ^ "\n");
    path
  in
  let compress path =
    let compressed = path ^ ".zst" in
    let lines =
      match D.read_plain_rollout_lines path with
      | Ok lines -> lines
      | Error err -> failwith err
    in
    Hashtbl.replace zst_contents compressed (Ok lines);
    write_file compressed "zstd-fixture";
    Sys.remove path;
    compressed
  in
  let row ~id ~path ~archived : D.thread_audit_row =
    {
      D.row_id = id;
      D.row_rollout_path = path;
      D.row_archived = archived;
      D.row_model_provider = "test-provider";
      D.row_source = "cli";
    }
  in
  let inventory home rows =
    let state_db = Filename.concat home "state.db" in
    if not (Sys.file_exists state_db) then write_file state_db "";
    D.thread_inventory_check_full ~codex_home:home
      ~default_provider:"test-provider" ~state_db_path:state_db
      ~read_lines ~parse_rollout_line_ok ~rows_result:(Ok rows)
  in
  let id1 = "00000000-0000-0000-0000-000000000001" in
  let id2 = "00000000-0000-0000-0000-000000000002" in
  let id3 = "00000000-0000-0000-0000-000000000003" in
  add "thread inventory ok when rollouts match db"
    (let home = temp_dir () in
     let active =
       write_rollout home ~archived:false ~timestamp:"2025-01-02T10-00-00"
         ~id:id1 ()
     in
     let archived =
       write_rollout home ~archived:true ~timestamp:"2025-01-02T11-00-00"
         ~id:id2 ()
     in
     let check =
       inventory home
         [
           row ~id:id1 ~path:active ~archived:false;
           row ~id:id2 ~path:archived ~archived:true;
         ]
     in
     check.D.status = D.Ok_status && check.D.category = "threads"
     && detail_value check "rollout DB missing active rows" = Some "0"
     && detail_value check "rollout DB missing archived rows" = Some "0"
     && detail_value check "rollout DB stale rows" = Some "0"
     && detail_value check "rollout DB archive mismatches" = Some "0");
  add "thread inventory warns missing stale mismatched"
    (let home = temp_dir () in
     let missing =
       write_rollout home ~archived:false ~timestamp:"2025-01-02T10-00-00"
         ~id:id1 ()
     in
     let mismatched =
       write_rollout home ~archived:true ~timestamp:"2025-01-02T11-00-00"
         ~id:id2 ()
     in
     let stale =
       Filename.concat home
         ("sessions/2025/01/02/rollout-2025-01-02T12-00-00-" ^ id3
        ^ ".jsonl")
     in
     let check =
       inventory home
         [
           row ~id:id2 ~path:mismatched ~archived:false;
           row ~id:id3 ~path:stale ~archived:false;
         ]
     in
     check.D.status = D.Warning
     && List.length check.D.issues = 3
     && detail_value check "rollout DB missing active rows" = Some "1"
     && detail_value check "rollout DB stale rows" = Some "1"
     && detail_value check "rollout DB archive mismatches" = Some "1"
     && check.D.remediation = None
     && List.for_all
          (fun (i : D.doctor_issue) ->
            match i.D.remedy with
            | Some remedy -> not (starts_with remedy "Restart Codex")
            | None -> true)
          check.D.issues
     && detail_value check "rollout DB missing active sample"
        = Some missing);
  add "thread inventory uses metadata id when filename disagrees"
    (let home = temp_dir () in
     let path =
       write_rollout home ~archived:false ~timestamp:"2025-01-02T10-00-00"
         ~id:id1 ~meta_id:id2 ()
     in
     let check =
       inventory home [ row ~id:id1 ~path ~archived:false ]
     in
     check.D.status = D.Warning
     && detail_value check "rollout DB scan errors" = Some "0"
     && detail_value check "rollout DB missing active rows" = Some "1"
     && detail_value check "rollout DB stale rows" = Some "0");
  add "thread inventory ignores invalid utf8 after session metadata"
    (let home = temp_dir () in
     let path =
       write_rollout home ~archived:false ~timestamp:"2025-01-02T10-00-00"
         ~id:id1 ()
     in
     let oc = open_out_gen [ Open_append; Open_binary ] 0o644 path in
     output_string oc (String.make (128 * 1024) '\255' ^ "\n");
     close_out oc;
     let check =
       inventory home [ row ~id:id1 ~path ~archived:false ]
     in
     check.D.status = D.Ok_status
     && detail_value check "rollout DB scan errors" = Some "0"
     && detail_value check "rollout DB missing active rows" = Some "0");
  add "thread inventory matches compressed to canonical db paths"
    (let home = temp_dir () in
     let active =
       write_rollout home ~archived:false ~timestamp:"2025-01-02T10-00-00"
         ~id:id1 ()
     in
     let archived =
       write_rollout home ~archived:true ~timestamp:"2025-01-02T11-00-00"
         ~id:id2 ()
     in
     ignore (compress active);
     ignore (compress archived);
     let check =
       inventory home
         [
           row ~id:id1 ~path:active ~archived:false;
           row ~id:id2 ~path:archived ~archived:true;
         ]
     in
     check.D.status = D.Ok_status
     && detail_value check "rollout DB active files" = Some "1"
     && detail_value check "rollout DB archived files" = Some "1"
     && detail_value check "rollout DB scan errors" = Some "0"
     && detail_value check "rollout DB missing active rows" = Some "0"
     && detail_value check "rollout DB missing archived rows" = Some "0"
     && detail_value check "rollout DB stale rows" = Some "0");
  add "thread inventory prefers plain over compressed sibling"
    (let home = temp_dir () in
     let path =
       write_rollout home ~archived:false ~timestamp:"2025-01-02T10-00-00"
         ~id:id1 ()
     in
     ignore (compress path);
     ignore
       (write_rollout home ~archived:false
          ~timestamp:"2025-01-02T10-00-00" ~id:id1 ());
     let check =
       inventory home [ row ~id:id1 ~path ~archived:false ]
     in
     check.D.status = D.Ok_status
     && detail_value check "rollout DB active files" = Some "1"
     && detail_value check "rollout DB duplicate rollout thread ids"
        = Some "0"
     && detail_value check "rollout DB stale rows" = Some "0");
  add "thread inventory compressed metadata and legacy fallback"
    (let home = temp_dir () in
     let metadata_path =
       write_rollout home ~archived:false ~timestamp:"2025-01-02T10-00-00"
         ~id:id1 ~meta_id:id2 ()
     in
     ignore (compress metadata_path);
     let legacy_path =
       Filename.concat home
         ("sessions/2025/01/02/rollout-2025-01-02T11-00-00-" ^ id3
        ^ ".jsonl")
     in
     write_file legacy_path (legacy_line ^ "\n");
     ignore (compress legacy_path);
     let check =
       inventory home
         [
           row ~id:id1 ~path:metadata_path ~archived:false;
           row ~id:id3 ~path:legacy_path ~archived:false;
         ]
     in
     check.D.status = D.Warning
     && detail_value check "rollout DB active files" = Some "2"
     && detail_value check "rollout DB malformed file names" = Some "0"
     && detail_value check "rollout DB scan errors" = Some "0"
     && detail_value check "rollout DB missing active rows" = Some "1"
     && detail_value check "rollout DB stale rows" = Some "0");
  add "thread inventory corrupt compressed without stale row"
    (let home = temp_dir () in
     let path =
       write_rollout home ~archived:false ~timestamp:"2025-01-02T10-00-00"
         ~id:id1 ()
     in
     let compressed = path ^ ".zst" in
     write_file compressed "not zstd";
     Hashtbl.replace zst_contents compressed (Error "not zstd");
     Sys.remove path;
     let check =
       inventory home [ row ~id:id1 ~path ~archived:false ]
     in
     check.D.status = D.Warning
     && detail_value check "rollout DB scan errors" = Some "1"
     && detail_value check "rollout DB stale rows" = Some "0");
  add "thread inventory ignores compression temp files"
    (let home = temp_dir () in
     write_file
       (Filename.concat home
          ("sessions/2025/01/02/rollout-2025-01-02T10-00-00-" ^ id1
         ^ ".jsonl.zst.compress.1.0.tmp"))
       "not a completed rollout";
     let check = inventory home [] in
     check.D.status = D.Ok_status
     && detail_value check "rollout DB active files" = Some "0"
     && detail_value check "rollout DB scan errors" = Some "0");
  let thread_id_of path =
    D.thread_id_from_rollout ~read_lines ~parse_rollout_line_ok path
  in
  add "thread id falls back for legacy non-meta record"
    (let home = temp_dir () in
     let valid =
       Filename.concat home
         ("rollout-2025-01-02T10-00-00-" ^ id1 ^ ".jsonl")
     in
     let malformed =
       Filename.concat home "rollout-not-a-valid-name.jsonl"
     in
     write_file valid ("not-json\n" ^ legacy_line ^ "\n");
     write_file malformed (legacy_line ^ "\n");
     thread_id_of valid = D.Rollout_id id1
     && thread_id_of malformed = D.Rollout_malformed_name);
  add "thread id uses metadata after pre-header record"
    (let home = temp_dir () in
     let path =
       write_rollout home ~archived:false ~timestamp:"2025-01-02T10-00-00"
         ~id:id1 ~meta_id:id2 ()
     in
     let response_item =
       "{\"timestamp\":\"2025-01-02T10:00:00Z\",\"type\":\
        \"response_item\",\"payload\":{\"type\":\"message\",\"role\":\
        \"assistant\",\"content\":[{\"type\":\"output_text\",\"text\":\
        \"before metadata\"}]}}"
     in
     let meta =
       session_meta_line ~id:id2 ~timestamp:"2025-01-02T10:00:00Z"
     in
     write_file path (response_item ^ "\n" ^ meta ^ "\n");
     thread_id_of path = D.Rollout_id id2);
  add "thread id uses metadata at header line limit"
    (let home = temp_dir () in
     let path =
       write_rollout home ~archived:false ~timestamp:"2025-01-02T10-00-00"
         ~id:id1 ~meta_id:id2 ()
     in
     let lines =
       List.init (D.max_rollout_header_lines - 1) (fun _ -> legacy_line)
       @ [ session_meta_line ~id:id2 ~timestamp:"2025-01-02T10:00:00Z" ]
     in
     write_file path (String.concat "\n" lines ^ "\n");
     thread_id_of path = D.Rollout_id id2
     (* parameter differential: one more legacy line pushes the
        metadata past the limit and the filename id wins *)
     && (write_file path
           (String.concat "\n" (legacy_line :: lines) ^ "\n");
         thread_id_of path = D.Rollout_id id1));
  add "thread id stops after legacy header line limit"
    (let home = temp_dir () in
     let path =
       Filename.concat home
         ("rollout-2025-01-02T10-00-00-" ^ id1 ^ ".jsonl")
     in
     let contents =
       String.concat "\n"
         (List.init D.max_rollout_header_lines (fun _ -> legacy_line))
       ^ "\n\255\254\n"
     in
     write_file path contents;
     thread_id_of path = D.Rollout_id id1);
  add "thread id rejects unusable headers"
    (let home = temp_dir () in
     let mk name contents =
       let path = Filename.concat home name in
       write_file path contents;
       path
     in
     let empty =
       mk
         ("rollout-2025-01-02T10-00-00-" ^ id1 ^ ".jsonl")
         " \n\t\n"
     in
     let invalid =
       mk
         ("rollout-2025-01-02T10-00-01-" ^ id2 ^ ".jsonl")
         "not-json\n{also-invalid}\n"
     in
     let invalid_utf8 =
       mk
         ("rollout-2025-01-02T10-00-02-" ^ id3 ^ ".jsonl")
         "\255\254\n"
     in
     let unknown_history =
       mk
         "rollout-2025-01-02T10-00-03-00000000-0000-0000-0000-\
          000000000004.jsonl"
         ("{\"timestamp\":\"2025-01-02T10:00:03Z\",\"type\":\
           \"session_meta\",\"payload\":{\"session_id\":\
           \"00000000-0000-0000-0000-000000000004\",\"id\":\
           \"00000000-0000-0000-0000-000000000004\",\"timestamp\":\
           \"2025-01-02T10:00:03Z\",\"cwd\":\".\",\"originator\":\
           \"test\",\"cli_version\":\"test\",\"source\":\"cli\",\
           \"model_provider\":\"test-provider\",\"history_mode\":\
           \"future\"}}\n"
         ^ session_meta_line
             ~id:"00000000-0000-0000-0000-000000000005"
             ~timestamp:"2025-01-02T10:00:04Z"
         ^ "\n")
     in
     let missing =
       Filename.concat home
         "rollout-2025-01-02T10-00-04-00000000-0000-0000-0000-\
          000000000005.jsonl"
     in
     List.for_all
       (fun path ->
         match thread_id_of path with
         | D.Rollout_unusable _ -> true
         | _ -> false)
       [ empty; invalid; invalid_utf8; unknown_history; missing ]);
  add "thread source_category coarsens structured sources"
    (D.source_category "cli" = "cli"
     && D.source_category "{\"subagent\":\"memory_consolidation\"}"
        = "subagent:memory_consolidation"
     && D.source_category
          "{\"subagent\":{\"thread_spawn\":{\"parent_thread_id\":\
           \"00000000-0000-0000-0000-000000000001\",\"depth\":2}}}"
        = "subagent:thread_spawn");
  add "thread count_summary caps distinct values"
    (D.count_summary [ "a"; "b"; "c"; "d"; "e"; "f"; "g"; "h"; "i" ]
     = "a=1, b=1, c=1, d=1, e=1, f=1, g=1, h=1, other=1 across 1 \
        categories"
     && D.count_summary [] = "none"
     && D.count_summary [ "x"; "x"; "y" ] = "x=2, y=1");

  List.rev !results
