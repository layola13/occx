(* Completeness deepening round 5 (sandbox): permission-profile
   resolution bodies (2026-12-24). Census at 48f98f51 vs upstream
   52baeae: 245 plan bodies deepened (remaining plan-only 0);
   network-proxy/launch fn names all in executable modules. The
   exact-name residual was protocol permissions.rs (44) +
   permissions/{target,path_access,enforcement,deny_read_validator,
   local_aliases,protected_targets} (18) = 62 bodies, previously
   only renamed projections. Transcribed 1:1 under upstream names
   here and in Codex_permission_profile_target_semantics, upstream
   order where observable. Host effects enter via [host_probe] at
   the upstream call boundary; [local_probe] is real Linux.
   macOS/Windows arms are decision tables, not claimed executed
   (platform_verified = false). ococ reuse: none (no profile
   algebra in ococ). *)

module L = Codex_sandbox_launch
module P = Codex_permission_profile
module I = Codex_sandbox_integrity
module SP = Codex_sandbox_policy

let platform_verified = false

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with suffix s =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
    go 0

let trim s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec lo i = if i < n && is_ws s.[i] then lo (i + 1) else i in
  let rec hi i = if i > 0 && is_ws s.[i - 1] then hi (i - 1) else i in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

let split_on c s =
  let rec go acc start i =
    if i = String.length s then List.rev (String.sub s start (i - start) :: acc)
    else if s.[i] = c then
      go (String.sub s start (i - start) :: acc) (i + 1) (i + 1)
    else go acc start (i + 1)
  in
  go [] 0 0

let dedup_preserving_order xs =
  List.fold_left
    (fun acc x -> if List.mem x acc then acc else acc @ [ x ])
    [] xs

type access = I.file_system_access_mode (* Deny | Read | Write *)

let can_read = I.access_can_read
let can_write = I.access_can_write

(* Derived Ord upstream (permissions.rs enum order Read, Write,
   Deny): Read < Write < Deny.  Round 65 corrected the earlier
   Deny < Read < Write rank, which let a same-target write
   override a deny in has_same_target_write_override. *)
let access_rank = function I.Read -> 0 | I.Write -> 1 | I.Deny -> 2

type convention = L.path_convention (* Posix | Windows *)

