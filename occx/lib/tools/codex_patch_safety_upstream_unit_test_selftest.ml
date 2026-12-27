(* Upstream unit-test surface, twenty-first round (tools
   line): core/src/safety_tests.rs (10 of 11 named cases; the
   cfg-macos local_system_aliases case is platform-blocked,
   registered in DIFFERENTIAL_SCAN_VERDICTS.md, never
   fake-pinned) and core/src/tools/handlers/
   apply_patch_tests.rs (all 11 named cases) truly run
   semantic 1:1 against Codex_patch_safety_permissions
   (safety.rs + handlers/apply_patch.rs + the protocol
   filesystem-policy matcher).  Assertions are
   upstream-verbatim; a failure means the production body
   deviates, not the assertion.  Lion classification is
   registered in DIFFERENTIAL_SCAN_VERDICTS.md. *)

module Json = Codex_tools.Codex_json
module Perms = Codex_tools.Codex_request_permissions
module Patch = Codex_tools.Codex_apply_patch
module Approval = Codex_tools.Codex_approval_policy_objects
module Safety = Codex_tools.Codex_patch_safety_permissions

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let contains haystack needle =
  let hlen = String.length haystack and nlen = String.length needle in
  let rec go i =
    i + nlen <= hlen && (String.sub haystack i nlen = needle || go (i + 1))
  in
  nlen = 0 || go 0

let temp_root =
  let base =
    match Sys.getenv_opt "TMPDIR" with Some dir -> dir | None -> "/tmp"
  in
  let dir =
    Printf.sprintf "%s/occx-ut21-tools-%d" base (Unix.getpid ())
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  dir

let fresh_dir name =
  let dir = temp_root ^ "/" ^ name in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  dir

let mkdir_p path =
  let rec go dir =
    if dir <> "/" && dir <> "." && not (Sys.file_exists dir) then begin
      go (Filename.dirname dir);
      try Unix.mkdir dir 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
    end
  in
  go path

let write_file path contents =
  let channel = open_out_bin path in
  output_string channel contents;
  close_out channel

let uri path = Safety.uri_of_abs_path path

let matcher route policy cwd =
  match Safety.prepare_matching route policy (Safety.local_context cwd) with
  | Ok matcher -> matcher
  | Error _ -> failwith "prepare patch matching"

let platform = Safety.Platform Safety.Windows_disabled

let assess action approval profile route policy cwd =
  Safety.assess_patch_safety action approval profile
    (matcher route policy cwd)

let constrained action route policy cwd =
  Safety.is_write_patch_constrained_to_writable_paths action
    (matcher route policy cwd)

let granular sandbox_approval =
  Approval.Ask_granular { allows_sandbox_approval = sandbox_approval }

let workspace_write_policy ~exclude_tmpdir ~exclude_slash_tmp =
  Safety.workspace_write_policy [] ~exclude_tmpdir_env_var:exclude_tmpdir
    ~exclude_slash_tmp

let workspace_profile ~exclude_tmpdir ~exclude_slash_tmp =
  Safety.profile_workspace_write_with [] Safety.Network_restricted
    ~exclude_tmpdir_env_var:exclude_tmpdir ~exclude_slash_tmp

(* ============ safety_tests.rs (10 runnable) ============ *)

let () =
  (* windows_patch_matching_is_uri_native *)
  let cwd = "file:///C:/workspace" in
  let profile = Safety.profile_workspace_write () in
  let policy = Safety.profile_file_system_policy profile in
  let inside = Safety.make_add_action "file:///C:/workspace/in.txt" in
  let outside = Safety.make_add_action "file:///C:/outside.txt" in
  check "upstream windows_patch_matching_is_uri_native outside"
    (constrained outside Safety.Executor_managed policy cwd = Ok false);
  check "upstream windows_patch_matching_is_uri_native inside never"
    (assess inside Approval.Ask_never profile Safety.Executor_managed policy
       cwd
    = Ok Safety.Auto_approve)

