(* Live execution body + service lifecycle semantics, round 16
   (sandbox side): the long tail left registered after round 15 --
   windows-sandbox-service package_lifecycle / registered_runtime /
   provisioning / package_identity / ipc authentication+listener /
   service runtime_lifecycle bodies, the bwrap crate wrapper +
   build script, and network-policy-types -- as executable
   decisions / ordered effect plans / golden tables. Nothing here
   forks, execs, spawns, binds a pipe/socket, impersonates a token,
   registers/removes a package, edits an ACL, or calls a
   platform/SDK API: 12h hard rule to 2026-12-24 07:36 CST,
   transcription only, no network/login/dialogue testing, no
   debugging, macOS seatbelt / Windows+MXC arms (OCCX-057/058) are
   parameter semantics only and never execute on this Linux host.

   Upstream (openai/codex 52baeae):
   - network-policy-types/src/lib.rs (199 lines).
   - bwrap/src/main.rs (45) + bwrap/build.rs.
   - windows-sandbox-service/src/{package_lifecycle.rs (375),
     package_lifecycle/{cleanup.rs (193),registered.rs (153)},
     registered_runtime.rs (397), registered_runtime/{metadata.rs
     (326),removal.rs (283),known_folder.rs (32),
     registration_result.rs (114),registration_result/
     appx_events.rs (57),removal.ps1 (191)}, provisioning.rs
     (146), provisioning/{registered.rs (222),legacy_bin.rs (87)},
     package_identity.rs (121), package_identity/registered.rs
     (83), ipc/{authentication.rs (224),listener.rs (121)},
     service/runtime_lifecycle.rs (180)}.
   - windows-sandbox-rs constants read at their definition sites
     (setup.rs usernames, winutil.rs group, runtime_ownership.rs
     alias + receipt predicates, provisioning_protocol.rs group-
     changed wording); ipc.rs pipe SDDL builder.
   - crate goldens for the above test files (registry below).

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): Codex_platform_host.host_platform /
   first_failure, Codex_sandbox_summary_debug_service ipc bounds + pipe
   user-access spelling (round 15), Codex_platform_spawn_pipeline /
   Codex_sandbox_effect_interpreter section-1 registration shape (section
   10 re-surveys occx/bin/main.ml, read-only). ococ checked: no
   windows-service / package-lifecycle / bwrap-crate /
   network-policy-types code exists to carry over (pty/tool_bash
   carry opencode semantics, CONTRACT section 6), noted here.
   Embedded constants copied 1:1 per user rule; no credential
   values appear in these upstream files. *)

(* ---- 0. shared shapes + verbatim constants ---- *)

type host_platform = Codex_platform_host.host_platform

let first_failure = Codex_platform_host.first_failure

let setup_lock_timeout_ms = 5_000
let sandbox_users_group = "CodexSandboxUsers"
let sandbox_users_group_comment = "Codex sandbox internal group (managed)"
let offline_username = "CodexSandboxOffline"
let online_username = "CodexSandboxOnline"
let app_core_runner_alias = "codex-core-command-runner.exe"
let sandbox_group_changed_wording = "sandbox group changed before authentication"
let administrators_sid = "S-1-5-32-544"
let system_sid = "S-1-5-18"
let registration_interrupted_wording =
  "runtime setup interrupted; stopping service"

type runtime_account = Acct_offline | Acct_online

let runtime_account_username = function
  | Acct_offline -> offline_username
  | Acct_online -> online_username

let runtime_account_debug = function
  | Acct_offline -> "Offline"
  | Acct_online -> "Online"

(* Offline is always provisioned/checked before Online. *)
let runtime_account_order = [ Acct_offline; Acct_online ]

(* ---- 1. network-policy-types/src/lib.rs ---- *)

(* Variant order encodes precedence for duplicate patterns:
   None < Allow < Deny, deny wins. Serde lowercase. *)
type domain_permission = Dp_none | Dp_allow | Dp_deny

let domain_permission_rank = function Dp_none -> 0 | Dp_allow -> 1 | Dp_deny -> 2

let domain_permission_wire = function
  | Dp_none -> "none"
  | Dp_allow -> "allow"
  | Dp_deny -> "deny"

let domain_permission_of_wire = function
  | "none" -> Some Dp_none
  | "allow" -> Some Dp_allow
  | "deny" -> Some Dp_deny
  | _ -> None

type domain_entry = { de_pattern : string; de_permission : domain_permission }

(* effective_entries: first-seen pattern order preserved, permission
   is the max (by variant order) over duplicates. *)
let effective_domain_entries entries =
  let order = ref [] in
  let best = ref [] in
  List.iter
    (fun e ->
      match List.assoc_opt e.de_pattern !best with
      | None ->
          order := !order @ [ e.de_pattern ];
          best := (e.de_pattern, e.de_permission) :: !best
      | Some cur ->
          if domain_permission_rank e.de_permission
             > domain_permission_rank cur
          then
            best :=
              List.map
                (fun (p, v) -> if p = e.de_pattern then (p, e.de_permission) else (p, v))
                !best)
    entries;
  List.filter_map
    (fun p ->
      Option.map
        (fun v -> { de_pattern = p; de_permission = v })
        (List.assoc_opt p !best))
    !order

(* Serialize: effective entries collected into a BTreeMap, so wire
   order is pattern-sorted, duplicates already collapsed.
   Deserialize: BTreeMap in, entries out in sorted pattern order
   (first-seen order is NOT preserved across a round trip). *)
let domain_permissions_serialize entries =
  effective_domain_entries entries
  |> List.map (fun e -> (e.de_pattern, e.de_permission))
  |> List.sort (fun (a, _) (b, _) -> String.compare a b)

let domain_permissions_deserialize map =
  map
  |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  |> List.map (fun (p, v) -> { de_pattern = p; de_permission = v })

type unix_socket_permission = Usp_allow | Usp_deny

let unix_socket_permission_wire = function
  | Usp_allow -> "allow"
  | Usp_deny -> "deny"

