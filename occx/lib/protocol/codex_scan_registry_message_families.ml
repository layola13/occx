(* Differential-loop scan registry expansion: field-level
   model-message families, permissions-instructions
   composition, multi-agent role assembly (T2 protocol;
   transcription only, hard rule until 2026-12-24 07:36 CST:
   NO comparison execution, registration only).

   Earlier registries total 188 surfaces. This module
   registers the surfaces made auditable by the message-
   families / permissions-composition transcription round:
   28 new entries, mirrored in COVERAGE.md; keep the two in
   sync. Every verdict not-run. Notes name the concrete drive
   input and the expected surface to diff.

   Standing entry (user rule, every round): filename-norm
   scan -- no serial/index/round-numbered or non-semantic
   filenames (roundNN, _rNN, partN, _N, vN suffixes, tail/
   longtail/deep/misc/extra style suffixes) may remain in
   occx/lib/protocol; filenames must be true semantic class/
   module names. Re-check each round before reporting.

   Reuse: entry/verdict shapes from
   Codex_differential_scan_registry, combined registry from
   Codex_scan_registry_prompts_state; ococ has no codex
   differential registry; no dune dependency on the ococ
   library. Paths/names verbatim (copy-first). *)

module Scan_registry = Codex_differential_scan_registry
module Scan_prompts_state = Codex_scan_registry_prompts_state

open Scan_registry

let e name upstream occx method_ delta notes : scan_entry =
  { se_name = name; se_upstream = upstream; se_occx_module = occx;
    se_method = method_; se_version_delta = delta; se_notes = notes }

