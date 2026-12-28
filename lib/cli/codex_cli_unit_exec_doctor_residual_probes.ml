(* Cli unit-test surface, tenth executable-pinning round
   (2026-12-26; upstream 52baeae).  Cluster: the exec +
   doctor residual previously registered blocked --
   exec/src/lib_tests.rs thread-params 7 +
   resume_lookup 1, event_processor_with_jsonl_output_tests
   raw_events 1, doctor/filesystem_paths_tests source
   attribution 3, doctor/sandbox_tests Windows setup-report
   3, doctor/updates.rs version probe / macOS appcast /
   staged builds 3.

   Registry (cli line only, no cross-track sum):
   - Denominator 447; pinned before: 387; remaining was 60.
   - This round: +18 pinned executably.  Cumulative pinned:
     405 of 447.  Remaining: 42.
   - Blocked, not fake-pinned, in cluster: exec tracing
     pair 2 (otel subscriber), filesystem_paths
     blocked_probe_fixture 1 (ignored subprocess fixture,
     by upstream design).  The rest of the 42 stays in its
     registered clusters (debug_sandbox 11, mcp 7, login 5,
     main 5, platform arg0/pid/dev-drive/windows-update 9,
     logs_client 2, daemon 1, exec tracing 2).
   - Lion classes: A pure semantics (thread-param mapping,
     permission re-resolution, fs source attribution,
     appcast URL), B mock-IO at classified seams (config
     fields, layer origins, NetUserGetInfo outcome) with
     real filesystem fixtures (setup reports, staged
     bundles, appcast state), real localhost socket for
     the version probe, real collector state machine.
   - Fail-open sweep: a managed-downgraded danger selector
     is transmitted verbatim for server validation and
     never+danger is a hard error; managed grants shadow
     fs attribution instead of misattributing; oversized /
     malformed setup reports warn, never read clean;
     invalid/oversized/timed-out version responses are
     rejected; symlinked staged bundles are not followed;
     raw tool outputs never duplicate typed items and
     private raw arguments/results never reach events.
   - Parameter differentials pinned alongside: explicit vs
     implicit approval overrides, named vs legacy vs
     constrained selectors, ephemeral on/off, managed
     shadow vs parent attribution, scalar-replaced origin
     vs stale leaf, report present/oversized/malformed/
     missing, account missing/locked/disabled/expired/ok,
     appcast state absent/disabled/enabled, staged
     newer/older/foreign/invalid/symlinked, version
     valid/redirect/invalid/503/407/timeout/oversized.

   Assertions are upstream input -> output/status/error
   semantics 1:1, never loosened.  ConfigBuilder outcomes
   (active profile, effective profile kind, layer origins)
   enter as classified inputs, as in earlier rounds; the
   mapping, re-resolution and validation under test run
   production code. *)

open Codex_cli_parse

module T = Exec_thread_resolution
module C = Exec_jsonl_collector
module R = Doctor_residual_checks
module Doc = Doctor
module Ev = Exec_events

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let temp_dir tag =
  let base = Filename.get_temp_dir_name () in
  let rec go attempt =
    let path =
      Printf.sprintf "%s/occx-ut10-cli-%s-%d-%d" base tag (Unix.getpid ())
        attempt
    in
    try
      Unix.mkdir path 0o700;
      path
    with Unix.Unix_error (Unix.EEXIST, _, _) -> go (attempt + 1)
  in
  go 0

let rec remove_tree path =
  if Sys.file_exists path || (try ignore (Unix.lstat path); true with _ -> false)
  then
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        Array.iter
          (fun entry -> remove_tree (Filename.concat path entry))
          (Sys.readdir path);
        Unix.rmdir path
    | _ -> Sys.remove path

let mkdir_all path =
  let rec go p =
    if p = "" || p = "/" || Sys.file_exists p then ()
    else (
      go (Filename.dirname p);
      try Unix.mkdir p 0o777 with Unix.Unix_error (Unix.EEXIST, _, _) -> ())
  in
  go path

let write_file path content =
  mkdir_all (Filename.dirname path);
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc

let replace_all hay needle replacement =
  let n = String.length needle in
  let buf = Buffer.create (String.length hay) in
  let rec go i =
    if i >= String.length hay then Buffer.contents buf
    else if i + n <= String.length hay && String.sub hay i n = needle then (
      Buffer.add_string buf replacement;
      go (i + n))
    else (
      Buffer.add_char buf hay.[i];
      go (i + 1))
  in
  go 0

(* ---- exec thread params ---- *)

let managed_profile can_write_cwd : T.permission_profile =
  T.Profile_managed
    {
      has_full_disk_write_access = false;
      network_enabled = false;
      can_write_cwd;
    }

