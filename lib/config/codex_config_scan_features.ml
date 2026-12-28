(* Round 21 T1 config: crate goldens r21 + differential
   scan registry expansion.  Registration only: nothing
   here executes a comparison against the oracle, a
   crate, or the network (hard instruction to
   2026-12-24 07:36 CST).  Computed goldens run over
   the round-21 bodies (features registry/resolution
   live body, feature-config census / guardian /
   network-policy / sanitizer / install-context /
   model-facing-id precision body); pending entries
   name the exact capture that closes them and never
   pass (round-12 gate).  The scan expansion adds
   cfg-121..cfg-144; each entry also carries a concrete
   differential procedure (command, input, expected
   surface) in differential_scan_detail_r21 so the
   loop-scan pass can execute it without re-deriving
   the setup.

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): registry types
   and validation from Codex_config_differential_scan, merged
   registry from Codex_config_scan_helper_keyring, precomputed
   registry/gate from Codex_config_pac_javascript_interpreter, bodies from
   the round-21 modules.  ococ has no differential scan
   registry; shape follows rounds 10/11/17/18/19/20. *)

module Interp = Codex_config_pac_javascript_interpreter
module DifferentialScan = Codex_config_differential_scan
module ScanHelperKeyring = Codex_config_scan_helper_keyring
module FeaturesRegistry = Codex_config_features_registry
module FeatureConfigs = Codex_config_feature_configs

let goldens21_coverage =
  [ ("scan registry expansion",
     "cfg-121..cfg-144 surfaces, methods, skew");
    ("scan detail procedures",
     "command/input/expected per expansion entry");
    ("registry merge validation",
     "144 entries, unique ids, census by method");
    ("crate goldens r21",
     "computed over r21 bodies; pending never passes") ]

(* ---------- differential scan registry expansion ---------- *)

let entry = DifferentialScan.entry
let skew_oracle_older = DifferentialScan.skew_oracle_older
let skew_crate = DifferentialScan.skew_crate
let skew_platform = DifferentialScan.skew_platform

let differential_scan_expansion_r21 =
  [ entry "cfg-121" "features registry census + defaults"
      "features/src/lib.rs (FEATURES)"
      "Codex_config_features_registry" DifferentialScan.Method_oracle_bytes
      skew_oracle_older;
    entry "cfg-122" "features apply_map special-key arms"
      "features/src/lib.rs (apply_map)"
      "Codex_config_features_registry" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-123" "legacy feature aliases + notices"
      "features/src/legacy.rs, lib.rs (legacy_usage_notice)"
      "Codex_config_features_registry" DifferentialScan.Method_oracle_bytes
      skew_oracle_older;
    entry "cfg-124" "FeaturesToml entries + from_sources order"
      "features/src/lib.rs (entries, from_sources)"
      "Codex_config_features_registry" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-125" "experimental menu stage strings"
      "features/src/lib.rs (Stage)"
      "Codex_config_features_registry" DifferentialScan.Method_pty
      skew_oracle_older;
    entry "cfg-126" "platform-conditional stage + windows default"
      "features/src/lib.rs (cfg arms)"
      "Codex_config_features_registry" DifferentialScan.Method_platform_capture
      skew_platform;
    entry "cfg-127" "feature_configs typed table decode"
      "features/src/feature_configs.rs"
      "Codex_config_feature_configs" DifferentialScan.Method_crate_golden
      skew_crate;
    entry "cfg-128" "guardian v2/v3 custom deserializer errors"
      "features/src/feature_configs.rs"
      "Codex_config_feature_configs" DifferentialScan.Method_crate_golden
      skew_crate;
    entry "cfg-129" "network policy types serde shape"
      "network-policy-types/src/lib.rs"
      "Codex_config_feature_configs" DifferentialScan.Method_crate_golden
      skew_crate;
    entry "cfg-130" "network domain effective entries precedence"
      "network-policy-types/src/lib.rs"
      "Codex_config_feature_configs" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-131" "secrets redact_secrets patterns"
      "secrets/src/sanitizer.rs"
      "Codex_config_feature_configs" DifferentialScan.Method_crate_golden
      skew_crate;
    entry "cfg-132" "secrets redact_command_history gate + matcher"
      "secrets/src/sanitizer.rs"
      "Codex_config_feature_configs" DifferentialScan.Method_crate_golden
      skew_crate;
    entry "cfg-133" "install-context package layout arms"
      "install-context/src/lib.rs"
      "Codex_config_feature_configs" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-134" "install-context method + env override precedence"
      "install-context/src/lib.rs"
      "Codex_config_feature_configs" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-135" "install-context rg/host fallback chains"
      "install-context/src/lib.rs"
      "Codex_config_feature_configs" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-136" "install-context WinGet + macOS bundle arms"
      "install-context/src/lib.rs"
      "Codex_config_feature_configs" DifferentialScan.Method_platform_capture
      skew_platform;
    entry "cfg-137" "model-facing id generator sequence"
      "utils/model-facing-id/src/lib.rs"
      "Codex_config_feature_configs" DifferentialScan.Method_crate_golden
      skew_crate;
    entry "cfg-138" "model environment id parse/display"
      "environment-id/src/lib.rs, utils/model-facing-id/src/environment.rs"
      "Codex_config_feature_configs" DifferentialScan.Method_crate_golden
      skew_crate;
    entry "cfg-139" "model id map assignment + restore"
      "utils/model-facing-id/src/bindings.rs"
      "Codex_config_feature_configs" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-140" "feature policy audience gate"
      "features/src/feature_policy.rs"
      "Codex_config_features_registry" DifferentialScan.Method_state_compare
      skew_oracle_older;
    entry "cfg-141" "runtime auth mode + instances table"
      "features/src/runtime_auth.rs"
      "Codex_config_features_registry" DifferentialScan.Method_mock_sse
      skew_oracle_older;
    entry "cfg-142" "service tier / apps / plugin derived gates"
      "features/src/lib.rs (derived gates)"
      "Codex_config_features_registry" DifferentialScan.Method_mock_sse
      skew_oracle_older;
    entry "cfg-143" "unknown feature key warning surface"
      "features/src/lib.rs (apply_map warn)"
      "Codex_config_features_registry" DifferentialScan.Method_oracle_bytes
      skew_oracle_older;
    entry "cfg-144" "credential provider config shape"
      "network-policy-types/src/lib.rs (CredentialProviderConfig)"
      "Codex_config_feature_configs" DifferentialScan.Method_mock_sse
      skew_oracle_older ]

