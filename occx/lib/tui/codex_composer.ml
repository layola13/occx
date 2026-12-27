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
   Second pass: popup triggers in Codex_mentions,
   paste-burst in Codex_paste_burst, vim in Codex_vim.
   Depth pass: popup state machine wired here (slash/@/$
   open-filter-navigate-accept, Esc dismisses and records
   the dismissed token so it does not reopen for the same
   token, upstream popup_state.rs DismissedToken), Ctrl+R
   reverse history search (history_search.rs), [Image #N]
   atomic chips (attachment_state.rs), large-paste label
   as an atomic textarea element.
   Remaining: voice strip, mentions_v2 connector sources —
   bottom_pane/chat_composer.rs, mentions_v2/. *)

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

(* InputResult; atomic elements live in Codex_textarea
   (textarea.rs TextElement), labels stay in the text. *)
type input_result =
  | Submitted of string
  | Queued of string * queued_action
  | Command of Codex_slash.command
  | Command_with_args of Codex_slash.command * string
  | Unknown_command of string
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

(* Active completion popup (popup_state.rs ActivePopup,
   MAX_POPUP_ROWS = 8 in popup_consts.rs). Entries are
   (value, description); value is the command name / file
   path / skill name inserted on accept. *)
let max_popup_rows = 8

type popup = {
  popup_kind : Codex_mentions.popup_kind;
  popup_query : string;
  popup_start : int; (* byte offset of trigger char *)
  popup_entries : (string * string option) list;
  popup_selected : int;
  popup_window_start : int;
    (* stateful list window: scrolls only when the
       selection leaves the visible rows *)
}

(* Ctrl+R reverse history search session
   (chat_composer/history_search.rs): query typed in the
   footer, matches previewed in the composer, Enter accepts
   the preview as draft, Esc/Ctrl+C restores the saved
   draft. *)
