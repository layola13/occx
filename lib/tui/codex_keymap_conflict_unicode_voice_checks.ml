(* Keymap conflict/unicode/voice checks: body transcription.
   Upstream: keymap conflict 10, consent 2, global_find 2, navigation 1, select_transcript 4, unicode 8, voice 8; keymap_setup capture helpers 3
   at 52baeae (38 declarations), as ordered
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

(* ---- src/keymap/conflict_tests.rs ---- *)

(* src/keymap/conflict_tests.rs:10 *)
let chat_scroll_reserves_ctrl_space_for_transcript_selection () =
  scenario
    [ Setup "let key = super::START_TRANSCRIPT_SELECTION.display_label();";
      Check "for action in [\"scroll_up\", \"scroll_down\"] { for shortcut \
      in [\"ctrl-space\", \"ctrl-space x\", \"ctrl-x ctrl-space\"] { \
      let config = serde_json::from_value(json!({\"chat\": {action: \
      shortcut}})).unwrap(); let error = RuntimeKeymap::from_config( \
      ..." ]

(* src/keymap/conflict_tests.rs:26 *)
let chat_scroll_bindings_respect_editor_shortcuts () =
  scenario
    [ Check "for (action, letter, editor_action) in [ (\"scroll_up\", 'y', \
      \"yank\"), (\"scroll_down\", 'e', \"move_line_end\"), ] { let \
      mut config = json!({\"chat\": {action: \
      format!(\"ctrl-{letter}\")}}); let keymap = \
      serde_json::from_value(config.clone()).unw ..." ]

(* src/keymap/conflict_tests.rs:51 *)
let chat_scroll_bindings_respect_vim_search_shortcuts () =
  scenario
    [ Check "for (scroll, search) in [(\"scroll_up\", \"forward\"), \
      (\"scroll_down\", \"backward\")] { let config = \
      serde_json::from_value(json!({ \"chat\": {scroll: \"f12\"}, \
      \"vim_search\": {search: \"f12\"}, })) .unwrap(); let error = \
      RuntimeKeymap::from_config(& ..." ]

(* src/keymap/conflict_tests.rs:66 *)
let chat_scroll_shortcuts_are_independent_of_pager_shortcuts () =
  scenario
    [ Setup "let keymap = serde_json::from_value(json!({ \"chat\": \
      {\"scroll_up\": \"f12\"}, \"pager\": {\"scroll_down\": \
      \"f12\"}, })) .unwrap();";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).unwrap();";
      Check "assert_eq!(runtime.chat.scroll_up, runtime.pager.scroll_down);";
      Check "assert!(runtime.chat.scroll_down.is_empty());" ]

(* src/keymap/conflict_tests.rs:78 *)
let conflicting_contexts_report_the_first_conflict_in_validation_order () =
  scenario
    [ Setup "let contexts = [ (\"editor\", \"insert_newline\", \"yank\"), \
      (\"vim_normal\", \"enter_insert\", \"cancel_operator\"), \
      (\"vim_operator\", \"delete_line\", \"cancel\"), \
      (\"vim_text_object\", \"word\", \"cancel\"), (\"pager\", \
      \"scroll_up\", \"close_transcript\"), (\"lis ...";
      Setup "let mut config = serde_json::Map::new();";
      Act "for (context, first, second) in contexts { \
      config.insert(context.to_string(), json!({first: \"f12\", \
      second: \"f12\"})); }";
      Check "for (context, first, second) in contexts { let keymap: \
      TuiKeymap = \
      serde_json::from_value(Value::Object(config.clone())) \
      .expect(\"valid keymap configuration\"); assert_eq!( \
      RuntimeKeymap::from_config(&keymap).expect_err(\"expected \
      binding ..." ]

(* src/keymap/conflict_tests.rs:110 *)
let new_agents_defaults_preserve_existing_custom_bindings () =
  scenario
    [ Check "for (action, alias) in [ (\"archive\", \"a\"), (\"delete\", \
      \"backspace\"), (\"hide\", \"h\"), (\"new_worktree\", \"w\"), \
      (\"fork\", \"f\"), ] { for (context, existing, suffix) in [ \
      (\"agents\", \"stop\", \"\"), (\"agents\", \"search\", \"\"), \
      (\"list\", \"move_down\", \"\") ..." ]