let () =
  (* full_disk_write_uses_executor_path_convention *)
  List.iter
    (fun (root, full_disk_write) ->
      let context = Safety.local_context root in
      let base_entries =
        [
          Safety.special_entry Perms.Root Perms.Write;
          Safety.special_entry Perms.Slash_tmp Perms.Deny;
        ]
      in
      let policy = Safety.restricted_policy base_entries in
      let target =
        match Safety.uri_join root "tmp/blocked.txt" with
        | Ok target -> target
        | Error _ -> failwith "patch target"
      in
      let action = Safety.make_add_action target in
      check
        ("upstream full_disk_write_uses_executor_path_convention "
        ^ root ^ " flag")
        (Safety.has_full_disk_write_access policy context = full_disk_write);
      check
        ("upstream full_disk_write_uses_executor_path_convention "
        ^ root ^ " assess")
        (assess action Approval.Ask_on_request
           (Safety.profile_from_runtime_permissions policy
              Safety.Network_restricted)
           Safety.Executor_managed policy root
        = Ok (if full_disk_write then Safety.Auto_approve else Safety.Ask_user));
      (* Literal aliases can override equally specific read
         grants, but never denies. *)
      let tmp_alias =
        match Safety.uri_join root "tmp" with
        | Ok alias -> alias
        | Error _ -> failwith "tmp alias"
      in
      let policy_read_alias =
        Safety.restricted_policy
          [
            Safety.special_entry Perms.Root Perms.Write;
            Safety.special_entry Perms.Slash_tmp Perms.Read;
            Safety.entry (Perms.Path tmp_alias) Perms.Write;
          ]
      in
      check
        ("upstream full_disk_write read alias override " ^ root)
        (Safety.has_full_disk_write_access policy_read_alias context);
      let policy_deny_alias =
        Safety.restricted_policy
          [
            Safety.special_entry Perms.Root Perms.Write;
            Safety.special_entry Perms.Slash_tmp Perms.Deny;
            Safety.entry (Perms.Path tmp_alias) Perms.Write;
          ]
      in
      check
        ("upstream full_disk_write deny alias kept " ^ root)
        (Safety.has_full_disk_write_access policy_deny_alias context
        = full_disk_write);
      let policy_root_read =
        Safety.restricted_policy
          [
            Safety.special_entry Perms.Root Perms.Write;
            Safety.entry (Perms.Path root) Perms.Read;
            Safety.entry (Perms.Path tmp_alias) Perms.Write;
          ]
      in
      check
        ("upstream full_disk_write root read override " ^ root)
        (Safety.has_full_disk_write_access policy_root_read context);
      let policy_root_deny =
        Safety.restricted_policy
          [
            Safety.special_entry Perms.Root Perms.Write;
            Safety.entry (Perms.Path root) Perms.Deny;
            Safety.entry (Perms.Path tmp_alias) Perms.Write;
          ]
      in
      check
        ("upstream full_disk_write root deny kept " ^ root)
        (not (Safety.has_full_disk_write_access policy_root_deny context)))
    [ ("file:///", false); ("file:///C:/", true) ]

let () =
  (* test_writable_roots_constraint *)
  let cwd = fresh_dir "writable-roots" in
  let cwd_uri = uri cwd in
  let parent = Filename.dirname cwd in
  let add_inside = Safety.make_add_action (uri (cwd ^ "/inner.txt")) in
  let add_outside = Safety.make_add_action (uri (parent ^ "/outside.txt")) in
  let workspace_only =
    workspace_write_policy ~exclude_tmpdir:true ~exclude_slash_tmp:true
  in
  check "upstream test_writable_roots_constraint inside"
    (constrained add_inside platform workspace_only cwd_uri = Ok true);
  check "upstream test_writable_roots_constraint outside"
    (constrained add_outside platform workspace_only cwd_uri = Ok false);
  let with_parent =
    Safety.workspace_write_policy [ uri parent ]
      ~exclude_tmpdir_env_var:true ~exclude_slash_tmp:true
  in
  check "upstream test_writable_roots_constraint parent root"
    (constrained add_outside platform with_parent cwd_uri = Ok true)

