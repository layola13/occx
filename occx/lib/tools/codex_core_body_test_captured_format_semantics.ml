(* Completeness deepening round 84 (2026-12-26, tools
   line): body-level test-file captured-identifier-
   only [format!] invocations -- the third and last
   [format!] partition after round 81's explicit-
   argument family and round 83's production-file
   captured family, 508 occurrences in all (see
   codex_body_test_captured_format_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the core 91 (core/tools 88, core/unified_exec 3) share semantic 1:1, each
   occurrence a record of source, line, end_line,
   placeholder_count, capture_kind ([single] /
   [multiple]), context, reference and invocation
   text verbatim with whitespace outside string
   literals collapsed (comments dropped where
   collapsing would let them swallow code), in
   source order.  Every placeholder reads the
   in-scope identifier it names, exactly as
   written: a captured name that is not in scope,
   an empty or indexed placeholder with no
   argument to read, or a spec with no name is a
   compile error upstream, never a defaulted
   expected value, policy source, credential
   header or pipe name at run time.  ococ overlap:
   OCaml [Printf] has no Rust captured-identifier
   or [Display] placeholder surface to reuse;
   registered only, no replacement.  *)

open Codex_body_test_captured_format_semantics

let bodied_occurrences = 91

let all_occurrences : test_captured_format list =
  [
    { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 47;
      end_line = 47;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"{value:?}\")" };
    { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 27;
      end_line = 27;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"lookup_{index}\")" };
    { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 97;
      end_line = 104;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!( r#\"\nconst instructions = \"{marker}\".repeat(56000)\
      ;\nconst empty = ALL_TOOLS.find(t => t.name === \"sample__look\
      up_0\");\nconst others = ALL_TOOLS.filter(t => t.description =\
      == \"Prefix\\n\\nRead\\n\\n\" + instructions);\ntext([empty.de\
      scription === \"Prefix\\n\\n\\n\\n\" + instructions, others.le\
      ngth]);\n\"# )" };
    { source = "core/src/tools/code_mode/output_tests.rs"; line = 45;
      end_line = 45;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"Script failed\\n{expected_timing}\\nOutput:\\n\")" };
    { source = "core/src/tools/context_tests.rs"; line = 262;
      end_line = 264;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"Wall time: 0.0000 seconds\\nOutput:\\n{{\\\"size\\\
      \":42}}\\n{link}\" )" };
    { source = "core/src/tools/context_tests.rs"; line = 561;
      end_line = 561;
      placeholder_count = 1;
      capture_kind = "single";
      context = "closure-body";
      reference = false;
      text = "format!(\"{line}\\n\")" };
    { source = "core/src/tools/context_tests.rs"; line = 630;
      end_line = 630;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{expected_header}{raw_output}\")" };
    { source = "core/src/tools/context_tests.rs"; line = 638;
      end_line = 638;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{expected_header}{marker}\\nremaining output\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 775;
      end_line = 775;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"call-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 830;
      end_line = 830;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"cell-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 831;
      end_line = 831;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"exec-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 875;
      end_line = 875;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"failed-wrapper-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 892;
      end_line = 892;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"nested-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 900;
      end_line = 900;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"cell-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 901;
      end_line = 901;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"output-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1088;
      end_line = 1088;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"busy-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1190;
      end_line = 1190;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"nested-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1836;
      end_line = 1836;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"live-cell-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1837;
      end_line = 1837;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"live-exec-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2085;
      end_line = 2085;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"orphan-output-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2092;
      end_line = 2092;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"orphan-late-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2137;
      end_line = 2137;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"cell-{index}\")" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2141;
      end_line = 2141;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"nested-{index}\")" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 410;
      end_line = 412;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!( \"omitted_due_to_size_limit (overage_bytes={overage})\
      \" )" };
    { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 89;
      end_line = 89;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{expected_description}🦀overflow\")" };
    { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 111;
      end_line = 111;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{expected_description}overflow\")" };
    { source = "core/src/tools/handlers/multi_agents_spec_tests.rs"; line = 149;
      end_line = 151;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{SPAWN_AGENT_TYPE_OVERRIDE_DESCRIPTION_V1}\\nrole h\
      elp\" )" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2667;
      end_line = 2667;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"agent with id {agent_id} not found\")" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2805;
      end_line = 2805;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"agent with id {agent_id} not found\")" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3735;
      end_line = 3735;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"boot {task_name}\")" };
    { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 190;
      end_line = 190;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"Retained source order: 0\\n{fragment}\")" };
    { source = "core/src/tools/handlers/test_sync.rs"; line = 164;
      end_line = 166;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"barrier {barrier_id} already registered with {exist\
      ing} participants\" )" };
    { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 141;
      end_line = 141;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!(\"{path_dir}:{extra_path_dir}:/usr/bin:/bin\")" };
    { source = "core/src/tools/registry_tests.rs"; line = 1510;
      end_line = 1510;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"apply_patch <<'PATCH'\\n{patch}\\nPATCH\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 516;
      end_line = 516;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{SNAPSHOT_BROKERED_VALUE_ENV_PREFIX}OPENAI_API_KEY\"\
      )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 549;
      end_line = 549;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"unset {copy_key} || exit 1\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 685;
      end_line = 685;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"# Snapshot file\\nexport {key}='stale-value'\\n\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 692;
      end_line = 692;
      placeholder_count = 1;
      capture_kind = "single";
      context = "array-element";
      reference = false;
      text = "format!(\"printenv {key}\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 974;
      end_line = 974;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}\\nghp_snapshot_only\\ngithub.example.com\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1031;
      end_line = 1031;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|unset\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1038;
      end_line = 1038;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|unset\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1054;
      end_line = 1054;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"export ENV='{value}'\\nreadonly ENV\\n\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1073;
      end_line = 1073;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"{dummy}|production\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1095;
      end_line = 1095;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|unset\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1113;
      end_line = 1113;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"export ENV='{startup_path}'\\nexport SNAPSHOT_APPLIC\
      ATION_FILE='{startup_path}'\\n\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1115;
      end_line = 1115;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"set -eu\\nexport ENV='{startup_path}'\\n\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1150;
      end_line = 1150;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|{expected_env}\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1160;
      end_line = 1160;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1171;
      end_line = 1171;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|unset\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1176;
      end_line = 1176;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|unset\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1184;
      end_line = 1184;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"export ENV='{injection}'\\n\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1189;
      end_line = 1189;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|{injection}\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1201;
      end_line = 1203;
      placeholder_count = 1;
      capture_kind = "single";
      context = "array-element";
      reference = false;
      text = "format!( \"'{bash_posix_path}' -ic 'printf \\\"%s|%s\\\" \\\"$\
      OPENAI_API_KEY\\\" \\\"${{ENV-unset}}\\\"'\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1218;
      end_line = 1218;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|unset\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1227;
      end_line = 1227;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|unset\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1236;
      end_line = 1236;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|production\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1302;
      end_line = 1302;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|production\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1309;
      end_line = 1309;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|production\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1373;
      end_line = 1375;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "array-element";
      reference = false;
      text = "format!( \"set +x\\nprintf '%s\\\\n%s\\\\n%s\\\\n%s\\\\n%s\\\\\
      n' \\\"${{OPENAI_API_KEY-unset}}\\\" \\\"${{AUTH_HEADER-unset}\
      }\\\" \\\"${{{SNAPSHOT_BROKERED_VALUE_ENV_PREFIX}AUTH_HEADER-u\
      nset}}\\\" \\\"${{{SNAPSHOT_BROKERED_VALUE_ENV_PREFIX}OPENAI_A\
      PI_KEY-unset}}\\\" \\\"${{{SNAPSHOT_BROKERED_UNSET_ENV_PREFIX}\
      OPENAI_API_KEY-unset}}\\\"\\nenv -0\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1396;
      end_line = 1398;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = true;
      text = "format!( \"{expected_canonical}\\n{expected_alias}\\nunset\\nu\
      nset\\nunset\\n\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1431;
      end_line = 1431;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{dummy}|unset\")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1457;
      end_line = 1459;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{CODEX_PROXY_GIT_SSH_COMMAND_MARKER}ssh -o ProxyCom\
      mand='nc -X 5 -x 127.0.0.1:8081 %h %p'\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1460;
      end_line = 1462;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{CODEX_PROXY_GIT_SSH_COMMAND_MARKER}ssh -o ProxyCom\
      mand='nc -X 5 -x 127.0.0.1:48081 %h %p'\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1476;
      end_line = 1476;
      placeholder_count = 1;
      capture_kind = "single";
      context = "array-element";
      reference = false;
      text = "format!(\"printf '%s' \\\"${PROXY_GIT_SSH_COMMAND_ENV_KEY}\\\"\
      \")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1501;
      end_line = 1503;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{CODEX_PROXY_GIT_SSH_COMMAND_MARKER}ssh -o ProxyCom\
      mand='nc -X 5 -x 127.0.0.1:8081 %h %p'\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1518;
      end_line = 1518;
      placeholder_count = 1;
      capture_kind = "single";
      context = "array-element";
      reference = false;
      text = "format!(\"printf '%s' \\\"${PROXY_GIT_SSH_COMMAND_ENV_KEY}\\\"\
      \")" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1543;
      end_line = 1545;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{CODEX_PROXY_GIT_SSH_COMMAND_MARKER}ssh -o ProxyCom\
      mand='nc -X 5 -x 127.0.0.1:8081 %h %p'\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1559;
      end_line = 1561;
      placeholder_count = 1;
      capture_kind = "single";
      context = "array-element";
      reference = false;
      text = "format!( \"if [ \\\"${{{PROXY_GIT_SSH_COMMAND_ENV_KEY}+x}}\\\" \
      = x ]; then printf 'set'; else printf 'unset'; fi\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1625;
      end_line = 1630;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"# Snapshot file\\n\\\n             export {PROXY_AC\
      TIVE_ENV_KEY}='1'\\n\\\n             export PIP_PROXY='http://\
      127.0.0.1:8080'\\n\\\n             export HTTP_PROXY='http://1\
      27.0.0.1:8080'\\n\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1638;
      end_line = 1642;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "array-element";
      reference = false;
      text = "format!( \"if [ \\\"${{PIP_PROXY+x}}\\\" = x ]; then printf 'p\
      ip:%s\\\\n' \\\"$PIP_PROXY\\\"; else printf 'pip:unset\\\\n'; \
      fi; \\\n             printf 'http:%s\\\\n' \\\"$HTTP_PROXY\\\"\
      ; \\\n             if [ \\\"${{{PROXY_ACTIVE_ENV_KEY}+x}}\\\" \
      = x ]; then printf 'active:%s' \\\"${PROXY_ACTIVE_ENV_KEY}\\\"\
      ; else printf 'active:unset'; fi\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1904;
      end_line = 1904;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{SNAPSHOT_BROKERED_VALUE_ENV_PREFIX}OPENAI_API_KEY\"\
      )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1911;
      end_line = 1913;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "array-element";
      reference = true;
      text = "format!( \"unset OPENAI_API_KEY\\n{restore}\\nprintf '%s|%s' \
      \\\"${{OPENAI_API_KEY-unset}}\\\" \\\"${{{copy_key}-unset}}\\\
      \"\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1927;
      end_line = 1929;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "array-element";
      reference = true;
      text = "format!( \"OPENAI_API_KEY=\\n{restore}\\nprintf '%s|%s' \\\"$O\
      PENAI_API_KEY\\\" \\\"${{{copy_key}-unset}}\\\"\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1943;
      end_line = 1945;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "array-element";
      reference = true;
      text = "format!( \"readonly OPENAI_API_KEY=dummy-openai-key\\n{restore\
      }\\nprintf '%s|%s' \\\"$OPENAI_API_KEY\\\" \\\"${{{copy_key}-u\
      nset}}\\\"\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1962;
      end_line = 1964;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "array-element";
      reference = true;
      text = "format!( \"OPENAI_API_KEY=real-openai-key\\nset -x\\n{restore}\
      \\nset +x\\nprintf '%s|%s' \\\"$OPENAI_API_KEY\\\" \\\"${{{cop\
      y_key}-unset}}\\\"\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1979;
      end_line = 1979;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{SNAPSHOT_BROKERED_UNSET_ENV_PREFIX}OPENAI_API_KEY\"\
      )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1985;
      end_line = 1987;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "array-element";
      reference = true;
      text = "format!( \"readonly OPENAI_API_KEY=\\n{unset_restore}\\nprintf \
      '%s|%s' \\\"$OPENAI_API_KEY\\\" \\\"${{{unset_marker_key}-unse\
      t}}\\\"\" )" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 2004;
      end_line = 2004;
      placeholder_count = 1;
      capture_kind = "single";
      context = "array-element";
      reference = true;
      text = "format!(\"readonly OPENAI_API_KEY=real-openai-key\\n{restore}\
      \\nprintf should-not-run\")" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 399;
      end_line = 399;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"Tools from {server}.\")" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 402;
      end_line = 402;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"{name} test tool\")" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 437;
      end_line = 437;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"{name} dynamic tool\")" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 450;
      end_line = 450;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"{namespace} dynamic tools\")" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 478;
      end_line = 478;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"/parameters/properties/{parameter_name}\")" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2412;
      end_line = 2412;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"duplicate tool: {expected_name}\")" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 3081;
      end_line = 3081;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"Defaults to {expected_yield_time_ms} ms.\")" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 3666;
      end_line = 3666;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"agents__{name}\")" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 3838;
      end_line = 3838;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = true;
      text = "format!(\"[apps.{connector}]\\n{policy}\")" };
    { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 114;
      end_line = 114;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"exec cell {cell_id} not found\")" };
    { source = "core/src/unified_exec/mod_tests.rs"; line = 553;
      end_line = 553;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"export CODEX_INTERACTIVE_SHELL_VAR={TEST_VAR_VALUE}\
      \\n\")" };
    { source = "core/src/unified_exec/process_manager_tests.rs"; line = 940;
      end_line = 940;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"call-{process_id}\")" };
    { source = "core/src/unified_exec/process_manager_tests.rs"; line = 944;
      end_line = 944;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"command-{process_id}\")" };
  ]
