(* Global paths mirror opencode packages/util/src/global.ts and
   global-roots.ts, and the [debug paths] output order.

   The record shape, field order, and override variables
   (OPENCODE_TEST_HOME, OPENCODE_CONFIG_DIR, OPENCODE_DB, the
   XDG variables) are the same on every platform; only the
   default roots move.
   POSIX keeps the XDG layout under [$HOME]. Win32 (native
   Windows, [Sys.os_type = "Win32"]; Cygwin keeps the POSIX
   layout, as its home and paths are POSIX-shaped) resolves
   home from [USERPROFILE] like Node [os.homedir()], config
   under [%APPDATA%] (roaming) and data/cache/state under
   [%LOCALAPPDATA%], joined with backslashes like
   [path.win32.join]. An explicitly set XDG_* variable still
   wins over the APPDATA/LOCALAPPDATA defaults, so a Windows
   user who already has an XDG layout keeps it. *)

type t = {
  home : string;
  data : string;
  cache : string;
  config : string;
  state : string;
  tmp : string;
  bin : string;
  log : string;
  repos : string;
  db : string;
}

let is_win32 os_type = os_type = "Win32"

let join dir name =
  if dir = "" then name
  else if dir.[String.length dir - 1] = '/' then dir ^ name
  else dir ^ "/" ^ name

(* path.win32.join for the appended segment: a root already
   ending in either separator takes the name directly. *)
let join_win32 dir name =
  if dir = "" then name
  else
    let last = dir.[String.length dir - 1] in
    if last = '\\' || last = '/' then dir ^ name else dir ^ "\\" ^ name

let join_for ~win32 dir name =
  if win32 then join_win32 dir name else join dir name

let join_all dir parts = List.fold_left join dir parts

let join_all_for ~win32 dir parts =
  List.fold_left (join_for ~win32) dir parts

(* JavaScript [process.env.X || fallback]: empty string falls back. *)
let env_or env name fallback =
  match env name with Some value when value <> "" -> value | _ -> fallback

(* Node path.resolve(data, filename): an absolute filename wins,
   a relative one resolves against [data], and a relative [data]
   resolves against the cwd; "." and ".." segments collapse.
   OPENCODE_DB uses [??] in the original, so an empty value is
   kept and resolves to the data directory itself. *)
let resolve_path base name =
  let path =
    if String.length name > 0 && name.[0] = '/' then name
    else if String.length base > 0 && base.[0] = '/' then join base name
    else join (join (Sys.getcwd ()) base) name
  in
  let parts = String.split_on_char '/' path in
  let rec go acc = function
    | [] -> List.rev acc
    | "" :: rest | "." :: rest -> go acc rest
    | ".." :: rest -> (
        match acc with _ :: tail -> go tail rest | [] -> go [] rest)
    | part :: rest -> go (part :: acc) rest
  in
  "/" ^ String.concat "/" (go [] parts)

(* path.win32.resolve(data, filename): drive-absolute
   ([C:\...] / [C:/...]) and UNC ([\\server\share\...])
   filenames win, a root-relative filename ([\...]) keeps the
   base drive/share, a drive-relative filename ([C:foo]) joins
   the base when the drive matches and otherwise resolves
   against that drive's root (Node would use the per-drive
   cwd, which this process does not track), and a relative
   filename resolves against [data] (itself against the cwd
   when relative). "." and ".." collapse without escaping the
   drive/share root; the result is backslash-joined. *)
