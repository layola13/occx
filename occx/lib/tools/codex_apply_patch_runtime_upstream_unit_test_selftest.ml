(* Upstream unit-test surface, twenty-second round (tools
   line): core/src/tools/runtimes/apply_patch_tests.rs, all 7
   named cases truly run semantic 1:1 against
   Codex_apply_patch_runtime (runtimes/apply_patch.rs +
   sandboxing.rs windows selection + policy_transforms
   effective permissions). Assertions are upstream-verbatim;
   a failure means the production body deviates, not the
   assertion. Lion classification is registered in
   DIFFERENTIAL_SCAN_VERDICTS.md. The cfg(windows) arm of
   file_system_sandbox_context_preserves_executor_workspace_
   permissions expects RestrictedToken because the temp-dir
   cwd is windows-convention on that host; on this Linux host
   the cwd is posix-convention and the upstream else-branch
   (Disabled) is pinned, with the windows-cwd selection
   pinned by file_system_sandbox_context_respects_sandbox_
   request and the resident probes. *)

module Json = Codex_tools.Codex_json
module Perms = Codex_tools.Codex_request_permissions
module Registry = Codex_tools.Codex_registry
module Approval = Codex_tools.Codex_approval_policy_objects
module Safety = Codex_tools.Codex_patch_safety_permissions
module Runtime = Codex_tools.Codex_apply_patch_runtime

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let temp_dir =
  match Sys.getenv_opt "TMPDIR" with Some dir -> dir | None -> "/tmp"

let temp_uri name = Safety.uri_of_abs_path (temp_dir ^ "/" ^ name)

let local_environment_id = "local"

let test_turn_environment environment_id : Runtime.turn_environment =
  {
    environment_id;
    cwd = Safety.uri_of_abs_path temp_dir;
    user_home_dir = None;
    is_remote = environment_id <> local_environment_id;
  }

let needs_approval =
  Approval.Needs_approval
    { reason = None; proposed_execpolicy_amendment = None }

let skip =
  Approval.Skip
    { bypass_sandbox = false; proposed_execpolicy_amendment = None }

let action_of path =
  match Runtime.new_add_for_test path "hello" with
  | Ok action -> action
  | Error err -> failwith err

let request ~environment_id ~path ~requirement ?additional
    ?(preapproved = false) () : Runtime.apply_patch_request =
  {
    turn_environment = test_turn_environment environment_id;
    action = action_of path;
    file_paths = [ path ];
    changes = [];
    exec_approval_requirement = requirement;
    additional_permissions = additional;
    permissions_preapproved = preapproved;
  }

let granular sandbox_approval =
  Approval.Ask_granular
    { allows_sandbox_approval = sandbox_approval }

(* ---- upstream wants_no_sandbox_approval_granular_respects_
   sandbox_flag ---- *)
let () =
  check "upstream wants_no_sandbox_approval OnRequest"
    (Runtime.wants_no_sandbox_approval Approval.Ask_on_request);
  check "upstream wants_no_sandbox_approval granular false"
    (not (Runtime.wants_no_sandbox_approval (granular false)));
  check "upstream wants_no_sandbox_approval granular true"
    (Runtime.wants_no_sandbox_approval (granular true))

(* ---- upstream approval_action_preserves_patch_path_uris ---- *)
let () =
  let path = "file:///C:/workspace/guardian-apply-patch-test.txt" in
  let req =
    request ~environment_id:local_environment_id ~path
      ~requirement:needs_approval ()
  in
  let expected_cwd = req.action.action_cwd in
  let expected_patch = req.action.patch in
  check "upstream approval_action_preserves_patch_path_uris"
    (Runtime.request_approval_action req "call-1"
     = Approval.Apply_patch
         {
           id = "call-1";
           environment_id = local_environment_id;
           cwd = expected_cwd;
           files = [ path ];
           patch = expected_patch;
           changes = [];
           permissions_preapproved = false;
         })

(* ---- upstream permission_request_payload_uses_apply_patch_
   hook_name_and_aliases ---- *)
let () =
  let path = temp_uri "apply-patch-permission-request-payload.txt" in
  let req =
    request ~environment_id:local_environment_id ~path
      ~requirement:needs_approval ()
  in
  let expected_patch = req.action.patch in
  let payload =
    Approval.permission_request_payload
      (Runtime.request_approval_action req "call-1")
  in
  check "upstream payload tool_name.name"
    (payload.tool_name.hook_name = "apply_patch");
  check "upstream payload matcher_aliases"
    (payload.tool_name.matcher_aliases = [ "Write"; "Edit" ]);
  check "upstream payload tool_input"
    (payload.tool_input
     = Json.Object [ ("command", Json.String expected_patch) ])

