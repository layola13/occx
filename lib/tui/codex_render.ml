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
                 (List.map
                    (fun item ->
                      ( item,
                        Codex_keymap_statusline_config_wiring
                        .status_item_value
                          ~model_label:
                            (match chat.model with
                             | Some m -> m
                             | None -> "")
                          ~cwd_display:"" chat item ))
                    chat.status_line_items));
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
   the cursor position; [screen_styled_lines] is the same
   frame with SGR styling (fix round three: oracle esc
   frames -- header accent/bold/dim, dim cwd, bold prompt
   + dim placeholder, reverse+bold popup selection, dim
   popup descriptions, theme status colors, bold hint
   keys). [bottom_override] replaces the whole bottom
   block (picker / onboarding / approval surfaces). *)

type screen = {
  screen_lines : string list;
  screen_styled_lines : string list;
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

(* ---- SGR styling helpers (Codex_style spans -> ANSI) ---- *)

open Codex_style

let dim_style = dim default_style
let bold_style = bold default_style
let accent_style = fg (Indexed (rgb_to_indexed ui_accent)) default_style
let selected_style = add Reversed bold_style
(* statusline theme colors observed in oracle esc frames
   (coldark-dark harness theme): model 74, path 150 *)
let status_model_style = fg (Indexed 74) default_style
let status_path_style = fg (Indexed 150) default_style

(* warning hint segments (oracle esc frame): sign plain,
   count amber 179, f2 bold *)
let warning_label_spans label =
  match String.split_on_char ' ' label with
  | warn :: count :: rest ->
      let count_text =
        match rest with
        | "warning" :: _ -> count ^ " warning"
        | "warnings" :: _ -> count ^ " warnings"
        | _ -> count
      in
      let tail =
        String.sub label
          (String.length warn + 1 + String.length count_text)
          (String.length label - String.length warn - 1
           - String.length count_text)
      in
      let tail_spans =
        if tail = " \xc2\xb7 f2 to view" then
          [ span " \xc2\xb7 ";
            span ~style:bold_style "f2";
            span " to view" ]
        else if tail = " \xc2\xb7 f2" then
          [ span " \xc2\xb7 "; span ~style:bold_style "f2" ]
        else if tail = "" then []
        else [ span tail ]
      in
      span (warn ^ " ")
      :: span ~style:(fg (Indexed 179) default_style) count_text
      :: tail_spans
  | _ -> [ span label ]
let shell_style = bold (fg (Indexed 9) default_style)

let styled_of_spans spans = render_line_ansi spans
let plain_pair line = (line, line)
let spans_pair spans = (line_text spans, styled_of_spans spans)

(* Truncate a styled line to [width] columns with the same
   ellipsis rule as Codex_text.truncate_to_width. *)
let styled_truncate ~width spans =
  let plain = line_text spans in
  if Codex_text.display_width plain <= width then spans
  else
    let budget = max 0 (width - 1) in
    let rec go used acc = function
      | [] -> List.rev acc
      | (s : span) :: rest ->
          let cps = Codex_text.codepoints s.text in
          let rec take used acc_text = function
            | [] -> (used, String.concat "" (List.rev acc_text), [])
            | (cp, g) :: tl ->
                let cw = Codex_text.codepoint_width cp in
                if used + cw > budget then
                  (used, String.concat "" (List.rev acc_text), (cp, g) :: tl)
                else take (used + cw) (g :: acc_text) tl
          in
          let used', text', leftover = take used [] cps in
          if leftover = [] then
            go used' ({ s with text = text' } :: acc) rest
          else
            List.rev
              ({ s with text = text' ^ "\xe2\x80\xa6" } :: acc)
    in
    go 0 [] spans

(* Clip styled spans to [width] columns, no ellipsis
   (composer hard-clip at narrow widths). *)
let styled_clip ~width spans =
  let rec go used acc = function
    | [] -> List.rev acc
    | (s : span) :: rest ->
        let rec take used acc_text = function
          | [] -> (used, String.concat "" (List.rev acc_text), false)
          | (cp, g) :: tl ->
              let cw = Codex_text.codepoint_width cp in
              if used + cw > width then
                (used, String.concat "" (List.rev acc_text), true)
              else take (used + cw) (g :: acc_text) tl
        in
        let used', text', cut =
          take used [] (Codex_text.codepoints s.text)
        in
        if cut then List.rev ({ s with text = text' } :: acc)
        else go used' ({ s with text = text' } :: acc) rest
  in
  go 0 [] spans

let pair_truncate ~width (plain, styled_spans) =
  ( Codex_text.truncate_to_width plain width,
    styled_of_spans (styled_truncate ~width styled_spans) )

(* A (plain, spans) pair list is the styled frame currency;
   plain lines stay byte-identical to the pre-styling
   frame so text goldens do not move. *)
type styled_line = string * span list

let pair_of_spans spans : styled_line = (line_text spans, spans)
let pair_of_plain line : styled_line = (line, [ span line ])

(* Composer display text: shell mode shows the draft as-is
   ("! echo hi", no prompt glyph); slash-command entry
   shows "/ query" with the popup query separated
   (oracle slash frames); otherwise the "› " prompt. *)
let composer_screen_block ~width (composer : Codex_composer.t) =
  let text = Codex_composer.text composer in
  if text = "" then
    ([ prompt_prefix ^ composer.placeholder_text ], 0, 2)
  else if composer.shell_mode then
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
    let rest =
      String.trim (String.sub text 1 (String.length text - 1))
    in
    let shown = if rest = "" then "/" else "/ " ^ rest in
    ([ shown ], 0, Codex_text.display_width shown)
  else composer_block ~width composer

(* Styled twin of composer_screen_block: bold prompt glyph,
   dim placeholder, bold+accent slash, bold red shell bang
   (oracle esc frames). *)
let composer_styled_block ~width (composer : Codex_composer.t) =
  let lines, row, col = composer_screen_block ~width composer in
  let text = Codex_composer.text composer in
  let styled =
    List.mapi
      (fun i line ->
        if text = "" then
          pair_of_spans
            [ span ~style:bold_style "\xe2\x80\xba"; span " ";
              span ~style:dim_style composer.placeholder_text ]
        else if composer.shell_mode then
          pair_of_spans
            [ span ~style:shell_style "!";
              span
                (String.sub line 1 (String.length line - 1)) ]
        else if
          String.length text > 0 && text.[0] = '/'
          && not (String.contains text '\n')
        then
          pair_of_spans
            [ span ~style:(bold accent_style) "/";
              span
                (String.sub line 1 (String.length line - 1)) ]
        else if i = 0 then
          pair_of_spans
            [ span ~style:bold_style "\xe2\x80\xba";
              span
                (String.sub line 3 (String.length line - 3)) ]
        else pair_of_plain line)
      lines
  in
  (styled, row, col)

(* Narrow-width shortening picks among the warning
   notice forms decided by Codex_composer_inline_status
   (full / compact / count), first form that fits next
   to the base hint; the count form is the floor. *)
let warning_label_for_width ~width ~base label =
  let fits l =
    Codex_text.display_width base + 1
    + Codex_text.display_width l
    <= width - 1
  in
  let count =
    match String.split_on_char ' ' label with
    | _warn :: count :: _ -> int_of_string_opt count
    | _ -> None
  in
  match count with
  | None -> label
  | Some count ->
      let forms =
        Codex_composer_inline_status.warning_labels
          { Codex_composer_inline_status.popup_none = true;
            passive_line_shown = true;
            hint_override = false;
            flash_visible = false;
            history_search_open = false;
            vim_query_open = false;
            quit_hint_visible = false;
            shortcut_label = "f2" }
          count
      in
      (match List.find_opt fits forms with
       | Some form -> form
       | None -> (
           match List.rev forms with
           | last :: _ -> last
           | [] -> label))

let hint_line_of_app ~width ?warning_label (app : Codex_app.t) =
  let chat = app.chat in
  let right_align label =
    let pad = max 0 (width - 2 - Codex_text.display_width label) in
    String.make pad ' ' ^ label
  in
  let base =
    if chat.quit_armed then "  ctrl-c again to quit"
    else if chat.esc_armed then
      "  esc again to edit previous message"
    else if chat.footer_mode = Codex_status.Shortcut_overlay
    then "  ? / esc close"
    else if chat.composer.shell_mode then right_align "Shell mode"
    else if Codex_chatwidget.is_task_running chat then
      if Codex_composer.is_empty chat.composer then
        "  ? for shortcuts"
      else "  tab to queue message"
    else if Codex_composer.is_empty chat.composer then
      "  ? for shortcuts"
    else ""
  in
  (* retained-warnings hint, right-aligned on the hint
     row (oracle: "? for shortcuts ... ⚠ 1 warning ·
     f2 to view", label ending at width - 1; narrow
     frames shorten to "⚠ 2 · f2") *)
  match warning_label with
  | None -> base
  | Some label ->
      let label =
        warning_label_for_width ~width ~base label
      in
      let label_w = Codex_text.display_width label in
      let pad =
        max 1 (width - 1 - label_w - Codex_text.display_width base)
      in
      if Codex_text.display_width base + pad + label_w > width
      then right_align label
      else base ^ String.make pad ' ' ^ label

(* Hint styling: key bold, rest plain; Shell mode label in
   shell red (oracle esc frames). *)
let hint_styled_line ~width ?warning_label (app : Codex_app.t)
    : styled_line =
  let plain = hint_line_of_app ~width ?warning_label app in
  let chat = app.chat in
  let key_rest key rest =
    pair_of_spans
      [ span "  "; span ~style:bold_style key; span rest ]
  in
  if plain = "" then pair_of_plain ""
  else if chat.quit_armed then key_rest "ctrl-c" " again to quit"
  else if chat.esc_armed then
    key_rest "esc" " again to edit previous message"
  else if chat.footer_mode = Codex_status.Shortcut_overlay then
    pair_of_spans
      [ span "  "; span ~style:bold_style "?"; span " / ";
        span ~style:bold_style "esc"; span " close" ]
  else if chat.composer.shell_mode then
    let label = "Shell mode" in
    let pad =
      max 0 (width - 2 - Codex_text.display_width label)
    in
    pair_of_spans
      [ span (String.make pad ' ');
        span ~style:(fg (Indexed 9) default_style) label ]
  else if Codex_chatwidget.is_task_running chat then
    if Codex_composer.is_empty chat.composer then
      key_rest "?" " for shortcuts"
    else key_rest "tab" " to queue message"
  else if warning_label = None then key_rest "?" " for shortcuts"
  else
    (* base hint spans + right-aligned warning label;
       plain projection is [plain] by construction *)
    let base =
      if Codex_composer.is_empty chat.composer then
        "  ? for shortcuts"
      else ""
    in
    let label =
      warning_label_for_width ~width ~base
        (Option.value warning_label ~default:"")
    in
    let pad =
      max 0
        (Codex_text.display_width plain
         - Codex_text.display_width base
         - Codex_text.display_width label)
    in
    let base_spans =
      if base = "" then []
      else
        [ span "  "; span ~style:bold_style "?";
          span " for shortcuts" ]
    in
    pair_of_spans
      (base_spans
       @ [ span (String.make pad ' ') ]
       @ warning_label_spans label)

(* Status-surface override (close round E): when the
   user set inline /statusline items, the painted status
   line projects exactly those items (status -> run-state
   via the decision module); items whose value is
   unavailable here are omitted, never invented.  No
   override keeps the default model/cwd/thread line. *)
let status_item_value ~model_label ~cwd_display
    (app : Codex_app.t) item =
  let chat = app.chat in
  match item with
  | "model" | "model-with-reasoning" -> model_label
  | "current-dir" | "project-name" -> cwd_display
  | "thread-name" -> (
      match chat.thread_name with Some n -> n | None -> "")
  | "thread-title" -> (
      match (chat.thread_name, chat.thread_id) with
      | Some n, _ -> n
      | None, Some id -> id
      | None, None -> "")
  | "thread-id" -> (
      match chat.thread_id with Some id -> id | None -> "")
  | "run-state" ->
      if chat.status_turn.running then "Working" else "Ready"
  | "raw-output" -> if chat.raw_output_mode then "raw" else ""
  | _ -> ""

let status_override_parts ~model_label ~cwd_display
    (app : Codex_app.t) =
  match app.chat.status_surface.status_line with
  | None -> None
  | Some items ->
      Some
        (items
         |> Codex_chatwidget_status_surface_state.project_items
         |> List.map (status_item_value ~model_label ~cwd_display app)
         |> List.filter (fun v -> v <> ""))

let status_screen_line ~model_label ~cwd_display (app : Codex_app.t) =
  match status_override_parts ~model_label ~cwd_display app with
  | Some parts ->
      if parts = [] then ""
      else "  " ^ String.concat " \xc2\xb7 " parts
  | None ->
      (* config tui.status_line readback (closing D);
         inline override above wins, defaults keep
         historical bytes *)
      let parts =
        Codex_keymap_statusline_config_wiring
        .status_line_parts ~model_label ~cwd_display
          app.chat
        |> List.map snd
      in
      "  " ^ String.concat " \xc2\xb7 " parts

let status_styled_line ~model_label ~cwd_display (app : Codex_app.t)
    : styled_line =
  let sep = span " \xc2\xb7 " in
  let use_colors = app.chat.status_surface.use_colors in
  let segments =
    match status_override_parts ~model_label ~cwd_display app with
    | Some parts ->
        List.map
          (fun text ->
            span
              ~style:
                (if use_colors then status_model_style
                 else default_style)
              text)
          parts
    | None ->
        let style_of_id = function
          | "model" | "model-with-reasoning" ->
              status_model_style
          | "current-dir" | "project-name" ->
              status_path_style
          | _ -> default_style
        in
        Codex_keymap_statusline_config_wiring
        .status_line_parts ~model_label ~cwd_display
          app.chat
        |> List.map (fun (id, text) ->
               span ~style:(style_of_id id) text)
  in
  if segments = [] then pair_of_plain ""
  else
  let rec join = function
    | [] -> []
    | [ s ] -> [ s ]
    | s :: rest -> s :: sep :: join rest
  in
  pair_of_spans (span "  " :: join segments)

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
      let name_width =
        List.fold_left
          (fun acc (name, desc) ->
            if desc = None then
              max acc (Codex_text.display_width name + 2)
            else acc)
          0 skills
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
                      marker ^ Codex_text.pad_to_width name 17
                      ^ Codex_text.pad_to_width
                          (Codex_text.truncate_to_width d 53) 53
                      ^ "  Skill"
                  | None ->
                      (* file row (alpha oracle @READ frame):
                         name, parent dir "./", kind column
                         starting at width-6 *)
                      let parent =
                        match String.rindex_opt name '/' with
                        | Some j ->
                            "./" ^ String.sub name 0 (j + 1)
                        | None -> "./"
                      in
                      let base =
                        match String.rindex_opt name '/' with
                        | Some j ->
                            String.sub name (j + 1)
                              (String.length name - j - 1)
                        | None -> name
                      in
                      let kind =
                        if base = "" then "Directory" else "File"
                      in
                      let shown =
                        if base = "" then name else base
                      in
                      let desc_width =
                        max 0 (width - 8 - 2 - name_width)
                      in
                      marker
                      ^ Codex_text.pad_to_width shown name_width
                      ^ Codex_text.pad_to_width
                          (Codex_text.truncate_to_width parent
                             desc_width)
                          desc_width
                      ^ "  " ^ kind)
                 width)
      in
      (* results area is fixed at 9 rows (5 skill rows +
         4 blanks, or 1 file row + 8 blanks; alpha oracle
         mention frames), so the panel covers the header
         cwd row at 80x24 *)
      let pad =
        List.init (max 0 (9 - List.length rows)) (fun _ -> "")
      in
      [ "  Mentions";
        "  Files, directories, plugins, skills and tasks";
        "";
        "   All Results   Filesystem Only   Plugins";
        "";
        (if popup_query = "" then "  Type to search mentions"
         else "  " ^ popup_query);
        "" ]
      @ rows @ pad
      @ [ "  enter/tab insert \xc2\xb7 esc close \xc2\xb7 \xe2\x86\x91/\xe2\x86\x93 select \xc2\xb7 \xe2\x86\x90/\xe2\x86\x92 filter" ]
  | _ -> []

