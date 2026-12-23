(* Crate goldens + differential scan registry expansion
   for the plugin-namespace / sandbox-summary /
   fuzzy-matching / git-root-discovery / sleep-inhibition /
   rustls-provider bodies.

   Registration only: nothing here executes a comparison
   against the oracle, a crate, or the network; every scan
   verdict is not-run until the differential loop, which
   starts only after the remaining semantic long tail is
   transcribed.  Computed goldens run over the new bodies;
   pending entries name the exact capture that closes them
   and never pass.  The scan expansion adds cfg-218..cfg-241;
   the resident filename norm item cfg-145 was re-run over
   this directory before writing (zero violations, no
   renames needed).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): registry types and validation
   from Codex_config_differential_scan, merged registry and
   filename-norm checker from
   Codex_config_scan_home_json_values via
   Codex_config_scan_path_cache_buffer, precomputed gate
   from Codex_config_pac_javascript_interpreter, bodies from
   the six new modules. *)

module Interp = Codex_config_pac_javascript_interpreter
module DifferentialScan = Codex_config_differential_scan
module ScanHomeJson = Codex_config_scan_home_json_values
module ScanPathCache = Codex_config_scan_path_cache_buffer
module Plugin = Codex_config_plugin_namespace
module Summary = Codex_config_sandbox_summary
module Fuzzy = Codex_config_fuzzy_matching
module Git = Codex_config_git_root_discovery
module Sleep = Codex_config_sleep_inhibition
module Rustls = Codex_config_rustls_provider
module Home = Codex_config_home_directory

let scan_plugin_sandbox_discovery_coverage =
  [ ("scan registry expansion",
     "cfg-218..cfg-241 surfaces, methods, skew, verdict not-run");
    ("scan detail procedures",
     "command/input/expected per expansion entry");
    ("registry merge validation",
     "241 entries, unique ids, census by method");
    ("crate goldens plugin/sandbox/discovery",
     "computed over new bodies; pending never passes");
    ("filename norm re-scan",
     "cfg-145 resident item re-run, zero violations") ]

(* ---------- differential scan registry expansion ---------- *)

let entry = DifferentialScan.entry
let skew_oracle_older = DifferentialScan.skew_oracle_older
let skew_crate = DifferentialScan.skew_crate
let skew_platform = DifferentialScan.skew_platform