type history_search = {
  hs_query : string;
  hs_saved_draft : string;
  hs_saved_cursor : int;
  hs_match_index : int; (* into unique matches, newest first *)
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
  blocks_direct_input : bool; (* parent-owned thread *)
  popup : popup option;
  (* token dismissed with Esc: (start, query); the popup
     stays closed while the token is unchanged *)
  dismissed_token : (int * string) option;
  file_candidates : string list; (* supplied by file search *)
  skill_candidates : (string * string option) list;
  slash_visible : string list option;
    (* feature/config-gated visible slash commands;
       None = every built-in (oracle hides e.g. daybreak
       and setup-default-sandbox by default) *)
  image_count : int; (* [Image #N] chips attached *)
  history_search : history_search option;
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
    blocks_direct_input = false;
    popup = None;
    dismissed_token = None;
    file_candidates = [];
    skill_candidates = [];
    slash_visible = None;
    image_count = 0;
    history_search = None;
  }

let popup_active t = t.popup <> None || t.history_search <> None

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
  (* blockquote paste (blockquote_paste_tests.rs): pasting
     multiline text on a "> " line quotes every following
     line and ends the quote with a blank line, so the
     next typed text starts a new block.  Shell mode and
     non-quote lines paste literally. *)
  let s, quoted_suffix =
    let txt = text t in
    let line_start =
      Codex_textarea.line_start txt t.editor.cursor
    in
    let prefix =
      String.sub txt line_start (t.editor.cursor - line_start)
    in
    let normalize s =
      let buf = Buffer.create (String.length s) in
      let i = ref 0 in
      while !i < String.length s do
        if s.[!i] = '\r' then (
          Buffer.add_char buf '\n';
          if !i + 1 < String.length s && s.[!i + 1] = '\n' then
            incr i)
        else Buffer.add_char buf s.[!i];
        incr i
      done;
      Buffer.contents buf
    in
    let normalized = normalize s in
    if
      t.config.blockquote_paste_enabled
      && (not t.shell_mode)
      && String.length prefix >= 2
      && String.sub prefix 0 2 = "> "
      && String.contains normalized '\n'
      && normalized.[0] <> '\n'
    then
      let lines = String.split_on_char '\n' normalized in
      let lines =
        match List.rev lines with
        | "" :: rest -> List.rev rest
        | _ -> lines
      in
      let quoted =
        match lines with
        | [] -> ""
        | first :: rest ->
            first
            ^ String.concat ""
                (List.map (fun line -> "\n> " ^ line) rest)
      in
      (quoted, "\n\n")
    else (s, "")
  in
  let chars = Codex_textarea.char_count s in
  if chars <= large_paste_char_threshold then
    { t with
      editor = Codex_textarea.insert t.editor (s ^ quoted_suffix) }
  else
    let base = Printf.sprintf "[Pasted Content %d chars]" chars in
    (* Numbering continues past the highest surviving
       suffix: deleting the first of two same-size pastes
       leaves " #2", and the next paste is " #3", never a
       reused " #2" (large_paste_numbering_continues...).
       Only when none survive does numbering restart. *)
    let highest =
      List.fold_left
        (fun acc (label, _) ->
          if label = base then max acc 1
          else if
            String.length label > String.length base + 2
            && String.sub label 0 (String.length base) = base
            && String.sub label (String.length base) 2 = " #"
          then
            match
              int_of_string_opt
                (String.sub label (String.length base + 2)
                   (String.length label - String.length base - 2))
            with
            | Some n -> max acc n
            | None -> acc
          else acc)
        0 t.pending_pastes
    in
    let label =
      if highest = 0 then base
      else Printf.sprintf "%s #%d" base (highest + 1)
    in
    let editor =
      Codex_textarea.insert_element t.editor
        Codex_textarea.Paste_chip label
    in
    let editor =
      if quoted_suffix = "" then editor
      else Codex_textarea.insert editor quoted_suffix
    in
    { t with
      editor;
      pending_pastes = t.pending_pastes @ [ (label, s) ] }

(* [Image #N] chip (attachment_state.rs): atomic element,
   numbering follows attachment order. *)
let attach_image t =
  if not t.config.image_paste_enabled then t
  else
    let n = t.image_count + 1 in
    let label = Printf.sprintf "[Image #%d]" n in
    let editor =
      if Codex_textarea.is_empty t.editor
         || (let txt = text t in
             txt.[String.length txt - 1] = ' '
             || txt.[String.length txt - 1] = '\n')
      then t.editor
      else Codex_textarea.insert t.editor " "
    in
    { t with
      editor =
        Codex_textarea.insert_element editor Codex_textarea.Image_chip
          label;
      image_count = n }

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

(* parent_owned_command_is_allowed (chat_composer.rs):
   export/title/statusline/rc always; the listed local
   commands only with empty args.  Everything else on a
   parent-owned thread is blocked, never submitted. *)
let parent_owned_command_is_allowed command args =
  if
    List.mem command [ "export"; "title"; "statusline"; "rc" ]
  then true
  else
    args = ""
    && List.mem command
         [ "feedback"; "new"; "clear"; "resume"; "app"; "side";
           "btw"; "agents"; "subagents"; "vim"; "keymap";
           "config"; "setup-default-sandbox"; "experimental";
           "memories"; "quit"; "exit"; "logout"; "copy"; "raw";
           "diff"; "mention"; "skills"; "import"; "hooks";
           "status"; "warnings"; "daemon"; "usage"; "ide";
           "debug-config"; "theme"; "pets"; "ps"; "stop";
           "memory-drop"; "memory-update"; "mcp"; "apps";
           "plugins"; "rollout" ]

let submit ?(queue = false) t =
  let raw = expand_pastes t (text t) in
  let parent_owned_blocked =
    t.blocks_direct_input
    &&
    let trimmed =
      Codex_markdown_table_render.trim_whitespace raw
    in
    match Codex_slash.parse_input trimmed with
    | Codex_slash.Bare c ->
        not (parent_owned_command_is_allowed c.command "")
    | Codex_slash.With_args (c, args) ->
        not (parent_owned_command_is_allowed c.command args)
    | _ -> true
  in
  if parent_owned_blocked then
    Result (t, Parent_owned_input_blocked)
  else if
    (* reject_slash_command_if_unavailable: DuringTask::Disable
       commands are refused while a task runs; the draft is
       retained and nothing is dispatched (fail-closed). *)
    t.is_task_running && t.config.slash_commands_enabled
    &&
    let trimmed =
      Codex_markdown_table_render.trim_whitespace raw
    in
    match Codex_slash.parse_input trimmed with
    | Codex_slash.Bare c -> c.during_task = Codex_slash.Disable
    | Codex_slash.With_args (c, _) ->
        c.during_task = Codex_slash.Disable
    | _ -> false
  then Result (t, None_)
  else
  let trimmed = if t.config.trim_submission then Codex_markdown_table_render.trim_whitespace raw else raw in
  let chars = Codex_textarea.char_count trimmed in
  if chars > max_user_input_text_chars then
    Too_large (user_input_too_large_message chars)
  else if trimmed = "" then Result (t, None_)
  else
    let was_shell_mode = t.shell_mode in
    let t = record_history t (text t) in
    let t =
      { t with
        editor = Codex_textarea.clear t.editor;
        pending_pastes = [];
        history_index = None;
        shell_mode = false;
        popup = None;
        dismissed_token = None;
        image_count = 0;
        history_search = None;
      }
    in
    let result =
      if t.config.shell_commands_enabled && was_shell_mode
         && String.length trimmed > 0 && trimmed.[0] = '!'
      then
        let cmd =
          Codex_markdown_table_render.trim_whitespace (String.sub trimmed 1 (String.length trimmed - 1))
        in
        if queue || t.is_task_running then Queued (cmd, Run_shell)
        else Submitted ("!" ^ cmd)
      else if t.config.slash_commands_enabled then
        match Codex_slash.parse_input trimmed with
        | Codex_slash.Bare c ->
            if queue then Queued (trimmed, Parse_slash) else Command c
        | Codex_slash.With_args (c, args) ->
            if queue then Queued (trimmed, Parse_slash)
            else Command_with_args (c, args)
        | Codex_slash.Unknown name ->
            if
              String.contains name '/'
              || (String.length raw > 0
                  && (raw.[0] = ' ' || raw.[0] = '\t'))
            then
              (* validate_submission: a slash path or a
                 leading-space draft is literal text, not a
                 command error *)
              if queue then Queued (trimmed, Plain)
              else Submitted trimmed
            else if queue then
              (* tab_queues_slash_led_prompts...: slash-led
                 input queues as ParseSlash without
                 validation, even unknown commands *)
              Queued (trimmed, Parse_slash)
            else
              (* oracle: unrecognized-command notice, draft
                 retained as "/ name"; never a model prompt *)
              Unknown_command name
        | Codex_slash.Not_a_command ->
            if queue then
              (* a leading-space bang queues Literal, never
                 RunShell (tab_queues_bang_shell_prompts...) *)
              if
                String.length trimmed > 0 && trimmed.[0] = '!'
                && not was_shell_mode
              then Queued (trimmed, Literal)
              else Queued (trimmed, Plain)
            else Submitted trimmed
      else if queue then Queued (trimmed, Plain)
      else Submitted trimmed
    in
    Result (t, result)

(* --- popup state machine (sync_popups upstream: recompute
   after every key) --- *)
let popup_entries_for t (trig : Codex_mentions.trigger) =
  match trig.kind with
  | Codex_mentions.Slash_popup ->
      if not t.config.slash_commands_enabled then []
      else
        Codex_mentions.slash_entries trig.query
        |> List.filter (fun (c : Codex_slash.command) ->
               (* oracle popup hides gated/debug/usage even
                  when root supplies them (tui8 slash probes:
                  /us no matches, /usage no popup) *)
               (not
                  (List.mem c.command
                     [ "daybreak"; "apps"; "rc"; "dot";
                       "persistent"; "voice";
                       "setup-default-sandbox"; "rollout";
                       "test-approval"; "debug-m-drop";
                       "debug-m-update"; "usage" ]))
               &&
               match t.slash_visible with
               | Some visible -> List.mem c.command visible
               | None ->
                   (* default BuiltinCommandFlags all off
                      (slash_commands.rs builtins_for_input +
                      commands_for_popup): feature-gated and
                      debug commands hidden until the
                      integrator supplies the visible set *)
                   not
                     (List.mem c.command
                        [ "daybreak"; "setup-default-sandbox";
                          "plan"; "apps"; "plugins"; "usage";
                          "goal"; "persistent"; "pets"; "dot";
                          "worktree"; "voice" ]
                      || (String.length c.command >= 5
                          && String.sub c.command 0 5 = "debug")))
        |> List.map (fun (c : Codex_slash.command) ->
               (c.command, Some c.description))
  | Codex_mentions.File_popup ->
      let files =
        if trig.query = "" then []
        else
          Codex_mentions.file_entries trig.query t.file_candidates
          |> List.map (fun p -> (p, None))
      in
      if files <> [] then files
      else
        (* oracle Mentions panel default rows: bundled
           skills, shown before any file search result *)
        [ ("Image Gen", Some "Generate or edit images for websites, games, and more");
          ("OpenAI Docs", Some "OpenAI and Codex docs for models, skills, tasks, and more");
          ("Review Agent", Some "Find actionable bugs in code changes");
          ("Skill Creator", Some "Create or update a skill");
          ("Skill Installer", Some "Install curated skills from openai/skills or other repositories") ]
        |> List.filter (fun (name, _) ->
               trig.query = ""
               || Codex_picker.fuzzy_score trig.query name <> None)
  | Codex_mentions.Skill_popup ->
      (if t.skill_candidates = [] then
         [ ("Image Gen", Some "Generate or edit images for websites, games, and more");
           ("OpenAI Docs", Some "OpenAI and Codex docs for models, skills, tasks, and more");
           ("Review Agent", Some "Find actionable bugs in code changes");
           ("Skill Creator", Some "Create or update a skill");
           ("Skill Installer", Some "Install curated skills from openai/skills or other repositories") ]
       else t.skill_candidates)
      |> List.filter_map (fun (name, desc) ->
             match Codex_picker.fuzzy_score trig.query name with
             | Some s -> Some (s, (name, desc))
             | None -> None)
      |> List.sort (fun (a, _) (b, _) -> compare b a)
      |> List.map snd

(* Dismissed-token identity (popup_state.rs DismissedToken):
   a dismissed popup stays hidden for that token occurrence
   only; identical later occurrences are distinct.  Complete
   occurrences are delimited by whitespace or atomic element
   edges; bare nested sigils do not delimit. *)
let complete_token_occurrences_before (editor : Codex_textarea.t)
    token before =
  let text = editor.Codex_textarea.text in
  let n = String.length token in
  if n = 0 then 0
  else
    let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
    let count = ref 0 in
    let i = ref 0 in
    while !i + n <= before && !i + n <= String.length text do
      if String.sub text !i n = token then (
        let start = !i and stop = !i + n in
        let starts_boundary =
          start = 0 || is_ws text.[start - 1]
          || List.exists
               (fun (el : Codex_textarea.element) ->
                 el.el_start + el.el_len = start)
               editor.elements
        in
        let ends_boundary =
          stop >= String.length text || is_ws text.[stop]
          || List.exists
               (fun (el : Codex_textarea.element) ->
                 el.el_start = stop)
               editor.elements
        in
        if starts_boundary && ends_boundary then incr count;
        i := !i + 1)
      else i := !i + 1
    done;
    !count

type dismissed_occurrence = {
  d_query : string;
  d_token : string;
  d_occurrence : int;
}

let make_dismissed_occurrence (editor : Codex_textarea.t) start
    len query =
  let token = String.sub editor.Codex_textarea.text start len in
  { d_query = query;
    d_token = token;
    d_occurrence =
      complete_token_occurrences_before editor token start }

let dismissed_occurrence_matches (editor : Codex_textarea.t)
    dismissed start len query =
  dismissed.d_query = query
  && start + len <= String.length editor.Codex_textarea.text
  && String.sub editor.Codex_textarea.text start len
     = dismissed.d_token
  && complete_token_occurrences_before editor dismissed.d_token
       start
     = dismissed.d_occurrence

let sync_popup t =
  (* upstream sync_popup_state: completion suspended
     during shell input (oracle: "$HOME" in a ! command
     must not open the skill popup and eat the name) *)
  if
    (not t.config.popups_enabled)
    || t.history_search <> None || t.shell_mode
  then
    { t with popup = None }
  else
    match
      Codex_mentions.detect ~text:(text t) ~cursor:t.editor.cursor
    with
    | None -> { t with popup = None; dismissed_token = None }
    | Some trig ->
        if t.dismissed_token = Some (trig.start, trig.query) then
          { t with popup = None }
        else
          let entries = popup_entries_for t trig in
          if
            entries = []
            && not
                 (trig.kind = Codex_mentions.Slash_popup
                  && trig.query <> ""
                  && Codex_mentions.slash_no_matches trig.query)
          then { t with popup = None }
          else
            let selected, window_start =
              match t.popup with
              | Some p
                when p.popup_kind = trig.kind
                     && p.popup_start = trig.start
                     && p.popup_query = trig.query ->
                  (* preserve below via the general arm *)
                  let selected =
                    if p.popup_selected < 0 then -1
                    else
                      max 0
                        (min p.popup_selected
                           (List.length entries - 1))
                  in
                  let start =
                    if selected < p.popup_window_start then
                      max 0 selected
                    else if
                      selected
                      >= p.popup_window_start + max_popup_rows
                    then selected - max_popup_rows + 1
                    else p.popup_window_start
                  in
                  (selected, start)
              | _ when
                  trig.kind = Codex_mentions.Slash_popup
                  &&
                  match entries with
                  | (name, _) :: _ ->
                      List.mem name [ "exit"; "quit"; "logout" ]
                      && String.lowercase_ascii trig.query <> name
                  | [] -> false ->
                  (* shutdown commands require a full name or
                     explicit navigation (command_popup.rs):
                     no implicit selection, Enter must not
                     dispatch them from a prefix *)
                  (-1, 0)
              | _ -> (0, 0)
            in
            { t with
              popup =
                Some
                  { popup_kind = trig.kind;
                    popup_query = trig.query;
                    popup_start = trig.start;
                    popup_entries = entries;
                    popup_selected = selected;
                    popup_window_start = window_start } }

let popup_move t delta =
  match t.popup with
  | None -> t
  | Some p ->
      let n = List.length p.popup_entries in
      let selected =
        if p.popup_selected < 0 then
          if delta > 0 then 0 else n - 1
        else max 0 (min (n - 1) (p.popup_selected + delta))
      in
      let window_start =
        if selected < p.popup_window_start then selected
        else if selected >= p.popup_window_start + max_popup_rows
        then selected - max_popup_rows + 1
        else p.popup_window_start
      in
      { t with
        popup =
          Some
            { p with
              popup_selected = selected;
              popup_window_start = window_start } }

let popup_dismiss t =
  match t.popup with
  | None -> t
  | Some p ->
      { t with
        popup = None;
        dismissed_token = Some (p.popup_start, p.popup_query) }

(* Accept the selected entry: replace the token with the
   completion (slash "/name ", file "@path ", skill
   "$name "); file/skill mentions become atomic elements. *)
let popup_accept t =
  match t.popup with
  | None -> t
  | Some p -> (
      let chosen =
        if p.popup_selected >= 0 then
          List.nth_opt p.popup_entries p.popup_selected
        else
          (* unselected_tab_completion: a lone shutdown
             command completes as text on Tab only *)
          match p.popup_entries with
          | [ (name, _) as entry ]
            when List.mem name [ "exit"; "quit"; "logout" ] ->
              Some entry
          | _ -> None
      in
      match chosen with
      | None -> { t with popup = None }
      | Some (value, _) ->
          let trig : Codex_mentions.trigger =
            { kind = p.popup_kind; query = p.popup_query;
              start = p.popup_start }
          in
          let new_text, cursor =
            if p.popup_kind = Codex_mentions.Slash_popup then
              (* slash_input.rs completion: shutdown commands
                 preserve text after the cursor without
                 adding a space; inline-arg commands preserve
                 the draft tail and land at its end; other
                 commands drop the tail.  A tail that merely
                 completes the command name is consumed. *)
              let tail =
                String.sub (text t) t.editor.cursor
                  (String.length (text t) - t.editor.cursor)
              in
              let shutdown =
                List.mem value [ "exit"; "quit"; "logout" ]
              in
              let inline_args =
                match Codex_slash.of_string value with
                | Some c -> c.Codex_slash.supports_inline_args
                | None -> false
              in
              let name = "/" ^ value in
              if
                shutdown
                && tail <> ""
                && (let token =
                      let rec stop i =
                        if
                          i >= String.length (text t)
                          || (text t).[i] = ' '
                          || (text t).[i] = '\n'
                        then i
                        else stop (i + 1)
                      in
                      String.sub (text t) 0 (stop 0)
                    in
                    token <> name
                    && not
                         (String.length name
                          >= String.length token
                          && String.sub name 0
                               (String.length token)
                             = token))
              then (text t, t.editor.cursor)
              else if shutdown then
                if tail = "" then (name ^ " ", String.length name + 1)
                else if tail = " " then
                  (name ^ " ", String.length name + 1)
                else (name ^ tail, String.length name)
              else if
                inline_args && tail <> ""
                && name <> String.sub (text t) 0
                     (min (String.length (text t))
                        (String.length name))
                   || (inline_args && tail <> ""
                       && String.length (text t)
                          > String.length name
                       && (text t).[String.length name] = ' ')
              then
                let completed =
                  if tail.[0] = ' ' || tail.[0] = '\n' then
                    name ^ tail
                  else name ^ " " ^ tail
                in
                (completed, String.length completed)
              else (name ^ " ", String.length name + 1)
            else
              Codex_mentions.apply_completion ~text:(text t)
                ~cursor:t.editor.cursor trig value
          in
          let editor =
            { (Codex_textarea.set_text t.editor new_text) with
              cursor }
          in
          let editor =
            match p.popup_kind with
            | Codex_mentions.File_popup | Codex_mentions.Skill_popup ->
                (* mark the inserted mention (without trailing
                   space) atomic *)
                let label_len =
                  String.length value + 1 (* trigger char *)
                in
                let el : Codex_textarea.element =
                  { el_start = p.popup_start;
                    el_len = label_len;
                    el_kind =
                      (if p.popup_kind = Codex_mentions.File_popup
                       then Codex_textarea.Mention_chip
                       else Codex_textarea.Skill_chip);
                    el_label =
                      String.sub new_text p.popup_start label_len }
                in
                { editor with
                  elements =
                    List.sort
                      (fun a b ->
                        compare a.Codex_textarea.el_start
                          b.Codex_textarea.el_start)
                      (el :: editor.elements) }
            | Codex_mentions.Slash_popup -> editor
          in
          { t with editor; popup = None; dismissed_token = None })

(* Visible popup rows: at most MAX_POPUP_ROWS around the
   selection (command_popup.rs / file_search_popup.rs).
   The description column is dynamic: two spaces past the
   longest visible label (oracle slash frame: labels
   /model../approve put descriptions at column 17; a
   single /model match puts it at column 9), and long
   descriptions wrap under the description column. *)
let popup_lines ?(width = 80) t =
  match t.popup with
  | None -> []
  | Some p when p.popup_entries = [] -> [ "no matches" ]
  | Some p ->
      let n = List.length p.popup_entries in
      let start =
        if n <= max_popup_rows then 0
        else
          max 0
            (min p.popup_window_start (n - max_popup_rows))
      in
      let visible =
        p.popup_entries
        |> List.mapi (fun i e -> (i, e))
        |> List.filter (fun (i, _) ->
               i >= start && i < start + max_popup_rows)
      in
      let label_of value =
        match p.popup_kind with
        | Codex_mentions.Slash_popup -> "/" ^ value
        | Codex_mentions.File_popup -> value
        | Codex_mentions.Skill_popup -> value
      in
      let label_width =
        List.fold_left
          (fun acc (_, (value, _)) ->
            max acc (Codex_text.display_width (label_of value)))
          0 visible
      in
      let desc_of desc =
        match (p.popup_kind, desc) with
        | Codex_mentions.Skill_popup, Some d -> Some ("[Skill] " ^ d)
        | _, d -> d
      in
      let rows =
        visible
        |> List.concat_map (fun (i, (value, desc)) ->
             let desc = desc_of desc in
             let marker =
               if i = p.popup_selected then "\xe2\x80\xba " else "  "
             in
             let label = label_of value in
             match desc with
             | None ->
                 [ Codex_text.truncate_to_width (marker ^ label) width ]
             | Some d ->
                 let first_indent =
                   marker
                   ^ Codex_text.pad_to_width label (label_width + 2)
                 in
                 let rest_indent =
                   String.make (Codex_text.display_width first_indent) ' '
                 in
                 if p.popup_kind = Codex_mentions.Skill_popup
                 then
                   (* skill rows are single-line truncated
                      (oracle /skills list frame) *)
                   [ Codex_text.truncate_to_width
                       (first_indent ^ d) width ]
                 else
                   Codex_text.wrap_text
                     {
                       (Codex_text.wrap_options width) with
                       initial_indent = first_indent;
                       subsequent_indent = rest_indent;
                     }
                     d)
      in
      if p.popup_kind = Codex_mentions.Skill_popup then
        rows @ [ ""; "  enter insert \xc2\xb7 esc close" ]
      else rows

(* --- Ctrl+R history search --- *)
let hs_matches t query =
  if query = "" then []
  else
    (* chat_composer_history search: case-insensitive
       substring (upstream unicode lowercase; ascii here) *)
    let query = String.lowercase_ascii query in
    let seen = ref [] in
    List.filter
      (fun entry ->
        if List.mem entry !seen then false
        else (
          seen := entry :: !seen;
          let entry = String.lowercase_ascii entry in
          let rec contains i =
            i + String.length query <= String.length entry
            && (String.sub entry i (String.length query) = query
                || contains (i + 1))
          in
          contains 0))
      t.history

let hs_preview t hs =
  match List.nth_opt (hs_matches t hs.hs_query) hs.hs_match_index with
  | Some entry ->
      { t with editor = Codex_textarea.set_text t.editor entry }
  | None ->
      (* no match: restore the saved draft preview while the
         search stays open (history_search.rs) *)
      if hs.hs_query = "" then t
      else
        { t with
          editor =
            { (Codex_textarea.set_text t.editor hs.hs_saved_draft)
              with
              cursor = hs.hs_saved_cursor } }

let begin_history_search t =
  { t with
    popup = None;
    history_search =
      Some
        { hs_query = "";
          hs_saved_draft = text t;
          hs_saved_cursor = t.editor.cursor;
          hs_match_index = 0 } }

let hs_cancel t hs =
  { t with
    history_search = None;
    editor =
      { (Codex_textarea.set_text t.editor hs.hs_saved_draft) with
        cursor = hs.hs_saved_cursor } }

let handle_history_search_key t hs (ev : Codex_key.event) =
  let open Codex_key in
  if ev.code = Esc || ev = with_ctrl (Char 'c') then
    (hs_cancel t hs, None_)
  else if ev.code = Enter then
    (* accept preview as editable draft; no match = stay *)
    if hs_matches t hs.hs_query = [] then (t, None_)
    else ({ t with history_search = None }, None_)
  else if ev = with_ctrl (Char 'r') || ev.code = Up then
    let hs =
      { hs with
        hs_match_index =
          min (hs.hs_match_index + 1)
            (max 0 (List.length (hs_matches t hs.hs_query) - 1)) }
    in
    (hs_preview { t with history_search = Some hs } hs, None_)
  else if ev = with_ctrl (Char 's') || ev.code = Down then
    let hs =
      { hs with hs_match_index = max 0 (hs.hs_match_index - 1) }
    in
    (hs_preview { t with history_search = Some hs } hs, None_)
  else if ev.code = Backspace then
    let q = hs.hs_query in
    let q =
      if q = "" then q
      else String.sub q 0 (Codex_textarea.grapheme_prev q (String.length q))
    in
    let hs = { hs with hs_query = q; hs_match_index = 0 } in
    let t = { t with history_search = Some hs } in
    if q = "" then
      ( { t with
          editor = Codex_textarea.set_text t.editor hs.hs_saved_draft },
        None_ )
    else (hs_preview t hs, None_)
  else
    match ev.code with
    | Char c when ev.modifiers = no_mods || ev.modifiers = shift ->
        let hs =
          { hs with
            hs_query = hs.hs_query ^ String.make 1 c;
            hs_match_index = 0 }
        in
        (hs_preview { t with history_search = Some hs } hs, None_)
    | Text s when ev.modifiers = no_mods ->
        let hs =
          { hs with hs_query = hs.hs_query ^ s; hs_match_index = 0 }
        in
        (hs_preview { t with history_search = Some hs } hs, None_)
    | _ -> (t, None_)

(* Footer line while history search is active
   (history_search.rs history_search_footer_line):
   display query shows newline/tab separators, a match
   appends the emphasized enter/esc action hints, and
   no match appends "  no match". *)
let history_search_footer t =
  match t.history_search with
  | None -> None
  | Some hs ->
      let total = List.length (hs_matches t hs.hs_query) in
      let display_query =
        let buf = Buffer.create (String.length hs.hs_query) in
        String.iter
          (fun c ->
            match c with
            | '\n' -> Buffer.add_string buf "↵"
            | '\t' -> Buffer.add_string buf "⇥"
            | c -> Buffer.add_char buf c)
          hs.hs_query;
        Buffer.contents buf
      in
      Some
        (Printf.sprintf "reverse-i-search: %s%s" display_query
           (if hs.hs_query = "" then ""
            else if total = 0 then "  no match"
            else "  enter accept · esc cancel"))

(* Key dispatch: history search owns keys first, then the
   popup (Up/Down/Ctrl+P/Ctrl+N navigate, Tab/Enter accept,
   Esc dismisses the popup only), then submit/queue/undo,
   history at buffer edges, editor actions. Every path
   re-syncs the popup (sync_popups upstream). Ctrl+C and
   idle Esc are chatwidget's. *)
let handle_key t (ev : Codex_key.event) =
  let open Codex_key in
  match t.history_search with
  | Some hs -> handle_history_search_key t hs ev
  | None ->
      if
        ev.code = Esc && t.shell_mode && text t = "!"
      then
        (* esc_exits_empty_shell_mode *)
        ( { t with
            editor = Codex_textarea.clear t.editor;
            shell_mode = false;
            popup = None },
          None_ )
      else if ev = with_ctrl (Char 'r') then
        (begin_history_search t, None_)
      else if t.popup <> None && ev.code = Esc then
        (popup_dismiss t, None_)
      else if
        t.popup <> None
        && (ev.code = Up || ev = with_ctrl (Char 'p'))
      then (popup_move t (-1), None_)
      else if
        t.popup <> None
        && (ev.code = Down || ev = with_ctrl (Char 'n'))
      then (popup_move t 1, None_)
      else if t.popup <> None && ev.code = Tab then
        let exact_shutdown =
          match t.popup with
          | Some
              { popup_kind = Codex_mentions.Slash_popup;
                popup_query;
                popup_entries;
                popup_selected;
                _ } ->
              popup_selected >= 0
              &&
              (match List.nth_opt popup_entries popup_selected with
               | Some (name, _) ->
                   List.mem name [ "exit"; "quit"; "logout" ]
                   && String.lowercase_ascii popup_query = name
               | None -> false)
          | _ -> false
        in
        if exact_shutdown then
          (* tab_queues_exact_shutdown_before_trailing_space *)
          match submit ~queue:t.is_task_running t with
          | Result (t', r) -> (t', r)
          | Too_large _ -> (t, None_)
        else (sync_popup (popup_accept t), None_)
      else if
        t.popup <> None && ev.code = Enter && ev.modifiers = no_mods
      then
        (* Enter: file/skill accept the completion without
           submitting; slash dispatches the selected command
           (slash_input.rs Enter arm). Tab always completes. *)
        match t.popup with
        | Some
            { popup_kind = Codex_mentions.Slash_popup;
              popup_selected = -1;
              _ } ->
            (* shutdown prefix: completion required before
               submission, Enter is a no-op *)
            (t, None_)
        | Some
            { popup_kind = Codex_mentions.Slash_popup;
              popup_entries;
              popup_selected;
              _ }
          when t.editor.cursor < String.length (text t)
               &&
               (match
                  List.nth_opt popup_entries popup_selected
                with
                | Some (name, _) -> (
                    match Codex_slash.of_string name with
                    | Some c ->
                        not c.Codex_slash.supports_inline_args
                    | None -> false)
                | None -> false) ->
            (* a non-inline-arg command with draft text after
               the cursor does not dispatch on Enter *)
            (t, None_)
        | Some { popup_kind = Codex_mentions.Slash_popup; _ } ->
            let had_tail =
              t.editor.cursor < String.length (text t)
            in
            let t = popup_accept t in
            let accepted = text t in
            let t =
              { t with
                editor =
                  Codex_textarea.set_text t.editor
                    (Codex_markdown_table_render.trim_whitespace (text t)) }
            in
            (match submit t with
             | Result (t', ((Command _ | Command_with_args _) as r))
               when had_tail ->
                 (* selecting a command before an existing
                    draft leaves the draft in the composer *)
                 ( { t' with
                     editor =
                       Codex_textarea.set_text t'.editor accepted },
                   r )
             | Result (t', r) -> (t', r)
             | Too_large _ -> (t, None_))
        | _ -> (sync_popup (popup_accept t), None_)
      else
        let t, result =
          if action_pressed "composer" "submit" ev then
            match submit ~queue:t.queue_submissions t with
            | Result (t', r) -> (t', r)
            | Too_large _ -> (t, None_)
          else if action_pressed "composer" "queue" ev then
            (* Tab queues while running and submits when idle
               (tab_submits_when_no_task_running), but never
               submits a bang shell command
               (tab_does_not_submit_for_bang_shell_command) *)
            if
              t.config.shell_commands_enabled && t.shell_mode
              && not t.is_task_running
            then (t, None_)
            else
            match submit ~queue:t.is_task_running t with
            | Result (t', r) -> (t', r)
            | Too_large _ -> (t, None_)
          else if
            action_pressed "composer" "undo" ev && t.config.undo_enabled
          then ({ t with editor = Codex_textarea.undo t.editor }, None_)
          else if
            action_pressed "composer" "redo" ev && t.config.undo_enabled
          then ({ t with editor = Codex_textarea.redo t.editor }, None_)
          else if
            ev.code = Up
            && Codex_textarea.line_start (text t) t.editor.cursor = 0
          then (history_previous t, None_)
          else if
            ev.code = Down
            && Codex_textarea.line_end (text t) t.editor.cursor
               = String.length (text t)
          then (history_next t, None_)
          else
            match Codex_textarea.handle_key t.editor ev with
            | Some editor -> ({ t with editor }, None_)
            | None -> (t, None_)
        in
        let t =
          (* Bash mode is entered by typing '!' as the first
             character, never by deleting a prefix that
             exposes a bang (deleting_prefix_keeps_bang_
             literal_on_submission); it persists while the
             leading bang remains. *)
          let entered =
            ev.code = Char '!' && t.editor.cursor = 1
            && String.length (text t) >= 1 && (text t).[0] = '!'
            && (String.length (text t) = 1 || t.shell_mode)
          in
          { t with
            shell_mode =
              (t.shell_mode || entered)
              && String.length (text t) > 0
              && (text t).[0] = '!' }
        in
        let t =
          (* image numbering follows surviving attachments:
             deleting [Image #1] frees the number for the
             next attach (image_placeholder_backspace...) *)
          { t with
            image_count =
              List.length
                (List.filter
                   (fun (el : Codex_textarea.element) ->
                     el.el_kind = Codex_textarea.Image_chip)
                   t.editor.elements) }
        in
        let t =
          (* an edit that removes a paste placeholder clears
             its pending payload (edit_clears_pending_paste) *)
          { t with
            pending_pastes =
              (* Match the atomic element, not a substring:
                 "[Pasted Content N chars]" is a prefix of
                 the surviving " #2" label, and a substring
                 test would keep the deleted paste alive. *)
              List.filter
                (fun (label, _) ->
                  List.exists
                    (fun (el : Codex_textarea.element) ->
                      el.el_kind = Codex_textarea.Paste_chip
                      && String.sub (text t) el.el_start el.el_len
                         = label)
                    t.editor.elements
                  ||
                  (* text set without elements (history
                     recall) still counts when the exact
                     label stands alone *)
                  let hay = text t and n = String.length label in
                  let rec go i =
                    i + n <= String.length hay
                    && ((String.sub hay i n = label
                         && (i + n = String.length hay
                             || not
                                  (hay.[i + n] = ' '
                                   && i + n + 2
                                      < String.length hay
                                   && hay.[i + n + 1] = '#'
                                   && hay.[i + n + 2] >= '0'
                                   && hay.[i + n + 2] <= '9')))
                        || go (i + 1))
                  in
                  t.editor.elements = [] && go 0)
                t.pending_pastes }
        in
        (sync_popup t, result)
