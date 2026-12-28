(* Cli unit-test surface, eleventh executable-pinning round
   (2026-12-26; upstream 52baeae).  Cluster: the
   debug_sandbox config half previously registered blocked
   on ConfigBuilder -- debug_sandbox.rs 9 +
   debug_sandbox/cloud_config_tests.rs 2.

   Registry (cli line only, no cross-track sum):
   - Denominator 447; pinned before: 405; remaining was 42.
   - This round: +11 pinned executably.  Cumulative pinned:
     416 of 447.  Remaining: 31.
   - Remaining clusters, not fake-pinned: mcp 7, login 5,
     main 5, platform arg0/pid/dev-drive/windows-update 9,
     logs_client 2, daemon 1, exec tracing 2,
     filesystem_paths blocked_probe_fixture 1 (ignored
     subprocess fixture by upstream design).  Note: those
     cluster sizes sum to 32, one more than 447 - 416;
     the round-10 cluster enumeration already summed one
     over its stated remainder, so one cluster is
     over-counted by 1 -- registered for re-census, not
     silently adjusted; denominator arithmetic governs.
   - Lion classes: B mock-IO at the classified config
     seams with real filesystem fixtures (config.toml,
     profile config, requirements.toml, auth.json, bundle
     cache) and a real localhost socket for the cloud
     bundle fetch; A pure policy resolution (extends,
     legacy projection, application-network verdicts).
   - Fail-open sweep: unknown profile and extends cycle
     are hard errors, never a permissive fallback;
     malformed TOML errors instead of reading as empty
     config; application-network denial happens before
     any connection (server saw zero requests) with the
     exact upstream message; ignored managed requirements
     never apply the cloud profile or its network grant;
     ambient sandbox_mode is not inherited by legacy
     debug-sandbox invocations (read-only pin).
   - Parameter differentials pinned alongside: profile vs
     legacy reference builds, explicit legacy override vs
     default, builtin vs named vs cloud-managed profile,
     Include vs Ignore managed mode, denied vs allowed
     bundle fetch, sandbox-state skip vs bootstrap.

   Assertions are upstream input -> output/status/error
   semantics 1:1, never loosened. *)

open Codex_cli_parse

module D = Debug_sandbox_config

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let temp_dir tag =
  let base = Filename.get_temp_dir_name () in
  let rec go attempt =
    let path =
      Printf.sprintf "%s/occx-ut11-cli-%s-%d-%d" base tag (Unix.getpid ())
        attempt
    in
    try
      Unix.mkdir path 0o700;
      path
    with Unix.Unix_error (Unix.EEXIST, _, _) -> go (attempt + 1)
  in
  go 0

let rec remove_tree path =
  if Sys.file_exists path || (try ignore (Unix.lstat path); true with _ -> false)
  then
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        Array.iter
          (fun entry -> remove_tree (Filename.concat path entry))
          (Sys.readdir path);
        Unix.rmdir path
    | _ -> Sys.remove path

let mkdir_all path =
  let rec go p =
    if p = "" || p = "/" || Sys.file_exists p then ()
    else (
      go (Filename.dirname p);
      try Unix.mkdir p 0o777 with Unix.Unix_error (Unix.EEXIST, _, _) -> ())
  in
  go path

let write_file path content =
  mkdir_all (Filename.dirname path);
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let text = really_input_string ic len in
  close_in ic;
  text

let cloud_requirements =
  "default_permissions = \"managed-cloud\"\n\n\
   [allowed_permission_profiles]\n\
   managed-cloud = true\n\n\
   [permissions.managed-cloud]\n\
   extends = \":workspace\"\n\n\
   [permissions.managed-cloud.network]\n\
   enabled = true\n"

let write_permissions_profile_config_to_path config_path docs private_ =
  mkdir_all private_;
  write_file config_path
    (Printf.sprintf
       "default_permissions = \"limited-read-test\"\n\
        [permissions.limited-read-test.filesystem]\n\
        \":minimal\" = \"read\"\n\
        \"%s\" = \"read\"\n\
        \"%s\" = \"none\"\n\
        \n\
        [permissions.limited-read-test.network]\n\
        enabled = true\n"
       docs private_)

let write_permissions_profile_config codex_home docs private_ =
  write_permissions_profile_config_to_path
    (Filename.concat codex_home "config.toml")
    docs private_

