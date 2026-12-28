(* Differential-loop scan registry expansion: permission-policy
   queries, response-item content projection, state runtime
   record stores (T2 protocol; transcription only, hard rule
   until 2026-12-24 07:36 CST: NO comparison execution,
   registration only).

   Earlier registries total 216 surfaces. This module registers
   the surfaces made auditable by the policy-queries /
   content-projection / record-stores transcription round:
   36 new entries, mirrored in COVERAGE.md; keep the two in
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
   Codex_scan_registry_message_families; ococ has no codex
   differential registry; no dune dependency on the ococ
   library. Paths/names verbatim (copy-first). *)

module Scan_registry = Codex_differential_scan_registry
module Scan_message_families = Codex_scan_registry_message_families

open Scan_registry

let e name upstream occx method_ delta notes : scan_entry =
  { se_name = name; se_upstream = upstream; se_occx_module = occx;
    se_method = method_; se_version_delta = delta; se_notes = notes }

let scan_registry_policy_records : scan_entry list =
  [ e "filename-norm standing scan"
      "occx/lib/protocol/*.ml filenames"
      "Codex_scan_registry_policy_records" Golden_files "none known"
      "drive: list protocol filenames each round; expect zero serial/index/round/part/tail/longtail/deep/misc/extra names, semantic class names only";
    e "sandbox permissions predicates"
      "protocol/src/models.rs SandboxPermissions"
      "Codex_permissions_policy_queries" Oracle_bytes "none known"
      "drive: three variants; expect escalated/override/additional predicate triples";
    e "entry legacy writable path"
      "protocol/src/permissions.rs legacy_writable_path"
      "Codex_permissions_policy_queries" Oracle_bytes "none known"
      "drive: writable/read/deny path, special, glob, relative path; expect projection or error arm";
    e "grants root write entry form"
      "protocol/src/permissions.rs grants_root_write"
      "Codex_permissions_policy_queries" Oracle_bytes "same-target modelled"
      "drive: root write with same-root deny, child deny, drive path; expect grant decision";
    e "denied restrictions convention"
      "protocol/src/permissions.rs has_denied_read_restrictions_for_convention"
      "Codex_permissions_policy_queries" Oracle_bytes "none known"
      "drive: slash-tmp deny under posix/windows/unknown, inherited deny; expect restriction flag";
    e "full disk write narrowing"
      "protocol/src/permissions.rs has_write_narrowing_entries"
      "Codex_permissions_policy_queries" Oracle_bytes "none known"
      "drive: root write plus shadowed read, glob deny, minimal/unknown specials; expect full-disk flag";
    e "workspace write template"
      "protocol/src/permissions.rs workspace_write_template"
      "Codex_permissions_policy_queries" Golden_files "none known"
      "drive: exclude tmpdir/slash-tmp combinations, explicit metadata rule; expect entry list order";
    e "workspace write metadata carveouts"
      "protocol/src/permissions.rs default_read_only_subpaths_for_writable_root"
      "Codex_permissions_policy_queries" State_compare "fs probe injected"
      "drive: git dir/file pointer, agents/codex/aws present/absent, missing codex; expect carveout list";
    e "preserve deny restrictions"
      "protocol/src/permissions.rs preserve_deny_read_restrictions_from"
      "Codex_permissions_policy_queries" State_compare "none known"
      "drive: unrestricted plus denies, restricted dedup, glob depth fallback; expect merged policy";
    e "read deny matcher constructors"
      "protocol/src/permissions.rs ReadDenyMatcher"
      "Codex_permissions_policy_queries" Oracle_bytes "glob modelled"
      "drive: no deny, invalid glob fail-closed vs return-error, relative cwd; expect matcher or error";
    e "local read write matchers"
      "protocol/src/permissions.rs local_read_path_matcher/can_write_local_path_with_cwd"
      "Codex_permissions_policy_queries" Oracle_bytes "none known"
      "drive: deny glob over readable root, inherited metadata root; expect per-path decisions";
    e "additional roots widening"
      "protocol/src/permissions.rs with_additional_readable/writable_roots"
      "Codex_permissions_policy_queries" State_compare "none known"
      "drive: already-readable root, full-disk read, nested writable; expect appended entries only";
    e "legacy policy projection"
      "protocol/src/permissions.rs to_legacy_sandbox_policy_with_projection"
      "Codex_permissions_policy_queries" Oracle_bytes "none known"
      "drive: cwd/remote/template projections, inherited boundary, outside-workspace write; expect legacy policy or wording";
    e "semantic equivalence signature"
      "protocol/src/permissions.rs is_semantically_equivalent_to"
      "Codex_permissions_policy_queries" State_compare "enforcement modelled"
      "drive: reordered entries, glob depth difference, differing carveout; expect equivalence flag";
    e "direct runtime enforcement need"
      "protocol/src/permissions.rs needs_direct_runtime_enforcement"
      "Codex_permissions_policy_queries" State_compare "fs probe injected"
      "drive: legacy-expressible vs deny-glob vs protected-name policies; expect enforcement flag";
    e "profile intersect read only"
      "protocol/src/models.rs intersect_with_read_only"
      "Codex_permissions_policy_queries" Oracle_bytes "none known"
      "drive: managed restricted/unrestricted, disabled, external; expect profile or none";
    e "profile legacy label template"
      "protocol/src/models.rs legacy_sandbox_policy_label/to_legacy_sandbox_policy_template"
      "Codex_permissions_policy_queries" Oracle_bytes "none known"
      "drive: full-disk, workspace intent, read-only, unrepresentable template; expect label or error wording";
    e "compatibility sandbox policy"
      "protocol/src/permissions.rs compatibility/remote_compatibility"
      "Codex_permissions_policy_queries" Oracle_bytes "temp grants modelled"
      "drive: unresolved tmpdir/slash-tmp grants, remote fixed roots; expect workspace-write fallback flags";
    e "profile snapshot binding"
      "protocol/src/permission_profile_snapshot.rs"
      "Codex_permissions_policy_queries" State_compare "none known"
      "drive: legacy/active/session snapshots with roots; expect identity and root list";
    e "response item audio projection"
      "protocol/src/models.rs audio_parts/file_audio_ids"
      "Codex_response_item_content_projection" Oracle_bytes "none known"
      "drive: message and tool-output audio inline/file mixes; expect indexed parts and file ids";
    e "response item encrypted clearing"
      "protocol/src/models.rs clear_encrypted_content"
      "Codex_response_item_content_projection" Oracle_bytes "none known"
      "drive: every variant; expect optional fields none, compaction empty, others untouched";
    e "response item identity"
      "protocol/src/models.rs item_type/id/set_id/id_prefix"
      "Codex_response_item_content_projection" Golden_files "none known"
      "drive: every variant set/clear id; expect type names and prefixes";
    e "passthrough clearing collapse"
      "protocol/src/models.rs clear_content_item_kinds/metadata"
      "Codex_response_item_content_projection" State_compare "none known"
      "drive: kinds-only, metadata-only, turn-id retained; expect collapse to none only at default";
    e "create time stamping"
      "protocol/src/models.rs set_create_time_if_missing"
      "Codex_response_item_content_projection" State_compare "none known"
      "drive: user/developer/assistant messages, tool outputs, existing time; expect stamp decision";
    e "media label tags"
      "protocol/src/models.rs image/audio tag helpers"
      "Codex_response_item_content_projection" Oracle_bytes "none known"
      "drive: local open tags with path, plain tags, text media; expect opening/closing decisions";
    e "local image content items"
      "protocol/src/models.rs local_image_content_items_with_label_number"
      "Codex_response_item_content_projection" Oracle_bytes "decoder injected"
      "drive: labelled/unlabelled success, invalid/unsupported/read errors; expect item list or placeholder wording";
    e "call tool result payload"
      "protocol/src/models.rs CallToolResult::as_function_call_output_payload"
      "Codex_response_item_content_projection" Oracle_bytes "none known"
      "drive: encrypted content, structured null/text, preserve-both fallback dedup; expect payload body and success";
    e "project cursor and list query"
      "state/src/runtime/projects.rs project_cursor/parse/list query"
      "Codex_state_runtime_record_stores" Oracle_bytes "none known"
      "drive: legacy and v1 cursors, null recency, mismatched sort, oversized cursor; expect anchor or wording";
    e "project mutation decisions"
      "state/src/runtime/projects.rs create/update/move/delete"
      "Codex_state_runtime_record_stores" State_compare "uuid/clock injected"
      "drive: idempotency replay, unchanged update, move no-op/self/append; expect plans and outcomes";
    e "queue reorder and caps"
      "state/src/runtime/queued_items.rs"
      "Codex_state_runtime_record_stores" State_compare "none known"
      "drive: enqueue at cap, reorder exact/missing/duplicate ids; expect orders above max or wording";
    e "attachment validation cursors"
      "state/src/runtime/thread_attachments.rs"
      "Codex_state_runtime_record_stores" Oracle_bytes "none known"
      "drive: blank/oversized type/key/payload, cursor identity mismatch, page bounds; expect validation wording";
    e "section ordering arithmetic"
      "state/src/runtime/thread_section_order.rs"
      "Codex_state_runtime_record_stores" State_compare "none known"
      "drive: midpoint/head/append positions, exhausted gap renumber, pinned rename/delete; expect positions or wording";
    e "read state publish cas"
      "state/src/runtime/thread_read_state.rs"
      "Codex_state_runtime_record_stores" State_compare "revision injected"
      "drive: initial revision, stale expected revision, publish same/new turn; expect applied/conflict/unavailable";
    e "remote enrollment upsert"
      "state/src/runtime/remote_control.rs"
      "Codex_state_runtime_record_stores" State_compare "none known"
      "drive: none vs named client key, re-enroll preserving enabled flag; expect key encoding and plan";
    e "rollout migration frontier"
      "state/src/runtime/rollout_migration.rs"
      "Codex_state_runtime_record_stores" State_compare "none known"
      "drive: advance/backward/equal cursor, skip upsert/remove; expect monotonic decision";
    e "external import history records"
      "state/src/runtime/external_agent_config_imports.rs"
      "Codex_state_runtime_record_stores" Golden_files "none known"
      "drive: success/failure records with missing optional fields; expect JSON round-trip shape";
    e "guardian feedback retention"
      "state/src/runtime/guardian_feedback.rs"
      "Codex_state_runtime_record_stores" State_compare "none known"
      "drive: per-thread cap, global count cap, byte cap boundary; expect retained oldest-first list";
  ]

let scan_registry_policy_records_count =
  List.length scan_registry_policy_records

let scan_registry_all =
  Scan_message_families.scan_registry_all @ scan_registry_policy_records

let scan_registry_all_count = List.length scan_registry_all
