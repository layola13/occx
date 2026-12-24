(* Chat-composer skill and plugin mention checks: body transcription.
   Upstream: src/bottom_pane/chat_composer.rs
   at 52baeae (52 declarations), as ordered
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

(* ---- src/bottom_pane/chat_composer.rs ---- *)

(* src/bottom_pane/chat_composer.rs:7021 *)
let test_skill_metadata () =
  scenario
    [ Act "SkillMetadata { name: name.to_string(), description: \"Example \
      skill used in tests.\".to_string(), short_description: None, \
      interface: None, dependencies: None, path: \
      test_path_buf(&format!(\"/tmp/{name}/SKILL.md\")).abs().into(), \
      scope: cra ..." ]

(* src/bottom_pane/chat_composer.rs:7035 *)
let test_skill_binding () =
  scenario
    [ Act "MentionBinding { sigil: '$', mention: name.to_string(), path: \
      test_path_buf(&format!(\"/tmp/{name}/SKILL.md\")) .abs() \
      .display() .to_string(), }" ]

(* src/bottom_pane/chat_composer.rs:7046 *)
let test_plugin_binding () =
  scenario
    [ Act "MentionBinding { sigil: '@', mention: name.to_string(), path: \
      format!(\"plugin://{name}@test\"), }" ]

(* src/bottom_pane/chat_composer.rs:7054 *)
let test_plugin_summary () =
  scenario
    [ Act "PluginCapabilitySummary { config_name: format!(\"{name}@test\"), \
      display_name: name.to_string(), plugin_namespace: None, \
      description: Some(description.to_string()), has_skills: false, \
      mcp_server_names: vec![name.to_string()], app_connector ..." ]

(* src/bottom_pane/chat_composer.rs:7066 *)
let configure_partially_bound_skill_mentions () =
  scenario
    [ Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"unbound-skill\")]));";
      Act "composer.set_text_content_with_mention_bindings( \"$unbound-skill \
      $bound-skill continue\".to_string(), Vec::new(), Vec::new(), \
      vec![test_skill_binding(\"bound-skill\")], );";
      Act "composer.draft.textarea.set_cursor(\"$unbound-skill \".len());";
      Act "composer.sync_popups();" ]

(* src/bottom_pane/chat_composer.rs:7079 *)
let configure_bound_skill_left_of_unbound_skill () =
  scenario
    [ Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"unbound-skill\")]));";
      Act "composer.set_text_content_with_mention_bindings( \
      \"$bound-skill$unbound-skill\".to_string(), Vec::new(), \
      Vec::new(), vec![test_skill_binding(\"bound-skill\")], );";
      Act "composer.draft.textarea.set_cursor(\"$bound-skill\".len());";
      Act "composer.sync_popups();" ]

(* src/bottom_pane/chat_composer.rs:7091 *)
let configure_skill_target_between_bound_mentions () =
  scenario
    [ Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"other\")]));";
      Act "composer.set_text_content_with_mention_bindings( \"$bound1 $oth \
      $bound2\".to_string(), Vec::new(), Vec::new(), \
      vec![test_skill_binding(\"bound1\"), \
      test_skill_binding(\"bound2\")], );";
      Act "composer .draft .textarea \
      .replace_range(\"$bound1\".len()..\"$bound1 \".len(), \"\");";
      Act "composer .draft .textarea \
      .replace_range(\"$bound1$oth\".len()..\"$bound1$oth \".len(), \
      \"\");";
      Act "composer.draft.textarea.set_cursor(\"$bound1$o\".len());";
      Act "composer.sync_popups();" ]

(* src/bottom_pane/chat_composer.rs:7111 *)
let configure_skill_mention_with_trailing_space () =
  scenario
    [ Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"figma\")]));";
      Setup "let text = \"$figma \";";
      Act "composer.set_text_content(text.to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(text.len());";
      Act "composer.sync_popups();" ]

(* src/bottom_pane/chat_composer.rs:7119 *)
let configure_bound_plugin_left_of_unbound_plugin () =
  scenario
    [ Act "composer.set_mentions_v2_enabled( true);";
      Act "composer.set_plugin_mentions(Some(vec![test_plugin_summary( \
      \"other\", \"Plugin used to test adjacent mention targeting.\", \
      )]));";
      Act "composer.set_text_content_with_mention_bindings( \
      \"@sample@other\".to_string(), Vec::new(), Vec::new(), \
      vec![test_plugin_binding(\"sample\")], );";
      Act "composer.draft.textarea.set_cursor(\"@sample\".len());";
      Act "composer.sync_popups();" ]

(* src/bottom_pane/chat_composer.rs:7135 *)
let configure_unbound_plugin_left_of_bound_plugin () =
  scenario
    [ Act "composer.set_mentions_v2_enabled( true);";
      Act "composer.set_plugin_mentions(Some(vec![test_plugin_summary( \
      \"left\", \"Plugin used to test bound mention fallback.\", )]));";
      Act "composer.set_text_content_with_mention_bindings( \"@left \
      @bound\".to_string(), Vec::new(), Vec::new(), \
      vec![test_plugin_binding(\"bound\")], );";
      Act "composer.draft.textarea.set_cursor(\"@left \".len());";
      Act "composer.sync_popups();" ]

(* src/bottom_pane/chat_composer.rs:7151 *)
let configure_plugin_target_between_bound_mentions () =
  scenario
    [ Act "composer.set_mentions_v2_enabled( true);";
      Act "composer.set_plugin_mentions(Some(vec![test_plugin_summary( \
      \"other\", \"Plugin used to test middle mention targeting.\", \
      )]));";
      Act "composer.set_text_content_with_mention_bindings( \"@bound1 @oth \
      @bound2\".to_string(), Vec::new(), Vec::new(), \
      vec![test_plugin_binding(\"bound1\"), \
      test_plugin_binding(\"bound2\")], );";
      Act "composer .draft .textarea \
      .replace_range(\"@bound1\".len()..\"@bound1 \".len(), \"\");";
      Act "composer .draft .textarea \
      .replace_range(\"@bound1@oth\".len()..\"@bound1@oth \".len(), \
      \"\");";
      Act "composer.draft.textarea.set_cursor(\"@bound1@o\".len());";
      Act "composer.sync_popups();" ]

(* src/bottom_pane/chat_composer.rs:7176 *)
let skill_popup_targets_unbound_mention_left_of_bound_mention () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "configure_partially_bound_skill_mentions(&mut composer);";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!( composer.current_text(), \"$unbound-skill \
      $bound-skill continue\" );";
      Check "assert_eq!( composer.mention_bindings(), vec![ \
      test_skill_binding(\"unbound-skill\"), \
      test_skill_binding(\"bound-skill\"), ] );";
      Act "composer.insert_str(\"foo\");";
      Check "assert_eq!( composer.current_text(), \"$unbound-skill foo \
      $bound-skill continue\" );" ]

(* src/bottom_pane/chat_composer.rs:7201 *)
let skill_popup_targets_unbound_mention_left_of_bound_mention_snapshot () =
  scenario
    [ Act "snapshot_composer_state( \
      \"skill_popup_targets_unbound_mention_left_of_bound_mention\", \
      false, configure_partially_bound_skill_mentions, );" ]

(* src/bottom_pane/chat_composer.rs:7210 *)
let skill_popup_prefers_confirmed_selections_within_match_tier () =
  scenario
    [ Setup "let home = tempfile::tempdir().expect(\"temporary home\");";
      Setup "let cache = home .path() \
      .join(codex_core_plugins::store::PLUGINS_CACHE_DIR);";
      Act "#[cfg(unix)] { let target = home.path().join(\"plugin-cache\"); \
      std::fs::create_dir(&target).unwrap(); \
      std::fs::create_dir(cache.parent().unwrap()).unwrap(); \
      std::os::unix::fs::symlink(target, &cache).unwrap(); } \
      #[cfg(not(unix))] std::fs: ...";
      Setup "let old_path = \
      cache.join(\"example/tools/1.0.0/skills/status/SKILL.md\");";
      Act "std::fs::write( home.path().join(\"mention_usage.json\"), \
      serde_json::to_vec(&[old_path]).unwrap(), ) .unwrap();";
      Setup "let current_path = dunce::canonicalize(cache) .unwrap() \
      .join(\"example/tools/2.0.0/skills/status/SKILL.md\");";
      Setup "let status = SkillMetadata { path: \
      codex_utils_path_uri::PathUri::from_host_native_path(current_path) \
      .unwrap() .into(), ..test_skill_metadata(\"status\") };";
      Check "snapshot_composer_state( \
      \"skill_popup_prefers_confirmed_selections_within_match_tier\", \
      false, |composer| { composer.picker_usage = PickerUsage::load( \
      home.path(), codex_config::types::HistoryPersistence::SaveAll, ); \
      composer.set_skill_me ..." ]

(* src/bottom_pane/chat_composer.rs:7277 *)
let skill_popup_targets_unbound_mention_right_of_adjacent_bound_mention_snapshot () =
  scenario
    [ Act "snapshot_composer_state( \
      \"skill_popup_targets_unbound_mention_right_of_adjacent_bound_mention\", \
      false, configure_bound_skill_left_of_unbound_skill, );" ]

(* src/bottom_pane/chat_composer.rs:7286 *)
let skill_popup_falls_back_from_bound_skill_with_path_suffix_snapshot () =
  scenario
    [ Act "snapshot_composer_state( \
      \"skill_popup_falls_back_from_bound_skill_with_path_suffix\", \
      false, |composer| { \
      composer.set_skill_mentions(Some(vec![test_skill_metadata(\"left\")])); \
      composer.set_text_content_with_mention_bindings( \"$left $bound \
      ..." ]

(* src/bottom_pane/chat_composer.rs:7305 *)
let skill_popup_closes_after_trailing_space_snapshot () =
  scenario
    [ Act "snapshot_composer_state( \
      \"skill_popup_closes_after_trailing_space\", false, \
      configure_skill_mention_with_trailing_space, );" ]

(* src/bottom_pane/chat_composer.rs:7314 *)
let unified_mention_popup_falls_back_from_bound_plugin_on_right_snapshot () =
  scenario
    [ Act "snapshot_composer_state( \
      \"unified_mention_popup_falls_back_from_bound_plugin_on_right\", \
      false, configure_unbound_plugin_left_of_bound_plugin, );" ]

(* src/bottom_pane/chat_composer.rs:7323 *)
let adjacent_plugin_completion_inserts_separator_snapshot () =
  scenario
    [ Act "snapshot_composer_state( \
      \"adjacent_plugin_completion_inserts_separator\", false, \
      |composer| { \
      configure_bound_plugin_left_of_unbound_plugin(composer); let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE)); } ..." ]

(* src/bottom_pane/chat_composer.rs:7336 *)
let skill_completion_replaces_only_middle_adjacent_target () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "configure_skill_target_between_bound_mentions(&mut composer);";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.current_text(), \"$bound1 $other $bound2\");";
      Check "assert_eq!( composer.mention_bindings(), vec![ \
      test_skill_binding(\"bound1\"), test_skill_binding(\"other\"), \
      test_skill_binding(\"bound2\"), ] );" ]

