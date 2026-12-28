(* codex pager permission reactive resume footer checks: body transcription.
   Upstream: pager overlay, permission discovery, reactive, realtime, resume permission and picker footer tests
   at 52baeae (42 declarations), as ordered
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

(* ---- src/pager_overlay.rs ---- *)

(* src/pager_overlay.rs:528 *)
let paragraph_block () =
  scenario
    [ Setup "let text = Text::from( (0..lines) .map(|i| Line::from(format!( \
       \"{label}{i}\"))) .collect::<Vec<_>>(), );";
      Act "Box::new(Paragraph::new(text)) as Box<dyn Renderable>" ]

(* src/pager_overlay.rs:537 *)
let default_pager_keymap () =
  scenario
    [ Act "crate::keymap::RuntimeKeymap::defaults().pager.clone()" ]

(* src/pager_overlay.rs:541 *)
let static_overlay () =
  scenario
    [ Act "StaticOverlay::with_title(lines, title.to_string(), default_pa \
       ger_keymap())" ]

(* src/pager_overlay.rs:545 *)
let pager_view () =
  scenario
    [ Act "PagerView::new( renderables, title.to_string(), scroll_offset, \
        default_pager_keymap(), )" ]

(* src/pager_overlay.rs:559 *)
let footer_hints_display_chords_without_internal_dispatch_keys () =
  scenario
    [ Act "use codex_config::types::KeybindingSpec;";
      Act "use codex_config::types::KeybindingsSpec;";
      Act "use codex_config::types::TuiKeymap;";
      Setup "let mut config = TuiKeymap::default();";
      Act "config.pager.page_up = Some(KeybindingsSpec::One(KeybindingSpe \
       c( \"ctrl-x page-up\".to_string(), )));";
      Setup "let keymap = crate::keymap::RuntimeKeymap::from_config(&config \
       ).expect(\"valid pager chord\");";
      Check "assert_eq!( first_or_empty(&keymap.pager, \"page_up\", &keymap \
       .pager.page_up), vec![ShortcutHint::Chord { prefix: key..." ]

(* src/pager_overlay.rs:581 *)
let static_overlay_snapshot_basic () =
  scenario
    [ Setup "let mut overlay = static_overlay( vec![\"one\".into(), \"two\" \
       .into(), \"three\".into()], \"S T A T I C\", );";
      Setup "let mut term = Terminal::new(TestBackend::new( 40, 10)).expect \
       (\"term\");";
      Act "term.draw(|f| overlay.render(f.area(), f.buffer_mut())) .expec \
       t(\"draw\");";
      Snapshot "assert_snapshot!(term.backend());" ]

(* src/pager_overlay.rs:594 *)
let static_overlay_wraps_long_lines () =
  scenario
    [ Setup "let mut overlay = static_overlay( vec![\"a very long line that \
        should wrap when rendered within a narrow pager overl...";
      Setup "let mut term = Terminal::new(TestBackend::new( 24, 8)).expect( \
       \"term\");";
      Act "term.draw(|f| overlay.render(f.area(), f.buffer_mut())) .expec \
       t(\"draw\");";
      Snapshot "assert_snapshot!(term.backend());" ]

(* src/pager_overlay.rs:606 *)
let pager_view_content_height_counts_renderables () =
  scenario
    [ Setup "let pv = pager_view( vec![ paragraph_block(\"a\", 2), paragrap \
       h_block(\"b\", 3), ], \"T\", 0, );";
      Check "assert_eq!(pv.content_height( 80), 5);" ]

(* ---- src/permission_discovery_tests.rs ---- *)

(* src/permission_discovery_tests.rs:11 *)
let discovery_preserves_config_scope_and_bounds_server_requests () =
  scenario
    [ Setup "let home = tempfile::tempdir().unwrap();";
      Act "for case in [ \"local\", \"session-only\", \"remote\", \"remot \
       e-default\", \"thread\", \"legacy\", \"empty\", \"unsupported \
       \", \"con...";
      Check "panic!(\"expected discovery result\")";
      Check "assert!(result.unwrap_err().contains(error));";
      Check "assert!(discovery.profiles.is_empty());";
      Check "assert_eq!(serde_json::to_value(&discovery.profiles).unwrap(), \
        data);";
      Check "assert_eq!( discovery.requirements, Some(serde_json::from_valu \
       e(requirements.clone()).unwrap()) );" ]

(* src/permission_discovery_tests.rs:187 *)
let cloud_discovery_reports_server_selected_permissions_without_sending_requests () =
  scenario
    [ Setup "let home = tempfile::tempdir().unwrap();";
      Setup "let config = ConfigBuilder::default() .codex_home(home.path(). \
       to_path_buf()) .build() .await .unwrap();";
      Setup "let (client, mut commands, _events) = codex_app_server_client: \
       :CloudClient::channel( 1);";
      Setup "let session = AppServerSession::new( crate::backend_id::Backen \
       dId::new(), codex_app_server_client::AppServerClient:...";
      Check "panic!(\"expected discovery result\")";
      Snapshot "insta::assert_snapshot!(result.unwrap_err(), @\"Cloud conversa \
       tions use server-selected permissions.\");";
      Check "assert!(commands.try_recv().is_err());" ]

(* ---- src/reactive_tests.rs ---- *)

(* src/reactive_tests.rs:8 *)
let bindings_share_work_and_keep_the_last_value_on_refresh_failure () =
  scenario
    [ Setup "let (frames, mut draws) = FrameRequester::test_channel();";
      Setup "let mut reads = Resources::default();";
      Snapshot "assert_eq!(first.snapshot(), None);";
      Check "assert_eq!(second.ready().await, Ok(Arc::new(42)));";
      Snapshot "assert_eq!(first.snapshot(), Some(Arc::new(42)));";
      Snapshot "assert_eq!(refresh.snapshot(), first.snapshot());";
      Check "assert_eq!(refresh.ready().await, Err(\"offline\".into()));" ]

(* src/reactive_tests.rs:27 *)
let clearing_detaches_old_results_and_changing_input_cancels_orphaned_reads () =
  scenario
    [ Setup "let frames = FrameRequester::test_dummy();";
      Setup "let mut reads = Resources::default();";
      Setup "let (send, recv) = oneshot::channel();";
      Setup "let mut old = reads.bind( 0, frames.clone(), async { Ok(recv.a \
       wait.unwrap()) }, );";
      Check "assert_eq!(new.ready().await, Ok(Arc::new(2)));";
      Check "assert_eq!(old.ready().await, Ok(Arc::new(1)));";
      Snapshot "assert_eq!(new.snapshot(), Some(Arc::new(2)));" ]

(* src/reactive_tests.rs:56 *)
let guarded_refresh_retains_cached_history_until_revocation () =
  scenario
    [ Setup "let cached = Some(Arc::new(\"cached\"));";
      Act "for result in [Some(Ok(Arc::new(\"new\"))), Some(Err(\"offline \
       \".into())), None]";
      Snapshot "assert_eq!(view.snapshot(), None);";
      Snapshot "assert_eq!(view.snapshot(), cached);";
      Check "assert_eq!(view.ready().await, result);";
      Snapshot "assert_eq!(view.snapshot(), result.ok().or_else(|| cached.clon \
       e()));";
      Snapshot "assert_eq!(view.snapshot(), None);" ]

(* src/reactive_tests.rs:84 *)
let task_progress_and_cancellation_do_not_require_ui_polls () =
  scenario
    [ Setup "let ui = std::thread::current().id();";
      Setup "let (started, running) = oneshot::channel();";
      Setup "let (mut release, wait) = oneshot::channel();";
      Check "assert_ne!(tokio::time::timeout(timeout, running).await??, ui) \
       ;";
      Check "assert!(!release.is_closed());";
      Check "assert_eq!(Task::take(&mut slot).await, Some(42));";
      Check "assert_eq!(Task::take(&mut slot).await, None);" ]

(* ---- src/realtime_call_tests.rs ---- *)

(* src/realtime_call_tests.rs:39 *)
let key_a_const =
  "const KEY_A: &str = \"test-realtime-key-a\""

(* src/realtime_call_tests.rs:40 *)
let key_b_const =
  "const KEY_B: &str = \"test-realtime-key-b\""

(* src/realtime_call_tests.rs:42 *)
let sign_in () =
  scenario
    [ Act "write_chatgpt_auth( config.codex_home.as_path(), ChatGptAuthFi \
       xture::new(key) .account_id(key) .chatgpt_account_id(..." ]

(* src/realtime_call_tests.rs:53 *)
let create_call () =
  scenario
    [ Setup "let thread: Thread = serde_json::from_value(json!({ \"id\": \" \
       00000000-0000-0000-0000-000000000014\", \"sessionId\": \"000.. \
       .";
      Setup "let call = client .create( config, super::CallBackend::Local,  \
       &thread, \"offer-sdp\".to_string(), ) .await .map_err(|...";
      Check "assert_eq!( (call.call_id, String::from(call.answer_sdp)), (\" \
       rtc_tui\".to_string(), \"answer-sdp\".to_string()), );";
      Act "Ok(())" ]

(* src/realtime_call_tests.rs:78 *)
let local_calls_share_runtime_and_follow_auth_changes () =
  scenario
    [ Act "skip_if_no_network!(Ok(()));";
      Setup "let modes = [RuntimeAuthMode::DualHeader, RuntimeAuthMode::Ass \
       ertionOnly];";
      Check "assert!(controller.publish(policy.revision(), DestinationPolic \
       y::Unrestricted));";
      Check "assert!(account_a_permit.check().is_err());";
      Check "assert!(controller.publish(policy.revision(), DestinationPolic \
       y::Unrestricted));";
      Check "assert!(create_call(&client, &config).await.is_err());";
      Check "assert!(!request.headers.contains_key(\"x-openai-agent-asserti \
       on\"));" ]

(* src/realtime_call_tests.rs:232 *)
let local_calls_require_chatgpt_even_with_provider_credentials () =
  scenario
    [ Act "skip_if_no_network!(Ok(()));";
      Act "if std::env::var(PROBE_SERVER).is_ok()";
      Check "assert!(create_call(&client, &config).await.is_err());";
      Check "assert!(create_call(&client, &config).await.is_err());";
      Check "assert!(create_call(&client, &config).await.is_err());";
      Check "assert!(create_call(&client, &config).await.is_err());";
      Check "assert!(create_call(&client, &config).await.is_err());" ]

(* ---- src/resume_permissions_tests.rs ---- *)

(* src/resume_permissions_tests.rs:8 *)
let only_direct_launch_choices_override_saved_permissions () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let profile = home.path().join(\"work.config.toml\");";
      Check "assert_eq!( ResumePermissions::from_overrides(&config, &Config \
       Overrides::default()), ResumePermissions::default(), );";
      Check "assert_eq!(fork.profile_id.as_deref(), Some(\":read-only\"));";
      Check "assert_eq!( fork.approval_policy, Some(codex_protocol::protoco \
       l::AskForApproval::Never) );";
      Check "assert_eq!( ResumePermissions::from_overrides(&direct_rules, & \
       ConfigOverrides::default()), ResumePermissions { prof...";
      Check "assert_eq!( ResumePermissions::from_overrides( &config, &Confi \
       gOverrides { default_permissions: Some(\":read-only\".i..." ]

(* ---- src/resume_picker.rs ---- *)

(* src/resume_picker.rs:87 *)
let color_tests_decl =
  "mod color_tests; #[cfg(test)] #[path = \"resume_picker_paginat \
   ion_error_tests.rs\"] mod pagination_error_tests; use page_loa \
   ding::PageCwdFilter; use page_loading::PageLoadMode; use page_ \
   loading::Pagin"

(* src/resume_picker.rs:91 *)
let pagination_error_tests_decl =
  "mod pagination_error_tests; use page_loading::PageCwdFilter; u \
   se page_loading::PageLoadMode; use page_loading::PaginationSta \
   te; #[path = \"resume_picker_transcript_preview.rs\"] mod tran \
   script_preview"

(* src/resume_picker.rs:4285 *)
let cloud_picker_pages_send_desktop_originators () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Check "panic!(\"expected a Cloud request\");";
      Check "panic!(\"expected thread/list\");";
      Check "assert_eq!(params, expected);";
      Check "assert!( matches!(page.unwrap().next_cursor, Some(PageCursor:: \
       AppServer(cursor)) if cursor == \"next\") );" ]

