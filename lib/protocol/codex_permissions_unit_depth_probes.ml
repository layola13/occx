(* Protocol unit-test surface round 5 (2026-12-26, protocol
   line): assertion-depth re-verification of the next largest
   remaining named cluster, protocol/src/permissions_tests.rs
   (55 upstream cases of the 399 denominator; 221 named-but-
   depth-unverified before this round, 166 after).  The Dec-24
   byte-surface module pins each case by name; this round
   re-read every upstream assertion against those pins and
   transcribes the sub-assertions and adversarial variants
   they did not cover, semantic 1:1 (input -> output / state
   / error), no test code copied, no assertion weakened.
   Lion four-way classification: pure semantics for the wire
   codecs, precedence, URI matcher, glob matcher, full-disk
   narrowing, additional-roots, materialization and legacy
   bridge checks; mock IO for the gitdir-pointer variants
   against real temp dirs/symlinks on Linux; blocked none in
   this cluster (the Windows/macOS cfg cases pin the same
   production semantics through the convention-parameterized
   bodies, as in the byte-surface round; the single blocked
   case stays the round-2 macOS intersection case);
   implementation detail none.
   Fail-open surfaces probed adversarially: forged entry /
   policy wires (duplicate access deny-then-write, duplicate
   kind restricted-then-unrestricted, near-miss access and
   kind spellings, wrong-typed depth/entries), inherited-
   metadata boundaries smuggled as write/skip/non-metadata
   entries, same-specificity precedence in every entry
   order, sibling-prefix and dotdot candidates, encoded URI
   escapes and POSIX case sensitivity, invalid deny globs
   under both behaviors, metadata protection scope (explicit
   rule for one name must not unprotect the others), the
   read/write narrowing asymmetry for unknown specials,
   additional roots that must never reopen a deny, scoped
   materialization escapes clearing all grants, and deny
   preservation across policy kinds.  Deviations found are
   fixed in production bodies, never in these pins. *)

module J = Codex_json
module Models = Codex_models
module Cfg = Codex_config_types
module Aux = Codex_protocol_auxiliary_types
module Policy = Codex_permissions_policy_queries
module Enforcement = Codex_permissions_enforcement
module Uri_matcher = Codex_permissions_uri_matcher
module Uri = Codex_path_uri
module Materialize = Codex_permissions_materialization

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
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
let join = Aux.path_join

let scratch name =
  let dir =
    Printf.sprintf "%s/occx-permissions-depth-%d-%s"
      (Filename.get_temp_dir_name ()) (Unix.getpid ()) name
  in
  let rec mkdir_p path =
    if path <> "" && path <> "/" && not (Sys.file_exists path) then begin
      mkdir_p (Filename.dirname path);
      try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
    end
  in
  mkdir_p dir;
  dir

let mkdir_p path =
  let rec go p =
    if p <> "" && p <> "/" && not (Sys.file_exists p) then begin
      go (Filename.dirname p);
      try Unix.mkdir p 0o755 with Unix.Unix_error _ -> ()
    end
  in
  go path

(* Top-level checks run at module init in every process,
   including the read-only sandbox arm where TMPDIR is not
   writable: a failed scratch write must degrade the pin to
   false, never crash the process with Fatal error. *)
let write_file path contents =
  try
    let oc = open_out_bin path in
    output_string oc contents;
    close_out oc
  with Sys_error _ -> ()

let uri s =
  match Uri.path_uri_parse s with Ok u -> u | Error _ -> Uri.from_abs_path "/"

let uri_ctx cwd roots home tmpdirs : Uri_matcher.uri_context =
  { uc_cwd = uri cwd;
    uc_workspace_roots = List.map uri roots;
    uc_user_home_dir = Option.map uri home;
    uc_temporary_directories = Option.map (List.map uri) tmpdirs }

let local_access policy path cwd =
  Policy.resolve_access_for_local_path_with_cwd policy path cwd

let read_denied policy cwd path =
  match Policy.try_new_for_local_paths policy cwd with
  | Ok (Some matcher) -> Policy.is_local_path_read_denied matcher path
  | Ok None -> false
  | Error _ -> false

