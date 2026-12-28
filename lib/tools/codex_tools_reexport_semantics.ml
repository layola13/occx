(* Completeness deepening round 21 (2026-12-25, tools
   line): remaining named surface is 0 and the fn,
   non-fn item, impl-block and module-declaration
   layers are closed, so this round opens the
   re-export layer -- every [pub use] / [pub(crate)
   use] / [pub(super) use] declaration, the public
   type/name surface each owning crate presents.
   Masked census over the 18 owning crates (upstream
   52baeae; registry/selftest/named-surface text
   excluded; string/comment/char-literal masked)
   finds 688 re-export declarations (590 pub, 94
   pub(crate), 4 pub(super); 53 source files; 9 glob,
   21 aliased, no grouped use trees -- rustfmt has
   split every group into single-leaf declarations,
   so 688 leaves; 3 with an immediately preceding
   attribute/doc line), every header absent verbatim
   from occx/lib/tools body text, and an anywhere
   (not only line-start) recount also finds 688, so
   the denominator has no inline remainder.  This
   module bodies the remaining 10 crates share
   (251 occurrences) semantic 1:1: each
   declaration is a real binding returning its
   source, visibility, attributes verbatim,
   declaration header verbatim (whitespace
   collapsed), the use-tree root segment and the
   expanded leaf paths (alias kept as [path as
   name], glob kept as [path::*]).  Host effects
   stay with the caller via [run]'s check callback.
   ococ overlap: ococ has no re-export surface;
   registered only, no replacement.  Private [use]
   imports are the next, much larger layer and are
   not claimed here. *)

type reexport_decl = {
  source : string; visibility : string;
  attributes : string list; header : string;
  root : string; leaves : string list; }
let bodied_occurrences = 251
let run ~check decl = check decl
let count_visibility vis decls =
  List.length (List.filter (fun d -> d.visibility = vis) decls)
let public_decls decls =
  List.filter (fun d -> d.visibility = "pub") decls
let crate_decls decls =
  List.filter (fun d -> d.visibility = "pub(crate)") decls
let find_root root decls =
  List.filter (fun d -> d.root = root) decls
let exported_name decl =
  match decl.leaves with
  | [] -> ""
  | leaf :: _ ->
      let base =
        let rec find_as i =
          if i + 4 > String.length leaf then None
          else if String.sub leaf i 4 = " as " then Some i
          else find_as (i + 1)
        in
        match find_as 0 with
        | Some i ->
            String.sub leaf (i + 4) (String.length leaf - i - 4)
        | None -> leaf
      in
      (match String.rindex_opt base ':' with
       | Some i -> String.sub base (i + 1) (String.length base - i - 1)
       | None -> base)
let find_export name decls =
  List.filter (fun d -> exported_name d = name) decls
let is_glob decl =
  List.exists
    (fun l ->
      let n = String.length l in
      n >= 3 && String.sub l (n - 3) 3 = "::*")
    decl.leaves
let is_alias decl =
  List.exists
    (fun l ->
      let rec go i =
        i + 4 <= String.length l
        && (String.sub l i 4 = " as " || go (i + 1))
      in
      go 0)
    decl.leaves
let total_leaves_of decls =
  List.fold_left (fun acc d -> acc + List.length d.leaves) 0 decls


module ApplyPatchSrcLib = struct
  let use_hunk () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use parser::Hunk;";
      root = "parser"; leaves = ["parser::Hunk"] }
  let use_parseerror () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use parser::ParseError;";
      root = "parser"; leaves = ["parser::ParseError"] }
  let use_updatefilechunk () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use parser::UpdateFileChunk;";
      root = "parser"; leaves = ["parser::UpdateFileChunk"] }
  let use_parse_patch () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use parser::parse_patch;";
      root = "parser"; leaves = ["parser::parse_patch"] }
  let use_streamingpatchparser () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use streaming_parser::StreamingPatchParser;";
      root = "streaming_parser"; leaves = ["streaming_parser::StreamingPatchParser"] }
  let use_applypatchfileupdate () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use file_update::ApplyPatchFileUpdate;";
      root = "file_update"; leaves = ["file_update::ApplyPatchFileUpdate"] }
  let use_unified_diff_from_chunks () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use file_update::unified_diff_from_chunks;";
      root = "file_update"; leaves = ["file_update::unified_diff_from_chunks"] }
  let use_unified_diff_from_chunks_with_context () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use file_update::unified_diff_from_chunks_with_context;";
      root = "file_update"; leaves = ["file_update::unified_diff_from_chunks_with_context"] }
  let use_maybeapplypatch () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use invocation::MaybeApplyPatch;";
      root = "invocation"; leaves = ["invocation::MaybeApplyPatch"] }
  let use_checked_patch_cwd () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use invocation::checked_patch_cwd;";
      root = "invocation"; leaves = ["invocation::checked_patch_cwd"] }
  let use_maybe_parse_apply_patch () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use invocation::maybe_parse_apply_patch;";
      root = "invocation"; leaves = ["invocation::maybe_parse_apply_patch"] }
  let use_maybe_parse_apply_patch_verified () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use invocation::maybe_parse_apply_patch_verified;";
      root = "invocation"; leaves = ["invocation::maybe_parse_apply_patch_verified"] }
  let use_verify_apply_patch_args () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use invocation::verify_apply_patch_args;";
      root = "invocation"; leaves = ["invocation::verify_apply_patch_args"] }
  let use_main () : reexport_decl =
    { source = "apply-patch/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use standalone_executable::main;";
      root = "standalone_executable"; leaves = ["standalone_executable::main"] }
  let all = [
    use_hunk ();
    use_parseerror ();
    use_updatefilechunk ();
    use_parse_patch ();
    use_streamingpatchparser ();
    use_applypatchfileupdate ();
    use_unified_diff_from_chunks ();
    use_unified_diff_from_chunks_with_context ();
    use_maybeapplypatch ();
    use_checked_patch_cwd ();
    use_maybe_parse_apply_patch ();
    use_maybe_parse_apply_patch_verified ();
    use_verify_apply_patch_args ();
    use_main ();
  ]
end

module ExecServerProtocolSrcLib = struct
  let use_glob_capabilities () : reexport_decl =
    { source = "exec-server-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use capabilities::*;";
      root = "capabilities"; leaves = ["capabilities::*"] }
  let use_glob_environment_config () : reexport_decl =
    { source = "exec-server-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use environment_config::*;";
      root = "environment_config"; leaves = ["environment_config::*"] }
  let use_glob_network_policy () : reexport_decl =
    { source = "exec-server-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use network_policy::*;";
      root = "network_policy"; leaves = ["network_policy::*"] }
  let use_processid () : reexport_decl =
    { source = "exec-server-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use process_id::ProcessId;";
      root = "process_id"; leaves = ["process_id::ProcessId"] }
  let use_glob_protocol () : reexport_decl =
    { source = "exec-server-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use protocol::*;";
      root = "protocol"; leaves = ["protocol::*"] }
  let use_glob_rpc () : reexport_decl =
    { source = "exec-server-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use rpc::*;";
      root = "rpc"; leaves = ["rpc::*"] }
  let all = [
    use_glob_capabilities ();
    use_glob_environment_config ();
    use_glob_network_policy ();
    use_processid ();
    use_glob_protocol ();
    use_glob_rpc ();
  ]
end