(* ---- upstream approval_keys_include_environment_id ---- *)
let () =
  let path_uri = temp_uri "apply-patch-approval-key.txt" in
  let req =
    request ~environment_id:"remote" ~path:path_uri ~requirement:skip
      ()
  in
  let keys =
    match Runtime.runtime_approval_action req "call-1" with
    | Ok action -> Approval.cache_keys ~canonicalize:(fun c -> c) action
    | Error _ -> failwith "build approval action"
  in
  check "upstream approval_keys_include_environment_id"
    (Json.Array (List.map Approval.cache_key_to_json keys)
     = Json.Array
         [
           Json.Object
             [
               ("environment_id", Json.String "remote");
               ("path", Json.String path_uri);
             ];
         ])

(* ---- upstream sandbox_cwd_uses_environment_cwd ---- *)
let () =
  let path =
    temp_uri "nested/apply-patch-runtime-sandbox-cwd.txt"
  in
  let req =
    request ~environment_id:local_environment_id ~path
      ~requirement:skip ()
  in
  check "upstream sandbox_cwd_uses_environment_cwd"
    (Runtime.sandbox_cwd req = Some req.turn_environment.cwd)

let attempt ~sandbox_requested ~permissions ~exec_server_permissions
    ~sandbox_cwd ~windows_sandbox_type ~windows_sandbox_level
    ~use_legacy_landlock : Runtime.sandbox_attempt =
  {
    sandbox_override = Runtime.No_override;
    sandbox_requested;
    permissions;
    exec_server_permissions;
    sandbox_cwd;
    workspace_roots = [ sandbox_cwd ];
    use_legacy_landlock;
    windows_sandbox_type;
    windows_sandbox_level;
  }

(* ---- upstream file_system_sandbox_context_preserves_
   executor_workspace_permissions ---- *)
let () =
  let path = temp_uri "apply-patch-runtime-attempt.txt" in
  let additional : Perms.profile =
    {
      network = None;
      file_system =
        Some
          (Runtime.file_system_permissions_from_read_write_roots
             ~read:(Some [ path ]) ~write:(Some []));
    }
  in
  let req =
    request ~environment_id:local_environment_id ~path
      ~requirement:skip ~additional ()
  in
  let exec_server_permissions = Safety.profile_workspace_write () in
  let file_system_policy =
    Safety.profile_file_system_policy exec_server_permissions
  in
  (* locally materialized profile differs on purpose: the
     context must carry the executor profile, not this one *)
  let attempt =
    attempt ~sandbox_requested:true
      ~permissions:(Safety.profile_read_only ())
      ~exec_server_permissions ~sandbox_cwd:path
      ~windows_sandbox_type:Runtime.Sandbox_windows_restricted_token
      ~windows_sandbox_level:Runtime.Level_restricted_token
      ~use_legacy_landlock:true
  in
  let sandbox =
    match
      Runtime.file_system_sandbox_context_for_attempt req attempt
    with
    | Some sandbox -> sandbox
    | None -> failwith "sandbox context"
  in
  let file_system_policy =
    Runtime.effective_file_system_sandbox_policy file_system_policy
      (Some additional)
  in
  let network_policy =
    Runtime.effective_network_sandbox_policy
      Safety.Network_restricted (Some additional)
  in
  let expected_permissions =
    Runtime.profile_from_runtime_permissions file_system_policy
      network_policy
  in
  check "upstream sandbox context permissions"
    (sandbox.context_permissions = expected_permissions);
  check "upstream sandbox context cwd" (sandbox.context_cwd = path);
  check "upstream sandbox context windows selection (posix cwd)"
    (sandbox.context_windows_sandbox_selection
     = Runtime.Selection_disabled);
  check "upstream sandbox context use_legacy_landlock"
    sandbox.context_use_legacy_landlock

(* ---- upstream file_system_sandbox_context_respects_
   sandbox_request ---- *)
