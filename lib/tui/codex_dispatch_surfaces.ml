(* Internal-dispatch slash surfaces (fix round six):
   /config panel + child editors, /hooks, /title,
   /statusline, /plugins, /presets, /memories,
   /archive, /delete, /new, /fork, /worktree, /review,
   /export, /agents, /subagents, /daemon, /tui, /pets,
   /rename, plus the notice-only dispatch commands
   (/approve /usage /ide /import /recap /side /daybreak
   /copy /stop /ps /compact /plan /raw) and the
   feature-gated unrecognized set. Upstream 52baeae:
   config_panel/{mod,render,input,toggle}.rs,
   bottom_pane/{hooks_browser_view,title_setup,
   status_line_setup,multi_select_picker}.rs,
   chatwidget/slash_dispatch.rs; frames verified
   against oracle 0.164.0-alpha.9 PTY captures (80x24,
   fix round six). Persistence (config.toml writes,
   session archive/delete/rename, memories enable,
   tui mode) is integrator supply: selections are
   reported through run_slash synthetic commands, the
   same contract as theme/keymap/resume (round five).
   ococ reuse (copy-style, no dune dep): tui_dialog
   picker shape; codex titles/rows/hints are surface. *)

(* ---- session-local dispatch state ---- *)

type state = {
  toggles : (string * bool) list;
    (* config panel toggles by key *)
  choices : (string * string) list;
    (* config child-editor choices by key *)
  title_items : (string * bool) list;
    (* ordered title checklist *)
  statusline_items : (string * bool) list;
  statusline_colors : bool;
  memories_enabled : bool;
  tui_mode : string; (* "Fullscreen" | "Scrollback" *)
  plan_mode : bool;
  raw_mode : bool;
  config_notice : string option;
  skills : (string * bool) list;
  current_theme : string;
    (* config panel subtitle override (test timer) *)
}

let title_catalog =
  [ ("app-name", "Codex app name");
    ("project-name",
     "Project name (falls back to current directory name)");
    ("current-dir", "Current working directory");
    ("activity",
     "Spinner while working, action-required message while blocked");
    ("run-state",
     "Compact session run-state text (Ready, Working, Thinking)");
    ("thread-name", "Current thread name (omitted when unnamed)");
    ("thread-title",
     "Current thread title, or thread identifier when unnamed");
    ("git-branch", "Current Git branch (omitted when unavailable)");
    ("context-remaining",
     "Percentage of context window remaining (omitted when unknown)");
    ("context-used",
     "Percentage of context window used (omitted when unknown)");
    ("five-hour-limit",
     "Remaining usage on the primary usage limit (omitted when unavailable)");
    ("weekly-limit",
     "Remaining usage on the secondary usage limit (omitted when unavailable)");
    ("codex-version", "Codex application version");
    ("used-tokens", "Total tokens used in session (omitted when zero)");
    ("total-input-tokens", "Total input tokens used in session");
    ("total-output-tokens", "Total output tokens used in session");
    ("thread-credits",
     "Estimated current-thread credits (Enterprise workspaces only; omitted when unavailable)");
    ("estimated-thread-cost",
     "Estimated current-thread cost (Enterprise workspaces only; omitted when unavailable)");
    ("thread-id",
     "Current thread identifier (omitted until thread starts)");
    ("fast-mode", "Effective processing tier for the current model");
    ("daybreak", "Whether Daybreak is enabled for this thread");
    ("model", "Current model name");
    ("model-with-reasoning",
     "Current model name with reasoning level");
    ("reasoning", "Current reasoning level");
    ("task-progress",
     "Latest task progress from update_plan (omitted until available)") ]

let default_state =
  { toggles =
      [ ("tips", true); ("status-line-colors", true);
        ("notifications", true); ("start-in-vim", false);
        ("paste-detection", true); ("automatic-recaps", true);
        ("deselect-after-copy", false); ("animations", true);
        ("composer-stars", true) ];
    choices =
      [ ("notify-when", "Unfocused");
        ("session-picker-layout", "Dense");
        ("resume-directory", "Ask");
        ("copy-on-select", "Auto (default)");
        ("right-click-paste", "Auto (default)");
        ("reasoning-summary", "Auto");
        ("mouse-scroll-speed", "1\xc3\x97 (default)") ];
    title_items =
      (let configured =
         [ "activity"; "thread-name"; "project-name" ]
       in
       List.map (fun id -> (id, true)) configured
       @ List.filter_map
           (fun (id, _) ->
             if List.mem id configured then None
             else Some (id, false))
           title_catalog);
    statusline_items =
      (let configured =
         [ "model-with-reasoning"; "current-dir"; "thread-name" ]
       in
       List.map (fun id -> (id, true)) configured
       @ List.filter_map
           (fun (item : Codex_status_items.item) ->
             if List.mem item.id configured then None
             else Some (item.id, false))
           Codex_status_items.all);
    statusline_colors = true;
    memories_enabled = false;
    tui_mode = "Fullscreen";
    plan_mode = false;
    raw_mode = false;
    config_notice = None;
    skills =
      [ ("Image Gen", true); ("OpenAI Docs", true);
        ("Review Agent", true); ("Skill Creator", true);
        ("Skill Installer", true) ];
    current_theme = "Automatic" }

let toggle_of state key =
  List.assoc_opt key state.toggles |> Option.value ~default:false

let set_toggle state key value =
  { state with
    toggles =
      List.map
        (fun (k, v) -> if k = key then (k, value) else (k, v))
        state.toggles }

let choice_of state key =
  List.assoc_opt key state.choices |> Option.value ~default:""

let set_choice state key value =
  { state with
    choices =
      List.map
        (fun (k, v) -> if k = key then (k, value) else (k, v))
        state.choices }

(* Feature-gated commands the oracle dispatch rejects as
   unrecognized under default features (measured round
   six); root slash_visible supply must also hide them
   from the popup. /daybreak is popup-hidden but
   recognized, so the two sets differ. *)
let gated_unrecognized =
  [ "apps"; "rc"; "dot"; "persistent"; "voice";
    "setup-default-sandbox"; "rollout"; "test-approval";
    "debug-m-drop"; "debug-m-update" ]

(* ---- panels ---- *)

type panel_kind =
  | Config
  | Effects
  | Choice_editor of string (* choices key *)
  | Hooks
  | Hook_details of string
  | Title_setup
  | Statusline_setup
  | Plugins
  | Presets
  | Preset_new
  | Memories
  | Archive_confirm
  | Delete_confirm
  | New_conversation
  | Fork_conversation
  | Worktrees
  | Review
  | Export
  | Agents_overview
  | Subagents
  | Daemon
  | Tui_mode
  | Pets
  | Rename_thread
  | Skills_toggle

type panel = {
  kind : panel_kind;
  selected : int;
  tab : int;
  filter : string;
  searching : bool;
  input : string;
  return_to_config : bool;
  return_tab : int;
  return_selected : int;
}

let panel_of_kind kind =
  { kind; selected = 0; tab = 0; filter = ""; searching = false;
    input = ""; return_to_config = false; return_tab = 0;
    return_selected = 0 }

