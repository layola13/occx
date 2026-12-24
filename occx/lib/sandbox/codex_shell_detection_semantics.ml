(* Completeness deepening round 19: shell detection residual
   bodies. Semantic 1:1 transcription against upstream 52baeae
   of shell-command/src/shell_detect.rs (605 lines), earlier
   reached only through renamed projections (detect_shell_type
   copies in codex_parse_command_summary_semantics /
   codex_windows_unified_exec_shell, fallback-path summaries):
   ShellType::name, DetectedShell::name, is_powershell_exe,
   detect_shell_type, get_user_shell_path, get_user_home_path,
   get_user_path (getpwuid_r buffer-growth loop), the non-unix
   get_user_shell_path arm, file_exists,
   is_inaccessible_windows_apps_powershell_path,
   targets_inaccessible_windows_apps_powershell,
   is_windows_sandbox_compatible_powershell_path,
   get_windows_sandbox_compatible_powershell_path, get_shell_path,
   get_zsh_shell, get_bash_shell, get_sh_shell,
   get_powershell_shell,
   fallback_powershell_shell_for_windows_sandbox, get_cmd_shell,
   ultimate_fallback_shell, get_shell_by_model_provided_path,
   get_shell, default_user_shell, is_desktop_powershell_path,
   is_windows_image, default_user_shell_from_path, plus the
   fallback-path constants verbatim per cfg arm.
   Host effects enter as injected inputs at the upstream call
   boundary: getuid/sysconf/getpwuid_r, fs metadata/canonicalize,
   which/which_all, env CODEX_POWERSHELL_PATH, File::open +
   CreateFileMappingW/CloseHandle. cfg!(windows)/cfg!(macos)
   become host flags so both arms execute. No passwd database is
   read, no file is probed, no process is spawned here.
   Windows/macOS arms remain unverified on this Linux host
   (platform_verified = false). Approximations registered:
   PathBuf modelled as string; file_stem/file_name/extension
   follow Rust Path semantics over '/' plus '\\' when
   on_windows; to_string_lossy modelled as identity (inputs are
   valid UTF-8 strings); OsStr non-UTF8 detect arm collapses to
   the file_stem recursion. ococ overlap registered only: no
   ococ shell detection code exists to carry over. *)

let platform_verified = false

(* ---- 0. shapes (shell_detect.rs:5-38) ---- *)

type shell_type = Zsh | Bash | PowerShell | Sh | Cmd

type detected_shell = { shell_type : shell_type; shell_path : string }

(* ShellType::name *)
let shell_type_name = function
  | Zsh -> "zsh"
  | Bash -> "bash"
  | PowerShell -> "powershell"
  | Sh -> "sh"
  | Cmd -> "cmd"

(* DetectedShell::name *)
let detected_shell_name shell = shell_type_name shell.shell_type

(* ---- 1. host boundary ---- *)

type passwd_field = Pw_shell | Pw_dir

(* getpwuid_r outcome: status, result non-null, selected field
   (None = null pointer). *)
type getpwuid_r_result = {
  status : int;
  result_present : bool;
  field_value : string option;
}

type host = {
  on_windows : bool;
  on_macos : bool;
  on_unix : bool;
  getuid : unit -> int;
  sysconf_getpw_r_size_max : unit -> int;
  getpwuid_r : uid:int -> buffer_len:int -> field:passwd_field -> getpwuid_r_result;
  metadata_is_file : string -> bool;
  canonicalize : string -> string option;
  which : string -> string option;
  which_all : string -> string list option;
  env_var_os : string -> string option;
  open_file : string -> string option;
  create_file_mapping_image : string -> string option;
  close_handle : string -> bool;
}

let erange = 34

(* ---- 2. path helpers (Rust Path semantics) ---- *)

let is_separator host c = c = '/' || (host.on_windows && c = '\\')