let () =
  (* external_sandbox_auto_approves_in_on_request *)
  let cwd = fresh_dir "external" in
  let cwd_uri = uri cwd in
  let add_inside = Safety.make_add_action (uri (cwd ^ "/inner.txt")) in
  let profile =
    Safety.External_profile { network = Safety.Network_enabled }
  in
  check "upstream external_sandbox_auto_approves_in_on_request"
    (assess add_inside Approval.Ask_on_request profile platform
       (Safety.external_sandbox_policy ()) cwd_uri
    = Ok Safety.Auto_approve)

let () =
  (* granular_with_all_flags_true_matches_on_request_for_out_of_root_patch
     + granular_sandbox_approval_false_rejects_out_of_root_patch *)
  let cwd = fresh_dir "granular" in
  let cwd_uri = uri cwd in
  let outside =
    Safety.make_add_action (uri (Filename.dirname cwd ^ "/outside.txt"))
  in
  let profile =
    workspace_profile ~exclude_tmpdir:true ~exclude_slash_tmp:true
  in
  let policy = Safety.profile_file_system_policy profile in
  check "upstream granular all flags on_request"
    (assess outside Approval.Ask_on_request profile platform policy cwd_uri
    = Ok Safety.Ask_user);
  check "upstream granular all flags granular"
    (assess outside (granular true) profile platform policy cwd_uri
    = Ok Safety.Ask_user);
  check "upstream granular_sandbox_approval_false_rejects_out_of_root_patch"
    (assess outside (granular false) profile platform policy cwd_uri
    = Ok (Safety.Reject Safety.patch_rejected_outside_project_reason))

let () =
  (* read_only_policy_rejects_patch_with_read_only_reason *)
  let cwd = fresh_dir "read-only" in
  let cwd_uri = uri cwd in
  let action = Safety.make_add_action (uri (cwd ^ "/inside.txt")) in
  let profile = Safety.profile_read_only () in
  let policy = Safety.profile_file_system_policy profile in
  check "upstream read_only_policy not constrained"
    (constrained action platform policy cwd_uri = Ok false);
  check "upstream read_only_policy_rejects_patch_with_read_only_reason"
    (assess action Approval.Ask_never profile platform policy cwd_uri
    = Ok (Safety.Reject Safety.patch_rejected_read_only_reason))

let () =
  (* explicit_unreadable_paths_prevent_auto_approval_for_external_sandbox *)
  let cwd = fresh_dir "unreadable" in
  let cwd_uri = uri cwd in
  let blocked = cwd ^ "/blocked.txt" in
  let action = Safety.make_add_action (uri blocked) in
  let profile =
    Safety.External_profile { network = Safety.Network_restricted }
  in
  let policy =
    Safety.restricted_policy
      [
        Safety.special_entry Perms.Root Perms.Write;
        Safety.entry (Perms.Path (uri blocked)) Perms.Deny;
      ]
  in
  check "upstream explicit_unreadable_paths not constrained"
    (constrained action platform policy cwd_uri = Ok false);
  check "upstream explicit_unreadable_paths_prevent_auto_approval"
    (assess action Approval.Ask_on_request profile platform policy cwd_uri
    = Ok Safety.Ask_user)