(* src/keymap/conflict_tests.rs:159 *)
let activity_default_preserves_configured_keys_and_prefixes () =
  scenario
    [ Act "use crate::key_hint;";
      Act "use crossterm::event::KeyCode;";
      Check "for (context, action) in [ (\"global\", \"copy\"), \
      (\"editor\", \"move_left\"), (\"list\", \"move_up\"), ] { for \
      configured in [\"f4\", \"f4 f12\"] { let keymap: TuiKeymap = \
      serde_json::from_value(json!({context: {action: \
      configured}})).unwrap(); let ru ..." ]

(* src/keymap/conflict_tests.rs:182 *)
let explicit_activity_remapping_and_unbinding_replace_all_defaults () =
  scenario
    [ Act "use crate::key_hint;";
      Act "use crossterm::event::KeyCode;";
      Check "for (configured, expected, hint) in [ ( json!(\"f12\"), \
      vec![key_hint::plain(KeyCode::F(12))], Some(\"f12\"), ), ( \
      json!(\"page-up\"), vec![key_hint::plain(KeyCode::PageUp)], \
      Some(\"pgup\"), ), (json!([]), Vec::new(), None), \
      (json!(\"ctrl-x t\"), ..." ]

(* src/keymap/conflict_tests.rs:214 *)
let warnings_defaults_preserve_custom_keys_and_chord_prefixes () =
  scenario
    [ Check "for binding in [\"f2\", \"f2 f12\"] { let keymap: TuiKeymap = \
      serde_json::from_value(json!({ \"editor\": {\"move_left\": \
      binding} })) .unwrap(); let runtime = \
      RuntimeKeymap::from_config(&keymap).expect(\"existing binding \
      remains valid\"); assert!( ..." ]

(* src/keymap/conflict_tests.rs:226 *)
let agents_search_keeps_unshadowed_fallbacks () =
  scenario
    [ Act "use crate::key_hint;";
      Act "use crossterm::event::KeyCode;";
      Check "for (configured, remaining) in [(\"/\", KeyCode::F(3)), \
      (\"f3\", KeyCode::Char('/'))] { let keymap: TuiKeymap = \
      serde_json::from_value(json!({\"list\": {\"move_up\": \
      configured}})).unwrap(); let runtime = \
      RuntimeKeymap::from_config(&keymap).unwr ..." ]

(* ---- src/keymap/consent_tests.rs ---- *)

(* src/keymap/consent_tests.rs:8 *)
let consent_actions_reject_ambiguous_unicode_strokes () =
  scenario
    [ Check "for (context, action) in [ (\"list\", \"accept\"), \
      (\"composer\", \"submit\"), (\"composer\", \"queue\"), \
      (\"global\", \"submit\"), (\"global\", \"queue\"), \
      (\"approval\", \"approve\"), (\"approval\", \
      \"approve_for_session\"), (\"approval\", \
      \"approve_for_prefix\"), (\" ..." ]

(* src/keymap/consent_tests.rs:61 *)
let unicode_control_bindings_remain_available_outside_consent () =
  scenario
    [ Act "for config in [ \"[list]\\nmove_down = 'ctrl-с'\", \
      \"[composer]\\nhistory_search_previous = 'ctrl-с'\", \
      \"[global]\\ntoggle_raw_output = 'ctrl-с'\", \
      \"[global]\\nleader = \
      'ctrl-с'\\n[composer]\\nhistory_search_previous = 'leader \
      h'\", \"[list]\\naccept ..." ]

(* ---- src/keymap/global_find_tests.rs ---- *)

