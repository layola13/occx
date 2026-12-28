(* Completeness deepening round 85 (2026-12-26, tools
   line): body-level production-file [vec!] macro
   invocations -- the first [vec!] partition, 16
   occurrences in this module (rmcp-client share; see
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

let bodied_occurrences = 16

let all_occurrences : production_vec list =
  [
    { source = "rmcp-client/src/auth_status.rs"; line = 864;
      end_line = 864;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"read\", \"write\", \"offline_access\"]" };
    { source = "rmcp-client/src/auth_status.rs"; line = 865;
      end_line = 865;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"read\", \"offline_access\"]" };
    { source = "rmcp-client/src/ema_auth.rs"; line = 168;
      end_line = 171;
      element_count = 2;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ issuer_url.join(&format!(\"/.well-known/oauth-\
      authorization-server{suffix}\"))?, issuer_url.join(&\
      format!(\"/.well-known/openid-configuration{suffix}\
      \"))?, ]" };
    { source = "rmcp-client/src/ema_resource.rs"; line = 252;
      end_line = 252;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![server.clone()]" };
    { source = "rmcp-client/src/oauth.rs"; line = 1876;
      end_line = 1876;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![other_key]" };
    { source = "rmcp-client/src/oauth.rs"; line = 1899;
      end_line = 1899;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![local_key]" };
    { source = "rmcp-client/src/oauth.rs"; line = 2111;
      end_line = 2114;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ Scope::new(\"scope-a\".to_string()), Scope::ne\
      w(\"scope-b\".to_string()), ]" };
    { source = "rmcp-client/src/oauth_http_client.rs"; line = 103;
      end_line = 103;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![format!(\"/.well-known/openid-configuration{iss\
      uer_path}\")]" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1545;
      end_line = 1547;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ \"https://issuer.example.com/?key=private\".to\
      _string(), ]" };
    { source = "rmcp-client/src/protocol_mode.rs"; line = 41;
      end_line = 41;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ProtocolVersion::V_2026_07_28]" };
    { source = "rmcp-client/src/protocol_mode.rs"; line = 86;
      end_line = 86;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ProtocolVersion::V_2026_07_28]" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1335;
      end_line = 1337;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ContentBlock::text( \"MCP authentication requir\
      ed. Reconnect to continue using this server.\", )]" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1527;
      end_line = 1527;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ContentBlock::text(\"Authentication required\")\
      ]" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 2144;
      end_line = 2144;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ProtocolVersion::V_2026_07_28]" };
    { source = "rmcp-client/src/stdio_handshake.rs"; line = 35;
      end_line = 35;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ProtocolVersion::V_2026_07_28]" };
    { source = "rmcp-client/src/utils.rs"; line = 322;
      end_line = 322;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"REMOTE\".to_string()]" };
  ]