let build ~cli_overrides ~harness_mode ~codex_home ~managed_mode ~loader
    ~cloud_bundle =
  D.build_config ~cli_overrides
    ~harness:
      {
        D.default_harness_overrides with
        D.harness_sandbox_mode = harness_mode;
      }
    ~codex_home ~managed_mode ~loader ~cloud_bundle ~strict_config:false

let load ~cli_overrides ~permissions_profile ~cwd ~managed_mode ~loader
    ~codex_home ~cloud_bundle =
  D.load_debug_sandbox_config ~cli_overrides ~permissions_profile ~cwd
    ~managed_mode ~loader ~codex_home ~cloud_bundle ~strict_config:false

let ok_exn = function Ok v -> v | Error e -> failwith e

(* 1. debug_sandbox_honors_active_permission_profiles *)
let probe_active_profiles () =
  let codex_home = temp_dir "active-home" in
  let sandbox_paths = temp_dir "active-paths" in
  let docs = Filename.concat sandbox_paths "docs" in
  let private_ = Filename.concat docs "private" in
  write_permissions_profile_config codex_home docs private_;
  let profile_config =
    ok_exn
      (build ~cli_overrides:[] ~harness_mode:None ~codex_home
         ~managed_mode:D.Include ~loader:D.default_loader_overrides
         ~cloud_bundle:D.Bundle_default)
  in
  let legacy_config =
    ok_exn
      (build ~cli_overrides:[] ~harness_mode:(Some D.Read_only) ~codex_home
         ~managed_mode:D.Include ~loader:D.default_loader_overrides
         ~cloud_bundle:D.Bundle_default)
  in
  let config =
    ok_exn
      (load ~cli_overrides:[] ~permissions_profile:None ~cwd:None
         ~managed_mode:D.Include ~loader:D.default_loader_overrides
         ~codex_home ~cloud_bundle:D.Bundle_default)
  in
  let result =
    D.config_uses_permission_profiles config
    && profile_config.D.fs_policy <> legacy_config.D.fs_policy
    && config.D.fs_policy = profile_config.D.fs_policy
    && config.D.fs_policy <> legacy_config.D.fs_policy
    (* the profile entries themselves, incl. the deny *)
    && List.mem (D.entry ":minimal" D.Read) config.D.fs_policy.D.entries
    && List.mem (D.entry docs D.Read) config.D.fs_policy.D.entries
    && List.mem (D.entry private_ D.Deny) config.D.fs_policy.D.entries
    && config.D.network = D.Network_enabled
  in
  remove_tree codex_home;
  remove_tree sandbox_paths;
  result

(* 2. debug_sandbox_honors_config_profile_loader_overrides *)
let probe_profile_loader_overrides () =
  let codex_home = temp_dir "loader-home" in
  let sandbox_paths = temp_dir "loader-paths" in
  let docs = Filename.concat sandbox_paths "docs" in
  let private_ = Filename.concat docs "private" in
  let profile_path = Filename.concat codex_home "work.config.toml" in
  write_permissions_profile_config_to_path profile_path docs private_;
  let loader =
    {
      D.default_loader_overrides with
      D.user_config_path = Some profile_path;
      D.user_config_profile = Some "work";
    }
  in
  let profile_config =
    ok_exn
      (build ~cli_overrides:[] ~harness_mode:None ~codex_home
         ~managed_mode:D.Include ~loader ~cloud_bundle:D.Bundle_default)
  in
  let read_only_config =
    ok_exn
      (build ~cli_overrides:[] ~harness_mode:(Some D.Read_only) ~codex_home
         ~managed_mode:D.Include ~loader:D.default_loader_overrides
         ~cloud_bundle:D.Bundle_default)
  in
  let config =
    ok_exn
      (load ~cli_overrides:[] ~permissions_profile:None ~cwd:None
         ~managed_mode:D.Include ~loader ~codex_home
         ~cloud_bundle:D.Bundle_default)
  in
  let result =
    D.config_uses_permission_profiles config
    && profile_config.D.fs_policy <> read_only_config.D.fs_policy
    && config.D.fs_policy = profile_config.D.fs_policy
  in
  remove_tree codex_home;
  remove_tree sandbox_paths;
  result

