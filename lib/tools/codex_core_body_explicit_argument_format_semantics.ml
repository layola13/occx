(* Completeness deepening round 81 (2026-12-26, tools
   line): body-level explicit-argument [format!]
   invocations -- every bare [format!(<literal>, <arg>,
   ..)] carrying at least one explicit positional or
   named argument, the captured-identifier-only form
   left for its own round, 492 occurrences in all
   (see codex_body_explicit_argument_format_semantics
   for the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the core/tools + core/unified_exec' share: 71
   occurrences semantic 1:1, each occurrence a record
   of source, line, end_line, argument_count,
   argument_kind ([positional] / [named] / [mixed]),
   context (what immediately precedes the invocation,
   a leading [&] / [&mut] recorded in [reference]),
   reference and invocation text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  The format
   literal is fixed text; every explicit argument
   evaluates left to right before formatting, and a
   placeholder with no argument is a compile error
   upstream, never a defaulted or fabricated value
   at run time.  ococ overlap: OCaml [Printf] has no
   Rust captured-identifier, named-argument or
   [Display] placeholder surface to reuse; registered
   only, no replacement. *)

open Codex_body_explicit_argument_format_semantics

let bodied_occurrences = 71

let all_occurrences : explicit_argument_format list =
  [
    { source = "core/src/tools/approvals.rs"; line = 77;
      end_line = 80; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"{SANDBOX_RETRY_APPROVAL_PREFIX}{}\", \
      uuid::Uuid::new_v4() )" };
    { source = "core/src/tools/approvals.rs"; line = 620;
      end_line = 620; argument_count = 1;
      argument_kind = "positional"; context = "match-arm";
      reference = false;
      text = "format!(\"{}:retry\", ctx.call_id)" };
    { source = "core/src/tools/code_mode/delegate.rs"; line = 419;
      end_line = 419; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{PUBLIC_TOOL_NAME}-{}\", uuid::Uuid::new_v4())" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 608;
      end_line = 611; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"data:audio/wav;base64,{}\", \"A\".repeat(100) )" };
    { source = "core/src/tools/code_mode/wait_spec.rs"; line = 38;
      end_line = 42; argument_count = 2;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"Waits on a yielded `{}` cell and returns new output \
      or completion.\\n{}\", codex_code_mode::PUBLIC_TOOL_NAME, \
      codex_code_mode::build_wait_tool_description().trim() )" };
    { source = "core/src/tools/code_mode/wait_spec.rs"; line = 82;
      end_line = 86; argument_count = 2;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!( \"Waits on a yielded `{}` cell and returns new output \
      or completion.\\n{}\", codex_code_mode::PUBLIC_TOOL_NAME, \
      codex_code_mode::build_wait_tool_description().trim() )" };
    { source = "core/src/tools/context.rs"; line = 535;
      end_line = 535; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"{}\\n{output}\", self.response_header())" };
    { source = "core/src/tools/context.rs"; line = 638;
      end_line = 638; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"Chunk ID: {}\", self.chunk_id)" };
    { source = "core/src/tools/context_tests.rs"; line = 141;
      end_line = 144; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Wall time: 1.2500 seconds\\nOutput:\\n{}\", \
      json!({\"items\": \"large structured value \".repeat(1_000)}) )" };
    { source = "core/src/tools/context_tests.rs"; line = 155;
      end_line = 158; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Wall time: 1.2500 seconds\\nOutput:\\n{}\\nAdditional \
      details\", json!({\"items\": \"large structured value \
      \".repeat(1_000)}) )" };
    { source = "core/src/tools/context_tests.rs"; line = 606;
      end_line = 610; argument_count = 2;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"HEAD-{}\\n{marker}\\nTAIL-{}\", \"a\".repeat( 100), \
      \"z\".repeat( 100) )" };
    { source = "core/src/tools/control_tool_analytics.rs"; line = 47;
      end_line = 47; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"{namespace}.{}\", invocation.tool_name.name)" };
    { source = "core/src/tools/handlers/config.rs"; line = 175;
      end_line = 175; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"Update my settings?\\n\\n{}\", rows.join(\"\\n\"))" };
    { source = "core/src/tools/handlers/get_additional_context.rs"; line = 54;
      end_line = 54; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"value\\n{}\", self.0)" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 591;
      end_line = 591; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"data:{};base64,{payload}\", \
      mime_type.to_ascii_lowercase())" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 626;
      end_line = 626; argument_count = 2;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}.{}\", tool.server_name(), tool.tool.name)" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 691;
      end_line = 694; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"tool {} does not support hook input rewriting for \
      payload {payload:?}\", self.tool_name() )" };
    { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 63;
      end_line = 63; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}🦀keep the complete app metadata\", \
      \"é\".repeat(499))" };
    { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 47;
      end_line = 47; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"invalid agent id {}: {err:?}\", args.id)" };
    { source = "core/src/tools/handlers/multi_agents_common.rs"; line = 65;
      end_line = 68; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"failed to serialize {} result: {err}\", \
      self.tool_name )" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 947;
      end_line = 950; argument_count = 3;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Timeout in milliseconds. Defaults to {}, min {}, max \
      {}. Prefer longer waits (minutes) to avoid busy polling.\", \
      options.default_timeout_ms, options.min_timeout_ms, \
      options.max_timeout_ms, )" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 964;
      end_line = 967; argument_count = 3;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Timeout in milliseconds. Defaults to {}, min {}, max \
      {}.\", options.default_timeout_ms, options.min_timeout_ms, \
      options.max_timeout_ms, )" };
    { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 176;
      end_line = 176; argument_count = 1;
      argument_kind = "positional"; context = "match-arm";
      reference = false;
      text = "format!(\"modes: {}\", mode_names.join(\",\"))" };
    { source = "core/src/tools/handlers/shell_spec.rs"; line = 95;
      end_line = 98; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"Runs a command in a PTY, returning output or a \
      session ID for ongoing interaction.\\n\\n{}\", \
      windows_shell_guidance() )" };
    { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 6;
      end_line = 6; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"\\n\\n{}\", windows_shell_guidance())" };
    { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 22;
      end_line = 25; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"Runs a command in a PTY, returning output or a \
      session ID for ongoing interaction.{}\", \
      windows_shell_guidance_description() )" };
    { source = "core/src/tools/handlers/test_sync.rs"; line = 121;
      end_line = 124; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"test_sync_tool git enrichment wait timed out after {} \
      seconds\", GIT_ENRICHMENT_TIMEOUT.as_secs() )" };
    { source = "core/src/tools/handlers/tool_search.rs"; line = 503;
      end_line = 503; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"Guidance.\\n\\n{}\", tool.description)" };
    { source = "core/src/tools/handlers/unified_exec.rs"; line = 57;
      end_line = 60; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"{} failed: {err}\", invocation.tool_name.name )" };
    { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 198;
      end_line = 201; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"path URI `{cwd}` does not use the host's native {} \
      path convention\", PathConvention::native() )" };
    { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 259;
      end_line = 262; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"environment `{}` does not report a shell\", \
      turn_environment.selection.environment_id )" };
    { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 265;
      end_line = 269; argument_count = 2;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"environment `{}` only supports `{}`\", \
      turn_environment.selection.environment_id, remote_shell.name() )" };
    { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 134;
      end_line = 137; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}:{path_dir}:{extra_path_dir}:/usr/bin:/bin\", \
      temp_dir.path().display() )" };
    { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 159;
      end_line = 159; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{expected_path}\\n{}\\n\", rg.display())" };
    { source = "core/src/tools/handlers/view_image.rs"; line = 148;
      end_line = 151; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"unable to resolve image path `{path}` against \
      environment cwd `{}`: {err}\", turn_environment.cwd(), )" };
    { source = "core/src/tools/handlers/view_image.rs"; line = 251;
      end_line = 251; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"<image data URL omitted: {} bytes>\", \
      self.image_url.len())" };
    { source = "core/src/tools/mod.rs"; line = 123;
      end_line = 123; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"Exit code: {}\", exec_output.exit_code)" };
    { source = "core/src/tools/mod.rs"; line = 148;
      end_line = 152; argument_count = 2;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"command timed out after {} milliseconds\\n{}\", \
      exec_output.duration.as_millis(), \
      exec_output.aggregated_output.text )" };
    { source = "core/src/tools/network_approval.rs"; line = 763;
      end_line = 766; argument_count = 4;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"network#{}#{}#{}#{}\", key.environment_id, \
      key.protocol, key.host, key.port )" };
    { source = "core/src/tools/network_approval.rs"; line = 812;
      end_line = 812; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"Network access to {} requires approval\", \
      request.host)" };
    { source = "core/src/tools/network_approval.rs"; line = 886;
      end_line = 886; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"{guardian_approval_id}#{}\", call.registration_id)" };
    { source = "core/src/tools/network_approval.rs"; line = 907;
      end_line = 907; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{guardian_approval_id}#{}\", Uuid::new_v4())" };
    { source = "core/src/tools/orchestrator.rs"; line = 438;
      end_line = 441; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"Network access to \\\"{}\\\" is blocked by policy.\", \
      network_approval_context.host )" };
    { source = "core/src/tools/registry.rs"; line = 279;
      end_line = 282; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"failed to serialize rewritten {} arguments: {err}\", \
      flat_tool_name(&invocation.tool_name) )" };
    { source = "core/src/tools/registry_tests.rs"; line = 545;
      end_line = 545; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"^{}$\", regex_lite::escape(hook_name))" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 338;
      end_line = 338; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\" '{}'\", shell_single_quote(arg))" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 469;
      end_line = 469; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"{inner_brokered_credential_exports}\\n{}\", \
      command[2])" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 573;
      end_line = 573; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}\\\\ *\", \
      CODEX_PROXY_GIT_SSH_COMMAND_MARKER.trim_end())" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 544;
      end_line = 547; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( \"if . '{}' >/dev/null 2>&1; then :; fi\", \
      shell_single_quote(&shell_snapshot.to_string_lossy()) )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 916;
      end_line = 921; argument_count = 3;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"# Snapshot file\\ncorp_auth() {{ printf \
      '%s\\\\n%s\\\\n%s' \\\"$OPENAI_API_KEY\\\" \
      \\\"${{GITHUB_TOKEN-unset}}\\\" \\\"$1\\\"; }}\\nexport \
      OPENAI_API_KEY='stale'\\nexport \
      GITHUB_TOKEN='ghp_snapshot_only'\\nexport \
      GH_HOST='github.example.com'\\nexport BASH_ENV='{}'\\nexport \
      ENV='{}'\\nexport ZDOTDIR='{}'\\n\", startup.display(), \
      startup.display(), dir.path().display() )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1021;
      end_line = 1021; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"export ENV='{}'\\n\", posix_startup.display())" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1284;
      end_line = 1284; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"export ENV='{}'\\n\", application_env_file.display())" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1289;
      end_line = 1289; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{dummy}|{}\", application_env_file.display())" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1294;
      end_line = 1294; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{dummy}|{}\", application_env_file.display())" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1346;
      end_line = 1346; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{dummy}\\n{}\", dir.path().display())" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1446;
      end_line = 1446; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{dummy}\\n{}\", dir.path().display())" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1465;
      end_line = 1468; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"# Snapshot file\\nexport \
      {PROXY_GIT_SSH_COMMAND_ENV_KEY}='{}'\\n\", \
      shell_single_quote(&stale_command) )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1507;
      end_line = 1510; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"# Snapshot file\\nexport \
      {PROXY_GIT_SSH_COMMAND_ENV_KEY}='{}'\\n\", \
      shell_single_quote(&stale_command) )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1548;
      end_line = 1551; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"# Snapshot file\\nexport \
      {PROXY_GIT_SSH_COMMAND_ENV_KEY}='{}'\\n\", \
      shell_single_quote(&stale_command) )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1746;
      end_line = 1746; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}:/snapshot/bin\", package_path_dir.display())" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1762;
      end_line = 1762; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}:/worktree/bin\", package_path_dir.display())" };
    { source = "core/src/tools/runtimes/unified_exec.rs"; line = 353;
      end_line = 356; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"failed to prepare network proxy for environment `{}`: \
      {err}\", prepared.turn_environment.selection.environment_id )" };
    { source = "core/src/tools/runtimes/unified_exec.rs"; line = 697;
      end_line = 700; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"Credential masking is unavailable for shell `{}` on \
      environment `{environment_id}`. This command will run with \
      unmasked credentials.\", prepared.resolved.shell.shell.name(), )" };
    { source = "core/src/tools/spec_plan.rs"; line = 712;
      end_line = 712; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{namespace}.{}\", tool_name.name)" };
    { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 98;
      end_line = 98; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}(args:\", name.name)" };
    { source = "core/src/unified_exec/mod.rs"; line = 261;
      end_line = 261; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"{:x}\", rng.random_range(0..16))" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 234;
      end_line = 234; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{process_id}-{}\", Uuid::new_v4())" };
    { source = "core/src/unified_exec/shell_snapshot.rs"; line = 131;
      end_line = 131; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"shell-snapshot-warmup-{}\", Uuid::new_v4())" };
    { source = "core/src/unified_exec/shell_snapshot.rs"; line = 141;
      end_line = 145; argument_count = 2;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!( \"{}:{}\", session.thread_id(), \
      environment.selection.environment_id )" };
    { source = "core/src/unified_exec/shell_snapshot.rs"; line = 188;
      end_line = 192; argument_count = 2;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!( \"{}:{}\", context.session.thread_id(), \
      request.turn_environment.selection.environment_id )" };
    { source = "core/src/unified_exec/stdin_approval.rs"; line = 181;
      end_line = 184; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( \" Retained grants: {}.\", \
      serde_json::to_string(grants)? )" };
  ]
