(* codex external editor footer checks: body transcription.
   Upstream: external-editor resolution/directory policy and footer hint/selection tests
   at 52baeae (29 declarations), as ordered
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

(* ---- src/external_editor.rs ---- *)

(* src/external_editor.rs:243 *)
let envguard_decl =
  "struct EnvGuard { visual, editor }"

(* src/external_editor.rs:264 *)
let restore_env () =
  scenario
    [ Act "match value { Some(val) => unsafe { env::set_var(key, val) }, None \
             => unsafe { env::remove_var(key) }, }" ]

(* src/external_editor.rs:273 *)
let resolve_editor_prefers_visual () =
  scenario
    [ Setup "let _guard = EnvGuard::new();";
      Act "unsafe { env::set_var(\"VISUAL\", \"vis\"); env::set_var(\"EDITOR \
            \", \"ed\"); }";
      Setup "let cmd = resolve_editor_command().unwrap();";
      Check "assert_eq!(cmd, vec![\"vis\".to_string()]);" ]

(* src/external_editor.rs:285 *)
let resolve_editor_errors_when_unset () =
  scenario
    [ Setup "let _guard = EnvGuard::new();";
      Act "unsafe { env::remove_var(\"VISUAL\"); env::remove_var(\"EDITOR\"); \
             }";
      Check "assert!(matches!( resolve_editor_command(), Err(EditorError::Missi \
            ngEditor) ));" ]

(* src/external_editor.rs:299 *)
let run_editor_returns_updated_content () =
  scenario
    [ Setup "let dir = tempdir().unwrap();";
      Setup "let script_path = dir.path().join(\"edit.sh\");";
      Act "codex_utils_cargo_bin::write_executable( &script_path, \"#!/bin/sh \
            \\nprintf \\\"edited\\\" > \\\"$1\\\"\\n\", ) .unwrap();";
      Setup "let cmd = vec![script_path.to_string_lossy().to_string()];";
      Setup "let policy = FileSystemSandboxPolicy::read_only();";
      Setup "let result = run_editor(\"seed\", &cmd, dir.path(), &policy, dir.p \
            ath()) .await .unwrap();";
      Check "assert_eq!(result, \"edited\".to_string());" ]

(* src/external_editor.rs:319 *)
let buffer_tests_decl =
  "mod buffer_tests;"

(* ---- src/external_editor_tests.rs ---- *)

(* src/external_editor_tests.rs:14 *)
let editorpaths_decl =
  "struct EditorPaths { _root, codex_home, cwd }"

(* src/external_editor_tests.rs:38 *)
let workspace_write_policy () =
  scenario
    [ Setup "let writable_roots = writable_roots .iter() .map(|root| AbsolutePa \
            thBuf::from_absolute_path(root).expect(\"absolute writable root\") \
            ) .coll...";
      Act "FileSystemSandboxPolicy::workspace_write( &writable_roots, /*exclu \
            de_tmpdir_env_var*/ true, /*exclude_slash_tmp*/ true, )" ]

(* src/external_editor_tests.rs:52 *)
let editor_directory_is_inside_isolated_codex_home () =
  scenario
    [ Setup "let paths = EditorPaths::new();";
      Setup "let policy = workspace_write_policy(&[]);";
      Setup "let directory = editor_directory(&[&paths.codex_home], &policy, &p \
            aths.cwd) .expect(\"create isolated editor directory\");";
      Check "assert_eq!(directory, paths.codex_home.join(\"editor\"));";
      Check "assert!(directory.is_dir());";
      Check "#[cfg(any(target_os = \"linux\", target_os = \"macos\"))] { std::o \
            s::unix::fs::symlink(\"x\".repeat(256), paths.cwd.join(\".agents\" \
            )).unwrap(); ..." ]

(* src/external_editor_tests.rs:70 *)
let editor_directory_rejects_writable_home_editor_and_parent () =
  scenario
    [ Setup "let paths = EditorPaths::new();";
      Setup "let editor = paths.codex_home.join(\"editor\");";
      Act "fs::create_dir(&editor).expect(\"create editor directory\");";
      Setup "let parent = paths.codex_home.parent().expect(\"Codex home parent \
            \");";
      Check "for writable_root in [paths.codex_home.as_path(), editor.as_path() \
            , parent] { let policy = workspace_write_policy(&[writable_root]); \
             asse..." ]

(* src/external_editor_tests.rs:88 *)
let editor_directory_rejects_writable_descendant () =
  scenario
    [ Setup "let paths = EditorPaths::new();";
      Setup "let writable_descendant = paths.codex_home.join(\"editor\").join( \
            \"nested\");";
      Act "fs::create_dir_all(&writable_descendant).expect(\"create writable  \
            editor descendant\");";
      Setup "let policy = workspace_write_policy(&[&writable_descendant]);";
      Check "assert!(editor_directory(&[&paths.codex_home], &policy, &paths.cwd \
            ).is_err());" ]

(* src/external_editor_tests.rs:98 *)
let editor_directory_rejects_read_only_carveout_with_writable_parent () =
  scenario
    [ Setup "let paths = EditorPaths::new();";
      Setup "let editor = paths.codex_home.join(\"editor\");";
      Act "fs::create_dir(&editor).expect(\"create editor directory\");";
      Setup "let policy = FileSystemSandboxPolicy::restricted(vec![ FileSystemS \
            andboxEntry::new( AbsolutePathBuf::from_absolute_path(&paths.codex \
            _home...";
      Check "assert!(editor_directory(&[&paths.codex_home], &policy, &paths.cwd \
            ).is_err());" ]

(* src/external_editor_tests.rs:122 *)
let editor_directory_rejects_preexisting_symlink () =
  scenario
    [ Act "use std::os::unix::fs::symlink;";
      Setup "let paths = EditorPaths::new();";
      Setup "let outside = paths.cwd.join(\"outside\");";
      Act "fs::create_dir(&outside).expect(\"create editor symlink target\");";
      Act "symlink(&outside, paths.codex_home.join(\"editor\")).expect(\"crea \
            te editor directory symlink\");";
      Setup "let policy = FileSystemSandboxPolicy::read_only();";
      Check "assert!(editor_directory(&[&paths.codex_home], &policy, &paths.cwd \
            ).is_err());" ]

(* src/external_editor_tests.rs:136 *)
let editor_directory_rejects_writable_codex_home_alias () =
  scenario
    [ Act "use std::os::unix::fs::symlink;";
      Setup "let paths = EditorPaths::new();";
      Setup "let aliased_home = paths.cwd.join(\"codex-home-link\");";
      Act "symlink(&paths.codex_home, &aliased_home).expect(\"create Codex ho \
            me symlink\");";
      Setup "let policy = workspace_write_policy(&[]);";
      Check "assert!(policy.can_write_local_path_with_cwd(&aliased_home.join(\" \
            editor\"), &paths.cwd));";
      Check "assert!(!policy.can_write_local_path_with_cwd(&paths.codex_home.jo \
            in(\"editor\"), &paths.cwd));";
      Check "assert!(editor_directory(&[&aliased_home], &policy, &paths.cwd).is \
            _err());" ]

(* src/external_editor_tests.rs:151 *)
let editor_directory_rejects_writable_codex_home_alias_target () =
  scenario
    [ Act "use std::os::unix::fs::symlink;";
      Setup "let paths = EditorPaths::new();";
      Setup "let alias_parent = paths .codex_home .parent() .expect(\"Codex hom \
            e parent\") .join(\"aliases\");";
      Act "fs::create_dir(&alias_parent).expect(\"create protected alias pare \
            nt\");";
      Setup "let aliased_home = alias_parent.join(\"codex-home-link\");";
      Act "symlink(&paths.codex_home, &aliased_home).expect(\"create Codex ho \
            me symlink\");";
      Setup "let policy = workspace_write_policy(&[&paths.codex_home]);";
      Check "assert!(!policy.can_write_local_path_with_cwd(&aliased_home.join( \
            \"editor\"), &paths.cwd));";
      Check "assert!(policy.can_write_local_path_with_cwd(&paths.codex_home.joi \
            n(\"editor\"), &paths.cwd));";
      Check "assert!(editor_directory(&[&aliased_home], &policy, &paths.cwd).is \
            _err());" ]

(* src/external_editor_tests.rs:172 *)
let editor_directory_uses_protected_workspace_fallback_with_default_temporary_grants () =
  scenario
    [ Setup "let root = tempfile::tempdir().expect(\"create editor test root\") \
            ;";
      Setup "let codex_home = root.path().join(\"codex-home\");";
      Setup "let cwd = root.path().join(\"workspace\");";
      Act "fs::create_dir(&codex_home).expect(\"create Codex home\");";
      Act "fs::create_dir(&cwd).expect(\"create workspace\");";
      Setup "let workspace_codex_home = cwd.join(\".codex\");";
      Setup "let policy = FileSystemSandboxPolicy::workspace_write( &[], /*excl \
            ude_tmpdir_env_var*/ false, /*exclude_slash_tmp*/ false, );";
      Check "assert!(!workspace_codex_home.exists());";
      Check "assert!(policy.can_write_local_path_with_cwd(&codex_home, &cwd));";
      Check "assert!(!policy.can_write_local_path_with_cwd(&workspace_codex_hom \
            e, &cwd));";
      Check "assert!(!policy.can_write_local_path_with_cwd(&workspace_codex_hom \
            e.join(\"editor\"), &cwd));";
      Setup "let directory = editor_directory(&[&codex_home, &workspace_codex_h \
            ome], &policy, &cwd) .expect(\"use protected workspace metadata di \
            rector...";
      Check "assert_eq!( directory, dunce::canonicalize(&workspace_codex_home)  \
            .expect(\"canonicalize workspace metadata directory\") .join(\"edi \
            tor\") );";
      Check "assert!(directory.is_dir());" ]

(* src/external_editor_tests.rs:204 *)
let editor_directory_rejects_explicitly_writable_workspace_fallback () =
  scenario
    [ Setup "let root = tempfile::tempdir().expect(\"create editor test root\") \
            ;";
      Setup "let codex_home = root.path().join(\"codex-home\");";
      Setup "let cwd = root.path().join(\"workspace\");";
      Act "fs::create_dir(&codex_home).expect(\"create Codex home\");";
      Act "fs::create_dir(&cwd).expect(\"create workspace\");";
      Setup "let workspace_codex_home = cwd.join(\".codex\");";
      Setup "let writable_workspace_codex_home = AbsolutePathBuf::from_absolute \
            _path(&workspace_codex_home) .expect(\"absolute workspace metadata \
             direc...";
      Setup "let policy = FileSystemSandboxPolicy::workspace_write( &[writable_ \
            workspace_codex_home], /*exclude_tmpdir_env_var*/ false, /*exclude \
            _slas...";
      Check "assert!(policy.can_write_local_path_with_cwd(&codex_home, &cwd));";
      Check "assert!(policy.can_write_local_path_with_cwd(&workspace_codex_home \
            , &cwd));";
      Check "assert!( editor_directory(&[&codex_home, &workspace_codex_home], & \
            policy, &cwd).is_err(), \"explicitly writable metadata must not be \
             used ...";
      Check "assert!(!workspace_codex_home.exists());" ]

(* src/external_editor_tests.rs:230 *)
let editor_directory_rejects_workspace_fallback_symlink_to_writable_target () =
  scenario
    [ Act "use std::os::unix::fs::symlink;";
      Setup "let paths = EditorPaths::new();";
      Setup "let workspace_codex_home = paths.cwd.join(\".codex\");";
      Act "symlink(&paths.codex_home, &workspace_codex_home).expect(\"create  \
            workspace metadata symlink\");";
      Setup "let policy = workspace_write_policy(&[&paths.codex_home]);";
      Check "assert!(!policy.can_write_local_path_with_cwd(&workspace_codex_hom \
            e, &paths.cwd));";
      Check "assert!(policy.can_write_local_path_with_cwd(&paths.codex_home, &p \
            aths.cwd));";
      Check "assert!( editor_directory( &[&paths.codex_home, &workspace_codex_h \
            ome], &policy, &paths.cwd, ) .is_err() );" ]

(* src/external_editor_tests.rs:251 *)
let editor_directory_uses_next_protected_candidate_after_creation_error () =
  scenario
    [ Setup "let paths = EditorPaths::new();";
      Setup "let unavailable_home = paths .codex_home .parent() .expect(\"Codex \
             home parent\") .join(\"unavailable-home\");";
      Act "fs::write(&unavailable_home, \"not a directory\").expect(\"create  \
            unavailable Codex home\");";
      Setup "let policy = workspace_write_policy(&[]);";
      Setup "let directory = editor_directory(&[&unavailable_home, &paths.codex \
            _home], &policy, &paths.cwd) .expect(\"use next protected candidat \
            e afte...";
      Check "assert_eq!(directory, paths.codex_home.join(\"editor\"));" ]

(* src/external_editor_tests.rs:269 *)
let editor_directory_rejects_windows_temporary_directory_outside_tmpdir_policy_root () =
  scenario
    [ Setup "let paths = EditorPaths::new();";
      Setup "let policy = FileSystemSandboxPolicy::workspace_write( &[], /*excl \
            ude_tmpdir_env_var*/ false, /*exclude_slash_tmp*/ true, );";
      Check "assert!( editor_directory(&[&paths.codex_home], &policy, &paths.cw \
            d).is_err(), \"effective Windows temporary directories must not co \
            ntain ...";
      Check "assert!(!paths.codex_home.join(\"editor\").exists());" ]

(* src/external_editor_tests.rs:285 *)
let editor_directory_allows_full_disk_write_policies () =
  scenario
    [ Setup "let paths = EditorPaths::new();";
      Check "for policy in [ FileSystemSandboxPolicy::unrestricted(), FileSyste \
            mSandboxPolicy::external_sandbox(), ] { let directory = editor_dir \
            ector..." ]

(* src/external_editor_tests.rs:301 *)
let editor_process_receives_buffer_in_isolated_codex_home () =
  scenario
    [ Setup "let paths = EditorPaths::new();";
      Setup "let policy = workspace_write_policy(&[]);";
      Setup "let editor_directory = paths.codex_home.join(\"editor\");";
      Setup "let editor_command = vec![ \"/bin/sh\".to_string(), \"-c\".to_stri \
            ng(), \"case \\\"$2\\\" in \\\"$1\\\"/*) printf edited > \\\"$2\\ \
            \" ;; *) exit 88 ;; esa...";
      Setup "let content = run_editor( \"seed\", &editor_command, &paths.codex_ \
            home, &policy, &paths.cwd, ) .await .expect(\"run editor with isol \
            ated buf...";
      Check "assert_eq!(content, \"edited\");" ]

(* src/external_editor_tests.rs:328 *)
let editor_process_uses_protected_workspace_fallback_with_default_temporary_grants () =
  scenario
    [ Setup "let root = tempfile::tempdir().expect(\"create editor test root\") \
            ;";
      Setup "let codex_home = root.path().join(\"codex-home\");";
      Setup "let cwd = root.path().join(\"workspace\");";
      Act "fs::create_dir(&codex_home).expect(\"create Codex home\");";
      Act "fs::create_dir(&cwd).expect(\"create workspace\");";
      Setup "let default_codex_home = dirs::home_dir().expect(\"home directory \
            \").join(\".codex\");";
      Setup "let writable_default_codex_home = AbsolutePathBuf::from_absolute_p \
            ath(&default_codex_home) .expect(\"absolute default Codex home\");";
      Setup "let policy = FileSystemSandboxPolicy::workspace_write( &[writable_ \
            default_codex_home], /*exclude_tmpdir_env_var*/ false, /*exclude_s \
            lash_...";
      Setup "let workspace_codex_home = cwd.join(\".codex\");";
      Setup "let editor_directory = dunce::canonicalize(&cwd) .expect(\"canonic \
            alize workspace\") .join(\".codex\") .join(\"editor\");";
      Setup "let editor_command = vec![ \"/bin/sh\".to_string(), \"-c\".to_stri \
            ng(), \"case \\\"$2\\\" in \\\"$1\\\"/*) printf edited > \\\"$2\\ \
            \" ;; *) exit 88 ;; esa...";
      Check "assert!(!workspace_codex_home.exists());";
      Check "assert!(policy.can_write_local_path_with_cwd(&codex_home, &cwd));";
      Check "assert!(policy.can_write_local_path_with_cwd(&default_codex_home,  \
            &cwd));";
      Check "assert!(!policy.can_write_local_path_with_cwd(&workspace_codex_hom \
            e, &cwd));";
      Setup "let content = run_editor(\"seed\", &editor_command, &codex_home, & \
            policy, &cwd) .await .expect(\"run editor with protected workspace \
             fallbac...";
      Check "assert_eq!(content, \"edited\");";
      Check "assert!(editor_directory.is_dir());" ]

(* ---- src/footer_hint_tests.rs ---- *)

(* src/footer_hint_tests.rs:6 *)
let wraps_whole_hints_using_display_width () =
  scenario
    [ Setup "let hints = [\"↑ 上\", \"↓ 下\", \"enter select\"];";
      Check "assert_eq!( wrap_hint_rows( hints, /*width*/ 9, /*separator_width* \
            / 1, |hint| { UnicodeWidthStr::width(*hint) } ), vec![vec![\"↑ 上\" \
            , \"↓ 下\"..." ]

(* src/footer_hint_tests.rs:20 *)
let retains_oversized_hints_and_an_empty_row () =
  scenario
    [ Check "assert_eq!( wrap_hint_rows( [\"ctrl+x stop\", \"esc back\"], /*wid \
            th*/ 0, /*separator_width*/ 3, |hint| hint.len() ), vec![vec![\"ct \
            rl+x stop\"...";
      Check "assert_eq!( wrap_hint_rows( Vec::<String>::new(), /*width*/ 40, /* \
            separator_width*/ 3, String::len ), vec![Vec::<String>::new()] );" ]

(* src/footer_hint_tests.rs:42 *)
let inactive_hints_keep_controls_and_measure_only_visible_items () =
  scenario
    [ Act "use super::Hint;";
      Act "use super::HintFocus;";
      Setup "let focus = HintFocus::Focusable( crate::key_hint::plain(crossterm \
            ::event::KeyCode::Char('s')).into(), \"focus\", );";
      Setup "let hints = || { [ Hint::Button { key: Some(\"enter\".into()), lab \
            el: \"open\", action: 1, before_focus: false, }, Hint::Button { ke \
            y: None, ...";
      Setup "let row = focus.render_row(hints(), /*width*/ 17);";
      Check "assert_eq!(row.line.to_string(), \"返回 · s focus …\");";
      Check "assert_eq!(row.targets, vec![(0..4, 2)]);";
      Setup "let rows = focus.render_hints(hints(), /*width*/ 14, /*max_rows*/  \
            2);";
      Check "assert_eq!(rows[0].targets, vec![(0..4, 2)]);";
      Check "assert_eq!(rows[1].targets, vec![(0..4, 1)]);" ]

(* ---- src/footer_selection_tests.rs ---- *)

(* src/footer_selection_tests.rs:25 *)
let rendered_selection_preserves_unicode_links_and_the_selected_revision () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 2, /*width*/ 30, /*height*/ 1 \
            , );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "Line::from(vec![ \" \".into(), \"café 界 👩‍💻\".cyan().underlined(), \
             \" · 20%…\".dim(), ]) .render(area, &mut buffer);";
      Act "crate::terminal_hyperlinks::mark_underlined_hyperlink(&mut buffer, \
             area, \"https://example.com\");";
      Setup "let original = buffer.clone();";
      Setup "let mut selection = RenderedSelection::default();";
      Act "selection.areas.clear();";
      Act "selection.register(area, /*invalidate*/ false);";
      Act "selection.render(&mut buffer);";
      Act "for event in [ mouse(Down(Left), /*column*/ 2, /*row*/ 2), mouse(D \
            rag(Left), /*column*/ 12, /*row*/ 2), mouse(Up(Left), /*column*/ 1 \
            2, /*...";
      Check "assert_eq!( selection.view.selected_text(&selection.cells).as_dere \
            f(), Some(\"café 界 👩‍💻\") );";
      Act "buffer.reset();";
      Act "Line::from(\" changed · 40%\").render(area, &mut buffer);";
      Act "selection.areas.clear();";
      Act "selection.register(area, /*invalidate*/ false);";
      Act "selection.render(&mut buffer);";
      Check "for position in area.positions() { assert_eq!(buffer[position].sym \
            bol(), original[position].symbol()); }";
      Snapshot "insta::assert_snapshot!(format!(\"{buffer:?}\"));";
      Act "// A new warning must replace the held revision even while the tur \
            n keeps running. selection.register(area, /*invalidate*/ true);";
      Check "assert!(!selection.view.has_selection_range());" ]