(* 3. debug_sandbox_honors_explicit_legacy_sandbox_mode
   (non-windows arm) *)
let probe_explicit_legacy () =
  let codex_home = temp_dir "legacy-home" in
  let cli_overrides = [ ("sandbox_mode", "workspace-write") ] in
  let workspace_write_config =
    ok_exn
      (build ~cli_overrides ~harness_mode:None ~codex_home
         ~managed_mode:D.Include ~loader:D.default_loader_overrides
         ~cloud_bundle:D.Bundle_default)
  in
  let read_only_config =
    ok_exn
      (build ~cli_overrides:[] ~harness_mode:(Some D.Read_only) ~codex_home
         ~managed_mode:D.Include ~loader:D.default_loader_overrides
         ~cloud_bundle:D.Bundle_default)
  in
  let config =
    ok_exn
      (load ~cli_overrides ~permissions_profile:None ~cwd:None
         ~managed_mode:D.Include ~loader:D.default_loader_overrides
         ~codex_home ~cloud_bundle:D.Bundle_default)
  in
  let result =
    workspace_write_config.D.fs_policy <> read_only_config.D.fs_policy
    && config.D.fs_policy = workspace_write_config.D.fs_policy
    && not (D.config_uses_permission_profiles config)
  in
  remove_tree codex_home;
  result

(* 4. debug_sandbox_defaults_legacy_configs_to_read_only
   + ambient sandbox_mode is not inherited *)
let probe_defaults_read_only () =
  let codex_home = temp_dir "default-home" in
  let read_only_config =
    ok_exn
      (build ~cli_overrides:[] ~harness_mode:(Some D.Read_only) ~codex_home
         ~managed_mode:D.Include ~loader:D.default_loader_overrides
         ~cloud_bundle:D.Bundle_default)
  in
  let config =
    ok_exn
      (load ~cli_overrides:[] ~permissions_profile:None ~cwd:None
         ~managed_mode:D.Include ~loader:D.default_loader_overrides
         ~codex_home ~cloud_bundle:D.Bundle_default)
  in
  let ambient_home = temp_dir "ambient-home" in
  write_file
    (Filename.concat ambient_home "config.toml")
    "sandbox_mode = \"workspace-write\"\n";
  let ambient_config =
    ok_exn
      (load ~cli_overrides:[] ~permissions_profile:None ~cwd:None
         ~managed_mode:D.Include ~loader:D.default_loader_overrides
         ~codex_home:ambient_home ~cloud_bundle:D.Bundle_default)
  in
  let result =
    (not (D.config_uses_permission_profiles config))
    && config.D.fs_policy = read_only_config.D.fs_policy
    && ambient_config.D.fs_policy = read_only_config.D.fs_policy
  in
  remove_tree codex_home;
  remove_tree ambient_home;
  result

(* 5. debug_sandbox_honors_explicit_builtin_permission_profile *)
let probe_builtin_profile () =
  let codex_home = temp_dir "builtin-home" in
  let config =
    ok_exn
      (load ~cli_overrides:[] ~permissions_profile:(Some ":workspace")
         ~cwd:None ~managed_mode:D.Ignore
         ~loader:D.default_loader_overrides ~codex_home
         ~cloud_bundle:D.Bundle_default)
  in
  let expected = D.workspace_write_policy in
  let result =
    List.for_all
      (fun e -> List.mem e config.D.fs_policy.D.entries)
      expected.D.entries
    && config.D.active_profile_id = Some ":workspace"
    && config.D.network = D.Network_restricted
  in
  remove_tree codex_home;
  result

(* 6. debug_sandbox_honors_explicit_cloud_managed_permission_profile *)
let probe_cloud_managed_profile () =
  let codex_home = temp_dir "cloud-home" in
  let config =
    ok_exn
      (load ~cli_overrides:[] ~permissions_profile:(Some "managed-cloud")
         ~cwd:None ~managed_mode:D.Include
         ~loader:D.without_managed_config_for_tests ~codex_home
         ~cloud_bundle:(D.Bundle_fixture cloud_requirements))
  in
  let result =
    config.D.active_profile_id = Some "managed-cloud"
    && config.D.network = D.Network_enabled
    && config.D.requirements_text = cloud_requirements
    (* extends :workspace entries preserved *)
    && List.for_all
         (fun e -> List.mem e config.D.fs_policy.D.entries)
         D.workspace_write_policy.D.entries
  in
  remove_tree codex_home;
  result

