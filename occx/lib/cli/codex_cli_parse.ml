(* Public entry point of the occx CLI parsing layer (OCCX-010/011/015).

   Aligns with the existing skeleton command table in
   occx/lib/codex_cli.ml (same 28 commands, order, alias, hidden
   flags); the coordinator wires this parser into occx/bin.  Version
   string is supplied by the caller (occx/lib/codex_version.ml owns
   the baseline identity), so this library stays dependency-free. *)

module Clap = Codex_clap
module Spec = Codex_cli_spec
module Exec_events = Codex_exec_events
module Completion = Codex_completion
module Arg0 = Codex_arg0
module Exec_run_logic = Codex_exec_run_logic
module Doctor = Codex_doctor
module Subcommand_logic = Codex_cli_subcommand_logic
module Feedback_bundle = Codex_cli_feedback_bundle
module Bundle_update = Codex_cli_bundle_update
module Pipeline_drivers = Codex_cli_pipeline_drivers
module Daemon_helper_bodies = Codex_cli_daemon_helper_bodies
module Codec_hash_primitives = Codex_cli_codec_hash_primitives
module Tls_deflate_sandbox = Codex_cli_tls_deflate_sandbox
module Root_interpreter = Codex_cli_root_interpreter
module Executable_backend = Codex_cli_executable_backend
module Crypto_dispatch = Codex_cli_crypto_dispatch
module P521_miniz_platform = Codex_cli_p521_miniz_platform
module Executable_bodies_tls = Codex_cli_executable_bodies_tls
module Handoff_goldens_scan = Codex_cli_handoff_goldens_scan
module Snapshot_tests_handoff = Codex_cli_snapshot_tests_handoff
module Tests_manifests_env = Codex_cli_tests_manifests_env
module Adjacent_crates = Codex_cli_adjacent_crates
module Flattened_groups = Codex_cli_flattened_groups
module Dispatch = Codex_cli_dispatch
module Tui_options = Codex_cli_tui_options
module Utils_options = Codex_cli_utils_options
module Feature_toggle_keys = Codex_cli_feature_toggle_keys
module Adjacent_artifacts = Codex_cli_adjacent_artifacts
module Module_rename_registry = Codex_cli_module_rename_registry
module Scan_registry_artifacts = Codex_cli_scan_registry_artifacts
module Integration_test_bodies = Codex_cli_integration_test_cases
module Env_display_goldens = Codex_cli_env_display_goldens
module Root_wiring_plan = Codex_cli_root_wiring_plan
module Scan_registry_integration_bodies =
  Codex_cli_scan_registry_integration_cases
module Execpolicy_test_cases = Codex_cli_execpolicy_test_cases
module Execpolicy_policy = Codex_cli_execpolicy_policy
module Exec_server_standalone_tests =
  Codex_cli_exec_server_standalone_tests
module Adjacent_unit_test_cases = Codex_cli_adjacent_unit_test_cases
module Exec_server_unit_test_cases =
  Codex_cli_exec_server_unit_test_cases
module Scan_registry_adjacent_tests =
  Codex_cli_scan_registry_adjacent_tests
module Doctor_probe_plans = Codex_cli_doctor_probe_plans
module Exec_thread_resolution = Codex_cli_exec_thread_resolution
module Debug_sandbox_launch = Codex_cli_debug_sandbox_launch
module Remote_control_foreground =
  Codex_cli_remote_control_foreground
module Desktop_platform_security =
  Codex_cli_desktop_platform_security
module Exec_jsonl_collector = Codex_cli_exec_jsonl_collector
module Doctor_residual_checks = Codex_cli_doctor_residual_checks
module Debug_sandbox_config = Codex_cli_debug_sandbox_config
module Managed_network = Codex_cli_managed_network
module Doctor_windows_dev_drive = Codex_cli_doctor_windows_dev_drive
module Scan_registry_probe_bodies =
  Codex_cli_scan_registry_probe_bodies
