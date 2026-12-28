(* Sandbox unit-test fourteenth round: windows-sandbox-rs
   setup.rs cluster.  Machine recount first: windows-sandbox-rs
   290 total, 85 absent by name (round-13 registry).  This round
   pins 36 of those 85 by name, all of setup.rs, semantic 1:1,
   real-run on this Linux VM.  lion four-class: A pure-semantic
   (loopback proxy URL parsing, proxy ports from env, offline
   proxy settings, provisioning settings/listeners from env,
   marker mismatch reason, explicit-settings preference,
   elevated payload shape, deny-read payload preservation);
   B mockable IO (real temp dirs/files/threads for profile
   roots, ssh-config dependencies, helper bin creation, gather/
   build/effective roots, payload deny-write merge, setup-error
   report round-trip, singleflight sharing, setup-refresh
   skip/validate/deny-glob expansion, setup completion against
   a real empty codex_home; host probes only where upstream
   reads the Windows host: platform default roots existence,
   USERPROFILE env arm, helper launch callback, separator
   spelling in bundled-exe lookup); C platform-blocked residual
   49 absent by name (ipc-framed 3, runner-client 5,
   helper-materialization 11, identity 4, logging 1,
   setup-provisioning 11, firewall 6, spawn-prep 8), pure
   subsets not fake-converted; D implementation-detail: none
   pinned.  Production bodies run:
   Codex_windows_identity_setup_semantics (loopback/proxy-ports/
   offline settings, marker mismatch, profile_read_roots,
   resolve_profile_roots_for, filter_sensitive_write_roots,
   elevated_provisioning_payload, sandbox_setup_is_complete),
   Codex_permission_profile constructors,
   Codex_permission_profile_resolution_semantics writable-root
   core, local read matcher and deny-glob compiler,
   Codex_live_platform_executable_semantics bundled-exe lookup.
   The gather/build/effective/refresh/singleflight/report/
   provisioning-listener/ssh-dependency bodies are transcribed
   here from setup.rs / provisioning_client.rs /
   ssh_config_dependencies.rs (no prior occx body existed under
   those names).  platform_verified = false.  Hook-trust marker
   probe resident round 5.  ococ: no windows sandbox. *)

let platform_verified = false
let pinned_count = 36
let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("windows-sandbox-rs tests absent by name", 49,
     "blocked-platform");
    ("hook engine wiring to trust gate (main and sub paths)", 1,
     "registered-residual");
    ("sandbox -P profile wiring", 1, "registered-residual");
    ("approved-hosts decider/remote transport", 1,
     "registered-residual") ]

module I = Codex_sandbox_integrity
module L = Codex_sandbox_launch
module P = Codex_permission_profile
module R = Codex_permission_profile_resolution_semantics
module E = Codex_live_platform_executable_semantics
module W = Codex_windows_identity_setup_semantics

(* ---- small helpers ---- *)

let join a b = if a = "/" then "/" ^ b else a ^ "/" ^ b
let exists path = Sys.file_exists path
let is_dir path = try Sys.is_directory path with _ -> false
let canonical path = try Unix.realpath path with _ -> path
let dedup_sorted xs = List.sort_uniq String.compare xs
let set_eq a b = dedup_sorted a = dedup_sorted b
let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let counter = ref 0

let tempdir () =
  incr counter;
  let dir =
    Printf.sprintf "%s/occx-ut14-%d-%d" (Filename.get_temp_dir_name ())
      (Unix.getpid ()) !counter
  in
  Unix.mkdir dir 0o755;
  dir

let rec mkdir_p path =
  if path <> "" && path <> "/" && not (exists path) then begin
    mkdir_p (Filename.dirname path);
    try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
  end

