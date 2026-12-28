(* Cli module rename registry + filename-norm scan
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   User rule: no serial-number filenames (roundNN,
   _rNN, precisionNN, liveNN, partN, _N, vN suffixes)
   and no non-semantic suffixes (longtail, tail, deep,
   misc, extra, live-star); every file in occx/lib/cli is
   a true semantic class/module name.  This pass
   renamed 58 modules by git mv, content
   semantics unchanged, and synchronised dune, the
   in-directory module references and COVERAGE.md.
   The old -> new table below is the integrator
   handoff record (old names occur only as registry
   data here and in COVERAGE.md, never as filenames
   or module references).

   Standing scan item (registered in
   codex_cli_scan_registry_artifacts and COVERAGE.md):
   filename-norm scan -- every future pass re-checks
   that no serial/index/non-semantic filename has
   crept back into occx/lib/cli.  [filename_is_semantic]
   is that check as a predicate over the pinned
   current filename inventory; the differential loop
   re-runs it against the directory listing.

   Reuse: no ococ counterpart (opencode has no rename
   registry); fresh registration.  No link to
   ocaml_opencode_lib.  New-write share: 100%. *)

let module_renames : (string * string) list =
  [
    ("codex_cli_round12", "codex_cli_root_interpreter");
    ("codex_cli_round13", "codex_cli_executable_backend");
    ("codex_cli_round13_main", "codex_cli_main_driver");
    ("codex_cli_round13_tls", "codex_cli_tls_handshake_chain");
    ("codex_cli_round13_miniz", "codex_cli_miniz_flush_huffman");
    ("codex_cli_round14", "codex_cli_crypto_dispatch");
    ("codex_cli_round14_crypto", "codex_cli_cipher_hash_primitives");
    ("codex_cli_round14_ecc", "codex_cli_ecc_key_exchange");
    ("codex_cli_round14_live", "codex_cli_tls_record_protection");
    ("codex_cli_round14_root", "codex_cli_dispatch_arms");
    ("codex_cli_round15", "codex_cli_p521_miniz_platform");
    ("codex_cli_round15_p521", "codex_cli_ecdsa_p521");
    ("codex_cli_round15_miniz", "codex_cli_miniz_schedule_goldens");
    ("codex_cli_round15_platform", "codex_cli_platform_arms");
    ("codex_cli_round15_root", "codex_cli_root_body_plan");
    ("codex_cli_round16", "codex_cli_executable_bodies_tls");
    ("codex_cli_round16_live", "codex_cli_process_terminal_bodies");
    ("codex_cli_round16_root", "codex_cli_root_exit_router");
    ("codex_cli_round16_deflate", "codex_cli_deflate_optimal_parse");
    ("codex_cli_round16_precision", "codex_cli_tls_post_handshake");
    ("codex_cli_round17", "codex_cli_handoff_goldens_scan");
    ("codex_cli_round17_root", "codex_cli_integrator_handoff");
    ("codex_cli_round17_goldens", "codex_cli_capture_goldens");
    ("codex_cli_round17_precision", "codex_cli_clap_surface_rules");
    ("codex_cli_round17_scan", "codex_cli_scan_registry");
    ("codex_cli_round18", "codex_cli_snapshot_tests_handoff");
    ("codex_cli_round18_root", "codex_cli_bin_main_handoff");
    ("codex_cli_round18_live", "codex_cli_integration_tests");
    ("codex_cli_round18_goldens", "codex_cli_insta_snapshots");
    ("codex_cli_round18_precision", "codex_cli_insta_assertions");
    ("codex_cli_round18_scan", "codex_cli_scan_registry_help_snapshots");
    ("codex_cli_round19", "codex_cli_tests_manifests_env");
    ("codex_cli_round19_exec_tests", "codex_cli_exec_integration_tests");
    ("codex_cli_round19_manifests", "codex_cli_crate_manifests");
    ("codex_cli_round19_env", "codex_cli_env_surface");
    ("codex_cli_round19_unit_tests", "codex_cli_src_unit_tests");
    ("codex_cli_round19_scan", "codex_cli_scan_registry_nested_help");
    ("codex_cli_round20", "codex_cli_adjacent_crates");
    ("codex_cli_round20_adjacent", "codex_cli_adjacent_inventory");
    ("codex_cli_round20_utils_cli", "codex_cli_utils_options");
    ("codex_cli_round20_legacy_fields", "codex_cli_legacy_fields");
    ("codex_cli_round20_execpolicy", "codex_cli_execpolicy_bodies");
    ("codex_cli_round20_tunnel_auth", "codex_cli_websocket_tunnel_auth");
    ("codex_cli_round20_root", "codex_cli_standalone_entries");
    ("codex_cli_round20_scan", "codex_cli_scan_registry_adjacent");
    ("codex_cli_round21", "codex_cli_flattened_groups");
    ("codex_cli_round21_tui_cli", "codex_cli_tui_options");
    ("codex_cli_round21_startup", "codex_cli_startup_config");
    ("codex_cli_round21_host_launch", "codex_cli_code_mode_host_launch");
    ("codex_cli_round21_root", "codex_cli_flattened_root_plan");
    ("codex_cli_round21_scan", "codex_cli_scan_registry_flattened");
    ("codex_cli_longtail", "codex_cli_tls_deflate_sandbox");
    ("codex_cli_live_exec", "codex_cli_pipeline_drivers");
    ("codex_cli_live_bodies", "codex_cli_daemon_helper_bodies");
    ("codex_cli_live_primitives", "codex_cli_codec_hash_primitives");
    ("codex_cli_logic", "codex_cli_subcommand_logic");
    ("codex_cli_effects", "codex_cli_effect_decisions");
    ("codex_exec_logic", "codex_exec_run_logic");
  ]