(* Flattened BTreeMap: keys preserved across hosts; Allow entries
   must be NUL-free and absolute per executor OS, Deny entries are
   retained without path validation or expansion (validation is
   the proxy's, this crate only carries the shape). *)
let unix_socket_entries_serialize entries =
  List.sort (fun (a, _) (b, _) -> String.compare a b) entries

type network_policy_decision = Npd_deny | Npd_ask

let network_policy_decision_wire = function
  | Npd_deny -> "deny"
  | Npd_ask -> "ask"

type network_decision_source =
  | Nds_baseline_policy
  | Nds_mode_guard
  | Nds_proxy_state
  | Nds_decider

let network_decision_source_wire = function
  | Nds_baseline_policy -> "baseline_policy"
  | Nds_mode_guard -> "mode_guard"
  | Nds_proxy_state -> "proxy_state"
  | Nds_decider -> "decider"

(* EnvironmentNetworkPolicy, serde camelCase. requires_proxy /
   transparent_tcp default false and are skipped when false;
   review_domains skipped when empty; domains / unix_sockets /
   allow_local_binding are Option and always serialized (null
   when None -- omission of allow_local_binding inherits local
   policy, explicit false remains a restriction, so the three
   states must stay distinct); the remaining bools always appear. *)
type environment_network_policy = {
  enp_requires_proxy : bool;
  enp_transparent_tcp : bool;
  enp_domains : domain_entry list option;
  enp_review_domains : string list;
  enp_unix_sockets : (string * unix_socket_permission) list option;
  enp_allow_upstream_proxy : bool;
  enp_dangerously_allow_all_unix_sockets : bool;
  enp_allow_local_binding : bool option;
  enp_managed_allowed_domains_only : bool;
}

let environment_network_policy_fields p =
  (if p.enp_requires_proxy then [ "requiresProxy" ] else [])
  @ (if p.enp_transparent_tcp then [ "transparentTcp" ] else [])
  @ [ "domains" ]
  @ (if p.enp_review_domains = [] then [] else [ "reviewDomains" ])
  @ [ "unixSockets"; "allowUpstreamProxy";
      "dangerouslyAllowAllUnixSockets"; "allowLocalBinding";
      "managedAllowedDomainsOnly" ]

(* CredentialProviderConfig: serde(default, deny_unknown_fields);
   url_prefix_from_env / header / prefix skipped when None, the
   Vec fields always serialized even when empty. Bare loopback
   url_prefix hosts imply HTTP, other bare hosts imply HTTPS
   (inference itself is network-proxy track). *)
type credential_auth_method = Cam_bearer | Cam_token | Cam_basic | Cam_header

let credential_auth_method_wire = function
  | Cam_bearer -> "bearer"
  | Cam_token -> "token"
  | Cam_basic -> "basic"
  | Cam_header -> "header"

let credential_provider_fields ~has_url_prefix_from_env ~has_header
    ~has_prefix =
  [ "env"; "patterns"; "url_prefixes" ]
  @ (if has_url_prefix_from_env then [ "url_prefix_from_env" ] else [])
  @ [ "auth" ]
  @ (if has_header then [ "header" ] else [])
  @ (if has_prefix then [ "prefix" ] else [])

let credential_provider_unknown_field_rejected = true

(* ---- 2. bwrap crate: src/main.rs + build.rs ---- *)

(* cfg matrix: linux+bwrap_available runs bwrap_main; linux
   without the cfg panics with the availability notes; non-linux
   panics unconditionally. Panic = exit 101, message on stderr. *)
type bwrap_main_arm = Bw_run_bwrap_main | Bw_panic_unavailable | Bw_panic_not_linux

let bwrap_main_arm ~target_os ~bwrap_available =
  if target_os <> "linux" then Bw_panic_not_linux
  else if bwrap_available then Bw_run_bwrap_main
  else Bw_panic_unavailable

let bwrap_unavailable_panic =
  "bubblewrap is not available in this build.\n\
   Notes:\n\
   - ensure the target OS is Linux\n\
   - libcap headers must be available via pkg-config\n\
   - bubblewrap sources expected at codex-rs/vendor/bubblewrap (default)"

let bwrap_not_linux_panic = "bwrap is only supported on Linux"

(* argv conversion: every OsString becomes a CString; an interior
   NUL panics "failed to convert argv to CString: {err}" before
   bwrap_main is entered. argv_ptrs is NULL-terminated, argc is
   the cstring count (argv0 included), exit code is bwrap_main's
   return passed to process::exit (8-bit truncation by the OS). *)
let bwrap_argv_decision args =
  match List.find_opt (fun a -> String.contains a '\000') args with
  | Some _ -> Error "failed to convert argv to CString: nul byte found in provided data"
  | None -> Ok (List.length args)

let bwrap_build_rerun_lines =
  [ "cargo:rustc-check-cfg=cfg(bwrap_available)";
    "cargo:rerun-if-env-changed=CODEX_BWRAP_SOURCE_DIR";
    "cargo:rerun-if-env-changed=PKG_CONFIG_ALLOW_CROSS";
    "cargo:rerun-if-env-changed=PKG_CONFIG_PATH";
    "cargo:rerun-if-env-changed=PKG_CONFIG_SYSROOT_DIR";
    "cargo:rerun-if-env-changed=CODEX_SKIP_BWRAP_BUILD" ]

let bwrap_source_files =
  [ "bubblewrap.c"; "bind-mount.c"; "network.c"; "utils.c" ]

(* build.rs main: rerun lines are printed unconditionally, then
   non-linux target or CODEX_SKIP_BWRAP_BUILD present (any value,
   even empty) returns Ok without setting bwrap_available -- the
   binary then panics at runtime on linux. Otherwise a build
   failure panics "failed to compile bubblewrap for Linux
   target: {err}". *)
type bwrap_build_decision =
  | Bb_skip_not_linux
  | Bb_skip_env
  | Bb_try_build
  | Bb_panic of string

let bwrap_build_decision ~target_os ~skip_env_present ~build_result =
  if target_os <> "linux" then Bb_skip_not_linux
  else if skip_env_present then Bb_skip_env
  else
    match build_result with
    | Ok () -> Bb_try_build
    | Error err ->
        Bb_panic ("failed to compile bubblewrap for Linux target: " ^ err)

(* Source dir resolution: CODEX_BWRAP_SOURCE_DIR set but missing
   is a hard error (no vendor fallback); unset falls back to
   ../vendor/bubblewrap relative to the manifest dir. *)
let bwrap_resolve_source_dir ~env_value ~env_exists ~vendor_dir
    ~vendor_exists =
  match env_value with
  | Some path ->
      if env_exists then Ok path
      else
        Error
          ("CODEX_BWRAP_SOURCE_DIR was set but does not exist: " ^ path)
  | None ->
      if vendor_exists then Ok vendor_dir
      else
        Error
          (Printf.sprintf
             "expected vendored bubblewrap at %s, but it was not found.\n\
              Set CODEX_BWRAP_SOURCE_DIR to an existing checkout or vendor \
              bubblewrap under codex-rs/vendor."
             vendor_dir)

let bwrap_config_h =
  "#pragma once\n#define PACKAGE_STRING \"bubblewrap built for Codex\"\n"

(* cc build shape: four sources, OUT_DIR + src includes,
   _GNU_SOURCE, main renamed to bwrap_main, libcap include paths
   as -idirafter (sysroot headers win on musl cross), static lib
   standalone_bwrap, then link-search/link-lib lines and finally
   cargo:rustc-cfg=bwrap_available. libcap probe failure wording
   and config.h write failure wording verbatim. *)
let bwrap_build_steps =
  [ "resolve source dir"; "probe libcap via pkg-config";
    "write config.h"; "compile standalone_bwrap";
    "emit libcap link-search/link-lib"; "emit bwrap_available cfg" ]

let bwrap_libcap_error err =
  "libcap not available via pkg-config: " ^ err

let bwrap_config_h_error path err =
  Printf.sprintf "failed to write %s: %s" path err

let bwrap_idirafter_flag path = "-idirafter" ^ path
let bwrap_main_rename_define = ("main", "bwrap_main")

(* ---- 3. package_identity.rs + registered.rs ---- *)

(* Debug-only foreground mode: a process-global AtomicBool,
   Release store on enable, Acquire load on check; compiled out
   entirely in release builds. *)
let known_codex_package_families =
  [ "OpenAI.Codex_3k8sg7r9htsxt"; "OpenAI.CodexAlpha_3k8sg7r9htsxt";
    "OpenAI.CodexBeta_3k8sg7r9htsxt"; "OpenAI.CodexNightly_3k8sg7r9htsxt" ]

let is_known_codex_package_family f =
  List.mem f known_codex_package_families

(* authorize_client_process decision after pid/open/family reads.
   Order: client family present -> service family must match
   (debug foreground + known family tolerates a packageless
   service; debug foreground + unknown family bails trusted-
   family; otherwise packageless service bails). Client family
   absent -> only debug foreground tolerates it. *)
type client_process_outcome =
  | Cpo_authorized
  | Cpo_bail of string

let authorize_client_process_decision ~debug_assertions ~foreground_mode
    ~client_family ~service_family =
  let fg = debug_assertions && foreground_mode in
  match client_family with
  | Some client -> (
      match service_family with
      | Some service when client <> service ->
          Cpo_bail
            "provisioning client package does not match the service package"
      | Some _ -> Cpo_authorized
      | None ->
          if fg && is_known_codex_package_family client then Cpo_authorized
          else if fg then
            Cpo_bail
              "provisioning client does not belong to a trusted Codex \
               package family"
          else Cpo_bail "provisioning service has no package identity")
  | None ->
      if fg then Cpo_authorized
      else
        Cpo_bail
          "provisioning clients must run with an installed Codex package \
           identity"

let authorize_client_process_steps =
  [ "GetNamedPipeClientProcessId (0 or pid 0: identify the provisioning \
     client process)";
    "OpenProcess PROCESS_QUERY_LIMITED_INFORMATION (open the provisioning \
     client process)";
    "process_package_family(client) (read provisioning client package \
     identity)";
    "process_package_family(current) (read provisioning service package \
     identity)";
    "family matrix decision" ]

(* authorize_client: process token user SID bytes must equal the
   impersonated client token user SID bytes exactly. *)
let authorize_client_decision ~process_user ~impersonated_user =
  if process_user = impersonated_user then Ok ()
  else
    Error
      "provisioning client process does not belong to the impersonated user"

let authorize_client_contexts =
  [ "open the provisioning client process token"; "read the client process user";
    "read the impersonated client user" ]

(* authorize_setup_runtime: registered_core provision requests go
   through the runtime client check and yield Registered; plain
   provision requests yield Legacy only when no runtime record
   exists (registered Core owns the accounts otherwise);
   RegisterInstallation is always Legacy and never consults the
   record. *)
type setup_runtime = Sr_registered | Sr_legacy

type service_request_kind =
  | Srk_register_installation
  | Srk_provision of { registered_core : bool }

let authorize_setup_runtime_decision ~request ~runtime_record_exists
    ~runtime_client_ok =
  match request with
  | Srk_provision { registered_core = true } ->
      if runtime_client_ok then Ok Sr_registered
      else Error "runtime client authorization failed"
  | Srk_provision { registered_core = false } ->
      if runtime_record_exists then
        Error
          "registered Core owns these sandbox accounts; legacy provisioning \
           is not permitted"
      else Ok Sr_legacy
  | Srk_register_installation -> Ok Sr_legacy

let require_runtime_package_family ~client ~service =
  match (client, service) with
  | Some c, Some s when c = s -> Ok ()
  | _ ->
      Error
        "runtime registration requires a client in the service's installed \
         package family"

(* Runtime client image: canonicalized client image must be
   codex.exe or codex-code-mode-host.exe in the service image's
   directory, compared ASCII case-insensitively over the whole
   path. Image buffer is 32768 UTF-16 units. *)
let runtime_client_image_names = [ "codex.exe"; "codex-code-mode-host.exe" ]
let runtime_client_image_buffer_units = 32768

let ascii_lower s =
  String.map
    (fun c ->
      if c >= 'A' && c <= 'Z' then Char.chr (Char.code c + 32) else c)
    s

let runtime_client_image_ok ~service_dir ~image =
  List.exists
    (fun name ->
      ascii_lower image = ascii_lower (service_dir ^ "\\" ^ name))
    runtime_client_image_names

let runtime_client_image_wording =
  "registered Core caller is not from this installed service version"

let runtime_client_steps =
  [ "process_package_family(client) (read runtime registration client \
     package family)";
    "process_package_family(current) (read runtime registration service \
     package family)";
    "require_runtime_package_family";
    "QueryFullProcessImageNameW (read provisioning client image)";
    "canonicalize client + service images";
    "service parent directory (service image has no directory)";
    "image name in service directory, ASCII case-insensitive" ]

(* ---- 4. ipc/authentication.rs + ipc/listener.rs ---- *)

(* authenticate_client runs on a scoped thread so impersonation
   cannot leak into the broker thread; a panic there becomes
   "provisioning client authentication thread panicked".
   Machine-policy validation runs inside the same thread, after
   identity capture, and only for ProvisionSandbox --
   RegisterInstallation policy result is always Ok. The pair
   (identity, policy_result) is returned together: a policy
   failure does not discard the identity. *)
let authenticate_thread_panic_wording =
  "provisioning client authentication thread panicked"

let authenticate_policy_applies = function
  | Srk_register_installation -> false
  | Srk_provision _ -> true

(* authenticate_impersonated_client first-failure order. The setup
   lock (5s) pins the sandbox group generation through identity
   capture and is released before the worker checks policy;
   group SID mismatch is the SANDBOX_GROUP_CHANGED wording. *)
let authenticate_steps =
  [ "acquire setup lock 5000ms";
    "resolve CodexSandboxUsers == listener sandbox_sid (sandbox group \
     changed before authentication)";
    "ImpersonateNamedPipeClient (impersonate provisioning client)";
    "OpenThreadToken TOKEN_QUERY|TOKEN_IMPERSONATE, open-as-self \
     (open provisioning client token)";
    "authorize_client (authorize the packaged Codex provisioning client)";
    "GetTokenInformation TokenSessionId (read provisioning client session)";
    "session 0 bail (non-interactive service accounts cannot request \
     provisioning)";
    "CheckTokenMembership sandbox group (check sandbox group membership)";
    "member bail (sandbox accounts cannot request provisioning)";
    "get_user_sid_bytes (read provisioning client identity)";
    "account_name_from_sid (resolve provisioning client account)";
    "authorize_setup_runtime";
    "prepare/pin codex home by request kind";
    "read_desktop_installation (failure logged, preserved as None)" ]

let authenticate_session_decision session =
  if session = 0 then
    Error "non-interactive service accounts cannot request provisioning"
  else Ok session

let authenticate_member_decision is_member =
  if is_member then Error "sandbox accounts cannot request provisioning"
  else Ok ()

(* Home preparation by request kind: provision refresh_only pins
   OpenExisting, plain provision OpenOrCreate; registration never
   creates directories or changes ACLs -- validate local path,
   pin ancestors, pin home with FILE_ADD_FILE|FILE_ADD_SUBDIRECTORY
   |WRITE_DAC OpenExisting, create guard, re-pin read-attributes
   (conversion check), then GetFinalPathNameByHandleW with a
   260-unit initial buffer growing to the returned length,
   preserving the literal name incl. trailing dots. *)
type home_disposition = Hd_open_existing | Hd_open_or_create

let provision_home_disposition ~refresh_only =
  if refresh_only then Hd_open_existing else Hd_open_or_create

let register_home_pin_access =
  [ "FILE_ADD_FILE"; "FILE_ADD_SUBDIRECTORY"; "WRITE_DAC" ]

let final_path_initial_buffer_units = 260

(* Buffer growth: length 0 is the error arm; length < buffer
   breaks with that many units; otherwise resize to exactly the
   returned length and retry. *)
let final_path_next_buffer ~buffer_len ~returned_len =
  if returned_len = 0 then Error "resolve authorized desktop home"
  else if returned_len < buffer_len then Ok (`Done returned_len)
  else Ok (`Resize returned_len)

let desktop_installation_read_failure_log =
  "unable to read desktop directory ownership; preserving desktop directories"

(* listener open: pipe name, setup lock, retiring record bails
   before the group is ensured, ensure group, create pipe.
   refresh: under the lock re-resolve the group; same generation
   disconnects and reuses the listener, a changed/unresolvable
   group drops the old first-instance pipe before reopening. *)
let listener_open_steps =
  [ "windows_sandbox_service_pipe_name"; "acquire setup lock 5000ms";
    "retiring runtime record bail (interrupted sandbox cleanup requires \
     repair)";
    "ensure_sandbox_users_group"; "create_provisioning_pipe" ]

type listener_refresh = Lr_reuse_disconnected | Lr_drop_and_reopen

let listener_refresh_decision ~current_group ~listener_sid =
  match current_group with
  | Some sid when sid = listener_sid -> Lr_reuse_disconnected
  | _ -> Lr_drop_and_reopen

(* SDDL: protected DACL, deny GA to the sandbox group first, then
   allow GA SYSTEM (SY) and Builtin Administrators (BA), then
   PIPE_USER_ACCESS to Interactive Users (IU). *)
let pipe_security_descriptor sandbox_sid =
  Printf.sprintf "D:P(D;;GA;;;%s)(A;;GA;;;SY)(A;;GA;;;BA)(A;;%s;;;IU)"
    sandbox_sid Codex_sandbox_summary_debug_service.ipc_pipe_user_access

(* CreateNamedPipeW shape: duplex + first-instance, byte type /
   byte readmode / wait / reject-remote-clients, max instances 1,
   out buffer 1024, in buffer MAX_REQUEST_BYTES, default timeout
   0, non-inheritable security attributes. *)
let pipe_create_shape =
  [ ("open_mode", "PIPE_ACCESS_DUPLEX|FILE_FLAG_FIRST_PIPE_INSTANCE");
    ("pipe_mode",
     "PIPE_TYPE_BYTE|PIPE_READMODE_BYTE|PIPE_WAIT|PIPE_REJECT_REMOTE_CLIENTS");
    ("max_instances", "1"); ("out_buffer", "1024");
    ("in_buffer", string_of_int Codex_sandbox_summary_debug_service.ipc_max_request_bytes);
    ("default_timeout", "0"); ("inherit_handle", "0") ]

let pipe_create_contexts =
  [ "create provisioning pipe DACL"; "create provisioning pipe" ]

(* ---- 5. provisioning.rs + registered.rs + legacy_bin.rs ---- *)

(* run dispatch: RegisterInstallation registers the owner (runtime
   None in the record) and returns Ok without provisioning;
   ProvisionSandbox with Registered runtime goes to the
   registered transaction; legacy registers the owner first,
   short-circuits when setup is already complete, validates the
   packaged setup helper beside current_exe, prepares legacy bin,
   then runs elevated provisioning with retained directory
   handles. Success/failure event logs verbatim. *)
let provisioning_success_log = "Codex sandbox provisioning completed successfully."
let provisioning_failure_log_prefix = "Codex sandbox provisioning failed: "
let legacy_setup_helper_name = "codex-windows-sandbox-setup.exe"

let legacy_helper_decision ~is_file ~reparse_point ~path =
  if is_file && not reparse_point then Ok ()
  else Error ("refusing invalid packaged setup helper " ^ path)

let legacy_provision_steps =
  [ "register_owner (retain authenticated uninstall owner)";
    "setup_is_complete under owner impersonation -> Ok short-circuit";
    "current_exe sibling codex-windows-sandbox-setup.exe (locate the \
     provisioning service executable)";
    "symlink_metadata (inspect packaged setup helper {path})";
    "regular file + no reparse point (refusing invalid packaged setup \
     helper {path})";
    "legacy_bin::prepare";
    "run_elevated_provisioning_setup_with_retained_handles";
    "log success/failure event; failure context sandbox provisioning failed" ]

(* Registered transaction gate order: setup lock for the whole
   transaction, group generation check, setup-complete probe,
   refresh-only admission (below), register owner, persist owner
   record before credentials can rotate, account flag probe,
   credential-repair probe (skipped on refresh), full setup when
   incomplete (never on refresh), registered_runtime::provision.
   Any error logs EVENT_PROVISIONING_FAILED and gains the
   "registered sandbox provisioning failed" context. *)
let registered_provision_steps =
  [ "acquire setup lock 5000ms (whole transaction)";
    "group generation (sandbox group changed before authentication)";
    "setup_is_complete probe";
    "refresh-only admission gates";
    "register_owner";
    "get_or_insert RuntimeRegistration (family, no accounts/roots, no \
     ready, not retiring)";
    "save_runtime (persist registered sandbox owner)";
    "offline+online local_user_flags enabled+unexpired probe";
    "credentials_need_repair probe (non-refresh, setup complete only)";
    "provision_sandbox_in_process when incomplete (never on refresh)";
    "registered_runtime::provision (prepare registered sandbox runtime)";
    "log success event / failure event + registered sandbox provisioning \
     failed" ]

(* Refresh admission: a prior runtime record must exist, owner +
   home + current family unchanged, registration resumable, setup
   complete; every recorded account still enabled, unexpired and
   SID-identical. Refresh never creates accounts or repairs. *)
let refresh_admission_decision ~previous_exists ~same_owner_home
    ~current_family ~can_resume ~setup_complete =
  if not previous_exists then
    Error "registration refresh requires completed setup"
  else if
    not (same_owner_home && current_family && can_resume && setup_complete)
  then
    Error
      "registration refresh requires unchanged sandbox ownership and settings"
  else Ok ()

let refresh_account_decision ~flags_ok ~sid_matches =
  if flags_ok && sid_matches then Ok ()
  else Error "registration refresh cannot repair or replace a sandbox account"

(* UF_ACCOUNTDISABLE | UF_PASSWORD_EXPIRED must both be clear. *)
let uf_accountdisable = 0x0002
let uf_password_expired = 0x800000

let account_flags_usable flags =
  flags land (uf_accountdisable lor uf_password_expired) = 0

(* can_resume_registration / ready_for_package / needs_refresh
   (runtime_ownership.rs): resumable iff not retiring, exactly
   two distinct accounts, every alias_path present and no
   cleanup logon pending. Ready adds ready_package == full name;
   needs_refresh is not-ready-package but resumable. *)
type account_registration = {
  ar_account : runtime_account;
  ar_user_sid : string;
  ar_alias_path : string option;
  ar_cleanup_logon_pending : bool;
}

type runtime_registration = {
  rr_package_family : string;
  rr_accounts : account_registration list;
  rr_metadata_roots : string list;
  rr_ready_package : string option;
  rr_retiring : string option;
}

let can_resume_registration rr =
  rr.rr_retiring = None
  && List.length rr.rr_accounts = 2
  && (match rr.rr_accounts with
      | [ a; b ] -> a.ar_account <> b.ar_account
      | _ -> false)
  && List.for_all
       (fun a -> a.ar_alias_path <> None && not a.ar_cleanup_logon_pending)
       rr.rr_accounts

let ready_for_package rr full_name =
  can_resume_registration rr && rr.rr_ready_package = Some full_name

let needs_refresh rr full_name =
  rr.rr_ready_package <> Some full_name && can_resume_registration rr

(* admit_owner: same SID + home, family ASCII case-insensitive,
   not retiring, accounts bounded (full predicate continues in
   runtime_ownership.rs; wording verbatim). *)
let admit_owner_decision ~same_sid_home ~family_matches ~retiring =
  if not (same_sid_home && family_matches) then
    Error "registered sandbox resources belong to a different owner or package"
  else if retiring then Error "runtime is already retiring"
  else Ok ()

(* credentials_need_repair: logon both accounts; credential
   mismatch marks repair, any other error propagates; successful
   logons are target-validated. When repair is needed, recorded
   accounts must not have been replaced and unrecorded accounts
   must hold no runtime registration. *)
type logon_outcome = Lo_ok | Lo_credential_mismatch | Lo_error of string

let credentials_need_repair_decision outcomes =
  let rec go repair = function
    | [] -> Ok repair
    | Lo_ok :: rest -> go repair rest
    | Lo_credential_mismatch :: rest -> go true rest
    | Lo_error e :: _ -> Error e
  in
  go false outcomes

let repair_guard_decision ~recorded_sid ~current_sid ~has_registration =
  match recorded_sid with
  | Some sid ->
      if sid = current_sid then Ok ()
      else Error "managed runtime account was replaced"
  | None ->
      if has_registration then
        Error
          "sandbox account has a runtime registration not owned by this service"
      else Ok ()

(* legacy_bin::prepare: open .sandbox-bin as SYSTEM with
   READ_CONTROL|WRITE_DAC share-all; success returns, non-access-
   denied errors propagate, ERROR_ACCESS_DENIED (5) falls through
   to owner-impersonated open + ACL upgrade + re-verify open. *)
let error_access_denied = 5

type legacy_bin_open =
  | Lbo_ok
  | Lbo_access_denied_repair
  | Lbo_propagate of string

let legacy_bin_open_decision = function
  | Ok () -> Lbo_ok
  | Error code when code = error_access_denied -> Lbo_access_denied_repair
  | Error code -> Lbo_propagate (string_of_int code)

(* ACL upgrade: protected DACL required; every ACE must be
   allow-type with size >= 16; the single SYSTEM ACE must carry
   exactly FILE_GENERIC_READ|WRITE|EXECUTE|DELETE with object+
   container inherit flags; WRITE_DAC is OR-ed in memory only --
   a rejected edit is never written back. Missing SYSTEM entry
   and duplicate SYSTEM entries both fail. *)
let legacy_system_mask_names =
  [ "FILE_GENERIC_READ"; "FILE_GENERIC_WRITE"; "FILE_GENERIC_EXECUTE"; "DELETE" ]

let legacy_acl_decision ~protected ~ace_types_ok ~system_entries =
  if not protected then Error "expected a protected legacy sandbox bin ACL"
  else if not ace_types_ok then Error "unsupported legacy sandbox bin ACE"
  else
    match system_entries with
    | [] -> Error "missing legacy SYSTEM allow entry"
    | [ (mask_ok, flags_ok) ] ->
        if mask_ok && flags_ok then Ok "WRITE_DAC"
        else Error "unexpected legacy SYSTEM permissions"
    | _ -> Error "unexpected legacy SYSTEM permissions"

let legacy_bin_steps =
  [ "open .sandbox-bin READ_CONTROL|WRITE_DAC share read/write/delete";
    "Ok -> done; ERROR_ACCESS_DENIED -> repair; other -> propagate";
    "owner-impersonated open"; "read_acl (null DACL: no edit)";
    "upgrade_legacy_system_entry in memory"; "write_acl";
    "re-open as SYSTEM (verify SYSTEM can protect the repaired sandbox bin)" ]

(* ---- 6. registered_runtime.rs + metadata/known_folder/result ---- *)

(* validate_record: at most two accounts, distinct when two. *)
let validate_record_decision accounts =
  if List.length accounts > 2 then
    Error "runtime registration record has too many accounts"
  else
    match accounts with
    | [ a; b ] when a.ar_account = b.ar_account ->
        Error "runtime registration record contains duplicate accounts"
    | _ -> Ok ()

(* validate_target order: token SID, expected SID, username lookup
   SID bytes equal token SID bytes, token groups (<= 65536 bytes
   read, <= 256 groups), no Administrators membership
   (S-1-5-32-544, any attributes), enabled CodexSandboxUsers
   membership required (SE_GROUP_ENABLED). *)
let token_groups_max_bytes = 65_536
let token_groups_max_count = 256
let se_group_enabled = 0x0000_0004

type group_membership = { gm_sid : string; gm_attributes : int; gm_is_sandbox_group : bool }

let validate_target_decision ~expected_sid ~user_sid ~lookup_matches
    ~groups =
  if (match expected_sid with Some e -> e <> user_sid | None -> false) then
    Error "managed runtime account SID changed"
  else if not lookup_matches then
    Error "managed runtime account was replaced"
  else if List.length groups > token_groups_max_count then
    Error "invalid runtime account groups"
  else if List.exists (fun g -> g.gm_sid = administrators_sid) groups then
    Error "managed runtime account is an administrator"
  else if
    not
      (List.exists
         (fun g ->
           g.gm_is_sandbox_group
           && g.gm_attributes land se_group_enabled <> 0)
         groups)
  then Error "runtime account is not in CodexSandboxUsers"
  else Ok user_sid

(* load_profile: PROFILEINFOW dwFlags = PI_NOUI (1), username wide;
   unload nulls the profile handle, Drop unloads best-effort. *)
let pi_noui = 1
let profile_load_context = "load managed runtime account profile"
let profile_unload_context = "unload managed runtime account profile"

(* ready_for: FindUsers(full_name) walked manually (iterator
   adapter would suppress lookup errors); matching SID must be
   InstallState Installed AND the alias entry, inspected itself
   via FindFirstFileW under owner impersonation, must be a
   reparse point tagged IO_REPARSE_TAG_APPEXECLINK. Alias
   NotFound is false, other errors propagate. *)
let io_reparse_tag_appexeclink = 0x8000_001B
let file_attribute_reparse_point = 0x400

let alias_ready_decision ~found ~attributes ~reparse_tag =
  found
  && attributes land file_attribute_reparse_point <> 0
  && reparse_tag = io_reparse_tag_appexeclink

let ready_for_decision ~user_found ~install_state_installed ~alias_ready =
  user_found && install_state_installed && alias_ready

(* provision order: validate record; per account (offline then
   online) owner-impersonated pin secrets ancestors + logon,
   load profile, query registered packages, unrecorded account
   must hold none, alias path = LocalAppData\Microsoft\WindowsApps
   \<family>\codex-core-command-runner.exe, readiness probe;
   receipt_current = ready_for_package && accounts unchanged &&
   all ready; accounts persisted and ready_package revoked
   before any registration unless receipt_current (idempotent
   check never revokes a valid receipt); per unready profile
   register + poll + result check + package presence verify;
   metadata grant; unload; publish ready_package + persist. *)
let provision_steps =
  [ "validate_record";
    "per account offline,online: impersonated pin secrets + logon (log on \
     managed runtime account {account:?})";
    "load_profile (prepare managed runtime profile for {account:?})";
    "registered_packages (query existing runtime packages for {account:?})";
    "unrecorded account holds no registration";
    "alias path via LocalAppData known folder (resolve runtime alias \
     location for {account:?})";
    "ready probe (verify managed runtime package registration)";
    "receipt_current computation";
    "persist accounts + revoke ready unless receipt current (persist \
     managed runtime account registration)";
    "per unready profile: RegisterPackageByFullNameAsync under profile \
     impersonation (start managed runtime package registration)";
    "poll status 50ms; shutdown forgets operation+profile, \
     RegistrationInterrupted";
    "registration_result check; package presence verify (runtime \
     registration completed without the expected package)";
    "metadata::grant (grant managed runtime metadata permissions)";
    "unload_profile";
    "publish ready_package + persist (persist completed managed runtime \
     registration)" ]

let receipt_current_decision ~ready_for_package ~accounts_unchanged
    ~all_ready =
  ready_for_package && accounts_unchanged && all_ready

let unrecorded_registration_decision ~expected_recorded ~installed_empty =
  if expected_recorded || installed_empty then Ok ()
  else
    Error
      "sandbox account has a runtime registration not owned by this service"

(* Registration poll: Started keeps waiting; Completed/Canceled/
   Error break; a status read error logs once ("runtime
   registration status unavailable; retaining request: {status:?}")
   and keeps waiting; shutdown at any poll forgets operation and
   profile (retained until process exit) and returns the typed
   RegistrationInterrupted, bypassing response conversion. *)
type async_status = As_started | As_completed | As_canceled | As_error

let async_status_code = function
  | As_started -> 0
  | As_completed -> 1
  | As_canceled -> 2
  | As_error -> 3

type poll_outcome =
  | Poll_continue
  | Poll_break of async_status
  | Poll_interrupted_forget

let registration_poll_decision ~shutdown ~status =
  if shutdown then Poll_interrupted_forget
  else
    match status with
    | Some As_started -> Poll_continue
    | Some s -> Poll_break s
    | None -> Poll_continue (* log once, retain request *)

let registration_poll_interval_ms = 50
let registration_status_unavailable_prefix =
  "runtime registration status unavailable; retaining request: "

(* known_folder::path: SHGetKnownFolderPath with caller token +
   flags; HRESULT checked, null rejected, UTF-16 length scanned
   to a 32768 bound, allocation freed on every path. *)
let known_folder_max_units = 32768

let known_folder_decision ~hresult_ok ~is_null ~length =
  if not hresult_ok then Error "HRESULT failure"
  else if is_null then Error "Known Folder path missing"
  else if length >= known_folder_max_units then
    Error "Known Folder path exceeds bound"
  else Ok length

(* Owner folder flags: KF_FLAG_DONT_VERIFY |
   KF_FLAG_NO_PACKAGE_REDIRECTION. *)
let kf_flag_dont_verify = 0x0000_4000
let kf_flag_no_package_redirection = 0x0000_2000
let owner_folder_flags = kf_flag_dont_verify lor kf_flag_no_package_redirection

(* metadata::grant: account must be recorded; LocalAppData then
   RoamingAppData; root persisted into metadata_roots before any
   ACE mutation (partial grants stay cleanable); existing exact
   metadata ACE is a no-op; otherwise insert. No listing,
   contents, or inheritance is granted -- FILE_READ_ATTRIBUTES
   on the root only, AceFlags 0. *)
let metadata_folders = [ "FOLDERID_LocalAppData"; "FOLDERID_RoamingAppData" ]
let metadata_ace_mask_name = "FILE_READ_ATTRIBUTES"
let file_read_attributes = 0x0080

let metadata_grant_decision ~account_recorded =
  if account_recorded then Ok ()
  else Error "AppData metadata access requires a recorded managed account"

type metadata_edit = Me_null_dacl_noop | Me_already_present | Me_insert | Me_remove

let metadata_edit_decision ~null_dacl ~ace_present =
  if null_dacl then Me_null_dacl_noop
  else if ace_present then Me_already_present
  else Me_insert

(* metadata::remove: no accounts is Ok; every recorded root is
   visited, all exact ACEs per account deleted (while loop);
   NotFound roots are tolerated, other errors aggregate with
   "; " under "AppData metadata cleanup: ". *)
let metadata_remove_decision ~accounts_empty ~errors =
  if accounts_empty then Ok ()
  else
    match errors with
    | [] -> Ok ()
    | _ -> Error ("AppData metadata cleanup: " ^ String.concat "; " errors)

(* edit_root_acl: owner-impersonated pin ancestors + open
   no-reparse READ_CONTROL|WRITE_DAC|FILE_READ_ATTRIBUTES|
   FILE_TRAVERSE share read/write OpenExisting; null DACL is
   left untouched (already allows metadata); write only when
   the edit reports a change. *)
let edit_root_acl_steps =
  [ "impersonated pin_existing_ancestors";
    "open_directory_no_reparse READ_CONTROL|WRITE_DAC|FILE_READ_ATTRIBUTES|\
     FILE_TRAVERSE share-read/write OpenExisting";
    "read_acl (null DACL -> Ok, never replaced)";
    "edit closure (persist provenance before mutation)";
    "write_acl only when changed" ]

(* read_acl validation: status, null ACL -> None, IsValidAcl,
   control query, copy ceil(AclSize/4) u32s, LocalFree always. *)
let read_acl_decision ~status ~acl_null ~valid =
  if status <> 0 then Error "read directory DACL"
  else if acl_null then Ok None
  else if not valid then Error "invalid directory DACL"
  else Ok (Some "acl+control")

let acl_buffer_u32s acl_size = (acl_size + 3) / 4

(* metadata_ace scan: header bounds, ACE bounds, only allow-type
   (0) flagless ACEs examined; size >= 16, SID subauthorities
   <= 15 and 16 + subauth*4 <= AceSize, IsValidSid; exact match
   is mask FILE_READ_ATTRIBUTES + EqualSid. *)
let metadata_ace_decision ~ace_type ~ace_flags ~ace_size ~subauthorities
    ~sid_valid ~mask ~sid_equal =
  if ace_type <> 0 || ace_flags <> 0 then Ok None
  else if ace_size < 16 then Error "AppData allow ACE is truncated"
  else if subauthorities > 15 || 16 + (subauthorities * 4) > ace_size then
    Error "AppData allow ACE SID is truncated"
  else if not sid_valid then Error "AppData allow ACE SID is invalid"
  else if mask = file_read_attributes && sid_equal then Ok (Some "index")
  else Ok None

(* insert_metadata_ace: capacity = AclSize + 8 + SID length must
   fit u16; single-ACE template ACL (32 u32s, ACL_REVISION_DS);
   insertion position is before the first inherited ACE, else
   append. *)
let acl_revision_ds = 4
let metadata_ace_template_u32s = 32

let insert_capacity_decision ~acl_size ~sid_length =
  let capacity = acl_size + 8 + sid_length in
  if capacity > 0xFFFF then Error "AppData DACL is full" else Ok capacity

let insert_position ace_flags_list =
  let rec go i = function
    | [] -> i
    | f :: rest -> if f land 0x10 <> 0 then i else go (i + 1) rest
  in
  go 0 ace_flags_list

(* INHERITED_ACE flag bit. *)
let inherited_ace_flag = 0x10

(* write_acl: fresh descriptor revision 1, DACL set with
   SE_DACL_DEFAULTED carried from control, SE_DACL_PROTECTED |
   SE_DACL_AUTO_INHERITED preserved, NtSetSecurityObject (not
   SetSecurityInfo: no recursive reapply); negative NTSTATUS
   maps through RtlNtStatusToDosError. *)
let se_dacl_protected = 0x1000
let se_dacl_auto_inherited = 0x0400
let se_dacl_defaulted = 0x0008

let write_acl_preserved_control control =
  control land (se_dacl_protected lor se_dacl_auto_inherited)

let write_acl_steps =
  [ "InitializeSecurityDescriptor revision 1 (initialize directory \
     security descriptor)";
    "SetSecurityDescriptorDacl present, defaulted from control (set \
     directory DACL)";
    "SetSecurityDescriptorControl preserved bits (preserve directory DACL \
     control)";
    "NtSetSecurityObject DACL_SECURITY_INFORMATION (write directory DACL)" ]

(* registration_result::check: context string carries status code
   and async_error (Debug HRESULT or unavailable(code));
   GetResults failure is its own phase; ExtendedErrorCode getter
   failure is its own phase; extended ok requires Completed and
   the postcondition probe; the packaged-service-admin-privileges
   extended error with Error status is forgiven only when the
   exact postcondition already holds; otherwise the extended
   error surfaces with phase=deployment and optional AppX event
   ids. Diagnostic getters never replace the completion error. *)
let error_packaged_service_requires_admin_privileges = 15731

let hresult_from_win32 code =
  if code = 0 then 0 else 0x80070000 lor (code land 0xFFFF)

type registration_check_outcome =
  | Rco_ok
  | Rco_forgiven_privilege_error
  | Rco_error of string

let registration_check_decision ~status ~extended_ok ~extended_is_privilege
    ~postcondition =
  if extended_ok then
    if status <> As_completed then
      Rco_error "phase=deployment expected completed status"
    else if postcondition then Rco_ok
    else Rco_error "missing package registration or runner alias"
  else if
    status = As_error && extended_is_privilege && postcondition
  then Rco_forgiven_privilege_error
  else Rco_error "phase=deployment extended_error"

let registration_context ~status ~async_error =
  Printf.sprintf
    "finish managed runtime package registration: status=%d \
     async_error=%s"
    (async_status_code status) async_error

(* appx_events: zero activity GUID -> None; XPath correlation +
   Level=2 filter on the AppXDeploymentServer Operational
   channel; one event at a time (EvtNext count 1, timeout 0);
   only UInt16 EventID values collected, BTreeSet dedup+sort,
   comma-joined; empty -> None. Any query/render failure is
   swallowed to None/skip -- diagnostics only. *)
let appx_channel = "Microsoft-Windows-AppXDeploymentServer/Operational"

let appx_filter activity_guid =
  Printf.sprintf "*[System[Correlation[@ActivityID='{%s}'] and Level=2]]"
    activity_guid

let appx_event_ids_decision ~activity_zero ~ids =
  if activity_zero then None
  else
    let sorted =
      List.sort_uniq compare ids |> List.map string_of_int
    in
    match sorted with [] -> None | _ -> Some (String.concat "," sorted)

(* ---- 7. registered_runtime/removal.rs + removal.ps1 ---- *)

(* prepare_cleanup (registered_runtime.rs): validate record;
   existing accounts SID-validated; retiring must be none; no
   cleanup logon pending. prepare (removal.rs) re-checks retiring
   with its own wording. *)
let prepare_cleanup_decision ~retiring ~any_logon_pending =
  if retiring then Error "interrupted runtime cleanup requires repair"
  else if any_logon_pending then Error "cleanup logon recovery is pending"
  else Ok ()

let removal_prepare_retiring_wording = "runtime is already retiring"

(* Per-account removal preparation: missing account requires no
   registered package and is skipped; disabled account persists
   cleanup_logon_pending + revokes ready BEFORE re-enabling,
   logon under owner impersonation with secrets pinned, then
   SID re-validate + re-disable + clear pending + persist --
   flag recovery is durable before the retirement generation
   exists, and restoration runs even when logon failed (the
   logon error propagates after). Target validated last. *)
let removal_account_steps =
  [ "local_user_flags (missing: package must be unregistered, skip)";
    "disabled: persist cleanup_logon_pending + ready=None, then clear \
     UF_ACCOUNTDISABLE";
    "impersonated pin secrets + logon_existing_sandbox_account";
    "was disabled: validate_account_sid, re-disable (restore disabled \
     sandbox account after cleanup logon), clear pending, persist";
    "propagate logon error";
    "validate_target with recorded SID";
    "push target {username, sid} + token" ]

let removal_missing_account_decision ~packages_empty =
  if packages_empty then Ok ()
  else
    Error "runtime account is missing while its package remains registered"

(* restore_disabled_accounts: setup lock, runtime record, current
   family, validate; per pending account SID-validate, flags must
   exist, set UF_ACCOUNTDISABLE, clear pending, persist each. *)
let restore_disabled_steps =
  [ "acquire setup lock 5000ms"; "load_runtime (none -> Ok)";
    "current package family (else Ok)"; "validate_record";
    "per pending account: validate_account_sid";
    "flags exist (cleanup account disappeared before flag restoration)";
    "set UF_ACCOUNTDISABLE"; "clear pending + save_runtime per account" ]

(* Retirement fence: ready revoked, retiring = fresh GUID Debug
   spelling; group SID resolved only when tokens exist. *)
let retirement_fence_decision ~tokens_empty =
  if tokens_empty then `No_group_sid else `Resolve_group_sid

(* PowerShell child: system dir via GetSystemDirectoryW into
   32768 units (0 or >= len unavailable), executable
   WindowsPowerShell\v1.0\powershell.exe regular + no reparse,
   command-line bound exe_len + script_len*2 + 64 < 32767,
   args -NoLogo -NoProfile -NonInteractive -Command <script>,
   cwd system dir, stdin/stdout piped, stderr null,
   CREATE_NO_WINDOW. Tokens duplicated into the exact child,
   non-inheritable, DUPLICATE_SAME_ACCESS. *)
let powershell_relative_path = "WindowsPowerShell\\v1.0\\powershell.exe"
let removal_child_args_prefix =
  [ "-NoLogo"; "-NoProfile"; "-NonInteractive"; "-Command" ]

let removal_command_line_ok ~exe_len ~script_len =
  exe_len + (script_len * 2) + 64 < 32767

let removal_powershell_decision ~is_file ~reparse_point =
  if is_file && not reparse_point then Ok ()
  else Error "invalid Windows PowerShell executable"

(* Plan JSON field order: key, legacy_key, value, record,
   targets (username/sid/handle), service_name, group_sid;
   written to child stdin + newline. Readiness: byte-at-a-time
   PeekNamedPipe poll, 20ms sleep when empty, 30s deadline,
   response <= 16 bytes, exactly READY\r\n or READY\n. *)
let removal_plan_fields =
  [ "key"; "legacy_key"; "value"; "record"; "targets"; "service_name";
    "group_sid" ]

let removal_ready_deadline_secs = 30
let removal_ready_poll_ms = 20
let removal_ready_max_bytes = 16

let removal_ready_decision ready =
  if String.length ready > removal_ready_max_bytes then
    Error "invalid cleanup readiness response"
  else if ready = "READY\r\n" || ready = "READY\n" then Ok ()
  else Error "cleanup profiles were not prepared"

(* commit: write COMMIT\n, then forget the child -- the pipe
   writer stays open until service exit; dropping uncommitted
   sends EOF, which only aborts profile unload in the script. *)
let removal_commit_bytes = "COMMIT\n"

(* removal.ps1 protocol gates (191 lines, include_str!): SYSTEM
   (S-1-5-18) required; strict UTF-8 single reader; empty first
   line returns; retiring generation required; <= 2 targets;
   profiles loaded per target token; READY printed; second line
   must be exactly COMMIT (case-sensitive -cne) else return;
   then ReadToEnd must be empty (service EOF) else return;
   Global\CodexSandboxSetup mutex re-acquired, registry record
   retiring generation must still match, per-profile package
   removal under impersonation with identity re-check, 50ms
   task poll, extended error throws ErrorText; registration-
   remains verification; profile unload + DeleteProfile;
   sandbox group SID re-check then NetLocalGroupDel (2220
   tolerated); legacy record deleted only on owner+home match;
   empty legacy parent removed. *)
let removal_script_gates =
  [ "SYSTEM required (S-1-5-18)"; "empty plan line returns";
    "Retirement generation required"; "Too many cleanup tokens (>2)";
    "load profiles, print READY"; "COMMIT exact (case-sensitive) else abort";
    "service EOF with no trailing bytes else abort";
    "Global\\CodexSandboxSetup mutex (Sandbox setup is still active)";
    "registry retiring generation unchanged";
    "RemovePackageAsync per family package under impersonation (Cleanup \
     identity changed)";
    "Runtime registration remains check"; "unload + DeleteProfile";
    "Sandbox group was replaced check; NetLocalGroupDel, 2220 tolerated";
    "legacy record owner+home match delete; empty parent cleanup" ]

let removal_script_max_targets = 2
let removal_script_poll_ms = 50
let neterr_group_not_found = 2220

(* ---- 8. package_lifecycle.rs + cleanup.rs + registered.rs ---- *)

(* new: RoInitialize MTA (context verbatim), Package::Current,
   preinstalled = OEM metadata Custom.data file under installed
   location (any error -> false), package full name captured.
   Drop: remove uninstalling handler, RoUninitialize. *)
let lifecycle_new_steps =
  [ "RoInitialize RO_INIT_MULTITHREADED (initialize the sandbox service \
     Windows Runtime apartment)";
    "Package::Current";
    "preinstalled probe microsoft.system.package.metadata\\Custom.data";
    "package Id FullName" ]

let preinstalled_marker_path =
  "microsoft.system.package.metadata\\Custom.data"

(* register_authenticated_user: previous record from active
   installation else disk; owner+home must match (ServiceUnavailable
   wording), desktop_installation merges previous-or-new; save;
   active installation with pinned home just swaps the record
   (restored watcher uses new desktop ownership immediately);
   otherwise impersonated pin ancestors + guard + re-pin check --
   pin failure logs and continues with no home (cleanup skipped,
   registration still succeeds); existing installation updated
   in place, else open catalog + subscribe PackageUninstalling
   filtered to this package full name. *)
let register_owner_mismatch_wording =
  "installation is already registered to a different owner or home"

let register_owner_steps =
  [ "previous = active record or load()";
    "owner+home match ensure; desktop_installation previous-or-new";
    "save record";
    "active+pinned: swap record, return";
    "impersonated pin ancestors + directory guard + re-pin read-attributes";
    "pin failure: log skipping sandbox file cleanup..., home None";
    "active: update fields in place";
    "else OpenForCurrentUser catalog (open the authenticated user's \
     package catalog)";
    "subscribe PackageUninstalling, full-name filter (subscribe to \
     authenticated package uninstall notifications)";
    "replace installation" ]

let register_pin_failure_log_prefix =
  "skipping sandbox file cleanup because the home could not be pinned: "

type register_owner_arm =
  | Roa_swap_record_only
  | Roa_update_active
  | Roa_subscribe_new

let register_owner_arm ~active ~active_home_pinned =
  if active && active_home_pinned then Roa_swap_record_only
  else if active then Roa_update_active
  else Roa_subscribe_new

(* restore_logged_in_owner: recorded session first; Complete
   returns, OwnerUnavailable falls through silently, other errors
   are retained as first failure; then enumerate all sessions
   (reserved 0, version 1), skipping the recorded id, any
   Complete wins; enumeration failure is its own context even
   when a prior failure exists; no restore -> first failure or
   Ok. *)
let restore_owner_decision ~recorded ~enumerated_restored ~first_failure =
  match recorded with
  | `Complete -> Ok ()
  | `Owner_unavailable | `Failed ->
      if enumerated_restored then Ok ()
      else (match first_failure with Some e -> Error e | None -> Ok ())

let restore_enumerate_context = "list current Windows sessions"

(* restore_authenticated_user: already installed -> Complete;
   setup lock; no record -> Complete; runtime record of another
   family -> Complete; WTSQueryUserToken failure with
   ERROR_FILE_NOT_FOUND / ERROR_CTX_WINSTATION_NOT_FOUND /
   ERROR_NO_TOKEN -> OwnerUnavailable (boot race, session change
   retries), other errors contexted; SID mismatch ->
   OwnerUnavailable; restored home resolution under impersonation
   clears created_codex_home (junction cannot authorize target
   deletion) + save_runtime; lock dropped before register. *)
let restore_token_unavailable_codes =
  [ "ERROR_FILE_NOT_FOUND"; "ERROR_CTX_WINSTATION_NOT_FOUND"; "ERROR_NO_TOKEN" ]

type restore_arm =
  | Ra_complete
  | Ra_owner_unavailable
  | Ra_register of int

let restore_arm_decision ~already_installed ~record_exists
    ~runtime_other_family ~token_error ~sid_matches ~session_id =
  if already_installed || not record_exists || runtime_other_family then
    Ra_complete
  else
    match token_error with
    | Some code when List.mem code restore_token_unavailable_codes ->
        Ra_owner_unavailable
    | Some _ -> Ra_complete (* caller maps to contexted error *)
    | None ->
        if sid_matches then Ra_register session_id else Ra_owner_unavailable

(* clean_up entry: setup lock; runtime record -> registered
   cleanup; else legacy record removed BEFORE native preparation
   (ownership retirement preserved), prepare, clean resources. *)
let lifecycle_cleanup_steps =
  [ "acquire setup lock 5000ms";
    "load_runtime -> registered clean_up";
    "legacy: remove installation record first";
    "prepare_packaged_windows_sandbox_cleanup";
    "clean_up_resources (the authenticated package installation was not \
     recorded)" ]

(* cleanup::clean_up order: started log; runtime metadata removal
   before native account deletion; native finish with desktop
   callback (reinstall check, no-record skip, impersonated
   desktop removal: created home removed only when clean-
   uninstall enabled else preserved + sandbox-group ACE revoked,
   runtime cache pinned then codex-runtimes removed + empty
   cache home pruned; NotFound tolerated per operation, errors
   aggregate "; "); context on native failure; empty-home prune
   best-effort after; finished log differs for runtime. *)
let cleanup_steps =
  [ "log sandbox uninstall cleanup started";
    "runtime: remove_metadata (removing registered runtime metadata)";
    "prepared.finish with pinned+guarded home only (removing native \
     sandbox resources)";
    "callback: owner reinstalled -> skip desktop directories";
    "callback: no desktop record -> skip";
    "callback impersonated: home remove-or-preserve+revoke CodexSandboxUsers";
    "callback: pin cache home, remove codex-runtimes, prune empty cache home";
    "aggregate errors (remove desktop directories: ...)";
    "context remove packaged Windows sandbox resources";
    "best-effort empty codex home prune";
    "finished log (runtime: native finished, registered pending)" ]

let cleanup_log_lines =
  [ "sandbox uninstall cleanup started"; "removing registered runtime metadata";
    "removing native sandbox resources";
    "skipping desktop directories: owner reinstalled the app";
    "skipping desktop directories: no desktop installation record";
    "remove desktop-created codex home"; "preserving codex home";
    "remove codex home sandbox permissions";
    "skipping codex home: no pinned home"; "remove codex runtime cache";
    "skipping cache home: no accessible directory";
    "sandbox uninstall cleanup finished";
    "native sandbox cleanup finished; registered runtime cleanup pending" ]

(* Per-operation result logging: completed / skipped not found /
   failed+aggregate. Empty-directory removal: removed / not
   found skip / not-empty preserve / other error log. *)
let cleanup_op_log ~operation = function
  | `Ok -> operation ^ ": completed"
  | `Not_found -> operation ^ ": skipped, not found"
  | `Error e -> operation ^ ": failed, " ^ e

let remove_empty_dir_log ~target = function
  | `Ok -> "removed empty " ^ target
  | `Not_found -> "skipping empty " ^ target ^ " removal: not found"
  | `Not_empty -> "preserving " ^ target ^ ": directory is not empty"
  | `Error e -> "remove empty " ^ target ^ ": failed, " ^ e

(* on_package_uninstalling matrix: retaining registration ->
   wake listener only when complete; other owner's record ->
   nothing; no retaining registration -> uninstalling :=
   not complete; read error -> log, flag untouched. *)
type uninstall_event_arm =
  | Uea_wake_listener
  | Uea_nothing
  | Uea_set_uninstalling of bool
  | Uea_log_error

let on_uninstalling_decision ~retention ~is_complete =
  match retention with
  | `Retaining -> if is_complete then Uea_wake_listener else Uea_nothing
  | `Other_owner -> Uea_nothing
  | `Not_retaining -> Uea_set_uninstalling (not is_complete)
  | `Read_error -> Uea_log_error

let on_uninstalling_error_log_prefix =
  "unable to read registered runtime ownership: "

(* registered clean_up order: other family -> Ok; retiring ->
   repair error; owner must allow; active installation must be
   the recorded owner+home; prepare_cleanup; prepare_removal;
   native prepare with retained tokens; owner re-check (reinstall
   cancels); save_runtime fence; retry_cleanup native resources;
   removal commit last. *)
let registered_cleanup_steps =
  [ "current family else Ok";
    "retiring none (interrupted runtime cleanup requires repair)";
    "owner_allows_cleanup (registered runtime owner still has the app \
     installed)";
    "active owner+home (waiting for the authenticated runtime owner and \
     home before sandbox file cleanup)";
    "prepare_cleanup"; "prepare_removal";
    "prepare native cleanup with retained tokens";
    "owner re-check (owner reinstalled before native cleanup started)";
    "save_runtime retirement fence";
    "retry_cleanup clean_up_resources"; "removal.commit" ]

(* owner_allows_cleanup: no packages -> true; not uninstalling
   or retaining registration -> false; otherwise every remaining
   package must be exactly the retiring full name (a successor
   version means update/reinstall). runtime_owner_removed:
   runtime record + current family + no owner package. *)
let owner_allows_decision ~has_packages ~uninstalling ~retaining
    ~all_retiring_package =
  if not has_packages then true
  else if (not uninstalling) || retaining then false
  else all_retiring_package

let runtime_owner_removed_decision ~record_exists ~current_family
    ~owner_has_package =
  record_exists && current_family && not owner_has_package

(* with_owner_impersonation: impersonate failure contexted;
   operation runs; RevertToSelf failure logs and aborts the
   process (continuing as the user would make machine cleanup
   unsafe) -- the operation result is never returned then. *)
let impersonation_steps =
  [ "ImpersonateLoggedOnUser (impersonate the sandbox owner)";
    "operation"; "RevertToSelf (failure: log + abort)" ]

let revert_failure_log_prefix = "unable to revert sandbox-owner impersonation: "

(* ---- 9. service/runtime_lifecycle.rs ---- *)

(* foreground_owner (debug only): setup lock; previous runtime
   record admit_owner + runtime carried over; registered runtime
   without previous runtime requires same owner; desktop merges
   only on same owner. No watcher is installed. *)
let foreground_owner_decision ~previous_runtime ~same_owner ~runtime =
  if previous_runtime then `Admit_and_carry
  else if runtime = Sr_registered && not same_owner then
    `Bail "shared sandbox resources belong to a different owner"
  else `Ok

(* run: restore disabled accounts, restore owner (failure logged,
   never fatal), report RUNNING, started log; admission callback
   registers owner; owner-check loop restores, and when the
   runtime owner is removed cleans up -> shutdown + STOP_PENDING,
   retrying pre-fence failures with the pipe kept available
   (reinstall resumes admission; SCM stop never reset), post-
   fence/no-record failures propagate. After ipc run, a stop
   request with uninstalling/owner-removed cleans up once.
   Stop reason: cleaned OwnerRemoved, else stop-requested
   StopRequested, else Shutdown. *)
let service_run_steps =
  [ "restore_disabled_accounts";
    "restore_logged_in_owner (failure logged: unable to restore package \
     uninstall listener: ...)";
    "report SERVICE_RUNNING"; "log The Codex sandbox service is running.";
    "ipc run with register + owner-check callbacks";
    "owner removed: clean_up, shutdown=true, SERVICE_STOP_PENDING";
    "pre-fence cleanup failure: log once per message, 30x1s retry wait";
    "post-ipc stop+uninstalling/removed: clean_up once";
    "stop reason OwnerRemoved/StopRequested/Shutdown" ]

type service_stop_reason = Ssr_owner_removed | Ssr_stop_requested | Ssr_shutdown

let service_stop_reason_decision ~cleaned ~stop_requested =
  if cleaned then Ssr_owner_removed
  else if stop_requested then Ssr_stop_requested
  else Ssr_shutdown

(* retry_cleanup: success returns; no service state propagates;
   unchanged failure logged once; SCM stop allows 4 one-second
   waits, 5th failure propagates (fits the 10s wait hint);
   otherwise 30x1s shutdown-aware wait, propagating when
   shutdown arrives without a stop request. *)
let retry_cleanup_stop_max_failures = 5
let retry_cleanup_stop_wait_secs = 1
let cleanup_retry_wait_polls = 30

type retry_decision = Rd_retry | Rd_propagate

let retry_cleanup_decision ~has_state ~stop_requested ~stop_failures
    ~wait_completed =
  if not has_state then Rd_propagate
  else if stop_requested then
    if stop_failures + 1 >= retry_cleanup_stop_max_failures then Rd_propagate
    else Rd_retry
  else if (not wait_completed) && not stop_requested then Rd_propagate
  else Rd_retry

let cleanup_deferred_log_prefix = "sandbox cleanup deferred: "

(* log_cleanup_error dedup: identical consecutive message logged
   once; the stored previous is always replaced. *)
let cleanup_log_decision ~previous ~message =
  previous <> Some message

(* ---- 10. bin/main root wiring registration (integrator) ---- *)

(* Survey of occx/bin/main.ml at occx head e3ab8830 (373 lines,
   read-only this round): the only section-1 arm wired is
   Codex_integration.Sandbox_linux.dispatch_arg0 () as the first
   statement of the entry let, before Cli.parse; dispatch then
   matches Help/Version/Error(exit 2)/Parsed. No `codex sandbox`
   debug entry, MXC/fs-helper/wrapper/apply-patch argv1 arms, or
   spawn-helper registration is wired in bin/main today -- those
   remain integrator rows against the round-8/11/12 tables and
   the round-15 debug-sandbox registration. This module adds no
   bin/main edit; rows below are the sandbox-side contract. *)
type bin_main_row = {
  bm_arm : string;
  bm_spelling : string;
  bm_owner : string;
  bm_never_returns : bool;
  bm_wired_today : bool;
}

let bin_main_rows =
  [ { bm_arm = "linux-sandbox helper"; bm_spelling = "argv0 basename \
        codex-linux-sandbox / inner-exe-fd";
      bm_owner = "Codex_linux_sandbox.dispatch_arg0";
      bm_never_returns = true; bm_wired_today = true };
    { bm_arm = "MXC helper"; bm_spelling = "argv1 MXC arm";
      bm_owner = "Codex_platform_spawn_pipeline / Codex_platform_effect_plans";
      bm_never_returns = true; bm_wired_today = false };
    { bm_arm = "arg0 exec helper"; bm_spelling = "argv1 exec-helper (unix)";
      bm_owner = "Codex_daemon_remote_spawn";
      bm_never_returns = true; bm_wired_today = false };
    { bm_arm = "fs helper"; bm_spelling = "argv1 fs-helper";
      bm_owner = "Codex_platform_spawn_pipeline";
      bm_never_returns = true; bm_wired_today = false };
    { bm_arm = "windows wrapper"; bm_spelling = "argv1 wrapper (windows)";
      bm_owner = "Codex_platform_host / Codex_platform_exec";
      bm_never_returns = true; bm_wired_today = false };
    { bm_arm = "core apply-patch"; bm_spelling = "argv1 apply-patch";
      bm_owner = "tools line (sandbox denial surface here)";
      bm_never_returns = true; bm_wired_today = false };
    { bm_arm = "codex sandbox debug"; bm_spelling = "CLI sandbox subcommand";
      bm_owner = "Codex_sandbox_summary_debug_service section 3/8";
      bm_never_returns = false; bm_wired_today = false };
    { bm_arm = "windows sandbox service"; bm_spelling = "separate service \
        binary main";
      bm_owner = "this module sections 3-9 (P2 OCCX-058)";
      bm_never_returns = true; bm_wired_today = false };
    { bm_arm = "bwrap wrapper"; bm_spelling = "separate bwrap binary main";
      bm_owner = "this module section 2";
      bm_never_returns = true; bm_wired_today = false };
    { bm_arm = "regular CLI"; bm_spelling = "fallthrough";
      bm_owner = "cli line"; bm_never_returns = false;
      bm_wired_today = true } ]

let bin_main_invariants =
  [ "token scrub before every helper arm";
    "helper arms run before dotenv, PATH aliases, CLI parsing";
    "dispatch_arg0 stays the first entry statement until the full \
     section-1 table lands";
    "sandbox debug entry is a CLI subcommand, not an argv0 arm";
    "service/bwrap mains are separate binaries, never linked into codex" ]

(* ---- 11. crate goldens registry (round 16 files) ---- *)

(* (path, lines, #[test]/#[test_case] attributes) at 52baeae,
   counted from the upstream tree this round. Host/platform
   execution of these suites stays post-hard-rule (OCCX-057/058);
   the pure decisions they exercise are transcribed above. *)
let round16_test_files =
  [ ("windows-sandbox-service/src/installation_record_tests.rs", 25, 1);
    ("windows-sandbox-service/src/ipc_tests.rs", 901, 27);
    ("windows-sandbox-service/src/machine_policy_tests.rs", 334, 15);
    ("windows-sandbox-service/src/main_tests.rs", 44, 6);
    ("windows-sandbox-service/src/provisioning/registered_tests.rs", 266, 3);
    ("windows-sandbox-service/src/registered_runtime/metadata_tests.rs", 97, 2);
    ("windows-sandbox-service/src/registered_runtime/\
      registration_result_tests.rs", 139, 4);
    ("windows-sandbox-service/src/registered_runtime/removal_tests.rs", 153, 2);
    ("windows-sandbox-service/src/service/runtime_lifecycle_tests.rs", 103, 2);
    ("windows-sandbox-service/src/uninstall_policy_tests.rs", 74, 4);
    ("mxc-sandbox/src/policy_tests.rs", 1158, 24);
    ("mxc-sandbox/src/transport_tests.rs", 56, 1) ]

let round16_test_totals =
  List.fold_left
    (fun (l, t) (_, lines, tests) -> (l + lines, t + tests))
    (0, 0) round16_test_files

let removal_script_lines = 191

(* ---- 12. precision corners ---- *)

(* Exit/status arithmetic: panic 101, clap 2, bwrap_main return
   truncated to 8 bits by process::exit on unix. *)
let exit_code_truncated code = code land 0xFF

(* HRESULT_FROM_WIN32: 0 stays 0, else 0x80070000 | (code &
   0xFFFF); the privilege carve-out code 15731 maps to
   0x80073D73. Negative NTSTATUS test is sign-bit only. *)
let ntstatus_failed status = status < 0

(* SID shape bounds used by the ACE scans: revision byte,
   subauthority count <= 15, SID length 8 + 4*count, allow ACE
   minimum 16 (header 4 + mask 4 + SID header 8). *)
let sid_length subauthorities = 8 + (4 * subauthorities)
let allow_ace_min_size = 16

(* ACL capacity ceiling is u16 AclSize; buffer is ceil/4 u32s;
   metadata ACE growth is exactly 8 + SID length. *)
let acl_capacity_fits capacity = capacity <= 0xFFFF

(* Command-line bound is strict <: exe + 2*script + 64 < 32767,
   so equality already fails. Known-folder scan bound is
   length < 32768 with the NUL inside the bound. Final-path
   buffer: returned length equal to buffer size resizes. *)
let command_line_equality_fails =
  not (removal_command_line_ok ~exe_len:0 ~script_len:0
       && removal_command_line_ok ~exe_len:(32767 - 64) ~script_len:0)

(* Timing budgets: registration poll 50ms unbounded while Started
   (shutdown is the only escape); removal readiness 30s/20ms;
   cleanup retry 30x1s, SCM-stop path 4 waits then 5th failure;
   setup lock 5000ms everywhere in the service. *)
let timing_budgets_ms =
  [ ("registration_poll", registration_poll_interval_ms);
    ("removal_ready_deadline", removal_ready_deadline_secs * 1000);
    ("removal_ready_poll", removal_ready_poll_ms);
    ("cleanup_retry_wait", cleanup_retry_wait_polls * 1000);
    ("setup_lock", setup_lock_timeout_ms) ]

(* Domain permission precedence is total and deny-maximal;
   effective entries keep first-seen order while the wire map
   sorts -- both facts are golden-checked below. *)
let round16_goldens_hold =
  effective_domain_entries
    [ { de_pattern = "b.example"; de_permission = Dp_allow };
      { de_pattern = "a.example"; de_permission = Dp_allow };
      { de_pattern = "b.example"; de_permission = Dp_deny };
      { de_pattern = "b.example"; de_permission = Dp_none } ]
  = [ { de_pattern = "b.example"; de_permission = Dp_deny };
      { de_pattern = "a.example"; de_permission = Dp_allow } ]
  && domain_permissions_serialize
       [ { de_pattern = "b.example"; de_permission = Dp_allow };
         { de_pattern = "a.example"; de_permission = Dp_deny } ]
     = [ ("a.example", Dp_deny); ("b.example", Dp_allow) ]
  && bwrap_main_arm ~target_os:"linux" ~bwrap_available:true
     = Bw_run_bwrap_main
  && bwrap_main_arm ~target_os:"linux" ~bwrap_available:false
     = Bw_panic_unavailable
  && bwrap_main_arm ~target_os:"macos" ~bwrap_available:true
     = Bw_panic_not_linux
  && pipe_security_descriptor "S-1-5-21-1"
     = "D:P(D;;GA;;;S-1-5-21-1)(A;;GA;;;SY)(A;;GA;;;BA)(A;;0x0012019b;;;IU)"
  && account_flags_usable 0
  && not (account_flags_usable uf_accountdisable)
  && not (account_flags_usable uf_password_expired)
  && can_resume_registration
       { rr_package_family = "Fam";
         rr_accounts =
           [ { ar_account = Acct_offline; ar_user_sid = "S-1";
               ar_alias_path = Some "a"; ar_cleanup_logon_pending = false };
             { ar_account = Acct_online; ar_user_sid = "S-2";
               ar_alias_path = Some "b"; ar_cleanup_logon_pending = false } ];
         rr_metadata_roots = []; rr_ready_package = Some "Pkg";
         rr_retiring = None }
  && hresult_from_win32 0 = 0
  && hresult_from_win32 error_packaged_service_requires_admin_privileges
     = 0x80073D73
  && registration_check_decision ~status:As_error ~extended_ok:false
       ~extended_is_privilege:true ~postcondition:true
     = Rco_forgiven_privilege_error
  && registration_check_decision ~status:As_error ~extended_ok:false
       ~extended_is_privilege:true ~postcondition:false
     <> Rco_forgiven_privilege_error
  && removal_ready_decision "READY\r\n" = Ok ()
  && removal_ready_decision "READY" <> Ok ()
  && owner_allows_decision ~has_packages:true ~uninstalling:true
       ~retaining:false ~all_retiring_package:true
  && not
       (owner_allows_decision ~has_packages:true ~uninstalling:true
          ~retaining:true ~all_retiring_package:true)
  && retry_cleanup_decision ~has_state:true ~stop_requested:true
       ~stop_failures:4 ~wait_completed:false
     = Rd_propagate
  && round16_test_totals = (3350, 91)
  && List.length bin_main_rows = 10
  && List.length
       (List.filter (fun r -> r.bm_wired_today) bin_main_rows)
     = 2
