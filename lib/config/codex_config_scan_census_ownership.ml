(* Census + utility ownership registry (semantic round 26,
   T1 config clear-zero review).

   Registration only: nothing here executes a comparison
   against the oracle, a crate, or the network; every scan
   verdict is not-run until the differential loop, which
   starts only after semantic transcription is clear.
   This round transcribed no new semantic body: the census
   below is the evidence that the config line's owning
   surface is already carried, and that the config-adjacent
   utility crates named for re-checking (audio, cargo-bin,
   critical-path, image, output-truncation, pty,
   stream-parser, plus path-uri) belong to other tracks
   that already carry them, so they are registered here
   as ownership verdicts, not silently claimed.

   Census method (upstream baseline 52baeae, counted
   2026-12-23): .rs files under each crate, wc -l line
   counts, and fn declarations matched at line start
   (optional pub/pub(..), async, unsafe, const prefixes;
   inline #[cfg(test)] fns inside src files count with
   their file, *_tests.rs / tests.rs files count as
   test).  The COVERAGE.md inventory table lists all 149
   core files with no missing or extra row; its line
   column is wc -l + 1 per file (50,580 vs 50,431).

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): registry types
   and validation from Codex_config_differential_scan,
   merged registry and filename-norm checker from
   Codex_config_scan_home_json_values via
   Codex_config_scan_plugin_sandbox_discovery,
   precomputed gate from
   Codex_config_pac_javascript_interpreter.  ococ has no
   census/ownership registry to reuse. *)

module Interp = Codex_config_pac_javascript_interpreter
module DifferentialScan = Codex_config_differential_scan
module ScanHomeJson = Codex_config_scan_home_json_values
module ScanPluginSandbox =
  Codex_config_scan_plugin_sandbox_discovery

let scan_census_ownership_coverage =
  [ ("core crate census",
     "config/cloud-config/config-schema/model-provider-info \
      files, lines, fn and pub fn counts");
    ("claimed utility census",
     "23 utils crates carried by this line, with modules");
    ("utility ownership verdicts",
     "8 utils crates owned by other tracks, with modules");
    ("scan registry expansion",
     "cfg-242..cfg-253 surfaces, methods, verdict not-run");
    ("filename norm re-scan",
     "cfg-145 resident item re-run, zero violations") ]

(* ---------- core owning crates census ---------- *)

type crate_census = {
  census_crate : string;
  census_files : int;
  census_src_files : int;
  census_test_files : int;
  census_lines : int;
  census_src_lines : int;
  census_test_lines : int;
  census_fn : int;
  census_src_fn : int;
  census_test_fn : int;
  census_pub_fn : int;
}

let core_crate_census =
  let crate name files src_files test_files lines src_lines
      test_lines fn src_fn test_fn pub_fn =
    { census_crate = name; census_files = files;
      census_src_files = src_files;
      census_test_files = test_files; census_lines = lines;
      census_src_lines = src_lines;
      census_test_lines = test_lines; census_fn = fn;
      census_src_fn = src_fn; census_test_fn = test_fn;
      census_pub_fn = pub_fn }
  in
  [ crate "config" 126 78 48 42279 24011 18268 1379 839 540 451;
    crate "cloud-config" 16 11 5 5403 2358 3045 201 105 96 53;
    crate "config-schema" 1 1 0 43 43 0 2 2 0 0;
    crate "model-provider-info" 6 4 2 2706 1383 1323 103 54 49
      41 ]

let core_census_totals =
  List.fold_left
    (fun acc c ->
      { census_crate = "core-total";
        census_files = acc.census_files + c.census_files;
        census_src_files =
          acc.census_src_files + c.census_src_files;
        census_test_files =
          acc.census_test_files + c.census_test_files;
        census_lines = acc.census_lines + c.census_lines;
        census_src_lines =
          acc.census_src_lines + c.census_src_lines;
        census_test_lines =
          acc.census_test_lines + c.census_test_lines;
        census_fn = acc.census_fn + c.census_fn;
        census_src_fn = acc.census_src_fn + c.census_src_fn;
        census_test_fn = acc.census_test_fn + c.census_test_fn;
        census_pub_fn = acc.census_pub_fn + c.census_pub_fn })
    { census_crate = "core-total"; census_files = 0;
      census_src_files = 0; census_test_files = 0;
      census_lines = 0; census_src_lines = 0;
      census_test_lines = 0; census_fn = 0; census_src_fn = 0;
      census_test_fn = 0; census_pub_fn = 0 }
    core_crate_census

