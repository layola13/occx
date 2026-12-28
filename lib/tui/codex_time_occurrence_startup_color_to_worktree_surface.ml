(* Time occurrence semantics surface: fourth and
   final embodied chunk of the census opened round
   eighty-three, kept as its own sequence and not
   spliced onto the closed inline-test, attribute,
   key-code, AppEvent, render-style, widget-layout or
   buffer-text curves.  Definition: every textual
   occurrence matching regex
   (?<![A-Za-z0-9_])(Duration|Instant|SystemTime)::
   ([A-Za-z_]+) in .rs files under upstream
   codex-rs/tui (src + tests) at 52baeae, ordered by
   path components, then line, then column.
   Denominator 2,160 occurrences in 426 files across
   13 kind::head pairs (Duration 1,311, Instant 838,
   SystemTime 11).  Exclusions, by definition: all
   heads of the closed sequences above, method-chain
   time arithmetic without a named head (elapsed(),
   checked_add, saturating_sub and friends), chrono /
   time-crate types (DateTime, NaiveDate and friends),
   and values built without a named Duration/Instant/
   SystemTime head; textual matches inside comments or
   strings, qualified paths such as
   std::time::Duration::from_secs, chrono Duration
   heads (days/hours/minutes/seconds/weeks) and
   same-named local types count as occurrences because
   the caliber is textual.  Head names are the regex
   capture, so from_secs_f64 records as from_secs_f.
   This chunk embodies occurrences 2,101..2,160
   (tests/suite/startup_color_replay_tests.rs:191
   Duration::from_millis ..
   tests/suite/worktree_stack.rs:271
   Duration::from_millis; Duration 33, Instant 27;
   Duration::from_millis 28, Instant::now 27,
   Duration::from_secs 5) across 7 files, each entry
   carrying source, line, kind, head and trimmed
   source line, with the head ledger in
   codex_time_occurrence_census_registry.  Embodied
   2,160, residual 0 of 2,160; sequence closed.  No
   cross-track sums; this ledger counts time branch
   occurrences only and says nothing about
   correctness, which the differential re-scan
   verifies.  ococ overlap registered only; no
   replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("tests/suite/startup_color_replay_tests.rs", 191, "Duration", "from_millis", "while query_seen.elapsed() < Duration::from_millis(/*millis*/ 500) {");
  ("tests/suite/startup_color_replay_tests.rs", 192, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_color_replay_tests.rs", 197, "Duration", "from_millis", "query_seen.elapsed() < Duration::from_millis(/*millis*/ 1500),");
  ("tests/suite/startup_color_replay_tests.rs", 203, "Duration", "from_millis", "while query_seen.elapsed() < Duration::from_millis(/*millis*/ 40) {");
  ("tests/suite/startup_color_replay_tests.rs", 204, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_color_replay_tests.rs", 211, "Instant", "now", "let prefix_seen = Instant::now();");
  ("tests/suite/startup_color_replay_tests.rs", 212, "Duration", "from_millis", "while prefix_seen.elapsed() < Duration::from_millis(/*millis*/ 80) {");
  ("tests/suite/startup_color_replay_tests.rs", 214, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_color_replay_tests.rs", 220, "Instant", "now", "let marker_deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/startup_color_replay_tests.rs", 222, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_color_replay_tests.rs", 234, "Instant", "now", "Instant::now() < marker_deadline,");
  ("tests/suite/startup_color_replay_tests.rs", 239, "Instant", "now", "let settle = Instant::now() + Duration::from_millis(/*millis*/ 150);");
  ("tests/suite/startup_color_replay_tests.rs", 239, "Duration", "from_millis", "let settle = Instant::now() + Duration::from_millis(/*millis*/ 150);");
  ("tests/suite/startup_color_replay_tests.rs", 240, "Instant", "now", "while Instant::now() < settle {");
  ("tests/suite/startup_color_replay_tests.rs", 241, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 10))?;");
  ("tests/suite/startup_color_replay_tests.rs", 257, "Instant", "now", "let editor_deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/startup_color_replay_tests.rs", 260, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_color_replay_tests.rs", 262, "Instant", "now", "Instant::now() < editor_deadline,");
  ("tests/suite/startup_idle_escape_tests.rs", 43, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/startup_idle_escape_tests.rs", 46, "Instant", "now", "ensure!(Instant::now() < deadline, \"missing startup color query\");");
  ("tests/suite/startup_idle_escape_tests.rs", 47, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_idle_escape_tests.rs", 49, "Instant", "now", "let query_observed_at = Instant::now();");
  ("tests/suite/startup_idle_escape_tests.rs", 73, "Instant", "now", "ensure!(Instant::now() < deadline, \"missing live-palette mode query\");");
  ("tests/suite/startup_idle_escape_tests.rs", 74, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_idle_escape_tests.rs", 90, "Duration", "from_millis", "if query_age < Duration::from_millis(/*millis*/ 1200) {");
  ("tests/suite/startup_idle_escape_tests.rs", 105, "Duration", "from_millis", "query_observed_at.elapsed() < Duration::from_millis(/*millis*/ 1500),");
  ("tests/suite/startup_idle_escape_tests.rs", 116, "Duration", "from_millis", "let typing_deadline = query_observed_at + Duration::from_millis(/*millis*/ 1700);");
  ("tests/suite/startup_idle_escape_tests.rs", 118, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_idle_escape_tests.rs", 124, "Instant", "now", "Instant::now() < typing_deadline,");
  ("tests/suite/startup_idle_escape_tests.rs", 131, "Duration", "from_millis", "query_observed_at.elapsed() < Duration::from_millis(/*millis*/ 1700),");
  ("tests/suite/startup_idle_escape_tests.rs", 147, "Instant", "now", "let editor_deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/startup_idle_escape_tests.rs", 149, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_idle_escape_tests.rs", 151, "Instant", "now", "Instant::now() < editor_deadline,");
  ("tests/suite/startup_idle_escape_tests.rs", 165, "Instant", "now", "let idle_deadline = Instant::now() + Duration::from_millis(/*millis*/ 250);");
  ("tests/suite/startup_idle_escape_tests.rs", 165, "Duration", "from_millis", "let idle_deadline = Instant::now() + Duration::from_millis(/*millis*/ 250);");
  ("tests/suite/startup_idle_escape_tests.rs", 177, "Instant", "now", "Instant::now() < idle_deadline,");
  ("tests/suite/startup_idle_escape_tests.rs", 181, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_idle_escape_tests.rs", 183, "Instant", "now", "let idle_since = Instant::now();");
  ("tests/suite/startup_idle_escape_tests.rs", 184, "Duration", "from_millis", "while idle_since.elapsed() < Duration::from_millis(/*millis*/ 80) {");
  ("tests/suite/startup_idle_escape_tests.rs", 186, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 5))?;");
  ("tests/suite/startup_idle_escape_tests.rs", 189, "Instant", "now", "Instant::now() < idle_deadline,");
  ("tests/suite/statusline_provider.rs", 132, "Instant", "now", "let changed_at = Instant::now();");
  ("tests/suite/statusline_provider.rs", 137, "Duration", "from_secs", "changed_at.elapsed() < Duration::from_secs(/*secs*/ 15),");
  ("tests/suite/thread_title.rs", 76, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/thread_title.rs", 76, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/thread_title.rs", 78, "Instant", "now", "anyhow::ensure!(Instant::now() < deadline, \"installation prompt stayed open\");");
  ("tests/suite/thread_title.rs", 80, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/tui_mode_picker_tests.rs", 23, "Instant", "now", "let deadline = Instant::now() + STARTUP_TIMEOUT;");
  ("tests/suite/tui_mode_picker_tests.rs", 25, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/tui_mode_picker_tests.rs", 35, "Instant", "now", "Instant::now() < deadline,");
  ("tests/suite/unix_daemon.rs", 21, "Duration", "from_secs", "tokio::time::timeout(Duration::from_secs(30), async {");
  ("tests/suite/unix_daemon.rs", 30, "Duration", "from_millis", "tokio::time::sleep(Duration::from_millis(20)).await;");
  ("tests/suite/worktree_stack.rs", 179, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/worktree_stack.rs", 179, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/worktree_stack.rs", 200, "Instant", "now", "Instant::now() < deadline,");
  ("tests/suite/worktree_stack.rs", 218, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
  ("tests/suite/worktree_stack.rs", 269, "Instant", "now", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/worktree_stack.rs", 269, "Duration", "from_secs", "let deadline = Instant::now() + Duration::from_secs(/*secs*/ 30);");
  ("tests/suite/worktree_stack.rs", 270, "Instant", "now", "while Instant::now() < deadline {");
  ("tests/suite/worktree_stack.rs", 271, "Duration", "from_millis", "terminal.read_output(Duration::from_millis(/*millis*/ 50))?;");
]

let count_kind kind =
  List.fold_left
    (fun acc (_, _, k, _, _) ->
      if k = kind then acc + 1 else acc)
    0 embodied_entries

let count_head kind head =
  List.fold_left
    (fun acc (_, _, k, h, _) ->
      if k = kind && h = head then acc + 1 else acc)
    0 embodied_entries

let distinct_files =
  List.fold_left
    (fun acc (path, _, _, _, _) ->
      if List.mem path acc then acc else path :: acc)
    [] embodied_entries

(* Negative probes for the round eighty-six
   production fixes.  Upstream
   app_server_session/side_chat_history.rs line 118:
   first_line maps str::trim (Rust Unicode
   White_Space); the replica
   Codex_side_thread_surface.first_line_trimmed used
   OCaml String.trim (ASCII only), so NBSP /
   ideographic-space padding survived in the side-chat
   prompt preview.  Upstream
   terminal_capabilities/tmux.rs lines 31 and
   146-147: MouseCapture::parse matches mouse.trim()
   and extended_keys_format is format.trim() gated on
   non-empty (same Unicode trim); the replica
   Codex_macos_replay_tmux_gap_frame_painting_surface
   used String.trim for both, so a Unicode-padded
   mouse value parsed as None (defaulting Enabled)
   and a Unicode-whitespace-only format survived as
   Some instead of None.  All now use
   Codex_markdown_table_render.trim_whitespace. *)
let unicode_trim_fixes_pin =
  let nbsp = "\xc2\xa0" and ideo = "\xe3\x80\x80" in
  let module S = Codex_side_thread_surface in
  S.first_line_trimmed (nbsp ^ "hi" ^ ideo ^ "\nrest")
  = Some "hi"
  && S.first_line_trimmed (nbsp ^ ideo) = Some ""
  && S.first_line_trimmed " hi " = Some "hi"
  &&
  let module M =
    Codex_macos_replay_tmux_gap_frame_painting_surface
  in
  M.mouse_capture_parse (nbsp ^ "off" ^ ideo)
  = Some "Disabled"
  && M.mouse_capture_parse (ideo ^ "1") = Some "Enabled"
  && M.mouse_capture_parse " off " = Some "Disabled"
  && M.mouse_capture_parse (nbsp ^ "2") = None
  && (M.read_options_parse
        (nbsp ^ ideo ^ "\t0\tall\txterm-ghostty\tT\tRGB"))
       .M.to_extended_keys_format
     = None
  && (M.read_options_parse
        (nbsp ^ "csi-u" ^ ideo
         ^ "\t1\tall\txterm-ghostty\tT\tRGB"))
       .M.to_extended_keys_format
     = Some "csi-u"

let time_startup_color_worktree_pin =
  List.length embodied_entries = 60
  && count_kind "Duration" = 33
  && count_kind "Instant" = 27
  && count_kind "SystemTime" = 0
  && List.length distinct_files = 7
  && count_head "Duration" "from_millis" = 28
  && count_head "Instant" "now" = 27
  && count_head "Duration" "from_secs" = 5
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path
          = "tests/suite/startup_color_replay_tests.rs"
          && line = 191 && kind = "Duration"
          && head = "from_millis"
      | [] -> false)
  && (match List.nth embodied_entries 59 with
      | path, line, kind, head, _ ->
          path = "tests/suite/worktree_stack.rs"
          && line = 271 && kind = "Duration"
          && head = "from_millis"
      | exception _ -> false)
  && unicode_trim_fixes_pin
