(* Bottom-pane startup/questions/actionable-banner surface.
   Upstream: bottom_pane/startup.rs (12 residual declarations),
   bottom_pane/questions.rs (12) and bottom_pane/actionable_banner.rs
   (12) non-test bodies at 52baeae.  Composer/editor host work is
   explicit state plus ordered effects; key-binding sets, hint
   wording and dismissal guards follow upstream.  ococ overlap:
   tui_input editor and tui_dialog banner shapes registered only. *)

type key_kind = Press | Repeat | Release

(* Binding-name sets from the configured keymap; [pressed] names the
   actions whose bindings match the event. *)
type pressed = string list

let any_pressed pressed names = List.exists (fun n -> List.mem n pressed) names

let is_startup_submit_key pressed = any_pressed pressed [ "submit" ]

let handle_draft_handoff_key ~kind ~confirmed =
  let effects =
    (if kind = Press || kind = Repeat then [ "record_composer_activity" ]
     else [])
    @ [ "request_redraw" ]
  in
  (effects, confirmed)

let prepare_startup_submission should_queue =
  if should_queue then "queue_submission" else "submit_now"

let is_startup_composer_action pressed ~composer_empty =
  any_pressed pressed
    [ "submit"; "queue"; "history_search_previous"; "history_search_next" ]
  || (composer_empty && any_pressed pressed [ "toggle_shortcuts" ])

let is_startup_cursor_key pressed =
  any_pressed pressed
    [ "move_left"; "move_right"; "move_up"; "move_down"; "move_word_left";
      "move_word_right"; "move_line_start"; "move_line_end" ]

let is_safe_startup_editor_key pressed =
  is_startup_cursor_key pressed
  || any_pressed pressed
       [ "insert_newline"; "delete_backward"; "delete_forward";
         "delete_backward_word"; "delete_forward_word"; "kill_line_start";
         "kill_whole_line"; "kill_line_end"; "yank" ]

let enable_vim_in_insert_mode () =
  [ "composer_enable_vim_in_insert_mode"; "request_redraw" ]

type draft_snapshot = {
  text : string;
  last_composer_activity_at : int option;
  buffered_paste : string;
}

let composer_recovery_snapshot draft = draft

let startup_undo_draft ~capture = capture

let record_startup_undo destination = [ "record_startup_undo:" ^ destination ]

(* restore_startup_composer_state: newest activity timestamp wins. *)
let restore_startup_composer_state ~current_activity ~restored_activity
    ~history =
  let effects = [ "restore_startup_local_history:" ^ String.concat "," history ] in
  match restored_activity with
  | None -> effects
  | Some restored ->
      let newest =
        match current_activity with
        | Some current -> max current restored
        | None -> restored
      in
      effects @ [ "record_composer_activity_at:" ^ string_of_int newest ]

let flush_composer_paste_burst ~in_paste_burst ~disable_paste_burst =
  if in_paste_burst then
    [ "set_disable_paste_burst:true";
      "set_disable_paste_burst:" ^ string_of_bool disable_paste_burst ]
  else []

(* ---- bottom_pane/questions.rs ---- *)

type question = {
  message_id : string;
  title : string;
  options : string list;
  answered : bool;
}

type question_editor_state = {
  questions : question list;
  expanded : bool;
  vim_enabled : bool;
  has_input_focus : bool;
  enhanced_keys_supported : bool;
  disable_paste_burst : bool;
}

let question_editor_new ~has_input_focus ~enhanced_keys_supported
    ~disable_paste_burst ~composer_vim_enabled =
  { questions = []; expanded = false; vim_enabled = composer_vim_enabled;
    has_input_focus; enhanced_keys_supported; disable_paste_burst }

let question_editor existing ~has_input_focus ~enhanced_keys_supported
    ~disable_paste_burst ~composer_vim_enabled =
  match existing with
  | Some editor -> editor
  | None ->
      question_editor_new ~has_input_focus ~enhanced_keys_supported
        ~disable_paste_burst ~composer_vim_enabled

let push_async_questions editor message_id questions =
  let appended =
    List.map (fun q -> { q with message_id }) questions
  in
  ({ editor with questions = editor.questions @ appended },
   [ "request_redraw" ])