let () =
  let path = temp_uri "apply-patch-runtime-none.txt" in
  let req =
    request ~environment_id:local_environment_id ~path
      ~requirement:skip ()
  in
  let permissions = Safety.Disabled_profile in
  let attempt =
    attempt ~sandbox_requested:false ~permissions
      ~exec_server_permissions:permissions ~sandbox_cwd:path
      ~windows_sandbox_type:Runtime.Sandbox_none
      ~windows_sandbox_level:Runtime.Level_disabled
      ~use_legacy_landlock:false
  in
  check "upstream sandbox context none when not requested"
    (Runtime.file_system_sandbox_context_for_attempt req attempt
     = None);
  let cwd = "file:///C:/workspace" in
  let user_home_dir = "file:///C:/Users/remote" in
  let req =
    {
      req with
      turn_environment =
        { req.turn_environment with user_home_dir = Some user_home_dir };
    }
  in
  let permissions = Safety.profile_workspace_write () in
  let attempt =
    {
      attempt with
      sandbox_requested = true;
      permissions;
      exec_server_permissions = permissions;
      sandbox_cwd = cwd;
      workspace_roots = [ cwd ];
    }
  in
  check "upstream sandbox context windows workspace"
    (Runtime.file_system_sandbox_context_for_attempt req attempt
     = Some
         {
           Runtime.context_sandbox_override = Runtime.No_override;
           context_permissions = permissions;
           context_cwd = cwd;
           context_workspace_roots = [ cwd ];
           context_user_home_dir = Some user_home_dir;
           context_temporary_directories = None;
           context_windows_sandbox_selection =
             Runtime.Selection_restricted_token;
           context_windows_sandbox_proxy_settings_mode = None;
           context_use_legacy_landlock = false;
         })