let is_drive_letter c =
  (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')

(* PathUri::infer_path_convention over the native spelling. *)
let infer_path_convention path =
  if starts_with "/" path then Some L.Posix
  else if
    String.length path >= 3
    && is_drive_letter path.[0]
    && path.[1] = ':'
    && (path.[2] = '/' || path.[2] = '\\')
  then Some L.Windows
  else if starts_with "\\\\" path then Some L.Windows
  else None

let path_segments convention path =
  let sep c =
    c = '/' || (convention = L.Windows && c = '\\')
  in
  let rec go acc start i =
    if i = String.length path then
      List.rev (String.sub path start (i - start) :: acc)
    else if sep path.[i] then
      go (String.sub path start (i - start) :: acc) (i + 1) (i + 1)
    else go acc start (i + 1)
  in
  go [] 0 0 |> List.filter (fun seg -> seg <> "")

(* lexical_depth: None for opaque/relative spellings. *)
let lexical_depth path =
  match infer_path_convention path with
  | None -> None
  | Some L.Posix -> Some (List.length (path_segments L.Posix path))
  | Some L.Windows ->
      let segs = path_segments L.Windows path in
      (* drive/UNC root segment is depth 0 *)
      Some (max 0 (List.length segs - 1))

let parent_path path =
  match infer_path_convention path with
  | None -> None
  | Some convention ->
      let segs = path_segments convention path in
      (match List.rev segs with
       | [] -> None
       | [ _ ] when convention = L.Posix -> Some "/"
       | [ drive ] when convention = L.Windows ->
           if String.length drive = 2 && drive.[1] = ':' then None
           else Some ("\\\\" ^ drive)
       | _ :: rest ->
           let body = String.concat "/" (List.rev rest) in
           Some
             (match convention with
              | L.Posix -> "/" ^ body
              | L.Windows -> body))

let basename path =
  match infer_path_convention path with
  | None -> None
  | Some convention -> (
      match List.rev (path_segments convention path) with
      | [] -> None
      | seg :: _ -> Some seg)

let rec ancestors path =
  match parent_path path with
  | None -> [ path ]
  | Some parent -> path :: ancestors parent

(* PathUri::starts_with: segment-wise, convention must agree. *)
let path_starts_with path base =
  match (infer_path_convention path, infer_path_convention base) with
  | Some c1, Some c2 when c1 = c2 ->
      let ps = path_segments c1 path and bs = path_segments c1 base in
      let rec go ps bs =
        match (ps, bs) with
        | _, [] -> true
        | [], _ :: _ -> false
        | p :: ps', b :: bs' ->
            let eq =
              if c1 = L.Windows then
                String.lowercase_ascii p = String.lowercase_ascii b
              else p = b
            in
            eq && go ps' bs'
      in
      go ps bs
  | _ -> false

let strip_prefix_path path base =
  if not (path_starts_with path base) then None
  else
    match infer_path_convention path with
    | None -> None
    | Some convention ->
        let ps = path_segments convention path in
        let bs = path_segments convention base in
        let rec drop n xs =
          if n = 0 then xs
          else match xs with [] -> [] | _ :: t -> drop (n - 1) t
        in
        Some (String.concat "/" (drop (List.length bs) ps))

(* Lexical join: AbsolutePathBuf::join resolves "." and ".."
   lexically; an absolute suffix replaces (Path::join). *)
let join_path base suffix =
  if suffix = "" then base
  else if starts_with "/" suffix && infer_path_convention base = Some L.Posix
  then suffix
  else
    let convention =
      match infer_path_convention base with
      | Some c -> c
      | None -> L.Posix
    in
    let base_segs = path_segments convention base in
    let suffix_segs =
      split_on '/' suffix
      |> List.concat_map (fun seg ->
             if convention = L.Windows then split_on '\\' seg else [ seg ])
    in
    let rec apply acc = function
      | [] -> acc
      | ("" | ".") :: rest -> apply acc rest
      | ".." :: rest ->
          let acc =
            match List.rev acc with
            | [] -> []
            | [ _ ] when convention = L.Windows -> acc (* keep drive *)
            | _ :: t -> List.rev t
          in
          apply acc rest
      | seg :: rest -> apply (acc @ [ seg ]) rest
    in
    let segs = apply base_segs suffix_segs in
    match convention with
    | L.Posix -> "/" ^ String.concat "/" segs
    | L.Windows -> String.concat "/" segs

(* join_descendant: rejects absolute/traversal suffixes. *)
let join_descendant base name =
  if
    name = "" || starts_with "/" name || starts_with "\\" name
    || List.mem ".." (split_on '/' name)
    || List.mem "." (split_on '/' name)
  then Error ("invalid descendant path: " ^ name)
  else Ok (join_path base name)

let is_absolute_path path = infer_path_convention path <> None

(* AbsolutePathBuf::resolve_path_against_base. *)
let resolve_path_against_base path base =
  if is_absolute_path path then
    (* still lexically normalized *)
    join_path (match parent_path path with Some p -> p | None -> path)
      (match basename path with Some b -> b | None -> "")
  else join_path base path

type platform = Linux | Macos | Windows | Other_unix

type host_probe = {
  platform : platform;
  exists : string -> bool;
  is_dir : string -> bool;
  is_file : string -> bool;
  is_symlink : string -> bool;
  (* symlink_metadata error kind spelling, None when it succeeds *)
  symlink_metadata_error : string -> string option;
  read_link : string -> (string, string) result;
  canonicalize : string -> (string, string) result;
  read_file : string -> (string, string) result;
  tmpdir_env : string option;
  home_dir : string option;
  slash_tmp_is_dir : bool;
  normalize_system_aliases : string -> (string, string) result;
  (* pathconf _PC_CASE_SENSITIVE outcome per ancestor *)
  case_sensitivity : string -> (bool, string) result;
  (* canonicalize_preserving_symlinks *)
  canonicalize_preserving_symlinks : string -> (string, string) result;
}

let local_probe =
  let stat_kind path =
    try Some (Unix.lstat path).Unix.st_kind with _ -> None
  in
  { platform = Linux;
    exists = (fun path -> stat_kind path <> None);
    is_dir =
      (fun path ->
        try (Unix.stat path).Unix.st_kind = Unix.S_DIR with _ -> false);
    is_file =
      (fun path ->
        try (Unix.stat path).Unix.st_kind = Unix.S_REG with _ -> false);
    is_symlink = (fun path -> stat_kind path = Some Unix.S_LNK);
    symlink_metadata_error =
      (fun path ->
        try
          ignore (Unix.lstat path);
          None
        with Unix.Unix_error (err, _, _) ->
          Some
            (match err with
             | Unix.ENOENT -> "NotFound"
             | Unix.ENOTDIR -> "NotADirectory"
             | Unix.EACCES | Unix.EPERM -> "PermissionDenied"
             | Unix.ENAMETOOLONG -> "InvalidFilename"
             | _ -> "Other"));
    read_link =
      (fun path ->
        try Ok (Unix.readlink path)
        with Unix.Unix_error (err, _, _) -> Error (Unix.error_message err));
    canonicalize =
      (fun path ->
        try Ok (Unix.realpath path)
        with Unix.Unix_error (err, _, _) -> Error (Unix.error_message err));
    read_file =
      (fun path ->
        try
          let ic = open_in_bin path in
          let len = in_channel_length ic in
          let buf = Bytes.create len in
          really_input ic buf 0 len;
          close_in ic;
          Ok (Bytes.to_string buf)
        with Sys_error msg -> Error msg);
    tmpdir_env = Sys.getenv_opt "TMPDIR";
    home_dir = Sys.getenv_opt "HOME";
    slash_tmp_is_dir =
      (try (Unix.stat "/tmp").Unix.st_kind = Unix.S_DIR with _ -> false);
    normalize_system_aliases = (fun path -> Ok path);
    case_sensitivity = (fun _ -> Ok false);
    canonicalize_preserving_symlinks =
      (fun path ->
        try Ok (Unix.realpath path)
        with Unix.Unix_error (err, _, _) -> Error (Unix.error_message err)) }

type entry = {
  path : L.fs_path;
  access : access;
  skip_missing : bool; (* missing_path_behavior = SkipMissing *)
}

let entry_new path access = { path; access; skip_missing = false }

let entry_skip_missing_path path access =
  { path; access; skip_missing = true }

let skips_missing_path e = e.skip_missing

type policy = {
  kind : P.file_system_sandbox_kind;
  entries : entry list;
  glob_scan_max_depth : int option;
}

let restricted entries =
  { kind = P.Fs_restricted; entries; glob_scan_max_depth = None }

let unrestricted_policy =
  { kind = P.Fs_unrestricted; entries = []; glob_scan_max_depth = None }

let external_sandbox_policy =
  { kind = P.Fs_external_sandbox; entries = []; glob_scan_max_depth = None }

type context = {
  cwd : string;
  workspace_roots : string list;
  user_home_dir : string option;
  temporary_directories : string list option;
}

let protected_metadata_path_names = [ ".git"; ".agents"; ".codex"; ".aws" ]

let is_protected_metadata_name name =
  List.mem name protected_metadata_path_names

let inherited_metadata_source e =
  match e.path with
  | L.Fs_special (L.Inherited_metadata source) -> Some source
  | _ -> None

let has_workspace_root_rules entries =
  List.exists
    (fun e ->
      match e.path with
      | L.Fs_special (L.Project_roots _) -> true
      | L.Fs_glob pattern -> starts_with ":workspace_roots/" pattern
      | _ -> false)
    entries

(* file_system_root (permissions.rs): last ancestor of cwd,
   None when cwd has no lexical depth. *)
let file_system_root context =
  match lexical_depth context.cwd with
  | None -> None
  | Some _ -> (
      match List.rev (ancestors context.cwd) with
      | root :: _ -> Some root
      | [] -> None)

(* local_temporary_directories: TMPDIR only, non-empty + absolute. *)
let local_temporary_directories probe =
  match probe.tmpdir_env with
  | None -> []
  | Some tmpdir when tmpdir = "" -> []
  | Some tmpdir ->
      if is_absolute_path tmpdir then [ tmpdir ] else []

(* absolute_root_path_for_cwd: panics upstream when cwd has no
   root; the panic wording is kept. *)
let absolute_root_path_for_cwd cwd =
  match List.rev (ancestors cwd) with
  | root :: _ when is_absolute_path root -> root
  | _ -> failwith "cwd must have a filesystem root"

(* resolve_candidate_path: absolute as-is, relative joined to cwd;
   None when either side is not absolute. *)
let resolve_candidate_path path cwd =
  if is_absolute_path path then Some path
  else if is_absolute_path cwd then Some (join_path cwd path)
  else None

(* with_local_policy_context: None when cwd/candidate cannot be
   absolutized or the local context cannot be built. *)
let with_local_policy_context probe path cwd evaluate =
  if not (is_absolute_path cwd) then None
  else
    match resolve_candidate_path path cwd with
    | None -> None
    | Some candidate ->
        let context =
          { cwd;
            workspace_roots = [ cwd ];
            user_home_dir = probe.home_dir;
            temporary_directories =
              Some (local_temporary_directories probe) }
        in
        Some (evaluate candidate context)

(* resolve_file_system_special_path: Root/Minimal/Inherited/
   Unknown never resolve here; ProjectRoots binds cwd; Tmpdir is
   the TMPDIR env (empty/missing/relative -> None); SlashTmp is
   unix-only and must be an existing directory. *)
let resolve_file_system_special_path probe value cwd =
  match value with
  | L.Root | L.Minimal | L.Inherited_metadata _ | L.Unknown_special _ ->
      None
  | L.Project_roots subpath -> (
      match cwd with
      | None -> None
      | Some cwd -> (
          match subpath with
          | Some subpath -> Some (resolve_path_against_base subpath cwd)
          | None -> Some cwd))
  | L.Tmpdir -> (
      match probe.tmpdir_env with
      | None -> None
      | Some tmpdir ->
          if tmpdir = "" || not (is_absolute_path tmpdir) then None
          else Some tmpdir)
  | L.Slash_tmp ->
      if probe.platform = Windows || not probe.slash_tmp_is_dir then None
      else Some "/tmp"

(* resolve_file_system_path / resolve_entry_path: the entry form
   additionally binds :root to the cwd filesystem root. *)
let resolve_file_system_path probe path cwd =
  match path with
  | L.Fs_path path -> if is_absolute_path path then Some path else None
  | L.Fs_glob _ -> None
  | L.Fs_special value -> resolve_file_system_special_path probe value cwd

let resolve_entry_path probe path cwd =
  match path with
  | L.Fs_special L.Root ->
      Option.map absolute_root_path_for_cwd cwd
  | _ -> resolve_file_system_path probe path cwd

type resolved_entry = {
  resolved_path : string;
  resolved_access : access;
  ambient_temp_root : bool;
  optional_read : bool;
}

(* resolved_entries_with_bound_tmpdir (+ _with_cwd wrapper). *)
let resolved_entries_with_bound_tmpdir probe policy cwd implicit_tmpdir_root =
  let cwd_absolute = if is_absolute_path cwd then Some cwd else None in
  List.filter_map
    (fun e ->
      Option.map
        (fun path ->
          let bound_tmpdir =
            (match e.path with L.Fs_path _ -> true | _ -> false)
            && implicit_tmpdir_root = Some path
          in
          { resolved_path = path;
            resolved_access = e.access;
            optional_read =
              probe.platform <> Windows && e.access = I.Read
              && skips_missing_path e;
            ambient_temp_root =
              bound_tmpdir
              || (match e.path with
                  | L.Fs_special (L.Tmpdir | L.Slash_tmp) -> true
                  | _ -> false) })
        (resolve_entry_path probe e.path cwd_absolute))
    policy.entries

let resolved_entries_with_cwd probe policy cwd =
  resolved_entries_with_bound_tmpdir probe policy cwd None

(* resolved_entries (executor context): symbolic roots expand,
   globs excluded, convention-mismatched paths dropped. *)
let resolved_entries policy context =
  let convention = infer_path_convention context.cwd in
  List.concat_map
    (fun e ->
      let paths =
        match e.path with
        | L.Fs_path path -> [ path ]
        | L.Fs_glob _ -> []
        | L.Fs_special value -> (
            match value with
            | L.Root -> (
                match file_system_root context with
                | Some root -> [ root ]
                | None -> [])
            | L.Project_roots subpath ->
                List.filter_map
                  (fun root ->
                    match subpath with
                    | Some subpath ->
                        let joined = join_path root subpath in
                        (* root.join(subpath) errors on escape upstream *)
                        if path_starts_with joined root then Some joined
                        else None
                    | None -> Some root)
                  context.workspace_roots
            | L.Tmpdir -> (
                match context.temporary_directories with
                | Some dirs -> dirs
                | None -> [])
            | L.Slash_tmp when convention = Some L.Posix -> [ "/tmp" ]
            | L.Slash_tmp | L.Minimal | L.Inherited_metadata _
            | L.Unknown_special _ ->
                [])
      in
      paths
      |> List.filter (fun path -> infer_path_convention path = convention)
      |> List.map (fun path -> (path, e.access)))
    policy.entries

(* matching_rule: deepest covering entry wins; ties broken by
   max on (depth, access) with derived Ord Read < Write < Deny
   (deny beats write, write beats read). *)
let matching_rule entries path =
  let candidates =
    List.filter_map
      (fun (root, access) ->
        match lexical_depth root with
        | None -> None
        | Some depth ->
            if path_starts_with path root then Some (depth, access)
            else None)
      entries
  in
  match candidates with
  | [] -> None
  | first :: rest ->
      Some
        (List.fold_left
           (fun (bd, ba) (d, a) ->
             if d > bd || (d = bd && access_rank a > access_rank ba) then
               (d, a)
             else (bd, ba))
           first rest)

let resolve_access policy path context =
  match policy.kind with
  | P.Fs_unrestricted | P.Fs_external_sandbox -> I.Write
  | P.Fs_restricted ->
      let convention = infer_path_convention context.cwd in
      if
        convention = None
        || infer_path_convention path <> convention
        || lexical_depth path = None
        || lexical_depth context.cwd = None
      then I.Deny
      else
        let entries = resolved_entries policy context in
        let has_ambiguous_root =
          List.exists
            (fun (root, _) -> lexical_depth root = None)
            entries
        in
        if has_ambiguous_root then I.Deny
        else
          match matching_rule entries path with
          | Some (_, access) -> access
          | None -> I.Deny

(* writable_paths (path_access.rs): resolved entries that can
   write, in entry order. *)
let writable_paths policy context =
  resolved_entries policy context
  |> List.filter (fun (_, access) -> can_write access)
  |> List.map fst

(* metadata_write_denial: first protected metadata path under a
   writable root covering [path], unless a writable root at or
   below the protected path reopens it. *)
let metadata_write_denial policy path context =
  if policy.kind <> P.Fs_restricted then None
  else
    let protected =
      List.concat_map
        (fun root ->
          List.filter_map
            (fun name ->
              match join_descendant root name with
              | Ok protected -> Some (protected, name)
              | Error _ -> None)
            protected_metadata_path_names)
        (writable_paths policy context)
    in
    match
      List.find_opt (fun (root, _) -> path_starts_with path root) protected
    with
    | None -> None
    | Some (protected_path, name) ->
        if
          List.exists
            (fun root ->
              path_starts_with path root
              && path_starts_with root protected_path)
            (writable_paths policy context)
        then None
        else Some name

let has_root_access policy predicate =
  policy.kind = P.Fs_restricted
  && List.exists
       (fun e ->
         match e.path with
         | L.Fs_special L.Root -> predicate e.access
         | _ -> false)
       policy.entries

let has_denied_read_restrictions_for_convention policy convention =
  policy.kind = P.Fs_restricted
  && List.exists
       (fun e ->
         e.access = I.Deny
         && inherited_metadata_source e = None
         && not
              (match e.path with
               | L.Fs_special L.Slash_tmp -> convention = Some L.Windows
               | _ -> false))
       policy.entries

let file_system_paths_share_target left right convention =
  match (left, right) with
  | L.Fs_path a, L.Fs_path b -> a = b
  | L.Fs_special a, L.Fs_special b -> (
      match (a, b) with
      | L.Root, L.Root | L.Minimal, L.Minimal | L.Tmpdir, L.Tmpdir
      | L.Slash_tmp, L.Slash_tmp ->
          true
      | L.Project_roots x, L.Project_roots y -> x = y
      | L.Unknown_special x, L.Unknown_special y -> x = y
      | _ -> false)
  | L.Fs_path path, L.Fs_special value
  | L.Fs_special value, L.Fs_path path ->
      infer_path_convention path = Some convention
      && (match value with
          | L.Root -> lexical_depth path <> None && parent_path path = None
          | L.Slash_tmp ->
              infer_path_convention path = Some L.Posix
              && lexical_depth path = Some 1
              && basename path = Some "tmp"
          | _ -> false)
  | L.Fs_glob a, L.Fs_glob b -> a = b
  | L.Fs_glob _, _ | _, L.Fs_glob _ -> false

let has_same_target_write_override policy e convention =
  List.exists
    (fun candidate ->
      can_write candidate.access
      && access_rank candidate.access > access_rank e.access
      && file_system_paths_share_target candidate.path e.path convention)
    policy.entries

let has_write_narrowing_entries policy convention =
  policy.kind = P.Fs_restricted
  && List.exists
       (fun e ->
         if can_write e.access then false
         else
           match e.path with
           | L.Fs_path _ ->
               not (has_same_target_write_override policy e convention)
           | L.Fs_glob _ -> true
           | L.Fs_special value -> (
               match value with
               | L.Root -> e.access = I.Deny
               | L.Slash_tmp when convention = L.Windows -> false
               | L.Inherited_metadata _ -> true
               | L.Minimal | L.Unknown_special _ -> false
               | _ ->
                   not (has_same_target_write_override policy e convention)))
       policy.entries

let has_full_disk_read_access_for_convention policy convention =
  match policy.kind with
  | P.Fs_unrestricted | P.Fs_external_sandbox -> true
  | P.Fs_restricted ->
      has_root_access policy can_read
      && not (has_denied_read_restrictions_for_convention policy convention)

let has_full_disk_write_access_for_convention policy convention =
  match policy.kind with
  | P.Fs_unrestricted | P.Fs_external_sandbox -> true
  | P.Fs_restricted -> (
      match convention with
      | None -> false
      | Some convention ->
          has_root_access policy can_write
          && not (has_write_narrowing_entries policy convention))

(* has_full_disk_write_access_with_context: convention from cwd. *)
let has_full_disk_write_access_with_context policy context =
  has_full_disk_write_access_for_convention policy
    (infer_path_convention context.cwd)

let can_write_path policy path context =
  can_write (resolve_access policy path context)
  && (has_full_disk_write_access_with_context policy context
      || metadata_write_denial policy path context = None)

(* can_read_path (target.rs): exact-root read, deny globs separate. *)
let can_read_path policy path context =
  can_read (resolve_access policy path context)

type compiled_glob = { glob_pattern : string; glob_convention : convention }

(* build_read_deny_glob: literal_separator, allow_unclosed_class,
   backslash_escape only on Posix, case_insensitive on Windows.
   GlobBuilder rejects ** that is not a whole component and
   invalid character-class ranges. *)
let build_read_deny_glob pattern convention =
  let pattern =
    if convention = L.Windows then
      String.map (fun c -> if c = '\\' then '/' else c) pattern
    else pattern
  in
  let components = split_on '/' pattern in
  let bad_double_star =
    List.exists
      (fun comp -> contains_sub comp "**" && comp <> "**")
      components
  in
  if bad_double_star then
    Error "invalid use of **; must be one path component"
  else
    let rec check_class i =
      if i >= String.length pattern then Ok ()
      else if pattern.[i] = '[' then
        (* find closing ]; unclosed is a literal upstream *)
        let rec find j =
          if j >= String.length pattern then None
          else if pattern.[j] = ']' && j > i + 1 then Some j
          else find (j + 1)
        in
        (match find (i + 1) with
         | None -> check_class (i + 1)
         | Some j ->
             let body = String.sub pattern (i + 1) (j - i - 1) in
             let rec ranges k =
               if k + 2 >= String.length body then Ok ()
               else if body.[k + 1] = '-' && body.[k] > body.[k + 2] then
                 Error
                   (Printf.sprintf "invalid character range [%c-%c]"
                      body.[k] body.[k + 2])
               else ranges (k + 1)
             in
             (match ranges 0 with
              | Error e -> Error e
              | Ok () -> check_class (j + 1)))
      else check_class (i + 1)
    in
    match check_class 0 with
    | Error e -> Error e
    | Ok () -> Ok { glob_pattern = pattern; glob_convention = convention }