(* src/resume_picker.rs:4359 *)
let page_only_loader () =
  scenario
    [ Act "Arc::new(move |request| { if let PickerLoadRequest::Page(reque \
       st) = request { loader(request); } })" ]

(* src/resume_picker.rs:4367 *)
let deliver_page () =
  scenario
    [ Act "state .handle_background_event(BackgroundEvent::Page { request \
       _token: request.request_token, search_token: request...." ]

(* src/resume_picker.rs:4383 *)
let ok_page () =
  scenario
    [ Setup "let n = rows.len();";
      Act "Ok(page(rows, next_cursor, n, false))" ]

(* src/resume_picker.rs:4388 *)
let make_row () =
  scenario
    [ Setup "let timestamp = parse_timestamp_str(ts).expect(\"timestamp sho \
       uld parse\");";
      Act "Row";
      Act "backend_id: None, history_mode: None, path: Some(PathBuf::from \
       (path)), preview: preview.to_string(), thread_id: Non..." ]

(* src/resume_picker.rs:4404 *)
let local_db_first_state () =
  scenario
    [ Setup "let requests = Arc::new(Mutex::new(Vec::new()));";
      Setup "let request_sink = Arc::clone(&requests);";
      Setup "let loader = page_only_loader(move |request| { request_sink.lo \
       ck().unwrap().push(request); });";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.initial_page_mode = PageLoadMode::StateDbOnly;";
      Act "(state, requests)" ]