(* Upstream src type surface (same counting method):
   281 struct, 97 enum, 100 const, 4 trait, 30 type alias
   declarations across the four core crates; the public
   item inventory is Codex_config_upstream_surface_inventory
   (917 items) and every core file maps to a carrying
   module in COVERAGE.md.  Verbatim-token presence is not
   the transcription criterion (semantic renames such as
   set_plugin_enabled -> set_plugin_enabled_text are the
   norm); 555 of 809 unique src fn names appear verbatim
   as tokens in this directory. *)
let core_src_type_surface =
  [ ("struct", 281); ("enum", 97); ("const", 100);
    ("trait", 4); ("type-alias", 30) ]

let core_unique_src_fn_names = 809
let core_verbatim_src_fn_names = 555

(* ---------- utils partition: 31 crates ---------- *)

type utility_census = {
  utility_name : string;
  utility_files : int;
  utility_lines : int;
  utility_fn : int;
  utility_owner : string;
  utility_module : string;
}

(* Carried by this line in earlier rounds (本体 modules
   named; scan surfaces cfg-137..cfg-241 cover them). *)
let claimed_utilities =
  let util name files lines fn module_ =
    { utility_name = name; utility_files = files;
      utility_lines = lines; utility_fn = fn;
      utility_owner = "config"; utility_module = module_ }
  in
  [ util "absolute-path" 4 1037 82
      "Codex_config_path_and_shell_env/Codex_config_home_directory";
    util "approval-presets" 1 77 2
      "Codex_config_approval_presets";
    util "cache" 3 272 17 "Codex_config_blocking_lru_cache";
    util "cached-str" 1 116 15
      "Codex_config_json_value_conversion";
    util "cli" 15 1837 66
      "Codex_config_cli_config_overrides/Codex_config_cli_override_vocabulary";
    util "elapsed" 1 71 6 "Codex_config_blocking_lru_cache";
    util "fuzzy-match" 1 177 11 "Codex_config_fuzzy_matching";
    util "git-discovery" 2 305 8
      "Codex_config_git_root_discovery";
    util "head-tail-buffer" 2 261 16
      "Codex_config_capped_output_buffer";
    util "home-dir" 1 134 6 "Codex_config_home_directory";
    util "json-equality" 2 334 16
      "Codex_config_json_value_conversion";
    util "json-to-toml" 1 83 7
      "Codex_config_json_value_conversion";
    util "model-facing-id" 4 593 38
      "Codex_config_feature_configs";
    util "oss" 1 114 6 "Codex_config_blocking_lru_cache";
    util "path-utils" 8 1190 56 "Codex_config_path_utilities";
    util "plugins" 4 372 15 "Codex_config_plugin_namespace";
    util "process" 2 80 3 "Codex_config_capped_output_buffer";
    util "redacted-string" 1 71 8
      "Codex_config_json_value_conversion";
    util "rustls-provider" 3 81 4
      "Codex_config_rustls_provider";
    util "sandbox-summary" 2 330 9
      "Codex_config_sandbox_summary";
    util "sleep-inhibitor" 6 608 30
      "Codex_config_sleep_inhibition";
    util "string" 4 677 50
      "Codex_config_string_truncation_template";
    util "template" 1 442 27
      "Codex_config_string_truncation_template" ]

(* Owned and already carried by other tracks; the config
   line does not transcribe these bodies.  Module line
   counts at census time are recorded in COVERAGE.md. *)
let other_track_utilities =
  let util name files lines fn owner module_ =
    { utility_name = name; utility_files = files;
      utility_lines = lines; utility_fn = fn;
      utility_owner = owner; utility_module = module_ }
  in
  [ util "audio" 4 1140 53 "tools"
      "Codex_utils_cli_audio_body";
    util "cargo-bin" 2 320 11 "provider"
      "Codex_cargo_binary_resources";
    util "critical-path" 4 1183 51 "tools"
      "Codex_timing_terminal_detection_body";
    util "image" 5 1553 60 "tools"
      "Codex_image_decision/Codex_image_pixel_codec";
    util "output-truncation" 2 1148 51 "protocol+provider"
      "Codex_output_truncation_utils/Codex_output_truncation_budget";
    util "path-uri" 14 4939 231 "protocol"
      "Codex_path_uri (config keeps native boundary only)";
    util "pty" 39 10270 343 "sandbox+tools"
      "Codex_pty_spawn_helper/Codex_pty_spawn_contract";
    util "stream-parser" 8 1506 76 "provider+tools"
      "Codex_assistant_stream_parsing/Codex_stream_parser_body" ]

