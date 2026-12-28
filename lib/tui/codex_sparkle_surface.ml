(* Composer sparkle (Astra flourish) surface: draft/phase
   state, fresh-task arming, key/paste/replaced-text tracking,
   sparkle-command recognition and the render gate/fade plan.
   Upstream: bottom_pane/chat_composer/sparkle.rs non-test
   residual body (24 declarations) at 52baeae.  Times are
   millisecond instants; host facts (empty, slash enabled,
   command lookup, focus, colour level) are explicit inputs,
   frame scheduling is an effect list.
   ococ overlap: mini animation tick shape; policy is codex. *)

let frame_tick_ms = 150
let idle_timeout_ms = 15_000
let idle_fade_ms = 1_000

type sparkle_draft = Draft_untouched | Draft_command | Draft_dismissed

type phase =
  | Phase_unarmed
  | Phase_waiting
  | Phase_visible of int (* since, ms instant *)
  | Phase_finished

type sparkle_editor_state = {
  editor_text : string;
  editor_paste_burst_active : bool;
}

type sparkle = {
  draft : sparkle_draft;
  history_preview : bool;
  command_input : string;
  phase : phase;
  fresh : bool;
  terminal_focused : bool;
}

let sparkle_default =
  { draft = Draft_untouched; history_preview = false; command_input = "";
    phase = Phase_unarmed; fresh = false; terminal_focused = true }

type effect = Request_redraw | Schedule_frame | Schedule_frame_in of int

type tui_settings = { animations : bool; effects_starfield : bool }

let is_alphanumeric c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || Char.code c >= 0x80

let is_sparkle_model model =
  let parts = ref [] and cur = Buffer.create 8 in
  String.iter
    (fun c ->
      if is_alphanumeric c || c = '_' then Buffer.add_char cur c
      else begin
        parts := Buffer.contents cur :: !parts;
        Buffer.clear cur
      end)
    model;
  parts := Buffer.contents cur :: !parts;
  List.exists
    (fun p -> String.lowercase_ascii p = "astra")
    !parts

let mark_fresh_task_for_sparkle s model settings =
  let s = { s with fresh = true } in
  if (s.draft = Draft_untouched || s.draft = Draft_command)
     && s.phase = Phase_unarmed && settings.animations
     && settings.effects_starfield && is_sparkle_model model
  then ({ s with phase = Phase_waiting }, [ Request_redraw ])
  else (s, [])

let select_sparkle_model s model settings =
  if s.fresh then mark_fresh_task_for_sparkle s model settings
  else (s, [])

let stop_visible_sparkle s =
  match s.phase with
  | Phase_waiting | Phase_visible _ ->
      ({ s with phase = Phase_finished }, [ Schedule_frame ])
  | Phase_unarmed | Phase_finished -> (s, [])

let stop_ineligible_sparkle s model settings =
  if (not settings.animations) || (not settings.effects_starfield)
     || not (is_sparkle_model model)
  then stop_visible_sparkle s
  else (s, [])

let dismiss_sparkle s =
  let s, fx =
    stop_visible_sparkle
      { s with draft = Draft_dismissed; command_input = "" }
  in
  (s, fx)

let dismiss_composer_sparkle = dismiss_sparkle

let inherit_startup_sparkle s draft =
  if s.draft = Draft_untouched && draft <> Draft_untouched then
    let s = { s with draft } in
    if draft = Draft_dismissed then stop_visible_sparkle s else (s, [])
  else (s, [])

type key = {
  key_char : char option;
  key_plain_text : bool;
  key_super_hyper_meta : bool;
}

let prepare_sparkle_key s key ~is_empty ~slash_commands_enabled =
  if s.draft <> Draft_command
     && not
          (key.key_char = Some '/' && key.key_plain_text && is_empty
           && slash_commands_enabled)
  then stop_visible_sparkle s
  else (s, [])

(* Slash-command recognition inputs: editing-name probe,
   command existence and inline-args support. *)
type command_lookup = {
  is_editing_command_name : string -> int -> bool;
  command_exists : string -> bool;
  command_supports_inline_args : string -> bool;
}

let is_whitespace c =
  c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0c'

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref n in
  while !i < n && is_whitespace s.[!i] do incr i done;
  while !j > !i && is_whitespace s.[!j - 1] do decr j done;
  String.sub s !i (!j - !i)

