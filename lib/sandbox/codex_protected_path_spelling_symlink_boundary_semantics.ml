(* Protected-path spelling / symlink-escape boundary semantics,
   completeness deepening round 63 (sandbox line).

   Upstream: codex-rs/protocol/src/permissions.rs
   (PROTECTED_METADATA_PATH_NAMES, is_protected_metadata_name,
   default_read_only_subpaths_for_writable_root, gitdir pointer),
   protocol.rs WritableRoot::is_path_writable /
   path_contains_protected_metadata_name, and
   linux-sandbox/src/bwrap.rs (first_writable_symlink_component_
   in_path, find_first_non_existent_component, mask_empty kind
   choice, append_existing_unreadable_path_args seal mode,
   finish_bind daemon starts_with/strip_prefix) at 52baeae.
   Earlier rounds deepened the bwrap filesystem planner (51),
   launcher constraints (44), linux helper boundary (60) and
   seccomp/mount-render (62); this round re-embodies the
   protected-metadata spelling algebra and the logical symlink
   walk under upstream names, cross-checking the verified
   production bodies (Codex_sandbox_policy, Codex_bwrap) on
   shared scenarios, including a live scratch tree.

   54 bodies: protected names 6 (name table, exact-match gate,
   case variants stay unprotected, trailing-slash name stays
   unprotected, Path::file_name spellings, file_name None arms),
   spelling algebra 12 (repeated separators, interior CurDir,
   leading CurDir, ParentDir literal in components, starts_with
   component boundary, starts_with trailing-slash prefix, equal
   spellings, dotdot inequality, join absolute replaces, join
   trailing slash, absolutize ParentDir pop, absolutize pop at
   root), writable-root predicate 10 (inside writable, sibling
   prefix outside, read-only subpath, read-only spelling
   variants, lexical dotdot allowance labelled, protected
   metadata first component, nested metadata not first,
   protected entry spelling equality, root itself, relative
   path outside), default subpaths 8 (git dir, git missing,
   agents dir-only, codex missing protect flag, aws dir-only,
   dedup, git pointer plus resolved gitdir, dangling pointer),
   symlink/missing walk 10 (logical ParentDir pop, CurDir skip,
   pop at root, first writable symlink, non-writable symlink
   passed, missing component breaks walk, broken symlink is
   first missing, existing symlink target walks through,
   deny-read wording, read-only wording kept distinct),
   mask/daemon spelling 8 (missing protected kind, missing
   plain kind, trailing-slash missing equality, seal mode with
   writable descendant, seal mode without, daemon source at
   directory, daemon source spelling variants, daemon mask
   projection relative).

   Upstream allowances kept exactly, never tightened: the
   lexical WritableRoot predicate does not resolve ".." or
   symlinks ("/ws/sub/../.git/config" is lexically writable;
   the bwrap mount is the enforcement, and the interception
   probes assert the mount blocks that spelling), protected
   names are case-sensitive on Linux (".GIT" is a different
   directory), and a symlink component outside every writable
   root does not fail the deny-read plan.  platform_verified
   = false: plan-only 0, but the full platform argv stays
   unverified in this VM, never fake-green.  ococ overlap
   registered only: no ococ protected-path or symlink-walk
   code to reuse. *)

let platform_verified = false

let deepened_count = 54

module Pol = Codex_sandbox_policy
module Bw = Codex_bwrap

(* ---- permissions.rs protected metadata transcription ---- *)

let protected_metadata_path_names = [ ".git"; ".agents"; ".codex"; ".aws" ]

let is_protected_metadata_name name =
  List.mem name protected_metadata_path_names

(* Path::file_name: last Normal component; None for root, "..",
   and a bare CurDir. *)
let file_name path =
  let _, parts = Pol.path_components path in
  match List.rev parts with
  | last :: _ when last <> ".." && last <> "." -> Some last
  | _ -> None

(* ---- spelling algebra (Rust Path components/starts_with) ---- *)

let components = Pol.path_components
let starts_with = Pol.path_starts_with
let path_equal = Pol.path_equal
let join = Pol.join
let absolutize_normalize = Pol.absolutize_normalize

(* ---- protocol.rs WritableRoot transcription ---- *)

type writable_root = {
  root : string;
  read_only_subpaths : string list;
  protected_entries : string list;
  protected_metadata_names : string list;
}