module ExecServerProtocolSrcProtocol = struct
  let use_walkoptions () : reexport_decl =
    { source = "exec-server-protocol/src/protocol.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_file_system::WalkOptions;";
      root = "codex_file_system"; leaves = ["codex_file_system::WalkOptions"] }
  let use_walkoutcome () : reexport_decl =
    { source = "exec-server-protocol/src/protocol.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_file_system::WalkOutcome;";
      root = "codex_file_system"; leaves = ["codex_file_system::WalkOutcome"] }
  let all = [
    use_walkoptions ();
    use_walkoutcome ();
  ]
end

module ExecpolicySrcLib = struct
  let use_amenderror () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use amend::AmendError;";
      root = "amend"; leaves = ["amend::AmendError"] }
  let use_blocking_append_allow_prefix_rule () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use amend::blocking_append_allow_prefix_rule;";
      root = "amend"; leaves = ["amend::blocking_append_allow_prefix_rule"] }
  let use_blocking_append_network_rule () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use amend::blocking_append_network_rule;";
      root = "amend"; leaves = ["amend::blocking_append_network_rule"] }
  let use_decision () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::Decision;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::Decision"] }
  let use_ruleerror () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::Error as RuleError;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::Error as RuleError"] }
  let use_errorlocation () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::ErrorLocation;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::ErrorLocation"] }
  let use_evaluation () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::Evaluation;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::Evaluation"] }
  let use_matchoptions () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::MatchOptions;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::MatchOptions"] }
  let use_networkruleprotocol () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::NetworkRuleProtocol;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::NetworkRuleProtocol"] }
  let use_patterntoken () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::PatternToken;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::PatternToken"] }
  let use_policy () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::Policy;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::Policy"] }
  let use_prefixpattern () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::PrefixPattern;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::PrefixPattern"] }
  let use_prefixrule () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::PrefixRule;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::PrefixRule"] }
  let use_requirementsexecpolicy () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::RequirementsExecPolicy;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::RequirementsExecPolicy"] }
  let use_rule () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::Rule;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::Rule"] }
  let use_rulematch () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::RuleMatch;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::RuleMatch"] }
  let use_ruleref () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::RuleRef;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::RuleRef"] }
  let use_textposition () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::TextPosition;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::TextPosition"] }
  let use_textrange () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::TextRange;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::TextRange"] }
  let use_rule_from_codex_execpolicy_rules () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_execpolicy_rules::rule;";
      root = "codex_execpolicy_rules"; leaves = ["codex_execpolicy_rules::rule"] }
  let use_error () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use error::Error;";
      root = "error"; leaves = ["error::Error"] }
  let use_result () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use error::Result;";
      root = "error"; leaves = ["error::Result"] }
  let use_execpolicycheckcommand () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use execpolicycheck::ExecPolicyCheckCommand;";
      root = "execpolicycheck"; leaves = ["execpolicycheck::ExecPolicyCheckCommand"] }
  let use_policyparser () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use parser::PolicyParser;";
      root = "parser"; leaves = ["parser::PolicyParser"] }
  let use_prefix_rule_migration () : reexport_decl =
    { source = "execpolicy/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use sandbox_migration::prefix_rule_migration;";
      root = "sandbox_migration"; leaves = ["sandbox_migration::prefix_rule_migration"] }
  let all = [
    use_amenderror ();
    use_blocking_append_allow_prefix_rule ();
    use_blocking_append_network_rule ();
    use_decision ();
    use_ruleerror ();
    use_errorlocation ();
    use_evaluation ();
    use_matchoptions ();
    use_networkruleprotocol ();
    use_patterntoken ();
    use_policy ();
    use_prefixpattern ();
    use_prefixrule ();
    use_requirementsexecpolicy ();
    use_rule ();
    use_rulematch ();
    use_ruleref ();
    use_textposition ();
    use_textrange ();
    use_rule_from_codex_execpolicy_rules ();
    use_error ();
    use_result ();
    use_execpolicycheckcommand ();
    use_policyparser ();
    use_prefix_rule_migration ();
  ]
end

module ExtGoalSrcLib = struct
  let use_goalobjectiveupdate () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use api::GoalObjectiveUpdate;";
      root = "api"; leaves = ["api::GoalObjectiveUpdate"] }
  let use_goalservice () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use api::GoalService;";
      root = "api"; leaves = ["api::GoalService"] }
  let use_goalserviceerror () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use api::GoalServiceError;";
      root = "api"; leaves = ["api::GoalServiceError"] }
  let use_goalsetoutcome () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use api::GoalSetOutcome;";
      root = "api"; leaves = ["api::GoalSetOutcome"] }
  let use_goalsetrequest () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use api::GoalSetRequest;";
      root = "api"; leaves = ["api::GoalSetRequest"] }
  let use_goaltokenbudgetupdate () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use api::GoalTokenBudgetUpdate;";
      root = "api"; leaves = ["api::GoalTokenBudgetUpdate"] }
  let use_create_goal_tool_name () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_tools::CREATE_GOAL_TOOL_NAME;";
      root = "codex_tools"; leaves = ["codex_tools::CREATE_GOAL_TOOL_NAME"] }
  let use_get_goal_tool_name () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_tools::GET_GOAL_TOOL_NAME;";
      root = "codex_tools"; leaves = ["codex_tools::GET_GOAL_TOOL_NAME"] }
  let use_update_goal_tool_name () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_tools::UPDATE_GOAL_TOOL_NAME;";
      root = "codex_tools"; leaves = ["codex_tools::UPDATE_GOAL_TOOL_NAME"] }
  let use_goalextension () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use extension::GoalExtension;";
      root = "extension"; leaves = ["extension::GoalExtension"] }
  let use_goalextensionconfig () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use extension::GoalExtensionConfig;";
      root = "extension"; leaves = ["extension::GoalExtensionConfig"] }
  let use_install_with_backend () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use extension::install_with_backend;";
      root = "extension"; leaves = ["extension::install_with_backend"] }
  let use_goalruntimehandle () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::GoalRuntimeHandle;";
      root = "runtime"; leaves = ["runtime::GoalRuntimeHandle"] }
  let use_previousgoalsnapshot () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::PreviousGoalSnapshot;";
      root = "runtime"; leaves = ["runtime::PreviousGoalSnapshot"] }
  let use_creategoalrequest () : reexport_decl =
    { source = "ext/goal/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool::CreateGoalRequest;";
      root = "tool"; leaves = ["tool::CreateGoalRequest"] }
  let all = [
    use_goalobjectiveupdate ();
    use_goalservice ();
    use_goalserviceerror ();
    use_goalsetoutcome ();
    use_goalsetrequest ();
    use_goaltokenbudgetupdate ();
    use_create_goal_tool_name ();
    use_get_goal_tool_name ();
    use_update_goal_tool_name ();
    use_goalextension ();
    use_goalextensionconfig ();
    use_install_with_backend ();
    use_goalruntimehandle ();
    use_previousgoalsnapshot ();
    use_creategoalrequest ();
  ]
end

module FileSearchSrcLib = struct
  let use_cli () : reexport_decl =
    { source = "file-search/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use cli::Cli;";
      root = "cli"; leaves = ["cli::Cli"] }
  let all = [
    use_cli ();
  ]
end

