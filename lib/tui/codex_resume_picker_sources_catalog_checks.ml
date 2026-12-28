(* codex resume picker sources catalog checks: body transcription.
   Upstream: resume_picker archive/catalog/page_loading/sources tests
   at 52baeae (21 declarations), as ordered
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

(* ---- src/resume_picker/archive_tests.rs ---- *)

(* src/resume_picker/archive_tests.rs:199 *)
let archived_status_preserves_directory_filter_and_hides_archive_shortcut () =
  scenario
    [ Setup "let requested_filters = Arc::new(Mutex::new(Vec::new()));";
      Setup "let request_sink = Arc::clone(&requested_filters);";
      Setup "let picker_loader: PickerLoader = Arc::new(move |request| { if \
            let PickerLoadRequest::Page(request) = request { request_sink \
            .lock() .expect(\"page request sink\") .push((request.status, \
            request.cwd_filter)); } });";
      Setup "let mut state = PickerState::new( \
            crate::backend_id::BackendId::new(), \
            FrameRequester::test_dummy(), picker_loader, \
            ProviderFilter::Any, /*show_all*/ false, \
            Some(PathBuf::from(\"/tmp/project\")), \
            SessionPickerAction::Resume, );";
      Act "state.toggle_status();";
      Check "assert_eq!(state.status, SessionStatus::Archived);";
      Setup "let params = super::super::thread_list_params( /*cursor*/ \
            None, \
            Some(codex_app_server_protocol::ThreadListCwdFilter::One( \
            \"/tmp/project\".to_string(), )), SessionStatus::Archived, \
            ProviderFilter::Any, ThreadSortKey::UpdatedAt, \
            /*include_non_interactive*/ fal...";
      Check "assert_eq!(params.archived, Some(true));";
      Act "set_selected_session(&mut state, ThreadId::new());";
      Check "assert!(!state.archive_shortcut_available());";
      Setup "let footer = super::super::footer_hint_lines(&state, /*width*/ \
            220) .into_iter() .map(|line| line.to_string()) \
            .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(footer, @\" enter restore esc start \
               new ⌃c quit tab focus sort/filter ←/→ change option ⌃o dense \
               view ⌃t transcript ⌃e expand ↑/↓ browse \");";
      Snapshot "insta::assert_snapshot!( super::super::toolbar_line(&state, \
               /*compact*/ true).to_string(), @\"Filter: Cwd Archived Sort: \
               Updated \" );";
      Act "state.change_filter_mode(super::super::ToolbarValueDirection::Next);";
      Check "assert_eq!( *requested_filters.lock().unwrap(), vec![ \
            (SessionStatus::Archived, \
            Some(PathBuf::from(\"/tmp/project\")),), \
            (SessionStatus::Archived, None), ] );" ]

(* src/resume_picker/archive_tests.rs:264 *)
let archived_session_restore_resumes_after_completion () =
  scenario
    [ Setup "let (mut state, requests) = archive_picker_state();";
      Setup "let thread_id = ThreadId::new();";
      Act "state.status = SessionStatus::Archived;";
      Act "set_selected_session(&mut state, thread_id);";
      Check "assert!( state .handle_key(KeyEvent::from(KeyCode::Enter)) \
            .await .unwrap() .is_none() );";
      Check "assert_eq!(state.archive_state, ArchiveState::Restoring { \
            thread_id });";
      Check "assert_eq!(*requests.lock().unwrap(), vec![thread_id]);";
      Check "assert!( state .handle_key(KeyEvent::from(KeyCode::Enter)) \
            .await .unwrap() .is_none() );";
      Check "assert_eq!(*requests.lock().unwrap(), vec![thread_id]);";
      Setup "let selection = state.handle_unarchive_result( thread_id, \
            Ok(SessionTarget { backend_id: state.backend_id, path: None, \
            thread_id, cwd: None, history_mode: None, }), );";
      Check "assert!(matches!( selection, \
            Some(SessionSelection::Resume(SessionTarget { backend_id: _, \
            path: None, thread_id: resumed_thread_id, cwd: None, \
            history_mode: None, })) if resumed_thread_id == thread_id ));";
      Check "assert_eq!(state.archive_state, ArchiveState::Idle);" ]

(* src/resume_picker/archive_tests.rs:314 *)
let archived_session_restore_failure_preserves_session_and_allows_retry () =
  scenario
    [ Setup "let (mut state, requests) = archive_picker_state();";
      Setup "let thread_id = ThreadId::new();";
      Act "state.status = SessionStatus::Archived;";
      Act "set_selected_session(&mut state, thread_id);";
      Act "state.request_unarchive(thread_id, state.backend_id);";
      Setup "let selection = state.handle_unarchive_result(thread_id, \
            Err(std::io::Error::other(\"restore denied\")));";
      Check "assert!(selection.is_none());";
      Check "assert_eq!(state.archive_state, ArchiveState::Idle);";
      Check "assert_eq!( state.inline_error.as_deref(), Some(\"Failed to \
            restore archived session: restore denied\") );";
      Check "assert_eq!(state.filtered_rows.len(), 1);";
      Act "state.request_unarchive(thread_id, state.backend_id);";
      Check "assert_eq!(*requests.lock().unwrap(), vec![thread_id, \
            thread_id]);" ]

(* src/resume_picker/archive_tests.rs:338 *)
let archive_cloud_preserves_same_id_current_local_row_and_transcript () =
  scenario
    [ Setup "let (mut state, _requests) = archive_picker_state();";
      Setup "let (requests, mut actions) = \
            tokio::sync::mpsc::unbounded_channel();";
      Act "state.picker_loader = Arc::new(move |request| \
          requests.send(request).unwrap());";
      Setup "let thread_id = ThreadId::new();";
      Setup "let local = state.backend_id;";
      Setup "let cloud = crate::backend_id::BackendId::new();";
      Act "state.launch_context = \
          SessionPickerLaunchContext::ExistingSession { \
          current_thread_id: Some((local, thread_id)), };";
      Act "set_selected_session(&mut state, thread_id);";
      Setup "let local_row = state.all_rows[0].clone();";
      Setup "let mut cloud_row = local_row.clone();";
      Act "cloud_row.backend_id = Some(cloud);";
      Act "state.all_rows.push(cloud_row);";
      Act "state.apply_filter();";
      Act "state.selected = state .filtered_rows .iter() .position(|row| \
          row.backend_id == Some(cloud)) .unwrap();";
      Act "state.transcript_cells.insert( (local, thread_id), \
          super::super::SessionTranscriptState::Failed, );";
      Act "state.transcript_cells.insert( (cloud, thread_id), \
          super::super::SessionTranscriptState::Failed, );";
      Act "for (backend_id, text) in [(local, \"Local preview\"), (cloud, \
          \"Cloud preview\")] { state.selected = state .filtered_rows \
          .iter() .position(|row| row.backend_id.unwrap_or(local) == \
          backend_id) .unwrap(); state.toggle_selected_expansion(); \
          assert!( matches!(act...";
      Check "assert_eq!(state.expanded_thread_id, Some((cloud, \
            thread_id)));";
      Act "state.pending_transcript_open = Some((local, thread_id));";
      Act "state.request_archive_for_selected_session();";
      Check "assert_eq!( state.archive_state, ArchiveState::Pending { \
            backend_id: cloud, thread_id } );";
      Check "assert!( matches!(actions.try_recv().unwrap(), \
            PickerLoadRequest::Archive { backend_id, thread_id: id } if \
            (backend_id, id) == (cloud, thread_id)) );";
      Check "assert!(actions.try_recv().is_err());";
      Act "state.handle_archive_result(local, thread_id, Ok(()));";
      Check "assert_eq!(state.all_rows.len(), 2);";
      Check "assert_eq!( state.archive_state, ArchiveState::Pending { \
            backend_id: cloud, thread_id } );";
      Act "state.handle_archive_result(cloud, thread_id, Ok(()));";
      Check "assert_eq!(state.all_rows, vec![local_row.clone()]);";
      Check "assert_eq!(state.filtered_rows, vec![local_row]);";
      Check "assert_eq!( \
            state.transcript_cells.keys().copied().collect::<Vec<_>>(), \
            vec![(local, thread_id)] );";
      Act "state \
          .handle_background_event(super::super::BackgroundEvent::Preview \
          { backend_id: cloud, thread_id, preview: \
          Ok(vec![super::super::TranscriptPreviewLine { speaker: \
          super::super::TranscriptPreviewSpeaker::User, text: \"Late \
          Cloud preview\".into(), }]), }) .a...";
      Check "assert!(!state.transcript_previews.contains_key(&(cloud, \
            thread_id)));";
      Check "assert_eq!(state.expanded_thread_id, None);";
      Act "state.toggle_selected_expansion();";
      Check "assert_eq!(state.expanded_thread_id, Some((local, \
            thread_id)));";
      Setup "let lines = super::super::render_transcript_preview_lines( \
            &state.filtered_rows[0], &state, /*width*/ 80, );";
      Setup "let rendered = lines .iter() .map(ToString::to_string) \
            .collect::<Vec<_>>() .join(\"\\n\");";
      Check "assert!(rendered.contains(\"Local preview\"));";
      Check "assert!(!rendered.contains(\"Cloud preview\"));";
      Check "assert_eq!(state.pending_transcript_open, Some((local, \
            thread_id)));";
      Check "assert_eq!(state.archive_state, ArchiveState::Idle);" ]

(* ---- src/resume_picker/catalog_tests.rs ---- *)

(* src/resume_picker/catalog_tests.rs:32 *)
let begin_page () =
  scenario
    [ Act "catalog.begin_page(backend, PageLoadMode::StoreDefault)" ]

(* src/resume_picker/catalog_tests.rs:37 *)
let sources_progress_independently_and_retry_their_own_cursor () =
  scenario
    [ Setup "let mut catalog = ThreadCatalog::default();";
      Setup "let slow = BackendId::new();";
      Setup "let failed = BackendId::new();";
      Setup "let healthy = BackendId::new();";
      Setup "let slow_request = begin_page(&mut catalog, slow).unwrap();";
      Setup "let first = begin_page(&mut catalog, failed).unwrap();";
      Act "catalog .finish_page(first, Ok(listed(ThreadId::new(), \
          Some(\"failed-next\")))) .unwrap() .unwrap();";
      Setup "let failing_request = begin_page(&mut catalog, \
            failed).unwrap();";
      Check "assert_eq!(cursor(&failing_request), Some(\"failed-next\"));";
      Setup "let error = catalog .finish_page(failing_request, \
            Err(std::io::Error::other(\"unavailable\"))) .unwrap() .err() \
            .unwrap();";
      Check "assert_eq!(error.to_string(), \"unavailable\");";
      Setup "let healthy_request = begin_page(&mut catalog, \
            healthy).unwrap();";
      Setup "let thread = ThreadId::new();";
      Setup "let result = catalog .finish_page(healthy_request, \
            Ok(listed(thread, /*cursor*/ None))) .unwrap() .unwrap();";
      Check "assert_eq!(result.rows[0].backend_id, Some(healthy));";
      Check "assert!(begin_page(&mut catalog, healthy).is_none());";
      Check "assert!(begin_page(&mut catalog, slow).is_none());";
      Setup "let retry = begin_page(&mut catalog, failed).unwrap();";
      Check "assert_eq!(cursor(&retry), Some(\"failed-next\"));";
      Act "catalog .finish_page(retry, Ok(listed(ThreadId::new(), \
          /*cursor*/ None))) .unwrap() .unwrap();";
      Act "catalog .finish_page(slow_request, Ok(listed(ThreadId::new(), \
          /*cursor*/ None))) .unwrap() .unwrap();";
      Check "assert!(begin_page(&mut catalog, failed).is_none());";
      Check "assert!(begin_page(&mut catalog, slow).is_none());" ]

(* src/resume_picker/catalog_tests.rs:80 *)
let reset_rejects_old_completions_without_finishing_new_requests () =
  scenario
    [ Setup "let mut catalog = ThreadCatalog::default();";
      Setup "let backend = BackendId::new();";
      Setup "let old = begin_page(&mut catalog, backend).unwrap();";
      Act "catalog.reset();";
      Setup "let current = begin_page(&mut catalog, backend).unwrap();";
      Check "assert!( catalog .finish_page(old, Ok(listed(ThreadId::new(), \
            /*cursor*/ None))) .is_none() );";
      Check "assert!(begin_page(&mut catalog, backend).is_none());";
      Setup "let thread = ThreadId::new();";
      Setup "let result = catalog .finish_page(current, Ok(listed(thread, \
            /*cursor*/ None))) .unwrap() .unwrap();";
      Check "assert_eq!(result.rows[0].backend_id, Some(backend));" ]

(* src/resume_picker/catalog_tests.rs:101 *)
let picker_selections_retain_each_rows_source () =
  scenario
    [ Act "use crate::resume_picker::SessionSelection;";
      Act "use crate::resume_picker::tests::local_db_first_state;";
      Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Setup "let (mut picker, _) = local_db_first_state();";
      Setup "let owner = BackendId::new();";
      Setup "let thread = ThreadId::new();";
      Setup "let mut catalog = ThreadCatalog::default();";
      Setup "let request = begin_page(&mut catalog, owner).unwrap();";
      Setup "let page = catalog .finish_page(request, Ok(listed(thread, \
            /*cursor*/ None))) .unwrap() .unwrap();";
      Act "picker.ingest_page(page);";
      Setup "let other = BackendId::new();";
      Setup "let other_thread = ThreadId::new();";
      Setup "let other_request = begin_page(&mut catalog, other).unwrap();";
      Setup "let other_page = catalog .finish_page(other_request, \
            Ok(listed(other_thread, /*cursor*/ None))) .unwrap() \
            .unwrap();";
      Act "picker.ingest_page(other_page);";
      Setup "let selection = picker \
            .handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)) \
            .await .unwrap();";
      Setup "let Some(SessionSelection::Resume(target)) = selection else { \
            panic!(\"expected selection\") };";
      Check "assert_eq!((target.thread_id, target.backend_id), (thread, \
            owner));";
      Act "picker .handle_key(KeyEvent::new(KeyCode::Down, \
          KeyModifiers::NONE)) .await .unwrap();";
      Setup "let selection = picker \
            .handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE)) \
            .await .unwrap();";
      Setup "let Some(SessionSelection::Resume(target)) = selection else { \
            panic!(\"expected selection\") };";
      Check "assert_eq!((target.thread_id, target.backend_id), \
            (other_thread, other));" ]

(* ---- src/resume_picker/page_loading_tests.rs ---- *)

(* src/resume_picker/page_loading_tests.rs:7 *)
let directory_scope_changes_only_affect_the_next_listing_cycle () =
  scenario
    [ Setup "let root = tempfile::tempdir().expect(\"temporary \
            repository\");";
      Setup "let primary = root.path().join(\"primary\");";
      Setup "let linked = root.path().join(\"linked\");";
      Setup "let admin = primary.join(\".git/worktrees/linked\");";
      Act "std::fs::create_dir_all(primary.join(\".git\")).expect(\"primary \
          git directory\");";
      Act "std::fs::write(primary.join(\".git/HEAD\"), \"ref: \
          refs/heads/main\\n\").expect(\"primary HEAD\");";
      Setup "let primary = dunce::canonicalize(primary).expect(\"canonical \
            primary\");";
      Setup "let single = Some(ThreadListCwdFilter::One( \
            primary.to_string_lossy().into_owned(), ));";
      Setup "let mut filter = PageCwdFilter::default();";
      Check "assert_eq!( filter.for_request( /*cursor*/ None, \
            Some(&primary), SessionFilterMode::Cwd, \
            /*uses_remote_filesystem*/ false, ), single );";
      Act "std::fs::create_dir_all(&admin).expect(\"linked worktree \
          registration\");";
      Act "std::fs::create_dir_all(&linked).expect(\"linked checkout\");";
      Act "std::fs::write(admin.join(\"commondir\"), \
          \"../..\\n\").expect(\"common directory\");";
      Act "std::fs::write( admin.join(\"gitdir\"), \
          linked.join(\".git\").display().to_string(), ) \
          .expect(\"linked backlink\");";
      Act "std::fs::write(linked.join(\".git\"), format!(\"gitdir: {}\", \
          admin.display())) .expect(\"linked git file\");";
      Setup "let linked = dunce::canonicalize(linked).expect(\"canonical \
            linked checkout\");";
      Setup "let cursor = PageCursor::AppServer(\"next-page\".to_string());";
      Check "assert_eq!( filter.for_request( Some(&cursor), Some(&primary), \
            SessionFilterMode::Repo, /*uses_remote_filesystem*/ false, ), \
            single );";
      Check "assert_eq!( filter.for_request( /*cursor*/ None, \
            Some(&primary), SessionFilterMode::Cwd, \
            /*uses_remote_filesystem*/ false, ), single );";
      Setup "let repo = Some(ThreadListCwdFilter::Many(vec![ \
            primary.to_string_lossy().into_owned(), \
            linked.to_string_lossy().into_owned(), ]));";
      Check "assert_eq!( filter.for_request( /*cursor*/ None, \
            Some(&primary), SessionFilterMode::Repo, \
            /*uses_remote_filesystem*/ false, ), repo );";
      Act "std::fs::remove_file(linked.join(\".git\")).expect(\"remove \
          linked checkout registration\");";
      Check "assert_eq!( filter.for_request( Some(&cursor), Some(&primary), \
            SessionFilterMode::Cwd, /*uses_remote_filesystem*/ false, ), \
            repo );";
      Check "assert_eq!( filter.for_request( /*cursor*/ None, \
            Some(&primary), SessionFilterMode::Repo, \
            /*uses_remote_filesystem*/ false, ), single );";
      Check "assert_eq!( filter.for_request( /*cursor*/ None, \
            Some(&primary), SessionFilterMode::All, \
            /*uses_remote_filesystem*/ false, ), None );" ]

(* ---- src/resume_picker/sources_tests.rs ---- *)

(* src/resume_picker/sources_tests.rs:51 *)
let next_page_request () =
  scenario
    [ Setup "let request = \
            tokio::time::timeout(std::time::Duration::from_secs(2), \
            receiver.recv()) .await .unwrap_or_else(|_| panic!(\"timed out \
            waiting for {expected}\")) .unwrap_or_else(|| panic!(\"worker \
            closed before {expected}\"));";
      Setup "let PickerLoadRequest::Page(page) = request else { \
            panic!(\"expected {expected} to be a page request\"); };";
      Act "page" ]

(* src/resume_picker/sources_tests.rs:81 *)
let directory_filters_only_query_the_backend_that_owns_the_directory () =
  scenario
    [ Setup "let (local, mut local_requests, local_events) = source();";
      Setup "let (cloud, mut cloud_requests, _cloud_events) = source();";
      Setup "let local_id = local.backend_id;";
      Setup "let cloud_id = cloud.backend_id;";
      Setup "let (output, mut events) = mpsc::unbounded_channel();";
      Setup "let PickerBackground { loader, task }";
      Act "= spawn(vec![cloud, local], output);";
      Setup "let cwd = PathBuf::from(\"/tmp/project\");";
      Setup "let mut picker = PickerState::new( local_id, \
            FrameRequester::test_dummy(), loader, ProviderFilter::All, \
            /*show_all*/ false, Some(cwd.clone()), \
            SessionPickerAction::Resume, );";
      Act "picker.cloud_backends.insert(cloud_id);";
      Act "picker.set_repo_filter_available(/*available*/ true);";
      Act "picker.start_initial_load();";
      Setup "let toolbar = toolbar_for_width(&picker, /*width*/ \
            20).to_string();";
      Snapshot "insta::assert_snapshot!(toolbar.trim_end(), @\"Filter: Cwd\");";
      Snapshot "for mode in [SessionFilterMode::Cwd, SessionFilterMode::Repo] \
               { let mut request = next_page_request(&mut local_requests, \
               \"local listing\").await; assert_eq!( (request.filter_mode, \
               request.cwd_filter.as_ref()), (mode, Some(&cwd)) ); // Fail \
               Cwd immediately an...";
      Check "// The first Cloud request must be the unfiltered listing. for \
            requests in [&mut local_requests, &mut cloud_requests] { let \
            page = next_page_request(requests, \"all sessions\").await; \
            assert_eq!( (page.filter_mode, page.cwd_filter), \
            (SessionFilterMode::All, N...";
      Act "drop(picker);";
      Act "task.await.unwrap();" ]

(* src/resume_picker/sources_tests.rs:176 *)
let mixed_sources_keep_indexed_and_recovery_modes_separate () =
  scenario
    [ Setup "let (mut indexed, mut indexed_requests, indexed_events) = \
            source();";
      Act "indexed.initial_mode = PageLoadMode::StateDbOnly;";
      Setup "let (mut recovering, mut recovering_requests, \
            recovering_events) = source();";
      Act "recovering.initial_mode = PageLoadMode::StateDbOnly;";
      Setup "let (remote, mut remote_requests, remote_events) = source();";
      Setup "let (output, mut events) = mpsc::unbounded_channel();";
      Setup "let PickerBackground { loader, task }";
      Act "= spawn(vec![indexed, recovering, remote], output);";
      Act "loader(request(/*token*/ 1, /*cursor*/ None));";
      Act "for (requests, expected) in [ (&mut indexed_requests, \
          PageLoadMode::StateDbOnly), (&mut recovering_requests, \
          PageLoadMode::StateDbOnly), (&mut remote_requests, \
          PageLoadMode::StoreDefault), ] { let page = \
          next_page_request(requests, \"initial source listing\")...";
      Act "remote_events .send(reply( /*token*/ 1, ThreadId::new(), \
          /*cursor*/ None, )) .unwrap();";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::PartialPage { .. } ));";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::Page { .. } ));";
      Act "indexed_events .send(reply( /*token*/ 1, ThreadId::new(), \
          Some(\"indexed-next\"), )) .unwrap();";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::PartialPage { .. } ));";
      Act "recovering_events .send(BackgroundEvent::Page { request_token: \
          1, search_token: None, mode: PageLoadMode::StateDbOnly, page: \
          Err(std::io::Error::other(\"indexed listing failed\")), }) \
          .unwrap();";
      Setup "let fallback = next_page_request(&mut recovering_requests, \
            \"source-specific repair\").await;";
      Check "assert_eq!(fallback.mode, PageLoadMode::StoreDefault);";
      Act "recovering_events .send(reply( /*token*/ 1, ThreadId::new(), \
          Some(\"recovery-next\"), )) .unwrap();";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::PartialPage { .. } ));";
      Act "loader(request(/*token*/ 2, Some(PageCursor::Catalog)));";
      Act "for (requests, expected_mode, expected_cursor) in [ ( &mut \
          indexed_requests, PageLoadMode::StateDbOnly, \"indexed-next\", \
          ), ( &mut recovering_requests, PageLoadMode::StoreDefault, \
          \"recovery-next\", ), ] { let page = \
          next_page_request(requests, \"continuation p...";
      Check "assert!(remote_requests.try_recv().is_err());";
      Act "drop(loader);";
      Act "task.await.unwrap();" ]

