(* Completeness deepening round 81 (2026-12-26, tools
   line): body-level explicit-argument [format!]
   invocations -- every bare [format!(<literal>, <arg>,
   ..)] carrying at least one explicit positional or
   named argument, the captured-identifier-only form
   left for its own round, 492 occurrences in all
   (see codex_body_explicit_argument_format_semantics
   for the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the codex-mcp share: 41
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

let bodied_occurrences = 41

let all_occurrences : explicit_argument_format list =
  [
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 91;
      end_line = 94; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"unsupported Agent Plugins MCP schema `{schema}`; \
      supported schemas: {}\", \
      SUPPORTED_AGENT_PLUGIN_MCP_SCHEMA_URIS.join(\", \") )" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 422;
      end_line = 426; argument_count = 2;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"expanded path `{}` must remain within `{}`\", \
      value.display(), allowed_root.display() )" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 446;
      end_line = 449; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"failed to resolve symlinked path `{}`\", \
      path.display() )" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 452;
      end_line = 455; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"failed to resolve path `{}`: {err}\", path.display() \
      )" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 461;
      end_line = 464; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"failed to resolve path `{}`: {err}\", path.display() \
      )" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 468;
      end_line = 471; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"failed to resolve path `{}`: {err}\", path.display() \
      )" };
    { source = "codex-mcp/src/agent_plugin_config.rs"; line = 475;
      end_line = 478; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"failed to resolve path `{}`: {err}\", path.display() \
      )" };
    { source = "codex-mcp/src/auth_elicitation.rs"; line = 191;
      end_line = 194; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!( \"Authentication for {} was requested and accepted. \
      Retry this tool call now.\", auth_failure.connector_name )" };
    { source = "codex-mcp/src/auth_elicitation.rs"; line = 220;
      end_line = 223; argument_count = 1;
      argument_kind = "positional"; context = "match-arm";
      reference = false;
      text = "format!( \"Reconnect {} on ChatGPT to grant the permissions \
      needed for this request.\", auth_failure.connector_name )" };
    { source = "codex-mcp/src/auth_elicitation.rs"; line = 224;
      end_line = 227; argument_count = 1;
      argument_kind = "positional"; context = "match-arm";
      reference = false;
      text = "format!( \"Reconnect {} on ChatGPT to restore access for this \
      request.\", auth_failure.connector_name )" };
    { source = "codex-mcp/src/auth_elicitation.rs"; line = 228;
      end_line = 231; argument_count = 1;
      argument_kind = "positional"; context = "match-arm";
      reference = false;
      text = "format!( \"Sign in to {} on ChatGPT to use it in Codex.\", \
      auth_failure.connector_name )" };
    { source = "codex-mcp/src/auth_elicitation.rs"; line = 232;
      end_line = 235; argument_count = 1;
      argument_kind = "positional"; context = "match-arm";
      reference = false;
      text = "format!( \"Sign in to {} on ChatGPT to continue.\", \
      auth_failure.connector_name )" };
    { source = "codex-mcp/src/auth_tests.rs"; line = 106;
      end_line = 106; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/agent/register\", server.uri())" };
    { source = "codex-mcp/src/auth_tests.rs"; line = 151;
      end_line = 151; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"Bearer {}\", initial.get_token()?)" };
    { source = "codex-mcp/src/auth_tests.rs"; line = 155;
      end_line = 155; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"Bearer {}\", refreshed.get_token()?)" };
    { source = "codex-mcp/src/auth_tests.rs"; line = 160;
      end_line = 160; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "codex-mcp/src/codex_apps.rs"; line = 66;
      end_line = 66; argument_count = 2;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"{}__{}\", server_name, sanitize_name(connector_name))" };
    { source = "codex-mcp/src/connection_manager/required.rs"; line = 57;
      end_line = 57; argument_count = 2;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"{}: {}\", failure.server, failure.error)" };
    { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 132;
      end_line = 132; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{:?}\", slow.attributes)" };
    { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 196;
      end_line = 196; argument_count = 1;
      argument_kind = "positional"; context = "macro-argument";
      reference = false;
      text = "format!(\"{:?}\", failed.attributes)" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7096;
      end_line = 7096; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"CODEX_TEST_UNSET_MCP_AUTHORIZATION_{}\", \
      std::process::id())" };
    { source = "codex-mcp/src/elicitation.rs"; line = 359;
      end_line = 362; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"codex-mcp-elicitation-{}\", \
      NEXT_ELICITATION_REQUEST_ID.fetch_add(1, Ordering::Relaxed) )" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 56;
      end_line = 60; argument_count = 2;
      argument_kind = "positional"; context = "array-element";
      reference = false;
      text = "format!( \"{}:{}\", plugin_root.display(), \
      plugin_data_root.display() )" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 99;
      end_line = 99; argument_count = 1;
      argument_kind = "positional"; context = "array-element";
      reference = false;
      text = "format!(\"{}/server.py\", plugin_root.display())" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 100;
      end_line = 100; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/state.json\", plugin_data_root.display())" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 497;
      end_line = 497; argument_count = 1;
      argument_kind = "positional"; context = "array-element";
      reference = false;
      text = "format!(\"{}/../opaque\", plugin_root.display())" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 500;
      end_line = 500; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/../opaque\", data_root.display())" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 1092;
      end_line = 1095; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"This tool is part of {} plugin{plural}.\", \
      plugin_names.len() )" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 1097;
      end_line = 1097; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\", and {} more.\", plugin_names.len() - shown)" };
    { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 54;
      end_line = 54; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"{index:03}{}\", \"界\".repeat(61))" };
    { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 75;
      end_line = 75; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"This tool is part of plugins `{}`\", names[0])" };
    { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 76;
      end_line = 76; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\", and {} more.\", names.len() - shown)" };
    { source = "codex-mcp/src/runtime.rs"; line = 1481;
      end_line = 1484; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"MCP server `{server_name}` references unknown \
      environment id `{}`\", config.environment_id )" };
    { source = "codex-mcp/src/tools.rs"; line = 190;
      end_line = 195; argument_count = 3;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}\\0{}\\0{}\", namespace_server_identity, \
      tool.callable_namespace, \
      tool.connector_id.as_deref().unwrap_or_default() )" };
    { source = "codex-mcp/src/tools.rs"; line = 196;
      end_line = 199; argument_count = 3;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}\\0{}\\0{}\", raw_namespace_identity, \
      tool.callable_name, tool.tool.name )" };
    { source = "codex-mcp/src/tools.rs"; line = 208;
      end_line = 212; argument_count = 2;
      argument_kind = "positional"; context = "match-arm";
      reference = false;
      text = "format!( \"{}{MCP_TOOL_NAME_DELIMITER}{}\", \
      &sha1_hex(environment)[..CALLABLE_NAME_HASH_LEN], \
      tool.callable_namespace, )" };
    { source = "codex-mcp/src/tools.rs"; line = 324;
      end_line = 324; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"_{}\", &hash[..CALLABLE_NAME_HASH_LEN])" };
    { source = "codex-mcp/src/tools.rs"; line = 328;
      end_line = 328; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"{value}{}\", callable_name_hash_suffix(raw_identity))" };
    { source = "codex-mcp/src/tools.rs"; line = 333;
      end_line = 338; argument_count = 3;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"{}{}{}\", namespace, \
      callable_name_hash_suffix(raw_identity), MCP_TOOL_NAME_DELIMITER \
      )" };
    { source = "codex-mcp/src/tools.rs"; line = 360;
      end_line = 360; argument_count = 2;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}{}\", truncate_name(tool_name, prefix_len), suffix)" };
    { source = "codex-mcp/src/trusted_access.rs"; line = 252;
      end_line = 255; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!( \"{}/accounts/verified_access\", \
      self.chatgpt_base_url.trim_end_matches('/') )" };
  ]