(* src/bottom_pane/chat_composer.rs:7354 *)
let unified_completion_replaces_only_middle_adjacent_target () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "configure_plugin_target_between_bound_mentions(&mut composer);";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.current_text(), \"@bound1 @other @bound2\");";
      Check "assert_eq!( composer.mention_bindings(), vec![ \
      test_plugin_binding(\"bound1\"), test_plugin_binding(\"other\"), \
      test_plugin_binding(\"bound2\"), ] );" ]

(* src/bottom_pane/chat_composer.rs:7372 *)
let skill_popup_falls_back_from_shell_variable_to_skill_on_right () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"rustdoc\")]));";
      Act "composer.set_text_content(\"$HOME $rustdoc\".to_string(), \
      Vec::new(), Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"$HOME \".len());";
      Act "composer.sync_popups();";
      Setup "let ActivePopup::Skill(popup) = &composer.popups.active else { \
      panic!(\"expected skill popup to fall back to the right token\"); \
      };";
      Check "assert_eq!( popup .selected_mention() .expect(\"expected rustdoc \
      selection\") .insert_text, \"$rustdoc\" );" ]

(* src/bottom_pane/chat_composer.rs:7392 *)
let file_popup_ignores_shell_positional_parameter_snapshot () =
  scenario
    [ Check "snapshot_composer_state( \
      \"file_popup_ignores_shell_positional_parameter\", false, \
      |composer| { \
      composer.set_skill_mentions(Some(vec![test_skill_metadata(\"available\")])); \
      composer.set_text_content(\"@src $1_suffix\".to_string(), \
      Vec::new(),  ..." ]