(* Mention panel styling (oracle esc frame): bold title,
   dim subtitle/tabs (active tab bold+underlined), dim
   search hint, reverse+bold selected row, dim other rows,
   bold footer keys with dim separators. *)
let mention_styled_lines ~width (composer : Codex_composer.t)
    : styled_line list =
  let plain = mention_panel_lines ~width composer in
  let n = List.length plain in
  List.mapi
    (fun i line ->
      if line = "  Mentions" then
        pair_of_spans [ span "  "; span ~style:bold_style "Mentions" ]
      else if
        line = "  Files, directories, plugins, skills and tasks"
        || line = "  Type to search mentions"
        || i = 5 (* typed query row is dim, oracle esc *)
      then
        pair_of_spans
          [ span "  ";
            span ~style:dim_style
              (String.sub line 2 (String.length line - 2)) ]
      else if
        String.length line > 3
        && String.sub line 0 3 = "   "
        && Codex_text.contains_url_like line = false
        && i = 3
      then
        pair_of_spans
          [ span "  ";
            span ~style:(add Underlined bold_style) " All Results ";
            span " ";
            span ~style:dim_style " Filesystem Only ";
            span " ";
            span ~style:dim_style " Plugins " ]
      else if i = n - 1 && line <> "" then
        (* footer keys *)
        pair_of_spans
          [ span "  "; span ~style:bold_style "enter/tab";
            span ~style:dim_style " insert \xc2\xb7 ";
            span ~style:bold_style "esc";
            span ~style:dim_style " close \xc2\xb7 ";
            span ~style:bold_style "\xe2\x86\x91/\xe2\x86\x93";
            span ~style:dim_style " select \xc2\xb7 ";
            span ~style:bold_style "\xe2\x86\x90/\xe2\x86\x92";
            span ~style:dim_style " filter" ]
      else if
        String.length line >= 4
        && String.sub line 0 4 = "\xe2\x80\xba "
      then pair_of_spans [ span ~style:selected_style line ]
      else if i >= 7 && line <> "" then
        pair_of_spans [ span ~style:dim_style line ]
      else pair_of_plain line)
    plain

