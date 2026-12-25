(* App agent navigation + conversation workspace.
   Upstream (52baeae): app/agent_navigation.rs (641),
   app/conversation_workspace.rs (535), multi_agents.rs
   format_agent_picker_item_name/shortcuts slice.
   Transcription only (hard rule until 2026-12-24
   07:36 CST; no network/login/debug/pty).
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer+scrollback,
   tui_notty paint/events/mouse, tui_input editor,
   tui_dialog picker, permission.ml hybrid
   Once/Always/Reject shape, tui_util width/grapheme.
   ococ has no spawn-order agent picker, parent-owned
   child set, or docked Command Center workspace;
   new-written codex surface.  0 lines moved.
   Approximations: ThreadId/Uuid strings, Rect as
   tuples, key/mouse events as tags, async app-server
   calls as decision plans, Style as tags. *)

(* ---- multi_agents.rs naming/shortcuts ---- *)
let trim s =
  let n = String.length s in
  let rec lo i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n')
    then lo (i + 1) else i
  in
  let rec hi i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t'
                 || s.[i - 1] = '\n')
    then hi (i - 1) else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

let non_empty_trimmed = function
  | None -> None
  | Some s -> (match trim s with "" -> None | t -> Some t)

let format_agent_picker_item_name nickname role is_primary =
  if is_primary then "Main [default]"
  else
    match (non_empty_trimmed nickname, non_empty_trimmed role) with
    | Some n, Some r -> n ^ " [" ^ r ^ "]"
    | Some n, None -> n
    | None, Some r -> "[" ^ r ^ "]"
    | None, None -> "Agent"

let previous_agent_shortcut = "alt+Left"
let next_agent_shortcut = "alt+Right"
let picker_subtitle =
  "Select an agent to watch. " ^ previous_agent_shortcut
  ^ " previous, " ^ next_agent_shortcut ^ " next."
let no_agents_wording = "No agents available yet."

(* previous/next_agent_shortcut_matches: canonical
   alt+Left / alt+Right via is_press (Press or Repeat,
   normalized parts), plus -- macOS only, and only when
   the caller allows the word-motion fallback (empty
   composer) -- alt+b / alt+f with exactly ALT modifiers
   on Press/Repeat.  [macos] is the cfg target. *)
let agent_shortcut_matches ~macos ~allow_word_motion_fallback
    ~kind ~arrow ~fallback_char (ev : Codex_key.event) =
  let press_or_repeat = kind = `Press || kind = `Repeat in
  let normalized = Codex_key.normalize_event ev in
  let canonical =
    press_or_repeat
    && normalized.Codex_key.code = arrow
    && normalized.Codex_key.modifiers = Codex_key.alt
  in
  let fallback =
    macos && allow_word_motion_fallback && press_or_repeat
    && ev.Codex_key.code = Codex_key.Char fallback_char
    && ev.Codex_key.modifiers = Codex_key.alt
  in
  canonical || fallback

let previous_agent_shortcut_matches ~macos
    ~allow_word_motion_fallback ~kind ev =
  agent_shortcut_matches ~macos ~allow_word_motion_fallback
    ~kind ~arrow:Codex_key.Left ~fallback_char:'b' ev

let next_agent_shortcut_matches ~macos
    ~allow_word_motion_fallback ~kind ev =
  agent_shortcut_matches ~macos ~allow_word_motion_fallback
    ~kind ~arrow:Codex_key.Right ~fallback_char:'f' ev

(* sub_agent_activity_display: Started hints running,
   Interrupted/Completed stop liveness, Interacted is
   not displayed at all; an unparseable agent thread id
   also yields None. *)
type sub_agent_activity_kind =
  | Activity_started
  | Activity_interacted
  | Activity_interrupted
  | Activity_completed

type sub_agent_activity_display = {
  activity_thread_id : string;
  activity_agent_path : string;
  activity_is_running_hint : bool;
}

(* ThreadId::from_string is Uuid::parse_str: hyphenated,
   simple (32 hex), braced and urn forms all parse, and
   the value displays canonical hyphenated lowercase. *)