(* src/resume_picker/sources_tests.rs:269 *)
let sources_stream_rows_and_route_actions_to_each_source () =
  scenario
    [ Setup "let (first, mut first_requests, first_events) = source();";
      Setup "let first_id = first.backend_id;";
      Setup "let (second, mut second_requests, second_events) = source();";
      Setup "let second_id = second.backend_id;";
      Setup "let (third, mut third_requests, third_events) = source();";
      Setup "let (output, mut events) = mpsc::unbounded_channel();";
      Setup "let PickerBackground { loader, task }";
      Act "= spawn(vec![first, second, third], output);";
      Setup "let PickerLoadRequest::Page(mut initial_request) = \
            request(/*token*/ 1, /*cursor*/ None) else { unreachable!() };";
      Act "initial_request.mode = PageLoadMode::StateDbOnly;";
      Act "loader(PickerLoadRequest::Page(initial_request));";
      Act "for requests in [ &mut first_requests, &mut second_requests, \
          &mut third_requests, ] { assert!(matches!( \
          requests.recv().await, Some(PickerLoadRequest::Page(_)) )); }";
      Setup "let thread = ThreadId::new();";
      Act "second_events .send(BackgroundEvent::Page { request_token: 1, \
          search_token: None, mode: PageLoadMode::StateDbOnly, page: \
          Err(std::io::Error::other(\"indexed listing failed\")), }) \
          .unwrap();";
      Check "assert!(events.try_recv().is_err());";
      Setup "let Some(PickerLoadRequest::Page(fallback_request)) = \
            second_requests.recv().await else { panic!(\"expected \
            source-specific fallback\") };";
      Check "assert_eq!(fallback_request.mode, PageLoadMode::StoreDefault);";
      Act "second_events .send(reply(/*token*/ 1, thread, \
          Some(\"second-next\"))) .unwrap();";
      Setup "let BackgroundEvent::PartialPage { page, .. }";
      Act "= next(&mut events).await else { panic!(\"expected responsive \
          source page\") };";
      Check "assert_eq!(page.rows[0].backend_id, Some(second_id));";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::Page { mode: PageLoadMode::StoreDefault, \
            page: Ok(_), .. } ));";
      Act "loader(request(/*token*/ 2, Some(PageCursor::Catalog)));";
      Setup "let Some(PickerLoadRequest::Page(second_page)) = \
            second_requests.recv().await else { panic!(\"expected the \
            responsive source to continue\") };";
      Check "assert!( matches!(second_page.cursor, \
            Some(PageCursor::AppServer(cursor)) if cursor == \
            \"second-next\") );";
      Check "assert!(first_requests.try_recv().is_err());";
      Act "first_events .send(reply(/*token*/ 1, thread, \
          Some(\"first-next\"))) .unwrap();";
      Setup "let BackgroundEvent::PartialPage { page, .. }";
      Act "= next(&mut events).await else { panic!(\"expected other \
          source page\") };";
      Check "assert_eq!(page.rows[0].backend_id, Some(first_id));";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::Page { request_token: 2, page: Ok(_), .. } \
            ));";
      Act "loader(request(/*token*/ 3, Some(PageCursor::Catalog)));";
      Setup "let Some(PickerLoadRequest::Page(next_page)) = \
            first_requests.recv().await else { panic!(\"expected the newly \
            ready source to continue\") };";
      Check "assert_eq!(next_page.mode, PageLoadMode::StateDbOnly);";
      Check "assert!( matches!(next_page.cursor, \
            Some(PageCursor::AppServer(cursor)) if cursor == \
            \"first-next\") );";
      Check "assert!(second_requests.try_recv().is_err());";
      Act "loader(PickerLoadRequest::Archive { backend_id: first_id, \
          thread_id: thread, });";
      Check "assert!( matches!(first_requests.recv().await, \
            Some(PickerLoadRequest::Archive { backend_id, thread_id }) if \
            (backend_id, thread_id) == (first_id, thread)) );";
      Setup "let (_cancel, cancellation) = oneshot::channel();";
      Act "loader(PickerLoadRequest::Transcript { backend_id: second_id, \
          thread_id: thread, cancellation, });";
      Check "assert!( matches!(second_requests.recv().await, \
            Some(PickerLoadRequest::Transcript { backend_id, thread_id, .. \
            }) if (backend_id, thread_id) == (second_id, thread)) );";
      Act "drop(third_events);";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::SourceError { .. } ));";
      Act "second_events .send(reply( /*token*/ 2, ThreadId::new(), \
          /*cursor*/ None, )) .unwrap();";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::PartialPage { .. } ));";
      Act "first_events .send(reply( /*token*/ 3, ThreadId::new(), \
          /*cursor*/ Some(\"last-page\"), )) .unwrap();";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::PartialPage { .. } ));";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::Page { page: Ok(_), .. } ));";
      Act "loader(request(/*token*/ 4, Some(PageCursor::Catalog)));";
      Setup "let Some(PickerLoadRequest::Page(last_page)) = \
            first_requests.recv().await else { panic!(\"expected last \
            page\") };";
      Check "assert!( matches!(last_page.cursor, \
            Some(PageCursor::AppServer(cursor)) if cursor == \
            \"last-page\") );";
      Act "first_events .send(BackgroundEvent::Page { request_token: 4, \
          search_token: None, mode: PageLoadMode::StateDbOnly, page: \
          Err(std::io::Error::other(\"last page failed\")), }) \
          .unwrap();";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::SourceError { .. } ));";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::Page { request_token: 4, page: Ok(_), .. } \
            ));";
      Act "drop(loader);";
      Act "task.await.unwrap();";
      Check "assert!(first_requests.recv().await.is_none());";
      Check "assert!(second_requests.recv().await.is_none());" ]