module FileSystemSrcLib = struct
  let use_environmentaccess () : reexport_decl =
    { source = "file-system/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use environment_accessor::EnvironmentAccess;";
      root = "environment_accessor"; leaves = ["environment_accessor::EnvironmentAccess"] }
  let use_environmentaccessext () : reexport_decl =
    { source = "file-system/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use environment_accessor::EnvironmentAccessExt;";
      root = "environment_accessor"; leaves = ["environment_accessor::EnvironmentAccessExt"] }
  let use_environmentaccesskey () : reexport_decl =
    { source = "file-system/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use environment_accessor::EnvironmentAccessKey;";
      root = "environment_accessor"; leaves = ["environment_accessor::EnvironmentAccessKey"] }
  let use_filesystemenvironmentaccessor () : reexport_decl =
    { source = "file-system/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use environment_accessor::FileSystemEnvironmentAccessor;";
      root = "environment_accessor"; leaves = ["environment_accessor::FileSystemEnvironmentAccessor"] }
  let use_finduperrorpolicy () : reexport_decl =
    { source = "file-system/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use find_up::FindUpErrorPolicy;";
      root = "find_up"; leaves = ["find_up::FindUpErrorPolicy"] }
  let use_find_nearest_ancestor_with_markers () : reexport_decl =
    { source = "file-system/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use find_up::find_nearest_ancestor_with_markers;";
      root = "find_up"; leaves = ["find_up::find_nearest_ancestor_with_markers"] }
  let use_find_nearest_native_ancestor_with_markers () : reexport_decl =
    { source = "file-system/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use find_up::find_nearest_native_ancestor_with_markers;";
      root = "find_up"; leaves = ["find_up::find_nearest_native_ancestor_with_markers"] }
  let use_locallogsdir () : reexport_decl =
    { source = "file-system/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use local_logs::LocalLogsDir;";
      root = "local_logs"; leaves = ["local_logs::LocalLogsDir"] }
  let use_max_metadata_batch_bytes () : reexport_decl =
    { source = "file-system/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use metadata_batch::MAX_METADATA_BATCH_BYTES;";
      root = "metadata_batch"; leaves = ["metadata_batch::MAX_METADATA_BATCH_BYTES"] }
  let use_max_metadata_batch_probes () : reexport_decl =
    { source = "file-system/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use metadata_batch::MAX_METADATA_BATCH_PROBES;";
      root = "metadata_batch"; leaves = ["metadata_batch::MAX_METADATA_BATCH_PROBES"] }
  let use_metadata_batch_fits () : reexport_decl =
    { source = "file-system/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use metadata_batch::metadata_batch_fits;";
      root = "metadata_batch"; leaves = ["metadata_batch::metadata_batch_fits"] }
  let use_resolve_metadata_batch () : reexport_decl =
    { source = "file-system/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use metadata_batch::resolve_metadata_batch;";
      root = "metadata_batch"; leaves = ["metadata_batch::resolve_metadata_batch"] }
  let use_is_nfs () : reexport_decl =
    { source = "file-system/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use nfs::is_nfs;";
      root = "nfs"; leaves = ["nfs::is_nfs"] }
  let all = [
    use_environmentaccess ();
    use_environmentaccessext ();
    use_environmentaccesskey ();
    use_filesystemenvironmentaccessor ();
    use_finduperrorpolicy ();
    use_find_nearest_ancestor_with_markers ();
    use_find_nearest_native_ancestor_with_markers ();
    use_locallogsdir ();
    use_max_metadata_batch_bytes ();
    use_max_metadata_batch_probes ();
    use_metadata_batch_fits ();
    use_resolve_metadata_batch ();
    use_is_nfs ();
  ]
end

module GitUtilsSrcInfo = struct
  let use_get_git_remote_urls () : reexport_decl =
    { source = "git-utils/src/info.rs"; visibility = "pub";
      attributes = [];
      header = "pub use remotes::get_git_remote_urls;";
      root = "remotes"; leaves = ["remotes::get_git_remote_urls"] }
  let use_get_git_remote_urls_assume_git_repo () : reexport_decl =
    { source = "git-utils/src/info.rs"; visibility = "pub";
      attributes = [];
      header = "pub use remotes::get_git_remote_urls_assume_git_repo;";
      root = "remotes"; leaves = ["remotes::get_git_remote_urls_assume_git_repo"] }
  let use_observe_git_remote_urls () : reexport_decl =
    { source = "git-utils/src/info.rs"; visibility = "pub";
      attributes = [];
      header = "pub use remotes::observe_git_remote_urls;";
      root = "remotes"; leaves = ["remotes::observe_git_remote_urls"] }
  let all = [
    use_get_git_remote_urls ();
    use_get_git_remote_urls_assume_git_repo ();
    use_observe_git_remote_urls ();
  ]
end