let differential_scan_expansion_plugin_sandbox_discovery =
  [ entry "cfg-218" "plugin priority marketplace arms"
      "utils/plugins/src/lib.rs (PluginPriority::for_local_id)"
      "Codex_config_plugin_namespace"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-219" "plugin slug and name sanitizing"
      "utils/plugins/src/mcp_connector.rs"
      "Codex_config_plugin_namespace"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-220" "mention sigils and migrated skills root"
      "utils/plugins/src/mention_syntax.rs, lib.rs"
      "Codex_config_plugin_namespace"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-221" "agent plugin schema status arms"
      "utils/plugins/src/plugin_namespace.rs (serde_json)"
      "Codex_config_plugin_namespace"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-222" "plugin manifest precedence order"
      "utils/plugins/src/plugin_namespace.rs"
      "Codex_config_plugin_namespace"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-223" "plugin manifest symlink fail-closed"
      "utils/plugins/src/plugin_namespace.rs"
      "Codex_config_plugin_namespace"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-224" "sandbox summary disabled external arms"
      "utils/sandbox-summary/src/sandbox_summary.rs"
      "Codex_config_sandbox_summary"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-225" "sandbox summary workspace-write roots"
      "utils/sandbox-summary/src/sandbox_summary.rs"
      "Codex_config_sandbox_summary"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-226" "sandbox summary custom read-only network"
      "utils/sandbox-summary/src/sandbox_summary.rs"
      "Codex_config_sandbox_summary"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-227" "sandbox summary opaque executor roots"
      "utils/sandbox-summary/src/sandbox_summary.rs (PathUri)"
      "Codex_config_sandbox_summary"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-228" "fuzzy match indices and score"
      "utils/fuzzy-match/src/lib.rs"
      "Codex_config_fuzzy_matching"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-229" "fuzzy match unicode folding"
      "utils/fuzzy-match/src/lib.rs (nucleo fold)"
      "Codex_config_fuzzy_matching"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-230" "fuzzy match empty and prefix arms"
      "utils/fuzzy-match/src/lib.rs"
      "Codex_config_fuzzy_matching"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-231" "git repo root ancestor walk"
      "git-utils/src/info.rs (get_git_repo_root)"
      "Codex_config_git_root_discovery"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-232" "git discovery sharing and capacity"
      "utils/git-discovery/src/lib.rs"
      "Codex_config_git_root_discovery"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-233" "git discovery cancellation no cache"
      "utils/git-discovery/src/lib.rs"
      "Codex_config_git_root_discovery"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-234" "git discovery spawn failure arm"
      "utils/git-discovery/src/lib.rs"
      "Codex_config_git_root_discovery"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-235" "sleep inhibitor turn toggle arms"
      "utils/sleep-inhibitor/src/lib.rs"
      "Codex_config_sleep_inhibition"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-236" "linux sleep backend fallback order"
      "utils/sleep-inhibitor/src/linux_inhibitor.rs"
      "Codex_config_sleep_inhibition"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-237" "linux sleep command and pre-exec guard"
      "utils/sleep-inhibitor/src/linux_inhibitor.rs"
      "Codex_config_sleep_inhibition"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-238" "macos sleep assertion lifecycle"
      "utils/sleep-inhibitor/src/macos.rs"
      "Codex_config_sleep_inhibition"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-239" "windows sleep power request lifecycle"
      "utils/sleep-inhibitor/src/windows_inhibitor.rs"
      "Codex_config_sleep_inhibition"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-240" "rustls provider install and preserve"
      "utils/rustls-provider/src/lib.rs"
      "Codex_config_rustls_provider"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-241" "rustls required scheme assert"
      "utils/rustls-provider/src/lib.rs"
      "Codex_config_rustls_provider"
      DifferentialScan.Method_state_compare skew_oracle_older ]

type scan_detail_plugin_sandbox_discovery = {
  detail_id : string;
  detail_command : string;
  detail_input : string;
  detail_expected : string;
}

let differential_scan_detail_plugin_sandbox_discovery =
  let detail id command input expected =
    { detail_id = id; detail_command = command;
      detail_input = input; detail_expected = expected }
  in
  [ detail "cfg-218" "harness plugin priority"
      "bundled, alpha, primary-runtime, other, no-at ids"
      "Bundled only on bundled marketplace last segment";
    detail "cfg-219" "harness sanitize slug"
      "mixed case, punctuation runs, unicode, empty, dashes"
      "lowercase hyphen slug, app fallback, underscore name";
    detail "cfg-220" "harness mention sigils"
      "tool and plugin sigils, migrated skills root join"
      "dollar and at-sign, metadata path verbatim";
    detail "cfg-221" "pinned serde_json schema probe"
      "supported, unsupported prefix, unrelated, malformed"
      "status per arm, duplicate schema key last wins";
    detail "cfg-222" "harness manifest precedence"
      "root related, root unrelated, legacy triple present"
      "root wins, else codex then claude then cursor";
    detail "cfg-223" "harness manifest rejection"
      "symlinked root, parent, manifest; nonregular entries"
      "fail closed with no lower-precedence fallback";
    detail "cfg-224" "harness sandbox summary arms"
      "disabled, external, managed full-disk with/without net"
      "danger-full-access early return, suffix asymmetry";
    detail "cfg-225" "harness workspace-write summary"
      "tmp entries, extra roots, category-only variant"
      "workdir listing order, category without roots";
    detail "cfg-226" "harness custom and read-only summary"
      "other writes, subpath writes, slash-tmp posix/windows"
      "custom permissions vs read-only, network suffix";
    detail "cfg-227" "platform executor root spelling"
      "opaque cwd, windows and UNC workspace roots"
      "native spelling preserved, opaque subpath custom";
    detail "cfg-228" "pinned fuzzy match"
      "subsequence hits, spread vs contiguous, case mix"
      "original indices and window score byte-exact";
    detail "cfg-229" "pinned nucleo folding"
      "dotted I, sharp S, final sigma, long S"
      "folded match or none per upstream tests";
    detail "cfg-230" "pinned fuzzy empty prefix"
      "empty needle, prefix hit, non-prefix contiguous"
      "max score empty, prefix bonus only at zero";
    detail "cfg-231" "harness git root walk"
      "nested dir, file base, gitfile, HEAD-less .git dir"
      "nearest qualifying ancestor or none";
    detail "cfg-232" "harness git discovery capacity"
      "duplicate cwd at full capacity, queued third cwd"
      "join never consumes capacity, queue starts on free";
    detail "cfg-233" "harness git discovery lifecycle"
      "cancel all waiters, complete, rediscover same cwd"
      "entry retained, result shared, never cached";
    detail "cfg-234" "harness git spawn failure"
      "thread spawn error with waiters attached"
      "entry freed, waiters resolve none, warning wording";
    detail "cfg-235" "harness sleep toggle"
      "enabled and disabled, repeated true, toggle cycle"
      "acquire/release effects per arm, state retained";
    detail "cfg-236" "harness linux sleep fallback"
      "dead child, immediate exit, missing programs, retry"
      "preferred order, log-once latch, silent NotFound";
    detail "cfg-237" "platform linux sleep command"
      "both backends, parent death race, prctl failure"
      "args and null stdio verbatim, SIGTERM guard arms";
    detail "cfg-238" "platform macos assertion"
      "create, repeat acquire, release, failure codes"
      "single assertion, warning wording per failure";
    detail "cfg-239" "platform windows power request"
      "create failure, set failure, clear/close failure"
      "error wording and close-on-set-failure order";
    detail "cfg-240" "harness rustls provider"
      "fresh global, preinstalled global, repeat ensure"
      "aws-lc-rs installed once, preinstalled preserved";
    detail "cfg-241" "harness rustls scheme assert"
      "provider without required scheme on install arm"
      "assert wording, preinstalled arm never asserts" ]

