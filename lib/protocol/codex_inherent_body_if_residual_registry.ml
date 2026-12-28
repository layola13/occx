(* Completeness round 47 (2026-12-25), protocol line:
   inherent-method body if occurrence registry,
   residual cluster.  The if lens of the round-38
   body occurrence census holds 840 occurrences;
   round 46 bodied the three core crates (569) and
   this round bodies the rest whole -- 271
   occurrences in 128 inherent bodies over 30
   files (app-server-protocol 118, utils/path-uri
   80, history 44, prompts 13, utils/absolute-path
   8, utils/json-equality 4, utils/model-facing-id
   4; thread_history.rs 76 and utils/path-uri
   lib.rs 49 lead, the busiest body PathUri::join
   branches 12 times).  With this registry the if
   lens is complete: 569 + 271 = 840.  Every
   occurrence is registered with crate, file,
   occurrence line, method line, self type, method
   name, keyword, form, and the if head verbatim --
   from the [if] keyword to its terminator (the
   then-block brace 252, the fat arrow of a
   match-arm guard 13, the closing paren of a
   matches! guard 6; terminator excluded), with
   whitespace outside string literals collapsed
   and comments removed.  The keyword records the
   context: if 238, else_if 14, match_guard 13,
   matches_guard 6.  The form is condition/branch:
   condition let 71, logic 47, method_call 44,
   comparison 41, path 20, let_chain 18, negation
   17, macro 7, field 3, call 2, deref 1 -- the
   deref condition ([if *network_access]) is the
   one form the core cluster did not have and the
   round-46 parser read as other; branch no_else
   194, else_block 44, else_if 14, guard_arm 13,
   guard_macro 6.  Semantics in
   codex_inherent_body_if_residual_surface.ml;
   counts in
   codex_inherent_body_if_residual_census.ml.
   ococ overlap registered only; nothing reused. *)

(* crate, file, occurrence line, method line, self
   type, method name, keyword, form, text. *)
type body_if_residual_entry =
  string * string * int * int * string * string
  * string * string * string

