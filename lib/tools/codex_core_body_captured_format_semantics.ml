(* Completeness deepening round 83 (2026-12-26, tools
   line): body-level production-file captured-
   identifier-only [format!] invocations -- the
   second [format!] partition after round 81's
   explicit-argument family, 540 occurrences in all
   (see codex_body_captured_format_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the core 195 (core/tools 186, core/unified_exec 9) share semantic 1:1, each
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
   compile error upstream, never a defaulted host,
   approval target, credential warning or policy
   reason at run time.  ococ overlap: OCaml
   [Printf] has no Rust captured-identifier or
   [Display] placeholder surface to reuse;
   registered only, no replacement.  *)

open Codex_body_captured_format_semantics

let bodied_occurrences = 195

let all_occurrences : captured_format list =
  [
    { source = "core/src/tools/approvals.rs"; line = 274;
      end_line = 274;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"network-access {target}\")" };
    { source = "core/src/tools/approvals.rs"; line = 958;
      end_line = 958;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!(\"{action} on {environment_id:?} in {cwd}\")" };
    { source = "core/src/tools/code_mode/delegate.rs"; line = 587;
      end_line = 587;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"failed to inject exec notify message for cell {c\
      ell_id}: no active turn\")" };
    { source = "core/src/tools/code_mode/execute_handler.rs"; line = 286;
      end_line = 288;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{PUBLIC_TOOL_NAME} expects raw JavaScript sourc\
      e text\" )" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 134;
      end_line = 136;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!( \"Code Mode is unavailable because {error}. {beha\
      vior}; enable `features.code_mode_host` and install `codex\
      -code-mode-host`.\" )" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 312;
      end_line = 312;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"Script error:\\n{error_text}\")" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 328;
      end_line = 328;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"Script running with cell ID {cell_id}\")" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 393;
      end_line = 393;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"{PUBLIC_TOOL_NAME} cannot invoke itself\")" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 487;
      end_line = 487;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "closure-body";
      reference = false;
      text = "format!(\"failed to serialize tool `{tool_name}` arguments\
      : {err}\")" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 488;
      end_line = 490;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"tool `{tool_name}` expects a JSON object for ar\
      guments\" )" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 500;
      end_line = 500;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"tool `{tool_name}` expects a string input\")" };
    { source = "core/src/tools/code_mode/output.rs"; line = 31;
      end_line = 31;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "field";
      reference = false;
      text = "format!(\"{status}\\nWall time {wall_time_seconds:.1} seco\
      nds\\nOutput:\\n\")" };
    { source = "core/src/tools/code_mode/output.rs"; line = 67;
      end_line = 69;
      placeholder_count = 4;
      capture_kind = "multiple";
      context = "field";
      reference = false;
      text = "format!( \"{status}\\nWall time {total_seconds:.3} seconds\
       (code-mode {host_seconds:.3} seconds; overhead {overhead_\
      seconds:.3} seconds)\\nOutput:\\n\" )" };
    { source = "core/src/tools/code_mode/wait_handler.rs"; line = 49;
      end_line = 49;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"failed to parse function arguments: {err}\")" };
    { source = "core/src/tools/code_mode/wait_handler.rs"; line = 225;
      end_line = 227;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{WAIT_TOOL_NAME} expects JSON arguments\" )" };
    { source = "core/src/tools/context.rs"; line = 220;
      end_line = 220;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"Wall time: {wall_time_seconds:.4} seconds\\nOutp\
      ut:\")" };
    { source = "core/src/tools/context.rs"; line = 224;
      end_line = 224;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"{header}\\n{output}\")" };
    { source = "core/src/tools/context.rs"; line = 288;
      end_line = 288;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"Wall time: {wall_time_seconds:.4} seconds\\nOutp\
      ut:\")" };
    { source = "core/src/tools/context.rs"; line = 310;
      end_line = 310;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{header}\\n{text}\")" };
    { source = "core/src/tools/context.rs"; line = 340;
      end_line = 340;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"failed to serialize tool_search output: {err}\")" };
    { source = "core/src/tools/context.rs"; line = 361;
      end_line = 361;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"failed to serialize tool_search output: {err}\")" };
    { source = "core/src/tools/context.rs"; line = 467;
      end_line = 467;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"aborted by user after {secs:.1}s\")" };
    { source = "core/src/tools/context.rs"; line = 473;
      end_line = 473;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"Wall time: {secs:.1} seconds\\naborted by user\"\
      )" };
    { source = "core/src/tools/context.rs"; line = 609;
      end_line = 609;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"failed to serialize exec result: {err}\")" };
    { source = "core/src/tools/context.rs"; line = 642;
      end_line = 642;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"Wall time: {wall_time_seconds:.4} seconds\")" };
    { source = "core/src/tools/context.rs"; line = 645;
      end_line = 645;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"Process exited with code {exit_code}\")" };
    { source = "core/src/tools/context.rs"; line = 649;
      end_line = 649;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"Process running with session ID {process_id}\")" };
    { source = "core/src/tools/context.rs"; line = 653;
      end_line = 653;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"Original token count: {original_token_count}\")" };
    { source = "core/src/tools/context.rs"; line = 684;
      end_line = 684;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"{header}\\n{output}\")" };
    { source = "core/src/tools/events.rs"; line = 426;
      end_line = 426;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"execution error: {err:?}\")" };
    { source = "core/src/tools/handlers/apply_patch.rs"; line = 160;
      end_line = 160;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"failed to parse apply_patch: {err}\")" };
    { source = "core/src/tools/handlers/apply_patch.rs"; line = 369;
      end_line = 369;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"apply_patch verification failed: {err}\")" };
    { source = "core/src/tools/handlers/apply_patch.rs"; line = 406;
      end_line = 406;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"apply_patch verification failed: {err}\")" };
    { source = "core/src/tools/handlers/apply_patch.rs"; line = 507;
      end_line = 507;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"apply_patch verification failed: {error}\")" };
    { source = "core/src/tools/handlers/apply_patch.rs"; line = 664;
      end_line = 666;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to prepare patch permissions: {error}\" \
      )" };
    { source = "core/src/tools/handlers/apply_patch.rs"; line = 670;
      end_line = 670;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"failed to check patch permissions: {error}\")" };
    { source = "core/src/tools/handlers/config.rs"; line = 129;
      end_line = 129;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!(\"Reasoning effort · {previous} → {next}\")" };
    { source = "core/src/tools/handlers/config.rs"; line = 143;
      end_line = 145;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"Maximum concurrent subagents · {previous} → {ne\
      xt}\" )" };
    { source = "core/src/tools/handlers/current_time.rs"; line = 93;
      end_line = 95;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{TOOL_NAME} handler received unsupported payloa\
      d\" )" };
    { source = "core/src/tools/handlers/current_time.rs"; line = 116;
      end_line = 116;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"failed to read current time: {err:#}\")" };
    { source = "core/src/tools/handlers/environment_info.rs"; line = 93;
      end_line = 93;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"failed to serialize environment info: {err}\")" };
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; line = 84;
      end_line = 86;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{LIST_AVAILABLE_PLUGINS_TO_INSTALL_TOOL_NAME} h\
      andler received unsupported payload\" )" };
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; line = 91;
      end_line = 93;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to serialize {LIST_AVAILABLE_PLUGINS_TO_\
      INSTALL_TOOL_NAME} response: {err}\" )" };
    { source = "core/src/tools/handlers/list_available_plugins_to_install_spec.rs"; line = 8;
      end_line = 10;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!( \"# List plugin/connector install candidates\\n\\\
      nUse this tool only when both are true:\\n- The user expli\
      citly asks to use a specific plugin or connector that is n\
      ot already available in the current context or active `too\
      ls` list.\\n- `{TOOL_SEARCH_TOOL_NAME}` is not available, \
      or it has already been called and did not find or make the\
       requested tool callable.\\n\\nReturns known plugins and c\
      onnectors that can be passed to `{REQUEST_PLUGIN_INSTALL_T\
      OOL_NAME}`. When both a plugin and a connector match, pref\
      er the plugin; use the connector only when its correspondi\
      ng plugin is already installed.\\n\" )" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 172;
      end_line = 172;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"{namespace}{MCP_TOOL_NAME_DELIMITER}{name}\")" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 182;
      end_line = 182;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"{LEGACY_MCP_TOOL_NAME_PREFIX}{name}\")" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 685;
      end_line = 687;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to serialize rewritten MCP arguments: {e\
      rr}\" )" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 741;
      end_line = 741;
      placeholder_count = 1;
      capture_kind = "single";
      context = "closure-body";
      reference = false;
      text = "format!(\"Tools for working with {connector_name}.\")" };
    { source = "core/src/tools/handlers/mcp_resource.rs"; line = 62;
      end_line = 64;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"MCP server '{server}' is disabled by `orchestra\
      tor.mcp.enabled`\" )" };
    { source = "core/src/tools/handlers/mcp_resource.rs"; line = 90;
      end_line = 92;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"unknown MCP server '{server}' for the selected \
      environment\" )" };
    { source = "core/src/tools/handlers/mcp_resource.rs"; line = 100;
      end_line = 102;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"environment_id is required for MCP server '{ser\
      ver}' when multiple environments are selected\" )" };
    { source = "core/src/tools/handlers/mcp_resource.rs"; line = 132;
      end_line = 132;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"unknown MCP server '{server}'\")" };
    { source = "core/src/tools/handlers/mcp_resource.rs"; line = 475;
      end_line = 477;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{field} must be provided\" )" };
    { source = "core/src/tools/handlers/mcp_resource.rs"; line = 522;
      end_line = 524;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to serialize MCP resource response: {err\
      }\" )" };
    { source = "core/src/tools/handlers/mcp_resource.rs"; line = 538;
      end_line = 538;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"failed to parse function arguments: {err}\")" };
    { source = "core/src/tools/handlers/mcp_resource.rs"; line = 554;
      end_line = 554;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"failed to parse function arguments: {err}\")" };
    { source = "core/src/tools/handlers/mcp_resource/list_mcp_resource_templates.rs"; line = 98;
      end_line = 100;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"resources/templates/list failed: {err:#}\" )" };
    { source = "core/src/tools/handlers/mcp_resource/list_mcp_resources.rs"; line = 94;
      end_line = 94;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"resources/list failed: {err:#}\")" };
    { source = "core/src/tools/handlers/mcp_resource/read_mcp_resource.rs"; line = 121;
      end_line = 121;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"resources/read failed: {err:#}\")" };
    { source = "core/src/tools/handlers/mod.rs"; line = 114;
      end_line = 114;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"failed to parse function arguments: {err}\")" };
    { source = "core/src/tools/handlers/mod.rs"; line = 149;
      end_line = 151;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{tool_name} arguments must be an object\" )" };
    { source = "core/src/tools/handlers/mod.rs"; line = 155;
      end_line = 157;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to serialize rewritten {tool_name} argum\
      ents: {err}\" )" };
    { source = "core/src/tools/handlers/mod.rs"; line = 257;
      end_line = 259;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"approval policy is {approval_policy:?}; reject \
      command — you cannot request additional permissions unless\
       the approval policy is OnRequest\" )" };
    { source = "core/src/tools/handlers/multi_agents.rs"; line = 56;
      end_line = 56;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!(\"invalid agent id {target}: {err:?}\")" };
    { source = "core/src/tools/handlers/multi_agents_common.rs"; line = 106;
      end_line = 106;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"collab spawn failed: {err}\")" };
    { source = "core/src/tools/handlers/multi_agents_common.rs"; line = 152;
      end_line = 152;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"agent with id {id} not found\")" };
    { source = "core/src/tools/handlers/multi_agents_common.rs"; line = 155;
      end_line = 155;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"agent with id {agent_id} is closed\")" };
    { source = "core/src/tools/handlers/multi_agents_common.rs"; line = 160;
      end_line = 160;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"collab tool failed: {err}\")" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 667;
      end_line = 669;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"{SPAWN_AGENT_TYPE_OVERRIDE_DESCRIPTION_V1}\\n{a\
      gent_type_description}\" )" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 705;
      end_line = 707;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"Agent type override for the new agent. Omit unl\
      ess explicitly asked. The selected role applies regardless\
       of how much parent history is inherited.\\n{agent_type_de\
      scription}\" )" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 749;
      end_line = 753;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!( r#\"\n        Spawn a sub-agent for a well-scoped\
       task. {return_value_description} {inherited_model_guidanc\
      e}\n{model_catalog_guidance}\"# )" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 756;
      end_line = 760;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!( r#\"\n        {available_models_description}\n   \
           Spawn a sub-agent for a well-scoped task. {return_val\
      ue_description} {inherited_model_guidance}\"# )" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 764;
      end_line = 768;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "return";
      reference = false;
      text = "format!( r#\"\n        {tool_description}\n{usage_hint_tex\
      t}\"# )" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 777;
      end_line = 813;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!( r#\"\n        {tool_description}\nThis spawn_agen\
      t tool provides you access to sub-agents that inherit your\
       current model by default. Do not set the `model` field un\
      less the user explicitly asks for a different model. You s\
      hould follow the rules and guidelines below to use this to\
      ol.\n\nDo not spawn sub-agents unless the user or applicab\
      le AGENTS.md/skill instructions explicitly ask for sub-age\
      nts, delegation, or parallel agent work.\nRequests for dep\
      th, thoroughness, research, investigation, or detailed cod\
      ebase analysis do not count as permission to spawn.{agent_\
      role_usage_hint}\n\n### When to delegate vs. do the subtas\
      k yourself\n- First, quickly analyze the overall user task\
       and form a succinct high-level plan. Identify which tasks\
       are immediate blockers on the critical path, and which ta\
      sks are sidecar tasks that are needed but can run in paral\
      lel without blocking the next local step. As part of that \
      plan, explicitly decide what immediate task you should do \
      locally right now. Do this planning step before delegating\
       to agents so you do not hand off the immediate blocking t\
      ask to a submodel and then waste time waiting on it.\n- Us\
      e a subagent when a subtask is easy enough for it to handl\
      e and can run in parallel with your local work. Prefer del\
      egating concrete, bounded sidecar tasks that materially ad\
      vance the main task without blocking your immediate next l\
      ocal step.\n- Do not delegate urgent blocking work when yo\
      ur immediate next step depends on that result. If the very\
       next action is blocked on that task, the main rollout sho\
      uld usually do it locally to keep the critical path moving\
      .\n- Keep work local when the subtask is too difficult to \
      delegate well and when it is tightly coupled, urgent, or l\
      ikely to block your immediate next step.\n\n### Designing \
      delegated subtasks\n- Subtasks must be concrete, well-defi\
      ned, and self-contained.\n- Delegated subtasks must materi\
      ally advance the main task.\n- Do not duplicate work betwe\
      en the main rollout and delegated subtasks.\n- Avoid issui\
      ng multiple delegate calls on the same unresolved thread u\
      nless the new delegated task is genuinely different and ne\
      cessary.\n- Narrow the delegated ask to the concrete outpu\
      t you need next.\n- For coding tasks, prefer delegating co\
      ncrete code-change worker subtasks over read-only explorer\
       analysis when the subagent can make a bounded patch in a \
      clear write scope.\n- When delegating coding work, instruc\
      t the submodel to edit files directly in its forked worksp\
      ace and list the file paths it changed in the final answer\
      .\n- For code-edit subtasks, decompose work so each delega\
      ted task has a disjoint write set.\n\n### After you delega\
      te\n- Call wait_agent very sparingly. Only call wait_agent\
       when you need the result immediately for the next critica\
      l-path step and you are blocked until it returns.\n- Do no\
      t redo delegated subagent tasks yourself; focus on integra\
      ting results or tackling non-overlapping work.\n- While th\
      e subagent is running in the background, do meaningful non\
      -overlapping work immediately.\n- Do not repeatedly wait b\
      y reflex.\n- When a delegated coding task returns, quickly\
       review the uploaded changes, then integrate or refine the\
      m.\n\n### Parallel delegation patterns\n- Run multiple ind\
      ependent information-seeking subtasks in parallel when you\
       have distinct questions that can be answered independentl\
      y.\n- Split implementation into disjoint codebase slices a\
      nd spawn multiple agents for them in parallel when the wri\
      te scopes do not overlap.\n- Delegate verification only wh\
      en it can run in parallel with ongoing implementation and \
      is likely to catch a concrete risk before final integratio\
      n.\n- The key is to find opportunities to spawn multiple i\
      ndependent subtasks in parallel within the same round, whi\
      le ensuring each subtask is well-defined, self-contained, \
      and materially advances the main task.\"# )" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 828;
      end_line = 828;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"\\n{model_catalog_guidance}\")" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 832;
      end_line = 832;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"        {available_models_description}\\n\")" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 837;
      end_line = 841;
      placeholder_count = 4;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!( r#\"\n{catalog_prefix}        {description}\n{inh\
      erited_model_guidance}{catalog_suffix}\"# )" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 843;
      end_line = 853;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!( r#\"\n{catalog_prefix}        Spawns an agent to \
      work on the specified task. If your current task is `/root\
      /task1` and you spawn_agent with task_name \"task_3\" the \
      agent will have canonical task name `/root/task1/task_3`.\
      \nYou are then able to refer to this agent as `task_3` or \
      `/root/task1/task_3` interchangeably. However an agent `/r\
      oot/task2/task_3` would only be able to communicate with t\
      his agent via its canonical name `/root/task1/task_3`.\nTh\
      e spawned agent will have the same tools as you and the ab\
      ility to spawn its own subagents.\n{inherited_model_guidan\
      ce}{catalog_suffix}\nIt will be able to send you and other\
       running agents messages, and its final answer will be pro\
      vided to you when it finishes.\nThe new agent's canonical \
      task name will be provided to it along with the message.\n\
      \nNote that passing `fork_turns=\"none\"` will not pass an\
      y surrounding context to the spawned subagent, which may c\
      ause the agent to lack the context it needs to complete it\
      s task, whereas `fork_turns=\"all\"` will provide the suba\
      gent with all surrounding context.\"# )" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 857;
      end_line = 861;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "return";
      reference = false;
      text = "format!( r#\"\n        {tool_description}\n{usage_hint_tex\
      t}\"# )" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 897;
      end_line = 897;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"{effort} (default)\")" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 907;
      end_line = 907;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\" Reasoning efforts: {efforts}.\")" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 918;
      end_line = 918;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\" Service tiers: {service_tiers}.\")" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 922;
      end_line = 924;
      placeholder_count = 4;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!( \"- `{model_slug}`: {description}{reasoning_effor\
      ts_suffix}{service_tiers_suffix}\" )" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 928;
      end_line = 930;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!( \"Available model overrides (optional; inherited \
      parent model is preferred):\\n{model_descriptions}\" )" };
    { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; line = 58;
      end_line = 60;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"timeout_ms must be at most {max_timeout_ms}\" )" };
    { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; line = 162;
      end_line = 164;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "match-arm";
      reference = false;
      text = "format!( \"{message}\\n\\nRequested timeout of {requested_\
      timeout_ms}ms was clamped to the minimum of {timeout_ms}ms\
      .\" )" };
    { source = "core/src/tools/handlers/plan.rs"; line = 109;
      end_line = 109;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"failed to parse function arguments: {e}\")" };
    { source = "core/src/tools/handlers/request_permissions.rs"; line = 55;
      end_line = 57;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to parse function arguments: {err}\" )" };
    { source = "core/src/tools/handlers/request_permissions.rs"; line = 147;
      end_line = 149;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to serialize request_permissions respons\
      e: {err}\" )" };
    { source = "core/src/tools/handlers/request_permissions.rs"; line = 249;
      end_line = 251;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"request_permissions cwd `{cwd}` has no path con\
      vention\" )" };
    { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 107;
      end_line = 109;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{REQUEST_PLUGIN_INSTALL_TOOL_NAME} handler rece\
      ived unsupported payload\" )" };
    { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 172;
      end_line = 174;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"the discoverable tools returned by {LIST_AVAILA\
      BLE_PLUGINS_TO_INSTALL_TOOL_NAME}\" )" };
    { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 181;
      end_line = 183;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"{argument_name} must match one of {source}\" )" };
    { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 221;
      end_line = 221;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"request_plugin_install_{call_id}\")" };
    { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 321;
      end_line = 323;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to serialize {REQUEST_PLUGIN_INSTALL_TOO\
      L_NAME} response: {err}\" )" };
    { source = "core/src/tools/handlers/request_plugin_install_spec.rs"; line = 47;
      end_line = 49;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"# Request plugin/connector install\\n\\nUse thi\
      s tool only after `{LIST_AVAILABLE_PLUGINS_TO_INSTALL_TOOL\
      _NAME}` returns a plugin or connector that exactly matches\
       the user's explicit request.\\n\\nDo not use it for adjac\
      ent capabilities, broad recommendations, or tools that mer\
      ely seem useful. Pass the returned `tool_type` through dir\
      ectly, and pass the returned `id` as `tool_id`.\\n\\nIMPOR\
      TANT: DO NOT call this tool in parallel with other tools.\
      \" )" };
    { source = "core/src/tools/handlers/request_user_input.rs"; line = 57;
      end_line = 59;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{REQUEST_USER_INPUT_TOOL_NAME} handler received\
       unsupported payload\" )" };
    { source = "core/src/tools/handlers/request_user_input.rs"; line = 88;
      end_line = 90;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{REQUEST_USER_INPUT_TOOL_NAME} was cancelled be\
      fore receiving a response\" )" };
    { source = "core/src/tools/handlers/request_user_input.rs"; line = 94;
      end_line = 96;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to serialize {REQUEST_USER_INPUT_TOOL_NA\
      ME} response: {err}\" )" };
    { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 101;
      end_line = 103;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{TOOL_NAME} handler received unsupported payloa\
      d\" )" };
    { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 125;
      end_line = 125;
      placeholder_count = 1;
      capture_kind = "single";
      context = "closure-body";
      reference = false;
      text = "format!(\"- {option}\")" };
    { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 135;
      end_line = 137;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"request_user_input is unavailable in {mode_name\
      } mode\" )" };
    { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 161;
      end_line = 163;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!( \"Request user input for one to three short quest\
      ions and wait for the response. This tool is only availabl\
      e in {allowed_modes}.\" )" };
    { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 174;
      end_line = 174;
      placeholder_count = 1;
      capture_kind = "single";
      context = "match-arm";
      reference = false;
      text = "format!(\"{mode} mode\")" };
    { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 175;
      end_line = 175;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "match-arm";
      reference = false;
      text = "format!(\"{first} or {second} mode\")" };
    { source = "core/src/tools/handlers/send_message_to_user_async.rs"; line = 40;
      end_line = 42;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{TOOL_NAME} handler received unsupported payloa\
      d\" )" };
    { source = "core/src/tools/handlers/shell_spec.rs"; line = 184;
      end_line = 186;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!( \"Request additional filesystem or network permis\
      sions from the user and wait for the client to grant a sub\
      set of the requested permission profile. {targeting} Relat\
      ive filesystem paths resolve against the selected environm\
      ent cwd. Granted permissions apply automatically to later \
      shell-like commands in the current turn, or for the rest o\
      f the session if the client approves them at session scope\
      .\" )" };
    { source = "core/src/tools/handlers/sleep.rs"; line = 42;
      end_line = 44;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"How long to sleep in milliseconds. Must be betw\
      een 1 and {MAX_SLEEP_DURATION_MS}.\" )" };
    { source = "core/src/tools/handlers/sleep.rs"; line = 90;
      end_line = 92;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{TOOL_NAME} handler received unsupported payloa\
      d\" )" };
    { source = "core/src/tools/handlers/sleep.rs"; line = 96;
      end_line = 98;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"duration_ms must be between 1 and {MAX_SLEEP_DU\
      RATION_MS}\" )" };
    { source = "core/src/tools/handlers/sleep.rs"; line = 141;
      end_line = 141;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"failed to sleep: {err:#}\")" };
    { source = "core/src/tools/handlers/sleep.rs"; line = 152;
      end_line = 152;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!(\"Wall time: {wall_time_seconds:.4} seconds\\n{mes\
      sage}\")" };
    { source = "core/src/tools/handlers/tool_search.rs"; line = 242;
      end_line = 244;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{TOOL_SEARCH_TOOL_NAME} handler received unsupp\
      orted payload\" )" };
    { source = "core/src/tools/handlers/tool_search.rs"; line = 417;
      end_line = 417;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"tool search index task failed: {err}\")" };
    { source = "core/src/tools/handlers/tool_search.rs"; line = 739;
      end_line = 739;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"mcp__{server_name}\")" };
    { source = "core/src/tools/handlers/tool_search.rs"; line = 743;
      end_line = 743;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"{description_prefix} desktop tool\")" };
    { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 28;
      end_line = 30;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"Maximum number of tools to return. Defaults to \
      {default_limit}.\" )" };
    { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 86;
      end_line = 88;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!( \"\\n\\nYou have access to tools from the followi\
      ng sources:\\n{source_descriptions}\\n\" )" };
    { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 93;
      end_line = 95;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!( \"# Tool discovery\\n\\nSearches over deferred to\
      ol metadata with BM25 and exposes matching tools for the n\
      ext model call.{source_section}Some of the tools may not h\
      ave been provided to you upfront, and you should use this \
      tool (`{TOOL_SEARCH_TOOL_NAME}`) to search for the require\
      d tools. For MCP tool discovery, always use `{TOOL_SEARCH_\
      TOOL_NAME}` instead of `list_mcp_resources` or `list_mcp_r\
      esource_templates`.\" )" };
    { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 182;
      end_line = 182;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"source-{index:02}\")" };
    { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 216;
      end_line = 216;
      placeholder_count = 1;
      capture_kind = "single";
      context = "closure-body";
      reference = false;
      text = "format!(\"source-{index:02}\")" };
    { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 353;
      end_line = 353;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"exec_command failed: {err:?}\")" };
    { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 309;
      end_line = 311;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"approval policy is {approval_policy:?}; reject \
      command — you cannot ask for escalated permissions if the \
      approval policy is {approval_policy:?}\" )" };
    { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; line = 126;
      end_line = 126;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"write_stdin rejected: {reason}\")" };
    { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; line = 129;
      end_line = 129;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"write_stdin approval failed: {err}\")" };
    { source = "core/src/tools/handlers/unified_exec/write_stdin.rs"; line = 131;
      end_line = 131;
      placeholder_count = 1;
      capture_kind = "single";
      context = "match-arm";
      reference = false;
      text = "format!(\"write_stdin failed: {err}\")" };
    { source = "core/src/tools/handlers/view_image.rs"; line = 140;
      end_line = 142;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"view_image.detail only supports `high` or `orig\
      inal`; omit `detail` for default high resized behavior, go\
      t `{detail}`\" )" };
    { source = "core/src/tools/handlers/view_image.rs"; line = 161;
      end_line = 163;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"unable to locate image at `{model_visible_path}\
      `: {error}\" )" };
    { source = "core/src/tools/handlers/view_image.rs"; line = 167;
      end_line = 169;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"image path `{model_visible_path}` is not a file\
      \" )" };
    { source = "core/src/tools/handlers/view_image.rs"; line = 185;
      end_line = 187;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"unable to read image at `{model_visible_path}`:\
       {error}\" )" };
    { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 128;
      end_line = 130;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{WAIT_FOR_ENVIRONMENT_TOOL_NAME} handler receiv\
      ed unsupported payload\" )" };
    { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 136;
      end_line = 138;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"environment `{environment_id}` is neither ready\
       nor starting\" )" };
    { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 157;
      end_line = 159;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"Environment `{environment_id}` failed to start:\
       {reason}\" )" };
    { source = "core/src/tools/mod.rs"; line = 124;
      end_line = 124;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"Wall time: {duration_seconds} seconds\")" };
    { source = "core/src/tools/mod.rs"; line = 126;
      end_line = 126;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"Total output lines: {total_lines}\")" };
    { source = "core/src/tools/network_approval.rs"; line = 498;
      end_line = 500;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"Network request disconnected after {elapsed_ms}\
       ms, before approval could complete\" )" };
    { source = "core/src/tools/network_approval.rs"; line = 759;
      end_line = 759;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"{protocol}://{host}:{port}\")" };
    { source = "core/src/tools/network_approval.rs"; line = 811;
      end_line = 811;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"Network access to \\\"{target}\\\" was blocked b\
      y policy.\")" };
    { source = "core/src/tools/network_approval.rs"; line = 1001;
      end_line = 1001;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"Error while requesting approval: {err}\")" };
    { source = "core/src/tools/network_approval.rs"; line = 1096;
      end_line = 1096;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"Failed to apply network policy amendment: {err}\
      \")" };
    { source = "core/src/tools/network_approval.rs"; line = 1315;
      end_line = 1317;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to resolve environment network policy: {\
      error}\" )" };
    { source = "core/src/tools/network_approval.rs"; line = 1348;
      end_line = 1350;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to build environment network policy: {er\
      ror}\" )" };
    { source = "core/src/tools/network_approval.rs"; line = 1369;
      end_line = 1371;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to create execution-scoped network proxy\
      : {err}\" )" };
    { source = "core/src/tools/network_approval.rs"; line = 1387;
      end_line = 1389;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to query exec-server capabilities: {err}\
      \" )" };
    { source = "core/src/tools/orchestrator.rs"; line = 205;
      end_line = 205;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"could not prepare approval action: {err}\")" };
    { source = "core/src/tools/orchestrator.rs"; line = 449;
      end_line = 449;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"could not prepare approval action: {err}\")" };
    { source = "core/src/tools/parallel.rs"; line = 511;
      end_line = 511;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"tool task failed to receive: {err:?}\")" };
    { source = "core/src/tools/parallel.rs"; line = 982;
      end_line = 982;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"{name}=\")" };
    { source = "core/src/tools/parallel.rs"; line = 1203;
      end_line = 1205;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"aborted before handler start: {expected_denial}\
      \" )" };
    { source = "core/src/tools/registry.rs"; line = 301;
      end_line = 303;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"PreToolUse hook cannot change the tool environm\
      ent ({field})\" )" };
    { source = "core/src/tools/registry.rs"; line = 613;
      end_line = 613;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"tool {tool_name} already registered\")" };
    { source = "core/src/tools/registry.rs"; line = 624;
      end_line = 624;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"tool {tool_name} already registered\")" };
    { source = "core/src/tools/registry.rs"; line = 900;
      end_line = 900;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"tool {tool_name} invoked with incompatible paylo\
      ad\")" };
    { source = "core/src/tools/registry.rs"; line = 1051;
      end_line = 1051;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"aborted before handler start: {reason}\")" };
    { source = "core/src/tools/registry.rs"; line = 1421;
      end_line = 1421;
      placeholder_count = 1;
      capture_kind = "single";
      context = "match-arm";
      reference = false;
      text = "format!(\"unsupported custom tool call: {tool_name}\")" };
    { source = "core/src/tools/registry.rs"; line = 1422;
      end_line = 1422;
      placeholder_count = 1;
      capture_kind = "single";
      context = "match-arm";
      reference = false;
      text = "format!(\"unsupported call: {tool_name}\")" };
    { source = "core/src/tools/router.rs"; line = 362;
      end_line = 364;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"failed to parse tool_search arguments: {err}\" \
      )" };
    { source = "core/src/tools/router.rs"; line = 469;
      end_line = 471;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"{tool_name} requires code mode\" )" };
    { source = "core/src/tools/runtimes/apply_patch.rs"; line = 230;
      end_line = 230;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!(\"{stdout}{stderr}\")" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 119;
      end_line = 121;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!( \"if [ -n \\\"${{PATH:-}}\\\" ]; then export PATH\
      ='{entry}':\\\"$PATH\\\"; else export PATH='{entry}'; fi\"\
       )" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 219;
      end_line = 219;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!(\"{SNAPSHOT_BROKERED_VALUE_ENV_PREFIX}{key}\")" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 227;
      end_line = 227;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!(\"{SNAPSHOT_BROKERED_VALUE_ENV_PREFIX}{key}\")" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 231;
      end_line = 231;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!(\"{SNAPSHOT_BROKERED_UNSET_ENV_PREFIX}{key}\")" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 382;
      end_line = 400;
      placeholder_count = 5;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( r#\"__CODEX_SNAPSHOT_ORIGINAL_ENV_SET=\"${{ENV+x}\
      }\"\n__CODEX_SNAPSHOT_ORIGINAL_ENV=\"${{ENV-}}\"\n{expand_\
      env_function}\n__codex_snapshot_expand_env_with_zdotdir() \
      (\n  if [ -n \"${{{zdotdir_key}+x}}\" ]; then\n    export \
      ZDOTDIR=\"${{{zdotdir_key}}}\"\n  elif [ -n \"${{ZSH_VERSI\
      ON-}}\" ] && [ \"${{ZDOTDIR-}}\" = /dev/null ]; then\n    \
      unset ZDOTDIR\n  fi\n  __codex_snapshot_expand_env \"$1\"\
      \n)\n__CODEX_SNAPSHOT_PROTECTED_ENV=$(\n  __codex_snapshot\
      _expand_env_with_zdotdir \"${{{startup_env_key}-}}\"\n)\n_\
      _CODEX_SNAPSHOT_ALTERNATE_PROTECTED_ENV=$(\n  __codex_snap\
      shot_expand_env_with_zdotdir \"${{{alternate_startup_env_k\
      ey}-}}\"\n)\"# )" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 402;
      end_line = 443;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( r#\"__CODEX_SNAPSHOT_CURRENT_ENV=$(\n  __codex_sn\
      apshot_expand_env_with_zdotdir \"${{ENV-}}\"\n)\n__CODEX_S\
      NAPSHOT_ORIGINAL_EXPANDED_ENV=$(\n  __codex_snapshot_expan\
      d_env_with_zdotdir \"$__CODEX_SNAPSHOT_ORIGINAL_ENV\"\n)\n\
      __CODEX_SNAPSHOT_REPLAYED_PROTECTED_ENV=$(\n  __codex_snap\
      shot_expand_env_with_zdotdir \"$__CODEX_SNAPSHOT_REPLAYED_\
      BASH_ENV\"\n)\nunset -f __codex_snapshot_expand_env __code\
      x_snapshot_expand_env_with_zdotdir\n__codex_snapshot_env_i\
      s_protected() (\n  for __codex_protected_env in \\\n    \"\
      $__CODEX_SNAPSHOT_PROTECTED_ENV\" \\\n    \"$__CODEX_SNAPS\
      HOT_ALTERNATE_PROTECTED_ENV\" \\\n    \"$__CODEX_SNAPSHOT_\
      REPLAYED_PROTECTED_ENV\"; do\n    if [ -n \"$__codex_prote\
      cted_env\" ] &&\n      {{ [ \"$1\" = \"$__codex_protected_\
      env\" ] ||\n        [ \"$1\" -ef \"$__codex_protected_env\
      \" ] 2>/dev/null; }}; then\n      return 0\n    fi\n  done\
      \n  return 1\n)\nif __codex_snapshot_env_is_protected \"$_\
      _CODEX_SNAPSHOT_CURRENT_ENV\"; then\n  if [ -n \"$__CODEX_\
      SNAPSHOT_ORIGINAL_ENV_SET\" ] &&\n    ! __codex_snapshot_e\
      nv_is_protected \"$__CODEX_SNAPSHOT_ORIGINAL_EXPANDED_ENV\
      \"; then\n    builtin export ENV=\"$__CODEX_SNAPSHOT_ORIGI\
      NAL_ENV\" 2>/dev/null ||\n      command export ENV=\"$__CO\
      DEX_SNAPSHOT_ORIGINAL_ENV\" || exit 1\n    [ \"${{ENV-}}\"\
       = \"$__CODEX_SNAPSHOT_ORIGINAL_ENV\" ] || exit 1\n  else\
      \n    builtin unset ENV 2>/dev/null || command unset ENV |\
      | exit 1\n    [ -z \"${{ENV+x}}\" ] || exit 1\n  fi\nfi\nu\
      nset -f __codex_snapshot_env_is_protected\nunset __CODEX_S\
      NAPSHOT_ORIGINAL_ENV_SET __CODEX_SNAPSHOT_ORIGINAL_ENV \\\
      \n  __CODEX_SNAPSHOT_PROTECTED_ENV __CODEX_SNAPSHOT_ALTERN\
      ATE_PROTECTED_ENV \\\n  __CODEX_SNAPSHOT_REPLAYED_BASH_ENV\
       __CODEX_SNAPSHOT_REPLAYED_PROTECTED_ENV \\\n  __CODEX_SNA\
      PSHOT_CURRENT_ENV __CODEX_SNAPSHOT_ORIGINAL_EXPANDED_ENV \
      \\\n  {bash_env_key} {posix_env_key}\"# )" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 450;
      end_line = 452;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!( \"if [ -n \\\"${{{key}+x}}\\\" ]; then\\n  export\
       ZDOTDIR=\\\"${{{key}}}\\\"\\nelif [ \\\"${{ZDOTDIR-}}\\\"\
       = /dev/null ]; then\\n  unset ZDOTDIR\\nfi\\nunset {key}\
      \" )" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 495;
      end_line = 495;
      placeholder_count = 4;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"exec '{original_shell}' {original_shell_flag} '{\
      original_script}'{trailing_args}\")" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 498;
      end_line = 498;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"if . '{snapshot_path}' >/dev/null 2>&1; then :; \
      fi\\n\\n{run_original}\")" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 500;
      end_line = 502;
      placeholder_count = 4;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!( \"{override_captures}\\n\\nif . '{snapshot_path}'\
       >/dev/null 2>&1; then :; fi\\n\\n{override_exports}\\n\\n\
      {run_original}\" )" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 558;
      end_line = 558;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!(\"{captures}\\n__CODEX_SNAPSHOT_PROXY_ENV_SET=\\\"\
      ${{{key}+x}}\\\"\")" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 559;
      end_line = 561;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"if [ -n \\\"$__CODEX_SNAPSHOT_PROXY_ENV_SET\\\"\
       ] || [ -n \\\"${{{key}+x}}\\\" ]; then\\n{restores}\\nfi\
      \" )" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 575;
      end_line = 577;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"__CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND_SET=\\\"\
      ${{{key}+x}}\\\"\\n__CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND=\
      \\\"${{{key}-}}\\\"\\ncase \\\"$__CODEX_SNAPSHOT_PROXY_GIT\
      _SSH_COMMAND\\\" in\\n  {marker_pattern}) __CODEX_SNAPSHOT\
      _PROXY_GIT_SSH_COMMAND_LIVE_MARKED=1 ;;\\n  *) __CODEX_SNA\
      PSHOT_PROXY_GIT_SSH_COMMAND_LIVE_MARKED= ;;\\nesac\" )" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 578;
      end_line = 580;
      placeholder_count = 6;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"case \\\"${{{key}-}}\\\" in\\n  {marker_pattern\
      }) __CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND_AFTER_MARKED=1 ;\
      ;\\n  *) __CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND_AFTER_MARK\
      ED= ;;\\nesac\\nif [ -n \\\"$__CODEX_SNAPSHOT_PROXY_GIT_SS\
      H_COMMAND_LIVE_MARKED\\\" ]; then\\n  if [ -z \\\"${{{key}\
      +x}}\\\" ] || [ -n \\\"$__CODEX_SNAPSHOT_PROXY_GIT_SSH_COM\
      MAND_AFTER_MARKED\\\" ]; then\\n    export {key}=\\\"$__CO\
      DEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND\\\"\\n  fi\\nelif [ -n \
      \\\"$__CODEX_SNAPSHOT_PROXY_GIT_SSH_COMMAND_AFTER_MARKED\\\
      \" ]; then\\n  if [ -n \\\"$__CODEX_SNAPSHOT_PROXY_GIT_SSH\
      _COMMAND_SET\\\" ]; then\\n    export {key}=\\\"$__CODEX_S\
      NAPSHOT_PROXY_GIT_SSH_COMMAND\\\"\\n  else\\n    unset {ke\
      y}\\n  fi\\nfi\" )" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 598;
      end_line = 598;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{variable_prefix}_SET_{idx}\")" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 599;
      end_line = 599;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{variable_prefix}_{idx}\")" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 600;
      end_line = 600;
      placeholder_count = 4;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"{set_var}=\\\"${{{key}+x}}\\\"\\n{value_var}=\\\
      \"${{{key}-}}\\\"\")" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 608;
      end_line = 608;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{variable_prefix}_SET_{idx}\")" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 609;
      end_line = 609;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{variable_prefix}_{idx}\")" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 610;
      end_line = 612;
      placeholder_count = 13;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!( \"if [ -n \\\"${{{set_var}}}\\\" ]; then\\n  if [\
       -z \\\"${{{key}+x}}\\\" ] || [ \\\"${{{key}-}}\\\" != \\\
      \"${{{value_var}}}\\\" ]; then export {key}=\\\"${{{value_\
      var}}}\\\"; else export {key}; fi\\nelse builtin unset {ke\
      y} 2>/dev/null || command unset {key}; fi\\nbuiltin unset \
      {set_var} {value_var} 2>/dev/null || command unset {set_va\
      r} {value_var}\" )" };
    { source = "core/src/tools/runtimes/unified_exec.rs"; line = 405;
      end_line = 405;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!(\"{prefix}{key}\")" };
    { source = "core/src/tools/runtimes/unified_exec.rs"; line = 514;
      end_line = 514;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{exports}\\n{script}\")" };
    { source = "core/src/tools/runtimes/unified_exec.rs"; line = 686;
      end_line = 688;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!( \"Credential masking is unavailable on environmen\
      t `{environment_id}` because its exec-server does not supp\
      ort it. This command will run with unmasked credentials.\"\
       )" };
    { source = "core/src/tools/runtimes/unified_exec.rs"; line = 690;
      end_line = 692;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!( \"Credential masking is unavailable for this netw\
      ork proxy configuration on environment `{environment_id}`.\
       This command will run with unmasked credentials.\" )" };
    { source = "core/src/tools/runtimes/unified_exec.rs"; line = 706;
      end_line = 708;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!( \"Credential masking is unavailable for this shel\
      l startup on environment `{environment_id}`. This command \
      will run with unmasked credentials.\" )" };
    { source = "core/src/tools/sandboxing.rs"; line = 303;
      end_line = 305;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"could not verify exec-server support for escala\
      tion with denied reads: {err}\" )" };
    { source = "core/src/tools/spec_plan.rs"; line = 811;
      end_line = 813;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"V3 worker needs `{name}`. Check the multi-agent\
       configuration, model and tool policy.\" )" };
    { source = "core/src/unified_exec/async_watcher.rs"; line = 383;
      end_line = 383;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"{stdout}\\n{message}\")" };
    { source = "core/src/unified_exec/output.rs"; line = 52;
      end_line = 52;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"{marker}\\n\")" };
    { source = "core/src/unified_exec/output.rs"; line = 58;
      end_line = 58;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "return";
      reference = false;
      text = "format!(\"{notice}{truncated}\")" };
    { source = "core/src/unified_exec/output.rs"; line = 61;
      end_line = 61;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"Warning: truncated output (original token count:\
       {tokens})\\n{notice}\\n{truncated}\")" };
    { source = "core/src/unified_exec/process.rs"; line = 426;
      end_line = 426;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"Process exited with code {exit_code}\")" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 1647;
      end_line = 1647;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"Process exited with code {exit_code}\")" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 1653;
      end_line = 1653;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"{err:?}\")" };
    { source = "core/src/unified_exec/process_manager.rs"; line = 1655;
      end_line = 1655;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"{other:?}\")" };
    { source = "core/src/unified_exec/stdin_approval.rs"; line = 173;
      end_line = 173;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"Send input to an existing terminal. {authority}\
      \")" };
  ]