(* src/bottom_pane/chat_composer.rs:7408 *)
let file_popup_ignores_bare_shell_parameter_with_matching_skill_snapshot () =
  scenario
    [ Check "snapshot_composer_state( \
      \"file_popup_ignores_bare_shell_parameter_with_matching_skill\", \
      false, |composer| { \
      composer.set_skill_mentions(Some(vec![test_skill_metadata(\"_tool\")])); \
      composer.set_text_content(\"@src $_\".to_string(), Vec::new( ..." ]

(* src/bottom_pane/chat_composer.rs:7424 *)
let file_popup_ignores_definite_shell_parameters_with_matching_skills () =
  scenario
    [ Check "for (query, skill_name) in [(\"12\", \"12factor\"), (\"-\", \
      \"-tool\")] { let (mut composer, _rx) = new_test_composer(); \
      composer.set_skill_mentions(Some(vec![test_skill_metadata(skill_name)])); \
      composer.set_text_content(format!(\"@src ${query}\") ..." ]

(* src/bottom_pane/chat_composer.rs:7437 *)
let skill_popup_accepts_loaded_hyphen_leading_skill_name () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"-tool\")]));";
      Act "composer.set_text_content(\"$-t\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"$-t\".len());";
      Act "composer.sync_popups();";
      Setup "let ActivePopup::Skill(popup) = &composer.popups.active else { \
      panic!(\"expected skill popup for -tool\"); };";
      Check "assert_eq!( popup .selected_mention() .expect(\"expected -tool \
      selection\") .insert_text, \"$-tool\" );" ]