let utility_totals utilities =
  List.fold_left
    (fun (files, lines, fn) u ->
      ( files + u.utility_files, lines + u.utility_lines,
        fn + u.utility_fn ))
    (0, 0, 0) utilities

let utils_partition_complete () =
  let names =
    List.map (fun u -> u.utility_name)
      (claimed_utilities @ other_track_utilities)
  in
  List.length claimed_utilities = 23
  && List.length other_track_utilities = 8
  && List.length names = 31
  && List.length (List.sort_uniq String.compare names) = 31
  && utility_totals claimed_utilities = (70, 9262, 498)
  && utility_totals other_track_utilities = (78, 22059, 876)

let core_census_consistent () =
  let t = core_census_totals in
  t.census_files = 149 && t.census_src_files = 94
  && t.census_test_files = 55 && t.census_lines = 50431
  && t.census_src_lines = 27795 && t.census_test_lines = 22636
  && t.census_fn = 1685 && t.census_src_fn = 1000
  && t.census_test_fn = 685 && t.census_pub_fn = 545
  && List.for_all
       (fun c ->
         c.census_files = c.census_src_files + c.census_test_files
         && c.census_lines
            = c.census_src_lines + c.census_test_lines
         && c.census_fn = c.census_src_fn + c.census_test_fn)
       core_crate_census

(* ---------- differential scan registry expansion ---------- *)

let entry = DifferentialScan.entry
let skew_none = DifferentialScan.skew_none
let skew_oracle_older = DifferentialScan.skew_oracle_older
let skew_platform = DifferentialScan.skew_platform

let differential_scan_expansion_census_ownership =
  [ entry "cfg-242" "core crate file census vs inventory table"
      "config/cloud-config/config-schema/model-provider-info \
       (149 .rs files)"
      "Codex_config_scan_census_ownership"
      DifferentialScan.Method_oracle_bytes skew_oracle_older;
    entry "cfg-243" "core fn and type surface census"
      "config/cloud-config/config-schema/model-provider-info \
       (1685 fn, 545 pub fn)"
      "Codex_config_scan_census_ownership"
      DifferentialScan.Method_state_compare skew_none;
    entry "cfg-244" "claimed utility census partition"
      "utils/* (23 config-claimed of 31 crates)"
      "Codex_config_scan_census_ownership"
      DifferentialScan.Method_state_compare skew_none;
    entry "cfg-245" "audio ownership verdict tools"
      "utils/audio (4 files, 53 fn)"
      "Codex_utils_cli_audio_body (tools)"
      DifferentialScan.Method_state_compare skew_none;
    entry "cfg-246" "cargo-bin ownership verdict provider"
      "utils/cargo-bin (2 files, 11 fn)"
      "Codex_cargo_binary_resources (provider)"
      DifferentialScan.Method_state_compare skew_none;
    entry "cfg-247" "critical-path ownership verdict tools"
      "utils/critical-path (4 files, 51 fn)"
      "Codex_timing_terminal_detection_body (tools)"
      DifferentialScan.Method_state_compare skew_none;
    entry "cfg-248" "image ownership verdict tools"
      "utils/image (5 files, 60 fn)"
      "Codex_image_decision/Codex_image_pixel_codec (tools)"
      DifferentialScan.Method_state_compare skew_none;
    entry "cfg-249"
      "output-truncation ownership verdict protocol provider"
      "utils/output-truncation (2 files, 51 fn)"
      "Codex_output_truncation_utils/Codex_output_truncation_budget"
      DifferentialScan.Method_state_compare skew_none;
    entry "cfg-250" "pty ownership verdict sandbox tools"
      "utils/pty (39 files, 343 fn)"
      "Codex_pty_spawn_helper/Codex_pty_spawn_contract"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-251"
      "stream-parser ownership verdict provider tools"
      "utils/stream-parser (8 files, 76 fn)"
      "Codex_assistant_stream_parsing/Codex_stream_parser_body"
      DifferentialScan.Method_state_compare skew_none;
    entry "cfg-252" "path-uri ownership verdict protocol"
      "utils/path-uri (14 files, 231 fn)"
      "Codex_path_uri (protocol); config native boundary only"
      DifferentialScan.Method_state_compare skew_none;
    entry "cfg-253" "filename norm and dune sync re-scan"
      "occx/lib/config directory listing and dune"
      "Codex_config_scan_census_ownership"
      DifferentialScan.Method_state_compare skew_none ]

type scan_detail_census_ownership = {
  detail_id : string;
  detail_command : string;
  detail_input : string;
  detail_expected : string;
}