let start_params ~approvals_reviewer ~active_profile_id ~effective_profile
    ?(bypass_hook_trust = false) ?(ephemeral = false)
    ?(thread_source = "user") () =
  T.thread_start_params_from_config ~workspace_roots:[ "/tmp/project" ]
    ~approval_policy:"on-request" ~approvals_reviewer ~active_profile_id
    ~effective_profile ~bypass_hook_trust ~layers:[] ~ephemeral
    ~daybreak_enabled:false ~thread_source

let inherited ~active_profile_id ~effective_profile
    ?(approval_policy_value = "on-request")
    ?(approvals_reviewer = "user") ?(override_approval_policy = false)
    ?(override_approvals_reviewer = false)
    ?(override_sandbox_mode = false) ?(layers = [])
    ?(resolve = fun () -> T.Resolution_none) () =
  T.inherited_thread_permissions ~active_profile_id ~effective_profile
    ~approval_policy_value ~approvals_reviewer
    ~requested_approvals_reviewer:None ~override_approval_policy
    ~override_approvals_reviewer ~override_sandbox_mode ~layers
    ~workspace_roots:[ "/tmp/project" ] ~resolve_permission_config:resolve

let resume_params inherited ?(bypass_hook_trust = false) () =
  T.thread_resume_params_from_config ~thread_id:"thread-id" ~model:None
    ~model_provider:None ~override_cwd:false ~config_cwd:"/tmp/project"
    ~inherited ~bypass_hook_trust ~layers:[]