(* Segment glob match: * and ? stay within one component. *)
let segment_glob_match convention pattern text =
  let fold s =
    if convention = L.Windows then String.lowercase_ascii s else s
  in
  let pattern = fold pattern and text = fold text in
  let pn = String.length pattern and tn = String.length text in
  let rec go pi ti =
    if pi = pn then ti = tn
    else
      match pattern.[pi] with
      | '*' ->
          let rec star k = k <= tn && (go (pi + 1) k || star (k + 1)) in
          star ti
      | '?' -> ti < tn && go (pi + 1) (ti + 1)
      | '\\' when convention = L.Posix && pi + 1 < pn ->
          ti < tn && text.[ti] = pattern.[pi + 1] && go (pi + 2) (ti + 1)
      | '[' ->
          let rec find j =
            if j >= pn then None
            else if pattern.[j] = ']' && j > pi + 1 then Some j
            else find (j + 1)
          in
          (match find (pi + 1) with
           | None -> ti < tn && text.[ti] = '[' && go (pi + 1) (ti + 1)
           | Some j ->
               if ti >= tn then false
               else
                 let body = String.sub pattern (pi + 1) (j - pi - 1) in
                 let negate, body =
                   if starts_with "!" body || starts_with "^" body then
                     (true, String.sub body 1 (String.length body - 1))
                   else (false, body)
                 in
                 let rec in_class k =
                   if k >= String.length body then false
                   else if
                     k + 2 < String.length body && body.[k + 1] = '-'
                   then
                     (body.[k] <= text.[ti] && text.[ti] <= body.[k + 2])
                     || in_class (k + 3)
                   else body.[k] = text.[ti] || in_class (k + 1)
                 in
                 in_class 0 <> negate && go (j + 1) (ti + 1))
      | c -> ti < tn && text.[ti] = c && go (pi + 1) (ti + 1)
  in
  go 0 0