let panel_of_command = function
  | "config" -> Some (panel_of_kind Config)
  | "hooks" -> Some (panel_of_kind Hooks)
  | "title" -> Some (panel_of_kind Title_setup)
  | "statusline" ->
      Some { (panel_of_kind Statusline_setup) with selected = -1 }
  | "plugins" -> Some (panel_of_kind Plugins)
  | "presets" -> Some (panel_of_kind Presets)
  | "memories" -> Some (panel_of_kind Memories)
  | "archive" -> Some (panel_of_kind Archive_confirm)
  | "delete" -> Some (panel_of_kind Delete_confirm)
  | "new" -> Some (panel_of_kind New_conversation)
  | "fork" -> Some (panel_of_kind Fork_conversation)
  | "worktree" -> Some (panel_of_kind Worktrees)
  | "review" -> Some (panel_of_kind Review)
  | "export" -> Some (panel_of_kind Export)
  | "agents" -> Some (panel_of_kind Agents_overview)
  | "subagents" -> Some (panel_of_kind Subagents)
  | "daemon" -> Some (panel_of_kind Daemon)
  | "tui" ->
      Some { (panel_of_kind Tui_mode) with selected = 1 }
  | "pets" -> Some (panel_of_kind Pets)
  | "rename" -> Some (panel_of_kind Rename_thread)
  | _ -> None

(* Above-composer bottom-pane views (composer + status
   retained); the rest replace the whole bottom block. *)
let is_above panel =
  match panel.kind with
  | Memories | Archive_confirm | Delete_confirm | Presets -> true
  | _ -> false

type action =
  | Stay
  | Close
  | Back_to_config of panel
  | Notice of string list
  | Report of string * string * string list
    (* run_slash cmd args, then notice lines (may be []) *)
  | Quit_report of string * string
  | Open_panel of panel
  | Open_theme
  | Open_keymap
  | Rename_to of string
  | Fresh_session of string (* "new" | "fork" *)
  | Test_notification

(* ---- small helpers ---- *)

let contains_ci haystack needle =
  let h = String.lowercase_ascii haystack in
  let n = String.lowercase_ascii needle in
  let lh = String.length h and ln = String.length n in
  if ln = 0 then true
  else
    let rec go i =
      i + ln <= lh
      && (String.sub h i ln = n || go (i + 1))
    in
    go 0

let trunc width line = Codex_text.truncate_to_width line width

let wrap_notice ~width text =
  Codex_text.wrap_text (Codex_text.wrap_options width) text

let bullet_notice ~width text =
  wrap_notice ~width ("\xe2\x80\xa2 " ^ text)

let error_notice ~width text =
  wrap_notice ~width ("\xe2\x96\xa0 " ^ text)

(* Numbered picker rows: marker, "N. label" padded to the
   description column, wrapped descriptions. *)
let numbered_rows ~width ~selected items =
  let label_width =
    List.fold_left
      (fun acc (label, _) ->
        max acc (Codex_text.display_width label))
      0 items
  in
  items
  |> List.mapi (fun i (label, desc) ->
         let marker =
           if i = selected then "\xe2\x80\xba " else "  "
         in
         let head =
           Printf.sprintf "%s%d. %s" marker (i + 1) label
         in
         match desc with
         | None -> [ head ]
         | Some desc ->
             let first =
               Codex_text.pad_to_width head
                 (2 + 3 + label_width + 2)
             in
             Codex_text.wrap_text
               { (Codex_text.wrap_options width) with
                 initial_indent = first;
                 subsequent_indent =
                   String.make (Codex_text.display_width first) ' ' }
               desc)
  |> List.concat

(* Confirm view above the composer: 6-space indent,
   title/subtitle, blank blank, numbered rows, blank,
   hint. Memories adds a learn-more line before hint. *)
let confirm_lines ~width ~selected ~title ~subtitle ~items
    ?learn_more () =
  let indent = "      " in
  let rows =
    items
    |> List.mapi (fun i (label, desc) ->
           let marker =
             if i = selected then "    \xe2\x80\xba " else indent
           in
           let head =
             Printf.sprintf "%s%d. %s" marker (i + 1) label
           in
           let label_width =
             List.fold_left
               (fun acc (l, _) ->
                 max acc (Codex_text.display_width l))
               0 items
           in
           let first =
             Codex_text.pad_to_width head
               (6 + 3 + label_width + 2)
           in
           Codex_text.wrap_text
             { (Codex_text.wrap_options (min width 74)) with
               initial_indent = first;
               subsequent_indent =
                 String.make (Codex_text.display_width first) ' ' }
             desc)
    |> List.concat
  in
  [ indent ^ title; indent ^ subtitle; ""; "" ] @ rows
  @ [ "" ]
  @ (match learn_more with
     | Some line -> [ indent ^ line ]
     | None -> [])
  @ [ indent ^ "enter select \xc2\xb7 esc back" ]

(* ---- /config catalog (config_panel/mod.rs settings) ---- *)

type config_value =
  | Toggle of string
  | Editor of string (* editor id *)
  | Notification_test

type config_row = {
  section : string;
  label : string;
  description : string;
  keywords : string;
  value : config_value;
}

let config_sections =
  [ "Appearance"; "Notifications"; "Input"; "Sessions";
    "Text selection" ]