let scan_expansion_plugin_sandbox_discovery_count =
  List.length differential_scan_expansion_plugin_sandbox_discovery

let differential_scan_registry_plugin_sandbox_discovery =
  ScanPathCache.differential_scan_registry_path_cache_buffer
  @ differential_scan_expansion_plugin_sandbox_discovery

let scan_registry_plugin_sandbox_discovery_count =
  List.length differential_scan_registry_plugin_sandbox_discovery

let scan_registry_plugin_sandbox_discovery_validate () =
  DifferentialScan.scan_registry_validate
    differential_scan_registry_plugin_sandbox_discovery

let scan_registry_plugin_sandbox_discovery_census () =
  List.map
    (fun method_ ->
      ( DifferentialScan.diff_method_to_string method_,
        List.length
          (List.filter
             (fun e -> e.DifferentialScan.ds_method = method_)
             differential_scan_registry_plugin_sandbox_discovery) ))
    [ DifferentialScan.Method_oracle_bytes;
      DifferentialScan.Method_pty;
      DifferentialScan.Method_mock_sse;
      DifferentialScan.Method_state_compare;
      DifferentialScan.Method_crate_golden;
      DifferentialScan.Method_platform_capture ]

let scan_id_registered_plugin_sandbox_discovery id =
  List.exists
    (fun e -> e.DifferentialScan.ds_id = id)
    differential_scan_registry_plugin_sandbox_discovery

let scan_detail_plugin_sandbox_discovery_complete () =
  List.length differential_scan_detail_plugin_sandbox_discovery
  = scan_expansion_plugin_sandbox_discovery_count
  && List.for_all
       (fun e ->
         List.length
           (List.filter
              (fun d -> d.detail_id = e.DifferentialScan.ds_id)
              differential_scan_detail_plugin_sandbox_discovery)
         = 1)
       differential_scan_expansion_plugin_sandbox_discovery
  && List.for_all
       (fun d ->
         d.detail_command <> "" && d.detail_input <> ""
         && d.detail_expected <> "")
       differential_scan_detail_plugin_sandbox_discovery

(* ---------- pending differentials ---------- *)

type pending_plugin_sandbox_discovery = {
  pending_id : string;
  pending_surface : string;
  pending_scan_id : string;
  pending_capture : string;
}