let glob_is_match glob path =
  let convention = glob.glob_convention in
  let pattern_segs =
    split_on '/' glob.glob_pattern |> List.filter (fun s -> s <> "")
  in
  let path_segs = path_segments convention path in
  let rec go pats segs =
    match (pats, segs) with
    | [], [] -> true
    | "**" :: rest, _ ->
        go rest segs
        || (match segs with [] -> false | _ :: t -> go pats t)
    | p :: rest, s :: t -> segment_glob_match convention p s && go rest t
    | _ -> false
  in
  (* absolute patterns anchor at the root; relative patterns were
     resolved against cwd/home before compilation upstream *)
  go pattern_segs path_segs

(* deny_read_globs: home-relative ~/ (and ~\ on Windows) patterns
   resolve against executor home, others against cwd. *)
let deny_read_globs policy context =
  let is_windows = infer_path_convention context.cwd = Some L.Windows in
  let strip_prefix prefix s =
    if starts_with prefix s then
      Some (String.sub s (String.length prefix) (String.length s - String.length prefix))
    else None
  in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | e :: rest ->
        if e.access <> I.Deny then go acc rest
        else
          (match e.path with
           | L.Fs_glob pattern ->
               let home_relative =
                 match strip_prefix "~/" pattern with
                 | Some _ as some -> some
                 | None ->
                     if is_windows then strip_prefix "~\\" pattern else None
               in
               (match home_relative with
                | Some suffix -> (
                    match context.user_home_dir with
                    | None ->
                        Error
                          (Printf.sprintf
                             "unable to resolve deny-read glob pattern `%s` \
                              without executor home"
                             pattern)
                    | Some home ->
                        let suffix =
                          let rec strip s =
                            if
                              starts_with "/" s
                              || (is_windows && starts_with "\\" s)
                            then
                              strip
                                (String.sub s 1 (String.length s - 1))
                            else s
                          in
                          strip suffix
                        in
                        go (join_path home suffix :: acc) rest)
                | None ->
                    if is_absolute_path pattern then go (pattern :: acc) rest
                    else go (join_path context.cwd pattern :: acc) rest)
           | _ -> go acc rest)
  in
  go [] policy.entries

type prepared_read_deny_matcher = {
  denied_roots : string list;
  deny_globs : compiled_glob list;
  invalid_pattern : bool;
}

type invalid_deny_read_glob_behavior = Fail_closed | Return_error

let prepare_deny_read_matcher policy context behavior =
  let root = file_system_root context in
  let denied_roots =
    resolved_entries policy context
    |> List.filter (fun (_, access) -> access = I.Deny)
    |> List.filter (fun (path, _) ->
           not
             (match root with
              | Some root ->
                  path_starts_with path root && path_starts_with root path
              | None -> false))
    |> List.map fst
  in
  match infer_path_convention context.cwd with
  | None ->
      Ok { denied_roots; deny_globs = []; invalid_pattern = true }
  | Some convention -> (
      match deny_read_globs policy context with
      | Error err -> (
          match behavior with
          | Fail_closed ->
              Ok { denied_roots; deny_globs = []; invalid_pattern = true }
          | Return_error -> Error err)
      | Ok patterns ->
          let rec compile globs invalid = function
            | [] ->
                Ok
                  { denied_roots;
                    deny_globs = List.rev globs;
                    invalid_pattern = invalid }
            | pattern :: rest -> (
                match build_read_deny_glob pattern convention with
                | Ok glob -> compile (glob :: globs) invalid rest
                | Error err -> (
                    match behavior with
                    | Fail_closed -> compile globs true rest
                    | Return_error ->
                        Error
                          (Printf.sprintf
                             "invalid deny-read glob pattern `%s`: %s"
                             pattern err)))
          in
          compile [] false patterns)

(* matches_prepared_read_deny: convention/depth mismatch and
   invalid patterns fail closed. *)
let matches_prepared_read_deny path context prepared =
  match infer_path_convention context.cwd with
  | None -> true
  | Some convention ->
      if
        infer_path_convention path <> Some convention
        || lexical_depth path = None
        || lexical_depth context.cwd = None
      then true
      else
        prepared.invalid_pattern
        || List.exists (fun root -> path_starts_with path root)
             prepared.denied_roots
        || List.exists (fun glob -> glob_is_match glob path)
             prepared.deny_globs

type read_deny_matcher = {
  native_cwd : string option;
  matcher_home : string option;
  matcher_temp_dirs : string list;
  prepared : prepared_read_deny_matcher;
}

(* read_check: grant AND NOT denied. *)
let read_check denials grants_read denies_read path =
  grants_read path
  && not
       (match denials with
        | Some matcher -> denies_read matcher path
        | None -> false)

(* from_context: any Deny entry (kind not consulted upstream
   here), FailClosed preparation, errors collapse to None. *)
let from_context policy context =
  if not (List.exists (fun e -> e.access = I.Deny) policy.entries) then None
  else
    match prepare_deny_read_matcher policy context Fail_closed with
    | Error _ -> None
    | Ok prepared ->
        Some
          { native_cwd = None;
            matcher_home = None;
            matcher_temp_dirs = [];
            prepared }

