(* Shallow-pin deepening round 4 (2026-12-24), protocol line:
   executable semantic 1:1 pins for the upstream unit tests in
   permissions/target_tests.rs (10),
   permissions/target_approved_materialization_tests.rs (4)
   and permissions/local_aliases_tests.rs (3) that the
   completeness round only registered as Registered_semantics.
   Each check is named by its upstream test fn and transcribes
   that test's assertion semantics against the production
   bodies (Codex_permissions_executor_target target/local-alias
   compositions over Codex_permissions_uri_matcher,
   Codex_permissions_policy_queries and
   Codex_permissions_root_projection).

   Platform cfg arms: the local_aliases cases are macOS-only
   upstream; they pin the same production semantics through
   the explicit macOS arm with the host probes injected
   (system-alias normalization over a symlinked scratch root,
   filesystem case sensitivity from the real scratch
   filesystem plus a forced-insensitive arm), and the
   Linux-only root-metadata case runs natively. Deviations
   found by these pins were fixed in the production bodies,
   not in the pins (see COVERAGE.md round 4). *)

module J = Codex_json
module Models = Codex_models
module Uri = Codex_path_uri
module Matcher = Codex_permissions_uri_matcher
module Target = Codex_permissions_executor_target
module Policy = Codex_permissions_policy_queries
module Root_projection = Codex_permissions_root_projection
module Enforcement = Codex_permissions_enforcement

let scratch name =
  let dir =
    Printf.sprintf "/tmp/occx-round4-%d-%s" (Unix.getpid ()) name
  in
  let rec mkdir_p path =
    if path <> "" && path <> "/" && not (Sys.file_exists path) then begin
      mkdir_p (Filename.dirname path);
      try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
    end
  in
  mkdir_p dir;
  dir

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    if i + ln > lh then false
    else if String.sub hay i ln = needle then true
    else go (i + 1)
  in
  ln = 0 || go 0

(* ---------- permissions target ---------- *)

let uri input =
  match Uri.path_uri_parse input with
  | Ok uri -> uri
  | Error _ -> failwith ("bad test uri: " ^ input)

let join_uri base path =
  match Uri.join base path with
  | Ok joined -> joined
  | Error _ -> failwith ("bad test join: " ^ path)

let join_descendant_uri base path =
  match Uri.join_descendant base path with
  | Ok joined -> joined
  | Error _ -> failwith ("bad test join_descendant: " ^ path)

let context cwd roots home temporary =
  { Matcher.uc_cwd = cwd; Matcher.uc_workspace_roots = roots;
    Matcher.uc_user_home_dir = home;
    Matcher.uc_temporary_directories = temporary }

let path_entry path access =
  Models.fs_entry (Models.Fs_path (Uri.path_uri_to_string path)) access

let deny_path path = path_entry path Models.Access_deny

let deny_glob pattern =
  Models.fs_entry (Models.Fs_glob_pattern pattern) Models.Access_deny

let restricted entries = Models.fs_policy_restricted entries