let parse_thread_id text =
  let hex c =
    (c >= '0' && c <= '9')
    || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  let digits =
    let stripped =
      if
        String.length text >= 9
        && String.lowercase_ascii (String.sub text 0 9)
           = "urn:uuid:"
      then String.sub text 9 (String.length text - 9)
      else if
        String.length text >= 2 && text.[0] = '{'
        && text.[String.length text - 1] = '}'
      then String.sub text 1 (String.length text - 2)
      else text
    in
    if String.length stripped = 36 then
      let ok =
        List.for_all
          (fun i ->
            if i = 8 || i = 13 || i = 18 || i = 23 then
              stripped.[i] = '-'
            else hex stripped.[i])
          (List.init 36 Fun.id)
      in
      if ok then
        Some
          (String.concat ""
             (String.split_on_char '-' stripped))
      else None
    else if
      String.length stripped = 32
      && List.for_all
           (fun i -> hex stripped.[i])
           (List.init 32 Fun.id)
    then Some stripped
    else None
  in
  match digits with
  | None -> None
  | Some digits ->
      let d = String.lowercase_ascii digits in
      Some
        (String.sub d 0 8 ^ "-" ^ String.sub d 8 4 ^ "-"
         ^ String.sub d 12 4 ^ "-" ^ String.sub d 16 4 ^ "-"
         ^ String.sub d 20 12)

let sub_agent_activity_display ~kind ~agent_thread_id
    ~agent_path =
  match kind with
  | Activity_interacted -> None
  | Activity_started | Activity_interrupted
  | Activity_completed -> (
      match parse_thread_id agent_thread_id with
      | None -> None
      | Some thread_id ->
          Some
            { activity_thread_id = thread_id;
              activity_agent_path = agent_path;
              activity_is_running_hint =
                kind = Activity_started })

(* ---- agent_navigation.rs ---- *)
type picker_entry = {
  nickname : string option;
  role : string option;
  agent_path : string option;
  is_running : bool;
  is_closed : bool;
}

type refresh_state = {
  root : string;
  request_id : string;
  visibility_changed : string list;
  follow_up_requested : bool;
}

type navigation_state = {
  threads : (string * picker_entry) list;
  order : string list; (* first-seen spawn order *)
  stopped : string list;
  parent_owned : string list;
  picker_excluded : string list;
  pending_approvals : string list;
  picker_row_ids : string list;
  picker_refresh : refresh_state option;
  needs_discovery : bool;
  backfilled : bool;
}

let empty_navigation =
  { threads = []; order = []; stopped = [];
    parent_owned = []; picker_excluded = [];
    pending_approvals = []; picker_row_ids = [];
    picker_refresh = None; needs_discovery = false;
    backfilled = false }

let mem x xs = List.mem x xs
let add x xs = if mem x xs then xs else xs @ [ x ]
let remove_id x xs = List.filter (fun y -> y <> x) xs
let get_entry st id = List.assoc_opt id st.threads

let set_entry st id entry =
  let threads =
    if mem id (List.map fst st.threads) then
      List.map (fun (k, v) -> if k = id then (k, entry) else (k, v))
        st.threads
    else st.threads @ [ (id, entry) ]
  in
  let order =
    if mem id st.order then st.order else st.order @ [ id ]
  in
  { st with threads; order }

(* begin_visit: parent-owned mark/unmark root, backfilled
   cleared, outstanding refresh dropped and folded into
   needs_discovery (previous visit no longer authoritative). *)
let begin_visit st ~root ~parent_owned =
  { st with
    parent_owned =
      (if parent_owned then add root st.parent_owned
       else remove_id root st.parent_owned);
    backfilled = false;
    needs_discovery =
      st.needs_discovery || st.picker_refresh <> None;
    picker_refresh = None }

(* begin_picker_refresh coalesces same-root refreshes:
   None while one for that root is outstanding; a new
   root replaces it and clears needs_discovery. *)
let begin_picker_refresh st ~root ~request_id =
  match st.picker_refresh with
  | Some r when r.root = root -> (st, None)
  | _ ->
      ( { st with
          needs_discovery = false;
          picker_refresh =
            Some { root; request_id; visibility_changed = [];
                   follow_up_requested = false } },
        Some request_id )

let queue_picker_refresh st ~root =
  match st.picker_refresh with
  | Some r when r.root = root ->
      ( { st with
          picker_refresh =
            Some { r with follow_up_requested = true } },
        true )
  | _ -> (st, false)