let resolve_path_win32 base name =
  let is_sep c = c = '\\' || c = '/' in
  let is_drive_letter c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  in
  let split_segments path =
    String.split_on_char '\\' path
    |> List.concat_map (String.split_on_char '/')
  in
  (* (root prefix, remaining segments) for an absolute or
     root-relative path, [None] for a relative one. The prefix
     ends in a separator for drive/UNC roots. *)
  let absolute_parts path =
    let len = String.length path in
    if len >= 2 && is_sep path.[0] && is_sep path.[1] then
      match
        List.filter (fun part -> part <> "") (split_segments path)
      with
      | server :: share :: rest -> Some ("\\\\" ^ server ^ "\\" ^ share ^ "\\", rest)
      | _ -> Some ("\\\\", [])
    else if
      len >= 3 && is_drive_letter path.[0] && path.[1] = ':' && is_sep path.[2]
    then
      Some
        ( String.make 1 path.[0] ^ ":\\",
          split_segments (String.sub path 3 (len - 3)) )
    else if len >= 1 && is_sep path.[0] then
      (* Root-relative: keep the base root, resolved below by
         the caller passing [base]'s prefix. *)
      Some ("", split_segments path)
    else None
  in
  let base_prefix, base_segments =
    match absolute_parts base with
    | Some ("", segments) -> ("\\", segments)
    | Some parts -> parts
    | None -> (
        match absolute_parts (Sys.getcwd ()) with
        | Some ("", segments) -> ("\\", segments @ split_segments base)
        | Some (prefix, segments) ->
            (prefix, segments @ split_segments base)
        | None -> ("\\", split_segments base))
  in
  let prefix, segments =
    match absolute_parts name with
    | Some ("", segments) -> (base_prefix, segments)
    | Some parts -> parts
    | None ->
        let len = String.length name in
        if len >= 2 && is_drive_letter name.[0] && name.[1] = ':' then
          let drive = String.make 1 name.[0] in
          let rest = String.sub name 2 (len - 2) in
          if
            String.length base_prefix >= 2
            && String.lowercase_ascii (String.sub base_prefix 0 1)
               = String.lowercase_ascii drive
          then (base_prefix, base_segments @ split_segments rest)
          else (drive ^ ":\\", split_segments rest)
        else (base_prefix, base_segments @ split_segments name)
  in
  let rec go acc = function
    | [] -> List.rev acc
    | "" :: rest | "." :: rest -> go acc rest
    | ".." :: rest -> (
        match acc with _ :: tail -> go tail rest | [] -> go [] rest)
    | part :: rest -> go (part :: acc) rest
  in
  prefix ^ String.concat "\\" (go [] segments)

let resolve_path_for ~win32 base name =
  if win32 then resolve_path_win32 base name else resolve_path base name

let database_path_for ~win32 env data =
  let filename =
    match env "OPENCODE_DB" with Some value -> value | None -> "opencode.db"
  in
  if filename = ":memory:" then filename
  else resolve_path_for ~win32 data filename

let database_path env data = database_path_for ~win32:false env data

(* os.homedir(): $HOME when set and non-empty, else the passwd
   entry for the current uid. On win32 Node reads USERPROFILE,
   then HOMEDRIVE+HOMEPATH; HOME is kept as a last env fallback
   (git-bash style shells set it) and the passwd lookup is
   skipped, as there is no uid entry to consult. *)
let os_home_for ~win32 env =
  if win32 then
    match env "USERPROFILE" with
    | Some value when value <> "" -> value
    | _ -> (
        match (env "HOMEDRIVE", env "HOMEPATH") with
        | Some drive, Some path when drive <> "" && path <> "" ->
            drive ^ path
        | _ -> (
            match env "HOME" with
            | Some value when value <> "" -> value
            | _ -> ""))
  else
    match env "HOME" with
    | Some value when value <> "" -> value
    | _ -> (
        try (Unix.getpwuid (Unix.getuid ())).Unix.pw_dir
        with Not_found | Unix.Unix_error _ -> "")

let os_home env = os_home_for ~win32:(is_win32 Sys.os_type) env

let mkdir_p dir =
  let rec go path =
    if path = "" || path = "/" || path = "." then ()
    else if Sys.file_exists path then ()
    else begin
      let parent = Filename.dirname path in
      (* A drive/UNC root is its own parent on win32. *)
      if parent <> path then go parent;
      try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
    end
  in
  go dir

(* Global.acquire in the original creates every global directory
   before any command runs (even --help/--version). *)
let ensure_directories paths =
  List.iter mkdir_p
    [ paths.data; paths.config; paths.state; paths.log; paths.bin;
      paths.repos; paths.tmp ]

let of_env_for ~os_type env =
  let win32 = is_win32 os_type in
  let os_home = os_home_for ~win32 env in
  (* OPENCODE_TEST_HOME only overrides the reported home
     (global.ts Path.home); the roots still resolve from
     os.homedir(). *)
  let home =
    match env "OPENCODE_TEST_HOME" with Some value -> value | None -> os_home
  in
  let root_home = os_home in
  let data, cache, config_root, state, tmp =
    if win32 then begin
      (* %APPDATA% is the roaming root (config), %LOCALAPPDATA%
         the local root (data, with cache/state nested under
         the app directory so the three do not collide).
         Defaults follow the standard profile layout when the
         variables are unset. *)
      let roaming =
        env_or env "APPDATA"
          (join_all_for ~win32 root_home [ "AppData"; "Roaming" ])
      in
      let local =
        env_or env "LOCALAPPDATA"
          (join_all_for ~win32 root_home [ "AppData"; "Local" ])
      in
      let data =
        join_for ~win32
          (env_or env "XDG_DATA_HOME" local)
          "opencode"
      in
      let cache =
        match env "XDG_CACHE_HOME" with
        | Some value when value <> "" -> join_for ~win32 value "opencode"
        | _ -> join_all_for ~win32 local [ "opencode"; "cache" ]
      in
      let config_root =
        join_for ~win32
          (env_or env "XDG_CONFIG_HOME" roaming)
          "opencode"
      in
      let state =
        match env "XDG_STATE_HOME" with
        | Some value when value <> "" -> join_for ~win32 value "opencode"
        | _ -> join_all_for ~win32 local [ "opencode"; "state" ]
      in
      (* os.tmpdir() on win32: TMP, then TEMP. TMPDIR is kept
         after them so an explicit POSIX-style override still
         works, ahead of the profile Temp default. *)
      let tmp_base =
        env_or env "TMP"
          (env_or env "TEMP"
             (env_or env "TMPDIR" (join_for ~win32 local "Temp")))
      in
      (data, cache, config_root, state, join_for ~win32 tmp_base "opencode")
    end
    else begin
      let data =
        join
          (env_or env "XDG_DATA_HOME"
             (join_all root_home [ ".local"; "share" ]))
          "opencode"
      in
      let cache =
        join (env_or env "XDG_CACHE_HOME" (join root_home ".cache"))
          "opencode"
      in
      let config_root =
        join (env_or env "XDG_CONFIG_HOME" (join root_home ".config"))
          "opencode"
      in
      let state =
        join
          (env_or env "XDG_STATE_HOME"
             (join_all root_home [ ".local"; "state" ]))
          "opencode"
      in
      let tmp = join (env_or env "TMPDIR" "/tmp") "opencode" in
      (data, cache, config_root, state, tmp)
    end
  in
  (* cli/index.ts passes OPENCODE_CONFIG_DIR only when truthy,
     so an empty value falls back to the config root. *)
  let config =
    match env "OPENCODE_CONFIG_DIR" with
    | Some value when value <> "" -> value
    | _ -> config_root
  in
  {
    home;
    data;
    cache;
    config;
    state;
    tmp;
    bin = join_for ~win32 cache "bin";
    log = join_for ~win32 data "log";
    repos = join_for ~win32 data "repos";
    db = database_path_for ~win32 env data;
  }

let of_env env = of_env_for ~os_type:Sys.os_type env

let current () = of_env Sys.getenv_opt

(* Same order as [opencode debug paths]. *)
let entries paths =
  [
    ("home", paths.home);
    ("data", paths.data);
    ("cache", paths.cache);
    ("config", paths.config);
    ("state", paths.state);
    ("tmp", paths.tmp);
    ("bin", paths.bin);
    ("log", paths.log);
    ("repos", paths.repos);
    ("db", paths.db);
  ]

let names =
  [ "db"; "home"; "data"; "config"; "cache"; "state"; "tmp"; "bin"; "log";
    "repos" ]

let get paths name = List.assoc_opt name (entries paths)

(* global.ts acquire: data/config/state/log/bin/repos/tmp are
   created recursively on every CLI start (even --help). *)
let ensure_dirs paths =
  let rec mkdir_p dir =
    if dir <> "" && dir <> "." && dir <> "/" then begin
      if not (Sys.file_exists dir) then begin
        let parent = Filename.dirname dir in
        if parent <> dir then mkdir_p parent;
        try Unix.mkdir dir 0o755
        with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
      end
    end
  in
  List.iter
    (fun dir -> try mkdir_p dir with _ -> ())
    [ paths.data; paths.config; paths.state; paths.log; paths.bin;
      paths.repos; paths.tmp ]