type scan_detail21 = {
  sd21_id : string;
  sd21_command : string;
  sd21_input : string;
  sd21_expected : string;
}

let differential_scan_detail_r21 =
  let detail id command input expected =
    { sd21_id = id; sd21_command = command;
      sd21_input = input; sd21_expected = expected }
  in
  [ detail "cfg-121" "oracle config dump with empty [features]"
      "default config; --enable/--disable probes per key"
      "265 keys, stage/default per registry, enum order";
    detail "cfg-122" "oracle with [features] special keys"
      "silent, record-continue, record-toggle, unknown keys"
      "toggle state + legacy usage records per arm";
    detail "cfg-123" "oracle with legacy alias keys"
      "each of 10 aliases true/false"
      "canonical toggle + deprecation summary/details";
    detail "cfg-124" "oracle base+profile feature tables"
      "typed tables over flatten entries, daemon_updates key"
      "entries merge order, profile wins, normalize";
    detail "cfg-125" "PTY /experimental menu"
      "experimental-stage features present"
      "menu name/description, announcement or none";
    detail "cfg-126" "windows/macos/linux oracle feature dump"
      "prevent-idle-sleep stage, secret-auth-storage default"
      "stage/default flip exactly on cfg arms";
    detail "cfg-127" "pinned serde/toml decode of typed tables"
      "each struct: valid, unknown field, missing required"
      "decode or unknown/missing field wording";
    detail "cfg-128" "pinned decode guardianv2/guardianv3 tables"
      "threshold, token bounds, entry>total, split sums"
      "custom error wording in validation order";
    detail "cfg-129" "pinned serde_json round-trip policy"
      "all fields, false/empty skip arms, null options"
      "camelCase keys, skip rules, required keys";
    detail "cfg-130" "harness effective_entries duplicates"
      "allow/deny/none duplicates in mixed order"
      "first-seen order, deny wins, map-sorted wire";
    detail "cfg-131" "pinned regex crate redact_secrets"
      "bearer/key/aws/assignment positives and near-misses"
      "redacted text byte-exact, order of passes";
    detail "cfg-132" "pinned regex crate redact_command_history"
      "gate triggers, url userinfo, token prefixes, env lines"
      "whole-text vs per-match redaction bytes";
    detail "cfg-133" "temp package trees + oracle rg/host lookup"
      "bin/resources/MacOS layouts, missing metadata"
      "layout recognized or none per arm";
    detail "cfg-134" "env override matrix launch"
      "managed-by env combos, standalone release tree, brew path"
      "method precedence vite>pnpm>npm>bun, standalone, brew";
    detail "cfg-135" "temp trees with/without bundled helpers"
      "path dir, resources dir, exe dir helper presence"
      "rg/host program path fallback order";
    detail "cfg-136" "windows WinGet + macOS bundle capture"
      "metadata layoutVersion/entrypoint variants, .app tree"
      "layout recognition per platform arm";
    detail "cfg-137" "pinned generator sequence capture"
      "fixed seed/salt, ordinals across pool boundary 999/1000"
      "shuffled ids byte-exact, padding groups of three";
    detail "cfg-138" "pinned parse/display env ids"
      "env731, ENV731, env0731, env0, overflow digits"
      "accept/reject + error wording";
    detail "cfg-139" "harness map assign/lookup/restore"
      "two namespaces, repeat keys, bad version/salt state"
      "stable assignment order, RestoreError wording";
    detail "cfg-140" "harness policy check over enabled set"
      "production policy, all-general registry"
      "allows all, first_disallowed none";
    detail "cfg-141" "mock backend runtime-auth headers"
      "dual_header vs assertion_only, instances table"
      "header shape per mode, enabled resolution";
    detail "cfg-142" "mock backend tier/apps/plugin surfaces"
      "flex/ultrafast/other tiers, apps+auth combos"
      "derived gate truth table";
    detail "cfg-143" "oracle stderr with unknown feature key"
      "unknown key true and false"
      "warning wording once per key, no toggle";
    detail "cfg-144" "mock proxy credential provider config"
      "env/patterns/url prefixes/auth methods/header/prefix"
      "config decode, deny-unknown, injection shape" ]