let config_rows =
  [ { section = "Appearance"; label = "Theme";
      description =
        "Choose a syntax color palette with a live preview";
      keywords = "colors dark light palette";
      value = Editor "theme" };
    { section = "Appearance"; label = "Effects";
      description = "Configure animations and composer effects";
      keywords =
        "animations motion accessibility spinner starfield stars composer stars";
      value = Editor "effects" };
    { section = "Appearance"; label = "Tips";
      description = "Show helpful shortcuts and suggestions";
      keywords = "welcome hints tooltips";
      value = Toggle "tips" };
    { section = "Appearance"; label = "Status line colors";
      description =
        "Use theme colors for the model, branch, and other status line details";
      keywords = "statusline footer colour";
      value = Toggle "status-line-colors" };
    { section = "Appearance"; label = "Status line display";
      description =
        "Choose and reorder the information below the composer";
      keywords = "statusline footer model branch context";
      value = Editor "statusline" };
    { section = "Appearance"; label = "Terminal title display";
      description =
        "Choose and reorder the information in your terminal tab or window title";
      keywords = "title tab window name";
      value = Editor "title" };
    { section = "Notifications"; label = "Notifications";
      description =
        "Let your terminal notify you when a turn finishes or approval is needed";
      keywords = "alerts bell completion approval";
      value = Toggle "notifications" };
    { section = "Notifications"; label = "Notify when";
      description =
        "Notify only while you are away or while this terminal is focused too";
      keywords = "focus alerts background always unfocused";
      value = Editor "notify-when" };
    { section = "Notifications"; label = "Test notification";
      description =
        "Send in 5 seconds so you can switch apps before the notification appears";
      keywords = "alerts bell sound test";
      value = Notification_test };
    { section = "Input"; label = "Keyboard shortcuts";
      description = "Browse actions and remap their keys";
      keywords = "keymap bindings hotkeys";
      value = Editor "keymap" };
    { section = "Input"; label = "Start in Vim mode";
      description =
        "Start new composers in Vim mode and use /vim for the current composer";
      keywords = "editor modal normal";
      value = Toggle "start-in-vim" };
    { section = "Input"; label = "Paste detection";
      description =
        "Recognize pasted-text bursts and keep multiline input together";
      keywords = "burst clipboard multiline";
      value = Toggle "paste-detection" };
    { section = "Input"; label = "Mouse scroll speed";
      description =
        "Adjust how far the fullscreen transcript scrolls with the mouse wheel";
      keywords = "wheel scrolling speed multiplier trackpad";
      value = Editor "mouse-scroll-speed" };
    { section = "Sessions"; label = "Automatic recaps";
      description = "Prepare recaps while the terminal is unfocused";
      keywords = "summary background";
      value = Toggle "automatic-recaps" };
    { section = "Sessions"; label = "Session picker layout";
      description =
        "Choose tighter rows or a roomier list when resuming and forking conversations";
      keywords = "dense comfortable spacing resume fork";
      value = Editor "session-picker-layout" };
    { section = "Sessions"; label = "Resume directory";
      description =
        "Choose which working directory to use when the current directory and saved session differ";
      keywords = "cwd folder path fork ask";
      value = Editor "resume-directory" };
    { section = "Sessions"; label = "Model providers";
      description =
        "Choose the default provider for new chats on the connected server";
      keywords = "provider gateway endpoint model default";
      value = Editor "model-providers" };
    { section = "Sessions"; label = "Reasoning summary";
      description =
        "Choose the reasoning summary style for new chats on the connected server";
      keywords = "model thinking concise detailed none auto";
      value = Editor "reasoning-summary" };
    { section = "Text selection"; label = "Copy on select";
      description =
        "Copy transcript, footer, and composer selections on release; Auto follows terminal defaults";
      keywords = "clipboard mouse selection automatic drag";
      value = Editor "copy-on-select" };
    { section = "Text selection"; label = "Deselect after copy";
      description =
        "Remove read-only transcript and footer highlights after automatic copy succeeds";
      keywords =
        "clipboard deselect clear highlight automatic mouse selection";
      value = Toggle "deselect-after-copy" };
    { section = "Text selection"; label = "Right-click paste";
      description =
        "Paste when nothing is selected, with Auto following platform defaults";
      keywords = "clipboard mouse paste automatic";
      value = Editor "right-click-paste" } ]

let editor_value_label state = function
  | "theme" -> state.current_theme ^ " \xe2\x80\xba"
  | "effects" | "keymap" | "statusline" | "title" ->
      "Configure \xe2\x80\xba"
  | "notify-when" -> choice_of state "notify-when" ^ " \xe2\x80\xba"
  | "session-picker-layout" ->
      choice_of state "session-picker-layout" ^ " \xe2\x80\xba"
  | "resume-directory" ->
      choice_of state "resume-directory" ^ " \xe2\x80\xba"
  | "copy-on-select" ->
      (match choice_of state "copy-on-select" with
       | "Auto (default)" -> "Auto \xc2\xb7 On \xe2\x80\xba"
       | other -> other ^ " \xe2\x80\xba")
  | "right-click-paste" ->
      (match choice_of state "right-click-paste" with
       | "Auto (default)" -> "Auto \xc2\xb7 On \xe2\x80\xba"
       | other -> other ^ " \xe2\x80\xba")
  | "reasoning-summary" ->
      choice_of state "reasoning-summary" ^ " \xe2\x80\xba"
  | "mouse-scroll-speed" ->
      choice_of state "mouse-scroll-speed" ^ " \xe2\x80\xba"
  | "model-providers" -> "Configure \xe2\x80\xba"
  | _ -> "Configure \xe2\x80\xba"

let config_value_label state row =
  match row.value with
  | Toggle key ->
      if toggle_of state key then "[x] On" else "[ ] Off"
  | Editor id -> editor_value_label state id
  | Notification_test -> "Send in 5s"

let config_visible_rows panel =
  if panel.searching || panel.filter <> "" then
    List.filter
      (fun row ->
        contains_ci row.label panel.filter
        || contains_ci row.description panel.filter
        || contains_ci row.keywords panel.filter
        || contains_ci row.section panel.filter)
      config_rows
  else
    let section = List.nth config_sections panel.tab in
    List.filter (fun row -> row.section = section) config_rows

let config_lines state ~width panel =
  let rows = config_visible_rows panel in
  let selected =
    max 0 (min panel.selected (max 0 (List.length rows - 1)))
  in
  let searching = panel.searching || panel.filter <> "" in
  let tab_strip =
    "   "
    ^ String.concat "   " config_sections
  in
  let label_width =
    max 22
      (List.fold_left
         (fun acc row ->
           max acc (Codex_text.display_width row.label + 2))
         0 rows)
  in
  let row_lines =
    rows
    |> List.mapi (fun i row ->
           let marker =
             if i = selected then "\xe2\x80\xba " else "  "
           in
           let label =
             Codex_text.pad_to_width row.label label_width
           in
           let value =
             Codex_text.pad_to_width
               (config_value_label state row) 21
           in
           let desc =
             if searching then
               row.section ^ " \xc2\xb7 " ^ row.description
             else row.description
           in
           trunc width (marker ^ label ^ value ^ desc))
  in
  let hint =
    if searching then "  enter open \xc2\xb7 esc clear search"
    else
      let verb =
        match List.nth_opt rows selected with
        | Some { value = Toggle _; _ } -> "toggle"
        | Some { value = Notification_test; _ } -> "test"
        | _ -> "open"
      in
      "  left/right group \xc2\xb7 / search \xc2\xb7 enter "
      ^ verb ^ " \xc2\xb7 esc clear search/close"
  in
  let lines =
    [ "  Configuration";
      "  "
      ^ Option.value state.config_notice
          ~default:"Changes save automatically";
      ""; tab_strip; "" ]
    @ (if searching then
         [ "  Search \xe2\x80\xba " ^ panel.filter; "" ]
       else [])
    @ row_lines
  in
  let target = if searching then 14 else 12 in
  lines
  @ List.init (max 0 (target - List.length lines)) (fun _ -> "")
  @ [ hint ]

(* Child choice editors (render.rs SelectionViewParams). *)
let choice_editor_spec = function
  | "notify-when" ->
      Some
        ( "Notify when",
          "Notify only while you are away or while this terminal is focused too",
          [ "Unfocused"; "Always" ] )
  | "session-picker-layout" ->
      Some
        ( "Session picker layout",
          "Choose tighter rows or a roomier list when resuming and forking conversations",
          [ "Dense"; "Comfortable" ] )
  | "resume-directory" ->
      Some
        ( "Resume directory",
          "Choose the working directory when resuming, with --cd taking precedence for this session",
          [ "Ask"; "Current directory"; "Session directory" ] )
  | "copy-on-select" ->
      Some
        ( "Copy on select",
          "Copy transcript, footer, and composer selections on release; Auto follows terminal defaults",
          [ "Auto (default)"; "On"; "Off" ] )
  | "right-click-paste" ->
      Some
        ( "Right-click paste",
          "Paste when nothing is selected, with Auto following platform defaults and On also enabling macOS",
          [ "Auto (default)"; "On"; "Off" ] )
  | "reasoning-summary" ->
      Some
        ( "Reasoning summary",
          "Choose the reasoning summary style for new chats",
          [ "Auto"; "Concise"; "Detailed"; "None" ] )
  | "mouse-scroll-speed" ->
      Some
        ( "Mouse scroll speed",
          "Choose a mouse-wheel speed for the fullscreen transcript",
          [ "0.5\xc3\x97"; "1\xc3\x97 (default)"; "1.5\xc3\x97";
            "2\xc3\x97"; "3\xc3\x97" ] )
  | "model-providers" ->
      Some
        ( "Model providers",
          "Choose the default provider for new chats on the connected server",
          [ "Mock" ] )
  | _ -> None

