(* Sandbox policy types.

   Upstream: codex-rs/protocol/src/protocol.rs (NetworkAccess,
   SandboxPolicy, WritableRoot and their impls) and
   codex-rs/protocol/src/permissions.rs
   (PROTECTED_METADATA_PATH_NAMES,
   default_read_only_subpaths_for_writable_root, is_git_pointer_file /
   resolve_gitdir_from_file helpers).
   Baseline: openai/codex HEAD 52baeae.

   Serde shapes are transcribed as [to_string]/[of_string] for the
   kebab-case tag values; full JSON (de)serialization of the tagged
   enum belongs to the protocol line (OCCX-007/008), not here. *)

(* ---- path helpers (AbsolutePathBuf is a plain absolute string) ---- *)

let is_absolute path = String.length path > 0 && path.[0] = '/'

(* Rust Path::join: an absolute [name] replaces [root] entirely,
   and joining onto the empty path yields [name] unchanged (no
   leading slash is invented). *)
let join root name =
  if is_absolute name then name
  else if root = "" then name
  else if root = "/" then "/" ^ name
  else if root.[String.length root - 1] = '/' then root ^ name
  else root ^ "/" ^ name

(* Rust Path::components normalization: repeated separators are
   dropped, "." components are dropped except a leading CurDir of a
   relative path, and ".." stays a literal ParentDir component
   (starts_with never resolves it).  Returns (is_absolute,
   components) with the root represented by the flag, not a
   component. *)
let path_components path =
  let absolute = is_absolute path in
  let parts =
    String.split_on_char '/' path
    |> List.filter (fun part -> part <> "" && part <> ".")
  in
  let parts =
    if (not absolute)
       && (path = "." || path = "./"
           || (String.length path > 2 && String.sub path 0 2 = "./"))
    then "." :: parts
    else parts
  in
  (absolute, parts)

(* Path::starts_with component semantics: "/a/b" starts with "/a",
   "/ab" does not start with "/a", "/a" starts with "/a/" and with
   "/a/./", and "/a/../b" starts with "/a" (ParentDir is literal). *)
let path_starts_with path prefix =
  let path_abs, path_parts = path_components path in
  let prefix_abs, prefix_parts = path_components prefix in
  path_abs = prefix_abs
  &&
  let rec go parts prefix =
    match (parts, prefix) with
    | _, [] -> true
    | [], _ :: _ -> false
    | part :: parts, pre :: prefix -> part = pre && go parts prefix
  in
  go path_parts prefix_parts

(* Rust Path equality is component equality: "/a/b/" = "/a//b" =
   "/a/./b", but "/a/../a/b" <> "/a/b". *)
let path_equal a b = path_components a = path_components b

(* dirs::home_dir on Unix: $HOME when non-empty, else the passwd
   entry for the real uid. *)
let home_directory () =
  match Sys.getenv_opt "HOME" with
  | Some home when home <> "" -> Some home
  | _ -> (
      try Some (Unix.getpwuid (Unix.getuid ())).Unix.pw_dir
      with _ -> None)

(* AbsolutePathBuf::maybe_expand_home_directory: only "~" alone or
   "~/..." expand (the rest has all leading '/' stripped before the
   join); "~user" and a missing home leave the path untouched. *)
let maybe_expand_home_directory ?home path =
  let home = match home with Some _ as h -> h | None -> home_directory () in
  match home with
  | None -> path
  | Some home ->
      if path = "~" then home
      else if String.length path > 1 && path.[0] = '~' && path.[1] = '/'
      then begin
        let rest = String.sub path 2 (String.length path - 2) in
        let rec strip i =
          if i < String.length rest && rest.[i] = '/' then strip (i + 1)
          else String.sub rest i (String.length rest - i)
        in
        join home (strip 0)
      end
      else path

(* absolutize.rs normalize_path over an already-joined path:
   CurDir dropped, ParentDir pops the last component (popping the
   root or an empty relative stack is a no-op, so ".." above the
   base is silently dropped -- upstream behaviour, kept), and an
   empty result becomes ".". *)
let absolutize_normalize path =
  let absolute, parts = path_components path in
  let stack =
    List.fold_left
      (fun stack part ->
        match part with
        | "." -> stack
        | ".." -> ( match stack with [] -> [] | _ :: rest -> rest)
        | part -> part :: stack)
      [] parts
    |> List.rev
  in
  match (absolute, stack) with
  | true, [] -> "/"
  | true, _ -> "/" ^ String.concat "/" stack
  | false, [] -> "."
  | false, _ -> String.concat "/" stack