(* src/keymap/global_find_tests.rs:8 *)
let global_find_resolves_remaps_unbinding_and_dispatch_in_main_and_activity_contexts () =
  scenario
    [ Check "for (configured, label) in [ (json!(\"f12\"), Some(\"f12\")), \
      (json!([]), None), (json!([\"ctrl-x f\", \"f12\"]), Some(\"⌃x \
      f\")), ] { let config = \
      serde_json::from_value(json!({\"global\":{\"find_transcript\":configured}})).unwrap(); let runtime = Ru ...";
      Setup "let config = \
      serde_json::from_value(json!({\"global\":{\"find_transcript\":\"ctrl-x f\"}})).unwrap();";
      Setup "let runtime = RuntimeKeymap::from_config(&config).unwrap();";
      Check "for context in [ KeymapContextSet::new(KeymapContext::Global), \
      KeymapContextSet::activity(), ] { let mut matcher = \
      KeyChordMatcher::default(); assert!(matches!( matcher.advance( \
      KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL), & \
      ..." ]

(* src/keymap/global_find_tests.rs:58 *)
let new_find_defaults_yield_to_existing_keys_and_prefixes_but_explicit_conflicts_fail () =
  scenario
    [ Check "for (context, action) in [ (\"global\", \"open_transcript\"), \
      (\"editor\", \"move_line_start\"), (\"list\", \"move_up\"), \
      (\"approval\", \"approve\"), ] { for binding in [\"f3\", \"f3 \
      x\"] { let config = \
      serde_json::from_value(json!({context:{action:binding ..." ]

(* ---- src/keymap/navigation_tests.rs ---- *)

(* src/keymap/navigation_tests.rs:7 *)
let only_unreserved_right_motions_open_tasks () =
  scenario
    [ Setup "let mut keymap = RuntimeKeymap::defaults();";
      Act "Arc::make_mut(&mut keymap.vim_normal).move_left = \
      vec![key_hint::plain(KeyCode::F(6))];";
      Act "Arc::make_mut(&mut keymap.vim_normal).move_right = \
      vec![key_hint::plain(KeyCode::F(7))];";
      Setup "let reserved = [ KeyCode::Tab, KeyCode::BackTab, \
      KeyCode::Char('?'), KeyCode::Backspace, ];";
      Act "Arc::make_mut(&mut keymap.vim_normal) .move_right \
      .extend(reserved.map(key_hint::plain));";
      Setup "let list = keymap.list.with_vim_navigation(&keymap.vim_normal, \
      &[]);";
      Check "assert_eq!( [KeyCode::F(6), KeyCode::F(7)].map(|key| \
      list.action_for(key.into())), [None, \
      Some(ListAction::MoveRight)] );";
      Check "for code in reserved { assert_eq!( \
      list.action_for(code.into()), \
      keymap.list.action_for(code.into()) ); }";
      Act "keymap.list.accept.push(key_hint::plain(KeyCode::F(7)));";
      Setup "let list = keymap.list.with_vim_navigation(&keymap.vim_normal, \
      &[]);";
      Check "assert_eq!( list.action_for(KeyCode::F(7).into()), \
      Some(ListAction::Accept) );" ]

(* ---- src/keymap/select_transcript_tests.rs ---- *)

(* src/keymap/select_transcript_tests.rs:13 *)
let dispatch_select () =
  scenario
    [ Setup "let mut matcher = KeyChordMatcher::default();";
      Check "assert!(matches!( matcher.advance(prefix, &runtime.chords, \
      contexts), KeyChordMatch::Pending(_) ));";
      Setup "let KeyChordMatch::Completed(key) = \
      matcher.advance(KeyCode::Char('[').into(), &runtime.chords, \
      contexts) else { return false; };";
      Act "runtime.app.select_transcript.is_pressed(key)" ]

(* src/keymap/select_transcript_tests.rs:32 *)
let select_transcript_uses_the_shared_leader_in_main_activity_and_overlay_contexts () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Check "for contexts in [ \
      KeymapContextSet::new(KeymapContext::Global), \
      KeymapContextSet::activity(), KeymapContextSet::transcript(), \
      ] { assert!(dispatch_select( &runtime, \
      KeyEvent::new(KeyCode::Char('x'), KeyModifiers::CONTROL), \
      contexts )); }" ]

