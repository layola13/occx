(* Differential-loop scan registry expansion,
   round 18 (tools side).  Registration only: no
   comparison is executed here (hard rule to
   2026-12-24 07:36 CST).  Extends the round-17
   registry (Codex_differential_scan_body, 51
   entries) with the surfaces transcribed in rounds
   17-18 plus precision corners of earlier rounds.
   Each entry: surface, upstream source, occx
   module, compare method, known deviation.
   Classification per CONTRACT section 7.

   ococ reuse (copy-style, no ocaml_opencode_lib
   link): Codex_differential_scan_body entry type
   and method names reused unchanged. *)

module Scan = Codex_differential_scan_body

let entry = Scan.entry

let utils_scan_entries =
  [
    entry "absolute-path home expansion + guard base"
      "utils/absolute-path/src/lib.rs"
      "codex_utils_path_body" Scan.State_compare "oracle-skew";
    entry "windows device path normalization"
      "utils/absolute-path normalize_windows_device_path"
      "codex_utils_path_body" Scan.Render_bytes "none-known";
    entry "canonicalize preserving symlinks"
      "utils/absolute-path canonicalize_preserving_symlinks"
      "codex_utils_path_body" Scan.State_compare "host-injection";
    entry "path-uri parse/render + windows equality"
      "utils/path-uri/src/lib.rs"
      "codex_utils_path_body" Scan.Render_bytes "oracle-skew";
    entry "legacy app path string render"
      "utils/path-uri/src/api_path_string.rs"
      "codex_utils_path_body" Scan.Render_bytes "oracle-skew";
    entry "environment path uri owner split"
      "utils/path-uri environment_path_uri"
      "codex_utils_path_body" Scan.Error_wording "none-known";
    entry "path-utils wsl case folding"
      "utils/path-utils normalize_for_wsl"
      "codex_utils_path_body" Scan.State_compare "host-injection";
    entry "symlink write path chain resolution"
      "utils/path-utils resolve_symlink_write_paths"
      "codex_utils_path_body" Scan.State_compare "host-injection";
    entry "atomic write rename semantics"
      "utils/path-utils write_atomically"
      "codex_utils_path_body" Scan.State_compare "host-injection";
    entry "windows private DACL validation"
      "utils/path-utils/src/windows_private.rs"
      "codex_utils_path_body" Scan.Error_wording "host-injection";
    entry "codex home env resolution errors"
      "utils/home-dir/src/lib.rs"
      "codex_utils_path_body" Scan.Error_wording "none-known";
    entry "approval presets table"
      "utils/approval-presets/src/lib.rs"
      "codex_approval_network_process_utils_body" Scan.Render_bytes "none-known";
    entry "json-to-toml conversion incl null"
      "utils/json-to-toml/src/lib.rs"
      "codex_approval_network_process_utils_body" Scan.Wire_bytes "none-known";
    entry "oss provider readiness error wrapping"
      "utils/oss/src/lib.rs"
      "codex_approval_network_process_utils_body" Scan.Error_wording "oracle-skew";
    entry "background command console flag"
      "utils/process background_command"
      "codex_approval_network_process_utils_body" Scan.State_compare "host-injection";
    entry "async backoff jitter bounds"
      "async-utils/src/backoff.rs"
      "codex_approval_network_process_utils_body" Scan.Score_order "none-known";
    entry "network domain effective entries"
      "network-policy-types effective_entries"
      "codex_approval_network_process_utils_body" Scan.Wire_bytes "none-known";
    entry "environment network policy wire shape"
      "network-policy-types EnvironmentNetworkPolicy"
      "codex_approval_network_process_utils_body" Scan.Wire_bytes "oracle-skew";
    entry "cargo-bin env + runfiles resolution"
      "utils/cargo-bin/src/lib.rs"
      "codex_approval_network_process_utils_body" Scan.Error_wording "host-injection";
    entry "git root discovery capacity + join"
      "utils/git-discovery/src/lib.rs"
      "codex_approval_network_process_utils_body" Scan.State_compare "host-injection";
    entry "json-equality structural compare"
      "utils/json-equality/src/lib.rs"
      "codex_approval_network_process_utils_body" Scan.Wire_bytes "none-known";
    entry "sandbox summary labels"
      "utils/sandbox-summary/src/sandbox_summary.rs"
      "codex_approval_network_process_utils_body" Scan.Render_bytes "oracle-skew";
    entry "process hardening plan + exit codes"
      "process-hardening/src/lib.rs"
      "codex_approval_network_process_utils_body" Scan.State_compare "host-injection";
    entry "cli config override parse + fallback"
      "utils/cli/src/config_override.rs"
      "codex_utils_cli_audio_body" Scan.Error_wording
      "oracle-skew";
    entry "legacy field table byte compare"
      "utils/cli/src/legacy_fields.rs"
      "codex_cli_legacy_fields_data" Scan.Wire_bytes
      "generated-table";
    entry "guardian positional array naming"
      "utils/cli name_guardian_positions"
      "codex_utils_cli_audio_body" Scan.State_compare
      "oracle-skew";
    entry "override usage redaction counts"
      "utils/cli/src/override_usage.rs"
      "codex_utils_cli_audio_body" Scan.State_compare
      "oracle-skew";
    entry "shared options inheritance"
      "utils/cli/src/shared_options.rs"
      "codex_utils_cli_audio_body" Scan.State_compare
      "none-known";
    entry "resume command quoting"
      "utils/cli/src/resume_command.rs"
      "codex_utils_cli_audio_body" Scan.Render_bytes "none-known";
    entry "env display masking"
      "utils/cli/src/format_env_display.rs"
      "codex_utils_cli_audio_body" Scan.Render_bytes
      "upstream-test-code-mismatch";
    entry "terminal text sanitization"
      "utils/cli/src/terminal_text.rs"
      "codex_utils_cli_audio_body" Scan.Render_bytes
      "none-known";
    entry "audio data url validation order"
      "utils/audio decode_audio"
      "codex_utils_cli_audio_body" Scan.Error_wording
      "none-known";
    entry "audio token estimation + cache source"
      "utils/audio estimate_*"
      "codex_utils_cli_audio_body" Scan.Score_order
      "host-injection";
    entry "opus packet sample count"
      "utils/audio opus_packet_samples"
      "codex_utils_cli_audio_body" Scan.Score_order "none-known";
    entry "short pcm16 riff recovery"
      "utils/audio short_pcm16_riff_samples"
      "codex_utils_cli_audio_body" Scan.Score_order "none-known";
    entry "critical path duration attribution"
      "utils/critical-path/src/lib.rs"
      "codex_timing_terminal_detection_body" Scan.State_compare
      "oracle-skew";
    entry "direct tool timing recorder"
      "direct-tool-timing/src/recorder.rs"
      "codex_timing_terminal_detection_body" Scan.State_compare
      "oracle-skew";
    entry "terminal detection order"
      "terminal-detection/src/lib.rs"
      "codex_timing_terminal_detection_body" Scan.Render_bytes
      "oracle-skew";
    entry "terminal color level"
      "terminal-detection/src/color.rs"
      "codex_timing_terminal_detection_body" Scan.State_compare
      "host-injection";
    entry "model-facing id permutation"
      "utils/model-facing-id/src/lib.rs"
      "codex_timing_terminal_detection_body" Scan.Wire_bytes
      "blake3-oracle";
    entry "user input local media snapshot"
      "user-input/src/local_media.rs"
      "codex_timing_terminal_detection_body" Scan.State_compare
      "host-injection";
    entry "file-system walk caps"
      "file-system/src/lib.rs walk"
      "codex_timing_terminal_detection_body" Scan.State_compare
      "oracle-skew";
    entry "find-up ancestor probe"
      "file-system/src/find_up.rs"
      "codex_timing_terminal_detection_body" Scan.State_compare
      "host-injection";
    entry "file-search nucleo score tables"
      "file-search + nucleo-matcher"
      "codex_file_search_watcher_body" Scan.Score_order
      "approximated-tables";
    entry "unicode fold + grapheme tables"
      "file-search matcher normalization"
      "codex_file_search_watcher_body" Scan.Score_order
      "approximated-tables";
    entry "tree-sitter table data byte verify"
      "tree-sitter-bash/powershell parser.c + node-types.json"
      "codex_tree_sitter_lr" Scan.Wire_bytes
      "grammar-crates-not-vendored";
    entry "miniz deflate byte identity"
      "miniz_oxide level 6"
      "codex_deflate_miniz_body" Scan.Wire_bytes
      "byte-identity-not-claimed";
    entry "live effect wiring end to end"
      "exec-server/rmcp/http/sqlite/image/v8 hosts"
      "codex_effect_execution_machines" Scan.Tool_round_bytes
      "integrator-owned";
  ]