let exec_thread_probes () =
  (* resume_lookup_model_providers_filters_only_last_lookup *)
  let lookup =
    T.resume_lookup_model_providers ~last:true
      ~model_provider_id:"test-provider"
    = Some [ "test-provider" ]
    && T.resume_lookup_model_providers ~last:false
         ~model_provider_id:"test-provider"
       = None
  in
  (* thread_start_params_include_review_policy_when_review_policy_is_manual_only *)
  let manual =
    start_params ~approvals_reviewer:"user"
      ~active_profile_id:(Some ":workspace")
      ~effective_profile:(managed_profile true) ()
  in
  let manual_ok =
    manual.T.approvals_reviewer = Some "user"
    && manual.T.sandbox = None
    && manual.T.permissions
       = T.permissions_selection_from_config (Some ":workspace")
  in
  (* thread_start_params_include_review_policy_when_auto_review_is_enabled *)
  let auto =
    start_params ~approvals_reviewer:"auto_review"
      ~active_profile_id:(Some ":workspace")
      ~effective_profile:(managed_profile true) ()
  in
  let auto_ok = auto.T.approvals_reviewer = Some "auto_review" in
  (* thread_resume_params_only_include_explicit_approval_overrides *)
  let resume_inherited explicit =
    inherited ~active_profile_id:(Some ":workspace")
      ~effective_profile:(managed_profile true)
      ~approval_policy_value:"never" ~approvals_reviewer:"auto_review"
      ~override_approval_policy:explicit
      ~override_approvals_reviewer:explicit ()
  in
  let without = resume_params (resume_inherited false) () in
  let with_override = resume_params (resume_inherited true) () in
  let resume_ok =
    without.T.resume_approval_policy = None
    && with_override.T.resume_approval_policy = Some "never"
    && without.T.resume_approvals_reviewer = None
    && with_override.T.resume_approvals_reviewer = Some "auto_review"
  in
  (* named_and_legacy_permissions_preserve_managed_fallbacks *)
  let dev_profiles =
    [ ("dev", [ (":root", "write"); (":workspace_roots", "deny") ]) ]
  in
  let legacy_resolve () =
    T.resolve_permission_config
      ~sandbox_mode_override:(Some T.Danger_full_access)
      ~session_flags_default_permissions:false
      ~effective_default_permissions:(Some "dev")
      ~effective_sandbox_mode:(Some T.Danger_full_access)
      ~layers_low_to_high:[ (false, true) ]
  in
  let legacy_inherited =
    inherited ~active_profile_id:None
      ~effective_profile:(managed_profile false)
      ~override_sandbox_mode:true ~resolve:legacy_resolve ()
  in
  let legacy = resume_params legacy_inherited () in
  let restricted_start =
    start_params ~approvals_reviewer:"auto_review"
      ~active_profile_id:(Some "dev")
      ~effective_profile:(managed_profile true) ()
  in
  let fork =
    inherited ~active_profile_id:(Some "dev")
      ~effective_profile:(managed_profile true) ()
  in
  let reloaded_entries =
    T.named_profile_effective_entries dev_profiles
      (Option.value fork.T.inherited_permissions ~default:"")
  in
  let restricted_entries = T.named_profile_effective_entries dev_profiles "dev" in
  let named_resolve () =
    T.resolve_permission_config ~sandbox_mode_override:None
      ~session_flags_default_permissions:true
      ~effective_default_permissions:(Some ":danger-full-access")
      ~effective_sandbox_mode:None ~layers_low_to_high:[ (false, true) ]
  in
  let named_inherited =
    inherited ~active_profile_id:(Some ":danger-full-access")
      ~effective_profile:(managed_profile false)
      ~layers:
        [
          {
            T.source = T.Session_flags;
            entries = [ ("default_permissions", ":danger-full-access") ];
          };
        ]
      ~resolve:named_resolve ()
  in
  let named = resume_params named_inherited () in
  let validation params =
    let selector =
      match (params.T.resume_sandbox, params.T.resume_permissions) with
      | Some mode, _ -> T.Resolution_legacy mode
      | None, Some id -> T.Resolution_named id
      | None, None -> T.Resolution_none
    in
    T.managed_downgrade_validation
      ~original_requirement:(T.sandbox_mode_requirement_of_selector selector)
      ~constrained_is_read_only:true ~approval_policy:"never"
  in
  let named_legacy_ok =
    legacy.T.resume_sandbox = Some T.Danger_full_access
    && legacy.T.resume_permissions = None
    && restricted_start.T.sandbox = None
    && restricted_start.T.permissions = Some "dev"
    && fork.T.inherited_sandbox = None
    && fork.T.inherited_permissions = Some "dev"
    && reloaded_entries = restricted_entries
    && named.T.resume_permissions = Some ":danger-full-access"
    && legacy.T.resume_approval_policy = None
    && named.T.resume_approval_policy = None
    && (match validation legacy with
       | Error msg -> contains msg "`approval_policy = \"never\"` cannot be used"
       | Ok () -> false)
    && (match validation named with
       | Error msg -> contains msg "`approval_policy = \"never\"` cannot be used"
       | Ok () -> false)
    (* Differential: on-request downgrade proceeds. *)
    && T.managed_downgrade_validation
         ~original_requirement:T.Danger_full_access
         ~constrained_is_read_only:true ~approval_policy:"on-request"
       = Ok ()
  in
  (* thread_start_params_match_history_to_persistence *)
  let history =
    start_params ~approvals_reviewer:"user"
      ~active_profile_id:(Some ":workspace")
      ~effective_profile:(managed_profile true) ()
  in
  let feature =
    start_params ~approvals_reviewer:"user"
      ~active_profile_id:(Some ":workspace")
      ~effective_profile:(managed_profile true)
      ~thread_source:"automated_review" ()
  in
  let ephemeral =
    start_params ~approvals_reviewer:"user"
      ~active_profile_id:(Some ":workspace")
      ~effective_profile:(managed_profile true) ~ephemeral:true ()
  in
  let history_ok =
    history.T.thread_source = Some "user"
    && history.T.history_mode = Some T.Paginated
    && feature.T.thread_source = Some "automated_review"
    && ephemeral.T.ephemeral = Some true
    && ephemeral.T.history_mode = None
  in
  (* thread_lifecycle_params_preserve_hook_trust_bypass *)
  let hook_start =
    start_params ~approvals_reviewer:"user"
      ~active_profile_id:(Some ":workspace")
      ~effective_profile:(managed_profile true) ~bypass_hook_trust:true ()
  in
  let hook_resume =
    resume_params
      (inherited ~active_profile_id:(Some ":workspace")
         ~effective_profile:(managed_profile true) ())
      ~bypass_hook_trust:true ()
  in
  let expected_config = Some [ ("bypass_hook_trust", "true") ] in
  let hook_ok =
    hook_start.T.config_overrides = expected_config
    && hook_resume.T.resume_config_overrides = expected_config
  in
  (* thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile *)
  let legacy_start =
    start_params ~approvals_reviewer:"user" ~active_profile_id:None
      ~effective_profile:T.Profile_disabled ()
  in
  let legacy_resume =
    resume_params
      (inherited ~active_profile_id:None
         ~effective_profile:T.Profile_disabled ~override_sandbox_mode:true ())
      ()
  in
  let legacy_sandbox_ok =
    legacy_start.T.sandbox = Some T.Danger_full_access
    && legacy_start.T.permissions = None
    && legacy_resume.T.resume_sandbox = Some T.Danger_full_access
    && legacy_resume.T.resume_permissions = None
  in
  [
    ("resume_lookup_model_providers_filters_only_last_lookup", lookup);
    ( "thread_start_params_include_review_policy_when_review_policy_is_manual_only",
      manual_ok );
    ( "thread_start_params_include_review_policy_when_auto_review_is_enabled",
      auto_ok );
    ("thread_resume_params_only_include_explicit_approval_overrides", resume_ok);
    ("named_and_legacy_permissions_preserve_managed_fallbacks", named_legacy_ok);
    ("thread_start_params_match_history_to_persistence", history_ok);
    ("thread_lifecycle_params_preserve_hook_trust_bypass", hook_ok);
    ( "thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile",
      legacy_sandbox_ok );
  ]