(* src/footer_selection_tests.rs:68 *)
let release_copy_and_cross_surface_drags_use_only_visible_text () =
  scenario
    [ Setup "let status = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 8, /*height*/  \
            1, );";
      Setup "let footer = Rect { y: 1, ..status };";
      Setup "let mut buffer = Buffer::empty(status.union(footer));";
      Act "\"branch…\".render(status, &mut buffer);";
      Act "\"? shortcuts\".render(footer, &mut buffer);";
      Setup "let mut selection = RenderedSelection::default();";
      Act "selection.view.copy_on_select = true;";
      Act "selection.register(status, /*invalidate*/ false);";
      Act "selection.register(footer, /*invalidate*/ false);";
      Act "// Registration retains geometry only: select the final painted ce \
            lls, not earlier content. \"commit…\".render(status, &mut buffer);";
      Setup "let padding = (status.right() - 1, status.y);";
      Act "buffer[padding].bg = ratatui::style::Color::DarkGray;";
      Act "selection.handle_event(&mouse(Down(Left), /*column*/ 0, /*row*/ 0) \
            , &buffer);";
      Act "selection.handle_event(&mouse(Drag(Left), /*column*/ 19, /*row*/ 1 \
            ), &buffer);";
      Check "let Some(RegionAction::Selection(ViewAction::CopyOnSelect(text)))  \
            = selection.handle_event(&mouse(Up(Left), /*column*/ 19, /*row*/ 1 \
            ), &b...";
      Check "assert_eq!(text, \"commit…\");";
      Act "selection.render(&mut buffer);";
      Check "assert_eq!(buffer[padding].bg, ratatui::style::Color::DarkGray);";
      Check "assert!(selection.view.has_selection_range());";
      Act "// Collapsing the range keeps keyboard ownership, including Enter, \
             with the footer. for _ in text.chars() { selection.handle_event(& \
            TuiEv...";
      Check "assert!(!selection.view.has_selection_range());";
      Check "assert!(matches!( selection.handle_event(&TuiEvent::Key(KeyCode::E \
            nter.into()), &buffer), Some(RegionAction::Selection(ViewAction::C \
            hange...";
      Act "selection.handle_event(&TuiEvent::Key(KeyCode::Right.into()), &buf \
            fer);";
      Check "assert_eq!( selection.view.selected_text(&selection.cells).as_dere \
            f(), Some(\"c\") );";
      Act "// Invalidating another visible region must not release this selec \
            tion. selection.register(footer, /*invalidate*/ true);";
      Check "assert!(selection.view.has_active_interaction());";
      Check "// Find belongs to the app, not a hidden search inside the footer. \
             assert!( selection .handle_event( &TuiEvent::Key(KeyEvent::new(Ke \
            yCode...";
      Check "assert!(!selection.view.has_active_interaction());";
      Act "// Resize invalidates both the highlight and its pointer anchor. s \
            election.handle_event(&mouse(Down(Left), /*column*/ 0, /*row*/ 1), \
             &buf...";
      Act "selection.handle_event(&mouse(Drag(Left), /*column*/ 3, /*row*/ 1) \
            , &buffer);";
      Act "selection.handle_event( &TuiEvent::Resize(ratatui::layout::Size::n \
            ew( /*width*/ 10, /*height*/ 2, )), &buffer, );";
      Check "assert!(!selection.view.has_active_interaction());" ]