let checks_target =
  [
    ( "read_denials_use_target_paths_and_native_glob_semantics",
      List.for_all
        (fun base ->
          let cwd = uri base in
          let ctx = context cwd [ cwd ] (Some cwd) (Some []) in
          let policy =
            restricted
              [
                deny_path (join_uri cwd "private");
                deny_glob "~/secrets/*.key";
                deny_glob "nested/**/*.env";
              ]
          in
          match Target.try_new_read_deny_matcher_with_context ctx policy with
          | Ok (Some matcher) ->
              let readable =
                { policy with
                  Models.fs_entries =
                    policy.Models.fs_entries
                    @ [ path_entry cwd Models.Access_read ] }
              in
              Target.get_unreadable_roots_with_context_uri ctx policy
              = Ok [ join_uri cwd "private" ]
              && List.for_all
                   (fun (path, expected) ->
                     Matcher.is_read_denied_uri matcher
                       (join_uri cwd path) ctx
                     = expected
                     && Target.read_path_matcher_uri readable ctx
                          (join_uri cwd path)
                        = not expected)
                   [
                     ("private", true);
                     ("private/file", true);
                     ("private-other/file", false);
                     ("secrets/token.key", true);
                     ("secrets/nested/token.key", false);
                     ("nested/.env", true);
                     ("nested/deep/token.env", true);
                     ("public/file", false);
                   ]
              && (not
                    (Target.read_path_matcher_uri readable ctx
                       (uri "file:///outside")))
              && Matcher.is_read_denied_uri matcher
                   (join_uri cwd "PRIVATE/file") ctx
                 = (Uri.infer_path_convention cwd = Some Uri.Windows)
              && Matcher.is_read_denied_uri matcher
                   (uri "file:///C:/foreign%2Fpath") ctx
          | _ -> false)
        [
          "file:///work/repo";
          "file:///Users/agent/repo";
          "file:///C:/work/repo";
          "file://server/share/repo";
        ] );
    ( "managed_denials_reject_concrete_read_and_write_grants",
      List.for_all
        (fun base ->
          let cwd = uri base in
          let private_dir = join_uri cwd "private" in
          let required = restricted [ deny_path private_dir ] in
          let ctx = context cwd [ cwd ] None (Some []) in
          let policy =
            let workspace =
              Target.workspace_write_with_path_uris [] true true
            in
            { workspace with
              Models.fs_entries =
                workspace.Models.fs_entries @ required.Models.fs_entries }
          in
          Target.validate_managed_deny_read_uri ctx ~required policy
          = Ok ()
          && List.for_all
               (fun access ->
                 let carveout =
                   { policy with
                     Models.fs_entries =
                       policy.Models.fs_entries
                       @ [ path_entry (join_uri private_dir "carveout") access ] }
                 in
                 Target.validate_managed_deny_read_uri ctx ~required
                   carveout
                 = Error Target.shadowed_message)
               [ Models.Access_read; Models.Access_write ])
        [
          "file:///work/repo"; "file:///C:/work/repo";
          "file://server/share/repo";
        ] );
    ( "managed_denials_preserve_native_metadata_read_rejections",
      List.for_all
        (fun base ->
          let extra_root = uri base in
          let cwd = join_uri extra_root "workspace" in
          let ctx = context cwd [ cwd ] (Some extra_root) (Some []) in
          let legacy =
            Target.workspace_write_with_path_uris [ extra_root ] true true
          in
          List.for_all
            (fun name ->
              let denied_root = join_uri extra_root name in
              let child = join_uri denied_root "reopened" in
              List.for_all
                (fun (path, expected_root_access) ->
                  let required = restricted [ Models.fs_entry path Models.Access_deny ] in
                  let policy =
                    Policy.preserve_deny_read_restrictions_from legacy
                      required
                  in
                  Matcher.resolve_access_uri policy denied_root ctx
                  = expected_root_access
                  && Target.validate_managed_deny_read_uri ctx ~required
                       policy
                     = (if expected_root_access = Models.Access_deny then
                          Error Target.shadowed_message
                        else Ok ())
                  && (match
                        Target.try_new_read_deny_matcher_with_context ctx
                          required
                      with
                      | Ok (Some matcher) ->
                          Matcher.is_read_denied_uri matcher child ctx
                      | _ -> false)
                  && List.for_all
                       (fun access ->
                         let reopened =
                           { policy with
                             Models.fs_entries =
                               policy.Models.fs_entries
                               @ [ path_entry child access ] }
                         in
                         Target.validate_managed_deny_read_uri ctx
                           ~required reopened
                         = Error Target.shadowed_message)
                       [ Models.Access_read; Models.Access_write ])
                [
                  ( Models.Fs_path (Uri.path_uri_to_string denied_root),
                    Models.Access_deny );
                  ( Models.Fs_glob_pattern
                      (Uri.inferred_native_path_string
                         (join_uri denied_root "*")),
                    Models.Access_read );
                ])
            [ ".codex"; ".git" ])
        [
          "file:///executor/home";
          "file:///C:/Users/executor";
          "file://server/share/executor";
        ] );
    ( "malformed_or_unresolvable_denials_fail_closed",
      let cwd = uri "file:///work/repo" in
      let ctx = context cwd [] None (Some []) in
      List.for_all
        (fun pattern ->
          match
            Target.try_new_read_deny_matcher_with_context ctx
              (restricted [ deny_glob pattern ])
          with
          | Error _ -> true
          | Ok _ -> false)
        [ "~/secrets/**"; "secrets/[z-a]" ]
      && (match
            Target.try_new_read_deny_matcher_with_context ctx
              (restricted [ deny_path (uri "file:///C:/private") ])
          with
          | Error _ -> true
          | Ok _ -> false)
      && (match
            Target.get_unreadable_roots_with_context_uri
              (context cwd [] None None)
              (restricted
                 [
                   Models.fs_entry
                     (Models.Fs_special Models.Special_tmpdir)
                     Models.Access_deny;
                 ])
          with
          | Error _ -> true
          | Ok _ -> false) );
    ( "slash_tmp_denials_follow_the_executor_convention",
      let policy =
        restricted
          [
            Models.fs_entry
              (Models.Fs_special Models.Special_slash_tmp)
              Models.Access_deny;
          ]
      in
      List.for_all
        (fun (base, active) ->
          let cwd = uri base in
          let ctx = context cwd [] None None in
          match Target.try_new_read_deny_matcher_with_context ctx policy with
          | Ok matcher ->
              (matcher <> None) = active
              && (match matcher with
                  | Some matcher ->
                      Matcher.is_read_denied_uri matcher
                        (join_uri cwd "/tmp/file") ctx
                  | None -> true)
          | Error _ -> false)
        [ ("file:///work", true); ("file:///C:/work", false) ] );
    ( "full_disk_read_policy_uses_the_executor_convention",
      List.for_all
        (fun (root_access, denial, posix, windows, unknown) ->
          let entries =
            Models.fs_entry
              (Models.Fs_special Models.Special_root)
              root_access
            :: (match denial with
                | Some value ->
                    [
                      Models.fs_entry (Models.Fs_special value)
                        Models.Access_deny;
                    ]
                | None -> [])
          in
          let policy = restricted entries in
          List.for_all
            (fun (convention, expected) ->
              Policy.has_full_disk_read_access_for_convention policy
                convention
              = expected)
            [
              (Some Enforcement.Posix, posix);
              (Some Enforcement.Windows, windows);
              (None, unknown);
            ]
          && Policy.has_full_disk_read_access policy
             = Policy.has_full_disk_read_access_for_convention policy
                 (Some Enforcement.Posix))
        [
          (Models.Access_read, None, true, true, true);
          (Models.Access_read, Some Models.Special_slash_tmp, false, true, false);
          (Models.Access_read, Some Models.Special_tmpdir, false, false, false);
          (Models.Access_write, Some Models.Special_minimal, false, false, false);
          (Models.Access_write, Some Models.Special_root, false, false, false);
        ] );
    ( "remote_workspace_write_keeps_metadata_protected",
      let cwd = uri "file:///C:/repo" in
      let extra = uri "file:///D:/extra" in
      let policy =
        Target.workspace_write_with_path_uris [ extra ] true true
      in
      let ctx = context cwd [ cwd ] None (Some []) in
      List.for_all
        (fun name ->
          List.mem
            (Models.fs_entry_skip_missing
               (Models.Fs_path
                  (Uri.path_uri_to_string (join_uri extra name)))
               Models.Access_read)
            policy.Models.fs_entries)
        [ ".git"; ".agents"; ".codex"; ".aws" ]
      && List.for_all
           (fun root ->
             Matcher.can_write_path_uri policy (join_uri root "file") ctx
             && List.for_all
                  (fun name ->
                    let path = join_uri (join_uri root name) "file" in
                    Target.can_read_path_uri policy path ctx
                    && not (Matcher.can_write_path_uri policy path ctx))
                  [ ".git"; ".agents"; ".codex"; ".aws" ])
           [ cwd; extra ] );
    ( "read_globs_reject_metacharacters_in_home_and_cwd_facts",
      List.for_all
        (fun prefix ->
          let parent = uri prefix in
          let directory = join_uri parent "sam[1]" in
          List.for_all
            (fun (pattern, cwd, home) ->
              let policy = restricted [ deny_glob pattern ] in
              let ctx = context cwd [ directory ] home None in
              (match
                 Target.try_new_read_deny_matcher_with_context ctx policy
               with
               | Error _ -> true
               | Ok _ -> false)
              && (match
                    Matcher.read_deny_matcher_from_context_uri policy ctx
                  with
                  | Some matcher ->
                      Matcher.is_read_denied_uri matcher
                        (join_uri directory "private/a.key") ctx
                  | None -> false))
            [
              ("~/private/*.key", parent, Some directory);
              ("private/*.key", directory, None);
            ])
        [ "file:///home"; "file:///C:/Users" ] );
    ( "workspace_globs_fail_closed_on_literal_root_metacharacters_on_every_host",
      List.for_all
        (fun prefix ->
          let root = join_uri (uri prefix) "sam[1]" in
          let policy =
            restricted
              [ deny_glob (Policy.project_roots_glob_pattern "private/*.key") ]
          in
          let materialized =
            Target.materialize_project_roots_with_path_uris [ root ] policy
          in
          materialized = restricted [ deny_path root ]
          && (match Uri.to_abs_path root with
              | Ok native_root ->
                  Target.materialize_project_roots_with_workspace_roots
                    [ native_root ] policy
                  = materialized
              | Error _ -> true))
        [ "file:///home"; "file:///C:/Users" ] );
    ( "materializing_legacy_home_relative_workspace_denials_removes_all_grants",
      List.for_all
        (fun (root_text, home_text) ->
          let root = uri root_text in
          let home = uri home_text in
          let convention = Uri.infer_path_convention root in
          List.for_all
            (fun subpath ->
              match convention with
              | Some convention
                when Uri.home_relative_suffix convention subpath = None ->
                  true
              | _ ->
                  let denied_path =
                    if contains subpath "*" then
                      Models.Fs_glob_pattern
                        (Policy.project_roots_glob_pattern subpath)
                    else
                      Models.Fs_special
                        (Models.Special_project_roots
                           { subpath = Some subpath })
                  in
                  let policy =
                    restricted
                      [
                        Models.fs_entry
                          (Models.Fs_special Models.Special_root)
                          Models.Access_read;
                        Models.fs_entry
                          (Models.Fs_special
                             (Models.Special_project_roots
                                { subpath = None }))
                          Models.Access_write;
                        path_entry home Models.Access_write;
                        Models.fs_entry denied_path Models.Access_deny;
                      ]
                  in
                  let materialized =
                    [
                      Target.materialize_project_roots_with_path_uris
                        [ root ] policy;
                      Target.with_materialized_project_roots_for_path_uris
                        [ root ] policy;
                    ]
                    @ (match Uri.to_abs_path root with
                       | Ok native_root ->
                           [
                             Target
                             .materialize_project_roots_with_workspace_roots
                               [ native_root ] policy;
                           ]
                       | Error _ -> [])
                  in
                  List.for_all
                    (fun policy -> policy = restricted [])
                    materialized)
            [ "~"; "~/private/*.env"; "~\\private"; "~\\private\\*.env" ])
        [
          ("file:///work/repo", "file:///home/sam");
          ("file:///C:/work/repo", "file:///D:/Users/sam");
        ] );
  ]

