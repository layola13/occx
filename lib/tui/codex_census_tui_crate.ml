(* Tui crate census, clearing review (round 26).
   Upstream (52baeae): codex-rs/tui, every .rs file.
   Counting: files/lines by wc semantics (newline count);
   functions = grep-shaped fn definitions (pub/async
   prefixes allowed, closures excluded); test_attrs =
   #[test] + #[tokio::test] occurrences.  Area = first
   directory under src/ (root files grouped), tests and
   tests/suite separate.  Inventory cross-check:
   codex_inventory entries 1529 = surface 936 + test 593
   + stub 0.  Transcription + classification only; no
   pty/differential/selftest execution this round.
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events/mouse, tui_input editor,
   tui_dialog picker, permission.ml hybrid
   Once/Always/Reject shape (unchanged), tui_util
   width/grapheme.  Census/classification is new-written
   occx bookkeeping; 0 lines moved. *)

type area_census = {
  area : string; files : int; lines : int;
  functions : int; test_attrs : int;
}

let area_census =
  [
    { area = "src/app"; files = 332; lines = 200047; functions = 3914; test_attrs = 1409 };
    { area = "src (root files)"; files = 262; lines = 125355; functions = 4297; test_attrs = 1523 };
    { area = "src/chatwidget"; files = 195; lines = 104751; functions = 3343; test_attrs = 1473 };
    { area = "src/bottom_pane"; files = 181; lines = 92945; functions = 3725; test_attrs = 1293 };
    { area = "src/transcript_view"; files = 56; lines = 25683; functions = 768; test_attrs = 310 };
    { area = "src/history_cell"; files = 42; lines = 13671; functions = 715; test_attrs = 192 };
    { area = "src/analytics"; files = 59; lines = 12184; functions = 314; test_attrs = 139 };
    { area = "src/app_server_session"; files = 37; lines = 9029; functions = 227; test_attrs = 45 };
    { area = "src/tui"; files = 31; lines = 7625; functions = 301; test_attrs = 104 };
    { area = "src/onboarding"; files = 17; lines = 7181; functions = 202; test_attrs = 49 };
    { area = "src/streaming"; files = 16; lines = 6123; functions = 231; test_attrs = 109 };
    { area = "tests/suite"; files = 25; lines = 5510; functions = 129; test_attrs = 64 };
    { area = "src/status"; files = 10; lines = 5206; functions = 136; test_attrs = 55 };
    { area = "src/markdown_render"; files = 24; lines = 4962; functions = 157; test_attrs = 74 };
    { area = "src/dot"; files = 18; lines = 4917; functions = 148; test_attrs = 23 };
    { area = "src/ui_tree"; files = 19; lines = 4630; functions = 156; test_attrs = 24 };
    { area = "src/terminal_capabilities"; files = 22; lines = 4551; functions = 222; test_attrs = 89 };
    { area = "src/recap"; files = 15; lines = 4437; functions = 110; test_attrs = 8 };
    { area = "src/pets"; files = 10; lines = 3791; functions = 184; test_attrs = 50 };
    { area = "src/keymap"; files = 14; lines = 3712; functions = 119; test_attrs = 66 };
    { area = "src/render"; files = 9; lines = 2751; functions = 166; test_attrs = 52 };
    { area = "src/exec_cell"; files = 9; lines = 2707; functions = 93; test_attrs = 23 };
    { area = "src/external_agent_config_migration"; files = 7; lines = 2654; functions = 98; test_attrs = 22 };
    { area = "src/resume_picker"; files = 9; lines = 2331; functions = 55; test_attrs = 24 };
    { area = "src/pager_overlay"; files = 4; lines = 2287; functions = 99; test_attrs = 28 };
    { area = "src/clipboard_copy"; files = 7; lines = 2267; functions = 64; test_attrs = 25 };
    { area = "src/config_panel"; files = 5; lines = 2137; functions = 68; test_attrs = 16 };
    { area = "src/ide_context"; files = 4; lines = 2090; functions = 91; test_attrs = 18 };
    { area = "src/keymap_setup"; files = 7; lines = 2049; functions = 66; test_attrs = 11 };
    { area = "src/thread_transcript"; files = 8; lines = 1370; functions = 35; test_attrs = 11 };
    { area = "src/statusline_provider"; files = 6; lines = 915; functions = 34; test_attrs = 10 };
    { area = "src/sidebar_file"; files = 5; lines = 787; functions = 19; test_attrs = 10 };
    { area = "src/clipboard_paste"; files = 9; lines = 758; functions = 26; test_attrs = 7 };
    { area = "src/system_sleep"; files = 5; lines = 750; functions = 37; test_attrs = 7 };
    { area = "src/terminal_hyperlinks"; files = 3; lines = 626; functions = 24; test_attrs = 0 };
    { area = "src/style"; files = 2; lines = 620; functions = 18; test_attrs = 7 };
    { area = "src/empty_state_animation"; files = 6; lines = 527; functions = 14; test_attrs = 0 };
    { area = "src/custom_terminal"; files = 3; lines = 497; functions = 15; test_attrs = 12 };
    { area = "src/markdown_copy"; files = 3; lines = 489; functions = 16; test_attrs = 1 };
    { area = "src/app_backtrack"; files = 3; lines = 472; functions = 16; test_attrs = 0 };
    { area = "src/session_logs"; files = 2; lines = 438; functions = 17; test_attrs = 4 };
    { area = "src/image_decode"; files = 2; lines = 416; functions = 15; test_attrs = 0 };
    { area = "src/notifications"; files = 3; lines = 361; functions = 22; test_attrs = 8 };
    { area = "src/transcript_image"; files = 3; lines = 360; functions = 14; test_attrs = 0 };
    { area = "src/session_lock"; files = 4; lines = 326; functions = 10; test_attrs = 1 };
    { area = "src/status_indicator_widget"; files = 4; lines = 323; functions = 17; test_attrs = 4 };
    { area = "src/reactive"; files = 3; lines = 301; functions = 14; test_attrs = 2 };
    { area = "src/backend_banners"; files = 2; lines = 170; functions = 2; test_attrs = 0 };
    { area = "src/sidebar_chooser"; files = 1; lines = 137; functions = 9; test_attrs = 0 };
    { area = "src/tooltips"; files = 1; lines = 126; functions = 4; test_attrs = 4 };
    { area = "src/inline_visualization"; files = 1; lines = 88; functions = 3; test_attrs = 0 };
    { area = "tests"; files = 3; lines = 65; functions = 2; test_attrs = 1 };
    { area = "src/bin"; files = 1; lines = 15; functions = 1; test_attrs = 0 };
  ]