(* Selected row styling (oracle esc frames): label
   bold+reverse, description reverse only; wrapped
   description continuations reverse only. Split at the
   label-column gap (2+ spaces). *)
let reversed_style = add Reversed default_style

let selected_row_spans line =
  let n = String.length line in
  let rec find_gap i =
    if i + 2 >= n then None
    else if
      line.[i] = ' ' && line.[i + 1] = ' ' && line.[i + 2] <> ' '
    then Some i
    else find_gap (i + 1)
  in
  let rec first_nonspace i =
    if i >= n || line.[i] <> ' ' then i else first_nonspace (i + 1)
  in
  if first_nonspace 0 >= 10 then
    (* wrapped description continuation *)
    [ span (String.sub line 0 (first_nonspace 0));
      span ~style:reversed_style
        (String.sub line (first_nonspace 0)
           (n - first_nonspace 0)) ]
  else
    match find_gap 2 with
    | Some j ->
        [ span ~style:selected_style (String.sub line 0 (j + 2));
          span ~style:reversed_style
            (String.sub line (j + 2) (n - j - 2)) ]
    | None -> [ span ~style:selected_style line ]

(* Popup row styling: selected label bold+reverse +
   description reverse; unselected label plain with the
   matched query prefix bold (oracle /stat frame:
   "/stat" bold in /statusline), description dim;
   wrapped description continuations dim. *)
let selected_continuation_spans line =
  let n = String.length line in
  let rec first_nonspace i =
    if i >= n || line.[i] <> ' ' then i else first_nonspace (i + 1)
  in
  let j = first_nonspace 0 in
  [ span ~style:bold_style (String.sub line 0 j);
    span ~style:reversed_style (String.sub line j (n - j)) ]

let is_continuation line =
  let n = String.length line in
  let rec go i =
    if i >= n || line.[i] <> ' ' then i else go (i + 1)
  in
  go 0 >= 10 && go 0 < n

let popup_styled_line ?(query = "") ?(selected_continuation = false)
    line : styled_line =
  if line = "  enter insert \xc2\xb7 esc close" then
    pair_of_spans
      [ span "  "; span ~style:bold_style "enter";
        span ~style:dim_style " insert \xc2\xb7 ";
        span ~style:bold_style "esc";
        span ~style:dim_style " close" ]
  else
  if selected_continuation && is_continuation line then
    pair_of_spans (selected_continuation_spans line)
  else
  if
    String.length line >= 4
    && String.sub line 0 4 = "\xe2\x80\xba "
  then pair_of_spans (selected_row_spans line)
  else
    let n = String.length line in
    let rec find_gap i =
      if i + 2 >= n then None
      else if
        line.[i] = ' ' && line.[i + 1] = ' ' && line.[i + 2] <> ' '
      then Some i
      else find_gap (i + 1)
    in
    (* continuation rows are all-indent then description *)
    let rec first_nonspace i =
      if i >= n || line.[i] <> ' ' then i else first_nonspace (i + 1)
    in
    if first_nonspace 0 >= 10 then
      pair_of_spans [ span ~style:dim_style line ]
    else
      match find_gap 2 with
      | Some j ->
          let label = String.sub line 0 (j + 2) in
          (* "  /name   " label: bold the "/"+query prefix *)
          let label_spans =
            if
              query <> "" && String.length label > 3
              && String.sub label 0 3 = "  /"
              && String.length label >= 3 + String.length query
              && String.lowercase_ascii
                   (String.sub label 3 (String.length query))
                 = String.lowercase_ascii query
            then
              [ span "  /";
                span ~style:bold_style query;
                span
                  (String.sub label
                     (3 + String.length query)
                     (String.length label - 3
                      - String.length query)) ]
            else [ span label ]
          in
          pair_of_spans
            (label_spans
             @ [ span ~style:dim_style
                   (String.sub line (j + 2) (n - j - 2)) ])
      | None -> pair_of_plain line

(* Approval overlay styling (hybrid surface, codex
   wording): title bold, selected option reverse+bold,
   detail labels dim, hint keys bold. *)
let approval_styled_line is_first line : styled_line =
  if
    String.length line >= 4
    && String.sub line 0 4 = "\xe2\x80\xba "
  then pair_of_spans (selected_row_spans line)
  else if is_first && line <> "" then
    pair_of_spans [ span ~style:bold_style line ]
  else pair_of_plain line

(* Whole overlay: title bold, the selected option row
   (including its wrapped continuation rows) reverse+
   bold, elision dim. *)