let file_name host path =
  let n = String.length path in
  let rec last_sep i =
    if i < 0 then -1
    else if is_separator host path.[i] then i
    else last_sep (i - 1)
  in
  (* trailing separators: Rust file_name ignores them *)
  let rec trim_end i =
    if i > 0 && is_separator host path.[i - 1] then trim_end (i - 1) else i
  in
  let end_ = trim_end n in
  if end_ = 0 then None
  else
    let sep = last_sep (end_ - 1) in
    let name = String.sub path (sep + 1) (end_ - sep - 1) in
    if name = "" || name = "." || name = ".." then None else Some name

(* Rust file_stem: file_name up to the last '.', where a leading
   dot does not start an extension. *)
let file_stem host path =
  match file_name host path with
  | None -> None
  | Some name ->
      let n = String.length name in
      let rec last_dot i =
        if i <= 0 then None
        else if name.[i] = '.' then Some i
        else last_dot (i - 1)
      in
      (match last_dot (n - 1) with
       | None -> Some name
       | Some i -> Some (String.sub name 0 i))

let path_extension host path =
  match file_name host path with
  | None -> None
  | Some name ->
      let n = String.length name in
      let rec last_dot i =
        if i <= 0 then None
        else if name.[i] = '.' then Some i
        else last_dot (i - 1)
      in
      (match last_dot (n - 1) with
       | None -> None
       | Some i -> Some (String.sub name (i + 1) (n - i - 1)))

let eq_ignore_ascii_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b

(* ---- 3. detection (shell_detect.rs:40-72) ---- *)