let finish_picker_refresh st ~root ~request_id =
  match st.picker_refresh with
  | Some r when r.root = root && r.request_id = request_id ->
      ({ st with picker_refresh = None }, Some r)
  | _ -> (st, None)

let is_parent_owned st id = mem id st.parent_owned
let mark_parent_owned st id =
  { st with parent_owned = add id st.parent_owned }

let is_empty_picker st =
  List.for_all (fun (id, _) -> mem id st.picker_excluded)
    st.threads

(* upsert preserves first-seen order, previous agent_path,
   and previous running unless now closed. *)
let upsert st ~id ~nickname ~role ~is_closed =
  let prev_path, prev_running =
    match get_entry st id with
    | Some e -> (e.agent_path, e.is_running)
    | None -> (None, false)
  in
  set_entry st id
    { nickname; role; agent_path = prev_path;
      is_running = prev_running && not is_closed; is_closed }

(* record_sub_agent_activity: running hint revives only
   when not closed and not in stopped set; otherwise the
   thread is pinned stopped so delayed activity cannot
   revive terminal liveness. *)
let record_sub_agent_activity st ~id ~agent_path ~running_hint =
  let base =
    match get_entry st id with
    | Some e -> e
    | None ->
        { nickname = None; role = None; agent_path = None;
          is_running = false; is_closed = false }
  in
  let revive =
    running_hint && not base.is_closed && not (mem id st.stopped)
  in
  let st =
    set_entry st id
      { base with agent_path = Some agent_path;
                  is_running = revive }
  in
  if revive then st else { st with stopped = add id st.stopped }

let set_running st id is_running =
  match get_entry st id with
  | Some e -> set_entry st id { e with is_running }
  | None -> st

let mark_running st id =
  match get_entry st id with
  | Some e when e.is_closed -> st
  | _ ->
      set_running { st with stopped = remove_id id st.stopped }
        id true

let mark_stopped st id =
  set_running { st with stopped = add id st.stopped } id false

let set_agent_path st id = function
  | None -> st
  | Some path ->
      (match get_entry st id with
       | Some e -> set_entry st id { e with agent_path = Some path }
       | None -> st)

(* mark_closed keeps the entry in order (reviewable,
   navigation does not reshuffle); absent id upserts a
   closed nameless entry. *)
let mark_closed st id =
  match get_entry st id with
  | Some e ->
      set_entry st id { e with is_closed = true; is_running = false }
  | None -> upsert st ~id ~nickname:None ~role:None ~is_closed:true

let clear_navigation _st = empty_navigation

(* remove is only for opportunistic entries the backend
   confirmed gone: drops metadata, order, stopped,
   parent-owned and exclusion (not pending approvals). *)
let remove_thread st id =
  { st with
    threads = List.filter (fun (k, _) -> k <> id) st.threads;
    order = remove_id id st.order;
    stopped = remove_id id st.stopped;
    parent_owned = remove_id id st.parent_owned;
    picker_excluded = remove_id id st.picker_excluded }

let has_child_thread st ~root =
  List.exists
    (fun (id, _) ->
      Some id <> root && not (mem id st.picker_excluded))
    st.threads

let ordered_threads st =
  List.filter_map
    (fun id ->
      match get_entry st id with
      | Some e -> Some (id, e)
      | None -> None)
    st.order

let visible_threads st =
  List.filter
    (fun (id, _) -> not (mem id st.picker_excluded))
    (ordered_threads st)

let pending_approval_threads st =
  List.filter
    (fun id ->
      mem id st.pending_approvals
      && not (mem id st.picker_excluded))
    st.order

type picker_visibility = Visible | Hidden