let approval_styled_lines lines : styled_line list =
  let prev_selected = ref false in
  List.mapi
    (fun i line ->
      if
        String.length line >= 4
        && String.sub line 0 4 = "\xe2\x80\xba "
      then (
        prev_selected := true;
        pair_of_spans (selected_row_spans line))
      else if !prev_selected && is_continuation line then
        pair_of_spans (selected_continuation_spans line)
      else (
        prev_selected := false;
        if i = 0 && line <> "" then
          pair_of_spans [ span ~style:bold_style line ]
        else if
          String.length line >= 4
          && String.sub line 0 4 = "  [\xe2"
        then pair_of_spans [ span ~style:dim_style line ]
        else pair_of_plain line))
    lines

(* Generic override surfaces (picker bottom block):
   title lines before the first blank bold, selected row
   reverse+bold, hint line keys bold / rest dim. *)
let contains_text text needle =
  let n = String.length text and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub text i m = needle || go (i + 1))
  in
  go 0

let style_override_lines lines : styled_line list =
  let seen_blank = ref false in
  let prev_selected = ref false in
  let title_index = ref 0 in
  let n = List.length lines in
  List.mapi
    (fun i line ->
      if line = "" then (
        seen_blank := true;
        prev_selected := false;
        pair_of_plain line)
      else if
        String.length line >= 4
        && String.sub line 0 4 = "\xe2\x80\xba "
      then (
        prev_selected := true;
        pair_of_spans (selected_row_spans line))
      else if !prev_selected && is_continuation line then
        pair_of_spans (selected_continuation_spans line)
      else if
        String.length line > 5
        && String.sub line 0 5 = "  \xe2\x9a\xa0"
        && (let rec contains i =
              i + 5 <= String.length line
              && (String.sub line i 5 = " left"
                  || contains (i + 1))
            in
            contains 0)
      then (
        (* usage notice: warning_notice_style, bold at
           >=90% used (<=10% left) *)
        prev_selected := false;
        let is_bold =
          contains_text line "only "
          || contains_text line "<1% left"
          || List.exists
               (fun n ->
                 contains_text line
                   (Printf.sprintf " %d%% left" n))
               [ 1; 2; 3; 4; 5; 6; 7; 8; 9; 10 ]
        in
        let style =
          fg (Rgb (196, 167, 103)) default_style
        in
        pair_of_spans
          [ span "  ";
            span
              ~style:(if is_bold then bold style else style)
              (String.sub line 2 (String.length line - 2)) ])
      else if line = "no matches" then (
        (* theme filter empty state: dim+italic (oracle
           esc frame) *)
        prev_selected := false;
        pair_of_spans
          [ span ~style:(italic dim_style) line ])
      else if
        line = "  Select Syntax Theme" || line = "  Keymap"
        || line = " Resume a previous session"
        || (String.length line > 12
            && String.sub line 0 12 = "  Warnings \xc2\xb7")
      then (
        prev_selected := false;
        let indent =
          if String.sub line 0 2 = "  " then 2 else 1
        in
        pair_of_spans
          [ span (String.sub line 0 indent);
            span ~style:bold_style
              (String.sub line indent
                 (String.length line - indent)) ])
      else if
        line = "  Move up/down to live preview themes"
        || line = "  All configurable shortcuts."
        || (String.length line > 4
            && String.sub line 0 2 = "  "
            && String.length line > 10
            && String.sub line (String.length line - 8) 8
               = "unbound.")
      then (
        prev_selected := false;
        pair_of_spans
          [ span "  ";
            span ~style:dim_style
              (String.sub line 2 (String.length line - 2)) ])
      else if
        String.length line > 4
        && (String.sub line 2 3 = "\xe2\x86\x91"
            || String.length line > 16
               && String.sub line 0 16 = "  enter/esc late")
      then
        (* copy-mode / scrolled footer hint: keys bold,
           prose dim, warning segments amber *)
        let body = String.sub line 2 (String.length line - 2) in
        let sep = " \xc2\xb7 " in
        let rec split acc rest =
          let n = String.length rest and m = String.length sep in
          let rec find i =
            if i + m > n then None
            else if String.sub rest i m = sep then Some i
            else find (i + 1)
          in
          match find 0 with
          | None -> List.rev (rest :: acc)
          | Some j ->
              split
                (String.sub rest 0 j :: acc)
                (String.sub rest (j + m) (n - j - m))
        in
        let seg_spans seg =
          let trimmed = String.trim seg in
          if
            String.length trimmed >= 3
            && String.sub trimmed 0 3 = "\xe2\x9a\xa0"
          then
            let pad =
              String.sub seg 0
                (String.length seg - String.length trimmed)
            in
            span pad :: warning_label_spans trimmed
          else if seg = "g/G ends" then
            [ span ~style:dim_style seg ]
          else
            match String.index_opt seg ' ' with
            | Some j ->
                [ span ~style:bold_style (String.sub seg 0 j);
                  span ~style:dim_style
                    (String.sub seg j (String.length seg - j)) ]
            | None -> [ span ~style:bold_style seg ]
        in
        let rec join = function
          | [] -> []
          | [ seg ] -> seg_spans seg
          | seg :: rest ->
              seg_spans seg
              @ [ span ~style:dim_style sep ] @ join rest
        in
        (* warning tail reattaches its own separator *)
        pair_of_spans (span "  " :: join (split [] body))
      else if
        (* Working indicator (motion.rs/shimmer.rs):
           animated glyph + dim shimmer word, reduced
           plain word with no glyph; elapsed dim, esc
           bold-dim *)
        let starts s =
          String.length line >= String.length s
          && String.sub line 0 (String.length s) = s
        in
        starts "Working ("
        || starts "\xe2\x80\xa2 Working ("
        || starts "\xe2\x97\xa6 Working ("
      then (
        prev_selected := false;
        let glyph, rest =
          if String.sub line 0 7 = "Working" then ("", line)
          else
            ( String.sub line 0 4,
              String.sub line 4 (String.length line - 4) )
        in
        (* rest = "Working (Ns · esc to interrupt)" *)
        let paren = String.index rest '(' in
        let word = String.sub rest 0 (paren - 1) in
        let tail =
          String.sub rest (paren - 1)
            (String.length rest - paren + 1)
        in
        let esc_at =
          let needle = "esc to interrupt" in
          let rec find j =
            if j + String.length needle > String.length tail then
              String.length tail
            else if
              String.sub tail j (String.length needle) = needle
            then j
            else find (j + 1)
          in
          find 0
        in
        (* shimmer.rs sweep: 2s period, padding 10, band
           half-width 5, cosine intensity; non-truecolor
           fallback dim/plain/bold by level.  Reduced motion
           (no glyph) keeps the plain word. *)
        let word_spans =
          if glyph = "" then [ span word ]
          else
            let chars = List.init (String.length word) (String.get word) in
            let period = List.length chars + 20 in
            let pos =
              int_of_float
                (mod_float (Unix.gettimeofday ()) 2.0 /. 2.0
                 *. float_of_int period)
            in
            List.mapi
              (fun i c ->
                let dist = abs (i + 10 - pos) in
                let t =
                  if dist <= 5 then
                    0.5
                    *. (1.0
                        +. cos
                             (Float.pi *. float_of_int dist /. 5.0))
                  else 0.0
                in
                let style =
                  if t < 0.2 then dim_style
                  else if t < 0.6 then default_style
                  else bold_style
                in
                span ~style (String.make 1 c))
              chars
        in
        pair_of_spans
          ([ span glyph ] @ word_spans @ [ span " ";
             span ~style:dim_style
               (String.sub tail 1 (esc_at - 1));
             span
               ~style:(bold dim_style)
               "esc";
             span ~style:dim_style " to interrupt)" ]
           |> List.filter (fun s -> s.text <> "")))
      else if not !seen_blank then
        (* title first line bold, subtitle lines dim
           (oracle experimental picker) *)
        let style =
          if !title_index = 0 then bold_style else dim_style
        in
        incr title_index;
        prev_selected := false;
        if String.length line > 2 && String.sub line 0 2 = "  " then
          pair_of_spans
            [ span "  ";
              span ~style
                (String.sub line 2 (String.length line - 2)) ]
        else pair_of_spans [ span ~style line ]
      else if line = "\xe2\x86\x91" || line = "\xe2\x86\x93" then
        pair_of_spans [ span ~style:accent_style line ]
      else if
        String.length line > 6
        && String.sub line 0 2 = "  "
        && line.[2] >= '0' && line.[2] <= '9'
        && (String.contains line '-'
            || String.contains line '+')
        && (let t = String.trim line in
            String.length t > 3
            && (t.[String.length t - 1] = '{'
                || t.[String.length t - 1] = '}'
                || String.contains t '('))
      then
        (* theme preview diff rows *)
        let style =
          if String.length line > 5 && line.[5] = '-' then
            fg (Indexed 1) default_style
          else if String.length line > 5 && line.[5] = '+' then
            fg (Indexed 2) default_style
          else default_style
        in
        pair_of_spans [ span ~style line ]
      else if
        line = "  Type to filter themes..."
        || line = "  Type to search shortcuts"
        || line = "  Type to search"
      then
        pair_of_spans
          [ span "  ";
            span ~style:dim_style
              (String.sub line 2 (String.length line - 2)) ]
      else if i = n - 1 && String.length line > 2 then
        (* hint: keys bold, rest dim, per " · " segment *)
        let body = String.sub line 2 (String.length line - 2) in
        let sep = " \xc2\xb7 " in
        let rec split acc rest =
          let n = String.length rest and m = String.length sep in
          let rec find i =
            if i + m > n then None
            else if String.sub rest i m = sep then Some i
            else find (i + 1)
          in
          match find 0 with
          | None -> List.rev (rest :: acc)
          | Some j ->
              split
                (String.sub rest 0 j :: acc)
                (String.sub rest (j + m) (n - j - m))
        in
        let segments = split [] body in
        let seg_spans seg =
          match String.index_opt seg ' ' with
          | Some j ->
              [ span ~style:bold_style (String.sub seg 0 j);
                span ~style:dim_style
                  (String.sub seg j (String.length seg - j)) ]
          | None -> [ span ~style:bold_style seg ]
        in
        let rec join = function
          | [] -> []
          | [ seg ] -> seg_spans seg
          | seg :: rest ->
              seg_spans seg
              @ [ span ~style:dim_style sep ] @ join rest
        in
        pair_of_spans (span "  " :: join segments)
      else (
        prev_selected := false;
        popup_styled_line line))
    lines