let () =
  (* explicit_read_only_subpaths_prevent_auto_approval_for_external_sandbox *)
  let cwd = fresh_dir "read-only-subpath" in
  let cwd_uri = uri cwd in
  let blocked = cwd ^ "/docs/blocked.txt" in
  let action = Safety.make_add_action (uri blocked) in
  let profile =
    Safety.External_profile { network = Safety.Network_restricted }
  in
  let policy =
    Safety.restricted_policy
      [
        Safety.special_entry
          (Perms.Project_roots { subpath = None })
          Perms.Write;
        Safety.entry (Perms.Path (uri (cwd ^ "/docs"))) Perms.Read;
      ]
  in
  check "upstream explicit_read_only_subpaths not constrained"
    (constrained action platform policy cwd_uri = Ok false);
  check "upstream explicit_read_only_subpaths_prevent_auto_approval"
    (assess action Approval.Ask_on_request profile platform policy cwd_uri
    = Ok Safety.Ask_user)

let () =
  (* missing_project_dot_codex_config_requires_approval *)
  let cwd = fresh_dir "dot-codex" in
  let cwd_uri = uri cwd in
  let action =
    Safety.make_add_action (uri (cwd ^ "/.codex/config.toml"))
  in
  let profile =
    workspace_profile ~exclude_tmpdir:true ~exclude_slash_tmp:true
  in
  let base_policy = Safety.profile_file_system_policy profile in
  let policy =
    {
      base_policy with
      Safety.entries =
        base_policy.Safety.entries
        @ [ Safety.entry (Perms.Path (uri (cwd ^ "/.codex"))) Perms.Read ];
    }
  in
  check "upstream missing_project_dot_codex not constrained"
    (constrained action platform policy cwd_uri = Ok false);
  check "upstream missing_project_dot_codex_config_requires_approval"
    (assess action Approval.Ask_on_request profile platform policy cwd_uri
    = Ok Safety.Ask_user)

(* ============ handlers/apply_patch_tests.rs (11) ============ *)

let sample_patch =
  "*** Begin Patch\n*** Add File: hello.txt\n+hello\n*** End Patch"

let () =
  (* pre_tool_use_payload_uses_freeform_patch_input *)
  check "upstream pre_tool_use_payload_uses_freeform_patch_input"
    (Safety.pre_tool_use_payload (Safety.Custom_payload sample_patch)
    = Some
        {
          Safety.pre_tool_name = "apply_patch";
          pre_tool_input =
            Json.Object [ ("command", Json.String sample_patch) ];
        });
  (* post_tool_use_payload_uses_patch_input_and_tool_output *)
  check "upstream post_tool_use_payload_uses_patch_input_and_tool_output"
    (Safety.post_tool_use_payload ~call_id:"call-apply-patch"
       (Safety.Custom_payload sample_patch)
       ~tool_response:(Some (Json.String "Success. Updated files."))
       ~tool_cwd:None
    = Some
        {
          Safety.post_tool_cwd = None;
          post_tool_name = "apply_patch";
          post_tool_use_id = "call-apply-patch";
          post_parent_tool_use_id = None;
          post_tool_input =
            Json.Object [ ("command", Json.String sample_patch) ];
          post_tool_response = Json.String "Success. Updated files.";
        })

let resolve_local environment_id =
  match environment_id with
  | None -> Some ("local", "file:///workspace")
  | Some _ -> None

let () =
  (* diff_consumer_streams_apply_patch_changes *)
  let consumer = Safety.create_diff_consumer () in
  check "upstream diff_consumer begin buffered none"
    (Safety.diff_consumer_push_delta consumer ~now_ms:0
       ~resolve_env:resolve_local "call-1" "*** Begin Patch\n"
    = None);
  check "upstream diff_consumer first event"
    (Safety.diff_consumer_push_delta consumer ~now_ms:0
       ~resolve_env:resolve_local "call-1"
       "*** Add File: hello.txt\n+hello"
    = Some
        {
          Safety.environment_cwd = Some ("local", "file:///workspace");
          call_id = "call-1";
          changes =
            [ ("hello.txt", Safety.File_add { content = "" }) ];
        });
  check "upstream diff_consumer buffered delta"
    (Safety.diff_consumer_push_delta consumer ~now_ms:10
       ~resolve_env:resolve_local "call-1" "\n+world"
    = None);
  check "upstream diff_consumer end buffered"
    (Safety.diff_consumer_push_delta consumer ~now_ms:20
       ~resolve_env:resolve_local "call-1" "\n*** End Patch"
    = None);
  check "upstream diff_consumer_streams_apply_patch_changes finish"
    (Safety.diff_consumer_finish consumer ~now_ms:30
    = Ok
        (Some
           {
             Safety.environment_cwd = Some ("local", "file:///workspace");
             call_id = "call-1";
             changes =
               [
                 ( "hello.txt",
                   Safety.File_add { content = "hello\nworld\n" } );
               ];
           }))