let visibility_for_notification = function
  | `Thread_archived -> Some Hidden
  | `Thread_unarchived -> Some Visible
  | `Other -> None

(* Hidden: mark stopped; exclusion tracked only when the
   thread is known or a refresh is outstanding (so a
   refresh reply cannot resurrect it, but stray archive
   notices do not accumulate).  Either way the refresh
   records the visibility change. *)
let set_picker_visibility st id visibility =
  let track_hidden =
    get_entry st id <> None || st.picker_refresh <> None
  in
  let st =
    match visibility with
    | Visible ->
        { st with picker_excluded = remove_id id st.picker_excluded }
    | Hidden ->
        let st = mark_stopped st id in
        if track_hidden then
          { st with picker_excluded = add id st.picker_excluded }
        else st
  in
  match st.picker_refresh with
  | Some r ->
      { st with
        picker_refresh =
          Some { r with
                 visibility_changed = add id r.visibility_changed } }
  | None -> st

let prune_untracked_exclusions st =
  { st with
    picker_excluded =
      List.filter (fun id -> get_entry st id <> None)
        st.picker_excluded }

let ordered_path_backed_subagents st ~root =
  List.filter
    (fun (id, e) ->
      Some id <> root && non_empty_trimmed e.agent_path <> None)
    (visible_threads st)

let tracked_thread_ids st = List.map fst (ordered_threads st)

type navigation_direction = Previous | Next

(* adjacent wraps in spawn order, skipping ids without
   metadata or excluded; None current / unknown current /
   no other visible thread all yield None. *)
let adjacent_thread_id st ~current direction =
  match current with
  | None -> None
  | Some cur ->
      let order = Array.of_list st.order in
      let n = Array.length order in
      let rec pos i =
        if i >= n then None
        else if order.(i) = cur then Some i
        else pos (i + 1)
      in
      (match pos 0 with
       | None -> None
       | Some idx ->
           let rec go offset =
             if offset >= n then None
             else
               let j =
                 match direction with
                 | Next -> (idx + offset) mod n
                 | Previous -> (idx + n - offset) mod n
               in
               let id = order.(j) in
               if get_entry st id <> None
                  && not (mem id st.picker_excluded)
               then Some id
               else go (offset + 1)
           in
           go 1)

(* active_agent_label: None until >1 tracked thread;
   non-primary path-backed threads show `path` in
   backticks; missing metadata falls back to generic
   picker naming. *)
let active_agent_label st ~current ~root =
  if List.length st.threads <= 1 then None
  else
    match current with
    | None -> None
    | Some id ->
        let is_primary = root = Some id in
        Some
          (match get_entry st id with
           | Some e ->
               (match
                  (if is_primary then None
                   else non_empty_trimmed e.agent_path)
                with
                | Some path -> "`" ^ path ^ "`"
                | None ->
                    format_agent_picker_item_name e.nickname e.role
                      is_primary)
           | None ->
               format_agent_picker_item_name None None is_primary)

(* ---- conversation_workspace.rs ---- *)
let center_width_default = 36
let gutter_width = 2
let min_chat_width = 48
let min_split_width =
  center_width_default + gutter_width + min_chat_width (* 86 *)

type rect = { x : int; y : int; width : int; height : int }

let rect_right r = r.x + r.width
let rect_contains r ~column ~row =
  column >= r.x && column < rect_right r && row >= r.y
  && row < r.y + r.height

(* center_width clamps to [24, max(24, total-50)]. *)
let center_width width total =
  let hi = max 24 (total - (min_chat_width + gutter_width)) in
  max 24 (min hi width)

(* split_areas: None below MIN_SPLIT_WIDTH; center length
   is round(clamped_width * fraction), gutter 2, chat
   takes the remainder (at least MIN_CHAT_WIDTH by the
   split gate + clamp). *)
let split_areas (viewport : rect) width fraction =
  if viewport.width < min_split_width then None
  else
    let w =
      center_width
        (match width with Some w -> w | None -> center_width_default)
        viewport.width
    in
    let center_w =
      int_of_float (Float.round (float_of_int w *. fraction))
    in
    let center = { viewport with width = center_w } in
    let conversation =
      { x = viewport.x + center_w + gutter_width; y = viewport.y;
        width = viewport.width - center_w - gutter_width;
        height = viewport.height }
    in
    Some (center, conversation)

type pane = Center | Conversation

type workspace = {
  has_view : bool;
  dock_id : string option;
  focus : pane option; (* None while dock closed *)
  fraction : float option;
  width : int option;
  can_return_to_chat : bool;
  owns_nested_input : bool;
  view_complete : bool;
}

let workspace_is_open ws = ws.focus <> None
let focus_center ws = { ws with focus = Some Center }
let workspace_dock_id ws =
  match ws.focus with None -> None | Some _ -> ws.dock_id

(* replace_view keeps the existing dock id (fresh uuid
   only when none) and follows the changed conversation
   only when focus is on the conversation pane. *)
let replace_view_plan ws ~new_dock_id =
  ( (match workspace_dock_id ws with
     | Some id -> id
     | None -> new_dock_id),
    ws.focus = Some Conversation && ws.has_view )

(* DraftCommandCenter: clone of workspace view, unfocused,
   hint inactive, starting task only for non-blank name;
   paint returns conversation rect, or the whole viewport
   when the split does not fit. *)
let draft_starting_task_name name = non_empty_trimmed name
let draft_paint_conversation (viewport : rect) width =
  match split_areas viewport width 1.0 with
  | Some (_, conversation) -> conversation
  | None -> viewport

let workspace_center_owns_input ws ~overlay ~active_view =
  ws.focus = Some Center && not overlay && not active_view

(* center_divider_area: both gutter cells are the resize
   handle; requires open, no overlay/active view, split
   width, fraction exactly 1.0, painted center present,
   gutter inside viewport, and painted center current
   unless a drag is captured. *)
let center_divider_area ws ~overlay ~active_view (viewport : rect)
    ~painted_center ~divider_drag ~current_center =
  if (not (workspace_is_open ws)) || overlay || active_view
     || viewport.width < min_split_width
     || ws.fraction <> Some 1.0
  then None
  else
    match painted_center with
    | None -> None
    | Some center ->
        if rect_right center + gutter_width <= rect_right viewport
           && (divider_drag || current_center = Some center)
        then
          Some { x = rect_right center; y = center.y;
                 width = gutter_width; height = center.height }
        else None

let can_hide_all_sidebars ws ~shortcut_available ~overlay
    ~active_view ~sidebar_can_hide =
  if not shortcut_available then false
  else if workspace_center_owns_input ws ~overlay ~active_view
  then ws.has_view && ws.can_return_to_chat
  else workspace_is_open ws || sidebar_can_hide

(* workspace_areas: divider-drag preview width wins over
   stored width; fraction defaults 1.0; too narrow falls
   back to full-viewport center when it owns input, else
   full-viewport conversation. *)
let workspace_areas ws ~overlay ~active_view (viewport : rect)
    ~drag_preview_width =
  let width =
    match drag_preview_width with
    | Some _ as w -> w
    | None -> ws.width
  in
  match split_areas viewport width
          (match ws.fraction with Some f -> f | None -> 1.0)
  with
  | Some (center, conversation) -> (Some center, Some conversation)
  | None ->
      if workspace_center_owns_input ws ~overlay ~active_view
      then (Some viewport, None)
      else (None, Some viewport)

let workspace_chat_area ws ~overlay ~active_view (viewport : rect)
    ~drag_preview_width =
  if workspace_is_open ws
     || (match ws.fraction with Some f -> f > 0.0 | None -> false)
  then
    match snd (workspace_areas ws ~overlay ~active_view viewport
                 ~drag_preview_width) with
    | Some r -> r
    | None -> { viewport with width = 0; height = 0 }
  else viewport

type workspace_action =
  | Handled
  | Toggle_voice
  | Focus_main
  | Hide_sidebars
  | Close_workspace

(* dispatch_workspace_key decision order: vim repaint +
   escape recovery + chord routing are pre-steps (plans);
   voice toggle first; then, only when the view does not
   own nested input and no agents binding matches:
   focus-main / pane-right (press + can_return only,
   otherwise swallowed), open-agents / pane-left
   swallowed, hide-all-sidebars delegated; else view. *)
type workspace_key = {
  voice_toggle : bool;
  agents_binding : bool;
  focus_main : bool;
  focus_pane_right : bool;
  open_agents : bool;
  focus_pane_left : bool;
  hide_all_sidebars : bool;
  is_press : bool;
}

let dispatch_workspace_key_plan ws key =
  if key.voice_toggle then Toggle_voice
  else if ws.has_view && not ws.owns_nested_input
          && not key.agents_binding
  then
    if key.focus_main || key.focus_pane_right then
      if key.is_press && ws.can_return_to_chat then
        if key.focus_main then Focus_main else Handled
        (* pane-right returns to composer in place *)
      else Handled
    else if key.open_agents || key.focus_pane_left then Handled
    else if key.hide_all_sidebars then Hide_sidebars
    else Handled (* falls through to view key *)
  else Handled

let workspace_key_reaches_view ws key =
  (not key.voice_toggle)
  && not
       (ws.has_view && not ws.owns_nested_input
        && not key.agents_binding
        && (key.focus_main || key.focus_pane_right
            || key.open_agents || key.focus_pane_left
            || key.hide_all_sidebars))

(* dispatch_workspace_view_key: select-transcript (no
   nested input) needs can_return, else swallowed;
   Ctrl-C not handled by view exits ShutdownFirst;
   accept action arms activation guard on destination;
   complete view closes the workspace. *)
type view_key_plan =
  | Swallowed
  | Begin_transcript_selection
  | Exit_shutdown_first
  | View_key_then_close
  | View_key

let dispatch_view_key_plan ws ~select_transcript ~ctrl_c
    ~ctrl_c_handled =
  if not ws.has_view then Swallowed
  else if (not ws.owns_nested_input) && select_transcript then
    if ws.can_return_to_chat then Begin_transcript_selection
    else Swallowed
  else if ctrl_c && not ctrl_c_handled then Exit_shutdown_first
  else if ws.view_complete then View_key_then_close
  else View_key

(* handle_workspace_mouse: closed/overlay/active view ->
   not handled; drag/up belong to the press owner (center
   focus decides); press in center focuses + left-click
   row; press in conversation from center needs
   can_return else swallowed, then falls through
   unhandled; outside both is swallowed. *)
type mouse_kind = Down_left | Down_other | Drag | Up | Scroll
type mouse_plan =
  | Mouse_unhandled
  | Mouse_center
  | Mouse_swallowed
  | Mouse_focus_composer_then_unhandled

let workspace_mouse_plan ws ~overlay ~active_view (viewport : rect)
    ~drag_preview_width ~column ~row kind =
  if (not (workspace_is_open ws)) || overlay || active_view then
    Mouse_unhandled
  else
    let center_was_focused = ws.focus = Some Center in
    match kind with
    | Drag | Up ->
        if center_was_focused then Mouse_center else Mouse_unhandled
    | Down_left | Down_other | Scroll ->
        let center, conversation =
          workspace_areas ws ~overlay ~active_view viewport
            ~drag_preview_width
        in
        let pressed = kind <> Scroll in
        let inside = function
          | Some r -> rect_contains r ~column ~row
          | None -> false
        in
        if inside center then Mouse_center
        else if inside conversation then
          if center_was_focused && pressed then
            if ws.can_return_to_chat then
              Mouse_focus_composer_then_unhandled
            else Mouse_swallowed
          else Mouse_unhandled
        else Mouse_swallowed

(* paint_command_center: images intersecting center are
   dropped, cursor hidden while center owns input, dock
   focus is None without a conversation rect, cursor
   follows view only when hint focus is active. *)
let paint_center_plan ws ~overlay ~active_view
    ~has_conversation ~hint_active =
  let center_focused =
    workspace_center_owns_input ws ~overlay ~active_view
  in
  ( center_focused,
    (if has_conversation then Some center_focused else None),
    hint_active && ws.has_view )

let app_agent_navigation_workspace_pins_hold =
  min_split_width = 86
  && format_agent_picker_item_name (Some " Robie ")
       (Some "explorer") false = "Robie [explorer]"
  && format_agent_picker_item_name None None true
     = "Main [default]"
  && picker_subtitle
     = "Select an agent to watch. alt+Left previous, \
        alt+Right next."
  && center_width 10 200 = 24
  && center_width 500 100 = 50
  && (let st =
        upsert empty_navigation ~id:"a" ~nickname:None
          ~role:None ~is_closed:false
      in
      let st =
        upsert st ~id:"b" ~nickname:None ~role:None
          ~is_closed:false
      in
      adjacent_thread_id st ~current:(Some "b") Next = Some "a"
      && active_agent_label st ~current:(Some "a")
           ~root:(Some "a") = Some "Main [default]")
