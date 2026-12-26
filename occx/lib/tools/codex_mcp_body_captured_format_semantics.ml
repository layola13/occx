(* Completeness deepening round 83 (2026-12-26, tools
   line): body-level production-file captured-
   identifier-only [format!] invocations -- the
   second [format!] partition after round 81's
   explicit-argument family, 540 occurrences in all
   (see codex_body_captured_format_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the codex-mcp 52 share semantic 1:1, each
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

let bodied_occurrences = 52

let all_occurrences : captured_format list =
  [
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 182;
      end_line = 184;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"Agent Plugins stdio `env` cannot override reser\
      ved variable `{reserved}`\" )" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 193;
      end_line = 195;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"duplicate case-insensitive Agent Plugins enviro\
      nment variable `{name}`\" )" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 250;
      end_line = 252;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"Agent Plugins MCP `{field}` must use its declar\
      ed type when present\" )" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 290;
      end_line = 290;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "closure-body";
      reference = false;
      text = "format!(\"invalid Agent Plugins MCP URL `{raw_url}`: {err}\
      \")" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 315;
      end_line = 317;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"duplicate case-insensitive Agent Plugins HTTP h\
      eader `{name}`\" )" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 320;
      end_line = 320;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"invalid Agent Plugins HTTP header name `{name}`\
      \")" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 326;
      end_line = 328;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"invalid Agent Plugins HTTP header value for `{n\
      ame}`\" )" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 365;
      end_line = 365;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"{placeholder}/\")" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 404;
      end_line = 404;
      placeholder_count = 1;
      capture_kind = "single";
      context = "closure-body";
      reference = false;
      text = "format!(\"failed to resolve plugin path: {err}\")" };
    { source = "codex-mcp/src/auth_elicitation.rs"; line = 203;
      end_line = 203;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"codex_apps_auth_{call_id}\")" };
    { source = "codex-mcp/src/binding.rs"; line = 575;
      end_line = 575;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"tool call failed for `{server_name}/{tool_name}`\
      \")" };
    { source = "codex-mcp/src/binding_clients.rs"; line = 72;
      end_line = 72;
      placeholder_count = 1;
      capture_kind = "single";
      context = "closure-body";
      reference = false;
      text = "format!(\"resources/list failed for `{server}`\")" };
    { source = "codex-mcp/src/binding_clients.rs"; line = 86;
      end_line = 86;
      placeholder_count = 1;
      capture_kind = "single";
      context = "closure-body";
      reference = false;
      text = "format!(\"resources/templates/list failed for `{server}`\"\
      )" };
    { source = "codex-mcp/src/binding_clients.rs"; line = 101;
      end_line = 101;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "closure-body";
      reference = false;
      text = "format!(\"resources/read failed for `{server}` ({uri})\")" };
    { source = "codex-mcp/src/codex_apps.rs"; line = 21;
      end_line = 21;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{connector_name}_\")" };
    { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 202;
      end_line = 202;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{description} {guidance}\")" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 370;
      end_line = 370;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"Runs in environment {environment}.\")" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 372;
      end_line = 372;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "match-arm";
      reference = false;
      text = "format!(\"{owner}\\n{description}\")" };
    { source = "codex-mcp/src/connection_manager.rs"; line = 1732;
      end_line = 1732;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "closure-body";
      reference = false;
      text = "format!(\"tool call failed for `{server_key}/{tool}`\")" };
    { source = "codex-mcp/src/connection_manager/required.rs"; line = 25;
      end_line = 25;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"required MCP server `{server_name}` was not init\
      ialized\")" };
    { source = "codex-mcp/src/connection_manager/resources.rs"; line = 149;
      end_line = 149;
      placeholder_count = 1;
      capture_kind = "single";
      context = "closure-body";
      reference = false;
      text = "format!(\"resources/list failed for `{server}`\")" };
    { source = "codex-mcp/src/connection_manager/resources.rs"; line = 161;
      end_line = 161;
      placeholder_count = 1;
      capture_kind = "single";
      context = "closure-body";
      reference = false;
      text = "format!(\"resources/templates/list failed for `{server}`\"\
      )" };
    { source = "codex-mcp/src/connection_manager/resources.rs"; line = 188;
      end_line = 188;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "closure-body";
      reference = false;
      text = "format!(\"resources/read failed for `{server}` ({uri})\")" };
    { source = "codex-mcp/src/connection_manager/startup.rs"; line = 108;
      end_line = 110;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!( \"GitHub MCP does not support OAuth. Log in by ad\
      ding a personal access token (https://github.com/settings/\
      personal-access-tokens) to your environment and config.tom\
      l:\\n[mcp_servers.{server_key}]\\nbearer_token_env_var = C\
      ODEX_GITHUB_PERSONAL_ACCESS_TOKEN\" )" };
    { source = "codex-mcp/src/connection_manager/startup.rs"; line = 118;
      end_line = 118;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"Run `codex mcp login {server_name}`.\")" };
    { source = "codex-mcp/src/connection_manager/startup.rs"; line = 126;
      end_line = 126;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"The {server_name} MCP server {auth_status}. {rec\
      overy_hint}\")" };
    { source = "codex-mcp/src/connection_manager/startup.rs"; line = 138;
      end_line = 140;
      placeholder_count = 3;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!( \"MCP client for `{server_name}` timed out after \
      {startup_timeout_secs} seconds. Add or adjust `startup_tim\
      eout_sec` in your config.toml:\\n[mcp_servers.{server_key}\
      ]\\nstartup_timeout_sec = XX\" )" };
    { source = "codex-mcp/src/connection_manager/startup.rs"; line = 142;
      end_line = 142;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"MCP client for `{server_name}` failed to start: \
      {error:#}\")" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 822;
      end_line = 822;
      placeholder_count = 1;
      capture_kind = "single";
      context = "closure-body";
      reference = false;
      text = "format!(\"Could not start MCP server `{server_name}`\")" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1059;
      end_line = 1061;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!( \"failed to refresh tools for MCP server '{CODEX_\
      APPS_MCP_SERVER_NAME}'\" )" };
    { source = "codex-mcp/src/mcp/mod.rs"; line = 91;
      end_line = 93;
      placeholder_count = 4;
      capture_kind = "multiple";
      context = "call-argument";
      reference = true;
      text = "format!( \"{MCP_TOOL_NAME_PREFIX}{MCP_TOOL_NAME_DELIMITER}\
      {server_name}{MCP_TOOL_NAME_DELIMITER}\" )" };
    { source = "codex-mcp/src/mcp/mod.rs"; line = 695;
      end_line = 695;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{base_url}/backend-api\")" };
    { source = "codex-mcp/src/mcp/mod.rs"; line = 705;
      end_line = 705;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"{base_url}/api/codex\")" };
    { source = "codex-mcp/src/mcp/mod.rs"; line = 707;
      end_line = 707;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"{base_url}/ps/mcp\")" };
    { source = "codex-mcp/src/plugin_config.rs"; line = 211;
      end_line = 211;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "closure-body";
      reference = false;
      text = "format!(\"invalid cwd `{configured_cwd}`: {err}\")" };
    { source = "codex-mcp/src/plugin_config.rs"; line = 213;
      end_line = 215;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "call-argument";
      reference = false;
      text = "format!( \"cwd `{configured_cwd}` must remain within plugi\
      n root `{root}`\" )" };
    { source = "codex-mcp/src/plugin_config.rs"; line = 256;
      end_line = 258;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"env_vars entry `{name}` cannot use source `remo\
      te` in a local environment\" )" };
    { source = "codex-mcp/src/plugin_config.rs"; line = 262;
      end_line = 264;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"env_vars entry `{name}` cannot use source `loca\
      l` in an executor-owned plugin\" )" };
    { source = "codex-mcp/src/resource_origin.rs"; line = 373;
      end_line = 373;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"other-{i}\")" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 937;
      end_line = 937;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"{error:#}\")" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 1069;
      end_line = 1069;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"This tool is part of plugin{plural} \")" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 1077;
      end_line = 1077;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\", and {remaining} more.\")" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 1110;
      end_line = 1110;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"{description} {plugin_source_note}\")" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 1112;
      end_line = 1112;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"{description}. {plugin_source_note}\")" };
    { source = "codex-mcp/src/runtime.rs"; line = 1430;
      end_line = 1430;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"desktop-{id}.sock\")" };
    { source = "codex-mcp/src/runtime.rs"; line = 1454;
      end_line = 1456;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"HTTP headers helper for MCP server `{server_nam\
      e}` requires a local runtime\" )" };
    { source = "codex-mcp/src/runtime.rs"; line = 1474;
      end_line = 1476;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"local stdio MCP server `{server_name}` requires\
       a local environment\" )" };
    { source = "codex-mcp/src/tools.rs"; line = 311;
      end_line = 311;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"{LEGACY_MCP_TOOL_NAME_PREFIX}{namespace}\")" };
    { source = "codex-mcp/src/tools.rs"; line = 319;
      end_line = 319;
      placeholder_count = 1;
      capture_kind = "single";
      context = "statement";
      reference = false;
      text = "format!(\"{sha1:x}\")" };
    { source = "codex-mcp/src/tools.rs"; line = 375;
      end_line = 375;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{namespace}{tool_name}\")" };
    { source = "codex-mcp/src/tools.rs"; line = 385;
      end_line = 385;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "statement";
      reference = false;
      text = "format!(\"{raw_identity}\\0{attempt}\")" };
    { source = "codex-mcp/src/tools.rs"; line = 389;
      end_line = 389;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{namespace}{tool_name}\")" };
  ]
