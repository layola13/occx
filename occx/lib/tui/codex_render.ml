(* Rendering interface + stubs. No terminal IO in this
   first pass: state machines above produce plain lines;
   the wiring layer will paint them.
   Upstream: codex-rs/tui/src/tui.rs (inline viewport),
   custom_terminal.rs, insert_history.rs (scrollback
   insertion), bottom_pane/mod.rs (footer/composer layout),
   markdown_render.rs, diff_render.rs.
   ococ reuse (wiring targets, no dune dep yet):
   - lib/mini.ml: split-footer scrollback+footer model
   - lib/mini_live.ml / mini_service.ml: live loop
   - lib/tui_notty.ml: vendored notty image/terminal
   - lib/tui_message.ml: markdown/diff kernel
   - lib/tui_dialog.ml: picker/overlay selection
   Frame paint via Codex_terminal.paint; markdown/diff via
   Codex_markdown/Codex_diff (second pass). *)

(* A frame is plain lines for now: committed cells are
   append-only scrollback, the footer block repaints. *)
type frame = {
  scrollback_lines : string list;
  streaming_lines : string list;
  composer_lines : string list;
  footer_line : string;
}

let frame_of_app (app : Codex_app.t) =
  let chat = app.chat in
  let scrollback_lines =
    List.concat_map Codex_history_cell.plain_lines
      chat.transcript.committed
  in
  let streaming_lines =
    match chat.transcript.streaming with
    | None -> []
    | Some cell -> Codex_history_cell.plain_lines cell
  in
  let composer_text = Codex_composer.text chat.composer in
  let composer_lines =
    if composer_text = "" then
      [ "\xe2\x80\xba " ^ chat.composer.placeholder_text ]
    else
      Codex_history_cell.prefix_lines "\xe2\x80\xba " composer_text
  in
  let footer_line =
    Codex_status.render_footer_line
      {
        mode = chat.footer_mode;
        supports_modifier_key_reporting = app.enhanced_keys_supported;
        esc_backtrack_hint = chat.esc_armed;
        is_task_running = Codex_chatwidget.is_task_running chat;
        queue_submissions = Codex_chatwidget.is_task_running chat;
        collaboration_modes_enabled = true;
        quit_shortcut_key = "ctrl-c";
        status_line_value =
          Some
            (Codex_status.render_status_line chat.status_line_items
               [
                 ( "model-with-reasoning",
                   match chat.model with Some m -> m | None -> "" );
                 ( "thread-name",
                   match chat.thread_name with
                   | Some n -> n
                   | None -> "" );
               ]);
        status_line_enabled = true;
        active_agent_label = None;
      }
  in
  { scrollback_lines; streaming_lines; composer_lines; footer_line }

(* Paint frame to an ANSI string (inline viewport diff via
   Codex_terminal.paint; tty write is wiring, ococ
   lib/mini.ml + lib/tui_notty.ml). Scrollback lines are
   insert-history, streaming+composer+footer the viewport. *)
let paint ?(prev_viewport_height = 0) frame =
  Codex_terminal.paint ~prev_viewport_height
    { Codex_terminal.insert_lines = frame.scrollback_lines;
      viewport_lines =
        frame.streaming_lines @ frame.composer_lines
        @ [ frame.footer_line ];
      cursor_row =
        List.length frame.streaming_lines
        + List.length frame.composer_lines - 1;
      cursor_col = 2 }

(* Markdown rendering for agent cells — Codex_markdown
   (markdown_render.rs surface). *)
let render_markdown ?width text = Codex_markdown.render_plain ?width text

(* Diff rendering for patch cells / /diff — Codex_diff
   (diff_render.rs surface). *)
let render_diff text = Codex_diff.render_plain text