module Residual_semantics = Codex_cli_residual_semantics
module Census_recheck = Codex_cli_census_recheck
module Scan_registry_census = Codex_cli_scan_registry_census
module Doctor_assembly = Codex_cli_doctor_assembly
module Effect_decisions = Codex_cli_effect_decisions
module Subcommand_driver = Codex_cli_subcommand_driver
module Websocket_tunnel_auth = Codex_cli_websocket_tunnel_auth
module Exec_server_auth_bodies = Codex_cli_exec_server_auth_bodies
module Unit_assertion_surface = Codex_cli_unit_assertion_surface
module Unit_assertions_main = Codex_cli_unit_assertions_main
module Unit_assertions_doctor = Codex_cli_unit_assertions_doctor
module Unit_assertions_exec = Codex_cli_unit_assertions_exec
module Unit_assertions_subcommands = Codex_cli_unit_assertions_subcommands
module Unit_assertion_registry = Codex_cli_unit_assertion_registry
module Unit_assertion_arm_recheck = Codex_cli_unit_assertion_arm_recheck
module Unit_assertion_outcome_ontology =
  Codex_cli_unit_assertion_outcome_ontology
module Doctor_integration_exec_outcomes =
  Codex_cli_doctor_integration_exec_outcomes
module Unit_assertion_failure_channels =
  Codex_cli_unit_assertion_failure_channels
module Live_test_failure_channels =
  Codex_cli_live_test_failure_channels
module Live_test_stimulus = Codex_cli_live_test_stimulus
module Live_test_expected_output = Codex_cli_live_test_expected_output
module Live_test_exit_status = Codex_cli_live_test_exit_status
module Live_test_filesystem_fixture =
  Codex_cli_live_test_filesystem_fixture
module Live_test_json_surface = Codex_cli_live_test_json_surface
module Live_test_process_lifecycle =
  Codex_cli_live_test_process_lifecycle
module Unit_test_filesystem_fixture =
  Codex_cli_unit_test_filesystem_fixture
module Unit_test_process_lifecycle =
  Codex_cli_unit_test_process_lifecycle
module Unit_test_json_surface = Codex_cli_unit_test_json_surface
module Live_test_network_surface = Codex_cli_live_test_network_surface
module Live_test_environment_surface =
  Codex_cli_live_test_environment_surface
module Live_test_configuration_surface =
  Codex_cli_live_test_configuration_surface
module Unit_test_environment_configuration_surface =
  Codex_cli_unit_test_environment_configuration_surface
module Unit_test_network_surface =
  Codex_cli_unit_test_network_surface
module Unit_test_async_time_surface =
  Codex_cli_unit_test_async_time_surface
module Live_test_fixture_surface =
  Codex_cli_live_test_fixture_surface
module Unit_test_fixture_surface =
  Codex_cli_unit_test_fixture_surface
module Live_test_import_surface =
  Codex_cli_live_test_import_surface
module Unit_test_import_surface =
  Codex_cli_unit_test_import_surface
module Live_test_attribute_surface =
  Codex_cli_live_test_attribute_surface
module Unit_test_attribute_surface =
  Codex_cli_unit_test_attribute_surface
module Live_test_helper_async_time_surface =
  Codex_cli_live_test_helper_async_time_surface
module Live_test_helper_filesystem_surface =
  Codex_cli_live_test_helper_filesystem_surface
module Live_test_helper_json_surface =
  Codex_cli_live_test_helper_json_surface
module Live_test_helper_network_surface =
  Codex_cli_live_test_helper_network_surface
module Live_test_helper_environment_configuration_surface =
  Codex_cli_live_test_helper_environment_configuration_surface
module Live_test_helper_launch_surface =
  Codex_cli_live_test_helper_launch_surface
module Live_test_helper_assertion_failure_surface =
  Codex_cli_live_test_helper_assertion_failure_surface
module Live_test_helper_text_surface =
  Codex_cli_live_test_helper_text_surface
module Live_test_helper_collection_surface =
  Codex_cli_live_test_helper_collection_surface
module Live_test_helper_conversion_surface =
  Codex_cli_live_test_helper_conversion_surface
