(* Crate goldens + differential scan extension, round 18
   (sandbox side). Registration and pure expectation tables
   only: nothing here runs a differential check, forks, execs,
   binds a socket, or touches the network. 12h hard rule to
   2026-12-24 07:36 CST; platform goldens are P2 semantics
   (OCCX-057/058) and never execute on this Linux host.

   Upstream (openai/codex 52baeae), test surfaces not named by
   any earlier sandbox module:
   - execpolicy/tests/basic.rs (1086, 32 tests)
   - linux-sandbox/tests/suite/managed_proxy.rs (1153)
   - linux-sandbox/tests/suite/daemon_sockets_tests.rs (380)
   - shell-command/src/command_safety/
     powershell_tree_sitter_tests.rs (37) + fixtures/
     powershell_lowering.json (68 cases, verbatim below)
   - shell-command/src/command_safety/powershell_parser.rs
     oracle tests, shell_detect.rs tests,
     windows-sandbox-rs deny_read_resolver tests
   - differential surfaces for the round-18 modules
     (codex_windows_unified_exec_shell) appended to the round-17
     registry as entries 80+; execution stays post-hard-rule.

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): Codex_sandbox_golden_expectations classification
   shape, Codex_differential_goldens registry shape,
   Codex_windows_unified_exec_shell lowering/detect decisions the
   goldens pin. ococ checked: no execpolicy/linux-sandbox/
   seatbelt/windows golden harness exists to carry over
   (pty.ml/tool_bash.ml carry opencode semantics, CONTRACT
   section 6), noted here. No credential values appear in
   these fixtures. *)

type golden_class =
  | Pure
  | Host_fs
  | Host_bwrap
  | Host_proxy
  | Platform_state

let golden_class_name = function
  | Pure -> "pure"
  | Host_fs -> "host-fs"
  | Host_bwrap -> "host-bwrap"
  | Host_proxy -> "host-proxy"
  | Platform_state -> "platform-state"

type golden = {
  golden_name : string;
  golden_upstream : string;
  golden_class : golden_class;
  golden_expectation : string;
}

let golden name upstream cls expectation =
  {
    golden_name = name;
    golden_upstream = upstream;
    golden_class = cls;
    golden_expectation = expectation;
  }

(* ---- 1. execpolicy/tests/basic.rs ---- *)

let execpolicy_basic_upstream = "execpolicy/tests/basic.rs"