(* src/footer_selection_tests.rs:135 *)
let stationary_clicks_are_deferred_but_dragging_back_does_not_activate () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 20, /*height*/ 1 \
            , );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "\"⚠ 2 warnings\".render(area, &mut buffer);";
      Setup "let mut selection = RenderedSelection::default();";
      Act "selection.register(area, /*invalidate*/ false);";
      Check "assert!(matches!( selection.handle_event(&mouse(Down(Left), /*colu \
            mn*/ 2, /*row*/ 0), &buffer), Some(RegionAction::Selection(_)) ));";
      Check "assert!(matches!( selection.handle_event(&mouse(Up(Left), /*column \
            */ 2, /*row*/ 0), &buffer), Some(RegionAction::Click(_)) ));";
      Act "selection.handle_event(&mouse(Down(Left), /*column*/ 5, /*row*/ 0) \
            , &buffer);";
      Act "selection.handle_event(&mouse(Drag(Left), /*column*/ 7, /*row*/ 0) \
            , &buffer);";
      Check "assert!(!matches!( selection.handle_event(&mouse(Up(Left), /*colum \
            n*/ 5, /*row*/ 0), &buffer), Some(RegionAction::Click(_)) ));";
      Act "// Losing capture cancels a deferred click, even if its release ar \
            rives late. selection.handle_event(&mouse(Down(Left), /*column*/ 8 \
            , /*r...";
      Act "selection.end_drag();";
      Check "assert!( selection .handle_event(&mouse(Up(Left), /*column*/ 8, /* \
            row*/ 0), &buffer) .is_none() );";
      Act "selection.handle_event(&mouse(Down(Left), /*column*/ 0, /*row*/ 0) \
            , &buffer);";
      Act "selection.handle_event(&mouse(Drag(Left), /*column*/ 3, /*row*/ 0) \
            , &buffer);";
      Check "assert!(selection.view.has_selection_range());";
      Setup "let selected = selection.view.selected_text(&selection.cells);";
      Act "selection.end_drag();";
      Act "selection.handle_event(&mouse(Up(Left), /*column*/ 9, /*row*/ 0),  \
            &buffer);";
      Check "assert_eq!(selection.view.selected_text(&selection.cells), selecte \
            d);";
      Act "// A stationary click after a selection releases the frozen revisi \
            on. selection.handle_event(&mouse(Down(Left), /*column*/ 10, /*row \
            */ 0)...";
      Check "assert!(matches!( selection.handle_event(&mouse(Up(Left), /*column \
            */ 10, /*row*/ 0), &buffer), Some(RegionAction::Click(_)) ));";
      Check "assert!(!selection.view.has_active_interaction());" ]

