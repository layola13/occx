(* Selftest semantics registry: what the occx tui
   selftest checks, how upstream tests map onto it, and
   why execution stays not-run this round.
   Upstream (52baeae): 593 inventory test files, 7407
   #[test]/#[tokio::test] attributes, 1670 .snap
   snapshots, tests/suite 25 files (daemon, trust,
   editor, palette, reconnect, resize, screen reader,
   sixel, startup, statusline, vt100, worktree...).
   Occx: codex_tui_selftest.ml (412 lines, 120 check
   calls, 16 sections).  Registration only; selftest
   NOT executed this round (transcription/census only).
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live, tui_notty, tui_input,
   tui_dialog, permission.ml hybrid Once/Always/Reject
   shape (unchanged), tui_util.  0 lines moved. *)

(* ---- occx selftest harness semantics ---- *)
(* check name cond: increments the counter first, on
   failure prints "FAIL: <name>" to stderr and exits 1
   immediately (fail-fast, no summary); success prints
   "codex_tui selftest: %d checks ok". *)
let fail_prefix = "FAIL: "
let success_format = "codex_tui selftest: %d checks ok"
let fail_fast = true
let counter_increments_before_check = true
let selftest_lines = 412
let selftest_check_calls = 120

type selftest_section = {
  section : string; upstream_area : string;
  route : [ `Pure | `Pty | `Live ];
}

let selftest_sections =
  [ { section = "textarea editing sequence";
      upstream_area = "bottom_pane textarea"; route = `Pure };
    { section = "composer paste placeholder history submit";
      upstream_area = "bottom_pane chat_composer";
      route = `Pure };
    { section = "slash table parsing";
      upstream_area = "slash_command"; route = `Pure };
    { section = "keymap defaults";
      upstream_area = "keymap"; route = `Pure };
    { section = "status items";
      upstream_area = "status"; route = `Pure };
    { section = "chatwidget submit queue interrupt";
      upstream_area = "chatwidget"; route = `Pure };
    { section = "approval overlay";
      upstream_area = "bottom_pane approval (hybrid)";
      route = `Pure };
    { section = "style text";
      upstream_area = "style/render"; route = `Pure };
    { section = "markdown diff";
      upstream_area = "markdown_render/diff_render";
      route = `Pure };
    { section = "picker mentions";
      upstream_area = "bottom_pane picker/mentions";
      route = `Pure };
    { section = "slash dispatch classify gating";
      upstream_area = "chatwidget slash_dispatch";
      route = `Pure };
    { section = "approval render hybrid";
      upstream_area = "approval wording/keys";
      route = `Pure };
    { section = "statusline title theme key hint";
      upstream_area = "statusline_provider/theme";
      route = `Pure };
    { section = "terminal notify clipboard";
      upstream_area = "tui/notifications/clipboard";
      route = `Pure };
    { section = "paste burst vim streaming exec cell";
      upstream_area = "streaming/exec_cell/vim";
      route = `Pure };
    { section = "surfaces inventory app events";
      upstream_area = "app/app_event/inventory";
      route = `Pure } ]

let selftest_section_count = List.length selftest_sections

(* ---- upstream test census ---- *)
let upstream_test_files = 593
let upstream_test_attrs = 7407
let upstream_snapshots = 1670
let upstream_suite_files = 25

let upstream_suite_areas =
  [ "daemon_compatibility"; "directory_trust";
    "external_editor"; "focus_palette"; "gov_cloud_guidance";
    "job_control"; "live_palette"; "oss_startup";
    "provider_defaults"; "reconnect"; "resize_reflow";
    "screen_reader"; "sixel_geometry"; "startup_color_replay";
    "startup_idle_escape"; "status_indicator";
    "statusline_provider"; "thread_title"; "tui_mode_picker";
    "unix_daemon"; "vt100_history"; "vt100_live_commit";
    "worktree_stack" ]

(* Mapping rule: upstream unit tests over pure logic map
   to selftest checks or goldens deciding cases;
   snapshot tests map to scan Golden_snapshot entries;
   suite/vt100/live tests map to PTY scan entries;
   daemon/cloud/login tests are live-runtime class.
   None execute this round. *)
type test_route =
  | Selftest_check
  | Goldens_deciding_case
  | Scan_golden_snapshot
  | Scan_pty
  | Live_runtime

let test_route = function
  | `Pure_unit -> Selftest_check
  | `Deciding_semantics -> Goldens_deciding_case
  | `Snapshot -> Scan_golden_snapshot
  | `Suite_vt100 -> Scan_pty
  | `Daemon_cloud_login -> Live_runtime

let execution_verdict = "not-run"
let execution_blocked_by =
  "transcription/census only this round; no PTY, no dune build, no selftest run"

let selftest_semantics_registry_pins_hold =
  selftest_section_count = 16
  && selftest_check_calls = 120
  && upstream_test_files = 593
  && upstream_snapshots = 1670
  && List.length upstream_suite_areas = 23
  && test_route `Snapshot = Scan_golden_snapshot
  && test_route `Daemon_cloud_login = Live_runtime
  && execution_verdict = "not-run"
