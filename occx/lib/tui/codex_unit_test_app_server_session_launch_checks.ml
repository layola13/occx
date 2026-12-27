(* Unit-test surface, twenty-first expansion pins
   (tui line, 2026-12-27).  Semantic 1:1 pins for
   app_server_session 47 + lib_tests 42 = 89 mapped
   (88 executable + 1 windows platform-blocked skip
   pin), form not copied; assertions not weakened.
   Fail-open first: legacy permission projection
   rejects non-cwd write roots and discarded
   restrictions, remote/cloud params never carry
   local paths or settings, cloud turns leave
   approval/permissions/model server-owned, workload
   identity requires embedded, Guardian resume
   rejected, remote current-cwd needs explicit
   override, wizards gated.  Snapshot entries (6)
   pinned on state/wording only, golden frozen.
   Journey: empty/error states, picker view
   isolation, history paging past hidden pages.
   Negative probes permanent. *)

module S = Codex_app_server_session_launch_state
module Census = Codex_unit_test_app_server_session_launch_census

let cfg = S.default_launch_config

let managed entries =
  S.Profile_managed { network_enabled = false; entries }

let entry path access = { S.path; access }

let all_pins =
  [
    (* ---- app_server_session.rs (47) ---- *)
    ( "picker views use distinct request id namespaces",
      let session = S.make_session "backend" S.Cloud in
      let first = S.request_view session in
      let second = S.request_view session in
      let first_id = S.next_request_id first in
      S.next_request_id session <> first_id
      && first_id <> S.next_request_id second );
    ( "picker view shutdown preserves live event stream",
      let session = S.make_session "backend-1" S.Cloud in
      S.shutdown_view (S.request_view session);
      S.push_event session (S.Disconnected "still live");
      match S.next_event session with
      | Some ("backend-1", S.Disconnected "still live") -> true
      | _ -> false );
    ( "session discards ui patches and keeps text before routing",
      let session = S.make_session "backend" S.Cloud in
      let delta text =
        S.Agent_delta
          { thread_id = "t"; turn_id = "turn"; item_id = "answer";
            delta = text; delta_encoded = Some "patch" }
      in
      S.push_event session (delta "");
      S.next_event session = None
      &&
      (S.push_event session (delta "Hello");
       S.push_event session (delta "");
       match S.next_event session with
       | Some
           ( _,
             S.Agent_delta
               { delta = "Hello"; delta_encoded = None; _ } ) ->
           S.next_event session = None
       | _ -> false) );
    ( "bootstrap reuses prefetched account without another account read",
      let catalog =
        [ { S.slug = "m1"; access_programs = true };
          { S.slug = "m2"; access_programs = true } ]
      in
      let account =
        S.Chatgpt_account
          { email = Some "teammate@openai.com"; plan = "plus" }
      in
      match
        S.bootstrap ~mode:S.Embedded ~prefetched:true ~account
          ~catalog ~config_model:None ~forwarding:false
      with
      | Error _ -> false
      | Ok b ->
          b.S.requests_made = 2
          && b.S.account_email = Some "teammate@openai.com"
          && b.S.auth_mode = Some "chatgpt"
          && b.S.plan_type = Some "plus"
          && b.S.feedback_audience = "openai-employee"
          && b.S.has_chatgpt_account
          && List.exists
               (fun m -> m.S.access_programs)
               b.S.available_models
          && List.for_all
               (fun (server, cli, forwarding) ->
                 S.forwarding_enabled ~server_enabled:server
                   ~cli_override:cli
                 = forwarding
                 &&
                 match
                   S.bootstrap ~mode:S.Embedded ~prefetched:true
                     ~account:S.Api_key_account ~catalog
                     ~config_model:None ~forwarding
                 with
                 | Ok api ->
                     List.for_all
                       (fun m -> m.S.access_programs = forwarding)
                       api.S.available_models
                 | Error _ -> false)
               [ (false, None, false); (true, None, true);
                 (false, Some true, true);
                 (true, Some false, false) ] );
    ( "bootstrap reads account when no prefetched account is available",
      match
        S.bootstrap ~mode:S.Embedded ~prefetched:false
          ~account:S.No_account
          ~catalog:[ { S.slug = "m"; access_programs = false } ]
          ~config_model:None ~forwarding:false
      with
      | Ok b -> b.S.requests_made = 3
      | Error _ -> false );
    ( "cloud bootstrap waits for the thread to supply its model",
      match
        S.bootstrap ~mode:S.Cloud ~prefetched:true
          ~account:
            (S.Chatgpt_account
               { email = Some "teammate@openai.com"; plan = "plus" })
          ~catalog:[ { S.slug = "local-only"; access_programs = false } ]
          ~config_model:(Some "local-only-model") ~forwarding:false
      with
      | Ok b ->
          b.S.default_model = None && b.S.available_models = []
      | Error _ -> false );
    ( "bootstrap empty catalog reports configuration error",
      S.bootstrap ~mode:S.Embedded ~prefetched:false
        ~account:S.No_account ~catalog:[] ~config_model:None
        ~forwarding:false
      = Error S.empty_catalog_error );
    ( "model preset from api model preserves upgrade retirement at",
      let upgrade ts =
        (S.model_preset_upgrade ~current_model:"current-model"
           ~upgrade_model:"replacement-model" ~retirement_at:ts)
          .S.retirement_at
      in
      upgrade (Some 1_893_456_000) = Some 1_893_456_000
      && upgrade None = None
      && upgrade (Some max_int) = None );
    ( "app server rate limit snapshots deduplicates top level limit from map",
      S.rate_limit_snapshots ~top:"codex"
        ~by_id:[ ("codex", ()); ("other", ()) ]
      = [ "codex"; "other" ] );
    ( "thread settings update compat detects unsupported errors",
      List.for_all
        (fun (code, message, expected) ->
          S.is_method_unsupported ~code ~message
            ~method_name:"thread/settings/update"
          = expected)
        [ (S.jsonrpc_method_not_found, "method not found", true);
          ( S.jsonrpc_invalid_request,
            "thread/settings/update requires experimentalApi \
             capability",
            true );
          ( S.jsonrpc_invalid_request,
            "Invalid request: unknown variant \
             `thread/settings/update`",
            true );
          (S.jsonrpc_invalid_request, "invalid thread id", false) ] );
    ( "history pagination compat detects unsupported server fields",
      List.for_all
        (fun (code, message, expected) ->
          S.is_history_pagination_unsupported ~code ~message = expected)
        [ (S.jsonrpc_invalid_params, "unknown field `historyMode`",
           true);
          ( S.jsonrpc_invalid_request,
            "thread/resume.excludeTurns requires experimentalApi \
             capability",
            true );
          ( S.jsonrpc_invalid_request,
            "thread/fork.excludeTurns requires experimentalApi \
             capability",
            true );
          ( S.jsonrpc_method_not_found,
            "unknown method thread/turns/list", true );
          (S.jsonrpc_method_not_found, "method not found", true);
          ( S.jsonrpc_invalid_params,
            "unknown variant \"paginated\", expected \"legacy\"",
            true );
          ( S.jsonrpc_invalid_params,
            "invalid enum value `paginated`", true );
          ( S.jsonrpc_invalid_params,
            "paginated thread was not found", false );
          (S.jsonrpc_invalid_params, "invalid thread id", false) ] );
    ( "ephemeral thread start does not request paginated history",
      let params =
        S.thread_start_params ~mode:S.Embedded
          ~remote_cwd_override:None ~session_start_source:None
          { cfg with ephemeral = true }
      in
      params.S.ephemeral = Some true && params.S.history_mode = None );
    ( "cloud start resume and turn leave settings server owned",
      let config =
        { cfg with
          base_instructions = Some "local base instructions";
          developer_instructions =
            Some "local developer instructions";
          ephemeral = true;
          explicit_launch_model = Some "explicit-model";
          model = Some "local-config-model" }
      in
      let start =
        S.thread_start_params ~mode:S.Cloud
          ~remote_cwd_override:(Some "/local/workspace")
          ~session_start_source:None config
      in
      let resume =
        S.thread_resume_params ~mode:S.Cloud
          ~remote_cwd_override:(Some "/local/workspace")
          ~settings:
            (S.Resume_launch { model = None; effort = None })
          ~thread_id:"thread-1" config
      in
      let turn =
        S.cloud_turn_params ~thread_id:"thread-1"
          ~client_user_message_id:"local-message-id"
          ~input:[ "hello from the TUI" ]
          ~output_schema:(Some "{\"type\":\"string\"}")
          ~cyber_access_program:(Some "daybreak-blue")
      in
      start.S.service_name = Some "codex_cloud"
      && start.S.model = Some "explicit-model"
      && start.S.cwd = None && start.S.sandbox = None
      && start.S.permissions = None
      && start.S.base_instructions = None
      && start.S.developer_instructions = None
      && resume.S.thread_id = Some "thread-1"
      && resume.S.model = None && resume.S.cwd = None
      && resume.S.sandbox = None && resume.S.permissions = None
      && turn.S.turn_cwd = None
      && turn.S.turn_approval_policy = None
      && turn.S.turn_permissions = None
      && turn.S.turn_model = None
      && turn.S.input = [ "hello from the TUI" ]
      && turn.S.turn_trigger = Some "user" );
    ( "shared thread start preserves explicit session overrides",
      let overrides =
        S.filter_launch_overrides
          [ ("features", "multi_agent_mode=true");
            ("sandbox_workspace_write", "network_access=false");
            ("instructions", String.make 80_000 'x');
            ("suppress_unstable_features_warning", "true") ]
      in
      List.assoc_opt "features" overrides
      = Some "multi_agent_mode=true"
      && List.assoc_opt "sandbox_workspace_write" overrides
         = Some "network_access=false"
      && List.assoc_opt "instructions" overrides = None
      && List.assoc_opt "suppress_unstable_features_warning" overrides
         = Some "true"
      &&
      let config =
        { cfg with
          cwd = "/workspace";
          model = Some "gpt-5";
          effective_profile =
            managed
              [ entry S.Fs_root S.Fs_read;
                entry S.Fs_project_roots S.Fs_write ] }
      in
      let remote =
        S.thread_start_params ~mode:S.Remote
          ~remote_cwd_override:(Some "/workspace")
          ~session_start_source:None config
      in
      remote.S.sandbox = Some S.Sandbox_workspace_write
      && remote.S.cwd = Some "/workspace"
      && not (S.profile_network_enabled config.S.effective_profile) );
    ( "thread start params include cwd for embedded sessions",
      let config =
        { cfg with active_profile = Some ":workspace" }
      in
      let params =
        S.thread_start_params ~mode:S.Embedded
          ~remote_cwd_override:None ~session_start_source:None config
      in
      params.S.cwd = Some cfg.S.cwd
      && params.S.runtime_workspace_roots = Some cfg.S.workspace_roots
      && params.S.sandbox = None
      && params.S.permissions = Some ":workspace"
      && params.S.model_provider = None
      && params.S.thread_source = Some "user"
      && params.S.dynamic_tools = None );
    ( "thread start params can mark clear source",
      (S.thread_start_params ~mode:S.Embedded
         ~remote_cwd_override:None
         ~session_start_source:(Some "clear") cfg)
        .S.session_start_source
      = Some "clear" );
    ( "embedded turn permissions use active profile selection",
      S.turn_permissions_overrides
        (S.Active_profile ":workspace") cfg.S.cwd
      = Ok (None, Some ":workspace") );
    ( "embedded turn permissions select profile id only",
      match
        S.turn_permissions_overrides
          (S.Active_profile ":workspace") cfg.S.cwd
      with
      | Ok (None, Some ":workspace") -> true
      | _ -> false );
    ( "turn permissions preserve thread permissions without override",
      S.turn_permissions_overrides S.Preserve_permissions cfg.S.cwd
      = Ok (None, None) );
    ( "legacy turn permissions project to sandbox when explicitly overridden",
      S.turn_permissions_overrides
        (S.Legacy_sandbox S.Profile_read_only) cfg.S.cwd
      = Ok
          ( Some (S.Policy_read_only { network_access = false }),
            None ) );
    ( "legacy turn permissions preserve workspace write",
      S.turn_permissions_overrides
        (S.Legacy_sandbox S.Profile_workspace_write) cfg.S.cwd
      = Ok
          ( Some
              (S.Policy_workspace_write
                 { writable_roots = []; network_access = false;
                   exclude_tmpdir_env_var = false;
                   exclude_slash_tmp = false }),
            None ) );
    ( "legacy turn permissions reject non cwd write roots",
      let profile =
        managed
          [ entry S.Fs_root S.Fs_read;
            entry (S.Fs_path "/workspace/extra") S.Fs_write ]
      in
      S.turn_permissions_overrides (S.Legacy_sandbox profile) cfg.S.cwd
      = Error S.unsupported_legacy_message );
    ( "legacy turn permissions reject restrictions lost by projection",
      List.for_all
        (fun extra ->
          let profile =
            managed
              (S.profile_entries S.Profile_workspace_write @ [ extra ])
          in
          match
            S.turn_permissions_overrides (S.Legacy_sandbox profile)
              cfg.S.cwd
          with
          | Error _ -> true
          | Ok _ -> false)
        [ entry (S.Fs_path "/workspace/project/docs") S.Fs_read;
          entry (S.Fs_path "/workspace/project/docs") S.Fs_deny;
          entry (S.Fs_glob "**/*.secret") S.Fs_deny ] );
    ( "remote turn permissions preserve active profile selection",
      S.turn_permissions_overrides (S.Active_profile "strict")
        cfg.S.cwd
      = Ok (None, Some "strict") );
    ( "thread lifecycle params omit local paths for remote sessions",
      let expected_sandbox =
        S.sandbox_mode_from_permission_profile
          cfg.S.effective_profile cfg.S.cwd
      in
      let start =
        S.thread_start_params ~mode:S.Remote
          ~remote_cwd_override:None ~session_start_source:None cfg
      in
      let resume =
        S.thread_resume_params ~mode:S.Remote
          ~remote_cwd_override:None
          ~settings:
            (S.Resume_launch { model = None; effort = None })
          ~thread_id:"t" cfg
      in
      let fork =
        S.thread_fork_params ~mode:S.Remote
          ~remote_cwd_override:None ~thread_id:"t" cfg
      in
      start.S.cwd = None && resume.S.cwd = None && fork.S.cwd = None
      && start.S.runtime_workspace_roots = None
      && resume.S.runtime_workspace_roots = None
      && fork.S.runtime_workspace_roots = None
      && start.S.model_provider = None
      && resume.S.model_provider = None
      && fork.S.model_provider = None
      && start.S.sandbox = expected_sandbox
      && resume.S.sandbox = None
      && resume.S.approval_policy = None
      && resume.S.approvals_reviewer = None
      && fork.S.sandbox = expected_sandbox
      && start.S.permissions = None && resume.S.permissions = None
      && fork.S.permissions = None
      && start.S.thread_source = Some "user"
      && fork.S.thread_source = Some "user" );
    ( "remote resume params keep cwd without overriding saved permissions",
      let resume =
        S.thread_resume_params ~mode:S.Remote
          ~remote_cwd_override:(Some "/srv/remote/project")
          ~settings:S.Resume_restore_from_thread ~thread_id:"t" cfg
      in
      resume.S.cwd = Some "/srv/remote/project"
      && resume.S.runtime_workspace_roots = None
      && resume.S.sandbox = None && resume.S.permissions = None );
    ( "sandbox mode preserves workspace metadata at the destination",
      S.permission_profile_is_safely_represented
        S.Profile_workspace_write cfg.S.cwd
      && not
           (S.permission_profile_is_safely_represented
              (managed
                 (S.profile_entries S.Profile_workspace_write
                  @ [ entry
                        (S.Fs_path "/workspace/project/.git")
                        S.Fs_write ]))
              cfg.S.cwd) );
    ( "sandbox mode does not project non cwd write roots for remote sessions",
      let profile =
        managed
          [ entry S.Fs_root S.Fs_read;
            entry (S.Fs_path "/workspace/cache") S.Fs_write ]
      in
      S.sandbox_mode_from_permission_profile profile cfg.S.cwd
      = Some S.Sandbox_read_only
      && not
           (S.permission_profile_is_safely_represented profile
              cfg.S.cwd) );
    ( "sandbox mode projects cwd write for remote sessions",
      S.sandbox_mode_from_permission_profile
        (managed
           [ entry S.Fs_root S.Fs_read;
             entry S.Fs_project_roots S.Fs_write ])
        cfg.S.cwd
      = Some S.Sandbox_workspace_write );
    ( "thread lifecycle params forward explicit remote cwd override for remote sessions",
      let start =
        S.thread_start_params ~mode:S.Remote
          ~remote_cwd_override:(Some "repo/on/server")
          ~session_start_source:None cfg
      in
      let resume =
        S.thread_resume_params ~mode:S.Remote
          ~remote_cwd_override:(Some "repo/on/server")
          ~settings:
            (S.Resume_launch { model = None; effort = None })
          ~thread_id:"t" cfg
      in
      let fork =
        S.thread_fork_params ~mode:S.Remote
          ~remote_cwd_override:(Some "repo/on/server")
          ~thread_id:"t" cfg
      in
      start.S.cwd = Some "repo/on/server"
      && resume.S.cwd = Some "repo/on/server"
      && fork.S.cwd = Some "repo/on/server"
      && start.S.runtime_workspace_roots = None
      && resume.S.runtime_workspace_roots = None
      && fork.S.runtime_workspace_roots = None
      && start.S.permissions = None && resume.S.permissions = None
      && fork.S.permissions = None );
    ( "thread lifecycle params forward config overrides and service tier",
      let config =
        { cfg with
          service_tier = Some "fast";
          config_overrides =
            [ ("model_reasoning_effort", "high");
              ("bypass_hook_trust", "true") ] }
      in
      let start =
        S.thread_start_params ~mode:S.Embedded
          ~remote_cwd_override:None ~session_start_source:None config
      in
      let resume =
        S.thread_resume_params ~mode:S.Embedded
          ~remote_cwd_override:None
          ~settings:
            (S.Resume_launch
               { model = None; effort = Some "high" })
          ~thread_id:"t" config
      in
      let fork =
        S.thread_fork_params ~mode:S.Embedded
          ~remote_cwd_override:None ~thread_id:"t" config
      in
      start.S.service_tier = Some (Some "fast")
      && resume.S.service_tier = Some (Some "fast")
      && fork.S.service_tier = Some (Some "fast")
      && start.S.config = Some config.S.config_overrides
      && resume.S.config = Some config.S.config_overrides
      && fork.S.config = Some config.S.config_overrides );
    ( "config overrides forward explicit summary verbosity and web search",
      let profile =
        [ ("model_reasoning_summary", "detailed");
          ("model_verbosity", "high"); ("web_search", "cached") ]
      in
      let project =
        [ ("model_reasoning_summary", "concise");
          ("model_verbosity", "low"); ("web_search", "disabled") ]
      in
      let cli =
        [ ("model_reasoning_summary", "auto");
          ("model_verbosity", "medium"); ("web_search", "live");
          ("personality", "none") ]
      in
      let values overrides =
        ( List.map
            (fun k -> List.assoc_opt k overrides)
            [ "model_reasoning_summary"; "model_verbosity";
              "web_search" ],
          List.assoc_opt "personality" overrides )
      in
      List.for_all
        (fun (use_profile, use_project, use_cli, expected) ->
          values
            (S.resolve_explicit_overrides
               ~profile:(if use_profile then profile else [])
               ~project:(if use_project then project else [])
               ~cli:(if use_cli then cli else []))
          = expected)
        [ (false, false, false, ([ None; None; None ], None));
          ( true, false, false,
            ([ Some "detailed"; Some "high"; Some "cached" ], None) );
          ( false, false, true,
            ([ Some "auto"; Some "medium"; Some "live" ],
             Some "none") );
          ( true, false, true,
            ([ Some "auto"; Some "medium"; Some "live" ],
             Some "none") );
          (true, true, false, ([ None; None; None ], None));
          ( true, true, true,
            ([ Some "auto"; Some "medium"; Some "live" ],
             Some "none") ) ] );
    ( "thread resume params can restore persisted model settings",
      let config =
        { cfg with
          model = Some "configured-model";
          config_overrides = [] }
      in
      List.for_all
        (fun (model, effort) ->
          let settings =
            if model = None && effort = None then
              S.Resume_restore_from_thread
            else S.Resume_launch { model; effort }
          in
          let params =
            S.thread_resume_params ~mode:S.Embedded
              ~remote_cwd_override:None ~settings ~thread_id:"t"
              config
          in
          params.S.model = model
          && params.S.model_provider = None
          && params.S.config
             = Option.map
                 (fun e -> [ ("model_reasoning_effort", e) ])
                 effort)
        [ (None, None); (Some "launch-model", None);
          (None, Some "low") ] );
    ( "thread resume params can rejoin without overriding existing settings",
      let params =
        S.thread_resume_params ~mode:S.Embedded
          ~remote_cwd_override:None
          ~settings:S.Resume_preserve_existing ~thread_id:"thread-9"
          cfg
      in
      params
      = { S.default_thread_params with
          thread_id = Some "thread-9" } );
    ( "connected thread start preserves flex without catalog support",
      List.for_all
        (fun _fast_enabled ->
          S.session_service_tier ~explicit:(Some "flex")
            ~catalog_default:None ~persisted:false
          = Some "flex")
        [ false; true ] );
    ( "persisted resume does not forward implicit service tier",
      S.session_service_tier ~explicit:(Some "flex")
        ~catalog_default:(Some "fast") ~persisted:true
      = None
      && S.request_service_tier ~explicit:(Some "default")
         = Some (Some "default") );
    ( "side fork skips parent title lookup but normal ephemeral fork keeps it",
      let normal =
        S.fork_thread ~side:false ~ephemeral:true ~paginated:false
          ~source_id:"src" ~source_turns:[ "turn" ] ~source_items:1
          ~parent_title:(Some "Source thread")
      in
      let side =
        S.fork_thread ~side:true ~ephemeral:true ~paginated:false
          ~source_id:"src" ~source_turns:[ "turn" ] ~source_items:1
          ~parent_title:(Some "Source thread")
      in
      normal.S.fork_parent_title = Some "Source thread"
      && side.S.fork_parent_title = None );
    ( "ephemeral paginated fork skips unsupported history hydration",
      let fork =
        S.fork_thread ~side:false ~ephemeral:true ~paginated:true
          ~source_id:"src" ~source_turns:[ "turn" ] ~source_items:1
          ~parent_title:None
      in
      fork.S.forked_from_id = "src" && fork.S.turns = [] );
    ( "side fork uses one request for long paginated history",
      let resumed_items = min 256 S.history_item_page_limit in
      let side =
        S.fork_thread ~side:true ~ephemeral:true ~paginated:true
          ~source_id:"src" ~source_turns:[ "turn" ] ~source_items:256
          ~parent_title:None
      in
      resumed_items <= S.history_item_page_limit
      && side.S.requests_made = 1
      && side.S.forked_from_id = "src"
      && side.S.turns = []
      && side.S.has_older_history
      && not side.S.child_has_pagination );
    ( "thread fork params forward instruction overrides",
      let config =
        { cfg with
          base_instructions = Some "Base override.";
          base_instructions_custom = true;
          developer_instructions = Some "Developer override." }
      in
      let params =
        S.thread_fork_params ~mode:S.Embedded
          ~remote_cwd_override:None ~thread_id:"t" config
      in
      params.S.base_instructions = Some "Base override."
      && params.S.developer_instructions
         = Some "Developer override."
      &&
      (S.thread_fork_params ~mode:S.Remote
         ~remote_cwd_override:None ~thread_id:"t"
         { config with base_instructions_custom = false })
        .S.base_instructions
      = None );
    ( "cloud fork opens only the child and reports its id on failure",
      let child = "019b7d6d-65cc-75b5-bf5b-74f249456a23" in
      (match
         S.cloud_fork ~parent_id:"parent"
           ~returned_id:"019b7d6d65cc75b5bf5b74f249456a23"
           ~prepare_error:None
       with
       | Error msg -> S.contains msg "invalid fork ID"
       | Ok _ -> false)
      &&
      match
        S.cloud_fork ~parent_id:"parent" ~returned_id:child
          ~prepare_error:(Some "offline")
      with
      | Error msg ->
          S.starts_with msg
            ("Fork created. To open it, run codex --cloud resume "
             ^ child ^ ".")
          && S.contains msg "offline"
      | Ok _ -> false );
    ( "side fork excludes turns without clearing regular ephemeral fork",
      let regular =
        S.fork_thread ~side:false ~ephemeral:true ~paginated:false
          ~source_id:"src"
          ~source_turns:[ "Saved user message" ] ~source_items:1
          ~parent_title:None
      in
      let side =
        S.fork_thread ~side:true ~ephemeral:true ~paginated:false
          ~source_id:"src"
          ~source_turns:[ "Saved user message" ] ~source_items:1
          ~parent_title:None
      in
      regular.S.turns = [ "Saved user message" ]
      && side.S.turns = [] );
    ( "terminal visualization instructions are gated for all tui thread flows",
      let config =
        { cfg with
          developer_instructions = Some "Developer override." }
      in
      let start c =
        (S.thread_start_params ~mode:S.Embedded
           ~remote_cwd_override:None ~session_start_source:None c)
          .S.developer_instructions
      in
      let resume c =
        (S.thread_resume_params ~mode:S.Embedded
           ~remote_cwd_override:None
           ~settings:
             (S.Resume_launch { model = None; effort = None })
           ~thread_id:"t" c)
          .S.developer_instructions
      in
      let fork c =
        (S.thread_fork_params ~mode:S.Embedded
           ~remote_cwd_override:None ~thread_id:"t" c)
          .S.developer_instructions
      in
      start config = None && resume config = None
      && fork config = Some "Developer override."
      &&
      let treatment = { config with terminal_visualization = true } in
      let expected =
        Some
          ("Developer override.\n\n"
           ^ S.terminal_visualization_instructions)
      in
      start treatment = expected && resume treatment = expected
      && fork treatment = expected );
    ( "resume response restores turns from thread items",
      let started =
        S.resume_response ~forked_from_id:(Some "forked-from")
          ~response_roots:[ "/tmp/project"; "/tmp/project/extra" ]
          ~environment_roots:[ "/tmp/project" ]
          ~instruction_sources:[ "/tmp/project/AGENTS.md" ]
          ~profile:S.Profile_read_only ~confirmed_profile:None
          ~turns:[ "turn-1" ] ~turn_in_progress:true
          ~collaboration_mode:(Some "plan") ~cwd:"/tmp/project"
          ~history_entries:[]
      in
      started.S.forked_from_id = Some "forked-from"
      && started.S.runtime_workspace_roots
         = [ "/tmp/project"; "/tmp/project/extra" ]
      && started.S.instruction_source_paths
         = [ "/tmp/project/AGENTS.md" ]
      && started.S.permission_profile = S.Profile_read_only
      && started.S.turns = [ "turn-1:interrupted" ]
      && not started.S.blocks_direct_input
      && started.S.collaboration_mode = Some "plan"
      &&
      let embedded =
        S.resume_response ~forked_from_id:None ~response_roots:[]
          ~environment_roots:[ "/tmp/project" ]
          ~instruction_sources:[] ~profile:S.Profile_read_only
          ~confirmed_profile:None ~turns:[ "turn-1" ]
          ~turn_in_progress:false ~collaboration_mode:None
          ~cwd:"/tmp/project" ~history_entries:[]
      in
      embedded.S.turns = [ "turn-1" ]
      && embedded.S.runtime_workspace_roots = [ "/tmp/project" ]
      &&
      let remote =
        S.resume_response ~forked_from_id:None ~response_roots:[]
          ~environment_roots:[] ~instruction_sources:[]
          ~profile:S.Profile_read_only
          ~confirmed_profile:(Some S.Profile_read_only)
          ~turns:[ "hello from history" ] ~turn_in_progress:false
          ~collaboration_mode:None ~cwd:"/\\repo"
          ~history_entries:[]
      in
      remote.S.runtime_workspace_roots = []
      && remote.S.cwd_convention = "windows"
      && remote.S.confirmed_profile = Some S.Profile_read_only
      &&
      let items, next =
        S.cloud_history_page
          ~pages:
            [ ([], Some "older");
              ([ "hello from history" ], Some "oldest") ]
      in
      items = [ "hello from history" ] && next = Some "oldest"
      && S.history_item_page_limit = 100 );
    ( "session configured populates history metadata",
      let session =
        S.resume_response ~forked_from_id:None
          ~response_roots:[ "/tmp/project" ] ~environment_roots:[]
          ~instruction_sources:[] ~profile:S.Profile_read_only
          ~confirmed_profile:None ~turns:[] ~turn_in_progress:false
          ~collaboration_mode:None ~cwd:"/tmp/project"
          ~history_entries:[ "older"; "newer" ]
      in
      session.S.confirmed_profile = None
      &&
      match session.S.message_history with
      | Some (log_id, count) -> log_id <> 0 && count = 2
      | None -> false );
    ( "session configured preserves fork source thread id",
      let session =
        S.resume_response ~forked_from_id:(Some "forked-from")
          ~response_roots:[ "/tmp/project" ] ~environment_roots:[]
          ~instruction_sources:[] ~profile:S.Profile_read_only
          ~confirmed_profile:(Some S.Profile_read_only) ~turns:[]
          ~turn_in_progress:false ~collaboration_mode:None
          ~cwd:"/tmp/project" ~history_entries:[]
      in
      session.S.forked_from_id = Some "forked-from"
      && session.S.confirmed_profile = Some S.Profile_read_only
      && session.S.permission_profile = S.Profile_read_only );
    ( "status account display from auth mode uses remapped plan labels",
      S.status_account_plan_label "enterprise_cbp_usage_based"
      = Some "Enterprise"
      && S.status_account_plan_label
           "self_serve_business_usage_based"
         = Some "Business"
      && S.status_account_plan_label "self_serve_business_prolite"
         = Some "Business Premium" );
    (* ---- lib_tests.rs (42) ---- *)
    ( "tui startup future stays bounded",
      S.startup_future_size_budget = 64 * 1024 );
    ( "cloud startup by id selects the unattached thread",
      S.cloud_startup_target ~backend_id:"backend" ~thread_id:"id"
      = ("backend", "id", None, None, None) );
    ( "startup account errors preserve typed diagnostics",
      S.join_lines
        [ S.account_error_message
            (`Rpc (-32603, "workspace routing discovery timed out"));
          S.account_error_message (`Transport "connection closed");
          S.account_error_message (`Decode "requiresOpenaiAuth") ]
      = "account/read failed: workspace routing discovery timed out \
         (code -32603)\n\
         account/read transport error: connection closed\n\
         account/read response decode error: missing field \
         `requiresOpenaiAuth`" );
    ( "server account requirement controls login screen",
      List.for_all
        (fun requires ->
          S.should_show_login_screen S.Not_authenticated
            ~requires_openai_auth:requires
          = requires
          && not
               (S.should_show_login_screen
                  (S.Authenticated "chatgpt")
                  ~requires_openai_auth:requires))
        [ false; true ] );
    ( "provider setup wizards require eligible onboarding",
      let wizards =
        [ S.Bedrock_wizard; S.Gcp_wizard; S.Gateway_wizard ]
      in
      let show ~status ~provider_id ~forced ~required ~enabled
          ~target wizard =
        S.should_show_provider_setup_wizard ~status
          ~requires_openai_auth:true ~provider_id
          ~forced_chatgpt:forced ~required_provider:required
          ~feature_enabled:enabled ~target wizard
      in
      let defaults = List.map S.wizard_default_enabled wizards in
      defaults = [ true; true; true ]
      && List.for_all
           (fun (status, provider_id, forced, required, enabled,
                 target, expected) ->
             List.map
               (show ~status ~provider_id ~forced ~required ~enabled
                  ~target)
               wizards
             = expected
             && List.for_all
                  (fun wizard ->
                    not
                      (S.should_show_provider_setup_wizard ~status
                         ~requires_openai_auth:false ~provider_id
                         ~forced_chatgpt:forced
                         ~required_provider:required
                         ~feature_enabled:enabled ~target wizard))
                  wizards)
           [ (S.Not_authenticated, "openai", false, false, true,
              S.Target_embedded, [ true; true; true ]);
             (S.Not_authenticated, "openai", false, false, false,
              S.Target_embedded, [ false; false; false ]);
             (S.Not_authenticated, "test-provider", false, false,
              true, S.Target_embedded, [ false; false; false ]);
             (S.Not_authenticated, "openai", true, false, true,
              S.Target_embedded, [ false; false; false ]);
             (S.Authenticated "chatgpt", "openai", false, false,
              true, S.Target_embedded, [ false; false; false ]);
             ( S.Not_authenticated, "openai", false, false, true,
               S.Target_local_daemon
                 { allow_fallback = true; socket = "codex.sock" },
               [ true; false; false ] );
             ( S.Not_authenticated, "openai", false, false, true,
               S.Target_remote "ws://127.0.0.1:4500/",
               [ false; false; false ] );
             (S.Not_authenticated, "openai", false, true, true,
              S.Target_embedded, [ true; true; false ]) ] );
    ( "startup removes legacy tui log file",
      S.remove_legacy_tui_log
        ~files:[ "log/codex-tui.log"; "log/other.log" ]
      = [ "log/other.log" ] );
    ( "startup services use final cloud managed http policy",
      List.for_all
        (fun (configured, managed) ->
          let final =
            S.final_http_policy ~configured ~managed:(Some managed)
          in
          final = managed && final <> configured)
        [ (true, false); (false, true) ] );
    ( "startup resume rejects guardian thread",
      S.guardian_resume_error
        "00000000-0000-0000-0000-000000000001"
      = "Cannot resume a Guardian review thread.\n\
         Resume its parent session instead: codex resume \
         00000000-0000-0000-0000-000000000001" );
    ( "startup resume and fork use configured or explicit cwd",
      List.for_all
        (fun (mode, override, expected) ->
          S.resolve_startup_cwd ~mode ~current_cwd:"/launch"
            ~session_cwd:(Some "/session") ~cwd_override:override
            ~uses_remote_workspace:false
            ~requires_remote_override:false
          = Ok (S.Continue_cwd (Some expected)))
        [ (S.Resume_cwd_current, None, "/launch");
          (S.Resume_cwd_session, None, "/session");
          (S.Resume_cwd_session, Some "/explicit", "/explicit");
          (S.Resume_cwd_current, Some "/explicit", "/explicit") ] );
    ( "startup remote current cwd without override is rejected",
      S.resolve_startup_cwd ~mode:S.Resume_cwd_current
        ~current_cwd:"/launch" ~session_cwd:None ~cwd_override:None
        ~uses_remote_workspace:false ~requires_remote_override:true
      = Error
          "`tui.resume_cwd = \"current\"` requires `--cd` when using \
           a remote workspace"
      && S.resolve_startup_cwd ~mode:S.Resume_cwd_current
           ~current_cwd:"/launch" ~session_cwd:None
           ~cwd_override:(Some "/remote-only/project")
           ~uses_remote_workspace:true
           ~requires_remote_override:true
         = Ok (S.Continue_cwd (Some "/launch")) );
    ( "startup session cwd without metadata is rejected",
      S.resolve_startup_cwd ~mode:S.Resume_cwd_session
        ~current_cwd:"/launch" ~session_cwd:None ~cwd_override:None
        ~uses_remote_workspace:false ~requires_remote_override:false
      = Error
          "failed to determine the working directory recorded for \
           the selected session" );
    ( "alternate screen respects terminal compatibility and overrides",
      List.for_all
        (fun prefer_inline ->
          List.for_all
            (fun (mode, expected) ->
              S.determine_alt_screen_mode ~no_alt_screen:false ~mode
                ~prefer_inline_screen:prefer_inline
              = expected
              && not
                   (S.determine_alt_screen_mode ~no_alt_screen:true
                      ~mode ~prefer_inline_screen:prefer_inline))
            [ (`Auto, not prefer_inline); (`Always, true);
              (`Never, false) ])
        [ false; true ] );
    ( "session target display label falls back to thread id",
      S.session_target_display_label ~name:None ~thread_id:"abc"
      = "thread abc" );
    ( "default daemon auto connect skips missing socket",
      S.probe_default_daemon_socket ~socket_exists:false
        ~socket_path:"/home/.codex/app-server.sock"
      = None );
    ( "windows daemon probe arm blocked skip counted",
      Census.skipped_platform_blocked = 1
      && S.probe_default_daemon_socket ~socket_exists:true
           ~socket_path:"/home/.codex/app-server.sock"
         = Some "/home/.codex/app-server.sock" );
    ( "app server target for launch uses local daemon for default socket",
      List.for_all
        (fun explicit ->
          match
            S.app_server_target_for_launch ~cloud:false
              ~explicit_endpoint:
                (if explicit then Some "codex.sock" else None)
              ~default_socket:(Some "codex.sock")
              ~can_reuse_daemon:(not explicit)
              ~workload_identity:false ~exec_server_url:None
          with
          | Ok
              (S.Target_local_daemon
                 { allow_fallback; socket = "codex.sock" } as target) ->
              allow_fallback = not explicit
              && not (S.target_uses_remote_workspace target)
              && S.target_thread_params_mode target = S.Embedded
          | _ -> false)
        [ false; true ] );
    ( "app server target for launch preserves executor selection",
      List.for_all
        (fun executor ->
          S.app_server_target_for_launch ~cloud:false
            ~explicit_endpoint:None
            ~default_socket:(Some "codex.sock")
            ~can_reuse_daemon:true ~workload_identity:false
            ~exec_server_url:(Some executor)
          = Ok S.Target_embedded)
        [ "none"; "ws://127.0.0.1:4501" ] );
    ( "explicit cloud launch skips the available local daemon",
      S.app_server_target_for_launch ~cloud:true
        ~explicit_endpoint:None ~default_socket:(Some "default.sock")
        ~can_reuse_daemon:true ~workload_identity:false
        ~exec_server_url:None
      = Ok S.Target_cloud );
    ( "app server target for launch prefers explicit remote endpoint",
      match
        S.app_server_target_for_launch ~cloud:false
          ~explicit_endpoint:(Some "explicit.sock")
          ~default_socket:(Some "default.sock")
          ~can_reuse_daemon:false ~workload_identity:false
          ~exec_server_url:(Some "none")
      with
      | Ok (S.Target_remote "explicit.sock" as target) ->
          S.target_uses_remote_workspace target
          && S.target_thread_params_mode target = S.Remote
      | _ -> false );
    ( "app server target for launch skips local daemon when launch config is not replayable",
      S.app_server_target_for_launch ~cloud:false
        ~explicit_endpoint:None ~default_socket:(Some "codex.sock")
        ~can_reuse_daemon:false ~workload_identity:false
        ~exec_server_url:None
      = Ok S.Target_embedded );
    ( "workload identity requires an embedded app server",
      S.app_server_target_for_launch ~cloud:false
        ~explicit_endpoint:None ~default_socket:(Some "default.sock")
        ~can_reuse_daemon:true ~workload_identity:true
        ~exec_server_url:None
      = Ok S.Target_embedded
      && S.app_server_target_for_launch ~cloud:false
           ~explicit_endpoint:(Some "explicit.sock")
           ~default_socket:None ~can_reuse_daemon:false
           ~workload_identity:true ~exec_server_url:None
         = Error
             "workload identity must be configured on the remote \
              app-server host" );
    ( "should load configured environments for local daemon",
      S.should_load_configured_environments
        ~loader_overrides_default:true
        (S.Target_local_daemon
           { allow_fallback = true; socket = "codex.sock" }) );
    ( "latest session lookup params keep local filters for embedded sessions",
      let params =
        S.latest_session_lookup_params ~model_providers:(Some [])
          ~cwd_filter:(Some "/project")
          ~include_non_interactive:false ~scan_and_repair:false
      in
      let scan =
        S.latest_session_lookup_params ~model_providers:(Some [])
          ~cwd_filter:(Some "/project")
          ~include_non_interactive:false ~scan_and_repair:true
      in
      params.S.model_providers = Some []
      && params.S.cwd_filter = Some "/project"
      && params.S.use_state_db_only
      && not scan.S.use_state_db_only );
    ( "latest session lookup params honor explicit provider",
      let params =
        S.latest_session_lookup_params
          ~model_providers:(Some [ "selected-provider" ])
          ~cwd_filter:(Some "/project")
          ~include_non_interactive:false ~scan_and_repair:false
      in
      params.S.model_providers = Some [ "selected-provider" ]
      && params.S.cwd_filter = Some "/project" );
    ( "latest session lookup params omit local filters for remote sessions",
      let params =
        S.latest_session_lookup_params ~model_providers:(Some [])
          ~cwd_filter:None ~include_non_interactive:false
          ~scan_and_repair:false
      in
      params.S.model_providers = Some [] && params.S.cwd_filter = None );
    ( "latest session lookup params can include non interactive sources",
      (S.latest_session_lookup_params ~model_providers:(Some [])
         ~cwd_filter:None ~include_non_interactive:true
         ~scan_and_repair:false)
        .S.source_kinds
      = [ "cli"; "vscode"; "exec"; "app-server" ] );
    ( "latest session lookup params keep explicit cwd filter for remote sessions",
      let params =
        S.latest_session_lookup_params ~model_providers:(Some [])
          ~cwd_filter:(Some "repo/on/server")
          ~include_non_interactive:false ~scan_and_repair:false
      in
      params.S.model_providers = Some []
      && params.S.cwd_filter = Some "repo/on/server" );
    ( "latest session cwd filter respects scope options",
      S.latest_session_cwd_filter ~uses_remote_workspace:false
        ~remote_cwd_override:None ~config_cwd:"/config"
        ~show_all:false
      = Some "/config"
      && S.latest_session_cwd_filter ~uses_remote_workspace:false
           ~remote_cwd_override:None ~config_cwd:"/config"
           ~show_all:true
         = None
      && S.latest_session_cwd_filter ~uses_remote_workspace:true
           ~remote_cwd_override:(Some "repo/on/server")
           ~config_cwd:"/config" ~show_all:false
         = Some "repo/on/server" );
    ( "fork last filters latest session by cwd unless show all",
      let entries =
        [ { S.entry_thread_id = "project"; entry_cwd = "/project";
            entry_updated = 1; in_state_db = true };
          { S.entry_thread_id = "linked";
            entry_cwd = "/linked-project"; entry_updated = 2;
            in_state_db = true };
          { S.entry_thread_id = "other"; entry_cwd = "/other";
            entry_updated = 3; in_state_db = true } ]
      in
      S.lookup_latest_session ~entries ~cwd_filter:(Some "/project")
      = Some "project"
      && S.lookup_latest_session ~entries ~cwd_filter:None
         = Some "other" );
    ( "latest session lookup falls back for rollout missing from state db",
      S.lookup_latest_session
        ~entries:
          [ { S.entry_thread_id = "legacy"; entry_cwd = "/project";
              entry_updated = 1; in_state_db = false } ]
        ~cwd_filter:(Some "/project")
      = Some "legacy" );
    ( "config cwd for app server target omits cwd for remote sessions",
      S.config_cwd_for_target
        ~cwd:(Some "/definitely/not/local/to/this/test")
        ~target:(S.Target_remote "codex.sock")
        ~default_env_remote:false
        ~canonicalize:(fun p -> Some p)
      = Ok None );
    ( "config cwd for app server target canonicalizes embedded cli cwd",
      S.config_cwd_for_target ~cwd:(Some "/tmp/../tmp/project")
        ~target:S.Target_embedded ~default_env_remote:false
        ~canonicalize:(fun _ -> Some "/tmp/project")
      = Ok (Some "/tmp/project") );
    ( "config cwd for app server target canonicalizes local daemon cli cwd",
      S.config_cwd_for_target ~cwd:(Some "/tmp/../tmp/project")
        ~target:
          (S.Target_local_daemon
             { allow_fallback = true; socket = "codex.sock" })
        ~default_env_remote:false
        ~canonicalize:(fun _ -> Some "/tmp/project")
      = Ok (Some "/tmp/project") );
    ( "config cwd for app server target errors for missing embedded cli cwd",
      S.config_cwd_for_target ~cwd:(Some "/tmp/missing")
        ~target:S.Target_embedded ~default_env_remote:false
        ~canonicalize:(fun _ -> None)
      = Error "not-found" );
    ( "config cwd for app server target omits cwd for remote exec server",
      let remote_cwd = "/definitely/not/local/to/this/test" in
      S.backend_preference_local_cwd ~config_cwd:remote_cwd
        ~target:S.Target_embedded ~default_env_remote:true
        ~current_dir:(Some "/current")
      = Some "/current"
      && S.backend_preference_local_cwd ~config_cwd:remote_cwd
           ~target:S.Target_embedded ~default_env_remote:false
           ~current_dir:(Some "/current")
         = Some remote_cwd
      && S.config_cwd_for_target ~cwd:(Some remote_cwd)
           ~target:S.Target_embedded ~default_env_remote:true
           ~canonicalize:(fun p -> Some p)
         = Ok None
      && not (S.has_only_local_environments ~default_env_remote:true)
      && S.has_only_local_environments ~default_env_remote:false
      && S.uses_remote_workspace_or_environment
           ~target:S.Target_embedded ~default_env_remote:true
      && S.uses_remote_workspace_or_environment
           ~target:
             (S.Target_local_daemon
                { allow_fallback = true; socket = "codex.sock" })
           ~default_env_remote:true );
    ( "embedded app server supports thread start rpc",
      S.embedded_thread_start_id ~ephemeral:true <> "" );
    ( "resume picker loads complete paginated and legacy transcripts",
      let messages =
        List.init 101 (fun i -> "message " ^ string_of_int i)
      in
      List.length
        (S.transcript_cells ~messages ~hidden_reasoning:0)
      > 100
      && List.length
           (S.transcript_cells ~messages ~hidden_reasoning:125)
         > 100 );
    ( "embedded app server start failure is returned",
      S.contains (S.embedded_start_failure "boom")
        "failed to start embedded app server" );
    ( "embedded state db failure is typed for cli recovery",
      let path, detail =
        S.state_db_failure ~path:"/blocked/child/state.db"
          ~detail:"boom"
      in
      path = "/blocked/child/state.db"
      && S.contains detail "failed to initialize state runtime" );
    ( "embedded start rebuilds a corrupt logs database",
      S.rebuild_corrupt_logs_db
        ~contents:"not a sqlite database"
        ~is_sqlite:(fun s -> S.starts_with s "SQLite format 3")
      = (`Rebuilt, Some "not a sqlite database") );
    ( "config rebuild changes trust defaults with cwd",
      S.approval_policy_for_trust ~trusted:true = "on-request"
      && S.approval_policy_for_trust ~trusted:false
         = "unless-trusted" );
    ( "theme warning uses final config",
      S.theme_warning ~final_theme:None ~known_themes:[ "dark" ]
      = None
      &&
      match
        S.theme_warning ~final_theme:(Some "bogus-theme")
          ~known_themes:[ "dark" ]
      with
      | Some warning -> S.contains warning "bogus-theme"
      | None -> false );
  ]