(* 7. debug_sandbox_ignores_cloud_managed_permission_profiles_by_default *)
let probe_ignores_cloud_by_default () =
  let codex_home = temp_dir "ignore-home" in
  let config =
    ok_exn
      (load ~cli_overrides:[] ~permissions_profile:(Some ":workspace")
         ~cwd:None ~managed_mode:D.Ignore
         ~loader:D.without_managed_config_for_tests ~codex_home
         ~cloud_bundle:(D.Bundle_fixture cloud_requirements))
  in
  let result =
    config.D.active_profile_id = Some ":workspace"
    && config.D.network = D.Network_restricted
    && config.D.requirements_text = ""
    && config.D.requirements_docs = []
  in
  remove_tree codex_home;
  result

(* 8. debug_sandbox_honors_explicit_named_permission_profile *)
let probe_named_profile () =
  let codex_home = temp_dir "named-home" in
  let sandbox_paths = temp_dir "named-paths" in
  let docs = Filename.concat sandbox_paths "docs" in
  let private_ = Filename.concat docs "private" in
  write_permissions_profile_config codex_home docs private_;
  let config =
    ok_exn
      (load ~cli_overrides:[]
         ~permissions_profile:(Some "limited-read-test") ~cwd:None
         ~managed_mode:D.Ignore ~loader:D.default_loader_overrides
         ~codex_home ~cloud_bundle:D.Bundle_default)
  in
  let expected =
    ok_exn
      (build
         ~cli_overrides:[ ("default_permissions", "limited-read-test") ]
         ~harness_mode:None ~codex_home ~managed_mode:D.Include
         ~loader:D.default_loader_overrides ~cloud_bundle:D.Bundle_default)
  in
  let result = config.D.fs_policy = expected.D.fs_policy in
  remove_tree codex_home;
  remove_tree sandbox_paths;
  result

(* 9. debug_sandbox_uses_explicit_cwd *)
let probe_explicit_cwd () =
  let codex_home = temp_dir "cwd-home" in
  let cwd = temp_dir "cwd-work" in
  let config =
    ok_exn
      (load ~cli_overrides:[] ~permissions_profile:(Some ":workspace")
         ~cwd:(Some cwd) ~managed_mode:D.Ignore
         ~loader:D.default_loader_overrides ~codex_home
         ~cloud_bundle:D.Bundle_default)
  in
  let result = config.D.cwd = cwd in
  remove_tree codex_home;
  remove_tree cwd;
  result

(* fail-open neighbours: unknown profile, extends cycle,
   malformed TOML are hard errors *)
let probe_fail_closed_neighbours () =
  let codex_home = temp_dir "closed-home" in
  let unknown =
    load ~cli_overrides:[] ~permissions_profile:(Some "no-such-profile")
      ~cwd:None ~managed_mode:D.Ignore ~loader:D.default_loader_overrides
      ~codex_home ~cloud_bundle:D.Bundle_default
  in
  write_file
    (Filename.concat codex_home "config.toml")
    "[permissions.a]\nextends = \"b\"\n[permissions.b]\nextends = \"a\"\n";
  let cycle =
    load ~cli_overrides:[] ~permissions_profile:(Some "a") ~cwd:None
      ~managed_mode:D.Ignore ~loader:D.default_loader_overrides ~codex_home
      ~cloud_bundle:D.Bundle_default
  in
  write_file (Filename.concat codex_home "config.toml") "not toml at all\n";
  let malformed =
    load ~cli_overrides:[] ~permissions_profile:None ~cwd:None
      ~managed_mode:D.Include ~loader:D.default_loader_overrides ~codex_home
      ~cloud_bundle:D.Bundle_default
  in
  let result =
    (match unknown with Error e -> contains e "unknown permission profile" | Ok _ -> false)
    && (match cycle with Error e -> contains e "cycle" | Ok _ -> false)
    && (match malformed with Error _ -> true | Ok _ -> false)
  in
  remove_tree codex_home;
  result