(* src/keymap/select_transcript_tests.rs:48 *)
let select_transcript_can_be_remapped_or_unbound () =
  scenario
    [ Setup "let mut config = TuiKeymap::default();";
      Act "config.global.leader = Some(binding(\"f6\"));";
      Setup "let runtime = \
      RuntimeKeymap::from_config(&config).expect(\"remapped \
      leader\");";
      Check "assert!(dispatch_select( &runtime, KeyCode::F(6).into(), \
      KeymapContextSet::new(KeymapContext::Global) ));";
      Act "config.global.select_transcript = \
      Some(KeybindingsSpec::Many(Vec::new()));";
      Setup "let runtime = \
      RuntimeKeymap::from_config(&config).expect(\"unbound selection \
      action\");";
      Check "assert!(runtime.app.select_transcript.is_empty());";
      Check "assert!( runtime .chords .bindings .iter() .all(|binding| \
      binding.action.action != \"select_transcript\") );" ]

(* src/keymap/select_transcript_tests.rs:71 *)
let default_select_suffix_yields_but_explicit_conflicts_fail () =
  scenario
    [ Setup "let mut config = TuiKeymap::default();";
      Act "config.global.open_transcript = Some(binding(\"leader [\"));";
      Setup "let runtime = \
      RuntimeKeymap::from_config(&config).expect(\"existing leader \
      consumer wins\");";
      Check "assert!( runtime .chords .bindings .iter() .all(|binding| \
      binding.action.action != \"select_transcript\") );";
      Act "config.global.open_transcript = None;";
      Act "config.pager.scroll_up = Some(binding(\"ctrl-x\"));";
      Setup "let runtime = \
      RuntimeKeymap::from_config(&config).expect(\"leader prefix \
      consumer wins\");";
      Check "assert!( runtime .chords .bindings .iter() .all(|binding| \
      binding.action.action != \"select_transcript\") );";
      Act "config.pager.scroll_up = None;";
      Act "config.global.open_transcript = Some(binding(\"leader [\"));";
      Act "config.global.select_transcript = Some(binding(\"leader [\"));";
      Setup "let error = \
      RuntimeKeymap::from_config(&config).expect_err(\"explicit \
      conflict\");";
      Check "assert!(error.contains(\"select_transcript\") && \
      error.contains(\"open_transcript\"));" ]

(* ---- src/keymap/unicode_tests.rs ---- *)

(* src/keymap/unicode_tests.rs:21 *)
let built_in_aliases_preserve_primary_hints_and_startup_validity () =
  scenario
    [ Check "for workspace in [false, true] { let runtime = \
      RuntimeKeymap::for_session(&TuiKeymap::default(), workspace) \
      .expect(\"built-in aliases must not prevent startup\"); \
      assert_eq!( runtime.vim_search.previous, vec![ \
      KeyBinding::new(KeyCode::Cha ..." ]

(* src/keymap/unicode_tests.rs:54 *)
let shifted_unicode_config_matches_terminal_events_and_capture () =
  scenario
    [ Check "for (spec, other_modifiers) in [ (\"shift-ф\", \
      KeyModifiers::NONE), ( \"ctrl-alt-shift-ф\", \
      KeyModifiers::CONTROL | KeyModifiers::ALT, ), ] { let config = \
      toml::from_str(&format!(\"[list]\\nmove_down = \
      '{spec}'\")).unwrap(); let runtime = Runti ..." ]

(* src/keymap/unicode_tests.rs:106 *)
let unicode_matching_aliases_deduplicate_and_conflict_consistently () =
  scenario
    [ Setup "let config = toml::from_str(\"[list]\\nmove_down = ['Ф', \
      'shift-ф']\").unwrap();";
      Setup "let runtime = RuntimeKeymap::from_config(&config).unwrap();";
      Check "assert_eq!(runtime.list.move_down.len(), 1);";
      Setup "let config = toml::from_str(\"[list]\\nmove_down = \
      'Ф'\\nmove_up = 'shift-ф'\").unwrap();";
      Setup "let error = \
      RuntimeKeymap::from_config(&config).expect_err(\"matching \
      aliases conflict\");";
      Check "assert!(error.contains(\"Ambiguous `tui.keymap.list`\"), \
      \"{error}\");" ]