let path_contains_protected_metadata_name wr path =
  if not (starts_with path wr.root) then false
  else
    let _, root_parts = components wr.root in
    let _, path_parts = components path in
    let rec drop n parts =
      if n = 0 then parts
      else match parts with [] -> [] | _ :: rest -> drop (n - 1) rest
    in
    match drop (List.length root_parts) path_parts with
    | [] -> false
    | first :: _ -> List.mem first wr.protected_metadata_names

let is_path_writable wr path =
  starts_with path wr.root
  && not
       (List.exists (fun sub -> starts_with path sub) wr.read_only_subpaths)
  && not (List.exists (path_equal path) wr.protected_entries)
  && not (path_contains_protected_metadata_name wr path)

(* ---- default_read_only_subpaths decision table (pure) ---- *)

type subpath_facts = {
  git_is_dir : bool;
  git_is_file : bool;
  gitdir_target : string option;
  agents_is_dir : bool;
  codex_is_dir : bool;
  aws_is_dir : bool;
  protect_missing_dot_codex : bool;
}

let default_subpaths ~root facts =
  let acc = ref [] in
  let push p = acc := !acc @ [ p ] in
  if facts.git_is_dir || facts.git_is_file then begin
    (match (facts.git_is_file, facts.gitdir_target) with
     | true, Some target -> push target
     | _ -> ());
    push (join root ".git")
  end;
  if facts.agents_is_dir then push (join root ".agents");
  if facts.protect_missing_dot_codex || facts.codex_is_dir then
    push (join root ".codex");
  if facts.aws_is_dir then push (join root ".aws");
  Pol.dedup_paths !acc

(* ---- bwrap.rs logical component walk ---- *)

(* CurDir skipped, ParentDir pops, Normal pushes; the accumulated
   path after each Normal component, in order. *)
let logical_walk path =
  let absolute = Pol.is_absolute path in
  let raw =
    String.split_on_char '/' path |> List.filter (fun c -> c <> "")
  in
  let rec go current acc = function
    | [] -> List.rev acc
    | "." :: rest -> go current acc rest
    | ".." :: rest ->
        let popped =
          match List.rev current with [] -> [] | _ :: rev -> List.rev rev
        in
        go popped acc rest
    | part :: rest ->
        let current = current @ [ part ] in
        go current
          (((if absolute then "/" else "") ^ String.concat "/" current)
           :: acc)
          rest
  in
  go [] [] raw

let is_symlink path =
  try (Unix.lstat path).Unix.st_kind = Unix.S_LNK with _ -> false

let first_writable_symlink ~writable_roots path =
  let rec go = function
    | [] -> None
    | current :: rest ->
        if not (try ignore (Unix.lstat current); true with _ -> false)
        then None
        else if
          is_symlink current
          && List.exists (fun root -> starts_with current root) writable_roots
        then Some current
        else go rest
  in
  go (logical_walk path)

let find_first_non_existent_component path =
  let rec go = function
    | [] -> None
    | current :: rest ->
        if Pol.path_exists current then go rest else Some current
  in
  go (logical_walk path)

let validate_unreadable_root ~writable_roots path =
  match first_writable_symlink ~writable_roots path with
  | Some symlink ->
      Error
        (Printf.sprintf
           "cannot enforce sandbox deny-read path %s because it crosses \
            writable symlink %s"
           path symlink)
  | None -> Ok ()

(* ---- mask kind / seal mode / daemon projection decisions ---- *)

type mask_kind = Empty_file_mask | Empty_directory_mask

(* mask_empty kind for a missing component: protected metadata
   names get the empty-directory mask, everything else the
   empty-file mask. *)
let missing_mask_kind missing =
  match file_name missing with
  | Some name when is_protected_metadata_name name -> Empty_directory_mask
  | _ -> Empty_file_mask

(* append_existing_unreadable_path_args seal mode. *)
let seal_mode ~has_writable_descendant =
  if has_writable_descendant then 0o111 else 0

(* finish_bind daemon arms over component semantics. *)
let daemon_source_rejected ~daemon_directories source =
  List.exists (fun dir -> starts_with source dir) daemon_directories