module Live_test_helper_control_flow_surface =
  Codex_cli_live_test_helper_control_flow_surface
module Live_test_helper_macro_surface =
  Codex_cli_live_test_helper_macro_surface
module Live_test_helper_literal_surface =
  Codex_cli_live_test_helper_literal_surface
module Live_test_helper_binding_surface =
  Codex_cli_live_test_helper_binding_surface
module Live_test_helper_operator_surface =
  Codex_cli_live_test_helper_operator_surface
module Live_test_helper_projection_surface =
  Codex_cli_live_test_helper_projection_surface
module Live_test_helper_method_surface =
  Codex_cli_live_test_helper_method_surface
module Live_test_helper_call_surface =
  Codex_cli_live_test_helper_call_surface
module Live_test_helper_constructor_surface =
  Codex_cli_live_test_helper_constructor_surface
module Live_test_helper_borrow_surface =
  Codex_cli_live_test_helper_borrow_surface
module Live_test_helper_closure_surface =
  Codex_cli_live_test_helper_closure_surface
module Live_test_helper_aggregate_surface =
  Codex_cli_live_test_helper_aggregate_surface
module Live_test_helper_type_surface =
  Codex_cli_live_test_helper_type_surface
module Live_test_helper_postfix_surface =
  Codex_cli_live_test_helper_postfix_surface
module Live_test_helper_named_entry_surface =
  Codex_cli_live_test_helper_named_entry_surface
module Live_test_helper_pattern_surface =
  Codex_cli_live_test_helper_pattern_surface
module Live_test_helper_block_surface =
  Codex_cli_live_test_helper_block_surface
module Live_test_helper_bracket_surface =
  Codex_cli_live_test_helper_bracket_surface
module Live_test_helper_escape_surface =
  Codex_cli_live_test_helper_escape_surface
module Live_test_helper_comment_surface =
  Codex_cli_live_test_helper_comment_surface
module Live_test_helper_trailing_comma_surface =
  Codex_cli_live_test_helper_trailing_comma_surface
module Live_test_helper_semicolon_surface =
  Codex_cli_live_test_helper_semicolon_surface
module Live_test_helper_colon_surface =
  Codex_cli_live_test_helper_colon_surface
module Live_test_helper_equals_surface =
  Codex_cli_live_test_helper_equals_surface
module Live_test_helper_pipe_surface =
  Codex_cli_live_test_helper_pipe_surface
module Live_test_helper_ampersand_surface =
  Codex_cli_live_test_helper_ampersand_surface
module Live_test_helper_exclamation_surface =
  Codex_cli_live_test_helper_exclamation_surface
module Live_test_helper_angle_surface =
  Codex_cli_live_test_helper_angle_surface
module Live_test_helper_sigil_surface =
  Codex_cli_live_test_helper_sigil_surface
module Live_test_helper_underscore_surface =
  Codex_cli_live_test_helper_underscore_surface
module Live_test_helper_self_surface =
  Codex_cli_live_test_helper_self_surface
module Live_test_helper_mut_surface =
  Codex_cli_live_test_helper_mut_surface
module Live_test_helper_path_separator_surface =
  Codex_cli_live_test_helper_path_separator_surface
module Live_test_helper_dot_surface =
  Codex_cli_live_test_helper_dot_surface
module Live_test_helper_comma_surface =
  Codex_cli_live_test_helper_comma_surface
module Live_test_helper_paren_surface =
  Codex_cli_live_test_helper_paren_surface
module Live_test_helper_brace_surface =
  Codex_cli_live_test_helper_brace_surface
module Live_test_helper_keyword_surface =
  Codex_cli_live_test_helper_keyword_surface
module Live_test_helper_glyph_surface =
  Codex_cli_live_test_helper_glyph_surface
module Live_test_helper_string_literal_surface =
  Codex_cli_live_test_helper_string_literal_surface
module Live_test_helper_format_placeholder_surface =
  Codex_cli_live_test_helper_format_placeholder_surface
module Live_test_helper_identifier_surface =
  Codex_cli_live_test_helper_identifier_surface