let choice_editor_lines state ~width panel key =
  match choice_editor_spec key with
  | None -> []
  | Some (title, subtitle, choices) ->
      let current = choice_of state key in
      let items =
        List.map
          (fun c ->
            ( c ^ (if c = current then " (current)" else ""),
              None ))
          choices
      in
      [ "  " ^ title ]
      @ Codex_text.wrap_text
          { (Codex_text.wrap_options (width - 2)) with
            initial_indent = "  "; subsequent_indent = "  " }
          subtitle
      @ [ ""; "" ]
      @ numbered_rows ~width ~selected:panel.selected items
      @ [ ""; "  enter select \xc2\xb7 esc back" ]

let effects_lines state ~width panel =
  let items =
    [ ( (if toggle_of state "animations" then "[x] " else "[ ] ")
        ^ "Animations",
        Some
          "Animate the welcome screen, working indicator, and transitions" );
      ( (if toggle_of state "composer-stars" then "[x] "
         else "[ ] ")
        ^ "Composer stars",
        Some "Show stars briefly for new Astra tasks" ) ]
  in
  [ "  Effects"; "  Configure visual effects"; ""; "" ]
  @ numbered_rows ~width ~selected:panel.selected items
  @ [ ""; "  enter toggle \xc2\xb7 esc back" ]

(* ---- /hooks (hooks_browser_view.rs) ---- *)

let hook_events =
  [ ("PreToolUse", "Before a tool executes");
    ("PermissionRequest", "When permission is requested");
    ("PostToolUse", "After a tool executes");
    ("PreCompact", "Before context compaction");
    ("PostCompact", "After context compaction");
    ("PreModelRequest", "Before a model request");
    ("PostModelRequest",
     "After a model request, including failures");
    ("SessionStart", "When a new session starts");
    ("SessionEnd", "Right before a session ends");
    ("UserPromptSubmit", "When the user submits a prompt");
    ("SubagentStart", "When a subagent is created");
    ("SubagentStop", "Right before a subagent ends its turn");
    ("Stop", "Right before Codex ends its turn");
    ("Interrupt", "Right before an interrupted turn is aborted") ]

let window_start ~selected ~count ~window =
  if count <= window then 0
  else max 0 (min (selected - window + 1) (count - window))

let hooks_lines ~width panel =
  let count = List.length hook_events in
  let selected = max 0 (min panel.selected (count - 1)) in
  let window = 8 in
  let start = window_start ~selected ~count ~window in
  let visible =
    hook_events
    |> List.filteri (fun i _ -> i >= start && i < start + window)
  in
  let rows =
    visible
    |> List.mapi (fun j (name, desc) ->
           let i = start + j in
           let marker =
             if i = selected then "\xe2\x80\xba " else "  "
           in
           trunc width
             (marker
              ^ Codex_text.pad_to_width name 22
              ^ Codex_text.pad_to_width "0" 12
              ^ Codex_text.pad_to_width "0" 12
              ^ desc))
  in
  [ "  Hooks";
    "  Lifecycle hooks from config and enabled plugins.";
    "";
    "  "
    ^ Codex_text.pad_to_width "Event" 22
    ^ Codex_text.pad_to_width "Installed" 12
    ^ Codex_text.pad_to_width "Active" 12
    ^ "Description";
    (if start > 0 then "\xe2\x86\x91" else "") ]
  @ rows
  @ [ (if start + window < count then "\xe2\x86\x93" else "");
      ""; "  enter details \xc2\xb7 esc close" ]

let hook_details_lines event =
  [ "  " ^ event ^ " hooks";
    "  Turn hooks on or off. Your changes are saved automatically.";
    "  No hooks installed for this event.";
    ""; "  esc back" ]

(* ---- /title + /statusline checklists ---- *)

let checklist_rows ~width ~selected items =
  let label_width =
    List.fold_left
      (fun acc (id, _, _) ->
        max acc (Codex_text.display_width id))
      0 items
  in
  items
  |> List.mapi (fun i (id, checked, desc) ->
         let marker =
           if i = selected then "\xe2\x80\xba " else "  "
         in
         trunc width
           (marker
            ^ (if checked then "[x] " else "[ ] ")
            ^ Codex_text.pad_to_width id (label_width + 2)
            ^ desc))

let title_preview state ~cwd_display =
  let base = Filename.basename cwd_display in
  let part = function
    | "activity" -> Some "[ ! ] Action Required"
    | "thread-name" -> Some "thread name"
    | "project-name" -> Some base
    | "context-remaining" -> Some "Context 100% left"
    | "context-used" -> Some "Context 0% used"
    | "app-name" -> Some "Codex"
    | "current-dir" -> Some cwd_display
    | "run-state" -> Some "Ready"
    | "thread-title" -> Some "thread name"
    | _ -> None
  in
  state.title_items
  |> List.filter_map (fun (id, on) ->
         if on then part id else None)
  |> String.concat " | "

let title_lines state ~width ~cwd_display panel =
  let items =
    state.title_items
    |> List.filter (fun (id, _) ->
           contains_ci id panel.filter)
    |> List.map (fun (id, on) ->
           ( id, on,
             List.assoc_opt id title_catalog
             |> Option.value ~default:"" ))
  in
  let count = List.length items in
  let selected = max 0 (min panel.selected (max 0 (count - 1))) in
  let window = 8 in
  let start = window_start ~selected ~count ~window in
  let visible =
    items
    |> List.filteri (fun i _ -> i >= start && i < start + window)
  in
  [ "  Configure Terminal Title";
    "  Select which items to display in the terminal title.";
    "";
    (if panel.filter = "" then "  Type to search"
     else "  " ^ panel.filter);
    (if start > 0 then "\xe2\x86\x91" else "") ]
  @ checklist_rows ~width ~selected:(selected - start) visible
  @ [ (if start + window < count then "\xe2\x86\x93" else "");
      "  " ^ title_preview state ~cwd_display;
      "  space toggle \xc2\xb7 \xe2\x86\x90/\xe2\x86\x92 reorder \xc2\xb7 enter save \xc2\xb7 esc cancel" ]