module GitUtilsSrcLib = struct
  let use_applygitrequest () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use apply::ApplyGitRequest;";
      root = "apply"; leaves = ["apply::ApplyGitRequest"] }
  let use_applygitresult () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use apply::ApplyGitResult;";
      root = "apply"; leaves = ["apply::ApplyGitResult"] }
  let use_apply_git_patch () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use apply::apply_git_patch;";
      root = "apply"; leaves = ["apply::apply_git_patch"] }
  let use_extract_paths_from_patch () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use apply::extract_paths_from_patch;";
      root = "apply"; leaves = ["apply::extract_paths_from_patch"] }
  let use_parse_git_apply_output () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use apply::parse_git_apply_output;";
      root = "apply"; leaves = ["apply::parse_git_apply_output"] }
  let use_stage_paths () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use apply::stage_paths;";
      root = "apply"; leaves = ["apply::stage_paths"] }
  let use_gitbaselinechange () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use baseline::GitBaselineChange;";
      root = "baseline"; leaves = ["baseline::GitBaselineChange"] }
  let use_gitbaselinechangestatus () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use baseline::GitBaselineChangeStatus;";
      root = "baseline"; leaves = ["baseline::GitBaselineChangeStatus"] }
  let use_gitbaselinediff () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use baseline::GitBaselineDiff;";
      root = "baseline"; leaves = ["baseline::GitBaselineDiff"] }
  let use_diff_since_latest_init () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use baseline::diff_since_latest_init;";
      root = "baseline"; leaves = ["baseline::diff_since_latest_init"] }
  let use_ensure_git_baseline_repository () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use baseline::ensure_git_baseline_repository;";
      root = "baseline"; leaves = ["baseline::ensure_git_baseline_repository"] }
  let use_reset_git_repository () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use baseline::reset_git_repository;";
      root = "baseline"; leaves = ["baseline::reset_git_repository"] }
  let use_merge_base_with_head () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use branch::merge_base_with_head;";
      root = "branch"; leaves = ["branch::merge_base_with_head"] }
  let use_sanitizedgiturl () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_protocol::SanitizedGitUrl;";
      root = "codex_protocol"; leaves = ["codex_protocol::SanitizedGitUrl"] }
  let use_gitsha () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_protocol::protocol::GitSha;";
      root = "codex_protocol"; leaves = ["codex_protocol::protocol::GitSha"] }
  let use_gittoolingerror () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use errors::GitToolingError;";
      root = "errors"; leaves = ["errors::GitToolingError"] }
  let use_fsmonitoroverride () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use fsmonitor::FsmonitorOverride;";
      root = "fsmonitor"; leaves = ["fsmonitor::FsmonitorOverride"] }
  let use_fsmonitorproberunner () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use fsmonitor::FsmonitorProbeRunner;";
      root = "fsmonitor"; leaves = ["fsmonitor::FsmonitorProbeRunner"] }
  let use_detect_fsmonitor_override () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use fsmonitor::detect_fsmonitor_override;";
      root = "fsmonitor"; leaves = ["fsmonitor::detect_fsmonitor_override"] }
  let use_commitlogentry () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::CommitLogEntry;";
      root = "info"; leaves = ["info::CommitLogEntry"] }
  let use_gitdifftoremote () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::GitDiffToRemote;";
      root = "info"; leaves = ["info::GitDiffToRemote"] }
  let use_githeadstate () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::GitHeadState;";
      root = "info"; leaves = ["info::GitHeadState"] }
  let use_gitinfo () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::GitInfo;";
      root = "info"; leaves = ["info::GitInfo"] }
  let use_canonicalize_git_remote_url () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::canonicalize_git_remote_url;";
      root = "info"; leaves = ["info::canonicalize_git_remote_url"] }
  let use_collect_git_info () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::collect_git_info;";
      root = "info"; leaves = ["info::collect_git_info"] }
  let use_current_branch_name () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::current_branch_name;";
      root = "info"; leaves = ["info::current_branch_name"] }
  let use_default_branch_name () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::default_branch_name;";
      root = "info"; leaves = ["info::default_branch_name"] }
  let use_get_git_origin_url () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::get_git_origin_url;";
      root = "info"; leaves = ["info::get_git_origin_url"] }
  let use_get_git_remote_urls () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::get_git_remote_urls;";
      root = "info"; leaves = ["info::get_git_remote_urls"] }
  let use_get_git_remote_urls_assume_git_repo () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::get_git_remote_urls_assume_git_repo;";
      root = "info"; leaves = ["info::get_git_remote_urls_assume_git_repo"] }
  let use_get_git_repo_root () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::get_git_repo_root;";
      root = "info"; leaves = ["info::get_git_repo_root"] }
  let use_get_head_commit_hash () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::get_head_commit_hash;";
      root = "info"; leaves = ["info::get_head_commit_hash"] }
  let use_get_head_state () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::get_head_state;";
      root = "info"; leaves = ["info::get_head_state"] }
  let use_git_diff_to_remote () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::git_diff_to_remote;";
      root = "info"; leaves = ["info::git_diff_to_remote"] }
  let use_local_git_branches () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::local_git_branches;";
      root = "info"; leaves = ["info::local_git_branches"] }
  let use_observe_git_remote_urls () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::observe_git_remote_urls;";
      root = "info"; leaves = ["info::observe_git_remote_urls"] }
  let use_recent_commits () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use info::recent_commits;";
      root = "info"; leaves = ["info::recent_commits"] }
  let use_decode_git_path () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use operations::decode_git_path;";
      root = "operations"; leaves = ["operations::decode_git_path"] }
  let use_git_config_override_env () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use operations::git_config_override_env;";
      root = "operations"; leaves = ["operations::git_config_override_env"] }
  let use_create_symlink () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use platform::create_symlink;";
      root = "platform"; leaves = ["platform::create_symlink"] }
  let use_gitworktreestatus () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use status::GitWorktreeStatus;";
      root = "status"; leaves = ["status::GitWorktreeStatus"] }
  let use_get_has_changes_in_repo () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use status::get_has_changes_in_repo;";
      root = "status"; leaves = ["status::get_has_changes_in_repo"] }
  let use_get_worktree_status_in_repo () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use status::get_worktree_status_in_repo;";
      root = "status"; leaves = ["status::get_worktree_status_in_repo"] }
  let use_probe_worktree_changes () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use status::probe_worktree_changes;";
      root = "status"; leaves = ["status::probe_worktree_changes"] }
  let use_gitcheckout () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use trust::GitCheckout;";
      root = "trust"; leaves = ["trust::GitCheckout"] }
  let use_discover_git_checkout () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use trust::discover_git_checkout;";
      root = "trust"; leaves = ["trust::discover_git_checkout"] }
  let use_resolve_root_git_project_for_trust () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use trust::resolve_root_git_project_for_trust;";
      root = "trust"; leaves = ["trust::resolve_root_git_project_for_trust"] }
  let use_resolve_root_git_project_uri_for_trust () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use trust::resolve_root_git_project_uri_for_trust;";
      root = "trust"; leaves = ["trust::resolve_root_git_project_uri_for_trust"] }
  let use_repositoryidentity () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use worktree::RepositoryIdentity;";
      root = "worktree"; leaves = ["worktree::RepositoryIdentity"] }
  let use_linked_worktree_cwds () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use worktree::linked_worktree_cwds;";
      root = "worktree"; leaves = ["worktree::linked_worktree_cwds"] }
  let use_repository_identity () : reexport_decl =
    { source = "git-utils/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use worktree::repository_identity;";
      root = "worktree"; leaves = ["worktree::repository_identity"] }
  let all = [
    use_applygitrequest ();
    use_applygitresult ();
    use_apply_git_patch ();
    use_extract_paths_from_patch ();
    use_parse_git_apply_output ();
    use_stage_paths ();
    use_gitbaselinechange ();
    use_gitbaselinechangestatus ();
    use_gitbaselinediff ();
    use_diff_since_latest_init ();
    use_ensure_git_baseline_repository ();
    use_reset_git_repository ();
    use_merge_base_with_head ();
    use_sanitizedgiturl ();
    use_gitsha ();
    use_gittoolingerror ();
    use_fsmonitoroverride ();
    use_fsmonitorproberunner ();
    use_detect_fsmonitor_override ();
    use_commitlogentry ();
    use_gitdifftoremote ();
    use_githeadstate ();
    use_gitinfo ();
    use_canonicalize_git_remote_url ();
    use_collect_git_info ();
    use_current_branch_name ();
    use_default_branch_name ();
    use_get_git_origin_url ();
    use_get_git_remote_urls ();
    use_get_git_remote_urls_assume_git_repo ();
    use_get_git_repo_root ();
    use_get_head_commit_hash ();
    use_get_head_state ();
    use_git_diff_to_remote ();
    use_local_git_branches ();
    use_observe_git_remote_urls ();
    use_recent_commits ();
    use_decode_git_path ();
    use_git_config_override_env ();
    use_create_symlink ();
    use_gitworktreestatus ();
    use_get_has_changes_in_repo ();
    use_get_worktree_status_in_repo ();
    use_probe_worktree_changes ();
    use_gitcheckout ();
    use_discover_git_checkout ();
    use_resolve_root_git_project_for_trust ();
    use_resolve_root_git_project_uri_for_trust ();
    use_repositoryidentity ();
    use_linked_worktree_cwds ();
    use_repository_identity ();
  ]
end

module ShellCommandSrcCommandSafetyIsDangerousCommand = struct
  let use_powershell_commands_are_independent () : reexport_decl =
    { source = "shell-command/src/command_safety/is_dangerous_command.rs"; visibility = "pub";
      attributes = [];
      header = "pub use windows_dangerous_commands::powershell_commands_are_independent;";
      root = "windows_dangerous_commands"; leaves = ["windows_dangerous_commands::powershell_commands_are_independent"] }
  let all = [
    use_powershell_commands_are_independent ();
  ]
end

module ShellCommandSrcCommandSafetyMod = struct
  let use_try_parse_powershell_commands () : reexport_decl =
    { source = "shell-command/src/command_safety/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use powershell_tree_sitter::try_parse_powershell_commands;";
      root = "powershell_tree_sitter"; leaves = ["powershell_tree_sitter::try_parse_powershell_commands"] }
  let all = [
    use_try_parse_powershell_commands ();
  ]
end

module ShellCommandSrcLib = struct
  let use_shell_startup_script () : reexport_decl =
    { source = "shell-command/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use startup::shell_startup_script;";
      root = "startup"; leaves = ["startup::shell_startup_script"] }
  let use_is_dangerous_command () : reexport_decl =
    { source = "shell-command/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use command_safety::is_dangerous_command;";
      root = "command_safety"; leaves = ["command_safety::is_dangerous_command"] }
  let all = [
    use_shell_startup_script ();
    use_is_dangerous_command ();
  ]