module Live_test_helper_punctuation_surface =
  Codex_cli_live_test_helper_punctuation_surface
module Live_test_helper_usage_surface =
  Codex_cli_live_test_helper_usage_surface
module Live_test_helper_signature_surface =
  Codex_cli_live_test_helper_signature_surface
module Live_test_helper_context_surface =
  Codex_cli_live_test_helper_context_surface
module Live_test_helper_adjacency_surface =
  Codex_cli_live_test_helper_adjacency_surface
module Live_test_helper_name_surface =
  Codex_cli_live_test_helper_name_surface
module Live_test_helper_layout_surface =
  Codex_cli_live_test_helper_layout_surface
module Live_test_helper_bodies =
  Codex_cli_live_test_helper_bodies
module Live_test_helper_bodies_extended =
  Codex_cli_live_test_helper_bodies_extended

type outcome = Codex_clap.outcome =
  | Parsed of Codex_clap.matches
  | Help of string
  | Version
  | Error of string

let exit_code = Codex_clap.exit_code

(* Parse argv without argv[0].

   Top-level `codex review` conversion (cli/src/main.rs
   Subcommand::Review arm): after clap parsing, the review
   command is rewritten into an exec review invocation
   (ExecCli::try_parse_from(["codex", "exec"]) with
   command = Review(review_args), conversation/trust/
   strict-config carried over).  Help, version and clap errors
   keep the `codex review` surface because they fire during
   parsing, before the conversion; only a successfully parsed
   review is rewritten, so integrators dispatching on
   command_path route it through the exec startup exactly like
   `codex exec review`.  The conversion is marked with a
   synthetic [top_level_review] occurrence so the exec startup
   can still apply the pre-conversion guard upstream runs
   first: reject_remote_mode_for_subcommand(..., "review"). *)
let top_level_review_marker = "top_level_review"

(* Sandbox-trio resolution across the root/exec boundary
   (shared_options.rs inherit_exec_root_options +
   take_auto_review_config_overrides; cli/src/main.rs tests
   later_exec_sandbox_partially_overrides_approve_for_me and
   approve_for_me_defaults_propagate_from_root_to_exec,
   oracle-probed headers):
   - --dangerously-bypass-approvals-and-sandbox on either side
     wins outright (approval never, danger-full-access); a
     cross-level --approve-for-me is discarded.
   - Root --approve-for-me followed by exec -s MODE partially
     overrides: the explicit sandbox mode wins, while the
     auto-review approval preset (approval_policy=on-request,
     approvals_reviewer=auto_review) survives.  Expand the
     auto_review occurrence into those two config overrides so
     downstream session-override resolution (bypass > auto >
     explicit) yields the upstream result.
   - Exec --approve-for-me after a root -s keeps auto_review
     (workspace-write + on-request + auto_review) as-is.
   Same-level combinations never reach here: clap conflicts
   reject auto_review with sandbox_mode / bypass. *)
let trio_ids =
  [ "sandbox_mode"; "auto_review";
    "dangerously_bypass_approvals_and_sandbox" ]

(* Root-side trio occurrences: prefix-parse argv up to the exec
   token (distinguishing option values and prompts exactly as
   the retired-name check does), so an exec-side selection can
   discard the root trio per inherit_exec_root_options: when
   the exec side selects any of sandbox/auto/bypass, the whole
   root trio is discarded -- in particular a root bypass must
   not survive an explicit exec -s read-only (fail-open), and
   a root sandbox must not survive exec --yolo/--approve-for-me.
   Two oracle-pinned exceptions keep their existing shape:
   root auto + exec sandbox expands to the approval preset,
   and bypass + auto discards auto. *)