(* src/resume_picker.rs:4423 *)
let footer_lines_text () =
  scenario
    [ Act "footer_hint_lines(state, width) .into_iter() .map(|line| line. \
       to_string()) .collect::<Vec<_>>() .join(\"\\n\")" ]

(* src/resume_picker.rs:4431 *)
let footer_snapshot () =
  scenario
    [ Act "use crate::custom_terminal::Terminal;";
      Act "use crate::test_backend::VT100Backend;";
      Setup "let backend = VT100Backend::new(width, 4);";
      Setup "let mut terminal = Terminal::with_options(backend).expect(\"te \
       rminal\");";
      Act "terminal.set_viewport_area(Rect::new(0, 0, width, 4));";
      Setup "let mut frame = terminal.get_frame();";
      Setup "let area = frame.area();" ]

(* src/resume_picker.rs:4455 *)
let render_picker_list () =
  scenario
    [ Act "use crate::custom_terminal::Terminal;";
      Act "use crate::test_backend::VT100Backend;";
      Setup "let backend = VT100Backend::new(width, height);";
      Setup "let mut terminal = Terminal::with_options(backend).expect(\"te \
       rminal\");";
      Act "terminal.set_viewport_area(Rect::new(0, 0, width, height));";
      Setup "let mut frame = terminal.get_frame();";
      Setup "let area = frame.area();" ]