end

module ShellCommandSrcShellSnapshot = struct
  let use_capturedsnapshot () : reexport_decl =
    { source = "shell-command/src/shell_snapshot.rs"; visibility = "pub";
      attributes = [];
      header = "pub use capture::CapturedSnapshot;";
      root = "capture"; leaves = ["capture::CapturedSnapshot"] }
  let use_capturedstartupenvironment () : reexport_decl =
    { source = "shell-command/src/shell_snapshot.rs"; visibility = "pub";
      attributes = [];
      header = "pub use capture::CapturedStartupEnvironment;";
      root = "capture"; leaves = ["capture::CapturedStartupEnvironment"] }
  let use_snapshotcaptureoptions () : reexport_decl =
    { source = "shell-command/src/shell_snapshot.rs"; visibility = "pub";
      attributes = [];
      header = "pub use capture::SnapshotCaptureOptions;";
      root = "capture"; leaves = ["capture::SnapshotCaptureOptions"] }
  let use_snapshot_capture_script () : reexport_decl =
    { source = "shell-command/src/shell_snapshot.rs"; visibility = "pub";
      attributes = [];
      header = "pub use capture::snapshot_capture_script;";
      root = "capture"; leaves = ["capture::snapshot_capture_script"] }
  let use_snapshot_source_capture_script () : reexport_decl =
    { source = "shell-command/src/shell_snapshot.rs"; visibility = "pub";
      attributes = [];
      header = "pub use capture::snapshot_source_capture_script;";
      root = "capture"; leaves = ["capture::snapshot_source_capture_script"] }
  let use_preparedsnapshot () : reexport_decl =
    { source = "shell-command/src/shell_snapshot.rs"; visibility = "pub";
      attributes = [];
      header = "pub use credentials::PreparedSnapshot;";
      root = "credentials"; leaves = ["credentials::PreparedSnapshot"] }
  let use_snapshotcredentialenvironment () : reexport_decl =
    { source = "shell-command/src/shell_snapshot.rs"; visibility = "pub";
      attributes = [];
      header = "pub use credentials::SnapshotCredentialEnvironment;";
      root = "credentials"; leaves = ["credentials::SnapshotCredentialEnvironment"] }
  let use_prepare_snapshot_credentials () : reexport_decl =
    { source = "shell-command/src/shell_snapshot.rs"; visibility = "pub";
      attributes = [];
      header = "pub use credentials::prepare_snapshot_credentials;";
      root = "credentials"; leaves = ["credentials::prepare_snapshot_credentials"] }
  let use_snapshot_brokered_unset_env_prefix () : reexport_decl =
    { source = "shell-command/src/shell_snapshot.rs"; visibility = "pub";
      attributes = [];
      header = "pub use restore::SNAPSHOT_BROKERED_UNSET_ENV_PREFIX;";
      root = "restore"; leaves = ["restore::SNAPSHOT_BROKERED_UNSET_ENV_PREFIX"] }
  let use_snapshot_brokered_value_env_prefix () : reexport_decl =
    { source = "shell-command/src/shell_snapshot.rs"; visibility = "pub";
      attributes = [];
      header = "pub use restore::SNAPSHOT_BROKERED_VALUE_ENV_PREFIX;";
      root = "restore"; leaves = ["restore::SNAPSHOT_BROKERED_VALUE_ENV_PREFIX"] }
  let use_build_brokered_credential_exports () : reexport_decl =
    { source = "shell-command/src/shell_snapshot.rs"; visibility = "pub";
      attributes = [];
      header = "pub use restore::build_brokered_credential_exports;";
      root = "restore"; leaves = ["restore::build_brokered_credential_exports"] }
  let all = [
    use_capturedsnapshot ();
    use_capturedstartupenvironment ();
    use_snapshotcaptureoptions ();
    use_snapshot_capture_script ();
    use_snapshot_source_capture_script ();
    use_preparedsnapshot ();
    use_snapshotcredentialenvironment ();
    use_prepare_snapshot_credentials ();
    use_snapshot_brokered_unset_env_prefix ();
    use_snapshot_brokered_value_env_prefix ();
    use_build_brokered_credential_exports ();
  ]
end

module ToolsSrcJsonSchema = struct
  let use_additionalproperties () : reexport_decl =
    { source = "tools/src/json_schema.rs"; visibility = "pub";
      attributes = [];
      header = "pub use types::AdditionalProperties;";
      root = "types"; leaves = ["types::AdditionalProperties"] }
  let use_codemodeschemahint () : reexport_decl =
    { source = "tools/src/json_schema.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use types::CodeModeSchemaHint;";
      root = "types"; leaves = ["types::CodeModeSchemaHint"] }
  let use_jsonschema () : reexport_decl =
    { source = "tools/src/json_schema.rs"; visibility = "pub";
      attributes = [];
      header = "pub use types::JsonSchema;";
      root = "types"; leaves = ["types::JsonSchema"] }
  let use_jsonschemaprimitivetype () : reexport_decl =
    { source = "tools/src/json_schema.rs"; visibility = "pub";
      attributes = [];
      header = "pub use types::JsonSchemaPrimitiveType;";
      root = "types"; leaves = ["types::JsonSchemaPrimitiveType"] }
  let use_jsonschematype () : reexport_decl =
    { source = "tools/src/json_schema.rs"; visibility = "pub";
      attributes = [];
      header = "pub use types::JsonSchemaType;";
      root = "types"; leaves = ["types::JsonSchemaType"] }
  let all = [
    use_additionalproperties ();
    use_codemodeschemahint ();
    use_jsonschema ();
    use_jsonschemaprimitivetype ();
    use_jsonschematype ();
  ]
end