let is_sparkle_command ~slash_commands_enabled ~is_bash_mode lookup text =
  if String.length text = 0 || text.[0] <> '/' then false
  else
    let body = String.sub text 1 (String.length text - 1) in
    if (not slash_commands_enabled) || is_bash_mode
       || String.contains text '\n' || String.contains text '\r'
    then false
    else
      let split =
        let rec find i =
          if i >= String.length body then String.length body
          else if is_whitespace body.[i] then i
          else find (i + 1)
        in
        find 0
      in
      let name = String.sub body 0 split in
      let rest =
        String.sub body split (String.length body - split)
      in
      if rest = "" then
        lookup.is_editing_command_name text (String.length text)
        || lookup.command_exists name
      else
        lookup.command_exists name
        && (trim rest = "" || lookup.command_supports_inline_args name)

let insert_at s pos ins =
  let pos = max 0 (min pos (String.length s)) in
  String.sub s 0 pos ^ ins
  ^ String.sub s pos (String.length s - pos)

type editor_facts = {
  is_empty : bool;
  slash_commands_enabled : bool;
  is_bash_mode : bool;
  current_text : string;
  current_cursor : int;
  vim_query : bool;
  vim_normal_mode : bool;
  paste_burst_active : bool;
}

let before_sparkle_editor_key s key facts lookup =
  let s, fx =
    prepare_sparkle_key s key ~is_empty:facts.is_empty
      ~slash_commands_enabled:facts.slash_commands_enabled
  in
  if facts.vim_query then (s, fx, None)
  else
    match key.key_char with
    | Some ch
      when key.key_plain_text && not key.key_super_hyper_meta
           && not facts.vim_normal_mode ->
        let s =
          match s.draft with
          | Draft_untouched
            when ch = '/' && facts.is_empty
                 && facts.slash_commands_enabled ->
              { s with draft = Draft_command;
                       command_input = String.make 1 ch }
          | Draft_command ->
              let projected = s.command_input in
              let cursor =
                if facts.current_text = projected then facts.current_cursor
                else String.length projected
              in
              let projected =
                insert_at projected cursor (String.make 1 ch)
              in
              if
                is_sparkle_command
                  ~slash_commands_enabled:facts.slash_commands_enabled
                  ~is_bash_mode:facts.is_bash_mode lookup projected
              then { s with command_input = projected }
              else fst (dismiss_sparkle s)
          | Draft_untouched -> fst (dismiss_sparkle s)
          | Draft_dismissed -> s
        in
        (s, fx, None)
    | _ ->
        ( s, fx,
          Some
            { editor_text = facts.current_text;
              editor_paste_burst_active = facts.paste_burst_active } )

let before_sparkle_key s key facts lookup ~history_search_open
    ~is_history_search_key ~popup_active ~wants_vim_search_key
    ~wants_edit_history_key ~empty_prompt_shortcut_toggle =
  if history_search_open
     || (is_history_search_key
         && (popup_active || not wants_vim_search_key)
         && not wants_edit_history_key)
     || empty_prompt_shortcut_toggle
  then (s, [], None)
  else before_sparkle_editor_key s key facts lookup

let note_sparkle_replaced_text s text facts lookup =
  match s.draft with
  | Draft_command when text = "" ->
      ({ s with draft = Draft_untouched; command_input = "" }, [])
  | Draft_command
    when is_sparkle_command
           ~slash_commands_enabled:facts.slash_commands_enabled
           ~is_bash_mode:facts.is_bash_mode lookup text ->
      ({ s with command_input = text }, [])
  | Draft_untouched when text = "" -> (s, [])
  | Draft_untouched | Draft_command -> dismiss_sparkle s
  | Draft_dismissed -> (s, [])

type input_result =
  | Result_command
  | Result_service_tier_command
  | Result_submitted
  | Result_queued
  | Result_parent_owned_input_blocked
  | Result_command_with_args
  | Result_none

let after_sparkle_key s before result facts lookup ~history_search_open
    ~paste_burst_active_now =
  match result with
  | Result_command | Result_service_tier_command ->
      if s.draft = Draft_command then
        ({ s with draft = Draft_untouched; command_input = "" }, [])
      else (s, [])
  | Result_submitted | Result_queued | Result_parent_owned_input_blocked ->
      dismiss_sparkle s
  | Result_command_with_args | Result_none ->
      if (not history_search_open) && not facts.vim_query then
        let draft = facts.current_text in
        let changed =
          match before with
          | Some b ->
              b.editor_text <> draft
              || (b.editor_paste_burst_active && not paste_burst_active_now)
          | None -> false
        in
        if changed then note_sparkle_replaced_text s draft facts lookup
        else (s, [])
      else (s, [])