(* src/bottom_pane/chat_composer.rs:7457 *)
let file_popup_ignores_unbindable_qualified_skill_snapshot () =
  scenario
    [ Check "snapshot_composer_state( \
      \"file_popup_ignores_unbindable_qualified_skill\", false, \
      |composer| { \
      composer.set_skill_mentions(Some(vec![test_skill_metadata(\"1plugin:deploy\")])); \
      composer.set_text_content(\"@src $1plugin:d\".to_string(), Vec::n \
      ..." ]

(* src/bottom_pane/chat_composer.rs:7473 *)
let skill_popup_preserves_normal_target_after_ambiguous_probe_snapshot () =
  scenario
    [ Check "snapshot_composer_state( \
      \"skill_popup_preserves_normal_target_after_ambiguous_probe\", \
      false, |composer| { \
      composer.set_skill_mentions(Some(vec![test_skill_metadata(\"plugin:deploy\")])); \
      composer.set_text_content(\"$1x $plugin:d\".to_string( ..." ]

(* src/bottom_pane/chat_composer.rs:7498 *)
let mention_target_prebuilds_catalog_only_for_ambiguous_query () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"1password\")]));";
      Act "composer.set_text_content(\"$normal\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"$normal\".len());";
      Setup "let normal_target = composer .current_mention_target() \
      .expect(\"expected normal mention target\");";
      Check "assert!(normal_target.prebuilt_mentions.is_none());";
      Act "composer.set_text_content(\"$1p\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"$1p\".len());";
      Setup "let ambiguous_target = composer .current_mention_target() \
      .expect(\"expected ambiguous mention target\");";
      Check "assert_eq!( ambiguous_target.prebuilt_mentions.map(|mentions| { \
      mentions .into_iter() .map(|mention| mention.display_name) \
      .collect::<Vec<_>>() }), Some(vec![\"1password\".to_string()]) );" ]

(* src/bottom_pane/chat_composer.rs:7526 *)
let skill_popup_accepts_digit_leading_skill_snapshot () =
  scenario
    [ Check "snapshot_composer_state( \
      \"skill_popup_accepts_digit_leading_skill\", false, |composer| { \
      composer.set_skill_mentions(Some(vec![test_skill_metadata(\"1password\")])); \
      composer.set_text_content(\"$1p\".to_string(), Vec::new(), \
      Vec::new()); comp ..." ]

(* src/bottom_pane/chat_composer.rs:7542 *)
let skill_popup_does_not_fuzzy_match_shell_variable_snapshot () =
  scenario
    [ Check "snapshot_composer_state( \
      \"skill_popup_does_not_fuzzy_match_shell_variable\", false, \
      |composer| { \
      composer.set_skill_mentions(Some(vec![test_skill_metadata(\"home\")])); \
      composer.set_text_content(\"$HOME\".to_string(), Vec::new(), \
      Vec::new()); ..." ]