(* src/keymap/unicode_tests.rs:116 *)
let reserved_shift_tab_rejects_configured_chords_and_leader () =
  scenario
    [ Check "for setting in [ \"open_transcript = 'shift-tab x'\", \
      \"open_transcript = 'ctrl-x shift-tab'\", \"leader = \
      'shift-tab'\", ] { let config = \
      toml::from_str(&format!(\"[global]\\n{setting}\")).unwrap(); \
      let error = RuntimeKeymap::from_config(&config ..." ]

(* src/keymap/unicode_tests.rs:133 *)
let built_in_sidebar_shift_tab_completes_for_both_terminal_encodings () =
  scenario
    [ Setup "let runtime = \
      RuntimeKeymap::for_session(&TuiKeymap::default(), \
      true).unwrap();";
      Setup "let contexts = \
      KeymapContextSet::new(KeymapContext::Global).with_focused_sidebar();";
      Check "for event in [ KeyEvent::new(KeyCode::BackTab, \
      KeyModifiers::NONE), KeyEvent::new(KeyCode::BackTab, \
      KeyModifiers::SHIFT), KeyEvent::new(KeyCode::Tab, \
      KeyModifiers::SHIFT), ] { let mut matcher = \
      KeyChordMatcher::default(); let (code, modi ..." ]

(* src/keymap/unicode_tests.rs:156 *)
let unicode_aliases_conflict_across_vim_search_contexts () =
  scenario
    [ Check "for (context, action) in [(\"vim_normal\", \"move_left\"), \
      (\"vim_operator\", \"motion_left\")] { let config = \
      toml::from_str(&format!( \"[{context}]\\n{action} = \
      'Ф'\\n[vim_search]\\nforward = 'shift-ф'\" )) .unwrap(); let \
      error = RuntimeKeymap::fro ..." ]

(* src/keymap/unicode_tests.rs:176 *)
let unicode_aliases_conflict_in_chord_prefixes_and_completions () =
  scenario
    [ Check "for (left, right) in [(\"Ф x\", \"shift-ф x\"), (\"g Ф\", \"g \
      shift-ф\")] { let config = toml::from_str(&format!( \
      \"[vim_normal]\\nmove_left = '{left}'\\nmove_right = \
      '{right}'\" )) .unwrap(); let error = \
      RuntimeKeymap::from_config(&config) .expect_ ..." ]

(* src/keymap/unicode_tests.rs:189 *)
let unicode_case_folding_preserves_scalar_and_consent_boundaries () =
  scenario
    [ Check "for ch in ['İ', 'K', 'ℂ', '山'] { for modifiers in \
      [KeyModifiers::NONE, KeyModifiers::SHIFT] { let event = \
      KeyEvent::new(KeyCode::Char(ch), modifiers); assert_eq!( \
      KeyBinding::from_event(event).parts(), (event.code, modifiers) \
      ); } }";
      Check "for (ascii, unicode) in [('i', 'İ'), ('k', 'K')] { let binding \
      = KeyBinding::new(KeyCode::Char(ascii), KeyModifiers::SHIFT); \
      assert!(!binding.is_press(KeyEvent::new(KeyCode::Char(unicode), KeyModifiers::NONE))); assert!(!binding.is_press ...";
      Check "for spec in [\"Ф\", \"shift-ф\", \"K\", \"shift-K\"] { let \
      config = toml::from_str(&format!(\"[approval]\\napprove = \
      '{spec}'\")).unwrap(); let error = \
      RuntimeKeymap::from_config(&config).expect_err(\"Unicode \
      cannot grant consent\"); assert!(error.co ..." ]

(* ---- src/keymap/voice_tests.rs ---- *)