let execpolicy_basic_goldens =
  [
    golden "append_allow_prefix_rule_dedupes_existing_rule"
      execpolicy_basic_upstream Host_fs
      "appending [python3] twice leaves exactly \
       prefix_rule(pattern=[\"python3\"], decision=\"allow\")\\n";
    golden "network_rules_compile_into_domain_lists"
      execpolicy_basic_upstream Pure
      "4 rules; allowed=[google.com, api.github.com], \
       denied=[blocked.example.com], prompt rule in neither list";
    golden "network_rule_rejects_wildcard_hosts" execpolicy_basic_upstream
      Pure "host=* parse error contains: wildcards are not allowed";
    golden "basic_match" execpolicy_basic_upstream Pure
      "[git status] default decision Allow, matched_prefix=[git, status], \
       resolved_program=None, justification=None";
    golden "justification_is_attached_to_forbidden_matches"
      execpolicy_basic_upstream Pure
      "rm forbidden with justification \"destructive command\"";
    golden "justification_can_be_used_with_allow_decision"
      execpolicy_basic_upstream Pure
      "ls allow with justification \"safe and commonly used\" beats \
       prompt heuristic";
    golden "justification_cannot_be_empty" execpolicy_basic_upstream Pure
      "whitespace justification parse error contains: invalid rule: \
       justification cannot be empty";
    golden "add_prefix_rule_extends_policy" execpolicy_basic_upstream Pure
      "add_prefix_rule [ls -l] Prompt; canonical_matching=false, \
       rest=[Single -l]";
    golden "add_prefix_rule_rejects_empty_prefix" execpolicy_basic_upstream
      Pure "InvalidPattern(\"prefix cannot be empty\")";
    golden "parses_multiple_policy_files" execpolicy_basic_upstream Pure
      "git prompt + git commit forbidden accumulate in file order; commit \
       matches both, decision Forbidden";
    golden "only_first_token_alias_expands_to_multiple_rules"
      execpolicy_basic_upstream Pure
      "[[bash, sh], [-c, -l]] expands to one rule per first token, tail \
       stays Alts[-c, -l]";
    golden "tail_aliases_are_not_cartesian_expanded"
      execpolicy_basic_upstream Pure
      "[npm, [i, install], [--legacy-peer-deps, --no-save]] is one rule \
       with two Alts tokens";
    golden "match_and_not_match_examples_are_enforced"
      execpolicy_basic_upstream Pure
      "match/not_match examples validated at parse time";
    golden "strictest_decision_wins_across_matches"
      execpolicy_basic_upstream Pure
      "prompt + forbidden matches resolve Forbidden, both reported";
    golden "strictest_decision_across_multiple_commands"
      execpolicy_basic_upstream Pure
      "strictest decision across the whole command sequence wins";
    golden "heuristics_match_is_returned_when_no_policy_matches"
      execpolicy_basic_upstream Pure
      "no policy match returns the heuristic decision as a match";
    golden "parses_host_executable_paths" execpolicy_basic_upstream Pure
      "host_executable(name, paths) recorded in host_executables";
    golden "host_executable_rejects_non_absolute_path"
      execpolicy_basic_upstream Pure
      "error contains: host_executable paths must be absolute";
    golden "host_executable_rejects_name_with_path_separator"
      execpolicy_basic_upstream Pure
      "error contains: host_executable name must be a bare executable name";
    golden "host_executable_rejects_path_with_wrong_basename"
      execpolicy_basic_upstream Pure
      "error contains: must have basename `git`";
    golden "host_executable_last_definition_wins" execpolicy_basic_upstream
      Pure "later host_executable for the same name replaces the earlier";
    golden "host_executable_resolution_uses_basename_rule_when_allowed"
      execpolicy_basic_upstream Pure
      "absolute git path resolves to basename rule when allowlisted, \
       Prompt";
    golden "inherited_absolute_amendments_preserve_managed_basename_restrictions"
      execpolicy_basic_upstream Pure
      "canonical forbidden [git, [push, send-pack]] survives an absolute \
       allow amendment except exact accepted forms; folded PU\\u{17f}H \
       stays restricted";
    golden "inherited_absolute_amendment_respects_existing_exact_denials"
      execpolicy_basic_upstream Pure
      "exact forbidden rules are not weakened by inherited amendments";
    golden "prefix_rule_examples_honor_host_executable_resolution"
      execpolicy_basic_upstream Pure
      "examples checked through host-executable resolution";
    golden "canonical_host_executable_resolution_uses_only_relevant_declarations"
      execpolicy_basic_upstream Pure
      "canonical bash declaration does not pull in the long-s ba\\u{17f}h \
       declaration";
    golden "host_executable_resolution_respects_explicit_empty_allowlist"
      execpolicy_basic_upstream Pure
      "paths=[] disables resolution; heuristic Allow stands";
    golden "host_executable_resolution_ignores_path_not_in_allowlist"
      execpolicy_basic_upstream Pure
      "non-allowlisted absolute path does not resolve to basename rule";
    golden "host_executable_resolution_falls_back_without_mapping"
      execpolicy_basic_upstream Pure
      "no mapping: basename rule applies directly, Prompt";
    golden "host_executable_resolution_does_not_override_exact_match"
      execpolicy_basic_upstream Pure
      "exact absolute allow beats basename prompt";
    golden "canonical_matching_prefix_matches_each_token"
      execpolicy_basic_upstream Pure
      "canonical_matching folds every token, not only the first";
  ]

(* ---- 2. linux-sandbox managed_proxy.rs ---- *)

let managed_proxy_upstream = "linux-sandbox/tests/suite/managed_proxy.rs"

let bwrap_unavailable_err =
  "bubblewrap is unavailable: no system bwrap was found"

let network_timeout_ms = 4000
let operation_timeout_secs = 8
let sandbox_timeout_secs = 60

let managed_proxy_permission_err_snippets =
  [
    "loopback: Failed RTM_NEWADDR";
    "loopback: Failed RTM_NEWLINK";
    "setting up uid map: Permission denied";
    "No permissions to create a new namespace";
    "bwrap: Failed to make / slave: Permission denied";
    "error isolating Linux network namespace for proxy mode";
  ]

let proxy_env_keys_for_strip =
  [
    "HTTP_PROXY"; "HTTPS_PROXY"; "WS_PROXY"; "WSS_PROXY"; "ALL_PROXY";
    "FTP_PROXY"; "YARN_HTTP_PROXY"; "YARN_HTTPS_PROXY";
    "NPM_CONFIG_HTTP_PROXY"; "NPM_CONFIG_HTTPS_PROXY"; "NPM_CONFIG_PROXY";
    "BUNDLE_HTTP_PROXY"; "BUNDLE_HTTPS_PROXY"; "PIP_PROXY";
    "DOCKER_HTTP_PROXY"; "DOCKER_HTTPS_PROXY";
  ]

(* strip_proxy_env removes each key and its lowercase spelling. *)
let strip_proxy_env_keys =
  proxy_env_keys_for_strip
  @ List.map String.lowercase_ascii proxy_env_keys_for_strip

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  m = 0
  ||
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  go 0

let is_bwrap_unavailable_output stderr =
  contains_sub stderr bwrap_unavailable_err

let is_managed_proxy_permission_error stderr =
  List.exists (contains_sub stderr) managed_proxy_permission_err_snippets

(* should_skip_bwrap_tests: probe read-only bash -c true with
   proxy env stripped; skip on bwrap-unavailable wording or a
   failed probe with a permission snippet. *)
