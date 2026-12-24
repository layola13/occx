(* Completeness deepening round 18: windows identity / setup
   residual bodies. Semantic 1:1 transcription against upstream
   52baeae of the bodies earlier rounds only reached through
   comment/step projections (codex_platform_exec identity note,
   codex_windows_setup_provisioning_execution plan steps,
   codex_proxy_windows_residual one-line shapes):
   - windows-sandbox-rs/src/identity.rs (617): SandboxIdentity /
     SandboxCreds / SandboxAccountCredentialMismatch wording,
     sandbox_setup_is_complete{,_with_settings}, load_marker,
     load_users, remove_sandbox_users_file, decode_password,
     logon_existing_sandbox_account, account_logon_error,
     select_identity, require_logon_sandbox_creds,
     require_sandbox_account{,_with_setup}, run_automatic_setup,
     desired_offline_proxy_settings, refresh_logon_sandbox_creds;
   - windows-sandbox-rs/src/setup.rs residual: SetupMarker /
     SandboxUsersFile version_matches, offline_proxy_settings,
     request_mismatch_reason, SandboxNetworkIdentity
     from_permissions/uses_offline_identity,
     offline_proxy_settings_from_env, proxy_ports_from_env,
     loopback_proxy_port_from_url, profile_read_roots,
     run_elevated_setup_with_proxy_settings,
     run_elevated_setup_inner, elevated_provisioning_payload,
     resolve_profile_roots{,_for}, expand_user_profile_root_for,
     profile_child, filter_sensitive_write_roots;
   - windows-sandbox-rs/src/setup_provisioning.rs residual:
     open_setup_log, configure_offline_sandbox_network,
     persistent_directory_policy, lock_persistent_sandbox_dirs,
     lock_sandbox_bin_dir;
   - windows-sandbox-rs/src/setup_provisioning/sandbox_users.rs
     residual: resolve_sandbox_users_group_sid,
     ensure_local_group_member, sid_bytes_to_psid,
     random_password.
   Host effects enter as injected inputs at the upstream call
   boundary: file read/parse, debug/log sinks, DPAPI unprotect,
   LogonUserW, NetLocalGroupAddMembers, ConvertStringSidToSidW,
   local-user flag reads, service provisioning, elevated helper
   launch, firewall/WFP install, directory ACL locking, profile
   enumeration, canonicalization, OsRng draws/shuffle. No file is
   read, no account is touched, no process is spawned here.
   Windows logon/DPAPI/ACL/firewall arms remain unverified on
   this Linux host (platform_verified = false). Approximations
   registered: PathBuf join modelled as backslash string join;
   anyhow context chains modelled as one context + source string
   (credential mismatch keeps its distinct flag); serde JSON
   parsing is the injected parse input, only its success/None
   arms and log wording are transcribed; canonical_path_key
   reuses the copy-style shape from codex_windows_setup_
   diagnostics (canonicalize injected, dunce fallback = input).
   ococ overlap registered only: no ococ windows sandbox
   identity/setup code exists to carry over. *)

let platform_verified = false

(* ---- 0. shared shapes / constants (setup.rs, winutil.rs) ---- *)

let setup_version = 5
let offline_username = "CodexSandboxOffline"
let online_username = "CodexSandboxOnline"
let sandbox_users_group = "CodexSandboxUsers"
let sid_users = "S-1-5-32-545"

(* windows_sys constants, copied 1:1 *)
let error_logon_failure = 1326
let error_password_expired = 1330
let error_password_must_change = 1907
let uf_accountdisable = 0x0002
let uf_password_expired = 0x0080_0000
let logon32_logon_interactive = 2
let logon32_provider_default = 0
let grant_access = 1
let deny_access = 3
let delete_access = 0x0001_0000
let write_dac = 0x0004_0000
let file_generic_read = 0x0012_0089
let file_generic_write = 0x0012_0116
let file_generic_execute = 0x0012_00a0

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let eq_ignore_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b

let trim_end_matches c s =
  let rec go n = if n > 0 && s.[n - 1] = c then go (n - 1) else n in
  String.sub s 0 (go (String.length s))

(* PathBuf::join on Windows, modelled as string join. *)
let join_path a b =
  if a = "" then b
  else if a.[String.length a - 1] = '\\' || a.[String.length a - 1] = '/'
  then a ^ b
  else a ^ "\\" ^ b

let sandbox_dir codex_home = join_path codex_home ".sandbox"
let sandbox_bin_dir codex_home = join_path codex_home ".sandbox-bin"
let sandbox_secrets_dir codex_home = join_path codex_home ".sandbox-secrets"
let setup_marker_path codex_home =
  join_path (sandbox_dir codex_home) "setup_marker.json"
let sandbox_users_path codex_home =
  join_path (sandbox_secrets_dir codex_home) "sandbox_users.json"

(* anyhow error model: outermost context + source wording; the
   credential-mismatch marker stays a distinct flag so callers
   can re-provision instead of failing hard (identity.rs). *)
type identity_error = {
  context : string;
  source : string option;
  credential_mismatch : bool;
  setup_code : string option;
}

let err ?source ?setup_code context =
  Error { context; source; credential_mismatch = false; setup_code }

let err_string e =
  match e.source with
  | Some source -> e.context ^ ": " ^ source
  | None -> e.context

let ( let* ) = Result.bind

type setup_marker = {
  marker_version : int;
  marker_offline_username : string;
  marker_online_username : string;
  created_at : string option;
  marker_proxy_ports : int list;
  marker_allow_local_binding : bool;
}

type sandbox_user_record = { record_username : string; record_password : string }

type sandbox_users_file = {
  users_version : int;
  offline_record : sandbox_user_record;
  online_record : sandbox_user_record;
}

type offline_proxy_settings = {
  proxy_ports : int list;
  allow_local_binding : bool;
}

type sandbox_network_identity = Offline_identity | Online_identity

type sandbox_runtime_account = Account_offline | Account_online

let account_username = function
  | Account_offline -> offline_username
  | Account_online -> online_username

type proxy_settings_mode = Preserve | Reconcile
type provisioning_outcome = Provisioned | Unavailable
type setup_runtime = Legacy | Registered
type setup_mode = Full | Interactive_provision | Provision_only | Read_acls_only
type directory_acl = Verify_inherited | Apply_inherited | Apply_protected

let setup_mode_spelling = function
  | Full -> "full"
  | Interactive_provision -> "interactive-provision"
  | Provision_only -> "provision-only"
  | Read_acls_only -> "read-acls-only"

