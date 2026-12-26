(* Protocol unit-test surface round 11 (2026-12-27, protocol
   line): strict-serde / absent-wire probing of the remaining
   zero-upstream-test protocol-crate production files not
   already absent-wire probed: environment.rs, hooks.rs,
   mcp_approval_meta.rs, permissions/windows_glob.rs, plus
   budget_units.rs depth (its basic pins live in the
   network-policy absent-wire probes).  No upstream cases are
   transcribed (these files have none), so the 399 denominator
   is unchanged; every pin is the upstream serde derive /
   production semantics read directly from those files,
   semantic 1:1, no assertion weakened to pass.
   Lion four-way: pure semantics 25 checks; mock IO 0;
   blocked 0 in this surface (the single blocked case stays
   the round-2 macOS intersection case); implementation
   detail 0.
   Fail-open surfaces: a forged hook handler must never
   fabricate or clear a blocking onFailure policy, a timeout
   or a command; MCP hook input that cannot be represented
   in TOML (nulls, u64 above i64) must never enter trust
   hashing; a forged environment plugin entry must never
   enable an installation the owner rejected or flip the
   _default; unresolved owner authority (Pending/Failed)
   must never read as Full Access; a budget charge must
   never lower posted spending or swallow small charges
   after a large one.  Deviations are fixed in production
   bodies, never in these pins. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Cfg = Codex_config_types
module Models = Codex_models
module Items = Codex_items
module Aux = Codex_protocol_auxiliary_types
module Meta = Codex_protocol_config_mcp_policy_surface
module Enf = Codex_permissions_enforcement

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

(* ---------- hooks.rs ---------- *)

let handler j = Proto.hook_handler_config_of_json_result j

let checks_hooks =
  [
    ( "hook_command_defaults_and_alias",
      (match
         handler
           (parse {|{"type":"command","command":"echo hi"}|})
       with
       | Ok
           (Proto.Hook_handler_command
              {
                command = "echo hi";
                command_windows = None;
                timeout_sec = None;
                async_ = false;
                status_message = None;
                on_failure = None;
                include_workspace_roots = false;
                additional_context_limit = None;
              }) ->
           true
       | _ -> false)
      && (match
            handler
              (parse
                 {|{"type":"command","command":"a","command_windows":"b","timeout":5,"async":true,"statusMessage":"s","onFailure":"block","includeWorkspaceRoots":true,"additionalContextLimit":0}|})
          with
          | Ok
              (Proto.Hook_handler_command
                 {
                   command_windows = Some "b";
                   timeout_sec = Some 5L;
                   async_ = true;
                   on_failure = Some Proto.Hook_on_failure_block;
                   include_workspace_roots = true;
                   additional_context_limit = Some 0L;
                   _;
                 }) ->
              true
          | _ -> false) );
    ( "hook_command_forged_interiors_rejected",
      (* missing/wrong-typed command, duplicated command or
         timeout, alias+rename duplication, negative or
         fractional timeout, null async, unknown onFailure,
         wrong-typed flags: none may fabricate a handler *)
      List.for_all
        (fun s -> is_error (handler (parse s)))
        [
          {|{"type":"command"}|};
          {|{"type":"command","command":3}|};
          {|{"type":"command","command":"a","command":"b"}|};
          {|{"type":"command","command":"a","timeout":1,"timeout":2}|};
          {|{"type":"command","command":"a","commandWindows":"x","command_windows":"y"}|};
          {|{"type":"command","command":"a","timeout":-1}|};
          {|{"type":"command","command":"a","timeout":1.5}|};
          {|{"type":"command","command":"a","async":null}|};
          {|{"type":"command","command":"a","onFailure":"ignore"}|};
          {|{"type":"command","command":"a","onFailure":true}|};
          {|{"type":"command","command":"a","includeWorkspaceRoots":"yes"}|};
          {|{"type":"command","command":"a","additionalContextLimit":-5}|};
          {|{"type":"command","command":"a","statusMessage":7}|};
          {|{"command":"a"}|};
          {|{"type":"shell","command":"a"}|};
          {|{"type":3,"command":"a"}|};
          {|[]|};
          {|"command"|};
        ] );
    ( "hook_command_unknown_fields_ignored_and_null_options",
      (* no deny_unknown_fields upstream; Option fields accept
         explicit null; unknown duplicate keys are ignored *)
      (match
         handler
           (parse
              {|{"type":"command","command":"a","future":1,"future":2,"timeout":null,"commandWindows":null,"onFailure":null,"additionalContextLimit":null}|})
       with
       | Ok
           (Proto.Hook_handler_command
              {
                timeout_sec = None;
                command_windows = None;
                on_failure = None;
                additional_context_limit = None;
                _;
              }) ->
           true
       | _ -> false) );
    ( "hook_mcp_tool_defaults_and_input",
      (match
         handler (parse {|{"type":"mcp_tool","server":"s","tool":"t"}|})
       with
       | Ok
           (Proto.Hook_handler_mcp_tool
              { server = "s"; tool = "t"; input = []; _ }) ->
           true
       | _ -> false)
      && (match
            handler
              (parse
                 {|{"type":"mcp_tool","server":"s","tool":"t","input":{"a":1,"b":[true,"x",-2.5],"c":{"d":9223372036854775807}},"onFailure":"continue"}|})
          with
          | Ok
              (Proto.Hook_handler_mcp_tool
                 {
                   on_failure = Some Proto.Hook_on_failure_continue;
                   input;
                   _;
                 }) ->
              List.length input = 3
          | _ -> false) );
    ( "hook_mcp_tool_toml_unrepresentable_input_rejected",
      (* null anywhere, or a u64 above i64::MAX, can never be
         represented in TOML for trust hashing *)
      List.for_all
        (fun s -> is_error (handler (parse s)))
        [
          {|{"type":"mcp_tool","server":"s","tool":"t","input":{"a":null}}|};
          {|{"type":"mcp_tool","server":"s","tool":"t","input":{"a":[1,null]}}|};
          {|{"type":"mcp_tool","server":"s","tool":"t","input":{"a":{"b":null}}}|};
          {|{"type":"mcp_tool","server":"s","tool":"t","input":{"a":9223372036854775808}}|};
          {|{"type":"mcp_tool","server":"s","tool":"t","input":null}|};
          {|{"type":"mcp_tool","server":"s","tool":"t","input":[]}|};
          {|{"type":"mcp_tool","server":"s"}|};
          {|{"type":"mcp_tool","tool":"t"}|};
          {|{"type":"mcp_tool","server":"s","tool":"t","timeout":-1}|};
        ] );
    ( "hook_prompt_agent_unit_variants",
      handler (parse {|{"type":"prompt"}|}) = Ok Proto.Hook_handler_prompt
      && handler (parse {|{"type":"agent","future":true}|})
         = Ok Proto.Hook_handler_agent
      && J.to_string (Proto.hook_handler_config_to_json Proto.Hook_handler_prompt)
         = {|{"type":"prompt"}|}
      && J.to_string (Proto.hook_handler_config_to_json Proto.Hook_handler_agent)
         = {|{"type":"agent"}|} );
    ( "hook_handler_serialize_skip_rules",
      (* onFailure/includeWorkspaceRoots/additionalContextLimit
         skip when unset/false; commandWindows/timeout/
         statusMessage serialize as null *)
      J.to_string
        (Proto.hook_handler_config_to_json
           (Proto.Hook_handler_command
              {
                command = "a";
                command_windows = None;
                timeout_sec = None;
                async_ = false;
                status_message = None;
                on_failure = None;
                include_workspace_roots = false;
                additional_context_limit = None;
              }))
      = {|{"type":"command","command":"a","commandWindows":null,"timeout":null,"async":false,"statusMessage":null}|}
      && J.to_string
           (Proto.hook_handler_config_to_json
              (Proto.Hook_handler_mcp_tool
                 {
                   server = "s";
                   tool = "t";
                   input = [ ("k", J.Number "1") ];
                   timeout_sec = Some 3L;
                   status_message = Some "m";
                   on_failure = Some Proto.Hook_on_failure_block;
                   include_workspace_roots = true;
                   additional_context_limit = Some 10000L;
                 }))
         = {|{"type":"mcp_tool","server":"s","tool":"t","input":{"k":1},"timeout":3,"statusMessage":"m","onFailure":"block","includeWorkspaceRoots":true,"additionalContextLimit":10000}|} );
    ( "matcher_group_defaults_and_strictness",
      Proto.matcher_group_of_json_result (parse {|{}|})
      = Ok { Proto.matcher = None; hooks = [] }
      && Proto.matcher_group_of_json_result
           (parse {|{"matcher":null,"hooks":[]}|})
         = Ok { Proto.matcher = None; hooks = [] }
      && List.for_all
           (fun s ->
             is_error (Proto.matcher_group_of_json_result (parse s)))
           [
             {|{"hooks":null}|};
             {|{"matcher":3}|};
             {|{"matcher":"a","matcher":"b"}|};
             {|{"hooks":[{"type":"nope"}]}|};
             {|[]|};
           ]
      && J.to_string
           (Proto.matcher_group_to_json
              { Proto.matcher = None; hooks = [] })
         = {|{"matcher":null,"hooks":[]}|} );
    ( "hook_events_toml_renames_defaults_counts",
      (match
         Proto.hook_events_toml_of_json_result
           (parse
              {|{"PreToolUse":[{"hooks":[{"type":"command","command":"a"},{"type":"prompt"}]}],"Stop":[{"matcher":"x","hooks":[{"type":"agent"}]}],"FutureEvent":[]}|})
       with
       | Ok e ->
           Proto.hook_events_toml_handler_count e = 3
           && not (Proto.hook_events_toml_is_empty e)
           && List.length e.Proto.pre_tool_use = 1
           && List.length e.Proto.stop = 1
           && e.Proto.session_start = []
       | Error _ -> false)
      && (match Proto.hook_events_toml_of_json_result (parse {|{}|}) with
          | Ok e ->
              Proto.hook_events_toml_is_empty e
              && Proto.hook_events_toml_handler_count e = 0
          | Error _ -> false) );
    ( "hook_events_toml_forged_fields_rejected",
      (* snake_case spelling is an unknown field upstream and
         ignored; the renamed fields are strict *)
      is_ok
        (Proto.hook_events_toml_of_json_result
           (parse {|{"pre_tool_use":[]}|}))
      && List.for_all
           (fun s ->
             is_error (Proto.hook_events_toml_of_json_result (parse s)))
           [
             {|{"PreToolUse":null}|};
             {|{"PreToolUse":{}}|};
             {|{"Stop":[],"Stop":[]}|};
             {|[]|};
           ] );
    ( "hook_events_toml_serialize_all_fourteen",
      let s =
        J.to_string
          (Proto.hook_events_toml_to_json Proto.hook_events_toml_default)
      in
      s
      = {|{"PreModelRequest":[],"PostModelRequest":[],"PreToolUse":[],"PermissionRequest":[],"PostToolUse":[],"PreCompact":[],"PostCompact":[],"SessionStart":[],"SessionEnd":[],"UserPromptSubmit":[],"SubagentStart":[],"SubagentStop":[],"Stop":[],"Interrupt":[]}|}
      && Aux.hook_timing_target = "codex_hook_timing"
      && Proto.max_mcp_hook_context_tokens = 10_000 );
  ]

(* ---------- environment.rs ---------- *)

let plugins j = Proto.environment_plugins_config_of_json_result j

let checks_environment =
  [
    ( "env_plugins_flatten_default_and_entries",
      (match
         plugins
           (parse
              {|{"_default":{"enabled":false},"zeta":{"enabled":true},"alpha":{},"mid":{"enabled":null}}|})
       with
       | Ok cfg ->
           cfg.Proto.epg_default = Some { Proto.pdc_enabled = false }
           && cfg.Proto.epg_plugins
              = [
                  ("alpha", { Proto.epc_enabled = None });
                  ("mid", { Proto.epc_enabled = None });
                  ("zeta", { Proto.epc_enabled = Some true });
                ]
           && cfg.Proto.epg_invalid_plugin_ids = []
       | Error _ -> false)
      && (match plugins (parse {|{}|}) with
          | Ok cfg -> cfg = Proto.environment_plugins_config_default
          | Error _ -> false)
      && (match plugins (parse {|{"_default":null}|}) with
          | Ok cfg -> cfg.Proto.epg_default = None
          | Error _ -> false)
      && (match plugins (parse {|{"_default":{}}|}) with
          | Ok cfg ->
              cfg.Proto.epg_default = Some { Proto.pdc_enabled = true }
          | Error _ -> false) );
    ( "env_plugins_forged_entries_rejected",
      (* a forged entry must never enable an installation:
         deny_unknown_fields on the entry, wrong-typed
         enabled/_default, non-object entries all error *)
      List.for_all
        (fun s -> is_error (plugins (parse s)))
        [
          {|{"alpha":{"enabled":true,"extra":1}}|};
          {|{"alpha":{"enabled":"yes"}}|};
          {|{"alpha":true}|};
          {|{"alpha":null}|};
          {|{"_default":{"enabled":"yes"}}|};
          {|{"_default":true}|};
          {|[]|};
          {|"x"|};
        ] );
    ( "env_plugins_serialize_skip_invalid_and_none",
      J.to_string
        (Proto.environment_plugins_config_to_json
           {
             Proto.epg_default = Some { Proto.pdc_enabled = false };
             epg_plugins =
               [
                 ("zeta", { Proto.epc_enabled = Some true });
                 ("alpha", { Proto.epc_enabled = None });
               ];
             epg_invalid_plugin_ids = [ "rejected" ];
           })
      = {|{"_default":{"enabled":false},"alpha":{},"zeta":{"enabled":true}}|}
      && J.to_string
           (Proto.environment_plugins_config_to_json
              Proto.environment_plugins_config_default)
         = {|{}|} );
    ( "env_plugins_default_config_unknown_ignored",
      (* PluginsDefaultConfig: schemars deny_unknown_fields
         only; serde ignores unknown keys, enabled defaults
         true *)
      Proto.plugins_default_config_of_json_result
        (parse {|{"enabled":false,"future":1}|})
      = Ok { Proto.pdc_enabled = false }
      && Proto.plugins_default_config_of_json_result (parse {|{}|})
         = Ok Proto.plugins_default_config_default
      && is_error
           (Proto.plugins_default_config_of_json_result
              (parse {|{"enabled":null}|}))
      && is_error
           (Proto.plugins_default_config_of_json_result
              (parse {|{"enabled":true,"enabled":false}|})) );
    ( "has_full_access_matrix",
      let ready profile =
        Proto.Env_config_ready
          {
            Proto.ec_environment_hooks = Proto.hook_events_toml_default;
            ec_allow_login_shell = true;
            ec_workspace_roots = [];
            ec_permission_profile =
              Proto.permission_profile_snapshot_legacy profile;
            ec_shell_environment_policy =
              Proto.shell_environment_policy_default;
            ec_windows_sandbox_level = Proto.Windows_sandbox_disabled;
            ec_windows_sandbox_type = Items.Sandbox_none;
            ec_use_legacy_landlock = false;
            ec_exec_policy = None;
            ec_plugins = Proto.environment_plugins_config_default;
            ec_mcp_policy = None;
            ec_network_policy = None;
            ec_selected_capability_roots = [];
          }
      in
      let disabled = Models.Permission_disabled in
      let ext_profile =
        Models.Permission_external
          { network = Models.Network_enabled }
      in
      Proto.has_full_access Cfg.Never disabled []
      && not (Proto.has_full_access Cfg.Never ext_profile [])
      && not (Proto.has_full_access Cfg.On_request disabled [])
      && Proto.has_full_access Cfg.Never ext_profile
           [ ready disabled; ready disabled ]
      && not
           (Proto.has_full_access Cfg.Never disabled
              [ ready disabled; ready ext_profile ])
      && Proto.has_full_access Cfg.Never disabled
           [ Proto.Env_config_from_thread ]
      && not
           (Proto.has_full_access Cfg.Never ext_profile
              [ Proto.Env_config_from_thread ])
      && not
           (Proto.has_full_access Cfg.Never disabled
              [ Proto.Env_config_pending ])
      && not
           (Proto.has_full_access Cfg.Never disabled
              [ Proto.Env_config_failed "owner down" ])
      && not
           (Proto.has_full_access Cfg.Never disabled
              [ ready disabled; Proto.Env_config_pending ]) );
    ( "env_selection_sort_roots_and_workspace_identity",
      let uri p =
        match Codex_path_uri.path_uri_parse p with
        | Ok u -> u
        | Error _ -> failwith "uri"
      in
      let request id cwd =
        {
          Proto.ter_environment_id = id;
          ter_cwd = uri cwd;
          ter_workspace_roots = [ uri cwd ];
          ter_config = Proto.Env_config_from_thread;
        }
      in
      let root id env =
        {
          Proto.root_id = id;
          location =
            Proto.Capability_environment
              { environment_id = env; path = "file:///w" };
        }
      in
      let selections =
        Proto.turn_environment_selection_select_all
          [ request "b" "file:///b"; request "a" "file:///a";
            request "a" "file:///a2" ]
          [ root "r1" "a"; root "r2" "b"; root "r3" "a" ]
      in
      List.map (fun s -> s.Proto.tes_environment_id) selections
      = [ "a"; "a"; "b" ]
      (* stable sort: first a keeps its cwd *)
      && Codex_path_uri.path_uri_to_string
           (List.hd selections).Proto.tes_cwd
         = "file:///a"
      && List.map fst (List.hd selections).Proto.tes_selected_capability_roots
         = [ 0; 2 ]
      && List.map fst
           (List.nth selections 2).Proto.tes_selected_capability_roots
         = [ 1 ]
      && Proto.turn_environment_selection_has_same_workspace
           (List.hd selections)
           {
             (List.hd selections) with
             Proto.tes_config = Proto.Env_config_pending;
             tes_selected_capability_roots = [];
           }
      && not
           (Proto.turn_environment_selection_has_same_workspace
              (List.hd selections) (List.nth selections 1))
      && (Proto.turn_environment_selection_into_request
            (List.hd selections))
           .Proto.ter_environment_id
         = "a" );
  ]

(* ---------- mcp_approval_meta.rs ---------- *)

let checks_approval_meta =
  [
    ( "approval_meta_privileged_keys_exact_and_distinct",
      let keys =
        [
          Meta.approval_kind_key;
          Meta.conversation_grant_key;
          Meta.requires_user_input_key;
          Meta.request_type_key;
          Meta.strict_auto_review_key;
          Meta.sensitive_action_key;
          Meta.approvals_reviewer_key;
          Meta.persist_key;
          Meta.cancellation_reason_key;
          Meta.source_key;
          Meta.connector_id_key;
          Meta.connector_name_key;
          Meta.connector_description_key;
          Meta.tool_name_key;
          Meta.tool_annotations_key;
          Meta.tool_title_key;
          Meta.tool_description_key;
          Meta.tool_params_key;
          Meta.tool_params_display_key;
        ]
      in
      Meta.approval_kind_key = "codex_approval_kind"
      && Meta.approval_kind_mcp_tool_call = "mcp_tool_call"
      && Meta.approval_kind_browser_auth = "browser_auth"
      && Meta.approval_kind_tool_suggestion = "tool_suggestion"
      && Meta.request_type_approval_request = "approval_request"
      && Meta.persist_session = "session"
      && Meta.persist_always = "always"
      && Meta.source_connector = "connector"
      && List.length (List.sort_uniq String.compare keys)
         = List.length keys );
    ( "approval_cancellation_reason_strict_snake",
      List.map Meta.mcp_approval_cancellation_reason_to_string
        [
          Meta.Cancellation_user;
          Meta.Cancellation_interrupted;
          Meta.Cancellation_non_interactive;
        ]
      = [ "user"; "interrupted"; "non_interactive" ]
      && Meta.mcp_approval_cancellation_reason_of_string "user"
         = Ok Meta.Cancellation_user
      && List.for_all
           (fun s ->
             is_error (Meta.mcp_approval_cancellation_reason_of_string s))
           [ "User"; "nonInteractive"; "cancelled"; ""; " user" ] );
  ]

(* ---------- permissions/windows_glob.rs ---------- *)

let scan p d =
  let s = Enf.windows_deny_read_glob_scan p d in
  (s.Enf.wgs_root, s.Enf.wgs_pattern_suffix, s.Enf.wgs_max_depth)

let checks_windows_glob =
  [
    ( "windows_glob_scan_roots_and_suffixes",
      scan {|C:\Users\**\*.key|} None = ({|C:\Users|}, {|**\*.key|}, None)
      && scan {|C:\Users\**\*.key|} (Some 3)
         = ({|C:\Users|}, {|**\*.key|}, Some 3)
      && scan {|C:\**\*.key|} None = ({|C:\|}, {|**\*.key|}, None)
      && scan {|\\server\share\*.key|} None
         = ({|\\server\share|}, "*.key", Some 1)
      && scan {|*.key|} None = (".", "*.key", Some 1)
      && scan {|*.key|} (Some 0) = (".", "*.key", Some 0)
      && scan {|/a/b/c.txt|} None = ("/a/b", "c.txt", Some 1)
      && scan {|/a/*.txt|} (Some 9) = ("/a", "*.txt", Some 1) );
    ( "windows_glob_scan_depth_clamps",
      scan {|C:\a\b\c\*.txt|} None = ({|C:\a\b\c|}, "*.txt", Some 1)
      && scan {|a/b/**/c|} (Some 2) = ("a/b", "**/c", Some 2)
      && scan {|a/b/**/c|} None = ("a/b", "**/c", None)
      (* ** only counts as a whole component *)
      && scan {|a/b**/c|} None = ("a", "b**/c", Some 2)
      && scan {|a/[bc]/d|} None = ("a", "[bc]/d", Some 2)
      && scan {|a/b?/c|} (Some 1) = ("a", "b?/c", Some 1)
      && scan {|C:*.txt|} None = (".", {|C:*.txt|}, Some 1) );
  ]

(* ---------- budget_units.rs depth ---------- *)

let add sum units = Aux.budget_units_checked_add sum units

let checks_budget =
  [
    ( "budget_invalid_inputs_leave_sum_intact",
      let sum = { Aux.total = 10.0; remainder = 0.25 } in
      add sum (-1.0) = None
      && add sum Float.nan = None
      && add sum Float.infinity = None
      && add sum (-0.0) = Some sum
      && add sum 0.0 = Some sum
      && Aux.budget_units_total Aux.budget_units_sum_default = 0.0 );
    ( "budget_small_charges_not_swallowed",
      (* 1e16 + 1 rounds back to 1e16 in f64; the remainder
         must carry the lost units until they post *)
      let big =
        match add Aux.budget_units_sum_default 1e16 with
        | Some s -> s
        | None -> failwith "big"
      in
      let rec loop n s =
        if n = 0 then s
        else
          match add s 1.0 with
          | Some s' -> loop (n - 1) s'
          | None -> failwith "small"
      in
      let after = loop 4 big in
      Aux.budget_units_total after = 1e16 +. 4.0
      && Aux.budget_units_total (loop 1 big) = 1e16 );
    ( "budget_monotonic_and_overflow_halving",
      let near_max =
        match add Aux.budget_units_sum_default (Float.max_float /. 2.0) with
        | Some s -> s
        | None -> failwith "half"
      in
      (match add near_max (Float.max_float /. 2.0) with
       | Some s -> Aux.budget_units_total s = Float.max_float
       | None -> false)
      && add near_max Float.max_float = None
      && (match add near_max 1.0 with
          | Some s ->
              Aux.budget_units_total s >= Aux.budget_units_total near_max
          | None -> false) );
    ( "budget_exact_simple_sums",
      let total_of units =
        List.fold_left
          (fun acc u ->
            match add acc u with Some s -> s | None -> failwith "add")
          Aux.budget_units_sum_default units
        |> Aux.budget_units_total
      in
      total_of [ 0.5; 0.25; 0.125 ] = 0.875
      && total_of [ 1.5; 2.5 ] = 4.0
      && total_of [] = 0.0 );
  ]

let checks =
  checks_hooks @ checks_environment @ checks_approval_meta
  @ checks_windows_glob @ checks_budget

(* Zero upstream cases in these files: nothing transcribed
   into the 399 denominator, which stays unchanged. *)
let transcribed_case_count = 0
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: the gate re-exports the strict hook-handler decode
   so the cluster is reachable on the sub path, not only
   from the selfcheck. *)
let environment_hooks_depth_gate wire =
  Proto.hook_handler_config_of_json_result wire

let wiring_registry =
  [
    ("hook_handler_config_of_json_result", "main");
    ("hook_handler_config_to_json", "main");
    ("matcher_group_of_json_result", "main");
    ("hook_events_toml_of_json_result", "main");
    ("hook_events_toml_to_json", "main");
    ("environment_plugins_config_of_json_result", "main");
    ("environment_plugins_config_to_json", "main");
    ("plugins_default_config_of_json_result", "main");
    ("has_full_access", "main");
    ("turn_environment_selection_select_all", "main");
    ("mcp_approval_cancellation_reason_of_string", "main");
    ("windows_deny_read_glob_scan", "main");
    ("budget_units_checked_add", "main");
    ("environment_hooks_depth_gate", "sub");
  ]
