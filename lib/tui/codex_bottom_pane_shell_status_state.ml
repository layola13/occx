(* Bottom-pane shell / status-surface / slash-gating
   decision state (tui support round eight line B,
   2026-12-27).  Mirrors upstream bottom_pane/mod.rs,
   chat_composer/status_surface_tests.rs and
   slash_commands.rs semantics.  Fail-open first: a typed
   approval shortcut during the typing-idle delay stays
   composer text and never submits an approval, esc
   dismisses popups instead of interrupting the task,
   feature-gated slash commands never resolve for
   dispatch, and a dismissed delayed approval never
   resurfaces.  Live bottom pane does not yet delegate
   to this module (live-wired 0). *)

(* ---- slash command gating (slash_commands.rs) ---- *)

type flags = {
  collaboration_modes : bool;
  connectors : bool;
  plugins : bool;
  token_activity : bool;
  service_tiers : bool;
  daybreak : bool;
  goal : bool;
  persistent : bool;
  pets : bool;
  dots : bool;
  voice : bool;
  worktrees : bool;
  elevate_sandbox : bool;
  side_conversation : bool;
}

let no_flags =
  { collaboration_modes = false; connectors = false;
    plugins = false; token_activity = false;
    service_tiers = false; daybreak = false; goal = false;
    persistent = false; pets = false; dots = false;
    voice = false; worktrees = false;
    elevate_sandbox = false; side_conversation = false }

let all_flags =
  { collaboration_modes = true; connectors = true;
    plugins = true; token_activity = true;
    service_tiers = true; daybreak = true; goal = true;
    persistent = true; pets = true; dots = true;
    voice = true; worktrees = true;
    elevate_sandbox = true; side_conversation = false }

(* Presentation order is enum order upstream; the second
   component marks side-conversation availability. *)
let builtins =
  [ ("model", false); ("presets", false);
    ("daybreak", false); ("ide", true);
    ("permissions", false); ("keymap", false);
    ("vim", false); ("setup-default-sandbox", false);
    ("experimental", false); ("approve", false);
    ("memories", false); ("skills", false);
    ("import", false); ("hooks", false);
    ("review", false); ("rename", true); ("new", false);
    ("archive", true); ("delete", false);
    ("resume", false); ("fork", false);
    ("worktree", false); ("app", false); ("init", false);
    ("compact", false); ("config", false);
    ("recap", false); ("plan", false); ("voice", false);
    ("goal", false); ("persistent", false);
    ("agents", true); ("dot", true); ("side", false);
    ("btw", false); ("copy", true); ("export", true);
    ("raw", true); ("tui", false); ("diff", true);
    ("mention", true); ("status", true);
    ("daemon", true); ("rc", true); ("warnings", true);
    ("cd", false); ("pwd", true); ("usage", true);
    ("debug-config", false); ("title", false);
    ("statusline", false); ("theme", false);
    ("pets", false); ("mcp", false); ("apps", false);
    ("plugins", false); ("logout", false);
    ("quit", false); ("exit", false);
    ("feedback", false); ("rollout", false);
    ("ps", false); ("stop", false); ("clear", false);
    ("test-approval", false); ("subagents", false);
    ("debug-m-drop", false); ("debug-m-update", false) ]

let gate_ok f name =
  match name with
  | "setup-default-sandbox" -> f.elevate_sandbox
  | "plan" -> f.collaboration_modes
  | "apps" -> f.connectors
  | "plugins" -> f.plugins
  | "usage" -> f.token_activity
  | "goal" -> f.goal || f.persistent
  | "persistent" -> f.persistent
  | "pets" -> f.pets
  | "dot" -> f.dots
  | "worktree" -> f.worktrees
  | "voice" -> f.voice
  | "daybreak" -> f.daybreak
  | _ -> true

let builtins_for_input f =
  List.filter_map
    (fun (name, side_ok) ->
      if gate_ok f name
         && ((not f.side_conversation) || side_ok)
      then Some name
      else None)
    builtins