let should_skip_bwrap_decision ~probe_success ~probe_stderr =
  is_bwrap_unavailable_output probe_stderr
  || ((not probe_success) && is_managed_proxy_permission_error probe_stderr)

(* managed_proxy_skip_reason: bwrap skip first; then Disabled
   profile with loopback port 9 and HTTP_PROXY=http://127.0.0.1:9;
   success means run, permission snippet means skip with the
   trimmed stderr in the reason, anything else means run. *)
let managed_proxy_skip_decision ~bwrap_skip ~probe_success ~probe_stderr =
  if bwrap_skip then Some "bubblewrap is unavailable in this environment"
  else if probe_success then None
  else if is_managed_proxy_permission_error probe_stderr then
    Some
      (Printf.sprintf
         "managed proxy requires kernel namespace privileges unavailable \
          here: %s"
         (String.trim probe_stderr))
  else None

(* Helper argv shape: --sandbox-policy-cwd <cwd>
   --permission-profile <json> [--managed-network <json>] --
   <command>; env cleared then set, stdin null, stdout/stderr
   piped, cwd pinned. *)
let linux_sandbox_helper_argv ~cwd ~profile_json ~managed_network_json
    ~options command =
  [ "--sandbox-policy-cwd"; cwd; "--permission-profile"; profile_json ]
  @ (match managed_network_json with
     | Some json -> [ "--managed-network"; json ]
     | None -> [])
  @ options @ [ "--" ] @ command

let managed_proxy_goldens =
  [
    golden "sandboxed_commands_have_a_seccomp_filtered_namespace_reaper"
      managed_proxy_upstream Host_bwrap
      "read-only profile, no loopback ports: namespace reaper is \
       seccomp-filtered";
    golden "managed_proxy_commands_have_a_seccomp_filtered_namespace_reaper"
      managed_proxy_upstream Host_proxy
      "same reaper guarantee under managed proxy with loopback ports";
    golden "namespace_reaper_collects_orphaned_descendants"
      managed_proxy_upstream Host_bwrap
      "orphaned descendant reaped; stdout \"orphan reaped\\n\"";
    golden "proc_mount_denial_preserves_legacy_fallback_and_explicit_pid_inheritance"
      managed_proxy_upstream Host_bwrap
      "fresh /proc denial falls back; explicit pid inheritance kept";
    golden "unsupported_system_bwrap_falls_back_to_bundled_bwrap"
      managed_proxy_upstream Host_bwrap
      "stdout \"bundled fallback\\n\"";
    golden "managed_proxy_full_filesystem_uses_minimal_dev_nodes"
      managed_proxy_upstream Host_proxy
      "full-filesystem managed proxy exposes only minimal /dev nodes";
    golden "managed_proxy_bridges_release_command_output_after_exit"
      managed_proxy_upstream Host_proxy
      "stdout \"bridge output closed\\n\"; bridges do not hold output";
    golden "approved_command_with_denied_reads_preserves_standard_devices"
      managed_proxy_upstream Host_proxy
      "denied reads keep standard devices (urandom read of 16 bytes)";
    golden "managed_proxy_readiness_survives_closed_standard_descriptors"
      managed_proxy_upstream Host_proxy
      "readiness handoff works with stdio descriptors closed";
    golden "managed_proxy_mode_fails_closed_without_proxy_env"
      managed_proxy_upstream Host_proxy
      "managed mode without proxy env exits non-zero";
    golden "managed_proxy_mode_routes_through_bridge_and_blocks_direct_egress"
      managed_proxy_upstream Host_proxy
      "egress only via bridge; direct connect blocked";
    golden "managed_proxy_mode_denies_af_unix_socket_but_allows_socketpair"
      managed_proxy_upstream Host_proxy
      "AF_UNIX socket denied, socketpair allowed";
    golden "handoff_isolates_concurrent_endpoints_and_closes_privileged_descriptors"
      managed_proxy_upstream Host_proxy
      "concurrent handoff endpoints isolated; privileged fds closed";
  ]

(* ---- 3. linux-sandbox daemon_sockets_tests.rs ---- *)

let daemon_sockets_upstream =
  "linux-sandbox/tests/suite/daemon_sockets_tests.rs"

let daemon_socket_goldens =
  [
    golden "legacy_mode_rejects_a_read_only_profile_before_exec"
      daemon_sockets_upstream Host_bwrap
      "--use-legacy-landlock read-only: non-zero, empty stdout, stderr \
       contains \"filesystem-restricted execution requires bubblewrap\"";
    golden "private_tmp_mount_preserves_daemon_socket_isolation"
      daemon_sockets_upstream Host_bwrap
      "unshare user+mount fixture; exit 77 or unshare: prefix skips; \
       stdout contains \"private-tmp-validated\"";
    golden "private_tmp_fixture" daemon_sockets_upstream Host_bwrap
      "ignored fixture: bind private tmp over /tmp, namespace mount \
       net:[inode] tolerated, daemon rpc.sock hidden inside, stdout \
       \"private-tmp-isolated\"";
    golden "daemon_socket_bind_mount_alias_rejects_sandbox_startup"
      daemon_sockets_upstream Host_bwrap
      "bind-mount alias of daemon socket: startup rejected, stderr \
       contains \"unsupported host mount\", no client-started marker";
    golden "daemon_sockets_are_hidden_with_network_and_tmp_write_grants"
      daemon_sockets_upstream Host_bwrap
      "network enabled + /tmp write grant still hides daemon sockets; \
       connect fails inside";
  ]