(* #[cfg(windows)] is_powershell_exe *)
let is_powershell_exe host path =
  match file_name host path with
  | Some name ->
      eq_ignore_ascii_case name "pwsh.exe"
      || eq_ignore_ascii_case name "powershell.exe"
  | None -> false

let rec detect_shell_type host shell_path =
  if host.on_windows && is_powershell_exe host shell_path then
    Some PowerShell
  else
    match shell_path with
    | "zsh" -> Some Zsh
    | "sh" -> Some Sh
    | "cmd" -> Some Cmd
    | "bash" -> Some Bash
    | "pwsh" -> Some PowerShell
    | "powershell" -> Some PowerShell
    | _ -> (
        match file_stem host shell_path with
        | Some shell_name when shell_name <> shell_path ->
            detect_shell_type host shell_name
        | _ -> None)

(* ---- 4. passwd lookup (shell_detect.rs:74-151) ---- *)

(* get_user_path: getpwuid_r into caller-owned buffer; ERANGE
   retries with doubled buffer, capped at 1 MiB. *)
let get_user_path host field =
  let uid = host.getuid () in
  let suggested = host.sysconf_getpw_r_size_max () in
  let buffer_len = if suggested > 0 then suggested else 1024 in
  let rec loop len =
    let result = host.getpwuid_r ~uid ~buffer_len:len ~field in
    if result.status = 0 then
      if not result.result_present then None else result.field_value
    else if result.status <> erange then None
    else
      let new_len = len * 2 in
      if new_len > 1024 * 1024 then None else loop new_len
  in
  loop buffer_len

(* #[cfg(unix)] get_user_shell_path; non-unix arm returns None.
   The unix arm round-trips through to_string_lossy. *)
let get_user_shell_path host =
  if not host.on_unix then None else get_user_path host Pw_shell

(* get_user_home_path: pw_dir, empty filtered out. *)
let get_user_home_path host =
  match get_user_path host Pw_dir with
  | Some path when path <> "" -> Some path
  | _ -> None

(* ---- 5. existence + WindowsApps filter (153-205) ---- *)

let file_exists host path =
  if host.metadata_is_file path then Some path else None

let split_components path =
  let buf = Buffer.create 16 in
  let parts = ref [] in
  String.iter
    (fun c ->
      if c = '\\' || c = '/' then begin
        parts := Buffer.contents buf :: !parts;
        Buffer.clear buf
      end
      else Buffer.add_char buf c)
    path;
  parts := Buffer.contents buf :: !parts;
  List.rev !parts

(* is_inaccessible_windows_apps_powershell_path: component after
   the first WindowsApps component. *)
let is_inaccessible_windows_apps_powershell_path path =
  let rec skip = function
    | [] -> None
    | c :: rest ->
        if eq_ignore_ascii_case c "WindowsApps" then
          match rest with [] -> None | next :: _ -> Some next
        else skip rest
  in
  match skip (split_components path) with
  | None -> false
  | Some component ->
      eq_ignore_ascii_case component "pwsh.exe"
      || eq_ignore_ascii_case component "powershell.exe"
      || (let lower = String.lowercase_ascii component in
          String.length lower >= 20
          && String.sub lower 0 20 = "microsoft.powershell")

let targets_inaccessible_windows_apps_powershell host path =
  is_inaccessible_windows_apps_powershell_path path
  ||
  match host.canonicalize path with
  | Some resolved -> is_inaccessible_windows_apps_powershell_path resolved
  | None -> false

let is_windows_sandbox_compatible_powershell_path host path =
  match path_extension host path with
  | Some extension when eq_ignore_ascii_case extension "exe" ->
      not (targets_inaccessible_windows_apps_powershell host path)
  | _ -> false

let get_windows_sandbox_compatible_powershell_path host binary_name
    fallback_paths =
  let from_which =
    match host.which_all binary_name with
    | Some paths ->
        List.find_opt
          (is_windows_sandbox_compatible_powershell_path host)
          paths
    | None -> None
  in
  match from_which with
  | Some _ as found -> found
  | None ->
      List.find_map
        (fun path ->
          if is_windows_sandbox_compatible_powershell_path host path then
            file_exists host path
          else None)
        fallback_paths

(* ---- 6. per-shell discovery (207-337) ---- *)

let get_shell_path host shell_type binary_name fallback_paths =
  let default_shell_path = get_user_shell_path host in
  match default_shell_path with
  | Some path
    when detect_shell_type host path = Some shell_type
         && file_exists host path <> None ->
      Some path
  | _ -> (
      match host.which binary_name with
      | Some path -> Some path
      | None -> List.find_map (file_exists host) fallback_paths)

let zsh_fallback_paths = [ "/bin/zsh" ]
let bash_fallback_paths = [ "/bin/bash"; "/usr/bin/bash" ]
let sh_fallback_paths = [ "/bin/sh" ]

let pwsh_fallback_paths host =
  if host.on_windows then [ "C:\\Program Files\\PowerShell\\7\\pwsh.exe" ]
  else [ "/usr/local/bin/pwsh" ]

let powershell_fallback_paths host =
  if host.on_windows then
    [ "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe" ]
  else []

let get_zsh_shell host =
  Option.map
    (fun shell_path -> { shell_type = Zsh; shell_path })
    (get_shell_path host Zsh "zsh" zsh_fallback_paths)

let get_bash_shell host =
  Option.map
    (fun shell_path -> { shell_type = Bash; shell_path })
    (get_shell_path host Bash "bash" bash_fallback_paths)

let get_sh_shell host =
  Option.map
    (fun shell_path -> { shell_type = Sh; shell_path })
    (get_shell_path host Sh "sh" sh_fallback_paths)

let get_powershell_shell host =
  let shell_path =
    match get_shell_path host PowerShell "pwsh" (pwsh_fallback_paths host) with
    | Some _ as found -> found
    | None ->
        get_shell_path host PowerShell "powershell"
          (powershell_fallback_paths host)
  in
  Option.map (fun shell_path -> { shell_type = PowerShell; shell_path }) shell_path

(* fallback_powershell_shell_for_windows_sandbox *)
let fallback_powershell_shell_for_windows_sandbox host shell_path =
  if
    (not host.on_windows)
    || not (targets_inaccessible_windows_apps_powershell host shell_path)
  then None
  else
    let found =
      match
        get_windows_sandbox_compatible_powershell_path host "pwsh"
          (pwsh_fallback_paths host)
      with
      | Some _ as found -> found
      | None ->
          get_windows_sandbox_compatible_powershell_path host "powershell"
            (powershell_fallback_paths host)
    in
    Option.map
      (fun shell_path -> { shell_type = PowerShell; shell_path })
      found

let get_cmd_shell host =
  Option.map
    (fun shell_path -> { shell_type = Cmd; shell_path })
    (get_shell_path host Cmd "cmd" [])

(* ---- 7. defaults (339-452) ---- *)

let ultimate_fallback_shell host =
  if host.on_windows then { shell_type = Cmd; shell_path = "cmd.exe" }
  else { shell_type = Sh; shell_path = "/bin/sh" }

let get_shell host = function
  | Zsh -> get_zsh_shell host
  | Bash -> get_bash_shell host
  | PowerShell -> get_powershell_shell host
  | Sh -> get_sh_shell host
  | Cmd -> get_cmd_shell host

(* get_shell_by_model_provided_path: model path selects the type
   only; the executable is rediscovered. *)
let get_shell_by_model_provided_path host shell_path =
  match detect_shell_type host shell_path with
  | Some shell_type -> (
      match get_shell host shell_type with
      | Some shell -> shell
      | None -> ultimate_fallback_shell host)
  | None -> ultimate_fallback_shell host

(* is_desktop_powershell_path: Disk/VerbatimDisk prefix only;
   share and device paths rejected before probing. *)
let is_desktop_powershell_path host path =
  let is_drive_letter c =
    (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
  in
  let disk_prefix =
    let n = String.length path in
    (n >= 3 && is_drive_letter path.[0] && path.[1] = ':'
     && (path.[2] = '\\' || path.[2] = '/'))
    || (n >= 7
        && String.sub path 0 4 = "\\\\?\\"
        && is_drive_letter path.[4] && path.[5] = ':'
        && (path.[6] = '\\' || path.[6] = '/'))
  in
  disk_prefix && is_powershell_exe host path

(* is_windows_image: CreateFileMappingW(PAGE_READONLY |
   SEC_IMAGE_NO_EXECUTE) validates without running the shell. *)
let is_windows_image host path =
  match host.open_file path with
  | None -> false
  | Some file -> (
      match host.create_file_mapping_image file with
      | None -> false
      | Some image -> host.close_handle image)

let default_user_shell_from_path host user_shell_path =
  if host.on_windows then
    match user_shell_path with
    | Some path
      when is_desktop_powershell_path host path
           && not (targets_inaccessible_windows_apps_powershell host path)
           && is_windows_image host path ->
        { shell_type = PowerShell; shell_path = path }
    | _ -> (
        match get_shell host PowerShell with
        | Some shell -> shell
        | None -> ultimate_fallback_shell host)
  else
    let user_default_shell =
      match user_shell_path with
      | Some shell -> (
          match detect_shell_type host shell with
          | Some shell_type -> get_shell host shell_type
          | None -> None)
      | None -> None
    in
    let shell_with_fallback =
      if host.on_macos then
        match user_default_shell with
        | Some _ as found -> found
        | None -> (
            match get_shell host Zsh with
            | Some _ as found -> found
            | None -> get_shell host Bash)
      else
        match user_default_shell with
        | Some _ as found -> found
        | None -> (
            match get_shell host Bash with
            | Some _ as found -> found
            | None -> get_shell host Zsh)
    in
    match shell_with_fallback with
    | Some shell -> shell
    | None -> ultimate_fallback_shell host

(* default_user_shell: CODEX_POWERSHELL_PATH on windows, passwd
   shell elsewhere. *)
let default_user_shell host =
  let path =
    if host.on_windows then host.env_var_os "CODEX_POWERSHELL_PATH"
    else get_user_shell_path host
  in
  default_user_shell_from_path host path

let deepened_count = 27