let scan_expansion_r21_count =
  List.length differential_scan_expansion_r21

let differential_scan_registry_r21 =
  ScanHelperKeyring.differential_scan_registry_r20
  @ differential_scan_expansion_r21

let scan_registry_r21_count =
  List.length differential_scan_registry_r21

let scan_registry_r21_validate () =
  DifferentialScan.scan_registry_validate differential_scan_registry_r21

let scan_registry_r21_census () =
  List.map
    (fun method_ ->
      ( DifferentialScan.diff_method_to_string method_,
        List.length
          (List.filter
             (fun e -> e.DifferentialScan.ds_method = method_)
             differential_scan_registry_r21) ))
    [ DifferentialScan.Method_oracle_bytes; DifferentialScan.Method_pty;
      DifferentialScan.Method_mock_sse; DifferentialScan.Method_state_compare;
      DifferentialScan.Method_crate_golden;
      DifferentialScan.Method_platform_capture ]

let scan_id_registered21 id =
  List.exists
    (fun e -> e.DifferentialScan.ds_id = id)
    differential_scan_registry_r21

let scan_detail_r21_complete () =
  List.length differential_scan_detail_r21
  = scan_expansion_r21_count
  && List.for_all
       (fun e ->
         List.length
           (List.filter
              (fun d -> d.sd21_id = e.DifferentialScan.ds_id)
              differential_scan_detail_r21)
         = 1)
       differential_scan_expansion_r21
  && List.for_all
       (fun d ->
         d.sd21_command <> "" && d.sd21_input <> ""
         && d.sd21_expected <> "")
       differential_scan_detail_r21

(* ---------- pending differentials r21 ---------- *)

type pending21 = {
  p21_id : string;
  p21_surface : string;
  p21_scan_id : string;
  p21_capture : string;
}