let root_trio_ids argv =
  let rec take n = function
    | [] -> []
    | _ :: _ when n = 0 -> []
    | x :: rest -> x :: take (n - 1) rest
  in
  let rec go index = function
    | [] -> []
    | "--" :: _ -> []
    | name :: rest ->
        if name = "exec" || name = "e" then
          match
            Codex_clap.parse Codex_cli_spec.root (take (index + 1) argv)
          with
          | Parsed m when m.Codex_clap.command_path = [ "codex"; "exec" ] -> (
              match
                Codex_clap.parse Codex_cli_spec.root (take index argv)
              with
              | Parsed root ->
                  List.filter_map
                    (fun o ->
                      if List.mem o.Codex_clap.arg_id trio_ids then
                        Some o.Codex_clap.arg_id
                      else None)
                    root.Codex_clap.occurrences
              | _ -> [])
          | _ -> go (index + 1) rest
        else go (index + 1) rest
  in
  go 0 argv

let normalize_exec_sandbox_trio argv (m : Codex_clap.matches) =
  match m.Codex_clap.command_path with
  | "codex" :: "exec" :: _ ->
      let occ = m.Codex_clap.occurrences in
      let index_of id =
        let rec go i = function
          | [] -> None
          | o :: rest ->
              if o.Codex_clap.arg_id = id then Some i else go (i + 1) rest
        in
        go 0 occ
      in
      let bypass = index_of "dangerously_bypass_approvals_and_sandbox" in
      let auto = index_of "auto_review" in
      let sandbox = index_of "sandbox_mode" in
      let root_trio = root_trio_ids argv in
      let count id =
        List.length (List.filter (fun o -> o.Codex_clap.arg_id = id) occ)
      in
      let root_count id =
        List.length (List.filter (fun x -> x = id) root_trio)
      in
      let exec_selected =
        List.exists (fun id -> count id > root_count id) trio_ids
      in
      (match (bypass, auto, sandbox) with
       | Some _, Some _, _ ->
           {
             m with
             Codex_clap.occurrences =
               List.filter
                 (fun o -> o.Codex_clap.arg_id <> "auto_review")
                 occ;
           }
       | None, Some auto_i, Some sandbox_i when auto_i < sandbox_i ->
           {
             m with
             Codex_clap.occurrences =
               List.concat_map
                 (fun o ->
                   if o.Codex_clap.arg_id = "auto_review" then
                     [
                       {
                         Codex_clap.arg_id = "approval_policy";
                         values = [ "on-request" ];
                       };
                       {
                         Codex_clap.arg_id = "raw_overrides";
                         values =
                           [ "approvals_reviewer=\"auto_review\"" ];
                       };
                     ]
                   else [ o ])
                 occ;
           }
       | _ when exec_selected && root_trio <> [] ->
           (* drop the first (root-side) occurrence of each root
              trio id; exec-side occurrences follow in argv order *)
           let dropped = ref [] in
           {
             m with
             Codex_clap.occurrences =
               List.filter
                 (fun o ->
                   if
                     List.mem o.Codex_clap.arg_id root_trio
                     && not (List.mem o.Codex_clap.arg_id !dropped)
                   then (
                     dropped := o.Codex_clap.arg_id :: !dropped;
                     false)
                   else true)
                 occ;
           }
       | _ -> m)
  | _ -> m

(* Retired command names (cli/src/config_override_args.rs
   try_parse_from): cloud/cloud-tasks/apply/a must not silently
   become a root prompt; only an explicit prompt after -- may
   use them.  Prefix-parse each candidate so option values and
   subcommand arguments are distinguished exactly as upstream. *)
let retired_command_error argv =
  let rec take n = function
    | [] -> []
    | _ :: _ when n = 0 -> []
    | x :: rest -> x :: take (n - 1) rest
  in
  let rec go index = function
    | [] -> None
    | "--" :: _ -> None
    | name :: rest ->
        if List.mem name [ "cloud"; "cloud-tasks"; "apply"; "a" ] then
          match
            Codex_clap.parse Codex_cli_spec.root (take (index + 1) argv)
          with
          | Parsed m
            when m.Codex_clap.command_path = [ "codex" ]
                 && Codex_clap.get_positional m "prompt" = Some name ->
              Some
                (Codex_clap.err_unrecognized_subcommand Codex_cli_spec.root
                   name)
          | _ -> go (index + 1) rest
        else go (index + 1) rest
  in
  go 0 argv