let pending_differentials_plugin_sandbox_discovery =
  [ { pending_id = "plugin-manifest-real-filesystem";
      pending_surface =
        "symlink_metadata/read_to_string mechanics on real fs";
      pending_scan_id = "cfg-223";
      pending_capture =
        "platform capture: symlinked root/parent/manifest trees" };
    { pending_id = "sandbox-policy-evaluation";
      pending_surface =
        "full-disk and can_write_path policy evaluation";
      pending_scan_id = "cfg-225";
      pending_capture =
        "state capture: materialized project roots, glob denies" };
    { pending_id = "nucleo-fold-table";
      pending_surface =
        "nucleo to_lower_case vs simple-fold table corners";
      pending_scan_id = "cfg-229";
      pending_capture = "pinned nucleo crate fold matrix" };
    { pending_id = "git-discovery-thread-runtime";
      pending_surface =
        "detached threads, Notify ordering, runtime shutdown";
      pending_scan_id = "cfg-232";
      pending_capture =
        "state capture: blocked probe across runtime shutdown" };
    { pending_id = "linux-sleep-helper-processes";
      pending_surface =
        "systemd/gnome helper spawn and PDEATHSIG delivery";
      pending_scan_id = "cfg-237";
      pending_capture =
        "platform capture: parent death, missing helpers" };
    { pending_id = "macos-windows-sleep-syscalls";
      pending_surface = "IOKit assertion and power-request syscalls";
      pending_scan_id = "cfg-238";
      pending_capture =
        "platform capture: assertion/request lifecycle" };
    { pending_id = "rustls-provider-registration";
      pending_surface =
        "real aws-lc-rs registration and algorithm contents";
      pending_scan_id = "cfg-240";
      pending_capture = "pinned rustls crate provider capture" };
    { pending_id = "serde-json-schema-probe";
      pending_surface =
        "serde_json duplicate-key and depth behaviour";
      pending_scan_id = "cfg-221";
      pending_capture = "pinned serde_json crate golden matrix" } ]

(* ---------- computed goldens ---------- *)

let precomputed_goldens_plugin_sandbox_discovery =
  let entry id input expected source =
    { Interp.pe_id = id; Interp.pe_kind = Interp.Pre_generic_text;
      Interp.pe_input = input; Interp.pe_expected = expected;
      Interp.pe_source = source }
  in
  [ entry "plugin-priority-index"
      "marketplace arms, sorted index insert/replace"
      "plugin-priority-shape" "utils/plugins/src/lib.rs";
    entry "plugin-slug-sigils"
      "slug fallback, underscore name, sigils, migrated root"
      "plugin-slug-shape" "utils/plugins/src";
    entry "plugin-schema-manifest"
      "schema statuses, precedence, symlink fail-closed"
      "plugin-manifest-shape"
      "utils/plugins/src/plugin_namespace.rs";
    entry "sandbox-summary-categories"
      "disabled, external, full-disk, read-only network"
      "sandbox-categories-shape"
      "utils/sandbox-summary/src/sandbox_summary.rs";
    entry "sandbox-summary-workspace"
      "workspace-write listing and custom arms"
      "sandbox-workspace-shape"
      "utils/sandbox-summary/src/sandbox_summary.rs";
    entry "fuzzy-match-scoring"
      "indices, window, prefix bonus, empty needle"
      "fuzzy-scoring-shape" "utils/fuzzy-match/src/lib.rs";
    entry "fuzzy-match-folding"
      "dotted I, sharp S, sigma and long S folding"
      "fuzzy-folding-shape" "utils/fuzzy-match/src/lib.rs";
    entry "git-root-walk"
      "ancestor walk, gitfile, HEAD rule, file base"
      "git-root-shape" "git-utils/src/info.rs";
    entry "git-discovery-sharing"
      "join at capacity, cancellation, no cache, spawn fail"
      "git-discovery-shape" "utils/git-discovery/src/lib.rs";
    entry "sleep-toggle-linux"
      "toggle effects, linux fallback and log latch"
      "sleep-linux-shape" "utils/sleep-inhibitor/src";
    entry "sleep-platform-backends"
      "macos assertion and windows request lifecycles"
      "sleep-platform-shape" "utils/sleep-inhibitor/src";
    entry "rustls-provider-install"
      "fresh install, preinstalled preserve, once repeat"
      "rustls-provider-shape" "utils/rustls-provider/src/lib.rs";
    entry "scan-expansion-plugin-sandbox-discovery"
      "cfg-218..cfg-241 merged registry 241 + details"
      "scan-plugin-sandbox-discovery-shape"
      "occx differential registry" ]
  @ List.map
      (fun pending ->
        { Interp.pe_id = pending.pending_id;
          Interp.pe_kind = Interp.Pre_generic_text;
          Interp.pe_input = pending.pending_capture;
          Interp.pe_expected =
            "<pending:" ^ pending.pending_surface ^ ">";
          Interp.pe_source = "scan " ^ pending.pending_scan_id })
      pending_differentials_plugin_sandbox_discovery