(* src/resume_picker/sources_tests.rs:435 *)
let late_source_failure_clears_pending_cursor () =
  scenario
    [ Setup "let (first, mut first_requests, first_events) = source();";
      Setup "let (second, mut second_requests, second_events) = source();";
      Setup "let (output, mut events) = mpsc::unbounded_channel();";
      Setup "let PickerBackground { loader, task }";
      Act "= spawn(vec![first, second], output);";
      Act "loader(request(/*token*/ 1, /*cursor*/ None));";
      Act "first_requests.recv().await.unwrap();";
      Act "second_requests.recv().await.unwrap();";
      Act "first_events .send(reply( /*token*/ 1, ThreadId::new(), \
          /*cursor*/ None, )) .unwrap();";
      Setup "let BackgroundEvent::PartialPage { page, .. }";
      Act "= next(&mut events).await else { panic!(\"expected first \
          source page\") };";
      Check "assert!(matches!(page.next_cursor, \
            Some(PageCursor::SourcesPending)));";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::Page { .. } ));";
      Act "second_events .send(BackgroundEvent::Page { request_token: 1, \
          search_token: None, mode: PageLoadMode::StoreDefault, page: \
          Err(std::io::Error::other(\"source failed\")), }) .unwrap();";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::SourceError { next_cursor: None, .. } ));";
      Act "drop(loader);";
      Act "task.await.unwrap();" ]