(* Onboarding styling (oracle esc frame): bold Codex in
   the welcome line, selected option cyan (indexed 6)
   with dim marker/description, unselected descriptions
   dim, Press-enter hint dim with bold enter. *)
let style_onboarding_lines lines : styled_line list =
  let cyan = fg (Indexed 6) default_style in
  let cyan_dim = dim cyan in
  let prev_selected = ref false in
  List.map
    (fun line ->
      let starts s =
        String.length line >= String.length s
        && String.sub line 0 (String.length s) = s
      in
      if starts "  Welcome to Codex" then (
        prev_selected := false;
        pair_of_spans
          [ span "  Welcome to "; span ~style:bold_style "Codex";
            span ", OpenAI's command-line coding agent" ])
      else if starts "> " then (
        prev_selected := true;
        (* "> 1. Label" *)
        let rest = String.sub line 2 (String.length line - 2) in
        match String.index_opt rest ' ' with
        | Some j ->
            pair_of_spans
              [ span ~style:cyan_dim
                  ("> " ^ String.sub rest 0 (j + 1));
                span ~style:cyan
                  (String.sub rest (j + 1)
                     (String.length rest - j - 1)) ]
        | None -> pair_of_spans [ span ~style:cyan line ])
      else if starts "     " && line <> "     " then
        if !prev_selected then (
          prev_selected := false;
          pair_of_spans [ span ~style:cyan_dim line ])
        else pair_of_spans [ span ~style:dim_style line ]
      else if starts "  Press enter" then
        pair_of_spans
          [ span ~style:dim_style "  Press ";
            span ~style:bold_style "enter";
            span ~style:dim_style " to continue" ]
      else (
        if line <> "" then prev_selected := false;
        pair_of_plain line))
    lines

(* Diff pager styling (oracle esc frame): dim banner and
   rule/footer, bold diff headers, cyan @@ hunks, green
   additions, red deletions. *)
let style_diff_lines lines : styled_line list =
  List.map
    (fun line ->
      let starts s =
        String.length line >= String.length s
        && String.sub line 0 (String.length s) = s
      in
      if starts "/ D I F F" || starts "\xe2\x94\x80" then
        pair_of_spans [ span ~style:dim_style line ]
      else if
        starts "diff --git" || starts "new file" || starts "index "
        || starts "--- " || starts "+++ " || starts "Binary"
        || starts "rename " || starts "deleted file"
        || starts "similarity" || starts "old mode"
        || starts "new mode"
      then pair_of_spans [ span ~style:bold_style line ]
      else if starts "@@" then
        pair_of_spans
          [ span ~style:(fg (Indexed 6) default_style) line ]
      else if starts "+" then
        pair_of_spans
          [ span ~style:(fg (Indexed 2) default_style) line ]
      else if starts "-" then
        pair_of_spans
          [ span ~style:(fg (Indexed 1) default_style) line ]
      else if line = "No changes detected." then
        pair_of_spans [ span ~style:(italic default_style) line ]
      else if starts " \xe2\x86\x91" then
        pair_of_spans
          [ span " "; span ~style:bold_style "\xe2\x86\x91/\xe2\x86\x93";
            span ~style:dim_style " to scroll \xc2\xb7 ";
            span ~style:bold_style "pgup/pgdn";
            span ~style:dim_style " to page \xc2\xb7 ";
            span ~style:bold_style "home/end";
            span ~style:dim_style " to jump" ]
      else if starts " q close" then
        pair_of_spans
          [ span ~style:dim_style " ";
            span ~style:bold_style "q";
            span ~style:dim_style " close" ]
      else pair_of_plain line)
    lines

let bottom_block_lines ~width ~model_label ~cwd_display
    ?bottom_override ?(vim_label = "") ?warning_label
    ?(above_composer = []) ?(hint_blank = false)
    ?(footer_override = []) ?max_height
    (app : Codex_app.t) =
  match bottom_override with
  | Some lines -> (lines, List.length lines - 1, 0)
  | None ->
      let chat = app.chat in
      if Codex_approval.is_active chat.approval then
        (* The overlay replaces the whole bottom pane:
           composer, Working status, queued-input preview
           and tips are not painted while it is up
           (bottom_pane renderable_for_views). *)
        let lines =
          match max_height with
          | Some max_height ->
              Codex_approval_render.render_lines_fitted ~width
                ~max_height chat.approval
          | None ->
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
        let activity_lines =
          Codex_chatwidget.pending_activity_lines chat ~width
        in
        let above =
          above_composer
          @ (if activity_lines = [] then []
             else activity_lines @ [ "" ])
          @ (if shortcut_lines = [] then []
             else shortcut_lines @ [ "" ])
          @ (if mention_lines <> [] then mention_lines @ [ "" ]
             else if popup_lines = [] then []
             else popup_lines @ [ "" ])
        in
        let status_line =
          if width < 40 && Codex_composer.is_empty chat.composer
             && popup_lines = []
          then ""
          else status_screen_line ~model_label ~cwd_display app
        in
        let status_line =
          if vim_label <> "" && status_line <> "" then
            let pad =
              max 1
                (width - 2
                 - Codex_text.display_width status_line
                 - Codex_text.display_width vim_label)
            in
            status_line ^ String.make pad ' ' ^ vim_label
          else status_line
        in
        (* composer gap: one blank row above the composer
             when no popup/panel occupies it (oracle full-
             transcript frame; transcript_view/composer_gap) *)
        let gap =
          if above = [] then [ "" ] else []
        in
        let lines =
          above @ gap @ composer_lines
          @ [ ""; status_line ]
          @ (if footer_override <> [] then footer_override
             else
               [ (if hint_blank then ""
                  else hint_line_of_app ~width ?warning_label app) ])
        in
        (lines, List.length above + List.length gap + crow, ccol)

