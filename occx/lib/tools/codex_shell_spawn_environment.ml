(* Platform spawn semantics: shell detection, env
   construction, signals, round 5 (tools side).
   Upstream: shell-command/src/{shell_detect,powershell,
   startup}.rs, protocol/src/shell_environment.rs,
   core/src/exec_env.rs, core/src/unified_exec/
   process_manager.rs (UNIFIED_EXEC_ENV, exec-server env
   overlay/policy), utils/pty/src/process_group.rs signal
   numbers (see codex_pty_spawn_contract.ml for group mechanics).
   ococ reuse: ococ shell analysis (lib/shell*.ml) is
   opencode-shaped and not reused for codex detection
   order; the forkpty engine reuse is in codex_exec.ml.
   Filesystem/PATH probing is host injection: predicates
   here take existence/which results as inputs. *)

(* ---- shell_detect.rs ---- *)

type shell_type = Shell_zsh | Shell_bash | Shell_powershell | Shell_sh | Shell_cmd

let shell_type_name = function
  | Shell_zsh -> "zsh"
  | Shell_bash -> "bash"
  | Shell_powershell -> "powershell"
  | Shell_sh -> "sh"
  | Shell_cmd -> "cmd"

type detected_shell = { shell_type : shell_type; shell_path : string }

let lower_ascii text =
  String.map
    (fun c -> if c >= 'A' && c <= 'Z' then Char.chr (Char.code c + 32) else c)
    text

let basename path =
  let rec find i =
    if i < 0 then 0
    else if path.[i] = '/' || path.[i] = '\\' then i + 1
    else find (i - 1)
  in
  let start = find (String.length path - 1) in
  String.sub path start (String.length path - start)

let file_stem path =
  let base = basename path in
  match String.rindex_opt base '.' with
  | Some index when index > 0 -> String.sub base 0 index
  | _ -> base

let is_powershell_exe path =
  let name = lower_ascii (basename path) in
  name = "pwsh.exe" || name = "powershell.exe"

(* detect_shell_type: exact whole-path match first
   (zsh/sh/cmd/bash/pwsh/powershell, case-sensitive), else
   recurse on the file stem (so /bin/bash, pwsh.exe,
   cmd.exe resolve; fish/other do not). On Windows a
   pwsh.exe/powershell.exe basename wins before the exact
   match. *)
let rec detect_shell_type ~windows path =
  if windows && is_powershell_exe path then Some Shell_powershell
  else
    match path with
    | "zsh" -> Some Shell_zsh
    | "sh" -> Some Shell_sh
    | "cmd" -> Some Shell_cmd
    | "bash" -> Some Shell_bash
    | "pwsh" | "powershell" -> Some Shell_powershell
    | _ ->
        let stem = file_stem path in
        if stem <> path then detect_shell_type ~windows stem else None

(* Fallback paths per shell (non-Windows / Windows). *)
let zsh_fallback_paths = [ "/bin/zsh" ]
let bash_fallback_paths = [ "/bin/bash"; "/usr/bin/bash" ]
let sh_fallback_paths = [ "/bin/sh" ]
let pwsh_fallback_paths ~windows =
  if windows then [ "C:\\Program Files\\PowerShell\\7\\pwsh.exe" ]
  else [ "/usr/local/bin/pwsh" ]

let powershell_fallback_paths ~windows =
  if windows then
    [ "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe" ]
  else []

let shell_binary_name = function
  | Shell_zsh -> "zsh"
  | Shell_bash -> "bash"
  | Shell_sh -> "sh"
  | Shell_cmd -> "cmd"
  | Shell_powershell -> "pwsh"

let shell_fallback_paths ~windows = function
  | Shell_zsh -> zsh_fallback_paths
  | Shell_bash -> bash_fallback_paths
  | Shell_sh -> sh_fallback_paths
  | Shell_cmd -> []
  | Shell_powershell -> pwsh_fallback_paths ~windows

(* get_shell_path order: user shell from passwd if it
   detects as the requested type AND exists as a file;
   then which(binary); then fallback paths that exist.
   PowerShell tries pwsh fully before powershell. *)
