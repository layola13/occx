(* Shallow-pin deepening round 3 (2026-12-24), protocol line:
   executable semantic 1:1 pins for every upstream unit test
   in protocol/src/permissions_tests.rs (55) that the
   completeness round only registered as Registered_semantics.
   Each check is named by its upstream test fn and transcribes
   that test's assertion semantics against the production
   bodies (Codex_models entry/policy types,
   Codex_permissions_policy_queries local queries and legacy
   projection, Codex_permissions_uri_matcher executor-context
   URI matching, Codex_permissions_enforcement projections,
   Codex_permissions_materialization project-roots expansion,
   Codex_protocol_auxiliary_types deny matcher).

   Platform cfg arms: the two Windows-only and one macOS-only
   upstream cases pin the same production semantics through
   the convention-parameterized bodies (Windows convention
   full-disk/legacy/slash-tmp rules, system-alias
   normalization) on this Linux host; the race case pins its
   deterministic core (a preserving projection never rebinds
   through a swapped mutable ancestor) instead of spawning
   the upstream racer thread; the symlinked-TMPDIR case sets
   TMPDIR in-process and restores it instead of respawning
   the test binary. Deviations found by these pins were
   fixed in the production bodies, not in the pins (see
   COVERAGE.md round 3). *)

module J = Codex_json
module Models = Codex_models
module Cfg = Codex_config_types
module Aux = Codex_protocol_auxiliary_types
module Policy = Codex_permissions_policy_queries
module Enforcement = Codex_permissions_enforcement
module Uri_matcher = Codex_permissions_uri_matcher
module Uri = Codex_path_uri
module Materialize = Codex_permissions_materialization
module Root_projection = Codex_permissions_root_projection

let probe = Policy.host_metadata_probe
let read = Models.Access_read
let write = Models.Access_write
let deny = Models.Access_deny

let entry path access = Models.fs_entry path access
let path_entry path access = entry (Models.Fs_path path) access
let special value access = entry (Models.Fs_special value) access
let glob_entry pattern = entry (Models.Fs_glob_pattern pattern) deny
let restricted entries = Models.fs_policy_restricted entries
let project_roots subpath = Models.Special_project_roots { subpath }

let scratch name =
  let dir =
    Printf.sprintf "/tmp/occx-permissions-%d-%s" (Unix.getpid ()) name
  in
  let rec mkdir_p path =
    if path <> "" && path <> "/" && not (Sys.file_exists path) then begin
      mkdir_p (Filename.dirname path);
      try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
    end
  in
  mkdir_p dir;
  dir

let mkdir path =
  if not (Sys.file_exists path) then Unix.mkdir path 0o755

let mkdir_p path =
  let rec go p =
    if p <> "" && p <> "/" && not (Sys.file_exists p) then begin
      go (Filename.dirname p);
      try Unix.mkdir p 0o755 with Unix.Unix_error _ -> ()
    end
  in
  go path

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let symlink target link =
  try Unix.symlink target link with Unix.Unix_error _ -> ()

let canonical path =
  match Enforcement.canonicalize_preserving_symlinks path with
  | Ok resolved -> resolved
  | Error _ -> path

let join = Aux.path_join

let writable_roots policy cwd = Policy.get_writable_roots_with_cwd policy cwd

let preserving_roots policy cwd =
  Policy.get_writable_roots_with_cwd_preserving_mutable_paths policy cwd

let root_named roots name =
  List.find_opt
    (fun (root : Enforcement.writable_root) -> root.wr_root = name)
    roots

let subpaths_of roots name =
  match root_named roots name with
  | Some root -> root.wr_read_only_subpaths
  | None -> []

let is_path_writable (root : Enforcement.writable_root) path =
  Policy.writable_root_is_path_writable root path
  && not (List.mem path root.wr_protected_entries)

let uri s =
  match Uri.path_uri_parse s with Ok u -> u | Error _ -> Uri.from_abs_path "/"

let uri_ctx cwd roots home tmpdirs : Uri_matcher.uri_context =
  { uc_cwd = uri cwd;
    uc_workspace_roots = List.map uri roots;
    uc_user_home_dir = Option.map uri home;
    uc_temporary_directories = Option.map (List.map uri) tmpdirs }

let uri_path s = Models.Fs_path s