(* absolutize_from: an absolute path replaces the base, a relative
   path is joined onto it, then normalized as above. *)
let absolutize_from path base =
  if is_absolute path then absolutize_normalize path
  else absolutize_normalize (join base path)

(* AbsolutePathBuf::from_absolute_path: despite the name it does
   not require an absolute path -- after home expansion a relative
   path resolves against the process current directory (and only
   fails when that directory cannot be read).  A relative TMPDIR
   or cwd therefore becomes a writable root under the process cwd
   upstream; that allowance is kept, not tightened. *)
let absolute_path_buf_from_absolute_path ?home ?process_cwd path =
  let expanded = maybe_expand_home_directory ?home path in
  if is_absolute expanded then Some (absolutize_normalize expanded)
  else
    let cwd =
      match process_cwd with
      | Some _ as c -> c
      | None -> ( try Some (Unix.getcwd ()) with _ -> None)
    in
    match cwd with
    | None -> None
    | Some cwd -> Some (absolutize_from expanded cwd)

(* AbsolutePathBuf::from_absolute_path_checked: home expansion
   first, then a still-relative path is an InvalidInput error with
   upstream wording. *)
let absolute_path_buf_from_absolute_path_checked ?home path =
  let expanded = maybe_expand_home_directory ?home path in
  if not (is_absolute expanded) then
    Error (Printf.sprintf "path is not absolute: %s" path)
  else Ok (absolutize_from expanded "/")

(* AbsolutePathBuf::resolve_path_against_base. *)
let absolute_path_buf_resolve_against_base ?home path base =
  absolutize_from (maybe_expand_home_directory ?home path) base

let path_exists path = try ignore (Unix.stat path); true with _ -> false

let is_dir path =
  try (Unix.stat path).Unix.st_kind = Unix.S_DIR with _ -> false

let is_file path =
  try (Unix.stat path).Unix.st_kind = Unix.S_REG with _ -> false

(* ---- NetworkAccess (protocol.rs) ---- *)

type network_access = Restricted | Enabled

let network_access_to_string = function
  | Restricted -> "restricted"
  | Enabled -> "enabled"

let network_access_of_string = function
  | "restricted" -> Some Restricted
  | "enabled" -> Some Enabled
  | _ -> None

let network_access_is_enabled = function Enabled -> true | Restricted -> false

(* ---- protected metadata (permissions.rs) ---- *)

let protected_metadata_git_path_name = ".git"
let protected_metadata_agents_path_name = ".agents"
let protected_metadata_codex_path_name = ".codex"
let protected_metadata_aws_path_name = ".aws"

let protected_metadata_path_names =
  [ protected_metadata_git_path_name;
    protected_metadata_agents_path_name;
    protected_metadata_codex_path_name;
    protected_metadata_aws_path_name ]

let is_protected_metadata_name name =
  List.mem name protected_metadata_path_names

(* permissions.rs is_git_pointer_file: a regular file named .git,
   regardless of contents (content shape is read_gitdir_pointer's
   job, and a malformed pointer resolves to None there). *)
let basename path =
  match String.rindex_opt path '/' with
  | Some i -> String.sub path (i + 1) (String.length path - i - 1)
  | None -> path

let is_git_pointer_file path =
  is_file path && basename path = protected_metadata_git_path_name

let read_whole_file path =
  try
    let ic = open_in_bin path in
    let contents =
      try really_input_string ic (in_channel_length ic) with _ -> ""
    in
    close_in ic;
    Some contents
  with _ -> None

(* Rust str::trim (Unicode White_Space) for the ASCII whitespace
   spellings a gitdir pointer can carry; String.trim covers the
   same set on this side. *)
let trim s = String.trim s

(* AbsolutePathBuf::from_absolute_path absolutize step: lexical
   normalization of an absolute path (. dropped, .. pops, empty
   components dropped, .. at the root stays at the root). *)
let normalize_absolute_path path =
  let parts =
    String.split_on_char '/' path
    |> List.fold_left
         (fun acc part ->
           match part with
           | "" | "." -> acc
           | ".." -> ( match acc with [] -> [] | _ :: rest -> rest)
           | part -> part :: acc)
         []
    |> List.rev
  in
  "/" ^ String.concat "/" parts

(* permissions.rs read_gitdir_pointer + resolve_gitdir_from_file:
   the whole contents are trimmed, split at the first ':' with a
   trimmed "gitdir" prefix, the raw target is trimmed and joined
   onto the .git file's parent (an absolute target replaces the
   parent), absolutized, and must exist -- a dangling pointer
   protects only the .git file itself, never a synthetic mask at
   the missing target. *)
