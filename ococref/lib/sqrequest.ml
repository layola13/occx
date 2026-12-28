(* sqrequest: the standalone OCaml/SA request program that
   replaces the Bun fetch host (0.1.13 goal: no Bun/Node needed
   on the system; see AGENTS.md and docs/SQREQUEST.md).

   This module is the integration seam only. It resolves which
   transport engine a provider request runs on and defines the
   wire contract sqrequest must speak; the TLS/HTTP
   implementation lives in the sqrequest program itself
   (bear's ocaml-sci SA work), not here.

   Engine selection, [OPENCODE_TRANSPORT]:
   - [auto] (default): sqrequest when found, else curl. A
     sqrequest failure is final; there is no fallback retry.
   - [sqrequest]: sqrequest only; missing binary is an error
     surfaced through the curl-shaped failure path, never a
     silent curl request (acceptance testing relies on this).
   - [curl]: system curl only.
   Unknown values (including the removed [bun]) behave as
   [auto]. A custom [curl_path] in the request still pins the
   curl engine, as before.

   sqrequest discovery, in order: [$OPENCODE_SQREQUEST],
   a [sqrequest] binary next to the running executable
   (release layout; the GitHub release asset name
   [sqrequest-linux-x64] and other [sqrequest-*] names in
   that directory are accepted too, so downloading both
   assets side by side works without renaming), then PATH.
   "Next to" covers /proc/self/exe, Sys.executable_name and
   argv0 directories, so a renamed binary ([occ]) invoked
   relatively or through PATH still finds its sibling; a
   candidate that lost its executable bit in download is
   chmodded and used, and the missing error lists every
   path searched. On win32 the candidates are the [.exe]
   names ([sqrequest.exe], [sqrequest-windows-x64.exe], ...):
   an extensionless or other-OS sibling never wins over them,
   PATH splits on [;], backslash argv0/env paths resolve
   lexically, a bare [OPENCODE_SQREQUEST=sqrequest] also
   tries [sqrequest.exe], and the fallback directories read
   USERPROFILE/APPDATA/LOCALAPPDATA (see docs/WINDOWS.md).

   Wire contract: sqrequest runs in two modes.
   - Host mode (no arguments): resident, multiplexed.
     OCaml -> sqrequest: one JSON meta line
     [{"id":N,"url":...,"method":...,"headers":{...},
     "body_len":M}] followed by M raw body bytes; a cancel
     frame is [{"id":N,"cancel":true}].
     sqrequest -> OCaml: JSON lines
     [{"id":N,"type":"head","status":S,"statusText":...,
     "headers":{...}}], [{"id":N,"type":"chunk","len":M}]
     followed by M raw bytes, [{"id":N,"type":"end"}], or
     [{"id":N,"type":"error","message":...,"code":...}].
     Demux by id, with per-request bounded queues.
   - One-shot mode ([--curl-compat]): reads one meta line
     (url/method/headers, the shape [fetch_meta] emits) plus
     the raw body on stdin and
     streams a [curl -i]-shaped response (status line,
     headers, blank line, body) on stdout; fetch-level
     failure writes the message to stderr and exits 1.
     [Provider_transport] runs the resident host mode by
     default (OPENCODE_SQREQUEST_HOST=0 disables it) and falls
     back to this one-shot mode pre-head / when the pool is
     full, so the response state machine, timeouts and error
     classification are shared across engines unchanged.
   Secrets never appear in argv in either mode. *)

type mode = Auto | Sqrequest_only | Curl_only

type engine = Sqrequest of string | Curl

let mode_of_string = function
  | Some value -> (
      match String.lowercase_ascii (String.trim value) with
      | "sqrequest" -> Sqrequest_only
      | "curl" -> Curl_only
      | _ -> Auto)
  | None -> Auto

let mode () = mode_of_string (Sys.getenv_opt "OPENCODE_TRANSPORT")

let is_regular_file path =
  try (Unix.stat path).Unix.st_kind = Unix.S_REG
  with Unix.Unix_error _ -> false

let is_win32 os_type = os_type = "Win32"

let has_exe_suffix path =
  let lower = String.lowercase_ascii path in
  String.length lower >= 4
  && String.sub lower (String.length lower - 4) 4 = ".exe"

(* Windows only launches executables with their extension
   (private_executable.ml), and [Unix.access X_OK] there only
   proves existence, so an extensionless sibling (e.g. a
   downloaded Linux binary named [sqrequest]) must not shadow
   [sqrequest.exe] in discovery. *)
let executable path =
  is_regular_file path
  && (not (Platform.is_windows) || has_exe_suffix path)
  &&
  try
    Unix.access path [ Unix.X_OK ];
    true
  with Unix.Unix_error _ -> false

(* Release assets downloaded from GitHub lose the executable
   bit (cloudshell report: [occ] chmodded and running, the
   [sqrequest-linux-x64] next to it still 0644, so discovery
   silently skipped it and reported "not found"). A regular
   candidate file in a trusted discovery location is clearly
   meant to be run, so add the execute bits and retry before
   giving up; the error message names the file and the chmod
   command when even that fails (read-only filesystem, foreign
   owner). *)
let try_make_executable path =
  if executable path then true
  else if not (is_regular_file path) then false
  else
    try
      let perm = (Unix.stat path).Unix.st_perm in
      Unix.chmod path (perm lor 0o111);
      executable path
    with Unix.Unix_error _ -> false

(* PATH splits on [;] on win32 (a [:] split would shred every
   drive letter) and on [:] elsewhere. *)
let path_dirs_for ~os_type = function
  | None -> []
  | Some path ->
      String.split_on_char (if is_win32 os_type then ';' else ':') path
      |> List.map (fun dir -> if dir = "" then "." else dir)

let path_dirs_of path = path_dirs_for ~os_type:Platform.os_type_string path

(* Release asset names users download side by side without
   renaming (WSL report: sqrequest-linux-x64 next to
   opencode-fast-linux-x64 was missed and free models silently
   fell back to curl). *)
(* Host OS first: a download directory may hold several
   platform assets side by side, and picking another OS's
   binary only fails later at spawn. Arch variants of the
   host OS still precede other OSes; the generic
   [sqrequest-*] scan below covers any remaining suffix. *)
(* Host arch first within each OS: an arm64 machine must not
   pick the x64 sibling asset that happens to sit beside it. *)
let candidate_names_for_arch ~arch ~os_type =
  let pair stem suffix =
    if arch = "arm64" then
      [ stem ^ "-arm64" ^ suffix; stem ^ "-x64" ^ suffix ]
    else [ stem ^ "-x64" ^ suffix; stem ^ "-arm64" ^ suffix ]
  in
  let linux = pair "sqrequest-linux" "" in
  let darwin = pair "sqrequest-darwin" "" in
  let windows =
    pair "sqrequest-windows" ".exe"
    @ pair "sqrequest-win32" ".exe"
    @ [ "sqrequest.exe" ]
  in
  let ordered =
    match String.lowercase_ascii os_type with
    | "win32" | "cygwin" -> windows @ linux @ darwin
    | "darwin" -> darwin @ linux @ windows
    | _ -> linux @ darwin @ windows
  in
  "sqrequest" :: ordered

(* Sys.os_type is "Unix" on macOS, so host ordering must key off
   Platform.os, not the raw os_type string. *)
let candidate_names_for ~os_type =
  candidate_names_for_arch ~arch:Platform.arch ~os_type

let candidate_names =
  candidate_names_for
    ~os_type:
      (match Platform.os with
       | Platform.Windows -> "Win32"
       | Platform.Cygwin -> "Cygwin"
       | Platform.Darwin -> "Darwin"
       | Platform.Linux | Platform.Other_unix -> "Unix")

(* Generic [sqrequest-*] fallback accepts platform-suffixed
   binaries only, never sidecar files a release download may
   leave next to them (checksums, notes, archives). *)
let generic_candidate_name_for ~os_type name =
  let lower = String.lowercase_ascii name in
  let ends suffix =
    String.length lower >= String.length suffix
    && String.sub lower
         (String.length lower - String.length suffix)
         (String.length suffix)
       = suffix
  in
  (* Win32 filesystems are case-insensitive and only [.exe]
     names launch, so the generic scan there matches the
     prefix case-insensitively and requires the extension;
     POSIX matching is unchanged. *)
  let prefix = if is_win32 os_type then lower else name in
  String.length name > String.length "sqrequest-"
  && String.sub prefix 0 (String.length "sqrequest-") = "sqrequest-"
  && (not (is_win32 os_type) || has_exe_suffix name)
  && not
       (List.exists ends
          [ ".sha256"; ".txt"; ".md"; ".json"; ".tgz"; ".tar.gz"; ".zip" ])

let generic_candidate_name name =
  generic_candidate_name_for ~os_type:Platform.os_type_string name

let find_in_dir dir =
  match
    List.find_map
      (fun name ->
        let candidate = Filename.concat dir name in
        if executable candidate then Some candidate else None)
      candidate_names
  with
  | Some _ as found -> found
  | None -> (
      (* Any other sqrequest-* executable in the directory. *)
      match Sys.readdir dir with
      | exception Sys_error _ -> None
      | entries ->
          Array.to_list entries |> List.sort String.compare
          |> List.find_map (fun name ->
                 if generic_candidate_name name then
                   let candidate = Filename.concat dir name in
                   if executable candidate then Some candidate else None
                 else None))

let find_nonexec_in_dir dir =
  let nonexec name =
    let candidate = Filename.concat dir name in
    if
      is_regular_file candidate && not (executable candidate)
      (* On win32 a non-[.exe] candidate is not a chmod away
         from running; do not report it as found-but-stuck. *)
      && (not (Platform.is_windows) || has_exe_suffix name)
    then Some candidate
    else None
  in
  match List.find_map nonexec candidate_names with
  | Some _ as found -> found
  | None -> (
      match Sys.readdir dir with
      | exception Sys_error _ -> None
      | entries ->
          Array.to_list entries |> List.sort String.compare
          |> List.find_map (fun name ->
                 if generic_candidate_name name then nonexec name
                 else None))

let find_in_path () =
  path_dirs_of (Sys.getenv_opt "PATH")
  |> List.find_map (fun dir -> find_in_dir dir)

(* --- executable directory resolution --- *)

let collapse_segments parts =
  let rec go acc = function
    | [] -> List.rev acc
    | "" :: rest | "." :: rest -> go acc rest
    | ".." :: rest -> (
        match acc with _ :: acc' -> go acc' rest | [] -> go [] rest)
    | part :: rest -> go (part :: acc) rest
  in
  go [] parts

let normalize_absolute path =
  "/" ^ String.concat "/" (collapse_segments (String.split_on_char '/' path))

(* Win32 lexical path handling, independent of the host
   [Filename] (which only speaks the host separators): drive
   and UNC roots are preserved, both separators split, and
   the result is backslash-joined. *)
let win32_segments path =
  String.split_on_char '\\' path
  |> List.concat_map (String.split_on_char '/')

let win32_join dir name =
  if dir = "" then name
  else
    let last = dir.[String.length dir - 1] in
    if last = '\\' || last = '/' then dir ^ name else dir ^ "\\" ^ name

let normalize_absolute_win32 path =
  let is_sep c = c = '\\' || c = '/' in
  let len = String.length path in
  let prefix, segments =
    if len >= 2 && is_sep path.[0] && is_sep path.[1] then
      match List.filter (fun part -> part <> "") (win32_segments path) with
      | server :: share :: rest ->
          ("\\\\" ^ server ^ "\\" ^ share ^ "\\", rest)
      | _ -> ("\\\\", [])
    else if
      len >= 3
      && ((path.[0] >= 'a' && path.[0] <= 'z')
         || (path.[0] >= 'A' && path.[0] <= 'Z'))
      && path.[1] = ':' && is_sep path.[2]
    then
      (String.make 1 path.[0] ^ ":\\", win32_segments (String.sub path 3 (len - 3)))
    else if len >= 1 && is_sep path.[0] then ("\\", win32_segments path)
    else ("", win32_segments path)
  in
  prefix ^ String.concat "\\" (collapse_segments segments)

let normalize_absolute_for ~os_type path =
  if is_win32 os_type then normalize_absolute_win32 path
  else normalize_absolute path

(* Lexical dirname for a backslash path: [C:\\occ.exe] ->
   [C:\\], [.\\occ.exe] -> [.], [bin\\occ.exe] -> [bin]. *)
let win32_dirname path =
  let is_sep c = c = '\\' || c = '/' in
  let rec trim_end i =
    if i > 0 && is_sep path.[i - 1] then trim_end (i - 1) else i
  in
  let stop = trim_end (String.length path) in
  let rec find_sep i =
    if i < 0 then None
    else if is_sep path.[i] then Some i
    else find_sep (i - 1)
  in
  match find_sep (stop - 1) with
  | None -> "."
  | Some 0 -> "\\"
  | Some i
    when i = 2 && path.[1] = ':' ->
      String.sub path 0 3
  | Some i -> String.sub path 0 i

let strip_deleted_suffix path =
  let suffix = " (deleted)" in
  if
    String.length path > String.length suffix
    && String.sub path
         (String.length path - String.length suffix)
         (String.length suffix)
       = suffix
  then
    String.sub path 0 (String.length path - String.length suffix)
  else path

(* Directory a possibly-relative, possibly bare [name] (argv0
   or Sys.executable_name) resolves to: absolute and slashful
   relative names resolve against [cwd]; a bare name resolves
   through PATH (renamed binary invoked as [occ] from PATH).
   [None] when a bare name is not on PATH. *)
let exe_dir_of ?(os_type = Platform.os_type_string) ~cwd ~path name =
  if name = "" then None
  else if is_win32 os_type then begin
    let has_sep = String.contains name '\\' || String.contains name '/' in
    let len = String.length name in
    let drive_absolute =
      len >= 3 && name.[1] = ':'
      && (name.[2] = '\\' || name.[2] = '/')
    in
    let unc = len >= 2 && name.[0] = '\\' && name.[1] = '\\' in
    if drive_absolute || unc then
      Some (normalize_absolute_win32 (win32_dirname name))
    else if has_sep then
      Some
        (normalize_absolute_win32
           (win32_join cwd (win32_dirname name)))
    else
      (* Bare name: PATH directories split on [;]; the file
         may be present with or without its [.exe]. *)
      path_dirs_for ~os_type path
      |> List.find_map (fun dir ->
             let present candidate =
               is_regular_file (win32_join dir candidate)
             in
             if present name || present (name ^ ".exe") then
               Some
                 (normalize_absolute_win32
                    (if
                       String.length dir >= 3 && dir.[1] = ':'
                       || (String.length dir >= 1 && dir.[0] = '\\')
                     then dir
                     else win32_join cwd dir))
             else None)
  end
  else if not (Filename.is_relative name) then
    Some (normalize_absolute (Filename.dirname name))
  else if String.contains name '/' then
    Some
      (normalize_absolute
         (Filename.dirname (Filename.concat cwd name)))
  else
    path_dirs_of path
    |> List.find_map (fun dir ->
           let candidate = Filename.concat dir name in
           if is_regular_file candidate then
             Some
               (normalize_absolute
                  (if Filename.is_relative dir then
                     Filename.concat cwd dir
                   else dir))
           else None)

(* Every directory that counts as "next to the executable":
   /proc/self/exe (symlink-resolved real binary),
   Sys.executable_name, and argv0 (covers a wrapper/symlink
   named e.g. [occ] with sqrequest next to the link, and
   platforms where executable_name is just argv0). *)
let exe_dirs_of_for ~os_type ~proc_exe ~executable_name ~argv0 ~cwd ~path =
  [
    Option.map strip_deleted_suffix proc_exe;
    Some executable_name;
    Some argv0;
  ]
  |> List.filter_map (function
       | Some name -> exe_dir_of ~os_type ~cwd ~path name
       | None -> None)
  |> List.fold_left
       (fun acc dir -> if List.mem dir acc then acc else acc @ [ dir ])
       []

let exe_dirs_of ~proc_exe ~executable_name ~argv0 ~cwd ~path =
  exe_dirs_of_for ~os_type:Platform.os_type_string ~proc_exe ~executable_name ~argv0
    ~cwd ~path

let search_dirs () =
  let proc_exe =
    try Some (Unix.readlink "/proc/self/exe")
    with Unix.Unix_error _ -> None
  in
  exe_dirs_of ~proc_exe ~executable_name:Sys.executable_name
    ~argv0:(if Array.length Sys.argv > 0 then Sys.argv.(0) else "")
    ~cwd:(Sys.getcwd ()) ~path:(Sys.getenv_opt "PATH")

(* Fallback directories after exe dir and PATH (0.1.148 report:
   free models dead for users who downloaded the release assets
   and ran occ from PATH/a different directory, with
   sqrequest-linux-x64 sitting in the directory they run from
   or a home bin dir that is not on PATH). The downloaded asset
   name is expected to just hit, no renaming, no PATH edit.
   PATH still wins over cwd so a stray binary in a project
   directory never shadows an installed one. *)
let extra_search_dirs_of_for ~os_type ~appdata ~localappdata ~cwd ~home
    ~xdg_config ~xdg_cache =
  let win32 = is_win32 os_type in
  let concat = if win32 then win32_join else Filename.concat in
  let under base parts = List.fold_left concat base parts in
  let home_dirs =
    match home with
    | None | Some "" -> []
    | Some home ->
        [
          under home [ ".opencode"; "bin" ];
          under home [ ".local"; "bin" ];
          under home [ "bin" ];
          under home [ ".cache"; "opencode"; "bin" ];
          under home [ ".config"; "opencode" ];
          home;
        ]
  in
  let xdg_dirs =
    (match xdg_config with
     | Some dir when dir <> "" -> [ concat dir "opencode" ]
     | _ -> [])
    @
    match xdg_cache with
    | Some dir when dir <> "" ->
        [ under dir [ "opencode"; "bin" ] ]
    | _ -> []
  in
  (* Win32 global roots (global_paths.ml): the config dir
     under %APPDATA% and the cache bin under %LOCALAPPDATA%
     are where an installed sqrequest.exe would sit. *)
  let appdata_dirs =
    (match appdata with
     | Some dir when dir <> "" -> [ concat dir "opencode" ]
     | _ -> [])
    @
    match localappdata with
    | Some dir when dir <> "" ->
        [
          under dir [ "opencode"; "cache"; "bin" ];
          under dir [ "opencode"; "bin" ];
          concat dir "opencode";
        ]
    | _ -> []
  in
  (cwd :: home_dirs @ xdg_dirs @ appdata_dirs)
  |> List.map (normalize_absolute_for ~os_type)
  |> List.fold_left
       (fun acc dir -> if List.mem dir acc then acc else acc @ [ dir ])
       []

let extra_search_dirs_of ~cwd ~home ~xdg_config ~xdg_cache =
  extra_search_dirs_of_for ~os_type:Platform.os_type_string ~appdata:None
    ~localappdata:None ~cwd ~home ~xdg_config ~xdg_cache

let extra_search_dirs () =
  let win32 = Platform.is_windows in
  let home =
    if win32 then
      match Sys.getenv_opt "USERPROFILE" with
      | Some value when value <> "" -> Some value
      | _ -> Sys.getenv_opt "HOME"
    else Sys.getenv_opt "HOME"
  in
  extra_search_dirs_of_for ~os_type:Platform.os_type_string ~cwd:(Sys.getcwd ()) ~home
    ~xdg_config:(Sys.getenv_opt "XDG_CONFIG_HOME")
    ~xdg_cache:(Sys.getenv_opt "XDG_CACHE_HOME")
    ~appdata:(if win32 then Sys.getenv_opt "APPDATA" else None)
    ~localappdata:(if win32 then Sys.getenv_opt "LOCALAPPDATA" else None)

let candidates_of dirs =
  List.concat_map
    (fun dir -> List.map (Filename.concat dir) candidate_names)
    dirs

(* Diagnostics from the last [find], for the missing error. *)
let last_searched : string list ref = ref []
let last_path_dirs : string list ref = ref []
let last_nonexecutable : string list ref = ref []

let missing_message_of_for ~os_type ~searched ~path_dirs ~nonexecutable =
  let win32 = is_win32 os_type in
  let base =
    "sqrequest not found: free models need the bundled sqrequest \
     program (the free gateway rejects curl with a free usage \
     limit)."
  in
  let searched_part =
    match searched with
    | [] -> ""
    | _ -> " Searched: " ^ String.concat ", " searched ^ "."
  in
  let path_part =
    match path_dirs with
    | [] -> ""
    | _ ->
        " Also searched PATH directories for sqrequest candidates: "
        ^ String.concat (if win32 then ";" else ":") path_dirs
        ^ "."
  in
  let nonexec_part =
    match nonexecutable with
    | [] -> ""
    | paths ->
        " Found but not executable: "
        ^ String.concat ", " paths
        ^ (if win32 then " (check it is a real .exe for this machine)."
           else " (run chmod +x on it).")
  in
  base ^ searched_part ^ path_part ^ nonexec_part
  ^ (if win32 then
       " Download sqrequest-windows-x64.exe from the same GitHub \
        release and put it next to the opencode executable or \
        in the current directory (keeping that name is fine, \
        no rename needed; sqrequest.exe also works), or set \
        OPENCODE_SQREQUEST=C:\\path\\to\\sqrequest.exe. \
        Set OPENCODE_TRANSPORT=curl to force curl anyway."
     else
       " Download sqrequest-linux-x64 from the same GitHub release \
        and put it next to the opencode executable or in the \
        current directory (keeping that name is fine, no rename \
        or chmod needed), or set \
        OPENCODE_SQREQUEST=/path/to/sqrequest. \
        Set OPENCODE_TRANSPORT=curl to force curl anyway.")

let missing_message_of ~searched ~path_dirs ~nonexecutable =
  missing_message_of_for ~os_type:Platform.os_type_string ~searched ~path_dirs
    ~nonexecutable

let missing_message () =
  let searched =
    if !last_searched <> [] then !last_searched
    else candidates_of (search_dirs ())
  in
  missing_message_of ~searched ~path_dirs:!last_path_dirs
    ~nonexecutable:!last_nonexecutable

(* Discovery memo: resolve() runs on every transport selection
   (5x during TUI startup, then per request path), each time
   stat-ing every candidate in every search dir + PATH. The
   result only changes with OPENCODE_SQREQUEST/PATH/argv0, so
   cache keyed by those; a cached hit is revalidated with one
   executable check, a cached miss is retried (the binary may
   be installed mid-session). *)
let find_cache : (string * string option) option ref = ref None
let find_cache_mutex = Mutex.create ()

let find_uncached () =
  let debug = Debug_log.enabled () in
  let dirs = search_dirs () in
  let extra_dirs =
    List.filter
      (fun dir -> not (List.mem dir dirs))
      (extra_search_dirs ())
  in
  let path_dirs = path_dirs_of (Sys.getenv_opt "PATH") in
  last_searched := candidates_of (dirs @ extra_dirs);
  last_path_dirs := path_dirs;
  last_nonexecutable := [];
  let note_nonexec path =
    if not (List.mem path !last_nonexecutable) then
      last_nonexecutable := !last_nonexecutable @ [ path ]
  in
  let env_path = Sys.getenv_opt "OPENCODE_SQREQUEST" in
  (if debug then
     match env_path with
     | Some path when path <> "" ->
         Debug_log.logf "sqrequest discovery: OPENCODE_SQREQUEST=%s executable=%b"
           path (executable path)
     | _ -> Debug_log.log "sqrequest discovery: OPENCODE_SQREQUEST unset");
  let from_env =
    match env_path with
    | Some path when path <> "" ->
        (* A bare name (OPENCODE_SQREQUEST=sqrequest-linux-x64)
           resolves through PATH like any command name, not
           only against the current directory. *)
        let win32 = Platform.is_windows in
        let resolved =
          if
            String.contains path '/'
            || (win32 && String.contains path '\\')
          then Some path
          else
            (* A bare win32 name also tries its [.exe] form:
               OPENCODE_SQREQUEST=sqrequest finds sqrequest.exe
               on PATH. *)
            let names =
              if win32 && not (has_exe_suffix path) then
                [ path; path ^ ".exe" ]
              else [ path ]
            in
            match
              List.find_map
                (fun dir ->
                  List.find_map
                    (fun name ->
                      let candidate =
                        if win32 then win32_join dir name
                        else Filename.concat dir name
                      in
                      if is_regular_file candidate then Some candidate
                      else None)
                    names)
                path_dirs
            with
            | Some _ as found -> found
            | None ->
                Some
                  (if win32 && not (has_exe_suffix path) then
                     path ^ ".exe"
                   else path)
        in
        (match resolved with
         | Some path
           when executable path || try_make_executable path ->
             Some path
         | Some path ->
             if is_regular_file path then note_nonexec path;
             None
         | None -> None)
    | _ -> None
  in
  match from_env with
  | Some path as found ->
      if debug then
        Debug_log.logf "sqrequest discovery: selected %s (env)" path;
      found
  | None -> (
      (if debug then
         List.iter
           (fun candidate ->
             Debug_log.logf "sqrequest candidate %s exists=%b executable=%b"
               candidate (Sys.file_exists candidate)
               (executable candidate))
           !last_searched);
      let found =
        match List.find_map find_in_dir dirs with
        | Some _ as found -> found
        | None -> (
            match find_in_path () with
            | Some _ as found -> found
            | None -> List.find_map find_in_dir extra_dirs)
      in
      match found with
      | Some path as found ->
          if debug then
            Debug_log.logf "sqrequest discovery: selected %s" path;
          found
      | None -> (
          (* Second pass: a candidate that exists but lost its
             executable bit (downloaded release asset). *)
          let nonexec_candidates =
            List.filter_map find_nonexec_in_dir
              (dirs @ path_dirs @ extra_dirs)
          in
          List.iter note_nonexec nonexec_candidates;
          match
            List.find_opt try_make_executable nonexec_candidates
          with
          | Some path as found ->
              if debug then
                Debug_log.logf
                  "sqrequest discovery: selected %s (chmod +x)" path;
              found
          | None ->
              if debug then
                Debug_log.log
                  "sqrequest discovery: not found (env, exe dir \
                   candidates, PATH all missed)";
              None))

let find () =
  let key =
    String.concat "\000"
      [
        Option.value (Sys.getenv_opt "OPENCODE_SQREQUEST") ~default:"";
        Option.value (Sys.getenv_opt "PATH") ~default:"";
        Sys.argv.(0);
        Sys.getcwd ();
        Option.value (Sys.getenv_opt "HOME") ~default:"";
        Option.value (Sys.getenv_opt "USERPROFILE") ~default:"";
        Option.value (Sys.getenv_opt "APPDATA") ~default:"";
        Option.value (Sys.getenv_opt "LOCALAPPDATA") ~default:"";
      ]
  in
  Mutex.lock find_cache_mutex;
  let cached =
    match !find_cache with
    | Some (cached_key, Some path) when cached_key = key && executable path ->
        Some (Some path)
    | _ -> None
  in
  Mutex.unlock find_cache_mutex;
  match cached with
  | Some found -> found
  | None ->
      let found = find_uncached () in
      Mutex.lock find_cache_mutex;
      find_cache := Some (key, found);
      Mutex.unlock find_cache_mutex;
      found

let last_engine : engine option ref = ref None

let engine_name = function
  | Sqrequest _ -> "sqrequest"
  | Curl -> "curl"

let resolve ~curl_path =
  let engine =
    if curl_path <> "curl" then Curl
    else
      match mode () with
      | Curl_only -> Curl
      | Sqrequest_only -> (
          match find () with
          | Some path -> Sqrequest path
          | None ->
              (* Named but absent: still select sqrequest so the
                 spawn failure is loud, never a silent curl
                 request. *)
              Sqrequest
                (if Platform.is_windows then "sqrequest.exe"
                 else "sqrequest"))
      | Auto -> (
          match find () with Some path -> Sqrequest path | None -> Curl)
  in
  last_engine := Some engine;
  (if Debug_log.enabled () then
     Debug_log.logf "transport selected=%s mode=%s curl_path=%s%s"
       (engine_name engine)
       (match mode () with
        | Auto -> "auto"
        | Sqrequest_only -> "sqrequest"
        | Curl_only -> "curl")
       curl_path
       (match engine with
        | Sqrequest path -> " sqrequest=" ^ path
        | Curl ->
            if curl_path <> "curl" then " reason=custom curl_path pins curl"
            else if mode () = Curl_only then
              " reason=OPENCODE_TRANSPORT=curl"
            else " reason=sqrequest not found, curl fallback"));
  engine

(* --- host-mode frame codec (pure) --- *)

let json_escape value =
  let buf = Buffer.create (String.length value + 8) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    value;
  Buffer.contents buf

let headers_json headers =
  headers
  |> List.filter (fun (_, value) -> value <> "")
  |> List.map (fun (name, value) ->
         Printf.sprintf "\"%s\":\"%s\"" (json_escape name)
           (json_escape value))
  |> String.concat ","

let request_frame_gen ~redirects ~id ~url ~method_ ~headers ~body =
  Printf.sprintf
    "{\"id\":%d,\"url\":\"%s\",\"method\":\"%s\",\"headers\":{%s}%s,\
     \"body_len\":%d}\n%s"
    id (json_escape url) (json_escape method_) (headers_json headers)
    (if redirects = 20 then ""
     else Printf.sprintf ",\"redirects\":%d" redirects)
    (String.length body) body

let request_frame ~id ~url ~method_ ~headers ~body =
  request_frame_gen ~redirects:20 ~id ~url ~method_ ~headers ~body

let cancel_frame ~id = Printf.sprintf "{\"id\":%d,\"cancel\":true}\n" id

type response_frame =
  | Head of { id : int; status : int; headers : (string * string) list }
  | Chunk of { id : int; len : int }
  | End of { id : int }
  | Error_frame of { id : int; message : string; code : string option }

(* Parse one host->OCaml JSON line. Chunk payload bytes follow
   the line on the wire and are read by the caller using [len];
   a per-request queue bound keeps RSS well under the 1G red
   line. *)
let parse_response_frame line =
  match Json.parse line with
  | Ok (Json.Object fields) -> (
      let int_field name =
        match List.assoc_opt name fields with
        | Some (Json.Number n) -> (
            match int_of_string_opt n with Some i -> i | None -> 0)
        | _ -> 0
      in
      let string_field name =
        match List.assoc_opt name fields with
        | Some (Json.String s) -> Some s
        | _ -> None
      in
      let id = int_field "id" in
      match string_field "type" with
      | Some "head" ->
          let headers =
            (* sqrequest emits [[k,v],..] pairs (a header may
               repeat); accept the object form too. *)
            match List.assoc_opt "headers" fields with
            | Some (Json.Array pairs) ->
                List.filter_map
                  (function
                    | Json.Array [ Json.String name; Json.String value ]
                      ->
                        Some (name, value)
                    | _ -> None)
                  pairs
            | Some (Json.Object pairs) ->
                List.filter_map
                  (function
                    | name, Json.String value -> Some (name, value)
                    | _ -> None)
                  pairs
            | _ -> []
          in
          Some (Head { id; status = int_field "status"; headers })
      | Some "chunk" -> Some (Chunk { id; len = int_field "len" })
      | Some "end" -> Some (End { id })
      | Some "error" ->
          Some
            (Error_frame
               {
                 id;
                 message =
                   Option.value (string_field "message") ~default:"";
                 code = string_field "code";
               })
      | _ -> None)
  | _ -> None