module ToolsSrcLib = struct
  let use_with_catalog_tool_message () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use catalog_tool_message::with_catalog_tool_message;";
      root = "catalog_tool_message"; leaves = ["catalog_tool_message::with_catalog_tool_message"] }
  let use_codemodeschemaoptions () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use code_mode::CodeModeSchemaOptions;";
      root = "code_mode"; leaves = ["code_mode::CodeModeSchemaOptions"] }
  let use_augment_tool_spec_for_code_mode () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use code_mode::augment_tool_spec_for_code_mode;";
      root = "code_mode"; leaves = ["code_mode::augment_tool_spec_for_code_mode"] }
  let use_code_mode_name_for_tool_name () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use code_mode::code_mode_name_for_tool_name;";
      root = "code_mode"; leaves = ["code_mode::code_mode_name_for_tool_name"] }
  let use_collect_code_mode_exec_prompt_tool_definitions () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use code_mode::collect_code_mode_exec_prompt_tool_definitions;";
      root = "code_mode"; leaves = ["code_mode::collect_code_mode_exec_prompt_tool_definitions"] }
  let use_collect_code_mode_tool_definitions () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use code_mode::collect_code_mode_tool_definitions;";
      root = "code_mode"; leaves = ["code_mode::collect_code_mode_tool_definitions"] }
  let use_tool_spec_to_code_mode_tool_definition () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use code_mode::tool_spec_to_code_mode_tool_definition;";
      root = "code_mode"; leaves = ["code_mode::tool_spec_to_code_mode_tool_definition"] }
  let use_codemodetoolresult () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_code_mode::CodeModeToolResult;";
      root = "codex_code_mode"; leaves = ["codex_code_mode::CodeModeToolResult"] }
  let use_toolname () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_protocol::ToolName;";
      root = "codex_protocol"; leaves = ["codex_protocol::ToolName"] }
  let use_parse_dynamic_tool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use dynamic_tool::parse_dynamic_tool;";
      root = "dynamic_tool"; leaves = ["dynamic_tool::parse_dynamic_tool"] }
  let use_functioncallerror () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use function_call_error::FunctionCallError;";
      root = "function_call_error"; leaves = ["function_call_error::FunctionCallError"] }
  let use_functionsnamespacefunctionprefixes () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use functions_namespace_function_prefixes::FunctionsNamespaceFunctionPrefixes;";
      root = "functions_namespace_function_prefixes"; leaves = ["functions_namespace_function_prefixes::FunctionsNamespaceFunctionPrefixes"] }
  let use_create_goal_tool_name () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use goal_spec::CREATE_GOAL_TOOL_NAME;";
      root = "goal_spec"; leaves = ["goal_spec::CREATE_GOAL_TOOL_NAME"] }
  let use_get_goal_tool_name () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use goal_spec::GET_GOAL_TOOL_NAME;";
      root = "goal_spec"; leaves = ["goal_spec::GET_GOAL_TOOL_NAME"] }
  let use_goals_namespace () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use goal_spec::GOALS_NAMESPACE;";
      root = "goal_spec"; leaves = ["goal_spec::GOALS_NAMESPACE"] }
  let use_update_goal_tool_name () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use goal_spec::UPDATE_GOAL_TOOL_NAME;";
      root = "goal_spec"; leaves = ["goal_spec::UPDATE_GOAL_TOOL_NAME"] }
  let use_create_create_goal_tool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use goal_spec::create_create_goal_tool;";
      root = "goal_spec"; leaves = ["goal_spec::create_create_goal_tool"] }
  let use_create_get_goal_tool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use goal_spec::create_get_goal_tool;";
      root = "goal_spec"; leaves = ["goal_spec::create_get_goal_tool"] }
  let use_create_update_goal_tool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use goal_spec::create_update_goal_tool;";
      root = "goal_spec"; leaves = ["goal_spec::create_update_goal_tool"] }
  let use_can_request_original_image_detail () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use image_detail::can_request_original_image_detail;";
      root = "image_detail"; leaves = ["image_detail::can_request_original_image_detail"] }
  let use_normalize_output_image_detail () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use image_detail::normalize_output_image_detail;";
      root = "image_detail"; leaves = ["image_detail::normalize_output_image_detail"] }
  let use_sanitize_original_image_detail () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use image_detail::sanitize_original_image_detail;";
      root = "image_detail"; leaves = ["image_detail::sanitize_original_image_detail"] }
  let use_indirectnamespaceprefixconflict () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use indirect_namespace_prefixes::IndirectNamespacePrefixConflict;";
      root = "indirect_namespace_prefixes"; leaves = ["indirect_namespace_prefixes::IndirectNamespacePrefixConflict"] }
  let use_indirectnamespaceprefixes () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use indirect_namespace_prefixes::IndirectNamespacePrefixes;";
      root = "indirect_namespace_prefixes"; leaves = ["indirect_namespace_prefixes::IndirectNamespacePrefixes"] }
  let use_additionalproperties () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use json_schema::AdditionalProperties;";
      root = "json_schema"; leaves = ["json_schema::AdditionalProperties"] }
  let use_jsonschema () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use json_schema::JsonSchema;";
      root = "json_schema"; leaves = ["json_schema::JsonSchema"] }
  let use_jsonschemaprimitivetype () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use json_schema::JsonSchemaPrimitiveType;";
      root = "json_schema"; leaves = ["json_schema::JsonSchemaPrimitiveType"] }
  let use_jsonschematype () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use json_schema::JsonSchemaType;";
      root = "json_schema"; leaves = ["json_schema::JsonSchemaType"] }
  let use_has_encrypted_arguments () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use json_schema::has_encrypted_arguments;";
      root = "json_schema"; leaves = ["json_schema::has_encrypted_arguments"] }
  let use_parse_catalog_tool_parameters () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use json_schema::parse_catalog_tool_parameters;";
      root = "json_schema"; leaves = ["json_schema::parse_catalog_tool_parameters"] }
  let use_parse_tool_input_schema () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use json_schema::parse_tool_input_schema;";
      root = "json_schema"; leaves = ["json_schema::parse_tool_input_schema"] }
  let use_parse_tool_input_schema_without_compaction () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use json_schema::parse_tool_input_schema_without_compaction;";
      root = "json_schema"; leaves = ["json_schema::parse_tool_input_schema_without_compaction"] }
  let use_mcp_call_tool_result_output_schema () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp_tool::mcp_call_tool_result_output_schema;";
      root = "mcp_tool"; leaves = ["mcp_tool::mcp_call_tool_result_output_schema"] }
  let use_parse_agent_plugin_mcp_tool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp_tool::parse_agent_plugin_mcp_tool;";
      root = "mcp_tool"; leaves = ["mcp_tool::parse_agent_plugin_mcp_tool"] }
  let use_parse_mcp_tool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use mcp_tool::parse_mcp_tool;";
      root = "mcp_tool"; leaves = ["mcp_tool::parse_mcp_tool"] }
  let use_tooloutputschema () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use output_schema::ToolOutputSchema;";
      root = "output_schema"; leaves = ["output_schema::ToolOutputSchema"] }
  let use_request_plugin_install_approval_kind_value () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_plugin_install::REQUEST_PLUGIN_INSTALL_APPROVAL_KIND_VALUE;";
      root = "request_plugin_install"; leaves = ["request_plugin_install::REQUEST_PLUGIN_INSTALL_APPROVAL_KIND_VALUE"] }
  let use_request_plugin_install_persist_always_value () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_plugin_install::REQUEST_PLUGIN_INSTALL_PERSIST_ALWAYS_VALUE;";
      root = "request_plugin_install"; leaves = ["request_plugin_install::REQUEST_PLUGIN_INSTALL_PERSIST_ALWAYS_VALUE"] }
  let use_request_plugin_install_persist_key () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_plugin_install::REQUEST_PLUGIN_INSTALL_PERSIST_KEY;";
      root = "request_plugin_install"; leaves = ["request_plugin_install::REQUEST_PLUGIN_INSTALL_PERSIST_KEY"] }
  let use_requestplugininstallargs () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_plugin_install::RequestPluginInstallArgs;";
      root = "request_plugin_install"; leaves = ["request_plugin_install::RequestPluginInstallArgs"] }
  let use_requestplugininstallmeta () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_plugin_install::RequestPluginInstallMeta;";
      root = "request_plugin_install"; leaves = ["request_plugin_install::RequestPluginInstallMeta"] }
  let use_requestplugininstallresult () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_plugin_install::RequestPluginInstallResult;";
      root = "request_plugin_install"; leaves = ["request_plugin_install::RequestPluginInstallResult"] }
  let use_build_request_plugin_install_elicitation_request () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use request_plugin_install::build_request_plugin_install_elicitation_request;";
      root = "request_plugin_install"; leaves = ["request_plugin_install::build_request_plugin_install_elicitation_request"] }
  let use_retain_tail_from_last_n_user_messages () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use response_history::retain_tail_from_last_n_user_messages;";
      root = "response_history"; leaves = ["response_history::retain_tail_from_last_n_user_messages"] }
  let use_truncate_assistant_output_text_to_token_budget () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use response_history::truncate_assistant_output_text_to_token_budget;";
      root = "response_history"; leaves = ["response_history::truncate_assistant_output_text_to_token_budget"] }
  let use_freeformtool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use responses_api::FreeformTool;";
      root = "responses_api"; leaves = ["responses_api::FreeformTool"] }
  let use_freeformtoolformat () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use responses_api::FreeformToolFormat;";
      root = "responses_api"; leaves = ["responses_api::FreeformToolFormat"] }
  let use_loadabletoolspec () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use responses_api::LoadableToolSpec;";
      root = "responses_api"; leaves = ["responses_api::LoadableToolSpec"] }
  let use_responsesapinamespace () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use responses_api::ResponsesApiNamespace;";
      root = "responses_api"; leaves = ["responses_api::ResponsesApiNamespace"] }
  let use_responsesapinamespacetool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use responses_api::ResponsesApiNamespaceTool;";
      root = "responses_api"; leaves = ["responses_api::ResponsesApiNamespaceTool"] }
  let use_responsesapitool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use responses_api::ResponsesApiTool;";
      root = "responses_api"; leaves = ["responses_api::ResponsesApiTool"] }
  let use_agent_plugin_mcp_tool_to_responses_api_tool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use responses_api::agent_plugin_mcp_tool_to_responses_api_tool;";
      root = "responses_api"; leaves = ["responses_api::agent_plugin_mcp_tool_to_responses_api_tool"] }
  let use_coalesce_loadable_tool_specs () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use responses_api::coalesce_loadable_tool_specs;";
      root = "responses_api"; leaves = ["responses_api::coalesce_loadable_tool_specs"] }
  let use_default_namespace_description () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use responses_api::default_namespace_description;";
      root = "responses_api"; leaves = ["responses_api::default_namespace_description"] }
  let use_dynamic_tool_to_responses_api_tool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use responses_api::dynamic_tool_to_responses_api_tool;";
      root = "responses_api"; leaves = ["responses_api::dynamic_tool_to_responses_api_tool"] }
  let use_mcp_tool_to_deferred_responses_api_tool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use responses_api::mcp_tool_to_deferred_responses_api_tool;";
      root = "responses_api"; leaves = ["responses_api::mcp_tool_to_deferred_responses_api_tool"] }
  let use_mcp_tool_to_responses_api_tool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use responses_api::mcp_tool_to_responses_api_tool;";
      root = "responses_api"; leaves = ["responses_api::mcp_tool_to_responses_api_tool"] }
  let use_tool_definition_to_responses_api_tool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use responses_api::tool_definition_to_responses_api_tool;";
      root = "responses_api"; leaves = ["responses_api::tool_definition_to_responses_api_tool"] }
  let use_conversationhistory () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_call::ConversationHistory;";
      root = "tool_call"; leaves = ["tool_call::ConversationHistory"] }
  let use_extensionturnitem () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_call::ExtensionTurnItem;";
      root = "tool_call"; leaves = ["tool_call::ExtensionTurnItem"] }
  let use_noopturnitememitter () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_call::NoopTurnItemEmitter;";
      root = "tool_call"; leaves = ["tool_call::NoopTurnItemEmitter"] }
  let use_toolcall () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_call::ToolCall;";
      root = "tool_call"; leaves = ["tool_call::ToolCall"] }
  let use_toolcallsource () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_call::ToolCallSource;";
      root = "tool_call"; leaves = ["tool_call::ToolCallSource"] }
  let use_toolenvironment () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_call::ToolEnvironment;";
      root = "tool_call"; leaves = ["tool_call::ToolEnvironment"] }
  let use_turnitememissionfuture () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_call::TurnItemEmissionFuture;";
      root = "tool_call"; leaves = ["tool_call::TurnItemEmissionFuture"] }
  let use_turnitememitter () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_call::TurnItemEmitter;";
      root = "tool_call"; leaves = ["tool_call::TurnItemEmitter"] }
  let use_toolenvironmentmode () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_config::ToolEnvironmentMode;";
      root = "tool_config"; leaves = ["tool_config::ToolEnvironmentMode"] }
  let use_request_user_input_available_modes () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_config::request_user_input_available_modes;";
      root = "tool_config"; leaves = ["tool_config::request_user_input_available_modes"] }
  let use_tooldefinition () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_definition::ToolDefinition;";
      root = "tool_definition"; leaves = ["tool_definition::ToolDefinition"] }
  let use_discoverableconnectorinfo () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::DiscoverableConnectorInfo;";
      root = "tool_discovery"; leaves = ["tool_discovery::DiscoverableConnectorInfo"] }
  let use_discoverableplugininfo () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::DiscoverablePluginInfo;";
      root = "tool_discovery"; leaves = ["tool_discovery::DiscoverablePluginInfo"] }
  let use_discoverabletool () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::DiscoverableTool;";
      root = "tool_discovery"; leaves = ["tool_discovery::DiscoverableTool"] }
  let use_discoverabletoolaction () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::DiscoverableToolAction;";
      root = "tool_discovery"; leaves = ["tool_discovery::DiscoverableToolAction"] }
  let use_discoverabletooltype () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::DiscoverableToolType;";
      root = "tool_discovery"; leaves = ["tool_discovery::DiscoverableToolType"] }
  let use_list_available_plugins_to_install_tool_name () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::LIST_AVAILABLE_PLUGINS_TO_INSTALL_TOOL_NAME;";
      root = "tool_discovery"; leaves = ["tool_discovery::LIST_AVAILABLE_PLUGINS_TO_INSTALL_TOOL_NAME"] }
  let use_listavailablepluginstoinstallresult () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::ListAvailablePluginsToInstallResult;";
      root = "tool_discovery"; leaves = ["tool_discovery::ListAvailablePluginsToInstallResult"] }
  let use_request_plugin_install_tool_name () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::REQUEST_PLUGIN_INSTALL_TOOL_NAME;";
      root = "tool_discovery"; leaves = ["tool_discovery::REQUEST_PLUGIN_INSTALL_TOOL_NAME"] }
  let use_requestplugininstallentry () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::RequestPluginInstallEntry;";
      root = "tool_discovery"; leaves = ["tool_discovery::RequestPluginInstallEntry"] }
  let use_tool_search_default_limit () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::TOOL_SEARCH_DEFAULT_LIMIT;";
      root = "tool_discovery"; leaves = ["tool_discovery::TOOL_SEARCH_DEFAULT_LIMIT"] }
  let use_tool_search_tool_name () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::TOOL_SEARCH_TOOL_NAME;";
      root = "tool_discovery"; leaves = ["tool_discovery::TOOL_SEARCH_TOOL_NAME"] }
  let use_toolsearchsourceinfo () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::ToolSearchSourceInfo;";
      root = "tool_discovery"; leaves = ["tool_discovery::ToolSearchSourceInfo"] }
  let use_collect_request_plugin_install_entries () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::collect_request_plugin_install_entries;";
      root = "tool_discovery"; leaves = ["tool_discovery::collect_request_plugin_install_entries"] }
  let use_filter_request_plugin_install_discoverable_tools_for_client () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_discovery::filter_request_plugin_install_discoverable_tools_for_client;";
      root = "tool_discovery"; leaves = ["tool_discovery::filter_request_plugin_install_discoverable_tools_for_client"] }
  let use_borrowedtoolcall () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_executor::BorrowedToolCall;";
      root = "tool_executor"; leaves = ["tool_executor::BorrowedToolCall"] }
  let use_toolexecutor () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_executor::ToolExecutor;";
      root = "tool_executor"; leaves = ["tool_executor::ToolExecutor"] }
  let use_toolexecutorfuture () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_executor::ToolExecutorFuture;";
      root = "tool_executor"; leaves = ["tool_executor::ToolExecutorFuture"] }
  let use_toolexposure () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_executor::ToolExposure;";
      root = "tool_executor"; leaves = ["tool_executor::ToolExposure"] }
  let use_toolexposures () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_executor::ToolExposures;";
      root = "tool_executor"; leaves = ["tool_executor::ToolExposures"] }
  let use_toolinput () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_executor::ToolInput;";
      root = "tool_executor"; leaves = ["tool_executor::ToolInput"] }
  let use_jsontooloutput () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_output::JsonToolOutput;";
      root = "tool_output"; leaves = ["tool_output::JsonToolOutput"] }
  let use_tooloutput () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_output::ToolOutput;";
      root = "tool_output"; leaves = ["tool_output::ToolOutput"] }
  let use_toolpayload () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_payload::ToolPayload;";
      root = "tool_payload"; leaves = ["tool_payload::ToolPayload"] }
  let use_toolsearchentry () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_search::ToolSearchEntry;";
      root = "tool_search"; leaves = ["tool_search::ToolSearchEntry"] }
  let use_toolsearchinfo () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_search::ToolSearchInfo;";
      root = "tool_search"; leaves = ["tool_search::ToolSearchInfo"] }
  let use_deferred_namespace () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_search::deferred_namespace;";
      root = "tool_search"; leaves = ["tool_search::deferred_namespace"] }
  let use_responsesapiwebsearchfilters () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_spec::ResponsesApiWebSearchFilters;";
      root = "tool_spec"; leaves = ["tool_spec::ResponsesApiWebSearchFilters"] }
  let use_responsesapiwebsearchuserlocation () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_spec::ResponsesApiWebSearchUserLocation;";
      root = "tool_spec"; leaves = ["tool_spec::ResponsesApiWebSearchUserLocation"] }
  let use_toolspec () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_spec::ToolSpec;";
      root = "tool_spec"; leaves = ["tool_spec::ToolSpec"] }
  let use_create_tools_json_for_responses_api () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_spec::create_tools_json_for_responses_api;";
      root = "tool_spec"; leaves = ["tool_spec::create_tools_json_for_responses_api"] }
  let use_create_tools_json_for_responses_lite () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_spec::create_tools_json_for_responses_lite;";
      root = "tool_spec"; leaves = ["tool_spec::create_tools_json_for_responses_lite"] }
  let use_create_tools_raw_json_for_responses_api () : reexport_decl =
    { source = "tools/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use tool_spec::create_tools_raw_json_for_responses_api;";
      root = "tool_spec"; leaves = ["tool_spec::create_tools_raw_json_for_responses_api"] }
  let all = [
    use_with_catalog_tool_message ();
    use_codemodeschemaoptions ();
    use_augment_tool_spec_for_code_mode ();
    use_code_mode_name_for_tool_name ();
    use_collect_code_mode_exec_prompt_tool_definitions ();
    use_collect_code_mode_tool_definitions ();
    use_tool_spec_to_code_mode_tool_definition ();
    use_codemodetoolresult ();
    use_toolname ();
    use_parse_dynamic_tool ();
    use_functioncallerror ();
    use_functionsnamespacefunctionprefixes ();
    use_create_goal_tool_name ();
    use_get_goal_tool_name ();
    use_goals_namespace ();
    use_update_goal_tool_name ();
    use_create_create_goal_tool ();
    use_create_get_goal_tool ();
    use_create_update_goal_tool ();
    use_can_request_original_image_detail ();
    use_normalize_output_image_detail ();
    use_sanitize_original_image_detail ();
    use_indirectnamespaceprefixconflict ();
    use_indirectnamespaceprefixes ();
    use_additionalproperties ();
    use_jsonschema ();
    use_jsonschemaprimitivetype ();
    use_jsonschematype ();
    use_has_encrypted_arguments ();
    use_parse_catalog_tool_parameters ();
    use_parse_tool_input_schema ();
    use_parse_tool_input_schema_without_compaction ();
    use_mcp_call_tool_result_output_schema ();
    use_parse_agent_plugin_mcp_tool ();
    use_parse_mcp_tool ();
    use_tooloutputschema ();
    use_request_plugin_install_approval_kind_value ();
    use_request_plugin_install_persist_always_value ();
    use_request_plugin_install_persist_key ();
    use_requestplugininstallargs ();
    use_requestplugininstallmeta ();
    use_requestplugininstallresult ();
    use_build_request_plugin_install_elicitation_request ();
    use_retain_tail_from_last_n_user_messages ();
    use_truncate_assistant_output_text_to_token_budget ();
    use_freeformtool ();
    use_freeformtoolformat ();
    use_loadabletoolspec ();
    use_responsesapinamespace ();
    use_responsesapinamespacetool ();
    use_responsesapitool ();
    use_agent_plugin_mcp_tool_to_responses_api_tool ();
    use_coalesce_loadable_tool_specs ();
    use_default_namespace_description ();
    use_dynamic_tool_to_responses_api_tool ();
    use_mcp_tool_to_deferred_responses_api_tool ();
    use_mcp_tool_to_responses_api_tool ();
    use_tool_definition_to_responses_api_tool ();
    use_conversationhistory ();
    use_extensionturnitem ();
    use_noopturnitememitter ();
    use_toolcall ();
    use_toolcallsource ();
    use_toolenvironment ();
    use_turnitememissionfuture ();
    use_turnitememitter ();
    use_toolenvironmentmode ();
    use_request_user_input_available_modes ();
    use_tooldefinition ();
    use_discoverableconnectorinfo ();
    use_discoverableplugininfo ();
    use_discoverabletool ();
    use_discoverabletoolaction ();
    use_discoverabletooltype ();
    use_list_available_plugins_to_install_tool_name ();
    use_listavailablepluginstoinstallresult ();
    use_request_plugin_install_tool_name ();
    use_requestplugininstallentry ();
    use_tool_search_default_limit ();
    use_tool_search_tool_name ();
    use_toolsearchsourceinfo ();
    use_collect_request_plugin_install_entries ();
    use_filter_request_plugin_install_discoverable_tools_for_client ();
    use_borrowedtoolcall ();
    use_toolexecutor ();
    use_toolexecutorfuture ();
    use_toolexposure ();
    use_toolexposures ();
    use_toolinput ();
    use_jsontooloutput ();
    use_tooloutput ();
    use_toolpayload ();
    use_toolsearchentry ();
    use_toolsearchinfo ();
    use_deferred_namespace ();
    use_responsesapiwebsearchfilters ();
    use_responsesapiwebsearchuserlocation ();
    use_toolspec ();
    use_create_tools_json_for_responses_api ();
    use_create_tools_json_for_responses_lite ();
    use_create_tools_raw_json_for_responses_api ();
  ]
end

let all_decls =
  List.concat [
    ApplyPatchSrcLib.all;
    ExecServerProtocolSrcLib.all;
    ExecServerProtocolSrcProtocol.all;
    ExecpolicySrcLib.all;
    ExtGoalSrcLib.all;
    FileSearchSrcLib.all;
    FileSystemSrcLib.all;
    GitUtilsSrcInfo.all;
    GitUtilsSrcLib.all;
    ShellCommandSrcCommandSafetyIsDangerousCommand.all;
    ShellCommandSrcCommandSafetyMod.all;
    ShellCommandSrcLib.all;
    ShellCommandSrcShellSnapshot.all;
    ToolsSrcJsonSchema.all;
    ToolsSrcLib.all;
  ]
let total_leaves = total_leaves_of all_decls