let parse argv =
  match retired_command_error argv with
  | Some outcome -> outcome
  | None -> (
      match Codex_clap.parse Codex_cli_spec.root argv with
  | Parsed m
    when Codex_clap.present m "approvals_reviewer"
         && Codex_clap.present m "auto_review" ->
      (* config_override_args.rs try_parse_from: supplied()
         recurses root and child scopes, so root or exec
         --approve-for-me both conflict with an exec
         --approvals-reviewer (clap ArgumentConflict, exit 2) *)
      Error
        ("error: --approvals-reviewer cannot be combined with "
         ^ "--approve-for-me"
        ^ Codex_clap.error_footer Codex_cli_spec.root)
  | Parsed m when m.Codex_clap.command_path <> [ "codex"; "review" ] ->
      Parsed (normalize_exec_sandbox_trio argv m)
  | Parsed m when m.Codex_clap.command_path = [ "codex"; "review" ] ->
      Parsed
        {
          m with
          Codex_clap.command_path = [ "codex"; "exec"; "review" ];
          occurrences =
            m.Codex_clap.occurrences
            @ [ { Codex_clap.arg_id = top_level_review_marker; values = [] } ];
        }
      | outcome -> outcome)

(* Version line for the command whose --version fired: clap
   renders "<bin name> <version>" where subcommands append
   -<name> to the root bin name (codex-cli-exec,
   codex-cli-resume, ...).  The caller supplies its root
   version line ("codex-cli <version>"); only the name word is
   replaced, with the name recorded by the parser.  Root
   supply: bin's Version arm prints
   [Cli.version_line Codex_version.version_line]. *)
let version_line root_line =
  match String.index_opt root_line ' ' with
  | Some i ->
      !Codex_clap.last_version_name
      ^ String.sub root_line i (String.length root_line - i)
  | None -> !Codex_clap.last_version_name

(* arg0 PATH-alias preparation at process startup
   (arg0/src/lib.rs prepare_path_env_var_with_aliases, called
   from arg0_dispatch_or_else before the CLI runs): resolve
   CODEX_HOME (env, else ~/.codex), validate it against the
   system temp dir, create the helper alias session dir and
   prepend it to PATH for child processes.  On refusal the
   upstream warning is printed and PATH is left unchanged.
   The guard is retained for the process lifetime (its drop
   removes the session dir).  Root supply: bin calls
   [Cli.prepare_path_env_at_startup ()] once, after the arg0
   helper dispatch and before parsing. *)
let alias_guard : Codex_arg0.alias_guard option ref = ref None

let prepare_path_env_at_startup () =
  let codex_home =
    match Sys.getenv_opt "CODEX_HOME" with
    | Some home when home <> "" -> home
    | _ -> (
        match Sys.getenv_opt "HOME" with
        | Some home -> Filename.concat home ".codex"
        | None -> ".codex")
  in
  let guard, updated_path =
    Codex_arg0.prepare_path_env ~package_path_dir:None ~codex_home ~os:"linux"
      ~current_exe:Sys.executable_name
      ~existing_path:(Sys.getenv_opt "PATH")
  in
  alias_guard := guard;
  (match updated_path with
  | Some path -> Unix.putenv "PATH" path
  | None -> ());
  guard

let help_text ?width ?long path =
  match Codex_cli_spec.find_command_path path with
  | Some cmd -> Some (Codex_clap.render_help ?width ?long cmd)
  | None -> None

(* ---- typed view of `codex exec ...` (exec/src/cli.rs Cli) ---- *)