let clear_pending_questions editor =
  match editor with
  | None -> (None, [])
  | Some editor ->
      ( Some
          { editor with
            questions = List.filter (fun q -> q.answered) editor.questions },
        [ "request_redraw" ] )

let restore_questions editor state =
  match state with
  | None -> (editor, [ "request_redraw" ])
  | Some restored -> (restored, [ "request_redraw" ])

let append_question_drafts drafts =
  if drafts = [] then []
  else
    [ "append_recovered_drafts:" ^ String.concat "\n\n" drafts;
      "request_redraw" ]

let question_input_enabled ~composer_input_enabled ~blocks_direct_input =
  composer_input_enabled && not blocks_direct_input

let unanswered_count editor =
  List.length (List.filter (fun q -> not q.answered) editor.questions)

let has_pending_questions editor =
  match editor with
  | Some editor -> unanswered_count editor > 0
  | None -> false

type question_summary = {
  summary_questions : question_editor_state;
  current : question;
  queue_height : int;
  gap_present : bool;
}

let question_summary editor ~unfocused ~hide_questions ~input_enabled
    ~queue_height ~gap_present =
  match editor with
  | None -> None
  | Some editor ->
      if editor.expanded || unfocused || hide_questions
         || not input_enabled
      then None
      else
        (match
           List.find_opt (fun q -> not q.answered) editor.questions
         with
         | None -> None
         | Some current ->
             Some
               { summary_questions = editor; current; queue_height;
                 gap_present })

type style = { fg : string option; bg : string option; bold : bool }

let style_default = { fg = None; bg = None; bold = false }

let blend (r1, g1, b1) (r2, g2, b2) alpha =
  let mix a b =
    int_of_float
      (float_of_int a *. alpha +. float_of_int b *. (1.0 -. alpha) +. 0.5)
  in
  (mix r1 r2, mix g1 g2, mix b1 b2)

let rgb_name (r, g, b) = Printf.sprintf "rgb(%d,%d,%d)" r g b

(* question_surface: 15% accent blend over terminal background. *)
let question_surface ~accent_rgb ~background_rgb ~user_message_style
    ~readable_on =
  match (accent_rgb, background_rgb) with
  | Some accent, Some background ->
      let fill = rgb_name (blend accent background 0.15) in
      { fg = Some (readable_on "reset" (Some fill)); bg = Some fill;
        bold = false }
  | _ -> user_message_style

let question_accent ~accent_style ~readable_on surface =
  let accent = { accent_style with bold = false } in
  { accent with
    fg =
      Some
        (readable_on (Option.value accent.fg ~default:"reset") surface.bg) }

let panel_hint spans ~readable_on surface =
  List.map
    (fun (text, style) ->
      ( text,
        { style with
          fg = Option.map (fun fg -> readable_on fg surface.bg) style.fg } ))
    spans

(* ---- bottom_pane/actionable_banner.rs ---- *)

type banner_dismissal = Dismissible | Persistent

type actionable_banner = {
  title : string;
  description : string;
  actions : string list;
  arrow_navigation : bool;
  initial_selected_idx : int option;
  dismissal : banner_dismissal;
  view_id : string option;
}

let actionable_banner_default =
  { title = ""; description = ""; actions = []; arrow_navigation = false;
    initial_selected_idx = None; dismissal = Dismissible; view_id = None }

type inline_banner_content =
  | Content_actions of string list
  | Content_information of string list * string

type inline_banner = {
  content : inline_banner_content;
  banner_view_id : string option;
  banner_dismissal : banner_dismissal;
  shown : bool;
  visible : bool;
  dismissed : bool;
  visible_action_count : int;
  navigation_action_count : int option;
  hint : string;
  auto_number_shortcuts : bool;
  allow_cancel : bool;
}

type banner_content = string list

let banner_content_lines banner =
  let title_lines =
    if banner.title = "" then []
    else List.map (fun l -> (l, true)) (String.split_on_char '\n' banner.title)
  in
  let description_lines =
    if banner.description = "" then []
    else
      List.map
        (fun l -> (l, false))
        (String.split_on_char '\n' banner.description)
  in
  title_lines @ description_lines