(* SetupMode::provisions_accounts (setup_provisioning.rs) *)
let provisions_accounts ~refresh_only = function
  | Provision_only | Interactive_provision -> true
  | Full -> not refresh_only
  | Read_acls_only -> false

(* ---- 1. setup.rs marker / identity / env bodies ---- *)

let marker_version_matches marker = marker.marker_version = setup_version
let users_version_matches users = users.users_version = setup_version

let marker_offline_proxy_settings marker =
  { proxy_ports = marker.marker_proxy_ports;
    allow_local_binding = marker.marker_allow_local_binding }

let uses_offline_identity = function
  | Offline_identity -> true
  | Online_identity -> false

(* SandboxNetworkIdentity::from_permissions *)
let network_identity_from_permissions ~proxy_enforced ~network_enabled =
  if proxy_enforced || not network_enabled then Offline_identity
  else Online_identity

let debug_int_list ports =
  "[" ^ String.concat ", " (List.map string_of_int ports) ^ "]"

let debug_bool = function true -> "true" | false -> "false"

(* SetupMarker::request_mismatch_reason: online identity never
   mismatches; local-binding mode has no port-specific loopback
   rules, so port changes alone do not require a firewall update
   while that mode stays enabled. *)
let request_mismatch_reason marker network_identity desired =
  if not (uses_offline_identity network_identity) then None
  else if
    marker.marker_allow_local_binding = desired.allow_local_binding
    && (marker.marker_allow_local_binding
        || marker.marker_proxy_ports = desired.proxy_ports)
  then None
  else
    Some
      (Printf.sprintf
         "offline firewall settings changed (stored_ports=%s, \
          desired_ports=%s, stored_allow_local_binding=%s, \
          desired_allow_local_binding=%s)"
         (debug_int_list marker.marker_proxy_ports)
         (debug_int_list desired.proxy_ports)
         (debug_bool marker.marker_allow_local_binding)
         (debug_bool desired.allow_local_binding))

let proxy_env_keys =
  [ "HTTP_PROXY"; "HTTPS_PROXY"; "ALL_PROXY"; "WS_PROXY"; "WSS_PROXY";
    "http_proxy"; "https_proxy"; "all_proxy"; "ws_proxy"; "wss_proxy" ]

let allow_local_binding_env_key = "CODEX_NETWORK_ALLOW_LOCAL_BINDING"
let windows_sandbox_proxy_ports_env_key = "CODEX_WINDOWS_SANDBOX_PROXY_PORTS"

let parse_u16 s =
  let s =
    if String.length s > 0 && s.[0] = '+' then
      String.sub s 1 (String.length s - 1)
    else s
  in
  if s = "" || not (String.for_all (fun c -> c >= '0' && c <= '9') s) then
    None
  else
    match int_of_string_opt s with
    | Some n when n <= 65535 -> Some n
    | _ -> None

(* loopback_proxy_port_from_url: authority after "://", up to the
   first '/', userinfo stripped at the last '@'; bracketed IPv6
   only ::1, bare host only localhost / 127.0.0.1; port non-zero. *)
let loopback_proxy_port_from_url url =
  let trimmed = String.trim url in
  let find_sub sub s =
    let n = String.length s and m = String.length sub in
    let rec go i =
      if i + m > n then None
      else if String.sub s i m = sub then Some i
      else go (i + 1)
    in
    go 0
  in
  match find_sub "://" trimmed with
  | None -> None
  | Some i ->
      let rest =
        String.sub trimmed (i + 3) (String.length trimmed - i - 3)
      in
      let authority =
        match String.index_opt rest '/' with
        | Some j -> String.sub rest 0 j
        | None -> rest
      in
      let host_port =
        match String.rindex_opt authority '@' with
        | Some j ->
            String.sub authority (j + 1) (String.length authority - j - 1)
        | None -> authority
      in
      if starts_with ~prefix:"[" host_port then
        match String.index_opt host_port ']' with
        | None -> None
        | Some j ->
            let host = String.sub host_port 1 (j - 1) in
            if host <> "::1" then None
            else
              let tail =
                String.sub host_port (j + 1)
                  (String.length host_port - j - 1)
              in
              if not (starts_with ~prefix:":" tail) then None
              else
                match
                  parse_u16
                    (String.sub tail 1 (String.length tail - 1))
                with
                | Some port when port <> 0 -> Some port
                | _ -> None
      else
        match String.rindex_opt host_port ':' with
        | None -> None
        | Some j ->
            let host = String.sub host_port 0 j in
            if not (eq_ignore_case host "localhost" || host = "127.0.0.1")
            then None
            else
              match
                parse_u16
                  (String.sub host_port (j + 1)
                     (String.length host_port - j - 1))
              with
              | Some port when port <> 0 -> Some port
              | _ -> None

(* proxy_ports_from_env: BTreeSet over PROXY_ENV_KEYS loopback
   ports plus the comma-separated internal wire key (trimmed,
   u16-parsed, zero filtered); sorted, deduplicated. *)
let proxy_ports_from_env env =
  let ports = ref [] in
  let add port = if not (List.mem port !ports) then ports := port :: !ports in
  List.iter
    (fun key ->
      match List.assoc_opt key env with
      | Some value -> (
          match loopback_proxy_port_from_url value with
          | Some port -> add port
          | None -> ())
      | None -> ())
    proxy_env_keys;
  (match List.assoc_opt windows_sandbox_proxy_ports_env_key env with
   | Some value ->
       List.iter
         (fun part ->
           match parse_u16 (String.trim part) with
           | Some port when port <> 0 -> add port
           | _ -> ())
         (String.split_on_char ',' value)
   | None -> ());
  List.sort compare !ports

(* offline_proxy_settings_from_env *)
let offline_proxy_settings_from_env env network_identity =
  if not (uses_offline_identity network_identity) then
    { proxy_ports = []; allow_local_binding = false }
  else
    { proxy_ports = proxy_ports_from_env env;
      allow_local_binding =
        (match List.assoc_opt allow_local_binding_env_key env with
         | Some value -> value = "1"
         | None -> false) }

let userprofile_root_exclusions =
  [ ".ssh"; ".tsh"; ".brev"; ".gnupg"; ".aws"; ".azure"; ".kube";
    ".docker"; ".config"; ".npm"; ".pki"; ".terraform.d" ]

(* profile_read_roots: enumeration failure falls back to the
   profile root itself; otherwise entries minus the exclusion
   table (ASCII case-insensitive), enumeration order kept. *)