(* Styled twin of bottom_block_lines; plain projection is
   identical (asserted in selftest). *)
let bottom_styled_lines ~width ~model_label ~cwd_display
    ?bottom_override ?(vim_label = "") ?warning_label
    ?(above_composer = []) ?(hint_blank = false)
    ?(footer_override = []) ?max_height
    (app : Codex_app.t)
    : styled_line list * int * int =
  match bottom_override with
  | Some lines ->
      (style_override_lines lines, List.length lines - 1, 0)
  | None ->
      let chat = app.chat in
      if Codex_approval.is_active chat.approval then
        let lines =
          match max_height with
          | Some max_height ->
              Codex_approval_render.render_lines_fitted ~width
                ~max_height chat.approval
          | None ->
              Codex_approval_render.render_lines ~width chat.approval
        in
        (approval_styled_lines lines, List.length lines - 1, 0)
      else
        let composer_styled, crow, ccol =
          composer_styled_block ~width chat.composer
        in
        let composer_styled =
          List.map
            (fun (plain, spans) ->
              ( Codex_text.clip_to_width plain width,
                styled_clip ~width spans ))
            composer_styled
        in
        let popup_styled =
          match chat.composer.popup with
          | Some { popup_kind = Codex_mentions.File_popup; _ } -> []
          | _ ->
              let query =
                match chat.composer.popup with
                | Some p -> p.popup_query
                | None -> ""
              in
              let prev_selected = ref false in
              Codex_composer.popup_lines ~width chat.composer
              |> List.map (fun line ->
                     let selected =
                       String.length line >= 4
                       && String.sub line 0 4
                          = "\xe2\x80\xba "
                     in
                     let cont =
                       !prev_selected && is_continuation line
                     in
                     if selected then prev_selected := true
                     else if not cont then
                       prev_selected := false;
                     popup_styled_line ~query
                       ~selected_continuation:cont line)
        in
        let shortcut_styled =
          if chat.footer_mode = Codex_status.Shortcut_overlay then
            Codex_status.shortcut_overlay_spans ~width
            |> List.map pair_of_spans
          else []
        in
        let mention_styled =
          mention_styled_lines ~width chat.composer
        in
        let activity_styled =
          Codex_chatwidget.pending_activity_lines chat ~width
          |> List.map (fun line ->
                 pair_of_spans [ span ~style:dim_style line ])
        in
        let above =
          style_override_lines above_composer
          @ (if activity_styled = [] then []
             else activity_styled @ [ pair_of_plain "" ])
          @ (if shortcut_styled = [] then []
             else shortcut_styled @ [ pair_of_plain "" ])
          @ (if mention_styled <> [] then
               mention_styled @ [ pair_of_plain "" ]
             else if popup_styled = [] then []
             else popup_styled @ [ pair_of_plain "" ])
        in
        let popup_plain_count = List.length popup_styled in
        let status_styled =
          if width < 40 && Codex_composer.is_empty chat.composer
            && popup_plain_count = 0
          then pair_of_plain ""
          else
            let base =
              status_styled_line ~model_label ~cwd_display app
            in
            if vim_label <> "" then
              let plain, spans = base in
              let budget =
                max 0
                  (width - 2
                   - Codex_text.display_width vim_label - 1)
              in
              let plain, spans =
                if Codex_text.display_width plain <= budget then
                  (plain, spans)
                else
                  let clipped =
                    Codex_text.truncate_to_width plain budget
                  in
                  (clipped, [ span ~style:dim_style clipped ])
              in
              let pad =
                max 1
                  (width - 2 - Codex_text.display_width plain
                   - Codex_text.display_width vim_label)
              in
              ( plain ^ String.make pad ' ' ^ vim_label,
                spans
                @ [ span (String.make pad ' ');
                    span
                      ~style:
                        (fg (Indexed 5) default_style)
                      vim_label ] )
            else base
        in
        let gap =
          if above = [] then [ pair_of_plain "" ] else []
        in
        let lines =
          above @ gap @ composer_styled
          @ [ pair_of_plain ""; status_styled ]
          @ (if footer_override <> [] then
               style_override_lines footer_override
             else
               [ (if hint_blank then pair_of_plain ""
                  else hint_styled_line ~width ?warning_label app) ])
        in
        (lines, List.length above + List.length gap + crow, ccol)

(* Adjacent tool cells fold into one summary row when
   collapse_turn_details is on (turn_details.rs ToolGroup);
   every other cell is its own group. *)
let group_adjacent_tool_cells collapse is_tool cells =
  let rec go acc = function
    | [] -> List.rev acc
    | cell :: rest when collapse && is_tool cell ->
        let rec span group = function
          | c :: tl when is_tool c -> span (c :: group) tl
          | tl -> (List.rev group, tl)
        in
        let group, rest = span [] (cell :: rest) in
        go (group :: acc) rest
    | cell :: rest -> go ([ cell ] :: acc) rest
  in
  go [] cells

let transcript_screen_lines ~width ~version ~cwd_display
    ?(hide_warnings = false) (app : Codex_app.t) =
  let header =
    [ ""; "  >_ OpenAI Codex (v" ^ version ^ ")";
      "     "
      ^ Codex_text.center_truncate_path cwd_display (max 1 (width - 5)) ]
    @ (if
         (Codex_session_supply.permission_state ())
           .permission_yolo
       then [ "  permissions: YOLO mode" ]
       else [])
    @ [ "" ]
  in
  let lead cell =
    match cell with
    | Codex_history_cell.User _
    | Codex_history_cell.Agent_message _
    | Codex_history_cell.Exec _
    | Codex_history_cell.Exec_group _
    | Codex_history_cell.Patch _
    | Codex_history_cell.Mcp_tool_call _
    | Codex_history_cell.Web_search _ ->
        [ "" ]
    | _ -> []
  in
  let cells =
    let visible =
      app.chat.transcript.committed
      |> List.filter (fun cell ->
             not
               (hide_warnings
                && match cell with
                   | Codex_history_cell.Warning _ -> true
                   | _ -> false))
    in
    let collapse = app.chat.collapse_turn_details in
    let groups =
      group_adjacent_tool_cells collapse
        Codex_history_render.is_tool_cell visible
    in
    groups
    |> List.mapi (fun pos group ->
           let cell = List.hd group in
           let prev =
             if pos = 0 then None
             else
               match List.nth_opt groups (pos - 1) with
               | Some prev_group ->
                   List.nth_opt prev_group
                     (List.length prev_group - 1)
               | None -> None
           in
           let lead =
             match (prev, cell) with
             | Some
                 ( Codex_history_cell.Exec _
                 | Codex_history_cell.Exec_group _
                 | Codex_history_cell.Patch _
                 | Codex_history_cell.Mcp_tool_call _
                 | Codex_history_cell.Web_search _ ),
               Codex_history_cell.Agent_message _ ->
                 []
             | _ -> lead cell
           in
           let lines =
             if collapse && Codex_history_render.is_tool_cell cell
             then
               [ Codex_text.truncate_to_width
                   (Codex_history_render.tool_group_summary
                      group)
                   width ]
             else Codex_history_render.render_plain ~width cell
           in
           lead @ lines @ [ "" ])
    |> List.concat
  in
  let streaming =
    match app.chat.transcript.streaming with
    | None -> []
    | Some cell -> lead cell @ Codex_history_render.render_plain ~width cell
  in
  header @ cells @ streaming