let rename_count = List.length module_renames

let renamed_from new_name =
  List.find_map
    (fun (old_name, n) -> if n = new_name then Some old_name else None)
    module_renames

let renamed_to old_name =
  List.find_map
    (fun (o, new_name) -> if o = old_name then Some new_name else None)
    module_renames

(* Current occx/lib/cli .ml filename inventory. *)
let cli_filenames =
  [
    "codex_arg0.ml";
    "codex_clap.ml";
    "codex_cli_adjacent_artifacts.ml";
    "codex_cli_adjacent_crates.ml";
    "codex_cli_adjacent_inventory.ml";
    "codex_cli_adjacent_unit_test_cases.ml";
    "codex_cli_bin_main_handoff.ml";
    "codex_cli_bundle_update.ml";
    "codex_cli_census_recheck.ml";
    "codex_cli_capture_goldens.ml";
    "codex_cli_cipher_hash_primitives.ml";
    "codex_cli_clap_surface_rules.ml";
    "codex_cli_code_mode_host_launch.ml";
    "codex_cli_codec_hash_primitives.ml";
    "codex_cli_crate_manifests.ml";
    "codex_cli_crypto_dispatch.ml";
    "codex_cli_daemon_helper_bodies.ml";
    "codex_cli_debug_sandbox_launch.ml";
    "codex_cli_deflate_optimal_parse.ml";
    "codex_cli_dispatch.ml";
    "codex_cli_dispatch_arms.ml";
    "codex_cli_doctor_assembly.ml";
    "codex_cli_doctor_probe_plans.ml";
    "codex_cli_ecc_key_exchange.ml";
    "codex_cli_ecdsa_p521.ml";
    "codex_cli_effect_decisions.ml";
    "codex_cli_env_display_goldens.ml";
    "codex_cli_env_surface.ml";
    "codex_cli_exec_integration_tests.ml";
    "codex_cli_exec_server_standalone_tests.ml";
    "codex_cli_exec_server_unit_test_cases.ml";
    "codex_cli_exec_thread_resolution.ml";
    "codex_cli_execpolicy_bodies.ml";
    "codex_cli_execpolicy_test_cases.ml";
    "codex_cli_executable_backend.ml";
    "codex_cli_executable_bodies_tls.ml";
    "codex_cli_feature_toggle_keys.ml";
    "codex_cli_feedback_bundle.ml";
    "codex_cli_flattened_groups.ml";
    "codex_cli_flattened_root_plan.ml";
    "codex_cli_handoff_goldens_scan.ml";
    "codex_cli_insta_assertions.ml";
    "codex_cli_insta_snapshots.ml";
    "codex_cli_integration_test_cases.ml";
    "codex_cli_integration_tests.ml";
    "codex_cli_integrator_handoff.ml";
    "codex_cli_legacy_fields.ml";
    "codex_cli_main_driver.ml";
    "codex_cli_miniz_flush_huffman.ml";
    "codex_cli_miniz_schedule_goldens.ml";
    "codex_cli_module_rename_registry.ml";
    "codex_cli_p521_miniz_platform.ml";
    "codex_cli_parse.ml";
    "codex_cli_pipeline_drivers.ml";
    "codex_cli_platform_arms.ml";
    "codex_cli_process_terminal_bodies.ml";
    "codex_cli_root_body_plan.ml";
    "codex_cli_remote_control_foreground.ml";
    "codex_cli_residual_semantics.ml";
    "codex_cli_root_exit_router.ml";
    "codex_cli_root_interpreter.ml";
    "codex_cli_root_wiring_plan.ml";
    "codex_cli_scan_registry.ml";
    "codex_cli_scan_registry_adjacent.ml";
    "codex_cli_scan_registry_adjacent_tests.ml";
    "codex_cli_scan_registry_artifacts.ml";
    "codex_cli_scan_registry_census.ml";
    "codex_cli_scan_registry_flattened.ml";
    "codex_cli_scan_registry_help_snapshots.ml";
    "codex_cli_scan_registry_integration_cases.ml";
    "codex_cli_scan_registry_nested_help.ml";
    "codex_cli_scan_registry_probe_bodies.ml";
    "codex_cli_selftest.ml";
    "codex_cli_snapshot_tests_handoff.ml";
    "codex_cli_spec.ml";
    "codex_cli_src_unit_tests.ml";
    "codex_cli_standalone_entries.ml";
    "codex_cli_startup_config.ml";
    "codex_cli_subcommand_driver.ml";
    "codex_cli_subcommand_logic.ml";
    "codex_cli_tests_manifests_env.ml";
    "codex_cli_tls_deflate_sandbox.ml";
    "codex_cli_tls_handshake_chain.ml";
    "codex_cli_tls_post_handshake.ml";
    "codex_cli_tls_record_protection.ml";
    "codex_cli_tui_options.ml";
    "codex_cli_utils_options.ml";
    "codex_cli_websocket_tunnel_auth.ml";
    "codex_completion.ml";
    "codex_doctor.ml";
    "codex_exec_events.ml";
    "codex_exec_run_logic.ml";
  ]