let pending_differentials_r21 =
  [ { p21_id = "r21-features-oracle-census";
      p21_surface = "oracle feature dump vs 52baeae registry";
      p21_scan_id = "cfg-121";
      p21_capture =
        "oracle 0.164.0-alpha.9 dump classified per \
         CONTRACT s7 skew, never roll spec back" };
    { p21_id = "r21-cfg-arms-platform";
      p21_surface = "cfg stage/default arms on win/mac/linux";
      p21_scan_id = "cfg-126";
      p21_capture =
        "three-platform feature dump for the two cfg arms" };
    { p21_id = "r21-guardian-decode-wording";
      p21_surface = "serde path prefix on guardian custom errors";
      p21_scan_id = "cfg-128";
      p21_capture =
        "pinned toml/serde decode: error path + wording bytes" };
    { p21_id = "r21-sanitizer-unicode-boundary";
      p21_surface = "regex crate Unicode word boundary/case fold";
      p21_scan_id = "cfg-131";
      p21_capture =
        "pinned regex crate: non-ASCII boundary and fold cases" };
    { p21_id = "r21-sanitizer-command-matcher";
      p21_surface = "command matcher alternation backtracking";
      p21_scan_id = "cfg-132";
      p21_capture =
        "pinned regex crate: overlapping url/token/assignment" };
    { p21_id = "r21-install-windows-paths";
      p21_surface = "Windows separators + canonicalize spelling";
      p21_scan_id = "cfg-136";
      p21_capture =
        "windows host: WinGet tree, drive/UNC exe paths" };
    { p21_id = "r21-model-id-sequence";
      p21_surface = "generator ids vs pinned crate sequence";
      p21_scan_id = "cfg-137";
      p21_capture =
        "pinned model-facing-id: seed/salt sequence incl. \
         pool boundary and restore" };
    { p21_id = "r21-semver-manifest";
      p21_surface = "semver crate prerelease/build validation";
      p21_scan_id = "cfg-133";
      p21_capture =
        "pinned semver: manifest version accept/reject table" } ]

(* ---------- computed goldens r21 ---------- *)

let precomputed_goldens_r21 =
  let entry id input expected source =
    { Interp.pe_id = id; Interp.pe_kind = Interp.Pre_generic_text;
      Interp.pe_input = input; Interp.pe_expected = expected;
      Interp.pe_source = source }
  in
  [ entry "r21-registry-census"
      "265 specs, unique id/key/ord, stage census"
      "registry-census-shape" "features/src/lib.rs";
    entry "r21-defaults-resolution"
      "linux/windows/statsig build-fact defaults"
      "defaults-shape" "features/src/lib.rs";
    entry "r21-apply-map-arms"
      "silent/record-continue/record-toggle/unknown/shadow"
      "apply-map-shape" "features/src/lib.rs";
    entry "r21-entries-sources"
      "entries merge, daemon_updates drop, from_sources"
      "entries-shape" "features/src/lib.rs";
    entry "r21-legacy-notices"
      "alias table + notice wording arms"
      "legacy-shape" "features/src/legacy.rs";
    entry "r21-config-census"
      "24 structs, 9 enums, table checks, enabled fields"
      "census-shape" "features/src/feature_configs.rs";
    entry "r21-guardian-validation"
      "v2 bounds order, v3 split sum"
      "guardian-shape" "features/src/feature_configs.rs";
    entry "r21-network-policy"
      "effective entries, serde shape, decision tables"
      "network-policy-shape" "network-policy-types/src/lib.rs";
    entry "r21-sanitizer"
      "redact_secrets + command history gate/matcher"
      "sanitizer-shape" "secrets/src/sanitizer.rs";
    entry "r21-install-context"
      "layout/method/fallback classification"
      "install-shape" "install-context/src/lib.rs";
    entry "r21-blake3-model-id"
      "blake3 empty vector, feistel pool bijection, env parse"
      "model-id-shape" "utils/model-facing-id/src/lib.rs";
    entry "r21-model-id-map"
      "namespace assignment, lookup, restore errors"
      "model-id-map-shape" "utils/model-facing-id/src/bindings.rs";
    entry "r21-scan-expansion"
      "cfg-121..cfg-144 merged registry 144 + details"
      "scan21-shape" "occx differential registry" ]
  @ List.map
      (fun pending ->
        { Interp.pe_id = pending.p21_id;
          Interp.pe_kind = Interp.Pre_generic_text;
          Interp.pe_input = pending.p21_capture;
          Interp.pe_expected =
            "<pending:" ^ pending.p21_surface ^ ">";
          Interp.pe_source = "scan " ^ pending.p21_scan_id })
      pending_differentials_r21

let facts21_linux = FeaturesRegistry.build_facts21_default

let facts21_windows =
  { FeaturesRegistry.bf21_platform = FeaturesRegistry.Platform_windows21;
    FeaturesRegistry.bf21_bundled_statsig_key = None }