(* src/bottom_pane/chat_composer.rs:7558 *)
let skill_popup_preserves_loaded_shell_like_skill_at_separator () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_skill_mentions(Some(vec![ \
      test_skill_metadata(\"1password\"), \
      test_skill_metadata(\"rustdoc\"), ]));";
      Act "composer.set_text_content(\"$1p $rustdoc\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"$1p \".len());";
      Act "composer.sync_popups();";
      Setup "let ActivePopup::Skill(popup) = &composer.popups.active else { \
      panic!(\"expected the left shell-like skill popup\"); };";
      Check "assert_eq!( popup .selected_mention() .expect(\"expected \
      1password selection\") .insert_text, \"$1password\" );" ]

(* src/bottom_pane/chat_composer.rs:7581 *)
let legacy_file_popup_falls_back_when_right_skill_is_unavailable () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_text_content(\"@src $missing\".to_string(), \
      Vec::new(), Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"@src \".len());";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, ActivePopup::File(_)));" ]

(* src/bottom_pane/chat_composer.rs:7591 *)
let unified_popup_falls_back_when_right_skill_is_unavailable () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_mentions_v2_enabled( true);";
      Act "composer.set_text_content(\"@src $missing\".to_string(), \
      Vec::new(), Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"@src \".len());";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::MentionV2(_)));" ]

(* src/bottom_pane/chat_composer.rs:7602 *)
let skill_popup_falls_back_when_right_at_mention_is_bound () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"old\")]));";
      Act "composer.set_text_content_with_mention_bindings( \"$old \
      @bound\".to_string(), Vec::new(), Vec::new(), vec![MentionBinding \
      { sigil: '@', mention: \"bound\".to_string(), path: \
      \"plugin://bound@test\".to_string(), }], );";
      Act "composer.draft.textarea.set_cursor(\"$old \".len());";
      Act "composer.sync_popups();";
      Setup "let ActivePopup::Skill(popup) = &composer.popups.active else { \
      panic!(\"expected the left skill popup\"); };";
      Check "assert_eq!( popup .selected_mention() .expect(\"expected old \
      skill selection\") .insert_text, \"$old\" );" ]

(* src/bottom_pane/chat_composer.rs:7631 *)
let legacy_popup_prefers_right_at_token_over_left_skill () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"old\")]));";
      Act "composer.set_text_content(\"$old @new\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"$old \".len());";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, ActivePopup::File(_)));" ]

(* src/bottom_pane/chat_composer.rs:7642 *)
let unified_popup_prefers_right_skill_over_left_at_token () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_mentions_v2_enabled( true);";
      Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"new\")]));";
      Act "composer.set_text_content(\"@old $new\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"@old \".len());";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, ActivePopup::Skill(_)));" ]

(* src/bottom_pane/chat_composer.rs:7654 *)
let skill_popup_closes_at_plain_text_after_whitespace () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"old\")]));";
      Act "composer.set_text_content(\"$old word\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"$old \".len());";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));" ]

(* src/bottom_pane/chat_composer.rs:7665 *)
let skill_popup_closes_between_spaces_before_plain_text_snapshot () =
  scenario
    [ Check "snapshot_composer_state( \
      \"skill_popup_closes_between_spaces_before_plain_text\", false, \
      |composer| { \
      composer.set_skill_mentions(Some(vec![test_skill_metadata(\"old\")])); \
      composer.set_text_content(\"$old word\".to_string(), Vec::new(), \
      Vec:: ..." ]

(* src/bottom_pane/chat_composer.rs:7680 *)
let assert_typed_skill_prefix_starts_new_mention () =
  scenario
    [ Setup "let (mut composer, _rx) = new_test_composer();";
      Act "composer.set_skill_mentions(Some(vec![test_skill_metadata(\"rustdoc\")]));";
      Act "composer.set_text_content(\"$simplify-code\".to_string(), \
      Vec::new(), Vec::new());";
      Act "composer.draft.textarea.set_cursor( 0);";
      Act "composer.insert_str(inserted);";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert_eq!(composer.current_text(), \"$rustdoc $simplify-code\");";
      Check "assert_eq!( composer.mention_bindings(), \
      vec![test_skill_binding(\"rustdoc\")] );" ]

(* src/bottom_pane/chat_composer.rs:7697 *)
let typing_empty_skill_prefix_before_existing_skill_starts_new_mention () =
  scenario
    [ Check "assert_typed_skill_prefix_starts_new_mention(\"$\");" ]

(* src/bottom_pane/chat_composer.rs:7702 *)
let typing_partial_skill_prefix_before_existing_skill_starts_new_mention () =
  scenario
    [ Check "assert_typed_skill_prefix_starts_new_mention(\"$r\");" ]

(* src/bottom_pane/chat_composer.rs:7707 *)
let set_skill_mentions_refreshes_open_mention_popup () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_text_content(\"$\".to_string(), Vec::new(), \
      Vec::new());";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));";
      Setup "let skill_path = test_path_buf(\"/tmp/skill/SKILL.md\").abs();";
      Act "composer.set_skill_mentions(Some(vec![SkillMetadata { name: \
      \"codex\".to_string(), description: \"Primary personal Codex repo \
      skill.\".to_string(), short_description: None, interface: None, \
      dependencies: None, path: skill_path.clone().into() ...";
      Setup "let ActivePopup::Skill(popup) = &composer.popups.active else { \
      panic!(\"expected mention popup to open after skills update\"); };";
      Setup "let mention = popup .selected_mention() .expect(\"expected skill \
      mention to be selected\");";
      Check "assert_eq!(mention.insert_text, \"$codex\".to_string());";
      Check "assert_eq!(mention.path, Some(skill_path.display().to_string()));" ]