(* src/keymap/voice_tests.rs:9 *)
let voice_mute_resolves_custom_bindings_unbinding_and_visible_hints () =
  scenario
    [ Check "for (config, expected) in [ (\"\", Some(\"f9\")), \
      (\"[chat]\\ntoggle_voice_mute = 'f8'\", Some(\"f8\")), \
      (\"[chat]\\ntoggle_voice_mute = []\", None), \
      (\"[chat]\\ntoggle_voice_mute = 'ctrl-x m'\", Some(\"⌃x m\")), \
      ] { let config = toml::from_str::<TuiKeym ..." ]

(* src/keymap/voice_tests.rs:28 *)
let voice_mute_default_yields_to_existing_shortcuts_and_chord_prefixes () =
  scenario
    [ Check "for config in [ \"[editor]\\nkill_line_end = 'f9'\", \
      \"[global]\\ncopy = 'f9'\", \"[global]\\nopen_transcript = 'f9 \
      ctrl-t'\", ] { let config = \
      toml::from_str::<TuiKeymap>(config).unwrap(); let runtime = \
      RuntimeKeymap::from_config(&config).expect ...";
      Check "for (binding, conflict) in [ (\"ctrl-k\", \"kill_line_end\"), \
      (\"ctrl-c\", \"fixed.interrupt_or_quit\"), ] { let config = \
      toml::from_str::<TuiKeymap>(&format!(\"[chat]\\ntoggle_voice_mute = '{binding}'\")) .unwrap(); assert!( RuntimeKeymap::from_co ..." ]

(* src/keymap/voice_tests.rs:57 *)
let voice_mute_chord_dispatches_only_in_its_active_context () =
  scenario
    [ Setup "let config = \
      toml::from_str::<TuiKeymap>(\"[chat]\\ntoggle_voice_mute = \
      'ctrl-x m'\").unwrap();";
      Setup "let runtime = RuntimeKeymap::from_config(&config).unwrap();";
      Setup "let action = keymap_action_id(\"chat\", \
      \"toggle_voice_mute\").unwrap();";
      Setup "let mut matcher = KeyChordMatcher::default();";
      Setup "let prefix = KeyEvent::new(KeyCode::Char('x'), \
      KeyModifiers::CONTROL);";
      Setup "let completion = KeyEvent::new(KeyCode::Char('m'), \
      KeyModifiers::NONE);";
      Check "assert_eq!( matcher.advance( prefix, &runtime.chords, \
      KeymapContextSet::new(KeymapContext::Pager) ), \
      KeyChordMatch::PassThrough );";
      Setup "let contexts = KeymapContextSet::new(action.context);";
      Check "assert!(matches!( matcher.advance(prefix, &runtime.chords, \
      contexts), KeyChordMatch::Pending(_) ));";
      Check "let KeyChordMatch::Completed(dispatch) = \
      matcher.advance(completion, &runtime.chords, contexts) else { \
      panic!(\"mute chord completes\") };";
      Check "assert!(runtime.chat.toggle_voice_mute.is_pressed(dispatch));" ]

(* src/keymap/voice_tests.rs:85 *)
let voice_toggle_resolves_custom_bindings_unbinding_and_visible_hints () =
  scenario
    [ Check "for (config, expected) in [ (\"\", Some(\"f8\")), \
      (\"[chat]\\ntoggle_voice = 'f9'\", Some(\"f9\")), \
      (\"[chat]\\ntoggle_voice = []\", None), \
      (\"[chat]\\ntoggle_voice = 'f8 v'\", Some(\"f8 v\")), ] { let \
      config = toml::from_str::<TuiKeymap>(config).unwrap( ..." ]