(* src/resume_picker/sources_tests.rs:481 *)
let late_source_failure_finishes_catalog_progress () =
  scenario
    [ Setup "let (first, mut first_requests, first_events) = source();";
      Setup "let (second, mut second_requests, second_events) = source();";
      Setup "let (output, mut events) = mpsc::unbounded_channel();";
      Setup "let PickerBackground { loader, task }";
      Act "= spawn(vec![first, second], output);";
      Act "loader(request(/*token*/ 1, /*cursor*/ None));";
      Act "first_requests.recv().await.unwrap();";
      Act "second_requests.recv().await.unwrap();";
      Act "first_events .send(BackgroundEvent::Page { request_token: 1, \
          search_token: None, mode: PageLoadMode::StoreDefault, page: \
          Ok(page( Vec::new(), /*next_cursor*/ None, \
          /*num_scanned_files*/ 0, /*reached_scan_cap*/ false, )), }) \
          .unwrap();";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::PartialPage { .. } ));";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::Page { page: Ok(PickerPage { next_cursor: \
            Some(PageCursor::SourcesPending), .. }), .. } ));";
      Act "second_events .send(BackgroundEvent::Page { request_token: 1, \
          search_token: None, mode: PageLoadMode::StoreDefault, page: \
          Err(std::io::Error::other(\"listing failed\")), }) .unwrap();";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::SourceError { next_cursor: None, .. } ));";
      Act "drop(loader);";
      Act "task.await.unwrap();" ]