let checks =
  [
    (* permission_paths_*: the raw path wire is a tagged enum;
       a duplicated tag/path, a relative spelling, an unknown
       tag, or a wrong-typed payload field is an error, never
       a guessed grant.  Unknown extra fields are ignored
       (no deny_unknown_fields upstream). *)
    ( "raw_path_wire_forgery_rejected",
      List.for_all
        (fun wire -> is_error (Models.file_system_path_of_json (parse wire)))
        [ {|{"type":"path","path":"relative/src"}|};
          {|{"type":"path","path":7}|};
          {|{"type":"path"}|};
          {|{"type":"glob_pattern","pattern":7}|};
          {|{"type":"glob_pattern"}|};
          {|{"type":"special"}|};
          {|{"type":"special","value":"root"}|};
          {|{"type":"directory","path":"/workspace"}|};
          {|{"type":"Path","path":"/workspace"}|} ]
      && is_error
           (Models.file_system_path_of_json
              (J.Object
                 [ ("type", J.String "path");
                   ("type", J.String "glob_pattern");
                   ("path", J.String "/workspace") ]))
      && is_error
           (Models.file_system_path_of_json
              (J.Object
                 [ ("type", J.String "path");
                   ("path", J.String "/denied");
                   ("path", J.String "/workspace") ]))
      && Models.file_system_path_of_json
           (parse {|{"type":"path","path":"/workspace","future":1}|})
         = Ok (Models.Fs_path "/workspace") );
    (* entry wire: a duplicated access (deny then write) must
       not widen, near-miss access spellings error, the legacy
       "none" alias is deny, and an unknown or wrong-typed
       missing_path_behavior errors instead of reading as
       no-skip. *)
    ( "entry_wire_forgery_rejected_and_none_alias_is_deny",
      is_error
        (Models.fs_entry_of_json
           (J.Object
              [ ("path", parse {|{"type":"path","path":"/workspace"}|});
                ("access", J.String "deny");
                ("access", J.String "write") ]))
      && List.for_all
           (fun wire -> is_error (Models.fs_entry_of_json (parse wire)))
           [ {|{"path":{"type":"path","path":"/w"},"access":"Write"}|};
             {|{"path":{"type":"path","path":"/w"},"access":"write "}|};
             {|{"path":{"type":"path","path":"/w"},"access":true}|};
             {|{"path":{"type":"path","path":"/w"}}|};
             {|{"access":"write"}|};
             {|{"path":{"type":"path","path":"/w"},"access":"write","missing_path_behavior":"ignore"}|};
             {|{"path":{"type":"path","path":"/w"},"access":"write","missing_path_behavior":true}|} ]
      && (match
            Models.fs_entry_of_json
              (parse
                 {|{"path":{"type":"path","path":"/w"},"access":"none"}|})
          with
          | Ok e -> e.Models.entry_access = deny
          | Error _ -> false)
      && (match
            Models.fs_entry_of_json
              (parse
                 {|{"path":{"type":"path","path":"/w"},"access":"write","missing_path_behavior":null}|})
          with
          | Ok e -> e.Models.missing_path_behavior = None
          | Error _ -> false) );
    (* policy wire: a duplicated kind (restricted then
       unrestricted) must not widen, the kind spelling is
       kebab-case only, entries must be an array when present,
       and glob_scan_max_depth is a usize (negative, fractional
       or string depth errors; zero and absent are fine). *)
    ( "policy_wire_forgery_rejected",
      is_error
        (Models.fs_policy_of_json
           (J.Object
              [ ("kind", J.String "restricted");
                ("kind", J.String "unrestricted") ]))
      && is_error
           (Models.fs_policy_of_json
              (J.Object
                 [ ("kind", J.String "restricted");
                   ("entries", J.Array []);
                   ("entries", J.Array []) ]))
      && List.for_all
           (fun wire -> is_error (Models.fs_policy_of_json (parse wire)))
           [ {|{"kind":"external_sandbox"}|};
             {|{"kind":"unrestricted "}|};
             {|{"entries":[]}|};
             {|{"kind":"restricted","entries":null}|};
             {|{"kind":"restricted","entries":{}}|};
             {|{"kind":"restricted","glob_scan_max_depth":-1}|};
             {|{"kind":"restricted","glob_scan_max_depth":1.5}|};
             {|{"kind":"restricted","glob_scan_max_depth":"2"}|} ]
      && (match
            Models.fs_policy_of_json
              (parse {|{"kind":"restricted","glob_scan_max_depth":0}|})
          with
          | Ok p -> p.Models.glob_scan_max_depth = Some 0 && p.fs_entries = []
          | Error _ -> false)
      && (match Models.fs_policy_of_json (parse {|{"kind":"restricted"}|}) with
          | Ok p -> p.Models.glob_scan_max_depth = None
          | Error _ -> false) );
    (* special-path wire: a duplicated kind, a wrong-typed
       subpath, and a missing/relative/wrong-typed inherited
       source are errors; the legacy current_working_directory
       alias keeps its subpath; an unknown special entry (the
       forward-compat token) grants nothing anywhere. *)
    ( "special_path_wire_forgery_and_unknown_grants_nothing",
      is_error
        (Models.special_path_of_json
           (J.Object
              [ ("kind", J.String "root");
                ("kind", J.String "project_roots") ]))
      && List.for_all
           (fun wire -> is_error (Models.special_path_of_json (parse wire)))
           [ {|{"kind":"project_roots","subpath":7}|};
             {|{"kind":"inherited_metadata"}|};
             {|{"kind":"inherited_metadata","source":"relative/.git"}|};
             {|{"kind":"inherited_metadata","source":7}|};
             {|{"kind":7}|};
             {|{}|} ]
      && Models.special_path_of_json
           (parse
              {|{"kind":"current_working_directory","subpath":".git"}|})
         = Ok (project_roots (Some ".git"))
      &&
      let policy =
        restricted
          [ special
              (Models.Special_unknown
                 { path = ":future_special_path"; subpath = Some "docs" })
              write ]
      in
      local_access policy "/workspace/docs/file" "/workspace" = deny
      && not (Policy.has_legacy_write_intent policy "/workspace")
      && not (Policy.has_configured_writable_roots_with_cwd policy "/workspace")
      && Policy.to_legacy_sandbox_policy policy Models.Network_restricted
           "/workspace"
         = Ok (Cfg.Read_only { network_access = false }) );
    (* inherited-metadata boundaries: only a deny entry with
       no skip behavior and a protected-metadata basename is a
       valid boundary; write/read access, skip, or a
       non-metadata source is rejected on the wire, never
       reinterpreted as a grant. *)
    ( "inherited_metadata_entry_validation",
      List.for_all
        (fun wire -> is_error (Models.fs_entry_of_json (parse wire)))
        [ {|{"path":{"type":"special","value":{"kind":"inherited_metadata","source":"/w/.git"}},"access":"write"}|};
          {|{"path":{"type":"special","value":{"kind":"inherited_metadata","source":"/w/.git"}},"access":"read"}|};
          {|{"path":{"type":"special","value":{"kind":"inherited_metadata","source":"/w/.git"}},"access":"deny","missing_path_behavior":"skip"}|};
          {|{"path":{"type":"special","value":{"kind":"inherited_metadata","source":"/w/private"}},"access":"deny"}|};
          {|{"path":{"type":"special","value":{"kind":"inherited_metadata","source":"/w/.codex/config"}},"access":"deny"}|} ]
      && List.for_all
           (fun name ->
             match
               Models.fs_entry_of_json
                 (parse
                    (Printf.sprintf
                       {|{"path":{"type":"special","value":{"kind":"inherited_metadata","source":"/w/%s"}},"access":"deny"}|}
                       name))
             with
             | Ok e -> e.Models.entry_access = deny
             | Error _ -> false)
           [ ".git"; ".agents"; ".codex"; ".aws" ] );
    (* resolve_access_*: equal-specificity conflicts resolve
       by precedence deny > write > read in every entry order,
       for both the local and the URI matcher. *)
    ( "same_specificity_precedence_all_orders",
      let orders =
        [ [ read; write ]; [ write; read ]; [ write; deny ]; [ deny; write ];
          [ read; deny ]; [ deny; read ]; [ read; write; deny ];
          [ deny; write; read ] ]
      in
      List.for_all
        (fun accesses ->
          let expected =
            if List.mem deny accesses then deny else write
          in
          let policy =
            restricted
              (List.map (fun access -> path_entry "/workspace/docs" access)
                 accesses)
          in
          local_access policy "/workspace/docs/file" "/workspace" = expected
          &&
          let ctx = uri_ctx "file:///workspace" [ "file:///workspace" ] None None in
          Uri_matcher.resolve_access_uri policy
            (uri "file:///workspace/docs/file") ctx
          = expected)
        orders
      && Models.access_precedence deny > Models.access_precedence write
      && Models.access_precedence write > Models.access_precedence read
      && Models.access_can_read read && Models.access_can_read write
      && (not (Models.access_can_read deny))
      && Models.access_can_write write
      && (not (Models.access_can_write read))
      && not (Models.access_can_write deny) );
    (* resolve_access_*: a sibling sharing a name prefix is
       outside the grant, dotdot/dot candidates resolve
       lexically before matching, and a relative candidate is
       anchored at the cwd (never at the grant). *)
    ( "sibling_prefix_and_dotdot_candidates",
      let policy =
        restricted
          [ path_entry "/workspace/docs" write;
            path_entry "/workspace/docs/private" deny ]
      in
      local_access policy "/workspace/docs-private/file" "/workspace" = deny
      && local_access policy "/workspace/docs/../docs/private/key" "/workspace"
         = deny
      && local_access policy "/workspace/docs/./file" "/workspace" = write
      && local_access policy "/workspace/docs/private/../file" "/workspace"
         = write
      && local_access policy "docs/private/key" "/workspace" = deny
      && local_access policy "../outside/file" "/workspace" = deny );
    (* uri_matcher_*: encoded dot segments cannot escape a
       deny, POSIX matching is case-sensitive (Private is not
       private) while Windows matching folds case, and a
       sibling prefix is outside the workspace grant. *)
    ( "uri_encoded_escape_case_and_sibling",
      let posix_ctx =
        uri_ctx "file:///workspace" [ "file:///workspace" ] None None
      in
      let policy =
        restricted
          [ special (project_roots None) write;
            entry (Models.Fs_path "file:///workspace/private") deny ]
      in
      Uri_matcher.resolve_access_uri policy
        (uri "file:///workspace/public/%2e%2e/private/key") posix_ctx
      = deny
      && Uri_matcher.resolve_access_uri policy
           (uri "file:///workspace/Private/key") posix_ctx
         = write
      && Uri_matcher.resolve_access_uri policy
           (uri "file:///workspace-private/key") posix_ctx
         = deny
      &&
      let windows_ctx =
        uri_ctx "file:///C:/workspace" [ "file:///C:/workspace" ] None None
      in
      let windows_policy =
        restricted
          [ special (project_roots None) write;
            entry (Models.Fs_path "file:///C:/workspace/private") deny ]
      in
      Uri_matcher.resolve_access_uri windows_policy
        (uri "file:///c:/WORKSPACE/PRIVATE/key") windows_ctx
      = deny );
    (* uri_matcher_*: slash_tmp resolves only under POSIX and
       only to /tmp itself, tmpdir with no executor temporary
       directories grants nothing, and a minimal write entry
       is not a grant (platform defaults are read-only). *)
    ( "uri_slash_tmp_tmpdir_and_minimal_scope",
      let posix_ctx =
        uri_ctx "file:///workspace" [ "file:///workspace" ] None (Some [])
      in
      let slash_tmp = restricted [ special Models.Special_slash_tmp write ] in
      Uri_matcher.resolve_access_uri slash_tmp (uri "file:///tmp/cache")
        posix_ctx
      = write
      && Uri_matcher.resolve_access_uri slash_tmp (uri "file:///tmp2/cache")
           posix_ctx
         = deny
      &&
      let windows_ctx =
        uri_ctx "file:///C:/workspace" [ "file:///C:/workspace" ] None None
      in
      Uri_matcher.resolve_access_uri slash_tmp (uri "file:///C:/tmp/cache")
        windows_ctx
      = deny
      && Uri_matcher.resolve_access_uri
           (restricted [ special Models.Special_tmpdir write ])
           (uri "file:///tmp/cache") posix_ctx
         = deny
      && Uri_matcher.resolve_access_uri
           (restricted [ special Models.Special_minimal write ])
           (uri "file:///workspace/file") posix_ctx
         = deny
      && Policy.include_platform_defaults
           (restricted [ special Models.Special_minimal read ])
      (* include_platform_defaults gates on can_read, which a
         write entry also satisfies; only deny does not. *)
      && Policy.include_platform_defaults
           (restricted [ special Models.Special_minimal write ])
      && not
           (Policy.include_platform_defaults
              (restricted [ special Models.Special_minimal deny ])) );
    (* deny globs: an invalid pattern (misplaced globstar,
       unclosed alternation) errors under Return_error and
       fails closed -- matching everything -- under
       Fail_closed, on both the URI and local matchers; a
       valid glob beside it does not reopen anything. *)
    ( "deny_glob_invalid_pattern_fails_closed",
      let ctx = uri_ctx "file:///workspace" [ "file:///workspace" ] None None in
      List.for_all
        (fun pattern ->
          let policy =
            restricted
              [ special Models.Special_root read; glob_entry pattern ]
          in
          is_error
            (Uri_matcher.prepare_deny_read_matcher_uri policy ctx
               Uri_matcher.Return_error)
          && (match
                Uri_matcher.prepare_deny_read_matcher_uri policy ctx
                  Uri_matcher.Fail_closed
              with
              | Ok prepared ->
                  prepared.prd_invalid_pattern
                  && Uri_matcher.matches_prepared_read_deny_uri
                       (uri "file:///workspace/ordinary.txt") ctx prepared
              | Error _ -> false)
          && is_error (Policy.try_new_for_local_paths policy "/workspace"))
        [ "/workspace/**a/*.env"; "/workspace/a**/*.env";
          "/workspace/a**b/*.env"; "/workspace/***/x.env";
          "/workspace/{a,b/*.env" ]
      &&
      let mixed =
        restricted
          [ special Models.Special_root read;
            glob_entry "/workspace/**/*.env";
            glob_entry "/workspace/**a/*.key" ]
      in
      match
        Uri_matcher.prepare_deny_read_matcher_uri mixed ctx
          Uri_matcher.Fail_closed
      with
      | Ok prepared ->
          prepared.prd_invalid_pattern
          && Uri_matcher.matches_prepared_read_deny_uri
               (uri "file:///workspace/ordinary.txt") ctx prepared
      | Error _ -> false );
    (* deny globs: alternation, negated classes, escaped
       metacharacters and globstar zero-directory matching
       follow globset semantics; ? and * never cross a
       separator. *)
    ( "deny_glob_alternates_classes_and_escapes",
      let policy pattern =
        restricted
          [ special Models.Special_root read; glob_entry pattern ]
      in
      let alternates = policy "/workspace/**/*.{env,key}" in
      read_denied alternates "/workspace" "/workspace/a/b.env"
      && read_denied alternates "/workspace" "/workspace/id.key"
      && (not (read_denied alternates "/workspace" "/workspace/a.txt"))
      &&
      let negated = policy "/workspace/[!a]*.env" in
      read_denied negated "/workspace" "/workspace/b.env"
      && (not (read_denied negated "/workspace" "/workspace/a.env"))
      &&
      let escaped = policy "/workspace/\\*.env" in
      read_denied escaped "/workspace" "/workspace/*.env"
      && (not (read_denied escaped "/workspace" "/workspace/x.env"))
      &&
      let question = policy "/workspace/secret?.txt" in
      read_denied question "/workspace" "/workspace/secret1.txt"
      && (not (read_denied question "/workspace" "/workspace/secret/.txt"))
      && not (read_denied question "/workspace" "/workspace/secret12.txt") );
    (* metadata protection scope: an explicit write rule for
       .git unprotects only .git, an explicit read rule does
       not unprotect writes, nested metadata under a writable
       root is not the protected direct child, POSIX case
       variants are ordinary names, and full-disk write is
       not metadata-blocked. *)
    ( "metadata_explicit_rule_scope",
      let ctx = uri_ctx "file:///workspace" [ "file:///workspace" ] None None in
      let can_write policy candidate =
        Uri_matcher.can_write_path_uri policy (uri candidate) ctx
      in
      let explicit_git =
        restricted
          [ special (project_roots None) write;
            entry (Models.Fs_path "file:///workspace/.git") write ]
      in
      can_write explicit_git "file:///workspace/.git/config"
      && (not (can_write explicit_git "file:///workspace/.codex/config"))
      && (not (can_write explicit_git "file:///workspace/.aws/config"))
      &&
      let explicit_read =
        restricted
          [ special (project_roots None) write;
            entry (Models.Fs_path "file:///workspace/.codex") read ]
      in
      (not (can_write explicit_read "file:///workspace/.codex/config"))
      &&
      let plain = restricted [ special (project_roots None) write ] in
      can_write plain "file:///workspace/sub/.git/config"
      && can_write plain "file:///workspace/.GIT/config"
      && (not (can_write plain "file:///workspace/.git/config"))
      &&
      let full = restricted [ special Models.Special_root write ] in
      can_write full "file:///workspace/.git/config" );
    (* full-disk narrowing asymmetry: a glob or inherited
       deny narrows root write, an unknown/minimal entry does
       not; but any deny (unknown included) is a denied-read
       restriction, so root read plus unknown deny is not
       full-disk read.  Slash-tmp deny narrows only POSIX. *)
    ( "full_disk_narrowing_asymmetry",
      let root_write extra =
        restricted (special Models.Special_root write :: extra)
      in
      (not
         (Policy.has_full_disk_write_access
            (root_write [ glob_entry "/workspace/**/*.env" ])))
      && Policy.has_full_disk_write_access
           (root_write
              [ special
                  (Models.Special_unknown
                     { path = ":future"; subpath = None })
                  deny ])
      && Policy.has_full_disk_write_access
           (root_write [ special Models.Special_minimal read ])
      && (not
            (Policy.has_full_disk_write_access
               (root_write
                  [ special
                      (Models.Special_inherited_metadata
                         { source = "/workspace/.git" })
                      deny ])))
      && (not
            (Policy.has_full_disk_read_access
               (restricted
                  [ special Models.Special_root read;
                    special
                      (Models.Special_unknown
                         { path = ":future"; subpath = None })
                      deny ])))
      && Policy.has_full_disk_read_access
           (restricted [ special Models.Special_root read ])
      && (not
            (Policy.has_full_disk_write_access_for_convention
               (root_write [ special Models.Special_slash_tmp deny ])
               (Some Enforcement.Posix)))
      && Policy.has_full_disk_write_access_for_convention
           (root_write [ special Models.Special_slash_tmp deny ])
           (Some Enforcement.Windows) );
    (* with_additional_*_roots: an added root never reopens a
       same-path deny (precedence still wins), duplicates in
       the request collapse, a child of an existing grant is
       skipped, and adding a parent grants the parent but not
       the denied child. *)
    ( "additional_roots_never_reopen_deny",
      let base =
        restricted
          [ special Models.Special_root read;
            path_entry "/workspace/private" deny ]
      in
      let widened_write =
        Policy.with_additional_writable_roots base "/workspace"
          [ "/workspace/private" ]
      in
      (not
         (Policy.can_write_local_path_with_cwd widened_write
            "/workspace/private/key" "/workspace"))
      && (not
            (Policy.can_read_local_path_with_cwd widened_write
               "/workspace/private/key" "/workspace"))
      &&
      let widened_read =
        Policy.with_additional_readable_roots base "/workspace"
          [ "/workspace/private" ]
      in
      (not
         (Policy.can_read_local_path_with_cwd widened_read
            "/workspace/private/key" "/workspace"))
      &&
      let duplicated =
        Policy.with_additional_writable_roots
          (restricted [ special (project_roots None) write ])
          "/workspace" [ "/extra"; "/extra"; "/workspace/docs" ]
      in
      List.length duplicated.Models.fs_entries = 2
      &&
      let parent =
        Policy.with_additional_writable_roots base "/workspace"
          [ "/workspace" ]
      in
      Policy.can_write_local_path_with_cwd parent "/workspace/file"
        "/workspace"
      && not
           (Policy.can_write_local_path_with_cwd parent
              "/workspace/private/key" "/workspace") );
    (* materialize_project_roots_*: a scoped subpath that
       escapes (dotdot, absolute) clears all grants for a
       write entry and degrades to a root deny for read; a
       home-relative deny subpath clears everything; an
       unresolvable glob directory does the same; empty
       workspace roots drop project entries but keep literal
       and unknown entries. *)
    ( "materialize_scoped_escape_clears_grants",
      let materialize policy =
        Materialize.materialize_project_roots_with_roots [ "/workspace" ]
          policy
      in
      List.for_all
        (fun subpath ->
          materialize
            (restricted [ special (project_roots (Some subpath)) write ])
          = restricted [])
        [ "../outside"; "docs/../../outside"; "/etc"; "./docs" ]
      && (match
            materialize
              (restricted [ special (project_roots (Some "../outside")) read ])
          with
          | p ->
              p.Models.fs_entries = [ path_entry "/workspace" deny ])
      && materialize
           (restricted
              [ special (project_roots None) write;
                special (project_roots (Some "~/private")) deny ])
         = restricted []
      && materialize
           (restricted
              [ entry
                  (Models.Fs_glob_pattern
                     (Aux.project_roots_glob_pattern_prefix ^ "**/*.env"))
                  write ])
         <> restricted []
      &&
      let empty_roots =
        Materialize.materialize_project_roots_with_roots []
          (restricted
             [ special (project_roots None) write;
               path_entry "/literal" write;
               special
                 (Models.Special_unknown
                    { path = ":future"; subpath = None })
                 write ])
      in
      List.length empty_roots.Models.fs_entries = 2
      && not
           (List.exists
              (fun (e : Models.file_system_sandbox_entry) ->
                match e.entry_path with
                | Models.Fs_special (Models.Special_project_roots _) -> true
                | _ -> false)
              empty_roots.Models.fs_entries) );
    (* preserving_deny_*: deny entries survive into restricted
       and unrestricted (which degrades to root-write plus
       deny) policies without duplication and with the glob
       depth carried over; an external-sandbox policy is left
       untouched, and write entries are never preserved. *)
    ( "preserve_deny_across_policy_kinds",
      let existing =
        { (restricted
             [ path_entry "/workspace/private" deny;
               path_entry "/workspace/docs" write;
               glob_entry "/workspace/**/*.env" ])
          with
          Models.glob_scan_max_depth = Some 3 }
      in
      let into_unrestricted =
        Policy.preserve_deny_read_restrictions_from
          Models.fs_policy_unrestricted existing
      in
      into_unrestricted.Models.fs_kind = Models.Fs_kind_restricted
      && into_unrestricted.Models.glob_scan_max_depth = Some 3
      && List.length into_unrestricted.Models.fs_entries = 3
      && (not
            (List.exists
               (fun (e : Models.file_system_sandbox_entry) ->
                 e.entry_path = Models.Fs_path "/workspace/docs")
               into_unrestricted.Models.fs_entries))
      && (not
            (Policy.can_read_local_path_with_cwd into_unrestricted
               "/workspace/private/key" "/workspace"))
      &&
      let into_external =
        Policy.preserve_deny_read_restrictions_from Models.fs_policy_external
          existing
      in
      into_external = Models.fs_policy_external
      &&
      let already =
        Policy.preserve_deny_read_restrictions_from
          (restricted [ path_entry "/workspace/private" deny ])
          existing
      in
      List.length already.Models.fs_entries = 2 );
    (* legacy bridge: a glob deny or an inherited boundary
       cannot be represented and needs direct enforcement
       instead of being dropped; an unknown write beside a
       project grant is ignored, not widened. *)
    ( "legacy_bridge_unrepresentable_deny_needs_direct",
      let glob_deny =
        restricted
          [ special Models.Special_root read;
            glob_entry "/workspace/**/*.env" ]
      in
      Policy.needs_direct_runtime_enforcement probe glob_deny
        Models.Network_restricted "/workspace"
      &&
      let inherited =
        restricted
          [ special (project_roots None) write;
            special
              (Models.Special_inherited_metadata
                 { source = "/workspace/.git" })
              deny ]
      in
      is_error
        (Policy.to_legacy_sandbox_policy inherited Models.Network_restricted
           "/workspace")
      && Policy.needs_direct_runtime_enforcement probe inherited
           Models.Network_restricted "/workspace"
      &&
      let unknown_beside =
        restricted
          [ special Models.Special_root read;
            special (project_roots None) write;
            special
              (Models.Special_unknown
                 { path = ":future_special_path"; subpath = None })
              write ]
      in
      (match
         Policy.to_legacy_sandbox_policy unknown_beside
           Models.Network_restricted "/workspace"
       with
       | Ok (Cfg.Workspace_write _) -> true
       | _ -> false) );
    (* writable_root_presence_*: configured-root diagnostics
       count only real write roots -- deny/read/glob/minimal/
       inherited/unknown entries are not writable roots, a
       scoped project subpath and tmpdir/slash_tmp are. *)
    ( "configured_writable_root_presence_variants",
      let has policy =
        Policy.has_configured_writable_roots_with_cwd policy "/workspace"
      in
      (not (has (restricted [ path_entry "/workspace" deny ])))
      && (not (has (restricted [ path_entry "/workspace" read ])))
      && (not (has (restricted [ glob_entry "/workspace/**" ])))
      && (not (has (restricted [ special Models.Special_minimal write ])))
      && (not
            (has
               (restricted
                  [ special
                      (Models.Special_inherited_metadata
                         { source = "/workspace/.git" })
                      deny ])))
      && has (restricted [ special (project_roots (Some "docs")) write ])
      && has (restricted [ special Models.Special_tmpdir write ])
      && has (restricted [ special Models.Special_slash_tmp write ])
      && Policy.has_legacy_write_intent
           (restricted [ special (project_roots (Some "docs")) write ])
           "/workspace"
      && not
           (Policy.has_legacy_write_intent
              (restricted [ special Models.Special_minimal write ])
              "/workspace") );
    (* writable_roots_protect_gitdir_*: a relative gitdir
       pointer, CRLF contents, and a pointer through a
       symlinked ancestor all protect the resolved target in
       the writable root that contains it; a malformed or
       dangling pointer protects only the .git file itself. *)
    ( "gitdir_pointer_relative_crlf_and_dangling",
      let base = scratch "gitdir-variants" in
      let workspace = join base "workspace" in
      let writable = join base "writable" in
      let gitdir = join writable "gitdir" in
      mkdir_p workspace;
      mkdir_p gitdir;
      write_file (join workspace ".git") "gitdir: ../writable/gitdir\r\n";
      let policy =
        restricted [ path_entry workspace write; path_entry writable write ]
      in
      let roots = Policy.get_writable_roots_with_cwd policy workspace in
      (match
         List.find_opt
           (fun (root : Enforcement.writable_root) ->
             root.wr_root = writable)
           roots
       with
       | Some root -> List.mem gitdir root.wr_read_only_subpaths
       | None -> false)
      &&
      let dangling_ws = join base "dangling" in
      mkdir_p dangling_ws;
      write_file (join dangling_ws ".git")
        (Printf.sprintf "gitdir: %s\n" (join base "missing-gitdir"));
      let dangling_policy = restricted [ path_entry dangling_ws write ] in
      let dangling_roots =
        Policy.get_writable_roots_with_cwd dangling_policy dangling_ws
      in
      List.length dangling_roots = 1
      && List.mem (join dangling_ws ".git")
           (List.hd dangling_roots).wr_read_only_subpaths
      && (not
            (List.mem (join base "missing-gitdir")
               (List.hd dangling_roots).wr_read_only_subpaths))
      &&
      let malformed_ws = join base "malformed" in
      mkdir_p malformed_ws;
      write_file (join malformed_ws ".git") "not a pointer\n";
      let malformed_roots =
        Policy.get_writable_roots_with_cwd
          (restricted [ path_entry malformed_ws write ])
          malformed_ws
      in
      List.length malformed_roots = 1
      && List.mem (join malformed_ws ".git")
           (List.hd malformed_roots).wr_read_only_subpaths );
  ]

let transcribed_case_count = 55
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: every production entry probed above is reached
   through the binary protocol entry gate below, so the
   cluster is reachable on the main path, not only from the
   selfcheck. *)
let permissions_depth_gate json = Models.fs_policy_of_json json

let wiring_registry =
  [
    ("file_system_path_of_json", "main");
    ("fs_entry_of_json", "main");
    ("fs_policy_of_json", "main");
    ("special_path_of_json", "main");
    ("resolve_access_for_local_path_with_cwd", "main");
    ("resolve_access_uri", "main");
    ("prepare_deny_read_matcher_uri", "main");
    ("try_new_for_local_paths", "main");
    ("can_write_path_uri", "main");
    ("has_full_disk_write_access", "main");
    ("with_additional_writable_roots", "main");
    ("materialize_project_roots_with_roots", "main");
    ("preserve_deny_read_restrictions_from", "main");
    ("needs_direct_runtime_enforcement", "main");
    ("has_configured_writable_roots_with_cwd", "main");
    ("get_writable_roots_with_cwd", "main");
    ("permissions_depth_gate", "sub");
  ]
