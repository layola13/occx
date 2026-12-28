(* AppEvent occurrence semantics surface: fifth and final
   embodied chunk of the app-event dispatch census opened
   in round sixty-nine (new caliber, own sequence; not
   residual of the closed inline-test, attribute or
   key-code sequences).  Census definition: every
   named-variant occurrence of AppEvent (regex
   (?<![A-Za-z0-9_])AppEvent::([A-Za-z]+)) in .rs files
   under upstream codex-rs/tui (src + tests) at 52baeae,
   ordered by path components, then line, then column.
   Denominator 3,599 occurrences in 393 files across all
   391 variants of the app_event.rs enum (inventory in
   Codex_app_event.variant_names; every variant occurs at
   least once, no occurrence names a non-variant).  This
   chunk embodies the remaining occurrences 2,801..3,599
   (src/chatwidget/tests/composer_submission.rs:942
   AppEvent::SubmitThreadOp ..
   src/worktree_browser.rs:114
   AppEvent::ManagedWorktreesLoaded; struct-payload
   445, tuple-payload 236, unit/reference 118; most
   frequent InsertHistoryCell 84,
   RefreshThreadUsage 52,
   CodexOp 31) across
   91 files, each entry carrying source, line,
   variant, payload-form head character and trimmed
   source line.  Embodied 3,599, residual 0 of 3,599:
   the AppEvent occurrence census is closed.  No
   cross-track sums; this ledger counts event-dispatch
   branch occurrences only and says nothing about
   correctness, which the differential re-scan verifies.
   ococ overlap: lib/bus.ml event semantics registered
   only, no replacement. *)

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
  ("src/chatwidget/tests/composer_submission.rs", 942, "SubmitThreadOp", "{", "AppEvent::SubmitThreadOp { .. }");
  ("src/chatwidget/tests/composer_submission.rs", 943, "UpdateModel", "(", "| AppEvent::UpdateModel(_)");
  ("src/chatwidget/tests/composer_submission.rs", 944, "ApplyModelSelection", "{", "| AppEvent::ApplyModelSelection { .. }");
  ("src/chatwidget/tests/composer_submission.rs", 945, "UpdateReasoningEffort", "(", "| AppEvent::UpdateReasoningEffort(_)");
  ("src/chatwidget/tests/composer_submission.rs", 946, "UpdatePlanModeReasoningEffort", "(", "| AppEvent::UpdatePlanModeReasoningEffort(_)");
  ("src/chatwidget/tests/composer_submission.rs", 952, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell.display_lines(/*width*/ 80)),");
  ("src/chatwidget/tests/composer_submission.rs", 1272, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = ev");
  ("src/chatwidget/tests/composer_submission.rs", 1510, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = ev");
  ("src/chatwidget/tests/composer_submission.rs", 1594, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = ev");
  ("src/chatwidget/tests/composer_submission.rs", 2329, "StartFileSearch", "(", ".any(|event| matches!(event, AppEvent::StartFileSearch(query) if query == \"src\"))");
  ("src/chatwidget/tests/composer_submission.rs", 2359, "StartFileSearch", "(", ".all(|event| !matches!(event, AppEvent::StartFileSearch(_)))");
  ("src/chatwidget/tests/composer_submission.rs", 2369, "StartFileSearch", "(", ".any(|event| matches!(event, AppEvent::StartFileSearch(query) if query == \"src\"))");
  ("src/chatwidget/tests/composer_submission.rs", 2662, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/tests/composer_submission.rs", 2695, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => {");
  ("src/chatwidget/tests/composer_submission.rs", 2701, "CodexOp", "(", "Ok(AppEvent::CodexOp(Op::Interrupt)) => break,");
  ("src/chatwidget/tests/composer_submission.rs", 3806, "AppendMessageHistoryEntry", "{", "AppEvent::AppendMessageHistoryEntry { text, .. } => Some(text),");
  ("src/chatwidget/tests/composer_submission.rs", 3856, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event");
  ("src/chatwidget/tests/composer_submission.rs", 4115, "ImagesPrepared", "(", "AppEvent::ImagesPrepared(id) => chat.on_images_prepared(id),");
  ("src/chatwidget/tests/composer_submission.rs", 4116, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/chatwidget/tests/composer_submission.rs", 4119, "CodexOp", "(", "AppEvent::CodexOp(AppCommand::UserTurn {");
  ("src/chatwidget/tests/composer_submission.rs", 4184, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell)");
  ("src/chatwidget/tests/composer_submission.rs", 4185, "InsertRecoveredHistoryCell", "{", "| AppEvent::InsertRecoveredHistoryCell { cell, .. } = event");
  ("src/chatwidget/tests/composer_submission.rs", 4257, "ImagesPrepared", "(", "if let AppEvent::ImagesPrepared(id) = event {");
  ("src/chatwidget/tests/composer_submission.rs", 4322, "ImagesPrepared", "(", "if let AppEvent::ImagesPrepared(id) = event {");
  ("src/chatwidget/tests/composer_submission.rs", 4391, "ImagesPrepared", "(", "if let AppEvent::ImagesPrepared(id) = rx.recv().await.unwrap() {");
  ("src/chatwidget/tests/computer_activity_tests.rs", 116, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 31, "CopySelection", "{", "AppEvent::CopySelection { text, format, .. } => Some((text.to_string(), format)),");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 52, "CopySelection", "{", "AppEvent::CopySelection { text, format, .. } => Some((text.to_string(), format)),");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 80, "CopySelection", "{", "AppEvent::CopySelection {");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 99, "ExportTranscript", "{", "AppEvent::ExportTranscript { .. } | AppEvent::OpenTranscriptExportFilePrompt { .. }");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 99, "OpenTranscriptExportFilePrompt", "{", "AppEvent::ExportTranscript { .. } | AppEvent::OpenTranscriptExportFilePrompt { .. }");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 108, "OpenTranscriptExportFilePrompt", "{", "AppEvent::OpenTranscriptExportFilePrompt {");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 120, "ExportTranscript", "{", ".all(|event| !matches!(event, AppEvent::ExportTranscript { .. }))");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 133, "ExportTranscript", "{", "AppEvent::ExportTranscript {");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 152, "ExportTranscript", "{", "AppEvent::ExportTranscript { .. } | AppEvent::OpenTranscriptExportFilePrompt { .. }");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 152, "OpenTranscriptExportFilePrompt", "{", "AppEvent::ExportTranscript { .. } | AppEvent::OpenTranscriptExportFilePrompt { .. }");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 160, "OpenTranscriptExportFilePrompt", "{", "AppEvent::OpenTranscriptExportFilePrompt {");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 180, "ExportTranscript", "{", "AppEvent::ExportTranscript {");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 202, "SelectTranscriptCopy", "{", ".any(|event| matches!(event, AppEvent::SelectTranscriptCopy { .. }))");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 223, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => cell.copy_source().map(str::to_owned),");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 224, "ConsolidateAgentMessage", "{", "AppEvent::ConsolidateAgentMessage { copy_source, .. } => copy_source,");
  ("src/chatwidget/tests/dynamic_activity_tests.rs", 55, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/chatwidget/tests/dynamic_activity_tests.rs", 95, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/chatwidget/tests/dynamic_activity_tests.rs", 144, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell)");
  ("src/chatwidget/tests/exec_flow.rs", 372, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/chatwidget/tests/exec_flow.rs", 466, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell.transcript_lines(/*width*/ 80)),");
  ("src/chatwidget/tests/exec_flow.rs", 862, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => app.insert_history_cell(&mut tui, cell),");
  ("src/chatwidget/tests/exec_flow.rs", 863, "CompleteBackgroundCommand", "(", "AppEvent::CompleteBackgroundCommand(cell) => {");
  ("src/chatwidget/tests/exec_flow.rs", 1058, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/chatwidget/tests/exec_flow.rs", 1368, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/exec_flow.rs", 1371, "AppendMessageHistoryEntry", "{", "Ok(AppEvent::AppendMessageHistoryEntry { text, .. }) if text == \"!echo hi\"");
  ("src/chatwidget/tests/exec_flow.rs", 1694, "CompleteBackgroundCommand", "(", ".any(|event| matches!(event, AppEvent::CompleteBackgroundCommand(_)))");
  ("src/chatwidget/tests/exec_flow.rs", 1932, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp {");
  ("src/chatwidget/tests/exec_flow.rs", 1977, "SubmitThreadOp", "{", "if let AppEvent::SubmitThreadOp { op, .. } = app_ev {");
  ("src/chatwidget/tests/gateway_organization_notice_tests.rs", 33, "OpenOrganizationAnnouncement", "{", "matches!(events.try_recv(), Ok(AppEvent::OpenOrganizationAnnouncement { body }) if body == notice.body)");
  ("src/chatwidget/tests/goal_menu.rs", 98, "SetThreadGoalDraft", "{", "Ok(AppEvent::SetThreadGoalDraft {");
  ("src/chatwidget/tests/goal_menu.rs", 140, "SetThreadGoalDraft", "{", "Ok(AppEvent::SetThreadGoalDraft {");
  ("src/chatwidget/tests/goal_menu.rs", 178, "SetThreadGoalDraft", "{", "Ok(AppEvent::SetThreadGoalDraft {");
  ("src/chatwidget/tests/goal_menu.rs", 203, "SetThreadGoalStatus", "{", "Ok(AppEvent::SetThreadGoalStatus {");
  ("src/chatwidget/tests/goal_validation.rs", 41, "SetThreadGoalDraft", "{", "if let AppEvent::SetThreadGoalDraft {");
  ("src/chatwidget/tests/goal_validation.rs", 61, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/goal_validation.rs", 64, "SetThreadGoalDraft", "{", "let AppEvent::SetThreadGoalDraft {");
  ("src/chatwidget/tests/goal_validation.rs", 86, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/goal_validation.rs", 89, "SetThreadGoalDraft", "{", "let AppEvent::SetThreadGoalDraft {");
  ("src/chatwidget/tests/guardian.rs", 140, "SubmitThreadOp", "{", "let Ok(AppEvent::SubmitThreadOp {");
  ("src/chatwidget/tests/guardian.rs", 226, "SubmitThreadOp", "{", "Ok(AppEvent::SubmitThreadOp {");
  ("src/chatwidget/tests/guardian.rs", 233, "InsertHistoryCell", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::InsertHistoryCell(_)));");
  ("src/chatwidget/tests/guardian.rs", 236, "InsertHistoryCell", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::InsertHistoryCell(_)));");
  ("src/chatwidget/tests/guardian.rs", 251, "InsertHistoryCell", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::InsertHistoryCell(_)));");
  ("src/chatwidget/tests/helpers.rs", 484, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = ev {");
  ("src/chatwidget/tests/history_projection.rs", 251, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell)");
  ("src/chatwidget/tests/history_projection.rs", 501, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/chatwidget/tests/history_replay.rs", 289, "LookupMessageHistoryEntry", "{", "let AppEvent::LookupMessageHistoryEntry { offset, .. } =");
  ("src/chatwidget/tests/history_replay.rs", 674, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = ev");
  ("src/chatwidget/tests/history_replay.rs", 753, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = ev");
  ("src/chatwidget/tests/history_replay.rs", 1033, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = ev");
  ("src/chatwidget/tests/history_replay.rs", 1096, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = ev");
  ("src/chatwidget/tests/history_replay.rs", 1123, "InsertHistoryCell", "(", "Some(AppEvent::InsertHistoryCell(cell)) => break cell,");
  ("src/chatwidget/tests/history_replay.rs", 1156, "InsertHistoryCell", "(", "Some(AppEvent::InsertHistoryCell(cell)) => break cell,");
  ("src/chatwidget/tests/history_replay.rs", 1242, "InsertHistoryCell", "(", "Some(AppEvent::InsertHistoryCell(cell)) => break cell,");
  ("src/chatwidget/tests/history_replay.rs", 1277, "InsertHistoryCell", "(", "Some(AppEvent::InsertHistoryCell(cell)) => break cell,");
  ("src/chatwidget/tests/history_replay.rs", 1317, "InsertHistoryCell", "(", "Some(AppEvent::InsertHistoryCell(cell)) => break cell,");
  ("src/chatwidget/tests/history_replay.rs", 1466, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => {");
  ("src/chatwidget/tests/history_replay.rs", 1519, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => {");
  ("src/chatwidget/tests/history_replay.rs", 1756, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => {");
  ("src/chatwidget/tests/history_replay.rs", 1837, "InsertHistoryCell", "(", "Ok(AppEvent::InsertHistoryCell(cell)) => {");
  ("src/chatwidget/tests/history_replay.rs", 1991, "Exit", "(", ".all(|event| !matches!(event, AppEvent::Exit(_)))");
  ("src/chatwidget/tests/list_spacing_tests.rs", 80, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => live.extend(cell.display_lines(width)),");
  ("src/chatwidget/tests/list_spacing_tests.rs", 81, "ConsolidateAgentMessage", "{", "AppEvent::ConsolidateAgentMessage {");
  ("src/chatwidget/tests/list_spacing_tests.rs", 97, "ConsolidateProposedPlan", "(", "AppEvent::ConsolidateProposedPlan(plan) => {");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 88, "OpenUrlInBrowser", "{", "AppEvent::OpenUrlInBrowser { url } => Some(url.as_str()),");
  ("src/chatwidget/tests/luna_reserve_usage_tests.rs", 96, "CodexOp", "(", ".any(|event| matches!(event, AppEvent::CodexOp(AppCommand::UserTurn { .. })))");
  ("src/chatwidget/tests/mcp_startup.rs", 202, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/tests/mcp_startup.rs", 369, "OpenResumePicker", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenResumePicker));");
  ("src/chatwidget/tests/mcp_startup.rs", 401, "CodexOp", "(", ".any(|event| matches!(event, AppEvent::CodexOp(Op::Compact)))");
  ("src/chatwidget/tests/mcp_startup.rs", 430, "CodexOp", "(", ".any(|event| { matches!(event, AppEvent::CodexOp(Op::Review { .. })) })");
  ("src/chatwidget/tests/mcp_startup.rs", 448, "ForkCurrentSession", "{", ".any(|event| matches!(event, AppEvent::ForkCurrentSession { name: None }))");
  ("src/chatwidget/tests/mcp_startup.rs", 501, "InsertHistoryCell", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::InsertHistoryCell(_)));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 151, "NewSession", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::NewSession { name: None }));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 157, "NewSession", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::NewSession { name: None }));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 163, "OpenResumePicker", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenResumePicker));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 169, "OpenAgentsOverview", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenAgentsOverview));");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 249, "ReviewMisalignment", "(", "AppEvent::ReviewMisalignment(review) => Some(review),");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 271, "ContinueMisalignment", "(", "matches!(rx.try_recv(), Ok(AppEvent::ContinueMisalignment(current)) if Arc::ptr_eq(&current, &review))");
  ("src/chatwidget/tests/misalignment_policy_tests.rs", 307, "ContinueMisalignment", "(", ".any(|event| matches!(event, AppEvent::ContinueMisalignment(_)))");
  ("src/chatwidget/tests/model_display_name_tests.rs", 53, "OpenAllModelsPopup", "", "assert_matches!(events.try_recv(), Ok(AppEvent::OpenAllModelsPopup));");
  ("src/chatwidget/tests/model_display_name_tests.rs", 61, "OpenReasoningPopup", "{", "assert_matches!(events.try_recv(), Ok(AppEvent::OpenReasoningPopup { model }) => model);");
  ("src/chatwidget/tests/model_display_name_tests.rs", 69, "ApplyModelSelection", "{", "let persisted = assert_matches!(events.try_recv(), Ok(AppEvent::ApplyModelSelection { model, effort }) => (model, effort));");
  ("src/chatwidget/tests/model_picker_tests.rs", 74, "OpenReasoningPopup", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenReasoningPopup { .. }));");
  ("src/chatwidget/tests/model_picker_tests.rs", 129, "OpenReasoningPopup", "{", "let AppEvent::OpenReasoningPopup { model } = events.try_recv().unwrap() else {");
  ("src/chatwidget/tests/model_picker_tests.rs", 133, "SelectSessionModel", "{", "assert_matches!(events.try_recv(), Ok(AppEvent::SelectSessionModel { .. }));");
  ("src/chatwidget/tests/model_picker_tests.rs", 193, "SyncModelCatalog", "", ".any(|event| matches!(event, AppEvent::SyncModelCatalog))");
  ("src/chatwidget/tests/model_picker_tests.rs", 292, "FetchModels", "{", "AppEvent::FetchModels { request_id } if request_id != stale => Some(request_id),");
  ("src/chatwidget/tests/model_picker_tests.rs", 302, "UpdateReasoningEffort", "(", "AppEvent::UpdateReasoningEffort(Some(ReasoningEffortConfig::High))");
  ("src/chatwidget/tests/permission_picker_tests.rs", 79, "OpenPermissionsPopup", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenPermissionsPopup));");
  ("src/chatwidget/tests/permission_picker_tests.rs", 89, "OpenPermissionsPopup", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenPermissionsPopup));");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 40, "ApplyPermissionShortcut", "{", ".any(|event| matches!(event, AppEvent::ApplyPermissionShortcut { .. })),");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 48, "ApplyPermissionShortcut", "{", "AppEvent::ApplyPermissionShortcut { selection, .. }");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 100, "ApplyPermissionShortcut", "{", "let AppEvent::ApplyPermissionShortcut {");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 138, "ApplyPermissionShortcut", "{", "Ok(AppEvent::ApplyPermissionShortcut {");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 152, "ApplyPermissionShortcut", "{", "Ok(AppEvent::ApplyPermissionShortcut {");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 188, "InsertHistoryCell", "(", "let AppEvent::InsertHistoryCell(cell) = rx.try_recv().expect(\"unavailable-mode notice\")");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 207, "FetchPermissionProfiles", "{", "let request_id = assert_matches!(events.try_recv(), Ok(AppEvent::FetchPermissionProfiles { request_id, .. }) => request_id);");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 229, "ApplyPermissionShortcut", "{", "Ok(AppEvent::ApplyPermissionShortcut { .. })");
  ("src/chatwidget/tests/permission_shortcuts_tests.rs", 237, "FetchPermissionProfiles", "{", "Ok(AppEvent::FetchPermissionProfiles { .. })");
  ("src/chatwidget/tests/permissions.rs", 33, "CodexOp", "(", "assert!(matches!(events.try_recv(), Ok(AppEvent::CodexOp(_))));");
  ("src/chatwidget/tests/permissions.rs", 36, "UpdateAskForApprovalPolicy", "(", "Ok(AppEvent::UpdateAskForApprovalPolicy(_))");
  ("src/chatwidget/tests/permissions.rs", 163, "SelectPermissionProfile", "(", "AppEvent::SelectPermissionProfile(PermissionProfileSelection { profile_id, .. })");
  ("src/chatwidget/tests/permissions.rs", 175, "FetchPermissionProfiles", "{", "Ok(AppEvent::FetchPermissionProfiles { request_id, .. }) => request_id");
  ("src/chatwidget/tests/permissions.rs", 192, "SelectPermissionProfile", "(", "Ok(AppEvent::SelectPermissionProfile(PermissionProfileSelection { profile_id, .. }))");
  ("src/chatwidget/tests/permissions.rs", 195, "SettingsSelectionClosed", "", "assert_matches!(events.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/permissions.rs", 208, "FetchPermissionProfiles", "{", "Ok(AppEvent::FetchPermissionProfiles { request_id, .. }) => request_id");
  ("src/chatwidget/tests/permissions.rs", 211, "SettingsSelectionClosed", "", "assert_matches!(events.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/permissions.rs", 222, "SettingsSelectionClosed", "", "assert_matches!(events.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/permissions.rs", 247, "OpenFullAccessConfirmation", "{", "Ok(AppEvent::OpenFullAccessConfirmation {");
  ("src/chatwidget/tests/permissions.rs", 256, "SettingsSelectionClosed", "", "assert_matches!(events.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/permissions.rs", 262, "OpenPermissionsPopup", "", "assert_matches!(events.try_recv(), Ok(AppEvent::OpenPermissionsPopup));");
  ("src/chatwidget/tests/permissions.rs", 264, "SettingsSelectionClosed", "", "assert_matches!(events.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/permissions.rs", 268, "SettingsSelectionClosed", "", "assert_matches!(events.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/permissions.rs", 296, "InsertHistoryCell", "(", "let cell = assert_matches!(events.try_recv(), Ok(AppEvent::InsertHistoryCell(cell)) => cell);");
  ("src/chatwidget/tests/permissions.rs", 301, "SettingsSelectionClosed", "", "assert_matches!(events.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/permissions.rs", 316, "InsertHistoryCell", "(", "let cell = assert_matches!(events.try_recv(), Ok(AppEvent::InsertHistoryCell(cell)) => cell);");
  ("src/chatwidget/tests/permissions.rs", 321, "SettingsSelectionClosed", "", "assert_matches!(events.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/permissions.rs", 334, "FetchPermissionProfiles", "{", "Ok(AppEvent::FetchPermissionProfiles { request_id, .. }) => request_id");
  ("src/chatwidget/tests/permissions.rs", 339, "SettingsSelectionClosed", "", "assert_matches!(events.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/permissions.rs", 352, "FetchPermissionProfiles", "{", "Ok(AppEvent::FetchPermissionProfiles { request_id, .. }) => request_id");
  ("src/chatwidget/tests/permissions.rs", 363, "ResolvePermissionProfile", "{", "Ok(AppEvent::ResolvePermissionProfile { profile_id }) if profile_id == \"server-only\"");
  ("src/chatwidget/tests/permissions.rs", 396, "SettingsSelectionClosed", "", ".any(|event| matches!(event, AppEvent::SettingsSelectionClosed)),");
  ("src/chatwidget/tests/permissions.rs", 418, "SettingsSelectionClosed", "", ".any(|event| matches!(event, AppEvent::SettingsSelectionClosed)),");
  ("src/chatwidget/tests/permissions.rs", 444, "OpenPermissionsPopup", "", "assert!(matches!(rx.try_recv(), Ok(AppEvent::OpenPermissionsPopup)));");
  ("src/chatwidget/tests/permissions.rs", 644, "SelectPermissionProfile", "(", "AppEvent::SelectPermissionProfile(PermissionProfileSelection {");
  ("src/chatwidget/tests/permissions.rs", 678, "SelectPermissionProfile", "(", "AppEvent::SelectPermissionProfile(PermissionProfileSelection {");
  ("src/chatwidget/tests/permissions.rs", 721, "SelectPermissionProfile", "(", "AppEvent::SelectPermissionProfile(PermissionProfileSelection {");
  ("src/chatwidget/tests/permissions.rs", 748, "SelectPermissionProfile", "(", "Ok(AppEvent::SelectPermissionProfile(PermissionProfileSelection {");
  ("src/chatwidget/tests/permissions.rs", 781, "SelectPermissionProfile", "(", "Ok(AppEvent::SelectPermissionProfile(PermissionProfileSelection {");
  ("src/chatwidget/tests/permissions.rs", 807, "SelectPermissionProfile", "(", ".all(|event| !matches!(event, AppEvent::SelectPermissionProfile(_)))");
  ("src/chatwidget/tests/permissions.rs", 812, "SettingsSelectionClosed", "", ".any(|event| matches!(event, AppEvent::SettingsSelectionClosed))");
  ("src/chatwidget/tests/permissions.rs", 830, "SettingsSelectionClosed", "", ".any(|event| matches!(event, AppEvent::SettingsSelectionClosed))");
  ("src/chatwidget/tests/permissions.rs", 849, "OpenFullAccessConfirmation", "{", "AppEvent::OpenFullAccessConfirmation {");
  ("src/chatwidget/tests/permissions.rs", 1057, "BeginWindowsSandboxElevatedSetup", "{", "AppEvent::BeginWindowsSandboxElevatedSetup { preset, .. } => Some(preset),");
  ("src/chatwidget/tests/permissions.rs", 1165, "OpenWindowsSandboxEnablePrompt", "{", "Ok(AppEvent::OpenWindowsSandboxEnablePrompt { .. })");
  ("src/chatwidget/tests/permissions.rs", 1189, "BeginWindowsSandboxLegacySetup", "{", "Ok(AppEvent::BeginWindowsSandboxLegacySetup { .. })");
  ("src/chatwidget/tests/permissions.rs", 1199, "BeginWindowsSandboxLegacySetup", "{", "Ok(AppEvent::BeginWindowsSandboxLegacySetup { .. })");
  ("src/chatwidget/tests/permissions.rs", 1472, "CodexOp", "(", "AppEvent::CodexOp(Op::OverrideTurnContext {");
  ("src/chatwidget/tests/permissions.rs", 1482, "CodexOp", "(", "AppEvent::CodexOp(Op::OverrideTurnContext {");
  ("src/chatwidget/tests/permissions.rs", 1533, "OpenFullAccessConfirmation", "{", "AppEvent::OpenFullAccessConfirmation {");
  ("src/chatwidget/tests/permissions.rs", 1648, "InsertHistoryCell", "(", "let cell = assert_matches!(rx.try_recv(), Ok(AppEvent::InsertHistoryCell(cell)) => cell);");
  ("src/chatwidget/tests/permissions.rs", 1819, "UpdateApprovalsReviewer", "(", "AppEvent::UpdateApprovalsReviewer(ApprovalsReviewer::User)");
  ("src/chatwidget/tests/permissions.rs", 1826, "UpdateFeatureFlags", "{", ".any(|event| matches!(event, AppEvent::UpdateFeatureFlags { .. })),");
  ("src/chatwidget/tests/permissions.rs", 1871, "CodexOp", "(", "AppEvent::CodexOp(op @ Op::OverrideTurnContext { .. }) => Some(op),");
  ("src/chatwidget/tests/permissions.rs", 1896, "UpdateActivePermissionProfile", "(", "AppEvent::UpdateActivePermissionProfile(active_permission_profile) => {");
  ("src/chatwidget/tests/permissions.rs", 1927, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/chatwidget/tests/permissions.rs", 1930, "OpenFullAccessConfirmation", "{", "AppEvent::OpenFullAccessConfirmation {");
  ("src/chatwidget/tests/permissions.rs", 1993, "BeginWindowsSandboxLegacySetup", "{", "Ok(AppEvent::BeginWindowsSandboxLegacySetup { .. })");
  ("src/chatwidget/tests/plan_mode.rs", 117, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/plan_mode.rs", 119, "SubmitUserMessageWithMode", "{", "let AppEvent::SubmitUserMessageWithMode {");
  ("src/chatwidget/tests/plan_mode.rs", 145, "ImplementPlanInFreshSession", "{", "let AppEvent::ImplementPlanInFreshSession { plan } = event else {");
  ("src/chatwidget/tests/plan_mode.rs", 260, "OpenPlanReasoningScopePrompt", "{", "AppEvent::OpenPlanReasoningScopePrompt {");
  ("src/chatwidget/tests/plan_mode.rs", 288, "ApplyModelSelection", "{", "AppEvent::ApplyModelSelection { model, effort: Some(_) }");
  ("src/chatwidget/tests/plan_mode.rs", 319, "OpenPlanReasoningScopePrompt", "{", "AppEvent::OpenPlanReasoningScopePrompt {");
  ("src/chatwidget/tests/plan_mode.rs", 343, "UpdatePlanModeReasoningEffort", "(", "AppEvent::UpdatePlanModeReasoningEffort(Some(ReasoningEffortConfig::High))");
  ("src/chatwidget/tests/plan_mode.rs", 350, "OpenPlanReasoningScopePrompt", "{", ".all(|event| !matches!(event, AppEvent::OpenPlanReasoningScopePrompt { .. })),");
  ("src/chatwidget/tests/plan_mode.rs", 356, "PersistPlanModeReasoningEffort", "(", ".all(|event| !matches!(event, AppEvent::PersistPlanModeReasoningEffort(_))),");
  ("src/chatwidget/tests/plan_mode.rs", 362, "PersistModelSelection", "{", ".all(|event| !matches!(event, AppEvent::PersistModelSelection { .. })),");
  ("src/chatwidget/tests/plan_mode.rs", 368, "UpdateReasoningEffort", "(", ".all(|event| !matches!(event, AppEvent::UpdateReasoningEffort(_))),");
  ("src/chatwidget/tests/plan_mode.rs", 396, "ApplyAdvancedReasoning", "{", "AppEvent::ApplyAdvancedReasoning {");
  ("src/chatwidget/tests/plan_mode.rs", 403, "OpenPlanReasoningScopePrompt", "{", "AppEvent::OpenPlanReasoningScopePrompt { .. }");
  ("src/chatwidget/tests/plan_mode.rs", 404, "PersistPlanModeReasoningEffort", "(", "| AppEvent::PersistPlanModeReasoningEffort(_)");
  ("src/chatwidget/tests/plan_mode.rs", 405, "PersistModelSelection", "{", "| AppEvent::PersistModelSelection { .. }");
  ("src/chatwidget/tests/plan_mode.rs", 410, "OpenPlanReasoningScopePrompt", "{", "AppEvent::OpenPlanReasoningScopePrompt {");
  ("src/chatwidget/tests/plan_mode.rs", 461, "ApplyModelSelection", "{", "AppEvent::ApplyModelSelection { model, effort: Some(_) }");
  ("src/chatwidget/tests/plan_mode.rs", 480, "UpdatePlanModeReasoningEffort", "(", "AppEvent::UpdatePlanModeReasoningEffort(Some(ReasoningEffortConfig::High))");
  ("src/chatwidget/tests/plan_mode.rs", 487, "PersistPlanModeReasoningEffort", "(", "AppEvent::PersistPlanModeReasoningEffort(Some(ReasoningEffortConfig::High))");
  ("src/chatwidget/tests/plan_mode.rs", 494, "PersistModelSelection", "{", "AppEvent::PersistModelSelection { model, effort: Some(ReasoningEffortConfig::High) }");
  ("src/chatwidget/tests/plan_mode.rs", 677, "PersistPlanModeReasoningEffort", "(", "AppEvent::PersistPlanModeReasoningEffort(Some(ReasoningEffortConfig::High))");
  ("src/chatwidget/tests/plan_mode.rs", 682, "UpdatePlanModeReasoningEffort", "(", "AppEvent::UpdatePlanModeReasoningEffort(Some(ReasoningEffortConfig::High))");
  ("src/chatwidget/tests/plan_mode.rs", 689, "UpdateReasoningEffort", "(", ".all(|event| !matches!(event, AppEvent::UpdateReasoningEffort(_))),");
  ("src/chatwidget/tests/plan_mode.rs", 1406, "AppendMessageHistoryEntry", "{", "matches!(event, AppEvent::AppendMessageHistoryEntry { text, .. } if text == saved)");
  ("src/chatwidget/tests/plan_mode.rs", 1520, "InsertHistoryCell", "(", "matches!(event, AppEvent::InsertHistoryCell(_)),");
  ("src/chatwidget/tests/plan_mode.rs", 1600, "ImagesPrepared", "(", "if let AppEvent::ImagesPrepared(id) = rx.recv().await.unwrap() {");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 128, "OpenCloudPluginDetail", "{", "if let AppEvent::OpenCloudPluginDetail {");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 160, "OpenCloudPluginsList", "{", "std::iter::from_fn(|| rx.try_recv().ok()).any(|event| matches!(event, AppEvent::OpenCloudPluginsList { thread_id: origin } if origin == thread_id))");
  ("src/chatwidget/tests/plugin_catalog_tests.rs", 441, "AppendMessageHistoryEntry", "{", "AppEvent::AppendMessageHistoryEntry { text, .. } => Some(text),");
  ("src/chatwidget/tests/popups_and_settings.rs", 71, "CheckPlugins", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::CheckPlugins { request_id, .. }) => request_id);");
  ("src/chatwidget/tests/popups_and_settings.rs", 85, "InsertHistoryCell", "(", "let cell = assert_matches!(rx.try_recv(), Ok(AppEvent::InsertHistoryCell(cell)) => cell);");
  ("src/chatwidget/tests/popups_and_settings.rs", 92, "CheckPlugins", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::CheckPlugins { request_id, .. }) => request_id);");
  ("src/chatwidget/tests/popups_and_settings.rs", 95, "InsertHistoryCell", "(", "let cell = assert_matches!(rx.try_recv(), Ok(AppEvent::InsertHistoryCell(cell)) => cell);");
  ("src/chatwidget/tests/popups_and_settings.rs", 100, "SettingsSelectionClosed", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/popups_and_settings.rs", 104, "CheckPlugins", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::CheckPlugins { request_id, .. }) => request_id);");
  ("src/chatwidget/tests/popups_and_settings.rs", 108, "SettingsSelectionClosed", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/popups_and_settings.rs", 344, "OpenMarketplaceAddPrompt", "", "Ok(AppEvent::OpenMarketplaceAddPrompt) => {}");
  ("src/chatwidget/tests/popups_and_settings.rs", 359, "OpenMarketplaceAddLoading", "{", "Ok(AppEvent::OpenMarketplaceAddLoading { source }) => {");
  ("src/chatwidget/tests/popups_and_settings.rs", 365, "FetchMarketplaceAdd", "{", "Ok(AppEvent::FetchMarketplaceAdd {");
  ("src/chatwidget/tests/popups_and_settings.rs", 423, "OpenMarketplaceUpgradeLoading", "{", "Ok(AppEvent::OpenMarketplaceUpgradeLoading { marketplace_name }) => {");
  ("src/chatwidget/tests/popups_and_settings.rs", 429, "FetchMarketplaceUpgrade", "{", "Ok(AppEvent::FetchMarketplaceUpgrade {");
  ("src/chatwidget/tests/popups_and_settings.rs", 597, "OpenMarketplaceRemoveLoading", "{", "Ok(AppEvent::OpenMarketplaceRemoveLoading {");
  ("src/chatwidget/tests/popups_and_settings.rs", 604, "FetchMarketplaceRemove", "{", "Ok(AppEvent::FetchMarketplaceRemove {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1011, "OpenPluginInstallLoading", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenPluginInstallLoading { .. }));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1012, "FetchPluginInstall", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::FetchPluginInstall { .. }));");
  ("src/chatwidget/tests/popups_and_settings.rs", 1166, "OpenPluginDetailLoading", "{", "Ok(AppEvent::OpenPluginDetailLoading {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1174, "FetchPluginDetail", "{", "Ok(AppEvent::FetchPluginDetail { cwd: _, params }) => {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1244, "OpenPluginInstallLoading", "{", "Ok(AppEvent::OpenPluginInstallLoading {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1252, "FetchPluginInstall", "{", "Ok(AppEvent::FetchPluginInstall {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1306, "OpenPluginUninstallLoading", "{", "Ok(AppEvent::OpenPluginUninstallLoading {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1314, "FetchPluginUninstall", "{", "Ok(AppEvent::FetchPluginUninstall {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1732, "OpenPluginDetailLoading", "{", "Ok(AppEvent::OpenPluginDetailLoading {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1740, "FetchPluginDetail", "{", "Ok(AppEvent::FetchPluginDetail { params, .. }) => {");
  ("src/chatwidget/tests/popups_and_settings.rs", 1793, "OpenPluginDetailLoading", "{", "Ok(AppEvent::OpenPluginDetailLoading { .. })");
  ("src/chatwidget/tests/popups_and_settings.rs", 1796, "FetchPluginDetail", "{", "Ok(AppEvent::FetchPluginDetail { params, .. }) => {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2021, "SetPluginEnabled", "{", "Ok(AppEvent::SetPluginEnabled {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2037, "SetPluginEnabled", "{", "Ok(AppEvent::SetPluginEnabled {");
  ("src/chatwidget/tests/popups_and_settings.rs", 2543, "FetchConnectorsList", "{", "Ok(AppEvent::FetchConnectorsList { force_refetch, .. }) if force_refetch");
  ("src/chatwidget/tests/popups_and_settings.rs", 2547, "FetchInstalledConnectorMentions", "{", "Ok(AppEvent::FetchInstalledConnectorMentions { force_refresh, .. }) if force_refresh");
  ("src/chatwidget/tests/popups_and_settings.rs", 2768, "FetchInstalledConnectorMentions", "{", "Ok(AppEvent::FetchInstalledConnectorMentions { force_refresh, .. })");
  ("src/chatwidget/tests/popups_and_settings.rs", 3195, "FetchConnectorsList", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::FetchConnectorsList { .. }));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3198, "FetchInstalledConnectorMentions", "{", "Ok(AppEvent::FetchInstalledConnectorMentions { .. })");
  ("src/chatwidget/tests/popups_and_settings.rs", 3215, "RefreshConnectors", "{", "Ok(AppEvent::RefreshConnectors {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3551, "InsertHistoryCell", "(", "let cell = assert_matches!(rx.try_recv(), Ok(AppEvent::InsertHistoryCell(cell)) => cell);");
  ("src/chatwidget/tests/popups_and_settings.rs", 3559, "FetchExperimentalFeatures", "{", "let AppEvent::FetchExperimentalFeatures { response_tx, .. } = rx.try_recv().unwrap() else {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3577, "FetchExperimentalFeatures", "{", "let AppEvent::FetchExperimentalFeatures { response_tx, .. } = rx.try_recv().unwrap() else {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3614, "EnableFeatureForNewThreads", "(", "Ok(AppEvent::EnableFeatureForNewThreads(Feature::Collab))");
  ("src/chatwidget/tests/popups_and_settings.rs", 3625, "EnableFeatureForNewThreads", "(", "Ok(AppEvent::EnableFeatureForNewThreads(Feature::MemoryTool))");
  ("src/chatwidget/tests/popups_and_settings.rs", 3679, "UpdateMemorySettings", "{", "Ok(AppEvent::UpdateMemorySettings {");
  ("src/chatwidget/tests/popups_and_settings.rs", 3699, "ResetMemories", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::ResetMemories));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3778, "FetchModels", "{", ".any(|event| matches!(event, AppEvent::FetchModels { .. }))");
  ("src/chatwidget/tests/popups_and_settings.rs", 3816, "FetchModels", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::FetchModels { .. }));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3821, "OpenAllModelsPopup", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenAllModelsPopup));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3873, "OpenReasoningPopup", "{", "let selected = assert_matches!(rx.try_recv(), Ok(AppEvent::OpenReasoningPopup { model }) => model.model);");
  ("src/chatwidget/tests/popups_and_settings.rs", 3918, "FetchModels", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::FetchModels { .. }));");
  ("src/chatwidget/tests/popups_and_settings.rs", 3928, "OpenReasoningPopup", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenReasoningPopup { model }) => model);");
  ("src/chatwidget/tests/popups_and_settings.rs", 3999, "InsertHistoryCell", "(", "let cell = assert_matches!(rx.try_recv(), Ok(AppEvent::InsertHistoryCell(cell)) => cell);");
  ("src/chatwidget/tests/popups_and_settings.rs", 4077, "UpdateModel", "(", "if let AppEvent::UpdateModel(model) = event {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4171, "ApplyModelSelection", "{", "AppEvent::ApplyModelSelection { model, effort } => Some((model, effort)),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4207, "OpenAdvancedReasoningPopup", "{", "AppEvent::OpenAdvancedReasoningPopup { model } => Some(model),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4217, "ApplyAdvancedReasoning", "{", "AppEvent::ApplyAdvancedReasoning {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4223, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4269, "ApplyModelSelection", "{", "AppEvent::ApplyModelSelection {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4277, "ApplyAdvancedReasoning", "{", ".all(|event| !matches!(event, AppEvent::ApplyAdvancedReasoning { .. }))");
  ("src/chatwidget/tests/popups_and_settings.rs", 4296, "UpdateModel", "(", ".all(|event| !matches!(event, AppEvent::UpdateModel(_))),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4302, "UpdateReasoningEffort", "(", "AppEvent::UpdateReasoningEffort(Some(effort)) if effort == &expected_effort");
  ("src/chatwidget/tests/popups_and_settings.rs", 4309, "PersistModelSelection", "{", ".all(|event| !matches!(event, AppEvent::PersistModelSelection { .. })),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4355, "Exit", "(", ".all(|event| !matches!(event, AppEvent::Exit(_))),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4373, "UpdateReasoningEffort", "(", ".all(|event| !matches!(event, AppEvent::UpdateReasoningEffort(_))),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4379, "PersistModelSelection", "{", ".all(|event| !matches!(event, AppEvent::PersistModelSelection { .. })),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4425, "UpdateReasoningEffort", "(", "AppEvent::UpdateReasoningEffort(Some(ReasoningEffortConfig::Max))");
  ("src/chatwidget/tests/popups_and_settings.rs", 4428, "UpdatePlanModeReasoningEffort", "(", "AppEvent::UpdatePlanModeReasoningEffort(Some(");
  ("src/chatwidget/tests/popups_and_settings.rs", 4436, "UpdateReasoningEffort", "(", "AppEvent::UpdateReasoningEffort(effort) => chat.set_reasoning_effort(effort),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4437, "UpdatePlanModeReasoningEffort", "(", "AppEvent::UpdatePlanModeReasoningEffort(effort) => {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4494, "UpdateReasoningEffort", "(", "AppEvent::UpdateReasoningEffort(_) | AppEvent::ApplyAdvancedReasoning { .. }");
  ("src/chatwidget/tests/popups_and_settings.rs", 4494, "ApplyAdvancedReasoning", "{", "AppEvent::UpdateReasoningEffort(_) | AppEvent::ApplyAdvancedReasoning { .. }");
  ("src/chatwidget/tests/popups_and_settings.rs", 4499, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4541, "UpdateReasoningEffort", "(", "AppEvent::UpdateReasoningEffort(Some(effort)) if effort == &expected");
  ("src/chatwidget/tests/popups_and_settings.rs", 4546, "PersistModelSelection", "{", ".all(|event| !matches!(event, AppEvent::PersistModelSelection { .. }))");
  ("src/chatwidget/tests/popups_and_settings.rs", 4616, "ApplyModelSelection", "{", ".any(|ev| matches!(ev, AppEvent::ApplyModelSelection { effort: Some(effort), .. } if *effort == ReasoningEffortConfig::High)),");
  ("src/chatwidget/tests/popups_and_settings.rs", 4637, "UpdateReasoningEffort", "(", "AppEvent::UpdateReasoningEffort(_)");
  ("src/chatwidget/tests/popups_and_settings.rs", 4638, "ApplyAdvancedReasoning", "{", "| AppEvent::ApplyAdvancedReasoning { .. }");
  ("src/chatwidget/tests/popups_and_settings.rs", 4639, "PersistModelSelection", "{", "| AppEvent::PersistModelSelection { .. }");
  ("src/chatwidget/tests/popups_and_settings.rs", 4664, "UpdateReasoningEffort", "(", "AppEvent::UpdateReasoningEffort(_)");
  ("src/chatwidget/tests/popups_and_settings.rs", 4665, "ApplyAdvancedReasoning", "{", "| AppEvent::ApplyAdvancedReasoning { .. }");
  ("src/chatwidget/tests/popups_and_settings.rs", 4666, "PersistModelSelection", "{", "| AppEvent::PersistModelSelection { .. }");
  ("src/chatwidget/tests/popups_and_settings.rs", 4671, "OpenReasoningPopup", "{", ".any(|event| matches!(event, AppEvent::OpenReasoningPopup { .. }))");
  ("src/chatwidget/tests/popups_and_settings.rs", 4688, "OpenFeedback", "", ".any(|event| matches!(event, AppEvent::OpenFeedback))");
  ("src/chatwidget/tests/popups_and_settings.rs", 4726, "OpenFeedbackNote", "{", "event, AppEvent::OpenFeedbackNote {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4773, "OpenFeedbackConsent", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenFeedbackConsent { share: Some(pin), .. }) if pin == target);");
  ("src/chatwidget/tests/popups_and_settings.rs", 4793, "OpenFeedbackNote", "{", "Ok(AppEvent::OpenFeedbackNote {");
  ("src/chatwidget/tests/popups_and_settings.rs", 4807, "SubmitFeedback", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::SubmitFeedback {");
  ("src/chatwidget/tests/quick_dials_tests.rs", 24, "SelectSessionModel", "{", ".find(|event| matches!(event, AppEvent::SelectSessionModel { .. })),");
  ("src/chatwidget/tests/quick_dials_tests.rs", 25, "SelectSessionModel", "{", "Some(AppEvent::SelectSessionModel { model, service_tier: Some(tier), .. })");
  ("src/chatwidget/tests/quick_dials_tests.rs", 68, "OpenQuickDialEditor", "{", "Ok(AppEvent::OpenQuickDialEditor {");
  ("src/chatwidget/tests/quick_dials_tests.rs", 80, "OpenQuickDialEditor", "{", "Ok(AppEvent::OpenQuickDialEditor {");
  ("src/chatwidget/tests/quick_dials_tests.rs", 93, "OpenQuickDialEditor", "{", "Ok(AppEvent::OpenQuickDialEditor {");
  ("src/chatwidget/tests/quick_dials_tests.rs", 131, "OpenQuickDialEditor", "{", "Ok(AppEvent::OpenQuickDialEditor {");
  ("src/chatwidget/tests/quick_dials_tests.rs", 160, "OpenQuickDialEditor", "{", "Ok(AppEvent::OpenQuickDialEditor {");
  ("src/chatwidget/tests/quick_dials_tests.rs", 215, "OpenQuickDialSavePicker", "(", "AppEvent::OpenQuickDialSavePicker(dial) => Some(dial),");
  ("src/chatwidget/tests/quick_dials_tests.rs", 240, "ConfirmQuickDial", "{", ".find(|event| matches!(event, AppEvent::ConfirmQuickDial { .. })),");
  ("src/chatwidget/tests/quick_dials_tests.rs", 241, "ConfirmQuickDial", "{", "Some(AppEvent::ConfirmQuickDial {");
  ("src/chatwidget/tests/quick_dials_tests.rs", 268, "SaveQuickDial", "{", ".any(|event| matches!(event, AppEvent::SaveQuickDial { .. }))");
  ("src/chatwidget/tests/quick_dials_tests.rs", 279, "SaveQuickDial", "{", "Ok(AppEvent::SaveQuickDial {");
  ("src/chatwidget/tests/quick_dials_tests.rs", 293, "SaveQuickDial", "{", ".any(|event| matches!(event, AppEvent::SaveQuickDial { .. }))");
  ("src/chatwidget/tests/quick_dials_tests.rs", 350, "OpenQuickDialEditor", "{", ".find(|event| matches!(event, AppEvent::OpenQuickDialEditor { .. })),");
  ("src/chatwidget/tests/quick_dials_tests.rs", 351, "OpenQuickDialEditor", "{", "Some(AppEvent::OpenQuickDialEditor {");
  ("src/chatwidget/tests/rate_limit_recovery_tests.rs", 15, "RefreshRateLimits", "{", "AppEvent::RefreshRateLimits {");
  ("src/chatwidget/tests/reasoning_status_tests.rs", 376, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/tests/replay_render_tests.rs", 118, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/chatwidget/tests/review_mode.rs", 718, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = ev");
  ("src/chatwidget/tests/review_mode.rs", 1145, "Exit", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::Exit(ExitMode::ShutdownFirst)));");
  ("src/chatwidget/tests/review_mode.rs", 1216, "OpenReviewCustomPrompt", "", "if let AppEvent::OpenReviewCustomPrompt = ev {");
  ("src/chatwidget/tests/review_mode.rs", 1296, "CodexOp", "(", "// Expect AppEvent::CodexOp(Op::Review { .. }) with trimmed prompt");
  ("src/chatwidget/tests/review_mode.rs", 1299, "CodexOp", "(", "AppEvent::CodexOp(Op::Review { target }) => {");
  ("src/chatwidget/tests/review_mode.rs", 1320, "CodexOp", "", "// No AppEvent::CodexOp should be sent");
  ("src/chatwidget/tests/review_picker_tests.rs", 20, "OpenReviewCommitPicker", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenReviewCommitPicker(_)));");
  ("src/chatwidget/tests/review_picker_tests.rs", 40, "OpenReviewCommitPicker", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenReviewCommitPicker(_)));");
  ("src/chatwidget/tests/review_picker_tests.rs", 46, "CodexOp", "(", "let AppEvent::CodexOp(Op::Review { target }) = rx.try_recv().unwrap() else {");
  ("src/chatwidget/tests/security_setup_tests.rs", 37, "OpenUrlInBrowser", "{", "matches!(events.try_recv(), Ok(AppEvent::OpenUrlInBrowser { url }) if url == \"https://chatgpt.com/cyber\")");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 15, "SelectSessionModel", "{", "assert_matches!(rx.try_recv().unwrap(), AppEvent::SelectSessionModel { .. });");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 20, "ApplyModelSelection", "{", "assert_matches!(rx.try_recv().unwrap(), AppEvent::ApplyModelSelection { .. });");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 100, "OpenReasoningPopup", "{", "if let AppEvent::OpenReasoningPopup { model } = selected {");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 103, "SettingsSelectionClosed", "", ".find(|event| !matches!(event, AppEvent::SettingsSelectionClosed))");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 106, "SelectSessionModel", "{", "assert_matches!(selected, AppEvent::SelectSessionModel { model, effort: selected_effort, service_tier: None }");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 112, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(_) | AppEvent::SettingsSelectionClosed");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 112, "SettingsSelectionClosed", "", "AppEvent::InsertHistoryCell(_) | AppEvent::SettingsSelectionClosed");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 154, "AstraSelectedFromModelPicker", "{", "assert_matches!(events.try_recv(), Ok(AppEvent::AstraSelectedFromModelPicker {");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 162, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(_) | AppEvent::SettingsSelectionClosed");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 162, "SettingsSelectionClosed", "", "AppEvent::InsertHistoryCell(_) | AppEvent::SettingsSelectionClosed");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 180, "SelectSessionModel", "{", "assert_matches!(events.try_recv(), Ok(AppEvent::SelectSessionModel {");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 191, "SelectSessionModel", "{", "AppEvent::SelectSessionModel { .. } | AppEvent::AstraSelectedFromModelPicker { .. }");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 191, "AstraSelectedFromModelPicker", "{", "AppEvent::SelectSessionModel { .. } | AppEvent::AstraSelectedFromModelPicker { .. }");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 226, "SelectSessionModel", "{", "assert_matches!(events.try_recv(), Ok(AppEvent::SelectSessionModel {");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 253, "ApplyModelSelection", "{", ".any(|event| matches!(event, AppEvent::ApplyModelSelection { .. }))");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 267, "ScopedModelPicker", "{", "event, AppEvent::ScopedModelPicker { backend: origin, thread_id: Some(id), .. }");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 293, "FetchModels", "{", "AppEvent::FetchModels { .. }");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 294, "SelectSessionModel", "{", "| AppEvent::SelectSessionModel { .. }");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 295, "ScopedModelPicker", "{", "| AppEvent::ScopedModelPicker { .. }");
  ("src/chatwidget/tests/session_model_selection_tests.rs", 296, "AstraSelectedFromModelPicker", "{", "| AppEvent::AstraSelectedFromModelPicker { .. }");
  ("src/chatwidget/tests/side.rs", 36, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/chatwidget/tests/side.rs", 82, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/chatwidget/tests/side.rs", 119, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/chatwidget/tests/side.rs", 149, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/chatwidget/tests/side.rs", 178, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/chatwidget/tests/side.rs", 232, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/side.rs", 235, "StartSide", "{", "Ok(AppEvent::StartSide {");
  ("src/chatwidget/tests/side.rs", 264, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/side.rs", 267, "StartSide", "{", "Ok(AppEvent::StartSide {");
  ("src/chatwidget/tests/slash_commands.rs", 86, "AppendMessageHistoryEntry", "{", "Ok(AppEvent::AppendMessageHistoryEntry { text, .. }) => return text,");
  ("src/chatwidget/tests/slash_commands.rs", 102, "CopySelection", "{", "Ok(AppEvent::CopySelection { text, label, .. }) => (text.to_string(), label),");
  ("src/chatwidget/tests/slash_commands.rs", 105, "SettingsSelectionClosed", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/slash_commands.rs", 196, "CodexOp", "(", "Ok(AppEvent::CodexOp(Op::Compact)) => {}");
  ("src/chatwidget/tests/slash_commands.rs", 227, "GenerateRecap", "{", "Ok(AppEvent::GenerateRecap {");
  ("src/chatwidget/tests/slash_commands.rs", 284, "OpenThreadGoalMenu", "{", ".any(|event| matches!(event, AppEvent::OpenThreadGoalMenu { .. }))");
  ("src/chatwidget/tests/slash_commands.rs", 329, "SelectSessionModel", "{", "AppEvent::SelectSessionModel {");
  ("src/chatwidget/tests/slash_commands.rs", 350, "CodexOp", "(", "assert!(std::iter::from_fn(|| rx.try_recv().ok()).all(|e| !matches!(e, AppEvent::CodexOp(_))));");
  ("src/chatwidget/tests/slash_commands.rs", 365, "ResumeQueuedInput", "(", "AppEvent::ResumeQueuedInput(hold) => {");
  ("src/chatwidget/tests/slash_commands.rs", 369, "CodexOp", "(", "AppEvent::CodexOp(Op::Compact) => compactions += 1,");
  ("src/chatwidget/tests/slash_commands.rs", 392, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 411, "CodexOp", "(", ".any(|event| matches!(event, AppEvent::CodexOp(Op::Compact))),");
  ("src/chatwidget/tests/slash_commands.rs", 577, "OpenPermissionsPopup", "", ".any(|event| matches!(event, AppEvent::OpenPermissionsPopup)),");
  ("src/chatwidget/tests/slash_commands.rs", 594, "SettingsSelectionClosed", "", ".any(|event| matches!(event, AppEvent::SettingsSelectionClosed))");
  ("src/chatwidget/tests/slash_commands.rs", 653, "OpenReasoningPopup", "{", "AppEvent::OpenReasoningPopup { model } => chat.open_reasoning_popup(model),");
  ("src/chatwidget/tests/slash_commands.rs", 654, "UpdateModel", "(", "AppEvent::UpdateModel(model) => chat.set_model(&model),");
  ("src/chatwidget/tests/slash_commands.rs", 655, "UpdateReasoningEffort", "(", "AppEvent::UpdateReasoningEffort(effort) => chat.set_reasoning_effort(effort),");
  ("src/chatwidget/tests/slash_commands.rs", 656, "ApplyModelSelection", "{", "AppEvent::ApplyModelSelection { model, effort } => {");
  ("src/chatwidget/tests/slash_commands.rs", 660, "SettingsSelectionClosed", "", "AppEvent::SettingsSelectionClosed => {");
  ("src/chatwidget/tests/slash_commands.rs", 661, "SettingsSelectionSettled", "", "chat.app_event_tx.send(AppEvent::SettingsSelectionSettled);");
  ("src/chatwidget/tests/slash_commands.rs", 663, "SettingsSelectionSettled", "", "AppEvent::SettingsSelectionSettled if chat.no_modal_or_popup_active() => {");
  ("src/chatwidget/tests/slash_commands.rs", 704, "CodexOp", "(", "AppEvent::CodexOp(Op::SetThreadName { name }) if name == \"Queued rename\"");
  ("src/chatwidget/tests/slash_commands.rs", 749, "CodexOp", "(", "AppEvent::CodexOp(Op::SetThreadName { name }) if name == \"Queued rename\"");
  ("src/chatwidget/tests/slash_commands.rs", 766, "AppendMessageHistoryEntry", "{", "AppEvent::AppendMessageHistoryEntry { text, .. } if text == \"first after rename\"");
  ("src/chatwidget/tests/slash_commands.rs", 872, "Exit", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::Exit(ExitMode::ShutdownFirst)));");
  ("src/chatwidget/tests/slash_commands.rs", 930, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 933, "SetThreadGoalDraft", "{", "let AppEvent::SetThreadGoalDraft {");
  ("src/chatwidget/tests/slash_commands.rs", 1070, "SelectSessionModel", "{", "AppEvent::SelectSessionModel {");
  ("src/chatwidget/tests/slash_commands.rs", 1075, "OpenThreadGoalMenu", "{", "AppEvent::OpenThreadGoalMenu { .. } => panic!(\"unexpected goal menu\"),");
  ("src/chatwidget/tests/slash_commands.rs", 1114, "SelectSessionModel", "{", "AppEvent::SelectSessionModel { model, effort, .. } => Some((model, effort)),");
  ("src/chatwidget/tests/slash_commands.rs", 1174, "SetThreadGoalDraft", "{", "matches!(event, AppEvent::SetThreadGoalDraft { draft, .. } if draft.objective == \"improve benchmark coverage\")");
  ("src/chatwidget/tests/slash_commands.rs", 1269, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 1273, "OpenThreadGoalMenu", "{", "Ok(AppEvent::OpenThreadGoalMenu { thread_id: opened }) if opened == thread_id");
  ("src/chatwidget/tests/slash_commands.rs", 1301, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 1306, "SetThreadGoalStatus", "{", "let AppEvent::SetThreadGoalStatus {");
  ("src/chatwidget/tests/slash_commands.rs", 1318, "ClearThreadGoal", "{", "let AppEvent::ClearThreadGoal {");
  ("src/chatwidget/tests/slash_commands.rs", 1358, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 1361, "OpenThreadGoalEditor", "{", "let AppEvent::OpenThreadGoalEditor {");
  ("src/chatwidget/tests/slash_commands.rs", 1748, "CodexOp", "(", "Ok(AppEvent::CodexOp(Op::SetThreadName { name })) if name == \"Current project title\"");
  ("src/chatwidget/tests/slash_commands.rs", 1765, "SuggestThreadName", "{", "Ok(AppEvent::SuggestThreadName {");
  ("src/chatwidget/tests/slash_commands.rs", 1785, "CodexOp", "(", "Ok(AppEvent::CodexOp(Op::SetThreadName { name })) if name == \"Fix login timeout\"");
  ("src/chatwidget/tests/slash_commands.rs", 1798, "SuggestThreadName", "{", "Ok(AppEvent::SuggestThreadName {");
  ("src/chatwidget/tests/slash_commands.rs", 1820, "CodexOp", "(", "Ok(AppEvent::CodexOp(Op::SetThreadName { name })) if name == \"My own title\"");
  ("src/chatwidget/tests/slash_commands.rs", 1926, "OpenAnalytics", "{", "AppEvent::OpenAnalytics { view } => view,");
  ("src/chatwidget/tests/slash_commands.rs", 2070, "OpenAnalytics", "{", "AppEvent::OpenAnalytics { view } => views.push(view),");
  ("src/chatwidget/tests/slash_commands.rs", 2071, "RefreshRateLimits", "{", "AppEvent::RefreshRateLimits { .. } => panic!(\"unexpected reset credit refresh\"),");
  ("src/chatwidget/tests/slash_commands.rs", 2175, "Exit", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::Exit(ExitMode::ShutdownFirst)));");
  ("src/chatwidget/tests/slash_commands.rs", 2185, "Logout", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::Logout));");
  ("src/chatwidget/tests/slash_commands.rs", 2372, "NewSession", "{", "AppEvent::NewSession { .. } | AppEvent::ClearUi { .. }");
  ("src/chatwidget/tests/slash_commands.rs", 2372, "ClearUi", "{", "AppEvent::NewSession { .. } | AppEvent::ClearUi { .. }");
  ("src/chatwidget/tests/slash_commands.rs", 2386, "SettingsSelectionClosed", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/slash_commands.rs", 2395, "NewSession", "{", ".any(|event| matches!(event, AppEvent::NewSession { .. }))");
  ("src/chatwidget/tests/slash_commands.rs", 2399, "ClearUi", "{", ".any(|event| matches!(event, AppEvent::ClearUi { .. }))");
  ("src/chatwidget/tests/slash_commands.rs", 2449, "CopySelection", "{", "let Ok(AppEvent::CopySelection {");
  ("src/chatwidget/tests/slash_commands.rs", 2466, "CopySelection", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::CopySelection { text, .. }) if text.as_ref() == \"gpt-5.5\");");
  ("src/chatwidget/tests/slash_commands.rs", 2471, "CopySelection", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::CopySelection { text, .. }) if text == whole_status);");
  ("src/chatwidget/tests/slash_commands.rs", 2488, "CopySelection", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::CopySelection { text, label, .. }) if text.as_ref() == directory && label == \"Directory\");");
  ("src/chatwidget/tests/slash_commands.rs", 2561, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 2583, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 2633, "CopySelection", "{", "let AppEvent::CopySelection {");
  ("src/chatwidget/tests/slash_commands.rs", 2643, "SettingsSelectionClosed", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/slash_commands.rs", 2710, "SettingsSelectionClosed", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::SettingsSelectionClosed));");
  ("src/chatwidget/tests/slash_commands.rs", 2726, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 2905, "PersistDaybreakSelection", "{", "Ok(AppEvent::PersistDaybreakSelection { thread_id: actual, enabled: true })");
  ("src/chatwidget/tests/slash_commands.rs", 2955, "ExportTranscript", "{", "AppEvent::ExportTranscript {");
  ("src/chatwidget/tests/slash_commands.rs", 3035, "CodexOp", "(", "assert!(!matches!(event, AppEvent::CodexOp(Op::Interrupt)));");
  ("src/chatwidget/tests/slash_commands.rs", 3079, "KeymapCaptured", "{", "let AppEvent::KeymapCaptured {");
  ("src/chatwidget/tests/slash_commands.rs", 3114, "KeymapCaptured", "{", "let AppEvent::KeymapCaptured {");
  ("src/chatwidget/tests/slash_commands.rs", 3337, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 3496, "ClearUi", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::ClearUi { name: None }));");
  ("src/chatwidget/tests/slash_commands.rs", 3512, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 3515, "NewSession", "{", "(\"/new\", AppEvent::NewSession { name: None })");
  ("src/chatwidget/tests/slash_commands.rs", 3516, "NewSession", "{", "| (\"/new named\", AppEvent::NewSession { name: Some(_) })");
  ("src/chatwidget/tests/slash_commands.rs", 3517, "ResumeSessionByIdOrName", "(", "| (\"/resume named\", AppEvent::ResumeSessionByIdOrName(_))");
  ("src/chatwidget/tests/slash_commands.rs", 3518, "ClearUi", "{", "| (\"/clear\", AppEvent::ClearUi { name: None })");
  ("src/chatwidget/tests/slash_commands.rs", 3519, "ForkCurrentSession", "{", "| (\"/fork\", AppEvent::ForkCurrentSession { name: None })");
  ("src/chatwidget/tests/slash_commands.rs", 3532, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 3536, "NewSession", "{", "Ok(AppEvent::NewSession {");
  ("src/chatwidget/tests/slash_commands.rs", 3552, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 3556, "ClearUi", "{", "Ok(AppEvent::ClearUi {");
  ("src/chatwidget/tests/slash_commands.rs", 3585, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 3587, "ClearUi", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::ClearUi { name: None }));");
  ("src/chatwidget/tests/slash_commands.rs", 3659, "DeleteCurrentThread", "", "(SlashCommand::Delete, Ok(AppEvent::DeleteCurrentThread))");
  ("src/chatwidget/tests/slash_commands.rs", 3660, "Logout", "", "| (SlashCommand::Logout, Ok(AppEvent::Logout))");
  ("src/chatwidget/tests/slash_commands.rs", 3707, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/chatwidget/tests/slash_commands.rs", 3731, "FetchMcpInventory", "{", "Ok(AppEvent::FetchMcpInventory {");
  ("src/chatwidget/tests/slash_commands.rs", 3746, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 3751, "FetchMcpInventory", "{", "Ok(AppEvent::FetchMcpInventory {");
  ("src/chatwidget/tests/slash_commands.rs", 3780, "FetchMcpServerNames", "{", "let AppEvent::FetchMcpServerNames { request_id, .. } = rx.try_recv().unwrap() else {");
  ("src/chatwidget/tests/slash_commands.rs", 3792, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 3795, "StartMcpLogin", "{", "Ok(AppEvent::StartMcpLogin { name, environment_id, thread_id: actual_thread_id })");
  ("src/chatwidget/tests/slash_commands.rs", 3826, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 3827, "StartMcpLogin", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::StartMcpLogin { name, thread_id: actual, .. })");
  ("src/chatwidget/tests/slash_commands.rs", 3872, "OpenResumePicker", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenResumePicker));");
  ("src/chatwidget/tests/slash_commands.rs", 3877, "OpenResumePicker", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenResumePicker));");
  ("src/chatwidget/tests/slash_commands.rs", 3888, "OpenExternalAgentConfigMigration", "", "Ok(AppEvent::OpenExternalAgentConfigMigration)");
  ("src/chatwidget/tests/slash_commands.rs", 3920, "ArchiveCurrentThread", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::ArchiveCurrentThread));");
  ("src/chatwidget/tests/slash_commands.rs", 3934, "DeleteCurrentThread", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::DeleteCurrentThread));");
  ("src/chatwidget/tests/slash_commands.rs", 3948, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 3952, "ResumeSessionByIdOrName", "(", "Ok(AppEvent::ResumeSessionByIdOrName(id_or_name)) if id_or_name == \"my-saved-thread\"");
  ("src/chatwidget/tests/slash_commands.rs", 4020, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 4024, "PetSelected", "{", "Ok(AppEvent::PetSelected { pet_id }) if pet_id == \"chefito\"");
  ("src/chatwidget/tests/slash_commands.rs", 4029, "ResumeQueuedInput", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::ResumeQueuedInput(_)));");
  ("src/chatwidget/tests/slash_commands.rs", 4047, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 4048, "PetDisabled", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::PetDisabled));");
  ("src/chatwidget/tests/slash_commands.rs", 4165, "ForkCurrentSession", "{", "Ok(AppEvent::ForkCurrentSession { name: None })");
  ("src/chatwidget/tests/slash_commands.rs", 4179, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 4183, "ForkCurrentSession", "{", "Ok(AppEvent::ForkCurrentSession {");
  ("src/chatwidget/tests/slash_commands.rs", 4199, "OpenDesktopThread", "{", "Ok(AppEvent::OpenDesktopThread {");
  ("src/chatwidget/tests/slash_commands.rs", 4265, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/slash_commands.rs", 4269, "ChangeWorkingDirectory", "{", "Ok(AppEvent::ChangeWorkingDirectory { thread_id: actual, requested_cwd })");
  ("src/chatwidget/tests/slash_commands.rs", 4287, "ChangeWorkingDirectory", "{", "assert!(!matches!(event, AppEvent::ChangeWorkingDirectory { .. }));");
  ("src/chatwidget/tests/slash_commands.rs", 4325, "InsertHistoryCell", "(", "let Ok(AppEvent::InsertHistoryCell(cell)) = rx.try_recv() else {");
  ("src/chatwidget/tests/slash_commands.rs", 4391, "CodexOp", "(", "AppEvent::CodexOp(Op::OverrideTurnContext {");
  ("src/chatwidget/tests/slash_commands.rs", 4401, "PersistServiceTierSelection", "{", "AppEvent::PersistServiceTierSelection {");
  ("src/chatwidget/tests/slash_commands.rs", 4424, "CodexOp", "(", "AppEvent::CodexOp(Op::OverrideTurnContext {");
  ("src/chatwidget/tests/slash_commands.rs", 4434, "PersistServiceTierSelection", "{", "AppEvent::PersistServiceTierSelection {");
  ("src/chatwidget/tests/slash_commands.rs", 4577, "CodexOp", "(", "AppEvent::CodexOp(Op::OverrideTurnContext {");
  ("src/chatwidget/tests/slash_commands.rs", 4617, "CodexOp", "(", "AppEvent::CodexOp(Op::OverrideTurnContext {");
  ("src/chatwidget/tests/slash_commands.rs", 4627, "PersistServiceTierSelection", "{", "AppEvent::PersistServiceTierSelection {");
  ("src/chatwidget/tests/slash_commands.rs", 4657, "RawOutputModeChanged", "{", ".any(|event| matches!(event, AppEvent::RawOutputModeChanged { enabled: true }))");
  ("src/chatwidget/tests/slash_commands.rs", 4666, "RawOutputModeChanged", "{", ".any(|event| matches!(event, AppEvent::RawOutputModeChanged { enabled: false }))");
  ("src/chatwidget/tests/slash_commands.rs", 4675, "RawOutputModeChanged", "{", ".any(|event| matches!(event, AppEvent::RawOutputModeChanged { enabled: true }))");
  ("src/chatwidget/tests/slash_commands.rs", 4774, "SelectTranscriptCopy", "{", "AppEvent::SelectTranscriptCopy { guard, .. } => Some(guard),");
  ("src/chatwidget/tests/slash_commands.rs", 4784, "NewSession", "{", "AppEvent::NewSession { .. } | AppEvent::ClearUi { .. }");
  ("src/chatwidget/tests/slash_commands.rs", 4784, "ClearUi", "{", "AppEvent::NewSession { .. } | AppEvent::ClearUi { .. }");
  ("src/chatwidget/tests/slash_commands.rs", 4788, "TranscriptCopyClosed", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::TranscriptCopyClosed));");
  ("src/chatwidget/tests/startup_submission_tests.rs", 54, "AppendMessageHistoryEntry", "{", "AppEvent::AppendMessageHistoryEntry {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 86, "LookupMessageHistoryEntry", "{", "let AppEvent::LookupMessageHistoryEntry {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 149, "ImagesPrepared", "(", "if let AppEvent::ImagesPrepared(id) = events.recv().await.unwrap() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 187, "LookupMessageHistoryEntry", "{", "Ok(AppEvent::LookupMessageHistoryEntry { offset: 0, .. })");
  ("src/chatwidget/tests/startup_submission_tests.rs", 193, "ImagesPrepared", "(", "if let AppEvent::ImagesPrepared(id) = events.recv().await.unwrap() {");
  ("src/chatwidget/tests/startup_submission_tests.rs", 229, "LookupMessageHistoryEntry", "{", "Ok(AppEvent::LookupMessageHistoryEntry { offset: 0, .. })");
  ("src/chatwidget/tests/startup_submission_tests.rs", 250, "LookupMessageHistoryEntry", "{", "Ok(AppEvent::LookupMessageHistoryEntry { offset: 0, .. })");
  ("src/chatwidget/tests/status_and_layout.rs", 55, "RefreshStatusLineWorkspaceHeadline", "{", "Ok(AppEvent::RefreshStatusLineWorkspaceHeadline { request_id }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 189, "PersistDaybreakSelection", "{", "AppEvent::PersistDaybreakSelection { thread_id: id, enabled: true } if id == thread_id");
  ("src/chatwidget/tests/status_and_layout.rs", 248, "OpenFeedbackConsent", "{", "AppEvent::OpenFeedbackConsent {");
  ("src/chatwidget/tests/status_and_layout.rs", 264, "PersistDaybreakSelection", "{", "event, AppEvent::PersistDaybreakSelection { thread_id: id, enabled: true } if id == thread_id");
  ("src/chatwidget/tests/status_and_layout.rs", 404, "SwitchToDaybreakModel", "{", ".any(|event| matches!(event, AppEvent::SwitchToDaybreakModel { .. }))");
  ("src/chatwidget/tests/status_and_layout.rs", 410, "SwitchToDaybreakModel", "{", "event, AppEvent::SwitchToDaybreakModel { thread_id: id, model }");
  ("src/chatwidget/tests/status_and_layout.rs", 631, "StatusLineGitSummaryUpdated", "{", "if let AppEvent::StatusLineGitSummaryUpdated { task, summary } =");
  ("src/chatwidget/tests/status_and_layout.rs", 717, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(_) => saw_insert_history = true,");
  ("src/chatwidget/tests/status_and_layout.rs", 718, "ConsolidateAgentMessage", "{", "AppEvent::ConsolidateAgentMessage {");
  ("src/chatwidget/tests/status_and_layout.rs", 784, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(_) => saw_insert_history = true,");
  ("src/chatwidget/tests/status_and_layout.rs", 785, "ConsolidateAgentMessage", "{", "AppEvent::ConsolidateAgentMessage {");
  ("src/chatwidget/tests/status_and_layout.rs", 844, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/tests/status_and_layout.rs", 939, "ConfiguredPetLoaded", "{", "AppEvent::ConfiguredPetLoaded { pet_id, result, .. } => {");
  ("src/chatwidget/tests/status_and_layout.rs", 2630, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/tests/status_and_layout.rs", 2808, "SendAddCreditsNudgeEmail", "{", "if let AppEvent::SendAddCreditsNudgeEmail { credit_type } = event {");
  ("src/chatwidget/tests/status_and_layout.rs", 2822, "SendAddCreditsNudgeEmail", "{", "AppEvent::SendAddCreditsNudgeEmail { .. } | AppEvent::RefreshRateLimits { .. }");
  ("src/chatwidget/tests/status_and_layout.rs", 2822, "RefreshRateLimits", "{", "AppEvent::SendAddCreditsNudgeEmail { .. } | AppEvent::RefreshRateLimits { .. }");
  ("src/chatwidget/tests/status_and_layout.rs", 2968, "CodexOp", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::CodexOp(Op::Interrupt)));");
  ("src/chatwidget/tests/status_and_layout.rs", 2999, "CodexOp", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::CodexOp(Op::Interrupt)));");
  ("src/chatwidget/tests/status_and_layout.rs", 3043, "SetThreadGoalStatus", "{", "Ok(AppEvent::SetThreadGoalStatus {");
  ("src/chatwidget/tests/status_and_layout.rs", 3301, "CodexOp", "(", ".filter(|ev| matches!(ev, AppEvent::CodexOp(Op::Interrupt)))");
  ("src/chatwidget/tests/status_and_layout.rs", 4075, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage {");
  ("src/chatwidget/tests/status_and_layout.rs", 4112, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage {");
  ("src/chatwidget/tests/status_and_layout.rs", 4151, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 4188, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 4225, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage {");
  ("src/chatwidget/tests/status_and_layout.rs", 4269, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 4303, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 4356, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 4381, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 4398, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 4431, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 4452, "RefreshThreadUsage", "{", "AppEvent::RefreshThreadUsage {");
  ("src/chatwidget/tests/status_and_layout.rs", 4485, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 4506, "RefreshThreadUsage", "{", "AppEvent::RefreshThreadUsage {");
  ("src/chatwidget/tests/status_and_layout.rs", 4538, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 4559, "RefreshThreadUsage", "{", "AppEvent::RefreshThreadUsage {");
  ("src/chatwidget/tests/status_and_layout.rs", 4580, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 4604, "RefreshThreadUsage", "{", "AppEvent::RefreshThreadUsage {");
  ("src/chatwidget/tests/status_and_layout.rs", 4625, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 4632, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 4680, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_and_layout.rs", 5742, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = event {");
  ("src/chatwidget/tests/status_and_layout.rs", 7007, "InsertHistoryCell", "(", "if let AppEvent::InsertHistoryCell(cell) = app_ev {");
  ("src/chatwidget/tests/status_command_tests.rs", 22, "RefreshRateLimits", "{", "Ok(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/tests/status_command_tests.rs", 45, "RefreshRateLimits", "{", "Ok(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/tests/status_command_tests.rs", 59, "CopySelection", "{", "Ok(AppEvent::CopySelection { text, label, .. })");
  ("src/chatwidget/tests/status_command_tests.rs", 76, "RefreshRateLimits", "{", "let AppEvent::RefreshRateLimits {");
  ("src/chatwidget/tests/status_command_tests.rs", 104, "RefreshRateLimits", "{", ".any(|event| matches!(event, AppEvent::RefreshRateLimits { .. })),");
  ("src/chatwidget/tests/status_command_tests.rs", 164, "RefreshRateLimits", "{", "Ok(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/tests/status_command_tests.rs", 173, "RefreshRateLimits", "{", "Ok(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/tests/status_command_tests.rs", 195, "RefreshRateLimits", "{", "Ok(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/tests/status_command_tests.rs", 227, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage {");
  ("src/chatwidget/tests/status_command_tests.rs", 317, "RefreshThreadUsage", "{", ".any(|event| matches!(event, AppEvent::RefreshThreadUsage { .. })),");
  ("src/chatwidget/tests/status_command_tests.rs", 335, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_command_tests.rs", 349, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_command_tests.rs", 378, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_command_tests.rs", 438, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_command_tests.rs", 459, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_command_tests.rs", 501, "RefreshThreadUsage", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::RefreshThreadUsage { .. }));");
  ("src/chatwidget/tests/status_command_tests.rs", 518, "RefreshThreadUsage", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::RefreshThreadUsage { .. }));");
  ("src/chatwidget/tests/status_command_tests.rs", 531, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_command_tests.rs", 568, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_command_tests.rs", 639, "CopySelection", "{", "events.try_recv(), Ok(AppEvent::CopySelection { text, .. })");
  ("src/chatwidget/tests/status_command_tests.rs", 649, "OpenUrlInBrowser", "{", "events.try_recv(), Ok(AppEvent::OpenUrlInBrowser { url })");
  ("src/chatwidget/tests/status_command_tests.rs", 659, "CopySelection", "{", "events.try_recv(), Ok(AppEvent::CopySelection { label, text, feedback: Some(_), format: CopyFormat::PlainText })");
  ("src/chatwidget/tests/status_command_tests.rs", 664, "CopySelection", "{", "let AppEvent::CopySelection {");
  ("src/chatwidget/tests/status_command_tests.rs", 724, "CopySelection", "{", ".find(|event| matches!(event, AppEvent::CopySelection { .. }));");
  ("src/chatwidget/tests/status_command_tests.rs", 725, "CopySelection", "{", "assert_matches!(event, Some(AppEvent::CopySelection { text, .. }) if Some(text.as_ref()) == chat.thread_name.as_deref());");
  ("src/chatwidget/tests/status_command_tests.rs", 746, "FollowTranscript", "", "AppEvent::FollowTranscript");
  ("src/chatwidget/tests/status_command_tests.rs", 747, "InsertHistoryCell", "(", "| AppEvent::InsertHistoryCell(_)");
  ("src/chatwidget/tests/status_command_tests.rs", 748, "CopySelection", "{", "| AppEvent::CopySelection { .. }");
  ("src/chatwidget/tests/status_command_tests.rs", 784, "CopySelection", "{", "AppEvent::CopySelection { .. } | AppEvent::OpenUrlInBrowser { .. }");
  ("src/chatwidget/tests/status_command_tests.rs", 784, "OpenUrlInBrowser", "{", "AppEvent::CopySelection { .. } | AppEvent::OpenUrlInBrowser { .. }");
  ("src/chatwidget/tests/status_command_tests.rs", 788, "CopySelection", "{", "assert_matches!(events.try_recv(), Ok(AppEvent::CopySelection { text, .. }) if text.as_ref() == report(&chat).copy_text());");
  ("src/chatwidget/tests/status_command_tests.rs", 792, "CopySelection", "{", "assert_matches!(events.try_recv(), Ok(AppEvent::CopySelection { label, .. }) if label == \"Model\");");
  ("src/chatwidget/tests/status_command_tests.rs", 812, "CopySelection", "{", "assert_matches!(events.try_recv(), Ok(AppEvent::CopySelection { text, .. }) if text.as_ref() == \"67% left\");");
  ("src/chatwidget/tests/status_command_tests.rs", 815, "CopySelection", "{", "assert_matches!(events.try_recv(), Ok(AppEvent::CopySelection { text, .. }) if text.as_ref() == \"85% left\");");
  ("src/chatwidget/tests/status_surface_command_tests.rs", 20, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => {");
  ("src/chatwidget/tests/status_surface_command_tests.rs", 36, "StatusLineSetup", "{", ".any(|event| matches!(event, AppEvent::StatusLineSetup { .. }))");
  ("src/chatwidget/tests/status_surface_command_tests.rs", 58, "SettingsSelectionClosed", "", "[AppEvent::SettingsSelectionClosed]");
  ("src/chatwidget/tests/status_surface_command_tests.rs", 79, "SettingsSelectionClosed", "", "[AppEvent::SettingsSelectionClosed]");
  ("src/chatwidget/tests/status_surface_command_tests.rs", 118, "SettingsSelectionClosed", "", ".any(|event| matches!(event, AppEvent::SettingsSelectionClosed))");
  ("src/chatwidget/tests/status_surface_previews.rs", 310, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/status_surface_previews.rs", 358, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tests/subagent_activity_tests.rs", 52, "ConsolidateAgentMessage", "{", "AppEvent::ConsolidateAgentMessage {");
  ("src/chatwidget/tests/subagent_activity_tests.rs", 66, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell)");
  ("src/chatwidget/tests/tool_activity_tests.rs", 217, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) => Some(cell),");
  ("src/chatwidget/tests/tool_activity_tests.rs", 287, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) if cell.is_pending_tool() => Some(cell),");
  ("src/chatwidget/tests/tool_activity_tests.rs", 336, "InsertHistoryCell", "(", "AppEvent::InsertHistoryCell(cell) if cell.is_pending_tool() => Some(cell),");
  ("src/chatwidget/tests/usage.rs", 26, "OpenAnalytics", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenAnalytics { view: None }));");
  ("src/chatwidget/tests/usage.rs", 43, "OpenRateLimitResetCredits", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenRateLimitResetCredits));");
  ("src/chatwidget/tests/usage.rs", 49, "RefreshRateLimits", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::RefreshRateLimits { .. }));");
  ("src/chatwidget/tests/usage.rs", 102, "OpenRateLimitResetConfirmation", "{", "let Ok(AppEvent::OpenRateLimitResetConfirmation {");
  ("src/chatwidget/tests/usage.rs", 165, "OpenAnalytics", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenAnalytics { view: None }));");
  ("src/chatwidget/tests/usage.rs", 187, "RefreshRateLimits", "{", "Ok(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/tests/usage.rs", 192, "OpenAnalytics", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenAnalytics { view: None }));");
  ("src/chatwidget/tests/usage.rs", 209, "RefreshRateLimits", "{", "Ok(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/tests/usage.rs", 221, "OpenRateLimitResetCredits", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenRateLimitResetCredits));");
  ("src/chatwidget/tests/usage.rs", 238, "RefreshRateLimits", "{", "Ok(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/tests/usage.rs", 250, "OpenAnalytics", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenAnalytics { view: None }));");
  ("src/chatwidget/tests/usage.rs", 266, "RefreshRateLimits", "{", "Ok(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/tests/usage.rs", 300, "OpenRateLimitResetCredits", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenRateLimitResetCredits));");
  ("src/chatwidget/tests/usage.rs", 313, "OpenRateLimitResetCredits", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenRateLimitResetCredits));");
  ("src/chatwidget/tests/usage.rs", 331, "OpenRateLimitResetCredits", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenRateLimitResetCredits));");
  ("src/chatwidget/tests/usage.rs", 487, "OpenRateLimitResetConfirmation", "{", "let Ok(AppEvent::OpenRateLimitResetConfirmation {");
  ("src/chatwidget/tests/usage.rs", 623, "OpenRateLimitResetConfirmation", "{", "Ok(AppEvent::OpenRateLimitResetConfirmation {");
  ("src/chatwidget/tests/usage.rs", 657, "ConsumeRateLimitResetCredit", "{", "let Ok(AppEvent::ConsumeRateLimitResetCredit {");
  ("src/chatwidget/tests/usage.rs", 700, "ConsumeRateLimitResetCredit", "{", "let Ok(AppEvent::ConsumeRateLimitResetCredit {");
  ("src/chatwidget/tests/usage.rs", 740, "RefreshRateLimits", "{", "Ok(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/tests/usage.rs", 746, "OpenAnalytics", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenAnalytics { view: None }));");
  ("src/chatwidget/tests/usage.rs", 763, "OpenRateLimitResetCredits", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::OpenRateLimitResetCredits));");
  ("src/chatwidget/tests/usage.rs", 800, "Exit", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::Exit(ExitMode::ShutdownFirst)));");
  ("src/chatwidget/tests/usage.rs", 968, "ConsumeRateLimitResetCredit", "{", "let Ok(AppEvent::ConsumeRateLimitResetCredit {");
  ("src/chatwidget/tests/usage.rs", 1050, "InsertHistoryCell", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::InsertHistoryCell(_)));");
  ("src/chatwidget/tests/usage.rs", 1051, "CommitPendingUsageOutput", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::CommitPendingUsageOutput));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 21, "ForkCurrentSession", "{", "Ok(AppEvent::ForkCurrentSession { name: None })");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 24, "NewSession", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::NewSession { name: None }));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 45, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 46, "ChooseNewSessionCheckout", "{", "let Ok(AppEvent::ChooseNewSessionCheckout { name }) = rx.try_recv() else {");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 68, "NewSessionInCurrentWorktree", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::NewSessionInCurrentWorktree { name: Some(name) }) if name == \"named\");");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 70, "ResumeQueuedInput", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::ResumeQueuedInput(_)));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 74, "FollowTranscript", "", "assert_matches!(rx.try_recv(), Ok(AppEvent::FollowTranscript));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 77, "StartManagedWorktree", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::StartManagedWorktree {");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 83, "ResumeQueuedInput", "(", "assert_matches!(rx.try_recv(), Ok(AppEvent::ResumeQueuedInput(_)));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 87, "NewSession", "{", "assert_matches!(rx.try_recv(), Ok(AppEvent::NewSession { name: None }));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 91, "ForkCurrentSession", "{", "Ok(AppEvent::ForkCurrentSession { name: None })");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 164, "ShowManagedWorktreeActions", "{", "let AppEvent::ShowManagedWorktreeActions {");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 178, "ManagedWorktreeAction", "{", "let AppEvent::ManagedWorktreeAction {");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 185, "ResumeSessionByIdOrName", "(", "assert_matches!(chat.managed_worktree_action(&selected_request, action.clone()), Some(AppEvent::ResumeSessionByIdOrName(id)) if id == owner.to_string());");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 201, "ManagedWorktreeAction", "{", "let AppEvent::ManagedWorktreeAction { request, action } = rx.try_recv().unwrap() else {");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 204, "CopySelection", "{", "assert_matches!(chat.managed_worktree_action(&request, action), Some(AppEvent::CopySelection { text, .. }) if &*text == \"/repo/worktree\");");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 215, "ManagedWorktreeAction", "{", "let AppEvent::ManagedWorktreeAction {");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 222, "RemoveManagedWorktree", "{", "assert_matches!(chat.managed_worktree_action(&selected, action), Some(AppEvent::RemoveManagedWorktree { root, .. }) if root.as_path() == std::path::Path::new(\"/repo/worktree\"));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 326, "ShowManagedWorktreeActions", "{", "let AppEvent::ShowManagedWorktreeActions {");
  ("src/chatwidget/tests.rs", 219, "SetThreadGoalDraft", "{", "if let AppEvent::SetThreadGoalDraft {");
  ("src/chatwidget/thread_usage.rs", 374, "RefreshThreadUsage", "{", "self.app_event_tx.send(AppEvent::RefreshThreadUsage {");
  ("src/chatwidget/thread_usage_tests.rs", 30, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/thread_usage_tests.rs", 231, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/thread_usage_tests.rs", 407, "RefreshThreadUsage", "{", ".any(|event| matches!(event, AppEvent::RefreshThreadUsage { .. })),");
  ("src/chatwidget/thread_usage_tests.rs", 456, "RefreshThreadUsage", "{", ".any(|event| matches!(event, AppEvent::RefreshThreadUsage { .. })),");
  ("src/chatwidget/thread_usage_tests.rs", 464, "RefreshThreadUsage", "{", ".any(|event| matches!(event, AppEvent::RefreshThreadUsage { .. })),");
  ("src/chatwidget/thread_usage_tests.rs", 847, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/thread_usage_tests.rs", 885, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/thread_usage_tests.rs", 905, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/thread_usage_tests.rs", 947, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/thread_usage_tests.rs", 967, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/thread_usage_tests.rs", 1010, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/thread_usage_tests.rs", 1028, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/thread_usage_tests.rs", 1050, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/thread_usage_tests.rs", 1075, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/thread_usage_tests.rs", 1105, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/thread_usage_tests.rs", 1124, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/thread_usage_tests.rs", 1137, "RefreshThreadUsage", "{", "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => request_id,");
  ("src/chatwidget/tool_lifecycle.rs", 361, "InsertHistoryCell", "(", ".send(AppEvent::InsertHistoryCell(Box::new(cell)));");
  ("src/chatwidget/transcript_export.rs", 89, "ExportTranscript", "{", "tx.send(AppEvent::ExportTranscript {");
  ("src/chatwidget/transcript_export.rs", 101, "OpenTranscriptExportFilePrompt", "{", "tx.send(AppEvent::OpenTranscriptExportFilePrompt {");
  ("src/chatwidget/transcript_export.rs", 130, "OpenTranscriptExportFilePrompt", "{", "tx.send(AppEvent::OpenTranscriptExportFilePrompt {");
  ("src/chatwidget/transcript_export.rs", 143, "ExportTranscript", "{", "tx.send(AppEvent::ExportTranscript {");
  ("src/chatwidget/transcript_export.rs", 197, "ExportTranscript", "{", "tx.send(AppEvent::ExportTranscript {");
  ("src/chatwidget/tui_mode_picker.rs", 26, "FullscreenTranscriptSelected", "{", "tx.send(AppEvent::FullscreenTranscriptSelected { enabled });");
  ("src/chatwidget/turn_runtime.rs", 488, "PersistDaybreakSelection", "{", "tx.send(AppEvent::PersistDaybreakSelection {");
  ("src/chatwidget/turn_runtime.rs", 500, "SwitchToDaybreakModel", "{", "tx.send(AppEvent::SwitchToDaybreakModel {");
  ("src/chatwidget/turn_runtime.rs", 601, "RefreshRateLimits", "{", "self.app_event_tx.send(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/usage.rs", 51, "RefreshRateLimits", "{", "self.app_event_tx.send(AppEvent::RefreshRateLimits {");
  ("src/chatwidget/usage.rs", 84, "OpenAnalytics", "{", "tx.send(AppEvent::OpenAnalytics { view: None });");
  ("src/chatwidget/usage.rs", 101, "OpenRateLimitResetCredits", "", "tx.send(AppEvent::OpenRateLimitResetCredits);");
  ("src/chatwidget/usage.rs", 222, "OpenRateLimitResetConfirmation", "{", "tx.send(AppEvent::OpenRateLimitResetConfirmation {");
  ("src/chatwidget/usage.rs", 291, "ConsumeRateLimitResetCredit", "{", "tx.send(AppEvent::ConsumeRateLimitResetCredit {");
  ("src/chatwidget/usage.rs", 351, "OpenRateLimitResetCredits", "", "tx.send(AppEvent::OpenRateLimitResetCredits);");
  ("src/chatwidget/usage.rs", 449, "ConsumeRateLimitResetCredit", "{", "tx.send(AppEvent::ConsumeRateLimitResetCredit {");
  ("src/chatwidget/usage_history.rs", 48, "CommitPendingUsageOutput", "", "self.app_event_tx.send(AppEvent::CommitPendingUsageOutput);");
  ("src/chatwidget/usage_history.rs", 55, "CommitPendingUsageOutputAfterStreamShutdown", "", ".send(AppEvent::CommitPendingUsageOutputAfterStreamShutdown);");
  ("src/chatwidget/usage_notice_tests.rs", 365, "RateLimitsLoaded", "{", "AppEvent::RateLimitsLoaded {");
  ("src/chatwidget/windows_sandbox_prompts.rs", 64, "BeginWindowsSandboxElevatedSetup", "{", "tx.send(AppEvent::BeginWindowsSandboxElevatedSetup {");
  ("src/chatwidget/windows_sandbox_prompts.rs", 90, "BeginWindowsSandboxLegacySetup", "{", "tx.send(AppEvent::BeginWindowsSandboxLegacySetup {");
  ("src/chatwidget/windows_sandbox_prompts.rs", 109, "Exit", "(", "tx.send(AppEvent::Exit(ExitMode::ShutdownFirst));");
  ("src/chatwidget/windows_sandbox_prompts.rs", 122, "OpenWindowsSandboxEnablePrompt", "{", "tx.send(AppEvent::OpenWindowsSandboxEnablePrompt {");
  ("src/chatwidget/windows_sandbox_prompts.rs", 193, "BeginWindowsSandboxElevatedSetup", "{", "tx.send(AppEvent::BeginWindowsSandboxElevatedSetup {");
  ("src/chatwidget/windows_sandbox_prompts.rs", 223, "BeginWindowsSandboxLegacySetup", "{", "tx.send(AppEvent::BeginWindowsSandboxLegacySetup {");
  ("src/chatwidget/windows_sandbox_prompts.rs", 243, "Exit", "(", "tx.send(AppEvent::Exit(ExitMode::ShutdownFirst));");
  ("src/chatwidget/windows_sandbox_prompts.rs", 256, "OpenWindowsSandboxFallbackPrompt", "{", "tx.send(AppEvent::OpenWindowsSandboxFallbackPrompt {");
  ("src/chatwidget/working_directory.rs", 62, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(");
  ("src/chatwidget/working_directory.rs", 68, "ChangeWorkingDirectory", "{", "self.app_event_tx.send(AppEvent::ChangeWorkingDirectory {");
  ("src/chatwidget/worktree_picker.rs", 27, "ChooseNewSessionCheckout", "{", ".send(AppEvent::ChooseNewSessionCheckout { name });");
  ("src/chatwidget/worktree_picker.rs", 33, "NewSession", "{", "self.app_event_tx.send(AppEvent::NewSession { name });");
  ("src/chatwidget/worktree_picker.rs", 37, "ForkCurrentSession", "{", ".send(AppEvent::ForkCurrentSession { name });");
  ("src/chatwidget/worktree_picker.rs", 64, "NewSessionInCurrentWorktree", "{", "tx.send(AppEvent::NewSessionInCurrentWorktree {");
  ("src/chatwidget/worktree_picker.rs", 69, "ForkCurrentSession", "{", "tx.send(AppEvent::ForkCurrentSession {");
  ("src/chatwidget/worktree_picker.rs", 87, "StartManagedWorktree", "{", "tx.send(AppEvent::StartManagedWorktree {");
  ("src/chatwidget/worktree_picker.rs", 115, "StartManagedWorktree", "{", "tx.send(AppEvent::StartManagedWorktree {");
  ("src/chatwidget/worktree_picker.rs", 127, "StartManagedWorktree", "{", "tx.send(AppEvent::StartManagedWorktree {");
  ("src/chatwidget/worktree_picker.rs", 140, "BrowseManagedWorktrees", "", "actions: vec![Box::new(|tx| tx.send(AppEvent::BrowseManagedWorktrees))],");
  ("src/chatwidget/worktree_picker.rs", 256, "ShowManagedWorktreeActions", "{", "tx.send(AppEvent::ShowManagedWorktreeActions {");
  ("src/chatwidget/worktree_picker.rs", 279, "ResumeSessionByIdOrName", "(", "Action::Resume(owner) => AppEvent::ResumeSessionByIdOrName(owner.to_string()),");
  ("src/chatwidget/worktree_picker.rs", 280, "CopySelection", "{", "Action::Copy(cwd) => AppEvent::CopySelection {");
  ("src/chatwidget/worktree_picker.rs", 286, "RemoveManagedWorktree", "{", "Action::Remove(root) => AppEvent::RemoveManagedWorktree {");
  ("src/chatwidget/worktree_picker.rs", 304, "ManagedWorktreeAction", "{", "tx.send(AppEvent::ManagedWorktreeAction {");
  ("src/chatwidget/worktree_picker.rs", 324, "ManagedWorktreeAction", "{", "tx.send(AppEvent::ManagedWorktreeAction {");
  ("src/chatwidget/worktree_picker.rs", 341, "ConfirmManagedWorktreeRemoval", "{", "tx.send(AppEvent::ConfirmManagedWorktreeRemoval {");
  ("src/chatwidget/worktree_picker.rs", 383, "ManagedWorktreeAction", "{", "tx.send(AppEvent::ManagedWorktreeAction {");
  ("src/chatwidget.rs", 1211, "EnableFeatureForNewThreads", "(", "tx.send(AppEvent::EnableFeatureForNewThreads(feature));");
  ("src/chatwidget.rs", 1346, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(active));");
  ("src/chatwidget.rs", 1379, "InsertHistoryCell", "(", "self.app_event_tx.send(AppEvent::InsertHistoryCell(active));");
  ("src/chatwidget.rs", 1384, "InsertRecoveredHistoryCell", "{", "AppEvent::InsertRecoveredHistoryCell {");
  ("src/chatwidget.rs", 1389, "InsertHistoryCell", "(", "_ => AppEvent::InsertHistoryCell(cell),");
  ("src/chatwidget.rs", 1614, "Exit", "(", "self.app_event_tx.send(AppEvent::Exit(ExitMode::Immediate));");
  ("src/chatwidget.rs", 1623, "Exit", "(", ".send(AppEvent::Exit(ExitMode::ShutdownFirst));");
  ("src/chatwidget.rs", 1760, "InsertHistoryCell", "(", ".send(AppEvent::InsertHistoryCell(Box::new(cell)));");
  ("src/chatwidget.rs", 1808, "FetchMcpInventory", "", "/// request the app-server fetch via `AppEvent::FetchMcpInventory`.");
  ("src/chatwidget.rs", 1820, "FetchMcpInventory", "{", "self.app_event_tx.send(AppEvent::FetchMcpInventory {");
  ("src/chatwidget.rs", 2100, "CodexOp", "(", "self.app_event_tx.send(AppEvent::CodexOp(op));");
  ("src/chatwidget.rs", 2112, "AppendMessageHistoryEntry", "{", ".send(AppEvent::AppendMessageHistoryEntry { thread_id, text });");
  ("src/chatwidget.rs", 2144, "RefreshPluginMentions", "", "self.app_event_tx.send(AppEvent::RefreshPluginMentions);");
  ("src/chatwidget.rs", 2317, "StopRealtimeConversation", "{", ".send(AppEvent::StopRealtimeConversation { thread_id });");
  ("src/clipboard_copy/worker_tests.rs", 191, "InsertHistoryCell", "(", "if let crate::app_event::AppEvent::InsertHistoryCell(cell) = event {");
  ("src/config_panel/config_panel_tests.rs", 109, "SaveConfigPreference", "(", "AppEvent::SaveConfigPreference(ConfigPreference::Toggle {");
  ("src/config_panel/config_panel_tests.rs", 117, "SaveConfigPreference", "(", "AppEvent::SaveConfigPreference(ConfigPreference::Toggle {");
  ("src/config_panel/config_panel_tests.rs", 153, "SaveConfigPreference", "(", "AppEvent::SaveConfigPreference(ConfigPreference::Toggle {");
  ("src/config_panel/config_panel_tests.rs", 224, "OpenConfigEditor", "(", "AppEvent::OpenConfigEditor(handoff) if handoff.editor == ConfigEditor::Effects");
  ("src/config_panel/config_panel_tests.rs", 246, "OpenConfigEditor", "(", "AppEvent::OpenConfigEditor(handoff) if handoff.editor == ConfigEditor::Theme");
  ("src/config_panel/config_panel_tests.rs", 270, "OpenConfigEditor", "(", "AppEvent::OpenConfigEditor(handoff) if handoff.editor == ConfigEditor::Theme");
  ("src/config_panel/config_panel_tests.rs", 291, "OpenConfigEditor", "(", "AppEvent::OpenConfigEditor(handoff) if handoff.editor == ConfigEditor::Theme");
  ("src/config_panel/config_panel_tests.rs", 306, "OpenConfigEditor", "(", "AppEvent::OpenConfigEditor(handoff)");
  ("src/config_panel/config_panel_tests.rs", 326, "SaveConfigPreference", "(", "AppEvent::SaveConfigPreference(ConfigPreference::SessionPickerLayout(");
  ("src/config_panel/config_panel_tests.rs", 351, "SaveReasoningSummary", "{", "AppEvent::SaveReasoningSummary { backend: saved_backend, summary: ReasoningSummary::Auto } if saved_backend == backend");
  ("src/config_panel/config_panel_tests.rs", 363, "OpenConfigEditor", "(", "AppEvent::OpenConfigEditor(handoff) if handoff.editor == ConfigEditor::MouseScrollSpeed");
  ("src/config_panel/config_panel_tests.rs", 384, "SaveConfigPreference", "(", "let AppEvent::SaveConfigPreference(preference) = rx.try_recv().expect(\"save choice event\")");
  ("src/config_panel/config_panel_tests.rs", 402, "OpenConfigEditor", "(", "AppEvent::OpenConfigEditor(handoff) if handoff.editor == ConfigEditor::CopyOnSelect");
  ("src/config_panel/config_panel_tests.rs", 421, "SaveConfigPreference", "(", "AppEvent::SaveConfigPreference(ConfigPreference::CopyOnSelect(CopyOnSelect::Always))");
  ("src/config_panel/config_panel_tests.rs", 458, "OpenConfigEditor", "(", "AppEvent::OpenConfigEditor(handoff) if handoff.editor == ConfigEditor::RightClickPaste");
  ("src/config_panel/config_panel_tests.rs", 476, "SaveConfigPreference", "(", "AppEvent::SaveConfigPreference(ConfigPreference::RightClickPaste(RightClickPaste::On))");
  ("src/config_panel/config_panel_tests.rs", 502, "SaveConfigPreference", "(", "AppEvent::SaveConfigPreference(ConfigPreference::ResumeDirectory(Some(");
  ("src/config_panel/config_panel_tests.rs", 516, "SaveConfigPreference", "(", "AppEvent::SaveConfigPreference(ConfigPreference::Toggle {");
  ("src/config_panel/config_panel_tests.rs", 540, "SaveConfigPreference", "(", "AppEvent::SaveConfigPreference(ConfigPreference::Toggle {");
  ("src/config_panel/config_panel_tests.rs", 573, "OpenConfigEditor", "(", "let AppEvent::OpenConfigEditor(handoff) = rx.try_recv().expect(\"open editor event\") else {");
  ("src/config_panel/config_panel_tests.rs", 620, "OpenConfigEditor", "(", "AppEvent::OpenConfigEditor(handoff) if handoff.editor == ConfigEditor::TerminalTitle");
  ("src/config_panel/input.rs", 57, "SaveConfigPreference", "(", ".send(AppEvent::SaveConfigPreference(ConfigPreference::Toggle {");
  ("src/config_panel/input.rs", 65, "OpenConfigEditor", "(", "self.app_event_tx.send(AppEvent::OpenConfigEditor(handoff));");
  ("src/config_panel/input.rs", 68, "TestConfigNotification", "", "self.app_event_tx.send(AppEvent::TestConfigNotification);");
  ("src/config_panel/render.rs", 74, "SaveReasoningSummary", "{", "tx.send(AppEvent::SaveReasoningSummary {");
  ("src/config_panel/render.rs", 142, "SaveConfigPreference", "(", "tx.send(AppEvent::SaveConfigPreference(ConfigPreference::Toggle {");
  ("src/config_panel/render.rs", 194, "SaveConfigPreference", "(", "tx.send(AppEvent::SaveConfigPreference(");
  ("src/config_panel/render.rs", 233, "SaveConfigPreference", "(", "tx.send(AppEvent::SaveConfigPreference(");
  ("src/config_panel/render.rs", 272, "SaveConfigPreference", "(", "tx.send(AppEvent::SaveConfigPreference(");
  ("src/config_panel/render.rs", 308, "SaveConfigPreference", "(", "tx.send(AppEvent::SaveConfigPreference(");
  ("src/config_panel/render.rs", 346, "SaveConfigPreference", "(", "tx.send(AppEvent::SaveConfigPreference(");
  ("src/config_panel/render.rs", 396, "SaveConfigPreference", "(", "tx.send(AppEvent::SaveConfigPreference(");
  ("src/copy_input_guard.rs", 11, "TranscriptCopyClosed", "", "self.0.send(AppEvent::TranscriptCopyClosed);");
  ("src/dot/dot_tests.rs", 78, "Dot", "(", "let AppEvent::Dot(super::Event::TypingExpired(id, until)) = events.recv().await.unwrap() else {");
  ("src/dot/dot_tests.rs", 344, "Dot", "(", "matches!(rx.try_recv(), Ok(AppEvent::Dot(crate::dot::Event::React(key,id,Some(emoji)))) if (key,id.as_str(),emoji.as_str()) == (generation,\"confirmed\",\"👩🏽‍💻\"))");
  ("src/dot/dot_tests.rs", 353, "Dot", "(", "matches!(rx.try_recv(), Ok(AppEvent::Dot(crate::dot::Event::React(_, _, Some(e)))) if e == expected),");
  ("src/dot/live.rs", 178, "Dot", "(", "tx.send(AppEvent::Dot(Event::Live(generation, batch)));");
  ("src/dot/live.rs", 180, "Dot", "(", "_ = retry.tick() => tx.send(AppEvent::Dot(Event::Retry(generation))),");
  ("src/dot/reactions.rs", 125, "Dot", "(", "tx.send(AppEvent::Dot(Event::React(");
  ("src/dot/typing.rs", 156, "Dot", "(", "tx.send(AppEvent::Dot(Event::TypingExpired(id, until)));");
  ("src/dynamic_tools.rs", 330, "ResolveCloudTaskRead", "{", "sender.send(AppEvent::ResolveCloudTaskRead {");
  ("src/dynamic_tools.rs", 1454, "DynamicToolResumeFailed", "{", "tx.send(AppEvent::DynamicToolResumeFailed {");
  ("src/dynamic_tools.rs", 1500, "DynamicToolThreadStarted", "{", "app_event_tx.send(AppEvent::DynamicToolThreadStarted {");
  ("src/dynamic_tools_tests.rs", 188, "DynamicToolResumeFailed", "{", "let Some(AppEvent::DynamicToolResumeFailed { thread_id, release, .. }) = events.recv().await else {");
  ("src/dynamic_tools_tests.rs", 237, "DynamicToolThreadStarted", "{", "let AppEvent::DynamicToolThreadStarted { registered, .. } = events.try_recv().unwrap()");
  ("src/dynamic_tools_tests.rs", 248, "DynamicToolResumeFailed", "{", "let Some(AppEvent::DynamicToolResumeFailed {");
  ("src/dynamic_tools_tests.rs", 428, "DynamicToolResumeFailed", "{", "let Some(AppEvent::DynamicToolResumeFailed { thread_id, release, .. }) = event else {");
  ("src/file_search.rs", 4, "StartFileSearch", "(", "//! `AppEvent::StartFileSearch(query)`. This manager owns a single");
  ("src/file_search.rs", 126, "FileSearchResult", "{", "self.app_tx.send(AppEvent::FileSearchResult {");
  ("src/keymap_setup/capture.rs", 184, "KeymapCaptured", "{", "self.app_event_tx.send(AppEvent::KeymapCaptured {");
  ("src/keymap_setup/capture_tests.rs", 138, "KeymapCaptured", "{", "let AppEvent::KeymapCaptured {");
  ("src/keymap_setup/capture_tests.rs", 182, "KeymapCaptured", "{", "let AppEvent::KeymapCaptured { key, .. } =");
  ("src/keymap_setup/capture_tests.rs", 218, "OpenKeymapCapture", "{", "let AppEvent::OpenKeymapCapture {");
  ("src/keymap_setup/capture_tests.rs", 305, "KeymapCaptured", "{", "let AppEvent::KeymapCaptured { key, .. } = rx.try_recv().expect(\"replacement captured\")");
  ("src/keymap_setup/capture_tests.rs", 352, "KeymapCaptured", "{", "let AppEvent::KeymapCaptured { key, .. } = rx.try_recv().expect(\"supported shortcut\")");
  ("src/keymap_setup/capture_tests.rs", 371, "KeymapCaptured", "{", "let AppEvent::KeymapCaptured { key, .. } = rx.try_recv().expect(\"visible replacement\")");
  ("src/keymap_setup/menu_tests.rs", 83, "OpenKeymapCapture", "{", "Ok(AppEvent::OpenKeymapCapture {");
  ("src/keymap_setup/picker.rs", 339, "OpenKeymapDebug", "", "tx.send(AppEvent::OpenKeymapDebug);");
  ("src/keymap_setup/picker.rs", 426, "OpenKeymapActionMenu", "{", "tx.send(AppEvent::OpenKeymapActionMenu {");
  ("src/keymap_setup.rs", 102, "OpenKeymapCapture", "{", "tx.send(AppEvent::OpenKeymapCapture {");
  ("src/keymap_setup.rs", 200, "OpenKeymapReplaceBindingMenu", "{", "tx.send(AppEvent::OpenKeymapReplaceBindingMenu {");
  ("src/keymap_setup.rs", 276, "OpenKeymapActionMenu", "{", "tx.send(AppEvent::OpenKeymapActionMenu {");
  ("src/keymap_setup.rs", 318, "KeymapCleared", "{", "tx.send(AppEvent::KeymapCleared {");
  ("src/keymap_setup.rs", 1633, "OpenKeymapCapture", "{", "let AppEvent::OpenKeymapCapture {");
  ("src/keymap_setup.rs", 1656, "KeymapCaptured", "{", "let AppEvent::KeymapCaptured {");
  ("src/keymap_setup.rs", 1727, "KeymapCleared", "{", "let AppEvent::KeymapCleared { context, action } =");
  ("src/open_in_codex.rs", 120, "OpenModelSidebarDocument", "{", ".try_send_scoped(AppEvent::OpenModelSidebarDocument {");
  ("src/permission_discovery.rs", 93, "PermissionProfilesLoaded", "{", "tx.send(AppEvent::PermissionProfilesLoaded {");
  ("src/permission_discovery.rs", 164, "PermissionProfilesLoaded", "{", "tx.send(AppEvent::PermissionProfilesLoaded { request_id, result });");
  ("src/permission_discovery_tests.rs", 131, "PermissionProfilesLoaded", "{", "let AppEvent::PermissionProfilesLoaded { result, .. } = rx.recv().await.unwrap() else {");
  ("src/permission_discovery_tests.rs", 211, "PermissionProfilesLoaded", "{", "let AppEvent::PermissionProfilesLoaded { result, .. } = rx.recv().await.unwrap() else {");
  ("src/pets/picker.rs", 70, "PetPreviewRequested", "{", "tx.send(AppEvent::PetPreviewRequested {");
  ("src/pets/picker.rs", 98, "PetDisabled", "", "tx.send(AppEvent::PetDisabled);");
  ("src/pets/picker.rs", 102, "PetSelected", "{", "tx.send(AppEvent::PetSelected {");
  ("src/recap/mod.rs", 82, "YearRecap", "(", "actions: vec![Box::new(|tx| tx.send(AppEvent::YearRecap(Action::Replay)))],");
  ("src/recap/mod.rs", 142, "YearRecap", "(", "tx.send(AppEvent::YearRecap(Action::Ready { offer }));");
  ("src/recap/mod.rs", 168, "YearRecap", "(", "actions: vec![Box::new(|tx| tx.send(AppEvent::YearRecap(Action::Watch)))],");
  ("src/recap/mod.rs", 173, "YearRecap", "(", "actions: vec![Box::new(|tx| tx.send(AppEvent::YearRecap(Action::Dismiss)))],");
  ("src/recap/recap_tests.rs", 40, "YearRecap", "(", "Ok(AppEvent::YearRecap(Action::Dismiss))");
  ("src/recap/recap_tests.rs", 47, "YearRecap", "(", "Ok(AppEvent::YearRecap(Action::Watch))");
  ("src/recap/recap_tests.rs", 83, "YearRecap", "(", "Ok(AppEvent::YearRecap(Action::Replay))");
  ("src/security_setup.rs", 117, "SecuritySetupLoaded", "{", "tx.send(AppEvent::SecuritySetupLoaded {");
  ("src/system_sleep/linux_tests.rs", 87, "SystemSleep", "", "assert!(matches!(events.try_recv(), Ok(AppEvent::SystemSleep)));");
  ("src/system_sleep/linux_tests.rs", 95, "SystemSleep", "", "assert!(matches!(events.try_recv(), Ok(AppEvent::SystemSleep)));");
  ("src/system_sleep/linux_tests.rs", 117, "SystemSleep", "", "assert!(matches!(events.try_recv(), Ok(AppEvent::SystemSleep)));");
  ("src/system_sleep/linux_tests.rs", 137, "SystemSleep", "", "assert!(matches!(events.try_recv(), Ok(AppEvent::SystemSleep)));");
  ("src/system_sleep/macos.rs", 136, "SystemSleep", "", "let _ = state.sender.send(AppEvent::SystemSleep);");
  ("src/system_sleep/macos_tests.rs", 25, "SystemSleep", "", "assert!(matches!(events.try_recv(), Ok(AppEvent::SystemSleep)));");
  ("src/system_sleep.rs", 51, "SystemSleep", "", "let _ = state.sender.send(AppEvent::SystemSleep);");
  ("src/system_sleep.rs", 84, "SystemSleep", "", "let _ = state.sender.send(AppEvent::SystemSleep);");
  ("src/task_mentions.rs", 140, "TaskSearchResult", "{", "app_event_tx.send(AppEvent::TaskSearchResult {");
  ("src/task_mentions_tests.rs", 146, "TaskSearchResult", "{", "let AppEvent::TaskSearchResult { query, matches, .. } = event else {");
  ("src/task_mentions_tests.rs", 174, "TaskSearchResult", "{", "let Some(AppEvent::TaskSearchResult {");
  ("src/task_mentions_tests.rs", 223, "TaskSearchResult", "{", "matches!(event, AppEvent::TaskSearchResult { matches, .. } if matches == vec![expected])");
  ("src/task_mentions_tests.rs", 250, "TaskSearchResult", "{", "assert!(matches!(page, Some(AppEvent::TaskSearchResult { matches, .. }) if matches.is_empty()));");
  ("src/task_mentions_tests.rs", 283, "TaskSearchResult", "{", "Some(AppEvent::TaskSearchResult { matches, .. }) if matches.is_empty()");
  ("src/theme_picker.rs", 11, "SyntaxThemeSelected", "", "//! - **Persist on confirm:** the `AppEvent::SyntaxThemeSelected` action persists");
  ("src/theme_picker.rs", 357, "SyntaxThemeSelected", "{", "tx.send(AppEvent::SyntaxThemeSelected {");
  ("src/theme_picker.rs", 377, "SyntaxThemePreviewed", "", "tx.send(AppEvent::SyntaxThemePreviewed);");
  ("src/theme_picker.rs", 387, "SyntaxThemePreviewed", "", "tx.send(AppEvent::SyntaxThemePreviewed);");
  ("src/theme_picker_model_tests.rs", 54, "SyntaxThemePreviewed", "", "AppEvent::SyntaxThemePreviewed");
  ("src/theme_picker_model_tests.rs", 90, "SyntaxThemeSelected", "{", "matches!(rx.try_recv().unwrap(), AppEvent::SyntaxThemeSelected { name: selected } if selected == name)");
  ("src/theme_picker_model_tests.rs", 95, "SyntaxThemePreviewed", "", "AppEvent::SyntaxThemePreviewed");
  ("src/transcript_view/copy_mode_tests.rs", 445, "TranscriptCopyClosed", "", "Ok(crate::app_event::AppEvent::TranscriptCopyClosed)");
  ("src/transcript_view/copy_mode_tests.rs", 491, "TranscriptCopyClosed", "", "Ok(crate::app_event::AppEvent::TranscriptCopyClosed)");
  ("src/worktree_browser.rs", 114, "ManagedWorktreesLoaded", "{", "tx.send(AppEvent::ManagedWorktreesLoaded { request, result });");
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
   Upstream chatwidget/safety_recourse/metadata.rs
   valid_text (lines 188-191) trims with Rust str::trim
   (Unicode White_Space) and bounds chars().count(), and
   the suggestion gates (lines 143-173) trim label and
   prompt the same way, key labels by trim().to_lowercase(),
   reject labels containing char::is_control (Cc, incl.
   U+0080..U+009F) or U+2028/U+2029, and bound the trimmed
   prompt at 1,000 bytes.  The replica used OCaml
   String.trim (ASCII only) and byte length in valid_text,
   ASCII trim/lowercase in the offered gate, and a byte
   control test missing C1 controls and the line/paragraph
   separators its own comment promised.  Now
   Codex_empty_goal_realtime_recourse_status_cd_surface
   trims via Codex_markdown_table_render.trim_whitespace,
   counts codepoints, folds the label key via
   Codex_nucleo_fold.fold_string, and rejects Cc plus
   U+2028/U+2029.  Working spinner, approval overlay and
   bottom-pane semantics untouched. *)
let safety_recourse_pin =
  let nbsp = "\xc2\xa0" in
  let ideo = "\xe3\x80\x80" in
  let module R =
    Codex_empty_goal_realtime_recourse_status_cd_surface
  in
  (not (R.valid_text (nbsp ^ ideo) ~max_chars:80))
  && R.valid_text (ideo ^ "hi" ^ nbsp) ~max_chars:80
  && R.valid_text
       (String.concat ""
          (List.init 80 (fun _ -> "\xc3\xa9")))
       ~max_chars:80
  && (not
        (R.valid_text
           (String.concat ""
              (List.init 81 (fun _ -> "\xc3\xa9")))
           ~max_chars:80))
  && (not
        (R.recourse_suggestion_hard_valid ~label:"ok"
           ~prompt:nbsp ~seen_prompts:[]))
  && (not
        (R.recourse_suggestion_hard_valid ~label:"ok"
           ~prompt:(ideo ^ "hello" ^ nbsp)
           ~seen_prompts:[ "hello" ]))
  && R.recourse_suggestion_offered ~domain:"Cyber"
       ~label:"Try another approach" ~prompt:"hello"
       ~label_count:1 ~is_reply_form:false
       ~has_tool_mention:false
  && (not
        (R.recourse_suggestion_offered ~domain:"Cyber"
           ~label:("bad\xe2\x80\xa8label") ~prompt:"hello"
           ~label_count:1 ~is_reply_form:false
           ~has_tool_mention:false))
  && (not
        (R.recourse_suggestion_offered ~domain:"Cyber"
           ~label:("bad\xc2\x85label") ~prompt:"hello"
           ~label_count:1 ~is_reply_form:false
           ~has_tool_mention:false))
  && (not
        (R.recourse_suggestion_offered ~domain:"Cyber"
           ~label:"ok" ~prompt:(nbsp ^ "!ls")
           ~label_count:1 ~is_reply_form:false
           ~has_tool_mention:false))
  && (not
        (R.recourse_suggestion_offered ~domain:"Cyber"
           ~label:(ideo ^ "Enable Daybreak" ^ nbsp)
           ~prompt:"hello" ~label_count:1
           ~is_reply_form:false ~has_tool_mention:false))

let app_event_composer_submission_worktree_browser_pin =
  List.length embodied_entries = 799
  && count_form Struct_payload = 445
  && count_form Tuple_payload = 236
  && count_form Unit_or_reference = 118
  && List.length distinct_files = 91
  && count_variant "InsertHistoryCell" = 84
  && count_variant "RefreshThreadUsage" = 52
  && (match embodied_entries with
      | (path, line, variant, head, _) :: _ ->
          path = "src/chatwidget/tests/composer_submission.rs"
          && line = 942 && variant = "SubmitThreadOp"
          && head = "{"
      | [] -> false)
  && (match List.nth embodied_entries 798 with
      | path, line, variant, head, _ ->
          path = "src/worktree_browser.rs" && line = 114
          && variant = "ManagedWorktreesLoaded"
          && head = "{"
      | exception _ -> false)
  && List.for_all
       (fun (_, _, variant, _, _) ->
         Codex_app_event.is_variant variant)
       embodied_entries
  && safety_recourse_pin