let all_scenarios =
  [ restore_env ();
    resolve_editor_prefers_visual ();
    resolve_editor_errors_when_unset ();
    run_editor_returns_updated_content ();
    workspace_write_policy ();
    editor_directory_is_inside_isolated_codex_home ();
    editor_directory_rejects_writable_home_editor_and_parent ();
    editor_directory_rejects_writable_descendant ();
    editor_directory_rejects_read_only_carveout_with_writable_parent ();
    editor_directory_rejects_preexisting_symlink ();
    editor_directory_rejects_writable_codex_home_alias ();
    editor_directory_rejects_writable_codex_home_alias_target ();
    editor_directory_uses_protected_workspace_fallback_with_default_temporary_grants ();
    editor_directory_rejects_explicitly_writable_workspace_fallback ();
    editor_directory_rejects_workspace_fallback_symlink_to_writable_target ();
    editor_directory_uses_next_protected_candidate_after_creation_error ();
    editor_directory_rejects_windows_temporary_directory_outside_tmpdir_policy_root ();
    editor_directory_allows_full_disk_write_policies ();
    editor_process_receives_buffer_in_isolated_codex_home ();
    editor_process_uses_protected_workspace_fallback_with_default_temporary_grants ();
    wraps_whole_hints_using_display_width ();
    retains_oversized_hints_and_an_empty_row ();
    inactive_hints_keep_controls_and_measure_only_visible_items ();
    rendered_selection_preserves_unicode_links_and_the_selected_revision ();
    release_copy_and_cross_surface_drags_use_only_visible_text ();
    stationary_clicks_are_deferred_but_dragging_back_does_not_activate () ]

