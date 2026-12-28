(* Unit-test surface, nineteenth expansion pins (tui
   line, 2026-12-27).  Semantic 1:1 pins for
   keymap_setup 49 + keymap/chords 32 = 81 (80
   executable + 1 windows platform-blocked skip pin),
   form not copied; assertions not weakened.
   Fail-open first: Ctrl-C/Esc/Ctrl-Z/copy/quit
   strokes never enter a chord, plain printable
   prefixes outside Vim never intercept text,
   duplicate/shadowing chords name the conflict,
   dispatch tokens never clear a pending chord, and
   context change/timeout discards the prefix.
   Snapshot entries pinned on state/wording only.
   Negative probes permanent. *)

module S = Codex_keymap_setup_chords_state
module Capture = Codex_keymap_setup_capture_surface
module Census = Codex_unit_test_keymap_setup_chords_census

let config_with entries =
  List.fold_left
    (fun config (context, action, specs) ->
      S.config_set config context action (Some specs))
    S.empty_config entries

let resolve entries =
  S.resolve (config_with entries)

let resolve_workspace entries =
  S.resolve ~workspace:true (config_with entries)

let is_ok = function Ok _ -> true | Error _ -> false

let error_contains result needle =
  match result with
  | Error message -> S.contains message needle
  | Ok _ -> false

let tab_items picker id =
  match S.tab_of picker id with
  | Some tab -> tab.items
  | None -> []

let tab_names picker id =
  List.map (fun (i : S.picker_item) -> i.name) (tab_items picker id)

let search_paths picker id =
  tab_items picker id
  |> List.map (fun (i : S.picker_item) ->
         String.split_on_char ' ' i.search_value
         |> List.filteri (fun idx _ -> idx < 2)
         |> String.concat ".")

let default_picker = S.build_picker S.empty_config S.default_filter

let fast_filter =
  { S.default_filter with fast_mode_enabled = true }

let mods ?(ctrl = false) ?(alt = false) ?(shift = false)
    ?(super_ = false) () =
  { Capture.ctrl; alt; shift; super_; other = false }

let capture_spec code modifiers =
  Capture.key_event_to_config_key_spec { Capture.code; modifiers }

let id ctx act = { S.ctx; act }