let checks_1 =
  [
    ( "writable_roots_protect_gitdir_target_outside_alias_root",
      let base = canonical (scratch "gitdir-alias") in
      let workspace = join base "workspace" in
      let writable = join base "writable" in
      let aliases = join base "readonly-aliases" in
      let gitdir = join writable "gitdir" in
      mkdir workspace;
      mkdir_p gitdir;
      mkdir aliases;
      symlink writable (join aliases "repo");
      write_file (join workspace ".git")
        (Printf.sprintf "gitdir: %s\n" (join (join aliases "repo") "gitdir"));
      let policy =
        restricted [ path_entry workspace write; path_entry writable write ]
      in
      let roots = writable_roots policy workspace in
      subpaths_of roots writable = [ gitdir ] );
    ( "permission_paths_preserve_native_strings_across_path_conventions",
      List.for_all
        (fun path ->
          let expected =
            J.Object
              [ ("type", J.String "path"); ("path", J.String path) ]
          in
          match Models.file_system_path_of_json expected with
          | Ok parsed -> Models.file_system_path_to_json parsed = expected
          | Error _ -> false)
        [ "/workspace/src"; "C:\\workspace\\src"; "\\\\server\\share\\src";
          "\\\\localhost\\share" ] );
    ( "writable_root_presence_matches_materialized_roots",
      let cwd = scratch "presence" in
      let writable_root = join cwd "work" in
      let policies =
        [ Models.fs_policy_read_only ();
          Models.fs_policy_unrestricted;
          Models.fs_policy_external;
          restricted [ special Models.Special_root write ];
          restricted [ path_entry writable_root write ];
          restricted
            [ path_entry writable_root write; path_entry writable_root deny ];
          restricted
            [ special
                (Models.Special_unknown
                   { path = ":future_special_path"; subpath = None })
                write ] ]
      in
      List.map (fun policy -> Policy.has_legacy_write_intent policy cwd) policies
      = [ false; false; false; true; true; true; false ]
      && List.for_all
           (fun policy ->
             Policy.has_configured_writable_roots_with_cwd policy cwd
             = (writable_roots policy cwd <> []))
           policies );
    ( "permission_paths_preserve_native_slash_unc_strings",
      List.for_all
        (fun path ->
          let expected =
            J.Object
              [ ("type", J.String "path"); ("path", J.String path) ]
          in
          match Models.file_system_path_of_json expected with
          | Ok parsed -> Models.file_system_path_to_json parsed = expected
          | Error _ -> false)
        [ "//server/share/src"; "/\\server/share/src" ] );
    ( "native_ambiguous_permission_paths_keep_deny_semantics",
      let cwd = scratch "ambiguous" in
      List.for_all
        (fun path ->
          let denied_path =
            match
              Models.file_system_path_of_json
                (J.Object
                   [ ("type", J.String "path"); ("path", J.String path) ])
            with
            | Ok parsed -> parsed
            | Error _ -> Models.Fs_path path
          in
          let policy =
            restricted
              [ special Models.Special_root read; entry denied_path deny ]
          in
          (not (Policy.can_read_local_path_with_cwd policy path cwd))
          && Policy.can_read_local_path_with_cwd policy
               (join cwd "ordinary") cwd)
        [ "//server/share/secret"; "/C:/secret" ] );
    ( "uri_matcher_resolves_selected_executor_paths",
      let cwd = "file:///C:/workspace" in
      let ctx =
        uri_ctx cwd [ cwd ] None (Some [ "file:///C:/Temp" ])
      in
      let policy =
        restricted
          [ special Models.Special_root read;
            special (project_roots None) write;
            entry (uri_path "file:///C:/workspace/private") deny;
            entry (uri_path "file:///C:/workspace/private/public") write;
            special Models.Special_tmpdir write ]
      in
      List.for_all
        (fun (candidate, expected) ->
          Uri_matcher.resolve_access_uri policy (uri candidate) ctx = expected)
        [ ("file:///C:/workspace/src/main.rs", write);
          ("file:///c:/WORKSPACE/private/key", deny);
          ("file:///C:/workspace/private/public/ok", write);
          ("file:///C:/Temp/cache", write);
          ("file:///C:/outside", read);
          ("file:///tmp/cache", deny) ]
      && (not
            (Uri_matcher.can_write_path_uri policy
               (uri "file:///c:/WORKSPACE/.git/config") ctx))
      &&
      let scoped =
        restricted [ special (project_roots (Some "docs/../public")) write ]
      in
      Uri_matcher.resolve_access_uri scoped
        (uri "file:///C:/workspace/public/file") ctx
      = write
      && Uri_matcher.resolve_access_uri scoped
           (uri "file:///C:/outside/file") ctx
         = deny );
    ( "uri_matcher_uses_validated_native_components_for_precedence",
      let cwd = "file:///workspace" in
      let ctx = uri_ctx cwd [ cwd ] None None in
      let candidate = uri "file:///workspace/private/secret/key" in
      List.for_all
        (fun (writable_path, denied_path) ->
          let policy =
            restricted
              [ entry writable_path write; entry denied_path deny ]
          in
          Uri_matcher.resolve_access_uri policy candidate ctx = deny)
        [ ( Models.Fs_special Models.Special_root,
            uri_path "file:///workspace/%70rivate" );
          ( Models.Fs_special Models.Special_root,
            uri_path "file:///workspace/private%2Fsecret" );
          ( uri_path "file:///workspace////",
            uri_path "file:///workspace/private" ) ] );
    ( "uri_matcher_fails_closed_without_executor_roots_or_lexical_paths",
      let cwd = "file://server/share/workspace" in
      let ctx = uri_ctx cwd [] None None in
      let policy =
        restricted
          [ special (project_roots None) write;
            special Models.Special_tmpdir write ]
      in
      Uri_matcher.resolve_access_uri policy (uri cwd) ctx = deny
      && Uri_matcher.resolve_access_uri policy (uri "file:///tmp/cache") ctx
         = deny
      &&
      let opaque = "file:///%00/bad/path/YQ" in
      let opaque_ctx = uri_ctx opaque [ opaque ] None None in
      let opaque_policy = restricted [ entry (uri_path opaque) write ] in
      Uri_matcher.resolve_access_uri opaque_policy (uri opaque) opaque_ctx
      = deny );
    ( "uri_deny_and_metadata_matcher_use_executor_paths",
      let cwd = "file:///C:/workspace" in
      let ctx = uri_ctx cwd [ cwd ] None None in
      let policy =
        restricted
          [ entry (uri_path cwd) write;
            entry (uri_path "file:///C:/") deny;
            entry (uri_path "file:///C:/workspace/.codex") read;
            glob_entry "C:\\workspace\\**\\*.env";
            glob_entry "C:\\workspace\\**\\id_rsa" ]
      in
      match
        Uri_matcher.prepare_deny_read_matcher_uri policy ctx
          Uri_matcher.Return_error
      with
      | Error _ -> false
      | Ok prepared ->
          prepared.prd_denied_roots = []
          && Uri_matcher.matches_prepared_read_deny_uri
               (uri "file:///c:/WORKSPACE/app/.ENV") ctx prepared
          && Uri_matcher.matches_prepared_read_deny_uri
               (uri "file:///C:/workspace/keys/ID_RSA") ctx prepared
          && (not
                (Uri_matcher.matches_prepared_read_deny_uri
                   (uri "file:///C:/workspace/keys/id_rsa.pub") ctx prepared))
          && List.for_all
               (fun candidate ->
                 Uri_matcher.matches_prepared_read_deny_uri (uri candidate)
                   ctx prepared)
               [ "file:///%00/bad/path/YQ"; "file:///C:/workspace/%2Fsecret" ]
          && (not
                (Uri_matcher.can_write_path_uri policy
                   (uri "file:///C:/workspace/.codex/config") ctx))
          && Uri_matcher.metadata_write_denial_matcher
               (Uri_matcher.path_access_matcher_new policy ctx)
               (uri "file:///C:/workspace/.codex/config")
             = Some Uri_matcher.Protected_codex );
    ( "posix_deny_globs_match_literal_backslashes_on_any_host",
      let cwd = "file:///repo" in
      let ctx = uri_ctx cwd [ cwd ] None None in
      let policy =
        { (Models.fs_policy_read_only ()) with
          Models.fs_entries =
            (Models.fs_policy_read_only ()).Models.fs_entries
            @ [ glob_entry "**/*." ] }
      in
      match Uri_matcher.read_deny_matcher_from_context_uri policy ctx with
      | None -> false
      | Some matcher ->
          Uri_matcher.is_read_denied_uri matcher
            (uri "file:///repo/a%5C..") ctx
          && not
               (Uri_matcher.is_read_denied_uri matcher
                  (uri "file:///repo/a%5C.txt") ctx) );
    ( "uri_deny_globs_use_executor_home",
      List.for_all
        (fun (cwd, home, pattern, candidate) ->
          let ctx = uri_ctx cwd [ cwd ] (Some home) None in
          let policy = restricted [ glob_entry pattern ] in
          (match
             Uri_matcher.prepare_deny_read_matcher_uri policy ctx
               Uri_matcher.Return_error
           with
           | Ok prepared ->
               Uri_matcher.matches_prepared_read_deny_uri (uri candidate) ctx
                 prepared
           | Error _ -> false)
          &&
          let without_home = uri_ctx cwd [ cwd ] None None in
          (match
             Uri_matcher.prepare_deny_read_matcher_uri policy without_home
               Uri_matcher.Return_error
           with
           | Error _ -> true
           | Ok _ -> false)
          &&
          match
            Uri_matcher.prepare_deny_read_matcher_uri policy without_home
              Uri_matcher.Fail_closed
          with
          | Ok prepared -> prepared.prd_invalid_pattern
          | Error _ -> false)
        [ ( "file:///workspace", "file:///home/executor", "~/private/*.env",
            "file:///home/executor/private/secret.env" );
          ( "file:///workspace", "file:///home/executor", "~//private/*.env",
            "file:///home/executor/private/secret.env" );
          ( "file:///C:/workspace", "file:///C:/Users/executor",
            "~\\private\\*.env",
            "file:///C:/Users/executor/private/secret.env" );
          ( "file:///C:/workspace", "file:///C:/Users/executor",
            "~\\\\private\\*.env",
            "file:///C:/Users/executor/private/secret.env" ) ] );
    ( "unknown_special_paths_are_ignored_by_legacy_bridge",
      let policy =
        restricted
          [ special Models.Special_root read;
            special
              (Models.Special_unknown
                 { path = ":future_special_path"; subpath = None })
              write ]
      in
      Policy.to_legacy_sandbox_policy policy Models.Network_restricted
        "/tmp/workspace"
      = Ok (Cfg.Read_only { network_access = false }) );
    ( "workspace_write_ignores_slash_tmp_special_path_but_preserves_literal_path",
      let cwd = scratch "slash-tmp" in
      let slash_tmp_only =
        restricted
          [ special Models.Special_root read;
            special Models.Special_slash_tmp write ]
      in
      (* Windows convention: SlashTmp resolves to nothing, so
         the policy is read-only there and needs no direct
         enforcement; a literal /tmp write still grants. *)
      let windows_ctx =
        uri_ctx "file:///C:/workspace" [ "file:///C:/workspace" ] None None
      in
      Uri_matcher.resolve_access_uri slash_tmp_only
        (uri "file:///C:/tmp/cache") windows_ctx
      = read
      && List.for_all
           (fun access ->
             let policy =
               restricted
                 [ special Models.Special_root write;
                   special Models.Special_slash_tmp access ]
             in
             Policy.has_full_disk_write_access_for_convention policy
               (Some Enforcement.Windows)
             && Policy.has_full_disk_read_access_for_convention policy
                  (Some Enforcement.Windows))
           [ read; deny ]
      &&
      let legacy_policy = Cfg.sandbox_policy_new_workspace_write_policy () in
      Policy.to_legacy_sandbox_policy
        (Policy.file_system_policy_of_sandbox_policy probe legacy_policy)
        Models.Network_restricted cwd
      = Ok legacy_policy
      && List.sort String.compare
           (List.map
              (fun (root : Enforcement.writable_root) ->
                Enforcement.normalize_effective_absolute_path root.wr_root)
              (writable_roots
                 (Policy.file_system_policy_of_sandbox_policy probe
                    legacy_policy)
                 cwd))
         = List.sort String.compare
             (List.map
                (fun (root : Enforcement.writable_root) ->
                  Enforcement.normalize_effective_absolute_path root.wr_root)
                (Policy.sandbox_policy_get_writable_roots_with_cwd probe
                   legacy_policy cwd))
      && Policy.can_write_local_path_with_cwd
           (Policy.workspace_write probe [ "/tmp" ] true false)
           "/tmp" cwd );
  ]