(* src/bottom_pane/chat_composer.rs:7744 *)
let mention_items_keep_direct_skills_and_apps_with_unified_mentions () =
  scenario
    [ Setup "let skill_path = \
      test_path_buf(\"/tmp/repo/google-calendar/SKILL.md\").abs();";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Act "composer.set_connectors_enabled( true);";
      Act "composer.set_text_content(\"$goog\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.set_skill_mentions(Some(vec![SkillMetadata { name: \
      \"google-calendar:availability\".to_string(), description: \"Find \
      availability and plan event changes\".to_string(), \
      short_description: None, interface: Some(SkillInterface { displa \
      ...";
      Act "composer.set_plugin_mentions(Some(vec![PluginCapabilitySummary { \
      config_name: \"google-calendar@debug\".to_string(), display_name: \
      \"Google Calendar\".to_string(), plugin_namespace: None, \
      description: Some( \"Connect Google Calendar for sched ...";
      Act "composer.set_connector_mentions(Some(ConnectorsSnapshot { \
      connectors: vec![AppInfo { id: \"google_calendar\".to_string(), \
      name: \"Google Calendar\".to_string(), description: Some(\"Look up \
      events and availability\".to_string()), logo_url: None ...";
      Setup "let mentions = composer.mention_items();";
      Check "assert_eq!(mentions.len(), 3);";
      Check "assert_eq!(mentions[0].category_tag, \
      Some(\"[Skill]\".to_string()));";
      Check "assert_eq!(mentions[0].path, \
      Some(skill_path.display().to_string()));";
      Check "assert_eq!(mentions[0].display_name, \"Google \
      Calendar\".to_string());";
      Check "assert_eq!(mentions[1].category_tag, \
      Some(\"[Plugin]\".to_string()));";
      Check "assert_eq!( mentions[1].path, \
      Some(\"plugin://google-calendar@debug\".to_string()) );";
      Check "assert_eq!(mentions[2].category_tag, \
      Some(\"[App]\".to_string()));";
      Check "assert_eq!(mentions[2].path, \
      Some(\"app://google_calendar\".to_string()));";
      Act "composer.set_mentions_v2_enabled( true);";
      Check "assert_eq!( composer .mention_items() .into_iter() .map(|mention| \
      (mention.insert_text, mention.path)) .collect::<Vec<_>>(), vec![ ( \
      \"$google-calendar:availability\".to_string(), \
      Some(skill_path.display().to_string()), ), ( \"$google-calen ..." ]

(* src/bottom_pane/chat_composer.rs:7843 *)
let plugin_mention_popup_snapshot () =
  scenario
    [ Act "snapshot_composer_state( \"plugin_mention_popup\", false, \
      |composer| { composer.set_text_content(\"$sa\".to_string(), \
      Vec::new(), Vec::new()); \
      composer.set_plugin_mentions(Some(vec![PluginCapabilitySummary { \
      config_name: \"sample@test\".to_str ..." ]

(* src/bottom_pane/chat_composer.rs:7874 *)
let task_mention_popup_and_selected_composer_snapshots () =
  scenario
    [ Check "for selected in [false, true] { snapshot_composer_state( if \
      selected { \"task_mention_selected_composer\" } else { \
      \"task_mention_popup\" }, false, |composer| { \
      composer.set_mentions_v2_enabled( true); \
      composer.set_task_mentions_enabled( tru ..." ]