(* ---- resident negative probes ---- *)
let () =
  check "probe wants_no_sandbox Never false"
    (not (Runtime.wants_no_sandbox_approval Approval.Ask_never));
  check "probe wants_no_sandbox UnlessTrusted true"
    (Runtime.wants_no_sandbox_approval Approval.Ask_unless_trusted);
  let path = temp_uri "probe.txt" in
  let forbidden = Approval.Forbidden { reason = "no" } in
  let req =
    request ~environment_id:"remote" ~path ~requirement:forbidden
      ~preapproved:true ()
  in
  check "probe exec_approval_requirement is request's own"
    (Runtime.exec_approval_requirement req = Some forbidden);
  check "probe uses_executor_managed remote"
    (Runtime.uses_executor_managed_process_sandbox req);
  check "probe uses_executor_managed local false"
    (not
       (Runtime.uses_executor_managed_process_sandbox
          (request ~environment_id:local_environment_id ~path
             ~requirement:skip ())));
  (match Runtime.request_approval_action req "call-9" with
  | Approval.Apply_patch { permissions_preapproved; _ } ->
      check "probe permissions_preapproved preserved"
        permissions_preapproved
  | _ -> check "probe permissions_preapproved preserved" false);
  (* no sandbox requested: additional write permissions must
     not conjure a context *)
  let additional : Perms.profile =
    {
      network = Some { enabled = Some true };
      file_system =
        Some
          (Runtime.file_system_permissions_from_read_write_roots
             ~read:None ~write:(Some [ path ]));
    }
  in
  let req =
    request ~environment_id:local_environment_id ~path
      ~requirement:skip ~additional ()
  in
  let attempt =
    attempt ~sandbox_requested:false
      ~permissions:(Safety.profile_workspace_write ())
      ~exec_server_permissions:(Safety.profile_workspace_write ())
      ~sandbox_cwd:path ~windows_sandbox_type:Runtime.Sandbox_none
      ~windows_sandbox_level:Runtime.Level_disabled
      ~use_legacy_landlock:false
  in
  check "probe no context without sandbox request"
    (Runtime.file_system_sandbox_context_for_attempt req attempt
     = None);
  (* additional permissions never narrow unrestricted /
     external, never resurrect disabled *)
  let deny_additional : Perms.profile =
    {
      network = None;
      file_system =
        Some
          {
            entries =
              [
                Safety.entry (Perms.Glob_pattern "**/*.pem") Perms.Deny;
              ];
            glob_scan_max_depth = Some 3;
          };
    }
  in
  check "probe unrestricted not narrowed by additional deny"
    (Runtime.effective_file_system_sandbox_policy
       (Safety.unrestricted_policy ()) (Some deny_additional)
     = Safety.unrestricted_policy ());
  check "probe external not widened by additional write"
    (Runtime.effective_permission_profile
       (Safety.External_profile { network = Safety.Network_restricted })
       (Some additional)
     = Safety.External_profile { network = Safety.Network_enabled });
  check "probe disabled stays disabled with additional"
    (Runtime.effective_permission_profile Safety.Disabled_profile
       (Some additional)
     = Safety.Disabled_profile);
  (* network merge: explicit enable flips, absent/false never
     enables, enabled base never disabled *)
  let network_additional enabled : Perms.profile =
    { network = Some { enabled }; file_system = None }
  in
  check "probe network additional enable flips restricted"
    (Runtime.effective_network_sandbox_policy
       Safety.Network_restricted
       (Some (network_additional (Some true)))
     = Safety.Network_enabled);
  check "probe network additional absent keeps restricted"
    (Runtime.effective_network_sandbox_policy
       Safety.Network_restricted (Some (network_additional None))
     = Safety.Network_restricted);
  check "probe network additional false keeps enabled base"
    (Runtime.effective_network_sandbox_policy Safety.Network_enabled
       (Some (network_additional (Some false)))
     = Safety.Network_enabled);
  check "probe network no additional keeps base"
    (Runtime.effective_network_sandbox_policy Safety.Network_enabled
       None
     = Safety.Network_enabled);
  (* merge dedup + glob depth *)
  let base = Safety.profile_file_system_policy
      (Safety.profile_workspace_write ()) in
  let dup : Perms.profile =
    {
      network = None;
      file_system =
        Some
          {
            entries = [ List.hd base.entries ];
            glob_scan_max_depth = None;
          };
    }
  in
  check "probe merge dedups existing entry"
    ((Runtime.effective_file_system_sandbox_policy base (Some dup))
       .entries
     = base.entries);
  check "probe glob depth merge max"
    (Runtime.merge_glob_scan_max_depth
       [ Safety.entry (Perms.Glob_pattern "a") Perms.Deny ]
       (Some 2)
       [ Safety.entry (Perms.Glob_pattern "b") Perms.Deny ]
       (Some 5)
     = Some 5);
  check "probe glob depth unbounded wins"
    (Runtime.merge_glob_scan_max_depth
       [ Safety.entry (Perms.Glob_pattern "a") Perms.Deny ]
       None
       [ Safety.entry (Perms.Glob_pattern "b") Perms.Deny ]
       (Some 5)
     = None);
  check "probe glob depth ignores non-deny glob"
    (Runtime.merge_glob_scan_max_depth
       [ Safety.entry (Perms.Glob_pattern "a") Perms.Read ]
       (Some 2) [] None
     = None);
  (* windows selection arms *)
  check "probe posix cwd selection disabled"
    (Runtime.executor_windows_sandbox_selection
       Runtime.Sandbox_windows_restricted_token
       Runtime.Level_restricted_token "file:///home/user"
     = Runtime.Selection_disabled);
  check "probe windows cwd mxc selection"
    (Runtime.executor_windows_sandbox_selection
       Runtime.Sandbox_windows_mxc Runtime.Level_disabled
       "file:///C:/workspace"
     = Runtime.Selection_mxc);
  check "probe windows cwd elevated selection"
    (Runtime.executor_windows_sandbox_selection Runtime.Sandbox_none
       Runtime.Level_elevated "file:///C:/workspace"
     = Runtime.Selection_elevated);
  check "probe foreign cwd no convention selection disabled"
    (Runtime.executor_windows_sandbox_selection Runtime.Sandbox_none
       Runtime.Level_disabled "relative/path"
     = Runtime.Selection_disabled);
  (* cache keys: order, environment, empty *)
  let two_files =
    {
      (request ~environment_id:"remote" ~path ~requirement:skip ())
      with
      file_paths = [ path; path ^ ".2" ];
    }
  in
  check "probe cache keys per file in order"
    (Approval.cache_keys ~canonicalize:(fun c -> c)
       (Runtime.request_approval_action two_files "call-2")
     = [
         Approval.Apply_patch_key
           { environment_id = "remote"; path };
         Approval.Apply_patch_key
           { environment_id = "remote"; path = path ^ ".2" };
       ]);
  check "probe cache keys empty files"
    (Approval.cache_keys ~canonicalize:(fun c -> c)
       (Runtime.request_approval_action
          { two_files with file_paths = [] }
          "call-3")
     = []);
  (* payload arms: remote apply_patch still no tool_cwd;
     aliases only on apply_patch *)
  let payload =
    Approval.permission_request_payload
      (Runtime.request_approval_action two_files "call-4")
  in
  check "probe remote apply_patch payload no cwd"
    (payload.tool_cwd = None
    && payload.tool_name = Registry.hook_tool_name_apply_patch);
  check "probe bash hook name canonical no aliases"
    (Registry.hook_tool_name_bash
     = { Registry.hook_name = "Bash"; matcher_aliases = [] });
  (* new_add_for_test shape + failure *)
  (match Runtime.new_add_for_test "file:///C:/ws/a.txt" "hi" with
  | Ok action ->
      check "probe new_add_for_test patch text"
        (action.patch
         = "*** Begin Patch\n*** Update File: a.txt\n@@\n+ hi\n*** End Patch"
        && action.action_cwd = "file:///C:/ws")
  | Error _ -> check "probe new_add_for_test patch text" false);
  check "probe new_add_for_test root rejected"
    (match Runtime.new_add_for_test "file:///" "hi" with
    | Error _ -> true
    | Ok _ -> false)

let () =
  Printf.printf "%d/%d checks passed\n" (!total - !failures) !total;
  if !failures > 0 then exit 1
