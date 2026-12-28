(* Completeness deepening round 85 (2026-12-26, tools
   line): body-level production-file [vec!] macro
   invocations -- the first [vec!] partition, 23
   occurrences in this module (codex-mcp share; see
   codex_body_production_vec_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  Each occurrence is a record
   of source, line, end_line, element_count, form
   ([empty] / [list] / [repeat]), context, reference
   and invocation text verbatim with whitespace
   outside string literals collapsed (comments dropped
   where collapsing would let them swallow code), in
   source order.  Elements evaluate left to right
   exactly as written and the vector holds exactly
   those values in that order: a fallible element
   propagates before any later element runs, the
   repeat form clones its value the written number
   of times, and the empty form is an empty vector,
   never a defaulted command, scope, approval key or
   patch hunk.  ococ overlap: OCaml list literals
   have no Rust [vec!] repeat / move semantics to
   reuse; registered only, no replacement.  *)

open Codex_body_production_vec_semantics

let bodied_occurrences = 23

let all_occurrences : production_vec list =
  [
    { source = "codex-mcp/src/auth_elicitation.rs"; line = 189;
      end_line = 195;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![serde_json::json!({ \"type\": \"text\", \"text\
      \": format!( \"Authentication for {} was requested a\
      nd accepted. Retry this tool call now.\", auth_failu\
      re.connector_name ), })]" };
    { source = "codex-mcp/src/auth_elicitation.rs"; line = 246;
      end_line = 249;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![serde_json::json!({ \"type\": \"text\", \"text\
      \": \"Connector reauthentication required\", })]" };
    { source = "codex-mcp/src/parent_socket.rs"; line = 46;
      end_line = 46;
      element_count = 1;
      form = "list";
      context = "match-arm";
      reference = false;
      text = "vec![single]" };
    { source = "codex-mcp/src/resource_origin.rs"; line = 344;
      end_line = 348;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ json!({\"type\":\"resource_link\",\"uri\":\"pa\
      ckage://one\",\"origin_call_id\":\"spoof\"}), json!(\
      {\"type\":\"resource_link\",\"uri\":\"plugin://manif\
      est\",\"origin_call_id\":\"spoof\"}), json!({\"type\
      \":\"resource_link\",\"uri\":\"SKILL://example\"}), \
      ]" };
    { source = "codex-mcp/src/resource_origin.rs"; line = 352;
      end_line = 356;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ json!({\"type\":\"resource_link\",\"uri\":\"pa\
      ckage://one\",\"origin_call_id\":\"first\"}), json!(\
      {\"type\":\"resource_link\",\"uri\":\"plugin://manif\
      est\"}), json!({\"type\":\"resource_link\",\"uri\":\
      \"SKILL://example\"}), ]" };
    { source = "codex-mcp/src/rmcp_client.rs"; line = 1491;
      end_line = 1491;
      element_count = 2;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![(\"mode\", mode), (\"outcome\", outcome)]" };
    { source = "codex-mcp/src/runtime.rs"; line = 1723;
      end_line = 1726;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![rmcp::model::ResourceTemplate::new( \"test://{i\
      d}\", \"test-template\" )]" };
    { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 100;
      end_line = 100;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![schema]" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 836;
      end_line = 836;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![current_tool.clone()]" };
    { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 881;
      end_line = 881;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![info.clone()]" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 475;
      end_line = 475;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"explicit\".to_string()]" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 476;
      end_line = 476;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"configured\".to_string()]" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 477;
      end_line = 477;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"discovered\".to_string()]" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 483;
      end_line = 483;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"explicit\".to_string()]" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 493;
      end_line = 493;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"configured\".to_string()]" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 494;
      end_line = 494;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"discovered\".to_string()]" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 500;
      end_line = 500;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"configured\".to_string()]" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 511;
      end_line = 511;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"discovered\".to_string()]" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 517;
      end_line = 517;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"discovered\".to_string()]" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 528;
      end_line = 528;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"ignored\".into()]" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 559;
      end_line = 559;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"scope\".to_string()]" };
    { source = "codex-mcp/src/mcp/auth.rs"; line = 570;
      end_line = 570;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"scope\".to_string()]" };
    { source = "codex-mcp/src/mcp/mod.rs"; line = 381;
      end_line = 381;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![attribution.display_name().to_string()]" };
  ]