let () =
  (* diff_consumer_streams_apply_patch_changes_with_environment_header *)
  let consumer = Safety.create_diff_consumer () in
  check "upstream diff_consumer env header none"
    (Safety.diff_consumer_push_delta consumer ~now_ms:0
       ~resolve_env:resolve_local "call-1"
       "*** Begin Patch\n*** Environment ID: remote\n"
    = None);
  (* The header named an unselected environment.  Do not use
     the local cwd. *)
  check "upstream diff_consumer env header event"
    (Safety.diff_consumer_push_delta consumer ~now_ms:0
       ~resolve_env:resolve_local "call-1"
       "*** Add File: hello.txt\n+hello"
    = Some
        {
          Safety.environment_cwd = None;
          call_id = "call-1";
          changes =
            [ ("hello.txt", Safety.File_add { content = "" }) ];
        })

let () =
  (* diff_consumer_sends_next_update_after_buffer_interval:
     upstream rewinds last_sent_at by the interval; the
     injected clock advancing by the interval is the same
     boundary. *)
  let consumer = Safety.create_diff_consumer () in
  ignore
    (Safety.diff_consumer_push_delta consumer ~now_ms:0
       ~resolve_env:resolve_local "call-1" "*** Begin Patch\n");
  check "upstream diff_consumer buffer first"
    (match
       Safety.diff_consumer_push_delta consumer ~now_ms:0
         ~resolve_env:resolve_local "call-1"
         "*** Add File: hello.txt\n+hello"
     with
    | Some event ->
        event.Safety.changes
        = [ ("hello.txt", Safety.File_add { content = "" }) ]
    | None -> false);
  check "upstream diff_consumer_sends_next_update_after_buffer_interval"
    (match
       Safety.diff_consumer_push_delta consumer
         ~now_ms:Safety.argument_diff_buffer_interval_ms
         ~resolve_env:resolve_local "call-1" "\n+world"
     with
    | Some event ->
        event.Safety.changes
        = [ ("hello.txt", Safety.File_add { content = "hello\n" }) ]
    | None -> false)

let () =
  (* approval_keys_include_move_destination *)
  let cwd = fresh_dir "move-keys" in
  mkdir_p (cwd ^ "/old");
  mkdir_p (cwd ^ "/renamed/dir");
  write_file (cwd ^ "/old/name.txt") "old content\n";
  let patch =
    "*** Begin Patch\n*** Update File: old/name.txt\n*** Move to: \
     renamed/dir/name.txt\n@@\n-old content\n+new content\n*** End Patch"
  in
  let action =
    match Patch.parse_patch patch with
    | Error _ -> failwith "parse patch"
    | Ok args -> (
        match Patch.verify_apply_patch_args args cwd with
        | Error _ -> failwith "verify patch"
        | Ok verified ->
            {
              Safety.changes =
                List.map
                  (fun (path, change) ->
                    ( uri path,
                      match change with
                      | Patch.Change_add _ -> Safety.Change_add
                      | Patch.Change_delete _ -> Safety.Change_delete
                      | Patch.Change_update { move_path; _ } ->
                          Safety.Change_update
                            { move_path = Option.map uri move_path } ))
                  verified.Patch.changes;
            })
  in
  let keys = Safety.file_paths_for_action action in
  check "upstream approval_keys_include_move_destination"
    (List.length keys = 2);
  check "probe approval keys are source and destination"
    (keys
    = [ uri (cwd ^ "/old/name.txt"); uri (cwd ^ "/renamed/dir/name.txt") ])

