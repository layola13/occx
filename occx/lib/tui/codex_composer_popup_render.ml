(* Chat composer popup key routing, popup synchronisation,
   mention catalog, footer setters and render plan.
   Upstream: bottom_pane/chat_composer.rs lines
   2270-4712 (27 residual declarations) at 52baeae.
   Popup widgets and painting arrive as host callbacks /
   ordered paint plans; dismissal tokens, search-mode
   switching and footer precedence are transcribed.
   ococ overlap: lib/tui_dialog.ml option list shape,
   mini footer; popup arbitration is codex. *)

module Core = Codex_textarea_core_state
module Edit = Codex_textarea_editing_surface
module Draft = Codex_composer_draft_attachments
module Sub = Codex_composer_draft_submission

type key = {
  code : string;
  modifiers : string list;
  kind : [ `Press | `Repeat | `Release ];
}

let is_up key =
  key.code = "up" || (key.code = "char:p" && key.modifiers = [ "control" ])

let is_down key =
  key.code = "down"
  || (key.code = "char:n" && key.modifiers = [ "control" ])

let is_tab_or_plain_enter key =
  key.code = "tab" || (key.code = "enter" && key.modifiers = [])

type popup_host = {
  move_up : unit -> unit;
  move_down : unit -> unit;
  selected_match : unit -> (string * string) option;
  selected_mention : unit -> (string * string option) option;
  selected_v2 : unit -> [ `File of string * string
                         | `Tool of string * string option ] option;
  previous_search_mode : unit -> unit;
  next_search_mode : unit -> unit;
  handle_input_basic : key -> Sub.input_result * bool;
  handle_without_popup : key -> Sub.input_result * bool;
  handle_empty_prompt_shortcut : key -> bool;
  esc_hint_mode : unit -> string;
  reset_footer_mode : unit -> unit;
  footer_mode : unit -> string;
  set_footer_mode : string -> unit;
  image_dimensions : string -> (int * int) option;
  begin_direct_edit : unit -> bool;
  is_skill_path : string -> bool;
}

let dismiss_token c range query =
  { Sub.token_range = range; query; text = c.Sub.textarea.Core.text }

(* File popup: empty-prompt shortcut, esc hint, up/down,
   esc dismisses the exact token, tab/enter inserts or
   falls through to submission on enter with no match. *)
let handle_key_event_with_file_popup c key host =
  if host.handle_empty_prompt_shortcut key then (Sub.Result_none, true)
  else begin
    if key.code = "esc" then begin
      let next = host.esc_hint_mode () in
      if next <> host.footer_mode () then begin
        host.set_footer_mode next;
        (Sub.Result_none, true)
      end
      else if is_up key then begin
        host.move_up ();
        (Sub.Result_none, true)
      end
      else if is_down key then begin
        host.move_down ();
        (Sub.Result_none, true)
      end
      else begin
        (match Sub.current_prefixed_token_range_of c '@' false with
         | Some (range, query) ->
             c.Sub.dismissed_file_token <-
               Some (dismiss_token c range query)
         | None -> ());
        c.Sub.popup <- Sub.Popup_none;
        (Sub.Result_none, true)
      end
    end
    else begin
      host.reset_footer_mode ();
      if is_up key then begin
        host.move_up ();
        (Sub.Result_none, true)
      end
      else if is_down key then begin
        host.move_down ();
        (Sub.Result_none, true)
      end
      else if is_tab_or_plain_enter key then
        match host.selected_match () with
        | None ->
            c.Sub.popup <- Sub.Popup_none;
            if key.code = "enter" then host.handle_without_popup key
            else (Sub.Result_none, true)
        | Some (path, full_path) ->
            (match
               Sub.current_editable_at_token_range_with_options c false
             with
             | Some (range, _) ->
                 Sub.insert_selected_file_path c range path full_path
                   ~image_dimensions:host.image_dimensions
                   ~begin_direct_edit:host.begin_direct_edit
             | None -> ());
            c.Sub.popup <- Sub.Popup_none;
            (Sub.Result_none, true)
      else host.handle_input_basic key
    end
  end

let handle_key_event_with_skill_popup c key host ~mention_target =
  if host.handle_empty_prompt_shortcut key then (Sub.Result_none, true)
  else begin
    host.reset_footer_mode ();
    let selected = ref None in
    let close = ref false in
    let result =
      if is_up key then begin
        host.move_up ();
        (Sub.Result_none, true)
      end
      else if is_down key then begin
        host.move_down ();
        (Sub.Result_none, true)
      end
      else if key.code = "esc" then begin
        (match mention_target () with
         | Some target ->
             c.Sub.dismissed_mention_token <-
               Some
                 (dismiss_token c target.Sub.target_range
                    target.Sub.query)
         | None -> ());
        c.Sub.popup <- Sub.Popup_none;
        (Sub.Result_none, true)
      end
      else if is_tab_or_plain_enter key then begin
        selected := host.selected_mention ();
        close := true;
        (Sub.Result_none, true)
      end
      else host.handle_input_basic key
    in
    if !close then begin
      (match (!selected, mention_target ()) with
       | Some (insert_text, path), Some target ->
           Sub.insert_selected_mention c target.Sub.target_range
             insert_text
             path ~is_skill_path:host.is_skill_path;
           (match path with
            | Some p -> Sub.record c (Sub.Record_mention_usage p)
            | None -> ())
       | _ -> ());
      c.Sub.popup <- Sub.Popup_none
    end;
    result
  end

let handle_key_event_with_mentions_v2_popup c key host =
  if host.handle_empty_prompt_shortcut key then (Sub.Result_none, true)
  else begin
    host.reset_footer_mode ();
    let can_switch =
      Sub.current_mentions_v2_token_range c <> None
    in
    let selected = ref None in
    let close = ref false in
    let submit_without = ref false in
    let result =
      if is_up key then begin
        host.move_up ();
        (Sub.Result_none, true)
      end
      else if is_down key then begin
        host.move_down ();
        (Sub.Result_none, true)
      end
      else if key.code = "left" && key.modifiers = [] then
        if can_switch then begin
          host.previous_search_mode ();
          (Sub.Result_none, true)
        end
        else host.handle_input_basic key
      else if key.code = "right" && key.modifiers = [] then
        if can_switch then begin
          host.next_search_mode ();
          (Sub.Result_none, true)
        end
        else host.handle_input_basic key
      else if key.code = "esc" then begin
        (match Sub.current_mentions_v2_token_range c with
         | Some (range, query) ->
             c.Sub.dismissed_mention_token <-
               Some (dismiss_token c range query)
         | None -> ());
        if c.Sub.current_file_query <> None then begin
          c.Sub.current_file_query <- None;
          Sub.record c (Sub.Start_file_search "")
        end;
        c.Sub.popup <- Sub.Popup_none;
        (Sub.Result_none, true)
      end
      else if key.code = "tab" then begin
        selected := host.selected_v2 ();
        close := true;
        (Sub.Result_none, true)
      end
      else if key.code = "enter" && key.modifiers = [] then begin
        selected := host.selected_v2 ();
        close := true;
        submit_without := !selected = None;
        (Sub.Result_none, true)
      end
      else host.handle_input_basic key
    in
    if !close then begin
      let token_range =
        Option.map fst
          (Sub.current_editable_at_token_range_with_options c true)
      in
      (match (!selected, token_range) with
       | Some (`File (path, full_path)), Some range ->
           Sub.insert_selected_file_path c range path full_path
             ~image_dimensions:host.image_dimensions
             ~begin_direct_edit:host.begin_direct_edit
       | Some (`Tool (insert_text, path)), Some range ->
           Sub.insert_selected_mention c range insert_text path
             ~is_skill_path:host.is_skill_path
       | _ -> ());
      c.Sub.popup <- Sub.Popup_none;
      if !submit_without then host.handle_without_popup key
      else result
    end
    else result
  end

(* ---- without popup / basic input ---- *)

type without_popup_host = {
  handle_remote_image_key : key -> (Sub.input_result * bool) option;
  clear_remote_selection : unit -> unit;
  handle_empty_prompt_shortcut : key -> bool;
  flush_before_modified : unit -> string option;
  apply_paste : string -> unit;
  should_handle_vim_insert_escape : key -> bool;
  vim_operator_pending : unit -> bool;
  shell_commands_enabled : bool;
  prepare_shell_prefix : unit -> unit;
  esc_hint_mode : unit -> string;
  reset_footer_mode : unit -> unit;
  footer_mode : unit -> string;
  set_footer_mode : string -> unit;
  queue_pressed : key -> bool;
  submit_pressed : key -> bool;
  flush_pending_input : unit -> unit;
  handle_queue_key : unit -> Sub.input_result * bool;
  handle_submission : bool -> Sub.input_result * bool;
  history_up_pressed : key -> bool;
  history_down_pressed : key -> bool;
  should_handle_navigation : unit -> bool;
  navigate_up : unit -> Sub.history_entry option;
  navigate_down : unit -> Sub.history_entry option;
  apply_history_entry : Sub.history_entry -> unit;
  handle_input_basic : key -> Sub.input_result * bool;
  mouse_selection : unit -> (int * int) option;
}

let handle_key_event_without_popup c key host =
  match host.handle_remote_image_key key with
  | Some result -> result
  | None ->
      if c.Sub.attachments.Draft.selected_remote_image_index <> None
      then host.clear_remote_selection ();
      if host.handle_empty_prompt_shortcut key then
        (Sub.Result_none, true)
      else if c.Sub.is_bash_mode && key.code = "esc" then begin
        (match host.flush_before_modified () with
         | Some pasted -> host.apply_paste pasted
         | None -> ());
        if c.Sub.textarea.Core.text = "" then begin
          c.Sub.is_bash_mode <- false;
          (Sub.Result_none, true)
        end
        else if host.should_handle_vim_insert_escape key then
          host.handle_input_basic key
        else host.handle_input_basic key
      end
      else if host.should_handle_vim_insert_escape key then
        host.handle_input_basic key
      else if
        Core.is_vim_normal_mode c.Sub.textarea
        && host.vim_operator_pending ()
      then host.handle_input_basic key
      else if
        host.shell_commands_enabled
        && Core.is_vim_normal_mode c.Sub.textarea
        && Sub.is_empty c && key.code = "char:!" && key.modifiers = []
        && key.kind <> `Release
      then begin
        host.reset_footer_mode ();
        host.prepare_shell_prefix ();
        c.Sub.is_bash_mode <- true;
        Core.enter_vim_insert_mode c.Sub.textarea;
        (Sub.Result_none, true)
      end
      else begin
        let esc_handled =
          if key.code = "esc" then
            if Sub.is_empty c then
              let next = host.esc_hint_mode () in
              if next <> host.footer_mode () then begin
                host.set_footer_mode next;
                true
              end
              else false
            else false
          else begin
            host.reset_footer_mode ();
            false
          end
        in
        if esc_handled then (Sub.Result_none, true)
        else if
          key.kind = `Repeat
          && (host.queue_pressed key || host.submit_pressed key)
        then (Sub.Result_none, true)
        else
          let queue =
            host.queue_pressed key
            && (c.Sub.is_task_running || c.Sub.queue_submissions
                || not
                     (host.shell_commands_enabled && c.Sub.is_bash_mode))
          in
          if queue || host.submit_pressed key then begin
            if key.code <> "enter" || key.modifiers <> [] then
              host.flush_pending_input ();
            if queue && c.Sub.is_task_running then
              host.handle_queue_key ()
            else host.handle_submission c.Sub.queue_submissions
          end
          else if
            key.code = "char:d" && key.modifiers = [ "control" ]
            && key.kind = `Press && Sub.is_empty c
          then (Sub.Result_none, false)
          else
            let up = host.history_up_pressed key in
            let down = host.history_down_pressed key in
            if up || down then begin
              if
                host.mouse_selection () = None
                && host.should_handle_navigation ()
              then
                match
                  if up then host.navigate_up ()
                  else host.navigate_down ()
                with
                | Some entry ->
                    host.apply_history_entry entry;
                    (Sub.Result_none, true)
                | None -> host.handle_input_basic key
              else host.handle_input_basic key
            end
            else host.handle_input_basic key
      end

let shell_mode_footer_line c ~shell_commands_enabled =
  if shell_commands_enabled && c.Sub.is_bash_mode then
    Some ("Shell mode", "light_red")
  else None

type basic_input_host = {
  begin_vim_edit : key -> unit;
  handle_paste_burst_flush : int -> unit;
  reset_footer_mode : unit -> unit;
  append_control_char_if_active : char -> int -> bool;
  skill_completion_space_for_char : char -> int option;
  handle_non_ascii_char : key -> int -> Sub.input_result * bool;
  on_plain_char :
    char -> int ->
    [ `Buffer_append | `Begin_buffer of int
    | `Begin_buffer_from_pending | `Retain_first_char | `None ];
  append_char_to_buffer : char -> int -> unit;
  decide_begin_buffer : int -> string -> int -> (int * string) option;
  retract_paste_burst : int -> bool;
  begin_retroactive_paste_edit : int -> unit;
  begin_detected_paste_edit : unit -> unit;
  clear_after_explicit_paste : unit -> unit;
  flush_before_modified : unit -> string option;
  apply_paste : string -> unit;
  delete_backward_key : key -> bool;
  cancel_vim_count : unit -> unit;
  begin_direct_edit : unit -> bool;
  finish_edit : unit -> unit;
  textarea_input : key -> unit;
  repeat_last_change_pressed : key -> bool;
  consume_vim_count : key -> bool;
  begin_vim_repeat : unit -> string list option;
  apply_vim_edit : string -> bool;
  finish_vim_repeat : unit -> unit;
  sync_vim_register : unit -> unit;
  sync_bash_mode_from_text : unit -> unit;
  clear_window_after_non_char : unit -> unit;
  allows_paste_burst : unit -> bool;
}

let has_non_text_modifier modifiers =
  List.exists
    (fun m -> List.mem m [ "control"; "alt"; "super"; "hyper"; "meta" ])
    modifiers

(* Ordering: flush due burst, enter-into-burst, char
   interception (non-ASCII IME path, burst decisions,
   retain-first-char), flush before non-char, bash-mode
   backspace exit, vim repeat / textarea input with
   skill-completion punctuation repair, reconcile,
   burst-window bookkeeping. *)
let handle_input_basic_with_time c key now host =
  if not (Core.is_vim_normal_mode c.Sub.textarea) then
    host.begin_vim_edit key;
  host.handle_paste_burst_flush now;
  if key.code <> "esc" then host.reset_footer_mode ();
  if
    key.code = "enter" && not c.Sub.disable_paste_burst
    && c.Sub.paste_burst_active
    && host.append_control_char_if_active '\n' now
  then (Sub.Result_none, true)
  else
    let non_text = has_non_text_modifier key.modifiers in
    let char_opt =
      if
        String.length key.code > 5
        && String.sub key.code 0 5 = "char:"
      then Some key.code.[5]
      else None
    in
    let completion_punctuation =
      match char_opt with
      | Some ch when not non_text ->
          Option.map
            (fun space -> (space, ch))
            (host.skill_completion_space_for_char ch)
      | _ -> None
    in
    c.Sub.skill_completion_space <- None;
    let early =
      match char_opt with
      | Some ch
        when (not non_text) && not c.Sub.disable_paste_burst
             && host.allows_paste_burst () ->
          if Char.code ch >= 0x80 && completion_punctuation = None
          then Some (host.handle_non_ascii_char key now)
          else
            (match host.on_plain_char ch now with
             | `Buffer_append ->
                 host.append_char_to_buffer ch now;
                 Some (Sub.Result_none, true)
             | `Begin_buffer retro_chars -> (
                 let cur = c.Sub.textarea.Core.cursor_pos in
                 let txt = c.Sub.textarea.Core.text in
                 let safe = Sub.clamp_to_char_boundary txt cur in
                 let before = String.sub txt 0 safe in
                 match host.decide_begin_buffer now before retro_chars with
                 | Some (start_byte, grabbed)
                   when grabbed = ""
                        || host.retract_paste_burst start_byte ->
                     host.begin_retroactive_paste_edit start_byte;
                     host.append_char_to_buffer ch now;
                     Some (Sub.Result_none, true)
                 | Some _ ->
                     host.clear_after_explicit_paste ();
                     None
                 | None -> None)
             | `Begin_buffer_from_pending ->
                 host.begin_detected_paste_edit ();
                 host.append_char_to_buffer ch now;
                 Some (Sub.Result_none, true)
             | `Retain_first_char ->
                 c.Sub.skill_completion_space <-
                   Option.map fst completion_punctuation;
                 Some (Sub.Result_none, true)
             | `None -> None)
      | _ -> None
    in
    match early with
    | Some result -> result
    | None ->
        (match char_opt with
         | Some _ -> (
             match host.flush_before_modified () with
             | Some pasted -> host.apply_paste pasted
             | None -> ())
         | None ->
             if key.code <> "enter" then
               match host.flush_before_modified () with
               | Some pasted -> host.apply_paste pasted
               | None -> ());
        let elements_before =
          if
            c.Sub.pending_pastes = []
            && Draft.attachments_is_empty c.Sub.attachments
          then None
          else Some (Edit.element_payloads c.Sub.textarea)
        in
        if
          c.Sub.is_bash_mode && not c.Sub.vim_query_active
          && c.Sub.textarea.Core.mouse_selection = None
          && host.delete_backward_key key
          && c.Sub.textarea.Core.cursor_pos = 0
        then begin
          if Core.keymap_context c.Sub.textarea = Core.VimNormal then begin
            host.cancel_vim_count ();
            host.finish_edit ()
          end;
          let started = host.begin_direct_edit () in
          if Core.is_vim_replace_mode c.Sub.textarea then
            host.textarea_input key;
          c.Sub.is_bash_mode <- false;
          if started then host.finish_edit ();
          (Sub.Result_none, true)
        end
        else begin
          let prefix_revision =
            c.Sub.textarea.Core.prefix_insertion_revision
          in
          host.begin_vim_edit key;
          if
            Core.keymap_context c.Sub.textarea = Core.VimNormal
            && host.repeat_last_change_pressed key
          then begin
            if host.consume_vim_count key then ()
            else begin
              Edit.set_cursor c.Sub.textarea
                c.Sub.textarea.Core.cursor_pos;
              match host.begin_vim_repeat () with
              | None -> ()
              | Some edits ->
                  let rec go = function
                    | [] -> ()
                    | edit :: rest ->
                        let elements =
                          Edit.element_payloads c.Sub.textarea
                        in
                        let revision =
                          c.Sub.textarea.Core.prefix_insertion_revision
                        in
                        if host.apply_vim_edit edit then begin
                          host.sync_vim_register ();
                          if
                            c.Sub.textarea.Core
                              .prefix_insertion_revision
                            <> revision
                          then host.sync_bash_mode_from_text ();
                          ignore
                            (Sub.reconcile_deleted_elements c elements);
                          go rest
                        end
                  in
                  go edits;
                  host.finish_vim_repeat ()
            end
          end
          else begin
            let before_len =
              String.length c.Sub.textarea.Core.text
            in
            host.textarea_input key;
            (match completion_punctuation with
             | Some (space, ch)
               when String.length c.Sub.textarea.Core.text
                    = before_len + 1
                    && c.Sub.textarea.Core.cursor_pos = space + 2
                    && space + 1 < String.length c.Sub.textarea.Core.text
                    && c.Sub.textarea.Core.text.[space + 1] = ch ->
                 Edit.replace_range_preserving_recovery c.Sub.textarea
                   (space, space + 1) ""
             | _ -> ());
            host.sync_vim_register ()
          end;
          if
            c.Sub.textarea.Core.prefix_insertion_revision
            <> prefix_revision
          then host.sync_bash_mode_from_text ();
          (match elements_before with
           | Some elements ->
               ignore (Sub.reconcile_deleted_elements c elements)
           | None -> ());
          host.finish_edit ();
          (match char_opt with
           | Some _ ->
               if non_text then host.clear_window_after_non_char ()
           | None ->
               if key.code <> "enter" then
                 host.clear_window_after_non_char ());
          (Sub.Result_none, true)
        end

let handle_input_basic c key ~now host =
  if key.kind = `Release then (Sub.Result_none, false)
  else handle_input_basic_with_time c key now host

(* ---- empty-prompt shortcuts ---- *)

let empty_prompt_shortcut_toggle c key ~toggle_shortcuts_pressed
    ~pending_image_target ~toggle_shortcut_mode ~footer_mode
    ~quit_hint_visible =
  if
    key.kind = `Press && not c.Sub.hint_override
    && toggle_shortcuts_pressed key && pending_image_target () = None
    && Sub.is_empty c && not c.Sub.paste_burst_active
  then
    let next =
      toggle_shortcut_mode footer_mode quit_hint_visible (Sub.is_empty c)
    in
    if next <> footer_mode then Some next else None
  else None

let handle_empty_prompt_shortcut c key ~shortcut_overlay_visible
    ~reset_footer_mode ~set_footer_mode ~handle_agents_navigation
    ~toggle =
  ignore c;
  if shortcut_overlay_visible && key.code = "esc" && key.kind = `Press
  then begin
    reset_footer_mode ();
    true
  end
  else if key.kind <> `Press then false
  else if handle_agents_navigation key then true
  else
    match toggle key with
    | None -> false
    | Some next ->
        set_footer_mode next;
        true

(* ---- popup synchronisation ---- *)

let dismissed_matches dismissed text range query =
  match dismissed with
  | Some d ->
      d.Sub.token_range = range && d.Sub.query = query
      && d.Sub.text = text
  | None -> false

let sync_command_popup c allow ~command_popup_filter_text
    ~is_editing_command_name ~disconnected ~open_command_popup
    ~update_command_popup =
  let text = c.Sub.textarea.Core.text in
  let first_line_end =
    match String.index_opt text '\n' with
    | Some i -> i
    | None -> String.length text
  in
  let first_line = String.sub text 0 first_line_end in
  let command_token =
    if
      String.length first_line > 0 && first_line.[0] = '/'
    then
      Some
        (match String.index_opt first_line ' ' with
         | Some i -> String.sub first_line 0 i
         | None -> first_line)
    else None
  in
  match command_token with
  | Some token when c.Sub.dismissed_command_token = Some token -> ()
  | _ ->
      c.Sub.dismissed_command_token <- None;
      if not allow then begin
        if c.Sub.popup = Sub.Popup_command then
          c.Sub.popup <- Sub.Popup_none
      end
      else
        let cursor = c.Sub.textarea.Core.cursor_pos in
        let caret_on_first_line = cursor <= first_line_end in
        let filter_text =
          if caret_on_first_line then
            command_popup_filter_text first_line cursor
          else None
        in
        let is_editing =
          caret_on_first_line
          && ((not disconnected)
              || filter_text = Some (Sub.trim_string text))
          && is_editing_command_name first_line cursor
        in
        if Sub.current_at_token c <> None then begin
          if c.Sub.popup = Sub.Popup_command then
            c.Sub.popup <- Sub.Popup_none
        end
        else
          match c.Sub.popup with
          | Sub.Popup_command ->
              if is_editing then
                (match filter_text with
                 | Some filter -> update_command_popup filter
                 | None -> ())
              else c.Sub.popup <- Sub.Popup_none
          | _ ->
              if is_editing then
                (match filter_text with
                 | Some filter ->
                     open_command_popup filter disconnected;
                     c.Sub.popup <- Sub.Popup_command
                 | None -> ())

let sync_file_search_popup c range query ~set_empty_prompt ~set_query
    ~open_file_popup =
  if
    dismissed_matches c.Sub.dismissed_file_token
      c.Sub.textarea.Core.text range query
  then ()
  else begin
    Sub.record c (Sub.Start_file_search query);
    (match c.Sub.popup with
     | Sub.Popup_file ->
         if query = "" then set_empty_prompt () else set_query query
     | _ ->
         open_file_popup ();
         if query = "" then set_empty_prompt () else set_query query;
         c.Sub.popup <- Sub.Popup_file);
    c.Sub.current_file_query <-
      (if query = "" then None else Some query);
    c.Sub.dismissed_file_token <- None
  end

let sync_mention_popup c target ~mention_items ~set_query
    ~set_mentions ~open_skill_popup =
  if
    dismissed_matches c.Sub.dismissed_mention_token
      c.Sub.textarea.Core.text target.Sub.target_range target.Sub.query
  then ()
  else begin
    c.Sub.active_plugin_query <- Some '$';
    let mentions =
      match target.Sub.prebuilt_mentions with
      | Some items -> items
      | None -> mention_items ()
    in
    if mentions = [] then c.Sub.popup <- Sub.Popup_none
    else
      match c.Sub.popup with
      | Sub.Popup_skill ->
          set_query target.Sub.query;
          set_mentions mentions
      | _ ->
          open_skill_popup mentions;
          set_query target.Sub.query;
          c.Sub.popup <- Sub.Popup_skill
  end

let sync_mentions_v2_popup c range query ~refresh_candidates
    ~set_query ~open_mention_v2_popup =
  if
    dismissed_matches c.Sub.dismissed_mention_token
      c.Sub.textarea.Core.text range query
  then ()
  else begin
    c.Sub.active_plugin_query <- Some '@';
    if query = "" || c.Sub.popup <> Sub.Popup_mention_v2 then
      refresh_candidates ();
    if query = "" then begin
      Sub.record c (Sub.Start_file_search "");
      c.Sub.current_file_query <- None
    end
    else begin
      let new_popup = c.Sub.popup <> Sub.Popup_mention_v2 in
      if new_popup then Sub.record c (Sub.Start_file_search "");
      if new_popup || c.Sub.current_file_query <> Some query then begin
        Sub.record c (Sub.Start_file_search query);
        c.Sub.current_file_query <- Some query
      end
    end;
    (match c.Sub.popup with
     | Sub.Popup_mention_v2 -> set_query query
     | _ ->
         open_mention_v2_popup query;
         c.Sub.popup <- Sub.Popup_mention_v2);
    c.Sub.dismissed_mention_token <- None
  end

(* ---- mention catalog ---- *)

type mention_item = {
  display_name : string;
  description : string option;
  insert_text : string;
  search_terms : string list;
  path : string option;
  category_tag : string option;
  sort_rank : int;
}

let skill_description ~interface_short ~short ~description =
  let text =
    match interface_short with
    | Some _ as s -> s
    | None -> (
        match short with Some _ as s -> s | None -> Some description)
  in
  match text with
  | None -> None
  | Some text ->
      let trimmed = Sub.trim_string text in
      if trimmed = "" then None else Some trimmed

type catalog_entry =
  | Cloud_skill of {
      name : string;
      plugin_name : string option;
      item : mention_item;
    }
  | Skill of {
      name : string;
      display_name : string;
      description : string option;
      path : string;
    }
  | Plugin of {
      plugin_name : string;
      marketplace_name : string;
      display_name : string;
      config_name : string;
      description : string option;
      has_skills : bool;
      mcp_server_count : int;
      app_count : int;
    }
  | Connector of {
      display_name : string;
      description : string option;
      slug : string;
      id : string;
      accessible : bool;
      enabled : bool;
    }

(* Order: cloud skills (plugin-gated), local skills,
   plugins (legacy only), accessible enabled connectors. *)
let mention_items c entries =
  let items = ref [] in
  List.iter
    (function
      | Cloud_skill { plugin_name; item; _ } ->
          if plugin_name = None || c.Sub.plugins_command_enabled then
            items := item :: !items
      | Skill { name; display_name; description; path } ->
          items :=
            { display_name; description;
              insert_text = "$" ^ name;
              search_terms =
                (if display_name = name then [ name ]
                 else [ name; display_name ]);
              path = Some path; category_tag = Some "[Skill]";
              sort_rank = 1 }
            :: !items
      | Plugin plugin ->
          if not c.Sub.mentions_v2_enabled then begin
            let labels =
              (if plugin.has_skills then [ "skills" ] else [])
              @ (if plugin.mcp_server_count > 0 then
                   [ if plugin.mcp_server_count = 1 then
                       "1 MCP server"
                     else
                       Printf.sprintf "%d MCP servers"
                         plugin.mcp_server_count ]
                 else [])
              @ (if plugin.app_count > 0 then
                   [ if plugin.app_count = 1 then "1 app"
                     else Printf.sprintf "%d apps" plugin.app_count ]
                 else [])
            in
            let description =
              match plugin.description with
              | Some _ as d -> d
              | None ->
                  Some
                    (if labels = [] then "Plugin"
                     else "Plugin · " ^ String.concat " · " labels)
            in
            items :=
              { display_name = plugin.display_name; description;
                insert_text = "$" ^ plugin.plugin_name;
                search_terms =
                  [ plugin.plugin_name; plugin.config_name ]
                  @ (if plugin.display_name <> plugin.plugin_name then
                       [ plugin.display_name ]
                     else [])
                  @ (if plugin.marketplace_name <> "" then
                       [ plugin.marketplace_name ]
                     else []);
                path = Some ("plugin://" ^ plugin.config_name);
                category_tag = Some "[Plugin]"; sort_rank = 0 }
              :: !items
          end
      | Connector connector ->
          if
            c.Sub.connectors_enabled && connector.accessible
            && connector.enabled
          then
            items :=
              { display_name = connector.display_name;
                description = connector.description;
                insert_text = "$" ^ connector.slug;
                search_terms =
                  [ connector.display_name; connector.id;
                    connector.slug ];
                path = Some ("app://" ^ connector.id);
                category_tag = Some "[App]"; sort_rank = 1 }
              :: !items)
    entries;
  List.rev !items

(* ---- footer setters / render ---- *)

type footer_state = {
  mutable context_window_percent : int option;
  mutable context_window_used_tokens : int option;
  mutable context_window_hidden : bool;
  mutable esc_backtrack_hint : bool;
  mutable luna_reserve_active : bool;
}

let footer_default () =
  { context_window_percent = None; context_window_used_tokens = None;
    context_window_hidden = false; esc_backtrack_hint = false;
    luna_reserve_active = false }

let set_has_focus c has_focus = c.Sub.has_focus <- has_focus

let set_input_enabled c enabled placeholder =
  c.Sub.input_enabled_flag <- enabled;
  c.Sub.input_disabled_placeholder <-
    (if enabled then None else placeholder);
  if (not enabled) && c.Sub.popup <> Sub.Popup_none then
    c.Sub.popup <- Sub.Popup_none

let set_task_running c running = c.Sub.is_task_running <- running
let set_queue_submissions c queue = c.Sub.queue_submissions <- queue

let set_context_window footer percent used_tokens =
  if
    footer.context_window_percent <> percent
    || footer.context_window_used_tokens <> used_tokens
  then begin
    footer.context_window_percent <- percent;
    footer.context_window_used_tokens <- used_tokens
  end

let set_context_window_hidden footer hidden =
  footer.context_window_hidden <- hidden

let set_esc_backtrack_hint c footer show ~esc_hint_mode
    ~reset_mode_after_activity ~footer_mode ~set_footer_mode =
  footer.esc_backtrack_hint <- show;
  set_footer_mode
    (if show then esc_hint_mode footer_mode c.Sub.is_task_running
     else reset_mode_after_activity footer_mode)

let footer_insert_newline_key bindings enhanced_keys_supported =
  (* bindings are user bindings, already filtered *)
  if enhanced_keys_supported && List.mem "shift+enter" bindings then
    Some "shift+enter"
  else
    match List.find_opt (fun b -> b <> "enter") bindings with
    | Some _ as found -> found
    | None -> (match bindings with first :: _ -> Some first | [] -> None)

let set_luna_reserve_active footer active =
  if footer.luna_reserve_active = active then false
  else begin
    footer.luna_reserve_active <- active;
    true
  end

type cursor_style = Steady_bar | Steady_block | Default_user_shape

let cursor_style_with_options c ~footer_has_keyboard_focus ~unfocused =
  if
    footer_has_keyboard_focus
    || Core.uses_vim_insert_cursor c.Sub.textarea
  then Steady_bar
  else if
    (not unfocused) && not (Sub.query_active c)
    && Core.is_vim_normal_mode c.Sub.textarea
  then Steady_block
  else Default_user_shape

type rect = { x : int; y : int; width : int; height : int }

type render_options = {
  unfocused : bool;
  command_popup_placement : [ `Inline | `Overlay | `Hidden ];
  overlay_top : int;
  question_preview : bool;
  max_height : int option;
  footer_interactive : bool;
  footer_present : bool;
  passive_hints_present : bool;
  shortcuts_above : bool;
  status_line_enabled : bool;
  collaboration_indicator : string option;
  side_label : string option;
  effort_prompt : string option;
}

type paint_step =
  | Paint_status of rect
  | Clear_rect of rect
  | Paint_popup of Sub.popup_kind * rect
  | Paint_passive_hints of rect
  | Paint_transcript_footer of rect
  | Paint_shortcut_overlay of rect
  | Paint_vim_query of rect
  | Paint_history_search_footer of rect
  | Paint_footer_hints of rect
  | Paint_warning of rect
  | Paint_composer_block of rect * bool (* question preview *)
  | Paint_thumbnails of rect
  | Paint_remote_images of rect * int (* first visible index *)
  | Paint_prompt of string * string (* glyph, style *)
  | Paint_textarea_masked of rect * char
  | Paint_textarea of rect * (Sub.range * string) list
  | Paint_placeholder of rect * string
  | Paint_scroll_up of rect
  | Paint_scroll_down of rect
  | Paint_ignition of rect
  | Paint_voice_strip of rect
  | Paint_sparkle of rect
  | Quiet_workspace of rect
  | Dim_composer of rect

type layout = {
  status : rect;
  composer : rect;
  remote_images : rect;
  thumbnails : rect;
  textarea : rect;
  popup : rect;
  footer : rect;
}

(* Paint order transcribed from render_with_options:
   status, above-composer popup (overlay height rules),
   footer branch, warning, block, thumbnails, remote
   images, prompt glyph, textarea (masked/highlighted),
   placeholder, scroll indicators, ignition, voice,
   sparkle, unfocused/footer-focus styling. *)
let render_with_options c area layout mask_char options footer
    ~popup_above_composer ~popup_required_height ~warning_area
    ~vim_query_present ~history_search_footer ~flash_visible
    ~hint_override_present ~passive_mode ~scroll ~row_count
    ~selected_remote_index ~ignition_active ~image_previews_present
    ~search_highlights =
  let steps = ref [ Paint_status layout.status ] in
  let add step = steps := !steps @ [ step ] in
  if popup_above_composer && options.command_popup_placement <> `Hidden
  then begin
    let popup_rect =
      if options.command_popup_placement = `Overlay then
        let rows_above =
          max 0 (layout.composer.y - max options.overlay_top area.y)
        in
        let height =
          min (popup_required_height layout.composer.width 0) rows_above
        in
        let height =
          if
            List.mem c.Sub.popup
              [ Sub.Popup_command; Sub.Popup_argument;
                Sub.Popup_mention_v2 ]
            || height > 2
          then height
          else 0
        in
        { x = layout.composer.x; y = layout.composer.y - height;
          width = layout.composer.width; height }
      else layout.popup
    in
    add (Clear_rect popup_rect);
    add (Paint_popup (c.Sub.popup, popup_rect))
  end;
  if not options.unfocused then begin
    if options.passive_hints_present then
      add (Paint_passive_hints layout.footer)
    else if options.footer_present then
      add (Paint_transcript_footer layout.footer)
    else if options.shortcuts_above then
      add (Paint_shortcut_overlay layout.popup)
    else if vim_query_present then add (Paint_vim_query layout.footer)
    else if history_search_footer then
      add (Paint_history_search_footer layout.footer)
    else add (Paint_footer_hints layout.footer)
  end;
  ignore flash_visible;
  ignore hint_override_present;
  ignore passive_mode;
  (match warning_area with
   | Some rect -> add (Paint_warning rect)
   | None -> ());
  add (Paint_composer_block (layout.composer, options.question_preview));
  if image_previews_present then add (Paint_thumbnails layout.thumbnails);
  if layout.remote_images.height > 0 then begin
    let first =
      max 0
        (Option.value selected_remote_index ~default:0
         - (layout.remote_images.height - 1))
    in
    add (Paint_remote_images (layout.remote_images, first))
  end;
  if layout.textarea.width > 0 && layout.textarea.height > 0 then begin
    let glyph, style =
      if c.Sub.input_enabled_flag then
        if c.Sub.is_bash_mode then ("!", "light_red_bold")
        else if footer.luna_reserve_active then ("›", "reserve_gold_bold")
        else
          (match options.effort_prompt with
           | Some prompt -> (prompt, "effort")
           | None -> ("›", "bold"))
      else ("›", "dim")
    in
    add (Paint_prompt (glyph, style))
  end;
  let textarea_is_empty = ref (Sub.is_empty c) in
  if c.Sub.input_enabled_flag then begin
    (match mask_char with
     | Some mask -> add (Paint_textarea_masked (layout.textarea, mask))
     | None ->
         let highlights =
           Sub.plugin_at_mention_highlights c @ search_highlights
         in
         add (Paint_textarea (layout.textarea, highlights)));
    if c.Sub.textarea.Core.text <> "" then textarea_is_empty := false
  end;
  if
    (not options.unfocused)
    && ((not c.Sub.input_enabled_flag) || !textarea_is_empty)
    && layout.textarea.width > 0
  then
    add
      (Paint_placeholder
         ( layout.textarea,
           if c.Sub.input_enabled_flag then c.Sub.placeholder_text
           else
             Option.value c.Sub.input_disabled_placeholder
               ~default:"Input disabled." ));
  if
    options.max_height <> None && c.Sub.input_enabled_flag
    && layout.textarea.width > 0
    && layout.textarea.x + layout.textarea.width
       < layout.composer.x + layout.composer.width
  then begin
    if scroll > 0 then add (Paint_scroll_up layout.textarea);
    if scroll + layout.textarea.height < row_count then
      add (Paint_scroll_down layout.textarea)
  end;
  if c.Sub.popup = Sub.Popup_none && ignition_active then
    add (Paint_ignition layout.composer);
  add (Paint_voice_strip layout.composer);
  add (Paint_sparkle layout.composer);
  if options.unfocused then add (Quiet_workspace layout.composer)
  else if options.footer_interactive then
    add (Dim_composer layout.composer);
  !steps

let render_with_mask c area layout mask_char options footer
    ~popup_above_composer ~popup_required_height ~warning_area
    ~vim_query_present ~history_search_footer ~flash_visible
    ~hint_override_present ~passive_mode ~scroll ~row_count
    ~selected_remote_index ~ignition_active ~image_previews_present
    ~search_highlights =
  render_with_options c area layout mask_char options footer
    ~popup_above_composer ~popup_required_height ~warning_area
    ~vim_query_present ~history_search_footer ~flash_visible
    ~hint_override_present ~passive_mode ~scroll ~row_count
    ~selected_remote_index ~ignition_active ~image_previews_present
    ~search_highlights
