(* codex keymap conflict fixed parse checks: body transcription.
   Upstream: keymap conflict, fixed-shortcut and key-spec parsing tests
   at 52baeae (37 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: inputs, keys, widths,
   snapshot names and asserted text/styles follow
   upstream; executable semantic pins for the
   pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty
   shapes registered only, no replacement. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/keymap.rs ---- *)

(* src/keymap.rs:4306 *)
let invalid_global_copy_binding_reports_global_path () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.copy = Some(one(\"meta-o\"));";
      Check "let err = RuntimeKeymap::from_config(&keymap).expect_err(\"expecte \
            d parse error\");";
      Check "assert!(err.contains(\"tui.keymap.global.copy\"));" ]

(* src/keymap.rs:4315 *)
let rejects_conflicting_editor_bindings () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.editor.move_left = Some(one(\"ctrl-h\"));";
      Act "keymap.editor.move_right = Some(one(\"ctrl-h\"));";
      Check "expect_conflict(&keymap, \"move_left\", \"move_right\");" ]

(* src/keymap.rs:4324 *)
let rejects_conflicting_pager_bindings () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.pager.scroll_up = Some(one(\"ctrl-u\"));";
      Act "keymap.pager.scroll_down = Some(one(\"ctrl-u\"));";
      Check "expect_conflict(&keymap, \"scroll_up\", \"scroll_down\");" ]

(* src/keymap.rs:4333 *)
let rejects_conflicting_list_bindings () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.list.move_up = Some(one(\"up\"));";
      Act "keymap.list.move_down = Some(one(\"up\"));";
      Check "expect_conflict(&keymap, \"move_up\", \"move_down\");";
      Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.list.move_left = Some(one(\"left\"));";
      Act "keymap.list.move_right = Some(one(\"left\"));";
      Check "expect_conflict(&keymap, \"move_left\", \"move_right\");" ]

(* src/keymap.rs:4348 *)
let rejects_conflicting_list_page_and_jump_bindings () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.list.page_up = Some(one(\"home\"));";
      Act "keymap.list.jump_top = Some(one(\"home\"));";
      Check "expect_conflict(&keymap, \"page_up\", \"jump_top\");" ]

(* src/keymap.rs:4357 *)
let rejects_conflicting_approval_bindings () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.approval.approve = Some(one(\"y\"));";
      Act "keymap.approval.decline = Some(one(\"y\"));";
      Check "expect_conflict(&keymap, \"approve\", \"decline\");" ]

(* src/keymap.rs:4366 *)
let rejects_conflicting_approval_deny_binding () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.approval.approve = Some(one(\"y\"));";
      Act "keymap.approval.deny = Some(one(\"y\"));";
      Check "expect_conflict(&keymap, \"approve\", \"deny\");" ]

(* src/keymap.rs:4375 *)
let rejects_conflicting_approval_overlay_accept_binding () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.list.accept = Some(one(\"y\"));";
      Check "expect_conflict(&keymap, \"list.accept\", \"approval.approve\");" ]

(* src/keymap.rs:4383 *)
let rejects_conflicting_approval_overlay_cancel_binding () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.list.cancel = Some(one(\"c\"));";
      Check "expect_conflict(&keymap, \"list.cancel\", \"approval.cancel\");" ]

(* src/keymap.rs:4391 *)
let reassignable_fixed_shortcuts_conflict_until_original_action_is_unbound () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.copy = Some(one(\"alt-.\"));";
      Check "expect_conflict(&keymap, \"copy\", \"chat.increase_reasoning_effor \
            t\");";
      Act "keymap.chat.increase_reasoning_effort = Some(KeybindingsSpec::Many \
            (vec![]));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"remappe \
            d key should be free\");";
      Check "assert_eq!(runtime.app.copy, vec![key_hint::alt(KeyCode::Char('.') \
            )]);" ]

(* src/keymap.rs:4403 *)
let kill_whole_line_can_be_assigned_without_default_binding () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.editor.kill_whole_line = Some(one(\"ctrl-shift-u\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"runtime \
             keymap\");";
      Check "assert_eq!( runtime.editor.kill_whole_line, vec![KeyBinding::new(  \
            KeyCode::Char('u'), KeyModifiers::CONTROL | KeyModifiers::SHIFT, ) \
            ] );" ]

(* src/keymap.rs:4419 *)
let kill_whole_line_conflicts_until_kill_line_start_is_unbound () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.editor.kill_whole_line = Some(one(\"ctrl-u\"));";
      Check "expect_conflict(&keymap, \"kill_line_start\", \"kill_whole_line\") \
            ;";
      Act "keymap.editor.kill_line_start = Some(KeybindingsSpec::Many(vec![]) \
            );";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"remappe \
            d key should be free\");";
      Check "assert_eq!( runtime.editor.kill_whole_line, vec![key_hint::ctrl(Ke \
            yCode::Char('u'))] );" ]

(* src/keymap.rs:4434 *)
let toggle_fast_mode_can_be_assigned_without_default_binding () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.toggle_fast_mode = Some(one(\"ctrl-shift-f\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"runtime \
             keymap\");";
      Check "assert_eq!( runtime.app.toggle_fast_mode, vec![KeyBinding::new( Ke \
            yCode::Char('f'), KeyModifiers::CONTROL | KeyModifiers::SHIFT, )]  \
            );" ]

(* src/keymap.rs:4450 *)
let toggle_fast_mode_conflicts_with_existing_main_surface_bindings () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.toggle_fast_mode = Some(one(\"ctrl-l\"));";
      Check "expect_conflict(&keymap, \"clear_terminal\", \"toggle_fast_mode\") \
            ;" ]

(* src/keymap.rs:4458 *)
let agents_overview_can_be_remapped_and_rejects_conflicts () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.open_agents = Some(one(\"f12\"));";
      Act "keymap.agents.search = Some(one(\"f6\"));";
      Act "keymap.agents.new_task = Some(one(\"f7\"));";
      Act "keymap.agents.resume = Some(one(\"f5\"));";
      Act "keymap.agents.rename = Some(one(\"f9\"));";
      Act "keymap.agents.stop = Some(one(\"f10\"));";
      Act "keymap.agents.toggle_grouping = Some(one(\"f8\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"runtime \
             keymap\");";
      Setup "let runtime = (*runtime).clone();";
      Check "assert_eq!( ( runtime.app.open_agents, runtime.agents.search, runt \
            ime.agents.new_task, runtime.agents.resume, runtime.agents.rename, \
             runt...";
      Act "keymap.agents.resume = Some(one(\"f6\"));";
      Check "expect_conflict(&keymap, \"resume\", \"search\");";
      Act "keymap.agents.resume = Some(one(\"f5\"));";
      Act "keymap.agents.toggle_grouping = Some(one(\"right\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"runtime \
             keymap\");";
      Check "assert!( runtime .list .move_right .contains(&key_hint::plain(KeyC \
            ode::Right)) );";
      Act "keymap.agents.toggle_grouping = Some(one(\"f8\"));";
      Act "keymap.agents.stop = Some(one(\"f9\"));";
      Check "expect_conflict(&keymap, \"rename\", \"stop\");";
      Act "keymap.agents.stop = Some(one(\"f10\"));";
      Act "keymap.global.open_agents = Some(one(\"ctrl-t\"));";
      Check "expect_conflict(&keymap, \"open_agents\", \"open_transcript\");";
      Act "keymap.global.open_agents = Some(one(\"f12\"));";
      Act "keymap.agents.stop = Some(one(\"ctrl-c\"));";
      Check "expect_conflict(&keymap, \"stop\", \"fixed.interrupt_or_quit\");";
      Check "#[cfg(unix)] { keymap.agents.stop = Some(one(\"ctrl-z\")); assert! \
            ( RuntimeKeymap::from_config(&keymap) .unwrap_err() .contains(\"su \
            spend\") ...";
      Act "keymap.agents.search = Some(one(\"right\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"dashboa \
            rd shortcuts take priority\");";
      Check "assert_eq!(runtime.agents.search, vec![key_hint::plain(KeyCode::Ri \
            ght)]);";
      Check "assert_eq!( runtime.list.move_right, RuntimeKeymap::defaults().lis \
            t.move_right );";
      Act "keymap.agents.search = None;";
      Act "keymap.agents.rename = None;";
      Act "keymap.list.move_right = Some(one(\"ctrl-r\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"list sh \
            ortcut remains usable\");";
      Check "assert_eq!( runtime.agents.rename, vec![key_hint::plain(KeyCode::C \
            har('r'))] );";
      Act "keymap.agents.search = Some(one(\"s\"));";
      Check "assert!(RuntimeKeymap::from_config(&keymap).is_ok());";
      Act "keymap.agents.search = None;";
      Act "keymap.agents.stop = Some(one(\"backspace\"));";
      Check "assert!( RuntimeKeymap::from_config(&keymap) .expect_err(\"backspa \
            ce is reserved for task input\") .contains(\"backspace\") );";
      Check "#[cfg(windows)] { keymap.agents.stop = Some(one(\"ctrl-alt-@\"));  \
            assert!(RuntimeKeymap::from_config(&keymap).is_err()); keymap.agen \
            ts.stop...";
      Check "assert!( RuntimeKeymap::from_config(&keymap) .expect_err(\"backspa \
            ce is reserved for task input\") .contains(\"backspace\") );";
      Check "for binding in [\"alt-backspace\", \"ctrl-backspace\"] { keymap.ag \
            ents.stop = Some(one(binding)); assert!(RuntimeKeymap::from_config \
            (&keymap)..." ]

(* src/keymap.rs:4590 *)
let grouping_yields_to_a_workspace_chord_only_when_active () =
  scenario
    [ Setup "let keymap = toml::from_str(\"[global]\\nopen_external_editor = [] \
            \\nfocus_main_composer = 'ctrl-g c'\") .unwrap();";
      Setup "let workspace = RuntimeKeymap::for_session(&keymap, /*workspace*/  \
            true).unwrap();";
      Check "assert!(workspace.agents.toggle_grouping.is_empty());";
      Setup "let classic = RuntimeKeymap::for_session(&keymap, /*workspace*/ fa \
            lse).unwrap();";
      Check "assert_eq!( classic.agents.toggle_grouping, RuntimeKeymap::default \
            s().agents.toggle_grouping );" ]

(* src/keymap.rs:4605 *)
let agents_resume_default_yields_to_existing_custom_shortcuts () =
  scenario
    [ Check "for binding in [\"o\", \"o f6\"] { let mut keymap = TuiKeymap::def \
            ault(); keymap.agents.search = Some(one(binding)); let runtime = R \
            untimeKey..." ]

(* src/keymap.rs:4619 *)
let toggle_side_conversation_can_be_remapped_and_rejects_conflicts () =
  scenario
    [ Check "for (pane, section, action) in [ (\"hide_pane\", \"pager\", \"page \
            _up\"), (\"hide_pane\", \"list\", \"move_down\"), (\"focus_main_co \
            mposer\", \"pager\", ...";
      Check "#[cfg(unix)] for action in [ \"hide_pane\", \"focus_main_composer \
            \", \"focus_sidebar_content\", \"focus_pane_left\", \"focus_pane_r \
            ight\", \"toggle_...";
      Act "keymap.global.toggle_side_conversation = Some(one(\"f12\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"runtime \
             keymap\");";
      Check "assert_eq!( runtime.app.toggle_side_conversation, vec![key_hint::p \
            lain(KeyCode::F(12))] );";
      Act "keymap.global.toggle_side_conversation = Some(one(\"ctrl-l\"));";
      Check "expect_conflict(&keymap, \"clear_terminal\", \"toggle_side_convers \
            ation\");" ]

(* src/keymap.rs:4670 *)
let toggle_side_conversation_default_yields_to_existing_configured_bindings () =
  scenario
    [ Check "for binding in [\"ctrl-/\", \"ctrl-7\"] { let mut keymap = TuiKeym \
            ap::default(); keymap.global.open_transcript = Some(one(binding)); \
             let runt...";
      Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.open_transcript = Some(one(\"leader left\"));";
      Act "keymap.global.focus_pane_right = Some(one(\"f12 b\"));";
      Act "keymap.global.toggle_pane_zoom = Some(one(\"f12 z\"));";
      Setup "let runtime = RuntimeKeymap::for_session(&keymap, /*workspace*/ tr \
            ue).unwrap();";
      Check "for (action, expected) in [ (\"focus_pane_left\", \"leader h\"), ( \
            \"focus_pane_right\", \"f12 b\"), (\"toggle_pane_zoom\", \"f12 z\" \
            ), ] { let instal...";
      Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.open_transcript = Some(one(\"ctrl-/\"));";
      Act "keymap.global.copy = Some(one(\"ctrl-7\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"distinc \
            t legacy bindings remain valid\");";
      Check "assert!(runtime.app.toggle_side_conversation.is_empty());" ]

(* src/keymap.rs:4715 *)
let pane_binding_only_shadows_side_toggle_in_workspace_sessions () =
  scenario
    [ Check "for action in [\"focus_pane_right\", \"focus_sidebar_tabs\"] { let \
             keymap = toml::from_str(&format!(\"[global]\\n{action} = 'ctrl-/' \
            \")).unwrap(..." ]

(* src/keymap.rs:4729 *)
let explicit_side_toggle_rejects_legacy_ctrl_slash_alias_conflicts () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.open_transcript = Some(one(\"ctrl-7\"));";
      Act "keymap.global.toggle_side_conversation = Some(one(\"ctrl-/\"));";
      Check "expect_conflict(&keymap, \"open_transcript\", \"toggle_side_conver \
            sation\");" ]

(* src/keymap.rs:4738 *)
let rejects_main_bindings_that_collide_with_remaining_fixed_shortcuts () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.composer.submit = Some(one(\"ctrl-v\"));";
      Check "expect_conflict(&keymap, \"composer.submit\", \"fixed.paste_image \
            \");" ]

(* src/keymap.rs:4746 *)
let interrupt_turn_allows_backtrack_escape_and_can_be_remapped_or_unbound () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"default \
             keymap should parse\");";
      Check "assert_eq!( runtime.chat.interrupt_turn, vec![key_hint::plain(KeyC \
            ode::Esc)] );";
      Act "keymap.chat.interrupt_turn = Some(one(\"f12\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"remappe \
            d keymap should parse\");";
      Check "assert_eq!( runtime.chat.interrupt_turn, vec![key_hint::plain(KeyC \
            ode::F(12))] );";
      Act "keymap.chat.interrupt_turn = Some(KeybindingsSpec::Many(vec![]));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"unbound \
             keymap should parse\");";
      Check "assert!(runtime.chat.interrupt_turn.is_empty());" ]

(* src/keymap.rs:4767 *)
let interrupt_turn_rejects_other_fixed_shortcuts () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.chat.interrupt_turn = Some(one(\"ctrl-v\"));";
      Check "expect_conflict(&keymap, \"chat.interrupt_turn\", \"fixed.paste_im \
            age\");" ]

(* src/keymap.rs:4775 *)
let interrupt_turn_rejects_request_user_input_question_navigation_bindings () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.chat.interrupt_turn = Some(one(\"f12\"));";
      Act "keymap.list.move_right = Some(one(\"f12\"));";
      Check "expect_conflict(&keymap, \"chat.interrupt_turn\", \"list.move_righ \
            t\");" ]

(* src/keymap.rs:4784 *)
let interrupt_turn_rejects_question_back_and_skip_bindings () =
  scenario
    [ Check "for (key, action) in [ (\"alt-down\", \"chat.prompt_stack_back\"), \
             (\"ctrl-]\", \"chat.skip_question\"), (\"ctrl-5\", \"chat.skip_qu \
            estion\"), (\"ctrl..." ]

(* src/keymap.rs:4806 *)
let rejects_pager_bindings_that_collide_with_transcript_backtrack_keys () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.pager.close = Some(one(\"left\"));";
      Check "expect_conflict(&keymap, \"close\", \"fixed.transcript_edit_previo \
            us\");" ]

(* src/keymap.rs:4814 *)
let parses_function_keys_and_rejects_out_of_range_function_keys () =
  scenario
    [ Check "assert_eq!( parse_keybinding(\"f1\").map(|binding| binding.parts() \
            ), Some((KeyCode::F(1), KeyModifiers::NONE)) );";
      Check "assert_eq!( parse_keybinding(\"f24\").map(|binding| binding.parts( \
            )), Some((KeyCode::F(24), KeyModifiers::NONE)) );";
      Check "assert_eq!(parse_keybinding(\"f25\"), None);" ]

(* src/keymap.rs:4827 *)
let parses_all_named_non_character_keys () =
  scenario
    [ Setup "let cases = [ (\"tab\", KeyCode::Tab), (\"backspace\", KeyCode::Ba \
            ckspace), (\"esc\", KeyCode::Esc), (\"delete\", KeyCode::Delete),  \
            (\"up\", KeyCod...";
      Check "for (spec, expected_key) in cases { assert_eq!( parse_keybinding(s \
            pec).map(|binding| binding.parts()), Some((expected_key, KeyModifi \
            ers::..." ]

(* src/keymap.rs:4855 *)
let rejects_modifier_only_and_nonnumeric_function_key_specs () =
  scenario
    [ Check "assert_eq!(parse_keybinding(\"ctrl\"), None);";
      Check "assert_eq!(parse_keybinding(\"ff\"), None);" ]

(* src/keymap.rs:4861 *)
let parses_minus_alias_and_legacy_literal_minus () =
  scenario
    [ Check "assert_eq!( parse_keybinding(\"alt-minus\").map(|binding| binding. \
            parts()), Some((KeyCode::Char('-'), KeyModifiers::ALT)) );";
      Check "assert_eq!( parse_keybinding(\"alt--\").map(|binding| binding.part \
            s()), Some((KeyCode::Char('-'), KeyModifiers::ALT)) );";
      Check "assert_eq!( parse_keybinding(\"-\").map(|binding| binding.parts()) \
            , Some((KeyCode::Char('-'), KeyModifiers::NONE)) );" ]

(* src/keymap.rs:4877 *)
let explicit_empty_array_unbinds_action () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.composer.toggle_shortcuts = Some(KeybindingsSpec::Many(vec! \
            []));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert!(runtime.composer.toggle_shortcuts.is_empty());";
      Act "keymap.global.hide_pane = Some(KeybindingsSpec::Many(vec![]));";
      Act "keymap.global.hide_all_sidebars = Some(KeybindingsSpec::Many(vec![ \
            ]));";
      Act "keymap.global.focus_sidebar_content = Some(KeybindingsSpec::Many(v \
            ec![]));";
      Act "keymap.global.focus_pane_right = Some(KeybindingsSpec::Many(vec![] \
            ));";
      Setup "let runtime = RuntimeKeymap::for_session(&keymap, /*workspace*/ tr \
            ue).unwrap();";
      Check "for action in [ \"hide_pane\", \"hide_all_sidebars\", \"focus_side \
            bar_content\", \"focus_pane_right\", ] { assert!( runtime .primary \
            _hint(KeymapC..." ]

(* src/keymap.rs:4902 *)
let raw_output_toggle_defaults_to_alt_r () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Check "assert_eq!( runtime.app.toggle_raw_output, vec![key_hint::alt(KeyC \
            ode::Char('r'))] );" ]

(* src/keymap.rs:4911 *)
let raw_output_toggle_can_be_remapped () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.toggle_raw_output = Some(one(\"f12\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!( runtime.app.toggle_raw_output, vec![key_hint::plain(Ke \
            yCode::F(12))] );" ]

(* src/keymap.rs:4924 *)
let default_editor_insert_newline_includes_current_aliases () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Check "assert_eq!( runtime.editor.insert_newline, vec![ key_hint::ctrl(Ke \
            yCode::Char('j')), key_hint::ctrl(KeyCode::Char('m')), key_hint::p \
            lain(..." ]

(* src/keymap.rs:4939 *)
let primary_binding_returns_first_or_none () =
  scenario
    [ Setup "let bindings = vec![ key_hint::ctrl(KeyCode::Char('a')), key_hint: \
            :shift(KeyCode::Char('b')), ];";
      Check "assert_eq!( primary_binding(&bindings), Some(key_hint::ctrl(KeyCod \
            e::Char('a'))) );";
      Check "assert_eq!(primary_binding(&[]), None);" ]

(* src/keymap.rs:4952 *)
let defaults_pass_conflict_validation () =
  scenario
    [ Act "RuntimeKeymap::defaults() .validate_conflicts() .expect(\"default  \
            keymap should be conflict free\");";
      Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.leader = Some(one(\"ctrl-r\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap) .expect(\"an unu \
            sed leader must preserve single-key shortcuts\");";
      Setup "let runtime = (*runtime).clone();";
      Check "assert_eq!( ( runtime.composer.history_search_previous, runtime.ch \
            at.open_presets, runtime.app.select_transcript ), ( vec![key_hint: \
            :ctrl...";
      Setup "let defaults = RuntimeKeymap::defaults();";
      Check "for leader in [\"page-up\", \"page-down\"] { keymap.global.leader  \
            = Some(one(leader)); let runtime = RuntimeKeymap::from_config(&key \
            map) .exp..." ]

let all_scenarios =
  [ invalid_global_copy_binding_reports_global_path ();
    rejects_conflicting_editor_bindings ();
    rejects_conflicting_pager_bindings ();
    rejects_conflicting_list_bindings ();
    rejects_conflicting_list_page_and_jump_bindings ();
    rejects_conflicting_approval_bindings ();
    rejects_conflicting_approval_deny_binding ();
    rejects_conflicting_approval_overlay_accept_binding ();
    rejects_conflicting_approval_overlay_cancel_binding ();
    reassignable_fixed_shortcuts_conflict_until_original_action_is_unbound ();
    kill_whole_line_can_be_assigned_without_default_binding ();
    kill_whole_line_conflicts_until_kill_line_start_is_unbound ();
    toggle_fast_mode_can_be_assigned_without_default_binding ();
    toggle_fast_mode_conflicts_with_existing_main_surface_bindings ();
    agents_overview_can_be_remapped_and_rejects_conflicts ();
    grouping_yields_to_a_workspace_chord_only_when_active ();
    agents_resume_default_yields_to_existing_custom_shortcuts ();
    toggle_side_conversation_can_be_remapped_and_rejects_conflicts ();
    toggle_side_conversation_default_yields_to_existing_configured_bindings ();
    pane_binding_only_shadows_side_toggle_in_workspace_sessions ();
    explicit_side_toggle_rejects_legacy_ctrl_slash_alias_conflicts ();
    rejects_main_bindings_that_collide_with_remaining_fixed_shortcuts ();
    interrupt_turn_allows_backtrack_escape_and_can_be_remapped_or_unbound ();
    interrupt_turn_rejects_other_fixed_shortcuts ();
    interrupt_turn_rejects_request_user_input_question_navigation_bindings ();
    interrupt_turn_rejects_question_back_and_skip_bindings ();
    rejects_pager_bindings_that_collide_with_transcript_backtrack_keys ();
    parses_function_keys_and_rejects_out_of_range_function_keys ();
    parses_all_named_non_character_keys ();
    rejects_modifier_only_and_nonnumeric_function_key_specs ();
    parses_minus_alias_and_legacy_literal_minus ();
    explicit_empty_array_unbinds_action ();
    raw_output_toggle_defaults_to_alt_r ();
    raw_output_toggle_can_be_remapped ();
    default_editor_insert_newline_includes_current_aliases ();
    primary_binding_returns_first_or_none ();
    defaults_pass_conflict_validation () ]

(* ---- executable semantic pins ---- *)
(* Key-spec parsing edges: function-key range, every
   named non-character key, modifier-only and
   non-numeric f-specs rejected, minus alias and legacy
   literal minus, ctrl-z reserved. *)
let keymap_conflict_fixed_parse_pin =
  let module K = Codex_keymap in
  let ok spec key =
    K.parse_spec spec = Ok { K.modifiers = "plain"; key }
  in
  ok "f1" "F1" && ok "f24" "F24"
  && Result.is_error (K.parse_spec "f25")
  && Result.is_error (K.parse_spec "f0")
  && List.for_all
       (fun (spec, key) -> ok spec key)
       [ ("tab", "Tab"); ("backspace", "Backspace");
         ("esc", "Esc"); ("delete", "Delete"); ("up", "Up");
         ("down", "Down"); ("left", "Left"); ("right", "Right");
         ("home", "Home"); ("end", "End");
         ("page-up", "PageUp"); ("page-down", "PageDown");
         ("space", " "); ("minus", "-"); ("enter", "Enter") ]
  && Result.is_error (K.parse_spec "ctrl")
  && Result.is_error (K.parse_spec "ff")
  && K.parse_spec "alt-minus" = Ok { K.modifiers = "alt"; key = "-" }
  && K.parse_spec "alt--" = Ok { K.modifiers = "alt"; key = "-" }
  && ok "-" "-"
  && K.parse_spec "ctrl-z" = Error K.reserved_ctrl_z
  && K.is_bound "chat" "interrupt_turn" "plain" "Esc"
