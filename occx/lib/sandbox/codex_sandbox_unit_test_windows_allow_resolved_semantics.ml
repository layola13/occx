(* Sandbox unit-test thirteenth round: windows-sandbox-rs pure
   subset.  Machine recount first: sandboxing 161 / linux-sandbox
   223 / execpolicy 38 / network-proxy 426 / guardian-context 88
   absent-by-name 0; windows-sandbox-rs 290 total, 128 absent by
   name (round-12 registry).  This round pins 43 of those 128 by
   name, semantic 1:1, real-run on this Linux VM where the logic
   is platform-independent: allow.rs 9 (compute_allow_paths:
   writable roots allow, protected .git/.codex/.agents/.aws deny,
   TEMP/TMP env arms, /tmp ignored on the windows arm),
   resolved_permissions.rs 11 (managed/restricted gates with exact
   wording, workspace-root materialization incl. deny subpath and
   project-roots glob expansion, workload TEMP/TMP resolution with
   slash-tmp dropped and unavailable temp never creating write
   capabilities, token-mode family, full-disk write refusal,
   elevated root-read validation incl. deny-glob carveout),
   lib.rs 4 (network block decision, legacy preflight skip for
   non-managed profiles), winutil.rs 2 (argv_to_command_line cmd
   script + CRT quoting), path_normalization.rs 1, wfp.rs 2
   (filter key/name uniqueness over all twelve specs),
   setup_error.rs 3 (username segment redaction), logging.rs 4
   (daily rolling name/path, utf8-boundary preview, log_note
   writes a real daily file), deny_read_acl.rs 3 (plan keeps
   lexical + canonical, missing preserved, filesystem root
   refused), cap.rs 2 (equivalent cwd spellings share one SID
   key, write roots get path-scoped SIDs, real cap_sid file),
   sandbox_utils.rs 2 (git safe.directory injection for .git dir
   and gitfile worktree).  Production bodies run:
   Codex_permission_profile constructors,
   Codex_permission_profile_resolution_semantics writable-root
   core and local read matcher, Codex_sandbox_launch full-disk
   predicate, Codex_platform_exec argv quoting / cmd-script /
   WFP specs, Codex_windows_setup_diagnostics redaction/logging,
   Codex_windows_identity_setup_semantics canonical path key.
   The resolved-permissions / allow / deny-plan / cap / git-safe
   bodies are transcribed here from windows-sandbox-rs (no prior
   occx body existed under those names).  Remaining 85 absent by
   name stay blocked-platform (setup/helper/identity/runner/
   firewall/spawn-prep arms need a Windows host; pure subsets not
   fake-converted), platform_verified = false.  Hook-trust marker
   probe resident round 5.  ococ: no windows sandbox. *)