(* is_read_denied_uri *)
let is_read_denied_uri matcher path context =
  matches_prepared_read_deny path context matcher.prepared

let is_local_path_read_denied matcher path =
  match matcher.native_cwd with
  | None -> true
  | Some cwd -> (
      match resolve_candidate_path path cwd with
      | None -> true
      | Some candidate ->
          let context =
            { cwd;
              workspace_roots = [ cwd ];
              user_home_dir = matcher.matcher_home;
              temporary_directories = Some matcher.matcher_temp_dirs }
          in
          is_read_denied_uri matcher candidate context)

(* is_local_path_read_denied_with_canonical_path *)
let is_local_path_read_denied_with_canonical_path matcher path canonical =
  is_local_path_read_denied matcher path
  || is_local_path_read_denied matcher canonical

(* local_read_path_matcher / read_path_matcher *)
let local_read_path_matcher probe policy cwd =
  let has_denials =
    policy.kind = P.Fs_restricted
    && List.exists
         (fun e ->
           e.access = I.Deny && inherited_metadata_source e = None)
         policy.entries
  in
  if not has_denials then
    Ok
      (fun path ->
        match
          with_local_policy_context probe path cwd (fun candidate context ->
              can_read (resolve_access policy candidate context))
        with
        | Some granted -> granted
        | None -> false)
  else if not (is_absolute_path cwd) then
    Error (Printf.sprintf "invalid read-deny cwd: %s is not absolute" cwd)
  else
    let context =
      { cwd;
        workspace_roots = [ cwd ];
        user_home_dir = probe.home_dir;
        temporary_directories = Some (local_temporary_directories probe) }
    in
    match prepare_deny_read_matcher policy context Return_error with
    | Error err -> Error err
    | Ok prepared ->
        let matcher =
          { native_cwd = Some cwd;
            matcher_home = probe.home_dir;
            matcher_temp_dirs = local_temporary_directories probe;
            prepared }
        in
        Ok
          (fun path ->
            read_check (Some matcher)
              (fun p ->
                match
                  with_local_policy_context probe p cwd
                    (fun candidate ctx ->
                      can_read (resolve_access policy candidate ctx))
                with
                | Some granted -> granted
                | None -> false)
              is_local_path_read_denied path)

let read_path_matcher policy context path =
  read_check (from_context policy context)
    (fun p -> can_read (resolve_access policy p context))
    (fun matcher p -> is_read_denied_uri matcher p context)
    path

(* path_uri_from_raw: native absolute spelling first, then URI
   parse; raw_path_from_uri requires a lossless round-trip. *)
let path_uri_from_raw raw =
  if is_absolute_path raw then Ok raw
  else if starts_with "file://" raw then
    let path = String.sub raw 7 (String.length raw - 7) in
    if is_absolute_path path then Ok path
    else Error (Printf.sprintf "invalid path URI: %s" raw)
  else Error (Printf.sprintf "invalid path URI: %s" raw)

let raw_path_from_uri path =
  match path_uri_from_raw path with
  | Ok round_tripped when round_tripped = path -> Ok path
  | _ -> Error "permission path cannot be represented losslessly"

(* read_gitdir_pointer: "gitdir: <path>" only; read errors
   propagate, shape errors yield None. *)
let read_gitdir_pointer probe dot_git =
  match probe.read_file dot_git with
  | Error err -> Error err
  | Ok contents ->
      let trimmed = trim contents in
      (match String.index_opt trimmed ':' with
       | None -> Ok None
       | Some idx ->
           let prefix = String.sub trimmed 0 idx in
           if trim prefix <> "gitdir" then Ok None
           else
             let raw =
               trim
                 (String.sub trimmed (idx + 1)
                    (String.length trimmed - idx - 1))
             in
             if raw = "" then Ok None
             else
               (match parent_path dot_git with
                | None -> Ok None
                | Some base -> Ok (Some (join_path base raw))))

let is_git_pointer_file probe path =
  probe.is_file path && basename path = Some ".git"

let resolve_gitdir_from_file probe dot_git =
  match read_gitdir_pointer probe dot_git with
  | Ok (Some target) ->
      if is_absolute_path target && probe.exists target then Some target
      else None
  | _ -> None

let dedup_absolute_paths probe normalize_effective paths =
  let seen = ref [] in
  List.filter_map
    (fun path ->
      let path =
        if normalize_effective then
          (* normalize_effective_absolute_path, defined below via
             the probe; inlined here to keep upstream order *)
          let rec go = function
            | [] -> path
            | ancestor :: rest ->
                if probe.symlink_metadata_error ancestor <> None then
                  go rest
                else
                  (match
                     probe.canonicalize_preserving_symlinks ancestor
                   with
                   | Error _ -> go rest
                   | Ok normalized -> (
                       match strip_prefix_path path ancestor with
                       | None -> go rest
                       | Some suffix ->
                           if suffix = "" then normalized
                           else join_path normalized suffix))
          in
          go (ancestors path)
        else path
      in
      if List.mem path !seen then None
      else begin
        seen := path :: !seen;
        Some path
      end)
    paths

(* normalize_effective_absolute_path *)
let normalize_effective_absolute_path probe path =
  List.hd (dedup_absolute_paths probe true [ path ])

(* default_read_only_subpaths_for_writable_root *)
let default_read_only_subpaths_for_writable_root probe root
    protect_missing_dot_codex =
  let subpaths = ref [] in
  let push p = subpaths := !subpaths @ [ p ] in
  let top_git = join_path root ".git" in
  let git_is_file = probe.is_file top_git in
  let git_is_dir = probe.is_dir top_git in
  if git_is_dir || git_is_file then begin
    if git_is_file && is_git_pointer_file probe top_git then
      (match resolve_gitdir_from_file probe top_git with
       | Some gitdir -> push gitdir
       | None -> ());
    push top_git
  end;
  let top_agents = join_path root ".agents" in
  if probe.is_dir top_agents then push top_agents;
  let top_codex = join_path root ".codex" in
  if protect_missing_dot_codex || probe.is_dir top_codex then
    push top_codex;
  let top_aws = join_path root ".aws" in
  if probe.is_dir top_aws then push top_aws;
  dedup_absolute_paths probe false !subpaths

(* append_default_read_only_*_if_no_explicit_rule: skip-missing
   Read entry unless an entry already shares the target. *)
let append_default_read_only_entry_if_no_explicit_rule entries path =
  if
    List.exists
      (fun e -> file_system_paths_share_target e.path path L.Posix)
      entries
  then entries
  else entries @ [ entry_skip_missing_path path I.Read ]

let append_default_read_only_project_root_subpath_if_no_explicit_rule
    entries subpath =
  append_default_read_only_entry_if_no_explicit_rule entries
    (L.Fs_special (L.Project_roots (Some subpath)))

let append_default_read_only_path_if_no_explicit_rule entries path =
  append_default_read_only_entry_if_no_explicit_rule entries
    (L.Fs_path path)

let has_explicit_resolved_path_entry entries path =
  List.exists (fun e -> e.resolved_path = path) entries

(* workspace_write_template + workspace_write *)
let workspace_write_template writable_roots exclude_tmpdir_env_var
    exclude_slash_tmp =
  let entries =
    [ entry_new (L.Fs_special L.Root) I.Read;
      entry_new (L.Fs_special (L.Project_roots None)) I.Write ]
    @ (if exclude_slash_tmp then []
       else [ entry_new (L.Fs_special L.Slash_tmp) I.Write ])
    @ (if exclude_tmpdir_env_var then []
       else [ entry_new (L.Fs_special L.Tmpdir) I.Write ])
    @ List.map (fun root -> entry_new (L.Fs_path root) I.Write)
        writable_roots
  in
  let entries =
    List.fold_left
      append_default_read_only_project_root_subpath_if_no_explicit_rule
      entries protected_metadata_path_names
  in
  restricted entries

let workspace_write probe writable_roots exclude_tmpdir_env_var
    exclude_slash_tmp =
  let policy =
    workspace_write_template writable_roots exclude_tmpdir_env_var
      exclude_slash_tmp
  in
  let entries =
    List.fold_left
      (fun entries root ->
        List.fold_left append_default_read_only_path_if_no_explicit_rule
          entries
          (default_read_only_subpaths_for_writable_root probe root false))
      policy.entries writable_roots
  in
  { policy with entries }

