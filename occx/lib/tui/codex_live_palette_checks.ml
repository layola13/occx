(* Live palette PTY checks: body transcription.
   Upstream: codex-rs/tui/tests/suite/live_palette_tests.rs
   inline tests at 52baeae (26 declarations: 9 byte consts,
   the idle_escape submodule, start/start_in/wait_for_palette/
   expect_report_query/draft_color/verify_timeout_and_exit
   helpers and 10 PTY tests), as ordered step scenarios over
   the terminal-palette body already transcribed in the
   terminal/render surfaces.  Host effects (PTY spawn, editor
   handoff, screen waits) are explicit ordered steps; byte
   sequences, wording and guard order follow upstream.
   ococ overlap: tui_notty paint shapes registered only; no
   replacement. *)

type step =
  | Write_input of string (* bytes written to the PTY *)
  | Wait_screen of string (* wait_for_screen substring *)
  | Expect_query of string (* expect_report_query bytes *)
  | Wait_palette of string (* wait_for_palette predicate *)
  | Check of string (* assert!/assert_eq! condition *)
  | Snapshot of string (* insta inline snapshot text *)
  | Set_flag of string * bool (* harness field assignment *)
  | Clear_output
  | Sleep_ms of int

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- byte constants STATUS UNSUPPORTED RESET SET NOTICE
   REFOCUS QUERY BLACK WHITE (verbatim) ---- *)

let status = "\x1b[?2031$p"
let unsupported = "\x1b[?2031;0$y"
let reset = "\x1b[?2031;2$y"
let set = "\x1b[?2031;1$y"
let notice = "\x1b[?997;2n"
let refocus = "\x1b[O\x1b[I"
let query = "\x1b]11;?\x1b\\\x1b[?2031$p"
let black = "\x1b]11;rgb:0/0/0\x1b\\"
let white = "\x1b]11;rgb:ffff/ffff/ffff\x07"