let gitdir_from_pointer_file path =
  match read_whole_file path with
  | None -> None
  | Some contents -> (
      let trimmed = trim contents in
      match String.index_opt trimmed ':' with
      | Some i when trim (String.sub trimmed 0 i) = "gitdir" -> (
          let raw =
            trim
              (String.sub trimmed (i + 1) (String.length trimmed - i - 1))
          in
          if raw = "" then None
          else
            let dir =
              match String.rindex_opt path '/' with
              | Some 0 -> Some "/"
              | Some i -> Some (String.sub path 0 i)
              | None -> None
            in
            match dir with
            | None -> None
            | Some dir ->
                let target =
                  if is_absolute raw then raw else join dir raw
                in
                let target = normalize_absolute_path target in
                if path_exists target then Some target else None)
      | _ -> None)

let resolve_gitdir_from_file path = gitdir_from_pointer_file path

let dedup_paths paths =
  let rec go seen = function
    | [] -> List.rev seen
    | p :: rest -> if List.mem p seen then go seen rest else go (p :: seen) rest
  in
  go [] paths

(* permissions.rs::default_read_only_subpaths_for_writable_root *)
let default_read_only_subpaths_for_writable_root ~writable_root
    ~protect_missing_dot_codex =
  let subpaths = ref [] in
  let push p = subpaths := !subpaths @ [ p ] in
  let top_level_git = join writable_root protected_metadata_git_path_name in
  let top_level_git_is_file = is_file top_level_git in
  let top_level_git_is_dir = is_dir top_level_git in
  let should_protect_top_level = top_level_git_is_dir || top_level_git_is_file in
  if should_protect_top_level then begin
    if top_level_git_is_file && is_git_pointer_file top_level_git then
      (match resolve_gitdir_from_file top_level_git with
       | Some gitdir -> push gitdir
       | None -> ());
    push top_level_git
  end;
  let top_level_agents =
    join writable_root protected_metadata_agents_path_name
  in
  if is_dir top_level_agents then push top_level_agents;
  (* Keep top-level project metadata under .codex read-only to the agent
     by default. For the workspace root itself, protect it even before
     the directory exists so first-time creation still goes through the
     protected-path approval flow. *)
  let top_level_codex = join writable_root protected_metadata_codex_path_name in
  if protect_missing_dot_codex || is_dir top_level_codex then
    push top_level_codex;
  (* AWS profiles can select credential helpers that the application
     executes. *)
  let top_level_aws = join writable_root protected_metadata_aws_path_name in
  if is_dir top_level_aws then push top_level_aws;
  dedup_paths !subpaths

(* ---- WritableRoot (protocol.rs) ---- *)

type writable_root = {
  root : string;
  (* By construction, these subpaths are all under [root]. *)
  read_only_subpaths : string list;
  (* Entries protected from replacement in their physical and
     root-local spellings. *)
  protected_entries : string list;
  (* Workspace metadata path names that must not be created or
     replaced under [root] unless the policy grants an explicit write
     rule for that metadata path. *)
  protected_metadata_names : string list;
}

(* WritableRoot::path_contains_protected_metadata_name: the first
   component of the path relative to the root; the root itself has
   no first component and is never metadata-protected. *)
let writable_root_path_contains_protected_metadata_name wr path =
  if not (path_starts_with path wr.root) then false
  else
    let _, root_parts = path_components wr.root in
    let _, path_parts = path_components path in
    let rec drop n parts =
      if n = 0 then parts
      else match parts with [] -> [] | _ :: rest -> drop (n - 1) rest
    in
    match drop (List.length root_parts) path_parts with
    | [] -> false
    | first :: _ -> List.mem first wr.protected_metadata_names

let writable_root_is_path_writable wr path =
  if not (path_starts_with path wr.root) then false
  else if
    List.exists (fun sub -> path_starts_with path sub) wr.read_only_subpaths
  then false
  else if List.exists (path_equal path) wr.protected_entries then false
  else not (writable_root_path_contains_protected_metadata_name wr path)

(* ---- SandboxPolicy (protocol.rs) ---- *)