(* ---- jsonl raw collector ---- *)

let jsonl_probe () =
  let collector = C.create () in
  let image =
    C.Typed_tool_call { id = "view"; tool = "view_image" }
  in
  let dynamic = C.Typed_tool_call { id = "dyn"; tool = "exec" } in
  let call id name = C.Raw_function_call { call_id = id; tool = name } in
  let result id = C.Raw_function_output { call_id = id } in
  let message = C.Typed_agent_message { id = "async"; text = "Update" } in
  let activity id kind =
    C.Typed_sub_agent_activity { id; kind; agent_thread_id = "child" }
  in
  let sequence =
    [
      C.Raw_response_item_completed (call "view" "view_image");
      C.Item_started { thread_id = "t"; item = image };
      C.Item_completed { thread_id = "t"; item = image };
      C.Raw_response_item_completed (result "view");
      C.Raw_response_item_completed
        (C.Raw_tool_search_call { call_id = Some "shell" });
      C.Raw_response_item_completed
        (C.Raw_local_shell_call { call_id = Some "shell"; completed = false });
      C.Raw_response_item_completed (call "z" "first");
      C.Raw_response_item_completed (C.Raw_tool_search_call { call_id = None });
      C.Raw_response_item_completed (result "shell");
      C.Raw_response_item_completed (call "dyn" "exec");
      C.Item_started { thread_id = "t"; item = dynamic };
      C.Raw_response_item_completed (call "a" "second");
      C.Raw_response_item_completed (call "msg" "send_message");
      C.Item_completed { thread_id = "t"; item = activity "msg" "interacted" };
      C.Item_completed { thread_id = "t"; item = activity "done" "completed" };
      C.Raw_response_item_completed (call "async" "send_message_to_user_async");
      C.Item_started { thread_id = "t"; item = message };
      C.Item_completed { thread_id = "t"; item = message };
      C.Raw_response_item_completed (result "async");
      C.Turn_completed { thread_id = "t"; status = "interrupted"; items = [] };
    ]
  in
  let events =
    List.concat_map (C.collect_thread_events collector) sequence
    |> List.map Ev.event_to_json
  in
  let item id body =
    Printf.sprintf "{\"id\":\"%s\",%s}" id body
  in
  let tool id name =
    item id (Printf.sprintf "\"type\":\"tool_call\",\"tool\":\"%s\"" name)
  in
  let expected =
    [
      Printf.sprintf "{\"type\":\"item.started\",\"item\":%s}"
        (tool "item_0" "view_image");
      Printf.sprintf "{\"type\":\"item.completed\",\"item\":%s}"
        (tool "item_0" "view_image");
      Printf.sprintf "{\"type\":\"item.completed\",\"item\":%s}"
        (tool "item_1" "tool_search");
      Printf.sprintf "{\"type\":\"item.completed\",\"item\":%s}"
        (tool "item_2" "local_shell");
      Printf.sprintf "{\"type\":\"item.started\",\"item\":%s}"
        (tool "item_3" "exec");
      Printf.sprintf "{\"type\":\"item.completed\",\"item\":%s}"
        (item "item_4" "\"type\":\"sub_agent_activity\",\"kind\":\"interacted\"");
      Printf.sprintf "{\"type\":\"item.completed\",\"item\":%s}"
        (item "item_5" "\"type\":\"sub_agent_activity\",\"kind\":\"completed\"");
      Printf.sprintf "{\"type\":\"item.completed\",\"item\":%s}"
        (item "item_6" "\"type\":\"agent_message\",\"text\":\"Update\"");
      Printf.sprintf "{\"type\":\"item.completed\",\"item\":%s}"
        (tool "item_7" "send_message_to_user_async");
      Printf.sprintf "{\"type\":\"item.started\",\"item\":%s}"
        (tool "item_8" "tool_search");
      Printf.sprintf "{\"type\":\"item.started\",\"item\":%s}"
        (tool "item_9" "first");
      Printf.sprintf "{\"type\":\"item.started\",\"item\":%s}"
        (tool "item_10" "second");
    ]
  in
  events = expected
  (* Negative neighbours: private raw payloads never appear,
     a repeated raw output completes nothing twice, and a
     code-mode exec completes under its started id. *)
  && List.for_all
       (fun event -> not (contains event "private"))
       events
  &&
  let c2 = C.create () in
  let evs =
    List.concat_map (C.collect_thread_events c2)
      [
        C.Raw_response_item_completed
          (C.Raw_custom_call { call_id = "x"; tool = "exec" });
        C.Raw_response_item_completed (C.Raw_custom_output { call_id = "x" });
        C.Raw_response_item_completed (C.Raw_custom_output { call_id = "x" });
      ]
    |> List.map Ev.event_to_json
  in
  evs
  = [
      "{\"type\":\"item.started\",\"item\":{\"id\":\"item_0\",\"type\":\"tool_call\",\"tool\":\"exec\"}}";
      "{\"type\":\"item.completed\",\"item\":{\"id\":\"item_0\",\"type\":\"tool_call\",\"tool\":\"exec\"}}";
    ]