(* src/keymap/voice_tests.rs:104 *)
let voice_toggle_default_yields_to_existing_shortcuts_and_chord_prefixes () =
  scenario
    [ Check "for config in [ \"[editor]\\nkill_line_end = 'f8'\", \
      \"[vim_search]\\nnext = 'f8'\", \"[chat]\\ntoggle_voice_mute = \
      'f8'\", \"[global]\\nopen_transcript = 'f8 t'\", ] { let \
      config = toml::from_str::<TuiKeymap>(config).unwrap(); let \
      runtime = Runtime ...";
      Check "for (binding, conflict) in [ (\"ctrl-k\", \"kill_line_end\"), \
      (\"ctrl-c\", \"fixed.interrupt_or_quit\"), (\"ctrl-t\", \
      \"open_transcript\"), #[cfg(unix)] (\"ctrl-z\", \"ctrl-z is \
      reserved for suspend\"), ] { let config = \
      toml::from_str::<TuiKeymap>(&form ..." ]

(* src/keymap/voice_tests.rs:136 *)
let global_voice_toggle_yields_to_overlay_bindings () =
  scenario
    [ Check "for (voice, overlay, conflicts, global) in [ (\"f9\", \"f9\", \
      true, true), (\"f9 v\", \"f9 v\", true, true), (\"f9\", \"f9 \
      v\", true, true), (\"f9 v\", \"f9\", true, true), (\"ctrl-5\", \
      \"ctrl-]\", true, false), (\"ctrl-5 v\", \"ctrl-]\", true, \
      false), (\"tab\", ..." ]

(* src/keymap/voice_tests.rs:176 *)
let voice_toggle_chord_dispatches_in_overview_without_an_active_voice_session () =
  scenario
    [ Setup "let config = toml::from_str::<TuiKeymap>( \
      \"[chat]\\ntoggle_voice = 'f8 v'\\n[global]\\nopen_transcript \
      = 'f8 t'\", ) .unwrap();";
      Setup "let runtime = RuntimeKeymap::from_config(&config).unwrap();";
      Setup "let mut matcher = KeyChordMatcher::default();";
      Setup "let prefix = KeyEvent::new(KeyCode::F(8), KeyModifiers::NONE);";
      Check "for contexts in [ KeymapContextSet::new(KeymapContext::List), \
      KeymapContextSet::raw_key_capture().with_voice_toggle(&runtime), ] { assert_eq!( matcher.advance(prefix, &runtime.chords, contexts), KeyChordMatch::PassThrough ); }";
      Check "for contexts in [ \
      KeymapContextSet::new(KeymapContext::Agents), \
      KeymapContextSet::default(), \
      KeymapContextSet::new(KeymapContext::Chat).with(KeymapContext::Global), ] { let contexts = contexts.with_voice_toggle(&runtime); assert!(matches ..." ]

(* src/keymap/voice_tests.rs:215 *)
let voice_toggle_reserves_text_input () =
  scenario
    [ Check "for binding in [\"v\", \"shift-v\", \"2\", \"space\"] \
      .into_iter() .chain(cfg!(windows).then_some(\"ctrl-alt-q\")) { \
      let config = \
      toml::from_str::<TuiKeymap>(&format!(\"[chat]\\ntoggle_voice = \
      '{binding}'\")).unwrap(); assert!( RuntimeKeymap::from_co ..." ]

(* ---- src/keymap_setup/capture_tests.rs ---- *)

(* src/keymap_setup/capture_tests.rs:24 *)
let capture_view () =
  scenario
    [ Setup "let (tx, rx) = unbounded_channel();";
      Setup "let view = KeymapCaptureView::new( \"list\".to_string(), \
      \"jump_top\".to_string(), KeymapEditIntent::AddAlternate, \
      KeymapCaptureMode::Chord, \"Jump Top\".to_string(), \
      \"home\".to_string(), AppEventSender::new(tx), );";
      Act "(view, rx)" ]

(* src/keymap_setup/capture_tests.rs:38 *)
let ctrl_key () =
  scenario
    [ Act "KeyEvent::new(code, KeyModifiers::CONTROL)" ]

(* src/keymap_setup/capture_tests.rs:42 *)
let capture_lines_at_width () =
  scenario
    [ Setup "let area = Rect::new( 0, 0, width, view.desired_height(width), \
      );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf);";
      Act "(0..area.height) .map(|y| { (0..area.width) .map(|x| buf[(x, \
      y)].symbol()) .collect::<String>() .trim_end() .to_owned() }) \
      .collect::<Vec<_>>() .join(\"\\n\")" ]