let utils_scan_entry_count = List.length utils_scan_entries

let utils_scan_method_counts =
  let count method_ =
    List.length
      (List.filter (fun e -> e.Scan.method_ = method_) utils_scan_entries)
  in
  [
    (Scan.Tool_round_bytes, count Scan.Tool_round_bytes);
    (Scan.State_compare, count Scan.State_compare);
    (Scan.Golden_snapshot, count Scan.Golden_snapshot);
    (Scan.Wire_bytes, count Scan.Wire_bytes);
    (Scan.Render_bytes, count Scan.Render_bytes);
    (Scan.Score_order, count Scan.Score_order);
    (Scan.Error_wording, count Scan.Error_wording);
  ]

let combined_scan_entry_count =
  List.length Scan.scan_entries + utils_scan_entry_count

(* Expected compare procedure per method, for the
   post-hard-rule loop (registration only). *)
let compare_procedure = function
  | Scan.Tool_round_bytes ->
      "same tool call on oracle + occx, byte-compare output"
  | Scan.State_compare ->
      "drive both with same inputs, compare resulting state"
  | Scan.Golden_snapshot ->
      "insta .snap body compare with registered normalizations"
  | Scan.Wire_bytes -> "frame/record byte compare"
  | Scan.Render_bytes -> "rendered text byte compare"
  | Scan.Score_order -> "ranking order + score compare"
  | Scan.Error_wording -> "error text + kind/exit compare"