let not_found message = Error (Home.io_error Home.Kind_not_found message)

let precomputed_actual_plugin_sandbox_discovery entry =
  match entry.Interp.pe_id with
  | "plugin-priority-index" ->
      let index =
        Plugin.plugin_index_empty
        |> fun index ->
        Plugin.plugin_index_insert index "zeta@openai-bundled"
          Plugin.plugin_metadata_default
        |> fun index ->
        Plugin.plugin_index_insert index "alpha"
          Plugin.plugin_metadata_default
        |> fun index ->
        Plugin.plugin_index_insert index "alpha"
          { Plugin.plugin_metadata_default with
            Plugin.metadata_description = Some "replaced" }
      in
      if
        Plugin.plugin_priority_for_local_id "x@openai-bundled"
        = Plugin.Priority_bundled
        && Plugin.plugin_priority_for_local_id
             "x@y@openai-primary-runtime"
           = Plugin.Priority_bundled
        && Plugin.plugin_priority_for_local_id "openai-bundled"
           = Plugin.Priority_user
        && Plugin.plugin_priority_for_local_id "x@other"
           = Plugin.Priority_user
        && Plugin.plugin_index_keys index
           = [ "alpha"; "zeta@openai-bundled" ]
        && (match Plugin.plugin_index_get index "alpha" with
            | Some metadata ->
                metadata.Plugin.metadata_description
                = Some "replaced"
            | None -> false)
      then "plugin-priority-shape"
      else "plugin-priority-mismatch"
  | "plugin-slug-sigils" ->
      if
        Plugin.sanitize_slug "Hello, World!" = "hello--world"
        && Plugin.sanitize_slug "---" = "app"
        && Plugin.sanitize_slug "" = "app"
        && Plugin.sanitize_name "My App" = "my_app"
        && Plugin.tool_mention_sigil = '$'
        && Plugin.plugin_text_mention_sigil = '@'
        && Plugin.migrated_command_skills_root "/plugins/sample/"
           = "/plugins/sample/.codex-plugin/migrated-command-skills"
      then "plugin-slug-shape"
      else "plugin-slug-mismatch"
  | "plugin-schema-manifest" ->
      let supported =
        Printf.sprintf "{\"$schema\":\"%s\",\"name\":\"portable\"}"
          Plugin.agent_plugin_schema_uri
      in
      let facts root_contents legacy =
        { Plugin.symlink_metadata =
            (fun path ->
              if path = "/root/plugin.json" then
                match root_contents with
                | Some _ -> Ok Plugin.Manifest_regular_file
                | None -> not_found "missing"
              else if
                List.mem path
                  [ "/root/.codex-plugin";
                    "/root/.claude-plugin";
                    "/root/.cursor-plugin" ]
              then Ok Plugin.Manifest_directory
              else if List.mem path legacy then
                Ok Plugin.Manifest_regular_file
              else not_found "missing");
          Plugin.read_to_string =
            (fun _ ->
              match root_contents with
              | Some contents -> Ok contents
              | None -> not_found "missing") }
      in
      let symlink_facts =
        { Plugin.symlink_metadata =
            (fun path ->
              if path = "/root/plugin.json" then
                Ok Plugin.Manifest_symlink
              else Ok Plugin.Manifest_directory);
          Plugin.read_to_string = (fun _ -> Ok supported) }
      in
      if
        Plugin.agent_plugin_schema_status supported
        = Plugin.Schema_supported
        && Plugin.agent_plugin_schema_status
             "{\"$schema\":\"https://agent-plugins.org/schemas/2.0.0/plugin.schema.json\"}"
           = Plugin.Schema_unsupported
        && Plugin.agent_plugin_schema_status "{\"name\":\"npm\"}"
           = Plugin.Schema_unrelated
        && Plugin.agent_plugin_schema_status "not json"
           = Plugin.Schema_unrelated
        && Plugin.find_plugin_manifest_path
             (facts (Some supported)
                [ "/root/.codex-plugin/plugin.json" ])
             "/root"
           = Some "/root/plugin.json"
        && Plugin.find_plugin_manifest_path
             (facts (Some "{\"name\":\"npm\"}")
                [ "/root/.claude-plugin/plugin.json";
                  "/root/.cursor-plugin/plugin.json" ])
             "/root"
           = Some "/root/.claude-plugin/plugin.json"
        && Plugin.find_plugin_manifest_path symlink_facts "/root"
           = None
      then "plugin-manifest-shape"
      else "plugin-manifest-mismatch"
  | "sandbox-summary-categories" ->
      let facts full_disk =
        { Summary.has_full_disk_write_access = full_disk;
          Summary.can_write_path = (fun _ -> true);
          Summary.cwd_is_opaque = false;
          Summary.cwd_convention = Some Summary.Convention_posix;
          Summary.inferred_native_path_string = (fun path -> path) }
      in
      if
        Summary.summarize_permission_profile (facts false)
          Summary.Profile_disabled "/repo" [ "/repo" ]
        = "danger-full-access"
        && Summary.summarize_permission_profile (facts false)
             (Summary.Profile_external Summary.Network_restricted)
             "/repo" [ "/repo" ]
           = "external-sandbox"
        && Summary.summarize_permission_profile (facts true)
             (Summary.read_only_profile Summary.Network_enabled)
             "/repo" [ "/repo" ]
           = "danger-full-access"
        && Summary.summarize_permission_profile (facts true)
             (Summary.read_only_profile Summary.Network_restricted)
             "/repo" [ "/repo" ]
           = "external-sandbox"
        && Summary.summarize_permission_profile (facts false)
             (Summary.read_only_profile Summary.Network_enabled)
             "/repo" [ "/repo" ]
           = "read-only (network access enabled)"
      then "sandbox-categories-shape"
      else "sandbox-categories-mismatch"
  | "sandbox-summary-workspace" ->
      let facts =
        { Summary.has_full_disk_write_access = false;
          Summary.can_write_path = (fun _ -> true);
          Summary.cwd_is_opaque = false;
          Summary.cwd_convention = Some Summary.Convention_posix;
          Summary.inferred_native_path_string = (fun path -> path) }
      in
      let profile =
        Summary.workspace_write_profile ~exclude_tmpdir_env_var:false
          ~exclude_slash_tmp:false Summary.Network_restricted
      in
      let custom =
        Summary.managed_profile
          [ Summary.sandbox_entry
              (Summary.Path_special
                 (Summary.Special_project_roots (Some "src")))
              Summary.Access_write ]
          Summary.Network_restricted
      in
      if
        Summary.summarize_permission_profile facts profile "/repo"
          [ "/repo"; "/repo-extra" ]
        = "workspace-write [workdir, /tmp, $TMPDIR, /repo-extra]"
        && Summary.summarize_permission_profile_category facts
             profile "/repo" [ "/repo" ]
           = "workspace-write"
        && Summary.summarize_permission_profile facts custom "/repo"
             [ "/repo" ]
           = "custom permissions"
      then "sandbox-workspace-shape"
      else "sandbox-workspace-mismatch"
  | "fuzzy-match-scoring" ->
      if
        Fuzzy.fuzzy_match "hello" "hl" = Some ([ 0; 2 ], -99)
        && Fuzzy.fuzzy_match "abc" "abc" = Some ([ 0; 1; 2 ], -100)
        && Fuzzy.fuzzy_match "a-b-c" "abc" = Some ([ 0; 2; 4 ], -98)
        && Fuzzy.fuzzy_match "my_file" "file"
           = Some ([ 3; 4; 5; 6 ], 0)
        && Fuzzy.fuzzy_match "anything" ""
           = Some ([], Fuzzy.i32_max)
        && Fuzzy.fuzzy_match "hello" "z" = None
      then "fuzzy-scoring-shape"
      else "fuzzy-scoring-mismatch"
  | "fuzzy-match-folding" ->
      if
        Fuzzy.fuzzy_match "\xc4\xb0stanbul" "is"
        = Some ([ 0; 1 ], -99)
        && Fuzzy.fuzzy_match "stra\xc3\x9fe" "strasse" = None
        && Fuzzy.fuzzy_match "FooBar" "foO"
           = Some ([ 0; 1; 2 ], -100)
        && Fuzzy.fold_for_match "AbC" = "abc"
      then "fuzzy-folding-shape"
      else "fuzzy-folding-mismatch"
  | "git-root-walk" ->
      let facts =
        { Git.is_dir =
            (fun path -> path = "/repo/sub" || path = "/repo");
          Git.path_exists =
            (fun path ->
              List.mem path [ "/repo/.git"; "/repo/.git/HEAD" ]);
          Git.dot_git_is_dir = (fun path -> path = "/repo/.git") }
      in
      let headless =
        { facts with
          Git.path_exists = (fun path -> path = "/repo/.git") }
      in
      if
        Git.get_git_repo_root facts "/repo/sub" = Some "/repo"
        && Git.get_git_repo_root facts "/repo/sub/file.txt"
           = Some "/repo"
        && Git.get_git_repo_root headless "/repo/sub" = None
        && Git.path_pop "/" = None
        && Git.path_pop "/repo/" = Some "/"
      then "git-root-shape"
      else "git-root-mismatch"
  | "git-discovery-sharing" ->
      let discovery = Git.git_root_discovery_new ~capacity:1 () in
      let started =
        match Git.discover_step discovery "/first" with
        | Git.Discover_started probe -> Some probe
        | _ -> None
      in
      let joined =
        match Git.discover_step discovery "/first" with
        | Git.Discover_joined _ -> true
        | _ -> false
      in
      let waiting =
        Git.discover_step discovery "/second"
        = Git.Discover_wait_for_capacity
      in
      (match started with
       | Some probe ->
           Git.discover_cancel probe;
           Git.probe_complete discovery probe (Some "/first")
       | None -> ());
      let fresh =
        match Git.discover_step discovery "/first" with
        | Git.Discover_started probe ->
            ignore (Git.probe_spawn_failed discovery probe);
            Git.probe_await probe = Some None
            && Git.in_flight_count discovery = 0
        | _ -> false
      in
      if started <> None && joined && waiting && fresh then
        "git-discovery-shape"
      else "git-discovery-mismatch"
  | "sleep-toggle-linux" ->
      let inhibitor = Sleep.sleep_inhibitor_new true in
      let disabled = Sleep.sleep_inhibitor_new false in
      let facts =
        { Sleep.spawn_backend =
            (fun backend ->
              match backend with
              | Sleep.Backend_systemd_inhibit ->
                  not_found "missing"
              | Sleep.Backend_gnome_session_inhibit -> Ok 42);
          Sleep.try_wait = (fun _ -> Ok Sleep.Child_running);
          Sleep.kill_child = (fun _ -> Ok ());
          Sleep.wait_child = (fun _ -> Ok ()) }
      in
      let linux = Sleep.linux_sleep_inhibitor_new () in
      let warnings = Sleep.linux_acquire facts linux in
      let command =
        Sleep.linux_spawn_command Sleep.Backend_systemd_inhibit
      in
      if
        Sleep.set_turn_running inhibitor true
        = Sleep.Effect_acquire
        && Sleep.set_turn_running inhibitor true
           = Sleep.Effect_acquire
        && Sleep.set_turn_running inhibitor false
           = Sleep.Effect_release
        && Sleep.set_turn_running disabled true
           = Sleep.Effect_release
        && Sleep.is_turn_running disabled
        && warnings = []
        && linux.Sleep.linux_preferred_backend
           = Some Sleep.Backend_gnome_session_inhibit
        && command.Sleep.command_program = "systemd-inhibit"
        && List.mem "--what=idle" command.Sleep.command_args
        && Sleep.linux_release facts linux = []
      then "sleep-linux-shape"
      else "sleep-linux-mismatch"
  | "sleep-platform-backends" ->
      let macos = Sleep.macos_sleep_inhibitor_new () in
      let create _ _ _ = Ok 7 in
      let macos_warnings = Sleep.macos_acquire create macos in
      let macos_repeat = Sleep.macos_acquire create macos in
      let macos_release =
        Sleep.macos_release (fun _ -> Sleep.iokit_return_success)
          macos
      in
      let windows = Sleep.windows_sleep_inhibitor_new () in
      let facts =
        { Sleep.power_create_request =
            (fun ~version:_ ~flags:_ ~wide_reason:_ -> Some 9);
          Sleep.power_set_request = (fun _ _ -> true);
          Sleep.power_clear_request = (fun _ _ -> true);
          Sleep.close_handle = (fun _ -> true);
          Sleep.last_os_error = (fun () -> "unused") }
      in
      if
        macos_warnings = [] && macos_repeat = []
        && macos_release = []
        && Sleep.windows_acquire facts windows = []
        && Sleep.windows_release facts windows = []
        && Sleep.encode_wide_reason "ab" = [ 97; 98; 0 ]
      then "sleep-platform-shape"
      else "sleep-platform-mismatch"
  | "rustls-provider-install" ->
      let global = Rustls.rustls_global_new () in
      let init = Rustls.rustls_provider_init_new () in
      Rustls.ensure_rustls_crypto_provider init global;
      Rustls.ensure_rustls_crypto_provider init global;
      let installed =
        match Rustls.get_default global with
        | Some provider ->
            Rustls.provider_supports_required_signature_scheme
              provider
        | None -> false
      in
      let preinstalled_global = Rustls.rustls_global_new () in
      let empty_provider =
        { Rustls.provider_name = "host";
          Rustls.provider_supported_schemes = [] }
      in
      ignore
        (Rustls.install_default preinstalled_global empty_provider);
      Rustls.ensure_rustls_crypto_provider
        (Rustls.rustls_provider_init_new ()) preinstalled_global;
      let preserved =
        match Rustls.get_default preinstalled_global with
        | Some provider -> provider.Rustls.provider_name = "host"
        | None -> false
      in
      if installed && preserved then "rustls-provider-shape"
      else "rustls-provider-mismatch"
  | "scan-expansion-plugin-sandbox-discovery" ->
      if
        scan_expansion_plugin_sandbox_discovery_count = 24
        && scan_registry_plugin_sandbox_discovery_count = 241
        && scan_registry_plugin_sandbox_discovery_validate ()
           = Ok ()
        && scan_detail_plugin_sandbox_discovery_complete ()
        && ScanHomeJson.filename_norm_violations
             [ "codex_config_plugin_namespace.ml";
               "codex_config_sandbox_summary.ml";
               "codex_config_fuzzy_matching.ml";
               "codex_config_git_root_discovery.ml";
               "codex_config_sleep_inhibition.ml";
               "codex_config_rustls_provider.ml";
               "codex_config_scan_plugin_sandbox_discovery.ml" ]
           = []
        && List.for_all
             (fun pending ->
               scan_id_registered_plugin_sandbox_discovery
                 pending.pending_scan_id)
             pending_differentials_plugin_sandbox_discovery
      then "scan-plugin-sandbox-discovery-shape"
      else "scan-plugin-sandbox-discovery-mismatch"
  | _ -> entry.Interp.pe_expected

let precomputed_verify_plugin_sandbox_discovery () =
  Interp.precomputed_run precomputed_goldens_plugin_sandbox_discovery
    precomputed_actual_plugin_sandbox_discovery

let scan_plugin_sandbox_discovery_remaining_long_tail =
  [ "pending goldens plugin/sandbox/discovery close only in \
     the differential loop (crate/platform/state capture); \
     pending never passes; every scan verdict is not-run";
    "real filesystem, threads, helper processes and OS \
     power/TLS registration stay behind injected facts in \
     the owning tracks";
    "filename norm scan is resident (cfg-145): re-run over \
     every occx directory each round, rename residue to \
     semantic class/module names before other work";
    "differential scan execution itself (241 surfaces: \
     cfg-01..cfg-241 in COVERAGE.md)" ]