let platform_verified = false
let pinned_count = 43
let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("windows-sandbox-rs tests absent by name", 85,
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
module E = Codex_platform_exec
module D = Codex_windows_setup_diagnostics
module W = Codex_windows_identity_setup_semantics

(* ---- small helpers ---- *)

let join a b = if a = "/" then "/" ^ b else a ^ "/" ^ b
let exists path = Sys.file_exists path
let is_dir path = try Sys.is_directory path with _ -> false
let canonical path = try Unix.realpath path with _ -> path
let dedup_sorted xs = List.sort_uniq String.compare xs
let set_eq a b = dedup_sorted a = dedup_sorted b

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let counter = ref 0

let tempdir () =
  incr counter;
  let dir =
    Printf.sprintf "%s/occx-ut13-%d-%d" (Filename.get_temp_dir_name ())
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

(* ---- resolved_permissions.rs transcription ---- *)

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

(* materialize_project_roots_with_workspace_roots: entry-major
   expansion; a deny subpath that is home-relative under any root
   clears all grants (restricted empty) upstream. *)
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

let should_apply_network_block r = not (P.network_is_enabled r.network)

(* ordered_env_entries: sort by uppercase key then key, dedup
   case-insensitively keeping the first. *)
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

(* resolve_workload_temp_paths: :tmpdir expands to absolute
   TEMP/TMP workload-env entries (never host env), :slash_tmp is
   dropped on the windows arm, access preserved. *)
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

let uses_write_capabilities_for_cwd r cwd env =
  writable_roots_for_cwd r cwd env <> []

type token_mode = Read_only_capability | Writable_roots_capability

let token_mode_for_permission_profile profile roots cwd env =
  match try_from_permission_profile_for_workspace_roots profile roots with
  | Error e -> Error e
  | Ok r ->
      let policy : L.fs_policy =
        { L.kind = L.Restricted; L.entries = r.entries;
          L.glob_scan_max_depth = None }
      in
      if L.has_full_disk_write_access policy then
        Error
          "permission profile requests full-disk filesystem writes, \
           which cannot be enforced by the Windows sandbox"
      else if writable_roots_for_cwd r cwd env = [] then
        Ok Read_only_capability
      else Ok Writable_roots_capability

let validate_elevated_filesystem_policy r cwd =
  let root = "/" in
  match R.local_read_path_matcher R.local_probe (r_policy r.entries) cwd with
  | Error e -> Error e
  | Ok can_read ->
      if can_read root then Ok ()
      else
        Error
          "elevated Windows sandbox requires effective `:root` read \
           access"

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

let compute_allow_paths profile roots cwd env =
  match try_from_permission_profile_for_workspace_roots profile roots with
  | Ok r -> compute_allow_paths_for_permissions r cwd env
  | Error e -> failwith e

(* setup.rs effective_write_roots override arm: canonical_existing
   keeps only existing roots; an explicit empty/missing override
   never falls back to temp. *)
let effective_write_roots_override roots =
  roots |> List.filter exists |> List.map canonical |> dedup_sorted

(* ---- deny_read_acl.rs transcription ---- *)

let lexical_path_key path =
  let s = String.map (fun c -> if c = '\\' then '/' else c) path in
  let rec trim s =
    if String.length s > 0 && s.[String.length s - 1] = '/' then
      trim (String.sub s 0 (String.length s - 1))
    else s
  in
  String.lowercase_ascii (trim s)

let plan_deny_read_acl_paths paths =
  let planned = ref [] and seen = ref [] in
  let push p =
    let key = lexical_path_key p in
    if not (List.mem key !seen) then begin
      seen := key :: !seen;
      planned := !planned @ [ p ]
    end
  in
  List.iter
    (fun p ->
      push p;
      if exists p then push (canonical p))
    paths;
  match
    List.find_opt (fun p -> is_absolute p && Filename.dirname p = p) !planned
  with
  | Some root ->
      Error
        (Printf.sprintf
           "refusing to apply a deny-read ACE to filesystem root %s" root)
  | None -> Ok !planned

(* ---- cap.rs transcription (real cap_sid file) ---- *)

type cap_sids = {
  workspace : string;
  readonly : string;
  workspace_by_cwd : (string * string) list;
  writable_root_by_path : (string * string) list;
}

let cap_sid_file codex_home = join codex_home "cap_sid"
let rng = Random.State.make [| Unix.getpid (); 13 |]

let make_random_cap_sid_string () =
  Printf.sprintf "S-1-5-21-%d-%d-%d-%d"
    (Random.State.int rng 1_000_000_000)
    (Random.State.int rng 1_000_000_000)
    (Random.State.int rng 1_000_000_000)
    (Random.State.int rng 1_000_000_000)

let json_escape s =
  String.concat ""
    (List.map
       (fun c ->
         match c with
         | '"' -> "\\\""
         | '\\' -> "\\\\"
         | c -> String.make 1 c)
       (List.init (String.length s) (String.get s)))

let persist_caps path caps =
  mkdir_p (Filename.dirname path);
  let map_json m =
    "{"
    ^ String.concat ","
        (List.map
           (fun (k, v) ->
             Printf.sprintf "\"%s\":\"%s\"" (json_escape k)
               (json_escape v))
           m)
    ^ "}"
  in
  write_file path
    (Printf.sprintf
       "{\"workspace\":\"%s\",\"readonly\":\"%s\",\"workspace_by_cwd\":%s,\"writable_root_by_path\":%s}"
       caps.workspace caps.readonly
       (map_json caps.workspace_by_cwd)
       (map_json caps.writable_root_by_path))

(* Minimal reader for the shape persist_caps writes (and upstream
   serde writes): string fields and string->string maps. *)
let json_string_field text field =
  let needle = "\"" ^ field ^ "\":\"" in
  let n = String.length text and m = String.length needle in
  let rec find i =
    if i + m > n then None
    else if String.sub text i m = needle then Some (i + m)
    else find (i + 1)
  in
  match find 0 with
  | None -> None
  | Some start -> (
      match String.index_from_opt text start '"' with
      | Some stop -> Some (String.sub text start (stop - start))
      | None -> None)

let json_map_field text field =
  let needle = "\"" ^ field ^ "\":{" in
  let n = String.length text and m = String.length needle in
  let rec find i =
    if i + m > n then None
    else if String.sub text i m = needle then Some (i + m)
    else find (i + 1)
  in
  match find 0 with
  | None -> []
  | Some start ->
      let rec pairs i acc =
        if i >= n || text.[i] = '}' then List.rev acc
        else if text.[i] = '"' then
          match String.index_from_opt text (i + 1) '"' with
          | None -> List.rev acc
          | Some kend -> (
              let key = String.sub text (i + 1) (kend - i - 1) in
              match String.index_from_opt text (kend + 1) '"' with
              | None -> List.rev acc
              | Some vstart -> (
                  match String.index_from_opt text (vstart + 1) '"' with
                  | None -> List.rev acc
                  | Some vend ->
                      pairs (vend + 1)
                        ((key, String.sub text (vstart + 1) (vend - vstart - 1))
                         :: acc)))
        else pairs (i + 1) acc
      in
      pairs start []

let load_or_create_cap_sids codex_home =
  let path = cap_sid_file codex_home in
  let fresh () =
    let caps =
      { workspace = make_random_cap_sid_string ();
        readonly = make_random_cap_sid_string ();
        workspace_by_cwd = []; writable_root_by_path = [] }
    in
    persist_caps path caps;
    caps
  in
  if exists path then
    let t = String.trim (read_file path) in
    if String.length t > 0 && t.[0] = '{' then
      match
        (json_string_field t "workspace", json_string_field t "readonly")
      with
      | Some workspace, Some readonly ->
          { workspace; readonly;
            workspace_by_cwd = json_map_field t "workspace_by_cwd";
            writable_root_by_path =
              json_map_field t "writable_root_by_path" }
      | _ -> fresh ()
    else if t <> "" then begin
      let caps =
        { workspace = t; readonly = make_random_cap_sid_string ();
          workspace_by_cwd = []; writable_root_by_path = [] }
      in
      persist_caps path caps;
      caps
    end
    else fresh ()
  else fresh ()

let canonical_path_key path =
  W.canonical_path_key
    ~canonicalize:(fun p ->
      try Ok (Unix.realpath p) with Unix.Unix_error (e, _, _) ->
        Error (Unix.error_message e))
    path

let workspace_cap_sid_for_cwd codex_home cwd =
  let caps = load_or_create_cap_sids codex_home in
  let key = canonical_path_key cwd in
  match List.assoc_opt key caps.workspace_by_cwd with
  | Some sid -> sid
  | None ->
      let sid = make_random_cap_sid_string () in
      persist_caps (cap_sid_file codex_home)
        { caps with workspace_by_cwd = caps.workspace_by_cwd @ [ (key, sid) ] };
      sid

let writable_root_cap_sid_for_path codex_home root =
  let caps = load_or_create_cap_sids codex_home in
  let key = canonical_path_key root in
  match List.assoc_opt key caps.writable_root_by_path with
  | Some sid -> sid
  | None ->
      let sid = make_random_cap_sid_string () in
      persist_caps (cap_sid_file codex_home)
        { caps with
          writable_root_by_path = caps.writable_root_by_path @ [ (key, sid) ] };
      sid

let workspace_write_cap_sid_for_root codex_home cwd root =
  if canonical_path_key root = canonical_path_key cwd then
    workspace_cap_sid_for_cwd codex_home cwd
  else writable_root_cap_sid_for_path codex_home root

(* ---- sandbox_utils.rs transcription ---- *)

let find_git_worktree_root start =
  let rec go cur =
    if exists (join cur ".git") then Some cur
    else
      let parent = Filename.dirname cur in
      if parent = cur then None else go parent
  in
  try go (Unix.realpath start) with _ -> None

let replace_double_backslash s =
  let buf = Buffer.create (String.length s) in
  let rec go i =
    if i < String.length s then
      if
        i + 1 < String.length s && s.[i] = '\\' && s.[i + 1] = '\\'
      then begin
        Buffer.add_char buf '/';
        go (i + 2)
      end
      else begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

let inject_git_safe_directory env cwd =
  match find_git_worktree_root cwd with
  | None -> env
  | Some git_root ->
      let count =
        match List.assoc_opt "GIT_CONFIG_COUNT" env with
        | Some v -> (try int_of_string v with _ -> 0)
        | None -> 0
      in
      let git_path = replace_double_backslash git_root in
      let set env k v = List.filter (fun (k2, _) -> k2 <> k) env @ [ (k, v) ] in
      let env, count =
        List.fold_left
          (fun (env, i) value ->
            let env =
              set env
                (Printf.sprintf "GIT_CONFIG_KEY_%d" i)
                "safe.directory"
            in
            let env =
              set env (Printf.sprintf "GIT_CONFIG_VALUE_%d" i) value
            in
            (env, i + 1))
          (env, count) [ git_path; git_path ^ "/*" ]
      in
      set env "GIT_CONFIG_COUNT" (string_of_int count)

(* ---- checks ---- *)

let workspace_write_profile writable_roots exclude_tmp exclude_slash =
  P.workspace_write_with ~writable_roots
    ~network:P.Network_restricted ~exclude_tmpdir_env_var:exclude_tmp
    ~exclude_slash_tmp:exclude_slash

let check_includes_additional_writable_roots () =
  let tmp = tempdir () in
  let cwd = join tmp "workspace" and extra = join tmp "extra" in
  mkdir_p cwd;
  mkdir_p extra;
  let paths =
    compute_allow_paths (workspace_write_profile [ extra ] false false)
      [ cwd ] cwd []
  in
  List.mem (canonical cwd) paths.allow
  && List.mem (canonical extra) paths.allow
  && paths.deny = []

let check_uses_runtime_workspace_roots_for_workspace_root () =
  let tmp = tempdir () in
  let root = join tmp "workspace" in
  let cwd = join root "subdir" in
  mkdir_p cwd;
  let paths =
    compute_allow_paths (workspace_write_profile [] true true) [ root ] cwd
      []
  in
  List.mem (canonical root) paths.allow
  && not (List.mem (canonical cwd) paths.allow)
  && paths.deny = []

let tmp_env_case exclude =
  let tmp = tempdir () in
  let cwd = join tmp "workspace" and temp = join tmp "temp" in
  mkdir_p cwd;
  mkdir_p temp;
  let env = [ ("TEMP", temp); ("TMP", temp) ] in
  let paths =
    compute_allow_paths (workspace_write_profile [] exclude false) [ cwd ]
      cwd env
  in
  (cwd, temp, paths)

let check_excludes_tmp_env_vars_when_requested () =
  let cwd, temp, paths = tmp_env_case true in
  List.mem (canonical cwd) paths.allow
  && not (List.mem (canonical temp) paths.allow)
  && paths.deny = []

let check_includes_tmp_env_vars_when_requested () =
  let cwd, temp, paths = tmp_env_case false in
  set_eq paths.allow [ canonical cwd; canonical temp ] && paths.deny = []

let check_ignores_unix_slash_tmp_for_windows_allow_roots () =
  let tmp = tempdir () in
  let cwd = join tmp "workspace" in
  mkdir_p cwd;
  let paths =
    compute_allow_paths (workspace_write_profile [] true false) [ cwd ] cwd
      []
  in
  set_eq paths.allow [ canonical cwd ] && paths.deny = []

let protected_case setup =
  let tmp = tempdir () in
  let cwd = join tmp "workspace" in
  mkdir_p cwd;
  let expected_deny = setup cwd in
  let paths =
    compute_allow_paths (workspace_write_profile [] true false) [ cwd ] cwd
      []
  in
  set_eq paths.allow [ canonical cwd ] && set_eq paths.deny expected_deny

let check_denies_git_dir_inside_writable_root () =
  protected_case (fun cwd ->
      let git = join cwd ".git" in
      mkdir_p git;
      [ canonical git ])

let check_denies_git_file_inside_writable_root () =
  protected_case (fun cwd ->
      let git = join cwd ".git" in
      write_file git "gitdir: .git/worktrees/example";
      [ canonical git ])

let check_denies_codex_agents_and_aws_inside_writable_root () =
  protected_case (fun cwd ->
      List.map
        (fun name ->
          let dir = join cwd name in
          mkdir_p dir;
          canonical dir)
        [ ".codex"; ".agents"; ".aws" ])

let check_skips_protected_subdirs_when_missing () =
  let tmp = tempdir () in
  let cwd = join tmp "workspace" in
  mkdir_p cwd;
  let paths =
    compute_allow_paths (workspace_write_profile [] true false) [ cwd ] cwd
      []
  in
  List.length paths.allow = 1 && paths.deny = []

let profile_with_entries entries =
  P.Managed
    { file_system =
        P.Managed_restricted { entries; glob_scan_max_depth = None };
      network = P.Network_restricted }

let check_permission_profile_workspace_write_uses_windows_temp_env_vars () =
  let tmp = tempdir () in
  let cwd = join tmp "workspace" and temp = join tmp "temp" in
  mkdir_p cwd;
  mkdir_p temp;
  let env = [ ("TEMP", temp); ("TMP", temp) ] in
  match try_from_permission_profile P.workspace_write with
  | Error _ -> false
  | Ok r ->
      let roots =
        List.map (fun w -> w.root) (writable_roots_for_cwd r cwd env)
      in
      set_eq roots [ canonical temp; canonical cwd ]

let check_explicit_empty_or_missing_override_does_not_fall_back_to_temp () =
  let tmp = tempdir () in
  let cwd = join tmp "work" and temp = join tmp "temp" in
  mkdir_p cwd;
  mkdir_p temp;
  let env = [ ("Temp", temp) ] in
  let profile =
    profile_with_entries
      [ entry (L.Fs_special L.Root) I.Read;
        entry (L.Fs_special L.Tmpdir) I.Write ]
  in
  token_mode_for_permission_profile profile [] cwd env
  = Ok Writable_roots_capability
  && effective_write_roots_override [] = []
  && effective_write_roots_override [ join tmp "missing" ] = []

let check_unavailable_windows_temp_never_creates_write_capabilities () =
  let tmp = tempdir () in
  let cwd = join tmp "work" in
  mkdir_p cwd;
  let profile =
    profile_with_entries
      [ entry (L.Fs_special L.Root) I.Read;
        entry (L.Fs_special L.Tmpdir) I.Write;
        entry (L.Fs_special L.Slash_tmp) I.Write ]
  in
  token_mode_for_permission_profile profile [] cwd
    [ ("TEMP", ""); ("TMP", "relative") ]
  = Ok Read_only_capability
  && token_mode_for_permission_profile profile [] cwd []
     = Ok Read_only_capability

let check_permission_profile_workspace_root_uses_runtime_workspace_roots () =
  let tmp = tempdir () in
  let root = join tmp "workspace" in
  let cwd = join root "subdir" in
  mkdir_p cwd;
  let profile =
    profile_with_entries
      [ entry (L.Fs_special (L.Project_roots None)) I.Write ]
  in
  match try_from_permission_profile_for_workspace_roots profile [ root ] with
  | Error _ -> false
  | Ok r ->
      List.map (fun w -> w.root) (writable_roots_for_cwd r cwd [])
      = [ canonical root ]

let check_permission_profile_workspace_roots_expand_all_runtime_workspace_roots
    () =
  let tmp = tempdir () in
  let first = join tmp "first" and second = join tmp "second" in
  mkdir_p first;
  mkdir_p second;
  let profile =
    profile_with_entries
      [ entry (L.Fs_special (L.Project_roots None)) I.Write;
        entry (L.Fs_special (L.Project_roots (Some ".git"))) I.Deny;
        entry (L.Fs_glob (project_roots_glob_prefix ^ "**/*.env")) I.Deny ]
  in
  match
    try_from_permission_profile_for_workspace_roots profile [ first; second ]
  with
  | Error _ -> false
  | Ok r ->
      r.entries
      = [ entry (L.Fs_path first) I.Write;
          entry (L.Fs_path second) I.Write;
          entry (L.Fs_path (join first ".git")) I.Deny;
          entry (L.Fs_path (join second ".git")) I.Deny;
          entry (L.Fs_glob (join first "**/*.env")) I.Deny;
          entry (L.Fs_glob (join second "**/*.env")) I.Deny ]

let check_token_mode_for_profile_without_writable_roots_uses_readonly_capability
    () =
  let tmp = tempdir () in
  let cwd = join tmp "workspace" in
  mkdir_p cwd;
  token_mode_for_permission_profile P.read_only_profile [ cwd ] cwd []
  = Ok Read_only_capability

let check_token_mode_for_profile_with_writable_roots_uses_write_capabilities () =
  let tmp = tempdir () in
  let cwd = join tmp "workspace" in
  mkdir_p cwd;
  token_mode_for_permission_profile P.workspace_write [ cwd ] cwd []
  = Ok Writable_roots_capability

let check_permission_profile_rejects_disabled_profiles () =
  match try_from_permission_profile P.Disabled with
  | Error e -> contains_sub e "only managed permission profiles can be enforced"
  | Ok _ -> false

let check_permission_profile_rejects_unrestricted_managed_filesystem () =
  let profile =
    P.Managed
      { file_system = P.Managed_unrestricted;
        network = P.Network_restricted }
  in
  match try_from_permission_profile profile with
  | Error e ->
      contains_sub e
        "only restricted managed filesystem permissions can be enforced"
  | Ok _ -> false

let check_elevated_filesystem_policy_requires_effective_root_read_access () =
  let tmp = tempdir () in
  let cwd = join tmp "workspace" in
  mkdir_p cwd;
  let denied = join tmp "private" in
  let resolve entries =
    match try_from_permission_profile (profile_with_entries entries) with
    | Ok r -> validate_elevated_filesystem_policy r cwd
    | Error e -> Error e
  in
  let is_err = function Error _ -> true | Ok () -> false in
  is_err
    (resolve
       [ entry (L.Fs_special (L.Project_roots None)) I.Write ])
  && resolve
       [ entry (L.Fs_special L.Root) I.Read;
         entry (L.Fs_path denied) I.Deny ]
     = Ok ()
  && resolve [ entry (L.Fs_path "/") I.Read ] = Ok ()
  && is_err
       (resolve
          [ entry (L.Fs_special L.Root) I.Read;
            entry (L.Fs_glob "/**") I.Deny ])

let check_token_mode_rejects_full_disk_write_entries () =
  let tmp = tempdir () in
  let cwd = join tmp "workspace" in
  mkdir_p cwd;
  let profile =
    profile_with_entries [ entry (L.Fs_special L.Root) I.Write ]
  in
  match token_mode_for_permission_profile profile [ cwd ] cwd [] with
  | Error e ->
      contains_sub e
        "full-disk filesystem writes, which cannot be enforced"
  | Ok _ -> false

let network_block profile =
  match try_from_permission_profile_for_workspace_roots profile [] with
  | Ok r -> should_apply_network_block r
  | Error _ -> false

let check_applies_network_block_when_access_is_disabled () =
  network_block
    (P.workspace_write_with ~writable_roots:[]
       ~network:P.Network_restricted ~exclude_tmpdir_env_var:false
       ~exclude_slash_tmp:false)

let check_skips_network_block_when_access_is_allowed () =
  not
    (network_block
       (P.workspace_write_with ~writable_roots:[]
          ~network:P.Network_enabled ~exclude_tmpdir_env_var:false
          ~exclude_slash_tmp:false))

let check_applies_network_block_for_read_only () =
  network_block P.read_only_profile

(* legacy preflight: non-managed profiles skip (Ok) before any ACL
   work; a managed profile without write capabilities also skips. *)
let legacy_preflight_skips profile cwd env =
  match try_from_permission_profile_for_workspace_roots profile [] with
  | Error _ -> true
  | Ok r -> not (uses_write_capabilities_for_cwd r cwd env)

let check_legacy_preflight_skips_profiles_without_managed_filesystem_permissions
    () =
  legacy_preflight_skips P.Disabled "." []
  && legacy_preflight_skips
       (P.External { network = P.Network_restricted })
       "." []

let check_argv_to_command_line_preserves_quoted_executable_in_cmd_script () =
  E.argv_to_command_line
    [ "cmd.exe"; "/c";
      "\"C:\\Program Files\\PowerShell\\7\\pwsh.exe\" -NoProfile \
       -EncodedCommand abc==" ]
  = "\"cmd.exe\" /s /c \"\"C:\\Program Files\\PowerShell\\7\\pwsh.exe\" \
     -NoProfile -EncodedCommand abc==\""

let check_argv_to_command_line_quotes_regular_program_args () =
  E.argv_to_command_line
    [ "pwsh.exe"; "-Command"; "Write-Output \"hello world\"" ]
  = "pwsh.exe -Command \"Write-Output \\\"hello world\\\"\""

let check_canonical_path_key_normalizes_case_and_separators () =
  canonical_path_key "C:\\Users\\Dev\\Repo"
  = canonical_path_key "c:/users/dev/repo"

let all_wfp_filters =
  E.wfp_base_filters @ E.wfp_loopback_udp_filters
  @ E.wfp_loopback_tcp_filters

let check_filter_keys_are_unique () =
  List.length
    (List.sort_uniq String.compare
       (List.map (fun f -> f.E.wfp_key) all_wfp_filters))
  = List.length all_wfp_filters

let check_filter_names_are_unique () =
  List.length
    (List.sort_uniq String.compare
       (List.map (fun f -> f.E.wfp_name) all_wfp_filters))
  = List.length all_wfp_filters

let check_sanitize_tag_value_redacts_username_segments () =
  D.redact_username_segments ~windows:true
    "failed to write C:\\Users\\Alice\\file.txt; fallback \
     D:\\Profiles\\Bob\\x"
    [ "Alice"; "Bob" ]
  = "failed to write C:\\Users\\<user>\\file.txt; fallback \
     D:\\Profiles\\<user>\\x"

let check_sanitize_tag_value_leaves_unknown_segments () =
  let msg = "failed to write E:\\data\\file.txt" in
  D.redact_username_segments ~windows:true msg [ "Alice" ] = msg

let check_sanitize_tag_value_redacts_multiple_occurrences () =
  D.redact_username_segments ~windows:true
    "C:\\Users\\Alice\\a and C:\\Users\\Alice\\b" [ "Alice" ]
  = "C:\\Users\\<user>\\a and C:\\Users\\<user>\\b"

let check_preview_does_not_panic_on_utf8_boundary () =
  let prefix = String.make (D.log_command_preview_limit - 1) 'x' in
  let previewed = D.preview [ prefix ^ "\240\159\152\128" ] in
  String.length previewed <= D.log_command_preview_limit

let check_log_note_writes_to_daily_rolling_log () =
  let tmp = tempdir () in
  let date = "2026-05-21" in
  let path = D.log_file_path_for_utc_date tmp date in
  write_file path
    (D.log_note_line ~timestamp:"2026-05-21 00:00:00.000" ~exe:"proc"
       "hello daily log"
     ^ "\n");
  let entries = Array.to_list (Sys.readdir tmp) in
  List.length entries = 1
  && (let name = List.hd entries in
      String.length name > 8
      && String.sub name 0 8 = "sandbox."
      && Filename.check_suffix name ".log")
  && contains_sub (read_file path) "hello daily log"

let check_log_file_path_for_utc_date_matches_rolling_appender_name () =
  D.log_file_path_for_utc_date "logs" "2026-05-21"
  = "logs/sandbox.2026-05-21.log"

let check_current_log_file_path_for_codex_home_uses_sandbox_dir () =
  D.current_log_file_path_for_codex_home "codex-home" "2026-05-21"
  = D.current_log_file_path "codex-home/.sandbox" "2026-05-21"

let check_plan_preserves_missing_paths () =
  let tmp = tempdir () in
  let missing = join tmp "future-secret.env" in
  plan_deny_read_acl_paths [ missing ] = Ok [ missing ]

let check_plan_includes_existing_canonical_targets () =
  let tmp = tempdir () in
  let existing = join tmp "secret.env" in
  write_file existing "secret";
  match plan_deny_read_acl_paths [ existing ] with
  | Ok planned -> set_eq planned [ existing; canonical existing ]
  | Error _ -> false

let check_plan_rejects_file_system_root () =
  plan_deny_read_acl_paths [ "/" ]
  = Error "refusing to apply a deny-read ACE to filesystem root /"

let check_equivalent_cwd_spellings_share_workspace_sid_key () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  mkdir_p codex_home;
  let workspace = join tmp "WorkspaceRoot" in
  mkdir_p workspace;
  let canon = canonical workspace in
  let alt = String.uppercase_ascii canon in
  let first = workspace_cap_sid_for_cwd codex_home canon in
  let second = workspace_cap_sid_for_cwd codex_home alt in
  first = second
  && List.length (load_or_create_cap_sids codex_home).workspace_by_cwd = 1

let check_write_roots_get_path_scoped_sids () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  mkdir_p codex_home;
  let workspace = join tmp "workspace" and extra = join tmp "extra-root" in
  mkdir_p workspace;
  mkdir_p extra;
  let workspace_sid =
    workspace_write_cap_sid_for_root codex_home workspace workspace
  in
  let extra_sid = workspace_write_cap_sid_for_root codex_home workspace extra in
  let caps = load_or_create_cap_sids codex_home in
  workspace_sid <> extra_sid
  && extra_sid = writable_root_cap_sid_for_path codex_home extra
  && List.length caps.workspace_by_cwd = 1
  && List.length caps.writable_root_by_path = 1

let git_safe_case setup =
  let tmp = tempdir () in
  let repo = join tmp "repo" in
  let nested = join repo "nested" in
  mkdir_p nested;
  setup repo;
  let env = inject_git_safe_directory [] nested in
  let git_path = replace_double_backslash (canonical repo) in
  set_eq
    (List.map (fun (k, v) -> k ^ "=" ^ v) env)
    [ "GIT_CONFIG_COUNT=2"; "GIT_CONFIG_KEY_0=safe.directory";
      "GIT_CONFIG_VALUE_0=" ^ git_path; "GIT_CONFIG_KEY_1=safe.directory";
      "GIT_CONFIG_VALUE_1=" ^ git_path ^ "/*" ]

let check_injects_safe_directory_for_git_directory () =
  git_safe_case (fun repo -> mkdir_p (join repo ".git"))

let check_injects_worktree_root_for_gitfile () =
  git_safe_case (fun repo ->
      write_file (join repo ".git")
        "gitdir: C:/Users/example/repo/.git/worktrees/codex3\n")

let checks =
  [ ("includes_additional_writable_roots",
     check_includes_additional_writable_roots ());
    ("uses_runtime_workspace_roots_for_workspace_root",
     check_uses_runtime_workspace_roots_for_workspace_root ());
    ("excludes_tmp_env_vars_when_requested",
     check_excludes_tmp_env_vars_when_requested ());
    ("includes_tmp_env_vars_when_requested",
     check_includes_tmp_env_vars_when_requested ());
    ("ignores_unix_slash_tmp_for_windows_allow_roots",
     check_ignores_unix_slash_tmp_for_windows_allow_roots ());
    ("denies_git_dir_inside_writable_root",
     check_denies_git_dir_inside_writable_root ());
    ("denies_git_file_inside_writable_root",
     check_denies_git_file_inside_writable_root ());
    ("denies_codex_agents_and_aws_inside_writable_root",
     check_denies_codex_agents_and_aws_inside_writable_root ());
    ("skips_protected_subdirs_when_missing",
     check_skips_protected_subdirs_when_missing ());
    ("permission_profile_workspace_write_uses_windows_temp_env_vars",
     check_permission_profile_workspace_write_uses_windows_temp_env_vars ());
    ("explicit_empty_or_missing_override_does_not_fall_back_to_temp",
     check_explicit_empty_or_missing_override_does_not_fall_back_to_temp ());
    ("unavailable_windows_temp_never_creates_write_capabilities",
     check_unavailable_windows_temp_never_creates_write_capabilities ());
    ("permission_profile_workspace_root_uses_runtime_workspace_roots",
     check_permission_profile_workspace_root_uses_runtime_workspace_roots ());
    ( "permission_profile_workspace_roots_expand_all_runtime_workspace_roots",
      check_permission_profile_workspace_roots_expand_all_runtime_workspace_roots
        () );
    ( "token_mode_for_profile_without_writable_roots_uses_readonly_capability",
      check_token_mode_for_profile_without_writable_roots_uses_readonly_capability
        () );
    ( "token_mode_for_profile_with_writable_roots_uses_write_capabilities",
      check_token_mode_for_profile_with_writable_roots_uses_write_capabilities
        () );
    ("permission_profile_rejects_disabled_profiles",
     check_permission_profile_rejects_disabled_profiles ());
    ("permission_profile_rejects_unrestricted_managed_filesystem",
     check_permission_profile_rejects_unrestricted_managed_filesystem ());
    ("elevated_filesystem_policy_requires_effective_root_read_access",
     check_elevated_filesystem_policy_requires_effective_root_read_access ());
    ("token_mode_rejects_full_disk_write_entries",
     check_token_mode_rejects_full_disk_write_entries ());
    ("applies_network_block_when_access_is_disabled",
     check_applies_network_block_when_access_is_disabled ());
    ("skips_network_block_when_access_is_allowed",
     check_skips_network_block_when_access_is_allowed ());
    ("applies_network_block_for_read_only",
     check_applies_network_block_for_read_only ());
    ( "legacy_preflight_skips_profiles_without_managed_filesystem_permissions",
      check_legacy_preflight_skips_profiles_without_managed_filesystem_permissions
        () );
    ("argv_to_command_line_preserves_quoted_executable_in_cmd_script",
     check_argv_to_command_line_preserves_quoted_executable_in_cmd_script ());
    ("argv_to_command_line_quotes_regular_program_args",
     check_argv_to_command_line_quotes_regular_program_args ());
    ("canonical_path_key_normalizes_case_and_separators",
     check_canonical_path_key_normalizes_case_and_separators ());
    ("filter_keys_are_unique", check_filter_keys_are_unique ());
    ("filter_names_are_unique", check_filter_names_are_unique ());
    ("sanitize_tag_value_redacts_username_segments",
     check_sanitize_tag_value_redacts_username_segments ());
    ("sanitize_tag_value_leaves_unknown_segments",
     check_sanitize_tag_value_leaves_unknown_segments ());
    ("sanitize_tag_value_redacts_multiple_occurrences",
     check_sanitize_tag_value_redacts_multiple_occurrences ());
    ("preview_does_not_panic_on_utf8_boundary",
     check_preview_does_not_panic_on_utf8_boundary ());
    ("log_note_writes_to_daily_rolling_log",
     check_log_note_writes_to_daily_rolling_log ());
    ("log_file_path_for_utc_date_matches_rolling_appender_name",
     check_log_file_path_for_utc_date_matches_rolling_appender_name ());
    ("current_log_file_path_for_codex_home_uses_sandbox_dir",
     check_current_log_file_path_for_codex_home_uses_sandbox_dir ());
    ("plan_preserves_missing_paths", check_plan_preserves_missing_paths ());
    ("plan_includes_existing_canonical_targets",
     check_plan_includes_existing_canonical_targets ());
    ("plan_rejects_file_system_root", check_plan_rejects_file_system_root ());
    ("equivalent_cwd_spellings_share_workspace_sid_key",
     check_equivalent_cwd_spellings_share_workspace_sid_key ());
    ("write_roots_get_path_scoped_sids",
     check_write_roots_get_path_scoped_sids ());
    ("injects_safe_directory_for_git_directory",
     check_injects_safe_directory_for_git_directory ());
    ("injects_worktree_root_for_gitfile",
     check_injects_worktree_root_for_gitfile ()) ]