let checks_2 =
  [
    ( "writable_roots_proactively_protect_missing_dot_codex",
      let cwd = scratch "missing-codex" in
      let expected_root = canonical cwd in
      let policy = restricted [ special (project_roots None) write ] in
      let roots = writable_roots policy cwd in
      List.length roots = 1
      && (List.hd roots).wr_root = expected_root
      && List.mem (join expected_root ".codex")
           (List.hd roots).wr_read_only_subpaths );
    ( "preserving_mutable_paths_normalizes_top_level_aliases_consistently",
      let root = scratch "alias-normalize" in
      let logical_root = root in
      let canonical_root =
        match Enforcement.normalize_system_aliases logical_root with
        | Ok normalized -> normalized
        | Error _ -> logical_root
      in
      let protected = join canonical_root "protected" in
      mkdir protected;
      let policy =
        restricted
          [ path_entry logical_root write; path_entry protected read ]
      in
      let roots = preserving_roots policy root in
      List.length roots = 1
      && (List.hd roots).wr_root = canonical_root
      && List.mem protected (List.hd roots).wr_read_only_subpaths );
    ( "preserving_writable_roots_cannot_be_rebound_during_projection",
      let tmp = scratch "rebound" in
      let active = join tmp "active" in
      let parked = join tmp "parked" in
      let outside = join tmp "outside" in
      let writable_root = join active "workspace" in
      let outside_root = join outside "workspace" in
      mkdir_p writable_root;
      mkdir_p outside_root;
      let expected =
        match Enforcement.normalize_system_aliases writable_root with
        | Ok normalized -> normalized
        | Error _ -> writable_root
      in
      let policy = restricted [ path_entry writable_root write ] in
      let before = preserving_roots policy tmp in
      Unix.rename active parked;
      symlink outside active;
      let during = preserving_roots policy tmp in
      Unix.unlink active;
      Unix.rename parked active;
      List.length before = 1
      && (List.hd before).wr_root = expected
      && List.length during = 1
      && (List.hd during).wr_root = expected
      && (List.hd during).wr_root <> outside_root );
    ( "legacy_workspace_write_projection_preserves_symbolic_project_root",
      let policy =
        Cfg.Workspace_write
          { writable_roots = []; network_access = false;
            exclude_tmpdir_env_var = true; exclude_slash_tmp = true }
      in
      Policy.file_system_policy_of_sandbox_policy probe policy
      = restricted
          ([ special Models.Special_root read;
             special (project_roots None) write ]
           @ List.map
               (fun name ->
                 Models.fs_entry_skip_missing
                   (Models.Fs_special (project_roots (Some name))) read)
               [ ".git"; ".agents"; ".codex"; ".aws" ]) );
    ( "legacy_current_working_directory_special_path_deserializes_as_project_roots",
      match
        Models.special_path_of_json
          (J.Object [ ("kind", J.String "current_working_directory") ])
      with
      | Ok special_path ->
          special_path = project_roots None
          && Models.special_path_to_json special_path
             = J.Object [ ("kind", J.String "project_roots") ]
      | Error _ -> false );
    ( "writable_roots_skip_default_metadata_when_explicit_user_rule_exists",
      List.for_all
        (fun name ->
          let cwd = scratch ("explicit-metadata-" ^ name) in
          let expected_root = canonical cwd in
          let explicit_metadata = join expected_root name in
          mkdir explicit_metadata;
          let policy =
            restricted
              [ special (project_roots None) write;
                path_entry explicit_metadata write ]
          in
          let roots = writable_roots policy cwd in
          match root_named roots expected_root with
          | None -> false
          | Some root ->
              (not (List.mem name root.wr_protected_metadata_names))
              && (not (List.mem explicit_metadata root.wr_read_only_subpaths))
              && Policy.can_write_local_path_with_cwd policy
                   (join explicit_metadata "config.toml") cwd)
        [ ".codex"; ".aws" ] );
    ( "filesystem_policy_blocks_protected_metadata_path_writes_by_default",
      let cwd = scratch "metadata-default" in
      let root = cwd in
      let policy = restricted [ path_entry root write ] in
      let ctx =
        uri_ctx
          ("file://" ^ cwd) [ "file://" ^ cwd ] None None
      in
      let matcher = Uri_matcher.path_access_matcher_new policy ctx in
      let results =
        List.map
          (fun path ->
            Uri_matcher.can_write_path_matcher matcher
              (Uri.from_abs_path path))
          [ join (join cwd ".git") "config";
            join (join cwd ".agents") "config";
            join (join cwd ".codex") "config.toml";
            join (join cwd ".aws") "config";
            join cwd "ordinary.txt" ]
      in
      results = [ false; false; false; false; true ]
      &&
      let roots = writable_roots policy cwd in
      List.length roots = 1
      && (List.hd roots).wr_protected_metadata_names
         = [ ".git"; ".agents"; ".codex"; ".aws" ]
      && List.for_all
           (fun path -> not (is_path_writable (List.hd roots) path))
           [ join (join cwd ".git") "config";
             join (join cwd ".agents") "config";
             join (join cwd ".codex") "config.toml";
             join (join cwd ".aws") "config" ] );
    ( "legacy_workspace_write_projection_accepts_relative_cwd",
      let relative_cwd = "workspace" in
      let expected_root = join (Sys.getcwd ()) relative_cwd in
      let policy =
        Cfg.Workspace_write
          { writable_roots = []; network_access = false;
            exclude_tmpdir_env_var = true; exclude_slash_tmp = true }
      in
      let file_system_policy =
        Policy.from_legacy_sandbox_policy_for_cwd probe policy relative_cwd
      in
      let expected_entries =
        [ special Models.Special_root read;
          special (project_roots None) write ]
        @ List.map
            (fun name ->
              Models.fs_entry_skip_missing
                (Models.Fs_special (project_roots (Some name))) read)
            [ ".git"; ".agents"; ".codex"; ".aws" ]
        @ List.map
            (fun path ->
              Models.fs_entry_skip_missing (Models.Fs_path path) read)
            (Policy.default_read_only_subpaths_for_writable_root probe
               expected_root true)
      in
      file_system_policy = restricted expected_entries
      && Aux.forbidden_agent_metadata_write
           (Policy.ctx_of_cwd relative_cwd) file_system_policy
           (join expected_root ".git/config")
         = Some ".git"
      && Policy.can_write_local_path_with_cwd file_system_policy
           "src/main.rs" relative_cwd
      && (not
            (Policy.can_write_local_path_with_cwd file_system_policy
               ".codex/config.toml" relative_cwd))
      && not
           (Policy.can_write_local_path_with_cwd file_system_policy
              ".agents/skills/example/SKILL.md" relative_cwd) );
    ( "effective_runtime_roots_preserve_symlinked_paths",
      let cwd = scratch "symlinked-roots" in
      let real_root = join cwd "real" in
      let link_root = join cwd "link" in
      let blocked = join real_root "blocked" in
      mkdir_p blocked;
      mkdir_p (join real_root ".codex");
      symlink real_root link_root;
      let link_blocked = join link_root "blocked" in
      let policy =
        restricted
          [ path_entry link_root write; path_entry link_blocked deny ]
      in
      Policy.get_unreadable_roots_with_cwd policy cwd = [ link_blocked ]
      &&
      let roots = writable_roots policy cwd in
      List.length roots = 1
      && (List.hd roots).wr_root = link_root
      && List.mem link_blocked (List.hd roots).wr_read_only_subpaths
      && List.mem (join link_root ".codex")
           (List.hd roots).wr_read_only_subpaths );
    ( "project_roots_special_path_preserves_symlinked_root",
      let cwd = scratch "project-symlink" in
      let real_root = join cwd "real" in
      let link_root = join cwd "link" in
      mkdir_p (join real_root "blocked");
      mkdir_p (join real_root ".agents");
      mkdir_p (join real_root ".codex");
      symlink real_root link_root;
      let link_blocked = join link_root "blocked" in
      let policy =
        restricted
          [ special Models.Special_minimal read;
            special (project_roots None) write;
            path_entry link_blocked deny ]
      in
      Policy.get_readable_roots_with_cwd policy link_root = [ link_root ]
      && Policy.get_unreadable_roots_with_cwd policy link_root
         = [ link_blocked ]
      &&
      let roots = writable_roots policy link_root in
      List.length roots = 1
      && (List.hd roots).wr_root = link_root
      && List.mem link_blocked (List.hd roots).wr_read_only_subpaths
      && List.mem (join link_root ".agents")
           (List.hd roots).wr_read_only_subpaths
      && List.mem (join link_root ".codex")
           (List.hd roots).wr_read_only_subpaths );
    ( "writable_roots_preserve_symlinked_protected_subpaths",
      let cwd = scratch "symlinked-protected" in
      let root = join cwd "root" in
      let decoy = join root "decoy-codex" in
      mkdir_p decoy;
      symlink decoy (join root ".codex");
      let expected_dot_codex = join (canonical root) ".codex" in
      let unexpected_decoy = canonical decoy in
      let policy = restricted [ path_entry root write ] in
      let roots = writable_roots policy cwd in
      List.length roots = 1
      && (List.hd roots).wr_read_only_subpaths = [ expected_dot_codex ]
      && not
           (List.mem unexpected_decoy (List.hd roots).wr_read_only_subpaths) );
    ( "metadata_walk_distinguishes_repeated_links_from_cycles",
      let base = canonical (scratch "metadata-walk") in
      let root = base in
      let link = join root ".codex" in
      let here = join root "here" in
      let pivot = join root "pivot" in
      let nested = join pivot "nested" in
      let tilde = join root "~" in
      mkdir_p nested;
      mkdir_p (join tilde "target");
      symlink "." here;
      let name =
        if Sys.file_exists (join tilde "TARGET")
           && Sys.is_directory (join tilde "TARGET")
        then "TARGET"
        else "target"
      in
      symlink ("here/here/pivot/../~/" ^ name) link;
      let missing =
        join (join root "missing")
          (String.concat "/" (List.init 105 (fun _ -> String.make 175 'x')))
      in
      let policy =
        restricted
          [ path_entry root write; path_entry tilde write;
            path_entry missing write ]
      in
      let native () =
        Root_projection.resolve_for_enforcement policy root
          Enforcement.Projection_native
      in
      (match native () with
       | Error _ -> false
       | Ok resolved ->
           let roots = resolved.rfp_writable_roots in
           List.length roots = 3
           && is_path_writable (List.nth roots 1) (join tilde "sibling")
           && (not (is_path_writable (List.nth roots 1) (join tilde "target")))
           && List.mem here (List.nth roots 0).wr_protected_entries
           && List.mem pivot (List.nth roots 0).wr_protected_entries)
      &&
      (match
         ( Root_projection.resolve_for_enforcement policy root
             Enforcement.Projection_linux_mounts,
           Root_projection.resolve_for_linux_mounts policy root None )
       with
       | Ok configured, Ok (mounts, _) ->
           List.length configured.rfp_writable_roots = 3
           && mounts.rfp_writable_roots
              = [ List.nth configured.rfp_writable_roots 0;
                  List.nth configured.rfp_writable_roots 1 ]
       | _ -> false)
      &&
      let policy2 =
        restricted [ path_entry here write; path_entry nested write ]
      in
      let roots2 =
        Root_projection.get_writable_roots_with_cwd_preserving_mutable_paths
          policy2 root
      in
      List.length roots2 = 2
      && (not (is_path_writable (List.nth roots2 0) (join here "here")))
      && List.mem pivot (List.nth roots2 1).wr_protected_entries
      && is_path_writable (List.nth roots2 1) (join nested "sibling")
      &&
      (match
         Root_projection.resolve_for_enforcement policy2 root
           Enforcement.Projection_linux_mounts
       with
       | Ok mounts ->
           not
             (is_path_writable
                (List.nth mounts.rfp_writable_roots 1)
                (join nested "sibling"))
       | Error _ -> false)
      &&
      (Unix.unlink link;
       let hop = join root "cycle-hop" in
       symlink "cycle-hop" link;
       symlink "pivot/../.codex/child" hop;
       match native () with
       | Error _ -> false
       | Ok resolved ->
           let roots = resolved.rfp_writable_roots in
           (List.nth roots 0).wr_read_only_subpaths = [ link ]
           && List.mem hop (List.nth roots 0).wr_protected_entries
           && List.mem pivot (List.nth roots 0).wr_protected_entries) );
    ( "writable_roots_preserve_explicit_symlinked_carveouts_under_symlinked_roots",
      let cwd = scratch "carveout-under" in
      let real_root = join cwd "real" in
      let link_root = join cwd "link" in
      let decoy = join real_root "decoy-private" in
      mkdir_p decoy;
      symlink real_root link_root;
      symlink decoy (join real_root "linked-private");
      let link_private = join link_root "linked-private" in
      let policy =
        restricted
          [ path_entry link_root write; path_entry link_private deny ]
      in
      let roots = writable_roots policy cwd in
      List.length roots = 1
      && (List.hd roots).wr_root = link_root
      && (List.hd roots).wr_read_only_subpaths = [ link_private ]
      && not (List.mem (canonical decoy) (List.hd roots).wr_read_only_subpaths) );
    ( "writable_roots_preserve_explicit_symlinked_carveouts_that_escape_root",
      let cwd = scratch "carveout-escape" in
      let real_root = join cwd "real" in
      let link_root = join cwd "link" in
      let decoy = join cwd "outside-private" in
      mkdir_p decoy;
      mkdir_p real_root;
      symlink real_root link_root;
      symlink decoy (join real_root "linked-private");
      let link_private = join link_root "linked-private" in
      let policy =
        restricted
          [ path_entry link_root write; path_entry link_private deny ]
      in
      let roots = writable_roots policy cwd in
      List.length roots = 1
      && (List.hd roots).wr_root = link_root
      && (List.hd roots).wr_read_only_subpaths = [ link_private ]
      && not (List.mem (canonical decoy) (List.hd roots).wr_read_only_subpaths) );
    ( "writable_roots_preserve_explicit_symlinked_carveouts_that_alias_root",
      let cwd = scratch "carveout-alias" in
      let root = join cwd "root" in
      mkdir_p root;
      symlink root (join root "alias-root");
      let alias = join root "alias-root" in
      let expected_root = canonical root in
      let expected_alias = join expected_root "alias-root" in
      let policy =
        restricted [ path_entry root write; path_entry alias deny ]
      in
      let roots = writable_roots policy cwd in
      List.length roots = 1
      && (List.hd roots).wr_root = expected_root
      && (List.hd roots).wr_read_only_subpaths = [ expected_alias ] );
    ( "tmpdir_special_path_preserves_symlinked_tmpdir",
      let cwd = scratch "tmpdir-symlink" in
      let real_tmpdir = join cwd "real-tmpdir" in
      let link_tmpdir = join cwd "link-tmpdir" in
      mkdir_p (join real_tmpdir "blocked");
      mkdir_p (join real_tmpdir ".codex");
      symlink real_tmpdir link_tmpdir;
      let link_blocked = join link_tmpdir "blocked" in
      let previous_tmpdir = Sys.getenv_opt "TMPDIR" in
      Unix.putenv "TMPDIR" link_tmpdir;
      let policy =
        restricted
          [ special Models.Special_tmpdir write;
            path_entry link_blocked deny ]
      in
      let unreadable = Policy.get_unreadable_roots_with_cwd policy cwd in
      let roots = writable_roots policy cwd in
      let first =
        unreadable = [ link_blocked ]
        && List.length roots = 1
        && (List.hd roots).wr_root = link_tmpdir
        && List.mem link_blocked (List.hd roots).wr_read_only_subpaths
        && List.mem (join link_tmpdir ".codex")
             (List.hd roots).wr_read_only_subpaths
      in
      Unix.rmdir (join real_tmpdir ".codex");
      let link = ref (join real_tmpdir ".codex") in
      for i = 0 to 40 do
        let next = join real_tmpdir (Printf.sprintf "hop-%d" i) in
        symlink next !link;
        link := next
      done;
      let second =
        match
          Root_projection.resolve_for_enforcement policy cwd
            Enforcement.Projection_preserve_mutable_roots
        with
        | Ok resolved ->
            List.length resolved.rfp_writable_roots = 1
            &&
            let grant = List.hd resolved.rfp_writable_roots in
            List.mem grant.wr_root grant.wr_read_only_subpaths
        | Error _ -> false
      in
      (match previous_tmpdir with
       | Some value -> Unix.putenv "TMPDIR" value
       | None -> Unix.putenv "TMPDIR" "");
      first && second );
    ( "resolve_access_for_local_path_with_cwd_uses_most_specific_entry",
      let cwd = scratch "most-specific" in
      let docs = join cwd "docs" in
      let docs_private = join docs "private" in
      let docs_private_public = join docs_private "public" in
      let policy =
        restricted
          [ special (project_roots None) write;
            path_entry docs read;
            path_entry docs_private deny;
            path_entry docs_private_public write ]
      in
      Policy.resolve_access_for_local_path_with_cwd policy cwd cwd = write
      && Policy.resolve_access_for_local_path_with_cwd policy docs cwd = read
      && Policy.resolve_access_for_local_path_with_cwd policy docs_private cwd
         = deny
      && Policy.resolve_access_for_local_path_with_cwd policy
           docs_private_public cwd
         = write );
    ( "split_only_nested_carveouts_need_direct_runtime_enforcement",
      let cwd = scratch "split-carveout" in
      let docs = join cwd "docs" in
      let policy =
        restricted
          [ special (project_roots None) write; path_entry docs read ]
      in
      Policy.needs_direct_runtime_enforcement probe policy
        Models.Network_restricted cwd
      &&
      let legacy_workspace_write =
        Policy.legacy_runtime_file_system_policy_for_cwd probe
          (Cfg.sandbox_policy_new_workspace_write_policy ()) cwd
      in
      Policy.needs_direct_runtime_enforcement probe legacy_workspace_write
        Models.Network_restricted cwd );
    ( "legacy_projection_runtime_enforcement_ignores_entry_order",
      let cwd = scratch "entry-order" in
      let legacy_policy =
        Cfg.Workspace_write
          { writable_roots = []; network_access = false;
            exclude_tmpdir_env_var = true; exclude_slash_tmp = true }
      in
      let legacy_order =
        Policy.legacy_runtime_file_system_policy_for_cwd probe legacy_policy
          cwd
      in
      let reordered =
        restricted (List.rev legacy_order.Models.fs_entries)
      in
      Policy.is_semantically_equivalent_to legacy_order reordered cwd
      && Policy.needs_direct_runtime_enforcement probe legacy_order
           Models.Network_restricted cwd
         = Policy.needs_direct_runtime_enforcement probe reordered
             Models.Network_restricted cwd );
    ( "missing_symbolic_metadata_carveouts_need_direct_runtime_enforcement",
      let cwd = scratch "missing-symbolic" in
      let legacy_policy =
        Cfg.Workspace_write
          { writable_roots = []; network_access = false;
            exclude_tmpdir_env_var = true; exclude_slash_tmp = true }
      in
      let profile_projection =
        Policy.from_legacy_sandbox_policy_for_cwd probe legacy_policy cwd
      in
      let legacy_runtime_projection =
        Policy.legacy_runtime_file_system_policy_for_cwd probe legacy_policy
          cwd
      in
      Policy.needs_direct_runtime_enforcement probe profile_projection
        Models.Network_restricted cwd
      && Policy.needs_direct_runtime_enforcement probe
           legacy_runtime_projection Models.Network_restricted cwd );
    ( "compatibility_writable_roots_preserve_the_output_only_fallback",
      let base = canonical (scratch "compat-fallback") in
      let cwd = join base "workspace" in
      let output = join base "output" in
      mkdir_p (join output ".git");
      let policy = restricted [ path_entry output write ] in
      let profile =
        Policy.from_runtime_permissions policy Models.Network_restricted
      in
      Policy.compatibility_writable_roots_for_permission_profile probe
        profile cwd
      = [ { Enforcement.wr_root = output;
            wr_read_only_subpaths = [ join output ".git" ];
            wr_protected_entries = [];
            wr_protected_metadata_names = [] };
          { Enforcement.wr_root = cwd;
            wr_read_only_subpaths = [ join cwd ".codex" ];
            wr_protected_entries = [];
            wr_protected_metadata_names = [] } ] );
    ( "root_write_with_read_only_child_is_not_full_disk_write",
      let cwd = scratch "root-read-child" in
      let docs = join cwd "docs" in
      let policy =
        restricted
          [ special Models.Special_root write; path_entry docs read ]
      in
      (not (Policy.has_full_disk_write_access policy))
      && Policy.resolve_access_for_local_path_with_cwd policy docs cwd = read
      && Policy.needs_direct_runtime_enforcement probe policy
           Models.Network_restricted cwd
      && (match
            Policy.to_legacy_sandbox_policy policy Models.Network_restricted
              cwd
          with
          | Error _ -> true
          | Ok _ -> false) );
    ( "root_deny_does_not_materialize_as_unreadable_root",
      let cwd = scratch "root-deny" in
      let docs = join cwd "docs" in
      let expected_docs = join (canonical cwd) "docs" in
      let policy =
        restricted
          [ special Models.Special_root deny; path_entry docs read ]
      in
      Policy.resolve_access_for_local_path_with_cwd policy docs cwd = read
      && Policy.get_readable_roots_with_cwd policy cwd = [ expected_docs ]
      && Policy.get_unreadable_roots_with_cwd policy cwd = [] );
    ( "explicit_readable_roots_are_available_under_full_disk_read",
      let cwd = canonical (scratch "full-read") in
      let docs = join cwd "docs" in
      let policy =
        { (Models.fs_policy_read_only ()) with
          Models.fs_entries =
            (Models.fs_policy_read_only ()).Models.fs_entries
            @ [ path_entry docs read ] }
      in
      Policy.get_readable_roots_with_cwd policy cwd = []
      && List.mem docs (Policy.get_configured_readable_roots_with_cwd policy cwd) );
    ( "root_deny_covers_windows_drives_but_not_the_reverse",
      let root = Models.Fs_special Models.Special_root in
      let drive = "file:///C:/" in
      let repo = "file:///C:/repo" in
      (not
         (Policy.grants_root_write
            [ entry (uri_path drive) write;
              entry (uri_path repo) write;
              entry root deny ]))
      && Policy.grants_root_write
           [ entry root write; entry (uri_path drive) deny ] );
    ( "duplicate_root_deny_prevents_full_disk_write_access",
      let cwd = scratch "duplicate-root-deny" in
      let policy =
        restricted
          [ special Models.Special_root write;
            special Models.Special_root deny ]
      in
      (not (Policy.has_full_disk_write_access policy))
      && Policy.resolve_access_for_local_path_with_cwd policy "/" cwd = deny );
  ]