let daemon_mask_relative ~source daemon_directory =
  if not (starts_with daemon_directory source) then None
  else
    let _, source_parts = components source in
    let _, dir_parts = components daemon_directory in
    let rec drop n parts =
      if n = 0 then parts
      else match parts with [] -> [] | _ :: rest -> drop (n - 1) rest
    in
    match drop (List.length source_parts) dir_parts with
    | [] -> None
    | relative -> Some (String.concat "/" relative)

(* ---- live scratch tree ---- *)

let scratch =
  let base = Filename.temp_file "occx-r63-spelling-" ".tmp" in
  Unix.unlink base;
  Unix.mkdir base 0o755;
  base

let ws = Filename.concat scratch "ws"
let outside = Filename.concat scratch "outside"
let inner = Filename.concat ws "inner"

let write_file path contents =
  let oc = open_out path in
  output_string oc contents;
  close_out oc

let () =
  Unix.mkdir ws 0o755;
  Unix.mkdir outside 0o755;
  Unix.mkdir inner 0o755;
  Unix.mkdir (Filename.concat ws ".git") 0o755;
  Unix.mkdir (Filename.concat ws ".agents") 0o755;
  write_file (Filename.concat ws ".git/config") "keep\n";
  write_file (Filename.concat outside "victim.txt") "keep\n";
  (* alias leaves the writable root; inner/link is the writable
     symlink the logical path ws/alias/../inner/link crosses. *)
  Unix.symlink outside (Filename.concat ws "alias");
  Unix.symlink outside (Filename.concat inner "link");
  Unix.symlink
    (Filename.concat scratch "no-such-target")
    (Filename.concat ws "broken")

let wr_full =
  { root = "/ws";
    read_only_subpaths = [ "/ws/.git"; "/ws/.codex" ];
    protected_entries = [ "/ws/keep.txt" ];
    protected_metadata_names = protected_metadata_path_names }

let production_wr =
  { Pol.root = "/ws";
    read_only_subpaths = [ "/ws/.git"; "/ws/.codex" ];
    protected_entries = [ "/ws/keep.txt" ];
    protected_metadata_names = protected_metadata_path_names }

let facts_none =
  { git_is_dir = false;
    git_is_file = false;
    gitdir_target = None;
    agents_is_dir = false;
    codex_is_dir = false;
    aws_is_dir = false;
    protect_missing_dot_codex = false }

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let mount_dests mounts =
  List.map (fun m -> (m.Bw.dest, m.Bw.op)) mounts

