(* AppEvent occurrence semantics surface: first embodied
   chunk of the app-event dispatch census opened in round
   sixty-nine (new caliber, own sequence; not residual of
   the closed inline-test, attribute or key-code
   sequences).  Census definition: every named-variant
   occurrence of AppEvent (regex
   (?<![A-Za-z0-9_])AppEvent::([A-Za-z]+)) in .rs files
   under upstream codex-rs/tui (src + tests) at 52baeae,
   ordered by path components, then line, then column.
   Denominator 3,599 occurrences in 393 files across all
   391 variants of the app_event.rs enum (inventory in
   Codex_app_event.variant_names; every variant occurs at
   least once, no occurrence names a non-variant).  This
   chunk embodies occurrences 1..700
   (src/app/account_status.rs:54
   AppEvent::AccountEmailLoaded ..
   src/app/event_dispatch.rs:1258
   AppEvent::StartMcpLogin; struct-payload 409,
   tuple-payload 202, unit/reference 89; most
   frequent Dot 54,
   SelectAgentsOverviewThread
   23,
   SearchAgentsOverview
   14) across
   52 files, each entry carrying source, line,
   variant, payload-form head character and trimmed
   source line.  Next occurrence:
   src/app/event_dispatch.rs:1276
   AppEvent::McpInventoryLoaded.  Residual 2,899 of
   3,599.  No cross-track sums; this ledger counts
   event-dispatch branch occurrences only and says
   nothing about correctness, which the differential
   re-scan verifies.  ococ overlap: lib/bus.ml event
   semantics registered only, no replacement. *)

type payload_form =
  | Struct_payload
  | Tuple_payload
  | Unit_or_reference