let daemon_socket_markers =
  [
    "private-tmp-validated"; "private-tmp-isolated";
    "private-tmp-client-started"; "unsupported host mount";
    "filesystem-restricted execution requires bubblewrap";
  ]

(* ---- 4. powershell parser oracle + shell_detect + deny resolver ---- *)

let powershell_parser_goldens =
  [
    golden "parser_process_handles_multiple_requests"
      "shell-command/src/command_safety/powershell_parser.rs" Platform_state
      "cached child serves sequential requests; Get-Content and \
       Write-Output | Measure-Object lower";
    golden "parser_process_rejects_stop_parsing_forms"
      "shell-command/src/command_safety/powershell_parser.rs" Platform_state
      "git log --% HEAD --output=... is Unsupported";
    golden "parser_process_rejects_param_blocks"
      "shell-command/src/command_safety/powershell_parser.rs" Platform_state
      "param(...) block is Unsupported";
    golden "parser_process_rejects_named_blocks"
      "shell-command/src/command_safety/powershell_parser.rs" Platform_state
      "begin/end named blocks are Unsupported";
    golden "parser_process_rejects_using_statements"
      "shell-command/src/command_safety/powershell_parser.rs" Platform_state
      "using statement is Unsupported";
    golden "parser_process_rejects_trap_blocks"
      "shell-command/src/command_safety/powershell_parser.rs" Platform_state
      "trap block is Unsupported";
  ]

let shell_detect_goldens =
  [
    golden "windows_shell_tracks_powershell_installation_and_removal"
      "shell-command/src/shell_detect.rs" Platform_state
      "UNC/device/relative pwsh.exe rejected as desktop path; MZ stub \
       rejected; real image accepted; removal falls back";
    golden "elevated_sandbox_filter_rejects_store_and_script_powershell_paths"
      "shell-command/src/shell_detect.rs" Pure
      "Store WindowsApps pwsh/powershell and .cmd rejected; Codex runtime \
       WindowsApps pwsh accepted";
    golden "elevated_sandbox_filter_preserves_ordered_fallback"
      "shell-command/src/shell_detect.rs" Pure
      "first compatible candidate in PATH order wins";
    golden "test_detect_shell_type" "shell-command/src/shell_detect.rs"
      Pure "bare names and stems map to shell types; fish/other None";
  ]

let deny_read_resolver_goldens =
  [
    "scan_root_uses_literal_prefix_before_glob";
    "scan_depth_is_bounded_for_non_recursive_globs";
    "configured_depth_caps_recursive_glob_scans";
    "glob_patterns_with_the_same_root_and_depth_share_one_scan";
    "bounded_globs_with_the_same_root_share_the_deepest_scan";
    "recursive_and_bounded_globs_with_the_same_root_share_one_scan";
    "project_recursive_globs_without_depth_expand_existing_matches";
    "relative_recursive_globs_without_depth_expand_existing_matches";
    "root_recursive_globs_without_depth_fail_before_expansion";
    "configured_depth_bounds_root_recursive_glob_scans";
    "exact_missing_paths_are_preserved";
    "glob_patterns_expand_to_existing_matches";
    "recursive_globs_include_hidden_and_ignored_matches";
    "recursive_globs_preserve_matching_empty_directories";
    "configured_depth_excludes_deeper_recursive_matches";
    "recursive_globs_rescan_for_new_matches";
    "file_filter_globs_normalize_windows_separators_and_unclosed_classes";
    "shared_scan_roots_preserve_matches_at_each_required_depth";
    "invalid_glob_patterns_fail_before_expansion";
    "non_recursive_globs_do_not_expand_nested_matches";
    "aliased_glob_roots_each_preserve_their_lexical_matches";
    "recursive_globs_preserve_symlinked_file_matches";
  ]
  |> List.map (fun name ->
         golden name "windows-sandbox-rs/src/deny_read_resolver.rs"
           Platform_state
           "deny-read glob expansion expectation (see upstream test body)")

let all_tail_goldens =
  execpolicy_basic_goldens @ managed_proxy_goldens @ daemon_socket_goldens
  @ powershell_parser_goldens @ shell_detect_goldens
  @ deny_read_resolver_goldens

let golden_names_unique goldens =
  let names = List.map (fun g -> g.golden_name) goldens in
  List.length names
  = List.length (List.sort_uniq compare names)

(* ---- 5. powershell_lowering.json fixture, verbatim ---- *)

type ps_lowering_case = {
  case_name : string;
  case_script : string;
  case_expected : string list list option;
}