let profile_read_roots ~read_dir user_profile =
  match read_dir user_profile with
  | Error _ -> [ user_profile ]
  | Ok entries ->
      List.filter_map
        (fun (name, path) ->
          if
            List.exists
              (fun excluded -> eq_ignore_case name excluded)
              userprofile_root_exclusions
          then None
          else Some path)
        entries

(* canonical_path_key (path_normalization.rs): canonicalize with
   input fallback, backslash -> slash, ASCII lowercase. *)
let canonical_path_key ~canonicalize path =
  let canonical =
    match canonicalize path with Ok resolved -> resolved | Error _ -> path
  in
  String.lowercase_ascii
    (String.map (fun c -> if c = '\\' then '/' else c) canonical)

(* profile_child: first component under the profile prefix,
   empty component is None. *)
let profile_child ~key ~profile_prefix =
  if not (starts_with ~prefix:profile_prefix key) then None
  else
    let rest =
      String.sub key (String.length profile_prefix)
        (String.length key - String.length profile_prefix)
    in
    let first =
      match String.index_opt rest '/' with
      | Some j -> String.sub rest 0 j
      | None -> rest
    in
    if first = "" then None else Some first

(* expand_user_profile_root_for: BTreeMap keyed by canonical key
   (first spelling wins, sorted by key on collect); a profile
   root entry is replaced by its enumerated children, inserted
   over any same-key entry. *)
let expand_user_profile_root_for ~canonicalize ~read_dir roots user_profile =
  let key_of = canonical_path_key ~canonicalize in
  let by_path = ref [] in
  let insert_overwrite key root =
    by_path := (key, root) :: List.remove_assoc key !by_path
  in
  List.iter
    (fun root ->
      let key = key_of root in
      if not (List.mem_assoc key !by_path) then
        by_path := (key, root) :: !by_path)
    roots;
  let profile_key = key_of user_profile in
  if List.mem_assoc profile_key !by_path then begin
    by_path := List.remove_assoc profile_key !by_path;
    List.iter
      (fun child -> insert_overwrite (key_of child) child)
      (profile_read_roots ~read_dir user_profile)
  end;
  !by_path
  |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  |> List.map snd

