(* Differential scan registry: owning-crate census +
   filesystem facts + model-catalog precision (T2 protocol
   round 26; registration only, not-run). Earlier registries
   total 291 surfaces; this module adds 34 entries mirrored
   in COVERAGE.md. Standing entry: filename-norm scan,
   semantic class names only. Reuse entry/verdict shapes
   from Codex_differential_scan_registry and the combined
   registry from Codex_scan_registry_thread_workers; no
   ocaml_opencode_lib dependency. *)
module Scan_registry = Codex_differential_scan_registry
module Scan_thread_workers = Codex_scan_registry_thread_workers
open Scan_registry
let e name upstream occx method_ delta notes : scan_entry =
  { se_name = name; se_upstream = upstream; se_occx_module = occx;
    se_method = method_; se_version_delta = delta; se_notes = notes }
let scan_registry_census_precision : scan_entry list =
  [ e "filename-norm standing scan" "occx/lib/protocol/*.ml filenames"
      "Codex_scan_registry_census_precision" Golden_files "none known" "drive: list protocol filenames; expect zero serial/index/round/part/tail/longtail/deep/misc/extra names";
    e "owning crate census counts" "protocol/history/rollout/state/prompts/utils subcrates file+pub-fn census"
      "Codex_owning_crate_census" Golden_files "lexical fn count" "drive: recount upstream 52baeae; expect table totals owning 211 non-test files, 1416 pub fns";
    e "residual verdict classification" "round-25 honest list surfaces"
      "Codex_owning_crate_census" State_compare "none known" "drive: read verdicts; expect zero semantic-remaining, rest byte-verify/host/integrator/version-delta/other-track";
    e "io error kind naming" "std::io::ErrorKind from errno"
      "Codex_permissions_filesystem_facts" Oracle_bytes "none known" "drive: ENOENT/ENOTDIR/ELOOP/ENAMETOOLONG/EACCES; expect NotFound/NotADirectory/FilesystemLoop/InvalidFilename/PermissionDenied";
    e "metadata facts symlink dir file" "std::fs metadata/symlink_metadata, Path::is_dir/is_file/is_symlink"
      "Codex_permissions_filesystem_facts" State_compare "none known" "drive: dir/file/link-to-dir/dangling/fifo/missing; expect regular-file-only is_file, dangling false";
    e "try exists eloop drop" "protocol/src/permissions.rs prepared-entry filter"
      "Codex_permissions_filesystem_facts" State_compare "linux arm" "drive: looping write grant native+protect vs other arms; expect drop only linux native protect";
    e "prepare mounts exists filter" "permissions.rs RootResolution::PrepareLinuxMounts filter"
      "Codex_permissions_filesystem_facts" State_compare "none known" "drive: missing write root vs read entry; expect write dropped, read kept";
    e "read to string utf8 gate" "std::fs::read_to_string"
      "Codex_permissions_filesystem_facts" Oracle_bytes "none known" "drive: valid/invalid utf8/missing; expect InvalidData wording arm";
    e "absolutize normalize path" "utils/absolute-path/src/absolutize.rs"
      "Codex_permissions_filesystem_facts" Oracle_bytes "windows arm data" "drive: dots/parent-above-root/empty/relative base; expect normalized absolute";
    e "maybe expand home directory" "utils/absolute-path AbsolutePathBuf::maybe_expand_home_directory"
      "Codex_permissions_filesystem_facts" Oracle_bytes "none known" "drive: tilde/tilde-slash/tilde-user/no home; expect expand only first two";
    e "from absolute path checked" "utils/absolute-path from_absolute_path_checked"
      "Codex_permissions_filesystem_facts" Oracle_bytes "none known" "drive: relative vs absolute; expect InvalidInput path-is-not-absolute wording";
    e "canonicalize preserving symlinks" "utils/absolute-path canonicalize_preserving_symlinks"
      "Codex_permissions_filesystem_facts" State_compare "round-14 helper delta" "drive: nested symlink vs top-level alias vs missing; expect logical preserved only nested";
    e "canonicalize existing preserving" "utils/absolute-path canonicalize_existing_preserving_symlinks"
      "Codex_permissions_filesystem_facts" State_compare "none known" "drive: missing path; expect error propagates unlike preserving form";
    e "normalize system aliases" "utils/absolute-path/src/system_aliases.rs"
      "Codex_permissions_filesystem_facts" State_compare "macos alias shape" "drive: top-level link/missing top/suffix link; expect only top resolved, missing ok";
    e "normalize effective absolute path" "protocol/src/permissions.rs normalize_effective_absolute_path"
      "Codex_permissions_filesystem_facts" State_compare "none known" "drive: existing ancestor + missing suffix; expect canonical prefix, verbatim suffix";
    e "tmpdir slash tmp special facts" "permissions.rs resolve_file_system_special_path Tmpdir/SlashTmp"
      "Codex_permissions_filesystem_facts" State_compare "env injected" "drive: TMPDIR unset/empty/relative, /tmp dir gate; expect none/some arms";
    e "gitdir pointer host facts" "permissions.rs is_git_pointer_file/read_gitdir_pointer/resolve_gitdir_from_file"
      "Codex_permissions_filesystem_facts" Oracle_bytes "log wording" "drive: pointer/mismatch/empty/missing target/read error; expect gitdir or none + log line";
    e "default read only subpaths host" "permissions.rs default_read_only_subpaths_for_writable_root"
      "Codex_permissions_filesystem_facts" State_compare "none known" "drive: .git dir/file+pointer, .agents/.codex/.aws present/absent; expect order+dedup";
    e "ambient nested project facts" "permissions.rs ambient metadata retain"
      "Codex_permissions_filesystem_facts" State_compare "none known" "drive: nested project under physical root, canonical subpath escape; expect retain/drop";
    e "host probe wiring" "protected_targets fs_probe + policy_queries metadata_probe"
      "Codex_permissions_filesystem_facts" State_compare "none known" "drive: run decision logic on host probes; expect same verdicts as injected doubles";
    e "missing prefix physical path host" "permissions/protected_targets.rs missing_prefix/physical_path"
      "Codex_permissions_filesystem_facts" State_compare "none known" "drive: absent/InvalidFilename prefix proof; expect missing prefix + resolved existing part";
    e "service tier request values" "protocol/src/config_types.rs ServiceTier"
      "Codex_model_catalog_precision" Oracle_bytes "none known" "drive: fast/priority/flex/default/unknown; expect request values + from_request_value";
    e "preset supports fast mode" "openai_models.rs ModelPreset::supports_fast_mode"
      "Codex_model_catalog_precision" Oracle_bytes "none known" "drive: priority tier vs fast speed tier vs neither; expect bool";
    e "info supports service tier flex" "openai_models.rs ModelInfo::supports_service_tier"
      "Codex_model_catalog_precision" Oracle_bytes "none known" "drive: flex unadvertised, advertised tier, unknown; expect flex always true";
    e "service tier for request" "openai_models.rs ModelInfo::service_tier_for_request"
      "Codex_model_catalog_precision" Oracle_bytes "none known" "drive: default sentinel/unsupported/supported/none; expect kept only supported non-default";
    e "filter by auth" "openai_models.rs ModelPreset::filter_by_auth"
      "Codex_model_catalog_precision" State_compare "none known" "drive: chatgpt mode on/off; expect all vs api-supported only";
    e "mark default picker visibility" "openai_models.rs mark_default_by_picker_visibility"
      "Codex_model_catalog_precision" State_compare "none known" "drive: picker-visible later/none visible/empty; expect single default";
    e "skill catalog layout grouped" "openai_models.rs SkillCatalogLayout::is_grouped"
      "Codex_model_catalog_precision" Oracle_bytes "none known" "drive: legacy/descriptions/descriptions_and_names/absent; expect grouped bool";
    e "cost budget effective refresh" "openai_models.rs PersistentCostBudget::effective_refresh_interval_seconds"
      "Codex_model_catalog_precision" Oracle_bytes "none known" "drive: zero/absent/positive; expect none/none/some";
    e "usable window saturating" "openai_models.rs ModelInfo::usable_context_window"
      "Codex_model_catalog_precision" Oracle_bytes "wrap delta in older helper" "drive: huge window x percent; expect saturating_mul/100";
    e "legacy base promotion" "openai_models.rs deserialize_model_infos_with_legacy_base"
      "Codex_model_catalog_precision" Oracle_bytes "none known" "drive: legacy only/canonical only/both/neither; expect promotion or missing-template error wording";
    e "preset of model info" "openai_models.rs From<ModelInfo> for ModelPreset"
      "Codex_model_catalog_precision" Golden_files "none known" "drive: full info with upgrade/visibility; expect preset field mapping";
    e "image decoding verdict" "utils/image/src/{lib,sanitizer,error}.rs"
      "Codex_owning_crate_census" State_compare "host codec" "drive: tools-track decision vs oracle encode bytes; expect semantic done, pixel bytes byte-verify";
    e "idna ryu zstd ts number verdicts" "idna_adapter/ryu/libzstd/ts_number surfaces"
      "Codex_owning_crate_census" State_compare "version/byte deltas" "drive: oracle bytes per surface; expect semantic done, deltas classified not backlog";
  ]
let scan_registry_census_precision_count =
  List.length scan_registry_census_precision
let scan_registry_all =
  Scan_thread_workers.scan_registry_all @ scan_registry_census_precision
let scan_registry_all_count = List.length scan_registry_all
