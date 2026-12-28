(* Cli upstream unit-test assertion semantics: exec
   (exec/src cli/lib/event-processor/remote/main; upstream 52baeae, 2026-12-24 completeness
   round).  76 cases, 166 assert macros.
   Row shape: codex_cli_unit_assertion_surface. *)

open Codex_cli_unit_assertion_surface

let exec_assertion_cases =
  [
    (* exec/src/cli_tests.rs *)
    ua "exec/src/cli_tests.rs" "cloud_exec_rejects_unsupported_options_before_starting_a_thread" "sync"
      "-" "platform" "try_parse_from,once,validate_cloud" 2
      ("holds(cli.cloud.enabled); holds(crate::remote::validate_cloud(&cli).is_err()) ;; idioms: is_errx1, unwrap-okx1 ;; literals: --cloud | --ephe"
       ^ "meral | hello | review | --uncommitted | fork | thread | resume");
    ua "exec/src/cli_tests.rs" "cloud_exec_keeps_explicit_effort_out_of_config_overrides" "sync"
      "-" "pure" "nil,for,parse_from,validate_cloud" 3
      ("eq(cli.conversation.effort.as_ref().unwrap().as_str() = level); holds(crate::remote::validate_cloud(&cli).is_err()); holds(typo.apply_conver"
       ^ "sation_options().is_err()) ;; idioms: is_errx2, unwrap-okx4 ;; literals: high | resume | disabled | codex-exec | --cloud | --effort | hello "
       ^ "| model_reasoning_effort=low");
    ua "exec/src/cli_tests.rs" "resume_parses_prompt_after_global_flags" "sync"
      "-" "process" "parse_from" 5
      ("holds(cli.ephemeral); holds(cli.ignore_user_config); holds(cli.ignore_rules); eq(cli.cyber_access_program = Some(CyberAccessProgramCliArg::D"
       ^ "aybreakBlue)); eq(effective_prompt.as_deref() = Some(PROMPT)) ;; literals: echo resume-with-global-flags-after-subcommand | codex-exec | res"
       ^ "ume | --last | --json | --model | gpt-5.2-codex | --cyber-access-program");
    ua "exec/src/cli_tests.rs" "resume_accepts_output_flags_after_subcommand" "sync"
      "-" "process" "parse_from" 4
      ("eq(cli.last_message_file = Some(PathBuf::from(\"/tmp/resume-output.md\"))); eq(cli.output_schema = Some(PathBuf::from(\"/tmp/schema.json\"))); e"
       ^ "q(args.session_id.as_deref() = Some(\"session-123\")); eq(args.prompt.as_deref() = Some(PROMPT)) ;; literals: echo resume-with-output-file | c"
       ^ "odex-exec | resume | session-123 | -o | /tmp/resume-output.md | --output-schema | /tmp/schema.json");
    ua "exec/src/cli_tests.rs" "fork_parses_prompt_after_global_flags" "sync"
      "-" "process" "parse_from" 5
      ("holds(cli.json); holds(cli.ephemeral); eq(cli.thread_source = Some(ThreadSource::Feature(\"automated_review\".to_string()))); eq(args.session_"
       ^ "id = \"session-123\"); eq(args.prompt.as_deref() = Some(PROMPT)) ;; literals: continue on the fork | codex-exec | fork | session-123 | --json "
       ^ "| --model | gpt-5.2-codex | --thread-source");
    ua "exec/src/cli_tests.rs" "parses_config_isolation_flags" "sync"
      "-" "pure" "parse_from" 2
      "holds(cli.ignore_user_config); holds(cli.ignore_rules) ;; literals: codex-exec | --ignore-user-config | --ignore-rules | summarize";
    ua "exec/src/cli_tests.rs" "approve_for_me_flag_applies_to_resume_when_passed_at_exec_root" "sync"
      "-" "pure" "parse_from" 1
      "holds(cli.auto_review) ;; literals: --approve-for-me | --not-so-yolo | codex-exec | resume | --last";
    ua "exec/src/cli_tests.rs" "approve_for_me_flag_conflicts_with_other_sandbox_modes" "sync"
      "-" "pure" "try_parse_from" 1
      ("eq(error.kind() = clap::error::ErrorKind::ArgumentConflict) ;; idioms: expect_errx1 ;; literals: --sandbox | read-only | --dangerously-bypas"
       ^ "s-approvals-and-sandbox | codex-exec | --approve-for-me | summarize | flags should conflict");
    ua "exec/src/cli_tests.rs" "worktree_flag_is_accepted_after_fork_subcommand" "sync"
      "-" "process" "try_parse_from" 2
      ("holds(cli.worktree); holds(matches!(cli.command, Some(Command::Fork(_)))) ;; idioms: expect-okx1 ;; literals: codex-exec | fork | session-id"
       ^ " | --worktree | worktree should be a global exec argument");
    ua "exec/src/cli_tests.rs" "worktree_flag_is_accepted_before_fork_subcommand" "sync"
      "-" "process" "try_parse_from" 2
      ("holds(cli.worktree); holds(matches!(cli.command, Some(Command::Fork(_)))) ;; idioms: expect-okx1 ;; literals: codex-exec | --worktree | fork"
       ^ " | session-id | worktree should be accepted before the fork subcommand");
    ua "exec/src/cli_tests.rs" "prompt_options_require_a_local_exec_prompt_resume_or_fork" "sync"
      "-" "snapshot,platform" "parse_from,once,message" 4
      ("eq(remote = cloud); eq(review = cloud); snapshot(message(\"--approvals-reviewer\", \"user\")); snapshot(message(\"--web-search\", \"disabled\")) ;; "
       ^ "idioms: unwrap_errx1 ;; literals: --cloud | hello | --remote | unix:// | resume | --last | review | --uncommitted");
    ua "exec/src/cli_tests.rs" "reviewer_option_rejects_the_auto_review_preset" "sync"
      "-" "pure" "try_parse_from" 1
      ("holds(cli.apply_launch_flags().is_err()) ;; idioms: is_errx1, unwrap-okx1 ;; literals: codex-exec | --approve-for-me | fork | session-id | -"
       ^ "-approvals-reviewer | user");
    ua "exec/src/cli_tests.rs" "subagent_preference_follows_the_last_flag_on_local_prompts" "sync"
      "-" "pure" "for,try_parse_from,once" 2
      ("eq(cli.prompt.as_deref() = prompt); eq(cli.config_overrides.raw_overrides = expected.as_slice()) ;; idioms: unwrap-okx2 ;; literals: hello |"
       ^ " -- | --subagents | --no-subagents | codex-exec | agents.enabled={v}");
    ua "exec/src/cli_tests.rs" "subagent_flags_require_a_fresh_local_exec_prompt" "sync"
      "-" "platform" "try_parse_from,once" 1
      ("holds(cli.apply_launch_flags().is_err()) ;; idioms: is_errx1, unwrap-okx1 ;; literals: --subagents | review | --uncommitted | --no-subagents"
       ^ " | resume | --last | fork | id");
    (* exec/src/event_processor_with_human_output_tests.rs *)
    ua "exec/src/event_processor_with_human_output_tests.rs" "mcp_progress_prints_changed_messages_for_active_calls" "sync"
      "-" "env,process,network/mock,snapshot" "var_os,current_exe,from_utf8,create_with_ansi,for" 2
      ("holds(output.status.success()); snapshot(String::from_utf8(output.stderr)?) ;; idioms: cmd-successx1 ;; literals: CODEX_EXEC_MCP_PROGRESS_TE"
       ^ "ST_CHILD | --exact | event_processor_with_human_output::tests::mcp_progress_prints_changed\226\128\166 | --nocapture | 1 | {output:?} | \010        mcp: d"
       ^ "ata/query started\010        mcp: data/query Queued\010     \226\128\166 | thread-1");
    ua "exec/src/event_processor_with_human_output_tests.rs" "turn_diff_notifications_render_only_changes" "sync"
      "-" "env,process,network/mock,snapshot,auth-fixture" "var_os,current_exe,from_utf8_lossy,from_utf8,for" 4
      ("holds(output.status.success()); holds(String::from_utf8_lossy(&output.stdout).contains(\"1 passed\")); snapshot(String::from_utf8(output.stder"
       ^ "r)?); eq(processor.process_server_notification(ServerNotification::TurnDiffUpdated( codex_app_serv\226\128\166 = crate::event_processor::CodexStatus::R"
       ^ "unning) ;; idioms: cmd-successx1 ;; literals: CODEX_EXEC_TURN_DIFF_TEST_CHILD | --exact | event_processor_with_human_output::tests::turn_dif"
       ^ "f_notifications_ren\226\128\166 | --nocapture | 1 | {output:?} | 1 passed | \010        turn-1\010        @@ -1 +1 @@\010        -value=1\010        +value=2\226\128\166");
    ua "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_both_streams_are_terminals" "sync"
      "-" "pure" "should_print_final_message_to_stdout" 1
      "holds(!should_print_final_message_to_stdout( Some(\"hello\"), /*stdout_is_terminal*/ true, /*stderr_is_terminal*/ true )) ;; literals: hello";
    ua "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stdout_is_not_terminal" "sync"
      "-" "pure" "should_print_final_message_to_stdout" 1
      "holds(should_print_final_message_to_stdout( Some(\"hello\"), /*stdout_is_terminal*/ false, /*stderr_is_terminal*/ true )) ;; literals: hello";
    ua "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stderr_is_not_terminal" "sync"
      "-" "pure" "should_print_final_message_to_stdout" 1
      "holds(should_print_final_message_to_stdout( Some(\"hello\"), /*stdout_is_terminal*/ true, /*stderr_is_terminal*/ false )) ;; literals: hello";
    ua "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_missing" "sync"
      "-" "pure" "should_print_final_message_to_stdout" 1
      "holds(!should_print_final_message_to_stdout( /*final_message*/ None, /*stdout_is_terminal*/ false, /*stderr_is_terminal*/ false ))";
    ua "exec/src/event_processor_with_human_output_tests.rs" "prints_final_tty_message_when_not_yet_rendered" "sync"
      "-" "pure" "should_print_final_message_to_tty" 1
      ("holds(should_print_final_message_to_tty( Some(\"hello\"), /*final_message_rendered*/ false, /*stdout_is_terminal*/ true, /*stderr_is_term\226\128\166) ;;"
       ^ " literals: hello");
    ua "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_tty_message_when_already_rendered" "sync"
      "-" "pure" "should_print_final_message_to_tty" 1
      ("holds(!should_print_final_message_to_tty( Some(\"hello\"), /*final_message_rendered*/ true, /*stdout_is_terminal*/ true, /*stderr_is_term\226\128\166) ;;"
       ^ " literals: hello");
    ua "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_prefers_summary_when_raw_reasoning_is_hidden" "sync"
      "-" "pure" "reasoning_text" 1
      "eq(text.as_deref() = Some(\"summary\")) ;; literals: summary | raw";
    ua "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_uses_raw_content_when_enabled" "sync"
      "-" "pure" "reasoning_text" 1
      "eq(text.as_deref() = Some(\"raw\")) ;; literals: summary | raw";
    ua "exec/src/event_processor_with_human_output_tests.rs" "summarizes_disabled_permission_profile_as_danger_full_access" "sync"
      "-" "pure" "from_abs_path,test_path_buf,summarize_permission_profile,from_ref" 1
      ("eq(summarize_permission_profile( &PermissionProfile::Disabled, &cwd, std::slice::from_ref(&c\226\128\166 = \"danger-full-access\") ;; literals: /tmp | da"
       ^ "nger-full-access");
    ua "exec/src/event_processor_with_human_output_tests.rs" "summarizes_external_permission_profile" "sync"
      "-" "pure" "from_abs_path,test_path_buf,summarize_permission_profile,from_ref,sandbox" 1
      ("eq(summarize_permission_profile( &PermissionProfile::External { network: NetworkSandboxPolic\226\128\166 = \"external-sandbox (network access enabled)\")"
       ^ " ;; literals: /tmp | external-sandbox (network access enabled)");
    ua "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_workspace_write_permission_profile" "sync"
      "-" "pure" "test_path_buf,from_runtime_permissions,restricted,summarize_permission_profile,from_abs_path" 1
      ("eq(summarize_permission_profile( &profile, &PathUri::from_abs_path(&cwd), &[cwd.clone().into\226\128\166 = format!(\"workspace-write [workdir, {}]\", cac"
       ^ "he_root.display())) ;; literals: /tmp/project | /tmp/cache | workspace-write [workdir, {}]");
    ua "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_read_only_permission_profile" "sync"
      "-" "pure" "from_abs_path,test_path_buf,from_runtime_permissions,restricted,summarize_permission_profile,from_ref" 1
      "eq(summarize_permission_profile(&profile, &cwd, std::slice::from_ref(&cwd)) = \"read-only\") ;; literals: /tmp/project | read-only";
    ua "exec/src/event_processor_with_human_output_tests.rs" "config_summary_entries_include_only_writable_workspace_roots" "async"
      "-" "fs-temp,snapshot" "tempdir,from_runtime_permissions,restricted,config_summary_entries" 1
      ("snapshot(sandbox_summary) ;; idioms: expect-okx7 ;; literals: create codex home | create cwd | create extra root | create read-only root | b"
       ^ "uild default config | set permission profile | gpt-5.4 | sandbox");
    ua "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_uses_latest_agent_message" "sync"
      "-" "pure" "final_message_from_turn_items" 1
      "eq(message.as_deref() = Some(\"second\")) ;; literals: msg-1 | first | plan-1 | plan | msg-2 | second";
    ua "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_falls_back_to_latest_plan" "sync"
      "-" "pure" "final_message_from_turn_items" 1
      "eq(message.as_deref() = Some(\"final plan\")) ;; literals: reasoning-1 | inspect | plan-1 | first plan | plan-2 | final plan";
    ua "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_recovers_final_message_from_turn_items" "sync"
      "-" "network/mock,auth-fixture" "untimed" 2
      ("eq(status = crate::event_processor::CodexStatus::InitiateShutdown); eq(processor.final_message.as_deref() = Some(\"final answer\")) ;; literal"
       ^ "s: thread-1 | turn-1 | msg-1 | final answer");
    ua "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_overwrites_stale_final_message_from_turn_items" "sync"
      "-" "network/mock,auth-fixture" "untimed" 3
      ("eq(status = crate::event_processor::CodexStatus::InitiateShutdown); eq(processor.final_message.as_deref() = Some(\"final answer\")); holds(!pr"
       ^ "ocessor.final_message_rendered) ;; literals: stale answer | thread-1 | turn-1 | msg-1 | final answer");
    ua "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_preserves_streamed_final_message_when_turn_items_are_empty" "sync"
      "-" "network/mock,auth-fixture" "-" 3
      ("eq(status = crate::event_processor::CodexStatus::InitiateShutdown); eq(processor.final_message.as_deref() = Some(\"streamed answer\")); holds("
       ^ "processor.emit_final_message_on_shutdown) ;; literals: streamed answer | thread-1 | turn-1");
    ua "exec/src/event_processor_with_human_output_tests.rs" "turn_failed_clears_stale_final_message" "sync"
      "-" "network/mock,auth-fixture" "-" 4
      ("eq(status = crate::event_processor::CodexStatus::InitiateShutdown); eq(processor.final_message = None); holds(!processor.final_message_rende"
       ^ "red); holds(!processor.emit_final_message_on_shutdown) ;; literals: partial answer | thread-1 | turn-1");
    ua "exec/src/event_processor_with_human_output_tests.rs" "turn_interrupted_clears_stale_final_message" "sync"
      "-" "network/mock,auth-fixture" "-" 4
      ("eq(status = crate::event_processor::CodexStatus::InitiateShutdown); eq(processor.final_message = None); holds(!processor.final_message_rende"
       ^ "red); holds(!processor.emit_final_message_on_shutdown) ;; literals: partial answer | thread-1 | turn-1");
    (* exec/src/event_processor_with_jsonl_output_tests.rs *)
    ua "exec/src/event_processor_with_jsonl_output_tests.rs" "failed_turn_does_not_overwrite_output_last_message_file" "sync"
      "-" "fs-temp,fs,network/mock" "tempdir,open,print_final_output,read_to_string" 5
      ("eq(collected.status = CodexStatus::Running); eq(processor.final_message() = Some(\"partial answer\")); eq(status = CodexStatus::InitiateShutdo"
       ^ "wn); eq(processor.final_message() = None); eq(std::fs::read_to_string(&output_path).expect(\"read output file\") = \"keep existing contents\") ;"
       ^ "; idioms: expect-okx5 ;; literals: create tempdir | last-message.txt | keep existing contents | seed output file | thread-1 | turn-1 | msg-1"
       ^ " | partial answer");
    ua "exec/src/event_processor_with_jsonl_output_tests.rs" "runtime_warning_emits_a_non_fatal_error_item" "sync"
      "-" "network/mock" "-" 1
      ("eq(collected = CollectedThreadEvents { events: vec![ThreadEvent::ItemCompleted(ItemCompletedEvent { item: ExecThreadItem { i\226\128\166) ;; literals: "
       ^ "thread-1 | invalid global instructions | item_0");
    ua "exec/src/event_processor_with_jsonl_output_tests.rs" "raw_events_fill_gaps_without_duplicating_typed_items" "sync"
      "-" "network/mock" "for,call,result,activity,from_value" 1
      ("eq(json!(events) = json!([ {\"type\": \"item.started\", \"item\": item}, {\"type\": \"item.completed\", \"item\": item}, {\"type\": \"item.comp\226\128\166) ;; idioms"
       ^ ": unwrap-okx2 ;; literals: type | imageView | id | view | path | image.png | dynamicToolCall | dyn");
    ua "exec/src/event_processor_with_jsonl_output_tests.rs" "mcp_tool_call_result_preserves_meta_in_jsonl_event" "sync"
      "-" "network/mock" "to_value" 5
      ("eq(collected.status = CodexStatus::Running); eq(collected.events.len() = 1); eq(result.meta = Some(json!({\"raw_messages\": [{\"ref_id\": \"turn0"
       ^ "search0\"}]}))); eq(serialized[\"item\"][\"result\"][\"_meta\"] = json!({\"raw_messages\": [{\"ref_id\": \"turn0search0\"}]})); holds(serialized[\"item\"]["
       ^ "\"result\"].get(\"meta\").is_none()) ;; idioms: expect-okx2 ;; literals: thread-1 | turn-1 | mcp-1 | search service | web_run | search_query | q"
       ^ " | OpenAI Codex CLI documentation");
    (* exec/src/lib_tests.rs *)
    ua "exec/src/lib_tests.rs" "exec_default_stderr_filter_suppresses_otel_self_diagnostics" "sync"
      "-" "pure" "registry,layer,try_new,with_default,from_utf8" 3
      ("holds(!logs.contains(\"telemetry export failed\")); holds(!logs.contains(\"telemetry request failed\")); holds(logs.contains(\"real exec error\"))"
       ^ " ;; idioms: expect-okx3 ;; literals: default filter | opentelemetry_sdk | telemetry export failed | opentelemetry_otlp | telemetry request f"
       ^ "ailed | codex_exec_test | real exec error | log buffer lock");
    ua "exec/src/lib_tests.rs" "exec_root_span_can_be_parented_from_trace_context" "sync"
      "-" "pure" "test_tracing_subscriber,set_default,exec_root_span,set_parent_from_w3c_trace_context,from_hex" 2
      ("holds(set_parent_from_w3c_trace_context(&exec_span, &parent)); eq(trace_id = TraceId::from_hex(\"00000000000000000000000000000077\").expect(\"t"
       ^ "race id\")) ;; idioms: expect-okx1 ;; literals: 00-00000000000000000000000000000077-0000000000000088-01 | vendor=value | 00000000000000000000"
       ^ "000000000077 | trace id");
    ua "exec/src/lib_tests.rs" "builds_uncommitted_review_request" "sync"
      "-" "pure" "build_review_request" 1
      "eq(request = expected) ;; idioms: expect-okx1 ;; literals: builds uncommitted review request";
    ua "exec/src/lib_tests.rs" "builds_commit_review_request_with_title" "sync"
      "-" "pure" "build_review_request" 1
      "eq(request = expected) ;; idioms: expect-okx1 ;; literals: 123456789 | Add review command | builds commit review request";
    ua "exec/src/lib_tests.rs" "builds_custom_review_request_trims_prompt" "sync"
      "-" "pure" "build_review_request" 1
      "eq(request = expected) ;; idioms: expect-okx1 ;; literals:   custom review instructions   | builds custom review request | custom review instructions";
    ua "exec/src/lib_tests.rs" "decode_prompt_bytes_strips_utf8_bom" "sync"
      "-" "pure" "decode_prompt_bytes" 1
      "eq(out = \"hi\\n\") ;; idioms: expect-okx1 ;; literals: decode utf-8 with BOM | hi\\n";
    ua "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16le_bom" "sync"
      "-" "pure" "decode_prompt_bytes" 1
      "eq(out = \"hi\\n\") ;; idioms: expect-okx1 ;; literals: hi\\n | decode utf-16le with BOM";
    ua "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16be_bom" "sync"
      "-" "pure" "decode_prompt_bytes" 1
      "eq(out = \"hi\\n\") ;; idioms: expect-okx1 ;; literals: hi\\n | decode utf-16be with BOM";
    ua "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32le_bom" "sync"
      "-" "pure" "decode_prompt_bytes" 1
      ("eq(err = PromptDecodeError::UnsupportedBom { encoding: \"UTF-32LE\" }) ;; idioms: expect_errx1 ;; literals: hi\\n | utf-32le should be rejected"
       ^ " | UTF-32LE");
    ua "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32be_bom" "sync"
      "-" "pure" "decode_prompt_bytes" 1
      ("eq(err = PromptDecodeError::UnsupportedBom { encoding: \"UTF-32BE\" }) ;; idioms: expect_errx1 ;; literals: hi\\n | utf-32be should be rejected"
       ^ " | UTF-32BE");
    ua "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_invalid_utf8" "sync"
      "-" "pure" "decode_prompt_bytes" 1
      "eq(err = PromptDecodeError::InvalidUtf8 { valid_up_to: 0 }) ;; idioms: expect_errx1 ;; literals: invalid utf-8 should fail";
    ua "exec/src/lib_tests.rs" "prompt_with_stdin_context_wraps_stdin_block" "sync"
      "-" "pure" "prompt_with_stdin_context" 1
      ("eq(combined = \"Summarize this concisely\\n\\n<stdin>\\nmy output\\n</stdin>\") ;; literals: Summarize this concisely | my output | Summarize this"
       ^ " concisely\\n\\n<stdin>\\nmy output\\n</stdin>");
    ua "exec/src/lib_tests.rs" "prompt_with_stdin_context_preserves_trailing_newline" "sync"
      "-" "pure" "prompt_with_stdin_context" 1
      ("eq(combined = \"Summarize this concisely\\n\\n<stdin>\\nmy output\\n</stdin>\") ;; literals: Summarize this concisely | my output\\n | Summarize th"
       ^ "is concisely\\n\\n<stdin>\\nmy output\\n</stdin>");
    ua "exec/src/lib_tests.rs" "lagged_event_warning_message_is_explicit" "sync"
      "-" "network/mock" "lagged_event_warning_message" 1
      ("eq(lagged_event_warning_message(/*skipped*/ 7) = \"in-process app-server event stream lagged; dropped 7 events\".to_string()) ;; literals: in-"
       ^ "process app-server event stream lagged; dropped 7 events");
    ua "exec/src/lib_tests.rs" "goal_updates_take_effect_in_turn_completion_order" "sync"
      "-" "pure" "-" 5
      "holds(goal.active); holds(!goal.active); holds(goal.active); holds(!goal.active); holds(!goal.active) ;; literals: first | second | prompt";
    ua "exec/src/lib_tests.rs" "mcp_progress_is_filtered_to_the_primary_turn" "sync"
      "-" "network/mock" "should_process_notification" 1
      "eq(outcomes = [true, false, false]) ;; literals: thread-1 | turn-1 | call-1 | Queued | thread-2 | turn-2";
    ua "exec/src/lib_tests.rs" "runtime_warnings_are_filtered_to_the_primary_thread" "sync"
      "-" "network/mock,auth-fixture" "should_process_notification" 2
      ("eq(outcomes = [true, true, false]); eq(outcomes = [true, true, false, false]) ;; literals: thread-1 | turn-1 | global warning | primary warn"
       ^ "ing | thread-2 | other warning | example | Refresh authentication");
    ua "exec/src/lib_tests.rs" "cloud_exec_emits_only_the_first_start_for_the_admitted_turn" "sync"
      "-" "pure" "from_value,should_process_notification" 1
      "eq(emitted = [false, true, false]) ;; idioms: unwrap-okx1 ;; literals: other | admitted | method | turn/started | params | threadId | thread | turn";
    ua "exec/src/lib_tests.rs" "resume_lookup_model_providers_filters_only_last_lookup" "async"
      "-" "fs-temp" "tempdir,resume_lookup_model_providers" 2
      ("eq(resume_lookup_model_providers(&config, &last_args) = Some(vec![\"test-provider\".to_string()])); eq(resume_lookup_model_providers(&config, "
       ^ "&named_args) = None) ;; idioms: expect-okx3 ;; literals: create temp codex home | create temp cwd | build default config | test-provider | n"
       ^ "amed-session");
    ua "exec/src/lib_tests.rs" "turn_items_for_thread_returns_matching_turn_items" "sync"
      "-" "network/mock" "test_path_buf,untimed,turn_items_for_thread" 2
      ("eq(turn_items_for_thread(&thread, \"turn-1\") = Some(vec![ThreadItem::untimed( AppServerThreadItemPayload::AgentMessage { file_environment: No"
       ^ "ne, moderation:\226\128\166); eq(turn_items_for_thread(&thread, \"missing-turn\") = None) ;; literals: thread-1 | openai | /tmp/project | 0.0.0-test | tu"
       ^ "rn-1 | msg-1 | hello | turn-2");
    ua "exec/src/lib_tests.rs" "should_backfill_turn_completed_items_backfills_persisted_summaries_only" "sync"
      "-" "network/mock" "should_backfill_turn_completed_items" 2
      ("holds(!should_backfill_turn_completed_items( /*thread_ephemeral*/ true, &notification )); holds(should_backfill_turn_completed_items( /*thre"
       ^ "ad_ephemeral*/ false, &notification )) ;; literals: thread-1 | turn-1");
    ua "exec/src/lib_tests.rs" "canceled_mcp_server_elicitation_response_uses_cancel_action" "sync"
      "-" "network/mock" "from_value,canceled_mcp_server_elicitation_response" 1
      ("eq(response = McpServerElicitationRequestResponse { action: McpServerElicitationAction::Cancel, content: None, meta: Some(s\226\128\166) ;; idioms: exp"
       ^ "ect-okx3 ;; literals: mode | form | message | Allow the tool call? | requestedSchema | type | object | properties");
    ua "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_review_policy_is_manual_only" "async"
      "-" "fs-temp,network/mock" "tempdir,without_managed_config_for_tests,thread_start_params_from_config,permissions_selection_from_config" 3
      ("eq(params.approvals_reviewer = Some(codex_app_server_protocol::ApprovalsReviewer::User)); eq(params.sandbox = None); eq(params.permissions ="
       ^ " permissions_selection_from_config(&config)) ;; idioms: expect-okx3 ;; literals: create temp codex home | create temp cwd | build config wit"
       ^ "h manual-only review policy");
    ua "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_auto_review_is_enabled" "async"
      "-" "fs-temp,network/mock" "tempdir,thread_start_params_from_config" 1
      ("eq(params.approvals_reviewer = Some(codex_app_server_protocol::ApprovalsReviewer::AutoReview)) ;; idioms: expect-okx3 ;; literals: create te"
       ^ "mp codex home | create temp cwd | build config with guardian review policy");
    ua "exec/src/lib_tests.rs" "thread_resume_params_only_include_explicit_approval_overrides" "async"
      "-" "fs-temp,network/mock" "tempdir,without_managed_config_for_tests,thread_resume_params_from_config" 4
      ("eq(params_without_override.approval_policy = None); eq(params_with_override.approval_policy = Some(codex_app_server_protocol::AskForApproval"
       ^ "::Never)); eq(params_without_override.approvals_reviewer = None); eq(params_with_override.approvals_reviewer = Some(codex_app_server_protoco"
       ^ "l::ApprovalsReviewer::AutoReview)) ;; idioms: expect-okx5 ;; literals: create temp codex home | create temp cwd | build config with guardian"
       ^ " review policy | thread-id | build resume params");
    ua "exec/src/lib_tests.rs" "named_and_legacy_permissions_preserve_managed_fallbacks" "async"
      "-" "fs-temp,fs,network/mock" "tempdir,without_managed_config_for_tests,builder,thread_resume_params_from_config,thread_start_params_from_config,inherited_thread_permissions" 6
      ("eq((start.sandbox, start.permissions.as_deref()) = (None, Some(\"dev\"))); eq((fork.sandbox, fork.permissions.as_deref()) = (None, Some(\"dev\")"
       ^ ")); eq(reloaded.permissions.effective_permission_profile() = restricted.permissions.effective_permission_profile()); eq(named.permissions.as"
       ^ "_deref() = Some(\":danger-full-access\")); eq(params.approval_policy = None); holds(error .to_string() .contains(\"`approval_policy = \\\"never\\\""
       ^ "` cannot be used\")) ;; idioms: expect_errx1, expect-okx9, unwrap-okx3 ;; literals: create temp codex home | create temp cwd | config.toml | "
       ^ "\010default_permissions =  | \010approval_policy =  | \010approvals_reviewer =  | \010\010[permissions.dev.filesystem]\010 |  = ");
    ua "exec/src/lib_tests.rs" "thread_start_params_match_history_to_persistence" "async"
      "-" "fs-temp,network/mock" "tempdir,thread_start_params_from_config" 5
      ("eq(params.thread_source = Some(codex_app_server_protocol::ThreadSource::User)); eq(params.history_mode = Some(ThreadHistoryMode::Paginated))"
       ^ "; eq(params.thread_source = Some(thread_source)); eq(params.ephemeral = Some(true)); eq(params.history_mode = None) ;; idioms: expect-okx3 ;"
       ^ "; literals: create temp codex home | create temp cwd | build config | automated_review");
    ua "exec/src/lib_tests.rs" "thread_lifecycle_params_preserve_hook_trust_bypass" "async"
      "-" "fs-temp" "tempdir,thread_start_params_from_config,thread_resume_params_from_config" 2
      ("eq(start_params.config = expected_config); eq(resume_params.config = expected_config) ;; idioms: expect-okx4 ;; literals: create temp codex "
       ^ "home | create temp cwd | build config with hook trust bypass | bypass_hook_trust | thread-id | build resume params");
    ua "exec/src/lib_tests.rs" "active_profile_selection_uses_profile_id_only" "sync"
      "-" "pure" "permission_profile_id_from_active_profile" 1
      "eq(selection = BUILT_IN_PERMISSION_PROFILE_WORKSPACE.to_string())";
    ua "exec/src/lib_tests.rs" "thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile" "async"
      "-" "fs-temp,network/mock" "tempdir,without_managed_config_for_tests,thread_start_params_from_config,thread_resume_params_from_config" 5
      ("eq(config.permissions.active_permission_profile() = None); eq(start_params.sandbox = Some(codex_app_server_protocol::SandboxMode::DangerFull"
       ^ "Access)); eq(start_params.permissions = None); eq(resume_params.sandbox = Some(codex_app_server_protocol::SandboxMode::DangerFullAccess)); e"
       ^ "q(resume_params.permissions = None) ;; idioms: expect-okx4 ;; literals: create temp codex home | create temp cwd | build config with legacy "
       ^ "sandbox override | thread-id | build resume params");
    ua "exec/src/lib_tests.rs" "session_configured_from_thread_response_uses_live_permissions_and_review_policy" "sync"
      "-" "pure" "sample_thread_start_response,session_configured_from_thread_start_response,read_only" 4
      ("eq(event.session_id.to_string() = \"67e55044-10b1-426f-9247-bb680e5fe0c7\"); eq(event.thread_id.to_string() = \"67e55044-10b1-426f-9247-bb680e5"
       ^ "fe0c8\"); eq(event.approvals_reviewer = ApprovalsReviewer::AutoReview); eq(event.permission_profile = PermissionProfile::read_only()) ;; idio"
       ^ "ms: expect-okx1 ;; literals: build bootstrap session configured event | 67e55044-10b1-426f-9247-bb680e5fe0c7 | 67e55044-10b1-426f-9247-bb680"
       ^ "e5fe0c8");
    ua "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_thread_source" "sync"
      "-" "pure" "sample_thread_start_response,session_configured_from_thread_start_response,read_only" 1
      ("eq(event.thread_source = Some(codex_protocol::protocol::ThreadSource::User)) ;; idioms: expect-okx1 ;; literals: build bootstrap session con"
       ^ "figured event");
    ua "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_parent_thread_id" "sync"
      "-" "pure" "sample_thread_start_response,session_configured_from_thread_start_response,read_only" 2
      ("eq(event.parent_thread_id = Some(parent_thread_id)); eq(event.forked_from_id = Some(forked_from_id)) ;; idioms: expect-okx1 ;; literals: bui"
       ^ "ld bootstrap session configured event");
    (* exec/src/main_tests.rs *)
    ua "exec/src/main_tests.rs" "top_cli_parses_resume_prompt_after_config_flag" "sync"
      "-" "process" "parse_cli" 3
      ("eq(effective_prompt.as_deref() = Some(PROMPT)); eq(inner.config_overrides.raw_overrides = [\"model_reasoning_effort=low\", \"model_reasoning_ef"
       ^ "fort=xhigh\"]); holds(inner.strict_config) ;; idioms: expect-okx1 ;; literals: echo resume-with-global-flags-after-subcommand | codex-exec | "
       ^ "-cmodel_reasoning_effort=low | resume | --strict-config | --last | --json | --model");
    ua "exec/src/main_tests.rs" "rejects_unknown_root_override_even_with_resume_overrides" "sync"
      "-" "pure" "parse_cli" 1
      ("holds(error .to_string() .contains(\"unknown configuration field `future`\")) ;; idioms: expect_errx1 ;; literals: codex-exec | -cfuture=true "
       ^ "| resume | --last | -cmodel=example | unknown root field | unknown configuration field `future`");
    (* exec/src/remote_tests.rs *)
    ua "exec/src/remote_tests.rs" "cloud_exec_only_replaces_output_after_recovering_the_completed_turn" "async"
      "-" "fs-temp,fs,network/mock" "tempdir,for,open,let,channel,parse_str,from_value" 11
      ("eq(environment = \"asenvcfg_test\"); eq(*params = ThreadStartParams { model: Some(\"chosen\".into()), ..Default::default() }); eq(params = TurnS"
       ^ "tartParams { thread_id: \"thread\".into(), input, turn_trigger: Some(\"exec\".into()), ..Default::default() }); holds(matches!(history.operation"
       ^ ", CloudOperation::Request(request) if matches!(*request, ClientRequest::ThreadItemsList { .. }))); holds(matches!(unsubscribe.operation, Clo"
       ^ "udOperation::Request(request) if matches!(*request, ClientRequest::ThreadUnsubscribe { .. }))); holds(matches!(shutdown.operation, CloudOper"
       ^ "ation::Shutdown)); eq(error.contains(\"Check Cloud thread\") = code == -32000); eq(output = \"previous output\"); eq(output = \"Hello!\"); holds(r"
       ^ "esult .unwrap_err() .to_string() .contains(\"history unavailable\")); eq(output = \"previous output\") ;; idioms: unwrap_errx2, unwrap-okx16 ;; "
       ^ "literals: last-message | previous output | Say hello | expected Cloud prewarm | asenvcfg_test | chosen | thread | id");
  ]

let exec_assertion_case_count = List.length exec_assertion_cases
let exec_assertion_macro_count =
  List.fold_left (fun acc c -> acc + c.ua_assertions) 0 exec_assertion_cases
