(* Completeness deepening round 84 (2026-12-26, tools
   line): body-level test-file captured-identifier-
   only [format!] invocations -- the third and last
   [format!] partition after round 81's explicit-
   argument family and round 83's production-file
   captured family, 508 occurrences in all (see
   codex_body_test_captured_format_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the codex-mcp 29 share semantic 1:1, each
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

let bodied_occurrences = 29

let all_occurrences : test_captured_format list =
  [
    { source = "codex-mcp/src/auth_tests.rs"; line = 67;
      end_line = 67;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = true;
      text = "format!(\"header.{payload}.signature\")" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 74;
      end_line = 74;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"{label} catalog\")" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 99;
      end_line = 99;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"{label} server\")" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 125;
      end_line = 125;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"https://{label}.example\")" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 126;
      end_line = 126;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"{label}-environment\")" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 156;
      end_line = 156;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"{label}-environment\")" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 161;
      end_line = 161;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"{label}-environment\")" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 164;
      end_line = 166;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!( \"https://{label}.example\" )" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 171;
      end_line = 171;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"{label}-plugin\")" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 352;
      end_line = 352;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{error:#}\")" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 388;
      end_line = 388;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{error:#}\")" };
    { source = "codex-mcp/src/codex_apps/file_params_tests.rs"; line = 32;
      end_line = 32;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"Test tool: {name}\")" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 227;
      end_line = 227;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"Test tool: {tool_name}\")" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 687;
      end_line = 687;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{error:#}\")" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4458;
      end_line = 4458;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"{ready_error:#}\")" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5879;
      end_line = 5881;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!( \"GitHub MCP does not support OAuth. Log in by adding \
      a personal access token (https://github.com/settings/personal-\
      access-tokens) to your environment and config.toml:\\n[mcp_ser\
      vers.{server_name}]\\nbearer_token_env_var = CODEX_GITHUB_PERS\
      ONAL_ACCESS_TOKEN\" )" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5889;
      end_line = 5891;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!( \"The {server_name} MCP server is not logged in. Run \
      `codex mcp login {server_name}`.\" )" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5924;
      end_line = 5926;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!( \"The {server_name} MCP server is not logged in. Use \
      your client's MCP OAuth sign-in flow.\" )" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5963;
      end_line = 5965;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "macro-argument";
      reference = false;
      text = "format!( \"The {server_name} MCP server requires OAuth reauthe\
      ntication. {recovery_hint}\" )" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6055;
      end_line = 6055;
      placeholder_count = 2;
      capture_kind = "multiple";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"MCP client for `{server_name}` failed to start: {err\
      :#}\")" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7032;
      end_line = 7032;
      placeholder_count = 1;
      capture_kind = "single";
      context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{config:?}\")" };
    { source = "codex-mcp/src/connection_pool_tests.rs"; line = 274;
      end_line = 274;
      placeholder_count = 1;
      capture_kind = "single";
      context = "call-argument";
      reference = false;
      text = "format!(\"{response}\\n\")" };
    { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 82;
      end_line = 82;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!(\"https://resource.example/{name}\")" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 89;
      end_line = 89;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"tools/list exceeded the pagination limit of {MAX_MCP\
      _CATALOG_PAGES} pages\")" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 106;
      end_line = 106;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"tools/list exceeded the catalog limit of {MAX_MCP_CA\
      TALOG_ITEMS} items\")" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 128;
      end_line = 128;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!(\"tools/list exceeded the catalog limit of {MAX_MCP_CA\
      TALOG_ITEMS} items\")" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 156;
      end_line = 158;
      placeholder_count = 1;
      capture_kind = "single";
      context = "macro-argument";
      reference = false;
      text = "format!( \"resources/list returned a pagination cursor exceedi\
      ng {MAX_MCP_PAGINATION_CURSOR_BYTES} bytes\" )" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 806;
      end_line = 808;
      placeholder_count = 1;
      capture_kind = "single";
      context = "field";
      reference = false;
      text = "format!( \"cwd `../outside` must remain within plugin root `{p\
      lugin_root_uri}`\" )" };
    { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 51;
      end_line = 51;
      placeholder_count = 1;
      capture_kind = "single";
      context = "array-element";
      reference = false;
      text = "format!(\"{exact_name}a\")" };
  ]
