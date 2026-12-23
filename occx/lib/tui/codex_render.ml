(* Frame rendering: width-aware plain-line frame + ANSI
   paint. Upstream: codex-rs/tui/src/tui.rs (inline
   viewport), custom_terminal.rs, insert_history.rs
   (scrollback insertion), bottom_pane/mod.rs (footer /
   composer layout), chatwidget/rendering.rs,
   transcript_reflow.rs (resize rewrap).
   ococ reuse (wiring targets, no dune dep yet, CONTRACT
   §6): lib/mini.ml split-footer scrollback+footer model,
   lib/mini_live.ml / mini_service.ml live loop,
   lib/tui_notty.ml vendored notty image/terminal,
   lib/tui_message.ml markdown/diff kernel,
   lib/tui_dialog.ml picker/overlay selection,
   lib/permission.ml hybrid approval interaction.
   Depth pass: composer wraps at terminal width with the
   "› " prompt / two-space continuation, popup rows render
   between composer and footer (bottom_pane layout),
   approval overlay replaces the composer block, history
   search footer, narrow-width truncation of every line,
   cursor row/col from the textarea visual position, and
   transcript reflow on resize (rewrap committed cells). *)

(* A frame is plain lines: committed cells are append-only
   scrollback, the viewport block (streaming + composer /
   overlay + popup + footer) repaints in place. *)
type frame = {
  scrollback_lines : string list;
  streaming_lines : string list;
  composer_lines : string list;
  popup_lines : string list;
  footer_line : string;
  cursor_row : int; (* within viewport lines *)
  cursor_col : int; (* display columns *)
}

let prompt_prefix = "\xe2\x80\xba " (* › *)
let continuation_prefix = "  "

(* Session header card (history_cell/session.rs):
   "  >_ OpenAI Codex (vX)" / "     <cwd>", blank line. *)
let header_lines ~version ~cwd =
  [ "  >_ OpenAI Codex (v" ^ version ^ ")"; "     " ^ cwd; "" ]

(* Composer block: prompt + wrapped draft; empty draft
   shows the placeholder (dim upstream, plain here). *)
let composer_block ~width (composer : Codex_composer.t) =
  let inner = max 1 (width - 2) in
  let text = Codex_composer.text composer in
  if text = "" then ([ prompt_prefix ^ composer.placeholder_text ], 0, 2)
  else
    let visual = Codex_textarea.visual_lines composer.editor ~width:inner in
    let lines =
      List.mapi
        (fun i (_, line) ->
          (if i = 0 then prompt_prefix else continuation_prefix) ^ line)
        visual
    in
    let row, col =
      Codex_textarea.cursor_visual composer.editor ~width:inner
    in
    (lines, row, col + 2)

let footer_line_of_app (app : Codex_app.t) =
  let chat = app.chat in
  match Codex_composer.history_search_footer chat.composer with
  | Some line -> line
  | None ->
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

let frame_of_app ?width (app : Codex_app.t) =
  let width =
    match width with Some w -> max 10 w | None -> app.terminal_width
  in
  let chat = app.chat in
  let trunc = List.map (fun l -> Codex_text.truncate_to_width l width) in
  let scrollback_lines =
    chat.transcript.committed
    |> List.concat_map (Codex_history_render.render_plain ~width)
    |> trunc
  in
  let streaming_lines =
    (match chat.transcript.streaming with
     | None -> []
     | Some cell -> Codex_history_render.render_plain ~width cell)
    |> trunc
  in
  let composer_lines, cursor_row, cursor_col =
    if Codex_approval.is_active chat.approval then
      (Codex_approval_render.render_lines chat.approval |> trunc, 0, 0)
    else
      let lines, row, col = composer_block ~width chat.composer in
      (trunc lines, row, col)
  in
  let popup_lines =
    if Codex_approval.is_active chat.approval then []
    else Codex_composer.popup_lines ~width chat.composer
  in
  let footer_line =
    Codex_text.truncate_to_width (footer_line_of_app app) width
  in
  {
    scrollback_lines;
    streaming_lines;
    composer_lines;
    popup_lines;
    footer_line;
    cursor_row = List.length streaming_lines + cursor_row;
    cursor_col = min cursor_col (width - 1);
  }

let viewport_lines frame =
  frame.streaming_lines @ frame.composer_lines @ frame.popup_lines
  @ [ ""; frame.footer_line ]

(* Paint frame to an ANSI string (inline viewport diff via
   Codex_terminal.paint; tty write is Codex_terminal's IO
   layer). Scrollback lines are insert-history, the rest
   the viewport. *)
let paint ?(prev_viewport_height = 0) frame =
  Codex_terminal.paint ~prev_viewport_height
    {
      Codex_terminal.insert_lines = frame.scrollback_lines;
      viewport_lines = viewport_lines frame;
      cursor_row = frame.cursor_row;
      cursor_col = frame.cursor_col;
    }

(* Resize reflow (transcript_reflow.rs): committed cells
   rewrap at the new width; caller re-inserts them into
   scrollback after clearing. *)
let reflow_scrollback ~width (app : Codex_app.t) =
  app.chat.transcript.committed
  |> List.concat_map (Codex_history_render.render_plain ~width)
  |> List.map (fun l -> Codex_text.truncate_to_width l width)

let render_markdown ?width text = Codex_markdown.render_plain ?width text
let render_diff text = Codex_diff.render_plain text