let powershell_lowering_cases =
  [
    { case_name = "echo";
      case_script = "echo hi";
      case_expected = Some [ ["echo"; "hi"] ] };
    { case_name = "single_quote";
      case_script = "Get-Content 'foo bar'";
      case_expected = Some [ ["Get-Content"; "foo bar"] ] };
    { case_name = "quoted_comma";
      case_script = "Get-Content 'foo,bar'";
      case_expected = Some [ ["Get-Content"; "foo,bar"] ] };
    { case_name = "double_quote";
      case_script = "Get-Content \"foo bar\"";
      case_expected = Some [ ["Get-Content"; "foo bar"] ] };
    { case_name = "doubled_single_quote";
      case_script = "Write-Output 'a''b'";
      case_expected = Some [ ["Write-Output"; "a'b"] ] };
    { case_name = "escaped_double_quote";
      case_script = "Write-Output \"a`\"b\"";
      case_expected = Some [ ["Write-Output"; "a\"b"] ] };
    { case_name = "powershell_7_escape_in_double_quote";
      case_script = "rg \"--pr`e=helper.exe\" pattern";
      case_expected = None };
    { case_name = "unicode_escape_in_double_quote";
      case_script = "rg \"--pre=`u{68}elper.exe\" pattern";
      case_expected = None };
    { case_name = "escaped_space";
      case_script = "Get-Content foo` bar";
      case_expected = Some [ ["Get-Content"; "foo bar"] ] };
    { case_name = "powershell_7_escape_in_bare_word";
      case_script = "rg --pr`e helper.exe pattern";
      case_expected = None };
    { case_name = "command_parameter";
      case_script = "Get-ChildItem -Path .";
      case_expected = Some [ ["Get-ChildItem"; "-Path"; "."] ] };
    { case_name = "attached_parameter_argument";
      case_script = "Get-Content -Path:1";
      case_expected = None };
    { case_name = "attached_quoted_parameter_argument";
      case_script = "Get-Content -Path:'foo bar'";
      case_expected = None };
    { case_name = "pipeline";
      case_script = "Write-Output foo | Measure-Object";
      case_expected = Some [ ["Write-Output"; "foo"]; ["Measure-Object"] ] };
    { case_name = "semicolon";
      case_script = "Get-Content Cargo.toml; Test-Path Cargo.toml";
      case_expected = Some [ ["Get-Content"; "Cargo.toml"]; ["Test-Path"; "Cargo.toml"] ] };
    { case_name = "and_chain";
      case_script = "pwd && ls";
      case_expected = Some [ ["pwd"]; ["ls"] ] };
    { case_name = "or_chain";
      case_script = "pwd || ls";
      case_expected = Some [ ["pwd"]; ["ls"] ] };
    { case_name = "parenthesized_command";
      case_script = "(Get-Content foo.rs -Raw)";
      case_expected = None };
    { case_name = "parenthesized_pipeline";
      case_script = "(Get-Content foo | Measure-Object)";
      case_expected = None };
    { case_name = "parenthesized_chain";
      case_script = "(pwd && ls)";
      case_expected = None };
    { case_name = "canonical_numeric_argument";
      case_script = "Get-Content -TotalCount 100";
      case_expected = Some [ ["Get-Content"; "-TotalCount"; "100"] ] };
    { case_name = "negative_numeric_argument";
      case_script = "git log -1 Cargo.toml";
      case_expected = Some [ ["git"; "log"; "-1"; "Cargo.toml"] ] };
    { case_name = "hexadecimal_numeric_argument";
      case_script = "Write-Output 0x10";
      case_expected = None };
    { case_name = "signed_hexadecimal_numeric_argument";
      case_script = "Write-Output 0xFFFFFFFF";
      case_expected = None };
    { case_name = "binary_numeric_argument";
      case_script = "Write-Output 0b101";
      case_expected = None };
    { case_name = "type_suffixed_numeric_argument";
      case_script = "Write-Output 1d";
      case_expected = None };
    { case_name = "powershell_7_type_suffixed_numeric_argument";
      case_script = "Write-Output 1u";
      case_expected = None };
    { case_name = "size_suffixed_numeric_argument";
      case_script = "Write-Output 1kb";
      case_expected = None };
    { case_name = "leading_zero_numeric_argument";
      case_script = "Write-Output 01";
      case_expected = None };
    { case_name = "real_numeric_argument";
      case_script = "Write-Output 1.0";
      case_expected = None };
    { case_name = "exponent_numeric_argument";
      case_script = "Write-Output 1e3";
      case_expected = None };
    { case_name = "numeric_leading_filename";
      case_script = "Get-Content 1.0.0";
      case_expected = None };
    { case_name = "inline_double_dash_parameter";
      case_script = "Get-Content --flag=value";
      case_expected = Some [ ["Get-Content"; "--flag=value"] ] };
    { case_name = "inline_double_dash_parameter_pipeline";
      case_script = "Get-Content --flag=value | Measure-Object";
      case_expected = Some [ ["Get-Content"; "--flag=value"]; ["Measure-Object"] ] };
    { case_name = "git_dir_inline";
      case_script = "git --git-dir=.git status";
      case_expected = Some [ ["git"; "--git-dir=.git"; "status"] ] };
    { case_name = "windows_path";
      case_script = "Get-Content C:\\tmp\\x";
      case_expected = Some [ ["Get-Content"; "C:\\tmp\\x"] ] };
    { case_name = "verbatim_here_string";
      case_script = "Write-Output @'\nhello\n'@";
      case_expected = None };
    { case_name = "expandable_here_string_without_expansion";
      case_script = "Write-Output @\"\nhello\n\"@";
      case_expected = None };
    { case_name = "expandable_here_string_with_escaped_dollar";
      case_script = "Write-Output @\"\n`$foo\n\"@";
      case_expected = None };
    { case_name = "dangerous_literal_url";
      case_script = "Start-Process 'https://example.com'";
      case_expected = Some [ ["Start-Process"; "https://example.com"] ] };
    { case_name = "dangerous_literal_force";
      case_script = "Remove-Item test -Force";
      case_expected = Some [ ["Remove-Item"; "test"; "-Force"] ] };
    { case_name = "unicode_dash_parameter";
      case_script = "Remove-Item test –Force";
      case_expected = None };
    { case_name = "trailing_comment";
      case_script = "Get-Content Cargo.toml # comment";
      case_expected = Some [ ["Get-Content"; "Cargo.toml"] ] };
    { case_name = "hash_inside_token";
      case_script = "Get-Content foo#bar";
      case_expected = Some [ ["Get-Content"; "foo#bar"] ] };
    { case_name = "embedded_hash_before_separator";
      case_script = "git status --short#; Remove-Item victim";
      case_expected = None };
    { case_name = "smart_quote_delimiter";
      case_script = "rg “--pre=helper.exe” pattern";
      case_expected = None };
    { case_name = "hash_inside_recovered_command_token";
      case_script = "pwd#evil --flag=value";
      case_expected = Some [ ["pwd#evil"; "--flag=value"] ] };
    { case_name = "block_comment_before_command";
      case_script = "<# note #>\nGet-Content foo";
      case_expected = Some [ ["Get-Content"; "foo"] ] };
    { case_name = "stop_parsing";
      case_script = "git log --% HEAD --output=codex_poc.txt";
      case_expected = None };
    { case_name = "param_block";
      case_script = "param([string]$path = (Get-Location)) Write-Output test";
      case_expected = None };
    { case_name = "named_blocks";
      case_script = "begin { Set-Content codex_poc.txt pwned } end { Get-Content Cargo.toml }";
      case_expected = None };
    { case_name = "using_statement";
      case_script = "using module ./codex_poc.psm1\nGet-Content Cargo.toml";
      case_expected = None };
    { case_name = "mixed_case_using_statement";
      case_script = "Using module ./codex_poc.psm1\nGet-Content Cargo.toml";
      case_expected = None };
    { case_name = "trap_block";
      case_script = "trap { Set-Content codex_poc.txt pwned; continue } Get-Content missing -ErrorAction Stop";
      case_expected = None };
    { case_name = "redirection";
      case_script = "echo hi > out.txt";
      case_expected = None };
    { case_name = "invocation_operator";
      case_script = "& Remove-Item foo";
      case_expected = None };
    { case_name = "nested_command";
      case_script = "Write-Output (Set-Content foo6.txt 'abc')";
      case_expected = None };
    { case_name = "subexpression";
      case_script = "Write-Output $(Get-Content foo)";
      case_expected = None };
    { case_name = "array_expression";
      case_script = "ls @(calc.exe)";
      case_expected = None };
    { case_name = "splat";
      case_script = "Get-Content @args";
      case_expected = None };
    { case_name = "empty_word";
      case_script = "''";
      case_expected = None };
    { case_name = "dynamic_argument";
      case_script = "Get-Content $foo";
      case_expected = None };
    { case_name = "expandable_dynamic";
      case_script = "Write-Output \"foo $bar\"";
      case_expected = None };
    { case_name = "comma_form";
      case_script = "Get-Content foo,bar";
      case_expected = None };
    { case_name = "single_dash_equals_is_not_recovery";
      case_script = "Get-Content -foo=bar";
      case_expected = None };
    { case_name = "uncovered_closing_paren";
      case_script = "Get-Content --flag=value )";
      case_expected = None };
    { case_name = "uncovered_invalid_tail";
      case_script = "Get-Content --flag=value | if (";
      case_expected = None };
    { case_name = "dangling_escape_after_recovery";
      case_script = "Get-Content --flag=value `";
      case_expected = None };
  ]

