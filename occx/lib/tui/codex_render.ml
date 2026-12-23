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
  (* oracle paste frame: 77 cols of text at width 80
     (prompt 2 + text 77 + 1 right margin) *)
  let inner = max 1 (width - 3) in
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

(* ---- full-screen frame (alternate screen) ----
   Oracle byte/frame evidence (differential scan entries
   1/13/14/47): the alpha TUI paints a full-screen frame
   in the alternate screen (1049), not an inline viewport:
   session header at the top, transcript below it, and a
   bottom block of [popup/overlay rows, composer, blank,
   status line, hint line] anchored to the last rows.
   [screen_lines] builds exactly [height] plain lines plus
   the cursor position; styling is layered by the loop's
   paint step. [bottom_override] replaces the whole bottom
   block (picker / onboarding / approval surfaces). *)

type screen = {
  screen_lines : string list;
  screen_cursor_row : int; (* 0-based *)
  screen_cursor_col : int; (* display columns *)
}

let take_last n lines =
  let len = List.length lines in
  if len <= n then lines
  else List.filteri (fun i _ -> i >= len - n) lines

let pad_to_height height lines =
  let len = List.length lines in
  if len >= height then take_last height lines
  else lines @ List.init (height - len) (fun _ -> "")

(* Composer display text: shell mode shows the draft as-is
   ("! echo hi", no prompt glyph); slash-command entry
   shows "/ query" with the popup query separated
   (oracle slash frames); otherwise the "› " prompt. *)
let composer_screen_block ~width (composer : Codex_composer.t) =
  let text = Codex_composer.text composer in
  if text = "" then
    ([ prompt_prefix ^ composer.placeholder_text ], 0, 2)
  else if composer.shell_mode then
    (* oracle shell frame: "! echo hi" (space after bang)
       even when typed "!echo" *)
    let shown =
      if String.length text > 1 && text.[1] <> ' ' then
        "! " ^ String.sub text 1 (String.length text - 1)
      else text
    in
    ([ shown ], 0, Codex_text.display_width shown)
  else if
    String.length text > 0 && text.[0] = '/'
    && not (String.contains text '\n')
  then
    (* slash entry display "/ query" with or without the
       popup open (oracle /status typed, Tab-completed
       "/ model" frames) *)
    let rest =
      String.trim (String.sub text 1 (String.length text - 1))
    in
    let shown = if rest = "" then "/" else "/ " ^ rest in
    ([ shown ], 0, Codex_text.display_width shown)
  else composer_block ~width composer

let hint_line_of_app ~width (app : Codex_app.t) =
  let chat = app.chat in
  let right_align label =
    let pad = max 0 (width - 2 - Codex_text.display_width label) in
    String.make pad ' ' ^ label
  in
  if chat.quit_armed then "  ctrl-c again to quit"
  else if chat.esc_armed then "  esc again to edit previous message"
  else if chat.footer_mode = Codex_status.Shortcut_overlay then
    "  ? / esc close"
  else if chat.composer.shell_mode then right_align "Shell mode"
  else if Codex_chatwidget.is_task_running chat then
    "  esc to interrupt"
  else if Codex_composer.is_empty chat.composer then
    "  ? for shortcuts"
  else ""

let status_screen_line ~model_label ~cwd_display (app : Codex_app.t) =
  let parts =
    List.filter
      (fun s -> s <> "")
      [ model_label; cwd_display;
        (match app.chat.thread_name with Some n -> n | None -> "") ]
  in
  "  " ^ String.concat " \xc2\xb7 " parts

let mention_panel_lines ~width (composer : Codex_composer.t) =
  match composer.popup with
  | Some { popup_kind = Codex_mentions.File_popup; popup_query; popup_entries; popup_selected; _ } ->
      let skills =
        if popup_entries <> [] then popup_entries
        else
          [ ("Image Gen", Some "Generate or edit images for websites, games, and more");
            ("OpenAI Docs", Some "OpenAI and Codex docs for models, skills, tasks, and more");
            ("Review Agent", Some "Find actionable bugs in code changes");
            ("Skill Creator", Some "Create or update a skill");
            ("Skill Installer", Some "Install curated skills from openai/skills or other repositories") ]
          |> List.filter (fun (name, _) ->
                 popup_query = ""
                 || Codex_picker.fuzzy_score popup_query name <> None)
      in
      let rows =
        skills
        |> List.mapi (fun i (name, desc) ->
               let marker =
                 if i = popup_selected then "\xe2\x80\xba " else "  "
               in
               Codex_text.truncate_to_width
                 (match desc with
                  | Some d ->
                      marker ^ Codex_text.pad_to_width name 18
                      ^ Codex_text.pad_to_width
                          (Codex_text.truncate_to_width d 51) 51
                      ^ "  Skill"
                  | None -> marker ^ name)
                 width)
      in
      [ "  Mentions";
        "  Files, directories, plugins, skills and tasks";
        "";
        "   All Results   Filesystem Only   Plugins";
        "";
        (if popup_query = "" then "  Type to search mentions"
         else "  " ^ popup_query);
        "" ]
      @ rows
      @ [ ""; ""; "";
          "  enter/tab insert \xc2\xb7 esc close \xc2\xb7 \xe2\x86\x91/\xe2\x86\x93 select \xc2\xb7 \xe2\x86\x90/\xe2\x86\x92 filter" ]
  | _ -> []