type exec_options = {
  prompt : string option;
  subcommand : string option; (* "resume" | "fork" | "review" *)
  session_id : string option;
  last : bool;
  all : bool;
  json : bool;
  output_schema : string option;
  output_last_message : string option;
  ephemeral : bool;
  ignore_user_config : bool;
  ignore_rules : bool;
  skip_git_repo_check : bool;
  strict_config : bool;
  trust : bool;
  color : string; (* Color::Auto default *)
  model : string option;
  sandbox_mode : string option;
  approve_for_me : bool;
  dangerously_bypass_approvals_and_sandbox : bool;
  cwd : string option;
  add_dir : string list;
  images : string list;
  config_overrides : string list; (* raw -c key=value, argv order *)
  enable : string list;
  disable : string list;
  remote : string option;
  ephemeral_explicit : bool;
  (* second pass: remaining exec/src/cli.rs + launch_flags +
     conversation_options surface *)
  remote_auth_token_env : string option;
  cloud : bool;
  cloud_env : string option;
  web_search : string option;
  approvals_reviewer : string option;
  read_memories : bool;
  no_read_memories : bool;
  service_tier : string option;
  subagents : bool;
  no_subagents : bool;
  reasoning_summary : string option;
  verbosity : string option;
  effort : string option;
  thread_source : string option;
  cyber_access_program : string option;
  oss : bool;
  oss_provider : string option;
  profile : string option;
  approval_policy : string option;
  bypass_hook_trust : bool;
  worktree : bool;
  uncommitted : bool;
  base : string option;
  commit : string option;
  commit_title : string option;
}

let exec_options_of_matches (m : Codex_clap.matches) =
  let open Codex_clap in
  let subcommand =
    match m.command_path with
    | [ "codex"; "exec"; sub ] -> Some sub
    | _ -> None
  in
  let last = get_flag m "last" in
  (* exec/src/cli.rs ResumeArgs::from: with --last and no explicit
     prompt, the SESSION_ID positional is reinterpreted as the prompt. *)
  let session_id, prompt =
    let sid = get_positional m "session_id" in
    let prompt = get_positional m "prompt" in
    if subcommand = Some "resume" && last && prompt = None then (None, sid)
    else (sid, prompt)
  in
  {
    prompt;
    subcommand;
    session_id;
    last;
    all = get_flag m "all";
    json = get_flag m "json";
    output_schema = get_one m "output_schema";
    output_last_message = get_one m "last_message_file";
    ephemeral = get_flag m "ephemeral";
    ignore_user_config = get_flag m "ignore_user_config";
    ignore_rules = get_flag m "ignore_rules";
    skip_git_repo_check = get_flag m "skip_git_repo_check";
    strict_config = get_flag m "strict_config";
    trust = get_flag m "trust";
    color = Option.value (get_one m "color") ~default:"auto";
    model = get_one m "model";
    sandbox_mode = get_one m "sandbox_mode";
    approve_for_me = get_flag m "auto_review";
    dangerously_bypass_approvals_and_sandbox =
      get_flag m "dangerously_bypass_approvals_and_sandbox";
    cwd = get_one m "cwd";
    add_dir = get_all m "add_dir";
    images = get_all m "images";
    config_overrides = get_all m "raw_overrides";
    enable = get_all m "enable";
    disable = get_all m "disable";
    remote = get_one m "exec_remote";
    ephemeral_explicit = present m "ephemeral";
    remote_auth_token_env = get_one m "exec_remote_auth_token_env";
    cloud = get_flag m "cloud";
    cloud_env = get_one m "cloud_env";
    web_search = get_one m "web_search";
    approvals_reviewer = get_one m "approvals_reviewer";
    read_memories = get_flag m "read_memories";
    no_read_memories = get_flag m "no_read_memories";
    service_tier = get_one m "service_tier";
    subagents = get_flag m "subagents";
    no_subagents = get_flag m "no_subagents";
    reasoning_summary = get_one m "reasoning_summary";
    verbosity = get_one m "verbosity";
    effort = get_one m "effort";
    thread_source = get_one m "thread_source";
    cyber_access_program = get_one m "cyber_access_program";
    oss = get_flag m "oss";
    oss_provider = get_one m "oss_provider";
    profile = get_one m "config_profile_v2";
    approval_policy = get_one m "approval_policy";
    bypass_hook_trust = get_flag m "bypass_hook_trust";
    worktree = get_flag m "worktree";
    uncommitted = get_flag m "uncommitted";
    base = get_one m "base";
    commit = get_one m "commit";
    commit_title = get_one m "commit_title";
  }