(* ---- doctor filesystem_paths attribution ---- *)

let fs_probes () =
  let home = temp_dir "fs" in
  let configured = Filename.concat home "unavailable" in
  let config_file = Filename.concat home "config.toml" in
  let user_source = Printf.sprintf "user (%s)" config_file in
  let leaf profile base subpath =
    [ "permissions"; profile; "filesystem"; base ]
    @ (match subpath with None -> [] | Some s -> [ s ])
  in
  let inputs : R.fs_source_inputs =
    {
      active_profile = Some "diagnostic";
      effective_extends = [ ("diagnostic", "middle"); ("base", ":workspace") ];
      effective_leaves =
        [
          (leaf "diagnostic" configured (Some "."), "read");
          (leaf "base" configured (Some ".git"), "write");
          (leaf "base" configured (Some "subtree/**"), "read");
          (leaf "base" configured (Some "overridden"), "write");
          (leaf "middle" configured (Some "overridden"), "write");
        ];
      managed_profiles =
        [
          ( "middle",
            {
              R.managed_extends = Some "base";
              managed_filesystem =
                [
                  ( configured,
                    `Scoped [ (".git/**", "deny"); ("overridden", "write") ] );
                ];
            } );
        ];
      origins =
        [
          (leaf "diagnostic" configured (Some "."), user_source);
          (leaf "base" configured (Some ".git"), user_source);
          (leaf "base" configured (Some "subtree/**"), user_source);
          (leaf "base" configured (Some "overridden"), user_source);
        ];
      cwd = home;
      home_dir = Some home;
    }
  in
  let source path = R.filesystem_path_source inputs path in
  let attribution_ok =
    source (configured ^ "/.git")
    = Printf.sprintf "permissions.base.filesystem.%s..git in user (%s)"
        configured config_file
    && source (configured ^ "/subtree")
       = Printf.sprintf "permissions.base.filesystem.%s.subtree/** in user (%s)"
           configured config_file
    && source (configured ^ "/overridden")
       = "effective filesystem policy (entry provenance unavailable)"
    && source configured
       = Printf.sprintf "permissions.diagnostic.filesystem.%s.. in user (%s)"
           configured config_file
  in
  (* Snapshot arm: check assembly + human render exact. *)
  let literal =
    Doc.literal_paths
      [
        (configured, "read", true, true, true);
        (configured ^ "/.git", "write", true, true, true);
        (configured ^ "/overridden", "write", true, true, true);
        (configured ^ "/subtree", "read", true, true, true);
      ]
  in
  let entries =
    List.map
      (fun (path, modes) ->
        (path, modes, source path, Some Doc.Fs_skipped_read_restrictions, false))
      literal
  in
  let check =
    Doc.filesystem_paths_check_from_entries
      ~permission_profile:(Some "diagnostic") ~read_restricted:true
      ~windows:false entries
  in
  let check =
    {
      check with
      Doc.details =
        List.map (fun detail -> replace_all detail home "FIXTURE") check.Doc.details;
    }
  in
  let report =
    Doc.report_from_checks ~generated_at:"2026-01-01T00:00:00Z"
      ~codex_version:"test" [ check ]
  in
  let rendered =
    Doc.render_human_report_opts
      {
        Doc.show_details = true;
        show_all = false;
        ascii = true;
        color_enabled = false;
      }
      report
  in
  let snapshot =
    "Codex Doctor vtest\n\n\
     Configuration\n\
    \  [ok] sandbox      configured filesystem paths listed; read restrictions prevent probes\n\
    \      permission profile       diagnostic\n\
    \      operation                resolve paths only; read/write access is not tested\n\
    \      probe budgets            2 seconds per path, 8 seconds total, at most 32 paths\n\
    \      path 1                   FIXTURE/unavailable (read); not probed (filesystem read restrictions apply)\n\
    \      path 1 source            permissions.diagnostic.filesystem.FIXTURE/unavailable.. in user (FIXTURE/config.toml)\n\
    \      path 2                   FIXTURE/unavailable/.git (write); not probed (filesystem read restrictions apply)\n\
    \      path 2 source            permissions.base.filesystem.FIXTURE/unavailable..git in user (FIXTURE/config.toml)\n\
    \      path 3                   FIXTURE/unavailable/overridden (write); not probed (filesystem read restrictions apply)\n\
    \      path 3 source            effective filesystem policy (entry provenance unavailable)\n\
    \      path 4                   FIXTURE/unavailable/subtree (read); not probed (filesystem read restrictions apply)\n\
    \      path 4 source            permissions.base.filesystem.FIXTURE/unavailable.subtree/** in user (FIXTURE/config.toml)\n\
    \      paths checked            4 of 4\n\n\
     -------------------------------------------------------------\n\
     1 ok | 0 warn | 0 fail ok\n\n\
     --summary compact output           --all expand truncated lists\n\
     --json redacted report\n"
  in
  let snapshot_ok = rendered = snapshot in
  (* Home-relative subtree. *)
  let home_inputs : R.fs_source_inputs =
    {
      active_profile = Some "diagnostic";
      effective_extends = [ ("diagnostic", ":read-only") ];
      effective_leaves =
        [ (leaf "diagnostic" "~/doctor-provenance/**" None, "read") ];
      managed_profiles = [];
      origins = [ (leaf "diagnostic" "~/doctor-provenance/**" None, user_source) ];
      cwd = home;
      home_dir = Some home;
    }
  in
  let home_ok =
    R.filesystem_path_source home_inputs (home ^ "/doctor-provenance")
    = Printf.sprintf
        "permissions.diagnostic.filesystem.~/doctor-provenance/** in user (%s)"
        config_file
  in
  (* Scalar grant replaces scoped origins. *)
  let cache = Filename.concat home "cache.v1" in
  let scalar_inputs : R.fs_source_inputs =
    {
      active_profile = Some "diagnostic";
      effective_extends = [ ("diagnostic", ":read-only") ];
      effective_leaves = [ (leaf "diagnostic" cache None, "write") ];
      managed_profiles = [];
      origins =
        [
          (leaf "diagnostic" cache (Some "."), user_source);
          (leaf "diagnostic" cache None, "session-flags");
        ];
      cwd = home;
      home_dir = Some home;
    }
  in
  let scalar_ok =
    R.filesystem_path_source scalar_inputs cache
    = Printf.sprintf "permissions.diagnostic.filesystem.%s in session-flags"
        cache
  in
  remove_tree home;
  [
    ( "attributes_paths_inherited_through_managed_profiles_to_their_config_layer",
      attribution_ok && snapshot_ok );
    ("attributes_home_relative_subtree_paths_to_their_config_layer", home_ok);
    ("excludes_scoped_origins_replaced_by_a_scalar_grant", scalar_ok);
  ]

(* ---- doctor sandbox Windows setup reports ---- *)

let windows_sandbox_probes () =
  let base () =
    Doc.sandbox_check_from_inputs ~approval_policy:"OnRequest"
      ~filesystem_kind:"restricted" ~denied_read_rules:0
      ~denied_read_glob_rules:0 ~glob_scan_max_depth:None
      ~managed_filesystem_source:`None ~network_policy:"restricted"
      ~linux_sandbox_helper:None
  in
  let account_ok _username : R.windows_account_outcome =
    { account_status = 0; account_flags = Some 0 }
  in
  let run home =
    R.windows_sandbox_check (base ()) ~mxc:false ~elevated:true
      ~configured_level:"elevated" ~denied_read:false ~codex_home:home
      ~account_query:account_ok
  in
  (* Refresh failure after setup completed. *)
  let home = temp_dir "winsandbox" in
  write_file
    (Filename.concat home ".sandbox/setup_marker.json")
    (Printf.sprintf
       "{\"version\":%d,\"offline_username\":\"%s\",\"online_username\":\"%s\"}"
       R.windows_setup_version R.windows_offline_username
       R.windows_online_username);
  write_file
    (Filename.concat home ".sandbox-secrets/sandbox_users.json")
    (Printf.sprintf
       "{\"version\":%d,\"offline\":{\"username\":\"%s\",\"password\":\"\"},\"online\":{\"username\":\"%s\",\"password\":\"\"}}"
       R.windows_setup_version R.windows_offline_username
       R.windows_online_username);
  let complete_before = R.sandbox_setup_is_complete home in
  R.write_setup_error_report home ~code:"helper_firewall_policy_ineffective"
    ~message:"firewall policy rejected the refresh";
  let refresh = run home in
  let refresh_ok =
    complete_before
    && refresh.Doc.status = Doc.Fail
    && (match refresh.Doc.issues with
       | first :: _ ->
           first.Doc.measured = Some "helper_firewall_policy_ineffective"
       | [] -> false)
  in
  remove_tree home;
  (* Oversized report. *)
  let home = temp_dir "winoversized" in
  R.write_setup_error_report home ~code:"helper_firewall_policy_ineffective"
    ~message:(String.make (64 * 1024) 'x');
  let oversized = run home in
  let oversized_ok =
    oversized.Doc.status = Doc.Warning
    && List.mem "setup failure report: unreadable" oversized.Doc.details
    && (match oversized.Doc.issues with
       | first :: _ ->
           first.Doc.cause
           = "Windows sandbox setup failure report could not be read"
           && first.Doc.measured = Some "larger than 64 KiB"
       | [] -> false)
  in
  remove_tree home;
  (* Malformed report. *)
  let home = temp_dir "winmalformed" in
  write_file (R.setup_error_path home) "{";
  let malformed = run home in
  let malformed_ok =
    malformed.Doc.status = Doc.Warning
    && (match malformed.Doc.issues with
       | first :: _ ->
           first.Doc.cause
           = "Windows sandbox setup failure report could not be read"
           && first.Doc.measured <> None
       | [] -> false)
    (* Negative neighbour: missing report + complete setup +
       healthy accounts reads clean; a locked account fails. *)
    &&
    let home2 = temp_dir "winclean" in
    write_file
      (Filename.concat home2 ".sandbox/setup_marker.json")
      (Printf.sprintf
         "{\"version\":%d,\"offline_username\":\"%s\",\"online_username\":\"%s\"}"
         R.windows_setup_version R.windows_offline_username
         R.windows_online_username);
    write_file
      (Filename.concat home2 ".sandbox-secrets/sandbox_users.json")
      (Printf.sprintf "{\"version\":%d}" R.windows_setup_version);
    let clean = run home2 in
    let locked =
      R.windows_sandbox_check (base ()) ~mxc:false ~elevated:true
        ~configured_level:"elevated" ~denied_read:false ~codex_home:home2
        ~account_query:(fun _ ->
          { R.account_status = 0; account_flags = Some 0x10 })
    in
    let ok =
      clean.Doc.status = Doc.Ok_status
      && List.mem "sandbox provisioning: complete" clean.Doc.details
      && locked.Doc.status = Doc.Fail
    in
    remove_tree home2;
    ok
  in
  remove_tree home;
  [
    ("reports_refresh_failure_after_setup_completed", refresh_ok);
    ("rejects_oversized_setup_failure_reports", oversized_ok);
    ("reports_malformed_setup_failure_reports", malformed_ok);
  ]

(* ---- doctor updates ---- *)

let serve_version_endpoints () =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listener Unix.SO_REUSEADDR true;
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 16;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> 0
  in
  match Unix.fork () with
  | 0 ->
      (* Child: serve until killed; never return to selftest. *)
      (try
         while true do
           let fd, _ = Unix.accept listener in
           let buf = Bytes.create 4096 in
           let n = Unix.recv fd buf 0 4096 [] in
           let request = Bytes.sub_string buf 0 n in
           let path =
             match String.split_on_char ' ' request with
             | _method :: path :: _ -> path
             | _ -> "/"
           in
           let respond status reason body extra =
             let response =
               Printf.sprintf
                 "HTTP/1.1 %d %s\r\nContent-Length: %d\r\nConnection: close\r\n%s\r\n%s"
                 status reason (String.length body) extra body
             in
             let bytes = Bytes.of_string response in
             let rec go off =
               if off < Bytes.length bytes then
                 go (off + Unix.send fd bytes off (Bytes.length bytes - off) [])
             in
             go 0
           in
           (match path with
           | "/valid" -> respond 200 "OK" "{\"version\":\"1.2.3\"}" ""
           | "/invalid" -> respond 200 "OK" "not JSON" ""
           | "/unavailable" -> respond 503 "Service Unavailable" "" ""
           | "/proxy_auth_required" ->
               respond 407 "Proxy Authentication Required" "" ""
           | "/redirect" ->
               respond 302 "Found" "" "Location: /valid\r\n"
           | "/timeout" ->
               Unix.sleepf 2.0;
               respond 200 "OK" "{\"version\":\"1.2.3\"}" ""
           | "/oversized" ->
               respond 200 "OK"
                 (String.make (R.max_version_response_bytes + 1) ' ')
                 ""
           | _ -> respond 404 "Not Found" "" "");
           Unix.close fd
         done
       with _ -> ());
      Unix._exit 0
  | pid ->
      Unix.close listener;
      (port, pid)

let updates_probes () =
  let port, server_pid = serve_version_endpoints () in
  let url endpoint = Printf.sprintf "http://127.0.0.1:%d/%s" port endpoint in
  let results =
    List.map
      (fun endpoint ->
        ( endpoint,
          R.http_get_json ~timeout_s:1.0 (url endpoint) ))
      [
        "valid";
        "invalid";
        "unavailable";
        "proxy_auth_required";
        "redirect";
        "timeout";
        "oversized";
      ]
  in
  (try Unix.kill server_pid Sys.sigkill with Unix.Unix_error _ -> ());
  (try ignore (Unix.waitpid [] server_pid) with Unix.Unix_error _ -> ());
  let get endpoint = List.assoc endpoint results in
  let version_ok =
    get "valid" = Ok "{\"version\":\"1.2.3\"}"
    && get "redirect" = Ok "{\"version\":\"1.2.3\"}"
    && get "timeout" = Error "version request timed out"
    && get "proxy_auth_required"
       = Error "HTTP 407 Proxy Authentication Required"
    && List.for_all
         (fun endpoint ->
           match get endpoint with Error _ -> true | Ok _ -> false)
         [ "invalid"; "unavailable"; "oversized" ]
  in
  (* macOS appcast feed. *)
  let home = temp_dir "appcast" in
  let appcast () =
    R.macos_desktop_update_url ~home ~identity:"com.openai.codex"
      ~version:"26.623.10000" ~arch:"arm64" ~os_version:"26.6.0"
  in
  let fallback_ok = appcast () = R.desktop_update_url ~arch:"arm64" in
  write_file
    (Filename.concat home
       "Library/Application Support/com.openai.codex/production-appcast-bootstrap.json")
    "{\"backendAppcastEnabled\":true,\"installationId\":\"028e90f8-5f2a-47db-a05c-6a48f548d728\"}";
  let backend_ok =
    appcast ()
    = Printf.sprintf
        "%s?installation_id=028e90f8-5f2a-47db-a05c-6a48f548d728&arch=arm64&app_version=26.623.10000&beta=false&os-version=26.6.0&plan_type=unknown"
        R.backend_desktop_update_url
  in
  (* Negative neighbour: disabled state falls back. *)
  write_file
    (Filename.concat home
       "Library/Application Support/com.openai.codex/production-appcast-bootstrap.json")
    "{\"backendAppcastEnabled\":false,\"installationId\":\"028e90f8-5f2a-47db-a05c-6a48f548d728\"}";
  let disabled_ok = appcast () = R.desktop_update_url ~arch:"arm64" in
  remove_tree home;
  (* Staged builds. *)
  let root = temp_dir "staged" in
  for index = 0 to 319 do
    Unix.mkdir
      (Filename.concat root (Printf.sprintf "unrelated-%d" index))
      0o777
  done;
  let write_bundle path identity build =
    write_file
      (Filename.concat path "Contents/Info.plist")
      (Printf.sprintf
         "<?xml version=\"1.0\"?><plist version=\"1.0\"><dict><key>CFBundleIdentifier</key><string>%s</string><key>CFBundleVersion</key><string>%s</string></dict></plist>"
         identity build)
  in
  List.iter
    (fun (name, identity, build) ->
      write_bundle
        (Filename.concat root (name ^ "/extracted/ChatGPT.app"))
        identity build)
    [
      ("newest", "com.openai.codex", "6268");
      ("newer", "com.openai.codex", "6168");
      ("older", "com.openai.codex", "6138");
      ("different", "com.example.other", "9999");
      ("invalid", "com.openai.codex", "invalid");
    ];
  let outside = temp_dir "staged-outside" in
  let linked = Filename.concat outside "ChatGPT.app" in
  write_bundle linked "com.openai.codex" "9999";
  Unix.symlink linked (Filename.concat root "ChatGPT.app");
  let staged_ok =
    R.latest_macos_staged_build root ~installed_build:6139 = Some 6268
    && R.latest_macos_staged_build root ~installed_build:6268 = None
  in
  remove_tree root;
  remove_tree outside;
  [
    ("version_http_probe_decodes_json_and_rejects_invalid_responses", version_ok);
    ( "macos_update_probe_uses_the_persisted_production_appcast_feed",
      fallback_ok && backend_ok && disabled_ok );
    ( "macos_staged_updates_require_a_newer_matching_extracted_bundle",
      staged_ok );
  ]

let probes () =
  exec_thread_probes ()
  @ [ ("raw_events_fill_gaps_without_duplicating_typed_items", jsonl_probe ()) ]
  @ fs_probes () @ windows_sandbox_probes () @ updates_probes ()