(* src/bottom_pane/chat_composer.rs:7930 *)
let cloud_picker_queries_refresh_even_with_empty_catalog () =
  scenario
    [ Setup "let (mut composer, mut rx) = new_test_composer();";
      Act "composer.set_mentions_v2_enabled( true);";
      Act "composer.set_cloud_plugin_refresh( true);";
      Check "for sigil in [\"@\", \"@\", \"$\", \"$\"] { \
      composer.insert_str(sigil); composer.insert_str(\"cal\"); \
      composer.set_plugin_mentions(Some(Vec::new())); let count = \
      std::iter::from_fn(|| rx.try_recv().ok()) .filter(|event| \
      matches!(event, AppEvent::R ..." ]

(* src/bottom_pane/chat_composer.rs:7947 *)
let bare_unified_mention_resets_an_inherited_file_search () =
  scenario
    [ Setup "let (mut composer, mut rx) = new_test_composer();";
      Act "composer.set_mentions_v2_enabled( true);";
      Act "composer.insert_str(\"@\");";
      Check "assert!(matches!( rx.try_recv(), \
      Ok(AppEvent::StartFileSearch(query)) if query.is_empty() ));";
      Act "composer.insert_str(\"s\");";
      Check "assert!(matches!( rx.try_recv(), \
      Ok(AppEvent::StartFileSearch(query)) if query == \"s\" ));" ]

(* src/bottom_pane/chat_composer.rs:7965 *)
let reopening_identical_unified_mention_restarts_file_search () =
  scenario
    [ Setup "let (mut composer, mut rx) = new_test_composer();";
      Act "composer.set_mentions_v2_enabled( true);";
      Act "composer.set_text_content(\"@foo @foo\".to_string(), Vec::new(), \
      Vec::new());";
      Act "composer.draft.textarea.set_cursor(\"@f\".len());";
      Act "composer.sync_popups();";
      Check "assert!(matches!( rx.try_recv(), \
      Ok(AppEvent::StartFileSearch(query)) if query.is_empty() ));";
      Check "assert!(matches!( rx.try_recv(), \
      Ok(AppEvent::StartFileSearch(query)) if query == \"foo\" ));";
      Act "composer.on_file_search_result(\"foo\".to_string(), Vec::new());";
      Setup "let _ = composer.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert!(matches!(composer.popups.active, ActivePopup::None));";
      Check "assert!(matches!( rx.try_recv(), \
      Ok(AppEvent::StartFileSearch(query)) if query.is_empty() ));";
      Check "assert!(composer.popups.current_file_query.is_none());";
      Act "composer.draft.textarea.set_cursor(\"@foo @foo\".len());";
      Act "composer.sync_popups();";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::MentionV2(_)));";
      Setup "let queries = std::iter::from_fn(|| rx.try_recv().ok()) \
      .filter_map(|event| match event { AppEvent::StartFileSearch(query) \
      => Some(query), _ => None, }) .collect::<Vec<_>>();";
      Check "assert_eq!(queries, vec![String::new(), \"foo\".to_string()]);" ]

(* src/bottom_pane/chat_composer.rs:8002 *)
let restored_unified_mention_restarts_file_search () =
  scenario
    [ Setup "let (mut composer, mut rx) = new_test_composer();";
      Act "composer.set_mentions_v2_enabled( true);";
      Act "composer.set_text_content(\"@foo\".to_string(), Vec::new(), \
      Vec::new());";
      Check "assert!(matches!(composer.popups.active, \
      ActivePopup::MentionV2(_)));";
      Act "composer.set_task_mentions_enabled( false);";
      Setup "let queries = std::iter::from_fn(|| rx.try_recv().ok()) \
      .filter_map(|event| match event { AppEvent::StartFileSearch(query) \
      => Some(query), _ => None, }) .collect::<Vec<_>>();";
      Check "assert_eq!(queries, [\"\", \"foo\", \"foo\"]);" ]

(* src/bottom_pane/chat_composer.rs:8020 *)
let mention_popup_type_prefixes_snapshot () =
  scenario
    [ Act "snapshot_composer_state_with_width( \
      \"mention_popup_type_prefixes\", 72, false, |composer| { \
      composer.set_mentions_v2_enabled( true); \
      composer.set_connectors_enabled( true); \
      composer.set_text_content(\"$goog\".to_string(), Vec::new(), \
      Vec::n ..." ]