(* ---------- approved-command materialization ---------- *)

let workspace_entry subpath access =
  Models.fs_entry
    (Models.Fs_special
       (Models.Special_project_roots { subpath = Some subpath }))
    access

let checks_approved =
  [
    ( "approved_command_grants_root_metadata_unless_explicitly_denied",
      List.for_all
        (fun path ->
          let cwd = uri path in
          let ctx = context cwd [ cwd ] None (Some []) in
          let root =
            match Matcher.file_system_root ctx with
            | Some root -> root
            | None -> failwith "no file system root"
          in
          let private_dir = join_uri cwd "private" in
          let pattern = Policy.project_roots_glob_pattern "**/*.env" in
          let policy =
            let read_only = Models.fs_policy_read_only () in
            { read_only with
              Models.fs_entries =
                read_only.Models.fs_entries
                @ [
                    path_entry cwd Models.Access_write;
                    workspace_entry "private" Models.Access_deny;
                    path_entry (join_uri private_dir "public")
                      Models.Access_read;
                    path_entry (join_uri private_dir "writable")
                      Models.Access_write;
                    deny_glob pattern;
                  ] }
          in
          let approved = Target.for_approved_command_uri ctx policy in
          let expected =
            restricted
              ([
                 Models.fs_entry
                   (Models.Fs_special Models.Special_root)
                   Models.Access_write;
                 deny_path private_dir;
                 deny_glob
                   (Uri.inferred_native_path_string
                      (join_uri cwd "**/*.env"));
               ]
              @ List.map
                  (fun name ->
                    path_entry (join_descendant_uri root name)
                      Models.Access_write)
                  [ ".git"; ".agents"; ".codex"; ".aws" ])
          in
          let wire_roundtrip =
            Models.fs_policy_of_json (Models.fs_policy_to_json approved)
            = Ok approved
          in
          let metadata_writable =
            List.for_all
              (fun name ->
                Matcher.can_write_path_uri approved
                  (join_descendant_uri root name) ctx)
              [ ".git"; ".agents"; ".codex"; ".aws" ]
          in
          let matcher_denies =
            match
              Target.try_new_read_deny_matcher_with_context ctx approved
            with
            | Ok (Some matcher) ->
                List.for_all
                  (fun denied ->
                    Matcher.is_read_denied_uri matcher
                      (join_uri cwd denied) ctx)
                  [
                    "private/public/file";
                    "private/writable/file";
                    "nested/secret.env";
                  ]
            | _ -> false
          in
          let root_path name = join_descendant_uri root name in
          let ordinary =
            restricted
              [
                path_entry root Models.Access_write;
                deny_path (root_path ".git");
                deny_glob
                  (Uri.inferred_native_path_string
                     (root_path ".agent?"));
                deny_path (root_path ".codex/private");
                deny_glob
                  (Uri.inferred_native_path_string
                     (root_path ".codex/*.env"));
              ]
          in
          let approved_ordinary =
            Target.for_approved_command_uri ctx ordinary
          in
          let metadata_paths =
            List.map root_path [ ".git"; ".agents"; ".codex" ]
          in
          approved = expected && wire_roundtrip && metadata_writable
          && Matcher.can_write_path_uri approved
               (join_uri cwd ".git/FETCH_HEAD") ctx
          && matcher_denies
          && List.map
               (fun path ->
                 Matcher.can_write_path_uri ordinary path ctx)
               metadata_paths
             = [ false; false; false ]
          && List.map
               (fun path ->
                 Matcher.can_write_path_uri approved_ordinary path ctx)
               metadata_paths
             = [ false; false; true ]
          && Matcher.can_write_path_uri approved_ordinary
               (root_path ".codex/public") ctx
          && (not
                (Matcher.can_write_path_uri approved_ordinary
                   (root_path ".codex/private/file") ctx))
          && (match
                Target.try_new_read_deny_matcher_with_context ctx
                  approved_ordinary
              with
              | Ok (Some matcher) ->
                  List.map
                    (fun path ->
                      Matcher.is_read_denied_uri matcher (root_path path)
                        ctx)
                    [
                      ".git"; ".agents"; ".codex/private/file";
                      ".codex/secret.env"; ".codex/public";
                    ]
                  = [ true; true; true; true; false ]
              | _ -> false))
        [
          "file:///work/repo"; "file:///C:/work/repo";
          "file://server/share/repo";
        ] );
    ( "linux_root_metadata_writes_inherit_the_root_without_reopening_other_paths",
      let dir = scratch "linux-root" in
      let cwd =
        match Enforcement.canonicalize_following_symlinks dir with
        | Ok canonical -> canonical
        | Error _ -> dir
      in
      let root = uri "file:///" in
      let policy =
        restricted
          [
            path_entry root Models.Access_write;
            deny_path (Uri.from_abs_path (cwd ^ "/private"));
          ]
      in
      let linux_roots policy =
        match
          Root_projection.resolve_for_enforcement policy cwd
            Enforcement.Projection_linux_mounts
        with
        | Ok resolved -> resolved.Enforcement.rfp_writable_roots
        | Error _ -> []
      in
      let roots = linux_roots policy in
      let metadata =
        List.map
          (fun name ->
            path_entry (join_descendant_uri root name) Models.Access_write)
          [ ".git"; ".agents"; ".codex"; ".aws" ]
      in
      let policy_with_metadata =
        { policy with
          Models.fs_entries = policy.Models.fs_entries @ metadata }
      in
      let roots_with_metadata = linux_roots policy_with_metadata in
      let standalone = restricted metadata in
      (match roots with
       | first :: _ ->
           first.Enforcement.wr_protected_metadata_names
           = [ ".git"; ".agents"; ".codex"; ".aws" ]
       | [] -> false)
      && List.map
           (fun root -> root.Enforcement.wr_root)
           roots_with_metadata
         = [ "/" ]
      && (match roots_with_metadata with
          | first :: _ -> first.Enforcement.wr_protected_metadata_names = []
          | [] -> false)
      && linux_roots standalone
         = Policy.get_writable_roots_with_cwd standalone cwd );
    ( "approved_command_discards_other_volume_grants_before_materialization",
      let cwd = uri "file:///C:/run" in
      let workspace_root = uri "file:///C:/work" in
      let ctx = context cwd [ workspace_root ] None (Some []) in
      let policy =
        let read_only = Models.fs_policy_read_only () in
        { read_only with
          Models.fs_entries =
            read_only.Models.fs_entries
            @ [
                workspace_entry "D:\\vault" Models.Access_read;
                path_entry (uri "file:///D:/scoped") Models.Access_write;
                workspace_entry "private" Models.Access_deny;
              ] }
      in
      let approved = Target.for_approved_command_uri ctx policy in
      List.map
        (fun path ->
          Matcher.resolve_access_uri approved (uri path) ctx)
        [
          "file:///C:/work/public";
          "file:///C:/work/private/file";
          "file:///D:/scoped";
        ]
      = [ Models.Access_write; Models.Access_deny; Models.Access_deny ] );
    ( "approved_command_declines_root_or_unresolvable_denials",
      List.for_all
        (fun path ->
          let cwd = uri path in
          let known = context cwd [ cwd ] None (Some []) in
          let root =
            match Matcher.file_system_root known with
            | Some root -> root
            | None -> failwith "no file system root"
          in
          List.for_all
            (fun (ctx, denied) ->
              let policy =
                let read_only = Models.fs_policy_read_only () in
                { read_only with
                  Models.fs_entries =
                    read_only.Models.fs_entries
                    @ [
                        Models.fs_entry denied Models.Access_deny;
                        path_entry cwd Models.Access_write;
                      ] }
              in
              Target.for_approved_command_uri ctx policy = policy)
            [
              (known, Models.Fs_special Models.Special_root);
              (known, Models.Fs_path (Uri.path_uri_to_string root));
              ( known,
                Models.Fs_glob_pattern
                  (Uri.inferred_native_path_string root) );
              (known, Models.Fs_glob_pattern "secrets/[z-a]");
              ( known,
                Models.Fs_special
                  (Models.Special_project_roots
                     { subpath = Some "~/private" }) );
              ( context cwd [] None (Some []),
                Models.Fs_special
                  (Models.Special_project_roots
                     { subpath = Some "private" }) );
              ( context cwd [] None (Some []),
                Models.Fs_glob_pattern
                  (Policy.project_roots_glob_pattern "**/*.env") );
            ])
        [ "file:///work/repo"; "file:///C:/work/repo" ] );
  ]