(* src/resume_picker/sources_tests.rs:536 *)
let single_source_initial_failure_preserves_fallback_error () =
  scenario
    [ Setup "let (mut source, mut requests, replies) = source();";
      Act "source.initial_mode = PageLoadMode::StateDbOnly;";
      Setup "let (output, mut events) = mpsc::unbounded_channel();";
      Setup "let PickerBackground { loader, task }";
      Act "= spawn(vec![source], output);";
      Setup "let PickerLoadRequest::Page(mut initial) = request(/*token*/ \
            1, /*cursor*/ None) else { unreachable!() };";
      Act "initial.mode = PageLoadMode::StateDbOnly;";
      Act "loader(PickerLoadRequest::Page(initial));";
      Setup "let initial = next_page_request(&mut requests, \"initial \
            listing\").await;";
      Check "assert_eq!(initial.mode, PageLoadMode::StateDbOnly);";
      Act "replies .send(BackgroundEvent::Page { request_token: 1, \
          search_token: None, mode: PageLoadMode::StateDbOnly, page: \
          Err(std::io::Error::other(\"indexed listing failed\")), }) \
          .unwrap();";
      Setup "let fallback = next_page_request(&mut requests, \"store \
            fallback\").await;";
      Check "assert_eq!(fallback.mode, PageLoadMode::StoreDefault);";
      Act "replies .send(BackgroundEvent::Page { request_token: 1, \
          search_token: None, mode: PageLoadMode::StoreDefault, page: \
          Err(std::io::Error::other(\"store listing failed\")), }) \
          .unwrap();";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::SourceError { .. } ));";
      Setup "let BackgroundEvent::Page { mode, page: Err(err), .. }";
      Act "= next(&mut events).await else { panic!(\"expected the \
          fallback error\") };";
      Check "assert_eq!(mode, PageLoadMode::StoreDefault);";
      Check "assert_eq!(err.to_string(), \"store listing failed\");";
      Setup "let PickerLoadRequest::Page(mut recovery) = request(/*token*/ \
            2, /*cursor*/ None) else { unreachable!() };";
      Act "recovery.listing_token = 1;";
      Act "loader(PickerLoadRequest::Page(recovery));";
      Setup "let recovery = next_page_request(&mut requests, \"explicit \
            recovery request\").await;";
      Check "assert_eq!(recovery.mode, PageLoadMode::StoreDefault);";
      Act "drop(loader);";
      Act "task.await.unwrap();" ]