let note_sparkle_paste s text facts lookup ~history_search_open =
  if history_search_open then (s, [])
  else
    let sparkle_cmd t =
      is_sparkle_command
        ~slash_commands_enabled:facts.slash_commands_enabled
        ~is_bash_mode:facts.is_bash_mode lookup t
    in
    let s, fx =
      if s.draft <> Draft_command
         && not (facts.is_empty && sparkle_cmd text)
      then stop_visible_sparkle s
      else (s, [])
    in
    if text <> "" && not facts.vim_query then
      let s =
        match s.draft with
        | Draft_untouched when facts.is_empty && sparkle_cmd text ->
            { s with draft = Draft_command; command_input = text }
        | Draft_command ->
            let projected = s.command_input in
            let cursor =
              if facts.current_text = projected then facts.current_cursor
              else String.length projected
            in
            let projected = insert_at projected cursor text in
            if sparkle_cmd projected then
              { s with command_input = projected }
            else fst (dismiss_sparkle s)
        | Draft_untouched -> fst (dismiss_sparkle s)
        | Draft_dismissed -> s
      in
      (s, fx)
    else (s, fx)

type rect = { x : int; y : int; width : int; height : int }

type render_facts = {
  history_search_open : bool;
  vim_query : bool;
  is_empty : bool;
  current_text : string;
  attachments_empty : bool;
  slash_commands_enabled : bool;
  is_bash_mode : bool;
  has_focus : bool;
  paste_burst_active : bool;
  input_enabled : bool;
  is_task_running : bool;
  voice_strip_present : bool;
  popup_active : bool;
  shortcut_overlay_active : bool;
  true_color : bool;
  foreground : string option;
  placeholder_width : int;
}

type render_plan =
  | Render_nothing
  | Render_stars of {
      protected : rect;
      elapsed_capped_ms : int;
      foreground : string;
      visibility : float;
      next_frame_in_ms : int;
    }

let render_sparkle_at s area textarea cursor now facts lookup =
  ignore cursor;
  let s, fx =
    if (not facts.history_search_open) && (not facts.vim_query)
       && not facts.is_empty
    then
      let is_command =
        s.draft = Draft_command
        && is_sparkle_command
             ~slash_commands_enabled:facts.slash_commands_enabled
             ~is_bash_mode:facts.is_bash_mode lookup facts.current_text
        && facts.attachments_empty
      in
      if not is_command then dismiss_sparkle s else (s, [])
    else (s, [])
  in
  match s.phase with
  | Phase_unarmed | Phase_finished -> (s, fx, Render_nothing)
  | (Phase_waiting | Phase_visible _) as phase ->
      let since =
        match phase with Phase_visible t -> Some t | _ -> None
      in
      let elapsed =
        match since with None -> 0 | Some t -> max 0 (now - t)
      in
      if elapsed >= idle_timeout_ms then
        let s, fx2 = stop_visible_sparkle s in
        (s, fx @ fx2, Render_nothing)
      else if
        (not facts.has_focus) || (not s.terminal_focused)
        || (not facts.is_empty) || s.draft = Draft_command
        || facts.paste_burst_active || (not facts.input_enabled)
        || facts.is_task_running || facts.voice_strip_present
        || facts.popup_active || facts.shortcut_overlay_active
        || area.height < 3 || textarea.width = 0 || textarea.height = 0
        || not facts.true_color
      then (s, fx, Render_nothing)
      else
        (match facts.foreground with
         | None -> (s, fx, Render_nothing)
         | Some foreground ->
             let s =
               if since = None then { s with phase = Phase_visible now }
               else s
             in
             let fade_start = idle_timeout_ms - idle_fade_ms in
             let visibility =
               if elapsed > fade_start then
                 float_of_int (idle_timeout_ms - elapsed)
                 /. float_of_int idle_fade_ms
               else 1.0
             in
             let protected =
               { x = textarea.x; y = textarea.y;
                 width = min facts.placeholder_width textarea.width;
                 height = 1 }
             in
             ( s, fx,
               Render_stars
                 { protected;
                   elapsed_capped_ms = min elapsed fade_start;
                   foreground; visibility;
                   next_frame_in_ms =
                     min frame_tick_ms (idle_timeout_ms - elapsed) } ))

let render_sparkle s area textarea cursor now facts lookup =
  render_sparkle_at s area textarea cursor now facts lookup