(* BannerContent::wrapped_lines truncation: over 8 lines keeps 7 + … *)
let banner_content_wrapped lines =
  if List.length lines > 8 then
    let rec take n = function
      | [] -> [] | _ :: _ when n = 0 -> [] | x :: t -> x :: take (n - 1) t
    in
    take 7 lines @ [ "\xe2\x80\xa6" ]
  else lines

let inline_banner_desired_height banner ~actions_height ~header_height
    ~hint_width =
  if banner.dismissed then 0
  else
    match banner.content with
    | Content_actions _ -> actions_height
    | Content_information _ ->
        header_height + (if hint_width = 0 then 2 else 4)

let transfer_inline_banner_from previous =
  (previous, [ "rebind_app_event_tx"; "request_redraw" ])

let show_actionable_banner banner =
  [ "show_selection_view:" ^ Option.value banner.view_id ~default:"" ]

let set_inline_banner banner =
  match banner with
  | None -> (None, [ "request_redraw" ])
  | Some banner ->
      let has_actions = banner.actions <> [] in
      let navigation_action_count =
        if banner.arrow_navigation then Some (List.length banner.actions)
        else None
      in
      let hint =
        match (banner.dismissal, has_actions) with
        | Persistent, true -> "Press a number to choose"
        | Persistent, false -> ""
        | Dismissible, true when navigation_action_count <> None ->
            "\xe2\x86\x91\xe2\x86\x93 choose \xc2\xb7 enter select \xc2\xb7 esc dismiss \xc2\xb7 type to continue"
        | Dismissible, true ->
            "Press a number to choose \xc2\xb7 esc to dismiss \xc2\xb7 type to continue"
        | Dismissible, false ->
            "esc to dismiss \xc2\xb7 type to continue"
      in
      let header =
        List.map fst (banner_content_lines banner)
      in
      let content =
        if has_actions then Content_actions banner.actions
        else Content_information (header, hint)
      in
      ( Some
          { content; banner_view_id = banner.view_id;
            banner_dismissal = banner.dismissal; shown = false;
            visible = false; dismissed = false; visible_action_count = 0;
            navigation_action_count; hint;
            auto_number_shortcuts = navigation_action_count = None;
            allow_cancel = banner.dismissal = Dismissible },
        [ "request_redraw" ] )

let inline_banner_id banner =
  Option.bind banner (fun b -> b.banner_view_id)

let inline_banner_lifecycle banner =
  match banner with
  | None -> (false, false)
  | Some banner -> (banner.shown, banner.dismissed)

let inline_banner_accepts_dismissal banner =
  match banner with
  | Some banner ->
      banner.visible && not banner.dismissed
      && banner.banner_dismissal = Dismissible
  | None -> false

type banner_key = Key_esc | Key_up | Key_down | Key_enter | Key_digit of int
  | Key_other

(* handle_inline_banner_key *)
let handle_inline_banner_key banner ~composer_empty
    ~shortcut_overlay_visible ~popup_active ~in_paste_burst
    ~vim_insert_escape ~task_running ~kind ~modifiers_none ~key =
  if not composer_empty
     || (key = Key_esc && shortcut_overlay_visible)
     || popup_active || in_paste_burst || vim_insert_escape || task_running
     || kind <> Press || not modifiers_none
  then (banner, [], false)
  else
    match banner with
    | None -> (banner, [], false)
    | Some b when not b.visible || b.dismissed -> (banner, [], false)
    | Some b ->
        if key = Key_esc then
          if b.banner_dismissal = Persistent then (banner, [], false)
          else
            (Some { b with dismissed = true }, [ "request_redraw" ], true)
        else
          let visible = b.visible_action_count in
          let actionable =
            match (b.navigation_action_count, key) with
            | None, Key_digit digit -> digit >= 1 && digit <= 9 && digit <= visible
            | Some count, (Key_up | Key_down | Key_enter) ->
                visible > 0 && count = visible
            | _ -> false
          in
          if not actionable then (banner, [], false)
          else
            match b.content with
            | Content_information _ -> (banner, [], false)
            | Content_actions _ ->
                (banner, [ "view_handle_key"; "request_redraw" ], true)