let cli_filename_count = List.length cli_filenames

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  if m = 0 then true
  else begin
    let rec go i =
      if i + m > n then false
      else if String.sub haystack i m = needle then true
      else go (i + 1)
    in
    go 0
  end

let is_digit c = c >= '0' && c <= '9'

(* A stem token (between underscores) is a serial/index
   token when it is round<digits>, r<digits>, part<digits>,
   precision<digits>, live<digits>, v<digits>, or bare
   digits -- except upstream-semantic tokens that name
   a real thing (p521, x25519, ed25519, sha256-style
   algorithm names are not bare-digit/serial shapes and
   pass because they do not match the shapes above;
   [p521] is a curve name, not an index). *)
let token_is_serial token =
  let strip_prefix prefix =
    let lp = String.length prefix in
    if String.length token > lp
       && String.sub token 0 lp = prefix then
      Some (String.sub token lp (String.length token - lp))
    else None
  in
  let all_digits s =
    s <> "" && String.for_all is_digit s
  in
  all_digits token
  || List.exists
       (fun prefix ->
         match strip_prefix prefix with
         | Some rest -> all_digits rest
         | None -> false)
       [ "round"; "part"; "precision"; "live"; "r"; "v" ]

let non_semantic_tokens =
  [ "longtail"; "tail"; "deep"; "misc"; "extra"; "live" ]

let filename_is_semantic filename =
  let stem =
    if Filename.check_suffix filename ".ml" then
      Filename.chop_suffix filename ".ml"
    else if Filename.check_suffix filename ".mli" then
      Filename.chop_suffix filename ".mli"
    else filename
  in
  let tokens = String.split_on_char '_' stem in
  stem <> ""
  && (not (contains stem "round"))
  && List.for_all
       (fun t ->
         t <> "" && (not (token_is_serial t))
         && not (List.mem t non_semantic_tokens))
       tokens

let non_semantic_filenames filenames =
  List.filter (fun f -> not (filename_is_semantic f)) filenames

let rename_registry_check () =
  [
    ("58 modules renamed", rename_count = 58);
    ( "rename targets unique",
      List.length
        (List.sort_uniq compare (List.map snd module_renames))
      = rename_count );
    ( "every rename target is a semantic filename",
      List.for_all
        (fun (_, n) -> filename_is_semantic (n ^ ".ml"))
        module_renames );
    ( "every rename target present in inventory",
      List.for_all
        (fun (_, n) -> List.mem (n ^ ".ml") cli_filenames)
        module_renames );
    ( "no old filename remains in inventory",
      List.for_all
        (fun (o, _) -> not (List.mem (o ^ ".ml") cli_filenames))
        module_renames );
    ( "filename-norm scan: inventory all semantic",
      non_semantic_filenames cli_filenames = [] );
    ( "filename-norm predicate rejects serial shapes",
      (not (filename_is_semantic "codex_cli_round99.ml"))
      && (not (filename_is_semantic "codex_cli_r99.ml"))
      && (not (filename_is_semantic "codex_cli_part1.ml"))
      && (not (filename_is_semantic "codex_cli_thing_v2.ml"))
      && (not (filename_is_semantic "codex_cli_longtail.ml"))
      && (not (filename_is_semantic "codex_cli_live_bodies.ml")) );
    ( "filename-norm predicate accepts semantic names",
      filename_is_semantic "codex_cli_ecdsa_p521.ml"
      && filename_is_semantic "codex_cli_scan_registry.ml" );
  ]