(* Styled transcript lines plus per-cell row spans
   [start, stop) in transcript coordinates (lead blank
   through trailing blank), for copy-mode navigation. *)
let transcript_styled_lines_with_spans ~width ~version
    ~cwd_display ?(hide_warnings = false) ?(raw_mode = false)
    ?(raw_model = "") ?(hide_header = false) (app : Codex_app.t) :
    styled_line list * (int * int * int) list =
  let cwd =
    Codex_text.center_truncate_path cwd_display (max 1 (width - 5))
  in
  let header =
    if hide_header then []
    else if raw_mode then
      (* /raw: plain header for clean terminal selection *)
      [ pair_of_plain ("OpenAI Codex (v" ^ version ^ ")");
        pair_of_plain ("model: " ^ raw_model);
        pair_of_plain ("directory: " ^ cwd_display);
        pair_of_plain "" ]
    else
      [ pair_of_plain "";
        pair_of_spans
          [ span "  "; span ~style:accent_style ">_ ";
            span ~style:bold_style "OpenAI Codex";
            span ~style:dim_style (" (v" ^ version ^ ")") ];
        pair_of_spans
          [ span "     "; span ~style:dim_style cwd ] ]
      @ (if
           (Codex_session_supply.permission_state ())
             .permission_yolo
         then
           [ pair_of_spans
               [ span "  permissions: ";
                 span ~style:dim_style "YOLO mode" ] ]
         else [])
      @ [ pair_of_plain "" ]
  in
  let cell_lines cell =
    if raw_mode then
      (* Live wiring (close round C): /raw presentation
         delegates to the pinned history-cell main render
         state's cell_lines_for_mode + raw_lines_from_source
         (source verbatim, no prefix or style) and the
         adjacent state's user_raw_lines (controls stripped);
         cells without a source form keep the stripped
         plain rendering. *)
      let module Main = Codex_history_cell_main_render_state in
      let source_lines =
        match cell with
        | Codex_history_cell.User { message; _ } ->
            Some
              (Codex_history_transcript_adjacent_state
               .user_raw_lines message)
        | Codex_history_cell.Agent_message { text }
        | Codex_history_cell.Agent_streaming_tail { text }
        | Codex_history_cell.Proposed_plan { text }
        | Codex_history_cell.Plan_update { text }
        | Codex_history_cell.Notice { text }
        | Codex_history_cell.Warning { text }
        | Codex_history_cell.Session_info { text } ->
            Some (Main.raw_lines_from_source text)
        | Codex_history_cell.Reasoning { summary } ->
            Some (Main.raw_lines_from_source summary)
        | Codex_history_cell.Patch { summary } ->
            Some (Main.raw_lines_from_source summary)
        | Codex_history_cell.Patch_failure { message } ->
            Some (Main.raw_lines_from_source message)
        | Codex_history_cell.Web_search { query } ->
            Some (Main.raw_lines_from_source query)
        | Codex_history_cell.Approval_decision { label } ->
            Some (Main.raw_lines_from_source label)
        | Codex_history_cell.Exec _
        | Codex_history_cell.User_shell _ ->
            Some
              (Codex_style.lines_text
                 (Codex_history_render.render_cell_detailed
                    ~width cell))
        | _ -> None
      in
      let raw =
        match source_lines with
        | Some lines -> lines
        | None ->
            Codex_history_render.render_plain ~width cell
            |> List.map (fun line ->
                   let rec strip i =
                     if i < String.length line && line.[i] = ' '
                     then strip (i + 1)
                     else i
                   in
                   let start = strip 0 in
                   let rest =
                     String.sub line start
                       (String.length line - start)
                   in
                   if
                     String.length rest >= 4
                     && (String.sub rest 0 3 = "\xe2\x80\xa2"
                         || String.sub rest 0 3 = "\xe2\x80\xba")
                     && rest.[3] = ' '
                   then
                     String.sub rest 4 (String.length rest - 4)
                   else line)
      in
      Main.cell_lines_for_mode ~mode:Main.Raw
        ~rich:(Codex_history_render.render_plain ~width cell)
        ~raw
      |> List.map pair_of_plain
    else if app.overlay = Codex_app.Transcript then
      (* ctrl-t detailed presentation: exec cells expand
         to $ cmd / full output / result line *)
      Codex_history_render.render_cell_detailed ~width cell
      |> List.map pair_of_spans
    else
      Codex_history_render.render_cell ~width cell
      |> List.map pair_of_spans
  in
  let lead cell =
    match cell with
    | Codex_history_cell.User _
    | Codex_history_cell.Agent_message _
    | Codex_history_cell.Exec _
    | Codex_history_cell.Exec_group _
    | Codex_history_cell.Patch _
    | Codex_history_cell.Mcp_tool_call _
    | Codex_history_cell.Web_search _ ->
        [ pair_of_plain "" ]
    | _ -> []
  in
  let visible_cells =
    app.chat.transcript.committed
    |> List.mapi (fun i cell -> (i, cell))
    |> List.filter (fun (_, cell) ->
           not
             (hide_warnings
              && match cell with
                 | Codex_history_cell.Warning _ -> true
                 | _ -> false))
  in
  let lead_after prev cell =
    match (prev, cell) with
    | Some (Codex_history_cell.Session_info { text }),
      Codex_history_cell.Agent_message _
      when String.length text >= 26
           && String.sub text 0 26 = "<< Code review finished >>" ->
        []
    | Some
        ( Codex_history_cell.Exec _
        | Codex_history_cell.Exec_group _
        | Codex_history_cell.Patch _
        | Codex_history_cell.Mcp_tool_call _
        | Codex_history_cell.Web_search _ ),
      Codex_history_cell.Agent_message _ ->
        (* activity cell trailing blank is the only gap
           before the agent reply (oracle exec frame) *)
        []
    | _ -> lead cell
  in
  let is_turn_tip = function
    | Codex_history_cell.Session_info { text } ->
        String.length text > 11
        && String.sub text 0 11 = "  \xe2\x94\x94 Tip: "
    | _ -> false
  in
  let collapse =
    app.chat.collapse_turn_details && not raw_mode
    && app.overlay <> Codex_app.Transcript
  in
  let cell_groups =
    group_adjacent_tool_cells collapse
      (fun (_, cell) -> Codex_history_render.is_tool_cell cell)
      visible_cells
  in
  let cell_rows =
    cell_groups
    |> List.mapi (fun pos group ->
           let i, cell = List.hd group in
           let next_is_tip =
             match List.nth_opt cell_groups (pos + 1) with
             | Some ((_, next) :: _) -> is_turn_tip next
             | _ -> false
           in
           let prev =
             if pos = 0 then None
             else
               match List.nth_opt cell_groups (pos - 1) with
               | Some prev_group ->
                   Option.map snd
                     (List.nth_opt prev_group
                        (List.length prev_group - 1))
               | None -> None
           in
           let lines =
             if
               collapse
               && Codex_history_render.is_tool_cell cell
             then
               Codex_history_render.render_tool_group ~width
                 (List.map snd group)
               |> List.map pair_of_spans
             else cell_lines cell
           in
           ( i,
             lead_after prev cell @ lines
             @ (if next_is_tip then [] else [ pair_of_plain "" ]) ))
  in
  let cells = List.concat_map snd cell_rows in
  let spans =
    let _, spans =
      List.fold_left
        (fun (row, acc) (i, rows) ->
          let height = List.length rows in
          (row + height, (i, row, row + height) :: acc))
        (List.length header, []) cell_rows
    in
    List.rev spans
  in
  let streaming =
    match app.chat.transcript.streaming with
    | None -> []
    | Some cell -> lead cell @ cell_lines cell
  in
  (header @ cells @ streaming, spans)