(* src/resume_picker.rs:4472 *)
let row_display_preview_prefers_thread_name () =
  scenario
    [ Setup "let row = Row";
      Act "backend_id: None, history_mode: None, path: Some(PathBuf::from \
       (\"/tmp/a.jsonl\")), preview: String::from(\"first messa...";
      Check "assert_eq!(row.display_preview(), \"My session\");" ]

(* src/resume_picker.rs:4490 *)
let linked_worktree_sessions_follow_directory_scope () =
  scenario
    [ Setup "let root = tempfile::tempdir().expect(\"temporary repository\" \
       );";
      Setup "let primary = root.path().join(\"primary\");";
      Check "assert!(state.filtered_rows.is_empty());";
      Check "assert_eq!(state.filtered_rows, vec![row.clone()]);";
      Snapshot "assert_snapshot!( \"resume_picker_linked_worktree\", render_pi \
       cker_list(&state, 100, 12) );";
      Check "assert_eq!( repository_cwd_filter(&primary, false), ThreadList \
       CwdFilter::Many(vec![ primary.display().to_string(), ...";
      Check "assert_eq!( repository_cwd_filter(&primary, true), single );" ]

(* src/resume_picker.rs:4695 *)
let local_picker_thread_list_params_include_cwd_filter () =
  scenario
    [ Setup "let cwd_filter = picker_cwd_filter( Path::new(\"/tmp/project\" \
       ), false, false, None, );";
      Setup "let params = thread_list_params( Some(String::from(\"cursor-1 \
       \")), cwd_filter.map(|cwd| ThreadListCwdFilter::One(cwd....";
      Check "assert_eq!( params.cwd, Some(ThreadListCwdFilter::One(String:: \
       from(\"/tmp/project\"))) );";
      Check "assert!(params.use_state_db_only);" ]