let negative_probes =
  [ probe "protected name table exact"
      (protected_metadata_path_names
       = Pol.protected_metadata_path_names
       && List.length protected_metadata_path_names = 4);
    probe "protected name exact match"
      (List.for_all is_protected_metadata_name protected_metadata_path_names
       && List.for_all Pol.is_protected_metadata_name
            protected_metadata_path_names);
    probe "protected name case variants unprotected"
      (not (is_protected_metadata_name ".GIT")
       && not (Pol.is_protected_metadata_name ".Git")
       && not (is_protected_metadata_name ".CODEX"));
    probe "protected name trailing slash unprotected"
      (not (is_protected_metadata_name ".git/")
       && not (Pol.is_protected_metadata_name ".git/"));
    probe "file name spellings"
      (file_name "/ws/.codex/" = Some ".codex"
       && Bw.file_name_of_path "/ws/.codex/" = Some ".codex"
       && Bw.file_name_of_path "/ws//.git//" = Some ".git"
       && Bw.file_name_of_path "/ws/./.aws/." = Some ".aws"
       && Bw.file_name_of_path ".agents" = Some ".agents");
    probe "file name none arms"
      (file_name "/" = None && Bw.file_name_of_path "/" = None
       && Bw.file_name_of_path "/ws/.." = None
       && Bw.file_name_of_path "." = None
       && Bw.file_name_of_path "" = None);
    probe "components repeated separators"
      (components "/a//b///c" = (true, [ "a"; "b"; "c" ])
       && components "//a" = (true, [ "a" ]));
    probe "components interior curdir dropped"
      (components "/a/./b/." = (true, [ "a"; "b" ])
       && components "a/./b" = (false, [ "a"; "b" ]));
    probe "components leading curdir kept"
      (components "./a" = (false, [ "."; "a" ])
       && components "." = (false, [ "." ])
       && components "./" = (false, [ "." ]));
    probe "components parentdir literal"
      (components "/a/../b" = (true, [ "a"; ".."; "b" ])
       && components "../a" = (false, [ ".."; "a" ]));
    probe "starts with component boundary"
      (starts_with "/ws/a" "/ws" && not (starts_with "/ws2/a" "/ws")
       && not (starts_with "/ws" "/ws/a") && starts_with "/ws" "/ws");
    probe "starts with trailing slash prefix"
      (starts_with "/ws/.git/config" "/ws/.git/"
       && starts_with "/ws/.git/config" "/ws//.git"
       && starts_with "/ws/.git/config" "/ws/./.git");
    probe "path equal spellings"
      (path_equal "/ws/.git/" "/ws//.git"
       && path_equal "/ws/./.git" "/ws/.git"
       && not (path_equal "/ws/.git" "/ws/.git2"));
    probe "path equal dotdot differs"
      (not (path_equal "/ws/sub/../.git" "/ws/.git")
       && starts_with "/ws/sub/../.git" "/ws");
    probe "join absolute replaces"
      (join "/ws" "/etc" = "/etc" && join "" "a" = "a"
       && join "/" ".git" = "/.git");
    probe "join trailing slash"
      (join "/ws/" ".git" = "/ws/.git" && join "/ws" ".git" = "/ws/.git");
    probe "absolutize parentdir pop"
      (absolutize_normalize "/ws/sub/../.git" = "/ws/.git"
       && absolutize_normalize "/ws/./a//b" = "/ws/a/b");
    probe "absolutize pop at root stays"
      (absolutize_normalize "/../etc" = "/etc"
       && absolutize_normalize "/" = "/"
       && absolutize_normalize "/ws/.." = "/");
    probe "writable inside root"
      (is_path_writable wr_full "/ws/src/main.ml"
       && Pol.writable_root_is_path_writable production_wr "/ws/src/main.ml");
    probe "writable sibling prefix outside"
      (not (is_path_writable wr_full "/ws2/src")
       && not (Pol.writable_root_is_path_writable production_wr "/ws2/src"));
    probe "writable read-only subpath denied"
      (not (is_path_writable wr_full "/ws/.git/config")
       && not
            (Pol.writable_root_is_path_writable production_wr
               "/ws/.git/config"));
    probe "writable read-only spelling variants denied"
      (not (is_path_writable wr_full "/ws//.git//config")
       && not (is_path_writable wr_full "/ws/./.codex/config")
       && not
            (Pol.writable_root_is_path_writable production_wr
               "/ws//.git//config"));
    probe "writable lexical dotdot allowance labelled"
      ((* Lexical predicate only; the bwrap mount blocks this
          spelling for real (interception probes). *)
       is_path_writable wr_full "/ws/sub/../.git/config"
       && Pol.writable_root_is_path_writable production_wr
            "/ws/sub/../.git/config");
    probe "writable protected metadata first component"
      (not (is_path_writable wr_full "/ws/.agents/x")
       && not (is_path_writable wr_full "/ws/.aws/credentials")
       && not
            (Pol.writable_root_is_path_writable production_wr "/ws/.aws/x"));
    probe "writable nested metadata not first"
      (is_path_writable wr_full "/ws/sub/.git/config"
       && Pol.writable_root_is_path_writable production_wr
            "/ws/sub/.git/config");
    probe "writable protected entry spelling equality"
      (not (is_path_writable wr_full "/ws//keep.txt")
       && not (is_path_writable wr_full "/ws/./keep.txt")
       && is_path_writable wr_full "/ws/keep.txt.bak");
    probe "writable root itself"
      (is_path_writable wr_full "/ws"
       && Pol.writable_root_is_path_writable production_wr "/ws/");
    probe "writable relative path outside"
      (not (is_path_writable wr_full "ws/src")
       && not (is_path_writable wr_full "./ws/src"));
    probe "default subpaths git dir"
      (default_subpaths ~root:ws { facts_none with git_is_dir = true }
       = [ Filename.concat ws ".git" ]
       && Pol.default_read_only_subpaths_for_writable_root
            ~writable_root:ws ~protect_missing_dot_codex:false
          = [ Filename.concat ws ".git"; Filename.concat ws ".agents" ]);
    probe "default subpaths git missing unprotected"
      (default_subpaths ~root:"/nope-r63" facts_none = []
       && Pol.default_read_only_subpaths_for_writable_root
            ~writable_root:"/nope-r63" ~protect_missing_dot_codex:false
          = []);
    probe "default subpaths agents dir only"
      (default_subpaths ~root:"/r" { facts_none with agents_is_dir = true }
       = [ "/r/.agents" ]);
    probe "default subpaths codex missing protect flag"
      (default_subpaths ~root:"/r"
         { facts_none with protect_missing_dot_codex = true }
       = [ "/r/.codex" ]
       && default_subpaths ~root:"/r" { facts_none with codex_is_dir = true }
          = [ "/r/.codex" ]);
    probe "default subpaths aws dir only"
      (default_subpaths ~root:"/r" { facts_none with aws_is_dir = true }
       = [ "/r/.aws" ]);
    probe "default subpaths dedup"
      (Pol.dedup_paths [ "/r/.git"; "/r/.git"; "/r/.aws" ]
       = [ "/r/.git"; "/r/.aws" ]);
    probe "default subpaths git pointer plus gitdir"
      (default_subpaths ~root:"/r"
         { facts_none with
           git_is_file = true;
           gitdir_target = Some "/elsewhere/gitdir" }
       = [ "/elsewhere/gitdir"; "/r/.git" ]);
    probe "default subpaths dangling pointer"
      (default_subpaths ~root:"/r"
         { facts_none with git_is_file = true; gitdir_target = None }
       = [ "/r/.git" ]);
    probe "logical walk parentdir pop"
      (logical_walk "/ws/alias/../inner/link"
       = [ "/ws"; "/ws/alias"; "/ws/inner"; "/ws/inner/link" ]
       && Bw.logical_component_paths "/ws/alias/../inner/link"
          = logical_walk "/ws/alias/../inner/link");
    probe "logical walk curdir skip"
      (Bw.logical_component_paths "/ws/./inner//link"
       = [ "/ws"; "/ws/inner"; "/ws/inner/link" ]);
    probe "logical walk pop at root"
      (Bw.logical_component_paths "/../etc/passwd" = [ "/etc"; "/etc/passwd" ]
       && Bw.logical_component_paths "/ws/../../etc" = [ "/ws"; "/etc" ]);
    probe "first writable symlink logical pop"
      (let path = Filename.concat ws "alias/../inner/link/secret" in
       first_writable_symlink ~writable_roots:[ inner ] path
       = Some (Filename.concat inner "link")
       && Bw.validate_unreadable_paths ~writable_roots:[ inner ] [ path ]
          = Error
              (Printf.sprintf
                 "cannot enforce sandbox deny-read path %s because it \
                  crosses writable symlink %s"
                 path (Filename.concat inner "link")));
    probe "non-writable symlink passed"
      (let path = Filename.concat ws "alias/victim.txt" in
       first_writable_symlink ~writable_roots:[ inner ] path = None
       && Bw.validate_unreadable_paths ~writable_roots:[ inner ] [ path ]
          = Ok ());
    probe "missing component breaks symlink walk"
      (let path = Filename.concat ws "no-such-dir/../inner/link/secret" in
       (* Logical walk reaches inner/link, but the missing
          no-such-dir component breaks the walk first (upstream
          symlink_metadata Err arm). *)
       first_writable_symlink ~writable_roots:[ inner ] path = None
       && Bw.validate_unreadable_paths ~writable_roots:[ inner ] [ path ]
          = Ok ());
    probe "broken symlink first missing"
      (find_first_non_existent_component (Filename.concat ws "broken/x")
       = Some (Filename.concat ws "broken")
       && Bw.first_missing_component (Filename.concat ws "broken/x")
          = Some (Filename.concat ws "broken"));
    probe "existing symlink target walks through"
      (Bw.first_missing_component
         (Filename.concat inner "link/no-such-file")
       = Some (Filename.concat inner "link/no-such-file"));
    probe "first missing logical pop"
      (let path = Filename.concat ws "alias/../inner/no-such" in
       Bw.first_missing_component path
       = Some (Filename.concat inner "no-such"));
    probe "deny-read wording exact"
      (match
         validate_unreadable_root ~writable_roots:[ inner ]
           (Filename.concat inner "link/secret")
       with
       | Error message ->
           message
           = Printf.sprintf
               "cannot enforce sandbox deny-read path %s because it \
                crosses writable symlink %s"
               (Filename.concat inner "link/secret")
               (Filename.concat inner "link")
       | Ok () -> false);
    probe "missing protected mask kind"
      (missing_mask_kind "/ws/.codex" = Empty_directory_mask
       && missing_mask_kind "/ws/.codex/" = Empty_directory_mask);
    probe "missing plain mask kind"
      (missing_mask_kind "/ws/secret.txt" = Empty_file_mask
       && missing_mask_kind "/ws/.gitignore" = Empty_file_mask);
    probe "missing trailing slash mask equality"
      (let masks =
         Bw.missing_unreadable_mask_mounts ~writable_roots:[ ws ]
           [ Filename.concat ws "secret63/" ]
       in
       mount_dests masks
       = [ (Filename.concat ws "secret63", Bw.Empty_file) ]);
    probe "plan missing codex trailing slash dir mask"
      (let plan =
         { Bw.read_roots = None;
           writable_roots =
             [ { Pol.root = ws;
                 read_only_subpaths = [ Filename.concat ws ".codex/" ];
                 protected_entries = [];
                 protected_metadata_names = [] } ];
           unreadable_paths = [] }
       in
       let mounts =
         Bw.filesystem_plan_mounts plan
           { Bw.default_bwrap_options with mount_proc = false }
       in
       List.exists
         (fun m ->
           m.Bw.dest = Filename.concat ws ".codex/"
           && m.Bw.op = Bw.Tmpfs (Some 0o555))
         mounts);
    probe "seal mode writable descendant spelling"
      (seal_mode ~has_writable_descendant:true = 0o111
       && seal_mode ~has_writable_descendant:false = 0
       &&
       let masks =
         Bw.unreadable_mask_mounts
           ~writable_roots:[ Filename.concat ws "inner" ]
           [ ws ^ "/" ]
       in
       List.exists
         (fun m -> m.Bw.op = Bw.Tmpfs (Some 0o111))
         masks);
    probe "daemon source at directory rejected"
      (daemon_source_rejected ~daemon_directories:[ "/tmp/codex-daemon-1" ]
         "/tmp/codex-daemon-1"
       && daemon_source_rejected
            ~daemon_directories:[ "/tmp/codex-daemon-1" ]
            "/tmp/codex-daemon-1/sock");
    probe "daemon source spelling variants rejected"
      (daemon_source_rejected ~daemon_directories:[ "/tmp/codex-daemon-1" ]
         "/tmp//codex-daemon-1/"
       && daemon_source_rejected
            ~daemon_directories:[ "/tmp/codex-daemon-1" ]
            "/tmp/./codex-daemon-1"
       && not
            (daemon_source_rejected
               ~daemon_directories:[ "/tmp/codex-daemon-1" ]
               "/tmp/codex-daemon-12"));
    probe "daemon mask projection relative"
      (daemon_mask_relative ~source:"/tmp" "/tmp/codex-daemon-1"
       = Some "codex-daemon-1"
       && daemon_mask_relative ~source:"/tmp/" "/tmp//codex-daemon-1"
          = Some "codex-daemon-1"
       && daemon_mask_relative ~source:"/var" "/tmp/codex-daemon-1" = None);
    probe "daemon live spelling rejected"
      (let dir = Bw.daemon_socket_directory () in
       Bw.apply_daemon_masks ~mask_wslg_distro:false
         [ Bw.at (Bw.Read (Bw.Path (dir ^ "/"))) (dir ^ "/") ]
       = Error "app-server socket directory cannot be a sandbox mount root"
       && Bw.apply_daemon_masks ~mask_wslg_distro:false
            [ Bw.at
                (Bw.Read (Bw.Path (Filename.dirname dir ^ "//"
                                    ^ Filename.basename dir)))
                dir ]
          = Error
              "app-server socket directory cannot be a sandbox mount root");
    probe "daemon live mask projection spelling"
      (let dir = Bw.daemon_socket_directory () in
       let parent = Filename.dirname dir in
       match
         Bw.apply_daemon_masks ~mask_wslg_distro:false
           [ Bw.at (Bw.Write (Bw.Path (parent ^ "/"))) (parent ^ "/") ]
       with
       | Ok mounts ->
           List.exists
             (fun m ->
               m.Bw.dest = dir && m.Bw.op = Bw.Tmpfs (Some 0))
             mounts
       | Error _ -> false);
  ]

let negative_probes_pass =
  List.for_all (fun p -> p.probe_passed) negative_probes