let statusline_lines state ~width ~model_label ~cwd_display panel =
  let items =
    state.statusline_items
    |> List.filter (fun (id, _) -> contains_ci id panel.filter)
    |> List.map (fun (id, on) ->
           ( id, on,
             match Codex_status_items.of_id id with
             | Some item -> item.description
             | None -> "" ))
  in
  let count = List.length items in
  (* row 0 is the theme-colors toggle, then a separator,
     then the checklist; selected indexes the checklist
     with -1 = theme colors *)
  let selected = panel.selected in
  let window = if selected <= 5 then 6 else 8 in
  let start =
    window_start ~selected:(max 0 selected) ~count ~window
  in
  let visible =
    items
    |> List.filteri (fun i _ -> i >= start && i < start + window)
  in
  let theme_row =
    (if selected < 0 then "\xe2\x80\xba " else "  ")
    ^ (if state.statusline_colors then "[x] " else "[ ] ")
    ^ Codex_text.pad_to_width "Use theme colors" 22
    ^ "Apply colors from the active /theme"
  in
  [ "  Configure Status Line";
    "  Select which items to display in the status line.";
    "";
    (if panel.filter = "" then "  Type to search"
     else "  " ^ panel.filter);
    (if start > 0 then "\xe2\x86\x91" else "") ]
  @ (if start = 0 then
       [ trunc width theme_row;
         "  " ^ String.concat "" (List.init 23 (fun _ -> "\xe2\x94\x80")) ]
     else [])
  @ checklist_rows ~width ~selected:(selected - start) visible
  @ [ (if start + window < count then "\xe2\x86\x93" else "");
      "  " ^ model_label ^ " \xc2\xb7 " ^ cwd_display
      ^ " \xc2\xb7 thread name";
      "  space toggle \xc2\xb7 \xe2\x86\x90/\xe2\x86\x92 reorder \xc2\xb7 enter save \xc2\xb7 esc cancel" ]

(* ---- /plugins, /presets ---- *)

let plugin_tabs =
  [ "All Plugins"; "Installed (0)"; "OpenAI Curated"; "Workspace" ]

let plugins_lines ~width panel =
  let subtitles =
    [ ( "Browse plugins from available marketplaces.",
        "Installed 0 of 0 available plugins.",
        "No marketplace plugins available",
        "No plugins are available in the discovered marketplaces" );
      ( "Installed plugins.", "Showing 0 installed plugins.",
        "No installed plugins", "No installed plugins" );
      ( "Browse plugins from available marketplaces.",
        "Installed 0 of 0 available plugins.",
        "No marketplace plugins available",
        "No plugins are available in the discovered marketplaces" );
      ( "Browse plugins from available marketplaces.",
        "Installed 0 of 0 available plugins.",
        "No marketplace plugins available",
        "No plugins are available in the discovered marketplaces" ) ]
  in
  let subtitle, count_line, row_label, row_desc =
    List.nth subtitles (min panel.tab 3)
  in
  let tab_strip =
    "   " ^ String.concat "   " plugin_tabs
  in
  let tab_strip =
    Codex_text.pad_to_width tab_strip (width - 3)
    ^ "\xe2\x80\xba"
  in
  [ "  Plugins"; "  " ^ subtitle; "  " ^ count_line; "";
    trunc width tab_strip; "";
    (if panel.filter = "" then "  Type to search plugins"
     else "  " ^ panel.filter);
    "";
    trunc width
      ("\xe2\x80\xba "
       ^ Codex_text.pad_to_width row_label
           (Codex_text.display_width row_label + 2)
       ^ row_desc);
    ""; ""; ""; ""; ""; ""; "";
    "  \xe2\x86\x90/\xe2\x86\x92 tabs \xc2\xb7 enter details \xc2\xb7 tab toggle \xc2\xb7 esc close" ]

let presets_lines panel =
  ignore panel;
  [ "  Presets"; "";
    "  No presets saved. Press n to create one.";
    "";
    "  n \xc2\xb7 new   s \xc2\xb7 from settings   e \xc2\xb7 edit   d \xc2\xb7 delete   esc \xc2\xb7 close" ]

let preset_new_lines panel =
  [ "  New preset"; "";
    (if panel.input = "" then
       "\xe2\x80\xba Write a prompt or slash command"
     else "\xe2\x80\xba " ^ panel.input);
    ""; "  enter choose slot \xc2\xb7 esc back" ]

(* ---- numbered dispatch pickers ---- *)

let picker_panel_lines ~width ~selected ~title ?subtitle ~items
    ?note ~hint () =
  [ "  " ^ title ]
  @ (match subtitle with
     | Some lines -> List.map (fun l -> "  " ^ l) lines
     | None -> [])
  @ [ ""; "" ]
  @ numbered_rows ~width ~selected items
  @ [ "" ]
  @ (match note with Some n -> [ "  " ^ n ] | None -> [])
  @ [ "  " ^ hint ]