type shell_probe = {
  user_shell_path : string option;
  which_result : string option;
  existing_fallbacks : string list;
}

let get_shell_path ~windows shell_type probe =
  let from_user =
    match probe.user_shell_path with
    | Some path
      when detect_shell_type ~windows path = Some shell_type
           && List.mem path probe.existing_fallbacks ->
        Some path
    | _ -> None
  in
  match from_user with
  | Some _ as found -> found
  | None -> (
      match probe.which_result with
      | Some _ as found -> found
      | None ->
          List.find_opt
            (fun path -> List.mem path probe.existing_fallbacks)
            (shell_fallback_paths ~windows shell_type))

let ultimate_fallback_shell ~windows =
  if windows then { shell_type = Shell_cmd; shell_path = "cmd.exe" }
  else { shell_type = Shell_sh; shell_path = "/bin/sh" }

(* Model-provided path selects only the type; the executable
   is rediscovered, never executed as given. *)
let shell_by_model_path ~windows path discover =
  match detect_shell_type ~windows path with
  | Some shell_type -> (
      match discover shell_type with
      | Some shell -> shell
      | None -> ultimate_fallback_shell ~windows)
  | None -> ultimate_fallback_shell ~windows

(* default_user_shell_from_path (non-Windows): user shell
   type rediscovered; then macOS prefers zsh>bash, other
   Unix bash>zsh; ultimate fallback /bin/sh. Windows:
   CODEX_POWERSHELL_PATH desktop bundle only if disk-path,
   not Store PowerShell, and a valid image; else
   PowerShell discovery, else cmd.exe. *)
let default_shell_order ~macos user_shell_type =
  let platform_order =
    if macos then [ Shell_zsh; Shell_bash ] else [ Shell_bash; Shell_zsh ]
  in
  match user_shell_type with
  | Some shell_type -> shell_type :: platform_order
  | None -> platform_order

let default_user_shell ~windows ~macos ~user_shell_path discover =
  if windows then
    match discover Shell_powershell with
    | Some shell -> shell
    | None -> ultimate_fallback_shell ~windows
  else
    let user_type =
      match user_shell_path with
      | Some path -> detect_shell_type ~windows path
      | None -> None
    in
    let rec go = function
      | [] -> ultimate_fallback_shell ~windows
      | shell_type :: rest -> (
          match discover shell_type with
          | Some shell -> shell
          | None -> go rest)
    in
    go (default_shell_order ~macos user_type)

(* Store PowerShell detection: a WindowsApps component
   followed by pwsh.exe/powershell.exe or a
   microsoft.powershell* component (case-insensitive).
   Codex's own WindowsApps runtime bundle is NOT
   inaccessible. Sandbox-compatible = .exe extension and
   not (in)directly targeting Store PowerShell. *)
let split_path_components path =
  let rec go acc start index =
    if index >= String.length path then
      List.rev (String.sub path start (index - start) :: acc)
    else if path.[index] = '\\' || path.[index] = '/' then
      go (String.sub path start (index - start) :: acc) (index + 1) (index + 1)
    else go acc start (index + 1)
  in
  go [] 0 0

let starts_with_ci text prefix =
  let text = lower_ascii text in
  let prefix = lower_ascii prefix in
  String.length text >= String.length prefix
  && String.sub text 0 (String.length prefix) = prefix

let is_inaccessible_windows_apps_powershell path =
  let components = split_path_components path in
  let rec go = function
    | [] -> false
    | component :: next :: _
      when lower_ascii component = "windowsapps"
           && (lower_ascii next = "pwsh.exe"
               || lower_ascii next = "powershell.exe"
               || starts_with_ci next "microsoft.powershell") ->
        true
    | _ :: rest -> go rest
  in
  go components

let has_exe_extension path =
  let name = lower_ascii (basename path) in
  String.length name > 4
  && String.sub name (String.length name - 4) 4 = ".exe"