let write_permissions paths route policy cwd =
  Safety.write_permissions_for_paths paths (matcher route policy cwd)

let () =
  (* write_permissions_for_paths_skip_dirs_already_writable_under_workspace_root *)
  let cwd = fresh_dir "skip-writable" in
  mkdir_p (cwd ^ "/nested");
  let policy =
    workspace_write_policy ~exclude_tmpdir:true ~exclude_slash_tmp:false
  in
  check
    "upstream write_permissions_for_paths_skip_dirs_already_writable"
    (write_permissions [ uri (cwd ^ "/nested/file.txt") ] platform policy
       (uri cwd)
    = Ok None)

let () =
  (* write_permissions_for_paths_keep_dirs_outside_workspace_root *)
  let root = fresh_dir "keep-outside" in
  let cwd = root ^ "/workspace" in
  let outside = root ^ "/outside" in
  mkdir_p cwd;
  mkdir_p outside;
  let policy =
    workspace_write_policy ~exclude_tmpdir:true ~exclude_slash_tmp:true
  in
  check "upstream write_permissions_for_paths_keep_dirs_outside"
    (match
       write_permissions [ uri (outside ^ "/file.txt") ] platform policy
         (uri cwd)
     with
    | Ok (Some profile) -> (
        match Safety.legacy_read_write_roots profile with
        | Some (_, Some write) -> write = [ outside ]
        | _ -> false)
    | _ -> false)

let () =
  (* write_permissions_for_paths_do_not_widen_workspace_root_target *)
  let root = fresh_dir "no-widen" in
  let cwd = root ^ "/workspace" in
  mkdir_p cwd;
  let policy =
    workspace_write_policy ~exclude_tmpdir:true ~exclude_slash_tmp:true
  in
  check "upstream write_permissions_for_paths_do_not_widen_workspace_root"
    (write_permissions [ uri cwd ] platform policy (uri cwd) = Ok None)

let () =
  (* write_permissions_for_paths_do_not_regrant_an_already_writable_parent *)
  let cwd = fresh_dir "no-regrant" in
  let file_path = cwd ^ "/protected.txt" in
  let policy =
    Safety.restricted_policy
      [
        Safety.entry (Perms.Path (uri cwd)) Perms.Write;
        Safety.entry (Perms.Path (uri file_path)) Perms.Read;
      ]
  in
  check "upstream write_permissions_for_paths_do_not_regrant_parent"
    (write_permissions [ uri file_path ] platform policy (uri cwd)
    = Ok None)

let () =
  (* write_permissions_for_windows_paths_uses_executor_uris *)
  let cwd = "file:///C:/workspace" in
  let policy =
    workspace_write_policy ~exclude_tmpdir:true ~exclude_slash_tmp:true
  in
  check "upstream write_permissions_for_windows_paths_uses_executor_uris"
    (match
       write_permissions [ "file:///C:/outside/out.txt" ]
         Safety.Executor_managed policy cwd
     with
    | Ok (Some profile) -> (
        match profile.Perms.file_system with
        | Some fs ->
            fs.Perms.entries
            = [
                Safety.entry (Perms.Path "file:///C:/outside") Perms.Write;
              ]
        | None -> false)
    | _ -> false)

(* ============ resident negative probes ============ *)

