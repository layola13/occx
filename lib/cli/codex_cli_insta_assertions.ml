(* Cli round-18 precision corners: insta assertion
   semantics (2026-12-23, no-network/no-debug; hard rule
   to 2026-12-24 07:36 CST).

   The round-18 goldens module carries the 27 .snap files;
   this module pins how the 69 assert_snapshot! sites in
   cli/src, exec/src, arg0/src and cli/tests produce and
   compare them, so the differential loop reproduces the
   same normalisation instead of diffing raw output:

   - Inline (45 sites): assert_snapshot!(expr, @"...")
     or @r"..." raw string in the source; the expected
     text is dedented by insta (common leading whitespace
     of the raw block removed, first newline dropped) and
     compared exactly.  Examples: daemon_install
     describe_install, doctor MCP remediation lines,
     login config-server messages, main.rs local-flags
     "-C, --cd <DIR>" and Session ID line, exec_args
     remote/program help (trimmed before asserting).
   - Named (11 sites): assert_snapshot!("name", expr);
     expected body lives in snapshots/<module>__<name>.snap
     beside the source (doctor websocket probe, background
     configured_updater, daemon_startup transition/warning
     via with_settings snapshot_path override).
   - Unnamed (13 sites): assert_snapshot!(expr); insta
     derives the name from the test fn name, file in the
     sibling snapshots/ directory (exec_server help,
     login storage fallback/error).
   - allow_duplicates! wraps sites where several inputs
     intentionally share one snapshot (doctor background
     unreadable-updater details, main.rs session lines):
     duplicate inline snapshots are accepted, not merged.
   - with_settings!({snapshot_path => ...}) redirects the
     snapshot directory (daemon_startup points it at the
     fixture's parent); no filters/redactions are
     registered anywhere in cli/exec/arg0 -- all
     normalisation is explicit in the asserted expression
     (replace of secrets path / OS error / secure_error
     category, <ESC> substitution for ANSI, .trim(),
     join("\n") of line vectors, stderr.trim()).
   - Header: source path is crate-relative, assertion_line
     is the macro call line, expression is the asserted
     expression verbatim (wrapped with indented
     continuations); a moved call site therefore diffs the
     header even when the body is unchanged -- the loop
     compares bodies and treats header drift as its own
     class.
   - Acceptance: INSTA_UPDATE=always/auto rewrites .snap
     files; that is a human differential-round decision,
     never done by transcription (round-17 verdict rules).

   Inventory below is (file, line, macro, kind) for every
   site, upstream baseline 52baeae.  Nothing was run live
   (hard rule): minimum compile sanity only.

   Reuse: ococ lib/cli.ml, lib/json.ml checked -- opencode
   shapes, no insta/codex wording, nothing carried
   verbatim per lion criterion; no link to
   ocaml_opencode_lib.  New-write share: 100%. *)

type snap_site_kind = Inline | Named | Unnamed

let snap_site_kind_name = function
  | Inline -> "inline"
  | Named -> "named"
  | Unnamed -> "unnamed"

(* (file, line, macro, kind) *)
let snap_assert_sites =
  [
    ("arg0/src/lib.rs", 763, "assert_snapshot", Inline);
    ("cli/src/daemon_install_tests.rs", 12, "assert_snapshot", Inline);
    ("cli/src/doctor.rs", 3358, "assert_snapshot", Named);
    ("cli/src/doctor.rs", 3708, "assert_snapshot", Inline);
    ("cli/src/doctor.rs", 3731, "assert_snapshot", Inline);
    ("cli/src/doctor.rs", 4213, "assert_snapshot", Inline);
    ("cli/src/doctor.rs", 4309, "assert_snapshot", Inline);
    ("cli/src/doctor.rs", 4537, "assert_snapshot", Named);
    ("cli/src/doctor.rs", 4636, "assert_snapshot", Unnamed);
    ("cli/src/doctor/auth_tests.rs", 45, "assert_snapshot", Inline);
    ("cli/src/doctor/background.rs", 344, "assert_snapshot", Named);
    ("cli/src/doctor/background.rs", 361, "assert_snapshot", Inline);
    ("cli/src/doctor/filesystem_paths_tests.rs", 184, "assert_snapshot", Named);
    ("cli/src/doctor/git.rs", 150, "assert_snapshot", Unnamed);
    ("cli/src/doctor/output.rs", 1490, "assert_snapshot", Named);
    ("cli/src/doctor/output.rs", 1949, "assert_snapshot", Named);
    ("cli/src/doctor/output.rs", 2015, "assert_snapshot", Unnamed);
    ("cli/src/exec_args_tests.rs", 21, "assert_snapshot", Inline);
    ("cli/src/exec_args_tests.rs", 35, "assert_snapshot", Inline);
    ("cli/src/exec_server_args_tests.rs", 28, "assert_snapshot", Unnamed);
    ("cli/src/login.rs", 827, "assert_snapshot", Inline);
    ("cli/src/login.rs", 834, "assert_snapshot", Inline);
    ("cli/src/login_status_tests.rs", 15, "assert_snapshot", Inline);
    ("cli/src/login_status_tests.rs", 31, "assert_snapshot", Inline);
    ("cli/src/login_status_tests.rs", 45, "assert_snapshot", Inline);
    ("cli/src/login_storage_tests.rs", 52, "assert_snapshot", Unnamed);
    ("cli/src/login_storage_tests.rs", 84, "assert_snapshot", Unnamed);
    ("cli/src/main.rs", 3267, "assert_snapshot", Named);
    ("cli/src/main.rs", 3590, "assert_snapshot", Inline);
    ("cli/src/main.rs", 3957, "assert_snapshot", Inline);
    ("cli/src/main.rs", 3999, "assert_snapshot", Inline);
    ("cli/src/main.rs", 4032, "assert_snapshot", Inline);
    ("cli/tests/app_server.rs", 409, "assert_snapshot", Inline);
    ("cli/tests/app_server_daemon.rs", 244, "assert_snapshot", Inline);
    ("cli/tests/app_server_daemon.rs", 338, "assert_snapshot", Inline);
    ("cli/tests/daemon_startup.rs", 801, "assert_snapshot", Named);
    ("cli/tests/daemon_startup.rs", 886, "assert_snapshot", Named);
    ("cli/tests/doctor_enterprise_network.rs", 223, "assert_snapshot", Named);
    ("cli/tests/doctor_enterprise_network.rs", 246, "assert_snapshot", Named);
    ("cli/tests/doctor_enterprise_network.rs", 336, "assert_snapshot", Unnamed);
    ("cli/tests/doctor_path_safety.rs", 303, "assert_snapshot", Unnamed);
    ("cli/tests/doctor_path_safety.rs", 414, "assert_snapshot", Unnamed);
    ("cli/tests/doctor_path_safety.rs", 487, "assert_snapshot", Unnamed);
    ("cli/tests/features.rs", 49, "assert_snapshot", Inline);
    ("cli/tests/features.rs", 104, "assert_snapshot", Unnamed);
    ("cli/tests/features.rs", 367, "assert_snapshot", Inline);
    ("cli/tests/features.rs", 479, "assert_snapshot", Inline);
    ("cli/tests/features.rs", 496, "assert_snapshot", Inline);
    ("cli/tests/features.rs", 511, "assert_snapshot", Unnamed);
    ("cli/tests/features.rs", 532, "assert_snapshot", Inline);
    ("cli/tests/login.rs", 128, "assert_snapshot", Inline);
    ("cli/tests/login.rs", 145, "assert_snapshot", Inline);
    ("cli/tests/login.rs", 234, "assert_snapshot", Inline);
    ("cli/tests/login.rs", 256, "assert_snapshot", Inline);
    ("cli/tests/mcp_add_remove.rs", 444, "assert_snapshot", Inline);
    ("cli/tests/mcp_list.rs", 451, "assert_snapshot", Inline);
    ("cli/tests/mcp_login.rs", 361, "assert_snapshot", Inline);
    ("cli/tests/migrate_nfs_db.rs", 27, "assert_snapshot", Inline);
    ("cli/tests/migrate_nfs_db.rs", 88, "assert_snapshot", Unnamed);
    ("cli/tests/plugin_cli.rs", 1425, "assert_snapshot", Inline);
    ("cli/tests/plugin_cli.rs", 1593, "assert_snapshot", Inline);
    ("cli/tests/queue.rs", 421, "assert_snapshot", Inline);
    ("cli/tests/queue.rs", 454, "assert_snapshot", Inline);
    ("cli/tests/queue.rs", 649, "assert_snapshot", Inline);
    ("exec/src/cli_tests.rs", 204, "assert_snapshot", Inline);
    ("exec/src/cli_tests.rs", 205, "assert_snapshot", Inline);
    ("exec/src/event_processor_with_human_output_tests.rs", 48, "assert_snapshot", Inline);
    ("exec/src/event_processor_with_human_output_tests.rs", 118, "assert_snapshot", Inline);
    ("exec/src/event_processor_with_human_output_tests.rs", 431, "assert_snapshot", Inline);
  ]

let snap_assert_site_count = List.length snap_assert_sites

let snap_sites_of_kind kind =
  List.filter (fun (_, _, _, k) -> k = kind) snap_assert_sites

let snap_sites_in_file path =
  List.filter (fun (f, _, _, _) -> f = path) snap_assert_sites

(* insta inline dedent: drop a leading newline, remove the
   common leading-whitespace prefix of the remaining
   non-empty lines.  This is the transformation between
   the @r"..." source block and the compared text. *)
let insta_dedent text =
  let text =
    if String.length text > 0 && text.[0] = '\n' then
      String.sub text 1 (String.length text - 1)
    else text
  in
  let lines = String.split_on_char '\n' text in
  let indent_of line =
    let rec go i =
      if i < String.length line && line.[i] = ' ' then go (i + 1)
      else i
    in
    go 0
  in
  let common =
    List.fold_left
      (fun acc line ->
        if String.trim line = "" then acc
        else min acc (indent_of line))
      max_int lines
  in
  let common = if common = max_int then 0 else common in
  lines
  |> List.map (fun line ->
         if String.length line >= common then
           String.sub line common (String.length line - common)
         else line)
  |> String.concat "\n"

(* Header-drift classification for the differential loop:
   body equal + header equal = exact; body equal only =
   header drift (moved call site); otherwise body diff. *)
type snap_compare =
  | Snap_compare_exact
  | Snap_compare_header_drift
  | Snap_compare_body_diff

let classify_snap_compare ~expected_header ~actual_header
    ~expected_body ~actual_body =
  if expected_body <> actual_body then Snap_compare_body_diff
  else if expected_header <> actual_header then
    Snap_compare_header_drift
  else Snap_compare_exact

let insta_assertions_check () =
  [
    ("69 snapshot assert sites", snap_assert_site_count = 69);
    ( "45 inline sites",
      List.length (snap_sites_of_kind Inline) = 45 );
    ( "11 named sites",
      List.length (snap_sites_of_kind Named) = 11 );
    ( "13 unnamed sites",
      List.length (snap_sites_of_kind Unnamed) = 13 );
    ( "dedent drops first newline and common indent",
      insta_dedent "\n    a\n      b\n    " = "a\n  b\n" );
    ( "header drift classified",
      classify_snap_compare ~expected_header:"a"
        ~actual_header:"b" ~expected_body:"x" ~actual_body:"x"
      = Snap_compare_header_drift );
  ]