let windows_sandbox_compatible_powershell path =
  has_exe_extension path
  && not (is_inaccessible_windows_apps_powershell path)

(* targets_inaccessible_windows_apps_powershell: the direct
   path, or its canonicalized form when canonicalization
   succeeds (host injection: [resolved] is the canonical
   path, or None when it cannot be resolved). *)
let targets_inaccessible_windows_apps_powershell ~resolved path =
  is_inaccessible_windows_apps_powershell path
  ||
  match resolved with
  | Some resolved -> is_inaccessible_windows_apps_powershell resolved
  | None -> false

let windows_sandbox_compatible_powershell_resolved ~resolved path =
  has_exe_extension path
  && not (targets_inaccessible_windows_apps_powershell ~resolved path)

(* is_desktop_powershell_path (Windows): the desktop bundle
   lives on a drive.  Only a Disk / VerbatimDisk prefix
   ([C:\...] or [\\?\C:\...]) that is absolute and names a
   PowerShell executable qualifies; share ([\\server\...]),
   verbatim-UNC ([\\?\UNC\...]), device ([\\.\pipe\...])
   and drive-relative ([C:pwsh.exe]) paths are rejected
   before any probing. *)
let is_desktop_powershell_path path =
  let n = String.length path in
  let is_drive_letter c =
    (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
  in
  let disk_prefix =
    (n >= 3 && is_drive_letter path.[0] && path.[1] = ':'
     && (path.[2] = '\\' || path.[2] = '/'))
    || (n >= 7 && String.sub path 0 4 = "\\\\?\\"
        && is_drive_letter path.[4] && path.[5] = ':'
        && (path.[6] = '\\' || path.[6] = '/'))
  in
  disk_prefix && is_powershell_exe path

(* default_user_shell_from_path, Windows arm: the
   CODEX_POWERSHELL_PATH desktop bundle is used only when
   it is a desktop disk path, does not target inaccessible
   Store PowerShell (directly or via canonicalization),
   and the Windows loader validates it as an image (host
   injection, never executed during discovery); otherwise
   PowerShell discovery, else cmd.exe. *)
let default_user_shell_from_path_windows ~path ~resolved
    ~is_windows_image discover =
  match path with
  | Some path
    when is_desktop_powershell_path path
         && not (targets_inaccessible_windows_apps_powershell ~resolved path)
         && is_windows_image path ->
      { shell_type = Shell_powershell; shell_path = path }
  | _ -> (
      match discover Shell_powershell with
      | Some shell -> shell
      | None -> ultimate_fallback_shell ~windows:true)

(* getpwuid_r buffer: sysconf suggestion or 1024, doubling
   on ERANGE up to 1MiB, then give up. *)
let passwd_buffer_initial suggested =
  if suggested > 0 then suggested else 1024

let passwd_buffer_next current =
  let next = current * 2 in
  if next > 1024 * 1024 then None else Some next

(* ---- powershell.rs ---- *)

let powershell_flags = [ "-nologo"; "-noprofile"; "-command"; "-c" ]

let utf8_output_prefix =
  "try { [Console]::OutputEncoding=[System.Text.Encoding]::UTF8 } catch {}\n"

(* extract_powershell_command: argv[0] must detect as
   PowerShell; flags before -Command/-c must all be in the
   known set (case-insensitive) or extraction fails; the
   script is the single argv after the flag. *)
let extract_powershell_command ~windows command =
  match command with
  | shell :: rest when List.length command >= 3 ->
      if detect_shell_type ~windows shell <> Some Shell_powershell then None
      else
        let rec go = function
          | flag :: script :: _ ->
              let lowered = lower_ascii flag in
              if not (List.mem lowered powershell_flags) then None
              else if lowered = "-command" || lowered = "-c" then
                Some (shell, script)
              else go (script :: [])
          | _ -> None
        in
        (* flags are scanned pairwise with the following argv
           present; implemented as a walk over rest *)
        let rec walk = function
          | flag :: script :: tail ->
              let lowered = lower_ascii flag in
              if not (List.mem lowered powershell_flags) then None
              else if lowered = "-command" || lowered = "-c" then
                Some (shell, script)
              else walk (script :: tail)
          | _ -> None
        in
        ignore go;
        walk rest
  | _ -> None

(* UTF-8 prefix is prepended unless the script (after
   leading-whitespace trim for the check) already starts
   with it; the original script text is otherwise kept. *)
let trim_start_ascii text =
  let len = String.length text in
  let start = ref 0 in
  while
    !start < len
    && (match text.[!start] with ' ' | '\t' | '\n' | '\r' -> true | _ -> false)
  do
    incr start
  done;
  String.sub text !start (len - !start)

let prefix_powershell_script ~windows command =
  match extract_powershell_command ~windows command with
  | None -> command
  | Some (_, script) ->
      let trimmed = trim_start_ascii script in
      let script =
        if starts_with_ci trimmed utf8_output_prefix then script
        else utf8_output_prefix ^ script
      in
      let rec drop_last = function
        | [] -> []
        | [ _ ] -> []
        | head :: tail -> head :: drop_last tail
      in
      drop_last command @ [ script ]

(* ---- startup.rs ---- *)

let shell_startup_script = function
  | Shell_zsh ->
      "if [[ -n \"${ZDOTDIR-}\" ]]; then\n  rc=\"$ZDOTDIR/.zshrc\"\nelif [[ -n \
       \"${HOME-}\" ]]; then\n  rc=\"$HOME/.zshrc\"\nelse\n  rc=\nfi\n[[ -r \
       \"$rc\" ]] && . \"$rc\"\n"
  | Shell_bash ->
      "if [ -z \"${BASH_ENV-}\" ] && [ -n \"${HOME-}\" ] && [ -r \
       \"$HOME/.bashrc\" ]; then\n  . \"$HOME/.bashrc\"\nfi\n"
  | Shell_sh | Shell_powershell | Shell_cmd -> ""

(* ---- shell_environment.rs: env construction ---- *)

type env = (string * string) list

let codex_session_id_env_var = "CODEX_SESSION_ID"
let codex_thread_id_env_var = "CODEX_THREAD_ID"
let codex_tool_call_id_env_var = "CODEX_TOOL_CALL_ID"
let codex_version_env_var = "CODEX_VERSION"
let codex_permission_profile_env_var = "CODEX_PERMISSION_PROFILE"

let non_inheritable_env_vars =
  [
    "CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN";
    "NODE_REPL_AUTH_TOKEN";
    "CODEX_GUARDIAN_DECISIONS_API_KEY";
    "OPENAI_FEDERATION_RULE_ID";
    "OPENAI_IDENTITY_TOKEN_FILE";
    "OPENAI_IDENTITY_TOKEN_SOURCE";
    "OPENAI_SPIFFE_AUDIENCE";
    "OPENAI_SPIFFE_ID";
    "OPENAI_WORKLOAD_IDENTITY_CONTEXT";
  ]

let eq_ci a b = lower_ascii a = lower_ascii b

let is_non_inheritable_env_var name =
  List.exists (eq_ci name) non_inheritable_env_vars

(* WildMatchPattern<'*','?'>: '*' any run, '?' any single
   char; environment patterns are case-insensitive. *)
let wild_match pattern text =
  let pattern = lower_ascii pattern in
  let text = lower_ascii text in
  let plen = String.length pattern in
  let tlen = String.length text in
  let memo = Array.make_matrix (plen + 1) (tlen + 1) None in
  let rec go p t =
    match memo.(p).(t) with
    | Some result -> result
    | None ->
        let result =
          if p = plen then t = tlen
          else if pattern.[p] = '*' then go (p + 1) t || (t < tlen && go p (t + 1))
          else if t < tlen && (pattern.[p] = '?' || pattern.[p] = text.[t])
          then go (p + 1) (t + 1)
          else false
        in
        memo.(p).(t) <- Some result;
        result
  in
  go 0 0

type inherit_policy = Inherit_all | Inherit_none | Inherit_core

type shell_env_policy = {
  inherit_policy : inherit_policy;
  ignore_default_excludes : bool;
  exclude : string list;
  set : env;
  include_only : string list;
}

let unix_core_env_vars =
  [
    "PATH"; "SHELL"; "TMPDIR"; "TEMP"; "TMP"; "HOME"; "LANG"; "LC_ALL";
    "LC_CTYPE"; "LOGNAME"; "USER";
  ]

let windows_core_env_vars =
  [
    "PATH"; "PATHEXT"; "SHELL"; "COMSPEC"; "SYSTEMROOT"; "WINDIR";
    "SYSTEMDRIVE"; "USERNAME"; "USERDOMAIN"; "USERPROFILE"; "HOMEDRIVE";
    "HOMEPATH"; "PROGRAMFILES"; "PROGRAMFILES(X86)"; "PROGRAMW6432";
    "PROGRAMDATA"; "LOCALAPPDATA"; "APPDATA"; "TEMP"; "TMP"; "TMPDIR";
    "POWERSHELL"; "PWSH";
  ]

let default_exclude_patterns = [ "*KEY*"; "*SECRET*"; "*TOKEN*" ]

let env_set env key value =
  (key, value) :: List.filter (fun (k, _) -> k <> key) env

let env_set_ci env key value =
  (key, value) :: List.filter (fun (k, _) -> not (eq_ci k key)) env

(* populate_env order:
   1. inherit all/none/core (core match case-insensitive,
      original key spelling kept)
   2. default excludes *KEY*/*SECRET*/*TOKEN* unless ignored
   3. custom excludes
   4. set overrides (Windows: case-insensitive replace)
   5. include_only filter (applies to set values too)
   6. CODEX_THREAD_ID injection (after include_only, so it
      survives it)
   7. non-inheritable scrub (cannot be restored by set) *)
let populate_env ~windows vars policy thread_id =
  let core_vars = if windows then windows_core_env_vars else unix_core_env_vars in
  let env =
    match policy.inherit_policy with
    | Inherit_all -> vars
    | Inherit_none -> []
    | Inherit_core ->
        List.filter
          (fun (key, _) -> List.exists (eq_ci key) core_vars)
          vars
  in
  let matches_any name patterns =
    List.exists (fun pattern -> wild_match pattern name) patterns
  in
  let env =
    if policy.ignore_default_excludes then env
    else
      List.filter
        (fun (key, _) -> not (matches_any key default_exclude_patterns))
        env
  in
  let env =
    if policy.exclude = [] then env
    else List.filter (fun (key, _) -> not (matches_any key policy.exclude)) env
  in
  let env =
    List.fold_left
      (fun env (key, value) ->
        if windows then env_set_ci env key value else env_set env key value)
      env policy.set
  in
  let env =
    if policy.include_only = [] then env
    else List.filter (fun (key, _) -> matches_any key policy.include_only) env
  in
  let env =
    match thread_id with
    | Some thread_id -> env_set env codex_thread_id_env_var thread_id
    | None -> env
  in
  List.filter (fun (key, _) -> not (is_non_inheritable_env_var key)) env

(* Windows create_env adds PATHEXT default when absent
   (case-insensitive check). *)
let create_env ~windows vars policy thread_id =
  let env = populate_env ~windows vars policy thread_id in
  if windows && not (List.exists (fun (k, _) -> eq_ci k "PATHEXT") env) then
    env @ [ ("PATHEXT", ".COM;.EXE;.BAT;.CMD") ]
  else env

(* set_tool_call_id_env_var: always removes existing
   (case-insensitive on Windows), inserts only when the id
   contains no NUL. *)
let set_tool_call_id_env ~windows env tool_call_id =
  let env =
    if windows then
      List.filter (fun (k, _) -> not (eq_ci k codex_tool_call_id_env_var)) env
    else List.filter (fun (k, _) -> k <> codex_tool_call_id_env_var) env
  in
  match tool_call_id with
  | Some id when not (String.contains id '\000') ->
      env_set env codex_tool_call_id_env_var id
  | _ -> env

(* ---- exec_env.rs injections ---- *)

let inject_session_env ~windows env session_id version =
  let env = env_set env codex_session_id_env_var session_id in
  let env =
    if windows then
      List.filter (fun (k, _) -> not (eq_ci k codex_version_env_var)) env
    else env
  in
  env_set env codex_version_env_var version

(* Permission profile: removed when no active profile;
   runtime value wins over inherited/configured. *)
let inject_permission_profile_env ~windows env profile_id =
  let env =
    if windows then
      List.filter
        (fun (k, _) -> not (eq_ci k codex_permission_profile_env_var))
        env
    else List.filter (fun (k, _) -> k <> codex_permission_profile_env_var) env
  in
  match profile_id with
  | Some id -> env_set env codex_permission_profile_env_var id
  | None -> env

let apply_patch_preserve_line_endings_env_var =
  "CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS"

let inject_apply_patch_env env =
  let env =
    List.filter
      (fun (k, _) -> not (eq_ci k apply_patch_preserve_line_endings_env_var))
      env
  in
  env_set env apply_patch_preserve_line_endings_env_var "1"

(* ---- unified_exec env overlay ---- *)

let unified_exec_env =
  [
    ("NO_COLOR", "1");
    ("TERM", "dumb");
    ("LANG", "C.UTF-8");
    ("LC_CTYPE", "C.UTF-8");
    ("LC_ALL", "C.UTF-8");
    ("COLORTERM", "");
    ("PAGER", "cat");
    ("GIT_PAGER", "cat");
    ("GH_PAGER", "cat");
    ("CODEX_CI", "1");
  ]

(* Applied last over the policy env: these always win,
   including COLORTERM="" (set-but-empty, not removed). *)
let apply_unified_exec_env env =
  List.fold_left (fun env (k, v) -> env_set env k v) env unified_exec_env

let plugin_metrics_output_env_var = "CODEX_PLUGIN_METRICS_OUTPUT"

(* Runtime-owned keys excluded from exec-server policy set
   and appended to excludes. *)
let runtime_env_keys =
  [
    codex_permission_profile_env_var;
    codex_version_env_var;
    apply_patch_preserve_line_endings_env_var;
    plugin_metrics_output_env_var;
  ]

let exec_env_policy_set policy_set =
  List.filter
    (fun (key, _) ->
      (not (List.exists (eq_ci key) runtime_env_keys))
      && not (is_non_inheritable_env_var key))
    policy_set

let exec_env_policy_exclude policy_exclude =
  policy_exclude @ runtime_env_keys

(* env_overlay_for_exec_server: request env entries that
   differ from local policy env, plus the three runtime
   keys unconditionally; non-inheritable never crosses. *)
let env_overlay_for_exec_server request_env local_policy_env =
  List.filter
    (fun (key, value) ->
      (not (is_non_inheritable_env_var key))
      && (List.mem key
            [
              codex_permission_profile_env_var;
              codex_version_env_var;
              apply_patch_preserve_line_endings_env_var;
            ]
          || List.assoc_opt key local_policy_env <> Some value))
    request_env

(* With a shell snapshot and no PATH in policy set, PATH is
   removed from the overlay (snapshot supplies it). *)
let overlay_remove_path_for_snapshot ~has_snapshot ~policy_set_has_path env =
  if has_snapshot && not policy_set_has_path then
    List.filter (fun (key, _) -> key <> "PATH") env
  else env

(* ---- signals ---- *)

(* Unix signal numbers used by spawn/termination paths
   (Linux x86_64). Exit-code mapping is 128+signal. *)
let signal_numbers =
  [
    ("SIGHUP", 1); ("SIGINT", 2); ("SIGQUIT", 3); ("SIGKILL", 9);
    ("SIGTERM", 15); ("SIGCONT", 18); ("SIGSTOP", 19); ("SIGTSTP", 20);
  ]

let signal_number name = List.assoc_opt name signal_numbers
let exit_code_of_signal signal = 128 + signal
let interrupt_byte = "\x03"
