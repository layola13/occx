(* Chat composer state machine, pure logic.
   Upstream: codex-rs/tui/src/bottom_pane/chat_composer.rs
   (ChatComposer, InputResult, QueuedInputAction,
   ChatComposerConfig, LARGE_PASTE_CHAR_THRESHOLD = 1000,
   "[Pasted Content N chars]" placeholders, clear_for_ctrl_c)
   + chat_composer_history.rs (history recall) +
   chatwidget.rs PLACEHOLDER / SIDE_PLACEHOLDER.
   MAX_USER_INPUT_TEXT_CHARS = 1 << 20
   (codex-rs/protocol/src/user_input.rs).
   ococ reuse: lib/tui_input.ml (history/paste folding
   semantics proven there; codex thresholds differ and are
   transcribed here), lib/mini.ml footer prompt rendering at
   wiring time.
   Second pass: popups in Codex_mentions, paste-burst in
   Codex_paste_burst, vim in Codex_vim.
   STUB: image chips, voice strip —
   upstream bottom_pane/chat_composer.rs, mentions_v2/. *)

let placeholder = "Ask Codex to do anything"
let side_placeholder = "Ask a follow-up question"
let subagent_placeholder = "Viewing sub-agent \xe2\x80\x94 direct input is disabled"
let large_paste_char_threshold = 1000
let max_user_input_text_chars = 1 lsl 20

let user_input_too_large_message actual_chars =
  Printf.sprintf
    "Message exceeds the maximum length of %d characters (%d provided)."
    max_user_input_text_chars actual_chars

type queued_action =
  | Plain
  | Literal (* keep command prefixes literal *)
  | Parse_slash
  | Persistent_command
  | Run_shell

(* InputResult (text_elements omitted first pass: STUB
   atomic elements, upstream textarea.rs TextElement). *)
type input_result =
  | Submitted of string
  | Queued of string * queued_action
  | Command of Codex_slash.command
  | Command_with_args of Codex_slash.command * string
  | Parent_owned_input_blocked
  | None_

type config = {
  popups_enabled : bool;
  slash_commands_enabled : bool;
  shell_commands_enabled : bool;
  image_paste_enabled : bool;
  blockquote_paste_enabled : bool;
  trim_submission : bool;
  reset_vim_on_submission : bool;
  undo_enabled : bool;
}

let default_config =
  {
    popups_enabled = true;
    slash_commands_enabled = true;
    shell_commands_enabled = true;
    image_paste_enabled = true;
    blockquote_paste_enabled = true;
    trim_submission = true;
    reset_vim_on_submission = true;
    undo_enabled = true;
  }

let plain_text_config =
  {
    popups_enabled = false;
    slash_commands_enabled = false;
    shell_commands_enabled = false;
    image_paste_enabled = false;
    blockquote_paste_enabled = true;
    trim_submission = true;
    reset_vim_on_submission = true;
    undo_enabled = false;
  }

type t = {
  config : config;
  editor : Codex_textarea.t;
  placeholder_text : string;
  (* (placeholder label, original text) for large pastes *)
  pending_pastes : (string * string) list;
  history : string list; (* newest first *)
  history_index : int option; (* None = editing draft *)
  draft_saved : string; (* draft stashed while browsing *)
  shell_mode : bool; (* leading '!' *)
  is_task_running : bool;
  queue_submissions : bool;
}

let create ?(config = default_config) () =
  {
    config;
    editor = Codex_textarea.empty;
    placeholder_text = placeholder;
    pending_pastes = [];
    history = [];
    history_index = None;
    draft_saved = "";
    shell_mode = false;
    is_task_running = false;
    queue_submissions = false;
  }

let text t = t.editor.Codex_textarea.text
let is_empty t = Codex_textarea.is_empty t.editor

(* Expand "[Pasted Content N chars]" placeholders back to the
   original pasted text on submission. *)
let expand_pastes t s =
  List.fold_left
    (fun acc (label, original) ->
      let n = String.length label and m = String.length acc in
      let buf = Buffer.create m in
      let i = ref 0 in
      while !i < m do
        if !i + n <= m && String.sub acc !i n = label then (
          Buffer.add_string buf original;
          i := !i + n)
        else (
          Buffer.add_char buf acc.[!i];
          incr i)
      done;
      Buffer.contents buf)
    s t.pending_pastes

(* Paste: >1000 chars becomes an atomic placeholder;
   numbering: first paste of a size is "[Pasted Content N
   chars]", repeats get a suffix (upstream doc comment). *)
let paste t s =
  let chars = Codex_textarea.char_count s in
  if chars <= large_paste_char_threshold then
    { t with editor = Codex_textarea.insert t.editor s }
  else
    let base = Printf.sprintf "[Pasted Content %d chars]" chars in
    let existing =
      List.length
        (List.filter
           (fun (label, _) ->
             label = base
             || (String.length label > String.length base
                 && String.sub label 0 (String.length base) = base))
           t.pending_pastes)
    in
    let label =
      if existing = 0 then base
      else Printf.sprintf "%s #%d" base (existing + 1)
    in
    {
      t with
      editor = Codex_textarea.insert t.editor label;
      pending_pastes = t.pending_pastes @ [ (label, s) ];
    }