let read_only_policy =
  restricted [ entry_new (L.Fs_special L.Root) I.Read ]

let policy_of_legacy probe = function
  | SP.Danger_full_access -> unrestricted_policy
  | SP.External_sandbox _ -> external_sandbox_policy
  | SP.Read_only _ -> read_only_policy
  | SP.Workspace_write
      { writable_roots; exclude_tmpdir_env_var; exclude_slash_tmp; _ } ->
      workspace_write probe writable_roots exclude_tmpdir_env_var
        exclude_slash_tmp

let with_workspace_write_cwd probe policy cwd =
  if not (is_absolute_path cwd) then policy
  else
    let entries =
      List.fold_left append_default_read_only_path_if_no_explicit_rule
        policy.entries
        (default_read_only_subpaths_for_writable_root probe cwd true)
    in
    { policy with entries }

(* from_legacy_sandbox_policy_for_cwd *)
let from_legacy_sandbox_policy_for_cwd probe legacy cwd =
  let policy = policy_of_legacy probe legacy in
  match legacy with
  | SP.Workspace_write { writable_roots; _ } ->
      let policy = with_workspace_write_cwd probe policy cwd in
      let entries =
        List.fold_left
          (fun entries root ->
            List.fold_left
              append_default_read_only_path_if_no_explicit_rule entries
              (default_read_only_subpaths_for_writable_root probe root
                 false))
          policy.entries writable_roots
      in
      { policy with entries }
  | _ -> policy

(* preserve_deny_read_restrictions_from (round-2 body, restated
   over this entry shape for the approved-command pipeline) *)
let preserve_deny_read_restrictions_from policy existing =
  let has_deny =
    List.exists (fun e -> e.access = I.Deny) existing.entries
  in
  let policy =
    if policy.kind = P.Fs_unrestricted && has_deny then
      restricted [ entry_new (L.Fs_special L.Root) I.Write ]
    else policy
  in
  if policy.kind <> P.Fs_restricted then policy
  else
    let glob_scan_max_depth =
      match policy.glob_scan_max_depth with
      | Some _ as some -> some
      | None -> existing.glob_scan_max_depth
    in
    let entries =
      List.fold_left
        (fun acc deny_entry ->
          if List.mem deny_entry acc then acc else acc @ [ deny_entry ])
        policy.entries
        (List.filter (fun e -> e.access = I.Deny) existing.entries)
    in
    { policy with entries; glob_scan_max_depth }

(* from_legacy_sandbox_policy_preserving_deny_entries *)
let from_legacy_sandbox_policy_preserving_deny_entries probe legacy cwd
    existing =
  let rebuilt = from_legacy_sandbox_policy_for_cwd probe legacy cwd in
  if rebuilt.kind <> P.Fs_restricted then rebuilt
  else
    let rebuilt =
      { rebuilt with glob_scan_max_depth = existing.glob_scan_max_depth }
    in
    let entries =
      List.fold_left
        (fun acc deny_entry ->
          if List.mem deny_entry acc then acc else acc @ [ deny_entry ])
        rebuilt.entries
        (List.filter (fun e -> e.access = I.Deny) existing.entries)
    in
    { rebuilt with entries }

type legacy_projection =
  | Legacy_cwd of string
  | Legacy_remote_response of string
  | Legacy_template

let legacy_writable_path e =
  if not (can_write e.access) then Ok None
  else
    match e.path with
    | L.Fs_path path ->
        if is_absolute_path path then Ok (Some path)
        else
          Error
            (Printf.sprintf
               "permission path `%s` cannot be represented as a legacy \
                writable root"
               path)
    | _ -> Ok None

let has_legacy_write_intent probe policy cwd =
  List.exists
    (fun e ->
      can_write e.access
      && match e.path with
         | L.Fs_path _ -> true
         | L.Fs_glob _ -> false
         | L.Fs_special value -> (
             match value with
             | L.Root | L.Tmpdir | L.Project_roots None -> true
             | L.Project_roots (Some _) -> is_absolute_path cwd
             | L.Slash_tmp -> probe.platform <> Windows
             | L.Minimal | L.Inherited_metadata _ | L.Unknown_special _ ->
                 false))
    policy.entries

(* to_legacy_sandbox_policy_with_projection (+ wrapper) *)
let to_legacy_sandbox_policy_with_projection probe policy
    network_enabled projection =
  match policy.kind with
  | P.Fs_external_sandbox ->
      Ok
        (SP.External_sandbox
           { network_access =
               (if network_enabled then SP.Enabled
                else SP.Restricted) })
  | P.Fs_unrestricted ->
      Ok
        (if network_enabled then SP.Danger_full_access
         else
           SP.External_sandbox { network_access = SP.Restricted })
  | P.Fs_restricted ->
      let cwd =
        match projection with
        | Legacy_cwd cwd | Legacy_remote_response cwd -> Some cwd
        | Legacy_template -> None
      in
      let cwd_absolute =
        match cwd with
        | Some cwd when is_absolute_path cwd -> Some cwd
        | _ -> None
      in
      let full_write =
        has_full_disk_write_access_for_convention policy (Some L.Posix)
      in
      let workspace_root_writable = ref false in
      let writable_roots = ref [] in
      let tmpdir_writable = ref false in
      let slash_tmp_writable = ref false in
      let rec scan = function
        | [] -> Ok ()
        | e :: rest -> (
            match e.path with
            | L.Fs_glob _ -> scan rest
            | L.Fs_path _ -> (
                match legacy_writable_path e with
                | Error err -> Error err
                | Ok None -> scan rest
                | Ok (Some path) ->
                    if cwd_absolute = Some path then
                      workspace_root_writable := true
                    else writable_roots := !writable_roots @ [ path ];
                    scan rest)
            | L.Fs_special value -> (
                match value with
                | L.Root | L.Minimal | L.Unknown_special _ -> scan rest
                | L.Project_roots subpath ->
                    if subpath = None && can_write e.access then
                      workspace_root_writable := true
                    else
                      (match
                         resolve_file_system_special_path probe value
                           cwd_absolute
                       with
                       | Some path when can_write e.access ->
                           writable_roots := !writable_roots @ [ path ]
                       | _ -> ());
                    scan rest
                | L.Tmpdir ->
                    if can_write e.access then tmpdir_writable := true;
                    scan rest
                | L.Slash_tmp ->
                    if can_write e.access then slash_tmp_writable := true;
                    scan rest
                | L.Inherited_metadata _ ->
                    Error
                      "legacy policy cannot represent an inherited \
                       metadata boundary"))
      in
      (match scan policy.entries with
       | Error err -> Error err
       | Ok () ->
           if full_write then
             Ok
               (if network_enabled then SP.Danger_full_access
                else
                  SP.External_sandbox
                    { network_access = SP.Restricted })
           else if
             !workspace_root_writable
             || (match projection with
                 | Legacy_remote_response _ -> !writable_roots <> []
                 | _ -> false)
           then
             Ok
               (SP.Workspace_write
                  { writable_roots =
                      (match projection with
                       | Legacy_template -> !writable_roots
                       | _ -> dedup_absolute_paths probe false !writable_roots);
                    network_access = network_enabled;
                    exclude_tmpdir_env_var = not !tmpdir_writable;
                    exclude_slash_tmp = not !slash_tmp_writable })
           else if
             match cwd with
             | Some cwd -> has_legacy_write_intent probe policy cwd
             | None -> false
           then
             Error
               "permissions profile requests filesystem writes outside \
                the workspace root, which is not supported until the \
                runtime enforces FileSystemSandboxPolicy directly"
           else Ok (SP.Read_only { network_access = network_enabled }))

let to_legacy_sandbox_policy probe policy network_enabled cwd =
  to_legacy_sandbox_policy_with_projection probe policy network_enabled
    (Legacy_cwd cwd)