(* src/bottom_pane/chat_composer.rs:8087 *)
let shortcut_overlay_persists_while_task_running () =
  scenario
    [ Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let sender = AppEventSender::new(tx);";
      Setup "let mut composer = ChatComposer::new( true, sender, false, \"Ask \
      Codex to do anything\".to_string(), false, );";
      Setup "let _ = \
      composer.handle_key_event(KeyEvent::new(KeyCode::Char('?'), \
      KeyModifiers::NONE));";
      Check "assert!(composer.shortcut_overlay_visible());";
      Act "composer.set_task_running( true);";
      Check "assert!(composer.shortcut_overlay_visible());" ]

let all_scenarios =
  [ test_skill_metadata ();
    test_skill_binding ();
    test_plugin_binding ();
    test_plugin_summary ();
    configure_partially_bound_skill_mentions ();
    configure_bound_skill_left_of_unbound_skill ();
    configure_skill_target_between_bound_mentions ();
    configure_skill_mention_with_trailing_space ();
    configure_bound_plugin_left_of_unbound_plugin ();
    configure_unbound_plugin_left_of_bound_plugin ();
    configure_plugin_target_between_bound_mentions ();
    skill_popup_targets_unbound_mention_left_of_bound_mention ();
    skill_popup_targets_unbound_mention_left_of_bound_mention_snapshot ();
    skill_popup_prefers_confirmed_selections_within_match_tier ();
    skill_popup_targets_unbound_mention_right_of_adjacent_bound_mention_snapshot ();
    skill_popup_falls_back_from_bound_skill_with_path_suffix_snapshot ();
    skill_popup_closes_after_trailing_space_snapshot ();
    unified_mention_popup_falls_back_from_bound_plugin_on_right_snapshot ();
    adjacent_plugin_completion_inserts_separator_snapshot ();
    skill_completion_replaces_only_middle_adjacent_target ();
    unified_completion_replaces_only_middle_adjacent_target ();
    skill_popup_falls_back_from_shell_variable_to_skill_on_right ();
    file_popup_ignores_shell_positional_parameter_snapshot ();
    file_popup_ignores_bare_shell_parameter_with_matching_skill_snapshot ();
    file_popup_ignores_definite_shell_parameters_with_matching_skills ();
    skill_popup_accepts_loaded_hyphen_leading_skill_name ();
    file_popup_ignores_unbindable_qualified_skill_snapshot ();
    skill_popup_preserves_normal_target_after_ambiguous_probe_snapshot ();
    mention_target_prebuilds_catalog_only_for_ambiguous_query ();
    skill_popup_accepts_digit_leading_skill_snapshot ();
    skill_popup_does_not_fuzzy_match_shell_variable_snapshot ();
    skill_popup_preserves_loaded_shell_like_skill_at_separator ();
    legacy_file_popup_falls_back_when_right_skill_is_unavailable ();
    unified_popup_falls_back_when_right_skill_is_unavailable ();
    skill_popup_falls_back_when_right_at_mention_is_bound ();
    legacy_popup_prefers_right_at_token_over_left_skill ();
    unified_popup_prefers_right_skill_over_left_at_token ();
    skill_popup_closes_at_plain_text_after_whitespace ();
    skill_popup_closes_between_spaces_before_plain_text_snapshot ();
    assert_typed_skill_prefix_starts_new_mention ();
    typing_empty_skill_prefix_before_existing_skill_starts_new_mention ();
    typing_partial_skill_prefix_before_existing_skill_starts_new_mention ();
    set_skill_mentions_refreshes_open_mention_popup ();
    mention_items_keep_direct_skills_and_apps_with_unified_mentions ();
    plugin_mention_popup_snapshot ();
    task_mention_popup_and_selected_composer_snapshots ();
    cloud_picker_queries_refresh_even_with_empty_catalog ();
    bare_unified_mention_resets_an_inherited_file_search ();
    reopening_identical_unified_mention_restarts_file_search ();
    restored_unified_mention_restarts_file_search ();
    mention_popup_type_prefixes_snapshot ();
    shortcut_overlay_persists_while_task_running () ]

(* ---- executable semantic pins ---- *)
(* Mention popup trigger shape (chat_composer.rs skill /
   plugin mention tests): @ and $ open mention popups,
   plain text does not. *)
let composer_skill_plugin_pin =
  let module M = Codex_mentions in
  (match M.detect ~text:"use $rev" ~cursor:8 with
   | Some t -> t.M.kind = M.Skill_popup && t.M.query = "rev"
   | None -> false)
  && (match M.detect ~text:"mail a@b" ~cursor:8 with
      | Some t -> t.M.query = "b"
      | None -> true)
  && M.detect ~text:"plain text" ~cursor:10 = None
