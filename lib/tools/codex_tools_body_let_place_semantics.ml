(*
   Completeness deepening round 53 (2026-12-25, tools line):
   body-level remaining plain place-expression let bindings
   [let <pat> = <place>;] (495 occurrences over 16 of
   the 18 owning crates; see codex_body_let_place_semantics
   for the census definition, the 64,250 primary-lens total
   and the shared semantic core). This module bodies
   remaining crates 98 occurrences (test-file 11; code-mode-
   runtime 27, shell-command 25, ext/goal 7, exec-server-protocol
   6, apply-patch 5, code-mode 5, file-search 5, file-watcher 5,
   tools 5, code-mode-host 4, git-utils 3, file-system 1)
   semantic 1:1, each occurrence a record of source, line,
   end_line, pattern_kind ([ident] / [mut-ident] / [struct] /
   [tuple] / [slice] / [ctor]), place_kind (prefix and shape:
   [plain]/[ref]/[ref-mut]/[reborrow]/[deref] over
   [ident]/[field]/[path]/[index]), context (what immediately
   precedes the binding), terminator ([semicolon]) and
   binding text verbatim with whitespace outside string
   literals collapsed (comments dropped where collapsing
   would let them swallow code), in source order. ococ
   overlap: OCaml rebinds values and record fields with
   [let] too but has no Rust place/borrow distinction,
   [&mut] exclusive reborrow or index-place surface;
   registered only, no replacement.
*)

open Codex_body_let_place_semantics

let bodied_occurrences = 98