let all_scenarios =
  [ chat_scroll_reserves_ctrl_space_for_transcript_selection ();
    chat_scroll_bindings_respect_editor_shortcuts ();
    chat_scroll_bindings_respect_vim_search_shortcuts ();
    chat_scroll_shortcuts_are_independent_of_pager_shortcuts ();
    conflicting_contexts_report_the_first_conflict_in_validation_order ();
    new_agents_defaults_preserve_existing_custom_bindings ();
    activity_default_preserves_configured_keys_and_prefixes ();
    explicit_activity_remapping_and_unbinding_replace_all_defaults ();
    warnings_defaults_preserve_custom_keys_and_chord_prefixes ();
    agents_search_keeps_unshadowed_fallbacks ();
    consent_actions_reject_ambiguous_unicode_strokes ();
    unicode_control_bindings_remain_available_outside_consent ();
    global_find_resolves_remaps_unbinding_and_dispatch_in_main_and_activity_contexts ();
    new_find_defaults_yield_to_existing_keys_and_prefixes_but_explicit_conflicts_fail ();
    only_unreserved_right_motions_open_tasks ();
    dispatch_select ();
    select_transcript_uses_the_shared_leader_in_main_activity_and_overlay_contexts ();
    select_transcript_can_be_remapped_or_unbound ();
    default_select_suffix_yields_but_explicit_conflicts_fail ();
    built_in_aliases_preserve_primary_hints_and_startup_validity ();
    shifted_unicode_config_matches_terminal_events_and_capture ();
    unicode_matching_aliases_deduplicate_and_conflict_consistently ();
    reserved_shift_tab_rejects_configured_chords_and_leader ();
    built_in_sidebar_shift_tab_completes_for_both_terminal_encodings ();
    unicode_aliases_conflict_across_vim_search_contexts ();
    unicode_aliases_conflict_in_chord_prefixes_and_completions ();
    unicode_case_folding_preserves_scalar_and_consent_boundaries ();
    voice_mute_resolves_custom_bindings_unbinding_and_visible_hints ();
    voice_mute_default_yields_to_existing_shortcuts_and_chord_prefixes ();
    voice_mute_chord_dispatches_only_in_its_active_context ();
    voice_toggle_resolves_custom_bindings_unbinding_and_visible_hints ();
    voice_toggle_default_yields_to_existing_shortcuts_and_chord_prefixes ();
    global_voice_toggle_yields_to_overlay_bindings ();
    voice_toggle_chord_dispatches_in_overview_without_an_active_voice_session ();
    voice_toggle_reserves_text_input ();
    capture_view ();
    ctrl_key ();
    capture_lines_at_width () ]

(* ---- executable semantic pins ---- *)
(* Consent ASCII guard (keymap consent_tests.rs):
   non-ASCII strokes are rejected for consent actions
   with the verbatim wording, ASCII strokes pass, and
   the consent action table is exactly the upstream
   eight (global submit/queue resolve to composer). *)
let keymap_conflict_voice_pin =
  let module K = Codex_keymap_conflict_validation in
  List.length K.consent_actions = 8
  && List.mem ("composer", "submit") K.consent_actions
  && List.mem ("approval", "approve_for_session")
       K.consent_actions
  && (match
        K.consent_ascii_guard ~path:"tui.keymap.composer.submit"
          [ K.ctrl "\xd1\x81" ]
      with
      | Error msg ->
          let needle = "non-ASCII" in
          let rec find i =
            i + String.length needle <= String.length msg
            && (String.sub msg i (String.length needle) = needle
                || find (i + 1))
          in
          find 0
      | Ok () -> false)
  && K.consent_ascii_guard ~path:"tui.keymap.list.accept"
       [ K.alt "y" ]
     = Ok ()
  && K.normalized_parts (K.ctrl "5") = K.ctrl "]"