(* ---- executable semantic pins ---- *)
(* Editor resolution: VISUAL beats EDITOR and a set-but
   -empty VISUAL errors instead of falling through; the
   editor directory walk rejects writable/symlinked
   candidates and falls to the next protected one;
   footer hints wrap whole using display width and
   retain oversized hints plus an empty row. *)
let external_editor_footer_pin =
  let module E = Codex_clipboard_editor in
  let split = Codex_slash_prompt_args.shlex_split in
  let candidate ~home ~writable ~create_ok ~canonical =
    { E.canonical_home = home; E.writable; E.create_ok;
      E.canonical_editor = canonical }
  in
  E.resolve_editor_command ~visual:(Some "code --wait")
    ~editor:(Some "vi") ~split
  = Ok [ "code"; "--wait" ]
  && E.resolve_editor_command ~visual:None ~editor:(Some "vi") ~split
     = Ok [ "vi" ]
  && E.resolve_editor_command ~visual:(Some "") ~editor:(Some "vi")
       ~split
     = Error E.Empty_command
  && E.resolve_editor_command ~visual:None ~editor:None ~split
     = Error E.Missing_editor
  && E.editor_error_message E.Missing_editor
     = "neither VISUAL nor EDITOR is set"
  && E.editor_directory_decision ~full_disk_write:false
       [ candidate ~home:(Ok "/home/u/.codex") ~writable:false
           ~create_ok:true
           ~canonical:(Ok "/home/u/.codex/editor") ]
     = Ok "/home/u/.codex/editor"
  && E.editor_directory_decision ~full_disk_write:false
       [ candidate ~home:(Ok "/writable") ~writable:true
           ~create_ok:true ~canonical:(Ok "/writable/editor");
         candidate ~home:(Ok "/safe") ~writable:false
           ~create_ok:true ~canonical:(Ok "/safe/editor") ]
     = Ok "/safe/editor"
  && E.editor_directory_decision ~full_disk_write:true
       [ candidate ~home:(Ok "/anywhere") ~writable:true
           ~create_ok:true ~canonical:(Ok "/anywhere/editor") ]
     = Ok "/anywhere/editor"
  && E.editor_directory_decision ~full_disk_write:false
       [ candidate ~home:(Ok "/home/u/.codex") ~writable:false
           ~create_ok:true ~canonical:(Ok "/elsewhere/editor") ]
     = Error "editor directory must not contain symbolic links"
  && E.run_editor_plan ~editor_cmd:[] ~macos_or_linux:true
     = Error "editor command is empty"
  && Codex_shortcut_hud_layout.wrap_hint_rows
       [ "\xe2\x86\x91 \xe4\xb8\x8a"; "\xe2\x86\x93 \xe4\xb8\x8b";
         "enter select" ]
       9 1 Codex_unicode_width.display_width
     = [ [ "\xe2\x86\x91 \xe4\xb8\x8a"; "\xe2\x86\x93 \xe4\xb8\x8b" ];
         [ "enter select" ] ]
  && Codex_shortcut_hud_layout.wrap_hint_rows
       [ "ctrl+x stop"; "esc back" ] 0 3 String.length
     = [ [ "ctrl+x stop" ]; [ "esc back" ] ]
  && Codex_shortcut_hud_layout.wrap_hint_rows [] 40 3 String.length
     = [ [] ]
