(* codex keymap shadowing pruning checks: body transcription.
   Upstream: keymap shadowing, defaults and legacy-binding pruning tests
   at 52baeae (47 declarations), as ordered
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

(* src/keymap.rs:3523 *)
let expect_conflict () =
  scenario
    [ Check "let err = RuntimeKeymap::from_config(keymap).expect_err(\"expected \
             conflict\");";
      Check "assert!(err.contains(first));";
      Check "assert!(err.contains(second));" ]

(* src/keymap.rs:3530 *)
let mutating_a_fixture_preserves_shared_defaults () =
  scenario
    [ Setup "let defaults = RuntimeKeymap::defaults();";
      Setup "let mut fixture = defaults.clone();";
      Check "assert!(Arc::ptr_eq(&defaults.0, &fixture.0));";
      Act "fixture.composer.submit.clear();";
      Check "assert!(fixture.composer.submit.is_empty());";
      Check "assert!(!defaults.composer.submit.is_empty());";
      Check "assert!(Arc::ptr_eq(&defaults.0, &RuntimeKeymap::defaults().0));" ]

(* src/keymap.rs:3543 *)
let parses_canonical_binding () =
  scenario
    [ Setup "let binding = parse_keybinding(\"ctrl-alt-shift-super-a\").expect( \
            \"binding should parse\");";
      Check "assert_eq!(binding.parts().0, KeyCode::Char('a'));";
      Check "assert_eq!( binding.parts().1, KeyModifiers::CONTROL | KeyModifier \
            s::ALT | KeyModifiers::SHIFT | KeyModifiers::SUPER );" ]

(* src/keymap.rs:3553 *)
let rejects_shadowing_composer_binding_in_app_scope () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.open_transcript = Some(one(\"ctrl-t\"));";
      Act "keymap.composer.submit = Some(one(\"ctrl-t\"));";
      Check "let err = RuntimeKeymap::from_config(&keymap).expect_err(\"expecte \
            d shadowing conflict\");";
      Check "assert!(err.contains(\"composer.submit\"));";
      Check "assert!(err.contains(\"open_transcript\"));" ]

(* src/keymap.rs:3564 *)
let rejects_shadowing_composer_queue_in_app_scope () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.open_external_editor = Some(one(\"ctrl-g\"));";
      Act "keymap.composer.queue = Some(one(\"ctrl-g\"));";
      Check "let err = RuntimeKeymap::from_config(&keymap).expect_err(\"expecte \
            d shadowing conflict\");";
      Check "assert!(err.contains(\"composer.queue\"));";
      Check "assert!(err.contains(\"open_external_editor\"));" ]

(* src/keymap.rs:3575 *)
let rejects_shadowing_composer_toggle_shortcuts_in_app_scope () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.open_transcript = Some(one(\"ctrl-k\"));";
      Act "keymap.composer.toggle_shortcuts = Some(one(\"ctrl-k\"));";
      Check "let err = RuntimeKeymap::from_config(&keymap).expect_err(\"expecte \
            d shadowing conflict\");";
      Check "assert!(err.contains(\"composer.toggle_shortcuts\"));";
      Check "assert!(err.contains(\"open_transcript\"));" ]

(* src/keymap.rs:3586 *)
let rejects_shadowing_editor_binding_in_main_scope () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.composer.submit = Some(one(\"ctrl-j\"));";
      Act "keymap.editor.insert_newline = Some(one(\"ctrl-j\"));";
      Check "let err = RuntimeKeymap::from_config(&keymap).expect_err(\"expecte \
            d shadowing conflict\");";
      Check "assert!(err.contains(\"composer.submit\"));";
      Check "assert!(err.contains(\"editor.insert_newline\"));" ]

(* src/keymap.rs:3597 *)
let rejects_shadowing_editor_binding_from_outer_main_handler () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.copy = Some(one(\"ctrl-y\"));";
      Act "keymap.editor.yank = Some(one(\"ctrl-y\"));";
      Check "let err = RuntimeKeymap::from_config(&keymap).expect_err(\"expecte \
            d shadowing conflict\");";
      Check "assert!(err.contains(\"copy\"));";
      Check "assert!(err.contains(\"editor.yank\"));" ]

(* src/keymap.rs:3608 *)
let rejects_shadowing_approval_binding_in_app_scope () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.open_transcript = Some(one(\"y\"));";
      Check "let err = RuntimeKeymap::from_config(&keymap).expect_err(\"expecte \
            d shadowing conflict\");";
      Check "assert!(err.contains(\"approval.approve\"));";
      Check "assert!(err.contains(\"open_transcript\"));" ]

(* src/keymap.rs:3618 *)
let rejects_shadowing_list_binding_in_app_scope () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.copy = Some(one(\"down\"));";
      Check "let err = RuntimeKeymap::from_config(&keymap).expect_err(\"expecte \
            d shadowing conflict\");";
      Check "assert!(err.contains(\"list.move_down\"));";
      Check "assert!(err.contains(\"copy\"));" ]

(* src/keymap.rs:3628 *)
let supports_string_or_array_bindings () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.composer.submit = Some(KeybindingsSpec::Many(vec![ Keybindi \
            ngSpec(\"ctrl-enter\".to_string()), KeybindingSpec(\"meta-enter\". \
            to_string...";
      Check "let err = RuntimeKeymap::from_config(&keymap).expect_err(\"meta is \
             not a valid modifier\");";
      Check "assert!(err.contains(\"tui.keymap.composer.submit\"));";
      Act "keymap.composer.submit = Some(KeybindingsSpec::Many(vec![ Keybindi \
            ngSpec(\"ctrl-enter\".to_string()), KeybindingSpec(\"ctrl-shift-en \
            ter\".to_...";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"valid m \
            ulti-binding\");";
      Check "assert_eq!(runtime.composer.submit.len(), 2);" ]

(* src/keymap.rs:3648 *)
let deduplicates_repeated_bindings_while_preserving_first_seen_order () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.composer.submit = Some(KeybindingsSpec::Many(vec![ Keybindi \
            ngSpec(\"ctrl-enter\".to_string()), KeybindingSpec(\"ctrl-enter\". \
            to_string...";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"valid m \
            ulti-binding\");";
      Check "assert_eq!( runtime.composer.submit, vec![ key_hint::ctrl(KeyCode: \
            :Enter), KeyBinding::new(KeyCode::Enter, KeyModifiers::CONTROL | K \
            eyMod..." ]

(* src/keymap.rs:3667 *)
let falls_back_to_global_binding_when_context_override_is_not_set () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.queue = Some(one(\"ctrl-q\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!( runtime.composer.queue, vec![key_hint::ctrl(KeyCode::C \
            har('q'))] );" ]

(* src/keymap.rs:3679 *)
let invalid_global_open_transcript_binding_reports_global_path () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.open_transcript = Some(one(\"meta-t\"));";
      Check "let err = RuntimeKeymap::from_config(&keymap).expect_err(\"expecte \
            d parse error\");";
      Check "assert!(err.contains(\"tui.keymap.global.open_transcript\"));" ]

(* src/keymap.rs:3688 *)
let invalid_global_open_external_editor_binding_reports_global_path () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.open_external_editor = Some(one(\"meta-g\"));";
      Check "let err = RuntimeKeymap::from_config(&keymap).expect_err(\"expecte \
            d parse error\");";
      Check "assert!(err.contains(\"tui.keymap.global.open_external_editor\"));" ]

(* src/keymap.rs:3697 *)
let permission_shortcuts_reserve_plain_text () =
  scenario
    [ Check "for binding in [\"a\", \"shift-a\", \"2\", \"space\"] { let mut ke \
            ymap = TuiKeymap::default(); keymap.chat.previous_permission_mode  \
            = Some(one(bi...";
      Check "#[cfg(windows)] { let mut keymap = TuiKeymap::default(); keymap.ch \
            at.next_permission_mode = Some(one(\"ctrl-alt-q\")); assert!(Runti \
            meKeyma...";
      Act "keymap.chat.previous_permission_mode = Some(one(\"f7\"));";
      Act "keymap.chat.next_permission_mode = Some(one(\"ctrl-x enter\"));";
      Check "assert!(RuntimeKeymap::from_config(&keymap).is_ok());" ]

(* src/keymap.rs:3735 *)
let defaults_include_reassignable_main_surface_actions () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Check "assert_eq!( runtime.app.clear_terminal, vec![key_hint::ctrl(KeyCod \
            e::Char('l'))] );";
      Check "assert_eq!(runtime.app.toggle_fast_mode, Vec::new());";
      Check "assert_eq!( runtime.chat.interrupt_turn, vec![key_hint::plain(KeyC \
            ode::Esc)] );";
      Check "assert_eq!( runtime.chat.decrease_reasoning_effort, vec![ key_hint \
            ::alt(KeyCode::Char(',')), key_hint::shift(KeyCode::Down), ] );";
      Check "assert_eq!( runtime.chat.increase_reasoning_effort, vec![ key_hint \
            ::alt(KeyCode::Char('.')), key_hint::shift(KeyCode::Up), ] );";
      Check "assert_eq!( runtime.chat.edit_queued_message, vec![key_hint::shift \
            (KeyCode::Left), key_hint::alt(KeyCode::Up)] );";
      Check "assert_eq!( runtime.composer.history_search_previous, vec![key_hin \
            t::ctrl(KeyCode::Char('r'))] );";
      Check "assert_eq!( runtime.composer.history_search_next, vec![key_hint::c \
            trl(KeyCode::Char('s'))] );";
      Check "assert_eq!(runtime.editor.kill_whole_line, Vec::new());" ]

(* src/keymap.rs:3777 *)
let defaults_include_list_page_and_jump_actions () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Check "assert_eq!( runtime.list.move_up, vec![ key_hint::plain(KeyCode::U \
            p), key_hint::ctrl(KeyCode::Char('p')), key_hint::ctrl(KeyCode::Ch \
            ar('k...";
      Check "assert_eq!( runtime.list.move_down, vec![ key_hint::plain(KeyCode: \
            :Down), key_hint::ctrl(KeyCode::Char('n')), key_hint::ctrl(KeyCode \
            ::Cha...";
      Check "assert_eq!( runtime.list.move_left, vec![ key_hint::plain(KeyCode: \
            :Left), key_hint::ctrl(KeyCode::Char('h')), ] );";
      Check "assert_eq!( runtime.list.move_right, vec![ key_hint::plain(KeyCode \
            ::Right), key_hint::ctrl(KeyCode::Char('l')), ] );";
      Check "assert_eq!( runtime.list.page_up, vec![ key_hint::plain(KeyCode::P \
            ageUp), key_hint::ctrl(KeyCode::Char('b')), ] );";
      Check "assert_eq!( runtime.list.page_down, vec![ key_hint::plain(KeyCode: \
            :PageDown), key_hint::ctrl(KeyCode::Char('f')), ] );";
      Check "assert_eq!(runtime.list.jump_top, vec![key_hint::plain(KeyCode::Ho \
            me)]);";
      Check "assert_eq!( runtime.list.jump_bottom, vec![key_hint::plain(KeyCode \
            ::End)] );" ]

(* src/keymap.rs:3834 *)
let configured_main_surface_bindings_prune_reasoning_fallback_aliases () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.editor.move_up = Some(one(\"shift-up\"));";
      Act "keymap.vim_text_object.word = Some(one(\"shift-down\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!(runtime.editor.move_up, vec![key_hint::shift(KeyCode::U \
            p)]);";
      Check "assert_eq!( runtime.vim_text_object.word, vec![key_hint::shift(Key \
            Code::Down)] );";
      Check "assert_eq!( runtime.chat.decrease_reasoning_effort, vec![key_hint: \
            :alt(KeyCode::Char(','))] );";
      Check "assert_eq!( runtime.chat.increase_reasoning_effort, vec![key_hint: \
            :alt(KeyCode::Char('.'))] );" ]

(* src/keymap.rs:3857 *)
let explicit_reasoning_binding_still_conflicts_with_editor_binding () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.editor.move_up = Some(one(\"shift-up\"));";
      Act "keymap.chat.increase_reasoning_effort = Some(one(\"shift-up\"));";
      Check "expect_conflict(&keymap, \"chat.increase_reasoning_effort\", \"edi \
            tor.move_up\");" ]

(* src/keymap.rs:3866 *)
let configured_legacy_list_bindings_prune_new_default_overlaps () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.list.move_up = Some(one(\"page-up\"));";
      Act "keymap.list.move_down = Some(one(\"page-down\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!(runtime.list.move_up, vec![key_hint::plain(KeyCode::Pag \
            eUp)]);";
      Check "assert_eq!( runtime.list.move_down, vec![key_hint::plain(KeyCode:: \
            PageDown)] );";
      Check "assert_eq!( runtime.list.page_up, vec![key_hint::ctrl(KeyCode::Cha \
            r('b'))] );";
      Check "assert_eq!( runtime.list.page_down, vec![key_hint::ctrl(KeyCode::C \
            har('f'))] );" ]

(* src/keymap.rs:3889 *)
let configured_legacy_list_bindings_can_prune_all_new_default_keys () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.list.move_up = Some(KeybindingsSpec::Many(vec![ KeybindingS \
            pec(\"page-up\".to_string()), KeybindingSpec(\"ctrl-b\".to_string( \
            )), ]));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!( runtime.list.move_up, vec![ key_hint::plain(KeyCode::P \
            ageUp), key_hint::ctrl(KeyCode::Char('b')), ] );";
      Check "assert_eq!(runtime.list.page_up, Vec::new());" ]

(* src/keymap.rs:3909 *)
let explicit_new_list_bindings_still_conflict_with_legacy_bindings () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.list.move_up = Some(one(\"page-up\"));";
      Act "keymap.list.page_up = Some(one(\"page-up\"));";
      Check "expect_conflict(&keymap, \"move_up\", \"page_up\");" ]

(* src/keymap.rs:3918 *)
let configured_app_bindings_prune_new_list_default_overlaps () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.copy = Some(one(\"page-down\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!(runtime.app.copy, vec![key_hint::plain(KeyCode::PageDow \
            n)]);";
      Check "assert_eq!( runtime.list.page_down, vec![key_hint::ctrl(KeyCode::C \
            har('f'))] );" ]

(* src/keymap.rs:3932 *)
let configured_approval_bindings_prune_new_list_default_overlaps () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.approval.approve = Some(one(\"home\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!( runtime.approval.approve, vec![key_hint::plain(KeyCode \
            ::Home)] );";
      Check "assert_eq!(runtime.list.jump_top, Vec::new());" ]

(* src/keymap.rs:3946 *)
let explicit_new_list_bindings_still_conflict_with_configured_approval_bindings () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.approval.approve = Some(one(\"home\"));";
      Act "keymap.list.jump_top = Some(one(\"home\"));";
      Check "expect_conflict(&keymap, \"list.jump_top\", \"approval.approve\");" ]

(* src/keymap.rs:3955 *)
let configured_legacy_vim_normal_bindings_prune_new_change_operator_default () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.move_left = Some(one(\"c\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!( runtime.vim_normal.move_left, vec![key_hint::plain(Key \
            Code::Char('c'))] );";
      Check "assert_eq!(runtime.vim_normal.start_change_operator, Vec::new());" ]

(* src/keymap.rs:3969 *)
let explicit_new_vim_normal_binding_still_conflicts_with_legacy_binding () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.move_left = Some(one(\"c\"));";
      Act "keymap.vim_normal.start_change_operator = Some(one(\"c\"));";
      Check "expect_conflict(&keymap, \"move_left\", \"start_change_operator\") \
            ;" ]

(* src/keymap.rs:3978 *)
let explicit_replace_mode_binding_conflicts_with_legacy_binding () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.move_left = Some(one(\"shift-r\"));";
      Act "keymap.vim_normal.enter_replace_mode = Some(one(\"shift-r\"));";
      Check "expect_conflict(&keymap, \"move_left\", \"enter_replace_mode\");" ]

(* src/keymap.rs:3987 *)
let configured_legacy_vim_normal_bindings_prune_new_substitute_default () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.move_left = Some(one(\"s\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!( runtime.vim_normal.move_left, vec![key_hint::plain(Key \
            Code::Char('s'))] );";
      Check "assert_eq!(runtime.vim_normal.substitute_char, Vec::new());" ]

(* src/keymap.rs:4001 *)
let explicit_new_vim_normal_substitute_binding_still_conflicts_with_legacy_binding () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.move_left = Some(one(\"s\"));";
      Act "keymap.vim_normal.substitute_char = Some(one(\"s\"));";
      Check "expect_conflict(&keymap, \"move_left\", \"substitute_char\");" ]

(* src/keymap.rs:4010 *)
let configured_legacy_vim_normal_bindings_prune_new_replace_default () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.move_left = Some(one(\"r\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!( runtime.vim_normal.move_left, vec![key_hint::plain(Key \
            Code::Char('r'))] );";
      Check "assert_eq!(runtime.vim_normal.replace_char, Vec::new());" ]

(* src/keymap.rs:4024 *)
let configured_substitute_binding_prunes_new_replace_default () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.substitute_char = Some(one(\"r\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!( runtime.vim_normal.substitute_char, vec![key_hint::pla \
            in(KeyCode::Char('r'))] );";
      Check "assert!(runtime.vim_normal.replace_char.is_empty());" ]

(* src/keymap.rs:4038 *)
let configured_vim_normal_chord_prefix_prunes_new_replace_default () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.move_line_start = Some(one(\"r g\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert!(runtime.vim_normal.replace_char.is_empty());";
      Check "assert!(runtime.chords.bindings.iter().any(|binding| { binding.act \
            ion.context == KeymapContext::VimNormal && binding.chord.prefix == \
             key_..." ]

(* src/keymap.rs:4052 *)
let explicit_new_vim_normal_replace_binding_still_conflicts_with_legacy_binding () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.move_left = Some(one(\"r\"));";
      Act "keymap.vim_normal.replace_char = Some(one(\"r\"));";
      Check "expect_conflict(&keymap, \"move_left\", \"replace_char\");" ]

(* src/keymap.rs:4061 *)
let configured_legacy_vim_normal_bindings_prune_new_repeat_default () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.move_left = Some(one(\".\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!(runtime.vim_normal.repeat_last_change, Vec::new());" ]

(* src/keymap.rs:4071 *)
let configured_legacy_vim_bindings_prune_new_navigation_defaults () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.move_left = Some(one(\"f\"));";
      Act "keymap.vim_operator.motion_left = Some(one(\"g\"));";
      Act "keymap.vim_normal.move_right = Some(one(\"t\"));";
      Act "keymap.vim_normal.move_up = Some(one(\"shift-f\"));";
      Act "keymap.vim_operator.motion_right = Some(one(\"shift-t\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!(runtime.vim_normal.find_forward, Vec::new());";
      Check "assert_eq!(runtime.vim_normal.find_backward, Vec::new());";
      Check "assert_eq!(runtime.vim_operator.motion_jump_top, Vec::new());";
      Check "assert_eq!(runtime.vim_normal.till_forward, Vec::new());";
      Check "assert_eq!(runtime.vim_operator.motion_till_backward, Vec::new());" ]

(* src/keymap.rs:4089 *)
let explicit_vim_navigation_binding_still_conflicts_with_legacy_binding () =
  scenario
    [ Check "for key in [\"f\", \"t\"] { let mut keymap = TuiKeymap::default(); \
             keymap.vim_normal.move_left = Some(one(key)); let action = if key \
             == \"f\" {..." ]

(* src/keymap.rs:4105 *)
let vim_count_digits_reject_bindings_and_chord_prefixes () =
  scenario
    [ Check "for digit in '0'..='9' { for spec in [digit.to_string(), format!( \
            \"{digit} g\")] { if spec == \"0\" { continue; } for context in [0 \
            , 1, 2] { ...";
      Act "for spec in [\"0\", \"ctrl-1\", \"ctrl-0 z\", \"g 1\", \"g 0\"] {  \
            let mut config = TuiKeymap::default(); config.vim_normal.move_line \
            _start = Some(o...";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.vim_text_object.word = Some(one(\"0 z\"));";
      Check "assert!( RuntimeKeymap::from_config(&config) .unwrap_err() .contai \
            ns(\"reserved for Vim counts\") );";
      Act "config.vim_text_object.word = Some(one(\"0\"));";
      Act "RuntimeKeymap::from_config(&config).expect(\"standalone object zer \
            o remains available\");";
      Act "config.vim_text_object.word = Some(one(\"1\"));";
      Act "config.list.move_up = Some(one(\"2\"));";
      Act "RuntimeKeymap::from_config(&config).expect(\"other contexts do not \
             reserve count digits\");" ]

(* src/keymap.rs:4153 *)
let vim_search_preserves_custom_motion_bindings () =
  scenario
    [ Check "for operator in [false, true] { let mut config = TuiKeymap::defaul \
            t(); if operator { config.vim_operator.motion_left = Some(one(\"n \
            \")); } ..." ]

(* src/keymap.rs:4174 *)
let configured_vim_normal_chord_prefix_prunes_new_repeat_default () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.move_line_start = Some(one(\". g\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert!(runtime.vim_normal.repeat_last_change.is_empty());";
      Check "assert!(runtime.chords.bindings.iter().any(|binding| { binding.act \
            ion.context == KeymapContext::VimNormal && binding.chord.prefix == \
             key_..." ]

(* src/keymap.rs:4188 *)
let configured_legacy_bindings_prune_new_vim_defaults () =
  scenario
    [ Check "for (key, new_action) in [ (\"u\", \"undo\"), (\"ctrl-r\", \"redo \
            \"), (\"shift-r\", \"enter_replace_mode\"), (\"shift-p\", \"paste_ \
            before\"), (\"shift-x\",..." ]

(* src/keymap.rs:4228 *)
let configured_vim_actions_resolve_chords_and_unbindings () =
  scenario
    [ Setup "let config: TuiKeymap = toml::from_str( r#\" [vim_normal] move_lef \
            t = [\"~\", \"ctrl-alt-~\"] move_right = \"shift-~ g\" paste_befor \
            e = \"z p\" de...";
      Setup "let runtime = RuntimeKeymap::from_config(&config).expect(\"valid b \
            indings\");";
      Check "assert!(runtime.vim_normal.toggle_case.is_empty());";
      Check "assert!(runtime.vim_normal.substitute_line.is_empty());";
      Check "for action in [\"paste_before\", \"delete_char_backward\"] { asser \
            t!(runtime.chords.bindings.iter().any(|binding| { binding.action.c \
            ontext ==..." ]

(* src/keymap.rs:4252 *)
let explicit_vim_history_bindings_still_conflict_with_legacy_bindings () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.move_left = Some(one(\"u\"));";
      Act "keymap.vim_normal.undo = Some(one(\"u\"));";
      Check "expect_conflict(&keymap, \"move_left\", \"undo\");";
      Act "keymap.vim_normal.move_left = Some(one(\"ctrl-r\"));";
      Act "keymap.vim_normal.undo = None;";
      Act "keymap.vim_normal.redo = Some(one(\"ctrl-r\"));";
      Check "expect_conflict(&keymap, \"move_left\", \"redo\");" ]

(* src/keymap.rs:4265 *)
let explicit_empty_arrays_unbind_vim_history_actions () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_normal.undo = Some(KeybindingsSpec::Many(vec![]));";
      Act "keymap.vim_normal.redo = Some(KeybindingsSpec::Many(vec![]));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert!(runtime.vim_normal.undo.is_empty());";
      Check "assert!(runtime.vim_normal.redo.is_empty());" ]

(* src/keymap.rs:4277 *)
let configured_legacy_vim_operator_bindings_prune_new_text_object_defaults () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_operator.motion_left = Some(one(\"i\"));";
      Act "keymap.vim_operator.motion_right = Some(one(\"a\"));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"config  \
            should parse\");";
      Check "assert_eq!( runtime.vim_operator.motion_left, vec![key_hint::plain \
            (KeyCode::Char('i'))] );";
      Check "assert_eq!( runtime.vim_operator.motion_right, vec![key_hint::plai \
            n(KeyCode::Char('a'))] );";
      Check "assert_eq!(runtime.vim_operator.select_inner_text_object, Vec::new \
            ());";
      Check "assert_eq!(runtime.vim_operator.select_around_text_object, Vec::ne \
            w());" ]

(* src/keymap.rs:4297 *)
let explicit_new_vim_operator_binding_still_conflicts_with_legacy_binding () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.vim_operator.motion_left = Some(one(\"i\"));";
      Act "keymap.vim_operator.select_inner_text_object = Some(one(\"i\"));";
      Check "expect_conflict(&keymap, \"motion_left\", \"select_inner_text_obje \
            ct\");" ]

let all_scenarios =
  [ expect_conflict ();
    mutating_a_fixture_preserves_shared_defaults ();
    parses_canonical_binding ();
    rejects_shadowing_composer_binding_in_app_scope ();
    rejects_shadowing_composer_queue_in_app_scope ();
    rejects_shadowing_composer_toggle_shortcuts_in_app_scope ();
    rejects_shadowing_editor_binding_in_main_scope ();
    rejects_shadowing_editor_binding_from_outer_main_handler ();
    rejects_shadowing_approval_binding_in_app_scope ();
    rejects_shadowing_list_binding_in_app_scope ();
    supports_string_or_array_bindings ();
    deduplicates_repeated_bindings_while_preserving_first_seen_order ();
    falls_back_to_global_binding_when_context_override_is_not_set ();
    invalid_global_open_transcript_binding_reports_global_path ();
    invalid_global_open_external_editor_binding_reports_global_path ();
    permission_shortcuts_reserve_plain_text ();
    defaults_include_reassignable_main_surface_actions ();
    defaults_include_list_page_and_jump_actions ();
    configured_main_surface_bindings_prune_reasoning_fallback_aliases ();
    explicit_reasoning_binding_still_conflicts_with_editor_binding ();
    configured_legacy_list_bindings_prune_new_default_overlaps ();
    configured_legacy_list_bindings_can_prune_all_new_default_keys ();
    explicit_new_list_bindings_still_conflict_with_legacy_bindings ();
    configured_app_bindings_prune_new_list_default_overlaps ();
    configured_approval_bindings_prune_new_list_default_overlaps ();
    explicit_new_list_bindings_still_conflict_with_configured_approval_bindings ();
    configured_legacy_vim_normal_bindings_prune_new_change_operator_default ();
    explicit_new_vim_normal_binding_still_conflicts_with_legacy_binding ();
    explicit_replace_mode_binding_conflicts_with_legacy_binding ();
    configured_legacy_vim_normal_bindings_prune_new_substitute_default ();
    explicit_new_vim_normal_substitute_binding_still_conflicts_with_legacy_binding ();
    configured_legacy_vim_normal_bindings_prune_new_replace_default ();
    configured_substitute_binding_prunes_new_replace_default ();
    configured_vim_normal_chord_prefix_prunes_new_replace_default ();
    explicit_new_vim_normal_replace_binding_still_conflicts_with_legacy_binding ();
    configured_legacy_vim_normal_bindings_prune_new_repeat_default ();
    configured_legacy_vim_bindings_prune_new_navigation_defaults ();
    explicit_vim_navigation_binding_still_conflicts_with_legacy_binding ();
    vim_count_digits_reject_bindings_and_chord_prefixes ();
    vim_search_preserves_custom_motion_bindings ();
    configured_vim_normal_chord_prefix_prunes_new_repeat_default ();
    configured_legacy_bindings_prune_new_vim_defaults ();
    configured_vim_actions_resolve_chords_and_unbindings ();
    explicit_vim_history_bindings_still_conflict_with_legacy_bindings ();
    explicit_empty_arrays_unbind_vim_history_actions ();
    configured_legacy_vim_operator_bindings_prune_new_text_object_defaults ();
    explicit_new_vim_operator_binding_still_conflicts_with_legacy_binding () ]

(* ---- executable semantic pins ---- *)
(* Keymap defaults surface: canonical spec parsing,
   editor insert-newline aliases, raw-output default and
   same-context conflict detection over binding sets. *)
let keymap_shadowing_pruning_pin =
  let module K = Codex_keymap in
  K.parse_spec "ctrl-alt-shift-super-a"
  = Ok { K.modifiers = "ctrl+alt+shift+super"; key = "a" }
  && K.parse_spec "ctrl-ctrl-a"
     = Ok { K.modifiers = "ctrl"; key = "a" }
  && Result.is_error (K.parse_spec "Ctrl-a")
  && Result.is_error (K.parse_spec "return")
  && Result.is_error (K.parse_spec " ctrl-a")
  && K.bindings_for "editor" "insert_newline"
     = [ { K.modifiers = "ctrl"; key = "j" };
         { K.modifiers = "ctrl"; key = "m" };
         { K.modifiers = "plain"; key = "Enter" };
         { K.modifiers = "shift"; key = "Enter" };
         { K.modifiers = "alt"; key = "Enter" } ]
  && K.is_bound "app" "toggle_raw_output" "alt" "r"
  && K.bindings_for "composer" "submit"
     = [ { K.modifiers = "plain"; key = "Enter" } ]
  && K.validate_conflicts
       [ ("composer", "submit",
          [ { K.modifiers = "plain"; key = "Enter" } ]);
         ("composer", "queue",
          [ { K.modifiers = "plain"; key = "Enter" } ]);
         ("editor", "submit",
          [ { K.modifiers = "plain"; key = "Enter" } ]) ]
     = [ ("composer", "enter", [ "submit"; "queue" ]) ]
  && K.spec_of_binding { K.modifiers = "ctrl"; key = "t" } = "ctrl-t"