(* ---------- local aliases (macOS arm, probes injected) ---------- *)

(* System-alias normalization over the scratch symlink:
   the logical spelling resolves to the physical root, the
   way /tmp resolves to /private/tmp upstream. *)
let alias_normalizer logical physical path =
  if path = logical then Ok physical
  else if
    String.length path > String.length logical
    && String.sub path 0 (String.length logical) = logical
    && path.[String.length logical] = '/'
  then
    Ok
      (physical
      ^ String.sub path (String.length logical)
          (String.length path - String.length logical))
  else Ok path

let checks_local_aliases =
  [
    ( "local_aliases_keep_read_only_and_deny_overrides",
      let base = scratch "local-alias" in
      let physical = base ^ "/real" in
      let logical = base ^ "/link" in
      (try Unix.mkdir physical 0o755 with Unix.Unix_error _ -> ());
      (try Unix.symlink physical logical with Unix.Unix_error _ -> ());
      let logical_uri = Uri.from_abs_path logical in
      let physical_uri = Uri.from_abs_path physical in
      let ctx = context physical_uri [ physical_uri ] None None in
      let normalize = alias_normalizer logical physical in
      List.for_all
        (fun writable ->
          List.for_all
            (fun restricted_root ->
              List.for_all
                (fun access ->
                  let policy =
                    restricted
                      [
                        path_entry writable Models.Access_write;
                        path_entry
                          (join_uri restricted_root "protected")
                          access;
                      ]
                  in
                  match
                    Target.prepare_local_matching ~macos:true
                      ~normalize_aliases:normalize policy ctx
                  with
                  | Error _ -> false
                  | Ok matching ->
                      List.for_all
                        (fun spelling ->
                          let protected =
                            join_uri spelling "protected/missing/file"
                          in
                          Target.local_can_write_path matching
                            (join_uri spelling "missing/file")
                          = Ok true
                          && Target.local_can_write_path matching protected
                             = Ok false
                          && Target.local_resolve_access matching protected
                             = access
                          && Target.local_can_write_path matching
                               (join_uri spelling ".codex/config.toml")
                             = Ok false)
                        [ logical_uri; physical_uri ])
                [ Models.Access_read; Models.Access_deny ])
            [ logical_uri; physical_uri ])
        [ logical_uri; physical_uri ] );
    ( "equivalent_alias_entries_keep_restrictive_precedence",
      let base = scratch "local-alias-equivalent" in
      let physical = base ^ "/real" in
      let logical = base ^ "/link" in
      (try Unix.mkdir physical 0o755 with Unix.Unix_error _ -> ());
      (try Unix.symlink physical logical with Unix.Unix_error _ -> ());
      let logical_uri = Uri.from_abs_path logical in
      let physical_uri = Uri.from_abs_path physical in
      let ctx = context physical_uri [ physical_uri ] None None in
      let policy =
        restricted
          [
            path_entry physical_uri Models.Access_write;
            path_entry logical_uri Models.Access_deny;
          ]
      in
      match
        Target.prepare_local_matching ~macos:true
          ~normalize_aliases:(alias_normalizer logical physical)
          policy ctx
      with
      | Error _ -> false
      | Ok matching ->
          Target.local_resolve_access matching
            (join_uri physical_uri "missing")
          = Models.Access_deny );
    ( "local_metadata_case_aliases_respect_filesystem_and_explicit_grants",
      let base = scratch "local-metadata-case" in
      let parent_native =
        match Enforcement.canonicalize_following_symlinks base with
        | Ok canonical -> canonical
        | Error _ -> base
      in
      let workspace_native = parent_native ^ "/workspace" in
      (try Unix.mkdir workspace_native 0o755 with Unix.Unix_error _ -> ());
      (try Unix.mkdir (workspace_native ^ "/.git") 0o755
       with Unix.Unix_error _ -> ());
      let case_insensitive =
        Sys.file_exists (workspace_native ^ "/.GIT")
      in
      let parent = Uri.from_abs_path parent_native in
      let root = Uri.from_abs_path workspace_native in
      let ctx = context root [ root ] None None in
      let policy =
        restricted
          [
            path_entry parent Models.Access_write;
            path_entry root Models.Access_write;
          ]
      in
      (* The upstream arm reads case sensitivity from the
         filesystem; the forced-insensitive arm pins the same
         semantics where this host's filesystem is sensitive. *)
      List.for_all
        (fun insensitive ->
          let probe _ = Ok insensitive in
          let prepare policy =
            Target.prepare_local_matching ~macos:true
              ~normalize_aliases:(fun path -> Ok path)
              ~is_case_insensitive_filesystem:probe policy ctx
          in
          match prepare policy with
          | Error _ -> false
          | Ok matching ->
              let root_alias = join_uri parent "WORKSPACE" in
              List.for_all
                (fun relative ->
                  let path = join_uri root relative in
                  Target.local_can_write_path matching path
                  = Ok (not insensitive)
                  && Matcher.can_write_path_uri policy path ctx)
                [ ".GIT/config"; ".CoDeX/config.toml"; ".AGENTS/new"; ".AWS/config" ]
              && List.for_all
                   (fun relative ->
                     let path = join_uri root_alias relative in
                     Target.local_can_write_path matching path
                     = Ok (not insensitive)
                     && Matcher.can_write_path_uri policy path ctx)
                   [ ".GIT/config"; ".git/config"; ".CoDeX/config.toml" ]
              && List.for_all
                   (fun name ->
                     let explicitly_writable =
                       { policy with
                         Models.fs_entries =
                           policy.Models.fs_entries
                           @ [
                               path_entry (join_uri root name)
                                 Models.Access_write;
                             ] }
                     in
                     match prepare explicitly_writable with
                     | Error _ -> false
                     | Ok matching ->
                         List.for_all
                           (fun spelling ->
                             Target.local_can_write_path matching
                               (join_uri spelling ".GIT/config")
                             = Ok true)
                           [ root; root_alias ])
                   [ ".git"; ".GIT" ]
              && List.for_all
                   (fun (grant, restriction, candidate) ->
                     List.for_all
                       (fun access ->
                         let restricted_policy =
                           { policy with
                             Models.fs_entries =
                               policy.Models.fs_entries
                               @ [
                                   path_entry (join_uri root grant)
                                     Models.Access_write;
                                   path_entry
                                     (join_uri root restriction)
                                     access;
                                 ] }
                         in
                         match prepare restricted_policy with
                         | Error _ -> false
                         | Ok matching ->
                             Target.local_can_write_path matching
                               (join_uri root candidate)
                             = Ok (not insensitive))
                       [ Models.Access_read; Models.Access_deny ])
                   [
                     (".git", ".GIT/private", ".git/private");
                     (".GIT", ".git/private", ".GIT/private");
                   ]
              && (let missing_root = join_uri root "missing" in
                  let missing_policy =
                    restricted [ path_entry missing_root Models.Access_write ]
                  in
                  match prepare missing_policy with
                  | Error _ -> false
                  | Ok matching ->
                      Target.local_can_write_path matching
                        (join_uri missing_root ".GIT/config")
                      = Ok (not insensitive))
              && Target.local_can_write_path matching
                   (join_uri root "nested/.GIT/config")
                 = Ok true)
        [ case_insensitive; true ] );
  ]

let checks = checks_target @ checks_approved @ checks_local_aliases

let check_count = List.length checks
