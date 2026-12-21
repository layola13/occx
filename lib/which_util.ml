(* util/which.ts (read as plain text): PATH search with the global
   bin directory appended, Windows Path/PathExt casing fallbacks and
   PATHEXT extensions, and the Microsoft Store app-execution-alias
   fallback (WindowsApps\pwsh.exe is a reparse point whose stat
   rejects with EACCES, so a plain stat-based search skips the
   Store PowerShell 7; the original checks lstat-is-symlink). *)

let is_windows = Sys.os_type = "Win32"

(* Pure shape of which.ts isAppExecutionAlias, testable on Linux. *)
let app_execution_alias_kind ~os_type kind =
  os_type = "Win32" && kind = Unix.S_LNK

let is_app_execution_alias file =
  is_windows
  &&
  try
    app_execution_alias_kind ~os_type:Sys.os_type
      (Unix.lstat file).Unix.st_kind
  with Unix.Unix_error _ -> false

let is_executable path =
  try
    let stat = Unix.stat path in
    stat.Unix.st_kind = Unix.S_REG
    && (is_windows
        ||
        (Unix.access path [ Unix.X_OK ];
         true))
  with Unix.Unix_error _ -> is_app_execution_alias path

let which ?env ?bin cmd =
  let getenv name =
    match env with
    | Some env -> List.assoc_opt name env
    | None -> Sys.getenv_opt name
  in
  let base =
    match getenv "PATH" with
    | Some path -> path
    | None -> (
        match getenv "Path" with
        | Some path -> path
        | None -> (
            match Sys.getenv_opt "PATH" with
            | Some path -> path
            | None -> Option.value (Sys.getenv_opt "Path") ~default:""))
  in
  let separator = if is_windows then ';' else ':' in
  let directories =
    String.split_on_char separator base
    @ (match bin with Some bin when bin <> "" -> [ bin ] | _ -> [])
    (* Bundled dependencies (sqlite3.exe/zstd.exe) ship next to
       opencode-fast.exe in the Windows zip; CreateProcess also
       searches the executable directory, so discovery must too
       or the deps gate reports them missing on a clean machine. *)
    @
    if is_windows then [ Filename.dirname Sys.executable_name ] else []
  in
  let extensions =
    if not is_windows then [ "" ]
    else
      let pathext =
        match getenv "PATHEXT" with
        | Some value when value <> "" -> value
        | _ -> ".COM;.EXE;.BAT;.CMD"
      in
      "" :: (String.split_on_char ';' pathext
             |> List.map String.lowercase_ascii)
  in
  let has_separator =
    String.contains cmd '/' || (is_windows && String.contains cmd '\\')
  in
  if has_separator then
    extensions
    |> List.find_map (fun ext ->
           let candidate = cmd ^ ext in
           if is_executable candidate then Some candidate else None)
  else
    directories
    |> List.find_map (fun directory ->
           let directory = if directory = "" then "." else directory in
           extensions
           |> List.find_map (fun ext ->
                  let candidate =
                    Filename.concat directory (cmd ^ ext)
                  in
                  if is_executable candidate then Some candidate
                  else None))