let base64url_encode s =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
  in
  let buf = Buffer.create (String.length s * 2) in
  let rec go i =
    if i < String.length s then
      let remaining = String.length s - i in
      let b0 = Char.code s.[i] in
      let b1 = if remaining > 1 then Char.code s.[i + 1] else 0 in
      let b2 = if remaining > 2 then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[b0 lsr 2];
      Buffer.add_char buf alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      if remaining > 1 then
        Buffer.add_char buf alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)];
      if remaining > 2 then Buffer.add_char buf alphabet.[b2 land 63];
      go (i + 3)
  in
  go 0;
  Buffer.contents buf

(* 10. sandbox_fetches_managed_profile_only_when_local_policy_allows_backend
   Real localhost socket; denied phase must not connect. *)
let probe_cloud_fetch_policy_gate () =
  let codex_home = temp_dir "fetch-home" in
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listener Unix.SO_REUSEADDR true;
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 4;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "no port"
  in
  let base_url = Printf.sprintf "http://127.0.0.1:%d/backend-api" port in
  write_file
    (Filename.concat codex_home "config.toml")
    (Printf.sprintf
       "cli_auth_credentials_store = \"file\"\nchatgpt_base_url = \"%s\"\n"
       base_url);
  let claims =
    "{\"https://api.openai.com/auth\":{\"chatgpt_plan_type\":\"enterprise\",\"chatgpt_user_id\":\"user-123\",\"chatgpt_account_id\":\"workspace-123\"}}"
  in
  let id_token =
    base64url_encode "{\"alg\":\"none\",\"typ\":\"JWT\"}"
    ^ "." ^ base64url_encode claims ^ "." ^ base64url_encode "signature"
  in
  write_file
    (Filename.concat codex_home "auth.json")
    (Printf.sprintf
       "{\"auth_mode\":\"chatgpt\",\"tokens\":{\"id_token\":\"%s\",\"access_token\":\"chatgpt-token\",\"refresh_token\":\"refresh\",\"account_id\":\"workspace-123\"}}"
       id_token);
  let options loader =
    {
      D.sandbox_state_json = None;
      D.permissions_profile = None;
      D.cwd = Some codex_home;
      D.managed_mode = D.Include;
      D.loader;
    }
  in
  (* denied: application network enabled, no allowed domains *)
  let requirements_path = Filename.concat codex_home "requirements.toml" in
  write_file requirements_path "[application.network]\nenabled = true\n";
  let denied_loader =
    {
      D.without_managed_config_for_tests with
      D.system_requirements_path = Some requirements_path;
    }
  in
  let denied_bundle =
    ok_exn
      (D.bootstrap_cloud_config_bundle ~cli_overrides:[]
         ~options:(options denied_loader)
         ~resolve_codex_home:(fun () -> Ok codex_home)
         ~strict_config:false)
  in
  let denied_error =
    match D.bundle_get denied_bundle with
    | Error e -> e
    | Ok _ -> ""
  in
  (* zero requests reached the server *)
  Unix.set_nonblock listener;
  let no_requests =
    try
      let fd, _ = Unix.accept listener in
      Unix.close fd;
      false
    with Unix.Unix_error (Unix.EAGAIN, _, _) -> true
  in
  Unix.clear_nonblock listener;
  (* allowed: fork the mock bundle server *)
  let request_file = Filename.concat codex_home "request.txt" in
  let body =
    Printf.sprintf
      "{\"requirements_toml\":{\"enterprise_managed\":[{\"id\":\"req-managed-cloud\",\"name\":\"Managed permissions\",\"contents\":%s}]}}"
      ("\"" ^ D.json_escape cloud_requirements ^ "\"")
  in
  (match Unix.fork () with
  | 0 ->
      let fd, _ = Unix.accept listener in
      let buf = Buffer.create 2048 in
      let chunk = Bytes.create 2048 in
      let rec recv () =
        match Unix.recv fd chunk 0 2048 [] with
        | 0 -> ()
        | n ->
            Buffer.add_subbytes buf chunk 0 n;
            if not (contains (Buffer.contents buf) "\r\n\r\n") then recv ()
      in
      recv ();
      write_file request_file (Buffer.contents buf);
      let response =
        Printf.sprintf
          "HTTP/1.1 200 OK\r\ncontent-type: application/json\r\ncontent-length: %d\r\nconnection: close\r\n\r\n%s"
          (String.length body) body
      in
      ignore
        (Unix.send fd (Bytes.of_string response) 0 (String.length response)
           []);
      Unix.close fd;
      exit 0
  | pid ->
      let allowed_options =
        {
          (options D.without_managed_config_for_tests) with
          D.permissions_profile = Some "managed-cloud";
        }
      in
      let bundle =
        ok_exn
          (D.bootstrap_cloud_config_bundle ~cli_overrides:[]
             ~options:allowed_options
             ~resolve_codex_home:(fun () -> Ok codex_home)
             ~strict_config:false)
      in
      let config =
        ok_exn
          (load ~cli_overrides:[] ~permissions_profile:(Some "managed-cloud")
             ~cwd:(Some codex_home) ~managed_mode:D.Include
             ~loader:D.without_managed_config_for_tests ~codex_home
             ~cloud_bundle:bundle)
      in
      ignore (Unix.waitpid [] pid);
      let request = read_file request_file in
      let cache =
        read_file
          (Filename.concat codex_home "cloud-config-bundle-cache.json")
      in
      let result =
        denied_error = "destination denied by application network policy"
        && no_requests
        && contains request "GET /backend-api/wham/config/bundle"
        && contains request "authorization: Bearer chatgpt-token"
        && contains request "chatgpt-account-id: workspace-123"
        && config.D.active_profile_id = Some "managed-cloud"
        && config.D.network = D.Network_enabled
        && config.D.requirements_text = cloud_requirements
        && contains cache "\"chatgpt_user_id\":\"user-123\""
        && contains cache "\"account_id\":\"workspace-123\""
        && contains cache "\"req-managed-cloud\""
        && contains cache "Managed permissions"
      in
      Unix.close listener;
      remove_tree codex_home;
      result)