(* #[path = "live_palette_idle_escape_tests.rs"] mod idle_escape *)
let idle_escape = "live_palette_idle_escape_tests.rs"

(* ---- harness helpers ---- *)

(* start_in: temp home with bundled-model test config, an
   editor script that seeds "$0.seed", prints "editor ready",
   reads one line into "$0.input" and writes "λ edited" to
   the file; spawns codex-tui (fallback codex) with
   TERM_PROGRAM, --no-daemon and
   -c tui.status_line=["thread-id","run-state"], waits for
   startup then for " · Ready" (thread attached). *)
let editor_script =
  "#!/bin/sh\ncp \"$1\" \"$0.seed\"\nprintf 'editor ready'\n\
   IFS= read -r line\nprintf '%s' \"$line\" > \"$0.input\"\n\
   printf 'λ edited' > \"$1\"\n"

let start_in term_program =
  scenario
    [ Check ("TERM_PROGRAM=" ^ term_program);
      Check "args --no-daemon -c tui.status_line=[\"thread-id\",\"run-state\"]";
      Wait_screen " · Ready" ]

(* start: start_in "kitty", then expect the STATUS report
   query before returning. *)
let start () =
  scenario [ Check "start_in kitty"; Expect_query status ]

(* wait_for_palette: poll every 10ms until the predicate
   holds or FOCUS_INPUT_TIMEOUT expires, ensuring the child
   is still running; timeout message carries the screen. *)
let wait_for_palette predicate =
  scenario [ Wait_palette predicate; Sleep_ms 10 ]

(* expect_report_query: wait until output contains the query
   bytes, then clear the output buffer. *)
let expect_report_query bytes =
  scenario [ Wait_palette ("output contains " ^ bytes); Clear_output ]

(* draft_color: background color of the first screen cell
   whose contents are "λ", if any. *)
let draft_color cells =
  let rec find = function
    | [] -> None
    | (contents, bgcolor) :: _ when contents = "λ" -> Some bgcolor
    | _ :: rest -> find rest
  in
  find cells

(* ---- tests ---- *)

let orca_disabled_mode_completes_a_focus_refresh () =
  scenario
    [ Check "start_in Orca";
      Write_input "λ draft"; Wait_screen "λ draft";
      Check "dark = draft_color (present)";
      Write_input refocus; Expect_query query;
      Write_input (white ^ reset);
      Wait_palette "draft_color <> dark";
      Check "output does not contain \\x1b[?2031h" ]

let orca_screen_transition_retires_the_previous_query () =
  scenario
    [ Check "start_in Orca";
      Write_input refocus; Expect_query query;
      (* opening the theme picker drains input; queue the old
         batch behind Enter so its status is discarded *)
      Set_flag ("answer_handoff_queries", true);
      Write_input "\x1b[200~/config\x1b[201~\r";
      Wait_screen "Theme";
      Write_input ("\r" ^ black ^ unsupported);
      Expect_query query;
      Set_flag ("answer_handoff_queries", false);
      Write_input (white ^ unsupported);
      Write_input "\x1b"; Wait_screen "Theme";
      Write_input "\x1b"; Wait_screen "Ask Codex";
      Write_input "new draft"; Wait_screen "new draft";
      Write_input "\x07";
      Wait_palette
        "screen contains editor ready or Timed out waiting \
         for terminal color reports";
      Check "screen contains editor ready";
      Check "output does not contain \\x1b[c";
      Write_input "k\n"; Wait_screen "λ edited" ]

let orca_editor_before_refocus_needs_no_palette_reply () =
  scenario
    [ Check "start_in Orca";
      Check "ready = output length";
      Write_input "draft"; Wait_screen "draft";
      Write_input "\x07"; Wait_screen "editor ready";
      Check "output[ready..] does not contain \\x1b[c";
      Write_input "k\n"; Wait_screen "λ edited" ]

let orca_refocus_refreshes_without_owning_a_subscription () =
  scenario
    [ Check "start_in Orca";
      Write_input "λ draft"; Wait_screen "λ draft";
      Check "dark = draft_color (present)";
      Check "output does not contain STATUS";
      Write_input refocus;
      Wait_palette "output contains QUERY";
      (* refocus again before the first reply; its late marker
         must not close the second query *)
      Check "second = output length";
      Write_input refocus;
      Wait_palette "output[second..] contains QUERY";
      Write_input (black ^ unsupported ^ white ^ unsupported);
      Wait_palette "draft_color <> dark";
      Check "light = draft_color (present after refocus)";
      Write_input "x"; Wait_screen "λ draftx";
      Check "draft_color = light";
      (* a late reply is drained before the editor reads a key *)
      Check "refocus_mark = output length";
      Write_input refocus;
      Wait_palette "output[refocus..] contains QUERY";
      Write_input "\x07";
      Wait_palette "output[refocus..] contains \\x1b[c";
      Write_input (black ^ unsupported ^ "\x1b[?1;2;4c");
      Wait_screen "editor ready";
      Check "resume = output length";
      Write_input "k\n";
      Wait_palette "output[resume..] contains QUERY";
      Write_input (black ^ unsupported ^ "y");
      Wait_screen "λ editedy";
      Wait_palette "draft_color = dark";
      Snapshot
        "Draft Rgb(30, 30, 30) → refocus Rgb(244, 244, 244) \
         → editor return Rgb(30, 30, 30)";
      Check "editor.seed = λ draftx";
      Check "editor.input = k";
      Check "output contains neither \\x1b[?2031h nor \\x1b[?2031l" ]

let idle_draft_and_editor_return_use_fresh_colors () =
  scenario
    [ Check "start";
      Write_input reset; Expect_query query;
      Write_input (black ^ set);
      Write_input (notice ^ "\x1b[200~λ unsent ");
      Write_input "draft\x1b[201~";
      Expect_query query;
      Write_input (black ^ set);
      Wait_screen "λ unsent draft";
      Check "dark = draft_color (present)";
      (* drop an entire refresh; typing/notifications still work *)
      Write_input notice; Expect_query query;
      Write_input "!"; Wait_screen "λ unsent draft!";
      Check "draft_color = dark";
      Write_input notice; Expect_query query;
      Write_input (white ^ set);
      Wait_palette "draft_color <> dark";
      Check "light = draft_color (present)";
      Write_input notice; Expect_query query;
      Write_input "\x07";
      Expect_query "\x1b[?2031l\x1b[c";
      (* a successful handoff discards interleaved keys,
         including an Enter that would submit on return *)
      Write_input
        ("x\x1b]10;rgb:ffff/ffff/ffff\x07" ^ black ^ set
         ^ "y\r" ^ "\x1b[?1;2c");
      Wait_screen "editor ready";
      Write_input "k\n";
      Expect_query status;
      Write_input reset; Expect_query query;
      Write_input (black ^ set);
      Write_input "-kept"; Wait_screen "λ edited-kept";
      Wait_palette "draft_color = dark";
      Check "editor.seed = λ unsent draft!";
      Check "editor.input = k";
      Snapshot
        "Draft Rgb(30, 30, 30) → idle Rgb(244, 244, 244) \
         → editor return Rgb(30, 30, 30)" ]

let lost_initial_probe_retries_on_refocus () =
  scenario
    [ Check "start";
      (* drop the first mode reply; ownership is rechecked *)
      Write_input "λ draft"; Wait_screen "λ draft";
      Check "dark = draft_color (present)";
      Write_input refocus; Expect_query status;
      Write_input reset; Expect_query query;
      Write_input (white ^ set);
      Wait_palette "draft_color <> dark";
      Wait_screen "λ draft" ]

let focus_regain_refreshes_an_idle_draft_without_a_theme_notice () =
  scenario
    [ Check "start";
      Write_input reset; Expect_query query;
      Write_input (black ^ set ^ refocus);
      Expect_query query;
      (* drop the reply; a repeated gain can arrive with a key *)
      Write_input "\x1b[Iλ"; Wait_screen "λ";
      Write_input "\x1b[200~ pasted draft\x1b[201~";
      Wait_screen "λ pasted draft";
      Check "output does not contain QUERY";
      Check "initial = draft_color (present)";
      Write_input refocus; Expect_query query;
      Write_input ("\x1b]11;rgb:2e/34/40\x1b\\" ^ set);
      Wait_palette "draft_color <> initial";
      Snapshot "Draft Rgb(30, 30, 30) → refocus Rgb(71, 76, 86)" ]

let inherited_subscription_is_left_to_its_owner () =
  scenario
    [ Check "start";
      Set_flag ("answer_handoff_queries", true);
      Write_input (set ^ notice ^ refocus ^ "draft");
      Wait_screen "draft";
      Write_input "\x07"; Wait_screen "editor ready";
      Check
        "output contains none of \\x1b[?2031h, \\x1b[?2031l, \
         \\x1b]11;?";
      Write_input "k\n"; Wait_screen "λ edited" ]

let lost_handoff_reply_recovers_theme_updates_before_editor_retry () =
  scenario
    [ Check "start";
      Write_input reset; Expect_query query;
      Write_input (black ^ set ^ "λ draft");
      Wait_screen "λ draft";
      Check "dark = draft_color (present)";
      Write_input notice; Expect_query query;
      Write_input "\x07";
      Expect_query "\x1b[?2031l\x1b[c";
      Write_input "!";
      Wait_screen "Timed out waiting for terminal color reports";
      Expect_query status;
      (* pre-disable replies arrive during the ownership recheck *)
      Write_input (white ^ set);
      Wait_screen "λ draft!";
      Check "draft_color = dark";
      Write_input reset; Expect_query query;
      Write_input (black ^ set ^ notice);
      Expect_query query;
      Write_input (white ^ set);
      Wait_palette "draft_color <> dark";
      Write_input "\x07";
      Expect_query "\x1b[?2031l\x1b[?30000$p";
      (* only this attempt's marker releases the terminal *)
      Write_input "\x1b[?1;2c\x1b[?30000;0$y";
      Wait_screen "editor ready";
      Write_input "k\n"; Wait_screen "λ edited";
      Check "editor.seed = λ draft!";
      Check "editor.input = k" ]

(* verify_timeout_and_exit: shared body of the suspend and
   editor timeout tests. *)
let verify_timeout_and_exit shortcut message =
  scenario
    ([ Check "start";
       Write_input reset; Expect_query query;
       Write_input (black ^ set ^ "λ edited");
       Wait_screen "λ edited";
       Clear_output;
       Write_input shortcut;
       Wait_palette "output contains \\x1b[c";
       Write_input "!";
       Wait_screen message;
       Wait_screen "λ edited!" ]
     @ (if shortcut = "\x1b[122;5u" then
          [ Snapshot
              "■ Press Ctrl+Z to retry. Timed out waiting for \
               terminal color reports." ]
        else [])
     @ [ (* Ctrl+U clears so Ctrl+D quits during MCP startup *)
         Write_input "\x15";
         Wait_screen "Ask Codex to do anything";
         Clear_output;
         Write_input "\x04";
         Wait_palette "exit query \\x1b[?30000$p within STARTUP_TIMEOUT";
         Check "output does not contain \\x1b[c";
         (* exit consumes the matching reply before the 2s
            fallback: DA reply alone does not release it *)
         Check "deadline = now + 1500ms";
         Write_input "\x1b[?1;2c";
         Sleep_ms 50;
         Check "child still running";
         Write_input "\x1b[?30000;0$y";
         Wait_palette "child exits successfully before deadline";
         Write_input "shell\n";
         Check "slave reads back shell\\n (6 bytes)" ])

let suspend_timeout_preserves_the_draft_and_retries_the_marker_on_exit () =
  verify_timeout_and_exit "\x1b[122;5u" "Press Ctrl+Z to retry"

let editor_timeout_preserves_the_draft_and_retries_the_marker_on_exit () =
  verify_timeout_and_exit "\x07"
    "Timed out waiting for terminal color reports"

let all_scenarios =
  [ orca_disabled_mode_completes_a_focus_refresh ();
    orca_screen_transition_retires_the_previous_query ();
    orca_editor_before_refocus_needs_no_palette_reply ();
    orca_refocus_refreshes_without_owning_a_subscription ();
    idle_draft_and_editor_return_use_fresh_colors ();
    lost_initial_probe_retries_on_refocus ();
    focus_regain_refreshes_an_idle_draft_without_a_theme_notice ();
    inherited_subscription_is_left_to_its_owner ();
    lost_handoff_reply_recovers_theme_updates_before_editor_retry ();
    suspend_timeout_preserves_the_draft_and_retries_the_marker_on_exit ();
    editor_timeout_preserves_the_draft_and_retries_the_marker_on_exit () ]