let precomputed_actual_r21 entry =
  match entry.Interp.pe_id with
  | "r21-registry-census" ->
      let specs = FeaturesRegistry.features21_registry in
      let unique proj =
        List.length (List.sort_uniq compare (List.map proj specs))
        = List.length specs
      in
      let stage_count pred =
        List.length
          (List.filter (fun s -> pred s.FeaturesRegistry.fs21_stage) specs)
      in
      if
        FeaturesRegistry.features21_registry_count = 265
        && unique (fun s -> s.FeaturesRegistry.fs21_id)
        && unique (fun s -> s.FeaturesRegistry.fs21_key)
        && unique (fun s -> s.FeaturesRegistry.fs21_ord)
        && stage_count (function
             | FeaturesRegistry.Under_development21 -> true | _ -> false)
           = 116
        && stage_count (function
             | FeaturesRegistry.Stable21 -> true | _ -> false) = 88
        && stage_count (function
             | FeaturesRegistry.Removed21 -> true | _ -> false) = 53
        && stage_count (function
             | FeaturesRegistry.Deprecated21 -> true | _ -> false) = 4
        && stage_count (function
             | FeaturesRegistry.Experimental21 _ -> true | _ -> false) = 4
        && List.length
             (List.filter
                (fun s ->
                   s.FeaturesRegistry.fs21_stage_other_platform <> None)
                specs)
           = 1
      then "registry-census-shape"
      else "registry-census-mismatch"
  | "r21-defaults-resolution" ->
      let linux = FeaturesRegistry.features21_with_defaults facts21_linux in
      let windows =
        FeaturesRegistry.features21_with_defaults facts21_windows
      in
      let statsig facts =
        FeaturesRegistry.features21_enabled
          (FeaturesRegistry.features21_with_defaults facts) "StatsigGates"
      in
      if
        not (FeaturesRegistry.features21_enabled linux "SecretAuthStorage")
        && FeaturesRegistry.features21_enabled windows "SecretAuthStorage"
        && not (statsig facts21_linux)
        && not
             (statsig
                { facts21_linux with
                  FeaturesRegistry.bf21_bundled_statsig_key = Some "" })
        && statsig
             { facts21_linux with
               FeaturesRegistry.bf21_bundled_statsig_key =
                 Some "synthetic-build-key" }
        && FeaturesRegistry.feature21_default_enabled facts21_linux
             "ShellTool"
           = FeaturesRegistry.features21_enabled linux "ShellTool"
      then "defaults-shape"
      else "defaults-mismatch"
  | "r21-apply-map-arms" ->
      let st = FeaturesRegistry.features21_with_defaults facts21_linux in
      let st =
        FeaturesRegistry.features21_apply_map st
          [ ("undo", true); ("shell_zsh_fork", true);
            ("web_search_request", false);
            ("no_such_feature_xyz", true);
            ("tui_app_server", false) ]
      in
      let shadow =
        FeaturesRegistry.features21_apply_map
          (FeaturesRegistry.features21_with_defaults facts21_linux)
          [ ("imagegenext", true);
            (FeaturesRegistry.feature21_key "ImageGeneration", false) ]
      in
      if
        List.length st.FeaturesRegistry.f21_legacy_usages = 2
        && List.length st.FeaturesRegistry.f21_warnings = 1
        && not (FeaturesRegistry.features21_enabled st "ShellZshFork")
        && not (FeaturesRegistry.features21_enabled st "WebSearchRequest")
        && List.exists
             (fun u ->
                u.FeaturesRegistry.lu21_feature = "ImageGeneration")
             shadow.FeaturesRegistry.f21_legacy_usages
        && not (FeaturesRegistry.features21_enabled shadow "ImageGeneration")
      then "apply-map-shape"
      else "apply-map-mismatch"
  | "r21-entries-sources" ->
      let toml =
        { FeaturesRegistry.features_toml21_empty with
          FeaturesRegistry.ft21_entries =
            [ ("daemon_updates", true); ("code_mode", false) ];
          FeaturesRegistry.ft21_code_mode = Some true;
          FeaturesRegistry.ft21_send_subagents = Some true;
          FeaturesRegistry.ft21_send_direct_only = Some true }
      in
      let entries = FeaturesRegistry.features_toml21_entries toml in
      let resolved =
        FeaturesRegistry.features21_from_sources facts21_linux
          { FeaturesRegistry.feature_config_source21_empty with
            FeaturesRegistry.fcs21_features =
              Some
                { FeaturesRegistry.features_toml21_empty with
                  FeaturesRegistry.ft21_entries =
                    [ ("code_mode_only", true) ] } }
          FeaturesRegistry.feature_config_source21_empty
          { FeaturesRegistry.fo21_web_search_request = None }
      in
      if
        not (List.mem_assoc "daemon_updates" entries)
        && List.assoc_opt "code_mode" entries = Some true
        && FeaturesRegistry.features21_enabled resolved "CodeMode"
        && FeaturesRegistry.features21_enabled resolved "CodeModeOnly"
      then "entries-shape"
      else "entries-mismatch"
  | "r21-legacy-notices" ->
      let summary, _ =
        FeaturesRegistry.legacy21_usage_notice "connectors" "Apps"
      in
      let web_summary, web_details =
        FeaturesRegistry.legacy21_usage_notice "web_search"
          "WebSearchRequest"
      in
      if
        List.length FeaturesRegistry.legacy21_aliases = 10
        && FeaturesRegistry.legacy21_feature_keys
           = List.map fst FeaturesRegistry.legacy21_aliases
        && FeatureConfigs.contains21 summary "[features].connectors"
        && FeatureConfigs.contains21 web_summary "[features].web_search"
        && web_details = Some FeaturesRegistry.web_search21_details
        && FeaturesRegistry.feature21_for_key "connectors"
           |> Option.map fst = Some "Apps"
        && FeaturesRegistry.canonical21_feature_for_key "connectors" = None
        && FeaturesRegistry.is_known21_feature_key "tool_registry"
        && FeaturesRegistry.feature21_toggle_field
             "send_message_to_user_async" = "root_agent"
      then "legacy-shape"
      else "legacy-mismatch"
  | "r21-config-census" ->
      if
        List.length FeatureConfigs.feature_config_structs21 = 24
        && List.length FeatureConfigs.feature_config_enums21 = 9
        && FeatureConfigs.feature_config21_check_table
             "RemoteMessageBoardConfigToml" [ "url" ] = Ok ()
        && (match
              FeatureConfigs.feature_config21_check_table
                "RemoteMessageBoardConfigToml" [ "bogus" ]
            with
            | Error (FeatureConfigs.Unknown_field21 _) -> true
            | _ -> false)
        && (match
              FeatureConfigs.feature_config21_check_table
                "RemoteMessageBoardConfigToml" []
            with
            | Error (FeatureConfigs.Missing_field21 _) -> true
            | _ -> false)
        && FeatureConfigs.feature_config21_enabled_field
             "SendMessageToUserAsyncConfigToml" = Some "root_agent"
        && FeatureConfigs.feature_config21_enabled_field
             "ContextManagementConfigToml"
           = Some "experimental_mode"
        && FeatureConfigs.feature_toml21_enabled "CodeModeConfigToml"
             (FeatureConfigs.Feature_toml_enabled21 true) = Some true
        && FeatureConfigs.feature_config21_variant_spelling
             "RuntimeAuthMode" "AssertionOnly" = "assertion_only"
        && FeatureConfigs.feature_config21_variant_spelling
             "NetworkProxyModeToml" "Limited" = "limited"
      then "census-shape"
      else "census-mismatch"
  | "r21-guardian-validation" ->
      let bad_threshold =
        FeatureConfigs.guardian_v2_21_validate
          { FeatureConfigs.guardian_v2_check21_empty with
            FeatureConfigs.gv2_review_threshold = Some 1.5;
            FeatureConfigs.gv2_max_action_tokens = Some 1 }
      in
      let bad_tokens =
        FeatureConfigs.guardian_v2_21_validate
          { FeatureConfigs.guardian_v2_check21_empty with
            FeatureConfigs.gv2_max_message_entry_tokens = Some 200;
            FeatureConfigs.gv2_max_message_transcript_tokens = Some 150 }
      in
      if
        (match bad_threshold with
         | Error msg -> FeatureConfigs.contains21 msg "review_threshold"
         | Ok () -> false)
        && (match bad_tokens with
            | Error msg ->
                FeatureConfigs.contains21 msg "must not exceed"
            | Ok () -> false)
        && FeatureConfigs.guardian_v2_21_validate
             FeatureConfigs.guardian_v2_check21_empty = Ok ()
        && FeatureConfigs.guardian_v3_21_validate_split 60 40 = Ok ()
        && (match FeatureConfigs.guardian_v3_21_validate_split 200 100 with
            | Error _ -> true
            | Ok () -> false)
      then "guardian-shape"
      else "guardian-mismatch"
  | "r21-network-policy" ->
      let entries =
        [ { FeatureConfigs.nd21_pattern = "b.example";
            FeatureConfigs.nd21_permission = FeatureConfigs.Domain_allow21 };
          { FeatureConfigs.nd21_pattern = "a.example";
            FeatureConfigs.nd21_permission = FeatureConfigs.Domain_allow21 };
          { FeatureConfigs.nd21_pattern = "b.example";
            FeatureConfigs.nd21_permission = FeatureConfigs.Domain_deny21 } ]
      in
      let effective = FeatureConfigs.network_domain21_effective entries in
      let policy =
        { FeatureConfigs.enp21_requires_proxy = false;
          FeatureConfigs.enp21_transparent_tcp = true;
          FeatureConfigs.enp21_domains = Some entries;
          FeatureConfigs.enp21_review_domains = [];
          FeatureConfigs.enp21_unix_sockets = None;
          FeatureConfigs.enp21_allow_upstream_proxy = true;
          FeatureConfigs.enp21_dangerously_allow_all_unix_sockets = false;
          FeatureConfigs.enp21_allow_local_binding = Some false;
          FeatureConfigs.enp21_managed_allowed_domains_only = true }
      in
      let wire =
        FeatureConfigs.environment_network_policy21_serialize policy
      in
      if
        List.map (fun e -> e.FeatureConfigs.nd21_pattern) effective
        = [ "b.example"; "a.example" ]
        && (List.hd effective).FeatureConfigs.nd21_permission
           = FeatureConfigs.Domain_deny21
        && FeatureConfigs.network_domain21_serialize entries
           = [ ("a.example", "allow"); ("b.example", "deny") ]
        && not (List.mem_assoc "requiresProxy" wire)
        && List.mem_assoc "transparentTcp" wire
        && not (List.mem_assoc "reviewDomains" wire)
        && List.assoc_opt "allowLocalBinding" wire
           = Some (FeatureConfigs.Wire_bool21 false)
        && FeatureConfigs.network_policy_decision21_as_str
             FeatureConfigs.Decision_ask21 = "ask"
        && FeatureConfigs.network_decision_source21_as_str
             FeatureConfigs.Source_mode_guard21 = "mode_guard"
      then "network-policy-shape"
      else "network-policy-mismatch"
  | "r21-sanitizer" ->
      let bearer = "Bearer " ^ String.make 16 'a' in
      let assignment = "token=" ^ String.make 8 'b' in
      let url = "https://user:pass@example.com/path" in
      if
        FeatureConfigs.redact_secrets21 bearer
        = "Bearer [REDACTED_SECRET]"
        && FeatureConfigs.redact_secrets21 assignment
           = "token=[REDACTED_SECRET]"
        && FeatureConfigs.redact_secrets21 "Bearer short" = "Bearer short"
        && FeatureConfigs.redact_command_history21 "run --token abc"
           = "[REDACTED_SECRET]"
        && FeatureConfigs.redact_command_history21 ("curl " ^ url)
           = "curl [REDACTED_SECRET]"
        && FeatureConfigs.redact_command_history21 ("fetch " ^ url)
           = "fetch [REDACTED_SECRET]"
        && FeatureConfigs.redact_command_history21 "ls -la /tmp"
           = "ls -la /tmp"
      then "sanitizer-shape"
      else "sanitizer-mismatch"
  | "r21-install-context" ->
      let dirs =
        [ "/pkg/bin"; "/pkg/codex-resources"; "/pkg/codex-path";
          "/home/.codex/packages/standalone/releases/1.0.0";
          "/home/.codex/packages/standalone/releases/1.0.0/codex-resources" ]
      in
      let files =
        [ "/pkg/codex-package.json"; "/pkg/codex-path/rg";
          "/pkg/codex-resources/codex-code-mode-host" ]
      in
      let facts =
        { FeatureConfigs.if21_is_macos = false;
          FeatureConfigs.if21_is_windows = false;
          FeatureConfigs.if21_canonicalize = (fun p -> Some p);
          FeatureConfigs.if21_is_dir = (fun p -> List.mem p dirs);
          FeatureConfigs.if21_is_file = (fun p -> List.mem p files);
          FeatureConfigs.if21_read_file =
            (fun _ -> Some "{\"version\": \"1.2.3\"}");
          FeatureConfigs.if21_stamp = (fun _ -> Some (42L, 1.0)) }
      in
      let ctx =
        FeatureConfigs.install21_from_exe facts None (Some "/pkg/bin/codex")
          None (Some "/home/.codex")
      in
      let standalone =
        FeatureConfigs.install21_from_exe facts None
          (Some
             "/home/.codex/packages/standalone/releases/1.0.0/codex")
          None (Some "/home/.codex")
      in
      if
        (match ctx.FeatureConfigs.ic21_package_layout with
         | Some layout -> layout.FeatureConfigs.pl21_package_dir = "/pkg"
         | None -> false)
        && FeatureConfigs.install21_rg_command facts ctx
           = "/pkg/codex-path/rg"
        && FeatureConfigs.install21_code_mode_host_program facts ctx
             (Some "/pkg/bin/codex")
           = "/pkg/codex-resources/codex-code-mode-host"
        && FeatureConfigs.install21_package_manifest facts ctx
           = Some "1.2.3"
        && (match standalone.FeatureConfigs.ic21_method with
            | FeatureConfigs.Method_standalone21 _ -> true
            | _ -> false)
        && FeatureConfigs.install21_env_override
             (fun name ->
                name = "CODEX_MANAGED_BY_NPM"
                || name = "CODEX_MANAGED_BY_PNPM")
           = Some FeatureConfigs.Method_pnpm21
      then "install-shape"
      else "install-mismatch"
  | "r21-blake3-model-id" ->
      let hex s =
        let buf = Buffer.create (String.length s * 2) in
        String.iter
          (fun c ->
             Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
          s;
        Buffer.contents buf
      in
      let state = FeatureConfigs.generator21_new 42L "env" in
      let values =
        List.init 1000 (fun ordinal ->
            match
              FeatureConfigs.generator21_id_at state (Int64.of_int ordinal)
            with
            | Ok id -> id.FeatureConfigs.mf21_value
            | Error _ -> -1L)
      in
      if
        hex (FeatureConfigs.blake3_21_hash "")
        = "af1349b9f5f9a1a6a0404dea36dcc9499bcb25c9adc112b7cc9a93cae41f3262"
        && List.length (List.sort_uniq compare values) = 1000
        && List.for_all (fun v -> v >= 0L && v <= 999L) values
        && FeatureConfigs.padded_digits21 7L = "007"
        && FeatureConfigs.padded_digits21 1000L = "001000"
        && FeatureConfigs.model_environment_id21_parse "env731" = Ok 731L
        && FeatureConfigs.model_environment_id21_parse "ENV731" = Ok 731L
        && (match FeatureConfigs.model_environment_id21_parse "env0731" with
            | Error _ -> true
            | Ok _ -> false)
        && (match FeatureConfigs.model_environment_id21_parse "env0" with
            | Error _ -> true
            | Ok _ -> false)
      then "model-id-shape"
      else "model-id-mismatch"
  | "r21-model-id-map" ->
      let seed () = 7L in
      (match
         FeatureConfigs.model_id21_get_or_assign [] "env" "\"a\"" seed
       with
       | Error _ -> "model-id-map-mismatch"
       | Ok (maps, first) ->
           (match
              FeatureConfigs.model_id21_get_or_assign maps "env" "\"a\""
                seed
            with
            | Error _ -> "model-id-map-mismatch"
            | Ok (maps, again) ->
                (match
                   FeatureConfigs.model_id21_get_or_assign maps "env"
                     "\"b\"" seed
                 with
                 | Error _ -> "model-id-map-mismatch"
                 | Ok (maps, second) ->
                     if
                       first = again
                       && first.FeatureConfigs.mf21_ordinal = 0L
                       && second.FeatureConfigs.mf21_ordinal = 1L
                       && FeatureConfigs.model_id21_lookup maps "env" "\"b\""
                          = Ok (Some second)
                       && FeatureConfigs.model_id21_lookup maps "other" "\"b\""
                          = Ok None
                       && (match
                             FeatureConfigs.generator21_restore
                               { FeatureConfigs.gs21_version = 2;
                                 FeatureConfigs.gs21_seed = 0L;
                                 FeatureConfigs.gs21_salt = "env";
                                 FeatureConfigs.gs21_next_ordinal = 0L }
                           with
                           | Error
                               (FeatureConfigs.Unsupported_version21 2) ->
                               true
                           | _ -> false)
                     then "model-id-map-shape"
                     else "model-id-map-mismatch")))
  | "r21-scan-expansion" ->
      if
        scan_expansion_r21_count = 24
        && scan_registry_r21_count = 144
        && scan_registry_r21_validate () = Ok ()
        && scan_detail_r21_complete ()
        && List.for_all
             (fun p -> scan_id_registered21 p.p21_scan_id)
             pending_differentials_r21
      then "scan21-shape"
      else "scan21-mismatch"
  | _ -> entry.Interp.pe_expected

let precomputed_verify_r21 () =
  Interp.precomputed_run precomputed_goldens_r21
    precomputed_actual_r21

let goldens21_remaining_long_tail =
  [ "pending goldens r21-* close only in the differential \
     loop (crate/platform/mock capture); pending never passes";
    "differential scan execution itself (144 surfaces: \
     cfg-01..cfg-144 in COVERAGE.md)" ]