let scan_registry_message_families : scan_entry list =
  [ e "filename-norm standing scan"
      "occx/lib/protocol/*.ml filenames"
      "Codex_scan_registry_message_families" Golden_files "none known"
      "drive: list protocol filenames each round; expect zero serial/index/round/part/tail/longtail/deep/misc/extra names, semantic class names only";
    e "apps usage instructions bound"
      "prompts/src/model_messages/apps.rs"
      "Codex_model_message_families" Oracle_bytes "none known"
      "drive: empty override, 800/801-byte, blank, absent with server name; expect text + catalog_override flag";
    e "collaboration mode resolution + templates"
      "prompts/src/model_messages/collaboration.rs + collaboration-mode-templates"
      "Codex_model_message_families" Golden_files "none known"
      "drive: catalog initial/default/plan vs bundled; expect source identity and template bytes verbatim";
    e "auto-review family resolution"
      "prompts/src/model_messages/guardian.rs ResolvedAutoReviewMessages"
      "Codex_model_message_families" Oracle_bytes "none known"
      "drive: each field catalog vs bundled, deny threshold present/absent; expect resolved record";
    e "guardian classifier family selection"
      "prompts/src/model_messages/guardian.rs classifier_instructions"
      "Codex_model_message_families" Oracle_bytes "none known"
      "drive: guardian_v2 classifier present/absent/empty; expect catalog or bundled template";
    e "incremental tool messages bounds"
      "prompts/src/model_messages/incremental_tools.rs"
      "Codex_model_message_families" Oracle_bytes "none known"
      "drive: 512/513-byte fields, blank direct-namespace headers, empty others; expect per-field fallback";
    e "plugin generic wording validation"
      "prompts/src/model_messages/plugins.rs generic_plugin"
      "Codex_model_message_families" Oracle_bytes "none known"
      "drive: oversized/blank/control/marker intro and usage independently; expect fallback + override flag";
    e "plugin selected templates validation"
      "prompts/src/model_messages/plugins.rs selected_plugin"
      "Codex_model_message_families" Oracle_bytes "none known"
      "drive: missing/duplicate placeholder, stray braces, separators, markers; expect bundled per field";
    e "plugin recommendations intro"
      "prompts/src/model_messages/plugins.rs plugin_recommendations"
      "Codex_model_message_families" Oracle_bytes "none known"
      "drive: valid/invalid catalog intro; expect resolved intro";
    e "multi-agent role/mode resolution"
      "prompts/src/model_messages/multi_agent.rs"
      "Codex_model_message_families" Oracle_bytes "none known"
      "drive: V2/V3 defaults, catalog root/subagent/explicit/proactive, empty hint; expect source identity";
    e "multi-agent for-roles V3 gating"
      "prompts/src/model_messages/multi_agent.rs for_roles"
      "Codex_model_message_families" State_compare "none known"
      "drive: V3 with model declaring V2/V3/none, tools_in_code_mode passthrough; expect catalog use or bundled";
    e "approval family resolution"
      "prompts/src/model_messages/permissions.rs ResolvedApprovalMessages"
      "Codex_model_message_families" Oracle_bytes "none known"
      "drive: empty-string overrides, auto-review fallback to bundled on-request; expect source identity";
    e "permission family resolution"
      "prompts/src/model_messages/permissions.rs ResolvedPermissionMessages"
      "Codex_model_message_families" Oracle_bytes "none known"
      "drive: each template catalog vs bundled, approved-prefixes trim_end, omitted empty bundled; expect records";
    e "tool family selectors"
      "prompts/src/model_messages.rs history/notes/context/confirmation/mcp/code-mode"
      "Codex_model_message_families" State_compare "none known"
      "drive: sparse catalog nesting at each level; expect selector presence/absence";
    e "multi-agent tool by-name selection"
      "protocol/src/openai_models.rs MultiAgentToolMessages::by_name"
      "Codex_model_message_families" Oracle_bytes "none known"
      "drive: all sixteen names plus unknown, empty description override; expect selected tool message";
    e "description prefix budget over maps"
      "prompts/src/model_messages.rs validate_description_prefix_budget"
      "Codex_model_message_families" Oracle_bytes
      "unicode trim modelled"
      "drive: four prefix maps, trimmed totals, custom/absent limit; expect exact error wording";
    e "permissions path byte budget"
      "prompts/src/permissions_instructions.rs from_resolved bounded_paths"
      "Codex_permissions_instructions_composition" Oracle_bytes "none known"
      "drive: roots/denied paths/globs crossing 32KiB budget, later short entry fits; expect omission + sentence";
    e "permissions suppressed roots budget refund"
      "prompts/src/permissions_instructions.rs roots_suppressed"
      "Codex_permissions_instructions_composition" State_compare "none known"
      "drive: empty writable-root(s) override with 1 vs many roots, denied reads near budget; expect refund";
    e "permissions sandbox section rendering"
      "prompts/src/permissions_instructions.rs sandbox_text"
      "Codex_permissions_instructions_composition" Oracle_bytes
      "template parse modelled"
      "drive: three modes x network, catalog literal substitution, empty catalog; expect section bytes";
    e "permissions approval section selection"
      "prompts/src/permissions_instructions.rs approval_text"
      "Codex_permissions_instructions_composition" Oracle_bytes "none known"
      "drive: never/unless-trusted/on-request x reviewer, catalog vs bundled, tool/exec flags; expect sections";
    e "permissions full-access never special case"
      "prompts/src/permissions_instructions.rs from_resolved match"
      "Codex_permissions_instructions_composition" Oracle_bytes "none known"
      "drive: danger-full-access+enabled+never bundled vs catalog never vs restricted; expect special text only bundled";
    e "permissions catalog prefixes alongside approval"
      "prompts/src/permissions_instructions.rs approval_text catalog arm"
      "Codex_permissions_instructions_composition" Oracle_bytes "none known"
      "drive: catalog approval + catalog/bundled prefix template, empty approval text; expect joined or approval only";
    e "granular approval categories"
      "prompts/src/permissions_instructions.rs granular_instructions"
      "Codex_permissions_instructions_composition" Oracle_bytes "none known"
      "drive: all category flag combinations, request-permissions tool on/off, prefixes; expect category lists + sections";
    e "approved prefixes formatting limits"
      "protocol/src/models.rs format_allow_prefixes"
      "Codex_permissions_instructions_composition" Oracle_bytes
      "json quoting modelled"
      "drive: sort order ties, 100/101 prefixes, 5000-char cut with multibyte; expect rendered list + marker";
    e "bounded heading validation"
      "prompts/src/permissions_instructions/approval_instructions.rs"
      "Codex_permissions_instructions_composition" Oracle_bytes
      "unicode control modelled"
      "drive: 500/501-byte, control, braces, separators, markers, saved-prefix heading; expect heading use or bundled";
    e "writable roots sentence rendering"
      "prompts/src/permissions_instructions/writable_roots.rs"
      "Codex_permissions_instructions_composition" Oracle_bytes "none known"
      "drive: singular/plural, empty override, invalid template shapes, oversized sentence; expect sentence or none";
    e "denied reads presentation bounds"
      "prompts/src/permissions_instructions/path_warnings.rs"
      "Codex_permissions_instructions_composition" Oracle_bytes "none known"
      "drive: paths+globs, catalog template valid/invalid/oversized, omitted wording; expect facts + presentation";
    e "multi-agent composed role body + markers"
      "prompts/src/multi_agent_instructions.rs + context-fragments fragment.rs"
      "Codex_multi_agent_role_instructions" Golden_files "none known"
      "drive: V2/V3, code-mode tools, wait/override flags, configured marked/unmarked, concurrency-only; expect body + marker wrapping";
  ]

let scan_registry_message_families_count =
  List.length scan_registry_message_families

let scan_registry_all =
  Scan_prompts_state.scan_registry_all @ scan_registry_message_families

let scan_registry_all_count = List.length scan_registry_all