let form_of_head = function
  | "{" -> Struct_payload
  | "(" -> Tuple_payload
  | _ -> Unit_or_reference

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/app/account_status.rs", 54, "AccountEmailLoaded", "{", "app_event_tx.send(AppEvent::AccountEmailLoaded {");
  ("src/app/agent_center/dot_rows.rs", 81, "Dot", "(", ".send(AppEvent::Dot(crate::dot::Event::Open(Some(id), origin)));");
  ("src/app/agent_center_tests.rs", 326, "Dot", "(", "AppEvent::Dot(crate::dot::Event::Open(id, crate::dot::OpenOrigin::Conversation)) => id,");
  ("src/app/agent_center_tests.rs", 339, "Dot", "(", "AppEvent::Dot(crate::dot::Event::Open(Some(_), crate::dot::OpenOrigin::CommandCenter(id)))");
  ("src/app/agent_center_tests.rs", 369, "ShowMoreAgentsOverview", ")", ".any(|event| matches!(event, AppEvent::ShowMoreAgentsOverview))");
  ("src/app/agent_center_tests.rs", 597, "SearchAgentsOverview", "(", "assert_matches!(events.try_recv(), Ok(AppEvent::SearchAgentsOverview(..)));");
  ("src/app/agent_center_tests.rs", 601, "SelectAgentsOverviewThread", "{", "Ok(AppEvent::SelectAgentsOverviewThread { thread_id }) if thread_id == alpha");
  ("src/app/agent_center_tests.rs", 870, "StopAgentsOverviewThread", "{", "assert_matches!(events.try_recv(), Ok(AppEvent::StopAgentsOverviewThread { thread_id }) if thread_id == id);");
  ("src/app/agent_center_tests.rs", 1302, "RenameAgentsOverviewThread", "{", "matches!(&rename, AppEvent::RenameAgentsOverviewThread { thread_id, name } if *thread_id == id && name == \"Target! get\")");
  ("src/app/agent_center_tests.rs", 1324, "RenameAgentsOverviewThread", "{", "assert!(std::iter::from_fn(|| rx.try_recv().ok()).any(|event| matches!(event, AppEvent::RenameAgentsOverviewThread { thread_id, name } if thread_id == id && name == \"Target! get\")));");
  ("src/app/agent_center_tests.rs", 1518, "SearchAgentsOverview", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::SearchAgentsOverview(..)));");
  ("src/app/agent_center_tests.rs", 1523, "OpenResumePicker", ")", "matches!(rx.try_recv(), Ok(AppEvent::OpenResumePicker)),");
  ("src/app/agent_center_tests.rs", 1680, "SearchAgentsOverview", "(", "AppEvent::SearchAgentsOverview(id, _) => Some(id),");
  ("src/app/agent_center_tests.rs", 1715, "SelectAgentsOverviewThread", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::SelectAgentsOverviewThread { thread_id }) if thread_id == pin);");
  ("src/app/agent_center_tests.rs", 1750, "SearchAgentsOverview", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::SearchAgentsOverview(..)));");
  ("src/app/agent_center_tests.rs", 1824, "ShowMoreAgentsOverview", ")", "assert_matches!(rx.try_recv(), Ok(AppEvent::ShowMoreAgentsOverview));");
  ("src/app/agent_center_tests.rs", 1835, "SearchAgentsOverview", "(", "let id = assert_matches!(rx.try_recv(), Ok(AppEvent::SearchAgentsOverview(id, _)) => id);");
  ("src/app/agent_center_tests.rs", 1852, "SearchAgentsOverview", "(", "let id = assert_matches!(rx.try_recv(), Ok(AppEvent::SearchAgentsOverview(id, _)) => id);");
  ("src/app/agent_center_tests.rs", 2056, "SelectAgentsOverviewThread", "{", "matches!(event, AppEvent::SelectAgentsOverviewThread { thread_id } if *thread_id == id)");
  ("src/app/agent_center_tests.rs", 2070, "OpenAgentsOverview", ")", "crate::boxed_future!(app.handle_event(&mut tui, &mut server, AppEvent::OpenAgentsOverview))");
  ("src/app/agent_center_tests.rs", 2176, "SelectAgentsOverviewThread", "{", "matches!(event, AppEvent::SelectAgentsOverviewThread { thread_id } if *thread_id == id)");
  ("src/app/agent_center_tests.rs", 2274, "NewAgentsOverviewSession", "{", ".any(|event| matches!(event, AppEvent::NewAgentsOverviewSession { .. }))");
  ("src/app/agent_picker.rs", 183, "AgentPickerThreadsLoaded", "{", "app_event_tx.send(AppEvent::AgentPickerThreadsLoaded {");
  ("src/app/agents_overview.rs", 1191, "FocusCloudTask", "(", ".send(AppEvent::FocusCloudTask(CloudTaskFocus {");
  ("src/app/agents_overview.rs", 1199, "ResumeBackendSession", "(", ".send(AppEvent::ResumeBackendSession(target));");
  ("src/app/agents_overview.rs", 1661, "BackfillResumedSubagents", "{", "self.app_event_tx.send(AppEvent::BackfillResumedSubagents {");
  ("src/app/agents_overview_action_progress_tests.rs", 127, "SelectAgentsOverviewThread", "{", "AppEvent::SelectAgentsOverviewThread { .. }");
  ("src/app/agents_overview_action_progress_tests.rs", 128, "NewAgentsOverviewSession", "{", "| AppEvent::NewAgentsOverviewSession { .. }");
  ("src/app/agents_overview_actions.rs", 240, "AgentsOverviewPinToggled", "{", "app_event_tx.send(AppEvent::AgentsOverviewPinToggled {");
  ("src/app/agents_overview_actions.rs", 376, "RunAgentsOverviewAction", "{", "app_event_tx.send(AppEvent::RunAgentsOverviewAction { thread_id, action })");
  ("src/app/agents_overview_actions.rs", 524, "ResetRemovedVoice", "(", "voice_tx.send(AppEvent::ResetRemovedVoice(key, owner, revoked.clone(), ready));");
  ("src/app/agents_overview_actions.rs", 546, "ArchivePrimaryChecked", "(", "tx.send(AppEvent::ArchivePrimaryChecked(key, removes_primary));");
  ("src/app/agents_overview_actions_tests.rs", 56, "ToggleAgentsOverviewPin", "{", "AppEvent::ToggleAgentsOverviewPin {");
  ("src/app/agents_overview_actions_tests.rs", 76, "AgentsOverviewPinToggled", "{", "if let AppEvent::AgentsOverviewPinToggled { request_id, .. } = &event");
  ("src/app/agents_overview_actions_tests.rs", 202, "DynamicToolCallCompleted", "{", "assert!(matches!(event, Some(AppEvent::DynamicToolCallCompleted {");
  ("src/app/agents_overview_actions_tests.rs", 363, "AgentsOverviewPinToggled", "{", "AppEvent::AgentsOverviewPinToggled {");
  ("src/app/agents_overview_actions_tests.rs", 403, "RunAgentsOverviewAction", "{", "AppEvent::RunAgentsOverviewAction { thread_id, action } => {");
  ("src/app/agents_overview_actions_tests.rs", 456, "SearchAgentsOverview", "(", "Ok(AppEvent::SearchAgentsOverview(..))");
  ("src/app/agents_overview_actions_tests.rs", 465, "ConfirmAgentsOverviewAction", "{", "matches!(event, Ok(AppEvent::ConfirmAgentsOverviewAction { thread_id, action }) if thread_id == target && action == expected),");
  ("src/app/agents_overview_actions_tests.rs", 471, "ForkAgentsOverviewThread", "{", "matches!(rx.try_recv(), Ok(AppEvent::ForkAgentsOverviewThread { thread_id }) if thread_id == target)");
  ("src/app/agents_overview_actions_tests.rs", 475, "HideAgentsOverviewThread", "{", "matches!(rx.try_recv(), Ok(AppEvent::HideAgentsOverviewThread { thread_id }) if thread_id == target)");
  ("src/app/agents_overview_actions_tests.rs", 616, "ConfirmAgentsOverviewAction", "{", ".find(|event| matches!(event, AppEvent::ConfirmAgentsOverviewAction { .. }))");
  ("src/app/agents_overview_actions_tests.rs", 624, "RunAgentsOverviewAction", "{", ".find(|event| matches!(event, AppEvent::RunAgentsOverviewAction { .. }))");
  ("src/app/agents_overview_actions_tests.rs", 709, "ConfirmAgentsOverviewAction", "{", ".find(|event| matches!(event, AppEvent::ConfirmAgentsOverviewAction { .. }))");
  ("src/app/agents_overview_actions_tests.rs", 718, "RunAgentsOverviewAction", "{", ".find(|event| matches!(event, AppEvent::RunAgentsOverviewAction { .. }))");
  ("src/app/agents_overview_actions_tests.rs", 865, "RunAgentsOverviewAction", "{", "let event = AppEvent::RunAgentsOverviewAction { thread_id, action };");
  ("src/app/agents_overview_actions_tests.rs", 874, "ArchiveFinished", "{", "matches!(&event, AppEvent::ArchiveFinished { backend_id, thread_id: id, result: Ok(()), .. }");
  ("src/app/agents_overview_actions_tests.rs", 923, "ArchiveFinished", "{", "let event = AppEvent::ArchiveFinished {");
  ("src/app/agents_overview_actions_tests.rs", 1120, "ResetRemovedVoice", "(", "assert!(matches!(reset, AppEvent::ResetRemovedVoice(..)));");
  ("src/app/agents_overview_actions_tests.rs", 1358, "HideAgentsOverviewThread", "{", ".find(|event| matches!(event, AppEvent::HideAgentsOverviewThread { .. }))");
  ("src/app/agents_overview_actions_tests.rs", 1362, "HideAgentsOverviewThread", "{", "AppEvent::HideAgentsOverviewThread { thread_id }");
  ("src/app/agents_overview_actions_tests.rs", 1375, "HideAgentsOverviewThread", "{", ".any(|event| matches!(event, AppEvent::HideAgentsOverviewThread { .. }))");
  ("src/app/agents_overview_actions_tests.rs", 1420, "HideAgentsOverviewThread", "{", ".find(|event| matches!(event, AppEvent::HideAgentsOverviewThread { .. }))");
  ("src/app/agents_overview_actions_tests.rs", 1433, "RenameAgentsOverviewThread", "{", ".any(|event| matches!(event, AppEvent::RenameAgentsOverviewThread { .. }))");
  ("src/app/agents_overview_actions_tests.rs", 1464, "HideAgentsOverviewThread", "{", ".find(|event| matches!(event, AppEvent::HideAgentsOverviewThread { .. }))");
  ("src/app/agents_overview_actions_tests.rs", 1871, "ConfirmAgentsOverviewAction", "{", ".find(|event| matches!(event, AppEvent::ConfirmAgentsOverviewAction { .. }))");
  ("src/app/agents_overview_actions_tests.rs", 1884, "RunAgentsOverviewAction", "{", ".any(|event| matches!(event, AppEvent::RunAgentsOverviewAction { .. }))");
  ("src/app/agents_overview_actions_tests.rs", 1888, "ConfirmAgentsOverviewAction", "{", ".find(|event| matches!(event, AppEvent::ConfirmAgentsOverviewAction { .. }))");
  ("src/app/agents_overview_actions_tests.rs", 1894, "RunAgentsOverviewAction", "{", ".find(|event| matches!(event, AppEvent::RunAgentsOverviewAction { .. }))");
  ("src/app/agents_overview_actions_tests.rs", 1909, "AgentsOverviewThreadsLoaded", "{", ".send(AppEvent::AgentsOverviewThreadsLoaded {");
  ("src/app/agents_overview_actions_tests.rs", 1952, "RunAgentsOverviewAction", "{", "AppEvent::RunAgentsOverviewAction { thread_id, .. } if thread_id == next");
  ("src/app/agents_overview_actions_tests.rs", 2022, "SearchAgentsOverview", "(", "Ok(AppEvent::SearchAgentsOverview(..))");
  ("src/app/agents_overview_actions_tests.rs", 2030, "ForkAgentsOverviewThread", "{", "matches!(rx.try_recv(), Ok(AppEvent::ForkAgentsOverviewThread { thread_id }) if thread_id == target)");
  ("src/app/agents_overview_discovery.rs", 693, "AgentsOverviewSearchPage", "{", "tx.send(AppEvent::AgentsOverviewSearchPage {");
  ("src/app/agents_overview_discovery_tests.rs", 53, "SearchAgentsOverview", "(", "assert!(matches!(event, AppEvent::SearchAgentsOverview(..)));");
  ("src/app/agents_overview_discovery_tests.rs", 64, "SearchAgentsOverview", "(", "assert!(matches!(event, AppEvent::SearchAgentsOverview(..)));");
  ("src/app/agents_overview_discovery_tests.rs", 192, "BackfillResumedSubagents", "{", "AppEvent::BackfillResumedSubagents {");
  ("src/app/agents_overview_discovery_tests.rs", 739, "ResumeUnarchivedThread", "(", "assert!(!matches!(event, AppEvent::ResumeUnarchivedThread(_)));");
  ("src/app/agents_overview_discovery_tests.rs", 930, "SelectAgentsOverviewThread", "{", "if let AppEvent::SelectAgentsOverviewThread {");
  ("src/app/agents_overview_discovery_tests.rs", 1576, "SelectAgentsOverviewThread", "{", "if let AppEvent::SelectAgentsOverviewThread { thread_id } =");
  ("src/app/agents_overview_discovery_tests.rs", 1587, "ResumeBackendSession", "(", "if let AppEvent::ResumeBackendSession(target) =");
  ("src/app/agents_overview_discovery_tests.rs", 2174, "AgentsOverviewThreadsLoaded", "{", "let Some(AppEvent::AgentsOverviewThreadsLoaded { request_id, result }) = rx.recv().await");
  ("src/app/agents_overview_discovery_tests.rs", 2509, "SelectAgentsOverviewThread", "{", ".find(|e| matches!(e, AppEvent::SelectAgentsOverviewThread { thread_id } if *thread_id == shelf_id))");
  ("src/app/agents_overview_discovery_tests.rs", 2785, "SelectAgentsOverviewThread", "{", "AppEvent::SelectAgentsOverviewThread { thread_id } => Some(thread_id),");
  ("src/app/agents_overview_grouping.rs", 96, "AgentsOverviewGroupsUpdated", ")", "events.send(AppEvent::AgentsOverviewGroupsUpdated);");
  ("src/app/agents_overview_new.rs", 380, "AgentsOverviewWorktreeCreated", "(", "sender.send(AppEvent::AgentsOverviewWorktreeCreated(result));");
  ("src/app/agents_overview_pins_tests.rs", 143, "AgentsOverviewPinToggled", "{", "Some(AppEvent::AgentsOverviewPinToggled {");
  ("src/app/agents_overview_tests.rs", 306, "SearchAgentsOverview", "(", "let AppEvent::SearchAgentsOverview(search_id, _) = rx.try_recv()? else {");
  ("src/app/agents_overview_tests.rs", 336, "ResumeBackendSession", "(", "let AppEvent::ResumeBackendSession(target) = rx.try_recv()? else {");
  ("src/app/agents_overview_tests.rs", 528, "ShowMoreAgentsOverview", ")", ".any(|event| matches!(event, AppEvent::ShowMoreAgentsOverview))");
  ("src/app/agents_overview_tests.rs", 643, "ResumeBackendSession", "(", "AppEvent::ResumeBackendSession(target)");
  ("src/app/agents_overview_tests.rs", 652, "NewAgentsOverviewSession", "{", ".find(|event| matches!(event, AppEvent::NewAgentsOverviewSession { .. }))");
  ("src/app/agents_overview_tests.rs", 712, "ToggleAgentsOverviewPin", "{", "matches!(action, AppEvent::ToggleAgentsOverviewPin { thread_id, pinned: value, target: scope }");
  ("src/app/agents_overview_tests.rs", 887, "SelectAgentsOverviewThread", "{", "matches!(rx.try_recv(), Ok(AppEvent::SelectAgentsOverviewThread { thread_id }) if thread_id == current)");
  ("src/app/agents_overview_tests.rs", 896, "SelectAgentsOverviewThread", "{", "matches!(rx.try_recv(), Ok(AppEvent::SelectAgentsOverviewThread { thread_id }) if thread_id == other)");
  ("src/app/agents_overview_tests.rs", 954, "GuardAgentsTaskKey", "(", "matches!(rx.try_recv(), Ok(AppEvent::GuardAgentsTaskKey(key)) if key == crate::key_hint::plain(KeyCode::Char('l')))");
  ("src/app/agents_overview_tests.rs", 957, "SelectAgentsOverviewThread", "{", "matches!(rx.try_recv(), Ok(AppEvent::SelectAgentsOverviewThread { thread_id: selected }) if selected == thread_id)");
  ("src/app/agents_overview_tests.rs", 994, "HideAgentsOverviewThread", "{", "matches!(rx.try_recv(), Ok(AppEvent::HideAgentsOverviewThread { thread_id: hidden }) if hidden == thread_id),");
  ("src/app/agents_overview_tests.rs", 1000, "HideAgentsOverviewThread", "{", "matches!(rx.try_recv(), Ok(AppEvent::HideAgentsOverviewThread { thread_id: hidden }) if hidden == thread_id),");
  ("src/app/agents_overview_tests.rs", 1027, "SelectAgentsOverviewThread", "{", "Ok(AppEvent::SelectAgentsOverviewThread { .. })");
  ("src/app/agents_overview_tests.rs", 1196, "DynamicToolThreadStarted", "{", "AppEvent::DynamicToolThreadStarted {");
  ("src/app/agents_overview_tests.rs", 1606, "AgentsOverviewThreadsLoaded", "{", "if let AppEvent::AgentsOverviewThreadsLoaded { request_id, result } =");
  ("src/app/agents_overview_tests.rs", 2417, "AgentsOverviewGroupsUpdated", "", "AppEvent::AgentsOverviewGroupsUpdated");
  ("src/app/agents_overview_tests.rs", 2624, "SearchAgentsOverview", "(", "Ok(AppEvent::SearchAgentsOverview(..))");
  ("src/app/agents_overview_tests.rs", 2628, "SelectAgentsOverviewThread", "{", "matches!(event_rx.try_recv(), Ok(AppEvent::SelectAgentsOverviewThread { thread_id }) if thread_id == second_root)");
  ("src/app/agents_overview_tests.rs", 2786, "SearchAgentsOverview", "(", "Ok(AppEvent::SearchAgentsOverview(..))");
  ("src/app/agents_overview_tests.rs", 2791, "OpenResumePicker", ")", "Ok(AppEvent::OpenResumePicker)");
  ("src/app/agents_overview_tests.rs", 2797, "StopAgentsOverviewThread", "{", "Ok(AppEvent::StopAgentsOverviewThread { thread_id }) if thread_id == second");
  ("src/app/agents_overview_tests.rs", 2802, "SelectAgentsOverviewThread", "{", "Ok(AppEvent::SelectAgentsOverviewThread { thread_id }) if thread_id == second");
  ("src/app/agents_overview_tests.rs", 2838, "SelectAgentsOverviewThread", "{", "let select = AppEvent::SelectAgentsOverviewThread {");
  ("src/app/agents_overview_tests.rs", 2890, "SelectAgentsOverviewThread", "{", "let select = AppEvent::SelectAgentsOverviewThread {");
  ("src/app/agents_overview_tests.rs", 2987, "NewSession", "{", "AppEvent::NewSession {");
  ("src/app/agents_overview_tests.rs", 3265, "NewSession", "{", "Box::pin(app.handle_event(&mut tui, server, AppEvent::NewSession { name: None })).await?;");
  ("src/app/agents_overview_tests.rs", 3682, "OpenResumePicker", ")", "Ok(AppEvent::OpenResumePicker)");
  ("src/app/agents_overview_tests.rs", 3757, "OpenResumePicker", ")", "Ok(AppEvent::OpenResumePicker)");
  ("src/app/agents_overview_tests.rs", 3978, "CodexOp", "(", ".any(|event| matches!(event, AppEvent::CodexOp(AppCommand::Interrupt)))");
  ("src/app/agents_overview_tests.rs", 4090, "CodexOp", "(", ".find(|event| matches!(event, AppEvent::CodexOp(AppCommand::UserTurn { .. })))");
  ("src/app/agents_overview_tests.rs", 4128, "CodexOp", "(", "AppEvent::CodexOp(AppCommand::UserTurn { .. })");
  ("src/app/agents_overview_tests.rs", 4134, "ResumeSessionByIdOrName", "(", "AppEvent::ResumeSessionByIdOrName(targets[0].thread_id.to_string()),");
  ("src/app/agents_overview_tests.rs", 4140, "CodexOp", "(", "if let AppEvent::CodexOp(AppCommand::UserTurn { ref items, .. }) = event {");
  ("src/app/agents_overview_tests.rs", 4365, "SelectAgentsOverviewThread", "{", "matches!(event, AppEvent::SelectAgentsOverviewThread { thread_id: id } if id == thread_id)");
  ("src/app/agents_overview_tests.rs", 4405, "SelectAgentsOverviewThread", "{", "AppEvent::SelectAgentsOverviewThread { thread_id },");
  ("src/app/agents_overview_tests.rs", 4560, "ThreadNameSaved", "{", "if matches!(event, AppEvent::ThreadNameSaved { .. }) {");
  ("src/app/agents_overview_tests.rs", 4604, "RenameAgentsOverviewThread", "{", "let rename = AppEvent::RenameAgentsOverviewThread {");
  ("src/app/agents_overview_tests.rs", 4674, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/agents_overview_tests.rs", 4695, "SelectAgentsOverviewThread", "{", "AppEvent::SelectAgentsOverviewThread { thread_id },");
  ("src/app/agents_overview_tests.rs", 4699, "RenameAgentsOverviewThread", "{", "AppEvent::RenameAgentsOverviewThread {");
  ("src/app/agents_overview_tests.rs", 4706, "StopAgentsOverviewThread", "{", "AppEvent::StopAgentsOverviewThread { thread_id },");
  ("src/app/agents_overview_tests.rs", 4710, "RenameAgentsOverviewThread", "{", "let rename = matches!(event, AppEvent::RenameAgentsOverviewThread { .. });");
  ("src/app/agents_overview_tests.rs", 4760, "SelectAgentsOverviewThread", "{", "AppEvent::SelectAgentsOverviewThread { thread_id },");
  ("src/app/agents_overview_tests.rs", 4791, "ForkAgentsOverviewThread", "{", "AppEvent::ForkAgentsOverviewThread {");
  ("src/app/agents_overview_tests.rs", 4868, "ForkAgentsOverviewThread", "{", "AppEvent::ForkAgentsOverviewThread { thread_id: source },");
  ("src/app/agents_overview_tests.rs", 4886, "CodexOp", "(", "AppEvent::CodexOp(AppCommand::UserTurn { .. })");
  ("src/app/agents_overview_tests.rs", 4888, "ForkAgentsOverviewThreadReady", "{", "if matches!(event, AppEvent::ForkAgentsOverviewThreadReady { .. }) {");
  ("src/app/agents_overview_tests.rs", 4910, "ForkAgentsOverviewThreadReady", "{", "AppEvent::ForkAgentsOverviewThreadReady { thread_id: source },");
  ("src/app/agents_overview_tests.rs", 4987, "PersistAgentsOverviewGrouping", "(", ".find(|event| matches!(event, AppEvent::PersistAgentsOverviewGrouping(_)))");
  ("src/app/agents_overview_tests.rs", 5011, "PersistAgentsOverviewGrouping", "(", "AppEvent::PersistAgentsOverviewGrouping(PersistedAgentsOverviewGrouping::Status),");
  ("src/app/agents_overview_tests.rs", 5056, "NewAgentsOverviewSession", "{", "matches!(rx.try_recv(), Ok(AppEvent::NewAgentsOverviewSession { backend_id: Some(id), cwd: Some(cwd) }) if id == owner && cwd.as_path() == target.cwd.as_path())");
  ("src/app/agents_overview_tests.rs", 5060, "NewAgentsOverviewWorktree", "{", "matches!(rx.try_recv(), Ok(AppEvent::NewAgentsOverviewWorktree { backend_id: Some(id), cwd: Some(cwd) }) if id == owner && cwd.as_path() == target.cwd.as_path())");
  ("src/app/agents_overview_tests.rs", 5068, "PersistAgentsOverviewGrouping", "(", "Ok(AppEvent::PersistAgentsOverviewGrouping(_))");
  ("src/app/agents_overview_tests.rs", 5079, "RenameAgentsOverviewThread", "{", "matches!(rx.try_recv(), Ok(AppEvent::RenameAgentsOverviewThread { name, .. }) if name.ends_with(\"nwogrxfhap\"))");
  ("src/app/agents_overview_tests.rs", 5085, "NewAgentsOverviewSession", "{", "Ok(AppEvent::NewAgentsOverviewSession {");
  ("src/app/agents_overview_threads.rs", 863, "AgentsOverviewThreadsLoaded", "{", "app_event_tx.send(AppEvent::AgentsOverviewThreadsLoaded { request_id, result });");
  ("src/app/agents_overview_usage.rs", 98, "AgentsOverviewUsageLoaded", "{", "app_event_tx.send(AppEvent::AgentsOverviewUsageLoaded {");
  ("src/app/agents_overview_view.rs", 614, "SearchAgentsOverview", "(", "self.app_event_tx.send(AppEvent::SearchAgentsOverview(");
  ("src/app/agents_overview_view.rs", 637, "ShowMoreAgentsOverview", ")", "self.app_event_tx.send(AppEvent::ShowMoreAgentsOverview);");
  ("src/app/agents_overview_view.rs", 645, "RenameAgentsOverviewThread", "{", ".send(AppEvent::RenameAgentsOverviewThread {");
  ("src/app/agents_overview_view.rs", 662, "SelectAgentsOverviewThread", "{", ".send(AppEvent::SelectAgentsOverviewThread {");
  ("src/app/agents_overview_view.rs", 930, "GuardAgentsTaskKey", "(", "sender.send(AppEvent::GuardAgentsTaskKey(");
  ("src/app/agents_overview_view.rs", 1036, "OpenResumePicker", ")", "self.app_event_tx.send(AppEvent::OpenResumePicker);");
  ("src/app/agents_overview_view.rs", 1049, "PersistAgentsOverviewGrouping", "(", ".send(AppEvent::PersistAgentsOverviewGrouping(grouping));");
  ("src/app/agents_overview_view.rs", 1058, "ToggleAgentsOverviewPin", "{", "self.app_event_tx.send(AppEvent::ToggleAgentsOverviewPin {");
  ("src/app/agents_overview_view.rs", 1067, "NewAgentsOverviewSession", "{", "self.app_event_tx.send(AppEvent::NewAgentsOverviewSession {");
  ("src/app/agents_overview_view.rs", 1075, "NewAgentsOverviewWorktree", "{", "self.app_event_tx.send(AppEvent::NewAgentsOverviewWorktree {");
  ("src/app/agents_overview_view.rs", 1086, "ForkAgentsOverviewThread", "{", "self.app_event_tx.send(AppEvent::ForkAgentsOverviewThread {");
  ("src/app/agents_overview_view.rs", 1113, "ConfirmAgentsOverviewAction", "{", ".send(AppEvent::ConfirmAgentsOverviewAction {");
  ("src/app/agents_overview_view.rs", 1128, "HideAgentsOverviewThread", "{", ".send(AppEvent::HideAgentsOverviewThread { thread_id });");
  ("src/app/agents_overview_view.rs", 1136, "StopAgentsOverviewThread", "{", "self.app_event_tx.send(AppEvent::StopAgentsOverviewThread {");
  ("src/app/app_server_events.rs", 388, "FatalExitRequest", "(", "self.app_event_tx.send(AppEvent::FatalExitRequest(message));");
  ("src/app/app_server_events.rs", 891, "EnableWindowsSandboxForAgentMode", "{", ".send(AppEvent::EnableWindowsSandboxForAgentMode {");
  ("src/app/app_server_events.rs", 898, "OpenWindowsSandboxFallbackPrompt", "{", ".send(AppEvent::OpenWindowsSandboxFallbackPrompt {");
  ("src/app/app_server_events.rs", 912, "SettingsSelectionClosed", ")", ".send(AppEvent::SettingsSelectionClosed);");
  ("src/app/app_server_events.rs", 1005, "DynamicToolCallCompleted", "{", "completion_tx.send(AppEvent::DynamicToolCallCompleted {");
  ("src/app/app_server_events.rs", 1078, "TaskToolsAvailable", "{", "let event = AppEvent::TaskToolsAvailable {");
  ("src/app/app_server_events.rs", 1084, "DynamicToolCallCompleted", "{", "completion_tx.send(AppEvent::DynamicToolCallCompleted {");
  ("src/app/archived_thread.rs", 55, "ResumeUnarchivedThread", "(", ".send(AppEvent::ResumeUnarchivedThread(thread_id));");
  ("src/app/archived_thread.rs", 98, "Exit", "(", "app.app_event_tx.send(AppEvent::Exit(ExitMode::Immediate));");
  ("src/app/backend_registry.rs", 185, "CloudAccountLoginChecked", "{", "tx.send(AppEvent::CloudAccountLoginChecked {");
  ("src/app/backend_selection.rs", 397, "Exit", "(", "self.app_event_tx.send(AppEvent::Exit(ExitMode::Immediate));");
  ("src/app/background_requests.rs", 74, "McpLoginStarted", "{", "app_event_tx.send(AppEvent::McpLoginStarted { request_id, result });");
  ("src/app/background_requests.rs", 91, "McpInventoryLoaded", "{", "app_event_tx.send(AppEvent::McpInventoryLoaded {");
  ("src/app/background_requests.rs", 109, "McpServerNamesLoaded", "{", "tx.send(AppEvent::McpServerNamesLoaded {");
  ("src/app/background_requests.rs", 144, "McpServerNamesLoaded", "{", "tx.send(AppEvent::McpServerNamesLoaded { request_id, names });");
  ("src/app/background_requests.rs", 262, "RateLimitsLoaded", "{", "app_event_tx.send(AppEvent::RateLimitsLoaded {");
  ("src/app/background_requests.rs", 294, "ThreadUsageLoaded", "{", "app_event_tx.send(AppEvent::ThreadUsageLoaded {");
  ("src/app/background_requests.rs", 323, "RateLimitResetCreditConsumed", "{", "app_event_tx.send(AppEvent::RateLimitResetCreditConsumed {");
  ("src/app/background_requests.rs", 354, "StatusLineWorkspaceHeadlineUpdated", "{", "app_event_tx.send(AppEvent::StatusLineWorkspaceHeadlineUpdated { request_id, result });");
  ("src/app/background_requests.rs", 370, "AddCreditsNudgeEmailFinished", "{", "app_event_tx.send(AppEvent::AddCreditsNudgeEmailFinished { request_id, result });");
  ("src/app/background_requests.rs", 411, "SkillsListLoaded", "{", "app_event_tx.send(AppEvent::SkillsListLoaded { cwd, result });");
  ("src/app/background_requests.rs", 429, "CloudAccountSkillsLoaded", "{", "app_event_tx.send(AppEvent::CloudAccountSkillsLoaded {");
  ("src/app/background_requests.rs", 455, "ConnectorsLoaded", "{", "app_event_tx.send(AppEvent::ConnectorsLoaded {");
  ("src/app/background_requests.rs", 477, "PluginsLoaded", "{", "app_event_tx.send(AppEvent::PluginsLoaded {");
  ("src/app/background_requests.rs", 490, "PluginRemoteSectionsLoaded", "{", "app_event_tx.send(AppEvent::PluginRemoteSectionsLoaded {");
  ("src/app/background_requests.rs", 511, "HooksLoaded", "{", "app_event_tx.send(AppEvent::HooksLoaded { target, result });");
  ("src/app/background_requests.rs", 527, "PluginDetailLoaded", "{", "app_event_tx.send(AppEvent::PluginDetailLoaded { cwd, result });");
  ("src/app/background_requests.rs", 546, "MarketplaceAddLoaded", "{", "app_event_tx.send(AppEvent::MarketplaceAddLoaded {");
  ("src/app/background_requests.rs", 571, "MarketplaceRemoveLoaded", "{", "app_event_tx.send(AppEvent::MarketplaceRemoveLoaded {");
  ("src/app/background_requests.rs", 595, "MarketplaceUpgradeLoaded", "{", "app_event_tx.send(AppEvent::MarketplaceUpgradeLoaded {");
  ("src/app/background_requests.rs", 621, "PluginInstallLoaded", "{", "app_event_tx.send(AppEvent::PluginInstallLoaded {");
  ("src/app/background_requests.rs", 648, "PluginUninstallLoaded", "{", "app_event_tx.send(AppEvent::PluginUninstallLoaded {");
  ("src/app/background_requests.rs", 671, "HookTrusted", "{", "app_event_tx.send(AppEvent::HookTrusted { result });");
  ("src/app/background_requests.rs", 687, "HookTrusted", "{", "app_event_tx.send(AppEvent::HookTrusted { result });");
  ("src/app/background_requests.rs", 701, "PluginMentionsLoaded", "{", "app_event_tx.send(AppEvent::PluginMentionsLoaded {");
  ("src/app/background_requests.rs", 722, "CloudAccountAccessLost", "{", "tx.send(AppEvent::CloudAccountAccessLost { backend });");
  ("src/app/background_requests.rs", 724, "PluginMentionsLoaded", "{", "app_event_tx.send(AppEvent::PluginMentionsLoaded {");
  ("src/app/background_requests.rs", 843, "CloudFeedbackReady", "(", "tx.send(AppEvent::CloudFeedbackReady(key, cell));");
  ("src/app/background_requests.rs", 862, "FeedbackSubmitted", "{", "app_event_tx.send(AppEvent::FeedbackSubmitted {");
  ("src/app/cloud_environments.rs", 53, "StartCloudConversation", "{", "tx.send(AppEvent::StartCloudConversation {");
  ("src/app/cloud_environments_tests.rs", 40, "StartCloudConversation", "{", "AppEvent::StartCloudConversation {");
  ("src/app/cloud_open.rs", 207, "Exit", "(", "self.app_event_tx.send(crate::app_event::AppEvent::Exit(");
  ("src/app/cloud_rows/selection.rs", 49, "RetryCloudTask", "(", "actions: vec![Box::new(move |tx| tx.send(AppEvent::RetryCloudTask(key)))],");
  ("src/app/cloud_switch_wait.rs", 93, "Exit", "(", ".send(AppEvent::Exit(ExitMode::ShutdownFirst));");
  ("src/app/cloud_task_reads.rs", 334, "ResolveCloudTaskRead", "{", "sender.send(AppEvent::ResolveCloudTaskRead {");
  ("src/app/composer_hints_tests.rs", 92, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/config_panel.rs", 282, "SendConfigTestNotification", "{", "tx.send(AppEvent::SendConfigTestNotification { generation });");
  ("src/app/config_panel_tests.rs", 103, "SaveConfigPreference", "(", "let AppEvent::SaveConfigPreference(preference) = rx.try_recv()? else {");
  ("src/app/config_panel_tests.rs", 175, "SaveConfigPreference", "(", "AppEvent::SaveConfigPreference(ConfigPreference::Toggle {");
  ("src/app/config_panel_tests.rs", 187, "SaveConfigPreference", "(", "AppEvent::SaveConfigPreference(ConfigPreference::Toggle {");
  ("src/app/config_panel_tests.rs", 408, "SendConfigTestNotification", "{", "AppEvent::SendConfigTestNotification { generation } => generation,");
  ("src/app/config_panel_tests.rs", 422, "TestConfigNotification", "", "AppEvent::TestConfigNotification");
  ("src/app/config_panel_tests.rs", 441, "InsertHistoryCell", "(", "let AppEvent::InsertHistoryCell(cell) = rx.try_recv()? else {");
  ("src/app/config_panel_tests.rs", 488, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(_))");
  ("src/app/config_persistence.rs", 245, "CodexOp", "(", ".send(AppEvent::CodexOp(AppCommand::override_turn_context(");
  ("src/app/config_persistence.rs", 258, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(Box::new(history_cell::new_info_event(");
  ("src/app/config_toggles.rs", 67, "ConfigToggleSaved", "(", "AppEvent::ConfigToggleSaved(Saved { key, result })");
  ("src/app/connector_mentions.rs", 46, "InstalledConnectorMentionsLoaded", "{", "app_event_tx.send(AppEvent::InstalledConnectorMentionsLoaded {");
  ("src/app/conversation_workspace.rs", 415, "Exit", "(", ".send(AppEvent::Exit(ExitMode::ShutdownFirst));");
  ("src/app/daemon_menu.rs", 103, "ConfirmDaemonUpdate", "(", "tx.send(AppEvent::ConfirmDaemonUpdate(source));");
  ("src/app/daemon_menu.rs", 127, "ConfirmDaemonRestart", ")", "actions: vec![Box::new(|tx| tx.send(AppEvent::ConfirmDaemonRestart))],");
  ("src/app/daemon_menu.rs", 162, "RunDaemonRestart", ")", "actions: vec![Box::new(|tx| tx.send(AppEvent::RunDaemonRestart))],");
  ("src/app/daemon_menu.rs", 205, "RunDaemonUpdate", "(", "tx.send(AppEvent::RunDaemonUpdate(source))");
  ("src/app/daemon_menu_tests.rs", 115, "ConfirmDaemonUpdate", "(", "matches!(rx.try_recv().unwrap(), AppEvent::ConfirmDaemonUpdate(selected) if selected == source)");
  ("src/app/daemon_menu_tests.rs", 139, "RunDaemonUpdate", "(", "matches!(rx.try_recv().unwrap(), AppEvent::RunDaemonUpdate(selected) if selected == source)");
  ("src/app/daemon_menu_tests.rs", 167, "ConfirmDaemonRestart", "", "AppEvent::ConfirmDaemonRestart");
  ("src/app/daemon_menu_tests.rs", 214, "RunDaemonRestart", ")", "assert!(matches!(rx.try_recv().unwrap(), AppEvent::RunDaemonRestart));");
  ("src/app/daemon_menu_tests.rs", 232, "ConfirmDaemonUpdate", "(", "AppEvent::ConfirmDaemonUpdate(_)");
  ("src/app/daemon_menu_tests.rs", 257, "ConfirmDaemonUpdate", "(", "matches!(rx.try_recv().unwrap(), AppEvent::ConfirmDaemonUpdate(selected) if selected == source)");
  ("src/app/daemon_menu_tests.rs", 267, "RunDaemonUpdate", "(", "matches!(rx.try_recv().unwrap(), AppEvent::RunDaemonUpdate(selected) if selected == source)");
  ("src/app/daemon_menu_tests.rs", 283, "ConfirmDaemonUpdate", "(", "AppEvent::ConfirmDaemonUpdate(DaemonUpdateSource::PublicStable)");
  ("src/app/dots/account.rs", 97, "Dot", "(", "self.app_event_tx.send(AppEvent::Dot(Event::Discover));");
  ("src/app/dots/account.rs", 117, "Dot", "(", ".send(AppEvent::Dot(Event::OptOut(room.generation)));");
  ("src/app/dots/account.rs", 178, "Dot", "(", "tx.send(AppEvent::Dot(Event::IdentityChanged(generation)));");
  ("src/app/dots/account.rs", 206, "Dot", "(", "self.app_event_tx.send(AppEvent::Dot(Event::Discover));");
  ("src/app/dots/directory.rs", 117, "Dot", "(", "tx.send(AppEvent::Dot(Event::Discovered(id, None)));");
  ("src/app/dots/directory.rs", 126, "Dot", "(", "tx.send(AppEvent::Dot(Event::Discovered(");
  ("src/app/dots/directory.rs", 133, "Dot", "(", "tx.send(AppEvent::Dot(Event::LatestMessage(id, at)));");
  ("src/app/dots/directory_tests.rs", 24, "Dot", "(", "if let AppEvent::Dot(event) = events.recv().await.expect(\"Dot event channel closed\")");
  ("src/app/dots/directory_tests.rs", 785, "Dot", "(", "!matches!(event, AppEvent::Dot(Event::Discovered(_, None))),");
  ("src/app/dots/directory_tests.rs", 788, "Dot", "(", "let latest = matches!(event, AppEvent::Dot(Event::LatestMessage(..)));");
  ("src/app/dots/directory_tests.rs", 827, "Dot", "(", "AppEvent::Dot(Event::Open(selected, OpenOrigin::Conversation)) => selected,");
  ("src/app/dots/history.rs", 202, "Dot", "(", "tx.send(AppEvent::Dot(Event::Older(id, page)));");
  ("src/app/dots/images.rs", 153, "Dot", "(", "tx.send(AppEvent::Dot(Event::FilePreview(job, file, preview)));");
  ("src/app/dots/images.rs", 274, "Dot", "(", "tx.send(AppEvent::Dot(Event::UploadPreview {");
  ("src/app/dots/images.rs", 310, "Dot", "(", "tx.send(AppEvent::Dot(Event::ImageUploadProgress {");
  ("src/app/dots/links.rs", 128, "Dot", "(", "tx.send(AppEvent::Dot(Event::Automations(generation, job, result)));");
  ("src/app/dots/links.rs", 174, "Dot", "(", "tx.send(AppEvent::Dot(Event::Links(generation, job, links)));");
  ("src/app/dots/mod.rs", 278, "Dot", "(", "tx.send(AppEvent::Dot(Event::Loaded(generation, result)));");
  ("src/app/dots/mod.rs", 562, "Dot", "(", "self.app_event_tx.send(AppEvent::Dot(Event::PresentHistory(");
  ("src/app/dots/mod.rs", 571, "Dot", "(", ".send(AppEvent::Dot(Event::PresentHistory(generation, None)));");
  ("src/app/dots/reactions.rs", 151, "Dot", "(", "tx.send(AppEvent::Dot(Event::ReactionFinished(");
  ("src/app/dots/reader_tests.rs", 63, "Dot", "(", "if let AppEvent::Dot(event @ Event::Links(..)) =");
  ("src/app/dots/reader_tests.rs", 80, "Dot", "(", "if let AppEvent::Dot(Event::Links(_, _, links)) =");
  ("src/app/dots/reader_tests.rs", 339, "Dot", "(", "if let Some(AppEvent::Dot(event @ Event::Replies(..))) = events.recv().await {");
  ("src/app/dots/reader_tests.rs", 467, "Dot", "(", "AppEvent::Dot(event @ Event::Replies(..)) => {");
  ("src/app/dots/reader_tests.rs", 480, "Dot", "(", "AppEvent::Dot(event @ Event::Refreshed(..)) => {");
  ("src/app/dots/reader_tests.rs", 725, "Dot", "(", "if let AppEvent::Dot(Event::Send {");
  ("src/app/dots/reader_tests.rs", 1066, "Dot", "(", "AppEvent::Dot(Event::Loaded(_, Err(error))) => {");
  ("src/app/dots/reader_tests.rs", 1069, "Dot", "(", "AppEvent::Dot(Event::Loaded(_, Ok(None))) => {");
  ("src/app/dots/reader_tests.rs", 1072, "Dot", "(", "event @ AppEvent::Dot(Event::Loaded(..)) => {");
  ("src/app/dots/reader_tests.rs", 1075, "Dot", "(", "event @ AppEvent::Dot(Event::PresentHistory(..)) => {");
  ("src/app/dots/reader_tests.rs", 1688, "InsertHistoryCell", "(", "app.app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/app/dots/reader_tests.rs", 1719, "Dot", "(", "AppEvent::Dot(Event::Loaded(id, Ok(Some(Box::new(loaded))))),");
  ("src/app/dots/reader_tests.rs", 1759, "Dot", "(", "AppEvent::Dot(Event::Older(id, Ok(page))),");
  ("src/app/dots/reader_tests.rs", 1931, "Dot", "(", "AppEvent::Dot(event) => {");
  ("src/app/dots/reader_tests.rs", 1941, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/app/dots/reader_tests.rs", 2012, "Dot", "(", "if let AppEvent::Dot(event) = events.recv().await.expect(\"send event\") {");
  ("src/app/dots/reader_tests.rs", 2102, "Dot", "(", "if let AppEvent::Dot(event) = event {");
  ("src/app/dots/reader_tests.rs", 2182, "Dot", "(", "AppEvent::Dot(Event::Sent {");
  ("src/app/dots/reader_tests.rs", 2509, "Dot", "(", "if let AppEvent::Dot(event @ Event::Sent { .. }) = event {");
  ("src/app/dots/reader_tests.rs", 2748, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/app/dots/reader_tests.rs", 2750, "CodexOp", "(", "} else if matches!(event, AppEvent::CodexOp(_)) {");
  ("src/app/dots/reader_tests.rs", 2926, "Dot", "(", "if let AppEvent::Dot(Event::ReactionFinished(id, attempt, delivery)) = event {");
  ("src/app/dots/reader_tests.rs", 2994, "Dot", "(", "AppEvent::Dot(Event::React(_, id, emoji)) => Some((id, emoji)),");
  ("src/app/dots/reader_tests.rs", 3170, "Dot", "(", "if let AppEvent::Dot(Event::FilePreview(job, id, preview)) =");
  ("src/app/dots/reader_tests.rs", 3331, "Dot", "(", "AppEvent::Dot(Event::Send { draft, .. }) => Some(*draft),");
  ("src/app/dots/reader_tests.rs", 3377, "Dot", "(", "if let AppEvent::Dot(");
  ("src/app/dots/reader_tests.rs", 3433, "Dot", "(", "if let AppEvent::Dot(event) = event {");
  ("src/app/dots/reply_history.rs", 177, "Dot", "(", "tx.send(AppEvent::Dot(Event::Replies(id, page)));");
  ("src/app/dots/sending.rs", 287, "Dot", "(", "tx.send(AppEvent::Dot(Event::Sent {");
  ("src/app/dots/sync.rs", 251, "Dot", "(", "tx.send(AppEvent::Dot(Event::Refreshed(");
  ("src/app/dots/sync.rs", 260, "Dot", "(", "tx.send(AppEvent::Dot(Event::PageUpdated(");
  ("src/app/dots/sync.rs", 270, "Dot", "(", "tx.send(AppEvent::Dot(Event::PageUpdated(");
  ("src/app/dots/sync.rs", 401, "Dot", "(", "tx.send(AppEvent::Dot(Event::ReadFinished(id, at, ok)));");
  ("src/app/dynamic_tool_tasks.rs", 156, "BackendCompletion", "{", "crate::app_event::AppEvent::BackendCompletion {");
  ("src/app/dynamic_tool_tasks.rs", 163, "BackendCompletion", "{", "crate::app_event::AppEvent::BackendCompletion { .. } => None,");
  ("src/app/event_dispatch/legacy.rs", 22, "OpenDaemonMenu", "=", "AppEvent::OpenDaemonMenu => {");
  ("src/app/event_dispatch/legacy.rs", 32, "ConfirmDaemonUpdate", "(", "AppEvent::ConfirmDaemonUpdate(source) => {");
  ("src/app/event_dispatch/legacy.rs", 38, "RunDaemonUpdate", "(", "AppEvent::RunDaemonUpdate(source) => {");
  ("src/app/event_dispatch/legacy.rs", 46, "UserVerificationApproved", "{", "AppEvent::UserVerificationApproved { prompt_cancelled, thread_id, server_name, request_id } => {");
  ("src/app/event_dispatch/legacy.rs", 51, "UserVerificationFinished", "{", "AppEvent::UserVerificationFinished { prompt_cancelled, backend_id: _, thread_id, server_name, request_id, attempt_id, result } => {");
  ("src/app/event_dispatch/legacy.rs", 57, "ContinueMisalignment", "(", "AppEvent::ContinueMisalignment(review) => {");
  ("src/app/event_dispatch/legacy.rs", 60, "ChooseNewSessionCheckout", "{", "AppEvent::ChooseNewSessionCheckout { name }");
  ("src/app/event_dispatch/legacy.rs", 61, "NewSession", "{", "| AppEvent::NewSession { name }");
  ("src/app/event_dispatch/legacy.rs", 62, "NewSessionInCurrentWorktree", "{", "| AppEvent::NewSessionInCurrentWorktree { name } => {");
  ("src/app/event_dispatch/legacy.rs", 72, "ContinueProviderChat", "{", "AppEvent::ContinueProviderChat { thread_id } => {");
  ("src/app/event_dispatch/legacy.rs", 108, "StartupThreadStarted", "{", "AppEvent::StartupThreadStarted { result, cloud_environment, .. } => {");
  ("src/app/event_dispatch/legacy.rs", 118, "ChooseStatuslineProvider", "{", "AppEvent::ChooseStatuslineProvider { scan, id, key } => self.choose_statusline_provider(scan, id, key, app_server).await,");
  ("src/app/event_dispatch/legacy.rs", 119, "CreateCustomStatusline", "{", "AppEvent::CreateCustomStatusline { backend, thread_id, key } => {");
  ("src/app/event_dispatch/legacy.rs", 137, "StatuslineRead", "(", "AppEvent::StatuslineRead(event) => {");
  ("src/app/event_dispatch/legacy.rs", 140, "OlderThreadHistoryLoaded", "{", "AppEvent::OlderThreadHistoryLoaded { key, cursor, result } => {");
  ("src/app/event_dispatch/legacy.rs", 154, "OpenWarnings", "=", "AppEvent::OpenWarnings => self.open_warnings(),");
  ("src/app/event_dispatch/legacy.rs", 155, "ExportTranscript", "{", "AppEvent::ExportTranscript { destination, loaded_only } => {");
  ("src/app/event_dispatch/legacy.rs", 166, "ClearUi", "{", "AppEvent::ClearUi { name } => {");
  ("src/app/event_dispatch/legacy.rs", 177, "ImplementPlanInFreshSession", "{", "AppEvent::ImplementPlanInFreshSession { plan } => {");
  ("src/app/event_dispatch/legacy.rs", 180, "OpenExternalAgentConfigMigration", "=", "AppEvent::OpenExternalAgentConfigMigration => {");
  ("src/app/event_dispatch/legacy.rs", 215, "ResumeUnarchivedThread", "(", "AppEvent::ResumeUnarchivedThread(thread_id) => {");
  ("src/app/event_dispatch/legacy.rs", 223, "ResumeSessionByIdOrName", "(", "AppEvent::ResumeSessionByIdOrName(id_or_name) => {");
  ("src/app/event_dispatch/legacy.rs", 260, "ArchiveCurrentThread", "=", "AppEvent::ArchiveCurrentThread => {");
  ("src/app/event_dispatch/legacy.rs", 263, "RequestSideArchive", "(", "AppEvent::RequestSideArchive(target) => {");
  ("src/app/event_dispatch/legacy.rs", 266, "ArchiveSideThread", "{", "AppEvent::ArchiveSideThread { thread_id, key } => {");
  ("src/app/event_dispatch/legacy.rs", 280, "ArchiveFinished", "{", "AppEvent::ArchiveFinished { backend_id, thread_id, result, mut overview } => {");
  ("src/app/event_dispatch/legacy.rs", 284, "ResumeBackendSession", "(", "self.app_event_tx.send(AppEvent::ResumeBackendSession(target));");
  ("src/app/event_dispatch/legacy.rs", 345, "DeleteCurrentThread", "=", "AppEvent::DeleteCurrentThread => {");
  ("src/app/event_dispatch/legacy.rs", 348, "ForkCurrentSession", "{", "AppEvent::ForkCurrentSession { name } => {");
  ("src/app/event_dispatch/legacy.rs", 495, "RevertSessionForPromptEdit", "{", "AppEvent::RevertSessionForPromptEdit {");
  ("src/app/event_dispatch/legacy.rs", 643, "FinishPromptRevert", "{", "self.app_event_tx.send(AppEvent::FinishPromptRevert {");
  ("src/app/event_dispatch/legacy.rs", 647, "ThreadReplayFinished", "(", "AppEvent::ThreadReplayFinished(id) => {");
  ("src/app/event_dispatch/legacy.rs", 688, "FocusParentAfterAgentReplay", "{", "AppEvent::FocusParentAfterAgentReplay { parent, agent } => {");
  ("src/app/event_dispatch/legacy.rs", 695, "Exit", "(", "AppEvent::Exit(mode)");
  ("src/app/event_dispatch/legacy.rs", 716, "ConfirmedEmbeddedExit", "(", "tx.send(AppEvent::ConfirmedEmbeddedExit(mode))");
  ("src/app/event_dispatch/legacy.rs", 725, "Exit", "(", "AppEvent::Exit(mode) | AppEvent::ConfirmedEmbeddedExit(mode) => {");
  ("src/app/event_dispatch/legacy.rs", 725, "ConfirmedEmbeddedExit", "(", "AppEvent::Exit(mode) | AppEvent::ConfirmedEmbeddedExit(mode) => {");
  ("src/app/event_dispatch/legacy.rs", 731, "RunningTaskExit", "{", "AppEvent::RunningTaskExit { action, thread_id } => match action {");
  ("src/app/event_dispatch/legacy.rs", 777, "Exit", "(", ".send(AppEvent::Exit(ExitMode::ShutdownAfterInterrupt));");
  ("src/app/event_dispatch/legacy.rs", 786, "Logout", "=", "AppEvent::Logout => match app_server.logout_account().await {");
  ("src/app/event_dispatch/legacy.rs", 799, "CodexOp", "(", "AppEvent::CodexOp(mut op) => {");
  ("src/app/event_dispatch/legacy.rs", 927, "RetrySafetyBufferedTurn", "{", "AppEvent::RetrySafetyBufferedTurn {");
  ("src/app/event_dispatch/legacy.rs", 947, "ContinueSafetyRecourse", "{", "AppEvent::ContinueSafetyRecourse {");
  ("src/app/event_dispatch/legacy.rs", 957, "SyncThreadGitBranch", "{", "AppEvent::SyncThreadGitBranch {");
  ("src/app/event_dispatch/legacy.rs", 969, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp { thread_id, op } => {");
  ("src/app/event_dispatch/legacy.rs", 972, "ThreadHistoryEntryResponse", "{", "AppEvent::ThreadHistoryEntryResponse { thread_id, event } => {");
  ("src/app/event_dispatch/legacy.rs", 976, "OpenDiff", "{", "AppEvent::OpenDiff { thread_id, cwd } => {");
  ("src/app/event_dispatch/legacy.rs", 981, "SidebarDiffLoaded", "{", "AppEvent::SidebarDiffLoaded { request, text } => {");
  ("src/app/event_dispatch/legacy.rs", 984, "PetDisabled", "=", "AppEvent::PetDisabled => {");
  ("src/app/event_dispatch/legacy.rs", 987, "PetSelectionLoaded", "{", "AppEvent::PetSelectionLoaded {");
  ("src/app/event_dispatch/legacy.rs", 996, "McpLoginStarted", "{", "AppEvent::McpLoginStarted { request_id, result } => {");
  ("src/app/event_dispatch/legacy.rs", 1053, "StartFileSearch", "(", "AppEvent::StartFileSearch(query) => {");
  ("src/app/event_dispatch/legacy.rs", 1090, "ApplyBackendBannerFallback", "{", "AppEvent::ApplyBackendBannerFallback { thread_id } => {");
  ("src/app/event_dispatch/legacy.rs", 1101, "OpenThreadGoalMenu", "{", "AppEvent::OpenThreadGoalMenu { thread_id } => {");
  ("src/app/event_dispatch/legacy.rs", 1104, "OpenThreadGoalEditor", "{", "AppEvent::OpenThreadGoalEditor { thread_id } => {");
  ("src/app/event_dispatch/legacy.rs", 1107, "SetThreadGoalDraft", "{", "AppEvent::SetThreadGoalDraft {");
  ("src/app/event_dispatch/legacy.rs", 1115, "SetThreadGoalStatus", "{", "AppEvent::SetThreadGoalStatus { thread_id, status } => {");
  ("src/app/event_dispatch/legacy.rs", 1119, "ClearThreadGoal", "{", "AppEvent::ClearThreadGoal { thread_id } => {");
  ("src/app/event_dispatch/legacy.rs", 1122, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/app/event_dispatch/legacy.rs", 1294, "UpdateReasoningEffort", "(", "AppEvent::UpdateReasoningEffort(effort) => {");
  ("src/app/event_dispatch/legacy.rs", 1299, "UpdateLunaReserveReasoning", "{", "AppEvent::UpdateLunaReserveReasoning { thread_id, effort } => {");
  ("src/app/event_dispatch/legacy.rs", 1303, "UpdateModel", "(", "AppEvent::UpdateModel(model) => {");
  ("src/app/event_dispatch/legacy.rs", 1321, "ApplyModelSelection", "{", "AppEvent::ApplyModelSelection { model, effort } => {");
  ("src/app/event_dispatch/legacy.rs", 1338, "VoiceControl", "{", "AppEvent::VoiceControl { thread_id, control } => {");
  ("src/app/event_dispatch/legacy.rs", 1343, "RealtimeCallCreated", "{", "AppEvent::RealtimeCallCreated { thread_id, attempt_id, result } => {");
  ("src/app/event_dispatch/legacy.rs", 1366, "CloudRealtimeAttached", "{", "Some(AppEvent::CloudRealtimeAttached { thread_id, attempt_id, result })");
  ("src/app/event_dispatch/legacy.rs", 1390, "StopRealtimeConversation", "{", "AppEvent::StopRealtimeConversation { thread_id } => {");
  ("src/app/event_dispatch/legacy.rs", 1409, "ModelsLoaded", "{", "AppEvent::ModelsLoaded { request_id, result }");
  ("src/app/event_dispatch/legacy.rs", 1410, "ApiKeyCompatModelsLoaded", "{", "| AppEvent::ApiKeyCompatModelsLoaded { request_id, result } => {");
  ("src/app/event_dispatch/legacy.rs", 1430, "ApplyAdvancedReasoning", "{", "AppEvent::ApplyAdvancedReasoning { model, effort } => {");
  ("src/app/event_dispatch/legacy.rs", 1499, "OpenPlanReasoningScopePrompt", "{", "AppEvent::OpenPlanReasoningScopePrompt { model, effort } => {");
  ("src/app/event_dispatch/legacy.rs", 1514, "ApplyPermissionShortcut", "{", "AppEvent::ApplyPermissionShortcut { thread_id, selection } => {");
  ("src/app/event_dispatch/legacy.rs", 1517, "OpenFeedback", "=", "AppEvent::OpenFeedback => {");
  ("src/app/event_dispatch/legacy.rs", 1521, "FeedbackSubmitted", "{", "AppEvent::FeedbackSubmitted {");
  ("src/app/event_dispatch/legacy.rs", 1530, "LaunchExternalEditor", "=", "AppEvent::LaunchExternalEditor => {");
  ("src/app/event_dispatch/legacy.rs", 1535, "RefreshWindowsSandbox", "{", "AppEvent::RefreshWindowsSandbox { thread_id } => {");
  ("src/app/event_dispatch/legacy.rs", 1541, "BeginWindowsSandboxElevatedSetup", "{", "AppEvent::BeginWindowsSandboxElevatedSetup {");
  ("src/app/event_dispatch/legacy.rs", 1556, "BeginWindowsSandboxLegacySetup", "{", "AppEvent::BeginWindowsSandboxLegacySetup {");
  ("src/app/event_dispatch/legacy.rs", 1571, "EnableWindowsSandboxForAgentMode", "{", "AppEvent::EnableWindowsSandboxForAgentMode {");
  ("src/app/event_dispatch/legacy.rs", 1607, "SettingsSelectionClosed", ")", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
  ("src/app/event_dispatch/legacy.rs", 1610, "CodexOp", "(", "self.chat_widget.event_sender().send(AppEvent::CodexOp(");
  ("src/app/event_dispatch/legacy.rs", 1624, "UpdateAskForApprovalPolicy", "(", "self.chat_widget.event_sender().send(AppEvent::UpdateAskForApprovalPolicy(");
  ("src/app/event_dispatch/legacy.rs", 1628, "UpdateActivePermissionProfile", "(", ".send(AppEvent::UpdateActivePermissionProfile(");
  ("src/app/event_dispatch/legacy.rs", 1644, "SettingsSelectionClosed", ")", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
  ("src/app/event_dispatch/legacy.rs", 1655, "PersistModelSelection", "{", "AppEvent::PersistModelSelection { model, effort } => {");
  ("src/app/event_dispatch/legacy.rs", 1659, "PersistDaybreakSelection", "{", "AppEvent::PersistDaybreakSelection { thread_id, enabled } => {");
  ("src/app/event_dispatch/legacy.rs", 1662, "SwitchToDaybreakModel", "{", "AppEvent::SwitchToDaybreakModel { thread_id, model } => {");
  ("src/app/event_dispatch/legacy.rs", 1665, "DisableUnavailableDaybreak", "{", "AppEvent::DisableUnavailableDaybreak { thread_id, model } => {");
  ("src/app/event_dispatch/legacy.rs", 1676, "SelectSessionModel", "{", "AppEvent::SelectSessionModel { model, effort, service_tier } => {");
  ("src/app/event_dispatch/legacy.rs", 1687, "SaveQuickDial", "{", "AppEvent::SaveQuickDial { slot, dial } => {");
  ("src/app/event_dispatch/legacy.rs", 1691, "OpenRealtimeSettings", "=", "AppEvent::OpenRealtimeSettings => {");
  ("src/app/event_dispatch/legacy.rs", 1696, "PersistRealtimeDevice", "{", "AppEvent::PersistRealtimeDevice { kind, name } => {");
  ("src/app/event_dispatch/legacy.rs", 1699, "PersistRealtimeInputChannel", "{", "AppEvent::PersistRealtimeInputChannel { channel } => {");
  ("src/app/event_dispatch/legacy.rs", 1702, "PersistServiceTierSelection", "{", "AppEvent::PersistServiceTierSelection { service_tier } => {");
  ("src/app/event_dispatch/legacy.rs", 1731, "UpdateAskForApprovalPolicy", "(", "AppEvent::UpdateAskForApprovalPolicy(policy) => {");
  ("src/app/event_dispatch/legacy.rs", 1753, "UpdateActivePermissionProfile", "(", "AppEvent::UpdateActivePermissionProfile(active_permission_profile) => {");
  ("src/app/event_dispatch/legacy.rs", 1790, "SelectPermissionProfile", "(", "AppEvent::SelectPermissionProfile(selection) => {");
  ("src/app/event_dispatch/legacy.rs", 1796, "SettingsSelectionClosed", ")", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
  ("src/app/event_dispatch/legacy.rs", 1799, "UpdateApprovalsReviewer", "(", "AppEvent::UpdateApprovalsReviewer(policy) => {");
  ("src/app/event_dispatch/legacy.rs", 1827, "EnableFeatureForNewThreads", "(", "AppEvent::EnableFeatureForNewThreads(feature) => {");
  ("src/app/event_dispatch/legacy.rs", 1831, "UpdateFeatureFlags", "{", "AppEvent::UpdateFeatureFlags { updates } => {");
  ("src/app/event_dispatch/legacy.rs", 1834, "UpdateMemorySettings", "{", "AppEvent::UpdateMemorySettings {");
  ("src/app/event_dispatch/legacy.rs", 1845, "ResetMemories", "=", "AppEvent::ResetMemories => {");
  ("src/app/event_dispatch/legacy.rs", 1848, "UpdatePlanModeReasoningEffort", "(", "AppEvent::UpdatePlanModeReasoningEffort(effort) => {");
  ("src/app/event_dispatch/legacy.rs", 1853, "PersistRateLimitSwitchPromptHidden", "=", "AppEvent::PersistRateLimitSwitchPromptHidden => {");
  ("src/app/event_dispatch/legacy.rs", 1869, "PersistPlanModeReasoningEffort", "(", "AppEvent::PersistPlanModeReasoningEffort(effort) => {");
  ("src/app/event_dispatch/legacy.rs", 1898, "PersistModelMigrationPromptAcknowledged", "{", "AppEvent::PersistModelMigrationPromptAcknowledged {");
  ("src/app/event_dispatch/legacy.rs", 1916, "NewAgentsOverviewSession", "{", "AppEvent::NewAgentsOverviewSession { cwd, .. } => {");
  ("src/app/event_dispatch/legacy.rs", 1919, "OpenThreadLink", "{", "AppEvent::OpenThreadLink { thread_id } => {");
  ("src/app/event_dispatch/legacy.rs", 1922, "SelectAgentsOverviewThread", "{", "AppEvent::SelectAgentsOverviewThread { thread_id } => {");
  ("src/app/event_dispatch/legacy.rs", 1937, "BackfillResumedSubagents", "{", "AppEvent::BackfillResumedSubagents { thread_id, backend_id } => {");
  ("src/app/event_dispatch/legacy.rs", 1956, "ForkAgentsOverviewThread", "{", "AppEvent::ForkAgentsOverviewThread { thread_id } => {");
  ("src/app/event_dispatch/legacy.rs", 1977, "ForkAgentsOverviewThreadReady", "{", "self.app_event_tx.send(AppEvent::ForkAgentsOverviewThreadReady { thread_id });");
  ("src/app/event_dispatch/legacy.rs", 1983, "NewAgentsOverviewWorktree", "{", "AppEvent::NewAgentsOverviewWorktree { cwd, .. } => {");
  ("src/app/event_dispatch/legacy.rs", 1986, "AgentsOverviewWorktreeCreated", "(", "AppEvent::AgentsOverviewWorktreeCreated(result) => {");
  ("src/app/event_dispatch/legacy.rs", 2001, "ThreadNameSaved", "{", "AppEvent::ThreadNameSaved { key, saved } => {");
  ("src/app/event_dispatch/legacy.rs", 2004, "SuggestThreadName", "{", "AppEvent::SuggestThreadName {");
  ("src/app/event_dispatch/legacy.rs", 2011, "RunAgentsOverviewAction", "{", "AppEvent::RunAgentsOverviewAction { thread_id, action } => {");
  ("src/app/event_dispatch/legacy.rs", 2016, "StopAgentsOverviewThread", "{", "AppEvent::StopAgentsOverviewThread { thread_id } => {");
  ("src/app/event_dispatch/legacy.rs", 2020, "OpenAgentPicker", "=", "AppEvent::OpenAgentPicker => {");
  ("src/app/event_dispatch/legacy.rs", 2023, "ReplayAgentApprovals", "(", "AppEvent::ReplayAgentApprovals(root) => {");
  ("src/app/event_dispatch/legacy.rs", 2028, "AgentPickerThreadsLoaded", "{", "AppEvent::AgentPickerThreadsLoaded {");
  ("src/app/event_dispatch/legacy.rs", 2046, "SelectAgentThread", "(", "AppEvent::SelectAgentThread(thread_id) => {");
  ("src/app/event_dispatch/legacy.rs", 2050, "StartSide", "{", "AppEvent::StartSide {");
  ("src/app/event_dispatch/legacy.rs", 2057, "SideCreated", "{", "AppEvent::SideCreated {");
  ("src/app/event_dispatch/legacy.rs", 2065, "SideChatRemovalFinished", "{", "AppEvent::SideChatRemovalFinished { backend_id, target, request, action, result } => {");
  ("src/app/event_dispatch/legacy.rs", 2096, "SideChatArchived", "{", "AppEvent::SideChatArchived { backend_id, target } => {");
  ("src/app/event_dispatch/legacy.rs", 2101, "SavedChatPrepared", "{", "AppEvent::SavedChatPrepared { target, request, result } => {");
  ("src/app/event_dispatch/legacy.rs", 2104, "StartQueuedSavedChat", "=", "AppEvent::StartQueuedSavedChat => {");
  ("src/app/event_dispatch/legacy.rs", 2116, "OpenSidebarAgent", "{", "AppEvent::OpenSidebarAgent { backend, source, agent } => {");
  ("src/app/event_dispatch/legacy.rs", 2128, "SidebarDocumentResolved", "{", "AppEvent::SidebarDocumentResolved { backend_id, parent, source, focused_thread, request, original_path, path, target, } => {");
  ("src/app/event_dispatch/legacy.rs", 2153, "SavedSideChatsLoaded", "{", "AppEvent::SavedSideChatsLoaded { backend_id, parent, request, result } => {");
  ("src/app/event_dispatch/legacy.rs", 2191, "SetSkillEnabled", "{", "AppEvent::SetSkillEnabled { path, enabled } => {");
  ("src/app/event_dispatch/legacy.rs", 2210, "SetAppEnabled", "{", "AppEvent::SetAppEnabled { id, enabled } => {");
  ("src/app/event_dispatch/legacy.rs", 2245, "ResolvePermissionProfile", "{", "AppEvent::ResolvePermissionProfile { profile_id } => {");
  ("src/app/event_dispatch/legacy.rs", 2249, "SettingsSelectionClosed", ")", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
  ("src/app/event_dispatch/legacy.rs", 2258, "SettingsSelectionClosed", ")", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
  ("src/app/event_dispatch/legacy.rs", 2264, "OpenPermissionsPopup", "|", "AppEvent::OpenPermissionsPopup | AppEvent::OpenApprovalsPopup => {");
  ("src/app/event_dispatch/legacy.rs", 2264, "OpenApprovalsPopup", "=", "AppEvent::OpenPermissionsPopup | AppEvent::OpenApprovalsPopup => {");
  ("src/app/event_dispatch/legacy.rs", 2267, "SettingsSelectionClosed", ")", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
  ("src/app/event_dispatch/legacy.rs", 2276, "SettingsSelectionClosed", ")", "self.chat_widget.event_sender().send(AppEvent::SettingsSelectionClosed);");
  ("src/app/event_dispatch/legacy.rs", 2285, "OpenReviewBranchPicker", "(", "AppEvent::OpenReviewBranchPicker(cwd) => {");
  ("src/app/event_dispatch/legacy.rs", 2288, "OpenReviewCommitPicker", "(", "AppEvent::OpenReviewCommitPicker(cwd) => {");
  ("src/app/event_dispatch/legacy.rs", 2291, "FullscreenTranscriptSelected", "{", "AppEvent::FullscreenTranscriptSelected { enabled } => {");
  ("src/app/event_dispatch/legacy.rs", 2294, "StatusLineSetup", "{", "AppEvent::StatusLineSetup {");
  ("src/app/event_dispatch/legacy.rs", 2322, "TerminalTitleSetup", "{", "AppEvent::TerminalTitleSetup { items } => {");
  ("src/app/event_dispatch/legacy.rs", 2344, "SaveConfigPreference", "(", "AppEvent::SaveConfigPreference(preference) => {");
  ("src/app/event_dispatch/legacy.rs", 2347, "SaveReasoningSummary", "{", "AppEvent::SaveReasoningSummary { backend, summary } => {");
  ("src/app/event_dispatch/legacy.rs", 2353, "RefreshConfigReasoningSummary", "=", "AppEvent::RefreshConfigReasoningSummary => {");
  ("src/app/event_dispatch/legacy.rs", 2357, "PersistAgentsOverviewGrouping", "(", "AppEvent::PersistAgentsOverviewGrouping(grouping) => {");
  ("src/app/event_dispatch/legacy.rs", 2360, "SyntaxThemeSelected", "{", "AppEvent::SyntaxThemeSelected { name } => {");
  ("src/app/event_dispatch/legacy.rs", 2393, "KeymapCaptured", "{", "AppEvent::KeymapCaptured {");
  ("src/app/event_dispatch/legacy.rs", 2403, "KeymapCleared", "{", "AppEvent::KeymapCleared { context, action } => {");
  ("src/app/event_dispatch/legacy.rs", 2407, "YearRecap", "(", "AppEvent::YearRecap(action) => {");
  ("src/app/event_dispatch.rs", 86, "Dot", "(", "if let AppEvent::Dot(event) = event {");
  ("src/app/event_dispatch.rs", 113, "ForkAgentsOverviewThreadReady", "{", "let from_agents_overview = matches!(event, AppEvent::ForkAgentsOverviewThreadReady { .. });");
  ("src/app/event_dispatch.rs", 114, "ForkAgentsOverviewThreadReady", "{", "let event = if let AppEvent::ForkAgentsOverviewThreadReady { thread_id } = event {");
  ("src/app/event_dispatch.rs", 122, "ForkCurrentSession", "{", "AppEvent::ForkCurrentSession { name: None }");
  ("src/app/event_dispatch.rs", 127, "RevertSessionForPromptEdit", "{", "if matches!(event, AppEvent::RevertSessionForPromptEdit { .. }) {");
  ("src/app/event_dispatch.rs", 130, "ForkCurrentSession", "{", "if matches!(event, AppEvent::ForkCurrentSession { .. }) {");
  ("src/app/event_dispatch.rs", 133, "Exit", "(", "if self.reconnect.offline && matches!(event, AppEvent::Exit(ExitMode::ShutdownFirst)) {");
  ("src/app/event_dispatch.rs", 136, "OpenFeedback", ")", "if self.reconnect.offline && matches!(event, AppEvent::OpenFeedback) {");
  ("src/app/event_dispatch.rs", 152, "DynamicToolThreadStarted", "{", "AppEvent::DynamicToolThreadStarted { .. }");
  ("src/app/event_dispatch.rs", 153, "DynamicToolResumeFailed", "{", "| AppEvent::DynamicToolResumeFailed { .. }");
  ("src/app/event_dispatch.rs", 154, "ResolveCloudTaskRead", "{", "| AppEvent::ResolveCloudTaskRead { .. }");
  ("src/app/event_dispatch.rs", 155, "TaskToolsAvailable", "{", "| AppEvent::TaskToolsAvailable { .. }");
  ("src/app/event_dispatch.rs", 163, "RetryReconnect", "", "AppEvent::RetryReconnect");
  ("src/app/event_dispatch.rs", 164, "CloudAccountAccessLost", "{", "| AppEvent::CloudAccountAccessLost { .. }");
  ("src/app/event_dispatch.rs", 165, "CloudAccountLoginChecked", "{", "| AppEvent::CloudAccountLoginChecked { .. }");
  ("src/app/event_dispatch.rs", 166, "CloudAccountSkillsLoaded", "{", "| AppEvent::CloudAccountSkillsLoaded { .. }");
  ("src/app/event_dispatch.rs", 167, "ExitFromReconnect", "", "| AppEvent::ExitFromReconnect");
  ("src/app/event_dispatch.rs", 168, "OpenDaemonMenu", "", "| AppEvent::OpenDaemonMenu");
  ("src/app/event_dispatch.rs", 169, "OpenWarnings", "", "| AppEvent::OpenWarnings");
  ("src/app/event_dispatch.rs", 170, "StatusLineSetup", "{", "| AppEvent::StatusLineSetup { .. }");
  ("src/app/event_dispatch.rs", 171, "OpenStatuslinePicker", "(", "| AppEvent::OpenStatuslinePicker(_)");
  ("src/app/event_dispatch.rs", 172, "CloseStatuslinePicker", "(", "| AppEvent::CloseStatuslinePicker(_)");
  ("src/app/event_dispatch.rs", 173, "ChooseStatuslineProvider", "{", "| AppEvent::ChooseStatuslineProvider { .. }");
  ("src/app/event_dispatch.rs", 174, "CreateCustomStatusline", "{", "| AppEvent::CreateCustomStatusline { .. }");
  ("src/app/event_dispatch.rs", 175, "StatuslinePicker", "{", "| AppEvent::StatuslinePicker { .. }");
  ("src/app/event_dispatch.rs", 176, "StatusLineSetupCancelled", "", "| AppEvent::StatusLineSetupCancelled");
  ("src/app/event_dispatch.rs", 177, "TerminalTitleSetup", "{", "| AppEvent::TerminalTitleSetup { .. }");
  ("src/app/event_dispatch.rs", 178, "TerminalTitleSetupPreview", "{", "| AppEvent::TerminalTitleSetupPreview { .. }");
  ("src/app/event_dispatch.rs", 179, "TerminalTitleSetupCancelled", "", "| AppEvent::TerminalTitleSetupCancelled");
  ("src/app/event_dispatch.rs", 180, "OpenConfigEditor", "(", "| AppEvent::OpenConfigEditor(_)");
  ("src/app/event_dispatch.rs", 181, "Provider", "(", "| AppEvent::Provider(_)");
  ("src/app/event_dispatch.rs", 182, "SyntaxThemeSelected", "{", "| AppEvent::SyntaxThemeSelected { .. }");
  ("src/app/event_dispatch.rs", 183, "SyntaxThemePreviewed", "", "| AppEvent::SyntaxThemePreviewed");
  ("src/app/event_dispatch.rs", 184, "OpenKeymapActionMenu", "{", "| AppEvent::OpenKeymapActionMenu { .. }");
  ("src/app/event_dispatch.rs", 185, "OpenKeymapReplaceBindingMenu", "{", "| AppEvent::OpenKeymapReplaceBindingMenu { .. }");
  ("src/app/event_dispatch.rs", 186, "OpenKeymapCapture", "{", "| AppEvent::OpenKeymapCapture { .. }");
  ("src/app/event_dispatch.rs", 187, "OpenKeymapDebug", "", "| AppEvent::OpenKeymapDebug");
  ("src/app/event_dispatch.rs", 188, "KeymapCaptured", "{", "| AppEvent::KeymapCaptured { .. }");
  ("src/app/event_dispatch.rs", 189, "KeymapCleared", "{", "| AppEvent::KeymapCleared { .. }");
  ("src/app/event_dispatch.rs", 190, "TestConfigNotification", "", "| AppEvent::TestConfigNotification");
  ("src/app/event_dispatch.rs", 191, "SendConfigTestNotification", "{", "| AppEvent::SendConfigTestNotification { .. }");
  ("src/app/event_dispatch.rs", 192, "SaveConfigPreference", "(", "| AppEvent::SaveConfigPreference(_)");
  ("src/app/event_dispatch.rs", 193, "SaveReasoningSummary", "{", "| AppEvent::SaveReasoningSummary { .. }");
  ("src/app/event_dispatch.rs", 194, "RefreshConfigReasoningSummary", "", "| AppEvent::RefreshConfigReasoningSummary");
  ("src/app/event_dispatch.rs", 195, "CopyWarning", "(", "| AppEvent::CopyWarning(_)");
  ("src/app/event_dispatch.rs", 196, "UpdateWarnings", "{", "| AppEvent::UpdateWarnings { .. }");
  ("src/app/event_dispatch.rs", 197, "CopySelection", "{", "| AppEvent::CopySelection { .. }");
  ("src/app/event_dispatch.rs", 198, "SelectTranscriptCopy", "{", "| AppEvent::SelectTranscriptCopy { .. }");
  ("src/app/event_dispatch.rs", 199, "ResumeQueuedInput", "(", "| AppEvent::ResumeQueuedInput(_)");
  ("src/app/event_dispatch.rs", 200, "TranscriptCopyClosed", "", "| AppEvent::TranscriptCopyClosed");
  ("src/app/event_dispatch.rs", 201, "ConfirmDaemonUpdate", "(", "| AppEvent::ConfirmDaemonUpdate(_)");
  ("src/app/event_dispatch.rs", 202, "RunDaemonUpdate", "(", "| AppEvent::RunDaemonUpdate(_)");
  ("src/app/event_dispatch.rs", 203, "ThreadInterruptFailed", "(", "| AppEvent::ThreadInterruptFailed(_)");
  ("src/app/event_dispatch.rs", 204, "OlderThreadHistoryLoaded", "{", "| AppEvent::OlderThreadHistoryLoaded { .. }");
  ("src/app/event_dispatch.rs", 205, "InsertHistoryCell", "(", "| AppEvent::InsertHistoryCell(_)");
  ("src/app/event_dispatch.rs", 206, "CloudFeedbackReady", "(", "| AppEvent::CloudFeedbackReady(..)");
  ("src/app/event_dispatch.rs", 207, "InsertRecoveredHistoryCell", "{", "| AppEvent::InsertRecoveredHistoryCell { .. }");
  ("src/app/event_dispatch.rs", 208, "CompleteBackgroundCommand", "(", "| AppEvent::CompleteBackgroundCommand(_)");
  ("src/app/event_dispatch.rs", 209, "CommitRealtimeTranscriptHistory", "", "| AppEvent::CommitRealtimeTranscriptHistory");
  ("src/app/event_dispatch.rs", 210, "SideCreated", "{", "| AppEvent::SideCreated { .. }");
  ("src/app/event_dispatch.rs", 211, "SideChatRemovalFinished", "{", "| AppEvent::SideChatRemovalFinished { .. }");
  ("src/app/event_dispatch.rs", 212, "SideChatArchived", "{", "| AppEvent::SideChatArchived { .. }");
  ("src/app/event_dispatch.rs", 213, "SavedChatPrepared", "{", "| AppEvent::SavedChatPrepared { .. } | AppEvent::SavedChatReleased { .. }");
  ("src/app/event_dispatch.rs", 213, "SavedChatReleased", "{", "| AppEvent::SavedChatPrepared { .. } | AppEvent::SavedChatReleased { .. }");
  ("src/app/event_dispatch.rs", 214, "StartQueuedSavedChat", "", "| AppEvent::StartQueuedSavedChat");
  ("src/app/event_dispatch.rs", 215, "OpenSidebarAgent", "{", "| AppEvent::OpenSidebarAgent { .. }");
  ("src/app/event_dispatch.rs", 216, "OpenSidebarDocument", "{", "| AppEvent::OpenSidebarDocument { .. }");
  ("src/app/event_dispatch.rs", 217, "OpenModelSidebarDocument", "{", "| AppEvent::OpenModelSidebarDocument { .. }");
  ("src/app/event_dispatch.rs", 218, "SidebarDocumentResolved", "{", "| AppEvent::SidebarDocumentResolved { .. }");
  ("src/app/event_dispatch.rs", 219, "SidebarDocumentLoaded", "{", "| AppEvent::SidebarDocumentLoaded { .. }");
  ("src/app/event_dispatch.rs", 220, "SidebarFilesLoaded", "{", "| AppEvent::SidebarFilesLoaded { .. }");
  ("src/app/event_dispatch.rs", 221, "SavedSideChatsLoaded", "{", "| AppEvent::SavedSideChatsLoaded { .. }");
  ("src/app/event_dispatch.rs", 222, "ThreadReplayFinished", "(", "| AppEvent::ThreadReplayFinished(_)");
  ("src/app/event_dispatch.rs", 223, "ResetTranscriptForThreadSwitch", "", "| AppEvent::ResetTranscriptForThreadSwitch");
  ("src/app/event_dispatch.rs", 224, "ResetTranscriptForThreadSwitchPreservingScreen", "", "| AppEvent::ResetTranscriptForThreadSwitchPreservingScreen");
  ("src/app/event_dispatch.rs", 225, "FinishPromptRevert", "{", "| AppEvent::FinishPromptRevert { .. }");
  ("src/app/event_dispatch.rs", 226, "ManagedWorktreeCreated", "(", "| AppEvent::ManagedWorktreeCreated(_)");
  ("src/app/event_dispatch.rs", 227, "AgentsOverviewWorktreeCreated", "(", "| AppEvent::AgentsOverviewWorktreeCreated(_)");
  ("src/app/event_dispatch.rs", 228, "ConfirmAgentsOverviewAction", "{", "| AppEvent::ConfirmAgentsOverviewAction { action: AgentsOverviewAction::Archive, .. }");
  ("src/app/event_dispatch.rs", 229, "RunAgentsOverviewAction", "{", "| AppEvent::RunAgentsOverviewAction { action: AgentsOverviewAction::Archive, .. }");
  ("src/app/event_dispatch.rs", 230, "ToggleAgentsOverviewPin", "{", "| AppEvent::ToggleAgentsOverviewPin { .. }");
  ("src/app/event_dispatch.rs", 231, "AgentsOverviewPinToggled", "{", "| AppEvent::AgentsOverviewPinToggled { .. }");
  ("src/app/event_dispatch.rs", 232, "ThreadNameSaved", "{", "| AppEvent::ThreadNameSaved { .. }");
  ("src/app/event_dispatch.rs", 233, "ConfigToggleSaved", "(", "| AppEvent::ConfigToggleSaved(_)");
  ("src/app/event_dispatch.rs", 234, "ArchivePrimaryChecked", "(", "| AppEvent::ArchivePrimaryChecked(..)");
  ("src/app/event_dispatch.rs", 235, "ArchiveFinished", "{", "| AppEvent::ArchiveFinished { .. }");
  ("src/app/event_dispatch.rs", 236, "ResetRemovedVoice", "(", "| AppEvent::ResetRemovedVoice(..)");
  ("src/app/event_dispatch.rs", 237, "OpenAgentsOverview", "", "| AppEvent::OpenAgentsOverview");
  ("src/app/event_dispatch.rs", 238, "OpenAgentsOverviewFromKey", "(", "| AppEvent::OpenAgentsOverviewFromKey(_)");
  ("src/app/event_dispatch.rs", 239, "ShowMoreAgentsOverview", "", "| AppEvent::ShowMoreAgentsOverview");
  ("src/app/event_dispatch.rs", 240, "AgentsOverviewGroupsUpdated", "", "| AppEvent::AgentsOverviewGroupsUpdated");
  ("src/app/event_dispatch.rs", 241, "AgentsOverviewThreadsLoaded", "{", "| AppEvent::AgentsOverviewThreadsLoaded { .. }");
  ("src/app/event_dispatch.rs", 242, "AgentsOverviewUsageLoaded", "{", "| AppEvent::AgentsOverviewUsageLoaded { .. }");
  ("src/app/event_dispatch.rs", 243, "AppendMessageHistoryEntry", "{", "| AppEvent::AppendMessageHistoryEntry { .. }");
  ("src/app/event_dispatch.rs", 244, "BeginInitialHistoryReplayBuffer", "", "| AppEvent::BeginInitialHistoryReplayBuffer");
  ("src/app/event_dispatch.rs", 245, "BeginThreadSwitchHistoryReplayBuffer", "", "| AppEvent::BeginThreadSwitchHistoryReplayBuffer");
  ("src/app/event_dispatch.rs", 246, "EndInitialHistoryReplayBuffer", "", "| AppEvent::EndInitialHistoryReplayBuffer");
  ("src/app/event_dispatch.rs", 247, "UserVerificationFinished", "{", "| AppEvent::UserVerificationFinished { .. }");
  ("src/app/event_dispatch.rs", 248, "DynamicToolCallCompleted", "{", "| AppEvent::DynamicToolCallCompleted { .. }");
  ("src/app/event_dispatch.rs", 249, "DynamicToolThreadStarted", "{", "| AppEvent::DynamicToolThreadStarted { .. }");
  ("src/app/event_dispatch.rs", 250, "DynamicToolResumeFailed", "{", "| AppEvent::DynamicToolResumeFailed { .. }");
  ("src/app/event_dispatch.rs", 251, "ResolveCloudTaskRead", "{", "| AppEvent::ResolveCloudTaskRead { .. }");
  ("src/app/event_dispatch.rs", 252, "TaskToolsAvailable", "{", "| AppEvent::TaskToolsAvailable { .. }");
  ("src/app/event_dispatch.rs", 253, "ThreadTitleStarted", "{", "| AppEvent::ThreadTitleStarted { .. }");
  ("src/app/event_dispatch.rs", 254, "GeneratedThreadTitle", "{", "| AppEvent::GeneratedThreadTitle { .. }");
  ("src/app/event_dispatch.rs", 255, "RecapStarted", "{", "| AppEvent::RecapStarted { .. }");
  ("src/app/event_dispatch.rs", 256, "RecapGenerated", "{", "| AppEvent::RecapGenerated { .. }");
  ("src/app/event_dispatch.rs", 257, "FatalExitRequest", "(", "| AppEvent::FatalExitRequest(_)");
  ("src/app/event_dispatch.rs", 263, "ForkAgentsOverviewThread", "{", "AppEvent::ForkAgentsOverviewThread { thread_id }");
  ("src/app/event_dispatch.rs", 264, "RenameAgentsOverviewThread", "{", "| AppEvent::RenameAgentsOverviewThread { thread_id, .. }");
  ("src/app/event_dispatch.rs", 265, "RunAgentsOverviewAction", "{", "| AppEvent::RunAgentsOverviewAction { thread_id, .. }");
  ("src/app/event_dispatch.rs", 266, "StopAgentsOverviewThread", "{", "| AppEvent::StopAgentsOverviewThread { thread_id } => Some(*thread_id),");
  ("src/app/event_dispatch.rs", 270, "NewAgentsOverviewSession", "{", "AppEvent::NewAgentsOverviewSession { backend_id, .. }");
  ("src/app/event_dispatch.rs", 271, "NewAgentsOverviewWorktree", "{", "| AppEvent::NewAgentsOverviewWorktree { backend_id, .. } => *backend_id,");
  ("src/app/event_dispatch.rs", 280, "OpenWindowsSandboxEnablePrompt", "{", "AppEvent::OpenWindowsSandboxEnablePrompt { .. }");
  ("src/app/event_dispatch.rs", 281, "OpenWindowsSandboxFallbackPrompt", "{", "| AppEvent::OpenWindowsSandboxFallbackPrompt { .. }");
  ("src/app/event_dispatch.rs", 282, "BeginWindowsSandboxElevatedSetup", "{", "| AppEvent::BeginWindowsSandboxElevatedSetup { .. }");
  ("src/app/event_dispatch.rs", 283, "BeginWindowsSandboxLegacySetup", "{", "| AppEvent::BeginWindowsSandboxLegacySetup { .. }");
  ("src/app/event_dispatch.rs", 284, "EnableWindowsSandboxForAgentMode", "{", "| AppEvent::EnableWindowsSandboxForAgentMode { .. }");
  ("src/app/event_dispatch.rs", 289, "OpenWindowsSandboxFallbackPrompt", "{", "AppEvent::OpenWindowsSandboxFallbackPrompt { .. }");
  ("src/app/event_dispatch.rs", 290, "EnableWindowsSandboxForAgentMode", "{", "| AppEvent::EnableWindowsSandboxForAgentMode { .. }");
  ("src/app/event_dispatch.rs", 307, "OpenAgentPicker", "", "AppEvent::OpenAgentPicker");
  ("src/app/event_dispatch.rs", 308, "SelectAgentThread", "(", "| AppEvent::SelectAgentThread(_)");
  ("src/app/event_dispatch.rs", 309, "OpenSidebarAgent", "{", "| AppEvent::OpenSidebarAgent { .. }");
  ("src/app/event_dispatch.rs", 310, "StartSide", "{", "| AppEvent::StartSide { .. }");
  ("src/app/event_dispatch.rs", 311, "ForkCurrentSession", "{", "| AppEvent::ForkCurrentSession { .. }");
  ("src/app/event_dispatch.rs", 312, "StartManagedWorktree", "{", "| AppEvent::StartManagedWorktree {");
  ("src/app/event_dispatch.rs", 316, "RevertSessionForPromptEdit", "{", "| AppEvent::RevertSessionForPromptEdit { .. }");
  ("src/app/event_dispatch.rs", 317, "SetThreadGoalDraft", "{", "| AppEvent::SetThreadGoalDraft { .. }");
  ("src/app/event_dispatch.rs", 318, "SetThreadGoalStatus", "{", "| AppEvent::SetThreadGoalStatus {");
  ("src/app/event_dispatch.rs", 327, "OpenDaemonMenu", "|", "let verify_daemon = matches!(event, AppEvent::OpenDaemonMenu | AppEvent::OpenWarnings);");
  ("src/app/event_dispatch.rs", 327, "OpenWarnings", ")", "let verify_daemon = matches!(event, AppEvent::OpenDaemonMenu | AppEvent::OpenWarnings);");
  ("src/app/event_dispatch.rs", 332, "ScopedModelPicker", "{", "AppEvent::ScopedModelPicker { backend, thread_id, provider_revision, event } => {");
  ("src/app/event_dispatch.rs", 347, "AstraSelectedFromModelPicker", "{", "AppEvent::AstraSelectedFromModelPicker {");
  ("src/app/event_dispatch.rs", 360, "SystemSleep", "=", "AppEvent::SystemSleep => {");
  ("src/app/event_dispatch.rs", 368, "ThreadViewEvent", "{", "AppEvent::ThreadViewEvent { .. } | AppEvent::BackendCompletion { .. } => {}");
  ("src/app/event_dispatch.rs", 368, "BackendCompletion", "{", "AppEvent::ThreadViewEvent { .. } | AppEvent::BackendCompletion { .. } => {}");
  ("src/app/event_dispatch.rs", 369, "ThreadInterruptFailed", "(", "AppEvent::ThreadInterruptFailed(failure) => {");
  ("src/app/event_dispatch.rs", 372, "RetryReconnect", "=", "AppEvent::RetryReconnect => {");
  ("src/app/event_dispatch.rs", 377, "ExitFromReconnect", "=", "AppEvent::ExitFromReconnect => {");
  ("src/app/event_dispatch.rs", 382, "RemoteControl", "(", "AppEvent::RemoteControl(_) | AppEvent::RemoteControlForBackend { .. } | AppEvent::RemoteControlFinished { .. } => {}");
  ("src/app/event_dispatch.rs", 382, "RemoteControlForBackend", "{", "AppEvent::RemoteControl(_) | AppEvent::RemoteControlForBackend { .. } | AppEvent::RemoteControlFinished { .. } => {}");
  ("src/app/event_dispatch.rs", 382, "RemoteControlFinished", "{", "AppEvent::RemoteControl(_) | AppEvent::RemoteControlForBackend { .. } | AppEvent::RemoteControlFinished { .. } => {}");
  ("src/app/event_dispatch.rs", 383, "ConfirmDaemonRestart", "=", "AppEvent::ConfirmDaemonRestart => self.confirm_daemon_restart(),");
  ("src/app/event_dispatch.rs", 384, "RunDaemonRestart", "=", "AppEvent::RunDaemonRestart => {");
  ("src/app/event_dispatch.rs", 395, "ReviewMisalignment", "(", "AppEvent::ReviewMisalignment(review) => {");
  ("src/app/event_dispatch.rs", 398, "CloseMisalignmentReview", "=", "AppEvent::CloseMisalignmentReview => self.chat_widget.show_misalignment_policy_precaution(),");
  ("src/app/event_dispatch.rs", 400, "SkillsListLoaded", "{", "AppEvent::SkillsListLoaded { .. } if self.skill_load_warnings.startup_complete => {}");
  ("src/app/event_dispatch.rs", 401, "SkillsListLoaded", "{", "AppEvent::SkillsListLoaded { ref cwd, .. }");
  ("src/app/event_dispatch.rs", 407, "PluginMentionsLoaded", "{", "AppEvent::PluginMentionsLoaded { backend, request_id, ref cwd, .. }");
  ("src/app/event_dispatch.rs", 411, "ChooseNewSessionCheckout", "{", "AppEvent::ChooseNewSessionCheckout { name }");
  ("src/app/event_dispatch.rs", 417, "StartManagedWorktree", "{", "AppEvent::StartManagedWorktree { mode, name } => {");
  ("src/app/event_dispatch.rs", 425, "ManagedWorktreeCreated", "(", "AppEvent::ManagedWorktreeCreated(created) => {");
  ("src/app/event_dispatch.rs", 428, "BrowseManagedWorktrees", "=", "AppEvent::BrowseManagedWorktrees => {");
  ("src/app/event_dispatch.rs", 438, "ManagedWorktreesLoaded", "{", "AppEvent::ManagedWorktreesLoaded { request, result } => {");
  ("src/app/event_dispatch.rs", 441, "ManagedWorktreeAction", "{", "AppEvent::ManagedWorktreeAction { request, action } => {");
  ("src/app/event_dispatch.rs", 446, "ShowManagedWorktreeActions", "{", "AppEvent::ShowManagedWorktreeActions { request, entry } => {");
  ("src/app/event_dispatch.rs", 449, "ConfirmManagedWorktreeRemoval", "{", "AppEvent::ConfirmManagedWorktreeRemoval { request, root } => {");
  ("src/app/event_dispatch.rs", 452, "RemoveManagedWorktree", "{", "AppEvent::RemoveManagedWorktree { request, root } => {");
  ("src/app/event_dispatch.rs", 465, "ManagedWorktreeRemoved", "{", "AppEvent::ManagedWorktreeRemoved { root, result }");
  ("src/app/event_dispatch.rs", 469, "ManagedWorktreeRemoved", "{", "AppEvent::ManagedWorktreeRemoved { root, result } => match result {");
  ("src/app/event_dispatch.rs", 479, "ChangeWorkingDirectory", "{", "AppEvent::ChangeWorkingDirectory {");
  ("src/app/event_dispatch.rs", 523, "DynamicToolResumeFailed", "{", "AppEvent::DynamicToolResumeFailed { backend_id, thread_id, release } => {");
  ("src/app/event_dispatch.rs", 545, "ResolveCloudTaskRead", "{", "AppEvent::ResolveCloudTaskRead { caller, target, cloud_epoch, reply } => {");
  ("src/app/event_dispatch.rs", 548, "DynamicToolThreadStarted", "{", "AppEvent::DynamicToolThreadStarted {");
  ("src/app/event_dispatch.rs", 580, "DynamicToolCallCompleted", "{", "AppEvent::DynamicToolCallCompleted { backend_id, generation, request_id, response } => {");
  ("src/app/event_dispatch.rs", 588, "OpenStatuslinePicker", "(", "AppEvent::OpenStatuslinePicker(key) => {");
  ("src/app/event_dispatch.rs", 598, "CloseStatuslinePicker", "(", "AppEvent::CloseStatuslinePicker(scan) => {");
  ("src/app/event_dispatch.rs", 603, "StatuslinePicker", "{", "AppEvent::StatuslinePicker { scan, updates } => self.finish_statusline_discovery(scan, updates, app_server),");
  ("src/app/event_dispatch.rs", 604, "TaskToolsAvailable", "{", "AppEvent::TaskToolsAvailable { backend_id, thread_id } => {");
  ("src/app/event_dispatch.rs", 609, "RequestOlderScrollbackHistory", "{", "AppEvent::RequestOlderScrollbackHistory { thread_id } => {");
  ("src/app/event_dispatch.rs", 618, "UpdateWarnings", "{", "AppEvent::UpdateWarnings { transcript, dismissed, kept } => {");
  ("src/app/event_dispatch.rs", 632, "CopyWarning", "(", "AppEvent::CopyWarning(text) => {");
  ("src/app/event_dispatch.rs", 636, "OpenTranscriptExportFilePrompt", "{", "AppEvent::OpenTranscriptExportFilePrompt { alternative_to, loaded_only } => {");
  ("src/app/event_dispatch.rs", 642, "ResumeQueuedInput", "(", "AppEvent::ResumeQueuedInput(hold) => {");
  ("src/app/event_dispatch.rs", 646, "TranscriptCopyClosed", "=", "AppEvent::TranscriptCopyClosed => {");
  ("src/app/event_dispatch.rs", 649, "SelectTranscriptCopy", "{", "AppEvent::SelectTranscriptCopy { guard } => {");
  ("src/app/event_dispatch.rs", 657, "CopySelection", "{", "AppEvent::CopySelection { text, label, format, feedback } => {");
  ("src/app/event_dispatch.rs", 661, "RawOutputModeChanged", "{", "AppEvent::RawOutputModeChanged { enabled } => {");
  ("src/app/event_dispatch.rs", 664, "OpenResumePicker", "=", "AppEvent::OpenResumePicker => {");
  ("src/app/event_dispatch.rs", 667, "RetryCloudTask", "(", "AppEvent::RetryCloudTask(key) => self.retry_cloud_task(key),");
  ("src/app/event_dispatch.rs", 668, "FocusCloudTask", "(", "AppEvent::FocusCloudTask(_)");
  ("src/app/event_dispatch.rs", 669, "ResumeBackendSession", "(", "| AppEvent::ResumeBackendSession(_)");
  ("src/app/event_dispatch.rs", 670, "CycleNewConversationBackend", "", "| AppEvent::CycleNewConversationBackend");
  ("src/app/event_dispatch.rs", 671, "ChooseCloudEnvironment", "", "| AppEvent::ChooseCloudEnvironment");
  ("src/app/event_dispatch.rs", 672, "StartCloudConversation", "{", "| AppEvent::StartCloudConversation { .. } => {");
  ("src/app/event_dispatch.rs", 675, "ArchivePrimaryChecked", "(", "AppEvent::ArchivePrimaryChecked(key, removes_primary) => {");
  ("src/app/event_dispatch.rs", 685, "FinishPromptRevert", "{", "AppEvent::FinishPromptRevert { thread_id, nth_user_message } => {");
  ("src/app/event_dispatch.rs", 701, "BeginInitialHistoryReplayBuffer", "=", "AppEvent::BeginInitialHistoryReplayBuffer => {");
  ("src/app/event_dispatch.rs", 704, "BeginThreadSwitchHistoryReplayBuffer", "=", "AppEvent::BeginThreadSwitchHistoryReplayBuffer => {");
  ("src/app/event_dispatch.rs", 712, "ResetTranscriptForThreadSwitch", "=", "AppEvent::ResetTranscriptForThreadSwitch => {");
  ("src/app/event_dispatch.rs", 716, "SidePanePressAfterReplay", "{", "AppEvent::SidePanePressAfterReplay { peer, thread_id, area, mut press, draft_cursor } => {");
  ("src/app/event_dispatch.rs", 754, "ResetTranscriptForThreadSwitchPreservingScreen", "=", "AppEvent::ResetTranscriptForThreadSwitchPreservingScreen => {");
  ("src/app/event_dispatch.rs", 759, "CommitRealtimeTranscriptHistory", "=", "AppEvent::CommitRealtimeTranscriptHistory => {");
  ("src/app/event_dispatch.rs", 764, "FollowTranscript", "=", "AppEvent::FollowTranscript => {");
  ("src/app/event_dispatch.rs", 768, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(mut cell) => {");
  ("src/app/event_dispatch.rs", 772, "InsertRecoveredHistoryCell", "{", "AppEvent::InsertRecoveredHistoryCell { cell, order } => {");
  ("src/app/event_dispatch.rs", 775, "CompleteBackgroundCommand", "(", "AppEvent::CompleteBackgroundCommand(cell) => self.complete_background_command(tui, cell),");
  ("src/app/event_dispatch.rs", 776, "TurnTipReady", "{", "AppEvent::TurnTipReady { thread_id, turn_id } => {");
  ("src/app/event_dispatch.rs", 780, "EndInitialHistoryReplayBuffer", "=", "AppEvent::EndInitialHistoryReplayBuffer => {");
  ("src/app/event_dispatch.rs", 795, "ConsolidateAgentMessage", "{", "event @ (AppEvent::ConsolidateAgentMessage { .. }");
  ("src/app/event_dispatch.rs", 796, "DiscardCloudFragment", "{", "| AppEvent::DiscardCloudFragment { .. }");
  ("src/app/event_dispatch.rs", 797, "CorrectFlushedAgentMessage", "{", "| AppEvent::CorrectFlushedAgentMessage { .. }");
  ("src/app/event_dispatch.rs", 798, "ConsolidateProposedPlan", "(", "| AppEvent::ConsolidateProposedPlan(_)) => self.apply_stream_event(tui, event)?,");
  ("src/app/event_dispatch.rs", 799, "StartCommitAnimation", "=", "AppEvent::StartCommitAnimation => {");
  ("src/app/event_dispatch.rs", 809, "StopCommitAnimation", "=", "AppEvent::StopCommitAnimation => {");
  ("src/app/event_dispatch.rs", 812, "FatalExitRequest", "(", "AppEvent::FatalExitRequest(message) => {");
  ("src/app/event_dispatch.rs", 815, "ImagesPrepared", "(", "AppEvent::ImagesPrepared(id) => {");
  ("src/app/event_dispatch.rs", 818, "CodexOp", "(", "AppEvent::CodexOp(AppCommand::ListSkills { .. }) if self.active_thread_id().is_none() => {}");
  ("src/app/event_dispatch.rs", 819, "CodexOp", "(", "AppEvent::CodexOp(AppCommand::ListSkills { force_reload, .. })");
  ("src/app/event_dispatch.rs", 828, "CodexOp", "(", "AppEvent::CodexOp(AppCommand::ListSkills { cwd, force_reload: true })");
  ("src/app/event_dispatch.rs", 848, "SideReplaySkillsLoaded", "{", "AppEvent::SideReplaySkillsLoaded {");
  ("src/app/event_dispatch.rs", 855, "CodexOp", "(", "AppEvent::CodexOp(AppCommand::RealtimeConversationStop { thread_id })");
  ("src/app/event_dispatch.rs", 857, "ConfirmSafetyBufferedRetry", "{", "AppEvent::ConfirmSafetyBufferedRetry {");
  ("src/app/event_dispatch.rs", 867, "AppendMessageHistoryEntry", "{", "AppEvent::AppendMessageHistoryEntry { thread_id, text } => {");
  ("src/app/event_dispatch.rs", 870, "LookupMessageHistoryEntry", "{", "AppEvent::LookupMessageHistoryEntry {");
  ("src/app/event_dispatch.rs", 877, "LookupMessageHistoryBatch", "{", "AppEvent::LookupMessageHistoryBatch {");
  ("src/app/event_dispatch.rs", 884, "ApproveRecentAutoReviewDenial", "{", "AppEvent::ApproveRecentAutoReviewDenial { thread_id, id } => {");
  ("src/app/event_dispatch.rs", 888, "OpenOrganizationAnnouncement", "{", "AppEvent::OpenOrganizationAnnouncement { body } => {");
  ("src/app/event_dispatch.rs", 897, "DiffResult", "{", "AppEvent::DiffResult { thread_id, cwd, text } => {");
  ("src/app/event_dispatch.rs", 915, "OpenAppLink", "{", "AppEvent::OpenAppLink {");
  ("src/app/event_dispatch.rs", 938, "AccountEmailLoaded", "{", "AppEvent::AccountEmailLoaded { request_id, email, workspace, plan_type, chatgpt_identity } => {");
  ("src/app/event_dispatch.rs", 954, "SecuritySetupLoaded", "{", "AppEvent::SecuritySetupLoaded { request_id, identity, notice } => {");
  ("src/app/event_dispatch.rs", 960, "OpenUrlInBrowser", "{", "AppEvent::OpenUrlInBrowser { url } => {");
  ("src/app/event_dispatch.rs", 963, "OpenDesktopThread", "{", "AppEvent::OpenDesktopThread { thread_id } => {");
  ("src/app/event_dispatch.rs", 966, "PetSelected", "{", "AppEvent::PetSelected { pet_id } => {");
  ("src/app/event_dispatch.rs", 969, "PetPreviewRequested", "{", "AppEvent::PetPreviewRequested { pet_id } => {");
  ("src/app/event_dispatch.rs", 972, "PetPreviewLoaded", "{", "AppEvent::PetPreviewLoaded { request_id, result } => {");
  ("src/app/event_dispatch.rs", 975, "ConfiguredPetLoaded", "{", "AppEvent::ConfiguredPetLoaded {");
  ("src/app/event_dispatch.rs", 982, "RefreshConnectors", "{", "AppEvent::RefreshConnectors { force_refetch } => {");
  ("src/app/event_dispatch.rs", 985, "FetchConnectorsList", "{", "AppEvent::FetchConnectorsList {");
  ("src/app/event_dispatch.rs", 993, "FetchInstalledConnectorMentions", "{", "AppEvent::FetchInstalledConnectorMentions {");
  ("src/app/event_dispatch.rs", 1001, "PluginInstallAuthAdvance", "{", "AppEvent::PluginInstallAuthAdvance { refresh_connectors } => {");
  ("src/app/event_dispatch.rs", 1007, "PluginInstallAuthAbandon", "=", "AppEvent::PluginInstallAuthAbandon => {");
  ("src/app/event_dispatch.rs", 1010, "CheckPlugins", "{", "AppEvent::CheckPlugins { thread_id, request_id } => {");
  ("src/app/event_dispatch.rs", 1022, "PluginsChecked", "{", "AppEvent::PluginsChecked { request_id, enabled }");
  ("src/app/event_dispatch.rs", 1025, "PluginsChecked", "{", "AppEvent::PluginsChecked { request_id, enabled } => {");
  ("src/app/event_dispatch.rs", 1028, "FetchPluginsList", "{", "AppEvent::FetchPluginsList { cwd } => {");
  ("src/app/event_dispatch.rs", 1031, "FetchHooksList", "{", "AppEvent::FetchHooksList { target } => {");
  ("src/app/event_dispatch.rs", 1034, "OpenMarketplaceAddPrompt", "=", "AppEvent::OpenMarketplaceAddPrompt => {");
  ("src/app/event_dispatch.rs", 1037, "OpenMarketplaceAddLoading", "{", "AppEvent::OpenMarketplaceAddLoading { source } => {");
  ("src/app/event_dispatch.rs", 1040, "OpenMarketplaceRemoveConfirm", "{", "AppEvent::OpenMarketplaceRemoveConfirm {");
  ("src/app/event_dispatch.rs", 1049, "OpenMarketplaceRemoveLoading", "{", "AppEvent::OpenMarketplaceRemoveLoading {");
  ("src/app/event_dispatch.rs", 1055, "OpenMarketplaceUpgradeLoading", "{", "AppEvent::OpenMarketplaceUpgradeLoading { marketplace_name } => {");
  ("src/app/event_dispatch.rs", 1059, "OpenPluginDetailLoading", "{", "AppEvent::OpenPluginDetailLoading {");
  ("src/app/event_dispatch.rs", 1065, "OpenPluginInstallLoading", "{", "AppEvent::OpenPluginInstallLoading {");
  ("src/app/event_dispatch.rs", 1071, "OpenPluginUninstallLoading", "{", "AppEvent::OpenPluginUninstallLoading {");
  ("src/app/event_dispatch.rs", 1077, "PluginsLoaded", "{", "AppEvent::PluginsLoaded { generation, .. }");
  ("src/app/event_dispatch.rs", 1078, "PluginMentionsLoaded", "{", "| AppEvent::PluginMentionsLoaded { generation, .. }");
  ("src/app/event_dispatch.rs", 1079, "PluginRemoteSectionsLoaded", "{", "| AppEvent::PluginRemoteSectionsLoaded { generation, .. }");
  ("src/app/event_dispatch.rs", 1081, "PluginsLoaded", "{", "AppEvent::PluginsLoaded { cwd, result, .. } => {");
  ("src/app/event_dispatch.rs", 1084, "OpenPluginsList", "{", "AppEvent::OpenPluginsList { cwd, response } => {");
  ("src/app/event_dispatch.rs", 1087, "PluginRemoteSectionsLoaded", "{", "AppEvent::PluginRemoteSectionsLoaded {");
  ("src/app/event_dispatch.rs", 1099, "HooksLoaded", "{", "AppEvent::HooksLoaded { target, result } => {");
  ("src/app/event_dispatch.rs", 1102, "FetchMarketplaceAdd", "{", "AppEvent::FetchMarketplaceAdd { cwd, source } => {");
  ("src/app/event_dispatch.rs", 1105, "FetchMarketplaceUpgrade", "{", "AppEvent::FetchMarketplaceUpgrade {");
  ("src/app/event_dispatch.rs", 1111, "MarketplaceAddLoaded", "{", "AppEvent::MarketplaceAddLoaded {");
  ("src/app/event_dispatch.rs", 1127, "MarketplaceUpgradeLoaded", "{", "AppEvent::MarketplaceUpgradeLoaded { owner, cwd, result } => {");
  ("src/app/event_dispatch.rs", 1140, "FetchMarketplaceRemove", "{", "AppEvent::FetchMarketplaceRemove {");
  ("src/app/event_dispatch.rs", 1152, "MarketplaceRemoveLoaded", "{", "AppEvent::MarketplaceRemoveLoaded {");
  ("src/app/event_dispatch.rs", 1175, "FetchPluginDetail", "{", "AppEvent::FetchPluginDetail { cwd, params } => {");
  ("src/app/event_dispatch.rs", 1178, "PluginDetailLoaded", "{", "AppEvent::PluginDetailLoaded { cwd, result } => {");
  ("src/app/event_dispatch.rs", 1181, "FetchPluginInstall", "{", "AppEvent::FetchPluginInstall {");
  ("src/app/event_dispatch.rs", 1195, "FetchPluginUninstall", "{", "AppEvent::FetchPluginUninstall {");
  ("src/app/event_dispatch.rs", 1202, "SetPluginEnabled", "{", "AppEvent::SetPluginEnabled {");
  ("src/app/event_dispatch.rs", 1210, "PluginInstallLoaded", "{", "AppEvent::PluginInstallLoaded {");
  ("src/app/event_dispatch.rs", 1248, "ConfigToggleSaved", "(", "AppEvent::ConfigToggleSaved(saved) => self.finish_config_toggle(saved),");
  ("src/app/event_dispatch.rs", 1249, "FetchMcpInventory", "{", "AppEvent::FetchMcpInventory { detail, thread_id } => {");
  ("src/app/event_dispatch.rs", 1252, "FetchMcpServerNames", "{", "AppEvent::FetchMcpServerNames { request_id, environment_id } => {");
  ("src/app/event_dispatch.rs", 1255, "McpServerNamesLoaded", "{", "AppEvent::McpServerNamesLoaded { request_id, names } => {");
  ("src/app/event_dispatch.rs", 1258, "StartMcpLogin", "{", "AppEvent::StartMcpLogin { name, environment_id, thread_id } => {");
  ]

let count_variant variant =
  List.fold_left
    (fun acc (_, _, v, _, _) ->
      if v = variant then acc + 1 else acc)
    0 embodied_entries

let count_form form =
  List.fold_left
    (fun acc (_, _, _, head, _) ->
      if form_of_head head = form then acc + 1 else acc)
    0 embodied_entries

let distinct_files =
  List.sort_uniq String.compare
    (List.map (fun (path, _, _, _, _) -> path)
       embodied_entries)

(* Production deviations fixed this round, pinned below.
   Codex_app_state.model_version_parts against
   app/model_welcome/target.rs version() (lines 81-89):
   upstream requires the gpt- prefix, parses only the
   first hyphen segment as dot-separated u32s (any failure
   is None) and pops trailing zeros; the replica took
   every numeric hyphen segment of any model name, kept
   trailing zeros, and used int_of_string_opt, accepting
   0x.., underscores, negatives and values above u32.
   Codex_app_info_backend_cli.parse_version against
   update_versions.rs parse_version (lines 64-70):
   upstream trims (Unicode White_Space), splits on '.'
   and parses the first three components as u64, ignoring
   any further components; the replica stripped rust-/v
   prefixes, cut at the first '-' (so 1.2.3-alpha parsed)
   and rejected a fourth component.
   Codex_app_info_backend_cli.server_version_notice_kind
   against update_versions.rs (lines 47-61): upstream is
   semver-based (local/prerelease-other-line identity
   compare, Older only for a build-free non-0.0.0 server
   below the client); the replica compared the loose
   triples and reported Different for any unparsable or
   newer server.  It now delegates to the strict semver
   implementation in Codex_terminal_title_status.
   Codex_update_prompt_surface.parse_version likewise
   used int_of_string_opt, accepting 0x.. and underscores
   that Rust u64::from_str rejects.  Working spinner,
   approval overlay and bottom-pane semantics untouched.
   Negative probes pin each. *)
let version_parse_pin =
  let module S = Codex_app_state in
  let module A = Codex_app_info_backend_cli in
  let module U = Codex_update_prompt_surface in
  S.model_version_parts "gpt-6.3-astra" = Some [ 6; 3 ]
  && S.model_version_parts "gpt-6.0" = Some [ 6 ]
  && S.model_version_parts "gpt-6.0.0" = Some [ 6 ]
  && S.model_version_parts "gpt-0.0" = Some []
  && S.model_version_parts "gpt-06.10-sol" = Some [ 6; 10 ]
  && S.model_version_parts "6.3-astra" = None
  && S.model_version_parts "gpt-6.3.2.1" = Some [ 6; 3; 2; 1 ]
  && S.model_version_parts "gpt-0x6.3" = None
  && S.model_version_parts "gpt-6_0.3" = None
  && S.model_version_parts "gpt--6" = None
  && S.model_version_parts "gpt-4294967296" = None
  && S.model_version_parts "gpt-4294967295"
     = Some [ 4294967295 ]
  && S.model_version_parts "gpt-" = None
  && S.model_version_parts "gpt-6..3" = None
  && A.parse_version " 1.2.3\n" = Some (1, 2, 3)
  && A.parse_version "1.2.3.4" = Some (1, 2, 3)
  && A.parse_version "1.2.3-alpha" = None
  && A.parse_version "rust-v1.2.3" = None
  && A.parse_version "v1.2.3" = None
  && A.parse_version "0x1.2.3" = None
  && A.parse_version "1_0.2.3" = None
  && A.parse_version "+1.2.3" = Some (1, 2, 3)
  && U.parse_version "1.2.3.4" = Some (1, 2, 3)
  && U.parse_version "0x1.2.3" = None
  && U.parse_version "1_0.2.3" = None
  && A.server_version_notice_kind ~client:"0.153.0"
       ~server:"0.152.0"
     = Some A.Notice_older
  && A.server_version_notice_kind ~client:"0.153.0"
       ~server:"0.154.0"
     = None
  && A.server_version_notice_kind ~client:"0.153.0"
       ~server:"0.153.0"
     = None
  && A.server_version_notice_kind ~client:"0.153.0"
       ~server:"0.0.0"
     = None
  && A.server_version_notice_kind ~client:"0.153.0"
       ~server:"0.152.0+dev"
     = None
  && A.server_version_notice_kind ~client:"0.155.0-alpha.23"
       ~server:"0.156.0"
     = Some A.Notice_different
  && A.server_version_notice_kind ~client:"0.155.0-alpha.23"
       ~server:"0.155.0-alpha.22"
     = Some A.Notice_older
  && A.server_version_notice_kind ~client:"0.0.0"
       ~server:"0.153.0"
     = Some A.Notice_different
  && A.server_version_notice_kind ~client:"unknown"
       ~server:"0.153.0"
     = None

let app_event_account_status_event_dispatch_pin =
  List.length embodied_entries = 700
  && count_form Struct_payload = 409
  && count_form Tuple_payload = 202
  && count_form Unit_or_reference = 89
  && List.length distinct_files = 52
  && count_variant "Dot" = 54
  && (match embodied_entries with
      | (path, line, variant, head, _) :: _ ->
          path = "src/app/account_status.rs" && line = 54
          && variant = "AccountEmailLoaded" && head = "{"
      | [] -> false)
  && (match List.nth embodied_entries 699 with
      | path, line, variant, head, _ ->
          path = "src/app/event_dispatch.rs" && line = 1258
          && variant = "StartMcpLogin" && head = "{"
      | exception _ -> false)
  && List.for_all
       (fun (_, _, variant, _, _) ->
         Codex_app_event.is_variant variant)
       embodied_entries
  && version_parse_pin
