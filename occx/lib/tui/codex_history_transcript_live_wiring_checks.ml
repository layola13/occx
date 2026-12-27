(* History-cell / transcript-view live paint wiring
   (occx close round C, wiring debt repayment).
   The six pinned history/transcript state clusters below
   were pin-only (live-wired 0) at d4c11a43.  This round
   connects one main-path representative transition per
   cluster through the true live entry (Codex_app dispatch
   / Codex_render.screen_of_app + paint_screen, the same
   path the interactive session paints with):

   - history_cell_main_render_state (87 pins):
     /raw cell presentation delegates to cell_lines_for_mode
     + raw_lines_from_source in codex_render.
   - history_markdown_transcript_render_state (85 pins):
     sanitize_history_text gates every history-cell text
     field in codex_history_render; safe_destination gates
     OSC 8 emission in codex_style.render_span_ansi.
   - history_transcript_adjacent_state (85 pins):
     ctrl-t reasoning presentation delegates to
     reasoning_transcript_lines; /raw user lines delegate
     to user_raw_lines.
   - history_transcript_aux_state (86 pins):
     worked-for separator delegates to completion_label
     in codex_session_state.worked_line.
   - transcript_render_tree_streaming_state (85 pins):
     plain history-cell wrapping delegates to wrap_text
     in codex_history_render.wrap_plain.
   - transcript_select_reflow_state (76 pins):
     resize reflow scheduling delegates to note_width /
     reflow_needed_for_width / mark_reflowed_width in
     Codex_app.handle_resize.

   Pin/live dual count, honest: 504 pins across the six
   clusters, 6 representative live transitions connected
   and verified below (one per cluster).  The remaining
   498 pins are NOT individually live-verified; they stay
   registered wiring debt, not fake-connected.  Copied
   assertions in the cluster checks modules are unchanged. *)

let contains hay needle =
  let n = String.length hay and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub hay i m = needle || go (i + 1))
  in
  m = 0 || go 0

let app_with cells =
  let app = Codex_app.create ~width:80 ~height:24 in
  let transcript =
    List.fold_left Codex_history_cell.commit
      Codex_history_cell.empty_transcript cells
  in
  { app with
    chat = { app.chat with transcript } }

let screen ?(raw_mode = false) app =
  Codex_render.screen_of_app ~width:80 ~height:24
    ~version:"0.164.0-alpha.9" ~cwd_display:"~/work"
    ~model_label:"gpt-mock default" ~raw_mode app

let screen_text ?raw_mode app =
  String.concat "\n" (screen ?raw_mode app).screen_lines

let checks : (string * bool) list =
  [
    (* markdown/transcript render cluster: untrusted
       control bytes in a committed agent cell never reach
       the painted frame; printable payload survives. *)
    ( "live_sanitize_history_text_paint",
      let app =
        app_with
          [ Codex_history_cell.Agent_message
              { text = "evil\x1b[2J\x07payload" } ]
      in
      let painted = Codex_render.paint_screen (screen app) in
      contains painted "evil[2Jpayload"
      && not (contains painted "evil\x1b")
      && not (contains painted "\x07") );
    (* markdown/transcript render cluster, OSC 8 arm: a
       destination carrying controls is dropped to plain
       text by the live span painter; a clean destination
       still links. *)
    ( "live_safe_destination_osc8_paint",
      let bad =
        Codex_style.render_span_ansi
          (Codex_style.span ~link:"https://e.example/\x1b]8;;x"
             "label")
      in
      let good =
        Codex_style.render_span_ansi
          (Codex_style.span ~link:"https://e.example" "label")
      in
      bad = "label" && contains good "\x1b]8;;https://e.example" );
    (* history-cell main render cluster: /raw shows the
       agent source verbatim (markdown syntax kept, no
       bullet prefix) through screen_of_app raw_mode. *)
    ( "live_raw_source_lines_screen",
      let app =
        app_with
          [ Codex_history_cell.Agent_message
              { text = "**bold** source" } ]
      in
      let raw = screen_text ~raw_mode:true app in
      let rich = screen_text app in
      contains raw "**bold** source"
      && not (contains rich "**bold**") );
    (* adjacent cluster: ctrl-t transcript overlay resolves
       the reasoning header part via
       reasoning_transcript_lines (body shown, header and
       markdown markers gone). *)
    ( "live_reasoning_transcript_overlay",
      let app =
        { (app_with
             [ Codex_history_cell.Reasoning
                 { summary = "**Planning**\n\nchecking the wiring" } ])
          with
          overlay = Codex_app.Transcript }
      in
      let text = screen_text app in
      contains text "checking the wiring"
      && not (contains text "Planning") );
    (* aux cluster: worked-for separator wording comes
       from completion_label/duration_label (65s = 1m 5s,
       not the old flat 65s). *)
    ( "live_worked_completion_label",
      contains
        (Codex_interactive_session.worked_line 65.0)
        "  Worked for 1m 5s \xe2\x80\xa2 "
      && contains
           (Codex_interactive_session.worked_line 0.1)
           "  Worked for <1s \xe2\x80\xa2 " );
    (* render-tree streaming cluster: a long plain notice
       wraps through wrap_text with the continuation
       gutter and no row exceeds the terminal width. *)
    ( "live_wrap_text_notice_screen",
      let long =
        String.concat " "
          (List.init 30 (fun _ -> "wiring"))
      in
      let app =
        app_with [ Codex_history_cell.Notice { text = long } ]
      in
      let lines = (screen app).screen_lines in
      List.exists
        (fun l ->
          String.length l > 2
          && String.sub l 0 2 = "  "
          && contains l "wiring")
        lines
      && List.for_all
           (fun l -> Codex_text.display_width l <= 80)
           lines );
    (* select/reflow cluster: resize dispatch schedules a
       reflow for a new width once; repeating the same
       size is a no-op and returning to the reflowed width
       does not schedule a duplicate width reflow beyond
       the height repaint arm. *)
    ( "live_resize_reflow_scheduling",
      let app = Codex_app.create ~width:80 ~height:24 in
      let app, fx1 =
        Codex_app.handle_resize app ~width:100 ~height:24
      in
      let app, fx2 =
        Codex_app.handle_resize app ~width:100 ~height:24
      in
      let _app, fx3 =
        Codex_app.handle_resize app ~width:80 ~height:24
      in
      fx1 = [ Codex_app.Reflow 100 ] && fx2 = []
      && fx3 = [ Codex_app.Reflow 80 ] );
  ]

let all_pins = List.for_all snd checks
let pin_count = 504
let live_transition_count = 6
let wiring_debt_remaining = pin_count - live_transition_count