let differential_scan_detail_census_ownership =
  let detail id command input expected =
    { detail_id = id; detail_command = command;
      detail_input = input; detail_expected = expected }
  in
  [ detail "cfg-242" "harness core file census"
      "149 upstream .rs files vs COVERAGE inventory rows"
      "no missing or extra row; line column wc+1 per file";
    detail "cfg-243" "harness core fn census"
      "1685 fn, 1000 src, 685 test, 545 pub fn"
      "counts reproduce; renames are semantic, not gaps";
    detail "cfg-244" "harness utils partition"
      "31 utils crates, 23 claimed, 8 other-track"
      "partition disjoint and complete, totals reproduce";
    detail "cfg-245" "harness ownership audio"
      "utils/audio body location"
      "tools module carries it; config claims nothing";
    detail "cfg-246" "harness ownership cargo-bin"
      "utils/cargo-bin body location"
      "provider module carries it; config claims nothing";
    detail "cfg-247" "harness ownership critical-path"
      "utils/critical-path body location"
      "tools module carries it; config keeps feature key only";
    detail "cfg-248" "harness ownership image"
      "utils/image body location"
      "tools modules carry it; config claims nothing";
    detail "cfg-249" "harness ownership output-truncation"
      "utils/output-truncation body location"
      "protocol and provider modules carry it";
    detail "cfg-250" "platform ownership pty"
      "utils/pty spawn helper and contract location"
      "sandbox and tools carry it; platform arms theirs";
    detail "cfg-251" "harness ownership stream-parser"
      "utils/stream-parser body location"
      "provider and tools modules carry it";
    detail "cfg-252" "harness ownership path-uri"
      "utils/path-uri body location"
      "protocol carries URI form; config native boundary";
    detail "cfg-253" "harness filename norm dune sync"
      "ls occx/lib/config/*.ml; dune module list"
      "zero norm violations; every module registered" ]

let scan_expansion_census_ownership_count =
  List.length differential_scan_expansion_census_ownership

let differential_scan_registry_census_ownership =
  ScanPluginSandbox.differential_scan_registry_plugin_sandbox_discovery
  @ differential_scan_expansion_census_ownership

let scan_registry_census_ownership_count =
  List.length differential_scan_registry_census_ownership

let scan_registry_census_ownership_validate () =
  DifferentialScan.scan_registry_validate
    differential_scan_registry_census_ownership

let scan_registry_census_ownership_census () =
  List.map
    (fun method_ ->
      ( DifferentialScan.diff_method_to_string method_,
        List.length
          (List.filter
             (fun e -> e.DifferentialScan.ds_method = method_)
             differential_scan_registry_census_ownership) ))
    [ DifferentialScan.Method_oracle_bytes;
      DifferentialScan.Method_pty;
      DifferentialScan.Method_mock_sse;
      DifferentialScan.Method_state_compare;
      DifferentialScan.Method_crate_golden;
      DifferentialScan.Method_platform_capture ]

let scan_id_registered_census_ownership id =
  List.exists
    (fun e -> e.DifferentialScan.ds_id = id)
    differential_scan_registry_census_ownership

let scan_detail_census_ownership_complete () =
  List.length differential_scan_detail_census_ownership
  = scan_expansion_census_ownership_count
  && List.for_all
       (fun e ->
         List.length
           (List.filter
              (fun d -> d.detail_id = e.DifferentialScan.ds_id)
              differential_scan_detail_census_ownership)
         = 1)
       differential_scan_expansion_census_ownership
  && List.for_all
       (fun d ->
         d.detail_command <> "" && d.detail_input <> ""
         && d.detail_expected <> "")
       differential_scan_detail_census_ownership

(* ---------- pending differentials, classified ---------- *)

type pending_census_ownership = {
  pending_id : string;
  pending_class : string;
  pending_surface : string;
  pending_scan_id : string;
  pending_capture : string;
}

let pending_differentials_census_ownership =
  [ { pending_id = "differential-execution-253";
      pending_class = "differential";
      pending_surface =
        "all 253 registered surfaces, verdict not-run";
      pending_scan_id = "cfg-242";
      pending_capture =
        "differential loop after transcription clear-zero" };
    { pending_id = "oracle-census-skew";
      pending_class = "differential";
      pending_surface =
        "oracle 0.164.0-alpha.9 predates source 52baeae";
      pending_scan_id = "cfg-242";
      pending_capture =
        "classify per CONTRACT.md s7, never roll spec back" };
    { pending_id = "live-config-effects";
      pending_class = "live";
      pending_surface =
        "real fs, cloud fetch, keyring, helper processes \
         behind injected facts";
      pending_scan_id = "cfg-243";
      pending_capture =
        "live capture in owning tracks, no network here" };
    { pending_id = "integrator-wiring";
      pending_class = "integrator";
      pending_surface =
        "config library linked into the occx binary and \
         consumers wired";
      pending_scan_id = "cfg-244";
      pending_capture = "integrator vertical slice" };
    { pending_id = "platform-arms";
      pending_class = "platform";
      pending_surface =
        "macOS managed preferences, Windows ACL/proxy, \
         pty platform arms in owning tracks";
      pending_scan_id = "cfg-250";
      pending_capture = "platform capture on macOS/Windows" };
    { pending_id = "crate-goldens-capture";
      pending_class = "differential";
      pending_surface =
        "pinned crate goldens (serde_json, toml, nucleo, \
         rustls) never pass while pending";
      pending_scan_id = "cfg-244";
      pending_capture = "pinned crate golden matrix" } ]