let write_file path contents =
  mkdir_p (Filename.dirname path);
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let buf = Buffer.create 256 in
  (try
     while true do
       Buffer.add_channel buf ic 256
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let read_dir_entries path =
  try
    Ok
      (Sys.readdir path |> Array.to_list
      |> List.map (fun name -> (name, join path name)))
  with Sys_error msg -> Error msg

let canonicalize_result path =
  try Ok (Unix.realpath path) with Unix.Unix_error _ -> Error path

(* canonicalize_path (path_normalization.rs): dunce canonicalize
   with input fallback. *)
let canonicalize_path path = canonical path

(* ---- resolved_permissions.rs transcription (round-13 core) ---- *)

type resolved = {
  entries : L.fs_entry list;
  network : P.network_sandbox_policy;
}

let entry path access : L.fs_entry = { L.path; L.access }

let try_from_permission_profile profile =
  match profile with
  | P.Managed { file_system; network } -> (
      match file_system with
      | P.Managed_restricted { entries; _ } -> Ok { entries; network }
      | P.Managed_unrestricted ->
          Error
            "only restricted managed filesystem permissions can be \
             enforced by the Windows sandbox")
  | P.Disabled | P.External _ ->
      Error
        "only managed permission profiles can be enforced by the \
         Windows sandbox"

let project_roots_glob_prefix = "codex-project-roots://"

let materialize_project_roots entries workspace_roots =
  let home_relative sub =
    sub = "~" || (String.length sub >= 2 && String.sub sub 0 2 = "~/")
  in
  let cleared =
    List.exists
      (fun (e : L.fs_entry) ->
        e.L.access = I.Deny
        &&
        match e.L.path with
        | L.Fs_special (L.Project_roots (Some sub)) -> home_relative sub
        | L.Fs_glob pattern
          when String.length pattern
               > String.length project_roots_glob_prefix
               && String.sub pattern 0
                    (String.length project_roots_glob_prefix)
                  = project_roots_glob_prefix ->
            home_relative
              (String.sub pattern
                 (String.length project_roots_glob_prefix)
                 (String.length pattern
                  - String.length project_roots_glob_prefix))
        | _ -> false)
      entries
  in
  if cleared then []
  else
    List.concat_map
      (fun (e : L.fs_entry) ->
        let scoped =
          match e.L.path with
          | L.Fs_special (L.Project_roots sub) -> Some (sub, false)
          | L.Fs_glob pattern
            when String.length pattern
                 >= String.length project_roots_glob_prefix
                 && String.sub pattern 0
                      (String.length project_roots_glob_prefix)
                    = project_roots_glob_prefix ->
              Some
                ( Some
                    (String.sub pattern
                       (String.length project_roots_glob_prefix)
                       (String.length pattern
                        - String.length project_roots_glob_prefix)),
                  true )
          | _ -> None
        in
        match scoped with
        | None -> [ e ]
        | Some (sub, is_glob) ->
            List.map
              (fun root ->
                let path =
                  match sub with
                  | None -> root
                  | Some s -> join root s
                in
                if is_glob then entry (L.Fs_glob path) e.L.access
                else entry (L.Fs_path path) e.L.access)
              workspace_roots)
      entries

let try_from_permission_profile_for_workspace_roots profile roots =
  match try_from_permission_profile profile with
  | Error e -> Error e
  | Ok r ->
      Ok { r with entries = materialize_project_roots r.entries roots }

let ordered_env_entries env =
  let sorted =
    List.sort
      (fun (a, _) (b, _) ->
        match
          String.compare (String.uppercase_ascii a)
            (String.uppercase_ascii b)
        with
        | 0 -> String.compare a b
        | c -> c)
      env
  in
  let rec dedup = function
    | [] -> []
    | (k, v) :: rest ->
        (k, v)
        :: dedup
             (List.filter
                (fun (k2, _) ->
                  String.uppercase_ascii k2 <> String.uppercase_ascii k)
                rest)
  in
  dedup sorted

let is_absolute path =
  String.length path > 0
  && (path.[0] = '/'
      || (String.length path >= 3
          && path.[1] = ':'
          && (path.[2] = '/' || path.[2] = '\\')))

let resolve_workload_temp_paths entries env =
  List.concat_map
    (fun (e : L.fs_entry) ->
      match e.L.path with
      | L.Fs_special L.Tmpdir ->
          ordered_env_entries env
          |> List.filter (fun (key, value) ->
                 (String.uppercase_ascii key = "TEMP"
                  || String.uppercase_ascii key = "TMP")
                 && is_absolute value)
          |> List.map (fun (_, value) -> entry (L.Fs_path value) e.L.access)
      | L.Fs_special L.Slash_tmp -> []
      | _ -> [ e ])
    entries

let r_policy entries : R.policy =
  { R.kind = P.Fs_restricted;
    R.entries =
      List.map
        (fun (e : L.fs_entry) ->
          { R.path = e.L.path; R.access = e.L.access;
            R.skip_missing = false })
        entries;
    R.glob_scan_max_depth = None }

type windows_writable_root = {
  root : string;
  read_only_subpaths : string list;
}

let writable_roots_for_cwd r cwd env =
  let entries = resolve_workload_temp_paths r.entries env in
  R.get_writable_roots_with_cwd_impl R.local_probe (r_policy entries) cwd
    R.Native
  |> List.map (fun (w : R.writable_root) ->
         { root = w.R.root; read_only_subpaths = w.R.read_only_subpaths })

let validate_elevated_filesystem_policy r cwd =
  match R.local_read_path_matcher R.local_probe (r_policy r.entries) cwd with
  | Error e -> Error e
  | Ok can_read ->
      if can_read "/" then Ok ()
      else
        Error
          "elevated Windows sandbox requires effective `:root` read \
           access"

let has_root_read_entry r =
  List.exists
    (fun (e : L.fs_entry) ->
      e.L.path = L.Fs_special L.Root && I.access_can_read e.L.access)
    r.entries

let has_symbolic_root_read_access r cwd =
  has_root_read_entry r
  &&
  match R.local_read_path_matcher R.local_probe (r_policy r.entries) cwd with
  | Ok can_read -> can_read "/"
  | Error _ -> false

let has_denied_read_restrictions r =
  List.exists
    (fun (e : L.fs_entry) ->
      e.L.access = I.Deny && e.L.path <> L.Fs_special L.Slash_tmp)
    r.entries

let has_full_disk_read_access r =
  has_root_read_entry r && not (has_denied_read_restrictions r)

let include_platform_defaults r =
  (not (has_full_disk_read_access r))
  && List.exists
       (fun (e : L.fs_entry) ->
         e.L.path = L.Fs_special L.Minimal
         && I.access_can_read e.L.access)
       r.entries

(* readable_roots_for_cwd: configured readable roots after workload
   temp resolution; deny entries carve out covered roots. *)
let readable_roots_for_cwd r _cwd env =
  let entries = resolve_workload_temp_paths r.entries env in
  let denied =
    List.filter_map
      (fun (e : L.fs_entry) ->
        match (e.L.path, e.L.access) with
        | L.Fs_path path, I.Deny -> Some path
        | _ -> None)
      entries
  in
  let covered path =
    List.exists
      (fun deny -> path = deny || starts_with (deny ^ "/") path)
      denied
  in
  entries
  |> List.filter_map (fun (e : L.fs_entry) ->
         if not (I.access_can_read e.L.access) then None
         else
           match e.L.path with
           | L.Fs_path path -> Some path
           | L.Fs_special L.Root -> Some "/"
           | _ -> None)
  |> List.filter (fun path -> not (covered path))
  |> List.fold_left
       (fun acc path -> if List.mem path acc then acc else acc @ [ path ])
       []

(* ---- allow.rs transcription ---- *)

type allow_deny = { allow : string list; deny : string list }

let compute_allow_paths_for_permissions r cwd env =
  let allow = ref [] and deny = ref [] in
  List.iter
    (fun w ->
      let root = canonical w.root in
      if exists root then allow := root :: !allow;
      List.iter
        (fun sub -> if exists sub then deny := sub :: !deny)
        w.read_only_subpaths)
    (writable_roots_for_cwd r cwd env);
  { allow = dedup_sorted !allow; deny = dedup_sorted !deny }

(* ---- ssh_config_dependencies.rs transcription ---- *)

let ssh_profile_path_directives =
  [ "certificatefile"; "controlpath"; "globalknownhostsfile";
    "identityagent"; "identityfile"; "revokedhostkeys";
    "userknownhostsfile" ]

let ssh_words line =
  let out = ref [] and word = Buffer.create 16 in
  let quote = ref None in
  let n = String.length line in
  let flush () =
    if Buffer.length word > 0 then begin
      out := Buffer.contents word :: !out;
      Buffer.clear word
    end
  in
  let rec go i =
    if i < n then
      match line.[i] with
      | '#' when !quote = None -> ()
      | ('\'' | '"') as c when !quote = Some c ->
          quote := None;
          go (i + 1)
      | ('\'' | '"') as c when !quote = None ->
          quote := Some c;
          go (i + 1)
      | '\\' ->
          if i + 1 < n then begin
            let next = line.[i + 1] in
            if
              next = '\'' || next = '"' || next = '\\'
              || (!quote = None && next = ' ')
            then begin
              Buffer.add_char word next;
              go (i + 2)
            end
            else begin
              Buffer.add_char word '\\';
              go (i + 1)
            end
          end
          else Buffer.add_char word '\\'
      | c when (c = ' ' || c = '\t' || c = '\r') && !quote = None ->
          flush ();
          go (i + 1)
      | c ->
          Buffer.add_char word c;
          go (i + 1)
  in
  go 0;
  flush ();
  List.rev !out

let ssh_directive line =
  match ssh_words line with
  | [] -> None
  | first :: rest -> (
      match String.index_opt first '=' with
      | Some i when i > 0 ->
          let key = String.sub first 0 i in
          let value =
            String.sub first (i + 1) (String.length first - i - 1)
          in
          let args = (if value = "" then [] else [ value ]) @ rest in
          Some (key, args)
      | _ ->
          let rest =
            match rest with
            | arg :: tail when starts_with "=" arg ->
                String.sub arg 1 (String.length arg - 1) :: tail
            | _ -> rest
          in
          Some (first, List.filter (fun arg -> arg <> "") rest))

let profile_path_arg arg user_profile relative_base =
  if String.lowercase_ascii arg = "none" then None
  else if arg = "~" || arg = "%d" || arg = "${HOME}" then
    Some user_profile
  else
    let prefixes =
      [ "~/"; "~\\"; "%d/"; "%d\\"; "${HOME}/"; "${HOME}\\" ]
    in
    match
      List.find_opt (fun prefix -> starts_with prefix arg) prefixes
    with
    | Some prefix ->
        Some
          (join user_profile
             (String.sub arg (String.length prefix)
                (String.length arg - String.length prefix)))
    | None ->
        if is_absolute arg then Some arg
        else
          (match relative_base with
           | Some base -> Some (join base arg)
           | None -> None)

(* glob expansion for Include patterns: segment-wise, sorted. *)
let glob_expand pattern =
  let segments =
    String.split_on_char '/' pattern |> List.filter (fun s -> s <> "")
  in
  let rec walk base = function
    | [] -> if exists base then [ base ] else []
    | seg :: rest ->
        if contains_sub seg "*" || contains_sub seg "?" then
          (match read_dir_entries base with
           | Error _ -> []
           | Ok entries ->
               entries
               |> List.filter (fun (name, _) ->
                      R.segment_glob_match L.Posix seg name)
               |> List.sort (fun (a, _) (b, _) -> String.compare a b)
               |> List.concat_map (fun (_, path) -> walk path rest))
        else walk (join base seg) rest
  in
  walk "/" segments

let ssh_config_dependency_paths user_profile =
  let ssh_dir = join user_profile ".ssh" in
  let config = join ssh_dir "config" in
  let paths = ref [ config ] in
  let visited = ref [] in
  let rec visit path depth =
    if depth < 32 then begin
      let key = canonical path in
      if not (List.mem key !visited) then begin
        visited := key :: !visited;
        if exists path && not (is_dir path) then
          String.split_on_char '\n' (read_file path)
          |> List.filter_map ssh_directive
          |> List.iter (fun (key, args) ->
                 let key = String.lowercase_ascii key in
                 if key = "include" then
                   List.iter
                     (fun arg ->
                       match
                         profile_path_arg arg user_profile (Some ssh_dir)
                       with
                       | None -> ()
                       | Some pattern ->
                           List.iter
                             (fun include_path ->
                               paths := !paths @ [ include_path ];
                               visit include_path (depth + 1))
                             (glob_expand pattern))
                     args
                 else if List.mem key ssh_profile_path_directives then
                   List.iter
                     (fun arg ->
                       match profile_path_arg arg user_profile None with
                       | Some path -> paths := !paths @ [ path ]
                       | None -> ())
                     args)
      end
    end
  in
  visit config 0;
  !paths

(* ---- setup.rs transcription ---- *)

let windows_platform_default_read_roots =
  [ "C:\\Windows"; "C:\\Program Files"; "C:\\Program Files (x86)";
    "C:\\ProgramData" ]

let setup_exe_filename = "codex-windows-sandbox-setup.exe"
let helper_bin_dir codex_home = join codex_home ".sandbox-bin"
let sandbox_dir codex_home = join codex_home ".sandbox"

type setup_runtime = Legacy_runtime | Registered_runtime

(* Host filesystem probe: upstream canonical_existing stats the
   Windows host, where the platform default roots exist. *)
type host_fs = {
  fs_exists : string -> bool;
  fs_canonicalize : string -> string;
}

let real_fs = { fs_exists = exists; fs_canonicalize = canonical }

let windows_fs =
  { fs_exists =
      (fun path ->
        List.mem path windows_platform_default_read_roots || exists path);
    fs_canonicalize =
      (fun path ->
        if List.mem path windows_platform_default_read_roots then path
        else canonical path) }

let canonical_existing fs paths =
  paths |> List.filter fs.fs_exists |> List.map fs.fs_canonicalize

let gather_helper_read_roots codex_home runtime =
  match runtime with
  | Registered_runtime -> []
  | Legacy_runtime ->
      let helper_dir = helper_bin_dir codex_home in
      mkdir_p helper_dir;
      [ helper_dir ]

let gather_full_read_roots fs ~user_profile cwd permissions env codex_home
    runtime =
  let roots = gather_helper_read_roots codex_home runtime in
  let roots = roots @ windows_platform_default_read_roots in
  let roots =
    match user_profile with
    | Some profile -> roots @ [ profile ]
    | None -> roots
  in
  let roots = roots @ [ cwd ] in
  let roots =
    roots
    @ List.map
        (fun w -> w.root)
        (writable_roots_for_cwd permissions cwd env)
  in
  let roots =
    roots
    @ (readable_roots_for_cwd permissions cwd env
      |> List.filter (fun root ->
             Filename.dirname root <> root
             || not (root = "/" || starts_with (root ^ "/") cwd)))
  in
  canonical_existing fs roots

let gather_read_roots fs ~user_profile cwd permissions env codex_home
    runtime =
  if has_symbolic_root_read_access permissions cwd then
    gather_full_read_roots fs ~user_profile cwd permissions env
      codex_home runtime
  else
    let roots = gather_helper_read_roots codex_home runtime in
    let roots =
      if include_platform_defaults permissions then
        roots @ windows_platform_default_read_roots
      else roots
    in
    let roots = roots @ readable_roots_for_cwd permissions cwd env in
    canonical_existing fs roots

let gather_write_roots fs permissions cwd env =
  let roots =
    List.map (fun w -> w.root) (writable_roots_for_cwd permissions cwd env)
  in
  canonical_existing fs roots
  |> List.fold_left
       (fun acc root -> if List.mem root acc then acc else acc @ [ root ])
       []

let resolve_profile_roots_opt ~user_profile roots =
  W.resolve_profile_roots ~canonicalize:canonicalize_result
    ~read_dir:read_dir_entries
    ~ssh_config_dependency_paths ~user_profile roots

let effective_write_roots fs ~user_profile permissions cwd env codex_home
    write_roots_override =
  let write_roots =
    match write_roots_override with
    | Some roots -> canonical_existing fs roots
    | None -> gather_write_roots fs permissions cwd env
  in
  let write_roots = resolve_profile_roots_opt ~user_profile write_roots in
  W.filter_sensitive_write_roots ~canonicalize:canonicalize_result
    write_roots codex_home

type setup_root_overrides = {
  read_roots_override : string list option;
  read_roots_include_platform_defaults : bool;
  write_roots_override : string list option;
  deny_read_paths_override : string list option;
  deny_write_paths_override : string list option;
}

let default_overrides =
  { read_roots_override = None;
    read_roots_include_platform_defaults = false;
    write_roots_override = None;
    deny_read_paths_override = None;
    deny_write_paths_override = None }

let build_payload_roots fs ~user_profile ~permissions ~cwd ~env
    ~codex_home overrides runtime =
  let write_roots =
    effective_write_roots fs ~user_profile permissions cwd env codex_home
      overrides.write_roots_override
  in
  let read_roots =
    match overrides.read_roots_override with
    | Some roots ->
        let read_roots = gather_helper_read_roots codex_home runtime in
        let read_roots =
          if overrides.read_roots_include_platform_defaults then
            read_roots @ windows_platform_default_read_roots
          else read_roots
        in
        canonical_existing fs (read_roots @ roots)
    | None ->
        gather_read_roots fs ~user_profile cwd permissions env codex_home
          runtime
  in
  let read_roots = resolve_profile_roots_opt ~user_profile read_roots in
  let write_root_set = List.map canonicalize_path write_roots in
  let deny_read_keys =
    match overrides.deny_read_paths_override with
    | None -> []
    | Some paths ->
        List.map
          (W.canonical_path_key ~canonicalize:canonicalize_result)
          paths
  in
  let read_roots =
    List.filter
      (fun root ->
        if
          write_root_set <> []
          && List.mem (canonicalize_path root) write_root_set
        then false
        else if deny_read_keys = [] then true
        else
          let root_key =
            W.canonical_path_key ~canonicalize:canonicalize_result root
          in
          not
            (List.exists
               (fun denied ->
                 root_key = denied || starts_with (denied ^ "/") root_key)
               deny_read_keys))
      read_roots
  in
  (read_roots, write_roots)

let build_payload_deny_write_paths ~permissions ~cwd ~env explicit =
  let allow_deny = compute_allow_paths_for_permissions permissions cwd env in
  let explicit =
    match explicit with
    | None -> []
    | Some paths -> List.map canonicalize_path paths
  in
  explicit @ allow_deny.deny

let build_payload_deny_read_paths explicit =
  match explicit with None -> [] | Some paths -> paths

(* ---- provisioning_client.rs transcription ---- *)

type provisioning_settings = {
  settings_proxy_ports : int list;
  settings_allow_local_binding : bool;
}

type proxy_listeners = { http_ports : int list; socks_ports : int list }

let provisioning_settings_from_environment profile env =
  let identity =
    if P.network_is_enabled (P.network_sandbox_policy_of profile) then
      W.Online_identity
    else W.Offline_identity
  in
  let settings = W.offline_proxy_settings_from_env env identity in
  { settings_proxy_ports = settings.W.proxy_ports;
    settings_allow_local_binding = settings.W.allow_local_binding }

let proxy_listeners_from_proxy_environment env =
  let http = ref [] and socks = ref [] in
  List.iter
    (fun key ->
      match List.assoc_opt key env with
      | None -> ()
      | Some value -> (
          let trimmed = String.trim value in
          match
            let rec find i =
              if i + 3 > String.length trimmed then None
              else if String.sub trimmed i 3 = "://" then Some i
              else find (i + 1)
            in
            find 0
          with
          | None -> ()
          | Some i -> (
              let scheme =
                String.lowercase_ascii (String.sub trimmed 0 i)
              in
              match W.loopback_proxy_port_from_url value with
              | None -> ()
              | Some port -> (
                  match scheme with
                  | "http" | "https" -> http := port :: !http
                  | "socks4" | "socks4a" | "socks5" | "socks5h" ->
                      socks := port :: !socks
                  | _ -> ()))))
    W.proxy_env_keys;
  { http_ports = List.sort_uniq compare !http;
    socks_ports = List.sort_uniq compare !socks }

let proxy_listeners_from_environment profile env =
  if P.network_is_enabled (P.network_sandbox_policy_of profile) then
    { http_ports = []; socks_ports = [] }
  else proxy_listeners_from_proxy_environment env

(* ---- setup_error.rs report + report_helper_failure ---- *)

type setup_failure = { failure_code : string; failure_message : string }

let setup_error_path codex_home =
  join (sandbox_dir codex_home) "setup_error.json"

let json_escape s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let write_setup_error_report codex_home report =
  mkdir_p (sandbox_dir codex_home);
  write_file (setup_error_path codex_home)
    (Printf.sprintf "{\n  \"code\": \"%s\",\n  \"message\": \"%s\"\n}\n"
       (json_escape report.failure_code)
       (json_escape report.failure_message))

let json_string_field text field =
  let needle = "\"" ^ field ^ "\": \"" in
  let n = String.length text and m = String.length needle in
  let rec find i =
    if i + m > n then None
    else if String.sub text i m = needle then Some (i + m)
    else find (i + 1)
  in
  match find 0 with
  | None -> None
  | Some start ->
      let buf = Buffer.create 32 in
      let rec go i =
        if i >= n then None
        else
          match text.[i] with
          | '"' -> Some (Buffer.contents buf)
          | '\\' when i + 1 < n ->
              Buffer.add_char buf
                (match text.[i + 1] with 'n' -> '\n' | c -> c);
              go (i + 2)
          | c ->
              Buffer.add_char buf c;
              go (i + 1)
      in
      go start

let read_setup_error_report codex_home =
  let path = setup_error_path codex_home in
  if not (exists path) then Ok None
  else
    let text = read_file path in
    match (json_string_field text "code", json_string_field text "message")
    with
    | Some code, Some message ->
        Ok (Some { failure_code = code; failure_message = message })
    | _ -> Error (Printf.sprintf "parse %s" path)

let report_helper_failure codex_home cleared_report exit_code =
  let exit_detail =
    Printf.sprintf "setup helper exited with status %s"
      (match exit_code with
       | Some code -> Printf.sprintf "Some(%d)" code
       | None -> "None")
  in
  if not cleared_report then
    { failure_code = "orchestrator_helper_exit_nonzero";
      failure_message = exit_detail }
  else
    match read_setup_error_report codex_home with
    | Ok (Some report) -> report
    | Ok None ->
        { failure_code = "orchestrator_helper_exit_nonzero";
          failure_message = exit_detail }
    | Error err ->
        { failure_code = "orchestrator_helper_report_read_failed";
          failure_message =
            Printf.sprintf "%s; failed to read setup_error.json: %s"
              exit_detail err }

(* verify_setup_completed over the production
   sandbox_setup_is_complete with a real-filesystem host. *)
let verify_setup_completed codex_home =
  let host : W.identity_host =
    { W.read_text_file =
        (fun path ->
          if exists path then Ok (read_file path)
          else Error W.Not_found);
      parse_marker = (fun _ -> Error "parse marker");
      parse_users = (fun _ -> Error "parse users");
      debug_log = (fun _ _ -> ());
      log_note = (fun _ _ -> ());
      remove_file =
        (fun path ->
          try
            Sys.remove path;
            Ok ()
          with Sys_error _ -> Error W.Not_found);
      dpapi_unprotect = (fun _ -> Error "dpapi");
      logon_user =
        (fun ~username:_ ~domain:_ ~password:_ ~logon_type:_ ~provider:_ ->
          Error (None, "logon"));
      read_local_user_flags = (fun _ -> Error "flags");
      registered_core_requested = (fun () -> false);
      registered_setup_is_ready = (fun _ -> Ok false);
      registration_required = (fun _ -> false);
      run_full_setup = (fun ~codex_home:_ ~settings:_ -> W.err "setup");
      provision_via_service =
        (fun ~codex_home:_ ~settings:_ ~http_ports:_ ~socks_ports:_ ->
          W.err "service");
      listeners_from_env = (fun _ -> ([], []));
      run_elevated_setup =
        (fun ~codex_home:_ ~settings:_ -> W.err "elevated");
      validate_elevated_filesystem_policy = (fun () -> Ok ());
      create_sandbox_dir = (fun _ -> Ok ());
      is_elevated = (fun () -> Ok false);
      current_setup_user = (fun () -> W.err "user");
      otel_settings = None;
      run_setup_exe =
        (fun ~payload:_ ~needs_elevation:_ ~codex_home:_
             ~retained_handles:_ -> W.err "exe");
      current_setup_runtime = (fun () -> W.Legacy);
      run_setup_refresh_inner =
        (fun ~codex_home:_ ~read_roots_override:_
             ~read_roots_include_platform_defaults:_
             ~write_roots_override:_ ~deny_read_paths:_
             ~deny_write_paths:_ ~requested_read_roots:_ ~settings:_
             ~runtime:_ -> W.err "refresh") }
  in
  if W.sandbox_setup_is_complete host codex_home then Ok ()
  else
    Error
      { failure_code = "orchestrator_helper_incomplete";
        failure_message =
          "setup helper exited successfully before setup completed" }

(* ---- run_setup_singleflight transcription ---- *)

type setup_flight = {
  mutable flight_result : (unit, string) result option;
  mutable flight_waiters : int;
  flight_cond : Condition.t;
}

let setup_flights : (string, setup_flight) Hashtbl.t = Hashtbl.create 8
let setup_flights_mutex = Mutex.create ()

let flight_waiters key =
  Mutex.lock setup_flights_mutex;
  let waiters =
    match Hashtbl.find_opt setup_flights key with
    | Some flight -> flight.flight_waiters
    | None -> 0
  in
  Mutex.unlock setup_flights_mutex;
  waiters

let run_setup_singleflight key run =
  Mutex.lock setup_flights_mutex;
  let flight, is_leader =
    match Hashtbl.find_opt setup_flights key with
    | Some flight ->
        flight.flight_waiters <- flight.flight_waiters + 1;
        (flight, false)
    | None ->
        let flight =
          { flight_result = None; flight_waiters = 0;
            flight_cond = Condition.create () }
        in
        Hashtbl.replace setup_flights key flight;
        (flight, true)
  in
  if not is_leader then begin
    while flight.flight_result = None do
      Condition.wait flight.flight_cond setup_flights_mutex
    done;
    let result =
      match flight.flight_result with
      | Some result -> result
      | None -> Error "setup flight completed without a result"
    in
    Mutex.unlock setup_flights_mutex;
    result
  end
  else begin
    Mutex.unlock setup_flights_mutex;
    let result =
      try run () with exn -> Error (Printexc.to_string exn)
    in
    Mutex.lock setup_flights_mutex;
    flight.flight_result <- Some result;
    Condition.broadcast flight.flight_cond;
    (match Hashtbl.find_opt setup_flights key with
     | Some current when current == flight ->
         Hashtbl.remove setup_flights key
     | _ -> ());
    Mutex.unlock setup_flights_mutex;
    result
  end

(* ---- setup refresh transcription ---- *)

let rec canonicalize_ancestor path =
  if exists path then canonical path
  else
    let parent = Filename.dirname path in
    if parent = path then path
    else join (canonicalize_ancestor parent) (Filename.basename path)

let walk_tree root =
  let rec go path acc =
    let acc = path :: acc in
    let kind =
      try (Unix.lstat path).Unix.st_kind with Unix.Unix_error _ -> Unix.S_REG
    in
    if kind = Unix.S_DIR then
      match read_dir_entries path with
      | Error _ -> acc
      | Ok entries ->
          List.fold_left (fun acc (_, child) -> go child acc) acc entries
    else acc
  in
  go root []

let glob_literal_root pattern =
  let segments = String.split_on_char '/' pattern in
  let rec take acc = function
    | [] -> acc
    | seg :: rest ->
        if contains_sub seg "*" || contains_sub seg "?"
           || contains_sub seg "["
        then acc
        else take (acc @ [ seg ]) rest
  in
  let literal = take [] segments in
  match literal with
  | [] -> "/"
  | _ -> String.concat "/" literal

(* setup_refresh_deny_read_paths: materialize project roots, then
   resolve_windows_deny_read_paths (unreadable roots plus glob
   snapshot expansion, invalid glob is an error). *)
let setup_refresh_deny_read_paths profile workspace_roots _cwd =
  match try_from_permission_profile_for_workspace_roots profile workspace_roots
  with
  | Error e -> Error e
  | Ok permissions ->
      let roots =
        List.filter_map
          (fun (e : L.fs_entry) ->
            match (e.L.path, e.L.access) with
            | L.Fs_path path, I.Deny when path <> "/" ->
                Some (canonicalize_ancestor path)
            | _ -> None)
          permissions.entries
      in
      let globs =
        List.filter_map
          (fun (e : L.fs_entry) ->
            match (e.L.path, e.L.access) with
            | L.Fs_glob pattern, I.Deny -> Some pattern
            | _ -> None)
          permissions.entries
      in
      let rec expand acc = function
        | [] -> Ok acc
        | pattern :: rest -> (
            match R.build_read_deny_glob pattern L.Windows with
            | Error err ->
                Error
                  (Printf.sprintf "invalid deny-read glob pattern `%s`: %s"
                     pattern err)
            | Ok compiled ->
                let scan_root = glob_literal_root pattern in
                if Filename.dirname scan_root = scan_root then
                  Error
                    (Printf.sprintf
                       "unreadable glob `%s` cannot be safely expanded \
                        from a filesystem root without \
                        `glob_scan_max_depth`; configure \
                        `glob_scan_max_depth` or use a non-root \
                        directory prefix"
                       pattern)
                else if not (exists scan_root) then expand acc rest
                else
                  let matches =
                    walk_tree scan_root
                    |> List.filter (fun path ->
                           R.glob_is_match compiled path)
                  in
                  expand (acc @ matches) rest)
      in
      (match expand [] globs with
       | Error e -> Error e
       | Ok glob_paths ->
           Ok
             (List.fold_left
                (fun acc path ->
                  if List.mem path acc then acc else acc @ [ path ])
                [] (roots @ glob_paths)))

let run_setup_refresh ~run_inner profile workspace_roots cwd _env
    _codex_home _proxy_enforced =
  match try_from_permission_profile_for_workspace_roots profile workspace_roots
  with
  | Error _ -> Ok ()
  | Ok permissions -> (
      match validate_elevated_filesystem_policy permissions cwd with
      | Error e -> Error e
      | Ok () -> (
          match setup_refresh_deny_read_paths profile workspace_roots cwd with
          | Error e -> Error e
          | Ok deny_read_paths ->
              run_inner
                { default_overrides with
                  deny_read_paths_override = Some deny_read_paths }))

let run_setup_refresh_with_extra_read_roots ~run_inner profile
    workspace_roots cwd env codex_home extra_read_roots _proxy_enforced =
  match try_from_permission_profile_for_workspace_roots profile workspace_roots
  with
  | Error _ -> Ok ()
  | Ok permissions -> (
      match validate_elevated_filesystem_policy permissions cwd with
      | Error e -> Error e
      | Ok () -> (
          match setup_refresh_deny_read_paths profile workspace_roots cwd with
          | Error e -> Error e
          | Ok deny_read_paths ->
              let read_roots =
                gather_read_roots windows_fs ~user_profile:None cwd
                  permissions env codex_home Legacy_runtime
                @ extra_read_roots
              in
              run_inner
                { read_roots_override = Some read_roots;
                  read_roots_include_platform_defaults = false;
                  write_roots_override = Some [];
                  deny_read_paths_override = Some deny_read_paths;
                  deny_write_paths_override = None }))

(* ---- checks: setup.rs tests by name ---- *)

let workspace_write_profile writable_roots exclude_tmp exclude_slash =
  P.workspace_write_with ~writable_roots ~network:P.Network_restricted
    ~exclude_tmpdir_env_var:exclude_tmp
    ~exclude_slash_tmp:exclude_slash

let permissions_for profile roots =
  match try_from_permission_profile_for_workspace_roots profile roots with
  | Ok permissions -> permissions
  | Error e -> failwith e

let check_setup_completion_requires_ready_artifacts () =
  let codex_home = tempdir () in
  match verify_setup_completed codex_home with
  | Error failure ->
      failure.failure_code = "orchestrator_helper_incomplete"
      && failure.failure_message
         = "setup helper exited successfully before setup completed"
  | Ok () -> false

let check_identical_setup_requests_share_one_in_flight_run () =
  let key = join (tempdir ()) "flight" in
  let runs = ref 0 in
  let started = ref false and release = ref false in
  let mutex = Mutex.create () and cond = Condition.create () in
  let leader_result = ref (Error "pending") in
  let leader =
    Thread.create
      (fun () ->
        leader_result := run_setup_singleflight key (fun () ->
            incr runs;
            Mutex.lock mutex;
            started := true;
            Condition.broadcast cond;
            while not !release do
              Condition.wait cond mutex
            done;
            Mutex.unlock mutex;
            Ok ()))
      ()
  in
  Mutex.lock mutex;
  while not !started do
    Condition.wait cond mutex
  done;
  Mutex.unlock mutex;
  let waiter_result = ref (Error "pending") in
  let waiter =
    Thread.create
      (fun () ->
        waiter_result :=
          run_setup_singleflight key (fun () ->
              incr runs;
              Ok ()))
      ()
  in
  let deadline = Unix.gettimeofday () +. 5.0 in
  while flight_waiters key < 1 && Unix.gettimeofday () < deadline do
    Thread.delay 0.005
  done;
  let attached = flight_waiters key >= 1 in
  Mutex.lock mutex;
  release := true;
  Condition.broadcast cond;
  Mutex.unlock mutex;
  Thread.join leader;
  Thread.join waiter;
  (* error arm: concurrent waiter shares the leader failure *)
  let error_key = key ^ "-error" in
  let error_runs = ref 0 in
  let started2 = ref false and release2 = ref false in
  let leader2_result = ref (Ok ()) in
  let leader2 =
    Thread.create
      (fun () ->
        leader2_result := run_setup_singleflight error_key (fun () ->
            incr error_runs;
            Mutex.lock mutex;
            started2 := true;
            Condition.broadcast cond;
            while not !release2 do
              Condition.wait cond mutex
            done;
            Mutex.unlock mutex;
            Error "helper failed"))
      ()
  in
  Mutex.lock mutex;
  while not !started2 do
    Condition.wait cond mutex
  done;
  Mutex.unlock mutex;
  let waiter2_result = ref (Ok ()) in
  let waiter2 =
    Thread.create
      (fun () ->
        waiter2_result :=
          run_setup_singleflight error_key (fun () ->
              incr error_runs;
              Ok ()))
      ()
  in
  let deadline = Unix.gettimeofday () +. 5.0 in
  while flight_waiters error_key < 1 && Unix.gettimeofday () < deadline do
    Thread.delay 0.005
  done;
  Mutex.lock mutex;
  release2 := true;
  Condition.broadcast cond;
  Mutex.unlock mutex;
  attached && !leader_result = Ok () && !waiter_result = Ok ()
  && !runs = 1
  && (Thread.join leader2;
      !leader2_result = Error "helper failed")
  && (Thread.join waiter2;
      !waiter2_result = Error "helper failed")
  && !error_runs = 1

let check_setup_request_prefers_explicit_proxy_settings () =
  let explicit : W.offline_proxy_settings =
    { W.proxy_ports = [ 7890 ]; allow_local_binding = true }
  in
  W.offline_proxy_settings_for_request
    ~override_settings:(Some explicit)
    ~env:[ ("HTTP_PROXY", "http://127.0.0.1:8080") ]
    ~proxy_enforced:false ~network_enabled:false
  = explicit

let check_elevated_setup_payload_contains_no_caller_acl_roots () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let payload =
    W.elevated_provisioning_payload ~codex_home ~env:[]
      ~proxy_enforced:false ~network_enabled:false
      ~override_settings:None ~real_user:"DOMAIN\\alice" ~otel:None
  in
  payload.W.payload_runtime = W.Legacy
  && payload.W.payload_real_user = "DOMAIN\\alice"
  && payload.W.payload_command_cwd = codex_home
  && payload.W.payload_read_roots = []
  && payload.W.payload_write_roots = []
  && payload.W.payload_deny_read_paths = []
  && payload.W.payload_deny_write_paths = []
  && payload.W.payload_mode = W.Interactive_provision

let report_case cleared =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  write_setup_error_report codex_home
    { failure_code = "helper_firewall_policy_access_failed";
      failure_message =
        (if cleared then "firewall policy unavailable"
         else "stale report") };
  report_helper_failure codex_home cleared (Some 1)

let check_report_helper_failure_uses_setup_error_report_when_clear_succeeded
    () =
  report_case true
  = { failure_code = "helper_firewall_policy_access_failed";
      failure_message = "firewall policy unavailable" }

let check_report_helper_failure_ignores_setup_error_report_when_clear_failed
    () =
  report_case false
  = { failure_code = "orchestrator_helper_exit_nonzero";
      failure_message = "setup helper exited with status Some(1)" }

let check_setup_refresh_skips_profiles_without_managed_filesystem_permissions
    () =
  let tmp = tempdir () in
  let cwd = join tmp "workspace" in
  let codex_home = join tmp "codex-home" in
  mkdir_p cwd;
  let inner_calls = ref 0 in
  let run_inner _ =
    incr inner_calls;
    Ok ()
  in
  List.for_all
    (fun profile ->
      run_setup_refresh ~run_inner profile [ cwd ] cwd [] codex_home false
      = Ok ()
      && run_setup_refresh_with_extra_read_roots ~run_inner profile [ cwd ]
           cwd [] codex_home [ cwd ] false
         = Ok ())
    [ P.Disabled; P.External { network = P.Network_restricted } ]
  && !inner_calls = 0
  && not (exists codex_home)

let check_setup_refresh_preserves_workspace_scoped_deny_read_paths () =
  let tmp = tempdir () in
  let workspace_root = join tmp "workspace" in
  let cwd = join tmp "command-cwd" in
  let denied = join (join workspace_root "app") "secret.env" in
  mkdir_p cwd;
  write_file denied "secret";
  let profile =
    P.Managed
      { file_system =
          P.Managed_restricted
            { entries =
                [ entry (L.Fs_special L.Root) I.Read;
                  entry
                    (L.Fs_special (L.Project_roots (Some "private")))
                    I.Deny;
                  entry
                    (L.Fs_glob
                       (project_roots_glob_prefix ^ "**/*.env"))
                    I.Deny ];
              glob_scan_max_depth = None };
        network = P.Network_restricted }
  in
  match setup_refresh_deny_read_paths profile [ workspace_root ] cwd with
  | Ok paths ->
      set_eq paths
        [ join (canonical workspace_root) "private"; denied ]
  | Error _ -> false

let check_setup_refresh_rejects_root_globs_before_expansion () =
  let tmp = tempdir () in
  let cwd = join tmp "workspace" in
  let codex_home = join tmp "codex-home" in
  mkdir_p cwd;
  let profile =
    P.Managed
      { file_system =
          P.Managed_restricted
            { entries =
                [ entry (L.Fs_special L.Root) I.Read;
                  entry (L.Fs_glob "/**") I.Deny ];
              glob_scan_max_depth = None };
        network = P.Network_restricted }
  in
  let inner_calls = ref 0 in
  let run_inner _ =
    incr inner_calls;
    Ok ()
  in
  let expected =
    Error "elevated Windows sandbox requires effective `:root` read access"
  in
  run_setup_refresh ~run_inner profile [ cwd ] cwd [] codex_home false
  = expected
  && run_setup_refresh_with_extra_read_roots ~run_inner profile [ cwd ]
       cwd [] codex_home [] false
     = expected
  && !inner_calls = 0

let check_setup_refresh_rejects_invalid_deny_read_globs () =
  let tmp = tempdir () in
  let workspace_root = join tmp "workspace" in
  mkdir_p workspace_root;
  let profile =
    P.Managed
      { file_system =
          P.Managed_restricted
            { entries =
                [ entry
                    (L.Fs_glob (project_roots_glob_prefix ^ "[z-a]"))
                    I.Deny ];
              glob_scan_max_depth = None };
        network = P.Network_restricted }
  in
  match
    setup_refresh_deny_read_paths profile [ workspace_root ] workspace_root
  with
  | Error message -> contains_sub message "invalid deny-read glob pattern"
  | Ok _ -> false

let check_loopback_proxy_url_parsing_supports_common_forms () =
  W.loopback_proxy_port_from_url "http://localhost:3128" = Some 3128
  && W.loopback_proxy_port_from_url "https://127.0.0.1:8080" = Some 8080
  && W.loopback_proxy_port_from_url "socks5h://user:pass@[::1]:1080"
     = Some 1080

let check_setup_exe_lookup_checks_package_resource_dir_for_bin_exe () =
  let tmp = tempdir () in
  let package_dir = join tmp "package" in
  let bin_dir = join package_dir E.bin_dirname in
  let resources_dir = join package_dir E.resources_dirname in
  mkdir_p bin_dir;
  mkdir_p resources_dir;
  let exe = join bin_dir "codex.exe" in
  let setup_exe = join resources_dir setup_exe_filename in
  write_file exe "codex";
  write_file setup_exe "setup";
  let normalize path =
    String.map (fun c -> if c = '\\' then '/' else c) path
  in
  match
    E.bundled_executable_path_for_exe
      ~is_file:(fun path ->
        exists (normalize path) && not (is_dir (normalize path)))
      ~canonicalize:(fun path ->
        match canonicalize_result (normalize path) with
        | Ok resolved -> Some resolved
        | Error _ -> None)
      exe setup_exe_filename
  with
  | Some resolved -> normalize resolved = setup_exe
  | None -> false

let check_loopback_proxy_url_parsing_rejects_non_loopback_and_zero_port () =
  W.loopback_proxy_port_from_url "http://example.com:3128" = None
  && W.loopback_proxy_port_from_url "http://127.0.0.1:0" = None
  && W.loopback_proxy_port_from_url "localhost:8080" = None

let check_proxy_ports_from_env_dedupes_and_sorts () =
  let env =
    [ ("HTTP_PROXY", "http://127.0.0.1:8080");
      ("http_proxy", "http://localhost:8080");
      ("ALL_PROXY", "socks5h://[::1]:1081");
      ("HTTPS_PROXY", "https://example.com:9999");
      (W.windows_sandbox_proxy_ports_env_key,
       "8080,43129,0,invalid, 43128,65536") ]
  in
  W.proxy_ports_from_env env = [ 1081; 8080; 43128; 43129 ]
  && provisioning_settings_from_environment P.workspace_write env
     = { settings_proxy_ports = [ 1081; 8080; 43128; 43129 ];
         settings_allow_local_binding = false }
  && proxy_listeners_from_environment P.workspace_write env
     = { http_ports = [ 8080 ]; socks_ports = [ 1081 ] }

let check_offline_proxy_settings_ignore_proxy_env_when_online_identity_selected
    () =
  let env =
    [ ("HTTP_PROXY", "http://127.0.0.1:8080");
      ("CODEX_NETWORK_ALLOW_LOCAL_BINDING", "1") ]
  in
  W.offline_proxy_settings_from_env env W.Online_identity
  = { W.proxy_ports = []; allow_local_binding = false }
  &&
  let profile =
    P.workspace_write_with ~writable_roots:[]
      ~network:P.Network_enabled ~exclude_tmpdir_env_var:false
      ~exclude_slash_tmp:false
  in
  provisioning_settings_from_environment profile env
  = { settings_proxy_ports = []; settings_allow_local_binding = false }
  && proxy_listeners_from_environment profile env
     = { http_ports = []; socks_ports = [] }

let check_offline_proxy_settings_capture_proxy_ports_and_local_binding_for_offline_identity
    () =
  let env =
    [ ("HTTP_PROXY", "http://127.0.0.1:8080");
      ("ALL_PROXY", "socks5h://127.0.0.1:1081");
      ("CODEX_NETWORK_ALLOW_LOCAL_BINDING", "1") ]
  in
  provisioning_settings_from_environment P.workspace_write env
  = { settings_proxy_ports = [ 1081; 8080 ];
      settings_allow_local_binding = true }
  && proxy_listeners_from_environment P.workspace_write env
     = { http_ports = [ 8080 ]; socks_ports = [ 1081 ] }
  &&
  let env =
    List.filter (fun (key, _) -> key <> "ALL_PROXY") env
  in
  List.for_all
    (fun (all_proxy, socks_ports) ->
      proxy_listeners_from_environment P.workspace_write
        (("all_proxy", all_proxy) :: env)
      = { http_ports = [ 8080 ]; socks_ports })
    [ ("HTTP://localhost:8080", []); ("socks5h://[::1]:8080", [ 8080 ]) ]

let check_provisioning_settings_preserve_all_inherited_proxy_ports () =
  List.for_all
    (fun (env, proxy_ports, http_ports, socks_ports) ->
      provisioning_settings_from_environment P.workspace_write env
      = { settings_proxy_ports = proxy_ports;
          settings_allow_local_binding = false }
      && proxy_listeners_from_environment P.workspace_write env
         = { http_ports; socks_ports })
    [ ([ ("ALL_PROXY", "socks5h://127.0.0.1:1081") ], [ 1081 ], [],
       [ 1081 ]);
      ( [ ("HTTP_PROXY", "http://127.0.0.1:8080");
          ("HTTPS_PROXY", "http://127.0.0.1:3128") ],
        [ 3128; 8080 ], [ 3128; 8080 ], [] );
      ( [ ("HTTP_PROXY", "http://127.0.0.1:8080");
          (W.windows_sandbox_proxy_ports_env_key, "8080,1081") ],
        [ 1081; 8080 ], [ 8080 ], [] );
      ([ ("ALL_PROXY", "ftp://127.0.0.1:3128") ], [ 3128 ], [], []) ]

let marker_case identity =
  let marker : W.setup_marker =
    { W.marker_version = W.setup_version;
      marker_offline_username = "offline";
      marker_online_username = "online";
      created_at = None;
      marker_proxy_ports = [ 3128 ];
      marker_allow_local_binding = false }
  in
  let desired : W.offline_proxy_settings =
    { W.proxy_ports = [ 1081; 8080 ]; allow_local_binding = true }
  in
  W.request_mismatch_reason marker identity desired

let check_setup_marker_request_mismatch_reason_ignores_proxy_drift_for_online_identity
    () =
  marker_case W.Online_identity = None

let check_setup_marker_request_mismatch_reason_reports_offline_firewall_drift
    () =
  marker_case W.Offline_identity
  = Some
      "offline firewall settings changed (stored_ports=[3128], \
       desired_ports=[1081, 8080], stored_allow_local_binding=false, \
       desired_allow_local_binding=true)"

let check_profile_read_roots_excludes_configured_top_level_entries () =
  let user_profile = tempdir () in
  let allowed_dir = join user_profile "Documents" in
  let allowed_file = join user_profile "settings.json" in
  mkdir_p allowed_dir;
  write_file allowed_file "safe";
  mkdir_p (join user_profile ".ssh");
  mkdir_p (join user_profile ".tsh");
  mkdir_p (join user_profile ".AWS");
  set_eq
    (W.profile_read_roots ~read_dir:read_dir_entries user_profile)
    [ allowed_dir; allowed_file ]

let check_profile_read_roots_falls_back_to_profile_root_when_enumeration_fails
    () =
  let missing = join (tempdir ()) "missing-user-profile" in
  W.profile_read_roots ~read_dir:read_dir_entries missing = [ missing ]

let resolve_profile roots user_profile =
  W.resolve_profile_roots_for ~canonicalize:canonicalize_result
    ~read_dir:read_dir_entries
    ~ssh_config_dependency_paths roots user_profile

let check_profile_roots_exclude_sensitive_children () =
  let tmp = tempdir () in
  let user_profile = join tmp "user-profile" in
  let documents = join user_profile "Documents" in
  let app_data = join user_profile "AppData" in
  let ssh_child = join (join user_profile ".ssh") "config" in
  let tsh_child = join (join user_profile ".tsh") "keys" in
  let other_root = join tmp "other-root" in
  mkdir_p documents;
  mkdir_p app_data;
  mkdir_p ssh_child;
  mkdir_p tsh_child;
  mkdir_p other_root;
  resolve_profile
    [ documents; app_data; ssh_child; tsh_child; other_root ]
    user_profile
  = [ other_root; app_data; documents ]

let check_profile_roots_exclude_ssh_config_dependencies () =
  let tmp = tempdir () in
  let user_profile = join tmp "user-profile" in
  let documents = join user_profile "Documents" in
  let ssh_dir = join user_profile ".ssh" in
  let key_dir = join user_profile ".keys" in
  let include_dir = join user_profile ".included" in
  let other_root = join tmp "other-root" in
  mkdir_p documents;
  mkdir_p ssh_dir;
  mkdir_p key_dir;
  mkdir_p include_dir;
  mkdir_p other_root;
  write_file (join ssh_dir "config")
    "IdentityFile ~/.keys/id_ed25519\nInclude ~/.included/config\n";
  write_file (join key_dir "id_ed25519") "";
  write_file (join include_dir "config") "User git\n";
  let alias = join tmp "alias" in
  Unix.symlink key_dir alias;
  resolve_profile
    [ user_profile; join key_dir "id_ed25519"; include_dir; alias;
      other_root ]
    user_profile
  = [ other_root; documents ]

let check_profile_roots_keep_the_expanded_child_spelling () =
  let tmp = tempdir () in
  let user_profile = join tmp "user-profile" in
  let documents = join user_profile "Documents" in
  let local = join user_profile ".local" in
  let other_root = join tmp "other-root" in
  mkdir_p documents;
  mkdir_p local;
  mkdir_p other_root;
  let alias = join user_profile "DOCUMENTS" in
  resolve_profile [ alias; user_profile; documents; other_root ]
    user_profile
  = [ other_root; local; documents ]

let check_expanded_write_roots_still_drop_protected_codex_home () =
  let tmp = tempdir () in
  let user_profile = join tmp "user-profile" in
  let codex_home = join user_profile "CodexHome" in
  let documents = join user_profile "Documents" in
  mkdir_p codex_home;
  mkdir_p documents;
  let roots = resolve_profile [ user_profile ] user_profile in
  W.filter_sensitive_write_roots ~canonicalize:canonicalize_result roots
    codex_home
  = [ documents ]

let check_gather_read_roots_includes_helper_bin_dir () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let cwd = join tmp "workspace" in
  mkdir_p cwd;
  let permissions = permissions_for P.read_only_profile [ cwd ] in
  let roots =
    gather_read_roots windows_fs ~user_profile:None cwd permissions []
      codex_home Legacy_runtime
  in
  List.mem (canonical (helper_bin_dir codex_home)) roots

let check_helper_read_roots_only_create_a_legacy_bin () =
  let tmp = tempdir () in
  let registered_home = join tmp "Registered" in
  let legacy_home = join tmp "Legacy" in
  gather_helper_read_roots registered_home Registered_runtime = []
  && not (exists registered_home)
  && gather_helper_read_roots legacy_home Legacy_runtime
     = [ helper_bin_dir legacy_home ]
  && is_dir (helper_bin_dir legacy_home)

let check_registered_payload_preserves_explicit_bin_read_root () =
  let tmp = tempdir () in
  let home = join tmp "home" in
  let bin = helper_bin_dir home in
  mkdir_p bin;
  let permissions = permissions_for P.read_only_profile [ tmp ] in
  let read_roots, write_roots =
    build_payload_roots windows_fs ~user_profile:None ~permissions
      ~cwd:tmp ~env:[] ~codex_home:home
      { default_overrides with read_roots_override = Some [ bin ] }
      Registered_runtime
  in
  read_roots = [ canonical bin ] && write_roots = []

let check_workspace_write_roots_remain_readable () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let cwd = join tmp "workspace" in
  let writable_root = join tmp "extra-write-root" in
  mkdir_p cwd;
  mkdir_p writable_root;
  let permissions =
    permissions_for
      (workspace_write_profile [ writable_root ] true true)
      [ cwd ]
  in
  let roots =
    gather_read_roots windows_fs ~user_profile:None cwd permissions []
      codex_home Legacy_runtime
  in
  List.mem (canonical writable_root) roots

let build_override_case include_platform_defaults =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let workspace_root = join tmp "workspace-root" in
  let cwd = join tmp "workspace" in
  let readable_root = join tmp "docs" in
  mkdir_p workspace_root;
  mkdir_p cwd;
  mkdir_p readable_root;
  let permissions = permissions_for P.read_only_profile [ workspace_root ] in
  let read_roots, write_roots =
    build_payload_roots windows_fs ~user_profile:None ~permissions ~cwd
      ~env:[] ~codex_home
      { default_overrides with
        read_roots_override = Some [ readable_root ];
        read_roots_include_platform_defaults =
          include_platform_defaults }
      Legacy_runtime
  in
  (read_roots, write_roots, codex_home, cwd, readable_root)

let check_build_payload_roots_preserves_helper_roots_when_read_override_is_provided
    () =
  let read_roots, write_roots, codex_home, cwd, readable_root =
    build_override_case true
  in
  write_roots = []
  && List.mem (canonical (helper_bin_dir codex_home)) read_roots
  && not (List.mem (canonical cwd) read_roots)
  && List.mem (canonical readable_root) read_roots
  && List.for_all
       (fun path -> List.mem path read_roots)
       windows_platform_default_read_roots

let check_build_payload_roots_replaces_full_read_policy_when_read_override_is_provided
    () =
  let read_roots, write_roots, codex_home, cwd, readable_root =
    build_override_case false
  in
  write_roots = []
  && List.mem (canonical (helper_bin_dir codex_home)) read_roots
  && not (List.mem (canonical cwd) read_roots)
  && List.mem (canonical readable_root) read_roots
  && List.for_all
       (fun path -> not (List.mem path read_roots))
       windows_platform_default_read_roots

let check_effective_write_roots_match_payload_filtering_for_overrides () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let cwd = join tmp "workspace" in
  let extra_root = join tmp "extra-root" in
  let sandbox_root = sandbox_dir codex_home in
  mkdir_p codex_home;
  mkdir_p cwd;
  mkdir_p extra_root;
  mkdir_p sandbox_root;
  let permissions =
    permissions_for (workspace_write_profile [] true true) [ cwd ]
  in
  let override_roots = [ cwd; extra_root; codex_home; sandbox_root ] in
  let effective =
    effective_write_roots windows_fs ~user_profile:None permissions cwd []
      codex_home (Some override_roots)
  in
  let _read_roots, payload_write_roots =
    build_payload_roots windows_fs ~user_profile:None ~permissions ~cwd
      ~env:[] ~codex_home
      { default_overrides with
        write_roots_override = Some override_roots }
      Legacy_runtime
  in
  effective = payload_write_roots
  && List.mem (canonical cwd) effective
  && List.mem (canonical extra_root) effective
  && not (List.mem (canonical codex_home) effective)
  && not (List.mem (canonical sandbox_root) effective)

let check_effective_write_roots_use_runtime_workspace_roots_for_workspace_root
    () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let workspace_root = join tmp "workspace" in
  let cwd = join workspace_root "subdir" in
  mkdir_p codex_home;
  mkdir_p cwd;
  let permissions =
    permissions_for (workspace_write_profile [] true true)
      [ workspace_root ]
  in
  effective_write_roots windows_fs ~user_profile:None permissions cwd []
    codex_home None
  = [ canonical workspace_root ]

let check_payload_deny_write_paths_merge_explicit_and_protected_children () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let cwd = join tmp "workspace" in
  let extra_write_root = join tmp "extra-write-root" in
  let command_git = join cwd ".git" in
  let extra_codex = join extra_write_root ".codex" in
  let explicit_deny = join tmp "explicit-deny" in
  mkdir_p command_git;
  mkdir_p extra_codex;
  let permissions =
    permissions_for
      (workspace_write_profile [ extra_write_root ] true true)
      [ cwd ]
  in
  ignore codex_home;
  let deny_write_paths =
    build_payload_deny_write_paths ~permissions ~cwd ~env:[]
      (Some [ explicit_deny ])
  in
  set_eq deny_write_paths
    [ canonical command_git; canonical extra_codex; explicit_deny ]

let check_full_read_keeps_platform_and_explicit_paths_without_granting_the_drive
    () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let cwd = join tmp "workspace" in
  mkdir_p cwd;
  let kernel = join tmp "kernel" in
  mkdir_p kernel;
  let temp = join tmp "workload-temp" in
  mkdir_p temp;
  let env = [ ("TEMP", temp) ] in
  let profile =
    P.Managed
      { file_system =
          P.Managed_restricted
            { entries =
                [ entry (L.Fs_special L.Root) I.Read;
                  entry (L.Fs_path kernel) I.Read;
                  entry (L.Fs_special L.Tmpdir) I.Read ];
              glob_scan_max_depth = None };
        network = P.Network_restricted }
  in
  let permissions = permissions_for profile [ cwd ] in
  let roots =
    gather_read_roots windows_fs ~user_profile:None cwd permissions env
      codex_home Legacy_runtime
  in
  List.mem (canonical kernel) roots
  && List.mem (canonical temp) roots
  && List.for_all (fun path -> Filename.dirname path <> path) roots
  && List.for_all
       (fun path -> List.mem path roots)
       windows_platform_default_read_roots

let check_build_payload_deny_read_paths_preserves_explicit_paths () =
  let tmp = tempdir () in
  let existing = join tmp "secret.env" in
  let missing = join tmp "future.env" in
  write_file existing "secret";
  build_payload_deny_read_paths (Some [ existing; missing ])
  = [ existing; missing ]

let checks =
  [ ("setup_completion_requires_ready_artifacts",
     check_setup_completion_requires_ready_artifacts ());
    ("identical_setup_requests_share_one_in_flight_run",
     check_identical_setup_requests_share_one_in_flight_run ());
    ("setup_request_prefers_explicit_proxy_settings",
     check_setup_request_prefers_explicit_proxy_settings ());
    ("elevated_setup_payload_contains_no_caller_acl_roots",
     check_elevated_setup_payload_contains_no_caller_acl_roots ());
    ( "report_helper_failure_uses_setup_error_report_when_clear_succeeded",
      check_report_helper_failure_uses_setup_error_report_when_clear_succeeded
        () );
    ( "report_helper_failure_ignores_setup_error_report_when_clear_failed",
      check_report_helper_failure_ignores_setup_error_report_when_clear_failed
        () );
    ( "setup_refresh_skips_profiles_without_managed_filesystem_permissions",
      check_setup_refresh_skips_profiles_without_managed_filesystem_permissions
        () );
    ("setup_refresh_preserves_workspace_scoped_deny_read_paths",
     check_setup_refresh_preserves_workspace_scoped_deny_read_paths ());
    ("setup_refresh_rejects_root_globs_before_expansion",
     check_setup_refresh_rejects_root_globs_before_expansion ());
    ("setup_refresh_rejects_invalid_deny_read_globs",
     check_setup_refresh_rejects_invalid_deny_read_globs ());
    ("loopback_proxy_url_parsing_supports_common_forms",
     check_loopback_proxy_url_parsing_supports_common_forms ());
    ("setup_exe_lookup_checks_package_resource_dir_for_bin_exe",
     check_setup_exe_lookup_checks_package_resource_dir_for_bin_exe ());
    ("loopback_proxy_url_parsing_rejects_non_loopback_and_zero_port",
     check_loopback_proxy_url_parsing_rejects_non_loopback_and_zero_port ());
    ("proxy_ports_from_env_dedupes_and_sorts",
     check_proxy_ports_from_env_dedupes_and_sorts ());
    ( "offline_proxy_settings_ignore_proxy_env_when_online_identity_selected",
      check_offline_proxy_settings_ignore_proxy_env_when_online_identity_selected
        () );
    ( "offline_proxy_settings_capture_proxy_ports_and_local_binding_for_offline_identity",
      check_offline_proxy_settings_capture_proxy_ports_and_local_binding_for_offline_identity
        () );
    ("provisioning_settings_preserve_all_inherited_proxy_ports",
     check_provisioning_settings_preserve_all_inherited_proxy_ports ());
    ( "setup_marker_request_mismatch_reason_ignores_proxy_drift_for_online_identity",
      check_setup_marker_request_mismatch_reason_ignores_proxy_drift_for_online_identity
        () );
    ( "setup_marker_request_mismatch_reason_reports_offline_firewall_drift",
      check_setup_marker_request_mismatch_reason_reports_offline_firewall_drift
        () );
    ("profile_read_roots_excludes_configured_top_level_entries",
     check_profile_read_roots_excludes_configured_top_level_entries ());
    ( "profile_read_roots_falls_back_to_profile_root_when_enumeration_fails",
      check_profile_read_roots_falls_back_to_profile_root_when_enumeration_fails
        () );
    ("profile_roots_exclude_sensitive_children",
     check_profile_roots_exclude_sensitive_children ());
    ("profile_roots_exclude_ssh_config_dependencies",
     check_profile_roots_exclude_ssh_config_dependencies ());
    ("profile_roots_keep_the_expanded_child_spelling",
     check_profile_roots_keep_the_expanded_child_spelling ());
    ("expanded_write_roots_still_drop_protected_codex_home",
     check_expanded_write_roots_still_drop_protected_codex_home ());
    ("gather_read_roots_includes_helper_bin_dir",
     check_gather_read_roots_includes_helper_bin_dir ());
    ("helper_read_roots_only_create_a_legacy_bin",
     check_helper_read_roots_only_create_a_legacy_bin ());
    ("registered_payload_preserves_explicit_bin_read_root",
     check_registered_payload_preserves_explicit_bin_read_root ());
    ("workspace_write_roots_remain_readable",
     check_workspace_write_roots_remain_readable ());
    ( "build_payload_roots_preserves_helper_roots_when_read_override_is_provided",
      check_build_payload_roots_preserves_helper_roots_when_read_override_is_provided
        () );
    ( "build_payload_roots_replaces_full_read_policy_when_read_override_is_provided",
      check_build_payload_roots_replaces_full_read_policy_when_read_override_is_provided
        () );
    ("effective_write_roots_match_payload_filtering_for_overrides",
     check_effective_write_roots_match_payload_filtering_for_overrides ());
    ( "effective_write_roots_use_runtime_workspace_roots_for_workspace_root",
      check_effective_write_roots_use_runtime_workspace_roots_for_workspace_root
        () );
    ("payload_deny_write_paths_merge_explicit_and_protected_children",
     check_payload_deny_write_paths_merge_explicit_and_protected_children ());
    ( "full_read_keeps_platform_and_explicit_paths_without_granting_the_drive",
      check_full_read_keeps_platform_and_explicit_paths_without_granting_the_drive
        () );
    ("build_payload_deny_read_paths_preserves_explicit_paths",
     check_build_payload_deny_read_paths_preserves_explicit_paths ()) ]