let is_read_denied path policy cwd =
  match Policy.try_new_for_local_paths policy cwd with
  | Ok (Some matcher) -> Policy.is_local_path_read_denied matcher path
  | Ok None -> false
  | Error _ -> false

let deny_policy path = restricted [ path_entry path deny ]

let default_policy_with_unreadable_glob pattern =
  { (Models.fs_policy_read_only ()) with
    Models.fs_entries =
      (Models.fs_policy_read_only ()).Models.fs_entries
      @ [ glob_entry pattern ] }

let checks_3 =
  [
    ( "same_specificity_write_override_keeps_full_disk_write_access",
      let cwd = scratch "same-specificity" in
      let docs = join cwd "docs" in
      let policy =
        restricted
          [ special Models.Special_root write;
            path_entry docs read;
            path_entry docs write ]
      in
      Policy.has_full_disk_write_access policy
      && Policy.resolve_access_for_local_path_with_cwd policy docs cwd
         = write );
    ( "with_additional_readable_roots_skips_existing_effective_access",
      let cwd = scratch "additional-readable" in
      let policy = restricted [ special (project_roots None) read ] in
      Policy.with_additional_readable_roots policy cwd [ cwd ] = policy );
    ( "with_additional_writable_roots_skips_existing_effective_access",
      let cwd = scratch "additional-writable-skip" in
      let policy = restricted [ special (project_roots None) write ] in
      Policy.with_additional_writable_roots policy cwd [ cwd ] = policy );
    ( "with_additional_writable_roots_adds_new_root",
      let base = scratch "additional-writable-add" in
      let cwd = join base "workspace" in
      let extra = join base "extra" in
      let policy = restricted [ special (project_roots None) write ] in
      Policy.with_additional_writable_roots policy cwd [ extra ]
      = restricted
          [ special (project_roots None) write; path_entry extra write ] );
    ( "materialize_project_roots_with_workspace_roots_expands_exact_and_glob_entries",
      let base = scratch "materialize" in
      let first = join base "first" in
      let second = join base "second" in
      let policy =
        restricted
          [ special (project_roots None) write;
            special (project_roots (Some ".git")) read;
            entry
              (Models.Fs_glob_pattern
                 (Policy.project_roots_glob_pattern "**/*.env"))
              deny ]
      in
      Materialize.materialize_project_roots_with_roots [ first; second ]
        policy
      = restricted
          [ path_entry first write;
            path_entry second write;
            path_entry (join first ".git") read;
            path_entry (join second ".git") read;
            glob_entry (join first "**/*.env");
            glob_entry (join second "**/*.env") ] );
    ( "workspace_write_with_extra_root_protects_metadata",
      let base = scratch "workspace-extra" in
      let extra = join base "extra" in
      mkdir_p (join extra ".git");
      Policy.workspace_write probe [ extra ] true true
      = restricted
          ([ special Models.Special_root read;
             special (project_roots None) write;
             path_entry extra write ]
           @ List.map
               (fun name ->
                 Models.fs_entry_skip_missing
                   (Models.Fs_special (project_roots (Some name))) read)
               [ ".git"; ".agents"; ".codex"; ".aws" ]
           @ [ Models.fs_entry_skip_missing
                 (Models.Fs_path (join extra ".git")) read ]) );
    ( "file_system_access_mode_orders_by_conflict_precedence",
      Models.access_precedence write > Models.access_precedence read
      && Models.access_precedence deny > Models.access_precedence write );
    ( "legacy_bridge_preserves_explicit_deny_entries",
      let denied = "/tmp/private" in
      let existing = restricted [ path_entry denied deny ] in
      let rebuilt =
        Policy.from_legacy_sandbox_policy_preserving_deny_entries probe
          (Cfg.sandbox_policy_new_workspace_write_policy ())
          "/tmp/workspace" existing
      in
      List.exists
        (fun (entry : Models.file_system_sandbox_entry) ->
          entry.entry_path = Models.Fs_path denied
          && entry.entry_access = deny)
        rebuilt.Models.fs_entries );
    ( "preserving_deny_entries_keeps_unrestricted_policy_enforceable",
      let deny_entry = glob_entry "/tmp/project/**/*.env" in
      let existing =
        { (restricted [ deny_entry ]) with
          Models.glob_scan_max_depth = Some 2 }
      in
      let replacement =
        Policy.preserve_deny_read_restrictions_from
          Models.fs_policy_unrestricted existing
      in
      replacement
      = { (restricted
             [ special Models.Special_root write; deny_entry ])
          with
          Models.glob_scan_max_depth = Some 2 } );
    ( "exact_path_and_descendants_are_denied",
      let base = scratch "exact-deny" in
      let denied_dir = join base "denied" in
      let nested = join denied_dir "nested.txt" in
      mkdir_p denied_dir;
      write_file nested "secret";
      let policy = deny_policy denied_dir in
      is_read_denied denied_dir policy base
      && is_read_denied nested policy base
      && not (is_read_denied (join base "other.txt") policy base) );
    ( "native_read_deny_matching_uses_uri_matcher_semantics",
      let base = scratch "native-uri-deny" in
      let real_dir = join base "real" in
      let alias_dir = join base "alias" in
      mkdir_p real_dir;
      symlink real_dir alias_dir;
      let secret = join real_dir "secret.txt" in
      write_file secret "secret";
      let alias_secret = join alias_dir "secret.txt" in
      List.for_all
        (fun (denied_root, candidate) ->
          let policy = deny_policy denied_root in
          is_read_denied candidate policy base
          = Uri.starts_with_uri (Uri.from_abs_path candidate)
              (Uri.from_abs_path denied_root))
        [ (real_dir, alias_secret); (alias_dir, secret) ] );
    ( "literal_patterns_and_globs_are_denied",
      let base = scratch "literal-glob" in
      let literal = join base "private" in
      let other = join base "notes.txt" in
      mkdir_p literal;
      write_file other "notes";
      let policy =
        { (deny_policy literal) with
          Models.fs_entries =
            (deny_policy literal).Models.fs_entries
            @ [ glob_entry (base ^ "/**/*.txt") ] }
      in
      is_read_denied literal policy base
      && is_read_denied other policy base );
    ( "glob_patterns_deny_matching_paths",
      let base = scratch "glob-matching" in
      let denied = join (join base "private") "secret1.txt" in
      mkdir_p (Filename.dirname denied);
      write_file denied "secret";
      let policy =
        default_policy_with_unreadable_glob (base ^ "/private/secret?.txt")
      in
      is_read_denied denied policy base
      &&
      let non_utf8 = join (Filename.dirname denied) "secret\xff.txt" in
      is_read_denied non_utf8 policy base );
    ( "glob_patterns_do_not_cross_path_separators",
      let base = scratch "glob-separators" in
      let matching = join (join base "app") "file42.txt" in
      let nested = join (join (join base "app") "nested") "file42.txt" in
      let short = join (join base "app") "file4.txt" in
      let letters = join (join base "app") "fileab.txt" in
      mkdir_p (Filename.dirname nested);
      List.iter (fun path -> write_file path "secret")
        [ matching; nested; short; letters ];
      let policy =
        default_policy_with_unreadable_glob (base ^ "/*/file[0-9]?.txt")
      in
      is_read_denied matching policy base
      && (not (is_read_denied nested policy base))
      && (not (is_read_denied short policy base))
      && not (is_read_denied letters policy base) );
    ( "globstar_patterns_deny_root_and_nested_matches",
      let base = scratch "globstar" in
      let root_env = join base ".env" in
      let nested_env = join (join base "app") ".env" in
      let other = join (join base "app") "notes.txt" in
      mkdir_p (Filename.dirname nested_env);
      List.iter (fun path -> write_file path "secret")
        [ root_env; nested_env; other ];
      let policy = default_policy_with_unreadable_glob (base ^ "/**/*.env") in
      is_read_denied root_env policy base
      && is_read_denied nested_env policy base
      && not (is_read_denied other policy base) );
    ( "unclosed_character_classes_match_literal_brackets",
      let base = scratch "unclosed-class" in
      let bracket_file = join base "[" in
      let other = join base "notes.txt" in
      write_file bracket_file "secret";
      write_file other "notes";
      let policy = default_policy_with_unreadable_glob (base ^ "/[") in
      is_read_denied bracket_file policy base
      && not (is_read_denied other policy base) );
  ]

let checks = checks_1 @ checks_2 @ checks_3

let check_count = List.length checks