let all_pins =
  [ (* ---- keymap_setup (49) ---- *)
    ("picker covers every replaceable action",
     let picker =
       S.build_picker S.empty_config S.all_features_filter
     in
     picker.top_level_items = []
     && List.length (tab_items picker S.all_tab_id)
        = List.length S.descriptors
     && List.length S.descriptors = 183
     && List.for_all
          (fun (i : S.picker_item) -> not i.dismiss_on_select)
          (tab_items picker S.all_tab_id)
     && List.for_all
          (fun (x : S.descriptor) ->
            S.descriptor_of x.context x.action <> None
            && is_ok (S.active_specs S.empty_config x.context x.action))
          S.descriptors);
    ("picker hides fast mode when disabled",
     not (List.mem "Toggle Fast Mode" (tab_names default_picker S.all_tab_id)));
    ("picker shows fast mode when enabled",
     let picker = S.build_picker S.empty_config fast_filter in
     List.for_all
       (fun tab -> List.mem "Toggle Fast Mode" (tab_names picker tab))
       [ S.all_tab_id; S.common_tab_id; "app-shortcuts";
         S.unbound_tab_id ]);
    ("fast mode enabled snapshot wording",
     let picker = S.build_picker S.empty_config fast_filter in
     let lines = S.render_picker_lines picker ~width:120 in
     List.mem "165 actions, 0 customized, 8 unbound." lines
     && List.exists (fun l -> S.contains l "Toggle Fast Mode") lines);
    ("common tab lists curated actions",
     search_paths default_picker S.common_tab_id
     = [ "Composer.submit"; "Chat.interrupt_turn";
         "Editor.insert_newline"; "Composer.queue";
         "Global.open_external_editor"; "Global.copy";
         "Global.toggle_vim_mode"; "Editor.delete_backward_word";
         "Editor.delete_forward_word"; "Editor.move_word_left";
         "Editor.move_word_right"; "Global.open_transcript";
         "Pager.close"; "Pager.page_up"; "Pager.page_down";
         "Approval.open_fullscreen"; "Approval.approve";
         "Approval.approve_for_session"; "Approval.decline";
         "Approval.cancel" ]);
    ("approval tab lists all approval actions",
     search_paths default_picker "approval-shortcuts"
     = [ "Approval.open_fullscreen"; "Approval.open_thread";
         "Approval.approve"; "Approval.approve_for_session";
         "Approval.approve_for_prefix"; "Approval.deny";
         "Approval.decline"; "Approval.cancel" ]);
    ("picker content snapshot wording",
     List.length default_picker.tabs = 12
     && (match S.tab_of default_picker S.all_tab_id with
         | Some tab ->
             List.mem
               "164 actions, 0 customized, 7 unbound." tab.header
         | None -> false)
     && List.hd (tab_names default_picker S.all_tab_id)
        = "Open Agents"
     && List.exists
          (fun (i : S.picker_item) ->
            S.starts_with i.search_value "Agents ")
          (tab_items default_picker S.all_tab_id));
    ("customized tab contains root overrides",
     let config =
       config_with [ ("composer", "submit", [ "ctrl-enter" ]) ]
     in
     let picker = S.build_picker config S.default_filter in
     tab_names picker S.custom_tab_id = [ "Submit" ]
     && List.exists
          (fun (i : S.picker_item) -> i.description = "ctrl-enter")
          (tab_items picker "composer-shortcuts"));
    ("unbound tab lists default unbound actions",
     S.active_specs S.empty_config "vim_normal" "jump_top"
     = Ok [ "g g" ]
     && S.active_specs S.empty_config "vim_operator"
          "motion_jump_top"
        = Ok [ "g g" ]
     && List.map
          (fun (i : S.picker_item) ->
            (i.name, i.description, i.is_disabled))
          (tab_items default_picker S.unbound_tab_id)
        = [ ("Open Agents", "unbound", false);
            ("Toggle Vim Mode", "unbound", false);
            ("Previous Permission Mode", "unbound", false);
            ("Next Permission Mode", "unbound", false);
            ("Scroll Up", "unbound", false);
            ("Scroll Down", "unbound", false);
            ("Kill Whole Line", "unbound", false) ]);
    ("debug tab is last and opens inspector",
     match List.rev default_picker.tabs with
     | debug :: _ ->
         debug.tab_id = S.debug_tab_id && debug.tab_label = "Debug"
         && List.length debug.items = 1
         && (List.hd debug.items).name = "Inspect keypresses"
         && (List.hd debug.items).description
            = "Press Enter, then any key to inspect it (Ctrl+C exits)"
     | [] -> false);
    ("selected action starts on matching all row",
     let picker =
       S.build_picker ~selected:("composer", "submit")
         S.empty_config S.default_filter
     in
     picker.initial_tab_id = S.all_tab_id
     && (match picker.initial_selected_idx with
         | Some idx ->
             (List.nth (tab_items picker S.all_tab_id) idx).name
             = "Submit"
         | None -> false));
    ("repeat and redo render snapshot wording",
     let row action =
       List.find_opt
         (fun (i : S.picker_item) ->
           i.context = "vim_normal" && i.action = action)
         (tab_items default_picker S.all_tab_id)
     in
     (match (row "repeat_last_change", row "redo") with
      | Some repeat, Some redo ->
          repeat.name = "Repeat Last Change"
          && repeat.description = "."
          && redo.name = "Redo" && redo.description = "ctrl-r"
      | _ -> false));
    ("voice toggle snapshot wording",
     let menu =
       S.action_menu S.empty_config ~context:"chat"
         ~action:"toggle_voice" ~leader_available:true
     in
     List.exists (fun l -> S.contains l "Toggle Voice") menu.header
     && List.exists (fun l -> S.contains l "Current f8") menu.header
     && S.contains (S.menu_rows menu) "Replace binding");
    ("question actions snapshot wording",
     let header action =
       String.concat "\n"
         (S.action_menu S.empty_config ~context:"chat" ~action
            ~leader_available:true)
           .header
     in
     S.contains (header "edit_queued_message")
       "Move forward through questions, then edit the last queued \
        message."
     && S.contains (header "prompt_stack_back")
          "Move back through questions toward the composer."
     && S.contains (header "skip_question")
          "Skip the focused question.");
    ("all tab items remain searchable",
     let picker =
       S.build_picker S.empty_config
         { S.default_filter with workspace_enabled = true }
     in
     picker.searchable
     && picker.search_placeholder = "Type to search shortcuts"
     && List.for_all
          (fun (i : S.picker_item) -> i.search_value <> "")
          (tab_items picker S.all_tab_id));
    ("picker wide render snapshot wording",
     let lines = S.render_picker_lines default_picker ~width:120 in
     List.mem "Keymap" lines
     && List.exists (fun l -> S.contains l "Open Agents") lines);
    ("picker narrow render snapshot wording",
     let lines = S.render_picker_lines default_picker ~width:78 in
     List.exists (fun l -> S.contains l "esc close") lines
     && List.exists (fun l -> S.contains l "unbound") lines);
    ("picker editor render snapshot wording",
     List.mem "Insert Newline"
       (tab_names default_picker "editor-shortcuts"));
    ("picker custom render snapshot wording",
     let config =
       config_with [ ("chat", "scroll_up", [ "f12" ]) ]
     in
     let picker = S.build_picker config S.default_filter in
     tab_names picker S.custom_tab_id = [ "Scroll Up" ]
     && (List.hd (tab_items picker S.custom_tab_id)).description
        = "f12");
    ("picker global chord render snapshot wording",
     let config =
       config_with
         [ ("global", "open_transcript",
            [ "ctrl-t"; "ctrl-x ctrl-t" ]) ]
     in
     let picker = S.build_picker config S.default_filter in
     List.exists
       (fun (i : S.picker_item) ->
         i.name = "Open Transcript"
         && i.description = "ctrl-t, ctrl-x ctrl-t")
       (tab_items picker S.all_tab_id));
    ("configured global chord alternatives remain in order",
     let config =
       config_with
         [ ("global", "open_transcript",
            [ "ctrl-t"; "ctrl-x ctrl-t" ]) ]
     in
     S.active_specs config "global" "open_transcript"
     = Ok [ "ctrl-t"; "ctrl-x ctrl-t" ]
     && (match S.descriptor_of "global" "open_transcript" with
         | Some descriptor ->
             S.summary_of config descriptor
             = "ctrl-t, ctrl-x ctrl-t"
         | None -> false));
    ("action menu content snapshot wording",
     let unbound =
       config_with [ ("global", "copy", []) ]
     in
     let unbound_menu =
       S.action_menu unbound ~context:"global" ~action:"copy"
         ~leader_available:true
     in
     let multi =
       config_with
         [ ("composer", "submit",
            [ "ctrl-enter"; "alt-shift-enter" ]) ]
     in
     let multi_menu =
       S.action_menu multi ~context:"composer" ~action:"submit"
         ~leader_available:true
     in
     let replace =
       S.replace_menu multi ~context:"composer" ~action:"submit"
     in
     let panes =
       config_with
         [ ("global", "hide_all_sidebars",
            [ "leader o"; "f12 o" ]) ]
     in
     let pane_menu =
       S.action_menu panes ~context:"global"
         ~action:"hide_all_sidebars" ~leader_available:true
     in
     let pane_replace =
       S.replace_menu panes ~context:"global"
         ~action:"hide_all_sidebars"
     in
     S.contains (S.menu_rows unbound_menu) "Set key"
     && S.contains (S.menu_rows multi_menu) "Replace one binding..."
     && S.contains (S.menu_rows multi_menu) "Replace all bindings"
     && S.contains (S.menu_rows replace) "ctrl-enter (key chord)"
     && not (S.contains (S.menu_rows pane_menu) "Replace binding")
     && S.contains (S.menu_rows pane_replace) "leader o (key chord)"
     && not
          (List.exists
             (fun (i : Capture.selection_item) ->
               i.name = "leader o")
             pane_replace.items));
    ("action menu responsive snapshot wording",
     let menu =
       S.action_menu S.empty_config ~context:"global"
         ~action:"open_transcript" ~leader_available:true
     in
     List.exists
       (fun l -> S.contains l "Open Transcript") menu.header
     && S.contains (S.menu_rows menu)
          "Capture a replacement key for `ctrl-t`");
    ("action menu disables clear without custom binding",
     let menu =
       S.action_menu S.empty_config ~context:"composer"
         ~action:"submit" ~leader_available:true
     in
     let item name =
       List.find_opt
         (fun (i : Capture.selection_item) -> i.name = name)
         menu.items
     in
     menu.view_id = Some Capture.keymap_action_menu_view_id
     && (match
           ( item "Replace binding", item "Add alternate binding",
             item "Remove custom binding",
             item "Back to shortcuts" )
         with
         | Some replace, Some add, Some remove, Some back ->
             remove.disabled_reason
             = Some "No custom root override to remove"
             && not replace.dismiss_on_select
             && not add.dismiss_on_select
             && not remove.dismiss_on_select
             && back.dismiss_on_select
         | _ -> false));
    ("capture view snapshot wording",
     S.capture_lines
       (S.capture_new ~context:"composer" ~action:"submit"
          ~intent:Capture.Replace_all ~mode:Capture.Single_key
          ~label:"Submit" ~current:"enter")
     = [ "Remap Shortcut"; "Action: Submit  composer.submit";
         "Current: enter"; "Press the new key now. Esc cancels." ]);
    ("debug view initial snapshot wording",
     let lines =
       S.debug_lines ~opened_at_ms:0 ~now_ms:0 ~report:None
     in
     List.mem "Keypress Inspector" lines
     && List.mem "Waiting for a keypress..." lines
     && List.exists
          (fun l -> S.contains l "Tip: Codex can only inspect")
          lines);
    ("debug view shows delayed missing key hint",
     let lines =
       S.debug_lines ~opened_at_ms:0 ~now_ms:3000 ~report:None
     in
     List.exists (fun l -> S.contains l "Still waiting?") lines);
    ("debug view reports detected key and matching actions",
     let matches =
       S.debug_matches S.empty_config ~spec:"f8"
         ~base_layout_spec:None
     in
     let report =
       { Capture.detected_label = "f8"; config_key = Ok "f8";
         raw_event = "code=F(8), modifiers=none, kind=Press";
         matches }
     in
     let lines =
       S.debug_lines ~opened_at_ms:0 ~now_ms:3000
         ~report:(Some report)
     in
     List.exists
       (fun (m : Capture.debug_match) ->
         m.context = "chat" && m.action = "toggle_voice"
         && m.source_label = "Default")
       matches
     && not
          (List.exists (fun l -> S.contains l "Still waiting?") lines)
     && List.exists (fun l -> S.contains l "Detected: f8") lines);
    ("debug view uses custom binding source",
     let spec = "ctrl-\208\178" in
     let config = config_with [ ("global", "copy", [ spec ]) ] in
     let matches =
       S.debug_matches config ~spec
         ~base_layout_spec:(Some "ctrl-d")
     in
     List.exists
       (fun (m : Capture.debug_match) ->
         m.context = "global" && m.action = "copy"
         && m.source_label = "Custom")
       matches);
    ("debug view labels custom global fallback source",
     let config =
       config_with [ ("global", "queue", [ "ctrl-q" ]) ]
     in
     let matches =
       S.debug_matches config ~spec:"ctrl-q" ~base_layout_spec:None
     in
     let report =
       { Capture.detected_label = "ctrl-q";
         config_key = Ok "ctrl-q";
         raw_event = "code=Char('q'), modifiers=ctrl, kind=Press";
         matches }
     in
     let lines =
       S.debug_lines ~opened_at_ms:0 ~now_ms:0
         ~report:(Some report)
     in
     List.exists
       (fun l -> S.contains l "composer.queue (Queue)") lines
     && List.exists (fun l -> S.contains l "[Custom global]") lines);
    ("capture completion returns to selected picker row",
     let pane =
       S.pane_new |> fun p -> S.pane_show p S.picker_view_id
       |> fun p ->
       S.pane_show p Capture.keymap_action_menu_view_id
     in
     let spec = capture_spec (Capture.Char 'K') (mods ~ctrl:true ()) in
     let capture =
       S.capture_key
         (S.capture_new ~context:"composer" ~action:"submit"
            ~intent:Capture.Replace_all ~mode:Capture.Single_key
            ~label:"Submit" ~current:"enter")
         ~spec ~is_esc:false ~is_release:false ~is_press:true
         ~base_layout_ctrl_c:false
     in
     let picker =
       S.build_picker ~selected:("composer", "submit")
         (config_with [ ("composer", "submit", [ "ctrl-shift-k" ]) ])
         S.default_filter
     in
     let pane, replaced =
       S.pane_replace_views pane
         ~view_ids:
           [ S.picker_view_id;
             Capture.keymap_action_menu_view_id;
             Capture.keymap_replace_binding_menu_view_id ]
         ~selected_idx:picker.initial_selected_idx
     in
     spec = Ok "ctrl-shift-k"
     && capture.captured
        = Some
            ("composer", "submit", "ctrl-shift-k",
             Capture.Replace_all)
     && replaced
     && S.pane_active pane = Some S.picker_view_id
     && S.pane_selected_idx pane S.picker_view_id
        = picker.initial_selected_idx
     && S.pane_no_modal (S.pane_escape pane));
    ("clear completion returns to selected picker row",
     let pane =
       S.pane_new |> fun p -> S.pane_show p S.picker_view_id
       |> fun p ->
       S.pane_show p Capture.keymap_action_menu_view_id
     in
     let picker =
       S.build_picker ~selected:("composer", "submit")
         S.empty_config S.default_filter
     in
     let pane, replaced =
       S.pane_replace_views pane
         ~view_ids:
           [ S.picker_view_id;
             Capture.keymap_action_menu_view_id;
             Capture.keymap_replace_binding_menu_view_id ]
         ~selected_idx:picker.initial_selected_idx
     in
     replaced
     && S.pane_active pane = Some S.picker_view_id
     && S.pane_selected_idx pane S.picker_view_id
        = picker.initial_selected_idx
     && S.pane_no_modal (S.pane_escape pane));
    ("replace one completion drops focused submenus",
     let pane =
       S.pane_new |> fun p -> S.pane_show p S.picker_view_id
       |> fun p ->
       S.pane_show p Capture.keymap_action_menu_view_id
       |> fun p ->
       S.pane_show p Capture.keymap_replace_binding_menu_view_id
     in
     let pane, replaced =
       S.pane_replace_views pane
         ~view_ids:
           [ S.picker_view_id;
             Capture.keymap_action_menu_view_id;
             Capture.keymap_replace_binding_menu_view_id ]
         ~selected_idx:(Some 0)
     in
     S.pane_active
       (S.pane_new |> fun p -> S.pane_show p S.picker_view_id)
     = Some S.picker_view_id
     && replaced
     && S.pane_active pane = Some S.picker_view_id
     && S.pane_no_modal (S.pane_escape pane));
    ("key capture serializes modifier order",
     capture_spec (Capture.Char 'K')
       (mods ~ctrl:true ~alt:true ~super_:true ())
     = Ok "ctrl-alt-shift-super-k");
    ("key capture serializes special keys",
     capture_spec Capture.Page_down (mods ~shift:true ())
     = Ok "shift-page-down"
     && capture_spec Capture.Back_tab (mods ()) = Ok "shift-tab"
     && capture_spec Capture.Tab (mods ~shift:true ())
        = Ok "shift-tab");
    ("key capture serializes function keys through f24",
     capture_spec (Capture.F 13) (mods ()) = Ok "f13"
     && capture_spec (Capture.F 24) (mods ()) = Ok "f24"
     && capture_spec (Capture.F 25) (mods ())
        = Error
            "Only function keys F1 through F24 can be stored in \
             `tui.keymap`.");
    ("key capture serializes c0 control chars as ctrl",
     capture_spec (Capture.Char '\n') (mods ()) = Ok "ctrl-j"
     && capture_spec (Capture.Char '\021') (mods ()) = Ok "ctrl-u"
     && capture_spec (Capture.Char '\016') (mods ()) = Ok "ctrl-p");
    ("key capture serializes minus as named key",
     capture_spec (Capture.Char '-') (mods ()) = Ok "minus"
     && capture_spec (Capture.Char '-') (mods ~alt:true ())
        = Ok "alt-minus"
     && capture_spec (Capture.Char '-')
          (mods ~ctrl:true ~alt:true ())
        = Ok "ctrl-alt-minus");
    ("replacement sets single binding",
     match S.replace S.empty_config "composer" "submit" "ctrl-enter" with
     | Ok config ->
         S.config_get config "composer" "submit"
         = Some [ "ctrl-enter" ]
     | Error _ -> false);
    ("replace all collapses multi binding to single",
     let config =
       config_with
         [ ("composer", "submit",
            [ "ctrl-enter"; "alt-shift-enter" ]) ]
     in
     match
       S.edit config ~context:"composer" ~action:"submit"
         ~key:"ctrl-shift-enter" ~intent:Capture.Replace_all
     with
     | Ok (`Updated (new_config, bindings, _)) ->
         bindings = [ "ctrl-shift-enter" ]
         && S.config_get new_config "composer" "submit"
            = Some [ "ctrl-shift-enter" ]
     | _ -> false);
    ("add alternate grows single binding",
     match
       S.edit S.empty_config ~context:"composer" ~action:"submit"
         ~key:"ctrl-enter" ~intent:Capture.Add_alternate
     with
     | Ok (`Updated (new_config, bindings, _)) ->
         bindings = [ "enter"; "ctrl-enter" ]
         && S.config_get new_config "composer" "submit"
            = Some [ "enter"; "ctrl-enter" ]
     | _ -> false);
    ("add alternate grows default multi binding",
     match
       S.edit S.empty_config ~context:"editor" ~action:"move_left"
         ~key:"ctrl-shift-b" ~intent:Capture.Add_alternate
     with
     | Ok (`Updated (_, bindings, _)) ->
         bindings = [ "left"; "ctrl-b"; "ctrl-shift-b" ]
     | _ -> false);
    ("add alternate preserves super default binding",
     match
       S.edit S.empty_config ~context:"editor"
         ~action:"move_line_start" ~key:"f12"
         ~intent:Capture.Add_alternate
     with
     | Ok (`Updated (_, bindings, _)) ->
         bindings = [ "home"; "ctrl-a"; "super-left"; "f12" ]
     | _ -> false);
    ("add alternate duplicate is noop",
     S.edit S.empty_config ~context:"composer" ~action:"submit"
       ~key:"enter" ~intent:Capture.Add_alternate
     = Ok
         (`Unchanged
           "No change: `composer.submit` already uses `enter`."));
    ("replace one preserves other bindings",
     let config =
       config_with
         [ ("composer", "submit",
            [ "ctrl-enter"; "alt-shift-enter" ]) ]
     in
     match
       S.edit config ~context:"composer" ~action:"submit"
         ~key:"ctrl-shift-enter"
         ~intent:(Capture.Replace_one "ctrl-enter")
     with
     | Ok (`Updated (_, bindings, _)) ->
         bindings = [ "ctrl-shift-enter"; "alt-shift-enter" ]
     | _ -> false);
    ("replace one deduplicates replacement",
     let config =
       config_with
         [ ("composer", "submit",
            [ "ctrl-enter"; "ctrl-shift-enter" ]) ]
     in
     match
       S.edit config ~context:"composer" ~action:"submit"
         ~key:"ctrl-shift-enter"
         ~intent:(Capture.Replace_one "ctrl-enter")
     with
     | Ok (`Updated (new_config, bindings, _)) ->
         bindings = [ "ctrl-shift-enter" ]
         && S.config_get new_config "composer" "submit"
            = Some [ "ctrl-shift-enter" ]
     | _ -> false);
    ("replace one rejects stale old key",
     error_contains
       (S.edit S.empty_config ~context:"composer" ~action:"submit"
          ~key:"ctrl-enter"
          ~intent:(Capture.Replace_one "alt-enter"))
       "composer.submit"
     && error_contains
          (S.edit S.empty_config ~context:"composer"
             ~action:"submit" ~key:"ctrl-enter"
             ~intent:(Capture.Replace_one "alt-enter"))
          "alt-enter");
    ("clear removes custom binding",
     match S.replace S.empty_config "composer" "submit" "ctrl-enter" with
     | Ok config ->
         S.has_custom config "composer" "submit"
         && (match S.clear_custom config "composer" "submit" with
             | Ok cleared ->
                 S.config_get cleared "composer" "submit" = None
                 && not (S.has_custom cleared "composer" "submit")
             | Error _ -> false)
     | Error _ -> false);
    ("replacement rejects unknown action",
     error_contains
       (S.replace S.empty_config "composer" "nope" "ctrl-enter")
       "composer.nope");
    (* ---- chords (32) ---- *)
    ("conversation only reserves standalone copy quit keys",
     let path = "tui.keymap.global.hide_all_sidebars" in
     let specs =
       [ "o"; "f7"; "ctrl-/"; "ctrl-\209\129";
         "ctrl-\209\129 o"; "leader ctrl-\208\178";
         "leader ctrl-shift-c"; "ctrl-shift-d o";
         "leader super-c"; "super-c o" ]
     in
     List.for_all
       (fun spec ->
         error_contains
           (resolve_workspace
              [ ("global", "hide_all_sidebars", [ spec ]) ])
           path)
       specs
     && error_contains
          (resolve_workspace
             [ ("global", "leader",
                [ "ctrl-x"; "ctrl-\209\129";
                  "ctrl-super-\209\135" ]);
               ("global", "hide_all_sidebars", [ "leader o" ]) ])
          path
     && (match
           resolve_workspace
             [ ("global", "leader",
                [ "ctrl-x"; "ctrl-\209\129";
                  "ctrl-super-\209\135" ]) ]
         with
         | Ok resolved ->
             List.filter_map
               (fun (b : S.chord_binding) ->
                 if b.binding_action
                    = id Codex_keymap_chords_leader.Global
                        "hide_all_sidebars"
                 then Some b.prefix
                 else None)
               resolved.bindings
             = [ "ctrl-x"; "ctrl-super-\209\135" ]
         | Error _ -> false));
    ("conversation prefixes cannot replace existing shortcuts",
     error_contains
       (resolve_workspace
          [ ("global", "hide_all_sidebars", [ "f7 o" ]) ])
       "composer.undo"
     && error_contains
          (resolve_workspace
             [ ("global", "hide_all_sidebars", [ "f8 o" ]) ])
          "chat.toggle_voice"
     && (match
           resolve_workspace
             [ ("global", "hide_all_sidebars",
                [ "leader o"; "ctrl-x 9"; "f7 o" ]);
               ("composer", "undo", [ "f10" ]) ]
         with
         | Ok resolved ->
             List.for_all
               (fun spec ->
                 List.exists
                   (fun (b : S.chord_binding) -> b.spec = spec)
                   resolved.bindings)
               [ "leader o"; "leader a"; "ctrl-x 9" ]
         | Error _ -> false));
    ("rejects fixed resume picker keys inside list chords",
     List.for_all
       (fun (chord, reserved) ->
         error_contains
           (resolve [ ("list", "jump_top", [ chord ]) ]) reserved)
       [ ("ctrl-c home", "cancel");
         ("ctrl-t home", "resume_picker.toggle_transcript");
         ("ctrl-e home", "resume_picker.toggle_expansion");
         ("ctrl-o home", "resume_picker.toggle_density") ]);
    ("rejects ctrl-c inside approval chords",
     error_contains
       (resolve [ ("approval", "approve", [ "ctrl-x ctrl-c" ]) ])
       "cancel");
    ("resolves chords for actions in different contexts",
     match
       resolve
         [ ("global", "open_transcript",
            [ "ctrl-t"; "ctrl-x ctrl-t" ]);
           ("composer", "submit", [ "ctrl-x enter" ]);
           ("list", "jump_top", [ "ctrl-x home" ]) ]
     with
     | Ok resolved ->
         S.singles_of resolved
           (id Codex_keymap_chords_leader.Global "open_transcript")
         = [ "ctrl-t" ]
         && S.configured_specs resolved
              (id Codex_keymap_chords_leader.Global
                 "open_transcript")
            = Some [ "ctrl-t"; "ctrl-x ctrl-t" ]
         && S.configured_specs resolved
              (id Codex_keymap_chords_leader.Composer "submit")
            = Some [ "ctrl-x enter" ]
         && S.configured_specs resolved
              (id Codex_keymap_chords_leader.List "jump_top")
            = Some [ "ctrl-x home" ]
     | Error _ -> false);
    ("default vim jump top uses contextual gg chords",
     match resolve [] with
     | Ok resolved ->
         List.for_all
           (fun (ctx, act) ->
             let action = id ctx act in
             List.exists
               (fun (b : S.chord_binding) ->
                 b.binding_action = action && b.prefix = "g"
                 && b.completion = "g")
               resolved.bindings
             && S.primary_hint resolved action = Some "g g"
             && (let matcher, first =
                   S.matcher_advance S.matcher_new resolved ~key:"g"
                     ~now_ms:0 ~contexts:(S.set_of ctx)
                     ~is_press:true
                 in
                 first = S.Pending "g"
                 && snd
                      (S.matcher_advance matcher resolved ~key:"g"
                         ~now_ms:1 ~contexts:(S.set_of ctx)
                         ~is_press:true)
                    = S.Completed action))
           [ (Codex_keymap_chords_leader.VimNormal, "jump_top");
             (Codex_keymap_chords_leader.VimOperator,
              "motion_jump_top") ]
     | Error _ -> false);
    ("default vim jump chords yield to configured bindings",
     match
       resolve
         [ ("vim_normal", "move_line_start", [ "g g" ]);
           ("vim_operator", "motion_line_start", [ "g" ]) ]
     with
     | Ok resolved ->
         not
           (List.exists
              (fun (b : S.chord_binding) ->
                b.binding_action.act = "jump_top"
                || b.binding_action.act = "motion_jump_top")
              resolved.bindings)
         && S.configured_specs resolved
              (id Codex_keymap_chords_leader.VimOperator
                 "motion_line_start")
            = Some [ "g" ]
     | Error _ -> false);
    ("vim jump top supports single and custom chord remaps",
     match
       resolve
         [ ("vim_normal", "jump_top", [ "home" ]);
           ("vim_operator", "motion_jump_top", [ "ctrl-x g" ]) ]
     with
     | Ok resolved ->
         S.configured_specs resolved
           (id Codex_keymap_chords_leader.VimNormal "jump_top")
         = Some [ "home" ]
         && List.exists
              (fun (b : S.chord_binding) ->
                b.binding_action
                = id Codex_keymap_chords_leader.VimOperator
                    "motion_jump_top"
                && b.prefix = "ctrl-x" && b.completion = "g")
              resolved.bindings
     | Error _ -> false);
    ("composer chord inherits global fallback",
     match resolve [ ("global", "submit", [ "ctrl-x enter" ]) ] with
     | Ok resolved ->
         S.configured_specs resolved
           (id Codex_keymap_chords_leader.Composer "submit")
         = Some [ "ctrl-x enter" ]
     | Error _ -> false);
    ("allows shared prefixes with distinct completions",
     is_ok
       (resolve
          [ ("global", "open_transcript", [ "ctrl-x ctrl-t" ]);
            ("global", "copy", [ "ctrl-x ctrl-o" ]) ])
     && (let leader =
           List.init 16 (fun i -> Printf.sprintf "super-f%d" (i + 1))
         in
         let completions =
           [ ""; "shift-"; "alt-" ]
           |> List.concat_map (fun modifier ->
                  List.init 19 (fun i ->
                      Printf.sprintf "leader %sf%d" modifier (i + 1)))
           |> List.filteri (fun i _ -> i < 45)
         in
         match
           resolve_workspace
             [ ("global", "leader", leader);
               ("global", "open_transcript", completions) ]
         with
         | Ok resolved ->
             List.length
               (List.filter S.is_leader_spec resolved.bindings)
             = S.max_leader_chord_bindings
             && S.active_chord_specs resolved
                  (id Codex_keymap_chords_leader.Global
                     "focus_sidebar_tabs")
                = [ "leader t" ]
             && S.primary_hint resolved
                  (id Codex_keymap_chords_leader.Global "sidebar_up")
                = None
         | Error _ -> false));
    ("allows super modified character prefixes and leaders",
     is_ok
       (resolve
          [ ("global", "leader", [ "super-k" ]);
            ("global", "open_transcript", [ "leader super-t" ]);
            ("global", "copy", [ "super-o super-c" ]) ]));
    ("allows plain prefixes in vim and repeated chords",
     is_ok
       (resolve
          [ ("vim_normal", "move_line_start", [ "g g" ]);
            ("vim_operator", "motion_line_start", [ "g g" ]);
            ("global", "open_transcript", [ "ctrl-t ctrl-t" ]) ]));
    ("rejects plain printable prefixes outside vim",
     error_contains
       (resolve [ ("composer", "submit", [ "x enter" ]) ])
       "outside Vim"
     && error_contains
          (resolve [ ("composer", "submit", [ "x enter" ]) ])
          "ordinary text input");
    ("rejects prefixes that shadow overlapping singles",
     error_contains
       (resolve
          [ ("global", "open_transcript", [ "ctrl-k ctrl-t" ]) ])
       "editor.kill_line_end"
     && error_contains
          (resolve
             [ ("global", "open_transcript", [ "ctrl-k ctrl-t" ]) ])
          "ctrl-k ctrl-t");
    ("permits same chord in non-overlapping contexts",
     is_ok
       (resolve
          [ ("editor", "move_line_start", [ "ctrl-x home" ]);
            ("list", "jump_top", [ "ctrl-x home" ]) ]));
    ("rejects duplicate chords in overlapping contexts",
     error_contains
       (resolve
          [ ("global", "open_transcript", [ "ctrl-x ctrl-t" ]);
            ("composer", "submit", [ "ctrl-x ctrl-t" ]) ])
       "global.open_transcript"
     && error_contains
          (resolve
             [ ("global", "open_transcript", [ "ctrl-x ctrl-t" ]);
               ("composer", "submit", [ "ctrl-x ctrl-t" ]) ])
          "composer.submit");
    ("rejects duplicate chat and list chords for request input",
     error_contains
       (resolve
          [ ("chat", "interrupt_turn", [ "ctrl-x home" ]);
            ("list", "jump_top", [ "ctrl-x home" ]) ])
       "chat.interrupt_turn"
     && error_contains
          (resolve
             [ ("chat", "interrupt_turn", [ "ctrl-x home" ]);
               ("list", "jump_top", [ "ctrl-x home" ]) ])
          "list.jump_top");
    ("normalizes ctrl-slash terminal aliases",
     error_contains
       (resolve
          [ ("global", "open_transcript", [ "ctrl-7 ctrl-t" ]) ])
       "global.toggle_side_conversation");
    ("rejects alias equivalent duplicate chords",
     error_contains
       (resolve
          [ ("global", "open_transcript", [ "ctrl-x ctrl-/" ]);
            ("global", "copy", [ "ctrl-x ctrl-7" ]);
            ("global", "toggle_side_conversation", []) ])
       "global.open_transcript"
     && error_contains
          (resolve
             [ ("global", "open_transcript", [ "ctrl-x ctrl-/" ]);
               ("global", "copy", [ "ctrl-x ctrl-7" ]);
               ("global", "toggle_side_conversation", []) ])
          "global.copy");
    ("rejects plain escape inside a chord",
     error_contains
       (resolve [ ("list", "cancel", [ "ctrl-x esc" ]) ])
       "reserved for cancelling");
    ("rejects reserved interrupt keys inside main chord",
     error_contains
       (resolve
          [ ("global", "open_transcript", [ "ctrl-x ctrl-c" ]) ])
       "fixed.interrupt_or_quit");
    ("rejects unix suspend key in any chord stroke",
     List.for_all
       (fun chord ->
         error_contains
           (resolve [ ("list", "jump_top", [ chord ]) ])
           "suspending")
       [ "ctrl-z ctrl-t"; "ctrl-x ctrl-z" ]);
    ("windows altgr arm blocked skip counted",
     Census.skipped_platform_blocked = 1
     && is_ok (resolve [ ("composer", "submit", [ "ctrl-alt-x enter" ]) ])
     && error_contains
          (S.resolve ~windows:true
             (config_with
                [ ("composer", "submit", [ "ctrl-alt-x enter" ]) ]))
          "AltGr");
    ("dispatch tokens unique and cover action inventory",
     let tokens =
       List.map
         (fun (_, ctx, act) -> S.dispatch_token (id ctx act))
         Codex_keymap_chords_leader.all_actions
     in
     List.for_all (fun t -> t <> None) tokens
     && List.length (Capture.dedup_bindings (List.filter_map Fun.id tokens))
        = List.length tokens);
    ("physical dispatch tokens do not clear pending chords",
     match
       resolve [ ("global", "open_transcript", [ "ctrl-x ctrl-t" ]) ]
     with
     | Ok resolved ->
         let contexts =
           S.set_of Codex_keymap_chords_leader.Global
         in
         let matcher, first =
           S.matcher_advance S.matcher_new resolved ~key:"ctrl-x"
             ~now_ms:0 ~contexts ~is_press:true
         in
         let token =
           Option.value
             (S.dispatch_token
                (id Codex_keymap_chords_leader.Global
                   "open_transcript"))
             ~default:""
         in
         let matcher, ignored =
           S.matcher_advance matcher resolved ~key:token ~now_ms:1
             ~contexts ~is_press:true
         in
         first = S.Pending "ctrl-x" && ignored = S.Ignored
         && S.matcher_is_pending matcher
         && snd
              (S.matcher_advance matcher resolved ~key:"ctrl-t"
                 ~now_ms:2 ~contexts ~is_press:true)
            = S.Completed
                (id Codex_keymap_chords_leader.Global
                   "open_transcript")
     | Error _ -> false);
    ("matching chords dispatch active context action",
     match
       resolve
         [ ("global", "open_transcript", [ "ctrl-t ctrl-t" ]);
           ("editor", "move_line_start", [ "ctrl-x home" ]);
           ("list", "jump_top", [ "ctrl-x home" ]) ]
     with
     | Ok resolved ->
         List.for_all
           (fun (ctx, prefix, completion, target) ->
             let contexts = S.set_of ctx in
             let matcher, first =
               S.matcher_advance S.matcher_new resolved ~key:prefix
                 ~now_ms:0 ~contexts ~is_press:true
             in
             first = S.Pending prefix
             && snd
                  (S.matcher_advance matcher resolved
                     ~key:completion ~now_ms:1 ~contexts
                     ~is_press:true)
                = S.Completed target)
           [ (Codex_keymap_chords_leader.Global, "ctrl-t", "ctrl-t",
              id Codex_keymap_chords_leader.Global
                "open_transcript");
             (Codex_keymap_chords_leader.Editor, "ctrl-x", "home",
              id Codex_keymap_chords_leader.Editor
                "move_line_start");
             (Codex_keymap_chords_leader.List, "ctrl-x", "home",
              id Codex_keymap_chords_leader.List "jump_top") ]
     | Error _ -> false);
    ("matcher cancels on escape context change and timeout",
     match resolve [ ("list", "jump_top", [ "ctrl-x ctrl-t" ]) ] with
     | Ok resolved ->
         let list = S.set_of Codex_keymap_chords_leader.List in
         let pager = S.set_of Codex_keymap_chords_leader.Pager in
         let advance matcher key now contexts =
           S.matcher_advance matcher resolved ~key ~now_ms:now
             ~contexts ~is_press:true
         in
         let matcher, first =
           advance S.matcher_new "ctrl-x" 0 list
         in
         let matcher, cancelled = advance matcher "esc" 1 list in
         let matcher, _ = advance matcher "ctrl-x" 2 list in
         let matcher, expired =
           S.matcher_expire matcher ~now_ms:3 ~contexts:pager
         in
         let matcher, _ = advance matcher "ctrl-x" 4 list in
         let _matcher, timed_out =
           advance matcher "ctrl-t" (4 + S.key_chord_timeout_ms) list
         in
         first = S.Pending "ctrl-x" && cancelled = S.Cancelled
         && expired = Some list && timed_out = S.Pass_through
     | Error _ -> false);
    ("context transition discards prefix before next stroke",
     match
       resolve
         [ ("list", "jump_top", [ "ctrl-x home" ]);
           ("pager", "jump_top", [ "ctrl-x home" ]) ]
     with
     | Ok resolved ->
         let matcher, first =
           S.matcher_advance S.matcher_new resolved ~key:"ctrl-x"
             ~now_ms:0
             ~contexts:(S.set_of Codex_keymap_chords_leader.List)
             ~is_press:true
         in
         let matcher, result =
           S.matcher_advance matcher resolved ~key:"home" ~now_ms:1
             ~contexts:(S.set_of Codex_keymap_chords_leader.Pager)
             ~is_press:true
         in
         first = S.Pending "ctrl-x"
         && result = S.Pass_through
         && not (S.matcher_is_pending matcher)
     | Error _ -> false);
    ("activity context preserves list chords and focus toggle",
     match
       resolve
         [ ("global", "copy", [ "ctrl-x c" ]);
           ("global", "focus_activity", [ "f12 t" ]);
           ("list", "jump_top", [ "ctrl-x c" ]) ]
     with
     | Ok resolved ->
         let completes contexts prefix completion target =
           let matcher, _ =
             S.matcher_advance S.matcher_new resolved ~key:prefix
               ~now_ms:0 ~contexts ~is_press:true
           in
           snd
             (S.matcher_advance matcher resolved ~key:completion
                ~now_ms:1 ~contexts ~is_press:true)
           = S.Completed target
         in
         completes
           (S.set_of Codex_keymap_chords_leader.Global)
           "ctrl-x" "c"
           (id Codex_keymap_chords_leader.Global "copy")
         && completes S.activity_set "ctrl-x" "c"
              (id Codex_keymap_chords_leader.List "jump_top")
         && completes S.activity_set "f12" "t"
              (id Codex_keymap_chords_leader.Global
                 "focus_activity")
         && (let matcher, _ =
               S.matcher_advance S.matcher_new resolved
                 ~key:"ctrl-x" ~now_ms:0 ~contexts:S.activity_set
                 ~is_press:true
             in
             match matcher.pending with
             | Some pending ->
                 (match S.pending_actions resolved pending with
                  | first :: _ ->
                      first
                      = id Codex_keymap_chords_leader.List "jump_top"
                  | [] -> false)
             | None -> false)
         && (let combined =
               S.set_with
                 (S.set_of Codex_keymap_chords_leader.List)
                 Codex_keymap_chords_leader.Global
             in
             let matcher, _ =
               S.matcher_advance S.matcher_new resolved ~key:"f12"
                 ~now_ms:0 ~contexts:combined ~is_press:true
             in
             let matcher, expired =
               S.matcher_expire matcher ~now_ms:1
                 ~contexts:S.activity_set
             in
             expired = Some combined
             && not (S.matcher_is_pending matcher))
     | Error _ -> false);
    ("warning context keeps local chords ahead of copy",
     match
       resolve
         [ ("global", "copy", [ "ctrl-x c" ]);
           ("global", "open_agents", [ "ctrl-x a" ]);
           ("list", "jump_bottom", [ "ctrl-x c" ]) ]
     with
     | Ok resolved ->
         let matcher, _ =
           S.matcher_advance S.matcher_new resolved ~key:"ctrl-x"
             ~now_ms:0 ~contexts:S.warnings_set ~is_press:true
         in
         (match matcher.pending with
          | Some pending ->
              S.pending_actions resolved pending
              = [ id Codex_keymap_chords_leader.List "jump_bottom" ]
          | None -> false)
         && snd
              (S.matcher_advance matcher resolved ~key:"c"
                 ~now_ms:1 ~contexts:S.warnings_set ~is_press:true)
            = S.Completed
                (id Codex_keymap_chords_leader.List "jump_bottom")
     | Error _ -> false);
    ("cloud picker preserves undo hidden in edit only popups",
     let picker =
       id Codex_keymap_chords_leader.Global
         "choose_cloud_environment"
     in
     let undo = id Codex_keymap_chords_leader.Composer "undo" in
     let editor =
       S.set_with
         (S.set_of Codex_keymap_chords_leader.Editor)
         Codex_keymap_chords_leader.Composer
     in
     S.contains_action (S.with_cloud_environment editor) undo
     && not (S.contains_action S.composer_edit_only_set picker));
    ("composer undo defaults yield without shadowing vim redo",
     match
       resolve
         [ ("global", "leader", [ "f7" ]);
           ("composer", "history_search_previous", [ "alt-h" ]);
           ("composer", "redo", [ "ctrl-r f6" ]) ]
     with
     | Ok resolved ->
         not
           (List.mem "f7"
              (S.singles_of resolved
                 (id Codex_keymap_chords_leader.Composer "undo")))
         && List.mem "ctrl-r"
              (S.singles_of resolved
                 (id Codex_keymap_chords_leader.VimNormal "redo"))
     | Error _ -> false) ]
