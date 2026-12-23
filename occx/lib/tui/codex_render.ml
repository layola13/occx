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
   STUB: everything below is interface only. *)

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

(* STUB: paint frame to terminal (inline viewport, cursor
   placement, styles) — upstream tui.rs/custom_terminal.rs,
   ococ lib/mini.ml + lib/tui_notty.ml. *)
let paint _frame = ()

(* STUB: markdown rendering for agent cells — upstream
   markdown_render.rs, ococ lib/tui_message.ml kernel. *)
let render_markdown text = String.split_on_char '\n' text

(* STUB: diff rendering for patch cells / /diff — upstream
   diff_render.rs, ococ lib/tui_message.ml + tui_feature.ml. *)
let render_diff text = String.split_on_char '\n' text