let bottom_block_lines ~width ~model_label ~cwd_display
    ?bottom_override ?(vim_label = "") (app : Codex_app.t) =
  match bottom_override with
  | Some lines -> (lines, List.length lines - 1, 0)
  | None ->
      let chat = app.chat in
      if Codex_approval.is_active chat.approval then
        let lines =
          Codex_approval_render.render_lines ~width chat.approval
        in
        (lines, List.length lines - 1, 0)
      else
        let composer_lines, crow, ccol =
          let lines, r, c = composer_screen_block ~width chat.composer in
          (List.map (fun l -> Codex_text.clip_to_width l width) lines, r, c)
        in
        let popup_lines =
          match chat.composer.popup with
          | Some { popup_kind = Codex_mentions.File_popup; _ } -> []
          | _ -> Codex_composer.popup_lines ~width chat.composer
        in
        let shortcut_lines =
          if chat.footer_mode = Codex_status.Shortcut_overlay then
            Codex_status.shortcut_overlay_lines ~width
          else []
        in
        let mention_lines = mention_panel_lines ~width chat.composer in
        let above =
          shortcut_lines
          @ (if mention_lines <> [] then mention_lines @ [ "" ]
             else if popup_lines = [] then []
             else popup_lines @ [ "" ])
        in
        let status_line =
          if chat.footer_mode = Codex_status.Shortcut_overlay then ""
          else if width < 40 && Codex_composer.is_empty chat.composer
             && popup_lines = []
          then "" (* oracle 20-col startup: status dropped *)
          else status_screen_line ~model_label ~cwd_display app
        in
        let status_line =
          if vim_label <> "" && status_line <> "" then
            let pad =
              max 1
                (width - Codex_text.display_width status_line
                 - Codex_text.display_width vim_label)
            in
            status_line ^ String.make pad ' ' ^ vim_label
          else status_line
        in
        let lines =
          above @ composer_lines
          @ [ ""; status_line; hint_line_of_app ~width app ]
        in
        (lines, List.length above + crow, ccol)

let transcript_screen_lines ~width ~version ~cwd_display
    (app : Codex_app.t) =
  let header =
    [ ""; "  >_ OpenAI Codex (v" ^ version ^ ")";
      "     "
      ^ Codex_text.center_truncate_path cwd_display (max 1 (width - 5));
      "" ]
  in
  let cells =
    app.chat.transcript.committed
    |> List.concat_map (fun cell ->
           Codex_history_render.render_plain ~width cell @ [ "" ])
  in
  let streaming =
    match app.chat.transcript.streaming with
    | None -> []
    | Some cell -> Codex_history_render.render_plain ~width cell
  in
  header @ cells @ streaming

let screen_of_app ~width ~height ~version ~cwd_display ~model_label
    ?bottom_override ?vim_label (app : Codex_app.t) =
  let width = max 10 width and height = max 5 height in
  let bottom, cursor_in_bottom, cursor_col =
    bottom_block_lines ~width ~model_label ~cwd_display
      ?bottom_override ?vim_label app
  in
  let bottom = take_last (height - 1) bottom in
  let avail = max 0 (height - List.length bottom) in
  let transcript =
    if app.overlay = Codex_app.Transcript then
      (* transcript overlay: full history, no header card *)
      app.chat.transcript.committed
      |> List.concat_map (fun cell ->
             Codex_history_render.render_plain ~width cell @ [ "" ])
    else transcript_screen_lines ~width ~version ~cwd_display app
  in
  let transcript =
    transcript
    |> List.map (fun l -> Codex_text.truncate_to_width l width)
    |> take_last avail
  in
  let lines =
    pad_to_height height
      (transcript
       @ List.init (avail - List.length transcript) (fun _ -> "")
       @ List.map
           (fun l -> Codex_text.truncate_to_width l width)
           bottom)
  in
  {
    screen_lines = lines;
    screen_cursor_row = avail + cursor_in_bottom;
    screen_cursor_col = min cursor_col (width - 1);
  }

(* Paint one full-screen frame: sync-output bracket, hide
   cursor, home, clear+write each row, position cursor,
   show cursor. Matches the oracle frame byte class
   (2026 sync, 25l/25h, absolute rows). *)
let paint_screen screen =
  let buf = Buffer.create 4096 in
  Buffer.add_string buf Codex_terminal.sync_output_begin;
  Buffer.add_string buf Codex_terminal.hide_cursor;
  Buffer.add_string buf "\x1b[H";
  List.iteri
    (fun i line ->
      Buffer.add_string buf "\x1b[2K";
      Buffer.add_string buf line;
      if i < List.length screen.screen_lines - 1 then
        Buffer.add_string buf "\r\n")
    screen.screen_lines;
  Buffer.add_string buf
    (Printf.sprintf "\x1b[%d;%dH" (screen.screen_cursor_row + 1)
       (screen.screen_cursor_col + 1));
  Buffer.add_string buf Codex_terminal.show_cursor;
  Buffer.add_string buf Codex_terminal.sync_output_end;
  Buffer.contents buf