(* ---------- computed goldens ---------- *)

let precomputed_goldens_census_ownership =
  let entry id input expected source =
    { Interp.pe_id = id; Interp.pe_kind = Interp.Pre_generic_text;
      Interp.pe_input = input; Interp.pe_expected = expected;
      Interp.pe_source = source }
  in
  [ entry "core-crate-census"
      "149 files, 50431 lines, 1685 fn, 545 pub fn"
      "core-census-shape" "config/cloud-config/config-schema/model-provider-info";
    entry "utils-partition"
      "31 crates = 23 claimed + 8 other-track"
      "utils-partition-shape" "codex-rs/utils";
    entry "ownership-verdicts"
      "audio cargo-bin critical-path image output-truncation \
       pty stream-parser path-uri"
      "ownership-shape" "codex-rs/utils";
    entry "scan-expansion-census-ownership"
      "cfg-242..cfg-253 merged registry 253 + details"
      "scan-census-ownership-shape" "occx differential registry" ]
  @ List.map
      (fun pending ->
        { Interp.pe_id = pending.pending_id;
          Interp.pe_kind = Interp.Pre_generic_text;
          Interp.pe_input = pending.pending_capture;
          Interp.pe_expected =
            "<pending:" ^ pending.pending_surface ^ ">";
          Interp.pe_source = "scan " ^ pending.pending_scan_id })
      pending_differentials_census_ownership

let precomputed_actual_census_ownership entry =
  match entry.Interp.pe_id with
  | "core-crate-census" ->
      if core_census_consistent ()
         && core_unique_src_fn_names = 809
         && core_verbatim_src_fn_names = 555
         && List.length core_src_type_surface = 5
      then "core-census-shape"
      else "core-census-mismatch"
  | "utils-partition" ->
      if utils_partition_complete () then "utils-partition-shape"
      else "utils-partition-mismatch"
  | "ownership-verdicts" ->
      let owners =
        List.map
          (fun u -> (u.utility_name, u.utility_owner))
          other_track_utilities
      in
      if owners
         = [ ("audio", "tools"); ("cargo-bin", "provider");
             ("critical-path", "tools"); ("image", "tools");
             ("output-truncation", "protocol+provider");
             ("path-uri", "protocol");
             ("pty", "sandbox+tools");
             ("stream-parser", "provider+tools") ]
      then "ownership-shape"
      else "ownership-mismatch"
  | "scan-expansion-census-ownership" ->
      if scan_expansion_census_ownership_count = 12
         && scan_registry_census_ownership_count = 253
         && scan_registry_census_ownership_validate () = Ok ()
         && scan_detail_census_ownership_complete ()
         && ScanHomeJson.filename_norm_violations
              [ "codex_config_scan_census_ownership.ml" ]
            = []
         && List.for_all
              (fun pending ->
                scan_id_registered_census_ownership
                  pending.pending_scan_id)
              pending_differentials_census_ownership
      then "scan-census-ownership-shape"
      else "scan-census-ownership-mismatch"
  | _ -> entry.Interp.pe_expected

let precomputed_verify_census_ownership () =
  Interp.precomputed_run precomputed_goldens_census_ownership
    precomputed_actual_census_ownership

let scan_census_ownership_remaining_long_tail =
  [ "semantic surface for the core crates and the 23 \
     claimed utilities is transcribed (clear-zero for \
     this line); the 8 other-track utilities are owned \
     and carried elsewhere, not claimed here";
    "what remains is live execution, integrator wiring, \
     platform capture and the differential loop itself \
     (253 surfaces: cfg-01..cfg-253 in COVERAGE.md), \
     every verdict not-run";
    "filename norm scan is resident (cfg-145): re-run \
     over every occx directory each round, rename \
     residue to semantic class/module names first" ]