let all_occurrences : place_let list = [
  { source = "apply-patch/src/invocation.rs"; line = 178; end_line = 178;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let ApplyPatchArgs { patch, hunks, .. } = args;" };
  { source = "apply-patch/src/invocation.rs"; line = 434; end_line = 434;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "block-head"; terminator = "semicolon";
    text = "let node = capture.node;" };
  { source = "apply-patch/src/invocation.rs"; line = 435; end_line = 435;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let text = &src[node.byte_range()];" };
  { source = "apply-patch/src/lib.rs"; line = 446; end_line = 446;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let ApplyPatchOptions { follow_symlinks } = options;" };
  { source = "apply-patch/src/parser.rs"; line = 241; end_line = 241;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let inner_lines = &original_lines[1..original_lines.len() - 1];" };
  { source = "code-mode-host/src/grpc/events.rs"; line = 50; end_line = 54;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let QueuedEvent { message, _queue_permit, _cell_permit, } = \
     event;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 176; end_line = 176;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session_id = session.id;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 230; end_line = 230;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let catalog_revision = request.catalog_revision;" };
  { source = "code-mode-host/tests/capacity.rs"; line = 88; end_line = 88;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let session = &sessions[index % sessions.len()];" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 120; end_line = 126;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let CellContext { runtime_tx, runtime_control_tx, \
     runtime_terminate_handle, cell_state, mut output, } = \
     context;" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 186; end_line = 186;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mode = observation.mode;" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 59; end_line = 59;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let tail = &text[prefix_len..];" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 61; end_line = 61;
    pattern_kind = "mut-ident"; place_kind = "ref-index";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut suffix = &tail[omitted..];" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 332; end_line = 332;
    pattern_kind = "ident"; place_kind = "ref-mut-field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let used = &mut self.content_bytes;" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 333; end_line = 333;
    pattern_kind = "ident"; place_kind = "ref-mut-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cursor = &mut self.cursor;" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 335; end_line = 335;
    pattern_kind = "ident"; place_kind = "ref-mut-index";
    context = "block-head"; terminator = "semicolon";
    text = "let slot = &mut self.tail[*cursor];" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 347; end_line = 347;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let front = &text.blocks[0][text.front_offset..];" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 37; end_line = 37;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let CollectedOutput { items, gaps } = output;" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 120; end_line = 123;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let OutputBoundary { item_index, text_offset, } = boundary;" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 25; end_line = 25;
    pattern_kind = "ident"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let limit = DEFAULT_MAX_OUTPUT_TOKENS_PER_EXEC_CALL;" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 146; end_line = 146;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut collected = collected;" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 158; end_line = 158;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected = items;" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 235; end_line = 235;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut pending_promise = pending_promise;" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 40; end_line = 40;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let timeout_id = state.next_timeout_id;" };
  { source = "code-mode-runtime/src/service.rs"; line = 183; end_line = 183;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let max_output_tokens = request.max_output_tokens;" };
  { source = "code-mode-runtime/src/service.rs"; line = 221; end_line = 221;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "block-head"; terminator = "semicolon";
    text = "let max_output_tokens = request.max_output_tokens;" };
  { source = "code-mode-runtime/src/service.rs"; line = 257; end_line = 261;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let WaitRequest { cell_id, yield_time_ms, max_output_tokens, \
     } = request;" };
  { source = "code-mode-runtime/src/service.rs"; line = 299; end_line = 302;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let TerminateRequest { cell_id, max_output_tokens, } = request;" };
  { source = "code-mode-runtime/src/service.rs"; line = 325; end_line = 325;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "block-head"; terminator = "semicolon";
    text = "let cell_id = request.cell_id;" };
  { source = "code-mode-runtime/src/ui/watchdog.rs"; line = 42; end_line = 42;
    pattern_kind = "tuple"; place_kind = "reborrow-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let (lock, changed) = &*shared;" };
  { source = "code-mode-runtime/src/ui/watchdog.rs"; line = 73; end_line = 73;
    pattern_kind = "tuple"; place_kind = "reborrow-field";
    context = "block-head"; terminator = "semicolon";
    text = "let (lock, changed) = &*self.observer.0;" };
  { source = "code-mode-runtime/src/ui/watchdog.rs"; line = 98; end_line = 98;
    pattern_kind = "tuple"; place_kind = "reborrow-field";
    context = "block-head"; terminator = "semicolon";
    text = "let (lock, changed) = &*self.observer.0;" };
  { source = "code-mode-runtime/src/ui/watchdog.rs"; line = 118; end_line = 118;
    pattern_kind = "tuple"; place_kind = "reborrow-field";
    context = "block-head"; terminator = "semicolon";
    text = "let (lock, changed) = &*self.0;" };
  { source = "code-mode-runtime/src/ui/watchdog.rs"; line = 134; end_line = 134;
    pattern_kind = "tuple"; place_kind = "reborrow-field";
    context = "block-head"; terminator = "semicolon";
    text = "let (lock, changed) = &*self.observer.0;" };
  { source = "code-mode-runtime/src/ui/watchdog_tests.rs"; line = 15; end_line = 15;
    pattern_kind = "tuple"; place_kind = "reborrow-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (lock, _) = &*watchdog.observer.0;" };
  { source = "code-mode-runtime/src/ui/watchdog_tests.rs"; line = 19; end_line = 19;
    pattern_kind = "ident"; place_kind = "ref-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watchdog = &watchdog;" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 135; end_line = 135;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation_id = call.invocation_id;" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 184; end_line = 184;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let limits = &options.cell_execution_limits;" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 225; end_line = 225;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut claim = ownership;" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 348; end_line = 348;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_cell_id = request.cell_id;" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 238; end_line = 238;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let execution_closed = execution.closed;" };
  { source = "exec-server-protocol/src/capabilities_tests.rs"; line = 97; end_line = 97;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut legacy_response = response;" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 479; end_line = 494;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let WireExecParams { process_id, metadata, argv, cwd, \
     env_policy, shell_snapshot, env, tty, pipe_stdin, arg0, \
     sandbox, enforce_managed_network, managed_network, \
     network_proxy, } = wire;" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1048; end_line = 1048;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let $request { $($field,)+ sandbox } = request;" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1059; end_line = 1059;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let Self { $($field,)+ sandbox } = self;" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1087; end_line = 1087;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let Self { id, path, sandbox } = self;" };
  { source = "exec-server-protocol/src/rpc.rs"; line = 66; end_line = 66;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut remaining = MAX_JSONRPC_VALUE_NODES;" };
  { source = "ext/goal/src/api.rs"; line = 153; end_line = 159;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let GoalSetRequest { thread_id, objective, status, \
     token_budget, max_goal_token_budget, } = request;" };
  { source = "ext/goal/src/extension.rs"; line = 111; end_line = 111;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let enabled = config.enabled;" };
  { source = "ext/goal/src/extension.rs"; line = 232; end_line = 232;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let enabled = config.enabled;" };
  { source = "ext/goal/src/extension.rs"; line = 527; end_line = 527;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let turn_id = input.turn_id;" };
  { source = "ext/goal/src/extension.rs"; line = 546; end_line = 546;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let goal = progress.goal;" };
  { source = "ext/goal/src/runtime.rs"; line = 296; end_line = 296;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let accounting = &self.inner.accounting_state;" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1736; end_line = 1736;
    pattern_kind = "ident"; place_kind = "plain-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session_source = SessionSource::Cli;" };
  { source = "file-search/src/lib.rs"; line = 186; end_line = 192;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let FileSearchOptions { limit, exclude, threads, index_unit, \
     respect_gitignore, } = options;" };
  { source = "file-search/src/lib.rs"; line = 438; end_line = 438;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "block-head"; terminator = "semicolon";
    text = "let roots = &inner.search_directories;" };
  { source = "file-search/src/lib.rs"; line = 486; end_line = 486;
    pattern_kind = "ident"; place_kind = "ref-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let seen_paths = &seen_paths;" };
  { source = "file-search/src/lib.rs"; line = 649; end_line = 649;
    pattern_kind = "tuple"; place_kind = "ref-field";
    context = "block-head"; terminator = "semicolon";
    text = "let (cv, mutex) = &self.completed;" };
  { source = "file-search/src/lib.rs"; line = 659; end_line = 659;
    pattern_kind = "tuple"; place_kind = "ref-field";
    context = "block-head"; terminator = "semicolon";
    text = "let (cv, mutex) = &self.completed;" };
  { source = "file-system/src/lib.rs"; line = 491; end_line = 501;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let FileSystemSandboxContext { permissions, \
     sandbox_override, cwd, workspace_roots, user_home_dir, \
     temporary_directories, windows_sandbox_selection, \
     windows_sandbox_proxy_settings_mode, use_legacy_landlock, } \
     = sandbox;" };
  { source = "file-watcher/src/lib.rs"; line = 414; end_line = 414;
    pattern_kind = "ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let raw_tx_clone = raw_tx;" };
  { source = "file-watcher/src/lib.rs"; line = 456; end_line = 456;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let subscriber_id = state.next_subscriber_id;" };
  { source = "file-watcher/src/lib.rs"; line = 786; end_line = 786;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let count = subscriber_watch_state.count;" };
  { source = "file-watcher/src/lib.rs"; line = 882; end_line = 882;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut ancestor = requested_parent;" };
  { source = "file-watcher/src/lib.rs"; line = 944; end_line = 944;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "block-head"; terminator = "semicolon";
    text = "let requested = &subscriber_watch.requested;" };
  { source = "git-utils/src/git_process.rs"; line = 66; end_line = 66;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-attribute"; terminator = "semicolon";
    text = "let mut process_tree = process_tree;" };
  { source = "git-utils/src/info.rs"; line = 728; end_line = 728;
    pattern_kind = "ident"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let file_owned = file;" };
  { source = "git-utils/src/info/remotes.rs"; line = 169; end_line = 169;
    pattern_kind = "ident"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let null_device = DISABLED_HOOKS_PATH;" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 186; end_line = 186;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let token = &script[start..end];" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 415; end_line = 415;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut index = start;" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 417; end_line = 417;
    pattern_kind = "ident"; place_kind = "plain-index";
    context = "block-head"; terminator = "semicolon";
    text = "let ch = chars[index];" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 448; end_line = 448;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let arg = &args[idx];" };
  { source = "shell-command/src/parse_command.rs"; line = 1616; end_line = 1616;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let arg = &args_no_connector[i];" };
  { source = "shell-command/src/parse_command.rs"; line = 1921; end_line = 1921;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let arg = &args[i];" };
  { source = "shell-command/src/parse_command.rs"; line = 1999; end_line = 1999;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let a = &args_no_connector[i];" };
  { source = "shell-command/src/parse_command.rs"; line = 2213; end_line = 2213;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let args = &tokens[1..];" };
  { source = "shell-command/src/parse_command.rs"; line = 2230; end_line = 2230;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let token = &tokens[i];" };
  { source = "shell-command/src/parse_command.rs"; line = 2611; end_line = 2611;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let n = &tail[i + 1];" };
  { source = "shell-command/src/parse_command.rs"; line = 2652; end_line = 2652;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let v = &first[2..];" };
  { source = "shell-command/src/parse_command.rs"; line = 2664; end_line = 2664;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let n = &tail[i + 1];" };
  { source = "shell-command/src/powershell.rs"; line = 48; end_line = 48;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let shell = &command[0];" };
  { source = "shell-command/src/powershell.rs"; line = 59; end_line = 59;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let flag = &command[i];" };
  { source = "shell-command/src/powershell.rs"; line = 65; end_line = 65;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let script = &command[i + 1];" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 307; end_line = 307;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut remaining = captured;" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 316; end_line = 316;
    pattern_kind = "ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environment = remaining;" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 318; end_line = 318;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let environment = &environment[..environment.len() - \
     remaining.len() - 1];" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 459; end_line = 459;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let record = &remaining[..boundary];" };
  { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 44; end_line = 54;
    pattern_kind = "struct"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let SnapshotCredentialEnvironment { original, restored, \
     configured, discovered, allowed, is_allowed_unset, \
     brokered_keys, brokered_alias_keys, allowed_brokered_keys, } \
     = environment;" };
  { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 103; end_line = 103;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut remaining = value;" };
  { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 172; end_line = 172;
    pattern_kind = "ident"; place_kind = "plain-field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = export.key;" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 164; end_line = 164;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let text = &script[start..end.map_or(node.end_byte(), \
     |child| child.start_byte())];" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 369; end_line = 369;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut previous = node;" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 455; end_line = 455;
    pattern_kind = "ident"; place_kind = "ref-index";
    context = "block-head"; terminator = "semicolon";
    text = "let gap = &script[left_end..right_start];" };
  { source = "tools/src/code_mode_tests.rs"; line = 23; end_line = 23;
    pattern_kind = "ident"; place_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let default_code_mode = \
     codex_code_mode::DEFAULT_INPUT_SCHEMA_MAX_BYTES;" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 79; end_line = 79;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut namespaces = original_namespaces;" };
  { source = "tools/src/response_history.rs"; line = 41; end_line = 41;
    pattern_kind = "mut-ident"; place_kind = "plain-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut remaining_budget = max_tokens;" };
  { source = "tools/src/tool_call.rs"; line = 127; end_line = 127;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "block-head"; terminator = "semicolon";
    text = "let id = &self.environment_id;" };
  { source = "tools/tests/json_schema_policy_fixtures.rs"; line = 196; end_line = 196;
    pattern_kind = "ident"; place_kind = "ref-field";
    context = "block-head"; terminator = "semicolon";
    text = "let name = &fixture_tool.name;" };
]