(* 11. sandbox_state_skips_cloud_bootstrap *)
let probe_sandbox_state_skips_bootstrap () =
  let resolved = ref false in
  let bundle =
    D.bootstrap_cloud_config_bundle ~cli_overrides:[]
      ~options:
        {
          D.sandbox_state_json = Some "{}";
          D.permissions_profile = None;
          D.cwd = None;
          D.managed_mode = D.Include;
          D.loader = D.without_managed_config_for_tests;
        }
      ~resolve_codex_home:(fun () ->
        resolved := true;
        Error "supplied state must skip CODEX_HOME resolution")
      ~strict_config:false
  in
  (* Ignore mode skips too *)
  let bundle_ignore =
    D.bootstrap_cloud_config_bundle ~cli_overrides:[]
      ~options:
        {
          D.sandbox_state_json = None;
          D.permissions_profile = Some ":workspace";
          D.cwd = None;
          D.managed_mode = D.Ignore;
          D.loader = D.without_managed_config_for_tests;
        }
      ~resolve_codex_home:(fun () ->
        resolved := true;
        Error "ignored managed requirements must skip bootstrap")
      ~strict_config:false
  in
  (match (bundle, bundle_ignore) with
  | Ok D.Bundle_default, Ok D.Bundle_default -> true
  | _ -> false)
  && not !resolved

let probes () =
  [
    ("debug_sandbox_honors_active_permission_profiles", probe_active_profiles ());
    ( "debug_sandbox_honors_config_profile_loader_overrides",
      probe_profile_loader_overrides () );
    ("debug_sandbox_honors_explicit_legacy_sandbox_mode", probe_explicit_legacy ());
    ( "debug_sandbox_defaults_legacy_configs_to_read_only",
      probe_defaults_read_only () );
    ( "debug_sandbox_honors_explicit_builtin_permission_profile",
      probe_builtin_profile () );
    ( "debug_sandbox_honors_explicit_cloud_managed_permission_profile",
      probe_cloud_managed_profile () );
    ( "debug_sandbox_ignores_cloud_managed_permission_profiles_by_default",
      probe_ignores_cloud_by_default () );
    ( "debug_sandbox_honors_explicit_named_permission_profile",
      probe_named_profile () );
    ("debug_sandbox_uses_explicit_cwd", probe_explicit_cwd ());
    ("debug_sandbox_fail_closed_neighbours", probe_fail_closed_neighbours ());
    ( "sandbox_fetches_managed_profile_only_when_local_policy_allows_backend",
      probe_cloud_fetch_policy_gate () );
    ("sandbox_state_skips_cloud_bootstrap", probe_sandbox_state_skips_bootstrap ());
  ]