let () =
  let cwd = fresh_dir "probes" in
  let cwd_uri = uri cwd in
  let profile =
    workspace_profile ~exclude_tmpdir:true ~exclude_slash_tmp:true
  in
  let policy = Safety.profile_file_system_policy profile in
  let inside = Safety.make_add_action (uri (cwd ^ "/inner.txt")) in
  let outside =
    Safety.make_add_action (uri (Filename.dirname cwd ^ "/outside.txt"))
  in
  check "probe empty patch rejected before approval policy"
    (assess { Safety.changes = [] } Approval.Ask_unless_trusted profile
       platform policy cwd_uri
    = Ok (Safety.Reject "empty patch"));
  check "probe unless_trusted always asks even inside writable roots"
    (assess inside Approval.Ask_unless_trusted profile platform policy
       cwd_uri
    = Ok Safety.Ask_user);
  check "probe never outside rejects with outside reason"
    (assess outside Approval.Ask_never profile platform policy cwd_uri
    = Ok (Safety.Reject Safety.patch_rejected_outside_project_reason));
  check "probe never inside auto-approves with platform sandbox"
    (assess inside Approval.Ask_never profile platform policy cwd_uri
    = Ok Safety.Auto_approve);
  check "probe move destination outside is not constrained"
    (constrained
       {
         Safety.changes =
           [
             ( uri (cwd ^ "/a.txt"),
               Safety.Change_update
                 { move_path = Some (uri (Filename.dirname cwd ^ "/b.txt")) }
             );
           ];
       }
       platform policy cwd_uri
    = Ok false);
  (* Protected metadata: a bare project-roots write grant does
     not reopen .codex; an explicit writable root at .codex
     itself does. *)
  let bare =
    Safety.restricted_policy
      [
        Safety.special_entry
          (Perms.Project_roots { subpath = None })
          Perms.Write;
      ]
  in
  let context = Safety.local_context cwd_uri in
  check "probe metadata denial blocks .codex under bare write grant"
    (not
       (Safety.can_write_path bare context (uri (cwd ^ "/.codex/config.toml"))));
  let reopened =
    Safety.restricted_policy
      [
        Safety.special_entry
          (Perms.Project_roots { subpath = None })
          Perms.Write;
        Safety.entry (Perms.Path (uri (cwd ^ "/.codex"))) Perms.Write;
      ]
  in
  check "probe explicit .codex writable root reopens metadata"
    (Safety.can_write_path reopened context
       (uri (cwd ^ "/.codex/config.toml")));
  (* Equal-specificity precedence: deny > write > read. *)
  let target = uri (cwd ^ "/same.txt") in
  let deny_write =
    Safety.restricted_policy
      [
        Safety.entry (Perms.Path target) Perms.Write;
        Safety.entry (Perms.Path target) Perms.Deny;
      ]
  in
  check "probe deny beats write at same target"
    (Safety.resolve_access deny_write context target = Perms.Deny);
  let write_read =
    Safety.restricted_policy
      [
        Safety.entry (Perms.Path target) Perms.Read;
        Safety.entry (Perms.Path target) Perms.Write;
      ]
  in
  check "probe write beats read at same target"
    (Safety.resolve_access write_read context target = Perms.Write);
  check "probe foreign convention path denied"
    (Safety.resolve_access policy context "file:///C:/workspace/in.txt"
    = Perms.Deny);
  check "probe encoded separator path denied"
    (Safety.resolve_access policy context (uri cwd ^ "/a%2Fb.txt")
    = Perms.Deny);
  check "probe glob deny narrows full-disk write"
    (not
       (Safety.has_full_disk_write_access
          (Safety.restricted_policy
             [
               Safety.special_entry Perms.Root Perms.Write;
               Safety.entry (Perms.Glob_pattern "**/*.pem") Perms.Deny;
             ])
          context));
  check "probe configured writable roots read-only/workspace/full-disk"
    (not
       (Safety.has_configured_writable_roots (Safety.read_only_policy ())
          context)
    && Safety.has_configured_writable_roots policy context
    && not
         (Safety.has_configured_writable_roots
            (Safety.unrestricted_policy ()) context));
  (* write_permissions: dedup/sort, and a convention mismatch
     on the executor route fails closed to no grant. *)
  let outside_dir = Filename.dirname cwd ^ "/shared-outside" in
  check "probe write permissions dedup shared parent"
    (match
       write_permissions
         [ uri (outside_dir ^ "/b.txt"); uri (outside_dir ^ "/a.txt") ]
         platform policy cwd_uri
     with
    | Ok (Some profile) -> (
        match Safety.legacy_read_write_roots profile with
        | Some (_, Some write) -> write = [ outside_dir ]
        | _ -> false)
    | _ -> false);
  check "probe executor convention mismatch grants nothing"
    (write_permissions [ "file:///C:/outside/out.txt" ]
       Safety.Executor_managed policy cwd_uri
    = Ok None);
  check "probe root target grant never exceeds the target itself"
    (match write_permissions [ "file:///" ] platform policy cwd_uri with
    | Ok (Some profile) -> (
        match profile.Perms.file_system with
        | Some fs ->
            fs.Perms.entries
            = [ Safety.entry (Perms.Path "file:///") Perms.Write ]
        | None -> false)
    | _ -> false);
  (* Hook payloads fail closed on non-custom payloads. *)
  check "probe pre payload other payload none"
    (Safety.pre_tool_use_payload Safety.Other_payload = None);
  check "probe post payload missing response none"
    (Safety.post_tool_use_payload ~call_id:"c"
       (Safety.Custom_payload sample_patch)
       ~tool_response:None ~tool_cwd:None
    = None)