let record_history t entry =
  if entry = "" then t
  else
    match t.history with
    | h :: _ when h = entry -> t (* suppress consecutive dup *)
    | _ -> { t with history = entry :: t.history }

(* History recall: Up at first line / Ctrl+P handled by
   caller deciding; here the pure index transitions.
   Browsing stashes the current draft and restores it when
   moving past the newest entry. *)
let history_previous t =
  match t.history with
  | [] -> t
  | _ ->
      let idx =
        match t.history_index with
        | None -> 0
        | Some i -> min (i + 1) (List.length t.history - 1)
      in
      let draft_saved =
        match t.history_index with None -> text t | Some _ -> t.draft_saved
      in
      {
        t with
        history_index = Some idx;
        draft_saved;
        editor =
          Codex_textarea.set_text t.editor (List.nth t.history idx);
      }

let history_next t =
  match t.history_index with
  | None -> t
  | Some 0 ->
      {
        t with
        history_index = None;
        editor = Codex_textarea.set_text t.editor t.draft_saved;
      }
  | Some i ->
      {
        t with
        history_index = Some (i - 1);
        editor =
          Codex_textarea.set_text t.editor (List.nth t.history (i - 1));
      }

(* clear_for_ctrl_c: clears draft, returns cleared text for
   history recording; pending pastes of the cleared draft are
   dropped with it (numbering then reuses, upstream test
   large_paste_numbering_reuses_after_ctrl_c_clear). *)
let clear_for_ctrl_c t =
  if is_empty t then (t, None)
  else
    let cleared = text t in
    let t = record_history t cleared in
    ( { t with
        editor = Codex_textarea.clear t.editor;
        pending_pastes = [];
        history_index = None;
        shell_mode = false;
      },
      Some cleared )

(* Submission classification. [queue] = Tab while running
   (composer.queue binding); Enter submits. Slash commands
   parse only when enabled and text starts with '/'; '!'
   shell mode when enabled. Oversize input is rejected with
   upstream wording. *)
type submit_outcome =
  | Result of t * input_result
  | Too_large of string

let submit ?(queue = false) t =
  let raw = expand_pastes t (text t) in
  let trimmed = if t.config.trim_submission then String.trim raw else raw in
  let chars = Codex_textarea.char_count trimmed in
  if chars > max_user_input_text_chars then
    Too_large (user_input_too_large_message chars)
  else if trimmed = "" then Result (t, None_)
  else
    let t = record_history t (text t) in
    let t =
      { t with
        editor = Codex_textarea.clear t.editor;
        pending_pastes = [];
        history_index = None;
        shell_mode = false;
      }
    in
    let result =
      if t.config.shell_commands_enabled
         && String.length trimmed > 0 && trimmed.[0] = '!'
      then
        let cmd =
          String.trim (String.sub trimmed 1 (String.length trimmed - 1))
        in
        if queue || t.is_task_running then Queued (cmd, Run_shell)
        else Submitted ("!" ^ cmd)
      else if t.config.slash_commands_enabled then
        match Codex_slash.parse_input trimmed with
        | Codex_slash.Bare c -> Command c
        | Codex_slash.With_args (c, args) -> Command_with_args (c, args)
        | Codex_slash.Unknown _ | Codex_slash.Not_a_command ->
            if queue then Queued (trimmed, Plain) else Submitted trimmed
      else if queue then Queued (trimmed, Plain)
      else Submitted trimmed
    in
    Result (t, result)

(* Key dispatch first pass: submit/queue/history-search
   bindings from composer keymap, editor actions delegated,
   Up/Down at buffer edges browse history. Ctrl+C / Esc /
   '?' shortcut overlay are owned by chatwidget/bottom pane
   (see codex_chatwidget). *)
let handle_key t (ev : Codex_key.event) =
  let open Codex_key in
  if action_pressed "composer" "submit" ev then
    match submit t with
    | Result (t', r) -> (t', r)
    | Too_large _ -> (t, None_)
  else if action_pressed "composer" "queue" ev && t.is_task_running then
    match submit ~queue:true t with
    | Result (t', r) -> (t', r)
    | Too_large _ -> (t, None_)
  else if action_pressed "composer" "undo" ev && t.config.undo_enabled
  then ({ t with editor = Codex_textarea.undo t.editor }, None_)
  else if action_pressed "composer" "redo" ev && t.config.undo_enabled
  then ({ t with editor = Codex_textarea.redo t.editor }, None_)
  else if ev.code = Up
          && Codex_textarea.line_start (text t) t.editor.cursor = 0
  then (history_previous t, None_)
  else if ev.code = Down
          && Codex_textarea.line_end (text t) t.editor.cursor
             = String.length (text t)
  then (history_next t, None_)
  else
    match Codex_textarea.handle_key t.editor ev with
    | Some editor -> ({ t with editor; history_index = t.history_index }, None_)
    | None -> (t, None_)