(* legacy_runtime_file_system_policy_for_cwd: template entries
   without symbolic project-root metadata carveouts. *)
let legacy_runtime_file_system_policy_for_cwd probe legacy cwd =
  match legacy with
  | SP.Workspace_write
      { writable_roots; exclude_tmpdir_env_var; exclude_slash_tmp; _ } ->
      let entries =
        [ entry_new (L.Fs_special L.Root) I.Read;
          entry_new (L.Fs_special (L.Project_roots None)) I.Write ]
        @ (if exclude_slash_tmp then []
           else [ entry_new (L.Fs_special L.Slash_tmp) I.Write ])
        @ (if exclude_tmpdir_env_var then []
           else [ entry_new (L.Fs_special L.Tmpdir) I.Write ])
        @ List.map
            (fun root -> entry_new (L.Fs_path root) I.Write)
            writable_roots
      in
      let entries =
        if is_absolute_path cwd then
          List.fold_left append_default_read_only_path_if_no_explicit_rule
            entries
            (default_read_only_subpaths_for_writable_root probe cwd true)
        else entries
      in
      let entries =
        List.fold_left
          (fun entries root ->
            List.fold_left
              append_default_read_only_path_if_no_explicit_rule entries
              (default_read_only_subpaths_for_writable_root probe root
                 false))
          entries writable_roots
      in
      restricted entries
  | _ -> policy_of_legacy probe legacy

type local_matcher = { matcher_policy : policy; matcher_context : context }

(* prepare_local_matching: non-macOS borrows unchanged; macOS
   retains glob/root/minimal/inherited/unknown entries and
   re-pushes resolved entries alias-normalized, skipping opaque. *)
let prepare_local_matching probe policy context =
  if probe.platform <> Macos then
    Ok { matcher_policy = policy; matcher_context = context }
  else
    let retained =
      List.filter
        (fun e ->
          match e.path with
          | L.Fs_glob _ -> true
          | L.Fs_special
              (L.Root | L.Minimal | L.Inherited_metadata _
              | L.Unknown_special _) ->
              true
          | _ -> false)
        policy.entries
    in
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | (root, access) :: rest -> (
          match probe.normalize_system_aliases root with
          | Error err ->
              Error
                (Printf.sprintf "failed to normalize %s: %s" root err)
          | Ok normalized ->
              go (entry_new (L.Fs_path normalized) access :: acc) rest)
    in
    match go [] (resolved_entries policy context) with
    | Error err -> Error err
    | Ok resolved ->
        Ok
          { matcher_policy =
              { policy with entries = retained @ resolved };
            matcher_context = context }

let local_matcher_can_write probe matcher path =
  let path_result =
    if probe.platform = Macos then
      match probe.normalize_system_aliases path with
      | Ok normalized -> Ok normalized
      | Error err ->
          Error (Printf.sprintf "failed to normalize %s: %s" path err)
    else Ok path
  in
  match path_result with
  | Error err -> Error err
  | Ok path ->
      Ok
        (can_write_path matcher.matcher_policy path matcher.matcher_context)

(* matches_write_access *)
let matches_write_access probe resolved matcher =
  can_write resolved.resolved_access
  = (match local_matcher_can_write probe matcher resolved.resolved_path with
     | Ok writable -> writable
     | Error _ -> false)

(* is_case_insensitive_filesystem: nearest existing ancestor;
   unknown sensitivity is Unsupported, never authorizing. *)
let is_case_insensitive_filesystem probe path =
  let rec go = function
    | [] -> Error "no existing metadata parent"
    | ancestor :: rest -> (
        match probe.case_sensitivity ancestor with
        | Ok sensitive -> Ok (not sensitive)
        | Error "unavailable" ->
            Error "filesystem case sensitivity is unavailable"
        | Error "NotFound" -> go rest
        | Error err -> Error err)
  in
  go (ancestors path)

(* normalize_metadata_case_alias (macOS): ASCII case alias of a
   protected metadata component under root, each differing root
   component checked against its containing filesystem. *)
let normalize_metadata_case_alias probe path root =
  let root_segs = path_segments L.Posix root in
  let path_segs = path_segments L.Posix path in
  let rec drop n xs =
    if n = 0 then xs
    else match xs with [] -> [] | _ :: t -> drop (n - 1) t
  in
  match drop (List.length root_segs) path_segs with
  | [] -> Ok None
  | name :: rest -> (
      match
        List.find_opt
          (fun metadata ->
            String.lowercase_ascii name = String.lowercase_ascii metadata)
          protected_metadata_path_names
      with
      | None -> Ok None
      | Some metadata_name ->
          let rec check parent expected actual =
            match (expected, actual) with
            | [], _ -> Ok true
            | e :: es, a :: as_ ->
                if e = a then check (join_path parent e) es as_
                else if
                  String.lowercase_ascii e <> String.lowercase_ascii a
                then Ok false
                else
                  (match is_case_insensitive_filesystem probe parent with
                   | Error err -> Error err
                   | Ok false -> Ok false
                   | Ok true -> check (join_path parent e) es as_)
            | _ -> Ok false
          in
          (match check "/" root_segs path_segs with
           | Error err -> Error err
           | Ok false -> Ok None
           | Ok true ->
               if name <> metadata_name then
                 match is_case_insensitive_filesystem probe root with
                 | Error err -> Error err
                 | Ok false -> Ok None
                 | Ok true ->
                     Ok
                       (Some
                          (List.fold_left join_path
                             (join_path root metadata_name) rest))
               else
                 Ok
                   (Some
                      (List.fold_left join_path
                         (join_path root metadata_name) rest))))

type protection = Subtree | Entry_protection

type writable_root = {
  root : string;
  read_only_subpaths : string list;
  protected_entries : string list;
  protected_metadata_names : string list;
}

(* metadata_link_paths: canonical parent + literal link name,
   target kept relative-joined for the walk. *)
let metadata_link_paths probe source =
  match (parent_path source, basename source) with
  | Some parent, Some name -> (
      match probe.canonicalize parent with
      | Error err -> Error err
      | Ok directory ->
          let link = join_path directory name in
          (match probe.read_link link with
           | Error err -> Error err
           | Ok target ->
               Ok
                 [ (link, Subtree);
                   (join_path directory target, Subtree) ]))
  | _ -> Error "InvalidInput"

(* protect_metadata_symlink_targets: symlink metadata sources
   contribute link+target protections rebased under each root;
   explicit reopening of the source subtree skips that root. *)
let protect_metadata_symlink_targets probe roots projection is_source
    inherited =
  let sources =
    List.concat_map
      (fun r ->
        if is_source r.root then
          List.map
            (fun name -> (join_path r.root name, false))
            r.protected_metadata_names
        else [])
      roots
    @ List.map (fun source -> (source, true)) inherited
  in
  let rec collect acc = function
    | [] -> Ok (List.rev acc)
    | (source, retained) :: rest ->
        let paths = ref [] in
        let retained_result =
          if not retained then Ok ()
          else
            match (parent_path source, basename source) with
            | Some parent, Some name -> (
                match probe.canonicalize parent with
                | Error err -> Error err
                | Ok physical ->
                    paths := [ (join_path physical name, Subtree) ];
                    if is_git_pointer_file probe source then
                      match read_gitdir_pointer probe source with
                      | Error err -> Error err
                      | Ok (Some target) ->
                          paths :=
                            !paths
                            @ [ (source, Subtree); (target, Subtree) ];
                          Ok ()
                      | Ok None -> Ok ()
                    else Ok ())
            | _ -> Error "InvalidInput"
        in
        (match retained_result with
         | Error err -> Error err
         | Ok () -> (
             match probe.symlink_metadata_error source with
             | None when probe.is_symlink source -> (
                 match metadata_link_paths probe source with
                 | Error err -> Error err
                 | Ok link_paths ->
                     let paths = !paths @ link_paths in
                     collect
                       (if paths = [] then acc else (source, paths) :: acc)
                       rest)
             | None ->
                 collect
                   (if !paths = [] then acc else (source, !paths) :: acc)
                   rest
             | Some ("NotFound" | "NotADirectory") ->
                 collect
                   (if !paths = [] then acc else (source, !paths) :: acc)
                   rest
             | Some err -> Error err))
  in
  match collect [] sources with
  | Error err -> Error err
  | Ok [] -> Ok roots
  | Ok protected ->
      Ok
        (List.map
           (fun r ->
             let physical_root =
               match probe.canonicalize r.root with
               | Ok physical -> physical
               | Error _ -> r.root
             in
             List.fold_left
               (fun r (source, paths) ->
                 if is_source r.root && path_starts_with r.root source
                 then r
                 else
                   List.fold_left
                     (fun r (path, protection) ->
                       let suffix = strip_prefix_path path physical_root in
                       let exclusion =
                         match suffix with
                         | Some suffix ->
                             Some
                               (if suffix = "" then r.root
                                else join_path r.root suffix)
                         | None ->
                             if path_starts_with physical_root path then
                               if
                                 projection = `Linux_mounts
                                 && protection = Entry_protection
                               then None
                               else Some r.root
                             else None
                       in
                       match exclusion with
                       | None -> r
                       | Some exclusion -> (
                           match protection with
                           | Entry_protection
                             when projection <> `Linux_mounts ->
                               { r with
                                 protected_entries =
                                   dedup_preserving_order
                                     (r.protected_entries
                                      @ (if suffix <> None then
                                           [ exclusion ]
                                         else [])
                                      @ [ path ]) }
                           | _ ->
                               if List.mem exclusion r.read_only_subpaths
                               then r
                               else
                                 { r with
                                   read_only_subpaths =
                                     r.read_only_subpaths @ [ exclusion ]
                                 }))
                     r paths)
               r protected)
           roots)