(* resolve_profile_roots_for: expand, then drop the profile root
   itself and any direct child in the exclusion table or named
   by an ssh-config dependency's first profile component. *)
let resolve_profile_roots_for ~canonicalize ~read_dir
    ~ssh_config_dependency_paths roots user_profile =
  let key_of = canonical_path_key ~canonicalize in
  let expanded =
    expand_user_profile_root_for ~canonicalize ~read_dir roots user_profile
  in
  let dependencies = ssh_config_dependency_paths user_profile in
  let user_profile_key = key_of user_profile in
  let profile_prefix = trim_end_matches '/' user_profile_key ^ "/" in
  let excluded = ref (List.map String.lowercase_ascii userprofile_root_exclusions) in
  List.iter
    (fun path ->
      match profile_child ~key:(key_of path) ~profile_prefix with
      | Some child ->
          if not (List.mem child !excluded) then excluded := child :: !excluded
      | None -> ())
    dependencies;
  List.filter
    (fun root ->
      let key = key_of root in
      key <> user_profile_key
      &&
      match profile_child ~key ~profile_prefix with
      | None -> true
      | Some child -> not (List.mem child !excluded))
    expanded

(* resolve_profile_roots: no USERPROFILE keeps roots untouched. *)
let resolve_profile_roots ~canonicalize ~read_dir
    ~ssh_config_dependency_paths ~user_profile roots =
  match user_profile with
  | None -> roots
  | Some profile ->
      resolve_profile_roots_for ~canonicalize ~read_dir
        ~ssh_config_dependency_paths roots profile

(* filter_sensitive_write_roots: never grant capability write to
   CODEX_HOME itself or anything at/under .sandbox, .sandbox-bin
   or .sandbox-secrets (canonical-key prefix arms). *)
let filter_sensitive_write_roots ~canonicalize roots codex_home =
  let key_of = canonical_path_key ~canonicalize in
  let codex_home_key = key_of codex_home in
  let guarded dir =
    let key = key_of dir in
    (key, trim_end_matches '/' key ^ "/")
  in
  let sbx = guarded (sandbox_dir codex_home) in
  let sbx_bin = guarded (sandbox_bin_dir codex_home) in
  let secrets = guarded (sandbox_secrets_dir codex_home) in
  List.filter
    (fun root ->
      let key = key_of root in
      key <> codex_home_key
      && List.for_all
           (fun (dir_key, dir_prefix) ->
             key <> dir_key && not (starts_with ~prefix:dir_prefix key))
           [ sbx; sbx_bin; secrets ])
    roots

(* ---- 2. identity.rs host boundary ---- *)

type file_read_error = Not_found | Read_failed of string

(* Injected host effects at the upstream call boundary.  Every
   field mirrors one upstream call: fs::read_to_string / fs::read,
   serde_json::from_str, debug_log / log_note, fs::remove_file,
   dpapi::unprotect, LogonUserW, winutil::local_user_flags,
   registered-core probes, run_full_setup (run_automatic_setup
   upstream), service provisioning, the elevated helper, and
   run_setup_refresh_inner. *)
type identity_host = {
  read_text_file : string -> (string, file_read_error) result;
  parse_marker : string -> (setup_marker, string) result;
  parse_users : string -> (sandbox_users_file, string) result;
  debug_log : string -> string option -> unit;
  log_note : string -> string option -> unit;
  remove_file : string -> (unit, file_read_error) result;
  dpapi_unprotect : string -> (string, string) result;
  logon_user :
    username:string ->
    domain:string ->
    password:string ->
    logon_type:int ->
    provider:int ->
    (string, int option * string) result;
  read_local_user_flags : string -> (int option, string) result;
  registered_core_requested : unit -> bool;
  registered_setup_is_ready : string -> (bool, string) result;
  registration_required : string -> bool;
  run_full_setup :
    codex_home:string -> settings:offline_proxy_settings -> (unit, identity_error) result;
  provision_via_service :
    codex_home:string ->
    settings:offline_proxy_settings ->
    http_ports:int list ->
    socks_ports:int list ->
    (provisioning_outcome, identity_error) result;
  listeners_from_env : (string * string) list -> int list * int list;
  run_elevated_setup :
    codex_home:string ->
    settings:offline_proxy_settings ->
    (unit, identity_error) result;
  validate_elevated_filesystem_policy : unit -> (unit, identity_error) result;
  create_sandbox_dir : string -> (unit, string) result;
  is_elevated : unit -> (bool, string) result;
  current_setup_user : unit -> (string, identity_error) result;
  otel_settings : string option;
  run_setup_exe :
    payload:elevation_payload ->
    needs_elevation:bool ->
    codex_home:string ->
    retained_handles:string list ->
    (unit, identity_error) result;
  current_setup_runtime : unit -> setup_runtime;
  run_setup_refresh_inner :
    codex_home:string ->
    read_roots_override:string list option ->
    read_roots_include_platform_defaults:bool ->
    write_roots_override:string list option ->
    deny_read_paths:string list ->
    deny_write_paths:string list ->
    requested_read_roots:string list ->
    settings:offline_proxy_settings ->
    runtime:setup_runtime ->
    (unit, identity_error) result;
}

and elevation_payload = {
  payload_version : int;
  payload_offline_username : string;
  payload_online_username : string;
  payload_codex_home : string;
  payload_command_cwd : string;
  payload_read_roots : string list;
  payload_write_roots : string list;
  payload_deny_read_paths : string list;
  payload_deny_write_paths : string list;
  payload_proxy_ports : int list;
  payload_allow_local_binding : bool;
  payload_real_user : string;
  payload_otel : string option;
  payload_user_profile : string option;
  payload_allow_profile_listing : bool;
  payload_mode : setup_mode;
  payload_runtime : setup_runtime;
  payload_refresh_only : bool;
}

type sandbox_identity = { identity_username : string; identity_password : string }
type sandbox_creds = { creds_username : string; creds_password : string }

let credential_mismatch_display =
  "Windows rejected the stored sandbox account password"

(* load_marker: read/parse failure logs and yields None (never an
   error); NotFound is silent None. *)
let load_marker host codex_home =
  match host.read_text_file (setup_marker_path codex_home) with
  | Ok contents -> (
      match host.parse_marker contents with
      | Ok marker -> Ok (Some marker)
      | Error parse_err ->
          host.debug_log
            (Printf.sprintf "sandbox setup marker parse failed: %s" parse_err)
            (Some codex_home);
          Ok None)
  | Error Not_found -> Ok None
  | Error (Read_failed read_err) ->
      host.debug_log
        (Printf.sprintf "sandbox setup marker read failed: %s" read_err)
        (Some codex_home);
      Ok None

(* load_users: same arms, users wording. *)
let load_users host codex_home =
  match host.read_text_file (sandbox_users_path codex_home) with
  | Error Not_found -> Ok None
  | Error (Read_failed read_err) ->
      host.debug_log
        (Printf.sprintf "sandbox users read failed: %s" read_err)
        (Some codex_home);
      Ok None
  | Ok contents -> (
      match host.parse_users contents with
      | Ok users -> Ok (Some users)
      | Error parse_err ->
          host.debug_log
            (Printf.sprintf "sandbox users parse failed: %s" parse_err)
            (Some codex_home);
          Ok None)

(* sandbox_setup_is_complete: marker version, then registered-core
   readiness when requested (probe error counts as not ready),
   then users version; each arm short-circuits. *)
let sandbox_setup_is_complete host codex_home =
  match load_marker host codex_home with
  | Ok (Some marker) when marker_version_matches marker ->
      if
        host.registered_core_requested ()
        && not
             (match host.registered_setup_is_ready codex_home with
              | Ok ready -> ready
              | Error _ -> false)
      then false
      else
        (match load_users host codex_home with
         | Ok (Some users) -> users_version_matches users
         | _ -> false)
  | _ -> false

(* sandbox_setup_is_complete_with_settings: both port lists sorted
   before comparison; users file only read when marker arms hold. *)
let sandbox_setup_is_complete_with_settings host codex_home settings =
  match load_marker host codex_home with
  | Ok (Some marker) ->
      marker_version_matches marker
      && List.sort compare marker.marker_proxy_ports
         = List.sort compare settings.proxy_ports
      && marker.marker_allow_local_binding = settings.allow_local_binding
      &&
      (match load_users host codex_home with
       | Ok (Some users) -> users_version_matches users
       | _ -> false)
  | _ -> false

(* remove_sandbox_users_file: log first, NotFound is success,
   other failures carry "delete {path}" context. *)
let remove_sandbox_users_file host codex_home reason =
  let path = sandbox_users_path codex_home in
  host.debug_log
    (Printf.sprintf "%s; deleting %s" reason path)
    (Some codex_home);
  match host.remove_file path with
  | Ok () -> Ok ()
  | Error Not_found -> Ok ()
  | Error (Read_failed remove_err) ->
      err ~source:remove_err (Printf.sprintf "delete %s" path)

(* base64 STANDARD decode (decode_password's first arm): strict
   alphabet, length multiple of 4, padding only as final = / ==. *)
let base64_decode_standard input =
  let value = function
    | 'A' .. 'Z' as c -> Char.code c - Char.code 'A'
    | 'a' .. 'z' as c -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' as c -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let n = String.length input in
  if n mod 4 <> 0 then Error "invalid base64 length"
  else
    let padding =
      if n >= 2 && input.[n - 1] = '=' && input.[n - 2] = '=' then 2
      else if n >= 1 && input.[n - 1] = '=' then 1
      else 0
    in
    let buf = Buffer.create (n / 4 * 3) in
    let rec go i =
      if i >= n then Ok (Buffer.contents buf)
      else
        let quad = String.sub input i 4 in
        let last = i + 4 = n in
        let vals =
          List.init 4 (fun j ->
              if quad.[j] = '=' then 0 else value quad.[j])
        in
        let pad_ok =
          (not last && not (String.contains quad '='))
          || (last
              &&
              match padding with
              | 0 -> not (String.contains quad '=')
              | 1 -> quad.[3] = '=' && quad.[2] <> '='
              | _ -> quad.[2] = '=' && quad.[3] = '=')
        in
        if
          (not pad_ok)
          || List.exists2
               (fun c v -> c <> '=' && v < 0)
               (List.init 4 (fun j -> quad.[j]))
               vals
        then Error "invalid base64 symbol"
        else begin
          let acc =
            List.fold_left (fun a v -> (a lsl 6) lor v) 0 vals
          in
          Buffer.add_char buf (Char.chr ((acc lsr 16) land 0xff));
          if not (last && padding = 2) then
            Buffer.add_char buf (Char.chr ((acc lsr 8) land 0xff));
          if not (last && padding >= 1) then
            Buffer.add_char buf (Char.chr (acc land 0xff));
          go (i + 4)
        end
    in
    go 0

(* String::from_utf8 validity arm of decode_password. *)
let utf8_valid s =
  let n = String.length s in
  let cont i = i < n && Char.code s.[i] land 0xc0 = 0x80 in
  let rec go i =
    if i >= n then true
    else
      let b = Char.code s.[i] in
      if b < 0x80 then go (i + 1)
      else if b >= 0xc2 && b <= 0xdf then cont (i + 1) && go (i + 2)
      else if b = 0xe0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0xa0 && Char.code s.[i + 1] <= 0xbf
        && cont (i + 2) && go (i + 3)
      else if b >= 0xe1 && b <= 0xec then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if b = 0xed then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80 && Char.code s.[i + 1] <= 0x9f
        && cont (i + 2) && go (i + 3)
      else if b >= 0xee && b <= 0xef then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if b = 0xf0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x90 && Char.code s.[i + 1] <= 0xbf
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if b >= 0xf1 && b <= 0xf3 then
        cont (i + 1) && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if b = 0xf4 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80 && Char.code s.[i + 1] <= 0x8f
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else false
  in
  go 0

(* decode_password: base64 -> DPAPI unprotect -> UTF-8, contexts
   in upstream order; DPAPI error propagates unwrapped. *)
let decode_password host record =
  match base64_decode_standard record.record_password with
  | Error decode_err -> err ~source:decode_err "base64 decode password"
  | Ok blob -> (
      match host.dpapi_unprotect blob with
      | Error dpapi_err -> err dpapi_err
      | Ok decrypted ->
          if utf8_valid decrypted then Ok decrypted
          else err "sandbox password not utf-8")

(* account_logon_error: logon-failure / password-expired /
   must-change raw codes become the distinct credential-mismatch
   context; anything else keeps the generic context. *)
let account_logon_error (raw_os_error, message) =
  let bad_password =
    match raw_os_error with
    | Some code ->
        code = error_logon_failure || code = error_password_expired
        || code = error_password_must_change
    | None -> false
  in
  if bad_password then
    Error
      { context = credential_mismatch_display;
        source = Some message;
        credential_mismatch = true;
        setup_code = None }
  else err ~source:message "log on existing sandbox account"

(* logon_existing_sandbox_account: strict read/parse (errors
   propagate, no debug-log fallback, no diagnostic files),
   version ensures, record-username match (ASCII case-insensitive),
   then LogonUserW with domain ".", interactive, default provider.
   The returned token is the host's opaque handle string. *)
let logon_existing_sandbox_account host codex_home account =
  let read_strict path context =
    match host.read_text_file path with
    | Ok contents -> Ok contents
    | Error Not_found -> err ~source:"file not found" context
    | Error (Read_failed read_err) -> err ~source:read_err context
  in
  let* marker_contents =
    read_strict (setup_marker_path codex_home) "read sandbox setup marker"
  in
  let* marker =
    match host.parse_marker marker_contents with
    | Ok marker -> Ok marker
    | Error parse_err -> err ~source:parse_err "parse sandbox setup marker"
  in
  let* () =
    if marker_version_matches marker then Ok ()
    else err "sandbox setup marker is missing or incompatible"
  in
  let* users_contents =
    read_strict (sandbox_users_path codex_home) "read sandbox accounts"
  in
  let* users =
    match host.parse_users users_contents with
    | Ok users -> Ok users
    | Error parse_err -> err ~source:parse_err "parse sandbox accounts"
  in
  let* () =
    if users_version_matches users then Ok ()
    else err "sandbox accounts are incompatible"
  in
  let record =
    match account with
    | Account_offline -> users.offline_record
    | Account_online -> users.online_record
  in
  let* () =
    if eq_ignore_case record.record_username (account_username account) then
      Ok ()
    else err "sandbox account record does not match the managed account"
  in
  let* password = decode_password host record in
  match
    host.logon_user ~username:(account_username account) ~domain:"."
      ~password ~logon_type:logon32_logon_interactive
      ~provider:logon32_provider_default
  with
  | Ok token -> Ok token
  | Error logon_err -> account_logon_error logon_err

(* select_identity: re-loads marker and users (upstream does not
   reuse the caller's copies); any missing/incompatible arm is
   None, decode failure propagates. *)
let select_identity host network_identity codex_home =
  let* marker = load_marker host codex_home in
  match marker with
  | Some marker when marker_version_matches marker -> (
      let* users = load_users host codex_home in
      match users with
      | Some users when users_version_matches users ->
          let chosen =
            match network_identity with
            | Offline_identity -> users.offline_record
            | Online_identity -> users.online_record
          in
          let* password = decode_password host chosen in
          Ok
            (Some
               { identity_username = chosen.record_username;
                 identity_password = password })
      | _ -> Ok None)
  | _ -> Ok None

(* desired_offline_proxy_settings: Preserve + version-matching
   marker keeps stored settings; every other arm reconciles from
   the environment. *)
let desired_offline_proxy_settings marker mode env network_identity =
  match (marker, mode) with
  | Some marker, Preserve when marker_version_matches marker ->
      marker_offline_proxy_settings marker
  | _ -> offline_proxy_settings_from_env env network_identity

(* require_sandbox_account_with_setup: marker/request-mismatch/
   users arms pick the setup reason; a selected identity is then
   repaired when either managed account is missing, disabled or
   password-expired (flag-read error is not repair; users file
   deleted first so older services cannot trust stale creds),
   and dropped when protected-Core registration is stale.  Setup
   runs at most once, then registration + password-expiry are
   re-verified and identity is re-selected. *)
let require_sandbox_account_with_setup host ~codex_home ~env ~proxy_enforced
    ~network_enabled ~proxy_settings_mode =
  let sandbox_dir_path = sandbox_dir codex_home in
  let network_identity =
    network_identity_from_permissions ~proxy_enforced ~network_enabled
  in
  let* marker = load_marker host codex_home in
  let desired =
    desired_offline_proxy_settings marker proxy_settings_mode env
      network_identity
  in
  let setup_reason = ref None in
  let* identity =
    match marker with
    | Some marker when marker_version_matches marker -> (
        match request_mismatch_reason marker network_identity desired with
        | Some reason ->
            setup_reason := Some reason;
            Ok None
        | None ->
            let* selected = select_identity host network_identity codex_home in
            if selected = None then
              setup_reason :=
                Some "sandbox users missing or incompatible with marker version";
            Ok selected)
    | _ ->
        setup_reason := Some "sandbox setup marker missing or incompatible";
        Ok None
  in
  let identity = ref identity in
  let* () =
    if !identity = None then Ok ()
    else
      let rec repair = function
        | [] -> Ok ()
        | username :: rest ->
            let needs_repair =
              match host.read_local_user_flags username with
              | Ok (Some flags) ->
                  flags land (uf_accountdisable lor uf_password_expired) <> 0
              | Ok None -> true
              | Error _ -> false
            in
            if needs_repair then
              let reason =
                "sandbox account is missing, disabled, or password expired"
              in
              let* () = remove_sandbox_users_file host codex_home reason in
              setup_reason := Some reason;
              identity := None;
              Ok ()
            else repair rest
      in
      repair [ offline_username; online_username ]
  in
  if !identity <> None && host.registration_required codex_home then begin
    setup_reason :=
      Some "protected Core registration is missing or out of date";
    identity := None
  end;
  let* () =
    if !identity <> None then Ok ()
    else begin
      (match !setup_reason with
       | Some reason ->
           host.log_note
             (Printf.sprintf "sandbox setup required: %s" reason)
             (Some sandbox_dir_path)
       | None -> host.log_note "sandbox setup required" (Some sandbox_dir_path));
      let* () = host.run_full_setup ~codex_home ~settings:desired in
      let* () =
        if host.registration_required codex_home then
          err "protected Core setup did not publish ready runtime ownership"
        else Ok ()
      in
      let rec check_expired = function
        | [] -> Ok ()
        | username :: rest -> (
            match host.read_local_user_flags username with
            | Ok (Some flags) when flags land uf_password_expired <> 0 ->
                err
                  "Windows sandbox account password is still expired after \
                   setup"
            | _ -> check_expired rest)
      in
      let* () = check_expired [ offline_username; online_username ] in
      let* selected = select_identity host network_identity codex_home in
      identity := selected;
      Ok ()
    end
  in
  match !identity with
  | Some identity ->
      Ok
        ( { creds_username = identity.identity_username;
            creds_password = identity.identity_password },
          desired )
  | None ->
      err
        "Windows sandbox setup is missing or out of date; rerun the sandbox \
         setup with elevation"

(* require_sandbox_account: registration_required is registered-
   core requested AND not ready (probe error = not ready);
   run_full_setup is run_automatic_setup upstream, injected here
   through the host record. *)
let require_sandbox_account host ~codex_home ~env ~proxy_enforced
    ~network_enabled ~proxy_settings_mode =
  let host =
    { host with
      registration_required =
        (fun home ->
          host.registered_core_requested ()
          &&
          match host.registered_setup_is_ready home with
          | Ok ready -> not ready
          | Error _ -> true) }
  in
  require_sandbox_account_with_setup host ~codex_home ~env ~proxy_enforced
    ~network_enabled ~proxy_settings_mode

(* run_automatic_setup: installed service preferred regardless of
   the onboarding gate; listeners retained to the desired ports
   (preserve-mode saved ports may differ from the environment);
   only Unavailable falls back to the UAC/elevated helper,
   service errors propagate. *)
let run_automatic_setup host ~codex_home ~env ~settings =
  let http_ports, socks_ports = host.listeners_from_env env in
  let retain ports =
    List.filter (fun port -> List.mem port settings.proxy_ports) ports
  in
  let* outcome =
    host.provision_via_service ~codex_home ~settings
      ~http_ports:(retain http_ports) ~socks_ports:(retain socks_ports)
  in
  match outcome with
  | Provisioned -> Ok ()
  | Unavailable -> host.run_elevated_setup ~codex_home ~settings

(* require_logon_sandbox_creds: account first, then ACL refresh
   with deny overrides always Some, requested read roots default
   empty, desired settings passed through. *)
let require_logon_sandbox_creds host ~codex_home ~env ~proxy_enforced
    ~network_enabled ~proxy_settings_mode ~read_roots_override
    ~read_roots_include_platform_defaults ~write_roots_override
    ~deny_read_paths_override ~deny_write_paths_override =
  let runtime = host.current_setup_runtime () in
  let* creds, settings =
    require_sandbox_account host ~codex_home ~env ~proxy_enforced
      ~network_enabled ~proxy_settings_mode
  in
  let* () =
    host.run_setup_refresh_inner ~codex_home ~read_roots_override
      ~read_roots_include_platform_defaults ~write_roots_override
      ~deny_read_paths:deny_read_paths_override
      ~deny_write_paths:deny_write_paths_override
      ~requested_read_roots:
        (match read_roots_override with Some roots -> roots | None -> [])
      ~settings ~runtime
  in
  Ok creds

(* refresh_logon_sandbox_creds: delete stored users first (login
   failed), then the full require path re-provisions. *)
let refresh_logon_sandbox_creds host ~codex_home ~env ~proxy_enforced
    ~network_enabled ~proxy_settings_mode ~read_roots_override
    ~read_roots_include_platform_defaults ~write_roots_override
    ~deny_read_paths_override ~deny_write_paths_override =
  let* () =
    remove_sandbox_users_file host codex_home "sandbox user login failed"
  in
  require_logon_sandbox_creds host ~codex_home ~env ~proxy_enforced
    ~network_enabled ~proxy_settings_mode ~read_roots_override
    ~read_roots_include_platform_defaults ~write_roots_override
    ~deny_read_paths_override ~deny_write_paths_override

(* ---- 3. setup.rs elevated-setup residual ---- *)

(* offline_proxy_settings_for_request *)
let offline_proxy_settings_for_request ~override_settings ~env ~proxy_enforced
    ~network_enabled =
  match override_settings with
  | Some settings -> settings
  | None ->
      offline_proxy_settings_from_env env
        (network_identity_from_permissions ~proxy_enforced ~network_enabled)

(* elevated_provisioning_payload: command_cwd is codex_home (not
   the request cwd), roots/deny lists empty, interactive-provision
   legacy payload, no user profile, listing not allowed. *)
let elevated_provisioning_payload ~codex_home ~env ~proxy_enforced
    ~network_enabled ~override_settings ~real_user ~otel =
  let settings =
    offline_proxy_settings_for_request ~override_settings ~env ~proxy_enforced
      ~network_enabled
  in
  { payload_version = setup_version;
    payload_offline_username = offline_username;
    payload_online_username = online_username;
    payload_codex_home = codex_home;
    payload_command_cwd = codex_home;
    payload_read_roots = [];
    payload_write_roots = [];
    payload_deny_read_paths = [];
    payload_deny_write_paths = [];
    payload_proxy_ports = settings.proxy_ports;
    payload_allow_local_binding = settings.allow_local_binding;
    payload_real_user = real_user;
    payload_otel = otel;
    payload_user_profile = None;
    payload_allow_profile_listing = false;
    payload_mode = Interactive_provision;
    payload_runtime = Legacy;
    payload_refresh_only = false }

(* run_elevated_setup_inner: registered core refused, policy
   validated, sandbox dir created before the helper sees it,
   elevation probed, helper launched with no retained handles. *)
let run_elevated_setup_inner host ~codex_home ~env ~proxy_enforced
    ~network_enabled ~override_settings =
  let* () =
    if host.registered_core_requested () then
      err "registered Core requires the sandbox service; retry service setup"
    else Ok ()
  in
  let* () = host.validate_elevated_filesystem_policy () in
  let sbx_dir = sandbox_dir codex_home in
  let* () =
    match host.create_sandbox_dir sbx_dir with
    | Ok () -> Ok ()
    | Error create_err ->
        err ~setup_code:"orchestrator_sandbox_dir_create_failed"
          (Printf.sprintf "failed to create sandbox dir %s: %s" sbx_dir
             create_err)
  in
  let* real_user = host.current_setup_user () in
  let payload =
    elevated_provisioning_payload ~codex_home ~env ~proxy_enforced
      ~network_enabled ~override_settings ~real_user
      ~otel:host.otel_settings
  in
  let* needs_elevation =
    match host.is_elevated () with
    | Ok elevated -> Ok (not elevated)
    | Error elevation_err ->
        err ~setup_code:"orchestrator_elevation_check_failed"
          (Printf.sprintf "failed to determine elevation state: %s"
             elevation_err)
  in
  host.run_setup_exe ~payload ~needs_elevation ~codex_home
    ~retained_handles:[]

(* run_elevated_setup_with_proxy_settings: registered core
   reconciles through the authenticated service (listeners
   retained to the settings ports, Unavailable is an error);
   legacy goes through the elevated helper inner path. *)
let run_elevated_setup_with_proxy_settings host ~codex_home ~env
    ~proxy_enforced ~network_enabled settings =
  if host.registered_core_requested () then begin
    let* () = host.validate_elevated_filesystem_policy () in
    let http_ports, socks_ports = host.listeners_from_env env in
    let retain ports =
      List.filter (fun port -> List.mem port settings.proxy_ports) ports
    in
    let* outcome =
      host.provision_via_service ~codex_home ~settings
        ~http_ports:(retain http_ports) ~socks_ports:(retain socks_ports)
    in
    if outcome = Provisioned then Ok ()
    else err "registered Core reconciliation requires the sandbox service"
  end
  else
    run_elevated_setup_inner host ~codex_home ~env ~proxy_enforced
      ~network_enabled ~override_settings:(Some settings)

(* ---- 4. setup_provisioning.rs residual ---- *)

type setup_log_kind = Setup_log_writer | Daily_log_writer

(* open_setup_log: provision-only uses the setup log writer,
   every other mode the daily log with its context. *)
let open_setup_log ~setup_log_writer ~log_writer sbx_dir mode =
  match mode with
  | Provision_only -> (
      match setup_log_writer sbx_dir with
      | Ok () -> Ok Setup_log_writer
      | Error e -> Error e)
  | Full | Interactive_provision | Read_acls_only -> (
      match log_writer sbx_dir with
      | Ok () -> Ok Daily_log_writer
      | Error log_err -> err ~source:(err_string log_err) "open daily sandbox log")

(* configure_offline_sandbox_network: blocked loopback ranges
   only when local binding is disallowed; allowlist, network
   blocks, then WFP install (marker/accounts must not publish
   before the WFP policy commits).  Errors without an embedded
   setup failure are wrapped as firewall-rule failures with the
   action wording; structured failures pass through. *)
let configure_offline_sandbox_network ~blocked_loopback_tcp_ranges
    ~ensure_offline_proxy_allowlist ~ensure_offline_network_blocks
    ~install_wfp_filters ~log ~allow_local_binding ~proxy_ports
    ~offline_username:offline_user ~offline_sid_str ~otel =
  let firewall_error action e =
    match e.setup_code with
    | Some _ -> Error e
    | None ->
        err ~setup_code:"helper_firewall_rule_create_or_add_failed"
          (Printf.sprintf "%s failed: %s" action (err_string e))
  in
  let blocked_tcp =
    if allow_local_binding then None
    else Some (blocked_loopback_tcp_ranges proxy_ports)
  in
  let* () =
    match ensure_offline_proxy_allowlist ~offline_sid_str ~blocked_tcp with
    | Ok () -> Ok ()
    | Error e -> firewall_error "ensure offline proxy allowlist" e
  in
  let* () =
    match ensure_offline_network_blocks ~offline_sid_str with
    | Ok () -> Ok ()
    | Error e -> firewall_error "ensure offline network blocks" e
  in
  match
    install_wfp_filters ~offline_username:offline_user ~blocked_tcp ~otel
      ~log:(fun message -> ignore (log message))
  with
  | Ok () -> Ok ()
  | Error e -> firewall_error "install sandbox WFP filters" e

type lock_dir_call = {
  lock_path : string;
  lock_real_user : string;
  lock_group_sid : string;
  lock_access_mode : int;
  lock_group_mask : int;
  lock_real_user_mask : int;
  lock_policy : directory_acl;
  lock_mode : setup_mode;
}

(* persistent_directory_policy: .sandbox granted to the group,
   .sandbox-secrets denied, group RWX+DELETE, real user RWX;
   failures wrap as helper sandbox-lock failures naming the dir. *)
let persistent_directory_policy ~lock_sandbox_dir ~codex_home ~real_user
    ~sandbox_group_sid ~policy ~mode =
  let group_mask =
    file_generic_read lor file_generic_write lor file_generic_execute
  in
  let call path access_mode =
    { lock_path = path;
      lock_real_user = real_user;
      lock_group_sid = sandbox_group_sid;
      lock_access_mode = access_mode;
      lock_group_mask = group_mask lor delete_access;
      lock_real_user_mask = group_mask;
      lock_policy = policy;
      lock_mode = mode }
  in
  let wrap dir = function
    | Ok () -> Ok ()
    | Error e ->
        err ~setup_code:"helper_sandbox_lock_failed"
          (Printf.sprintf "lock sandbox dir %s failed: %s" dir (err_string e))
  in
  let sbx_dir = sandbox_dir codex_home in
  let secrets_dir = sandbox_secrets_dir codex_home in
  let* () = wrap sbx_dir (lock_sandbox_dir (call sbx_dir grant_access)) in
  let wrap_secrets = function
    | Ok () -> Ok ()
    | Error e ->
        err ~setup_code:"helper_sandbox_lock_failed"
          (Printf.sprintf "lock sandbox secrets dir %s failed: %s" secrets_dir
             (err_string e))
  in
  wrap_secrets (lock_sandbox_dir (call secrets_dir deny_access))

(* lock_persistent_sandbox_dirs: only a complete verify match in
   provision-only + registered mode skips both writes; a legacy
   sandbox_users.json under .sandbox is removed best-effort. *)
let lock_persistent_sandbox_dirs ~lock_sandbox_dir ~legacy_users_exists
    ~remove_legacy_users ~codex_home ~real_user ~sandbox_group_sid ~mode
    ~runtime =
  let configured =
    mode = Provision_only && runtime = Registered
    &&
    match
      persistent_directory_policy ~lock_sandbox_dir ~codex_home ~real_user
        ~sandbox_group_sid ~policy:Verify_inherited ~mode
    with
    | Ok () -> true
    | Error _ -> false
  in
  let* () =
    if configured then Ok ()
    else
      persistent_directory_policy ~lock_sandbox_dir ~codex_home ~real_user
        ~sandbox_group_sid ~policy:Apply_inherited ~mode
  in
  let legacy_users = join_path (sandbox_dir codex_home) "sandbox_users.json" in
  if legacy_users_exists legacy_users then ignore (remove_legacy_users legacy_users);
  Ok ()

(* lock_sandbox_bin_dir: registered runtime skips; legacy grants
   the group RX and the real user RWX+DELETE+WRITE_DAC under a
   protected DACL so the unelevated refresh can reapply it. *)
let lock_sandbox_bin_dir ~lock_sandbox_dir ~codex_home ~real_user
    ~sandbox_group_sid ~mode ~runtime =
  if runtime = Registered then Ok ()
  else
    let bin_dir = sandbox_bin_dir codex_home in
    match
      lock_sandbox_dir
        { lock_path = bin_dir;
          lock_real_user = real_user;
          lock_group_sid = sandbox_group_sid;
          lock_access_mode = grant_access;
          lock_group_mask = file_generic_read lor file_generic_execute;
          lock_real_user_mask =
            file_generic_read lor file_generic_write lor file_generic_execute
            lor delete_access lor write_dac;
          lock_policy = Apply_protected;
          lock_mode = mode }
    with
    | Ok () -> Ok ()
    | Error e ->
        err ~setup_code:"helper_sandbox_lock_failed"
          (Printf.sprintf "lock sandbox bin dir %s failed: %s" bin_dir
             (err_string e))

(* ---- 5. setup_provisioning/sandbox_users.rs residual ---- *)

(* resolve_sandbox_users_group_sid *)
let resolve_sandbox_users_group_sid ~resolve_sid = resolve_sid sandbox_users_group

(* ensure_local_group_member: already-a-member errors are ignored
   upstream; the call result never fails the caller. *)
let ensure_local_group_member ~net_local_group_add_members group_name member_name =
  ignore
    (net_local_group_add_members ~group_name ~member_name ~level:3 ~count:1);
  Ok ()

(* sid_bytes_to_psid: SID bytes -> string form -> PSID, conversion
   failure wording carries the last-error code. *)
let sid_bytes_to_psid ~string_from_sid_bytes ~convert_string_sid_to_sid sid =
  match string_from_sid_bytes sid with
  | Error msg -> err msg
  | Ok sid_str -> (
      match convert_string_sid_to_sid sid_str with
      | Ok psid -> Ok psid
      | Error last_error ->
          err (Printf.sprintf "ConvertStringSidToSidW failed: %d" last_error))

let random_password_classes =
  [ "ABCDEFGHIJKLMNOPQRSTUVWXYZ"; "abcdefghijklmnopqrstuvwxyz"; "0123456789";
    "!@#$%^&*()-_=+" ]

(* random_password: 24 chars, first four slots one per class (in
   class order), the rest from the concatenated alphabet, then
   shuffled.  OsRng draws and the shuffle permutation are the
   injected inputs: gen_range bound -> index, shuffle -> the
   permutation applied to the assembled slots. *)
let random_password ~gen_range ~shuffle =
  let alphabet = String.concat "" random_password_classes in
  let slots = Array.make 24 ' ' in
  List.iteri
    (fun i class_ -> slots.(i) <- class_.[gen_range (String.length class_)])
    random_password_classes;
  for i = List.length random_password_classes to 23 do
    slots.(i) <- alphabet.[gen_range (String.length alphabet)]
  done;
  let order = shuffle (List.init 24 (fun i -> i)) in
  String.init 24 (fun i -> slots.(List.nth order i))

(* ---- deepened body registry ---- *)

let deepened_bodies =
  [ "identity.rs:sandbox_setup_is_complete";
    "identity.rs:sandbox_setup_is_complete_with_settings";
    "identity.rs:load_marker"; "identity.rs:load_users";
    "identity.rs:remove_sandbox_users_file"; "identity.rs:decode_password";
    "identity.rs:logon_existing_sandbox_account";
    "identity.rs:account_logon_error"; "identity.rs:select_identity";
    "identity.rs:require_logon_sandbox_creds";
    "identity.rs:require_sandbox_account";
    "identity.rs:require_sandbox_account_with_setup";
    "identity.rs:run_automatic_setup";
    "identity.rs:desired_offline_proxy_settings";
    "identity.rs:refresh_logon_sandbox_creds";
    "setup.rs:version_matches"; "setup.rs:offline_proxy_settings";
    "setup.rs:request_mismatch_reason"; "setup.rs:from_permissions";
    "setup.rs:uses_offline_identity";
    "setup.rs:offline_proxy_settings_from_env";
    "setup.rs:proxy_ports_from_env"; "setup.rs:loopback_proxy_port_from_url";
    "setup.rs:profile_read_roots";
    "setup.rs:run_elevated_setup_with_proxy_settings";
    "setup.rs:run_elevated_setup_inner";
    "setup.rs:elevated_provisioning_payload";
    "setup.rs:offline_proxy_settings_for_request";
    "setup.rs:resolve_profile_roots"; "setup.rs:resolve_profile_roots_for";
    "setup.rs:expand_user_profile_root_for"; "setup.rs:profile_child";
    "setup.rs:filter_sensitive_write_roots";
    "setup_provisioning.rs:open_setup_log";
    "setup_provisioning.rs:configure_offline_sandbox_network";
    "setup_provisioning.rs:persistent_directory_policy";
    "setup_provisioning.rs:lock_persistent_sandbox_dirs";
    "setup_provisioning.rs:lock_sandbox_bin_dir";
    "sandbox_users.rs:resolve_sandbox_users_group_sid";
    "sandbox_users.rs:ensure_local_group_member";
    "sandbox_users.rs:sid_bytes_to_psid"; "sandbox_users.rs:random_password" ]

let deepened_count = List.length deepened_bodies
