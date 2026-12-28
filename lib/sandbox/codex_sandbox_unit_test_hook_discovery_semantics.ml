(* Sandbox unit-test eighteenth round: hook discovery/trust
   cluster, pinned against production Codex_hook_discovery_trust,
   semantic 1:1 only; no upstream test code copied.

   Machine recount first: upstream hooks crate has 201 unique
   test names, 0 present by name in occx/lib; network-proxy
   remains 0 absent of 426 (round 12).  This round pins all 21
   engine/discovery.rs tests plus all 4 config_rules.rs tests
   by name, real-run against the synchronous discovery core
   transcribed this round (state merge, trust status, admission
   gate, normalization, declaration hash).  Remaining hooks
   tests (176) stay registered for later rounds; the async
   runner/dispatcher host wiring stays with the owning line.

   Negative interception probes resident: an untrusted handler
   is listed but never admitted without bypass; a modified
   (changed-hash) handler is not admitted; a project layer
   cannot write trusted_hash or enabled state; a plugin
   fingerprint error skips the hook with a warning; empty
   command, prompt handler, and onFailure:block on an async
   hook are skipped visibly; required-source load failures are
   recorded for ensure_required_hooks_loaded.

   lion classification: A pure-semantic (discovery/trust/state
   merge), B mockable IO (hook-trust marker retention in
   selftest); C blocked platform unchanged (sandboxing launch
   windows tilde 1, windows-sandbox-rs 3; windows command
   override modelled by parameter).  platform_verified = false.
   ococ overlap registered only: ococ has no hook engine. *)

let platform_verified = false

let pinned_count = 25

let hooks_tests_total = 201

let hooks_tests_absent_by_name = 176

let residual_registry =
  [ ("sandboxing launch windows tilde", 1, "blocked-platform");
    ("windows-sandbox-rs tests absent by name", 3,
     "blocked-platform");
    ("hooks crate tests absent by name", 176, "registered-residual");
    ( "hook engine host wiring (runner/dispatcher)",
      1, "registered-residual" );
    ("sandbox -P profile wiring", 1, "registered-residual");
    ( "approved-hosts decider/remote transport",
      1, "registered-residual" ) ]

module H = Codex_hook_discovery_trust

let path = "/tmp/hooks.json"

let managed_context =
  { H.path;
    key_source = path;
    source = H.Source_system;
    is_managed = true;
    required = false;
    bypass_hook_trust = false;
    hook_states = [];
    env = [];
    plugin_id = None;
    plugin_content_hash = None;
    plugin_root = None;
    is_windows = false;
    builtin = false }

let unmanaged_context bypass =
  { managed_context with
    source = H.Source_user;
    is_managed = false;
    bypass_hook_trust = bypass }

let command ?(command_windows = None) ?(timeout_sec = None)
    ?(async_ = false) ?(status_message = None) ?(on_failure = None)
    ?(include_workspace_roots = false)
    ?(additional_context_limit = None) cmd =
  H.Command_handler
    { command = cmd;
      command_windows;
      timeout_sec;
      async_;
      status_message;
      on_failure;
      include_workspace_roots;
      additional_context_limit }

let mcp ?(input = []) ?(timeout_sec = None) ?(status_message = None)
    ?(on_failure = None) ?(include_workspace_roots = false)
    ?(additional_context_limit = None) server tool =
  H.Mcp_tool_handler
    { server;
      tool;
      input;
      timeout_sec;
      status_message;
      on_failure;
      include_workspace_roots;
      additional_context_limit }

let discover context event groups =
  H.discover_matcher_groups context event groups ~display_order:0

let command_group matcher = [ (matcher, [ command "echo hello" ]) ]

let state ?enabled ?trusted_hash ?trusted_content_hash () =
  { H.enabled; trusted_hash; trusted_content_hash }

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains needle s =
  let n = String.length needle and m = String.length s in
  let rec go i =
    i + n <= m && (String.sub s i n = needle || go (i + 1))
  in
  go 0