let entries : body_if_residual_entry list =
  [
    ("history", "src/heartbeat.rs", 37, 31, "UserInputOrigin", "from_message", "match_guard", "logic/guard_arm", "if role == \"user\" && metadata.content_item_kinds.as_deref().is_some_and(|kinds| { kinds.len() == 1 && kinds[0].0 == HEARTBEAT_CONTENT_KIND })");
    ("history", "src/heartbeat.rs", 63, 62, "Heartbeat<'a>", "from_message", "if", "comparison/no_else", "if UserInputOrigin::from_message(item) != UserInputOrigin::Heartbeat");
    ("history", "src/heartbeat.rs", 78, 75, "Heartbeat<'a>", "parse", "if", "comparison/no_else", "if text .len() .saturating_add(text.lines().count().saturating_mul( 6)) .saturating_add( 64) > 3_600");
    ("history", "src/heartbeat.rs", 92, 75, "Heartbeat<'a>", "parse", "if", "logic/no_else", "if automation_id.is_empty() || automation_id.len() > 128 || !automation_id .bytes() .all(|c| c.is_ascii_alphanumeric() || matches!(c, b'-' | b'_')) || timestamp.is_empty() || timestamp.len() > 64 || !timestamp .bytes() .all(|c| c.is_ascii_digit() || matches!(c, b'T' | b'Z' | b':' | b'.' | b'+' | b'-'))");
    ("history", "src/initial_context_ids.rs", 32, 19, "InitialHistory", "initialize_context_ids", "match_guard", "comparison/guard_arm", "if meta.meta.id == resumed.conversation_id");
    ("history", "src/lib.rs", 275, 274, "CodexHarnessMetadata", "confirmed_delivery", "if", "field/no_else", "if self.delivered_assistant_message_incomplete");
    ("history", "src/lib.rs", 288, 284, "CodexHarnessMetadata", "mark_retained_sources_incomplete", "if", "let/no_else", "if let Some(source) = &mut self.retained_source");
    ("history", "src/lib.rs", 312, 298, "ResponseItemEnvelope", "validated_realtime_handoff", "if", "logic/no_else", "if role != \"user\" || self.item.turn_id().is_none()");
    ("history", "src/lib.rs", 351, 337, "ResponseItemEnvelope", "realtime_session_input_item", "if", "comparison/no_else", "if role != \"user\"");
    ("history", "src/lib.rs", 390, 386, "ResponseItemEnvelope", "has_explicit_retention_pin", "if", "method_call/no_else", "if metadata.retain_in_children.is_some()");
    ("history", "src/lib.rs", 866, 858, "InitialHistory", "resumed_thread_settings", "match_guard", "comparison/guard_arm", "if event.thread_id == Some(resumed.conversation_id)");
    ("history", "src/lib.rs", 881, 872, "InitialHistory", "resumed_spawn_environment_ids", "match_guard", "comparison/guard_arm", "if event.thread_id == Some(resumed.conversation_id)");
    ("history", "src/lib.rs", 885, 872, "InitialHistory", "resumed_spawn_environment_ids", "if", "let_chain/no_else", "if let Some(grant) = compacted .resume_metadata .as_ref() .and_then(|metadata| metadata.spawn_environment_grant.as_ref()) && grant.thread_id == resumed.conversation_id");
    ("history", "src/reconciled_retained_context.rs", 59, 30, "ReconciledRetainedContext<'a>", "new", "if", "let_chain/no_else", "if let Some(order) = order.map(RetainedContextOrder::Local) && latest_user_input .as_ref() .is_none_or(|(latest, _)| order > *latest)");
    ("history", "src/reconciled_retained_context.rs", 66, 30, "ReconciledRetainedContext<'a>", "new", "if", "negation/no_else", "if !recover");
    ("history", "src/reconciled_retained_context.rs", 69, 30, "ReconciledRetainedContext<'a>", "new", "if", "method_call/no_else", "if retained_entries .iter() .enumerate() .any(|(index, (_, entry))| { let RetainedContextEntry::UserMessage(retained) = entry else { return false; }; same_user_message_source(retained, &message) && matched_entries.insert(index) })");
    ("history", "src/reconciled_retained_context.rs", 120, 102, "ReconciledRetainedContext<'a>", "ordered_entries", "if", "comparison/no_else", "if previous_scope != Some(inherited)");
    ("history", "src/reconciled_retained_context.rs", 127, 102, "ReconciledRetainedContext<'a>", "ordered_entries", "if", "comparison/no_else", "if message.origin != crate::UserInputOrigin::Heartbeat");
    ("history", "src/retained_assistant_messages.rs", 59, 52, "RetainedContext", "record_assistant_message_with_revision", "if", "comparison/no_else", "if source == RetainedInputSource::Local(None)");
    ("history", "src/retained_assistant_messages.rs", 72, 52, "RetainedContext", "record_assistant_message_with_revision", "if", "let/no_else", "if let Some(index) = previous");
    ("history", "src/retained_assistant_messages.rs", 73, 52, "RetainedContext", "record_assistant_message_with_revision", "if", "logic/no_else", "if self.assistant_messages[index].value == message && self.assistant_messages[index].inherited == inherited && !empty");
    ("history", "src/retained_assistant_messages.rs", 81, 52, "RetainedContext", "record_assistant_message_with_revision", "if", "path/else_block", "if inherited");
    ("history", "src/retained_assistant_messages.rs", 86, 52, "RetainedContext", "record_assistant_message_with_revision", "if", "path/no_else", "if empty");
    ("history", "src/retained_context.rs", 119, 118, "Ordered<T>", "key", "if", "field/else_block", "if self.inherited");
    ("history", "src/retained_context.rs", 208, 203, "MessageRetention", "saved", "match_guard", "comparison/guard_arm", "if event.thread_id == Some(thread_id)");
    ("history", "src/retained_context.rs", 299, 298, "RetainedUserMessage", "bound", "if", "logic/no_else", "if self.text.len() > max_record_bytes || serde_json::to_vec(self).map_or(true, |bytes| bytes.len() > max_record_bytes)");
    ("history", "src/retained_context.rs", 306, 298, "RetainedUserMessage", "bound", "if", "let/no_else", "if let Some(id) = &mut self.message_id");
    ("history", "src/retained_context.rs", 318, 315, "RetainedContextEvent", "bound", "if", "method_call/no_else", "if serde_json::to_vec(answer).map_or(true, |bytes| bytes.len() > MAX_RECORD_BYTES)");
    ("history", "src/retained_context.rs", 393, 392, "RetainedContext", "bound_user_family", "if", "method_call/else_block", "if self.retains_original_user_messages()");
    ("history", "src/retained_context.rs", 408, 407, "RetainedContext", "fixed_message_view", "if", "logic/no_else", "if self.assistant_messages.len() <= MAX_FAMILY_RECORDS && self.user_messages.len() <= MAX_FAMILY_RECORDS && self.assistant_record_bytes() <= MAX_RECORD_BYTES && self.user_record_bytes() <= MAX_RECORD_BYTES");
    ("history", "src/retained_context.rs", 455, 451, "RetainedContext", "record_sender_user_messages", "if", "method_call/no_else", "if self .sender_deliveries .iter() .any(|entry| entry.value.receiver_message_id == messages.receiver_message_id)");
    ("history", "src/retained_context.rs", 569, 558, "RetainedContext", "record_user_message", "if", "let_chain/no_else", "if message.complete && message.origin == crate::UserInputOrigin::Heartbeat && let Some(current) = crate::Heartbeat::parse(&message.text)");
    ("history", "src/retained_context.rs", 580, 558, "RetainedContext", "record_user_message", "if", "comparison/no_else", "if previous.automation_id == current.automation_id");
    ("history", "src/retained_context.rs", 581, 558, "RetainedContext", "record_user_message", "if", "logic/no_else", "if entry.value.complete && previous.instructions == current.instructions");
    ("history", "src/retained_context.rs", 594, 558, "RetainedContext", "record_user_message", "if", "let/no_else", "if let Some(index) = self.user_messages.iter().position(|entry| { message.message_id.is_some() && entry.value.message_id == message.message_id })");
    ("history", "src/retained_context.rs", 597, 558, "RetainedContext", "record_user_message", "if", "logic/no_else", "if self.user_messages[index].value == message && self.user_messages[index].inherited == inherited");
    ("history", "src/retained_context.rs", 606, 558, "RetainedContext", "record_user_message", "if", "path/else_block", "if inherited");
    ("history", "src/retained_context.rs", 636, 629, "RetainedContext", "recover_user_message_excerpts", "if", "let_chain/no_else", "if message.text.is_empty() && !message.complete && let Some(text) = message.message_id.as_deref().and_then(&mut excerpt_for_id)");
    ("history", "src/retained_context.rs", 661, 653, "RetainedContext", "record_and_capture", "if", "logic/no_else", "if !evidence.fits_record_budget() || self.accepted_file_audio.as_ref() == Some(evidence)");
    ("history", "src/retained_context.rs", 673, 653, "RetainedContext", "record_and_capture", "if", "let/no_else", "if let Some(index) = self.verified_answers.iter().position(|existing| { existing.value.turn_id == answer.turn_id && existing.value.call_id == answer.call_id })");
    ("history", "src/retained_context.rs", 677, 653, "RetainedContext", "record_and_capture", "if", "comparison/no_else", "if self.verified_answers[index].value == *answer");
    ("history", "src/retained_context.rs", 700, 653, "RetainedContext", "record_and_capture", "if", "let/no_else", "if let Some(existing) = self.assistant_messages.iter().find(|entry| { message.message_id.is_some() && entry.value == *message && !entry.inherited })");
    ("history", "src/retained_context.rs", 768, 733, "RetainedContext", "restore", "if", "negation/no_else", "if !entry.inherited");
    ("history", "src/retained_context.rs", 817, 808, "RetainedContext", "rollback", "if", "let/no_else", "if let Some(boundary) = boundary.or_else(|| { first_removed_message_id.and_then(|id| { self.user_messages .iter() .find(|message| message.value.message_id.as_deref() == Some(id)) .map(Ordered::key) }) })");
    ("prompts", "src/model_messages.rs", 276, 252, "ResolvedModelMessages<'a>", "validate_description_prefix_budget", "if", "comparison/no_else", "if bytes > limit");
    ("prompts", "src/model_messages/multi_agent.rs", 85, 79, "ResolvedMultiAgentMessages<'a>", "new", "if", "comparison/else_block", "if role_version == MultiAgentVersion::V3");
    ("prompts", "src/permissions_instructions.rs", 137, 124, "PermissionsInstructions", "from_resolved", "if", "let/else_block", "if let Some(remaining) = remaining_path_bytes.checked_sub(path.len() + 10)");
    ("prompts", "src/permissions_instructions.rs", 165, 124, "PermissionsInstructions", "from_resolved", "if", "path/no_else", "if roots_suppressed");
    ("prompts", "src/permissions_instructions.rs", 187, 124, "PermissionsInstructions", "from_resolved", "if", "negation/no_else", "if !sandbox.is_empty()");
    ("prompts", "src/permissions_instructions.rs", 211, 124, "PermissionsInstructions", "from_resolved", "if", "let/no_else", "if let Some(writable_roots) = writable_roots_text");
    ("prompts", "src/permissions_instructions.rs", 214, 124, "PermissionsInstructions", "from_resolved", "if", "let/no_else", "if let Some(denied_reads) = denied_reads_text(&denied_read_paths, &denied_read_globs, path_messages)");
    ("prompts", "src/permissions_instructions.rs", 219, 124, "PermissionsInstructions", "from_resolved", "if", "path/no_else", "if paths_omitted");
    ("prompts", "src/permissions_instructions.rs", 222, 124, "PermissionsInstructions", "from_resolved", "if", "negation/no_else", "if !text.ends_with('\\n')");
    ("prompts", "src/permissions_instructions.rs", 246, 230, "PermissionsInstructions", "with_and_without_approved_prefixes", "if", "let/else_block", "if let Some(paths) = paths");
    ("prompts", "src/permissions_instructions.rs", 301, 230, "PermissionsInstructions", "with_and_without_approved_prefixes", "if", "path/else_if", "if full_disk_write");
    ("prompts", "src/permissions_instructions.rs", 303, 230, "PermissionsInstructions", "with_and_without_approved_prefixes", "else_if", "method_call/else_block", "if writable_roots.is_empty()");
    ("prompts", "src/permissions_instructions.rs", 310, 230, "PermissionsInstructions", "with_and_without_approved_prefixes", "if", "method_call/else_block", "if permission_profile.network_sandbox_policy().is_enabled()");
    ("utils/absolute-path", "src/lib.rs", 29, 28, "AbsolutePathBuf", "maybe_expand_home_directory", "if", "let_chain/no_else", "if let Some(path_str) = path.to_str() && let Some(rest) = path_str.strip_prefix('~') && let Some(home) = AbsolutePathBufGuard::home_directory()");
    ("utils/absolute-path", "src/lib.rs", 33, 28, "AbsolutePathBuf", "maybe_expand_home_directory", "if", "method_call/else_if", "if rest.is_empty()");
    ("utils/absolute-path", "src/lib.rs", 35, 28, "AbsolutePathBuf", "maybe_expand_home_directory", "else_if", "let/else_if", "if let Some(rest) = rest.strip_prefix('/')");
    ("utils/absolute-path", "src/lib.rs", 37, 28, "AbsolutePathBuf", "maybe_expand_home_directory", "else_if", "let_chain/no_else", "if cfg!(windows) && let Some(rest) = rest.strip_prefix('\\\\')");
    ("utils/absolute-path", "src/lib.rs", 68, 65, "AbsolutePathBuf", "from_absolute_path_checked", "if", "negation/no_else", "if !expanded.is_absolute()");
    ("utils/absolute-path", "src/lib.rs", 88, 87, "AbsolutePathBuf", "relative_to_current_dir", "if", "method_call/no_else", "if path.as_ref().is_absolute()");
    ("utils/absolute-path", "src/system_aliases.rs", 19, 12, "AbsolutePathBuf", "normalize_system_aliases", "match_guard", "method_call/guard_arm", "if metadata.file_type().is_symlink()");
    ("utils/absolute-path", "src/system_aliases.rs", 21, 12, "AbsolutePathBuf", "normalize_system_aliases", "match_guard", "comparison/guard_arm", "if error.kind() == io::ErrorKind::NotFound");
    ("utils/json-equality", "src/lib.rs", 130, 126, "Json<'a>", "take_value", "if", "macro/else_block", "if matches!(bracket, b'}' | b']')");
    ("utils/json-equality", "src/lib.rs", 155, 152, "Json<'a>", "compare", "if", "logic/no_else", "if (self.spans.len() <= 1 || remaining_depth == 0) && self.text == other.text");
    ("utils/json-equality", "src/lib.rs", 189, 185, "Json<'a>", "compare_fields", "if", "comparison/no_else", "if key == name");
    ("utils/json-equality", "src/lib.rs", 196, 185, "Json<'a>", "compare_fields", "if", "method_call/no_else", "if fields .insert(other.take_key()?, other.take_value()?) .is_some()");
    ("utils/path-uri", "src/api_path_string.rs", 80, 76, "LegacyAppPathString", "from_path_uri", "if", "let/no_else", "if let Some(path_bytes) = path.opaque_fallback_bytes()");
    ("utils/path-uri", "src/api_path_string.rs", 118, 108, "LegacyAppPathString", "with_file_reference", "if", "logic/no_else", "if remote && link.is_none()");
    ("utils/path-uri", "src/api_path_string.rs", 156, 143, "LegacyAppPathString", "resolve_against", "if", "let/no_else", "if let Some(suffix) = home_relative");
    ("utils/path-uri", "src/api_path_string.rs", 166, 143, "LegacyAppPathString", "resolve_against", "if", "logic/no_else", "if is_windows && (path.starts_with(\"//\") || path.starts_with(r\"\\\\\"))");
    ("utils/path-uri", "src/api_path_string.rs", 171, 143, "LegacyAppPathString", "resolve_against", "match_guard", "comparison/guard_arm", "if path_convention == convention");
    ("utils/path-uri", "src/api_path_string.rs", 172, 143, "LegacyAppPathString", "resolve_against", "match_guard", "path/guard_arm", "if is_windows");
    ("utils/path-uri", "src/api_path_string.rs", 216, 211, "LegacyAppPathString", "infer_absolute_path_convention", "matches_guard", "logic/guard_macro", "if drive.is_ascii_alphabetic() && is_windows_separator_byte(*separator)");
    ("utils/path-uri", "src/api_path_string.rs", 221, 211, "LegacyAppPathString", "infer_absolute_path_convention", "matches_guard", "logic/guard_macro", "if is_windows_separator_byte(*first) && is_windows_separator_byte(*second)");
    ("utils/path-uri", "src/api_path_string.rs", 223, 211, "LegacyAppPathString", "infer_absolute_path_convention", "if", "logic/else_if", "if has_windows_drive_root || has_windows_unc_root");
    ("utils/path-uri", "src/api_path_string.rs", 225, 211, "LegacyAppPathString", "infer_absolute_path_convention", "else_if", "method_call/else_block", "if self.0.starts_with('/')");
    ("utils/path-uri", "src/config_path.rs", 34, 26, "PathUri", "resolve_config_path_uri", "if", "method_call/else_block", "if convention.home_relative_suffix(input).is_some()");
    ("utils/path-uri", "src/config_path.rs", 40, 26, "PathUri", "resolve_config_path_uri", "if", "call/no_else", "if contains_glob_metacharacter(input)");
    ("utils/path-uri", "src/config_path.rs", 50, 26, "PathUri", "resolve_config_path_uri", "if", "call/no_else", "if contains_glob_metacharacter(input)");
    ("utils/path-uri", "src/config_path.rs", 69, 64, "PathUri", "to_config_path_string", "if", "logic/no_else", "if self.0.host_str().is_some() && self.parent().is_none()");
    ("utils/path-uri", "src/config_path.rs", 84, 78, "PathUri", "validate_glob_directory", "if", "logic/no_else", "if contains_glob_metacharacter(&path) || convention == PathConvention::Posix && path.contains('\\\\')");
    ("utils/path-uri", "src/config_path.rs", 98, 94, "PathUri", "validate_config_path", "if", "comparison/no_else", "if self.infer_path_convention() != Some(convention)");
    ("utils/path-uri", "src/config_path.rs", 105, 94, "PathUri", "validate_config_path", "if", "logic/no_else", "if self.lexical_depth().is_none() || bytes.contains(&0) || std::str::from_utf8(&bytes).is_err()");
    ("utils/path-uri", "src/config_path.rs", 133, 122, "PathUri", "validate_config_path_text", "if", "logic/else_block", "if index == 0 && segment .as_bytes() .first() .is_some_and(u8::is_ascii_alphabetic) && segment.as_bytes().get( 1) == Some(&b':')");
    ("utils/path-uri", "src/config_path.rs", 155, 122, "PathUri", "validate_config_path_text", "matches_guard", "method_call/guard_macro", "if drive.is_ascii_alphabetic()");
    ("utils/path-uri", "src/config_path.rs", 156, 122, "PathUri", "validate_config_path_text", "if", "logic/no_else", "if input.contains('\\0') || has_windows_component_colon || mixed_home_separators || bare_windows_drive");
    ("utils/path-uri", "src/environment_path_uri.rs", 36, 35, "EnvironmentPathUri", "new", "if", "negation/no_else", "if !Self::supports_owner(&environment_id)");
    ("utils/path-uri", "src/lib.rs", 122, 121, "PathUri", "parse_link_path", "if", "let/else_block", "if let Some(unc) = text.strip_prefix('/')");
    ("utils/path-uri", "src/lib.rs", 132, 121, "PathUri", "parse_link_path", "if", "method_call/no_else", "if text.split('%').skip(1).any(|part| { !matches!(part.as_bytes(), [a, b, ..] if a.is_ascii_hexdigit() && b.is_ascii_hexdigit()) })");
    ("utils/path-uri", "src/lib.rs", 133, 121, "PathUri", "parse_link_path", "matches_guard", "logic/guard_macro", "if a.is_ascii_hexdigit() && b.is_ascii_hexdigit()");
    ("utils/path-uri", "src/lib.rs", 139, 121, "PathUri", "parse_link_path", "if", "logic/no_else", "if text.bytes().any(|b| matches!(b, 0..=b' ' | b'\\\\' | 0x7f)) || raw != urlencoding::decode_binary(&url.path().as_bytes()[1..])");
    ("utils/path-uri", "src/lib.rs", 145, 121, "PathUri", "parse_link_path", "if", "method_call/no_else", "if server.is_some_and(|host| !uri.has_unc_server(host))");
    ("utils/path-uri", "src/lib.rs", 154, 153, "PathUri", "check_file_link_target", "if", "comparison/no_else", "if self.infer_path_convention() == Some(PathConvention::Windows)");
    ("utils/path-uri", "src/lib.rs", 170, 161, "PathUri", "into_file_link", "if", "logic/no_else", "if encoded.starts_with(\"//\") || (drive_or_share && depth == 0)");
    ("utils/path-uri", "src/lib.rs", 173, 161, "PathUri", "into_file_link", "if", "logic/no_else", "if encoded.ends_with('/') && (!root || encoded.ends_with(\"//\"))");
    ("utils/path-uri", "src/lib.rs", 183, 161, "PathUri", "into_file_link", "if", "path/no_else", "if root");
    ("utils/path-uri", "src/lib.rs", 187, 161, "PathUri", "into_file_link", "if", "comparison/no_else", "if self.infer_path_convention() != convention");
    ("utils/path-uri", "src/lib.rs", 211, 210, "PathUri", "from_abs_path", "if", "let_chain/no_else", "if let Ok(url) = Url::from_file_path(path.as_path()) && let Ok(uri) = Self::try_from(url) && uri.0.host_str() != Some(\"\") && uri.infer_path_convention() == Some(PathConvention::native())");
    ("utils/path-uri", "src/lib.rs", 247, 239, "PathUri", "from_absolute_native_path", "if", "logic/no_else", "if uri.0.host_str() != Some(\"\") && uri.infer_path_convention() == Some(convention)");
    ("utils/path-uri", "src/lib.rs", 277, 276, "PathUri", "for_file_link", "if", "comparison/no_else", "if PathConvention::native() == PathConvention::Posix");
    ("utils/path-uri", "src/lib.rs", 280, 276, "PathUri", "for_file_link", "if", "comparison/no_else", "if uri.decoded_path_bytes().as_ref() != path.as_os_str().as_encoded_bytes()");
    ("utils/path-uri", "src/lib.rs", 287, 276, "PathUri", "for_file_link", "if", "logic/no_else", "if name .split(is_windows_separator_char) .any(|p| matches!(p, \".\" | \"..\")) || verbatim.is_some_and(|p| p.contains('/') || p.contains(r\"\\\\\"))");
    ("utils/path-uri", "src/lib.rs", 297, 276, "PathUri", "for_file_link", "if", "logic/no_else", "if verbatim.is_some() && uri.inferred_native_path_string().encode_utf16().count() >= 260");
    ("utils/path-uri", "src/lib.rs", 319, 318, "PathUri", "windows_identity_path_bytes", "if", "logic/no_else", "if self.infer_path_convention() != Some(PathConvention::Windows) || self.opaque_fallback_bytes().is_some() || self.0.path_segments()?.any(|segment| { urlencoding::decode_binary(segment.as_bytes()) .iter() .any(|byte| matches!(byte, b'/' | b'\\\\')) })");
    ("utils/path-uri", "src/lib.rs", 355, 354, "PathUri", "infer_path_convention", "if", "let/no_else", "if let Some(path_bytes) = self.opaque_fallback_bytes()");
    ("utils/path-uri", "src/lib.rs", 358, 354, "PathUri", "infer_path_convention", "if", "method_call/no_else", "if self.0.host_str().is_some()");
    ("utils/path-uri", "src/lib.rs", 367, 354, "PathUri", "infer_path_convention", "if", "path/else_block", "if has_windows_drive");
    ("utils/path-uri", "src/lib.rs", 393, 392, "PathUri", "basename", "if", "method_call/no_else", "if decode_bad_path_uri(&self.0).is_some()");
    ("utils/path-uri", "src/lib.rs", 413, 412, "PathUri", "parent", "if", "method_call/no_else", "if decode_bad_path_uri(&self.0).is_some()");
    ("utils/path-uri", "src/lib.rs", 427, 412, "PathUri", "parent", "if", "comparison/no_else", "if depth <= anchor_depth");
    ("utils/path-uri", "src/lib.rs", 455, 454, "PathUri", "starts_with", "if", "comparison/no_else", "if self == base");
    ("utils/path-uri", "src/lib.rs", 458, 454, "PathUri", "starts_with", "if", "logic/no_else", "if decode_bad_path_uri(&self.0).is_some() || decode_bad_path_uri(&base.0).is_some()");
    ("utils/path-uri", "src/lib.rs", 461, 454, "PathUri", "starts_with", "if", "comparison/no_else", "if self.0.host_str() != base.0.host_str()");
    ("utils/path-uri", "src/lib.rs", 466, 454, "PathUri", "starts_with", "if", "comparison/no_else", "if convention != base.infer_path_convention()");
    ("utils/path-uri", "src/lib.rs", 484, 483, "PathUri", "overlaps", "if", "comparison/no_else", "if self == other");
    ("utils/path-uri", "src/lib.rs", 503, 502, "PathUri", "lexical_depth", "if", "method_call/no_else", "if decode_bad_path_uri(&self.0).is_some()");
    ("utils/path-uri", "src/lib.rs", 520, 519, "PathUri", "relative_path_from", "if", "comparison/no_else", "if self == base");
    ("utils/path-uri", "src/lib.rs", 523, 519, "PathUri", "relative_path_from", "if", "logic/no_else", "if decode_bad_path_uri(&self.0).is_some() || decode_bad_path_uri(&base.0).is_some() || self.0.host_str() != base.0.host_str() || self.infer_path_convention() != base.infer_path_convention()");
    ("utils/path-uri", "src/lib.rs", 534, 519, "PathUri", "relative_path_from", "if", "negation/no_else", "if !strip_native_path_segments_prefix(&mut path_segments, base_segments, convention)");
    ("utils/path-uri", "src/lib.rs", 566, 565, "PathUri", "join", "if", "method_call/no_else", "if path.contains('\\0')");
    ("utils/path-uri", "src/lib.rs", 571, 565, "PathUri", "join", "if", "method_call/no_else", "if path.is_empty()");
    ("utils/path-uri", "src/lib.rs", 581, 565, "PathUri", "join", "if", "let/no_else", "if let Some(absolute) = Self::from_absolute_native_path(path, convention)");
    ("utils/path-uri", "src/lib.rs", 585, 565, "PathUri", "join", "if", "logic/else_block", "if convention == PathConvention::Windows && matches!(path_bytes, [drive, b':', ..] if drive.is_ascii_alphabetic())");
    ("utils/path-uri", "src/lib.rs", 586, 565, "PathUri", "join", "matches_guard", "method_call/guard_macro", "if drive.is_ascii_alphabetic()");
    ("utils/path-uri", "src/lib.rs", 596, 565, "PathUri", "join", "if", "negation/no_else", "if !same_drive");
    ("utils/path-uri", "src/lib.rs", 606, 565, "PathUri", "join", "if", "method_call/no_else", "if decode_bad_path_uri(&self.0).is_some()");
    ("utils/path-uri", "src/lib.rs", 613, 565, "PathUri", "join", "matches_guard", "negation/guard_macro", "if !matches!(rest, [b'\\\\' | b'/', ..])");
    ("utils/path-uri", "src/lib.rs", 617, 565, "PathUri", "join", "if", "path/else_block", "if windows_root_relative");
    ("utils/path-uri", "src/lib.rs", 620, 565, "PathUri", "join", "if", "logic/no_else", "if retained == 0 && convention == PathConvention::Posix");
    ("utils/path-uri", "src/lib.rs", 639, 565, "PathUri", "join", "if", "negation/no_else", "if !suffix.is_empty()");
    ("utils/path-uri", "src/lib.rs", 643, 565, "PathUri", "join", "if", "negation/no_else", "if !suffix.is_empty()");
    ("utils/path-uri", "src/lib.rs", 655, 652, "PathUri", "join_descendant", "if", "logic/no_else", "if path.starts_with('/') || windows && (path.starts_with('\\\\') || PathConvention::Windows .path_segments(path) .any(|segment| segment.contains(':'))) || !descendant.starts_with(self)");
    ("utils/path-uri", "src/lib.rs", 678, 677, "PathUri", "to_abs_path", "if", "logic/no_else", "if self.infer_path_convention() != Some(PathConvention::native()) || (PathConvention::native() == PathConvention::Windows && containment_path_segments(&self.0, PathConvention::Windows).is_none())");
    ("utils/path-uri", "src/lib.rs", 689, 677, "PathUri", "to_abs_path", "if", "let/no_else", "if let Some(path_bytes) = decode_bad_path_uri(&self.0)");
    ("utils/path-uri", "src/lib.rs", 706, 677, "PathUri", "to_abs_path", "if", "let_chain/no_else", "if let Some(decoded_path) = decoded_path && let Ok(path) = AbsolutePathBuf::from_absolute_path_checked(decoded_path) && Self::from_abs_path(&path).eq(self)");
    ("utils/path-uri", "src/lib.rs", 723, 677, "PathUri", "to_abs_path", "if", "let_chain/no_else", "if self.0.host_str().is_none() && let Some(drive) = self.encoded_path().strip_prefix('/') && is_windows_drive_uri_segment(drive)");
    ("utils/path-uri", "src/native_path_bytes.rs", 12, 8, "PathUri", "join_native_no_dotdot", "match_guard", "logic/guard_arm", "if windows && drive.is_ascii_alphabetic()");
    ("utils/path-uri", "src/native_path_bytes.rs", 15, 8, "PathUri", "join_native_no_dotdot", "if", "method_call/no_else", "if components .split(|&byte| byte == b'/' || (windows && byte == b'\\\\')) .any(|component| component == b\"..\")");
    ("utils/path-uri", "src/native_path_bytes.rs", 32, 31, "PathUri", "join_native_bytes", "if", "let/no_else", "if let Ok(path) = std::str::from_utf8(path)");
    ("utils/path-uri", "src/native_path_bytes.rs", 35, 31, "PathUri", "join_native_bytes", "if", "logic/no_else", "if self.infer_path_convention() != Some(PathConvention::Posix) || self.opaque_fallback_bytes().is_some() || path.contains(&0)");
    ("utils/path-uri", "src/native_path_bytes.rs", 43, 31, "PathUri", "join_native_bytes", "if", "method_call/else_block", "if path.starts_with(b\"/\")");
    ("utils/path-uri", "src/native_path_bytes.rs", 64, 31, "PathUri", "join_native_bytes", "if", "comparison/no_else", "if uri.infer_path_convention() != Some(PathConvention::Posix)");
    ("utils/path-uri", "src/platform.rs", 28, 27, "Platform", "native", "if", "macro/else_if", "if cfg!(target_os = \"linux\")");
    ("utils/path-uri", "src/platform.rs", 30, 27, "Platform", "native", "else_if", "macro/else_if", "if cfg!(target_os = \"macos\")");
    ("utils/path-uri", "src/platform.rs", 32, 27, "Platform", "native", "else_if", "macro/else_block", "if cfg!(target_os = \"windows\")");
    ("utils/path-uri", "src/registered_path.rs", 30, 28, "RegisteredPath", "resolve_uri", "if", "macro/no_else", "if matches!(convention.path_segments(path).next_back()?, \"\" | \".\" | \"..\")");
    ("utils/model-facing-id", "src/bindings.rs", 61, 52, "ModelIdKey", "get_or_assign", "if", "let/no_else", "if let Some(id) = map.lookup(&self.key)?");
    ("utils/model-facing-id", "src/lib.rs", 116, 103, "ModelFacingIdGenerator", "fetch_next", "if", "path/no_else", "if wrapped");
    ("utils/model-facing-id", "src/lib.rs", 141, 140, "ModelFacingIdGenerator", "restore", "if", "comparison/no_else", "if state.version != VERSION");
    ("utils/model-facing-id", "src/lib.rs", 144, 140, "ModelFacingIdGenerator", "restore", "if", "method_call/no_else", "if state.salt.is_empty()");
    ("app-server-protocol", "src/protocol/item_builders.rs", 417, 398, "FileUpdateChange", "display_paths", "if", "let_chain/no_else", "if file.environment_id() == \"local\" && let Some(name) = LegacyAppPathString::from_inferred_path_uri_exact(uri)");
    ("app-server-protocol", "src/protocol/item_builders.rs", 420, 398, "FileUpdateChange", "display_paths", "if", "negation/no_else", "if !uri.to_url().has_host()");
    ("app-server-protocol", "src/protocol/item_builders.rs", 428, 398, "FileUpdateChange", "display_paths", "if", "let/no_else", "if let Some(path) = self.move_path()");
    ("app-server-protocol", "src/protocol/item_builders.rs", 432, 398, "FileUpdateChange", "display_paths", "if", "logic/no_else", "if path.contains(['\226\134\146', '\"']) || path.contains(char::is_control)");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 70, 66, "LiveThreadProjection", "set_completed_agent_message_retention", "if", "let/no_else", "if let ItemRetention::All(policy) = &mut self.retention");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 86, 80, "LiveThreadProjection", "observe", "if", "method_call/no_else", "if self .current_turn .as_ref() .is_some_and(|turn| turn.event_turn_id == notification.turn.id)");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 110, 80, "LiveThreadProjection", "observe", "if", "let/no_else", "if let ThreadItemPayload::AgentMessage { text, .. } = &mut item.payload");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 117, 80, "LiveThreadProjection", "observe", "if", "let/no_else", "if let ThreadItemPayload::Plan { text, .. } = &mut item.payload");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 124, 80, "LiveThreadProjection", "observe", "if", "let/no_else", "if let ThreadItemPayload::Reasoning { summary, .. } = &mut item.payload");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 135, 80, "LiveThreadProjection", "observe", "if", "let/no_else", "if let ThreadItemPayload::Reasoning { summary, .. } = &mut item.payload");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 142, 80, "LiveThreadProjection", "observe", "if", "let/no_else", "if let ThreadItemPayload::Reasoning { content, .. } = &mut item.payload");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 153, 80, "LiveThreadProjection", "observe", "if", "let/no_else", "if let ThreadItemPayload::CommandExecution { aggregated_output, .. } = &mut item.payload");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 163, 80, "LiveThreadProjection", "observe", "if", "let/no_else", "if let ThreadItemPayload::FileChange { changes, .. } = &mut item.payload");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 168, 80, "LiveThreadProjection", "observe", "match_guard", "negation/guard_arm", "if !notification.will_retry");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 169, 80, "LiveThreadProjection", "observe", "if", "let/no_else", "if let Some(turn) = self .current_turn .as_mut() .filter(|turn| turn.event_turn_id == notification.turn_id)");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 200, 198, "LiveThreadProjection", "current_turn_snapshot", "if", "comparison/else_block", "if self.retention != ItemRetention::InProgressOnly");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 256, 251, "LiveThreadProjection", "release_saved_mcp_results", "if", "let_chain/no_else", "if entry.turn_id == turn.turn.id && let ThreadItemPayload::McpToolCall { id, status: McpToolCallStatus::Completed, result: Some(saved), .. } = &entry.item.payload && let Some(item) = turn.item_mut(id) && let ThreadItemPayload::McpToolCall { status: McpToolCallStatus::Completed, result, .. } = &mut item.payload && result.as_ref() == Some(saved)");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 277, 276, "LiveThreadProjection", "upsert_item", "if", "let/no_else", "if let Some(turn) = self .current_turn .as_mut() .filter(|turn| turn.event_turn_id == turn_id)");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 282, 276, "LiveThreadProjection", "upsert_item", "if", "logic/else_block", "if completed && self.retention == ItemRetention::InProgressOnly");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 291, 290, "LiveThreadProjection", "update_item", "if", "let/no_else", "if let Some(item) = self .current_turn .as_mut() .filter(|turn| turn.event_turn_id == turn_id) .and_then(|turn| turn.item_mut(item_id))");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 317, 312, "LiveTurn", "new", "if", "path/else_block", "if keep_completed");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 354, 351, "LiveTurn", "upsert_item", "if", "logic/no_else", "if retention == ItemRetention::All(CompletedAgentMessageRetention::KeepLatestText) && item.completed_at_ms.is_some() && matches!(item.payload, ThreadItemPayload::AgentMessage { .. })");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 363, 351, "LiveTurn", "upsert_item", "if", "path/else_if", "if corrected");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 364, 351, "LiveTurn", "upsert_item", "if", "comparison/no_else", "if self.evictable_agent_message_id.as_deref() == Some(item.id())");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 367, 351, "LiveTurn", "upsert_item", "else_if", "let_chain/no_else", "if let Some(previous) = self .evictable_agent_message_id .replace(item.id().to_owned()) && let Some(previous_item) = self.item_mut(&previous) && let ThreadItemPayload::AgentMessage { text, intelligent_ui, .. } = &mut previous_item.payload && (!text.is_empty() || intelligent_ui.is_some())");
    ("app-server-protocol", "src/protocol/live_thread_projection.rs", 383, 351, "LiveTurn", "upsert_item", "if", "let/else_block", "if let Some(index) = existing");
    ("app-server-protocol", "src/protocol/thread_history.rs", 231, 229, "ThreadHistoryChangeAccumulator", "push_item_change", "if", "let/no_else", "if let Some(index) = self.changed_item_indexes.get(&key).copied()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 242, 241, "ThreadHistoryChangeAccumulator", "push_turn_change", "if", "let/no_else", "if let Some(index) = self.changed_turn_indexes.get(&change.turn_id).copied()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 253, 252, "ThreadHistoryChangeAccumulator", "push_removed_turn_id", "if", "negation/no_else", "if !self.removed_turn_indexes.contains_key(&turn_id)");
    ("app-server-protocol", "src/protocol/thread_history.rs", 259, 252, "ThreadHistoryChangeAccumulator", "push_removed_turn_id", "if", "let/no_else", "if let Some(index) = self.changed_turn_indexes.remove(&turn_id)");
    ("app-server-protocol", "src/protocol/thread_history.rs", 270, 252, "ThreadHistoryChangeAccumulator", "push_removed_turn_id", "if", "let/no_else", "if let Some(index) = self.changed_item_indexes.remove(&key)");
    ("app-server-protocol", "src/protocol/thread_history.rs", 350, 349, "ThreadHistoryBuilder", "active_turn_position", "if", "method_call/else_if", "if self.current_turn.is_some()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 352, 349, "ThreadHistoryBuilder", "active_turn_position", "else_if", "method_call/else_block", "if self.turns.is_empty()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 495, 487, "ThreadHistoryBuilder", "collect_changes", "if", "let/no_else", "if let Some(times) = self .turn_mut(&change.turn_id) .and_then(|turn| turn.item_times.get(change.item.id()))");
    ("app-server-protocol", "src/protocol/thread_history.rs", 514, 506, "ThreadHistoryBuilder", "handle_response_item", "if", "comparison/no_else", "if role != \"user\"");
    ("app-server-protocol", "src/protocol/thread_history.rs", 536, 532, "ThreadHistoryBuilder", "handle_user_message", "if", "let_chain/no_else", "if let Some(turn) = self.current_turn.as_ref() && !turn.opened_explicitly && !(turn.saw_compaction && turn.items.is_empty())");
    ("app-server-protocol", "src/protocol/thread_history.rs", 552, 551, "ThreadHistoryBuilder", "handle_agent_message", "if", "method_call/no_else", "if payload.message.is_empty()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 582, 581, "ThreadHistoryBuilder", "handle_agent_reasoning", "if", "method_call/no_else", "if payload.text.is_empty()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 590, 581, "ThreadHistoryBuilder", "handle_agent_reasoning", "if", "let/else_block", "if let Some(ThreadItemPayload::Reasoning { summary, .. }) = turn.items.last_mut()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 592, 581, "ThreadHistoryBuilder", "handle_agent_reasoning", "if", "path/else_block", "if tracking_changes");
    ("app-server-protocol", "src/protocol/thread_history.rs", 605, 581, "ThreadHistoryBuilder", "handle_agent_reasoning", "if", "let/no_else", "if let Some(changed_item) = existing_item_change");
    ("app-server-protocol", "src/protocol/thread_history.rs", 606, 581, "ThreadHistoryBuilder", "handle_agent_reasoning", "if", "let/no_else", "if let Some((turn_id, item)) = changed_item");
    ("app-server-protocol", "src/protocol/thread_history.rs", 622, 621, "ThreadHistoryBuilder", "handle_agent_reasoning_raw_content", "if", "method_call/no_else", "if payload.text.is_empty()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 630, 621, "ThreadHistoryBuilder", "handle_agent_reasoning_raw_content", "if", "let/else_block", "if let Some(ThreadItemPayload::Reasoning { content, .. }) = turn.items.last_mut()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 632, 621, "ThreadHistoryBuilder", "handle_agent_reasoning_raw_content", "if", "path/else_block", "if tracking_changes");
    ("app-server-protocol", "src/protocol/thread_history.rs", 645, 621, "ThreadHistoryBuilder", "handle_agent_reasoning_raw_content", "if", "let/no_else", "if let Some(changed_item) = existing_item_change");
    ("app-server-protocol", "src/protocol/thread_history.rs", 646, 621, "ThreadHistoryBuilder", "handle_agent_reasoning_raw_content", "if", "let/no_else", "if let Some((turn_id, item)) = changed_item");
    ("app-server-protocol", "src/protocol/thread_history.rs", 690, 681, "ThreadHistoryBuilder", "record_item_times", "if", "let_chain/no_else", "if !has_idless_legacy_copy(item) && let Some(turn) = self.turn_mut(turn_id)");
    ("app-server-protocol", "src/protocol/thread_history.rs", 735, 703, "ThreadHistoryBuilder", "handle_materialized_item_lifecycle", "if", "path/no_else", "if should_upsert");
    ("app-server-protocol", "src/protocol/thread_history.rs", 737, 703, "ThreadHistoryBuilder", "handle_materialized_item_lifecycle", "if", "path/else_block", "if is_review_mode_item");
    ("app-server-protocol", "src/protocol/thread_history.rs", 819, 817, "ThreadHistoryBuilder", "handle_patch_apply_begin", "if", "method_call/else_block", "if payload.turn_id.is_empty()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 828, 826, "ThreadHistoryBuilder", "handle_patch_apply_end", "if", "method_call/else_block", "if payload.turn_id.is_empty()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 857, 856, "ThreadHistoryBuilder", "handle_dynamic_tool_call_response", "if", "field/else_block", "if payload.success");
    ("app-server-protocol", "src/protocol/thread_history.rs", 910, 880, "ThreadHistoryBuilder", "handle_mcp_tool_call_begin", "if", "method_call/else_block", "if payload.turn_id.is_empty()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 918, 917, "ThreadHistoryBuilder", "handle_mcp_tool_call_end", "if", "method_call/else_block", "if payload.is_success()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 969, 917, "ThreadHistoryBuilder", "handle_mcp_tool_call_end", "if", "method_call/else_block", "if payload.turn_id.is_empty()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1051, 1044, "ThreadHistoryBuilder", "handle_collab_agent_spawn_end", "match_guard", "path/guard_arm", "if has_receiver");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1168, 1163, "ThreadHistoryBuilder", "handle_collab_waiting_end", "if", "let_chain/no_else", "if let Some(turn) = &mut self.current_turn && let Some(index) = turn.item_index.position(&turn.items, &payload.call_id) && matches!( &turn.items[index], ThreadItemPayload::CollabAgentToolCall { tool: CollabAgentTool::Wait, status: CollabAgentToolCallStatus::Completed | CollabAgentToolCallStatus::Failed, .. } )");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1182, 1163, "ThreadHistoryBuilder", "handle_collab_waiting_end", "if", "method_call/else_block", "if payload .statuses .values() .any(|status| matches!(status, AgentStatus::Errored(_) | AgentStatus::NotFound))");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1356, 1347, "ThreadHistoryBuilder", "upsert_review_mode_item", "if", "logic/no_else", "if !current_turn_matches && !self.turns.iter().any(|turn| turn.id == turn_id)");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1366, 1365, "ThreadHistoryBuilder", "handle_error", "if", "negation/no_else", "if !payload.affects_turn_status()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1370, 1365, "ThreadHistoryBuilder", "handle_error", "if", "let/else_block", "if let Some(turn) = self.current_turn.as_mut()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1377, 1365, "ThreadHistoryBuilder", "handle_error", "if", "let/no_else", "if let Some(changed_turn) = changed_turn");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1386, 1382, "ThreadHistoryBuilder", "handle_turn_aborted", "if", "let/no_else", "if let Some(error) = terminal_error.as_ref()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1393, 1382, "ThreadHistoryBuilder", "handle_turn_aborted", "if", "let/no_else", "if let Some(turn_id) = payload.turn_id.as_deref()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1395, 1382, "ThreadHistoryBuilder", "handle_turn_aborted", "if", "let/no_else", "if let Some(turn) = self.current_turn.as_mut().filter(|turn| turn.id == turn_id)");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1402, 1382, "ThreadHistoryBuilder", "handle_turn_aborted", "if", "let/no_else", "if let Some(turn) = self.turns.iter_mut().find(|turn| turn.id == turn_id)");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1410, 1382, "ThreadHistoryBuilder", "handle_turn_aborted", "if", "let_chain/no_else", "if let Some(turn) = self.current_turn.as_mut() && (payload.turn_id.is_none() || turn.has_generated_id)");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1435, 1432, "ThreadHistoryBuilder", "handle_turn_complete", "if", "let/else_if", "if let Some(error) = terminal_error.as_ref()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1438, 1432, "ThreadHistoryBuilder", "handle_turn_complete", "else_if", "macro/no_else", "if matches!(turn.status, TurnStatus::Completed | TurnStatus::InProgress)");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1447, 1432, "ThreadHistoryBuilder", "handle_turn_complete", "if", "let/no_else", "if let Some(current_turn) = self .current_turn .as_mut() .filter(|turn| turn.id == payload.turn_id)");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1458, 1432, "ThreadHistoryBuilder", "handle_turn_complete", "if", "let/no_else", "if let Some(turn) = self .turns .iter_mut() .find(|turn| turn.id == payload.turn_id)");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1463, 1432, "ThreadHistoryBuilder", "handle_turn_complete", "if", "let/else_if", "if let Some(error) = terminal_error.as_ref()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1466, 1432, "ThreadHistoryBuilder", "handle_turn_complete", "else_if", "macro/no_else", "if matches!(turn.status, TurnStatus::Completed | TurnStatus::InProgress)");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1477, 1432, "ThreadHistoryBuilder", "handle_turn_complete", "if", "let/no_else", "if let Some(current_turn) = self.current_turn.as_mut()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1497, 1493, "ThreadHistoryBuilder", "handle_thread_rollback", "if", "comparison/else_if", "if n >= self.turns.len()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1499, 1493, "ThreadHistoryBuilder", "handle_thread_rollback", "else_if", "comparison/else_block", "if n == 0");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1509, 1493, "ThreadHistoryBuilder", "handle_thread_rollback", "if", "comparison/else_block", "if n >= self.turns.len()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1520, 1519, "ThreadHistoryBuilder", "finish_current_turn", "if", "let/no_else", "if let Some(turn) = self.current_turn.take()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1521, 1519, "ThreadHistoryBuilder", "finish_current_turn", "if", "logic/no_else", "if turn.items.is_empty() && !turn.opened_explicitly && !turn.saw_compaction");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1531, 1528, "ThreadHistoryBuilder", "new_turn", "if", "comparison/else_block", "if self.next_rollout_index == 0");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1557, 1556, "ThreadHistoryBuilder", "ensure_turn", "if", "method_call/no_else", "if self.current_turn.is_none()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1563, 1556, "ThreadHistoryBuilder", "ensure_turn", "if", "let/no_else", "if let Some(turn) = self.current_turn.as_mut()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1578, 1570, "ThreadHistoryBuilder", "push_item_in_current_turn", "if", "let/no_else", "if let Some((turn_id, item)) = changed_item");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1600, 1598, "ThreadHistoryBuilder", "upsert_item", "if", "let/else_block", "if let Some(turn_id) = turn_id");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1614, 1598, "ThreadHistoryBuilder", "upsert_item", "if", "path/no_else", "if tracking_changes");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1626, 1625, "ThreadHistoryBuilder", "record_changed_item", "if", "let/no_else", "if let Some(change_set) = self.active_change_set.as_mut()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1635, 1634, "ThreadHistoryBuilder", "record_changed_pending_turn", "if", "method_call/no_else", "if self.is_tracking_changes()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1641, 1640, "ThreadHistoryBuilder", "record_changed_turn", "if", "let/no_else", "if let Some(change_set) = self.active_change_set.as_mut()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1647, 1646, "ThreadHistoryBuilder", "record_removed_turn_ids", "if", "let/no_else", "if let Some(change_set) = self.active_change_set.as_mut()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1660, 1658, "ThreadHistoryBuilder", "build_user_inputs", "if", "logic/no_else", "if !payload.text_elements.is_empty() || !payload.message.trim().is_empty()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1672, 1658, "ThreadHistoryBuilder", "build_user_inputs", "if", "path/else_if", "if has_complete_image_order");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1709, 1658, "ThreadHistoryBuilder", "build_user_inputs", "else_if", "let/no_else", "if let Some(images) = &payload.images");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1717, 1658, "ThreadHistoryBuilder", "build_user_inputs", "if", "let_chain/no_else", "if !has_complete_image_order && let Some(file_ids) = &payload.file_ids");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1733, 1658, "ThreadHistoryBuilder", "build_user_inputs", "if", "method_call/else_if", "if payload.has_complete_audio_order()");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1767, 1658, "ThreadHistoryBuilder", "build_user_inputs", "else_if", "let/else_if", "if let Some(audio) = &payload.audio_references");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1771, 1658, "ThreadHistoryBuilder", "build_user_inputs", "else_if", "let/no_else", "if let Some(audio) = &payload.audio");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1831, 1830, "TurnItemIndex", "push", "if", "let/no_else", "if let Some(positions) = &mut self.positions");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1844, 1839, "TurnItemIndex", "position", "if", "logic/no_else", "if self.positions.is_none() && items.len() >= TURN_ITEM_INDEX_THRESHOLD");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1873, 1870, "TurnItemIndex", "remove", "if", "comparison/no_else", "if items.len() != before");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1884, 1879, "TurnItemIndex", "upsert", "if", "let/else_block", "if let Some(index) = self.position(items, item.id())");
    ("app-server-protocol", "src/protocol/thread_history.rs", 1920, 1919, "PendingTurn", "record_item_times", "if", "logic/no_else", "if times.started_at_ms.is_some() || times.completed_at_ms.is_some()");
    ("app-server-protocol", "src/protocol/turn_items_view.rs", 34, 10, "TurnItemsView", "project_items", "match_guard", "comparison/guard_arm", "if prompt.borrow().id() != agent_message.borrow().id()");
    ("app-server-protocol", "src/protocol/turn_items_view.rs", 59, 47, "TurnItemsView", "is_delivered_prompt", "if", "let/no_else", "if let Some(kind) = kind");
    ("app-server-protocol", "src/protocol/v2/config.rs", 124, 117, "ConfigLayerSource", "precedence", "if", "method_call/else_block", "if profile.is_some()");
    ("app-server-protocol", "src/protocol/v2/item.rs", 301, 294, "ThreadItem", "new", "if", "let/no_else", "if let ThreadItemPayload::ImageGeneration(image) = &mut payload");
    ("app-server-protocol", "src/protocol/v2/item.rs", 306, 294, "ThreadItem", "new", "if", "let/no_else", "if let (Some(path), None) = (foreign, &image.saved_path_uri)");
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 689, 683, "SandboxPolicy", "permission_profile", "if", "let/no_else", "if let Self::WorkspaceWrite { writable_roots, network_access, exclude_tmpdir_env_var, exclude_slash_tmp, } = self");
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 702, 683, "SandboxPolicy", "permission_profile", "if", "logic/no_else", "if cwd.is_none_or(|cwd| cwd.to_abs_path().is_err()) || roots.iter().any(|root| root.to_abs_path().is_err())");
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 707, 683, "SandboxPolicy", "permission_profile", "if", "deref/else_block", "if *network_access");
    ("app-server-protocol", "src/protocol/v2/permissions.rs", 755, 727, "SandboxPolicy", "try_to_core", "if", "negation/no_else", "if !path.is_absolute()");
    ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 32, 22, "FilePatch", "new", "if", "logic/no_else", "if item_id.is_empty() || changes.is_empty()");
    ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 84, 72, "FilePatch", "finish", "if", "logic/no_else", "if file.renamed_to.is_some() && origin != &file.path");
    ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 88, 72, "FilePatch", "finish", "if", "method_call/no_else", "if last .insert(destination, (origin, &mut file.added, &mut file.removed)) .is_some()");
    ("app-server-protocol", "src/turn_metadata_extractors/file_edits.rs", 99, 72, "FilePatch", "finish", "if", "comparison/no_else", "if origin != &edit.path");
    ("app-server-protocol", "src/turn_metadata_extractors/mcp.rs", 181, 168, "Receipt<'a>", "new", "if", "comparison/no_else", "if server == \"codex_apps\"");
    ("app-server-protocol", "src/turn_metadata_extractors/mcp.rs", 182, 168, "Receipt<'a>", "new", "if", "let_chain/no_else", "if let Some(blocks) = structured[\"content\"].as_array() && let Some(is_error) = structured[\"isError\"].as_bool() && let Some(inner_meta) = structured.get(\"meta\") && let Some(inner) = structured.get(\"structuredContent\")");
    ("app-server-protocol", "src/turn_metadata_extractors/mcp.rs", 190, 168, "Receipt<'a>", "new", "if", "negation/no_else", "if !inner_meta.is_null()");
  ]