let lines state ~width ~model_label ~cwd_display ~session_id panel =
  match panel.kind with
  | Config -> config_lines state ~width panel
  | Effects -> effects_lines state ~width panel
  | Choice_editor key ->
      choice_editor_lines state ~width panel key
  | Hooks -> hooks_lines ~width panel
  | Hook_details event -> hook_details_lines event
  | Title_setup -> title_lines state ~width ~cwd_display panel
  | Statusline_setup ->
      statusline_lines state ~width ~model_label ~cwd_display
        panel
  | Plugins -> plugins_lines ~width panel
  | Presets -> presets_lines panel
  | Preset_new -> preset_new_lines panel
  | Memories ->
      confirm_lines ~width ~selected:panel.selected
        ~title:"Enable memories?"
        ~subtitle:
          (if state.memories_enabled then
             "Memories are enabled in this TUI session."
           else "Memories are disabled in this TUI session.")
        ~items:
          [ ( "Yes, enable",
              "Save on the server for new threads without changing this thread" );
            ("Not now", "Keep memories disabled") ]
        ~learn_more:
          "Learn more: https://developers.openai.com/codex/memories"
        ()
  | Archive_confirm ->
      confirm_lines ~width ~selected:panel.selected
        ~title:"Archive this session?"
        ~subtitle:"Are you sure? This will archive the current session"
        ~items:
          [ ("No, don't archive", "Return to the current session");
            ("Yes, archive", "Archive this session now") ]
        ()
  | Delete_confirm ->
      confirm_lines ~width ~selected:panel.selected
        ~title:"Delete this session?"
        ~subtitle:
          "Cannot be undone. Subagent threads will also be deleted."
        ~items:
          [ ("No, keep this session", "Return to the current session");
            ( "Yes, delete and exit",
              "Permanently delete this session now" ) ]
        ()
  | New_conversation | Fork_conversation ->
      picker_panel_lines ~width ~selected:panel.selected
        ~title:
          (if panel.kind = New_conversation then
             "Where should the new conversation run?"
           else "Where should the forked conversation run?")
        ~items:
          [ ( "Use current Git worktree",
              Some "Keep using the current working directory" );
            ( "Create new Git worktree",
              Some
                "Create a separate checkout of this repository in another directory" ) ]
        ~hint:"enter select \xc2\xb7 esc back" ()
  | Worktrees ->
      picker_panel_lines ~width ~selected:panel.selected
        ~title:"Worktrees"
        ~items:
          [ ( "Continue current conversation",
              Some
                "Preserve this conversation in the new checkout" );
            ( "Start new conversation",
              Some
                "Open a fresh conversation in the new checkout" );
            ( "Browse worktrees",
              Some
                "Resume an owner thread or copy a working directory" ) ]
        ~hint:"enter select \xc2\xb7 esc back" ()
  | Review ->
      picker_panel_lines ~width ~selected:panel.selected
        ~title:"Select a review preset"
        ~items:
          [ ("Review against a base branch  (PR Style)", None);
            ("Review uncommitted changes", None);
            ("Review a commit", None);
            ("Custom review instructions", None) ]
        ~hint:"enter select \xc2\xb7 esc back" ()
  | Export ->
      picker_panel_lines ~width ~selected:panel.selected
        ~title:"Export conversation"
        ~subtitle:[ "Save the complete conversation as Markdown" ]
        ~items:
          [ ( "Copy to clipboard",
              Some "Copy the complete Markdown transcript" );
            ( "Save to file",
              Some "Choose a Markdown filename" ) ]
        ~hint:"enter select \xc2\xb7 esc back" ()
  | Agents_overview ->
      picker_panel_lines ~width ~selected:panel.selected
        ~title:"Shared agents unavailable"
        ~subtitle:
          [ "This session isn\xe2\x80\x99t connected to a shared background server." ]
        ~items:
          [ ( "Start background server",
              Some
                "Open `codex agents` in another terminal afterward" );
            ("Return to this session", None) ]
        ~note:
          "Starting a background server will not interrupt or move this session."
        ~hint:"enter select \xc2\xb7 esc back" ()
  | Subagents ->
      picker_panel_lines ~width ~selected:panel.selected
        ~title:"Subagents"
        ~subtitle:
          [ "Select an agent to watch. alt+\xe2\x86\x90 previous, alt+\xe2\x86\x92 next." ]
        ~items:
          [ ( "\xe2\x80\xa2 Main [default] (current)",
              Some (Option.value session_id ~default:"") ) ]
        ~hint:"enter select \xc2\xb7 esc back" ()
  | Daemon ->
      [ "  Daemon";
        "  Not connected to the local background server.";
        ""; "";
        "\xe2\x80\xba 1. Install latest public stable";
        "     Use this CLI build (disabled)  This CLI has no local package to copy";
        "     Restart background server";
        ""; "  enter select \xc2\xb7 esc back" ]
  | Tui_mode ->
      [ "  TUI mode for next launch"; ""; "" ]
      @ numbered_rows ~width ~selected:panel.selected
          [ ( "Scrollback"
              ^ (if state.tui_mode = "Scrollback" then " (current)"
                 else ""),
              Some
                "Native terminal copy, paste and scrollback" );
            ( "Fullscreen"
              ^ (if state.tui_mode = "Fullscreen" then " (current)"
                 else ""),
              Some "Scroll within Codex's fullscreen view" ) ]
      @ [ "";
          "  Restart to apply. Launch overrides still apply.";
          "  enter select \xc2\xb7 esc back" ]
  | Pets ->
      [ "  Pets unavailable" ]
      @ Codex_text.wrap_text
          { (Codex_text.wrap_options width) with
            initial_indent = "  "; subsequent_indent = "  " }
          "Pets are disabled in tmux. Terminal images don\xe2\x80\x99t stay pane-local in tmux and can corrupt scrollback or move between panes. Run Codex outside tmux to use pets."
      @ [ ""; "" ]
      @ numbered_rows ~width ~selected:panel.selected
          [ ("Close", None) ]
      @ [ ""; "  enter select \xc2\xb7 esc back" ]
  | Skills_toggle ->
      let descriptions =
        [ ("Image Gen",
           "Generate or edit images for websites, games, and more");
          ("OpenAI Docs",
           "OpenAI and Codex docs for models, skills, tasks, and setup");
          ("Review Agent", "Find actionable bugs in code changes");
          ("Skill Creator", "Create or update a skill");
          ("Skill Installer",
           "Install curated skills from openai/skills or other repos") ]
      in
      let rows =
        state.skills
        |> List.filter (fun (name, _) ->
               contains_ci name panel.filter)
        |> List.mapi (fun i (name, on) ->
               trunc width
                 ((if i = panel.selected then "\xe2\x80\xba "
                   else "  ")
                  ^ (if on then "[x] " else "[ ] ")
                  ^ Codex_text.pad_to_width name 17
                  ^ (List.assoc_opt name descriptions
                     |> Option.value ~default:"")))
      in
      [ "  Enable/Disable Skills";
        "  Turn skills on or off. Your changes are saved automatically.";
        "";
        (if panel.filter = "" then "  Type to search skills"
         else "  " ^ panel.filter);
        "" ]
      @ rows @ [ ""; ""; "";
                 "  space/enter toggle \xc2\xb7 esc close" ]
  | Rename_thread ->
      [ "  Name thread"; "";
        (if panel.input = "" then
           "\xe2\x80\xba Type a name and press Enter"
         else "\xe2\x80\xba " ^ panel.input);
        ""; "  enter submit \xc2\xb7 esc back" ]

let above_gap panel =
  match panel.kind with
  | Archive_confirm | Delete_confirm -> 4
  | _ -> 3

(* ---- key handling ---- *)

let clamp_selected panel count =
  { panel with
    selected = max 0 (min panel.selected (max 0 (count - 1))) }

let move panel count delta =
  clamp_selected
    { panel with selected = panel.selected + delta } count

let backspace s =
  if s = "" then s
  else String.sub s 0 (String.length s - 1)

let char_of_event (ev : Codex_key.event) =
  let open Codex_key in
  match ev.code with
  | Char c
    when ev.modifiers = no_mods || ev.modifiers = shift ->
      Some (String.make 1 c)
  | Text t when ev.modifiers = no_mods -> Some t
  | _ -> None