(* Aliases resolve to the canonical command name; the
   goal command also accepts any positive run of o's. *)
let canonical name =
  match name with
  | "clean" -> Some "stop"
  | "cwd" -> Some "pwd"
  | "pet" -> Some "pets"
  | "remote" -> Some "rc"
  | _ ->
      if List.exists (fun (n, _) -> n = name) builtins
      then Some name
      else
        let n = String.length name in
        if n > 3 && name.[0] = 'g'
           && String.sub name (n - 2) 2 = "al"
           && (let ok = ref true in
               for i = 1 to n - 3 do
                 if name.[i] <> 'o' then ok := false
               done;
               !ok)
        then Some "goal"
        else None

(* Exact lookup: token-activity, daybreak and
   side-conversation gating are dispatch-enforced, so
   lookup still resolves those names (the typed command
   produces a specific unavailable message); every other
   feature gate hides the command from lookup too. *)
let find_builtin name f =
  match canonical name with
  | None -> None
  | Some cmd ->
      let f' =
        { f with token_activity = true; daybreak = true;
                 side_conversation = false }
      in
      if List.mem cmd (builtins_for_input f')
      then Some cmd
      else None

(* Popup list: debug commands and apps are hidden, side
   conversations still show unavailable commands (without
   enabling dispatch), service tiers sit right after
   model when enabled. *)
let commands_for_popup f tiers =
  let visible =
    builtins_for_input { f with side_conversation = false }
  in
  List.concat_map
    (fun name ->
      if String.length name >= 5
         && String.sub name 0 5 = "debug"
         || name = "apps"
      then []
      else if name = "model" && f.service_tiers
      then name :: tiers
      else [ name ])
    visible

let find_slash name f tiers =
  match find_builtin name f with
  | Some _ as hit -> hit
  | None ->
      if f.service_tiers && List.mem name tiers
      then Some name
      else None

(* ---- approval delay (bottom_pane/mod.rs) ---- *)

let prompt_typing_idle_delay_ms = 1000

type approval_placement = Show_now | Delayed

let approval_placement ~last_activity_ms ~now_ms =
  match last_activity_ms with
  | None -> Show_now
  | Some t ->
      if now_ms - t >= prompt_typing_idle_delay_ms
      then Show_now
      else Delayed

(* A delayed approval surfaces only once the idle
   deadline measured from the latest activity passes;
   continued typing pushes the deadline out. *)
let delayed_approval_due ~last_activity_ms ~now_ms =
  now_ms - last_activity_ms >= prompt_typing_idle_delay_ms

(* While delayed, approval shortcut letters are composer
   text; only a visible modal consumes them. *)
type shortcut_route = Composer_text | Approval_decision

let shortcut_route placement =
  match placement with
  | Delayed -> Composer_text
  | Show_now -> Approval_decision

(* ---- view stack / dismissal ---- *)

(* Dismissing by request id removes the matching view
   wherever it sits in the stack; no match is false and
   leaves the stack untouched. *)
let dismiss_view stack request_id =
  if List.exists (fun (_, id) -> id = Some request_id) stack
  then
    ( true,
      List.filter
        (fun (_, id) -> id <> Some request_id)
        stack )
  else (false, stack)

let complete_top stack =
  match List.rev stack with
  | [] -> []
  | _ :: rest -> List.rev rest

(* ---- esc / ctrl-c routing ---- *)

type esc_context =
  | Shortcut_help_open
  | Inline_banner_only
  | Skill_popup
  | Slash_popup
  | Agent_command_no_popup
  | Agent_picker_just_dismissed_release
  | Selection_view
  | View_wants_esc
  | Running_no_popup
  | Idle_no_popup

type esc_outcome =
  | Close_shortcut_help
  | Dismiss_banner
  | Dismiss_popup
  | Keep_editing
  | Ignore_release
  | Route_to_view
  | Interrupt_task
  | Noop

let esc_outcome = function
  | Shortcut_help_open -> Close_shortcut_help
  | Inline_banner_only -> Dismiss_banner
  | Skill_popup | Slash_popup -> Dismiss_popup
  | Agent_command_no_popup -> Keep_editing
  | Agent_picker_just_dismissed_release -> Ignore_release
  | Selection_view | View_wants_esc -> Route_to_view
  | Running_no_popup -> Interrupt_task
  | Idle_no_popup -> Noop

(* A remapped interrupt key replaces esc: esc stays
   local, the configured key interrupts even while an
   agent command is being edited. *)
let interrupt_key_outcome ~pressed ~configured ~editing =
  if pressed = configured then Interrupt_task
  else if editing then Keep_editing
  else Noop

type ctrl_c_context =
  | Modal_open
  | History_search_open
  | Vim_count_pending
  | Nothing_open

type ctrl_c_outcome = {
  handled : bool;
  quit_hint : bool;
  draft_kept : bool;
}

let ctrl_c_outcome = function
  | Modal_open ->
      { handled = true; quit_hint = false;
        draft_kept = true }
  | History_search_open | Vim_count_pending ->
      { handled = true; quit_hint = false;
        draft_kept = true }
  | Nothing_open ->
      { handled = false; quit_hint = true;
        draft_kept = true }

(* Transition-key guard: press/repeat/release of the
   activation key are consumed until release, even with
   an intervening modal; enhanced keys let the next
   intentional press through without a release. *)
type key_kind = Press | Repeat | Release

let transition_key_consumed ~enhanced ~guard_armed kind =
  if not guard_armed then false
  else if enhanced then kind <> Press
  else true

(* Release events never reach the active view handler. *)
let view_handles kind = kind <> Release

(* Empty paste is rejected; a real paste completion
   clears stacked views and restores composer input,
   never routing to covered views. *)
let paste_completion ~text =
  if text = "" then `Rejected else `Clear_stack_restore

(* ---- status surface layout decisions ---- *)

(* Rows are budgeted top-down: draft first, then basic
   footer, thumbnails, extra status; a popup takes the
   thumbnail space.  Returns (draft, footer, thumbs,
   extra) row counts within [budget]. *)
let status_row_budget ~budget ~draft ~footer ~thumbs
    ~extra ~popup_open =
  let thumbs = if popup_open then 0 else thumbs in
  let take remaining want =
    let got = min remaining want in
    (got, remaining - got)
  in
  let d, r = take budget draft in
  let f, r = take r footer in
  let t, r = take r thumbs in
  let e, _ = take r extra in
  (d, f, t, e)

(* A hint row is shown only when the complete hint fits;
   an oversized goal/status yields to an eligible whole
   hint instead of truncating. *)
let whole_hint_fits ~width ~hint =
  String.length hint <= width

let hint_row ~width ~primary ~fallback =
  if whole_hint_fits ~width ~hint:primary then Some primary
  else if whole_hint_fits ~width ~hint:fallback
  then Some fallback
  else None

(* Link text clips to the footer layout without an
   ellipsis marker inside the link cells. *)
let clip_link ~width text =
  if String.length text <= width then text
  else String.sub text 0 (max 0 width)

(* Wrapped status rows never exceed the host budget. *)
let wrap_rows ~width ~budget text =
  if width <= 0 || budget <= 0 then []
  else
    let rec go s acc =
      if s = "" || List.length acc >= budget
      then List.rev acc
      else if String.length s <= width
      then List.rev (s :: acc)
      else
        go
          (String.sub s width (String.length s - width))
          (String.sub s 0 width :: acc)
    in
    go text []

(* Shortcut-help geometry: help sits above the prompt,
   the close row is last, and tiny heights keep input
   plus close hint visible. *)
let shortcut_help_rows ~height ~extra_prompt_rows =
  let close_row = height - 1 in
  let prompt_row = close_row - 3 - extra_prompt_rows in
  (prompt_row - 1, prompt_row, close_row)

let close_hint ~width ~binding =
  let full = "? / " ^ binding ^ " close" in
  if String.length full <= width then full
  else "? / esc close"