(* src/resume_picker.rs:4720 *)
let local_db_first_treats_empty_later_page_as_end_of_db_listing () =
  scenario
    [ Setup "let (mut state, requests) = local_db_first_state();";
      Act "state.start_initial_load();";
      Setup "let db_request = requests.lock().unwrap()[0].clone();";
      Check "assert_eq!(later_db_request.mode, PageLoadMode::StateDbOnly);";
      Check "assert_eq!(requests.lock().unwrap().len(), 2);";
      Check "assert_eq!(state.all_rows[0].preview, \"indexed metadata\");";
      Check "assert!(state.pagination.next_cursor.is_none());" ]

(* src/resume_picker.rs:4754 *)
let local_db_first_falls_back_when_initial_db_page_is_empty () =
  scenario
    [ Setup "let (mut state, requests) = local_db_first_state();";
      Act "state.start_initial_load();";
      Check "assert_eq!(fallback_request.mode, PageLoadMode::StoreDefault);";
      Check "assert!(fallback_request.cursor.is_none());";
      Check "assert_eq!( state .all_rows .iter() .map(|row| row.preview.as_ \
       str()) .collect::<Vec<_>>(), vec![ \"first store resul...";
      Check "assert_eq!(state.pagination.num_scanned_files, 3);";
      Snapshot "assert_snapshot!( \"resume_picker_db_fallback_transition\", fo \
       rmat!( \"---- loading fallback ----\\n{loading_snapshot}\\..." ]

(* src/resume_picker.rs:4848 *)
let local_db_first_accepts_db_thread_id_and_latest_history_mode () =
  scenario
    [ Setup "let (mut state, requests) = local_db_first_state();";
      Act "state.start_initial_load();";
      Setup "let db_request = requests.lock().unwrap()[0].clone();";
      Setup "let thread_id = ThreadId::new();";
      Setup "let mut row = make_row( \"/tmp/missing-rollout.jsonl\", \"2025 \
       -01-01T00:00:00Z\", \"indexed metadata\", );";
      Act "row.thread_id = Some(thread_id);";
      Check "assert!(matches!( selection, Some(SessionSelection::Resume(Ses \
       sionTarget { thread_id: selected_thread_id, cwd: Some..." ]

(* src/resume_picker.rs:4897 *)
let row_search_matches_metadata_fields () =
  scenario
    [ Setup "let thread_id = ThreadId::from_string(\"019dabc1-0ef5-7431-b81 \
       c-03037f51f62c\").expect(\"thread id\");";
      Setup "let row = Row";
      Act "backend_id: None, history_mode: None, path: Some(PathBuf::from \
       (\"/tmp/a.jsonl\")), preview: String::from(\"first messa...";
      Check "assert!(row.matches_query(\"session-picker\"));";
      Check "assert!(row.matches_query(\"fcoury\"));";
      Check "assert!(row.matches_query(&thread_id.to_string()[..8]));" ]

(* src/resume_picker.rs:4919 *)
let relative_time_formats_zero_seconds_as_now () =
  scenario
    [ Setup "let reference = DateTime::parse_from_rfc3339(\"2026-05-02T12:0 \
       0:00Z\") .expect(\"valid timestamp\") .with_timezone(&Utc);";
      Check "assert_eq!(format_relative_time(reference, Some(reference)),  \
       \"now\");";
      Check "assert_eq!( format_relative_time(reference, Some(reference - D \
       uration::seconds(1))), \"1s ago\" );" ]

(* src/resume_picker.rs:4932 *)
let long_relative_time_uses_words () =
  scenario
    [ Setup "let reference = DateTime::parse_from_rfc3339(\"2026-05-02T12:0 \
       0:00Z\") .expect(\"valid timestamp\") .with_timezone(&Utc);";
      Check "assert_eq!(format_relative_time_long(reference, reference), \" \
       now\");";
      Check "assert_eq!( format_relative_time_long(reference, reference - D \
       uration::minutes(20)), \"20 minutes ago\" );";
      Check "assert_eq!( format_relative_time_long(reference, reference - D \
       uration::hours(1)), \"1 hour ago\" );" ]