let editor_panel state panel id =
  match id with
  | "theme" -> `Theme
  | "keymap" -> `Keymap
  | "effects" ->
      `Panel
        { (panel_of_kind Effects) with
          return_to_config = true; return_tab = panel.tab;
          return_selected = panel.selected }
  | "statusline" ->
      `Panel
        { (panel_of_kind Statusline_setup) with
          selected = -1; return_to_config = true;
          return_tab = panel.tab;
          return_selected = panel.selected }
  | "title" ->
      `Panel
        { (panel_of_kind Title_setup) with
          return_to_config = true; return_tab = panel.tab;
          return_selected = panel.selected }
  | key -> (
      match choice_editor_spec key with
      | Some (_, _, choices) ->
          let current = choice_of state key in
          let rec find i = function
            | [] -> 0
            | c :: _ when c = current -> i
            | _ :: rest -> find (i + 1) rest
          in
          `Panel
            { (panel_of_kind (Choice_editor key)) with
              selected = find 0 choices;
              return_to_config = true; return_tab = panel.tab;
              return_selected = panel.selected }
      | None -> `None)

let handle_key state panel (ev : Codex_key.event) :
    state * panel option * action =
  let open Codex_key in
  let stay panel = (state, Some panel, Stay) in
  let close action = (state, None, action) in
  match panel.kind with
  | Config ->
      let rows = config_visible_rows panel in
      let count = List.length rows in
      if ev.code = Esc then
        if panel.searching || panel.filter <> "" then
          stay { panel with searching = false; filter = "";
                            selected = 0 }
        else close Close
      else if ev.code = Down then stay (move panel count 1)
      else if ev.code = Up then stay (move panel count (-1))
      else if ev.code = Right && not panel.searching then
        stay
          { panel with
            tab = min (panel.tab + 1)
                    (List.length config_sections - 1);
            selected = 0 }
      else if ev.code = Left && not panel.searching then
        stay { panel with tab = max 0 (panel.tab - 1);
                          selected = 0 }
      else if ev.code = Enter then
        (match List.nth_opt rows panel.selected with
         | None -> stay panel
         | Some row -> (
             match row.value with
             | Toggle key ->
                 let value = not (toggle_of state key) in
                 ( set_toggle state key value,
                   Some panel,
                   Report
                     ( "config",
                       key ^ "=" ^ string_of_bool value,
                       [] ) )
             | Notification_test ->
                 ( { state with
                     config_notice =
                       Some "Test scheduled in 5s \xc2\xb7 switch apps" },
                   Some panel, Test_notification )
             | Editor id -> (
                 match editor_panel state panel id with
                 | `Theme -> close Open_theme
                 | `Keymap -> close Open_keymap
                 | `Panel p -> (state, Some p, Stay)
                 | `None -> stay panel)))
      else if ev.code = Backspace && panel.searching then
        stay { panel with filter = backspace panel.filter;
                          selected = 0 }
      else
        (match char_of_event ev with
         | Some "/" when not panel.searching ->
             stay { panel with searching = true; filter = "";
                               selected = 0 }
         | Some s when panel.searching ->
             stay { panel with filter = panel.filter ^ s;
                               selected = 0 }
         | _ -> stay panel)
  | Effects ->
      if ev.code = Esc then (state, None, Back_to_config panel)
      else if ev.code = Down then stay (move panel 2 1)
      else if ev.code = Up then stay (move panel 2 (-1))
      else if ev.code = Enter then
        let key =
          if panel.selected = 0 then "animations"
          else "composer-stars"
        in
        let value = not (toggle_of state key) in
        ( set_toggle state key value, Some panel,
          Report ("config", key ^ "=" ^ string_of_bool value, []) )
      else stay panel
  | Choice_editor key -> (
      match choice_editor_spec key with
      | None -> close Close
      | Some (_, _, choices) ->
          if ev.code = Esc then (state, None, Back_to_config panel)
          else if ev.code = Down then
            stay (move panel (List.length choices) 1)
          else if ev.code = Up then
            stay (move panel (List.length choices) (-1))
          else if ev.code = Enter then
            (match List.nth_opt choices panel.selected with
             | Some value ->
                 ( set_choice state key value,
                   Some
                     { (panel_of_kind Config) with
                       tab = panel.return_tab;
                       selected = panel.return_selected },
                   Report ("config", key ^ "=" ^ value, []) )
             | None -> stay panel)
          else stay panel)
  | Hooks ->
      if ev.code = Esc then close Close
      else if ev.code = Down then
        stay (move panel (List.length hook_events) 1)
      else if ev.code = Up then
        stay (move panel (List.length hook_events) (-1))
      else if ev.code = Enter then
        (match List.nth_opt hook_events panel.selected with
         | Some (name, _) ->
             ( state,
               Some
                 { (panel_of_kind (Hook_details name)) with
                   selected = panel.selected },
               Stay )
         | None -> stay panel)
      else stay panel
  | Hook_details _ ->
      if ev.code = Esc then
        ( state,
          Some { (panel_of_kind Hooks) with
                 selected = panel.selected },
          Stay )
      else stay panel
  | Title_setup | Statusline_setup ->
      let is_title = panel.kind = Title_setup in
      let items =
        if is_title then state.title_items
        else state.statusline_items
      in
      let visible =
        List.filter
          (fun (id, _) -> contains_ci id panel.filter) items
      in
      let count = List.length visible in
      let min_selected = if is_title then 0 else -1 in
      if ev.code = Esc then
        if panel.return_to_config then
          (state, None, Back_to_config panel)
        else close Close
      else if ev.code = Down then
        stay
          { panel with
            selected = min (panel.selected + 1) (count - 1) }
      else if ev.code = Up then
        stay
          { panel with
            selected = max min_selected (panel.selected - 1) }
      else if ev.code = Enter then
        let chosen =
          items
          |> List.filter_map (fun (id, on) ->
                 if on then Some id else None)
          |> String.concat ","
        in
        ( state,
          (if panel.return_to_config then
             Some
               { (panel_of_kind Config) with
                 tab = panel.return_tab;
                 selected = panel.return_selected }
           else None),
          Report
            ( (if is_title then "title" else "statusline"),
              chosen, [] ) )
      else if ev = plain (Char ' ') then
        if (not is_title) && panel.selected < 0 then
          ( { state with
              statusline_colors = not state.statusline_colors },
            Some panel, Stay )
        else
          (match List.nth_opt visible panel.selected with
           | Some (id, _) ->
               let flip items =
                 List.map
                   (fun (k, v) -> if k = id then (k, not v) else (k, v))
                   items
               in
               let state =
                 if is_title then
                   { state with title_items = flip items }
                 else
                   { state with statusline_items = flip items }
               in
               (state, Some panel, Stay)
           | None -> stay panel)
      else if ev.code = Left || ev.code = Right then
        (* reorder the selected checklist item *)
        let delta = if ev.code = Left then -1 else 1 in
        (match List.nth_opt visible panel.selected with
         | Some (id, _) ->
             let arr = Array.of_list items in
             let idx =
               let rec find i =
                 if i >= Array.length arr then -1
                 else if fst arr.(i) = id then i
                 else find (i + 1)
               in
               find 0
             in
             let target = idx + delta in
             if idx < 0 || target < 0
                || target >= Array.length arr
             then stay panel
             else (
               let tmp = arr.(idx) in
               arr.(idx) <- arr.(target);
               arr.(target) <- tmp;
               let items = Array.to_list arr in
               let state =
                 if is_title then
                   { state with title_items = items }
                 else
                   { state with statusline_items = items }
               in
               ( state,
                 Some { panel with
                        selected =
                          max min_selected
                            (min (panel.selected + delta)
                               (count - 1)) },
                 Stay ))
         | None -> stay panel)
      else if ev.code = Backspace then
        stay { panel with filter = backspace panel.filter;
                          selected = min_selected }
      else
        (match char_of_event ev with
         | Some s ->
             stay { panel with filter = panel.filter ^ s;
                               selected = min_selected }
         | None -> stay panel)
  | Plugins ->
      if ev.code = Esc then close Close
      else if ev.code = Right then
        stay { panel with tab = min (panel.tab + 1) 3 }
      else if ev.code = Left then
        stay { panel with tab = max 0 (panel.tab - 1) }
      else if ev.code = Backspace then
        stay { panel with filter = backspace panel.filter }
      else
        (match char_of_event ev with
         | Some s -> stay { panel with filter = panel.filter ^ s }
         | None -> stay panel)
  | Presets ->
      if ev.code = Esc then close Close
      else
        (match char_of_event ev with
         | Some "n" ->
             (state, Some (panel_of_kind Preset_new), Stay)
         | _ -> stay panel)
  | Preset_new ->
      if ev.code = Esc then
        (state, Some (panel_of_kind Presets), Stay)
      else if ev.code = Enter then
        if panel.input = "" then stay panel
        else
          ( state, None,
            Report ("presets", panel.input, []) )
      else if ev.code = Backspace then
        stay { panel with input = backspace panel.input }
      else
        (match char_of_event ev with
         | Some s -> stay { panel with input = panel.input ^ s }
         | None -> stay panel)
  | Memories | Archive_confirm | Delete_confirm ->
      if ev.code = Esc then close Close
      else if ev.code = Down then stay (move panel 2 1)
      else if ev.code = Up then stay (move panel 2 (-1))
      else if ev.code = Enter then
        (match (panel.kind, panel.selected) with
         | Memories, 0 ->
             ( { state with memories_enabled = true }, None,
               Report ("memories", "enable", []) )
         | Memories, _ -> close Close
         | Archive_confirm, 1 ->
             (state, None, Quit_report ("archive", ""))
         | Delete_confirm, 1 ->
             (state, None, Quit_report ("delete", ""))
         | _ -> close Close)
      else stay panel
  | New_conversation | Fork_conversation ->
      if ev.code = Esc then close Close
      else if ev.code = Down then stay (move panel 2 1)
      else if ev.code = Up then stay (move panel 2 (-1))
      else if ev.code = Enter then
        if panel.selected = 0 then
          ( state, None,
            Fresh_session
              (if panel.kind = New_conversation then "new"
               else "fork") )
        else
          ( state, None,
            Report
              ( (if panel.kind = New_conversation then "new"
                 else "fork"),
                "worktree", [] ) )
      else stay panel
  | Worktrees | Review | Export | Agents_overview | Subagents
  | Daemon | Tui_mode | Pets ->
      let count =
        match panel.kind with
        | Worktrees -> 3
        | Review -> 4
        | Export | Agents_overview | Tui_mode -> 2
        | _ -> 1
      in
      if ev.code = Esc then close Close
      else if ev.code = Down then stay (move panel count 1)
      else if ev.code = Up then stay (move panel count (-1))
      else if ev.code = Enter then
        (match panel.kind with
         | Tui_mode ->
             let mode =
               if panel.selected = 0 then "Scrollback"
               else "Fullscreen"
             in
             ( { state with tui_mode = mode }, None,
               Report
                 ( "tui", String.lowercase_ascii mode,
                   [ "\xe2\x80\xa2 Saved TUI mode: " ^ mode
                     ^ ". Restart Codex to apply; launch overrides still";
                     "apply." ] ) )
         | Export ->
             ( state, None,
               Report
                 ( "export",
                   (if panel.selected = 0 then "clipboard"
                    else "file"),
                   [] ) )
         | Review ->
             ( state, None,
               Report
                 ("review", string_of_int panel.selected, []) )
         | Worktrees ->
             ( state, None,
               Report
                 ( "worktree",
                   string_of_int panel.selected, [] ) )
         | Agents_overview ->
             if panel.selected = 0 then
               (state, None, Report ("agents", "start", []))
             else close Close
         | Daemon ->
             (state, None, Report ("daemon", "install", []))
         | _ -> close Close)
      else stay panel
  | Skills_toggle ->
      let visible =
        List.filter
          (fun (name, _) -> contains_ci name panel.filter)
          state.skills
      in
      if ev.code = Esc then
        let enabled =
          List.length
            (List.filter (fun (_, on) -> on) state.skills)
        in
        let disabled = List.length state.skills - enabled in
        if disabled = 0 then close Close
        else
          ( state, None,
            Notice
              [ Printf.sprintf
                  "\xe2\x80\xa2 0 skills enabled, %d skills disabled"
                  disabled ] )
      else if ev.code = Down then
        stay (move panel (List.length visible) 1)
      else if ev.code = Up then
        stay (move panel (List.length visible) (-1))
      else if ev.code = Enter || ev = plain (Char ' ') then
        (match List.nth_opt visible panel.selected with
         | Some (name, _) ->
             ( { state with
                 skills =
                   List.map
                     (fun (n, on) ->
                       if n = name then (n, not on) else (n, on))
                     state.skills },
               Some panel, Report ("skills", name, []) )
         | None -> stay panel)
      else if ev.code = Backspace then
        stay { panel with filter = backspace panel.filter;
                          selected = 0 }
      else
        (match char_of_event ev with
         | Some s ->
             stay { panel with filter = panel.filter ^ s;
                               selected = 0 }
         | None -> stay panel)
  | Rename_thread ->
      if ev.code = Esc then close Close
      else if ev.code = Enter then
        (* chatwidget.rs normalize_thread_name: Rust
           str::trim (Unicode White_Space), not OCaml
           String.trim (ASCII only). *)
        let name =
          Codex_markdown_table_render.trim_whitespace
            panel.input
        in
        if name = "" then stay panel
        else (state, None, Rename_to name)
      else if ev.code = Backspace then
        stay { panel with input = backspace panel.input }
      else
        (match char_of_event ev with
         | Some s -> stay { panel with input = panel.input ^ s }
         | None -> stay panel)


(* ---- notice-only dispatch commands ---- *)

(* Returns (state, notice lines) for commands whose
   oracle surface is a transcript notice cell, or None
   when the command is not notice-dispatched here.
   [has_history] gates /recap and /side; [model_label]
   feeds the /plan notice. *)
let notice_of_command state ~width ~has_history ~model_label
    command args =
  let bullet text = bullet_notice ~width text in
  let error text = error_notice ~width text in
  match command with
  | "approve" ->
      Some
        ( state,
          bullet
            "No recent auto-review denials in this thread. Denials are recorded after auto-review rejects an action." )
  | "usage" ->
      Some (state, error "Sign in with ChatGPT to use /usage.")
  | "ide" ->
      Some
        ( state,
          bullet
            "IDE context could not be enabled. Open this project in VS Code or Cursor with the Codex extension active." )
  | "import" ->
      Some
        ( state,
          bullet "No compatible setup was found to import." )
  | "recap" ->
      if has_history then None
      else
        Some
          ( state,
            error "There is no conversation history to recap." )
  | "side" | "btw" ->
      if has_history then None
      else
        Some
          ( state,
            error
              ("'/" ^ command
               ^ "' is unavailable until the current conversation has started. Send a message first, then try /"
               ^ command ^ " again.") )
  | "daybreak" ->
      Some
        ( state,
          error
            "Daybreak requires the OpenAI provider with either ChatGPT sign-in or an API key with Daybreak support enabled." )
  | "copy" ->
      if has_history then None
      else Some (state, bullet "Nothing to copy")
  | "stop" ->
      Some (state, bullet "Stopping all background terminals.")
  | "compact" ->
      Some (state, bullet "Context compacted \xc2\xb7 0s")
  | "plan" ->
      let model =
        let label = model_label in
        if String.length label > 8
           && String.sub label (String.length label - 8) 8
              = " default"
        then String.sub label 0 (String.length label - 8)
        else label
      in
      Some
        ( { state with plan_mode = true },
          bullet
            ("Model changed to " ^ model
             ^ " medium for Plan mode."
             ^ if args = "" then "" else "") )
  | "raw" ->
      let raw = not state.raw_mode in
      Some
        ( { state with raw_mode = raw },
          bullet
            (if raw then
               "Raw output mode on: transcript text is shown for clean terminal selection."
             else "Raw output mode off: rich transcript rendering restored.") )
  | _ -> None

let unrecognized_lines ~width name =
  bullet_notice ~width
    ("Unrecognized command '/" ^ name
     ^ "'. Type \"/\" for a list of supported commands.")