type sandbox_policy =
  (* No restrictions whatsoever. Use with caution.
     serde rename: "danger-full-access" *)
  | Danger_full_access
  (* Read-only access configuration. serde rename: "read-only".
     [network_access]: when true, outbound network access is allowed.
     false by default. *)
  | Read_only of { network_access : bool }
  (* The process is already in an external sandbox. Allows full disk
     access while honoring the provided network setting.
     serde rename: "external-sandbox" *)
  | External_sandbox of { network_access : network_access }
  (* Same as ReadOnly but additionally grants write access to the
     current working directory ("workspace").
     serde rename: "workspace-write" *)
  | Workspace_write of {
      (* Additional folders (beyond cwd and possibly TMPDIR) that
         should be writable from within the sandbox. *)
      writable_roots : string list;
      (* When true, outbound network access is allowed. false by
         default. *)
      network_access : bool;
      (* When true, will NOT include the per-user TMPDIR environment
         variable among the default writable roots. Defaults to
         false. *)
      exclude_tmpdir_env_var : bool;
      (* When true, will NOT include /tmp among the default writable
         roots on UNIX. Defaults to false. *)
      exclude_slash_tmp : bool;
    }

let sandbox_policy_to_string = function
  | Danger_full_access -> "danger-full-access"
  | Read_only _ -> "read-only"
  | External_sandbox _ -> "external-sandbox"
  | Workspace_write _ -> "workspace-write"

(* Returns a policy with read-only disk access and no network. *)
let new_read_only_policy = Read_only { network_access = false }

(* Returns a policy that can read the entire disk, but can only write
   to the current working directory and the per-user tmp dir on macOS.
   It does not allow network access. *)
let new_workspace_write_policy =
  Workspace_write
    { writable_roots = [];
      network_access = false;
      exclude_tmpdir_env_var = false;
      exclude_slash_tmp = false }

let has_full_disk_read_access _policy = true

let has_full_disk_write_access = function
  | Danger_full_access -> true
  | External_sandbox _ -> true
  | Read_only _ -> false
  | Workspace_write _ -> false

let has_full_network_access = function
  | Danger_full_access -> true
  | External_sandbox { network_access } ->
      network_access_is_enabled network_access
  | Read_only { network_access } -> network_access
  | Workspace_write { network_access; _ } -> network_access

(* FileSystemSandboxKind (permissions.rs), the shape the unmatched
   command heuristics and the bwrap planner branch on. *)
type file_system_sandbox_kind =
  | Unrestricted
  | External_sandbox_kind
  | Restricted

let file_system_sandbox_kind = function
  | Danger_full_access -> Unrestricted
  | External_sandbox _ -> External_sandbox_kind
  | Read_only _ | Workspace_write _ -> Restricted

(* SandboxPolicy::get_writable_roots_with_cwd. [tmpdir] is injectable
   for tests; the default reads $TMPDIR like upstream.  cwd and
   TMPDIR go through AbsolutePathBuf::from_absolute_path, so a
   relative or "~"-spelled value resolves (process cwd / home)
   instead of being dropped, and "." / ".." / trailing-slash
   spellings normalize; only an unreadable process cwd skips the
   entry, matching upstream's error!-and-skip behaviour.  Explicit
   roots are AbsolutePathBuf values upstream, so they carry the
   same normalization. *)
let get_writable_roots_with_cwd ?tmpdir ?home ?process_cwd policy ~cwd =
  match policy with
  | Danger_full_access | External_sandbox _ | Read_only _ -> []
  | Workspace_write
      { writable_roots; exclude_tmpdir_env_var; exclude_slash_tmp; _ } ->
      let absolutize path =
        absolute_path_buf_from_absolute_path ?home ?process_cwd path
      in
      (* Start from explicitly configured writable roots. *)
      let roots =
        ref
          (List.map
             (fun root ->
               match absolutize root with Some root -> root | None -> root)
             writable_roots)
      in
      (* Always include defaults: cwd, /tmp (if present on Unix), and
         the per-user TMPDIR unless explicitly excluded. *)
      let cwd_root = absolutize cwd in
      (match cwd_root with
       | Some cwd -> roots := !roots @ [ cwd ]
       | None -> ());
      if not exclude_slash_tmp then begin
        if is_dir "/tmp" then roots := !roots @ [ "/tmp" ]
      end;
      let tmpdir =
        match tmpdir with
        | Some t -> t
        | None -> ( try Some (Sys.getenv "TMPDIR") with Not_found -> None )
      in
      (if not exclude_tmpdir_env_var then
         match tmpdir with
         | Some t when t <> "" -> (
             match absolutize t with
             | Some t -> roots := !roots @ [ t ]
             | None -> ())
         | _ -> ());
      List.map
        (fun writable_root ->
          let protect_missing_dot_codex =
            match cwd_root with Some c -> c = writable_root | None -> false
          in
          { root = writable_root;
            read_only_subpaths =
              default_read_only_subpaths_for_writable_root ~writable_root
                ~protect_missing_dot_codex;
            protected_metadata_names = [];
            protected_entries = [] })
        !roots
