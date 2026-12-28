(* Completeness round 47 (2026-12-25), protocol line:
   inherent-method body question occurrence
   registry, residual cluster.  The question ([?])
   lens of the round-38 body occurrence census
   holds 961 occurrences; round 42 bodied the
   state crate (642) and this round bodies the
   rest whole -- 319 occurrences in 155 inherent
   bodies over 52 files (rollout 94,
   utils/path-uri 62, protocol 53, prompts 33,
   utils/json-equality 33, history 22,
   app-server-protocol 13, utils/absolute-path 5,
   utils/model-facing-id 4; recorder.rs 42 leads,
   the busiest body Json::compare_fields
   propagates 15 times).  With this registry the
   question lens is complete: 642 + 319 = 961,
   and with the residual if cluster bodied in the
   same round the primary body occurrences
   remaining are 0 of 5,457.  Every occurrence is
   registered with crate, file, occurrence line,
   method line, self type, method name, keyword,
   form, and the operand expression plus its [?]
   verbatim (whitespace outside string literals
   collapsed, comments removed); the operand is
   the expression the [?] applies to, bounded by
   the enclosing statement, argument, field, block
   or operator position.  The keyword records the
   error family of the enclosing callable -- the
   method, or the closure or async block the site
   sits in where that differs: question_option
   156, question_io 104, question_result 52 (a
   custom Result<T, E>), question_serde_json 6,
   and question_macro_repetition 1, the
   macro_rules optional-repetition [?] in
   ClientRequest::serialization_scope, which the
   lens counts but which propagates nothing.
   The form is operand/continuation: operand
   method_call 209, call 63, await 24, field 16,
   ident 2, double 2 (the [??] sites round 42
   noted sit outside state), reference 1,
   match_block 1, macro_fragment 1; continuation
   semicolon 171, chain 75, comma 24, close_paren
   20, close_brace 12, open_brace 10, else 2,
   question 2, comparison 2, operator 1.
   Semantics in
   codex_inherent_body_question_residual_surface.ml;
   counts in
   codex_inherent_body_question_residual_census.ml.
   ococ overlap registered only; nothing reused. *)

(* crate, file, occurrence line, method line, self
   type, method name, keyword, form, text. *)
type body_question_residual_entry =
  string * string * int * int * string * string
  * string * string * string