let sum f = List.fold_left (fun acc a -> acc + f a) 0 area_census
let total_files = sum (fun a -> a.files)
let total_lines = sum (fun a -> a.lines)
let total_functions = sum (fun a -> a.functions)
let total_test_attrs = sum (fun a -> a.test_attrs)
let area_count = List.length area_census

(* Inventory status census (codex_inventory.ml). *)
let inventory_entries = 1529
let inventory_surface = 936
let inventory_test = 593
let inventory_stub = 0

(* Residual classification: every remaining item is one
   of these; none is unclassified semantic transcription
   after this round's peer-orchestration bodies. *)
type residual_class =
  | Semantic_transcribed
  | Pty_differential_not_run
  | Integrator_root_wiring
  | Live_runtime_effect

type residual = {
  item : string; cls : residual_class; owner : string;
}

let residuals =
  [ { item = "peer app orchestration decision bodies";
      cls = Semantic_transcribed; owner = "tui track" };
    { item = "selftest check semantics registry";
      cls = Semantic_transcribed; owner = "tui track" };
    { item = "scan entries 1-269 captures (pty/key/byte)";
      cls = Pty_differential_not_run;
      owner = "differential loop" };
    { item = "deciding goldens captures";
      cls = Pty_differential_not_run;
      owner = "differential loop" };
    { item = "root aliases + stage list + grapheme retarget";
      cls = Integrator_root_wiring; owner = "integrator" };
    { item = "mini/notty/input/dialog/permission effect connect";
      cls = Integrator_root_wiring; owner = "integrator" };
    { item = "login/dialogue/voice/cloud live flows";
      cls = Live_runtime_effect; owner = "live loop" };
    { item = "app-server transport, fs, clipboard, tty io";
      cls = Live_runtime_effect; owner = "live loop" };
    { item = "selftest execution";
      cls = Live_runtime_effect; owner = "live loop" } ]

let residual_count cls =
  List.length (List.filter (fun r -> r.cls = cls) residuals)

(* Clearing verdict: semantic surface cleared; parity is
   NOT claimed until pty/differential + live execution. *)
let semantic_cleared = inventory_stub = 0
let parity_claimed = false
let scan_verdict = "not-run"

let census_tui_crate_pins_hold =
  total_files = 1529 && total_lines = 678520
  && total_functions = 20582 && total_test_attrs = 7407
  && area_count = 53
  && inventory_surface + inventory_test + inventory_stub
     = inventory_entries
  && semantic_cleared && not parity_claimed
  && residual_count Semantic_transcribed = 2
  && residual_count Pty_differential_not_run = 2
  && residual_count Integrator_root_wiring = 2
  && residual_count Live_runtime_effect = 3