(* src/resume_picker/sources_tests.rs:593 *)
let reset_rejects_old_replies_and_missing_sources_never_fall_back () =
  scenario
    [ Setup "let (source, mut requests, replies) = source();";
      Setup "let owner = source.backend_id;";
      Setup "let (output, mut events) = mpsc::unbounded_channel();";
      Setup "let PickerBackground { loader, task }";
      Act "= spawn(vec![source], output);";
      Act "loader(request(/*token*/ 1, /*cursor*/ None));";
      Act "requests.recv().await.unwrap();";
      Act "loader(request(/*token*/ 2, /*cursor*/ None));";
      Setup "let stale = ThreadId::new();";
      Setup "let current = ThreadId::new();";
      Act "replies .send(reply(/*token*/ 1, stale, /*cursor*/ None)) \
          .unwrap();";
      Act "replies .send(reply(/*token*/ 2, current, /*cursor*/ None)) \
          .unwrap();";
      Setup "let BackgroundEvent::PartialPage { page, .. }";
      Act "= next(&mut events).await else { panic!(\"expected current \
          page\") };";
      Check "assert_eq!(page.rows[0].backend_id, Some(owner));";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::Page { request_token: 2, .. } ));";
      Act "loader(PickerLoadRequest::Archive { backend_id: \
          BackendId::new(), thread_id: stale, });";
      Check "assert!( matches!(next(&mut events).await, \
            BackgroundEvent::Archive { thread_id, result: Err(_), .. } if \
            thread_id == stale) );";
      Act "requests.recv().await.unwrap();";
      Act "loader(PickerLoadRequest::Archive { backend_id: owner, \
          thread_id: current, });";
      Act "drop(events);";
      Check "assert!( matches!(requests.recv().await, \
            Some(PickerLoadRequest::Archive { thread_id, .. }) if \
            thread_id == current) );";
      Act "task.await.unwrap();";
      Check "assert!(requests.recv().await.is_none());" ]

