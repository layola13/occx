(* Tooltip pool + turn tips (fix round ten): startup
   tooltip templates, {key:context.action} placeholder
   resolution, desktop-app preferred tip, and the
   working/completion turn-tip frequency rules.
   Upstream: tooltips.rs + assets/tooltips.txt +
   app/turn_tips.rs + history_cell/session.rs
   TooltipHistoryCell at 52baeae. The announcement tip
   is network-prewarmed upstream and stays uncached
   offline (registered, not faked). Oracle alpha pool
   differs (turn tip "You can resume a previous
   conversation by running codex resume" is not in
   the 52baeae pool; version skew registered, source
   followed per CONTRACT section 7).
   ococ reuse: none (no tooltip pool); new-written. *)

let linux_app_tooltip =
  "Use the **desktop app**. Install it from \
   https://learn.chatgpt.com/docs/linux/linux-app and run \
   `chatgpt`."

(* assets/tooltips.txt in catalog order (57 lines),
   then FEATURES experimental announcements. *)
let templates =
  [
    "Start a fresh idea with `/new`. Your existing session will be saved.";
    "Use `/feedback` to collect and (optionally) send logs to OpenAI when something looks off.";
    "Switch models or reasoning efforts with `/model`.";
    "Use `/permissions` to control when Codex asks for confirmation.";
    "Run `/review` to get a code review of your current changes.";
    "Use `/skills` to list available skills or ask Codex to use one.";
    "Type `$` to mention a skill inline.";
    "Type `@` to mention a skill, plugin, or other artifact inline.";
    "Use `/status` to see the current model, approvals, token usage, and more.";
    "Use `/statusline` to configure which items appear in the area below the composer.";
    "Use `/fork` to branch the current chat into a new one.";
    "Use `/side` to start a side conversation in a fork without polluting the main thread.";
    "Use `/btw` as an alternative to `/side`.";
    "Use `/init` to create an `AGENTS.md` with project-specific guidance.";
    "Use `/mcp` to list configured Model Context Protocol tools.";
    "Use `/rename <name>` to rename your thread for easy finding later.";
    "Use `/rename` with no arguments to get a suggested name for the current thread.";
    "Run `codex mcp add openaiDeveloperDocs --url https://developers.openai.com/mcp` to enable the OpenAI documentation MCP in Codex.";
    "Visit the [OpenAI Developer Community](https://community.openai.com/c/codex/37) to share ideas with other Codex users.";
    "In a local conversation, you can run shell commands by starting your turn with `!` (e.g. `!ls`).";
    "Start a message with `/` to autocomplete slash commands.";
    "In the main chat, press `Esc Esc` from an empty, idle composer to browse and edit your past turns.";
    "Codex supports key chords. When you see a keybind with a space like `a b`, it means press and release `a`, then press and release `b`.";
    "The leader key is {key:global.leader}. Press it to begin common key chords.";
    "You can submit a turn while Codex is working to steer its behavior.";
    "Press {key:composer.queue} to queue a message while Codex is working. It will be sent when Codex finishes its turn.";
    "Use `/keymap` to configure keyboard shortcuts.";
    "Paste an image with `ctrl+v` to attach it to your message.";
    "You can get straight to your list of agents from a shell with `codex agents`.";
    "Press {key:global.copy} to copy the latest agent response as Markdown.";
    "Use `/copy` to copy a recent turn, blockquote, or code block to your clipboard.";
    "Use `/vim` to toggle Vim editing.";
    "Moving from another tool? Use `/import` to bring over your setup, project, and recent chats.";
    "Use `/hooks` to view and manage lifecycle hooks.";
    "Use `/archive` to archive the current session.";
    "When worktree support is available, use `/worktree` to start or continue a conversation in a separate Git worktree.";
    "Use `codex --worktree` to start a thread in a worktree directly from the shell.";
    "Coming back to a conversation? Use `/recap` to summarize it.";
    "When voice is available, use `/voice` to start or stop a voice conversation.";
    "When voice is available, use `/voice settings` to choose which voice Codex uses in voice mode.";
    "When goals are enabled, use `/goal` to set or inspect the objective for a long-running task.";
    "Use `/agents` to open the agent command center.";
    "Use {key:global.open_agents} to open the agent command center.";
    "In the agent command center, use {key:agents.archive} to archive the selected thread.";
    "Want more room for your chat? Turn on **Auto-close Command Center** in `/config` under **Sessions**.";
    "Use `/subagents` to navigate between this session’s subagents.";
    "Use `/export` to save your conversation as Markdown.";
    "When signed in with ChatGPT, use `/usage` to check your account usage and access available usage limit resets.";
    "Use `/title` to choose what appears in your terminal’s title.";
    "Use `/theme` to choose a syntax highlighting theme.";
    "When plugins are enabled, use `/plugins` to browse plugins.";
    "Press {key:global.open_transcript} to open the full transcript.";
    "Press {key:global.find_transcript} to search this conversation.";
    "Press {key:global.open_external_editor} to edit your current draft in an external editor.";
    "Press {key:composer.history_search_previous} to search previously entered prompts.";
    "Press {key:chat.increase_reasoning_effort} to increase reasoning effort or {key:chat.decrease_reasoning_effort} to decrease it.";
    "Use {key:chat.open_presets} to open presets.";
    "NEW: Network proxy can now be enabled from /experimental. Restart Codex after enabling it.";
    "NEW: Prevent sleep while running is now available in /experimental." ]

