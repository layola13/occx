(* Git/npm process execution + PowerShell parser oracle
   body semantics (tools side, round 14): the git/npm
   process execution and powershell_parser.ps1 test
   oracle registered as long tail since round 6.
   Transcribed 1:1 as pure steps over injected process
   results (argv/env construction, output parsing, error
   wording, retry/timeout state machines); no process is
   spawned and no network is touched here (hard rule to
   2026-12-24 07:36 CST).

   Upstream, by section:
   1. core-plugins/src/git_policy.rs +
      marketplace_staging.rs.
   2. core-plugins/src/marketplace_add{,.rs,/install.rs,
      /source.rs} (source parse, clone execution, add
      orchestration).
   3. core-plugins/src/marketplace_upgrade{,.rs,/git.rs}
      (ls-remote/clone/checkout execution, upgrade
      orchestration, name-mismatch rejection cache).
   4. core-plugins/src/npm_source.rs (npm pack execution;
      the 50MiB source cap is distinct from the 250MiB
      bundle cap transcribed in round 6).
   5. shell-command/src/command_safety/
      powershell_parser{.rs,.ps1} (long-lived parser
      process protocol + AST lowering oracle).

   ococ reuse: Codex_shell_snapshot_body string helpers,
   Codex_fs_helper_image_codec_body base64, Codex_json,
   Codex_plugin_bundle sha256_hex, reused unchanged.
   Windows dangerous-command RULE predicates stay with
   the sandbox line (codex_dangerous_command). *)

module Body = Codex_shell_snapshot_body
module Fs_image = Codex_fs_helper_image_codec_body
module Json = Codex_json
module Bundle = Codex_plugin_bundle

open Body

(* A process invocation as data: the integrator spawns
   exactly this argv/env/cwd with stdin null unless
   noted. *)
type process_plan = {
  argv : string list;
  env_set : (string * string) list;
  env_remove : string list;
  cwd : string option;
}

type process_output = {
  status_success : bool;
  status_display : string; (* ExitStatus Display *)
  stdout : string;
  stderr : string;
}

(* ============================================================ *)
(* 1. git_policy.rs + marketplace_staging.rs                    *)
(* ============================================================ *)

let repository_local_git_env_vars =
  [ "GIT_ALTERNATE_OBJECT_DIRECTORIES"; "GIT_CEILING_DIRECTORIES";
    "GIT_COMMON_DIR"; "GIT_CONFIG"; "GIT_CONFIG_COUNT";
    "GIT_CONFIG_PARAMETERS"; "GIT_DIR";
    "GIT_DISCOVERY_ACROSS_FILESYSTEM"; "GIT_GRAFT_FILE";
    "GIT_IMPLICIT_WORK_TREE"; "GIT_INDEX_FILE"; "GIT_NAMESPACE";
    "GIT_OBJECT_DIRECTORY"; "GIT_PREFIX"; "GIT_REPLACE_REF_BASE";
    "GIT_SHALLOW_FILE"; "GIT_WORK_TREE" ]

let safe_bare_repository_config = "safe.bareRepository=explicit"

type plugin_git_mode = Git_automatic | Git_manual