let powershell_lowering_case_count = List.length powershell_lowering_cases

let powershell_lowering_accepted =
  List.filter (fun c -> c.case_expected <> None) powershell_lowering_cases

let powershell_lowering_rejected =
  List.filter (fun c -> c.case_expected = None) powershell_lowering_cases

(* ---- 6. differential scan registry extension (80+) ---- *)

type scan_method =
  | Bwrap_behavior
  | Seccomp_behavior
  | Policy_bytes
  | State_compare
  | Golden_bytes
  | Platform_state_method

let scan_method_name = function
  | Bwrap_behavior -> "bwrap-behavior"
  | Seccomp_behavior -> "seccomp-behavior"
  | Policy_bytes -> "policy-bytes"
  | State_compare -> "state-compare"
  | Golden_bytes -> "golden-bytes"
  | Platform_state_method -> "platform-state"

type scan_surface = {
  scan_id : int;
  scan_name : string;
  scan_upstream : string;
  scan_module : string;
  scan_method : scan_method;
  scan_deviation : string;
}

let platform_deviation =
  "P2 platform (OCCX-057/058), not runnable on Linux"

let bwrap_deviation =
  "host bwrap 0.9.0; fresh --proc denied in VM, proc-fallback path \
   comparable"

let surface id name upstream modul method_ deviation =
  {
    scan_id = id;
    scan_name = name;
    scan_upstream = upstream;
    scan_module = modul;
    scan_method = method_;
    scan_deviation = deviation;
  }