(* Linux desktop session gate for the app tooltip:
   DISPLAY or WAYLAND_DISPLAY set and not WSL. *)
let app_tooltip () =
  let has_display =
    List.exists
      (fun name ->
        match Sys.getenv_opt name with
        | Some value -> value <> ""
        | None -> false)
      [ "DISPLAY"; "WAYLAND_DISPLAY" ]
  in
  let is_wsl =
    Sys.getenv_opt "WSL_DISTRO_NAME" <> None
    || Sys.getenv_opt "WSL_INTEROP" <> None
  in
  if has_display && not is_wsl then Some linux_app_tooltip
  else None

(* Primary shortcut display label for a catalog action
   (key_hint.rs display_label, Linux modifier labels:
   ctrl+/alt+/shift+; chord "leader p (ctrl-x p)"
   renders "ctrl+x p"). None when unbound/unknown, so
   the tip is skipped upstream-style. Configured
   keymap overrides are not consulted yet (registered:
   catalog defaults only). *)
let primary_label ~context ~action =
  match
    List.find_opt
      (fun row ->
        row.Codex_keymap_catalog.context = context
        && row.Codex_keymap_catalog.action = action)
      Codex_keymap_catalog.actions
  with
  | None -> None
  | Some row ->
      let bindings = row.Codex_keymap_catalog.bindings in
      if bindings = "unbound" then None
      else
        let first =
          match String.split_on_char ',' bindings with
          | head :: _ -> String.trim head
          | [] -> bindings
        in
        let spec =
          (* "leader p (ctrl-x p)" -> "ctrl-x p" *)
          match String.index_opt first '(' with
          | Some i
            when String.length first > i + 1
                 && first.[String.length first - 1] = ')' ->
              String.sub first (i + 1)
                (String.length first - i - 2)
          | _ -> first
        in
        let label_of_token token =
          let rec go token =
            List.fold_left
              (fun acc prefix ->
                if
                  String.length acc > String.length prefix
                  && String.sub acc 0 (String.length prefix)
                     = prefix
                then
                  String.sub prefix 0 (String.length prefix - 1)
                  ^ "+"
                  ^ go
                      (String.sub acc (String.length prefix)
                         (String.length acc
                          - String.length prefix))
                else acc)
              token
              [ "ctrl-"; "alt-"; "shift-"; "super-" ]
          in
          go token
        in
        Some
          (String.concat " "
             (List.map label_of_token
                (String.split_on_char ' ' spec)))

(* render_tooltip: substitute {key:context.action}
   with `` label `` (padded code span); skip the tip
   when a placeholder is invalid or unbound. *)