let entries : body_question_residual_entry list =
  [
    ("protocol", "src/agent_path.rs", 31, 30, "AgentPath", "from_string", "question_result", "call/semicolon", "validate_absolute_path(path.as_str())?");
    ("protocol", "src/agent_path.rs", 55, 54, "AgentPath", "join", "question_result", "call/semicolon", "validate_agent_name(agent_name)?");
    ("protocol", "src/agent_path.rs", 70, 59, "AgentPath", "resolve", "question_result", "call/semicolon", "validate_relative_reference(reference)?");
    ("protocol", "src/error.rs", 828, 827, "UnexpectedResponseError", "extract_error_message", "question_option", "method_call/semicolon", "serde_json::from_str::<serde_json::Value>(&self.body).ok()?");
    ("protocol", "src/error.rs", 832, 827, "UnexpectedResponseError", "extract_error_message", "question_option", "method_call/semicolon", "json .get(\"error\") .and_then(|error| error.get(\"message\")) .and_then(serde_json::Value::as_str)?");
    ("protocol", "src/legacy_events.rs", 510, 509, "FileChangeItem", "as_legacy_end_event", "question_option", "method_call/semicolon", "self.status.clone()?");
    ("protocol", "src/legacy_events.rs", 570, 546, "McpToolCallItem", "as_legacy_end_event", "question_option", "field/comma", "self.duration?");
    ("protocol", "src/mcp.rs", 460, 459, "Tool", "from_mcp_value", "question_result", "call/chain", "serde_json::from_value::<ToolSerde>(value)?");
    ("protocol", "src/mcp.rs", 466, 465, "Resource", "from_mcp_value", "question_result", "call/chain", "serde_json::from_value::<ResourceSerde>(value)?");
    ("protocol", "src/mcp.rs", 472, 471, "ResourceTemplate", "from_mcp_value", "question_result", "call/chain", "serde_json::from_value::<ResourceTemplateSerde>(value)?");
    ("protocol", "src/models.rs", 178, 166, "FileSystemPermissions", "as_legacy_permissions", "question_option", "method_call/semicolon", "path.to_abs_path().ok()?");
    ("protocol", "src/models.rs", 782, 776, "PermissionProfile", "to_legacy_sandbox_policy_template", "question_io", "method_call/semicolon", "self .file_system_sandbox_policy() .to_legacy_sandbox_policy_with_projection( self.network_sandbox_policy(), LegacySandboxPolicyProjection::Template, )?");
    ("protocol", "src/models/executed_tool_calls.rs", 597, 571, "ToolResultBody", "from_mcp_result", "question_option", "method_call/semicolon", "block[\"text\"] .as_str() .filter(|text| text.len() <= MAX_TOOL_RESULT_BYTES)?");
    ("protocol", "src/models/executed_tool_calls.rs", 610, 571, "ToolResultBody", "from_mcp_result", "question_option", "method_call/semicolon", "to_json_string_bounded(&body, MAX_TOOL_RESULT_BYTES).ok()?");
    ("protocol", "src/models/mcp_content.rs", 70, 68, "McpToolOutput", "from_content_block", "question_serde_json", "call/open_brace", "McpContent::deserialize(block)?");
    ("protocol", "src/models/mcp_content.rs", 92, 68, "McpToolOutput", "from_content_block", "question_serde_json", "call/close_paren", "serde_json::to_string(block)?");
    ("protocol", "src/models/mcp_content.rs", 101, 100, "FunctionCallOutputContentItem", "from_mcp_content_block", "question_serde_json", "call/open_brace", "McpToolOutput::from_content_block(block)?");
    ("protocol", "src/permissions.rs", 506, 497, "ReadDenyMatcher", "build", "question_result", "method_call/semicolon", "AbsolutePathBuf::from_absolute_path(cwd) .map_err(|err| format!(\"invalid read-deny cwd: {err}\"))?");
    ("protocol", "src/permissions.rs", 517, 497, "ReadDenyMatcher", "build", "question_result", "method_call/semicolon", "file_system_sandbox_policy .prepare_deny_read_matcher(&context, invalid_glob_behavior)?");
    ("protocol", "src/permissions.rs", 1208, 1206, "FileSystemSandboxPolicy", "local_read_path_matcher", "question_result", "call/comma", "ReadDenyMatcher::try_new_for_local_paths(self, cwd)?");
    ("protocol", "src/permissions.rs", 2029, 1762, "FileSystemSandboxPolicy", "writable_roots", "question_option", "method_call/semicolon", "entry .path .as_path() .strip_prefix(raw_root.as_path()) .ok()?");
    ("protocol", "src/permissions.rs", 2083, 1762, "FileSystemSandboxPolicy", "writable_roots", "question_io", "call/semicolon", "protect_metadata_symlink_targets( &mut roots, projection, is_source, inherited.chain(boundaries.cloned()), )?");
    ("protocol", "src/permissions.rs", 2114, 1762, "FileSystemSandboxPolicy", "writable_roots", "question_io", "method_call/open_brace", "!matching.can_write_path(&PathUri::from_abs_path(&root.root))?");
    ("protocol", "src/permissions.rs", 2309, 2269, "FileSystemSandboxPolicy", "to_legacy_sandbox_policy_with_projection", "question_io", "method_call/open_brace", "entry.legacy_writable_path()?");
    ("protocol", "src/permissions.rs", 2479, 2478, "FileSystemSandboxPolicy", "semantic_signature", "question_io", "method_call/semicolon", "self.resolve_for_enforcement(cwd, FileSystemPolicyProjection::Native)?");
    ("protocol", "src/permissions/deny_read_validator.rs", 40, 31, "DenyReadValidator", "new", "question_result", "method_call/semicolon", "has_context_read_denials(required, context) .then(|| { required .prepare_deny_read_matcher(context, InvalidDenyReadGlobBehavior::ReturnError) }) .transpose()?");
    ("protocol", "src/permissions/enforcement.rs", 180, 134, "FileSystemSandboxPolicy", "resolve_roots", "question_io", "method_call/semicolon", "self.writable_roots(cwd, &entries, matching, resolution)?");
    ("protocol", "src/permissions/local_aliases.rs", 40, 38, "LocalPolicyContext", "new", "question_option", "method_call/close_paren", "AbsolutePathBuf::from_absolute_path(cwd).ok()?");
    ("protocol", "src/permissions/local_aliases.rs", 95, 69, "FileSystemSandboxPolicy", "prepare_local_matching", "question_io", "method_call/chain", "root.to_abs_path()?");
    ("protocol", "src/permissions/local_aliases.rs", 102, 69, "FileSystemSandboxPolicy", "prepare_local_matching", "question_io", "method_call/semicolon", "root.to_abs_path()? .normalize_system_aliases() .map_err(|error| { io::Error::new( error.kind(), format!(\"failed to normalize {root}: {error}\"), ) })?");
    ("protocol", "src/permissions/local_aliases.rs", 121, 116, "LocalFileSystemPolicyMatcher<'_>", "can_write_path", "question_io", "method_call/semicolon", "path.to_abs_path()?");
    ("protocol", "src/permissions/local_aliases.rs", 126, 116, "LocalFileSystemPolicyMatcher<'_>", "can_write_path", "question_io", "method_call/semicolon", "root.to_abs_path()?");
    ("protocol", "src/permissions/local_aliases.rs", 127, 116, "LocalFileSystemPolicyMatcher<'_>", "can_write_path", "question_io", "call/else", "normalize_metadata_case_alias(&native_path, &root)?");
    ("protocol", "src/permissions/local_aliases.rs", 138, 116, "LocalFileSystemPolicyMatcher<'_>", "can_write_path", "question_io", "method_call/comma", "&path.to_abs_path()?");
    ("protocol", "src/permissions/local_aliases.rs", 138, 116, "LocalFileSystemPolicyMatcher<'_>", "can_write_path", "question_io", "call/open_brace", "normalize_metadata_case_alias(&path.to_abs_path()?, &root)?");
    ("protocol", "src/permissions/local_aliases.rs", 149, 116, "LocalFileSystemPolicyMatcher<'_>", "can_write_path", "question_io", "method_call/close_brace", "self.with_path(path, |path| -> io::Result<bool> { let writable = self.matching.can_write_path(path); #[cfg(target_os = \"macos\")] if writable && !self.matching.has_full_disk_write_access() { let native_path = path.to_abs_path()?; for root in self.matching.writable_paths() { if root.is_opaque() { continue; } let root = root.to_abs_path()?; let Some(candidate) = normalize_metadata_case_alias(&native_path, &root)? else { continue; }; let mut policy = self.matching.policy.as_ref().clone(); for entry in &mut policy.entries { if let FileSystemPath::Path { path } = &mut entry.path && let Some(normalized) = normalize_metadata_case_alias(&path.to_abs_path()?, &root)? { *path = PathUri::from(normalized); } } if !policy.can_write_path(&PathUri::from(candidate), &self.matching.context) { return Ok(false); } } } Ok(writable) })?");
    ("protocol", "src/permissions/local_aliases.rs", 160, 157, "LocalFileSystemPolicyMatcher<'_>", "with_path", "question_io", "method_call/chain", "path.to_abs_path()?");
    ("protocol", "src/permissions/local_aliases.rs", 164, 157, "LocalFileSystemPolicyMatcher<'_>", "with_path", "question_io", "method_call/comma", "path.to_abs_path()? .normalize_system_aliases() .map_err(|error| { io::Error::new(error.kind(), format!(\"failed to normalize {path}: {error}\")) })?");
    ("protocol", "src/permissions/path_access.rs", 98, 93, "PathAccessMatcher<'a>", "matching_rule", "question_option", "field/semicolon", "entry.depth?");
    ("protocol", "src/permissions/path_access.rs", 143, 125, "PathAccessMatcher<'a>", "metadata_write_denial", "question_option", "method_call/semicolon", "protected_metadata .iter() .find(|(root, _)| path.starts_with(root))?");
    ("protocol", "src/permissions/protected_targets.rs", 202, 191, "super::FileSystemSandboxPolicy", "resolve_for_seatbelt", "question_io", "method_call/semicolon", "self.resolve_roots( cwd, super::RootResolution::Policy { projection: FileSystemPolicyProjection::PreserveMutableRoots, scratch, }, )?");
    ("protocol", "src/permissions/protected_targets.rs", 206, 191, "super::FileSystemSandboxPolicy", "resolve_for_seatbelt", "question_io", "method_call/semicolon", "path.normalize_system_aliases()?");
    ("protocol", "src/permissions/protected_targets.rs", 210, 191, "super::FileSystemSandboxPolicy", "resolve_for_seatbelt", "question_io", "call/open_brace", "protected_link_paths(path.into_path_buf(), None)?");
    ("protocol", "src/permissions/protected_targets.rs", 233, 191, "super::FileSystemSandboxPolicy", "resolve_for_seatbelt", "question_io", "method_call/semicolon", "logical.strip_prefix(prefix).map_err(io::Error::other)?");
    ("protocol", "src/permissions/protected_targets.rs", 236, 191, "super::FileSystemSandboxPolicy", "resolve_for_seatbelt", "question_io", "call/close_paren", "AbsolutePathBuf::from_absolute_path( physical.as_path().join(suffix), )?");
    ("protocol", "src/permissions/protected_targets.rs", 256, 191, "super::FileSystemSandboxPolicy", "resolve_for_seatbelt", "question_io", "method_call/semicolon", "root.normalize_system_aliases()?");
    ("protocol", "src/permissions/target.rs", 33, 26, "ReadDenyMatcher", "try_new_with_context", "question_result", "call/semicolon", "validate_context_paths(policy, context)?");
    ("protocol", "src/permissions/target.rs", 35, 26, "ReadDenyMatcher", "try_new_with_context", "question_result", "method_call/semicolon", "policy.prepare_deny_read_matcher(context, InvalidDenyReadGlobBehavior::ReturnError)?");
    ("protocol", "src/permissions/target.rs", 189, 184, "FileSystemSandboxPolicy", "validate_managed_deny_read", "question_result", "call/chain", "DenyReadValidator::new(required, context)?");
    ("protocol", "src/protocol.rs", 1805, 1794, "EventMsg", "guardian_command_start", "question_option", "method_call/comma", "assessment.target_item_id.as_deref()?");
    ("protocol", "src/response_item_id.rs", 56, 53, "OptionalWireItemId", "deserialize", "question_result", "call/chain", "<Self as Deserialize>::deserialize(deserializer)?");
    ("protocol", "src/session_id.rs", 28, 26, "SessionId", "from_string", "question_result", "call/comma", "Uuid::parse_str(s)?");
    ("protocol", "src/thread_id.rs", 43, 41, "ThreadId", "from_string", "question_result", "call/comma", "Uuid::parse_str(s)?");
    ("history", "src/heartbeat.rs", 88, 75, "Heartbeat<'a>", "parse", "question_option", "method_call/semicolon", "text.strip_prefix(\"<heartbeat>\\n  <automation_id>\")?");
    ("history", "src/heartbeat.rs", 89, 75, "Heartbeat<'a>", "parse", "question_option", "method_call/semicolon", "text.split_once(\"</automation_id>\\n  <current_time_iso>\")?");
    ("history", "src/heartbeat.rs", 90, 75, "Heartbeat<'a>", "parse", "question_option", "method_call/semicolon", "text.split_once(\"</current_time_iso>\\n  <instructions>\\n\")?");
    ("history", "src/heartbeat.rs", 91, 75, "Heartbeat<'a>", "parse", "question_option", "method_call/semicolon", "text.strip_suffix(\"\\n  </instructions>\\n</heartbeat>\")?");
    ("history", "src/initial_context_ids.rs", 29, 19, "InitialHistory", "initialize_context_ids", "question_option", "method_call/chain", "checkpoint.window_id.as_ref()?");
    ("history", "src/initial_context_ids.rs", 34, 19, "InitialHistory", "initialize_context_ids", "question_option", "method_call/chain", "meta.meta.context_window.as_ref()?");
    ("history", "src/lib.rs", 299, 298, "ResponseItemEnvelope", "validated_realtime_handoff", "question_option", "method_call/chain", "self.metadata.as_ref()?");
    ("history", "src/lib.rs", 299, 298, "ResponseItemEnvelope", "validated_realtime_handoff", "question_option", "method_call/semicolon", "self.metadata.as_ref()?.realtime_handoff.as_deref()?");
    ("history", "src/lib.rs", 320, 319, "ResponseItemEnvelope", "realtime_handoff_item", "question_option", "method_call/semicolon", "self.validated_realtime_handoff()?");
    ("history", "src/lib.rs", 327, 319, "ResponseItemEnvelope", "realtime_handoff_item", "question_option", "method_call/chain", "self.item.turn_id()?");
    ("history", "src/lib.rs", 330, 319, "ResponseItemEnvelope", "realtime_handoff_item", "question_option", "method_call/chain", "self.item.id()?");
    ("history", "src/lib.rs", 338, 337, "ResponseItemEnvelope", "realtime_session_input_item", "question_option", "method_call/chain", "self.metadata.as_ref()?");
    ("history", "src/lib.rs", 338, 337, "ResponseItemEnvelope", "realtime_session_input_item", "question_option", "method_call/semicolon", "self.metadata.as_ref()?.realtime_session_input.as_ref()?");
    ("history", "src/lib.rs", 377, 376, "ResponseItemEnvelope", "child_retention", "question_option", "method_call/semicolon", "self.metadata.as_ref()?");
    ("history", "src/lib.rs", 532, 527, "RolloutItem", "realtime_observed_at_ms", "question_option", "method_call/chain", "envelope .metadata .as_ref()?");
    ("history", "src/lib.rs", 539, 527, "RolloutItem", "realtime_observed_at_ms", "question_option", "method_call/chain", "envelope .metadata .as_ref()?");
    ("history", "src/lib.rs", 824, 823, "InitialHistory", "get_resumed_session_sources", "question_option", "method_call/semicolon", "self.get_resumed_session_meta()?");
    ("history", "src/retained_context.rs", 216, 203, "MessageRetention", "saved", "question_option", "method_call/chain", "item .retained_context .as_ref()?");
    ("history", "src/retained_context.rs", 221, 203, "MessageRetention", "saved", "question_option", "method_call/close_brace", "items.iter().rev().find_map(|item| match item { RolloutItem::EventMsg { event: EventMsg::ThreadSettingsApplied(event), .. } if event.thread_id == Some(thread_id) => Some( event .thread_settings .guardian_retention .map(|policy| Self { thread_id, policy }), ), RolloutItem::Compacted(item) => item .retained_context .as_ref()? .message_retention .filter(|retention| retention.thread_id == thread_id) .map(Some), _ => None, })?");
    ("history", "src/retained_source.rs", 42, 39, "Ordered<RetainedUserMessage>", "source", "question_option", "method_call/comma", "self.value.message_id.clone()?");
    ("history", "src/retained_source.rs", 46, 39, "Ordered<RetainedUserMessage>", "source", "question_option", "method_call/comma", "self.revision.clone()?");
    ("history", "src/retained_source.rs", 86, 72, "RetainedContext", "source", "question_option", "method_call/chain", "entries .iter() .find(|entry| std::ptr::eq(&entry.value, message))?");
    ("rollout", "src/compression.rs", 242, 241, "RolloutFile", "from_path", "question_option", "method_call/semicolon", "path.file_name().and_then(|name| name.to_str())?");
    ("rollout", "src/compression.rs", 243, 241, "RolloutFile", "from_path", "question_option", "call/chain", "file_name::parse_rollout_file_name(file_name)?");
    ("rollout", "src/compression.rs", 306, 288, "RolloutLineReader", "next_line", "question_io", "method_call/semicolon", "tokio::task::spawn_blocking(move || (reader.next().transpose(), reader)) .await .map_err(|err| { failure_source = ReadFailureSource::TaskJoin; io::Error::other(err) })?");
    ("rollout", "src/compression.rs", 330, 325, "RolloutLineReader", "find_map", "question_io", "await/open_brace", "self.next_line().await?");
    ("rollout", "src/compression.rs", 339, 325, "RolloutLineReader", "find_map", "question_io", "reference/close_paren", "&line?");
    ("rollout", "src/compression/read_diagnostics.rs", 47, 39, "DiagnosticDecoder", "new", "question_io", "call/comma", "zstd::stream::read::Decoder::new(source)?");
    ("rollout", "src/image_envelope.rs", 46, 42, "Image<'a>", "token", "question_serde_json", "call/semicolon", "serde_json::to_string(&Image { pointer: \"\", ..*self })?");
    ("rollout", "src/image_envelope.rs", 57, 50, "Image<'a>", "parse", "question_io", "call/semicolon", "serde_json::from_str(json)?");
    ("rollout", "src/images.rs", 46, 42, "ImageRepresentation", "inline_parts", "question_option", "method_call/operator", "value.find(',')?");
    ("rollout", "src/images.rs", 76, 75, "RolloutImage<'a>", "digest", "question_io", "call/chain", "Image::parse(self.value, self.representation)?");
    ("rollout", "src/list.rs", 711, 706, "ThreadItem", "filesystem_sort_key", "question_option", "method_call/chain", "self.path.file_name()?");
    ("rollout", "src/list.rs", 711, 706, "ThreadItem", "filesystem_sort_key", "question_option", "method_call/close_paren", "self.path.file_name()?.to_str()?");
    ("rollout", "src/list.rs", 711, 706, "ThreadItem", "filesystem_sort_key", "question_option", "call/semicolon", "parse_timestamp_uuid_from_filename(self.path.file_name()?.to_str()?)?");
    ("rollout", "src/list.rs", 715, 706, "ThreadItem", "filesystem_sort_key", "question_option", "method_call/semicolon", "self.updated_at.as_deref().or(self.created_at.as_deref())?");
    ("rollout", "src/list.rs", 716, 706, "ThreadItem", "filesystem_sort_key", "question_option", "method_call/close_brace", "OffsetDateTime::parse(updated_at, &Rfc3339).ok()?");
    ("rollout", "src/list.rs", 723, 706, "ThreadItem", "filesystem_sort_key", "question_option", "method_call/semicolon", "self .recency_at .as_deref() .or(self.updated_at.as_deref()) .or(self.created_at.as_deref())?");
    ("rollout", "src/list.rs", 724, 706, "ThreadItem", "filesystem_sort_key", "question_option", "method_call/close_brace", "OffsetDateTime::parse(recency_at, &Rfc3339).ok()?");
    ("rollout", "src/list.rs", 732, 731, "ThreadItem", "filesystem_cursor", "question_option", "method_call/semicolon", "self.filesystem_sort_key(sort_key)?");
    ("rollout", "src/ordinal.rs", 40, 35, "RolloutOrdinalState", "current", "question_io", "method_call/semicolon", "(*next) .ok_or_else(|| io::Error::other(\"paginated rollout record ordinal overflow\"))?");
    ("rollout", "src/recorder.rs", 643, 557, "RolloutRecorder", "list_threads_with_db_fallback", "question_io", "await/close_brace", "list_threads_from_files_asc( codex_home, scan_size, cursor, sort_key, file_config, search_term, ) .await?");
    ("rollout", "src/recorder.rs", 654, 557, "RolloutRecorder", "list_threads_with_db_fallback", "question_io", "await/close_brace", "list_threads_from_files_desc( codex_home, page_size.saturating_mul(2), cursor, sort_key, file_config, search_term, ) .await?");
    ("rollout", "src/recorder.rs", 917, 844, "RolloutRecorder", "find_latest_thread_path", "question_io", "await/semicolon", "get_threads( codex_home, page_size, cursor.as_ref(), sort_key, allowed_sources, model_providers, cwd_filter.as_ref().map(std::slice::from_ref), default_provider, ) .await?");
    ("rollout", "src/recorder.rs", 984, 951, "RolloutRecorder", "new_inner", "question_io", "call/semicolon", "precompute_new_rollout_path(config, conversation_id, rollout_id_override)?");
    ("rollout", "src/recorder.rs", 992, 951, "RolloutRecorder", "new_inner", "question_io", "method_call/semicolon", "started_at .to_offset(time::UtcOffset::UTC) .format(timestamp_format) .map_err(|e| IoError::other(format!(\"failed to format timestamp: {e}\")))?");
    ("rollout", "src/recorder.rs", 1045, 951, "RolloutRecorder", "new_inner", "question_io", "await/semicolon", "open_rollout_for_append(path.as_path(), writer_lock.clone()).await?");
    ("rollout", "src/recorder.rs", 1049, 951, "RolloutRecorder", "new_inner", "question_io", "await/close_paren", "rollout_image_owner(path.as_path()).await?");
    ("rollout", "src/recorder.rs", 1063, 951, "RolloutRecorder", "new_inner", "question_io", "call/comma", "rollout_directories_to_sync(&path)?");
    ("rollout", "src/recorder.rs", 1134, 1124, "RolloutRecorder", "unpersisted_session_meta", "question_io", "method_call/semicolon", "self.tx .send(RolloutCmd::ReadUnpersistedSessionMeta { ack }) .await .map_err(IoError::other)?");
    ("rollout", "src/recorder.rs", 1165, 1156, "RolloutRecorder", "persist", "question_io", "method_call/semicolon", "self.tx .send(RolloutCmd::Persist { ack: tx }) .await .map_err(|e| { self.writer_task.terminal_failure().unwrap_or_else(|| { IoError::other(format!(\"failed to queue rollout persist: {e}\")) }) })?");
    ("rollout", "src/recorder.rs", 1170, 1156, "RolloutRecorder", "persist", "question_io", "method_call/close_brace", "rx.await.map_err(|e| { self.writer_task.terminal_failure().unwrap_or_else(|| { IoError::other(format!(\"failed waiting for rollout persist: {e}\")) }) })?");
    ("rollout", "src/recorder.rs", 1186, 1177, "RolloutRecorder", "flush", "question_io", "method_call/semicolon", "self.tx .send(RolloutCmd::Flush { ack: tx }) .await .map_err(|e| { self.writer_task.terminal_failure().unwrap_or_else(|| { IoError::other(format!(\"failed to queue rollout flush: {e}\")) }) })?");
    ("rollout", "src/recorder.rs", 1191, 1177, "RolloutRecorder", "flush", "question_io", "method_call/close_brace", "rx.await.map_err(|e| { self.writer_task .terminal_failure() .unwrap_or_else(|| IoError::other(format!(\"failed waiting for rollout flush: {e}\"))) })?");
    ("rollout", "src/recorder.rs", 1198, 1195, "RolloutRecorder", "load_rollout_items", "question_io", "await/semicolon", "Self::load_stored_items(path).await?");
    ("rollout", "src/recorder.rs", 1199, 1195, "RolloutRecorder", "load_rollout_items", "question_io", "await/semicolon", "Self::hydrate_recorded_images(path, &mut items).await?");
    ("rollout", "src/recorder.rs", 1215, 1204, "RolloutRecorder", "hydrate_recorded_images", "question_io", "method_call/question", "tokio::task::spawn_blocking(move || canonical_rollout_path(&path)) .await .map_err(IoError::other)?");
    ("rollout", "src/recorder.rs", 1215, 1204, "RolloutRecorder", "hydrate_recorded_images", "question_io", "double/semicolon", "tokio::task::spawn_blocking(move || canonical_rollout_path(&path)) .await .map_err(IoError::other)??");
    ("rollout", "src/recorder.rs", 1216, 1204, "RolloutRecorder", "hydrate_recorded_images", "question_io", "await/semicolon", "rollout_image_owner(&canonical).await?");
    ("rollout", "src/recorder.rs", 1218, 1204, "RolloutRecorder", "hydrate_recorded_images", "question_io", "await/semicolon", "crate::images::restore_fields(source_home_for_path(&canonical), owner, images).await?");
    ("rollout", "src/recorder.rs", 1233, 1223, "RolloutRecorder", "load_stored_items", "question_io", "ident/semicolon", "line?");
    ("rollout", "src/recorder.rs", 1254, 1223, "RolloutRecorder", "load_stored_items", "question_io", "call/semicolon", "reject_unknown_thread_history_mode(&value)?");
    ("rollout", "src/recorder.rs", 1292, 1291, "RolloutRecorder", "get_rollout_history", "question_io", "await/semicolon", "Self::load_rollout_items(path).await?");
    ("rollout", "src/recorder.rs", 1294, 1291, "RolloutRecorder", "get_rollout_history", "question_io", "method_call/semicolon", "thread_id .ok_or_else(|| IoError::other(\"failed to parse thread ID from rollout file\"))?");
    ("rollout", "src/recorder.rs", 1319, 1312, "RolloutRecorder", "shutdown", "question_io", "method_call/question", "rx_done.await.map_err(|e| { self.writer_task.terminal_failure().unwrap_or_else(|| { IoError::other(format!(\"failed waiting for rollout shutdown: {e}\")) }) })?");
    ("rollout", "src/recorder.rs", 1319, 1312, "RolloutRecorder", "shutdown", "question_io", "double/comma", "rx_done.await.map_err(|e| { self.writer_task.terminal_failure().unwrap_or_else(|| { IoError::other(format!(\"failed waiting for rollout shutdown: {e}\")) }) })??");
    ("rollout", "src/recorder.rs", 1353, 1345, "RolloutRecorder", "wait_for_exit", "question_io", "method_call/semicolon", "handle.await.map_err(IoError::other)?");
    ("rollout", "src/recorder.rs", 2022, 2018, "RolloutWriterState", "flush", "question_io", "await/semicolon", "self.write_pending_with_recovery(\"flush\").await?");
    ("rollout", "src/recorder.rs", 2026, 2018, "RolloutWriterState", "flush", "question_io", "await/semicolon", "writer.file.sync_data().await?");
    ("rollout", "src/recorder.rs", 2030, 2018, "RolloutWriterState", "flush", "question_io", "await/chain", "tokio::fs::File::open(directory).await?");
    ("rollout", "src/recorder.rs", 2030, 2018, "RolloutWriterState", "flush", "question_io", "await/semicolon", "tokio::fs::File::open(directory).await?.sync_all().await?");
    ("rollout", "src/recorder.rs", 2099, 2092, "RolloutWriterState", "ensure_writer_open", "question_io", "call/semicolon", "rollout_directories_to_sync(&self.rollout_path)?");
    ("rollout", "src/recorder.rs", 2101, 2092, "RolloutWriterState", "ensure_writer_open", "question_io", "call/semicolon", "open_log_file(self.rollout_path.as_path())?");
    ("rollout", "src/recorder.rs", 2119, 2109, "RolloutWriterState", "write_session_meta_if_needed", "question_io", "await/semicolon", "write_session_meta( self.writer.as_mut(), &mut self.ordinal_state, session_meta, git_info, ) .await?");
    ("rollout", "src/recorder.rs", 2128, 2127, "RolloutWriterState", "write_pending_once", "question_io", "await/semicolon", "self.ensure_writer_open().await?");
    ("rollout", "src/recorder.rs", 2129, 2127, "RolloutWriterState", "write_pending_once", "question_io", "await/semicolon", "self.write_session_meta_if_needed().await?");
    ("rollout", "src/recorder.rs", 2151, 2127, "RolloutWriterState", "write_pending_once", "question_io", "method_call/semicolon", "self.ordinal_state.current()?");
    ("rollout", "src/recorder.rs", 2166, 2127, "RolloutWriterState", "write_pending_once", "question_io", "await/semicolon", "writer.write_rollout_item(item, ordinal).await?");
    ("rollout", "src/recorder.rs", 2338, 2328, "JsonlWriter", "write_rollout_item", "question_io", "method_call/semicolon", "OffsetDateTime::now_utc() .format(timestamp_format) .map_err(|e| IoError::other(format!(\"failed to format timestamp: {e}\")))?");
    ("rollout", "src/recorder.rs", 2346, 2328, "JsonlWriter", "write_rollout_item", "question_io", "call/close_brace", "serde_json::to_string(&RolloutLineRef { timestamp, ordinal, item: rollout_item, })?");
    ("rollout", "src/recorder.rs", 2352, 2328, "JsonlWriter", "write_rollout_item", "question_io", "call/close_brace", "crate::images::envelope::encode(crate::RolloutLine { timestamp, ordinal, item: rollout_item.clone(), })?");
    ("rollout", "src/recorder.rs", 2355, 2328, "JsonlWriter", "write_rollout_item", "question_io", "await/semicolon", "self.file.write_all(json.as_bytes()).await?");
    ("rollout", "src/recorder.rs", 2356, 2328, "JsonlWriter", "write_rollout_item", "question_io", "await/semicolon", "self.file.flush().await?");
    ("rollout", "src/reverse_jsonl_scanner.rs", 38, 37, "ReverseJsonlScanner<R>", "new", "question_io", "method_call/semicolon", "reader.seek(SeekFrom::End(0))?");
    ("rollout", "src/reverse_jsonl_scanner.rs", 47, 46, "ReverseJsonlScanner<R>", "new_at", "question_io", "method_call/semicolon", "reader.seek(SeekFrom::End(0))?");
    ("rollout", "src/reverse_jsonl_scanner.rs", 108, 93, "ReverseJsonlScanner<R>", "scan_next_with", "question_io", "method_call/semicolon", "usize::try_from(self.next_chunk_end.min(READ_CHUNK_SIZE as u64)) .map_err(io::Error::other)?");
    ("rollout", "src/reverse_jsonl_scanner.rs", 110, 93, "ReverseJsonlScanner<R>", "scan_next_with", "question_io", "method_call/semicolon", "self.reader.seek(SeekFrom::Start(self.next_chunk_end))?");
    ("rollout", "src/reverse_jsonl_scanner.rs", 111, 93, "ReverseJsonlScanner<R>", "scan_next_with", "question_io", "method_call/semicolon", "self.reader.read_exact(&mut self.chunk[..read_size])?");
    ("rollout", "src/rollout_file_name.rs", 40, 39, "RolloutFileName", "parse", "question_option", "call/semicolon", "compression::parse_rollout_file_name(name)?");
    ("rollout", "src/rollout_file_name.rs", 41, 39, "RolloutFileName", "parse", "question_option", "method_call/chain", "name.strip_prefix(\"rollout-\")?");
    ("rollout", "src/rollout_file_name.rs", 41, 39, "RolloutFileName", "parse", "question_option", "method_call/semicolon", "name.strip_prefix(\"rollout-\")?.strip_suffix(\".jsonl\")?");
    ("rollout", "src/rollout_file_name.rs", 42, 39, "RolloutFileName", "parse", "question_option", "method_call/semicolon", "core.get(..19)?");
    ("rollout", "src/rollout_file_name.rs", 43, 39, "RolloutFileName", "parse", "question_option", "method_call/comparison", "core.get(19..20)?");
    ("rollout", "src/rollout_file_name.rs", 46, 39, "RolloutFileName", "parse", "question_option", "method_call/semicolon", "core.get(20..)?");
    ("rollout", "src/rollout_file_name.rs", 48, 39, "RolloutFileName", "parse", "question_option", "method_call/semicolon", "ThreadId::from_string(thread_id).ok()?");
    ("rollout", "src/rollout_file_name.rs", 49, 39, "RolloutFileName", "parse", "question_option", "method_call/semicolon", "RolloutId::from_string(rollout_id).ok()?");
    ("rollout", "src/rollout_file_name.rs", 53, 39, "RolloutFileName", "parse", "question_option", "method_call/chain", "PrimitiveDateTime::parse(timestamp, format) .ok()?");
    ("rollout", "src/rollout_file_name.rs", 65, 62, "RolloutFileName", "render", "question_result", "method_call/semicolon", "self.timestamp.format(format)?");
    ("rollout", "src/rollout_reference_index.rs", 103, 91, "RolloutReferenceIndex", "scan_paths", "question_io", "await/else", "entries.next_entry().await?");
    ("rollout", "src/rollout_reference_index.rs", 107, 91, "RolloutReferenceIndex", "scan_paths", "question_io", "await/semicolon", "entry.file_type().await?");
    ("rollout", "src/search/snippet_matcher.rs", 37, 33, "RolloutSnippetMatcher<'a>", "compiled_patterns", "question_io", "call/close_paren", "json_escaped_search_term(self.search_term)?");
    ("rollout", "src/search/snippet_matcher.rs", 37, 33, "RolloutSnippetMatcher<'a>", "compiled_patterns", "question_io", "call/comma", "case_insensitive_literal_regex(json_escaped_search_term(self.search_term)?)?");
    ("rollout", "src/search/snippet_matcher.rs", 38, 33, "RolloutSnippetMatcher<'a>", "compiled_patterns", "question_io", "call/comma", "case_insensitive_literal_regex(self.search_term)?");
    ("rollout", "src/search/snippet_matcher.rs", 45, 44, "RolloutSnippetMatcher<'a>", "first_match", "question_io", "await/semicolon", "compression::open_rollout_line_reader(path).await?");
    ("rollout", "src/search/snippet_matcher.rs", 47, 44, "RolloutSnippetMatcher<'a>", "first_match", "question_io", "method_call/close_paren", "self.compiled_patterns()?");
    ("rollout", "src/writer_lock.rs", 47, 46, "WriterLockCoordinator", "acquire", "question_io", "method_call/semicolon", "self.open_coordination()?");
    ("rollout", "src/writer_lock.rs", 60, 46, "WriterLockCoordinator", "acquire", "question_io", "call/semicolon", "Self::wait_for_coordination(|| file.try_lock_shared())?");
    ("rollout", "src/writer_lock.rs", 71, 67, "WriterLockCoordinator", "try_acquire_for_repair", "question_io", "method_call/semicolon", "self.open_coordination()?");
    ("rollout", "src/writer_lock.rs", 72, 67, "WriterLockCoordinator", "try_acquire_for_repair", "question_io", "method_call/semicolon", "file.try_lock_shared()?");
    ("rollout", "src/writer_lock.rs", 93, 76, "WriterLockCoordinator", "acquire_thread_lock", "question_io", "method_call/semicolon", "OpenOptions::new() .read(true) .write(true) .create(true) .truncate(false) .open(&path) .map_err(|err| { io::Error::other(format!( \"failed to open thread writer lock {}: {err}\", path.display() )) })?");
    ("rollout", "src/writer_lock.rs", 125, 121, "WriterLockCoordinator", "try_acquire_for_publication", "question_io", "method_call/semicolon", "self.lock_coordination()?");
    ("rollout", "src/writer_lock.rs", 139, 138, "WriterLockCoordinator", "open_coordination", "question_io", "call/semicolon", "fs::create_dir_all(&self.directory)?");
    ("rollout", "src/writer_lock.rs", 149, 148, "WriterLockCoordinator", "lock_coordination", "question_io", "method_call/semicolon", "self.open_coordination()?");
    ("rollout", "src/writer_lock.rs", 150, 148, "WriterLockCoordinator", "lock_coordination", "question_io", "call/semicolon", "Self::wait_for_coordination(|| file.try_lock())?");
    ("rollout", "src/writer_lock.rs", 176, 175, "WriterLockCoordinator", "remove_stale_thread_locks", "question_io", "call/open_brace", "fs::read_dir(&self.directory)?");
    ("rollout", "src/writer_lock.rs", 177, 175, "WriterLockCoordinator", "remove_stale_thread_locks", "question_io", "ident/semicolon", "entry?");
    ("prompts", "src/model_messages.rs", 170, 169, "ResolvedModelMessages<'a>", "history", "question_option", "field/chain", "self.catalog_messages?");
    ("prompts", "src/model_messages.rs", 170, 169, "ResolvedModelMessages<'a>", "history", "question_option", "method_call/chain", "self.catalog_messages?.tools.as_ref()?");
    ("prompts", "src/model_messages.rs", 175, 174, "ResolvedModelMessages<'a>", "notes", "question_option", "field/chain", "self.catalog_messages?");
    ("prompts", "src/model_messages.rs", 175, 174, "ResolvedModelMessages<'a>", "notes", "question_option", "method_call/chain", "self.catalog_messages?.tools.as_ref()?");
    ("prompts", "src/model_messages.rs", 182, 179, "ResolvedModelMessages<'a>", "context_management", "question_option", "field/chain", "self.catalog_messages?");
    ("prompts", "src/model_messages.rs", 184, 179, "ResolvedModelMessages<'a>", "context_management", "question_option", "method_call/chain", "self.catalog_messages? .tools .as_ref()?");
    ("prompts", "src/model_messages.rs", 197, 196, "ResolvedModelMessages<'a>", "send_message_to_user_async", "question_option", "field/chain", "self.catalog_messages?");
    ("prompts", "src/model_messages.rs", 199, 196, "ResolvedModelMessages<'a>", "send_message_to_user_async", "question_option", "method_call/chain", "self.catalog_messages? .tools .as_ref()?");
    ("prompts", "src/model_messages.rs", 215, 214, "ResolvedModelMessages<'a>", "request_user_input_async_parameters_override", "question_option", "field/chain", "self.catalog_messages?");
    ("prompts", "src/model_messages.rs", 217, 214, "ResolvedModelMessages<'a>", "request_user_input_async_parameters_override", "question_option", "method_call/chain", "self.catalog_messages? .tools .as_ref()?");
    ("prompts", "src/model_messages.rs", 219, 214, "ResolvedModelMessages<'a>", "request_user_input_async_parameters_override", "question_option", "method_call/chain", "self.catalog_messages? .tools .as_ref()? .send_user_message_async .as_ref()?");
    ("prompts", "src/model_messages.rs", 227, 226, "ResolvedModelMessages<'a>", "multi_agent_tool_description_override", "question_option", "method_call/chain", "self.multi_agent_tool(tool_name)?");
    ("prompts", "src/model_messages.rs", 232, 231, "ResolvedModelMessages<'a>", "multi_agent_tool_parameters_override", "question_option", "method_call/chain", "self.multi_agent_tool(tool_name)?");
    ("prompts", "src/model_messages.rs", 238, 235, "ResolvedModelMessages<'a>", "multi_agent_tool", "question_option", "method_call/chain", "self.catalog_messages .and_then(|messages| messages.tools.as_ref()) .and_then(|tools| tools.multi_agent.as_ref())?");
    ("prompts", "src/model_messages.rs", 244, 243, "ResolvedModelMessages<'a>", "mcp_resources", "question_option", "field/chain", "self.catalog_messages?");
    ("prompts", "src/model_messages.rs", 246, 243, "ResolvedModelMessages<'a>", "mcp_resources", "question_option", "method_call/chain", "self.catalog_messages? .tools .as_ref()?");
    ("prompts", "src/model_messages.rs", 286, 285, "ResolvedModelMessages<'a>", "indirect_description_prefixes", "question_option", "field/chain", "self.catalog_messages?");
    ("prompts", "src/model_messages.rs", 288, 285, "ResolvedModelMessages<'a>", "indirect_description_prefixes", "question_option", "method_call/chain", "self.catalog_messages? .tools .as_ref()?");
    ("prompts", "src/model_messages.rs", 297, 294, "ResolvedModelMessages<'a>", "functions_namespace_functions_description_prefixes", "question_option", "field/chain", "self.catalog_messages?");
    ("prompts", "src/model_messages.rs", 299, 294, "ResolvedModelMessages<'a>", "functions_namespace_functions_description_prefixes", "question_option", "method_call/chain", "self.catalog_messages? .tools .as_ref()?");
    ("prompts", "src/model_messages.rs", 315, 314, "ResolvedModelMessages<'a>", "code_mode", "question_option", "field/chain", "self.catalog_messages?");
    ("prompts", "src/model_messages.rs", 315, 314, "ResolvedModelMessages<'a>", "code_mode", "question_option", "method_call/chain", "self.catalog_messages?.tools.as_ref()?");
    ("prompts", "src/model_messages.rs", 320, 319, "ResolvedModelMessages<'a>", "code_mode_wait_description_override", "question_option", "method_call/chain", "self.code_mode()?");
    ("prompts", "src/model_messages.rs", 320, 319, "ResolvedModelMessages<'a>", "code_mode_wait_description_override", "question_option", "method_call/chain", "self.code_mode()?.wait.as_ref()?");
    ("prompts", "src/model_messages.rs", 325, 324, "ResolvedModelMessages<'a>", "code_mode_wait_parameters_override", "question_option", "method_call/chain", "self.code_mode()?");
    ("prompts", "src/model_messages.rs", 325, 324, "ResolvedModelMessages<'a>", "code_mode_wait_parameters_override", "question_option", "method_call/chain", "self.code_mode()?.wait.as_ref()?");
    ("prompts", "src/model_messages.rs", 332, 330, "ResolvedModelMessages<'a>", "intelligent_ui_instructions", "question_option", "field/chain", "self.catalog_messages?");
    ("prompts", "src/model_messages.rs", 339, 338, "ResolvedModelMessages<'a>", "persistent_turn_budget", "question_option", "field/chain", "self.catalog_messages?");
    ("prompts", "src/model_messages.rs", 351, 350, "ResolvedModelMessages<'a>", "async_compaction_framing", "question_option", "field/chain", "self.catalog_messages?");
    ("prompts", "src/model_messages.rs", 351, 350, "ResolvedModelMessages<'a>", "async_compaction_framing", "question_option", "method_call/semicolon", "self.catalog_messages?.async_compaction.as_ref()?");
    ("prompts", "src/model_messages.rs", 352, 350, "ResolvedModelMessages<'a>", "async_compaction_framing", "question_option", "method_call/semicolon", "messages.before_suffix.as_deref()?");
    ("prompts", "src/model_messages.rs", 353, 350, "ResolvedModelMessages<'a>", "async_compaction_framing", "question_option", "method_call/semicolon", "messages.after_suffix.as_deref()?");
    ("prompts", "src/model_messages/plugins.rs", 61, 60, "ResolvedModelMessages<'a>", "plugin_messages", "question_option", "field/chain", "self.catalog_messages?");
    ("utils/absolute-path", "src/lib.rs", 62, 59, "AbsolutePathBuf", "from_absolute_path", "question_io", "call/close_paren", "absolutize::absolutize(expanded.as_ref())?");
    ("utils/absolute-path", "src/lib.rs", 82, 81, "AbsolutePathBuf", "current_dir", "question_io", "call/close_paren", "std::env::current_dir()?");
    ("utils/absolute-path", "src/lib.rs", 94, 87, "AbsolutePathBuf", "relative_to_current_dir", "question_io", "call/comma", "std::env::current_dir()?");
    ("utils/absolute-path", "src/system_aliases.rs", 24, 12, "AbsolutePathBuf", "normalize_system_aliases", "question_io", "call/semicolon", "dunce::canonicalize(top_level)?");
    ("utils/absolute-path", "src/system_aliases.rs", 28, 12, "AbsolutePathBuf", "normalize_system_aliases", "question_io", "method_call/semicolon", "self .as_path() .strip_prefix(top_level) .map_err(io::Error::other)?");
    ("utils/json-equality", "src/lib.rs", 117, 115, "Json<'a>", "take_key", "question_option", "method_call/chain", "keys.next()?");
    ("utils/json-equality", "src/lib.rs", 117, 115, "Json<'a>", "take_key", "question_option", "method_call/semicolon", "keys.next()?.ok()?");
    ("utils/json-equality", "src/lib.rs", 120, 115, "Json<'a>", "take_key", "question_option", "method_call/chain", "self.text[keys.byte_offset()..] .trim_ascii_start() .strip_prefix(':')?");
    ("utils/json-equality", "src/lib.rs", 127, 126, "Json<'a>", "take_value", "question_option", "method_call/open_brace", "self.text.as_bytes().first()?");
    ("utils/json-equality", "src/lib.rs", 129, 126, "Json<'a>", "take_value", "question_option", "method_call/semicolon", "brackets(&self.text[1..]).next()?");
    ("utils/json-equality", "src/lib.rs", 133, 126, "Json<'a>", "take_value", "question_option", "method_call/semicolon", "self.spans.first()?");
    ("utils/json-equality", "src/lib.rs", 140, 126, "Json<'a>", "take_value", "question_option", "method_call/chain", "values.next()?");
    ("utils/json-equality", "src/lib.rs", 140, 126, "Json<'a>", "take_value", "question_option", "method_call/chain", "values.next()?.ok()?");
    ("utils/json-equality", "src/lib.rs", 158, 152, "Json<'a>", "compare", "question_option", "method_call/semicolon", "remaining_depth.checked_sub(1)?");
    ("utils/json-equality", "src/lib.rs", 160, 152, "Json<'a>", "compare", "question_option", "method_call/comma", "self.text.as_bytes().first()?");
    ("utils/json-equality", "src/lib.rs", 161, 152, "Json<'a>", "compare", "question_option", "method_call/comma", "other.text.as_bytes().first()?");
    ("utils/json-equality", "src/lib.rs", 167, 152, "Json<'a>", "compare", "question_option", "method_call/chain", "left.take_value()?");
    ("utils/json-equality", "src/lib.rs", 167, 152, "Json<'a>", "compare", "question_option", "method_call/comma", "right.take_value()?");
    ("utils/json-equality", "src/lib.rs", 167, 152, "Json<'a>", "compare", "question_option", "method_call/semicolon", "left.take_value()?.compare(right.take_value()?, depth)?");
    ("utils/json-equality", "src/lib.rs", 172, 152, "Json<'a>", "compare", "question_option", "method_call/semicolon", "serde_json::from_str(self.text).ok()?");
    ("utils/json-equality", "src/lib.rs", 173, 152, "Json<'a>", "compare", "question_option", "method_call/semicolon", "serde_json::from_str(other.text).ok()?");
    ("utils/json-equality", "src/lib.rs", 177, 152, "Json<'a>", "compare", "question_option", "call/comparison", "decimal_parts(self.text)?");
    ("utils/json-equality", "src/lib.rs", 177, 152, "Json<'a>", "compare", "question_option", "call/close_paren", "decimal_parts(other.text)?");
    ("utils/json-equality", "src/lib.rs", 187, 185, "Json<'a>", "compare_fields", "question_option", "method_call/semicolon", "self.take_key()?");
    ("utils/json-equality", "src/lib.rs", 188, 185, "Json<'a>", "compare_fields", "question_option", "method_call/semicolon", "other.take_key()?");
    ("utils/json-equality", "src/lib.rs", 190, 185, "Json<'a>", "compare_fields", "question_option", "method_call/chain", "self.take_value()?");
    ("utils/json-equality", "src/lib.rs", 190, 185, "Json<'a>", "compare_fields", "question_option", "method_call/comma", "other.take_value()?");
    ("utils/json-equality", "src/lib.rs", 190, 185, "Json<'a>", "compare_fields", "question_option", "method_call/semicolon", "self.take_value()?.compare(other.take_value()?, depth)?");
    ("utils/json-equality", "src/lib.rs", 194, 185, "Json<'a>", "compare_fields", "question_option", "method_call/close_paren", "other.take_value()?");
    ("utils/json-equality", "src/lib.rs", 197, 185, "Json<'a>", "compare_fields", "question_option", "method_call/comma", "other.take_key()?");
    ("utils/json-equality", "src/lib.rs", 197, 185, "Json<'a>", "compare_fields", "question_option", "method_call/close_paren", "other.take_value()?");
    ("utils/json-equality", "src/lib.rs", 203, 185, "Json<'a>", "compare_fields", "question_option", "method_call/chain", "self.take_value()?");
    ("utils/json-equality", "src/lib.rs", 203, 185, "Json<'a>", "compare_fields", "question_option", "method_call/comma", "fields.remove(&key)?");
    ("utils/json-equality", "src/lib.rs", 203, 185, "Json<'a>", "compare_fields", "question_option", "method_call/semicolon", "self.take_value()?.compare(fields.remove(&key)?, depth)?");
    ("utils/json-equality", "src/lib.rs", 205, 185, "Json<'a>", "compare_fields", "question_option", "method_call/semicolon", "self.take_key()?");
    ("utils/json-equality", "src/lib.rs", 206, 185, "Json<'a>", "compare_fields", "question_option", "method_call/chain", "self.take_value()?");
    ("utils/json-equality", "src/lib.rs", 206, 185, "Json<'a>", "compare_fields", "question_option", "method_call/comma", "fields.remove(&key)?");
    ("utils/json-equality", "src/lib.rs", 206, 185, "Json<'a>", "compare_fields", "question_option", "method_call/semicolon", "self.take_value()?.compare(fields.remove(&key)?, depth)?");
    ("utils/path-uri", "src/api_path_string.rs", 93, 92, "LegacyAppPathString", "from_path_uri_exact", "question_option", "method_call/semicolon", "Self::from_path_uri(path, convention).ok()?");
    ("utils/path-uri", "src/api_path_string.rs", 94, 92, "LegacyAppPathString", "from_path_uri_exact", "question_option", "method_call/semicolon", "native.to_path_uri(convention).ok()?");
    ("utils/path-uri", "src/api_path_string.rs", 96, 92, "LegacyAppPathString", "from_path_uri_exact", "question_option", "method_call/chain", "parsed .relative_path_from(path)?");
    ("utils/path-uri", "src/api_path_string.rs", 103, 102, "LegacyAppPathString", "from_inferred_path_uri_exact", "question_option", "method_call/close_paren", "path.infer_path_convention()?");
    ("utils/path-uri", "src/api_path_string.rs", 152, 143, "LegacyAppPathString", "resolve_against", "question_result", "method_call/semicolon", "cwd.infer_path_convention().ok_or_else(|| { LegacyAppPathStringError::MissingBaseConvention { cwd: cwd.to_string(), } })?");
    ("utils/path-uri", "src/api_path_string.rs", 160, 143, "LegacyAppPathString", "resolve_against", "question_result", "method_call/semicolon", "user_home_dir.ok_or_else(|| LegacyAppPathStringError::MissingHomeDirectory { path: path.to_string(), })?");
    ("utils/path-uri", "src/api_path_string.rs", 163, 143, "LegacyAppPathString", "resolve_against", "question_result", "method_call/close_paren", "home.join(suffix.trim_start_matches(|separator| { separator == '/' || is_windows && separator == '\\\\' }))?");
    ("utils/path-uri", "src/api_path_string.rs", 172, 143, "LegacyAppPathString", "resolve_against", "question_result", "method_call/close_paren", "cwd.join(path)?");
    ("utils/path-uri", "src/api_path_string.rs", 179, 143, "LegacyAppPathString", "resolve_against", "question_result", "method_call/close_paren", "cwd.join(path)?");
    ("utils/path-uri", "src/config_path.rs", 20, 14, "PathUri", "resolve_config_path", "question_result", "call/chain", "Self::resolve_config_path_uri(input, convention, base, user_home_dir)?");
    ("utils/path-uri", "src/config_path.rs", 32, 26, "PathUri", "resolve_config_path_uri", "question_result", "call/semicolon", "Self::validate_config_path_text(input, convention)?");
    ("utils/path-uri", "src/config_path.rs", 38, 26, "PathUri", "resolve_config_path_uri", "question_result", "method_call/semicolon", "user_home_dir.ok_or_else(|| LegacyAppPathStringError::MissingHomeDirectory { path: input.to_string(), })?");
    ("utils/path-uri", "src/config_path.rs", 39, 26, "PathUri", "resolve_config_path_uri", "question_result", "method_call/semicolon", "home.validate_config_path(convention)?");
    ("utils/path-uri", "src/config_path.rs", 41, 26, "PathUri", "resolve_config_path_uri", "question_result", "method_call/semicolon", "home.validate_glob_directory(convention)?");
    ("utils/path-uri", "src/config_path.rs", 43, 26, "PathUri", "resolve_config_path_uri", "question_result", "method_call/close_brace", "path.resolve_against(home, Some(home))?");
    ("utils/path-uri", "src/config_path.rs", 48, 26, "PathUri", "resolve_config_path_uri", "question_result", "method_call/semicolon", "base.ok_or(error)?");
    ("utils/path-uri", "src/config_path.rs", 49, 26, "PathUri", "resolve_config_path_uri", "question_result", "method_call/semicolon", "base.validate_config_path(convention)?");
    ("utils/path-uri", "src/config_path.rs", 51, 26, "PathUri", "resolve_config_path_uri", "question_result", "method_call/semicolon", "base.validate_glob_directory(convention)?");
    ("utils/path-uri", "src/config_path.rs", 53, 26, "PathUri", "resolve_config_path_uri", "question_result", "method_call/close_brace", "path.resolve_against(base, None)?");
    ("utils/path-uri", "src/config_path.rs", 57, 26, "PathUri", "resolve_config_path_uri", "question_result", "method_call/semicolon", "resolved.validate_config_path(convention)?");
    ("utils/path-uri", "src/config_path.rs", 59, 26, "PathUri", "resolve_config_path_uri", "question_result", "method_call/close_paren", "resolved.join(\".\")?");
    ("utils/path-uri", "src/config_path.rs", 68, 64, "PathUri", "to_config_path_string", "question_result", "call/chain", "LegacyAppPathString::from_path_uri(self, convention)?");
    ("utils/path-uri", "src/config_path.rs", 82, 78, "PathUri", "validate_glob_directory", "question_result", "method_call/semicolon", "self.validate_config_path(convention)?");
    ("utils/path-uri", "src/config_path.rs", 83, 78, "PathUri", "validate_glob_directory", "question_result", "call/chain", "LegacyAppPathString::from_path_uri(self, convention)?");
    ("utils/path-uri", "src/config_path.rs", 115, 94, "PathUri", "validate_config_path", "question_result", "call/chain", "LegacyAppPathString::from_path_uri(self, convention)?");
    ("utils/path-uri", "src/environment_path_uri.rs", 39, 35, "EnvironmentPathUri", "new", "question_result", "method_call/semicolon", "path.into_file_link()?");
    ("utils/path-uri", "src/lib.rs", 116, 115, "PathUri", "parse", "question_result", "call/chain", "Url::parse(uri)?");
    ("utils/path-uri", "src/lib.rs", 125, 121, "PathUri", "parse_link_path", "question_result", "method_call/semicolon", "unc .split_once('/') .ok_or(InvalidReference(\"missing UNC share\"))?");
    ("utils/path-uri", "src/lib.rs", 137, 121, "PathUri", "parse_link_path", "question_result", "call/semicolon", "Url::parse(&format!(\"file:/{text}\"))?");
    ("utils/path-uri", "src/lib.rs", 144, 121, "PathUri", "parse_link_path", "question_result", "call/semicolon", "Self::try_from(url)?");
    ("utils/path-uri", "src/lib.rs", 155, 153, "PathUri", "check_file_link_target", "question_result", "call/semicolon", "windows::check_file_access(self)?");
    ("utils/path-uri", "src/lib.rs", 164, 161, "PathUri", "into_file_link", "question_result", "method_call/semicolon", "self .lexical_depth() .ok_or(InvalidReference(\"ambiguous file path\"))?");
    ("utils/path-uri", "src/lib.rs", 246, 239, "PathUri", "from_absolute_native_path", "question_option", "match_block/semicolon", "match convention { PathConvention::Posix => parse_posix_path(path), PathConvention::Windows => parse_windows_path(path), }?");
    ("utils/path-uri", "src/lib.rs", 271, 269, "PathUri", "from_host_native_path", "question_io", "method_call/semicolon", "AbsolutePathBuf::from_absolute_path_checked(path) .map_err(|err| io::Error::new(io::ErrorKind::InvalidInput, err))?");
    ("utils/path-uri", "src/lib.rs", 279, 276, "PathUri", "for_file_link", "question_option", "method_call/semicolon", "Self::from_host_native_path(path).ok()?");
    ("utils/path-uri", "src/lib.rs", 285, 276, "PathUri", "for_file_link", "question_option", "method_call/semicolon", "path.to_str()?");
    ("utils/path-uri", "src/lib.rs", 294, 276, "PathUri", "for_file_link", "question_option", "call/chain", "parse_windows_path(name)?");
    ("utils/path-uri", "src/lib.rs", 294, 276, "PathUri", "for_file_link", "question_option", "method_call/semicolon", "parse_windows_path(name)?.into_file_link().ok()?");
    ("utils/path-uri", "src/lib.rs", 295, 276, "PathUri", "for_file_link", "question_option", "method_call/semicolon", "uri.check_file_link_target().ok()?");
    ("utils/path-uri", "src/lib.rs", 321, 318, "PathUri", "windows_identity_path_bytes", "question_option", "method_call/chain", "self.0.path_segments()?");
    ("utils/path-uri", "src/lib.rs", 398, 392, "PathUri", "basename", "question_option", "method_call/chain", "self.0 .path_segments()?");
    ("utils/path-uri", "src/lib.rs", 417, 412, "PathUri", "parent", "question_option", "method_call/semicolon", "self.infer_path_convention()?");
    ("utils/path-uri", "src/lib.rs", 424, 412, "PathUri", "parent", "question_option", "method_call/chain", "self .0 .path_segments()?");
    ("utils/path-uri", "src/lib.rs", 487, 483, "PathUri", "overlaps", "question_option", "method_call/semicolon", "self.lexical_depth()?");
    ("utils/path-uri", "src/lib.rs", 488, 483, "PathUri", "overlaps", "question_option", "method_call/semicolon", "other.lexical_depth()?");
    ("utils/path-uri", "src/lib.rs", 506, 502, "PathUri", "lexical_depth", "question_option", "method_call/semicolon", "self.infer_path_convention()?");
    ("utils/path-uri", "src/lib.rs", 531, 519, "PathUri", "relative_path_from", "question_option", "method_call/semicolon", "self.infer_path_convention()?");
    ("utils/path-uri", "src/lib.rs", 532, 519, "PathUri", "relative_path_from", "question_option", "call/semicolon", "containment_path_segments(&self.0, convention)?");
    ("utils/path-uri", "src/lib.rs", 533, 519, "PathUri", "relative_path_from", "question_option", "call/semicolon", "containment_path_segments(&base.0, convention)?");
    ("utils/path-uri", "src/lib.rs", 578, 565, "PathUri", "join", "question_result", "method_call/semicolon", "self.infer_path_convention() .ok_or_else(|| PathUriParseError::InvalidFileUriPath { path: self.to_string(), })?");
    ("utils/path-uri", "src/lib.rs", 644, 565, "PathUri", "join", "question_result", "method_call/semicolon", "url.join(&format!(\".{suffix}\"))?");
    ("utils/path-uri", "src/lib.rs", 653, 652, "PathUri", "join_descendant", "question_result", "method_call/semicolon", "self.join(path)?");
    ("utils/path-uri", "src/lib.rs", 736, 677, "PathUri", "to_abs_path", "question_io", "method_call/semicolon", "url.to_file_path().map_err(|()| { io::Error::new( io::ErrorKind::InvalidInput, PathUriParseError::InvalidFileUriPath { path: self.to_string(), }, ) })?");
    ("utils/path-uri", "src/native_path_bytes.rs", 63, 31, "PathUri", "join_native_bytes", "question_result", "call/semicolon", "Self::try_from(url)?");
    ("utils/path-uri", "src/registered_path.rs", 29, 28, "RegisteredPath", "resolve_uri", "question_option", "method_call/semicolon", "self.path.infer_path_convention()?");
    ("utils/path-uri", "src/registered_path.rs", 30, 28, "RegisteredPath", "resolve_uri", "question_option", "method_call/comma", "convention.path_segments(path).next_back()?");
    ("utils/path-uri", "src/registered_path.rs", 33, 28, "RegisteredPath", "resolve_uri", "question_option", "method_call/semicolon", "self.path.join(path).ok()?");
    ("utils/path-uri", "src/registered_path.rs", 35, 28, "RegisteredPath", "resolve_uri", "question_option", "method_call/semicolon", "path.check_file_link_target().ok()?");
    ("utils/path-uri", "src/registered_path.rs", 45, 43, "PathUri", "relative_path_to", "question_option", "method_call/chain", "dir.path_segments_mut().ok()?");
    ("utils/path-uri", "src/registered_path.rs", 46, 43, "PathUri", "relative_path_to", "question_option", "method_call/semicolon", "dir.make_relative(&path.0)?");
    ("utils/path-uri", "src/registered_path.rs", 47, 43, "PathUri", "relative_path_to", "question_option", "method_call/semicolon", "urlencoding::decode(&relative).ok()?");
    ("utils/path-uri", "src/registered_path.rs", 48, 43, "PathUri", "relative_path_to", "question_option", "method_call/chain", "self.join(&name).ok()?");
    ("utils/model-facing-id", "src/bindings.rs", 34, 33, "ModelIdKey", "new", "question_serde_json", "call/semicolon", "serde_json::to_value(key)?");
    ("utils/model-facing-id", "src/bindings.rs", 61, 52, "ModelIdKey", "get_or_assign", "question_result", "method_call/open_brace", "map.lookup(&self.key)?");
    ("utils/model-facing-id", "src/bindings.rs", 64, 52, "ModelIdKey", "get_or_assign", "question_result", "method_call/semicolon", "map.initial.id_at(map.keys.len() as u64)?");
    ("utils/model-facing-id", "src/lib.rs", 165, 162, "ModelFacingIdGeneratorState", "id_at", "question_result", "call/chain", "ModelFacingIdGenerator::restore(state)?");
    ("app-server-protocol", "src/protocol/common.rs", 277, 271, "ClientRequest", "serialization_scope", "question_macro_repetition", "macro_fragment/close_paren", "( ( $($serialization_args)* ) )?");
    ("app-server-protocol", "src/protocol/common.rs", 1799, 1792, "ServerRequest", "response_from_result", "question_serde_json", "call/semicolon", "serde_json::from_value::<$response>(result)?");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 199, 198, "LiveThreadProjection", "current_turn_snapshot", "question_option", "method_call/semicolon", "self.current_turn.as_ref()?");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 224, 216, "LiveThreadProjection", "in_progress_items", "question_option", "field/semicolon", "item.started_at_ms?");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 342, 341, "LiveTurn", "item", "question_option", "method_call/semicolon", "self.item_index.lookup(&self.turn.items, item_id)?");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 347, 346, "LiveTurn", "item_mut", "question_option", "method_call/semicolon", "self.item_index.position(&self.turn.items, item_id)?");
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 701, 683, "SandboxPolicy", "permission_profile", "question_io", "method_call/semicolon", "writable_roots .iter() .cloned() .map(PathUri::try_from) .collect::<Result<Vec<_>, _>>() .map_err(io::Error::other)?");
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 717, 683, "SandboxPolicy", "permission_profile", "question_io", "method_call/semicolon", "self.try_to_core()?");
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 763, 727, "SandboxPolicy", "try_to_core", "question_io", "method_call/comma", "writable_roots .iter() .map(|root| { let path = root.as_path(); if !path.is_absolute() { return Err(io::Error::new( io::ErrorKind::InvalidInput, format!(\"writable root is not absolute: {}\", path.display()), )); } AbsolutePathBuf::from_absolute_path_checked(path) }) .collect::<io::Result<_>>()?");
    ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 23, 22, "FilePatch", "new", "question_option", "method_call/semicolon", "serialized_json_bytes(&item.payload).ok()?");
    ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 61, 22, "FilePatch", "new", "question_option", "method_call/chain", "serialized_json_bytes(&record_envelope) .ok()?");
    ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 62, 22, "FilePatch", "new", "question_option", "method_call/close_paren", "serialized_json_bytes(&item_envelope).ok()?");
    ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 98, 72, "FilePatch", "finish", "question_option", "method_call/semicolon", "last.remove(destination)?");
  ]