(* src/resume_picker/sources_tests.rs:640 *)
let reset_does_not_restore_a_disconnected_source () =
  scenario
    [ Setup "let (preferred, mut preferred_requests, preferred_events) = \
            source();";
      Setup "let (fallback, mut fallback_requests, fallback_events) = \
            source();";
      Setup "let owner = fallback.backend_id;";
      Setup "let (output, mut events) = mpsc::unbounded_channel();";
      Setup "let PickerBackground { loader, task }";
      Act "= spawn(vec![preferred, fallback], output);";
      Setup "let PickerLoadRequest::Page(mut initial) = request(/*token*/ \
            1, /*cursor*/ None) else { unreachable!() };";
      Act "initial.mode = PageLoadMode::StateDbOnly;";
      Act "loader(PickerLoadRequest::Page(initial));";
      Act "preferred_requests.recv().await.unwrap();";
      Act "fallback_requests.recv().await.unwrap();";
      Act "drop(preferred_events);";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::SourceError { .. } ));";
      Act "fallback_events .send(reply( /*token*/ 1, ThreadId::new(), \
          /*cursor*/ None, )) .unwrap();";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::PartialPage { .. } ));";
      Check "assert!(matches!( next(&mut events).await, \
            BackgroundEvent::Page { request_token: 1, mode: \
            PageLoadMode::StoreDefault, page: Ok(_), .. } ));";
      Act "loader(request(/*token*/ 2, /*cursor*/ None));";
      Setup "let thread = ThreadId::new();";
      Act "fallback_requests.recv().await.unwrap();";
      Act "fallback_events .send(reply(/*token*/ 2, thread, /*cursor*/ \
          None)) .unwrap();";
      Setup "let BackgroundEvent::PartialPage { page, .. }";
      Act "= next(&mut events).await else { panic!(\"expected fallback \
          page after reset\") };";
      Check "assert_eq!(page.rows[0].backend_id, Some(owner));";
      Act "drop(loader);";
      Act "task.await.unwrap();" ]

(* src/resume_picker/sources_tests.rs:692 *)
let detached_picker_cleanup_drains_accepted_mutations () =
  scenario
    [ Setup "let backend_id = BackendId::new();";
      Setup "let thread_id = ThreadId::new();";
      Setup "let (requests, mut request_rx) = mpsc::unbounded_channel();";
      Setup "let (source_events, source_responses) = \
            mpsc::unbounded_channel();";
      Setup "let (mutation_finished, mutation_completion) = \
            oneshot::channel();";
      Setup "let source_task = tokio::spawn(async move { assert!(matches!( \
            request_rx.recv().await, Some(PickerLoadRequest::Page(_)) )); \
            source_events.closed().await; assert!( \
            matches!(request_rx.recv().await, \
            Some(PickerLoadRequest::Archive { backend_id: source, \
            thread...";
      Setup "let source = Source { backend_id, initial_mode: \
            PageLoadMode::StoreDefault, loader: Arc::new(move |request| { \
            let _ = requests.send(request); }), events: source_responses, \
            task: source_task, };";
      Setup "let (output, events) = mpsc::unbounded_channel();";
      Setup "let PickerBackground { loader, task }";
      Act "= spawn(vec![source], output);";
      Act "loader(request(/*token*/ 1, /*cursor*/ None));";
      Act "loader(PickerLoadRequest::Archive { backend_id, thread_id, });";
      Act "drop(events);";
      Act "drop(task);";
      Act "mutation_completion.await.unwrap();" ]

(* src/resume_picker/sources_tests.rs:731 *)
let partial_failure_keeps_healthy_rows_visible () =
  scenario
    [ Setup "let (mut picker, _) = \
            crate::resume_picker::tests::local_db_first_state();";
      Act "picker.pagination.start_load( /*request_token*/ 42, \
          /*search_token*/ None, PageLoadMode::StoreDefault, );";
      Act "picker .handle_background_event(BackgroundEvent::Page { \
          request_token: 42, search_token: None, mode: \
          PageLoadMode::StoreDefault, page: Ok(page( Vec::new(), \
          /*next_cursor*/ None, /*num_scanned_files*/ 0, \
          /*reached_scan_cap*/ false, )), }) .await .unwrap();";
      Check "assert!(!picker.pagination.is_loading());";
      Setup "let thread = ThreadId::new();";
      Setup "let BackgroundEvent::Page { page: Ok(page), .. }";
      Act "= reply(/*token*/ 42, thread, /*cursor*/ None) else { \
          unreachable!() };";
      Act "picker .handle_background_event(BackgroundEvent::PartialPage { \
          listing_token: picker.listing_token, page, }) .await \
          .unwrap();";
      Act "picker.query = \"missing\".into();";
      Act "picker.apply_filter();";
      Act "picker.search_state = SearchState::Active { token: 1 };";
      Act "picker.pagination.next_cursor = \
          Some(PageCursor::SourcesPending);";
      Act "picker .handle_background_event(BackgroundEvent::SourceError { \
          listing_token: picker.listing_token, next_cursor: None, }) \
          .await .unwrap();";
      Check "assert_eq!(picker.all_rows.len(), 1);";
      Check "assert!(!picker.pagination.is_loading());";
      Check "assert!(matches!(picker.search_state, SearchState::Idle));";
      Setup "let backend = crate::test_backend::VT100Backend::new(/*width*/ \
            80, /*height*/ 1);";
      Setup "let mut terminal = \
            crate::custom_terminal::Terminal::with_options(backend).unwrap();";
      Act "terminal.set_viewport_area(Rect::new(0, 0, 80, 1));";
      Act "{ let mut frame = terminal.get_frame(); let line = \
          search_line(&picker, frame.area().width); \
          frame.render_widget_ref(&line, frame.area()); }";
      Act "terminal.flush().unwrap();";
      Snapshot "insta::assert_snapshot!(\"partial_backend_failure\", \
               terminal.backend().to_string());" ]