let render_template template =
  let rec go acc rest =
    let marker = "{key:" in
    let n = String.length rest and m = String.length marker in
    let rec find i =
      if i + m > n then None
      else if String.sub rest i m = marker then Some i
      else find (i + 1)
    in
    match find 0 with
    | None -> Some (acc ^ rest)
    | Some i -> (
        let after = String.sub rest (i + m) (n - i - m) in
        match String.index_opt after '}' with
        | None -> None
        | Some j -> (
            let action_id = String.sub after 0 j in
            let suffix =
              String.sub after (j + 1)
                (String.length after - j - 1)
            in
            match String.split_on_char '.' action_id with
            | [ context; action ] -> (
                match primary_label ~context ~action with
                | None -> None
                | Some label ->
                    go
                      (acc ^ String.sub rest 0 i ^ "`` " ^ label
                       ^ " ``")
                      suffix)
            | _ -> None))
  in
  go "" template

let resolved () =
  List.filter_map render_template
    (templates
     @ (match app_tooltip () with
        | Some tip -> [ tip ]
        | None -> []))

(* get_tooltip: preferred (announcement cache, then
   8/10 the desktop-app tip when eligible), else a
   random resolved pool tip. [rand] returns [0, bound). *)
let pick ~rand =
  match app_tooltip () with
  | Some tip when rand 10 < 8 -> Some tip
  | _ -> (
      match resolved () with
      | [] -> None
      | pool -> Some (List.nth pool (rand (List.length pool))))

(* ---- turn tips (app/turn_tips.rs) ---- *)

let working_delay_s = 30.0
let completion_interval = 3
let completion_limit = 2

type turn_tip_state = {
  starts : int;
  completions_shown : int;
  next_completion : int;
  previous : string option;
  current_template : string option;
  current_shown : bool;
  current_started : float;
  current_working : bool;
  current_complete : bool;
}

let empty_turn_tips =
  { starts = 0;
    completions_shown = 0;
    next_completion = 0;
    previous = None;
    current_template = None;
    current_shown = false;
    current_started = 0.0;
    current_working = false;
    current_complete = false }

let turn_started state ~now =
  { state with
    starts = state.starts + 1;
    current_template = None;
    current_shown = false;
    current_started = now;
    current_working = true;
    current_complete = false }

(* TurnCompleted with a final answer: completion tip
   becomes eligible every 3 starts, at most twice,
   unless the working tip already showed. *)
let turn_completed state ~has_final_answer =
  if
    has_final_answer && not state.current_shown
    && state.completions_shown < completion_limit
    && state.starts >= max state.next_completion completion_interval
  then { state with current_working = false; current_complete = true }
  else { state with current_working = false; current_complete = false }

let dismiss state =
  { state with current_working = false; current_complete = false }

type tip_surface = Working_tip | Completion_tip

(* Choose (once per turn) a template that renders on
   one line at [content_width], avoiding the previous
   tip; returns the updated state and the surface +
   rendered tip text ("Tip: ..." markdown source). *)
let current_tip state ~now ~content_width ~rand =
  let surface =
    if state.current_working then
      if now -. state.current_started >= working_delay_s then
        Some Working_tip
      else None
    else if state.current_complete then Some Completion_tip
    else None
  in
  match surface with
  | None -> (state, None)
  | Some surface ->
      let fits rendered =
        String.length ("Tip: " ^ rendered) <= content_width
      in
      let choose () =
        let pool =
          templates
          |> List.filter (fun t -> Some t <> state.previous)
          |> List.filter_map (fun t ->
                 match render_template t with
                 | Some rendered when fits rendered ->
                     Some (t, rendered)
                 | _ -> None)
        in
        match pool with
        | [] -> None
        | _ -> Some (List.nth pool (rand (List.length pool)))
      in
      let state, chosen =
        match state.current_template with
        | Some template -> (
            match render_template template with
            | Some rendered when fits rendered ->
                (state, Some (template, rendered))
            | _ -> (state, None))
        | None -> (
            match choose () with
            | Some (template, rendered) ->
                ( { state with current_template = Some template },
                  Some (template, rendered) )
            | None -> (state, None))
      in
      (match chosen with
       | None -> (state, None)
       | Some (_template, rendered) ->
           let state =
             if state.current_shown then state
             else
               let state =
                 { state with
                   current_shown = true;
                   previous = state.current_template }
               in
               if surface = Completion_tip then
                 { state with
                   completions_shown = state.completions_shown + 1;
                   next_completion =
                     state.starts + completion_interval }
               else state
           in
           (state, Some (surface, rendered)))