(* protect_ambient_metadata: failure or unmountable symlink
   ancestry collapses the root to read-only. *)
let protect_ambient_metadata probe root projection =
  let resolved =
    protect_metadata_symlink_targets probe [ root ] projection
      (fun _ -> true) []
  in
  let cannot_mount =
    projection = `Linux_mounts
    && List.exists
         (fun path ->
           ancestors path
           |> List.filter (fun a -> a <> root.root && a <> path)
           |> List.exists probe.is_symlink)
         root.read_only_subpaths
  in
  match resolved with
  | Error _ -> { root with read_only_subpaths = [ root.root ];
                            protected_metadata_names = [] }
  | Ok [ protected ] ->
      if cannot_mount then
        { root with read_only_subpaths = [ root.root ];
                    protected_metadata_names = [] }
      else protected
  | Ok _ -> root

type projection =
  | Native
  | Preserve_mutable_roots
  | Linux_mounts
  | Pre_sandbox_executable

(* resolve_writable_path (enforcement.rs) *)
let resolve_writable_path probe projection path =
  match projection with
  | Native | Linux_mounts | Pre_sandbox_executable ->
      normalize_effective_absolute_path probe path
  | Preserve_mutable_roots -> (
      match probe.normalize_system_aliases path with
      | Ok normalized -> normalized
      | Error _ -> path)

(* protected_metadata_names_for_writable_root *)
let protected_metadata_names_for_writable_root probe matcher root
    raw_writable_roots =
  List.filter
    (fun name ->
      let paths =
        join_path root name
        :: List.map (fun raw -> join_path raw name) raw_writable_roots
      in
      List.for_all
        (fun path ->
          match local_matcher_can_write probe matcher path with
          | Ok writable -> not writable
          | Error _ -> true)
        paths)
    protected_metadata_path_names

let writable_roots_core probe policy cwd projection =
  let resolved = resolved_entries_with_cwd probe policy cwd in
  if not (List.exists (fun e -> can_write e.resolved_access) resolved)
  then []
  else
    let context =
      { cwd;
        workspace_roots = [ cwd ];
        user_home_dir = probe.home_dir;
        temporary_directories = Some (local_temporary_directories probe) }
    in
    match prepare_local_matching probe policy context with
    | Error _ -> []
    | Ok matcher ->
        let prepared =
          List.filter
            (fun e -> matches_write_access probe e matcher)
            resolved
        in
        let writable_entries =
          List.filter (fun e -> can_write e.resolved_access) prepared
        in
        let roots =
          dedup_absolute_paths probe false
            (List.map
               (fun e ->
                 resolve_writable_path probe projection e.resolved_path)
               writable_entries)
        in
        List.map
          (fun root ->
            let raw_roots =
              writable_entries
              |> List.filter (fun e ->
                     resolve_writable_path probe projection
                       e.resolved_path
                     = root)
              |> List.map (fun e -> e.resolved_path)
            in
            let names, defaults =
              if projection = Pre_sandbox_executable then ([], [])
              else
                ( protected_metadata_names_for_writable_root probe matcher
                    root raw_roots,
                  default_read_only_subpaths_for_writable_root probe root
                    (root = cwd)
                  |> List.filter (fun path ->
                         not (has_explicit_resolved_path_entry resolved path))
                )
            in
            let carveouts =
              prepared
              |> List.filter (fun e -> not (can_write e.resolved_access))
              |> List.filter_map (fun e ->
                     let effective =
                       resolve_writable_path probe projection
                         e.resolved_path
                     in
                     if
                       parent_path root <> None
                       && e.resolved_path <> root
                       && path_starts_with e.resolved_path root
                     then Some e.resolved_path
                     else if
                       effective <> root && path_starts_with effective root
                     then Some effective
                     else None)
            in
            { root;
              read_only_subpaths =
                dedup_absolute_paths probe false (defaults @ carveouts);
              protected_entries = [];
              protected_metadata_names = names })
          roots

(* get_writable_roots_with_cwd_impl (+ preserving wrapper):
   full-disk write yields no roots; protection failure withholds
   all write access (empty), wording logged upstream. *)
let get_writable_roots_with_cwd_impl probe policy cwd projection =
  if
    has_full_disk_write_access_for_convention policy (Some L.Posix)
  then []
  else writable_roots_core probe policy cwd projection

let get_writable_roots_with_cwd_preserving_mutable_paths probe policy cwd =
  get_writable_roots_with_cwd_impl probe policy cwd Preserve_mutable_roots

(* get_unreadable_roots_with_cwd_impl (+ preserving wrapper) *)
let get_unreadable_roots_with_cwd_impl probe policy cwd projection =
  if policy.kind <> P.Fs_restricted then []
  else
    let context =
      { cwd;
        workspace_roots = [ cwd ];
        user_home_dir = probe.home_dir;
        temporary_directories = Some (local_temporary_directories probe) }
    in
    let matcher =
      match prepare_local_matching probe policy context with
      | Ok matcher -> Some matcher
      | Error _ -> None
    in
    let root =
      if is_absolute_path cwd then
        Some (absolute_root_path_for_cwd cwd)
      else None
    in
    let denied =
      resolved_entries_with_cwd probe policy cwd
      |> List.filter (fun e -> e.resolved_access = I.Deny)
      |> List.filter (fun e ->
             not
               (match matcher with
                | Some matcher ->
                    can_read
                      (resolve_access matcher.matcher_policy
                         e.resolved_path context)
                | None -> false))
      |> List.filter (fun e -> root <> Some e.resolved_path)
      |> List.map (fun e -> e.resolved_path)
    in
    if projection <> Linux_mounts then
      dedup_absolute_paths probe true denied
    else
      let roots = dedup_absolute_paths probe true denied in
      List.fold_left
        (fun acc path ->
          if parent_path path <> None && not (List.mem path acc) then
            acc @ [ path ]
          else acc)
        roots denied

let get_unreadable_roots_with_cwd_preserving_symlinks probe policy cwd =
  get_unreadable_roots_with_cwd_impl probe policy cwd Linux_mounts

(* has_configured_writable_roots_with_cwd *)
let has_configured_writable_roots_with_cwd probe policy cwd =
  match
    with_local_policy_context probe cwd cwd (fun _ context ->
        not (has_full_disk_write_access_with_context policy context)
        && List.exists
             (fun (path, access) ->
               can_write access && can_write_path policy path context)
             (resolved_entries policy context))
  with
  | Some result -> result
  | None -> false