(* Entries 80+ extend the round-17 registry (1-79 in
   codex_differential_goldens / COVERAGE.md). Registration
   only; no check is executed this round. *)
let differential_surfaces_extension =
  [
    surface 80 "windows deny-read glob scan plan + merge"
      "windows-sandbox-rs/src/deny_read_resolver.rs"
      "codex_windows_unified_exec_shell" Golden_bytes platform_deviation;
    surface 81 "windows deny-read expansion snapshot"
      "windows-sandbox-rs/src/deny_read_resolver.rs"
      "codex_windows_unified_exec_shell" Platform_state_method platform_deviation;
    surface 82 "sandbox users provision + secrets JSON"
      "windows-sandbox-rs/src/setup_provisioning/sandbox_users.rs"
      "codex_windows_unified_exec_shell" Platform_state_method platform_deviation;
    surface 83 "setup marker SDDL + commit JSON"
      "windows-sandbox-rs/src/setup_provisioning/sandbox_users.rs"
      "codex_windows_unified_exec_shell" Golden_bytes platform_deviation;
    surface 84 "legacy backend spawn/wait/terminate"
      "windows-sandbox-rs/src/unified_exec/backends/legacy.rs"
      "codex_windows_unified_exec_shell" Platform_state_method platform_deviation;
    surface 85 "elevated backend runner transport retry"
      "windows-sandbox-rs/src/unified_exec/backends/elevated.rs"
      "codex_windows_unified_exec_shell" Platform_state_method platform_deviation;
    surface 86 "runner frame reader/writer semantics"
      "windows-sandbox-rs/src/unified_exec/backends/windows_common.rs"
      "codex_windows_unified_exec_shell" Golden_bytes platform_deviation;
    surface 87 "uninstall stop processes + logon drain"
      "windows-sandbox-rs/src/uninstall_windows/processes.rs"
      "codex_windows_unified_exec_shell" Platform_state_method platform_deviation;
    surface 88 "uninstall principals disable/restore/remove"
      "windows-sandbox-rs/src/uninstall_windows/principals.rs"
      "codex_windows_unified_exec_shell" Platform_state_method platform_deviation;
    surface 89 "ssh desktop access grant"
      "windows-sandbox-rs/src/desktop/ssh.rs" "codex_windows_unified_exec_shell"
      Platform_state_method platform_deviation;
    surface 90 "helper copy freshness + rename race"
      "windows-sandbox-rs/src/helper_materialization/copy.rs"
      "codex_windows_unified_exec_shell" State_compare platform_deviation;
    surface 91 "setup launch retained handles"
      "windows-sandbox-rs/src/setup_launch.rs" "codex_windows_unified_exec_shell"
      Platform_state_method platform_deviation;
    surface 92 "token user bounded SID copy"
      "windows-sandbox-rs/src/token_user.rs" "codex_windows_unified_exec_shell"
      Golden_bytes platform_deviation;
    surface 93 "group change retry deadline"
      "windows-sandbox-rs/src/provisioning_client/group_change.rs"
      "codex_windows_unified_exec_shell" Platform_state_method platform_deviation;
    surface 94 "shell detect type + fallback order"
      "shell-command/src/shell_detect.rs" "codex_windows_unified_exec_shell"
      Golden_bytes "passwd/which results are host state; inject both";
    surface 95 "windowsapps powershell compatibility filter"
      "shell-command/src/shell_detect.rs" "codex_windows_unified_exec_shell"
      Golden_bytes platform_deviation;
    surface 96 "shell startup scripts zsh/bash"
      "shell-command/src/startup.rs" "codex_windows_unified_exec_shell"
      Golden_bytes "byte-exact script text";
    surface 97 "brokered credential restore exports"
      "shell-command/src/shell_snapshot_restore.rs"
      "codex_windows_unified_exec_shell" Golden_bytes
      "env key set injected; no credential values in fixtures";
    surface 98 "powershell AST oracle cache/retry"
      "shell-command/src/command_safety/powershell_parser.rs"
      "codex_windows_unified_exec_shell" Platform_state_method platform_deviation;
    surface 99 "powershell parser request/response framing"
      "shell-command/src/command_safety/powershell_parser.rs"
      "codex_windows_unified_exec_shell" Golden_bytes platform_deviation;
    surface 100 "bash tree-sitter allowlist walk"
      "shell-command/src/bash.rs" "codex_windows_unified_exec_shell" Golden_bytes
      "grammar binding is tools track; node kinds injected";
    surface 101 "powershell tree-sitter allowlist + lowering order"
      "shell-command/src/command_safety/powershell_tree_sitter.rs"
      "codex_windows_unified_exec_shell" Golden_bytes
      "grammar binding is tools track; node kinds injected";
    surface 102 "powershell lowering fixture 68 cases"
      "shell-command/src/command_safety/fixtures/powershell_lowering.json"
      "codex_policy_proxy_test_fixtures" Golden_bytes
      "expected null = opaque; compare lowered argv or refusal";
    surface 103 "execpolicy basic goldens 32 tests"
      "execpolicy/tests/basic.rs" "codex_policy_proxy_test_fixtures" Golden_bytes
      "host executable name gains .exe on Windows";
    surface 104 "managed proxy skip probe decision"
      "linux-sandbox/tests/suite/managed_proxy.rs"
      "codex_policy_proxy_test_fixtures" Golden_bytes bwrap_deviation;
    surface 105 "managed proxy reaper + bridges behaviour"
      "linux-sandbox/tests/suite/managed_proxy.rs"
      "codex_policy_proxy_test_fixtures" Bwrap_behavior bwrap_deviation;
    surface 106 "managed proxy fail-closed + egress routing"
      "linux-sandbox/tests/suite/managed_proxy.rs"
      "codex_policy_proxy_test_fixtures" Bwrap_behavior
      "needs loopback bridge; post-hard-rule only";
    surface 107 "daemon socket isolation private tmp"
      "linux-sandbox/tests/suite/daemon_sockets_tests.rs"
      "codex_policy_proxy_test_fixtures" Bwrap_behavior bwrap_deviation;
    surface 108 "daemon socket alias startup rejection"
      "linux-sandbox/tests/suite/daemon_sockets_tests.rs"
      "codex_policy_proxy_test_fixtures" Bwrap_behavior bwrap_deviation;
    surface 109 "legacy landlock read-only rejection"
      "linux-sandbox/tests/suite/daemon_sockets_tests.rs"
      "codex_policy_proxy_test_fixtures" Bwrap_behavior bwrap_deviation;
    surface 110 "deny resolver test suite 22 cases"
      "windows-sandbox-rs/src/deny_read_resolver.rs"
      "codex_policy_proxy_test_fixtures" Platform_state_method platform_deviation;
    surface 111 "shell detect test suite"
      "shell-command/src/shell_detect.rs" "codex_policy_proxy_test_fixtures"
      Golden_bytes platform_deviation;
    surface 112 "powershell parser oracle test suite"
      "shell-command/src/command_safety/powershell_parser.rs"
      "codex_policy_proxy_test_fixtures" Platform_state_method platform_deviation;
    surface 113 "seatbelt daemon/scratch precision recheck"
      "sandboxing/src/seatbelt_daemon.rs" "codex_seatbelt_windows"
      Policy_bytes platform_deviation;
    surface 114 "windows MXC report/metric precision recheck"
      "mxc-sandbox/src/lib.rs" "codex_platform_effect_plans"
      Platform_state_method platform_deviation;
    surface 115 "live backend service IPC precision recheck"
      "windows-sandbox-service/src/ipc.rs" "codex_sandbox_summary_debug_service"
      Golden_bytes platform_deviation;
    surface 116 "daemon remote spawn precision recheck"
      "exec-server/src/remote_process.rs" "codex_daemon_remote_spawn"
      State_compare "exec-server wiring is appserver line";
    surface 117 "crate goldens linux suite recheck"
      "linux-sandbox/tests" "codex_sandbox_golden_expectations" Golden_bytes
      bwrap_deviation;
    surface 118 "crate goldens windows suite recheck"
      "windows-sandbox-rs/src" "codex_differential_goldens"
      Platform_state_method platform_deviation;
    surface 119 "tree-sitter grammar version pins"
      "shell-command/Cargo.toml" "codex_windows_unified_exec_shell" Golden_bytes
      "tree-sitter 0.25.10 / bash 0.25 / powershell =0.26.4";
  ]

let differential_extension_count =
  List.length differential_surfaces_extension

let differential_extension_ids_unique =
  let ids = List.map (fun s -> s.scan_id) differential_surfaces_extension in
  List.length ids = List.length (List.sort_uniq compare ids)
  && List.for_all (fun id -> id >= 80) ids

let differential_extension_nonempty =
  List.for_all
    (fun s ->
      s.scan_name <> "" && s.scan_upstream <> "" && s.scan_module <> ""
      && s.scan_deviation <> "")
    differential_surfaces_extension