(* src/resume_picker.rs:4949 *)
let expanded_session_details_include_metadata () =
  scenario
    [ Setup "let thread_id = ThreadId::from_string(\"019dabc1-0ef5-7431-b81 \
       c-03037f51f62c\").expect(\"thread id\");";
      Setup "let loader = page_only_loader(|_| {});";
      Check "assert!(rendered.contains( \"Session: feat(tui): add raw scrol \
       lback mode (019dabc1-0ef5-7431-b81c-03037f51f62c)\" ));";
      Check "assert!(rendered.contains(\"Created: 17 minutes ago · 2026-05- \
       02 14:31:08\"));";
      Check "assert!(rendered.contains(\"Updated: now · 2026-05-02 14:48:19 \
       \"));";
      Check "assert!(rendered.contains(&format!(\"Directory: {expected_dire \
       ctory}\")));";
      Snapshot "insta::assert_snapshot!( render_expanded_session_details(&row, \
        &state, 53)[0].to_string(), @\" │ Session: ☁️ feat(tu..." ]

let all_scenarios =
  [ paragraph_block ();
    default_pager_keymap ();
    static_overlay ();
    pager_view ();
    footer_hints_display_chords_without_internal_dispatch_keys ();
    static_overlay_snapshot_basic ();
    static_overlay_wraps_long_lines ();
    pager_view_content_height_counts_renderables ();
    discovery_preserves_config_scope_and_bounds_server_requests ();
    cloud_discovery_reports_server_selected_permissions_without_sending_requests ();
    bindings_share_work_and_keep_the_last_value_on_refresh_failure ();
    clearing_detaches_old_results_and_changing_input_cancels_orphaned_reads ();
    guarded_refresh_retains_cached_history_until_revocation ();
    task_progress_and_cancellation_do_not_require_ui_polls ();
    sign_in ();
    create_call ();
    local_calls_share_runtime_and_follow_auth_changes ();
    local_calls_require_chatgpt_even_with_provider_credentials ();
    only_direct_launch_choices_override_saved_permissions ();
    cloud_picker_pages_send_desktop_originators ();
    page_only_loader ();
    deliver_page ();
    ok_page ();
    make_row ();
    local_db_first_state ();
    footer_lines_text ();
    footer_snapshot ();
    render_picker_list ();
    row_display_preview_prefers_thread_name ();
    linked_worktree_sessions_follow_directory_scope ();
    local_picker_thread_list_params_include_cwd_filter ();
    local_db_first_treats_empty_later_page_as_end_of_db_listing ();
    local_db_first_falls_back_when_initial_db_page_is_empty ();
    local_db_first_accepts_db_thread_id_and_latest_history_mode ();
    row_search_matches_metadata_fields ();
    relative_time_formats_zero_seconds_as_now ();
    long_relative_time_uses_words ();
    expanded_session_details_include_metadata () ]

(* ---- executable semantic pins ---- *)
(* Resume footer/search: empty query prompts to type,
   a query is prefixed, truncation counts graphemes
   with a three-dot ellipsis, and footer progress
   labels fall back by display width. *)
let pager_permission_reactive_resume_footer_pin =
  let module R = Codex_resume_picker_surface in
  R.search_line ~inline_error:None ~query:"" 80
  = "Type to search"
  && R.search_line ~inline_error:None ~query:"foo" 80
     = "Search: foo"
  && R.search_line ~inline_error:(Some "boom") ~query:"foo" 80
     = "boom"
  && R.truncate_text "abcdefghij" 6 = "abc..."
  && R.truncate_text "abcdefghij" 2 = "ab"
  && R.truncate_text "abc" 3 = "abc"
  && R.format_relative_time 1000 (Some 1000) = "now"
  && R.format_relative_time 1000 (Some 999) = "1s ago"
  && R.format_relative_time 1000 None = "-"
  && R.format_relative_time_long 1000 (1000 - 1200)
     = "20 minutes ago"
  && R.picker_footer_progress_label
       ~directory_load_failed:false ~rows:10 ~selected:2
       ~loading:false ~percent:0 80
     = " 3 / 10 \xc2\xb7 0% "
  && R.picker_footer_progress_label
       ~directory_load_failed:false ~rows:10 ~selected:9
       ~loading:true ~percent:37 80
     = " 10 / 10\xe2\x80\xa6 \xc2\xb7 37% "