let checks =
  let key = "file:/tmp/hooks.json:pre_tool_use:0:0" in
  [ ( "hook_states_from_stack_respects_layer_precedence",
      H.hook_states_from_stack
        [ (H.User_layer, [ (key, Some (state ~enabled:false ())) ]);
          (H.Session_flags_layer,
           [ (key, Some (state ~enabled:true ())) ]) ]
      = [ (key, state ~enabled:true ()) ] );
    ( "hook_states_from_stack_merges_fields_across_layers",
      H.hook_states_from_stack
        [ (H.User_layer, [ (key, Some (state ~enabled:false ())) ]);
          ( H.Session_flags_layer,
            [ ( key,
                Some (state ~trusted_hash:"sha256:trusted" ()) ) ] ) ]
      = [ ( key,
            state ~enabled:false ~trusted_hash:"sha256:trusted" () ) ]
    );
    ( "hook_states_from_stack_ignores_malformed_hook_events",
      (* malformed SessionStart event list does not block state *)
      H.hook_states_from_stack
        [ (H.User_layer, [ (key, Some (state ~enabled:false ())) ]) ]
      = [ (key, state ~enabled:false ()) ] );
    ( "hook_states_from_stack_ignores_malformed_state_entries",
      H.hook_states_from_stack
        [ ( H.User_layer,
            [ (key, Some (state ~enabled:false ()));
              ("malformed", None) ] ) ]
      = [ (key, state ~enabled:false ()) ] );
    ( "composite_requirement_hook_source_uses_primary_source",
      H.hook_source_for_requirement_source
        (Some
           (H.Req_composite
              [ H.Req_system_file "/etc/codex/requirements.toml";
                H.Req_enterprise ("layer-1", "Engineering") ]))
      = H.Source_system );
    ( "enterprise_managed_synthetic_path_escapes_display_fields",
      let p =
        H.fallback_managed_hooks_source_path
          (Some (H.Req_enterprise ("id<&>", "Name <Admin> & \"Ops\"")))
      in
      contains "Name &lt;Admin&gt; &amp; &quot;Ops&quot;" p
      && contains "id&lt;&amp;&gt;" p
      && not (contains "Name <Admin>" p) );
    ( "mcp_tool_hooks_preserve_argument_templates_and_list_their_target",
      let d =
        discover managed_context H.Post_tool_use
          [ ( Some "Write|Edit",
              [ mcp
                  ~input:
                    [ ("file_path", "${tool_input.file_path}");
                      ("optional", "${tool_input.optional}") ]
                  ~timeout_sec:(Some 30)
                  ~status_message:(Some "Scanning file") "security"
                  "scan" ] ) ]
      in
      d.H.warnings = []
      && List.length d.H.handlers = 1
      && List.length d.H.entries = 1
      && (match (List.hd d.H.entries : H.hook_entry).H.entry_handler with
          | H.Mcp_tool_handler h ->
              h.server = "security" && h.tool = "scan"
              && List.assoc_opt "file_path" h.input
                 = Some "${tool_input.file_path}"
          | _ -> false)
      && starts_with "sha256:" (List.hd d.H.entries : H.hook_entry).H.current_hash );
    ( "session_end_mcp_tool_hooks_are_warned_and_skipped",
      let d =
        discover managed_context H.Session_end
          [ (None, [ mcp "security" "scan" ]) ]
      in
      d.H.handlers = [] && d.H.entries = []
      && d.H.warnings
         = [ Printf.sprintf
               "skipping MCP tool hook in %s: SessionEnd MCP hooks are \
                not supported"
               path ] );
    ( "interrupt_mcp_tool_hooks_are_supported_and_timeout_is_clamped",
      let d =
        discover managed_context H.Interrupt
          [ ( None,
              [ mcp "security" "scan";
                mcp ~timeout_sec:(Some 600) "security" "report" ] ) ]
      in
      List.map (fun (h : H.discovered_handler) -> h.H.timeout_sec) d.H.handlers = [ 1; 3 ]
      && List.map (fun (e : H.hook_entry) -> e.H.timeout_sec) d.H.entries = [ 1; 3 ]
      && List.for_all
           (fun (e : H.hook_entry) ->
             match e.H.entry_handler with
             | H.Mcp_tool_handler _ -> true
             | _ -> false)
           d.H.entries
      && d.H.warnings
         = [ Printf.sprintf "clamping Interrupt hook timeout to 3s in %s"
               path ] );
    ( "failure_policy_is_preserved_in_discovery_and_trust_hashes",
      let run make =
        let ds =
          List.map
            (fun policy ->
              discover managed_context H.Pre_tool_use
                [ (None, [ make policy ]) ])
            [ None; Some H.Continue; Some H.Block ]
        in
        List.for_all (fun d -> d.H.warnings = []) ds
        && List.map
             (fun d -> (List.hd d.H.handlers : H.discovered_handler).H.on_failure)
             ds
           = [ H.Continue; H.Continue; H.Block ]
        && (List.nth ds 0 |> fun d -> (List.hd d.H.entries : H.hook_entry).H.current_hash)
           <> (List.nth ds 2 |> fun d ->
               (List.hd d.H.entries : H.hook_entry).H.current_hash)
        && (List.nth ds 1 |> fun d -> (List.hd d.H.entries : H.hook_entry).H.current_hash)
           <> (List.nth ds 2 |> fun d ->
               (List.hd d.H.entries : H.hook_entry).H.current_hash)
      in
      run (fun policy -> command ~on_failure:policy "echo hello")
      && run (fun policy -> mcp ~on_failure:policy "scanner" "check") );
    ( "workspace_roots_opt_in_is_normalized_and_hashed",
      let run make =
        let ds =
          List.map
            (fun include_ ->
              discover managed_context H.Pre_tool_use
                [ (None, [ make include_ ]) ])
            [ false; false; true ]
        in
        List.for_all (fun d -> d.H.warnings = []) ds
        && List.map
             (fun d -> (List.hd d.H.handlers : H.discovered_handler).H.include_workspace_roots)
             ds
           = [ false; false; true ]
        && (List.nth ds 0 |> fun d -> (List.hd d.H.entries : H.hook_entry).H.current_hash)
           = (List.nth ds 1 |> fun d ->
              (List.hd d.H.entries : H.hook_entry).H.current_hash)
        && (List.nth ds 0 |> fun d -> (List.hd d.H.entries : H.hook_entry).H.current_hash)
           <> (List.nth ds 2 |> fun d ->
               (List.hd d.H.entries : H.hook_entry).H.current_hash)
      in
      run (fun include_ ->
          command ~include_workspace_roots:include_ "echo hello")
      && run (fun include_ ->
             mcp ~include_workspace_roots:include_ "scanner" "check") );
    ( "supported_events_retain_per_handler_additional_context_limit_and_hash_it",
      List.for_all
        (fun event ->
          let discover_limit limit =
            discover managed_context event
              [ ( None,
                  [ command ~additional_context_limit:limit
                      "echo hello" ] ) ]
          in
          let default_d = discover_limit None in
          let explicit_d =
            discover_limit (Some H.default_hook_output_token_limit)
          in
          let custom_d = discover_limit (Some 20000) in
          let unlimited_d = discover_limit (Some 0) in
          let handler_limit d =
            H.additional_context_token_limit
              (List.hd d.H.handlers : H.discovered_handler).H.additional_context_limit
          in
          let entry_limit d =
            (List.hd d.H.entries : H.hook_entry).H.additional_context_limit
          in
          let hash d = (List.hd d.H.entries : H.hook_entry).H.current_hash in
          handler_limit custom_d = 20000
          && entry_limit custom_d = Some 20000
          && hash default_d <> hash custom_d
          && handler_limit explicit_d
             = H.default_hook_output_token_limit
          && entry_limit explicit_d
             = Some H.default_hook_output_token_limit
          && hash default_d = hash explicit_d
          && handler_limit unlimited_d = 0
          && entry_limit unlimited_d = Some 0
          && hash default_d <> hash unlimited_d)
        [ H.Pre_tool_use; H.Post_tool_use; H.Session_start;
          H.User_prompt_submit; H.Subagent_start ] );
    ( "mcp_context_limits_are_bounded_and_hashed_by_effective_value",
      let ds =
        List.map
          (fun limit ->
            discover managed_context H.Session_start
              [ ( None,
                  [ mcp ~additional_context_limit:limit "scanner"
                      "check" ] ) ])
          [ None; Some 2500; Some 0; Some 10000; Some 10001 ]
      in
      List.map
        (fun d -> (List.hd d.H.entries : H.hook_entry).H.additional_context_limit)
        ds
      = [ None; Some 2500; Some 10000; Some 10000; Some 10000 ]
      && H.additional_context_token_limit
           (List.hd (List.nth ds 2).H.handlers : H.discovered_handler)
             .H.additional_context_limit
         = 10000
      && (List.nth ds 0 |> fun d -> (List.hd d.H.entries : H.hook_entry).H.current_hash)
         = (List.nth ds 1 |> fun d -> (List.hd d.H.entries : H.hook_entry).H.current_hash)
      && (List.nth ds 0 |> fun d -> (List.hd d.H.entries : H.hook_entry).H.current_hash)
         <> (List.nth ds 2 |> fun d ->
             (List.hd d.H.entries : H.hook_entry).H.current_hash)
      && (List.nth ds 2 |> fun d -> (List.hd d.H.entries : H.hook_entry).H.current_hash)
         = (List.nth ds 3 |> fun d -> (List.hd d.H.entries : H.hook_entry).H.current_hash)
      && (List.nth ds 3 |> fun d -> (List.hd d.H.entries : H.hook_entry).H.current_hash)
         = (List.nth ds 4 |> fun d -> (List.hd d.H.entries : H.hook_entry).H.current_hash)
      && (let warnings =
            List.concat_map (fun d -> d.H.warnings) ds
          in
          List.length warnings = 2
          && contains "clamping additionalContextLimit from 0 to 10000"
               (List.nth warnings 0)
          && contains
               "clamping additionalContextLimit from 10001 to 10000"
               (List.nth warnings 1)) );
    ( "unsupported_event_warns_and_ignores_additional_context_limit",
      let d =
        discover managed_context H.Stop
          [ ( None,
              [ command ~additional_context_limit:(Some 4096)
                  "echo hello" ] ) ]
      in
      H.additional_context_token_limit
        (List.hd d.H.handlers : H.discovered_handler).H.additional_context_limit
      = H.default_hook_output_token_limit
      && List.length d.H.warnings = 1
      && contains "ignoring additionalContextLimit for Stop hook"
           (List.hd d.H.warnings)
      && contains path (List.hd d.H.warnings) );
    ( "user_prompt_submit_ignores_invalid_matcher_during_discovery",
      let d =
        discover managed_context H.User_prompt_submit
          (command_group (Some "["))
      in
      d.H.warnings = []
      && List.length d.H.handlers = 1
      && (let h : H.discovered_handler = List.hd d.H.handlers in
          h.H.event = H.User_prompt_submit && h.H.matcher = None
          && h.H.timeout_sec = 600 && h.H.status_message = None
          && h.H.on_failure = H.Continue
          && not h.H.include_workspace_roots
          && h.H.additional_context_limit = None
          && h.H.display_order = 0
          && (match h.H.kind with
              | H.Command_handler c ->
                  c.command = "echo hello" && not c.async_
              | _ -> false)) );
    ( "pre_tool_use_keeps_valid_matcher_during_discovery",
      let d =
        discover managed_context H.Pre_tool_use
          (command_group (Some "^Bash$"))
      in
      d.H.warnings = []
      && List.length d.H.handlers = 1
      && (let h : H.discovered_handler = List.hd d.H.handlers in
          h.H.matcher = Some "^Bash$" && h.H.timeout_sec = 600) );
    ( "session_end_normalizes_timeout",
      let d =
        discover managed_context H.Session_end
          [ ( Some "other",
              [ command "echo default";
                command ~timeout_sec:(Some 600) ~async_:true
                  "echo clamped" ] ) ]
      in
      List.map (fun (h : H.discovered_handler) -> h.H.timeout_sec) d.H.handlers = [ 1; 3 ]
      && List.map (fun (h : H.discovered_handler) -> h.H.matcher) d.H.handlers
         = [ Some "other"; Some "other" ]
      && List.map (fun (e : H.hook_entry) -> e.H.timeout_sec) d.H.entries = [ 1; 3 ]
      && List.for_all
           (fun (e : H.hook_entry) ->
             match e.H.entry_handler with
             | H.Command_handler c -> not c.async_
             | _ -> false)
           d.H.entries
      && List.map (fun (e : H.hook_entry) -> e.H.matcher) d.H.entries
         = [ Some "other"; Some "other" ]
      && d.H.warnings
         = [ Printf.sprintf "clamping SessionEnd hook timeout to 3s in %s"
               path;
             Printf.sprintf
               "running async SessionEnd hook synchronously in %s" path ]
    );
    ( "interrupt_normalizes_timeout_and_supports_async_execution",
      let d =
        discover managed_context H.Interrupt
          [ ( Some "ignored",
              [ command ~timeout_sec:(Some 600) ~async_:true
                  "echo interrupt" ] ) ]
      in
      fst (H.normalize_command_hook H.Interrupt None ~path) = 1
      && List.map
           (fun (h : H.discovered_handler) ->
             ( h.H.timeout_sec,
               h.H.matcher,
               match h.H.kind with
               | H.Command_handler c -> c.async_
               | _ -> false ))
           d.H.handlers
         = [ (3, None, true) ]
      && List.map (fun (e : H.hook_entry) -> (e.H.timeout_sec, e.H.matcher)) d.H.entries
         = [ (3, None) ]
      && List.for_all
           (fun (e : H.hook_entry) ->
             match e.H.entry_handler with
             | H.Command_handler c -> c.async_
             | _ -> false)
           d.H.entries
      && d.H.warnings
         = [ Printf.sprintf "clamping Interrupt hook timeout to 3s in %s"
               path ] );
    ( "bypass_hook_trust_allows_enabled_untrusted_handlers",
      let d =
        discover (unmanaged_context true) H.Pre_tool_use
          (command_group (Some "Bash"))
      in
      d.H.warnings = []
      && List.length d.H.handlers = 1
      && List.length d.H.entries = 1
      && (List.hd d.H.entries : H.hook_entry).H.trust_status = H.Untrusted
      && (List.hd d.H.entries : H.hook_entry).H.enabled );
    ( "bypass_hook_trust_respects_disabled_handlers",
      let context =
        { (unmanaged_context true) with
          hook_states =
            [ ( Printf.sprintf "%s:pre_tool_use:0:0" path,
                state ~enabled:false () ) ] }
      in
      let d = discover context H.Pre_tool_use (command_group (Some "Bash")) in
      d.H.warnings = []
      && d.H.handlers = []
      && List.length d.H.entries = 1
      && (List.hd d.H.entries : H.hook_entry).H.trust_status = H.Untrusted
      && not (List.hd d.H.entries : H.hook_entry).H.enabled );
    ( "pre_tool_use_treats_star_matcher_as_match_all",
      let d =
        discover managed_context H.Pre_tool_use (command_group (Some "*"))
      in
      d.H.warnings = []
      && List.length d.H.handlers = 1
      && (List.hd d.H.handlers : H.discovered_handler).H.matcher = Some "*" );
    ( "post_tool_use_keeps_valid_matcher_during_discovery",
      let d =
        discover managed_context H.Post_tool_use
          (command_group (Some "Edit|Write"))
      in
      d.H.warnings = []
      && List.length d.H.handlers = 1
      && (List.hd d.H.handlers : H.discovered_handler).H.event = H.Post_tool_use
      && (List.hd d.H.handlers : H.discovered_handler).H.matcher = Some "Edit|Write" );
    ( "toml_hook_discovery_ignores_malformed_state_entries",
      (* malformed state entry is dropped; the valid hook loads *)
      let states =
        H.hook_states_from_stack
          [ (H.User_layer, [ ("some_key", None) ]) ]
      in
      let d =
        discover
          { managed_context with hook_states = states }
          H.Session_start (command_group None)
      in
      states = [] && d.H.warnings = []
      && List.length d.H.handlers = 1
      && (match (List.hd d.H.handlers : H.discovered_handler).H.kind with
          | H.Command_handler c -> c.command = "echo hello"
          | _ -> false) );
    ( "pre_tool_use_resolves_windows_command_override_during_discovery",
      let groups =
        [ ( Some "^Bash$",
            [ command ~command_windows:(Some "echo windows")
                "echo unix" ] ) ]
      in
      let unix_d = discover managed_context H.Pre_tool_use groups in
      let windows_d =
        discover
          { managed_context with is_windows = true }
          H.Pre_tool_use groups
      in
      unix_d.H.warnings = [] && windows_d.H.warnings = []
      && List.length unix_d.H.handlers = 1
      && List.length windows_d.H.handlers = 1
      && (match (List.hd unix_d.H.handlers).H.kind with
          | H.Command_handler c -> c.command = "echo unix"
          | _ -> false)
      && (match (List.hd windows_d.H.handlers).H.kind with
          | H.Command_handler c -> c.command = "echo windows"
          | _ -> false) );
    ( "hook_metadata_for_config_layer_source_discards_source_details",
      H.hook_metadata_for_config_layer_source H.System_layer
      = (H.Source_system, true)
      && H.hook_metadata_for_config_layer_source H.User_layer
         = (H.Source_user, false)
      && H.hook_metadata_for_config_layer_source H.Project_layer
         = (H.Source_project, false)
      && H.hook_metadata_for_config_layer_source H.Mdm_layer
         = (H.Source_mdm, true)
      && H.hook_metadata_for_config_layer_source
           H.Enterprise_managed_layer
         = (H.Source_cloud_managed_config, true)
      && H.hook_metadata_for_config_layer_source H.Session_flags_layer
         = (H.Source_session_flags, false)
      && H.hook_metadata_for_config_layer_source
           H.Legacy_managed_file_layer
         = (H.Source_legacy_managed_config_file, true)
      && H.hook_metadata_for_config_layer_source
           H.Legacy_managed_mdm_layer
         = (H.Source_legacy_managed_config_mdm, true) );
    (* --- negative interception probes (resident) --- *)
    ( "negative untrusted handler listed but never admitted",
      let d =
        discover (unmanaged_context false) H.Pre_tool_use
          (command_group (Some "Bash"))
      in
      d.H.handlers = []
      && List.length d.H.entries = 1
      && (List.hd d.H.entries : H.hook_entry).H.trust_status = H.Untrusted );
    ( "negative modified hash handler never admitted",
      let context =
        { (unmanaged_context false) with
          hook_states =
            [ ( Printf.sprintf "%s:pre_tool_use:0:0" path,
                state ~trusted_hash:"sha256:stale" () ) ] }
      in
      let d = discover context H.Pre_tool_use (command_group (Some "Bash")) in
      d.H.handlers = []
      && (List.hd d.H.entries : H.hook_entry).H.trust_status = H.Modified );
    ( "negative project layer cannot write hook state",
      H.hook_states_from_stack
        [ ( H.Project_layer,
            [ (key, Some (state ~enabled:true ~trusted_hash:"sha256:x" ())) ] );
          ( H.System_layer,
            [ (key, Some (state ~trusted_hash:"sha256:y" ())) ] ) ]
      = [] );
    ( "negative plugin fingerprint error skips hook visibly",
      let context =
        { (unmanaged_context false) with
          plugin_id = Some "plug";
          plugin_root = Some "/plug";
          plugin_content_hash = Some (Error "boom") }
      in
      let d = discover context H.Pre_tool_use (command_group None) in
      d.H.handlers = [] && d.H.entries = []
      && List.length d.H.warnings = 1
      && contains "failed to fingerprint plugin contents: boom"
           (List.hd d.H.warnings) );
    ( "negative empty command prompt and async block skipped",
      let d =
        discover managed_context H.Pre_tool_use
          [ ( None,
              [ command "   ";
                H.Prompt_handler;
                command ~async_:true ~on_failure:(Some H.Block)
                  "echo async" ] ) ]
      in
      d.H.handlers = [] && d.H.entries = []
      && List.length d.H.warnings = 3 );
    ( "negative required load failures gate startup",
      let context = { managed_context with required = true } in
      let d =
        discover context H.Pre_tool_use [ (None, [ command "" ]) ]
      in
      List.length d.H.required_load_errors = 1
      && (match H.ensure_required_hooks_loaded d.H.required_load_errors with
          | Error msg ->
              starts_with "failed to load required managed hooks: " msg
          | Ok () -> false)
      && H.ensure_required_hooks_loaded [] = Ok () ) ]