let () =
  (* Diff consumer: feature gate, buffer boundary, finish
     error wording, delete/update protocol conversion. *)
  let consumer = Safety.create_diff_consumer () in
  check "probe diff consumer feature off emits nothing"
    (Safety.diff_consumer_consume consumer ~streaming_events_enabled:false
       ~now_ms:0 ~resolve_env:resolve_local "call-1"
       "*** Begin Patch\n*** Add File: hello.txt\n+hello"
    = None);
  check "probe diff consumer parser not fed while feature off"
    (match
       Safety.diff_consumer_consume consumer ~streaming_events_enabled:true
         ~now_ms:0 ~resolve_env:resolve_local "call-1"
         "*** Begin Patch\n*** Add File: hello.txt\n+hello"
     with
    | Some event ->
        event.Safety.changes
        = [ ("hello.txt", Safety.File_add { content = "" }) ]
    | None -> false);
  check "probe diff consumer inside buffer interval stays pending"
    (Safety.diff_consumer_push_delta consumer
       ~now_ms:(Safety.argument_diff_buffer_interval_ms - 1)
       ~resolve_env:resolve_local "call-1" "\n+world"
    = None);
  let broken = Safety.create_diff_consumer () in
  ignore
    (Safety.diff_consumer_push_delta broken ~now_ms:0
       ~resolve_env:resolve_local "call-2" "*** Begin Patch\n");
  check "probe diff consumer finish error wording"
    (match Safety.diff_consumer_finish broken ~now_ms:0 with
    | Error message -> contains message "failed to parse apply_patch: "
    | Ok _ -> false);
  check "probe convert hunks delete and update source path"
    (Safety.convert_hunks_to_protocol
       [
         Patch.Delete_file { path = "gone.txt" };
         Patch.Update_file
           {
             path = "old.txt";
             move_path = Some "new.txt";
             chunks =
               [
                 {
                   Patch.change_context = None;
                   old_lines = [ "a" ];
                   new_lines = [ "b" ];
                   context_line_indices = [];
                   is_end_of_file = false;
                 };
               ];
           };
       ]
    = [
        ("gone.txt", Safety.File_delete { content = "" });
        ( "old.txt",
          Safety.File_update
            { unified_diff = "@@\n-a\n+b\n"; move_path = Some "new.txt" } );
      ])

let () =
  Printf.printf "patch_safety upstream unit tests: %d/%d\n%!"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