(* src/resume_picker/sources_tests.rs:793 *)
let queued_partial_page_from_previous_listing_is_ignored () =
  scenario
    [ Setup "let (mut picker, requests) = \
            crate::resume_picker::tests::local_db_first_state();";
      Act "picker.start_initial_load();";
      Setup "let stale_listing_token = \
            requests.lock().unwrap()[0].listing_token;";
      Act "picker.start_initial_load();";
      Check "assert_ne!(stale_listing_token, picker.listing_token);";
      Act "picker .handle_background_event(BackgroundEvent::PartialPage { \
          listing_token: stale_listing_token, page: page( \
          vec![make_row(\"/repo/stale\", \"2025-01-01T00:00:00Z\", \
          \"stale row\")], /*next_cursor*/ None, /*num_scanned_files*/ \
          1, /*reached_scan_cap*/ false, ), ...";
      Act "picker .handle_background_event(BackgroundEvent::SourceError { \
          listing_token: stale_listing_token, next_cursor: None, }) \
          .await .unwrap();";
      Check "assert!(picker.all_rows.is_empty());";
      Check "assert!(picker.inline_error.is_none());" ]

let all_scenarios =
  [ archived_status_preserves_directory_filter_and_hides_archive_shortcut ();
    archived_session_restore_resumes_after_completion ();
    archived_session_restore_failure_preserves_session_and_allows_retry ();
    archive_cloud_preserves_same_id_current_local_row_and_transcript ();
    begin_page ();
    sources_progress_independently_and_retry_their_own_cursor ();
    reset_rejects_old_completions_without_finishing_new_requests ();
    picker_selections_retain_each_rows_source ();
    directory_scope_changes_only_affect_the_next_listing_cycle ();
    next_page_request ();
    directory_filters_only_query_the_backend_that_owns_the_directory ();
    mixed_sources_keep_indexed_and_recovery_modes_separate ();
    sources_stream_rows_and_route_actions_to_each_source ();
    late_source_failure_clears_pending_cursor ();
    late_source_failure_finishes_catalog_progress ();
    single_source_initial_failure_preserves_fallback_error ();
    reset_rejects_old_replies_and_missing_sources_never_fall_back ();
    reset_does_not_restore_a_disconnected_source ();
    detached_picker_cleanup_drains_accepted_mutations ();
    partial_failure_keeps_healthy_rows_visible ();
    queued_partial_page_from_previous_listing_is_ignored () ]

(* ---- executable semantic pins ---- *)
(* catalog.rs: sources progress independently, an error
   retains the cursor (and first mode) for retry, rows are
   tagged with their backend, exhausted sources stay closed,
   and reset rejects stale completions. *)
let resume_picker_sources_catalog_pin =
  let module P = Codex_resume_picker_pagination in
  let catalog = P.thread_catalog_default () in
  let page cursor =
    { P.rows = [ (None, "thread-1") ];
      P.next_cursor = cursor; P.num_scanned_files = 1;
      P.reached_scan_cap = false }
  in
  match P.begin_page catalog "failed" P.State_db_only with
  | None -> false
  | Some first ->
      P.begin_page catalog "failed" P.State_db_only = None
      && P.catalog_next_cursor catalog [] = Some P.Sources_pending
      && (match
            P.finish_page catalog first
              (Ok (page (Some (P.App_server "failed-next"))))
          with
          | Some (Ok _) -> true
          | _ -> false)
      && (match P.begin_page catalog "failed" P.Store_default with
          | Some failing ->
              failing.P.cursor = Some (P.App_server "failed-next")
              && failing.P.mode = P.State_db_only
              && (match
                    P.finish_page catalog failing (Error "unavailable")
                  with
                  | Some (Error "unavailable") -> true
                  | _ -> false)
              && (match P.begin_page catalog "failed" P.Store_default with
                  | Some retry ->
                      retry.P.cursor
                      = Some (P.App_server "failed-next")
                      && (match
                            P.finish_page catalog retry (Ok (page None))
                          with
                          | Some (Ok done_page) ->
                              done_page.P.rows
                              = [ (Some "failed", "thread-1") ]
                          | _ -> false)
                      && P.begin_page catalog "failed" P.State_db_only
                         = None
                  | None -> false)
          | None -> false)
      && (let catalog = P.thread_catalog_default () in
          match P.begin_page catalog "backend" P.Store_default with
          | None -> false
          | Some old ->
              P.catalog_reset catalog;
              (match P.begin_page catalog "backend" P.Store_default with
               | None -> false
               | Some current ->
                   P.finish_page catalog old (Ok (page None)) = None
                   && P.begin_page catalog "backend" P.Store_default
                      = None
                   && (match
                         P.finish_page catalog current (Ok (page None))
                       with
                       | Some (Ok done_page) ->
                           done_page.P.rows
                           = [ (Some "backend", "thread-1") ]
                       | _ -> false)))