let transcript_styled_lines ~width ~version ~cwd_display
    ?hide_warnings ?raw_mode ?raw_model ?hide_header app =
  fst
    (transcript_styled_lines_with_spans ~width ~version
       ~cwd_display ?hide_warnings ?raw_mode ?raw_model
       ?hide_header app)

let screen_of_app ~width ~height ~version ~cwd_display ~model_label
    ?bottom_override ?vim_label ?warning_label
    ?(hide_warnings = false) ?blossom ?above_composer
    ?hint_blank ?footer_override ?(raw_mode = false)
    ?(raw_model = "") ?(hide_header = false)
    ?status_cwd_display ?transcript_scroll ?highlight_span
    (app : Codex_app.t) =
  let width = max 10 width and height = max 5 height in
  let bottom, cursor_in_bottom, cursor_col =
    bottom_styled_lines ~width ~model_label
      ~cwd_display:
        (Option.value status_cwd_display ~default:cwd_display)
      ?bottom_override ?vim_label ?warning_label
      ?above_composer ?hint_blank ?footer_override
      ~max_height:(height - 1) app
  in
  let bottom = take_last (height - 1) bottom in
  let cursor_in_bottom =
    min cursor_in_bottom (max 0 (List.length bottom - 1))
  in
  let avail = max 0 (height - List.length bottom) in
  (* Transcript overlay (ctrl-t) keeps the header and
     composer; it reveals retained warning cells that
     the main view collapses into the f2 hint. *)
  let transcript =
    transcript_styled_lines ~width ~version ~cwd_display
      ~hide_warnings:(hide_warnings
                      && app.overlay <> Codex_app.Transcript)
      ~raw_mode ~raw_model ~hide_header app
  in
  let transcript, scroll_offset =
    let lines = List.map (pair_truncate ~width) transcript in
    (* copy toast replaces the transcript trailing blank
       row (oracle wrapped40 rel frame): dropping it
       keeps the content anchored when the toast row
       grows the bottom block *)
    let lines =
      match above_composer with
      | Some above
        when List.exists
               (fun line ->
                 contains_text line "Copy sent to terminal")
               above -> (
          match List.rev lines with
          | ("", _) :: rest -> List.rev rest
          | _ -> lines)
      | _ -> lines
    in
    match transcript_scroll with
    | Some scroll ->
        (* copy-mode reveal: explicit transcript offset *)
        let scroll =
          max 0 (min scroll (max 0 (List.length lines - 1)))
        in
        ( lines
          |> List.filteri (fun i _ -> i >= scroll && i < scroll + avail),
          scroll )
    | None ->
    if
      List.for_all
        (fun cell ->
          hide_warnings
          && match cell with
             | Codex_history_cell.Warning _ -> true
             | _ -> false)
        app.chat.transcript.committed
      && app.chat.transcript.streaming = None
      && app.overlay <> Codex_app.Transcript
      && bottom_override = None
    then
      (* header-only transcript stays top-anchored when a
         tall bottom panel (Mentions) covers the cwd row;
         picker overrides scroll the header (theme frame:
         >_ at row 0 when the panel is 21 rows) *)
      (List.filteri (fun i _ -> i < avail) lines, 0)
    else
      ( take_last avail lines,
        max 0 (List.length lines - avail) )
  in
  let bottom = List.map (pair_truncate ~width) bottom in
  let blank = ("", "") in
  let frame =
    (fun lines ->
      let len = List.length lines in
      if len >= height then take_last height lines
      else lines @ List.init (height - len) (fun _ -> blank))
      (transcript
       @ List.init (avail - List.length transcript) (fun _ -> blank)
       @ bottom)
  in
  let frame =
    match blossom with
    | None -> frame
    | Some (bx, by, _stage_width, blines, opacity) ->
        List.mapi
          (fun row (plain, styled) ->
            let j = row - by in
            if j < 0 || j >= List.length blines then (plain, styled)
            else
              let ink = List.nth blines j in
              if ink = "" then (plain, styled)
              else
                let padded =
                  String.make bx ' ' ^ ink
                in
                ( padded,
                  styled_of_spans
                    (span (String.make bx ' ')
                     :: (* dim only the ink runs, spaces
                           plain (oracle tall esc frame) *)
                     (let rec runs i acc =
                        if i >= String.length ink then
                          List.rev acc
                        else
                          let is_space = ink.[i] = ' ' in
                          let rec j k =
                            if
                              k < String.length ink
                              && (ink.[k] = ' ') = is_space
                            then j (k + 1)
                            else k
                          in
                          let stop = j i in
                          let text =
                            String.sub ink i (stop - i)
                          in
                          runs stop
                            ((if is_space || opacity >= 0.5 then
                                (* replay at full opacity:
                                   plain ink at the unknown
                                   colour level (oracle
                                   blossom10 mid esc frame);
                                   settled/fading ink dims *)
                                span text
                              else span ~style:dim_style text)
                             :: acc)
                      in
                      runs 0 [])) ))
          frame
  in
  let frame =
    match highlight_span with
    | None -> frame
    | Some (first, stop) ->
        (* copy-mode selection: bold+reverse over the
           target rows (oracle esc frame 1;7) *)
        List.mapi
          (fun row (plain, styled) ->
            let trow = row + scroll_offset in
            if row < avail && trow >= first && trow < stop then
              (plain, "\x1b[1;7m" ^ plain ^ "\x1b[0m")
            else (plain, styled))
          frame
  in
  {
    screen_lines = List.map fst frame;
    screen_styled_lines = List.map snd frame;
    screen_cursor_row = avail + cursor_in_bottom;
    screen_cursor_col = min cursor_col (width - 1);
  }

(* Paint one full-screen frame: sync-output bracket, hide
   cursor, home, clear+write each styled row, position
   cursor, show cursor. Matches the oracle frame byte
   class (2026 sync, 25l/25h, absolute rows, SGR spans
   with per-span reset). *)
let paint_screen screen =
  let buf = Buffer.create 4096 in
  Buffer.add_string buf Codex_terminal.sync_output_begin;
  Buffer.add_string buf Codex_terminal.hide_cursor;
  Buffer.add_string buf "\x1b[H";
  List.iteri
    (fun i line ->
      Buffer.add_string buf "\x1b[2K";
      Buffer.add_string buf line;
      if i < List.length screen.screen_styled_lines - 1 then
        Buffer.add_string buf "\r\n")
    screen.screen_styled_lines;
  Buffer.add_string buf
    (Printf.sprintf "\x1b[%d;%dH" (screen.screen_cursor_row + 1)
       (screen.screen_cursor_col + 1));
  Buffer.add_string buf Codex_terminal.show_cursor;
  Buffer.add_string buf Codex_terminal.sync_output_end;
  Buffer.contents buf

(* Build a screen from plain lines + a styler (onboarding,
   diff pager surfaces in the interactive loop). *)
let screen_of_styled ~height ~cursor_row ~cursor_col styled =
  let pairs =
    List.map
      (fun (plain, spans) -> (plain, styled_of_spans spans))
      styled
  in
  let frame =
    let len = List.length pairs in
    if len >= height then take_last height pairs
    else pairs @ List.init (height - len) (fun _ -> ("", ""))
  in
  {
    screen_lines = List.map fst frame;
    screen_styled_lines = List.map snd frame;
    screen_cursor_row = cursor_row;
    screen_cursor_col = cursor_col;
  }
