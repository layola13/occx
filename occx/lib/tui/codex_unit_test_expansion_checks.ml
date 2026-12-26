(* Unit-test surface expansion (tui line, round after the
   61-case registration in codex_unit_test_verdicts).
   Upstream codex-rs/tui at 52baeae: 7,407 tests in 717
   files (#[test] + #[tokio::test...] attributes).  This
   module pins the assertion semantics of 63 (59 net new;
   clock_format 4 also pinned by a parallel cluster)
   upstream tests across 13 pure-logic clusters onto the
   production surfaces that carry them; test form is not
   copied.  Journey pins (empty/error state, approval
   overlay bottom stability, Working spinner frames,
   option-3 session decision) are occx-side criteria and
   are not counted in the upstream denominator.
   ococ overlap registered only (tui_input/tui_dialog/
   tui_message/mini shapes); no replacement. *)

module Clock = Codex_precision_clock_color_goal
module Motion = Codex_transcript_reflow_motion
module Scroll = Codex_picker_scroll_theme_status
module Width = Codex_unicode_width
module Title = Codex_terminal_title_status
module Status = Codex_status_indicator_surface

(* ---- clock_format_tests.rs (4) ---- *)
let clock_pin =
  let locale a b c =
    Clock.time_locale ~lc_all:a ~lc_time:b ~lang:c
  in
  locale (Some "C") (Some "en_US.UTF-8") (Some "de_DE.UTF-8")
  = Some "C"
  && locale (Some "") (Some "C.UTF-8") (Some "en_US.UTF-8")
     = Some "C.UTF-8"
  && locale None (Some "") (Some "C.utf8") = Some "C.utf8"
  && locale (Some "invalid") (Some "C") None = Some "invalid"
  && locale None (Some "") None = None
  && List.for_all
       (fun l ->
         Clock.detect_time_locale_c l
         = Some Clock.Twenty_four_hour)
       [ "C"; "POSIX"; "C.UTF-8"; "C.utf8" ]
  && List.for_all
       (fun l -> Clock.detect_time_locale_c l = None)
       [ "codex_missing_locale"; "C.codex_missing_encoding";
         "invalid\000locale" ]
  && List.for_all
       (fun (pattern, expected) ->
         Clock.parse_strftime pattern = expected)
       [ ("%I:%M:%S %p", Some Clock.Twelve_hour);
         ("%l:%M %P", Some Clock.Twelve_hour);
         ("%r", Some Clock.Twelve_hour);
         ("%H:%M:%S", Some Clock.Twenty_four_hour);
         ("%k:%M", Some Clock.Twenty_four_hour);
         ("%R", Some Clock.Twenty_four_hour);
         ("%T %Z", Some Clock.Twenty_four_hour);
         ("%%I %_2OH:%M", Some Clock.Twenty_four_hour);
         ("%%H %-I:%M", Some Clock.Twelve_hour);
         ("%H %I", None); ("%H %X", None); ("%H %", None);
         ("%H %Q", None); ("%p", None); ("%%H", None);
         ("", None) ]
  && List.for_all
       (fun (pattern, symbols, expected) ->
         Clock.parse_native_pattern pattern symbols = expected)
       [ ("h:mm tt", "hH", Some Clock.Twelve_hour);
         ("HH:mm", "hH", Some Clock.Twenty_four_hour);
         ("h 'H; o''clock' a", "hHKk", Some Clock.Twelve_hour);
         ("'h' HH:mm;h:mm tt", "hH", Some Clock.Twenty_four_hour);
         ("h:mm tt;HH:mm", "hH", Some Clock.Twelve_hour);
         ("K a", "hHKk", Some Clock.Twelve_hour);
         ("kk", "hHKk", Some Clock.Twenty_four_hour);
         ("K HH:mm", "hH", Some Clock.Twenty_four_hour);
         ("h 'unterminated", "hH", None);
         ("h HH", "hH", None); ("'HH' mm", "hH", None);
         ("", "hH", None) ]

(* ---- motion.rs (2) ---- *)
let motion_pin =
  Motion.activity_indicator ~elapsed_ms:0 ~true_color:false
    Motion.Reduced Motion.Hidden
  = None
  && Motion.activity_indicator ~elapsed_ms:0 ~true_color:false
       Motion.Reduced Motion.Static_bullet
     = Some Motion.Dim_bullet
  && Motion.shimmer_text_decision "Loading" Motion.Reduced
       ~contains_rtl:false
     = Motion.Plain_span "Loading"
  && Motion.shimmer_text_decision "" Motion.Reduced
       ~contains_rtl:false
     = Motion.No_spans

(* ---- bottom_pane/scroll_state.rs (2) ---- *)
let scroll_pin =
  let s = Scroll.scroll_state_new () in
  Scroll.clamp_selection s 10;
  let a = s.Scroll.selected = Some 0 in
  Scroll.ensure_visible s 10 5;
  let b = s.Scroll.scroll_top = 0 in
  Scroll.apply_vertical_action s Scroll.Move_up 10 5;
  let c =
    s.Scroll.selected = Some 9 && s.Scroll.scroll_top <= 9
  in
  Scroll.apply_vertical_action s Scroll.Move_down 10 5;
  let d = s.Scroll.selected = Some 0 && s.Scroll.scroll_top = 0 in
  let s = Scroll.scroll_state_new () in
  Scroll.clamp_selection s 10;
  let step action sel top =
    Scroll.apply_vertical_action s action 10 4;
    s.Scroll.selected = Some sel && s.Scroll.scroll_top = top
  in
  a && b && c && d
  && step Scroll.Page_down 4 1
  && step Scroll.Page_down 8 5
  && step Scroll.Page_down 9 6
  && step Scroll.Page_up 5 5
  && step Scroll.Jump_top 0 0
  && step Scroll.Jump_bottom 9 6

(* ---- goal_display.rs (2) ---- *)
let goal_pin =
  List.for_all
    (fun (seconds, expected) ->
      Clock.format_goal_elapsed_seconds seconds = expected)
    [ (0, "0s"); (59, "59s"); (60, "1m"); (30 * 60, "30m");
      (90 * 60, "1h 30m"); (2 * 60 * 60, "2h");
      (24 * 60 * 60 - 1, "23h 59m");
      (24 * 60 * 60, "1d 0h 0m");
      (2 * 24 * 60 * 60 + 23 * 60 * 60 + 42 * 60, "2d 23h 42m") ]
  && Clock.goal_usage_summary
       ~objective:
         "Complete the task described in \
          ../gameboy-long-running-prompt5.txt"
       ~time_used_seconds:120 ~token_budget:(Some 50_000)
       ~tokens_used:63_876
     = "Objective: Complete the task described in \
        ../gameboy-long-running-prompt5.txt Time: 2m. \
        Tokens: 63.9K/50K."

(* ---- chatwidget/status_state.rs (2) ---- *)
let status_state_pin =
  let entries =
    Status.guardian_start_or_update [] "a" "first"
    |> fun e -> Status.guardian_start_or_update e "b" "second"
  in
  (match Status.guardian_status_indicator_state entries with
   | Some st ->
       st.Status.guardian_header
       = "Reviewing 2 approval requests"
       && st.Status.guardian_details
          = Some "\xe2\x80\xa2 first\n\xe2\x80\xa2 second"
       && st.Status.guardian_details_max_lines = 4
   | None -> false)
  &&
  let remembered =
    Status.remember_retry_status_header None "Thinking"
  in
  let taken, after = Status.take_retry_status_header remembered in
  taken = Some "Thinking"
  && fst (Status.take_retry_status_header after) = None
  (* negative: first remembered header wins *)
  && Status.remember_retry_status_header remembered "Working"
     = Some "Thinking"

(* ---- width.rs (5) ---- *)
let width_pin =
  Width.display_width "\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x8a\xef\xbe\x9f"
  = 4
  && Width.display_width "\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x9e" = 3
  && Width.display_width "\xe7\x95\x8c\xef\xbe\x9e" = 3
  && Width.display_width (String.make 65_536 'a') = 65_536
  && Width.measure Width.Wide
       "\xe2\x91\xa0\xe2\x86\x90\xe2\x85\xa0\xce\xb1\xc3\xa9"
     = 10
  &&
  let controls =
    "a\xef\xbc\x91\xe3\x81\x82\xef\xbd\xb6\xef\xbe\x9ee\xcc\x81\
     \xe2\x94\x80\xe2\x96\x88\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb"
  in
  Width.measure Width.Wide controls = Width.display_width controls
  && Width.physical_row_count_mode Width.Wide
       "ab\xe2\x91\xa0\xe2\x91\xa0" 3
     = 3
  && Width.physical_row_count_mode Width.Narrow
       "ab\xe2\x91\xa0\xe2\x91\xa0" 3
     = 2
  && List.for_all
       (fun cluster ->
         Width.physical_row_count_mode Width.Narrow
           ("https://example.co/" ^ cluster ^ "1234567890123456789")
           20
         = 2)
       [ "\xef\xbd\xb6\xef\xbe\x9e";
         "\xe0\xa4\x95\xe0\xa5\x8d\xe0\xa4\xb7" ]
  && Width.usable_content_width 0 0 = None
  && Width.usable_content_width 2 2 = None
  && Width.usable_content_width 3 4 = None
  && Width.usable_content_width 5 4 = Some 1
  && Width.usable_content_width_u16 2 2 = None
  && Width.usable_content_width_u16 5 4 = Some 1

(* ---- terminal_title.rs (6) ---- *)
let terminal_title_pin =
  Title.sanitize_terminal_title
    "  Project\t|\nWorking\x1b\x07\xc2\x9d\xc2\x9c |  Thread  "
    Title.Unicode
  = "Project | Working | Thread"
  && Title.sanitize_terminal_title
       "Pro\xe2\x80\xaej\xe2\x81\xa6e\xe2\x80\x8fc\xd8\x9ct\
        \xe2\x80\x8b \xef\xbb\xbfT\xe2\x81\xa0itle"
       Title.Unicode
     = "Project Title"
  && String.length
       (Title.sanitize_terminal_title
          (String.make (Title.max_terminal_title_chars + 10) 'a')
          Title.Unicode)
     = Title.max_terminal_title_chars
  &&
  let truncated =
    Title.sanitize_terminal_title
      (String.make (Title.max_terminal_title_chars - 1) 'a' ^ " b")
      Title.Unicode
  in
  String.length truncated = Title.max_terminal_title_chars
  && truncated.[String.length truncated - 1] = 'b'
  && Title.set_window_title_ansi "hello" = "\x1b]0;hello\x07"
  &&
  let title =
    String.concat ""
      [ " \xe2\x98\x81\xef\xb8\x8f \xe2\x97\x8f \xe2\xa0\x87 | ";
        "\xc4\x9b[31m thread \xe2\x80\xae\x07| ";
        "\xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e \xc4\x87af\xc3\xa9  " ]
  in
  Title.sanitize_terminal_title title Title.Ascii
  = "? * | | ?[31m thread | ??? ?af?"
  && Title.sanitize_terminal_title title Title.Unicode
     = "\xe2\x98\x81\xef\xb8\x8f \xe2\x97\x8f \xe2\xa0\x87 | \
        \xc4\x9b[31m thread | \
        \xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e \xc4\x87af\xc3\xa9"
  && Title.sanitize_terminal_title
       "\xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e" Title.Ascii
     = "???"
  && Title.sanitize_terminal_title
       "\x07\x1b\xe2\x80\xae\xef\xbb\xbf" Title.Ascii
     = ""

(* ---- notifications/osc.rs (5) ---- *)
let osc_pin =
  let message = String.make 2048 'a' in
  Codex_terminal.osc9_sequence message
  = "\x1b]9;" ^ message ^ "\x07"
  &&
  let prefix = "Approval requested: " ^ String.make 231 'a' in
  let long =
    prefix ^ "\xf0\x9f\xa6\x80" ^ String.make 2048 'b'
  in
  Codex_terminal.osc9_sequence ~max_body_bytes:255 long
  = "\x1b]9;" ^ prefix ^ "\xe2\x80\xa6\x07"
  && Codex_terminal.osc777_sequence ~max_body_bytes:255
       ~title:"Codex" long
     = "\x1b]777;notify;Codex;" ^ prefix ^ "\xe2\x80\xa6\x1b\\"
  && Codex_terminal.wrap_tmux (Codex_terminal.osc9_sequence "done")
     = "\x1bPtmux;\x1b\x1b]9;done\x07\x1b\\"
  && Codex_terminal.wrap_tmux
       (Codex_terminal.osc9_sequence "before\x07\x1bafter")
     = "\x1bPtmux;\x1b\x1b]9;before  after\x07\x1b\\"
  &&
  let body =
    "Approval requested: cargo test; git clean\x07\x1b\xc2\x9c-fd"
  in
  Codex_terminal.osc777_sequence ~title:"Codex" body
  = "\x1b]777;notify;Codex;Approval requested: cargo test\
     \xef\xbc\x9b git clean   -fd\x1b\\"
  && Codex_terminal.wrap_tmux
       (Codex_terminal.osc777_sequence ~title:"Codex" body)
     = "\x1bPtmux;\x1b\x1b]777;notify;Codex;Approval requested: \
        cargo test\xef\xbc\x9b git clean   -fd\x1b\x1b\\\x1b\\"

(* ---- status/helpers.rs (7) ---- *)
let status_helpers_pin =
  List.for_all
    (fun (plan, expected) ->
      Codex_status_card.plan_type_display_name plan = expected)
    [ ("free", "Free"); ("go", "Go"); ("plus", "Plus");
      ("pro", "Pro 200"); ("prolite", "Pro 100");
      ("promax", "Pro 500"); ("team", "Business");
      ("self_serve_business_usage_based", "Business");
      ("business", "Enterprise");
      ("enterprise_cbp_automation", "Enterprise (Automation)");
      ("enterprise_cbp_usage_based", "Enterprise");
      ("enterprise", "Enterprise"); ("edu", "Edu");
      ("unknown", "Unknown");
      ("self_serve_business_prolite", "Business Premium");
      ("edu_plus", "Edu Plus"); ("edu_pro", "Edu Pro");
      ("sci", "Academic Researchers");
      ("sci_plus", "Academic Researchers Plus") ]
  &&
  let directory =
    "workspace/\xef\xbd\xb6\xef\xbe\x9e/project"
  in
  let max_width = Width.display_width directory - 1 in
  Codex_status_card.format_directory_display ~home:"" directory
    (Some max_width)
  = "workspace/\xe2\x80\xa6/project"
  && Codex_status_card.format_directory_display ~home:"/h" "/h/x"
       (Some 0)
     = ""
  &&
  let module C = Codex_status_card in
  C.compose_agents_summary_paths ~home:"/home/u" ~cwd:"/tmp/cwd"
    [ C.Native_path "/tmp/home/global.md" ]
  = C.format_directory_display ~home:"/home/u"
      "/tmp/home/global.md" None
  && C.compose_agents_summary_paths ~home:"/home/u"
       ~cwd:"/home/u/workspace/project"
       [ C.Native_path "/home/u/.codex/AGENTS.md";
         C.Native_path "/home/u/workspace/AGENTS.md";
         C.Native_path "/home/u/workspace/project/AGENTS.md";
         C.Native_path "/home/u/workspace/project/nested/AGENTS.md" ]
     = "~/.codex/AGENTS.md, ../AGENTS.md, AGENTS.md, \
        nested/AGENTS.md"
  && C.compose_agents_summary_paths ~home:"/home/u" ~cwd:"/tmp/cwd"
       [ C.Native_path "/tmp/home/override.md" ]
     = "/tmp/home/override.md"
  && C.compose_agents_summary_paths ~home:"/home/u" ~cwd:"/tmp/cwd"
       [ C.Native_path "/tmp/cwd/AGENTS.md";
         C.Foreign_path "C:\\remote workspace\\AGENTS.md" ]
     = "AGENTS.md, C:\\remote workspace\\AGENTS.md"
  &&
  let summary =
    C.compose_agents_summary_paths ~home:"/home/u" ~cwd:"/tmp/cwd"
      [ C.Native_path "/tmp/home/global.md";
        C.Native_path "/tmp/project/project.md" ]
  in
  summary = "/tmp/home/global.md, /tmp/project/project.md"

(* ---- key_hint.rs (12) ---- *)
let key_hint_pin =
  let module K = Codex_key in
  let module H = Codex_key_hint in
  let ev code modifiers = { K.code; K.modifiers } in
  H.is_press (K.with_ctrl (K.Char 'k'))
    (ev (K.Char 'k') K.ctrl) H.Press
  && H.is_press (K.with_ctrl (K.Char 'k'))
       (ev (K.Char 'k') K.ctrl) H.Repeat
  && not
       (H.is_press (K.with_ctrl (K.Char 'k'))
          (ev (K.Char 'k') K.ctrl) H.Release)
  && not
       (H.is_press (K.with_ctrl (K.Char 'k'))
          (K.plain (K.Char 'k')) H.Press)
  && H.bindings_is_pressed
       [ K.plain (K.Char 'a'); K.with_ctrl (K.Char 'b') ]
       (K.plain (K.Char 'a')) H.Press
  && H.bindings_is_pressed
       [ K.plain (K.Char 'a'); K.with_ctrl (K.Char 'b') ]
       (ev (K.Char 'b') K.ctrl) H.Press
  && not
       (H.bindings_is_pressed
          [ K.plain (K.Char 'a'); K.with_ctrl (K.Char 'b') ]
          (K.plain (K.Char 'c')) H.Press)
  && not
       (H.is_plain_text_key_event
          (ev (K.Char 'j')
             { K.no_mods with K.super_ = true }))
  && H.is_press (H.shift (K.Char 'a'))
       (ev (K.Char 'a') K.shift) H.Press
  && H.is_press (H.shift (K.Char 'a'))
       (K.plain (K.Char 'A')) H.Press
  && H.is_press (H.shift (K.Char 'a'))
       (ev (K.Char 'A') K.shift) H.Press
  && H.is_press
       (ev (K.Char 'i')
          { K.no_mods with K.ctrl = true; K.shift = true })
       (ev (K.Char 'I') K.ctrl) H.Press
  && not
       (H.is_press (H.shift (K.Char 'o'))
          (K.plain (K.Char 'o')) H.Press)
  && not
       (H.is_press (H.shift (K.Char 'o'))
          (K.plain (K.Char 'P')) H.Press)
  && H.is_press (K.with_ctrl (K.Char 'p'))
       (K.plain (K.Char '\x10')) H.Press
  && not
       (H.is_press (K.with_ctrl (K.Char 'p'))
          (ev (K.Char '\x10') K.alt) H.Press)
  && List.for_all
       (fun (ctrl_char, c0) ->
         H.is_press (K.with_ctrl (K.Char ctrl_char))
           (K.plain (K.Char c0)) H.Press
         && not
              (H.is_press (K.with_ctrl (K.Char ctrl_char))
                 (ev (K.Char c0) K.alt) H.Press))
       [ (' ', '\x00'); ('a', '\x01'); ('b', '\x02');
         ('c', '\x03'); ('d', '\x04'); ('e', '\x05');
         ('f', '\x06'); ('g', '\x07'); ('h', '\x08');
         ('i', '\x09'); ('j', '\x0a'); ('k', '\x0b');
         ('l', '\x0c'); ('m', '\x0d'); ('n', '\x0e');
         ('o', '\x0f'); ('p', '\x10'); ('q', '\x11');
         ('r', '\x12'); ('s', '\x13'); ('t', '\x14');
         ('u', '\x15'); ('v', '\x16'); ('w', '\x17');
         ('x', '\x18'); ('y', '\x19'); ('z', '\x1a');
         ('4', '\x1c'); ('5', '\x1d'); (']', '\x1d');
         ('6', '\x1e'); ('7', '\x1f') ]
  && not
       (H.is_press (K.with_ctrl (K.Char '['))
          (K.plain (K.Char '\x1b')) H.Press)
  && not
       (H.is_press (K.with_ctrl (K.Char '?'))
          (K.plain (K.Char '\x7f')) H.Press)
  && H.is_press (K.with_ctrl (K.Char 'r'))
       (K.plain (K.Char '\x12')) H.Press
  && H.is_press (K.with_ctrl (K.Char 's'))
       (K.plain (K.Char '\x13')) H.Press
  && (H.ctrl_alt (K.Char 'v')).K.modifiers
     = { K.no_mods with K.ctrl = true; K.alt = true }
  && not (H.has_ctrl_or_alt K.no_mods)
  && H.has_ctrl_or_alt K.ctrl
  && H.has_ctrl_or_alt K.alt
  && H.has_ctrl_or_alt
       { K.no_mods with K.ctrl = true; K.alt = true }

(* ---- live_wrap.rs (6) ---- *)
let live_wrap_pin =
  let module L = Codex_width_line_truncation in
  let rows_of rb =
    List.map
      (fun (r : L.row) -> (r.L.text, r.L.explicit_break))
      rb.L.rows
  in
  let rb = L.row_builder_new 10 in
  L.push_fragment rb "hello whirl this is a test";
  rows_of rb = [ ("hello whir", false); ("l this is ", false) ]
  &&
  let rb = L.row_builder_new 6 in
  L.push_fragment rb
    "\xf0\x9f\x98\x80\xf0\x9f\x98\x80 \xe4\xbd\xa0\xe5\xa5\xbd";
  rows_of rb
  = [ ("\xf0\x9f\x98\x80\xf0\x9f\x98\x80 ", false) ]
  && L.take_prefix_by_width
       "ab\xef\xbd\xb6\xef\xbe\x9ec" 3
     = ("ab", "\xef\xbd\xb6\xef\xbe\x9ec", 2)
  && L.take_prefix_by_width
       "ab\xef\xbd\xb6\xef\xbe\x9ec" 4
     = ("ab\xef\xbd\xb6\xef\xbe\x9e", "c", 4)
  &&
  let rb = L.row_builder_new 1 in
  L.push_fragment rb "\xef\xbd\xb6\xef\xbe\x9ex";
  (match rb.L.rows with
   | first :: _ -> first.L.text = "\xef\xbd\xb6\xef\xbe\x9e"
   | [] -> false)
  &&
  let s = "ABCDEFGHIJKLMNOPQRSTUVWXYZ" in
  let all = L.row_builder_new 7 in
  L.push_fragment all s;
  let chunks = L.row_builder_new 7 in
  let rec feed i =
    if i < String.length s then begin
      L.push_fragment chunks
        (String.sub s i (min 3 (String.length s - i)));
      feed (i + 3)
    end
  in
  feed 0;
  rows_of all = rows_of chunks
  &&
  let rb = L.row_builder_new 10 in
  L.push_fragment rb "hello\nworld";
  let display = L.display_rows rb in
  List.exists (fun (r : L.row) -> r.L.explicit_break) display
  && (List.hd display).L.text = "hello"
  && List.exists
       (fun (r : L.row) ->
         String.length r.L.text >= 5
         && String.sub r.L.text 0 5 = "world")
       display
  &&
  let rb = L.row_builder_new 10 in
  L.push_fragment rb "abcdefghijK";
  rb.L.rows <> []
  &&
  (L.set_width rb 5;
   List.for_all (fun (r : L.row) -> L.row_width r <= 5) rb.L.rows)

(* ---- additional_dirs.rs (6) + exec_command.rs (4) ---- *)
let additional_dirs_pin =
  List.length Codex_additional_dirs_warning.upstream_tests = 6
  && List.for_all
       (fun (_, run) -> run ())
       Codex_additional_dirs_warning.upstream_tests

let exec_command_pin =
  let module E = Codex_app_info_backend_cli in
  E.escape_command [ "foo"; "bar baz"; "weird&stuff" ]
  = "foo 'bar baz' 'weird&stuff'"
  && List.for_all
       (fun args -> E.strip_bash_lc args = "echo hello")
       [ [ "bash"; "-lc"; "echo hello" ];
         [ "zsh"; "-lc"; "echo hello" ];
         [ "/usr/bin/zsh"; "-lc"; "echo hello" ];
         [ "/bin/bash"; "-lc"; "echo hello" ] ]
  &&
  let script = "python3 -c 'print(\"Hello, world!\")'" in
  let command =
    E.escape_command [ "/bin/zsh"; "-lc"; script ]
  in
  E.split_command_string command = [ "/bin/zsh"; "-lc"; script ]
  &&
  let windows =
    "C:\\Program Files\\Git\\bin\\bash.exe -lc \"echo hi\""
  in
  E.split_command_string windows = [ windows ]

(* ---- journey pins (occx criteria, not upstream count) ---- *)

let five_option_approval () =
  let module A = Codex_approval in
  A.enqueue A.empty
    (A.Exec
       { thread_id = "t"; id = "1";
         command = [ "touch /outside/probe.txt" ];
         reason = None;
         available_decisions =
           [ A.Accept;
             A.Accept_with_execpolicy_amendment "touch";
             A.Accept_for_session; A.Decline; A.Cancel ];
         network_host = None;
         has_additional_permissions = false })

(* Empty state: composer prompt anchored, no approval rows;
   error state: esc cancels the whole queue and a
   control-only title sanitizes to nothing. *)
let journey_empty_error_pin =
  let app = Codex_app.create ~width:80 ~height:24 in
  let screen =
    Codex_render.screen_of_app ~width:80 ~height:24
      ~version:"0.164.0-alpha.9" ~cwd_display:"~/work"
      ~model_label:"gpt-mock default" app
  in
  List.nth screen.Codex_render.screen_lines 20
  = "\xe2\x80\xba Ask Codex to do anything"
  && Codex_approval_render.render_lines Codex_approval.empty = []
  &&
  let module A = Codex_approval in
  (match
     A.handle_key (five_option_approval ())
       (Codex_key.plain Codex_key.Esc)
   with
   | A.Decided (_, A.Command A.Cancel, next) ->
       not (A.is_active next)
   | _ -> false)

(* Approval overlay replaces the composer at the bottom and
   is frame-stable: two renders of the same state are
   identical (no flicker), with no Working row. *)
let journey_approval_bottom_stable_pin =
  let app = Codex_app.create ~width:80 ~height:24 in
  let app =
    { app with
      Codex_app.chat =
        { app.Codex_app.chat with
          Codex_chatwidget.approval = five_option_approval () } }
  in
  let render () =
    Codex_render.screen_of_app ~width:80 ~height:24
      ~version:"0.164.0-alpha.9" ~cwd_display:"~/work"
      ~model_label:"gpt-mock default"
      ~above_composer:[ "\xe2\x80\xa2 Working (3s)"; ""; "" ]
      app
  in
  let first = render () and second = render () in
  first.Codex_render.screen_lines
  = second.Codex_render.screen_lines
  && List.for_all
       (fun line ->
         let needle = "Working" in
         let n = String.length line and m = String.length needle in
         let rec go i =
           i + m > n || (String.sub line i m <> needle && go (i + 1))
         in
         go 0)
       first.Codex_render.screen_lines
  &&
  let option_row =
    let rec go i = function
      | [] -> None
      | line :: rest ->
          if line = "\xe2\x80\xba 1. Yes, proceed (y)" then
            Some i
          else go (i + 1) rest
    in
    go 0 first.Codex_render.screen_lines
  in
  (match option_row with
   | Some row -> row >= 12 && row < 24
   | None -> false)

(* Working spinner: 100ms frames cycle through all ten
   glyphs, the delay window is blank, reduced motion is a
   static glyph with no scheduled frame. *)
let journey_spinner_frames_pin =
  let frames =
    List.init 10 (fun i ->
        fst
          (Motion.loading_glyph ~elapsed_ms:(i * 100)
             ~delay_ms:0 Motion.Animated))
  in
  List.length (List.sort_uniq String.compare frames) = 10
  && fst
       (Motion.loading_glyph ~elapsed_ms:1000 ~delay_ms:0
          Motion.Animated)
     = List.hd frames
  && Motion.loading_glyph ~elapsed_ms:50 ~delay_ms:200
       Motion.Animated
     = ("", Some 150)
  && Motion.loading_glyph ~elapsed_ms:5000 ~delay_ms:0
       Motion.Reduced
     = (Motion.reduced_loading_glyph, None)

(* Option 3 on the five-option exec overlay is the
   session decision (cross-turn cache key); a different
   command still asks because the decision carries no
   blanket approval.  The PTY harness probe exercises the
   cache across turns end to end. *)
let journey_option3_session_pin =
  let module A = Codex_approval in
  match
    A.handle_key (five_option_approval ())
      (Codex_key.plain (Codex_key.Char '3'))
  with
  | A.Decided (_, A.Command A.Accept_for_session, next) ->
      not (A.is_active next)
  | _ -> false