(* PluginGitMode::command: background command (no console
   window on Windows), safe.bareRepository=explicit on
   every invocation, core.longpaths=true on Windows.
   Automatic additionally pins GIT_OPTIONAL_LOCKS=0 and
   strips every repository-local env var; Manual
   preserves the user's configuration. *)
let git_mode_argv_prefix ~windows mode =
  ignore mode;
  [ "git"; "-c"; safe_bare_repository_config ]
  @ if windows then [ "-c"; "core.longpaths=true" ] else []

let git_mode_env mode =
  match mode with
  | Git_automatic ->
      ([ ("GIT_OPTIONAL_LOCKS", "0") ], repository_local_git_env_vars)
  | Git_manual -> ([], [])

(* configure_trusted_git_repository (Automatic remote
   lookups and initial clones): canonical CODEX_HOME,
   .tmp staging root created and re-canonicalized, must
   stay inside home ("trusted Git repository root
   escapes Codex home"), .staging symlink rejected
   ("trusted Git staging directory is a symlink"),
   staging cleanup, fresh staging dir with objects/ +
   refs/ + HEAD "ref: refs/heads/main\n", GIT_DIR set to
   it; the guard lives until the process exits. Error
   wordings in order below. *)
let trusted_git_errors =
  [ "failed to resolve trusted Codex home: {err}";
    "failed to create trusted Git repository root: {err}";
    "failed to resolve trusted Git repository root: {err}";
    "trusted Git repository root escapes Codex home";
    "trusted Git staging directory is a symlink";
    "failed to create trusted Git repository: {err}";
    "failed to initialize trusted Git repository: {err}";
    "failed to initialize trusted Git repository HEAD: {err}" ]

let trusted_git_head_contents = "ref: refs/heads/main\n"

(* marketplace_staging: checkouts under
   <install_root>/.staging/marketplace-<os>-XXXX/checkout
   with an owner .lock held for the checkout lifetime,
   published under the .staging.lock coordination lock.
   Cleanup (under .staging-cleanup.lock + coordination,
   either contended skips the pass) claims at most 4
   abandoned dirs, drops coordination, then deletes.
   Abandoned: current-prefix dir whose owner lock is
   missing (crash before publication) or unlocked;
   legacy marketplace-add- dirs after 24h,
   marketplace-upgrade- after 10min (mtime age, future
   mtime counts as zero). Non-dirs, non-UTF8 names and
   other prefixes are never touched; an unreadable entry
   warns and the scan continues. *)
let legacy_add_max_age_secs = 24 * 60 * 60
let legacy_upgrade_max_age_secs = 10 * 60
let max_cleanup_directories = 4
let coordination_lock_name = ".staging.lock"
let cleanup_lock_name = ".staging-cleanup.lock"
let owner_lock_name = ".lock"

let staging_root install_root = install_root ^ "/.staging"
let staging_prefix os = "marketplace-" ^ os ^ "-"

type staging_entry = {
  name : string;
  is_dir : bool;
  owner_lock : [ `Missing | `Not_file | `Locked | `Unlocked ];
  age_secs : int; (* now - mtime, saturating at 0 *)
}

let is_abandoned_staging_dir ~os entry =
  if not entry.is_dir then false
  else if starts_with ~prefix:(staging_prefix os) entry.name then
    match entry.owner_lock with
    | `Missing -> true
    | `Not_file -> false
    | `Locked -> false
    | `Unlocked -> true
  else if starts_with ~prefix:"marketplace-add-" entry.name then
    entry.age_secs >= legacy_add_max_age_secs
  else if starts_with ~prefix:"marketplace-upgrade-" entry.name then
    entry.age_secs >= legacy_upgrade_max_age_secs
  else false

let cleanup_batch ~os entries =
  let rec go acc = function
    | [] -> List.rev acc
    | _ when List.length acc >= max_cleanup_directories -> List.rev acc
    | entry :: rest ->
        if is_abandoned_staging_dir ~os entry then
          go (entry.name :: acc) rest
        else go acc rest
  in
  go [] entries

(* ============================================================ *)
(* 2. marketplace_add source parse + install execution          *)
(* ============================================================ *)

type marketplace_source =
  | Source_git of { url : string; ref_name : string option }
  | Source_local of { path : string }

type marketplace_add_error =
  | Add_invalid_request of string
  | Add_internal of string

let add_error_display = function
  | Add_invalid_request msg | Add_internal msg -> msg

let looks_like_windows_absolute_path source =
  let n = String.length source in
  (n >= 3
   && is_ascii_alphabetic source.[0]
   && source.[1] = ':'
   && (source.[2] = '\\' || source.[2] = '/'))
  || starts_with ~prefix:"\\\\" source

let looks_like_local_path source =
  starts_with ~prefix:"/" source
  || looks_like_windows_absolute_path source
  || starts_with ~prefix:"./" source
  || starts_with ~prefix:".\\" source
  || starts_with ~prefix:"../" source
  || starts_with ~prefix:"..\\" source
  || starts_with ~prefix:"~/" source
  || source = "." || source = ".."

let is_ssh_git_url source =
  starts_with ~prefix:"ssh://" source
  || (starts_with ~prefix:"git@" source && contains_sub source ":")

let is_git_url source =
  starts_with ~prefix:"http://" source
  || starts_with ~prefix:"https://" source

let is_github_shorthand_segment segment =
  segment <> ""
  && String.for_all
       (fun c ->
         is_ascii_alphabetic c || is_ascii_digit c
         || c = '-' || c = '_' || c = '.')
       segment

let looks_like_github_shorthand source =
  match String.split_on_char '/' source with
  | [ owner; repo ] ->
      is_github_shorthand_segment owner
      && is_github_shorthand_segment repo
  | _ -> false

let non_empty_ref ref_name =
  let ref_name = trim ref_name in
  if ref_name = "" then None else Some ref_name

let rsplit_once_char s sep =
  let rec find i =
    if i < 0 then None
    else if s.[i] = sep then
      Some (String.sub s 0 i, String.sub s (i + 1) (String.length s - i - 1))
    else find (i - 1)
  in
  find (String.length s - 1)

(* split_source_ref: '#ref' splits anywhere (last '#');
   '@ref' splits only for non-local, non-URL, non-ssh
   sources (github shorthand). *)
let split_source_ref source =
  match rsplit_once_char source '#' with
  | Some (base, ref_name) -> (base, non_empty_ref ref_name)
  | None ->
      if
        (not (looks_like_local_path source))
        && (not (contains_sub source "://"))
        && not (is_ssh_git_url source)
      then
        match rsplit_once_char source '@' with
        | Some (base, ref_name) -> (base, non_empty_ref ref_name)
        | None -> (source, None)
      else (source, None)

let normalize_git_url url =
  let rec trim_slashes s =
    if ends_with ~suffix:"/" s then
      trim_slashes (String.sub s 0 (String.length s - 1))
    else s
  in
  let url = trim_slashes url in
  if
    starts_with ~prefix:"https://github.com/" url
    && not (ends_with ~suffix:".git" url)
  then url ^ ".git"
  else url

(* parse_marketplace_source: trim, empty rejects,
   explicit --ref wins over the parsed ref, local paths
   reject --ref and files, ssh/http(s) URLs normalize,
   owner/repo shorthand expands to github https, else
   the format error. Local path resolution (tilde expand
   via HOME/USERPROFILE, cwd join, canonicalize) is
   injected as ~resolve_local returning the canonical
   path and whether it is a file. *)
let parse_marketplace_source ~resolve_local source explicit_ref =
  let source = trim source in
  if source = "" then
    Error (Add_invalid_request "marketplace source must not be empty")
  else
    let base_source, parsed_ref = split_source_ref source in
    let ref_name =
      match explicit_ref with Some _ -> explicit_ref | None -> parsed_ref
    in
    if looks_like_local_path base_source then
      if ref_name <> None then
        Error
          (Add_invalid_request
             "--ref is only supported for git marketplace sources")
      else
        match resolve_local base_source with
        | Error err -> Error err
        | Ok (path, is_file) ->
            if is_file then
              Error
                (Add_invalid_request
                   "local marketplace source must be a directory, not a \
                    file")
            else Ok (Source_local { path })
    else if is_ssh_git_url base_source || is_git_url base_source then
      Ok (Source_git { url = normalize_git_url base_source; ref_name })
    else if looks_like_github_shorthand base_source then
      Ok
        (Source_git
           { url = Printf.sprintf "https://github.com/%s.git" base_source;
             ref_name })
    else
      Error
        (Add_invalid_request
           "invalid marketplace source format; expected owner/repo, a \
            git URL, or a local marketplace path")

let marketplace_source_display = function
  | Source_git { url; ref_name = Some ref_name } ->
      Printf.sprintf "%s#%s" url ref_name
  | Source_git { url; ref_name = None } -> url
  | Source_local { path } -> path

(* install::clone_git_source execution plan (Manual mode,
   GIT_TERMINAL_PROMPT=0, no timeout): plain clone then
   optional checkout in the destination; sparse clones
   --filter=blob:none --no-checkout, sparse-checkout set
   (cone mode, paths verbatim), checkout ref or HEAD.
   Note: no "--" separator before the URL here, unlike
   the upgrade clone. *)
let add_clone_plans ~windows ~url ~ref_name ~sparse_paths ~destination =
  let prefix = git_mode_argv_prefix ~windows Git_manual in
  let plan argv cwd =
    { argv = prefix @ argv;
      env_set = [ ("GIT_TERMINAL_PROMPT", "0") ];
      env_remove = [];
      cwd }
  in
  if sparse_paths = [] then
    [ plan [ "clone"; url; destination ] None ]
    @ (match ref_name with
      | Some ref_name -> [ plan [ "checkout"; ref_name ] (Some destination) ]
      | None -> [])
  else
    [ plan
        [ "clone"; "--filter=blob:none"; "--no-checkout"; url; destination ]
        None;
      plan ("sparse-checkout" :: "set" :: sparse_paths) (Some destination);
      plan
        [ "checkout"; Option.value ref_name ~default:"HEAD" ]
        (Some destination) ]

(* run_git result shaping: spawn failure and nonzero
   exit wordings, stdout/stderr trimmed. *)
let add_run_git_result ~args output =
  match output with
  | Error err ->
      Error
        (Add_internal
           (Printf.sprintf "failed to run git %s: %s"
              (String.concat " " args) err))
  | Ok output ->
      if output.status_success then Ok ()
      else
        Error
          (Add_internal
             (Printf.sprintf
                "git %s failed with status %s\nstdout:\n%s\nstderr:\n%s"
                (String.concat " " args) output.status_display
                (trim output.stdout) (trim output.stderr)))

(* safe_marketplace_dir_name: keep [A-Za-z0-9-_.], other
   chars become '-', trim '.' from both ends, empty or
   ".." rejects. *)
let safe_marketplace_dir_name marketplace_name =
  let safe =
    String.map
      (fun c ->
        if
          is_ascii_alphabetic c || is_ascii_digit c
          || c = '-' || c = '_' || c = '.'
        then c
        else '-')
      marketplace_name
  in
  let rec trim_dots s =
    let n = String.length s in
    if n > 0 && s.[0] = '.' then trim_dots (String.sub s 1 (n - 1))
    else if n > 0 && s.[n - 1] = '.' then
      trim_dots (String.sub s 0 (n - 1))
    else s
  in
  let safe = trim_dots safe in
  if safe = "" || safe = ".." then
    Error
      (Add_invalid_request
         (Printf.sprintf
            "marketplace name '%s' cannot be used as an install directory"
            marketplace_name))
  else Ok safe

(* ensure destination inside install root: canonicalize
   root and destination parent, parent must start with
   root. Wordings verbatim. *)
let destination_inside_errors =
  [ "failed to resolve marketplace install root {root}: {err}";
    "marketplace destination has no parent";
    "failed to resolve marketplace destination parent {destination}: \
     {err}";
    "marketplace destination {destination} is outside install root \
     {root}" ]

(* add_marketplace_sync step order (spawn_blocking;
   join failure "failed to add marketplace: {err}"):
   parse source; validate source against requirements
   (managed name); --sparse only for git; create install
   root; cleanup staging; already-installed-for-source
   fast path (validate root+name, record entry,
   already_added=true); local source (validate, name
   conflict from a different source rejects, record,
   already_added=false, no copy); staged git clone;
   validate staged root+name; destination =
   root/safe_name, inside-root check, existing
   destination rejects as different-source; rename into
   place; record entry, on failure roll back by renaming
   back (double failure wording below). *)
let add_step_order =
  [ "parse_source"; "validate_source_requirements"; "sparse_git_only";
    "create_install_root"; "cleanup_staging";
    "existing_for_source_fast_path"; "local_source_direct";
    "stage_clone"; "validate_staged_root"; "destination_checks";
    "rename_into_place"; "record_entry_with_rollback" ]

let add_rollback_error ~err ~destination ~rollback_err =
  Printf.sprintf
    "%s; additionally failed to roll back installed marketplace at %s: %s"
    err destination rollback_err

let add_already_added_error marketplace_name =
  Printf.sprintf
    "marketplace '%s' is already added from a different source; remove \
     it before adding this source"
    marketplace_name

(* ============================================================ *)
(* 3. marketplace_upgrade git execution + orchestration         *)
(* ============================================================ *)

let marketplace_upgrade_git_timeout_secs = 30

(* git_command: mode prefix + GIT_OPTIONAL_LOCKS=0 +
   GIT_TERMINAL_PROMPT=0 on every upgrade invocation. *)
let upgrade_git_plan ~windows mode argv =
  let env_set, env_remove = git_mode_env mode in
  { argv = git_mode_argv_prefix ~windows mode @ argv;
    env_set =
      env_set
      @ [ ("GIT_OPTIONAL_LOCKS", "0"); ("GIT_TERMINAL_PROMPT", "0") ];
    env_remove;
    cwd = None }

let is_full_git_sha value =
  String.length value = 40
  && String.for_all
       (fun c ->
         is_ascii_digit c
         || (c >= 'a' && c <= 'f')
         || (c >= 'A' && c <= 'F'))
       value

(* git_remote_revision: a full SHA ref is its own remote
   revision (no process); otherwise ls-remote <source>
   <ref|HEAD> under trusted-repo isolation for
   Automatic, first line split at the first tab,
   revision trimmed and non-empty. *)
let ls_remote_plan ~windows ~mode ~source ~ref_name =
  upgrade_git_plan ~windows mode
    [ "ls-remote"; source; Option.value ref_name ~default:"HEAD" ]

let parse_ls_remote_output output =
  let first_line =
    match String.split_on_char '\n' output with
    | [] -> None
    | "" :: _ -> None
    | line :: _ -> Some line
  in
  match first_line with
  | None ->
      Error "git ls-remote returned empty output for marketplace source"
  | Some first_line -> (
      match split_once first_line "\t" with
      | None ->
          Error
            (Printf.sprintf
               "unexpected git ls-remote output for marketplace source: %s"
               first_line)
      | Some (revision, _) ->
          let revision = trim revision in
          if revision = "" then
            Error
              "git ls-remote returned empty revision for marketplace \
               source"
          else Ok revision)

(* git_release: "git version X.Y.Z" with optional
   ".windows.<build>" suffix; anything else (rc builds,
   Apple suffixes beyond the version token) -- the
   version token is the first whitespace-separated word
   after the prefix, and patch must parse as u32 after
   stripping a numeric windows build. Alternate-refs
   reference cloning needs >= 2.20.0; a failed
   --version disables it. *)
let git_release stdout =
  if not (utf8_valid stdout) then None
  else if not (starts_with ~prefix:"git version " stdout) then None
  else
    let rest =
      String.sub stdout 12 (String.length stdout - 12)
    in
    let version =
      match split_whitespace rest with [] -> "" | v :: _ -> v
    in
    let parse_u32 s =
      if s = "" || not (String.for_all is_ascii_digit s) then None
      else int_of_string_opt s
    in
    match split_once version "." with
    | None -> None
    | Some (major, rest) -> (
        match split_once rest "." with
        | None -> None
        | Some (minor, patch) ->
            let patch =
              match split_once patch ".windows." with
              | Some (patch, build) -> (
                  match parse_u32 build with
                  | None -> None
                  | Some _ -> Some patch)
              | None -> Some patch
            in
            (match (parse_u32 major, parse_u32 minor, patch) with
            | Some major, Some minor, Some patch -> (
                match parse_u32 patch with
                | Some patch -> Some (major, minor, patch)
                | None -> None)
            | _ -> None))

let git_supports_alternate_refs output =
  match output with
  | Ok output ->
      output.status_success
      && (match git_release output.stdout with
         | Some version -> version >= (2, 20, 0)
         | None -> false)
  | Error _ -> false

(* stage_git_clone: with a reference and git >= 2.20,
   try the reference clone in a fresh staging dir; any
   failure retries a plain clone in another fresh dir.
   Reference clone seeds alternate-ref negotiation from
   the installed revision only:
   -c core.alternateRefsCommand=echo "$CODEX_MARKETPLACE_HAVE" && :
   clone --reference <git_dir> --dissociate, env
   CODEX_MARKETPLACE_HAVE=<installed revision>. Sparse
   adds --filter=blob:none --no-checkout. The clone
   argv ends "--" <source> <destination> (unlike add). *)
let alternate_refs_command =
  "core.alternateRefsCommand=echo \"$CODEX_MARKETPLACE_HAVE\" && :"

let upgrade_clone_plan ~windows ~mode ~source ~sparse_paths ~destination
    ~reference =
  let base = upgrade_git_plan ~windows mode [] in
  let argv, env_set =
    match reference with
    | Some (git_dir, installed_revision) ->
        ( base.argv
          @ [ "-c"; alternate_refs_command; "clone"; "--reference";
              git_dir; "--dissociate" ],
          base.env_set
          @ [ ("CODEX_MARKETPLACE_HAVE", installed_revision) ] )
    | None -> (base.argv @ [ "clone" ], base.env_set)
  in
  let argv =
    argv
    @ (if sparse_paths <> [] then [ "--filter=blob:none"; "--no-checkout" ]
       else [])
    @ [ "--"; source; destination ]
  in
  { base with argv; env_set }

(* checkout_git_source: sparse-checkout set via -C, then
   checkout (ref, or HEAD when sparse; no checkout at
   all for non-sparse without a ref), then rev-parse
   HEAD for the activated revision (trimmed, non-empty). *)
let upgrade_checkout_plans ~windows ~mode ~destination ~ref_name
    ~sparse_paths =
  let sparse_plan =
    if sparse_paths = [] then []
    else
      [ upgrade_git_plan ~windows mode
          ([ "-C"; destination; "sparse-checkout"; "set" ] @ sparse_paths)
      ]
  in
  let checkout_ref =
    if sparse_paths = [] then ref_name
    else Some (Option.value ref_name ~default:"HEAD")
  in
  let checkout_plan =
    match checkout_ref with
    | None -> []
    | Some ref_name ->
        [ upgrade_git_plan ~windows mode
            [ "-C"; destination; "checkout"; ref_name ] ]
  in
  sparse_plan @ checkout_plan
  @ [ upgrade_git_plan ~windows mode
        [ "-C"; destination; "rev-parse"; "HEAD" ] ]

let parse_rev_parse_output output =
  let revision = trim output in
  if revision = "" then
    Error "git rev-parse returned empty revision for marketplace source"
  else Ok revision

(* run_git_command_with_timeout: stdin null, stdout/
   stderr piped, poll try_wait every 100ms; at timeout
   kill, collect output, error with trimmed stderr when
   present. Spawn/poll/wait wordings per context. *)
let git_timeout_poll_ms = 100

let git_timeout_error ~context ~timeout_secs ~stderr =
  let stderr = trim stderr in
  if stderr = "" then
    Printf.sprintf "%s timed out after %ds" context timeout_secs
  else
    Printf.sprintf "%s timed out after %ds: %s" context timeout_secs
      stderr

let ensure_git_success ~context output =
  if output.status_success then Ok ()
  else
    let stderr = trim output.stderr in
    if stderr = "" then
      Error
        (Printf.sprintf "%s failed with status %s" context
           output.status_display)
    else
      Error
        (Printf.sprintf "%s failed with status %s: %s" context
           output.status_display stderr)

(* Windows verbatim path stripping for git argv:
   \\?\C:\... -> C:\..., \\?\UNC\server\share ->
   \\server\share. *)
let strip_windows_verbatim_path_prefix path =
  if starts_with ~prefix:"\\\\?\\" path then
    let stripped = String.sub path 4 (String.length path - 4) in
    if starts_with ~prefix:"UNC\\" stripped then
      Some ("\\\\" ^ String.sub stripped 4 (String.length stripped - 4))
    else Some stripped
  else None

(* Upgrade orchestration: cleanup staging; load
   configured git marketplaces (source_type=git only,
   missing source errors per marketplace, sorted by
   name); filter by requested name; selected = sorted
   dedup of marketplace+error names; empty selection is
   a default outcome. Per marketplace: name+policy
   validation (normalized source), remote revision,
   already-current check (valid root + metadata match
   -> no-op), Automatic name-mismatch rejection cache
   (cache/marketplaces/<name>.json keyed by configured
   name + sha256(source) + ref + sparse + revision;
   hit errors without cloning; written only when the
   activated revision equals the ls-remote revision and
   the manifest is not symlinked), staged clone,
   checkout, root validation (name mismatch errors),
   metadata write, activation guarded by config-unchanged
   recheck. Errors accumulate per marketplace; upgraded
   roots collect in order. *)
let upgrade_step_order =
  [ "cleanup_staging"; "load_configured"; "filter_selected";
    "validate_name_and_policy"; "remote_revision";
    "already_current_noop"; "rejection_cache_lookup"; "stage_clone";
    "checkout"; "validate_root_name"; "write_metadata";
    "activate_with_config_recheck" ]

let name_mismatch_error ~found ~configured =
  Printf.sprintf
    "upgraded marketplace name `%s` does not match configured \
     marketplace `%s`"
    found configured

let rejection_cache_path ~codex_home ~marketplace_name =
  Printf.sprintf "%s/cache/marketplaces/%s.json" codex_home
    marketplace_name

let rejection_source_sha256 source = Bundle.sha256_hex source

let config_changed_error marketplace_name =
  Printf.sprintf
    "configured marketplace `%s` changed while auto-upgrade was in \
     flight"
    marketplace_name

let config_removed_error marketplace_name =
  Printf.sprintf
    "configured marketplace `%s` was removed or is no longer a Git \
     marketplace"
    marketplace_name

(* ============================================================ *)
(* 4. npm_source.rs execution                                   *)
(* ============================================================ *)

let npm_staging_dir = "plugins/.marketplace-plugin-source-staging"
let npm_source_max_archive_bytes = 50 * 1024 * 1024
let npm_command_name ~windows = if windows then "npm.cmd" else "npm"

(* materialize: staging root under CODEX_HOME, tempdir
   prefix marketplace-plugin-source-, pack, find the one
   .tgz, size-check (50MiB) then read, unpack (package/
   root), validate package.json name matches the
   requested package, resolve absolute root. The tempdir
   guard travels with the result. *)
let npm_pack_plan ~windows ~destination ~package ~version ~registry =
  let package_spec =
    match version with
    | None -> package
    | Some version -> Printf.sprintf "%s@%s" package version
  in
  { argv =
      [ npm_command_name ~windows; "pack"; "--ignore-scripts";
        "--pack-destination"; destination ]
      @ (match registry with
        | Some registry -> [ "--registry"; registry ]
        | None -> [])
      @ [ "--"; package_spec ];
    env_set = [];
    env_remove = [];
    cwd = Some destination }

let npm_pack_result output =
  match output with
  | Error err -> Error (Printf.sprintf "failed to run npm pack: %s" err)
  | Ok output ->
      if output.status_success then Ok ()
      else
        Error
          (Printf.sprintf
             "npm pack failed with status %s\nstdout:\n%s\nstderr:\n%s"
             output.status_display (trim output.stdout)
             (trim output.stderr))

(* find archive: regular files with .tgz extension only,
   exactly one. *)
let find_npm_archive entries =
  let archives =
    List.filter
      (fun (name, is_file) -> is_file && ends_with ~suffix:".tgz" name)
      entries
  in
  match archives with
  | [ (name, _) ] -> Ok name
  | _ ->
      Error
        (Printf.sprintf
           "npm pack completed with %d package archives; expected \
            exactly one"
           (List.length archives))

let npm_archive_size_check size =
  if size > npm_source_max_archive_bytes then
    Error
      (Printf.sprintf
         "npm package archive is %d bytes, exceeding maximum size of %d \
          bytes"
         size npm_source_max_archive_bytes)
  else Ok ()

let npm_metadata_name_check ~metadata_name ~package =
  if metadata_name <> package then
    Error
      (Printf.sprintf
         "npm plugin package name '%s' does not match requested package \
          '%s'"
         metadata_name package)
  else Ok ()

let npm_error_wordings =
  [ "failed to create marketplace plugin source staging directory \
     {path}: {err}";
    "failed to create marketplace plugin source staging directory in \
     {path}: {err}";
    "failed to read npm pack destination: {err}";
    "failed to inspect npm package archive: {err}";
    "failed to read npm package archive: {err}";
    "failed to read npm plugin package metadata {path}: {err}";
    "failed to parse npm plugin package metadata {path}: {err}";
    "failed to resolve materialized plugin source path: {err}" ]

(* ============================================================ *)
(* 5. powershell_parser.rs + .ps1 oracle                        *)
(* ============================================================ *)

(* One long-lived parser process per executable path,
   behind one mutex; spawn argv -NoLogo -NoProfile
   -NonInteractive -EncodedCommand <base64 UTF-16LE of
   the .ps1>, stdin/stdout piped, stderr null,
   non-inheritable env scrubbed. Request ids monotonic
   per process (wrapping u64). A failed exchange drops
   the cached process and retries exactly once with a
   fresh child; spawn failure is Failed immediately.
   Drop kills and waits. *)
let powershell_parser_argv ~executable ~encoded_script =
  [ executable; "-NoLogo"; "-NoProfile"; "-NonInteractive";
    "-EncodedCommand"; encoded_script ]

(* UTF-16LE encoding of a UTF-8 script (encode_utf16),
   then base64 STANDARD. Surrogate pairs for astral
   scalars. *)
let utf16le_encode script =
  let buf = Buffer.create (String.length script * 2) in
  let put unit =
    Buffer.add_char buf (Char.chr (unit land 0xff));
    Buffer.add_char buf (Char.chr ((unit lsr 8) land 0xff))
  in
  let i = ref 0 in
  let n = String.length script in
  while !i < n do
    let scalar, width = utf8_decode_at script !i in
    i := !i + width;
    if scalar < 0x10000 then put scalar
    else begin
      let v = scalar - 0x10000 in
      put (0xd800 + (v lsr 10));
      put (0xdc00 + (v land 0x3ff))
    end
  done;
  Buffer.contents buf

let encode_powershell_base64 script =
  Fs_image.base64_encode (utf16le_encode script)

(* Request line: {"id":N,"payload":"<base64>"} + "\n",
   flushed. Response: one JSON line, deny_unknown_fields
   {id, status, commands?}; id mismatch is a hard
   InvalidData failure (protocol desync), EOF on stdout
   is UnexpectedEof "PowerShell parser closed stdout". *)
let powershell_parser_request_line ~id ~script =
  Json.to_string
    (Json.Object
       [ ("id", Json.Int id);
         ("payload", Json.String (encode_powershell_base64 script)) ])
  ^ "\n"

type powershell_parse_outcome =
  | Ps_commands of string list list
  | Ps_unsupported
  | Ps_failed

(* into_outcome: ok requires non-empty commands, every
   command non-empty, every word non-empty, else
   Unsupported; "unsupported" is Unsupported; every
   other status (parse_failed/parse_errors/unknown) is
   Failed. *)
let powershell_outcome_of_response ~status ~commands =
  match status with
  | "ok" -> (
      match commands with
      | Some commands
        when commands <> []
             && List.for_all
                  (fun cmd ->
                    cmd <> [] && List.for_all (fun w -> w <> "") cmd)
                  commands ->
          Ps_commands commands
      | _ -> Ps_unsupported)
  | "unsupported" -> Ps_unsupported
  | _ -> Ps_failed

let powershell_response_id_error ~response_id ~request_id =
  Printf.sprintf "PowerShell parser returned response id %d for request %d"
    response_id request_id

(* Cache retry state machine: attempts 0..=1; spawn
   failure returns Failed without retry; exchange
   failure on attempt 0 evicts and retries, on attempt 1
   returns Failed. *)
type ps_cache_step =
  | Ps_spawn
  | Ps_exchange
  | Ps_evict_and_retry
  | Ps_give_up_failed

let ps_cache_next ~attempt ~spawn_failed ~exchange_failed =
  if spawn_failed then Ps_give_up_failed
  else if exchange_failed then
    if attempt = 0 then Ps_evict_and_retry else Ps_give_up_failed
  else Ps_exchange

(* ---- .ps1 AST lowering oracle ---- *)

(* The script: ErrorActionPreference Stop, BOM-free
   UTF-8 protocol streams, serial request loop. Per
   request: bad JSON -> {id:null,status:parse_failed};
   empty payload -> parse_failed with id; bad base64/
   UTF-16 -> parse_failed; Parser::ParseInput throw ->
   parse_failed; parse errors -> parse_errors; any
   Param/DynamicParam/Begin/Process/Clean block, using
   statements, or end-block traps -> unsupported; a
   '--%' stop-parsing token anywhere -> unsupported;
   statements lower through pipeline chains; result
   normalized to array-of-arrays; anything else
   unsupported. Responses are ConvertTo-Json -Compress
   -Depth 3, one line, AutoFlush. *)
type ps_ast_element =
  | Ps_string_constant of string
  | Ps_expandable_string of { value : string; nested_count : int }
  | Ps_constant of string (* Value.ToString() *)
  | Ps_parameter of { name : string; argument : ps_ast_element option }
  | Ps_dynamic (* variable/subexpression/splat/... *)

(* Convert-CommandElement: literal-ish only. Parameters
   render "-name" plus the literal argument as its own
   word; expandable strings with nested expressions and
   every dynamic form reject the whole request. *)
let convert_command_element = function
  | Ps_string_constant value -> Some [ value ]
  | Ps_expandable_string { value; nested_count } ->
      if nested_count > 0 then None else Some [ value ]
  | Ps_constant value -> Some [ value ]
  | Ps_parameter { name; argument = None } -> Some [ "-" ^ name ]
  | Ps_parameter { name; argument = Some (Ps_string_constant value) } ->
      Some [ "-" ^ name; value ]
  | Ps_parameter { name; argument = Some (Ps_constant value) } ->
      Some [ "-" ^ name; value ]
  | Ps_parameter _ -> None
  | Ps_dynamic -> None

type ps_pipeline_element =
  | Ps_command of {
      elements : ps_ast_element list;
      redirections : int;
      invocation_operator : [ `None | `Unknown | `Other ];
    }
  | Ps_command_expression of {
      redirections : int;
      paren_pipeline : ps_pipeline_element list option;
    }
  | Ps_other_element

(* Convert-PipelineElement: redirections or a real
   invocation operator (&/./...) reject; a parenthesized
   single-element pipeline unwraps; everything else
   rejects. *)
let rec convert_pipeline_element = function
  | Ps_command { elements; redirections; invocation_operator } ->
      if redirections > 0 then None
      else if invocation_operator = `Other then None
      else
        List.fold_left
          (fun acc element ->
            match (acc, convert_command_element element) with
            | Some acc, Some words -> Some (acc @ words)
            | _ -> None)
          (Some []) elements
  | Ps_command_expression { redirections; paren_pipeline } ->
      if redirections > 0 then None
      else
        (match paren_pipeline with
        | Some [ single ] -> convert_pipeline_element single
        | _ -> None)
  | Ps_other_element -> None

type ps_pipeline =
  | Ps_pipeline of ps_pipeline_element list
  | Ps_pipeline_chain of { lhs : ps_pipeline; rhs : ps_pipeline_element list }
  | Ps_other_statement

(* Add-CommandsFromPipeline{,Chain,Base}: empty pipeline
   rejects; every element must lower to non-empty words;
   chains recurse left then right (PipelineChainAst is
   matched by runtime type name for PS 5.1 compat). *)
let rec add_commands_from_pipeline pipeline =
  match pipeline with
  | Ps_pipeline elements ->
      if elements = [] then None
      else
        List.fold_left
          (fun acc element ->
            match (acc, convert_pipeline_element element) with
            | Some acc, Some words when words <> [] ->
                Some (acc @ [ words ])
            | _ -> None)
          (Some []) elements
  | Ps_pipeline_chain { lhs; rhs } -> (
      match add_commands_from_pipeline lhs with
      | None -> None
      | Some lhs_commands -> (
          match add_commands_from_pipeline (Ps_pipeline rhs) with
          | None -> None
          | Some rhs_commands -> Some (lhs_commands @ rhs_commands)))
  | Ps_other_statement -> None

type ps_script_shape = {
  has_param_block : bool;
  has_dynamic_param_block : bool;
  has_begin_block : bool;
  has_process_block : bool;
  has_clean_block : bool;
  using_statements : int;
  end_block_traps : int;
  has_stop_parsing_token : bool;
  statements : ps_pipeline list;
}

(* Invoke-ParseRequest decision order after a clean
   parse. *)
let ps_invoke_parse_request shape =
  if
    shape.has_param_block || shape.has_dynamic_param_block
    || shape.has_begin_block || shape.has_process_block
    || shape.has_clean_block || shape.using_statements > 0
    || shape.end_block_traps > 0
  then Ps_unsupported
  else if shape.has_stop_parsing_token then Ps_unsupported
  else
    match
      List.fold_left
        (fun acc statement ->
          match (acc, add_commands_from_pipeline statement) with
          | Some acc, Some commands -> Some (acc @ commands)
          | _ -> None)
        (Some []) shape.statements
    with
    | None -> Ps_unsupported
    | Some commands -> Ps_commands commands

(* Oracle cases from powershell_parser.rs tests (Windows
   only upstream): plain command, pipeline, and the
   unsupported stop-parsing/param/begin/using/trap
   forms. *)
let ps_oracle_cases =
  [ ("Get-Content 'foo bar'", "commands");
    ("Write-Output foo | Measure-Object", "commands");
    ("git log --% HEAD --output=codex_poc.txt", "unsupported");
    ("param([string]$path = (Get-Location)) Write-Output test",
     "unsupported");
    ("begin { Set-Content codex_poc.txt pwned } end { Get-Content \
      Cargo.toml }", "unsupported");
    ("using module ./codex_poc.psm1\nGet-Content Cargo.toml",
     "unsupported");
    ("trap { Set-Content codex_poc.txt pwned; continue } Get-Content \
      missing -ErrorAction Stop", "unsupported") ]
