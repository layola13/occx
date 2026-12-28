(* Completeness deepening round 44 (2026-12-25, tools
   line): body-level remaining discard-pattern let
   bindings [let _ = <initializer>;] / [let _<name> =
   <initializer>;] (453 occurrences over 15 of
   the 18 owning crates; see
   codex_body_let_discard_semantics for the census
   definition, the 64,250 primary-lens total and
   the shared semantic core).  This module bodies
   the codex-mcp share: 38 occurrences (test-file 10)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([underscore] /
   [underscore-ident]), init_kind (initializer head
   form), context (what immediately precedes the
   binding), terminator ([semicolon] /
   [try-semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap:
   OCaml spells these [let _ = ..] / [ignore (..)]
   and [let _name = ..] but has no deterministic
   drop for the held form; registered only, no
   replacement. *)

open Codex_body_let_discard_semantics

let bodied_occurrences = 38

let all_occurrences : let_discard list = [

  { source = "codex-mcp/src/binding.rs"; line = 564; end_line = 564;
    pattern_kind = "underscore-ident"; init_kind = "reference";
    context = "block-head"; terminator = "semicolon";
    text = "let _catalog_permit = &permit;" };

  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 216; end_line = 218;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _refresh = tokio::time::timeout_at(deadline, self.ref\
      resh_slot.acquire()) .await .context(\"MCP tool catalog refres\
      h timed out\")??;" };

  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 269; end_line = 273;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _refresh = self .refresh_slot .acquire() .instrument(\
      tracing::info_span!(\"mcp.catalog.refresh_lock_wait\")) .await\
      ?;" };

  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 277; end_line = 281;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _calls = self .calls .acquire_many(CALL_PERMITS) .ins\
      trument(tracing::info_span!(\"mcp.catalog.active_calls_wait\")\
      ) .await?;" };

  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 290; end_line = 290;
    pattern_kind = "underscore-ident"; init_kind = "macro";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _publication = tracing::info_span!(\"mcp.catalog.publ\
      ish\").entered();" };

  { source = "codex-mcp/src/connection_manager.rs"; line = 1025; end_line = 1037;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = emit_update( submit_id.as_str(), tx_event, McpSta\
      rtupUpdateEvent { server: server_name.clone(), environment_id:\
       server_key .scoped_environment_id() .map(str::to_owned), stat\
      us, duration_ms: None, }, ) .await;" };

  { source = "codex-mcp/src/connection_manager.rs"; line = 1182; end_line = 1192;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = emit_update( submit_id.as_str(), tx_event, McpSta\
      rtupUpdateEvent { server: server_name.clone(), environment_id:\
       server_key.scoped_environment_id().map(str::to_owned), status\
      : McpStartupStatus::Starting, duration_ms: None, }, ) .await;" };

  { source = "codex-mcp/src/connection_manager.rs"; line = 1262; end_line = 1272;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = emit_update( submit_id.as_str(), tx_event, McpSta\
      rtupUpdateEvent { server: server_name.clone(), environment_id:\
       server_key.scoped_environment_id().map(str::to_owned), status\
      , duration_ms, }, ) .await;" };

  { source = "codex-mcp/src/connection_manager.rs"; line = 1317; end_line = 1327;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = emit_update( startup_submit_id.as_str(), tx_event\
      , McpStartupUpdateEvent { server: server.name().to_owned(), en\
      vironment_id: server.scoped_environment_id().map(str::to_owned\
      ), status: McpStartupStatus::Starting, duration_ms: None, }, )\
       .await;" };

  { source = "codex-mcp/src/connection_manager.rs"; line = 1350; end_line = 1360;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = emit_update( startup_submit_id.as_str(), &tx_even\
      t, McpStartupUpdateEvent { server: key.name().to_owned(), envi\
      ronment_id: key.scoped_environment_id().map(str::to_owned), st\
      atus: McpStartupStatus::Ready, duration_ms: None, }, ) .await;" };

  { source = "codex-mcp/src/connection_manager.rs"; line = 1377; end_line = 1382;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _ = tx_event .send(Event { id: startup_submit_id, msg\
      : EventMsg::McpStartupComplete(summary), }) .await;" };

  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 497; end_line = 497;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _ = view.connection.client().await;" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 288; end_line = 293;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = cache_context.publish_runtime_if_newest_accepted(\
       cache_context.begin_fetch(ConnectorRuntimeFetchSource::HardRe\
      fresh), &create_test_server_info(\"Codex Apps\"), tools, None,\
       );" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4684; end_line = 4684;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = started_tx.send(());" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4733; end_line = 4733;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = started_tx.send(());" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4735; end_line = 4735;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = completed_tx.send(());" };

  { source = "codex-mcp/src/connection_pool.rs"; line = 524; end_line = 524;
    pattern_kind = "underscore"; init_kind = "field-access";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = release.await;" };

  { source = "codex-mcp/src/connection_pool.rs"; line = 536; end_line = 536;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.release();" };

  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 426; end_line = 426;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _open = peer.next(\"codex/connection/open\").await;" };

  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 846; end_line = 850;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _cancelled = tokio::time::timeout(Duration::from_secs\
      (1), server.cancelled_listings.acquire()) .await .expect(\"tim\
      ed-out listings must be cancelled\") .unwrap();" };

  { source = "codex-mcp/src/elicitation.rs"; line = 368; end_line = 372;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _active_elicitation = authority.lifecycle.as_ref().ma\
      p(|lifecycle| { let policy = ElicitationPolicy::for_interactio\
      n(&authority.config, &server_key, &request); lifecycle.start(p\
      olicy) });" };

  { source = "codex-mcp/src/elicitation.rs"; line = 422; end_line = 425;
    pattern_kind = "underscore-ident"; init_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _pending_request = ElicitationRequestGuard { router: \
      self.clone(), key: request_key, };" };

  { source = "codex-mcp/src/elicitation.rs"; line = 588; end_line = 590;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _active_elicitation = lifecycle .as_ref() .map(|lifec\
      ycle| lifecycle.start(ElicitationPolicy::BlockToolResults));" };

  { source = "codex-mcp/src/openai_docs_source_attribution_tests.rs"; line = 62; end_line = 64;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = http_client .http_request_stream(request(OPENAI_D\
      EVELOPER_DOCS_MCP_URL)) .await;" };

  { source = "codex-mcp/src/openai_docs_source_attribution_tests.rs"; line = 65; end_line = 69;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = http_client .http_request(request( \"https://deve\
      lopers.openai.com/.well-known/oauth-protected-resource/mcp\", \
      )) .await;" };

  { source = "codex-mcp/src/resource_client.rs"; line = 163; end_line = 167;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = tokio::time::timeout( Duration::from_secs(30), ha\
      ndle.cancel(Some(\"event subscription closed\".to_string())), \
      ) .await;" };

  { source = "codex-mcp/src/rmcp_client.rs"; line = 250; end_line = 264;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = context .tx_event .send(Event { id: context.submi\
      t_id, msg: EventMsg::McpStartupUpdate(McpStartupUpdateEvent { \
      server: context.server_key.name().to_owned(), environment_id: \
      context .server_key .scoped_environment_id() .map(str::to_owne\
      d), status: McpStartupStatus::Ready, duration_ms: Some(duratio\
      n_ms), }), }) .await;" };

  { source = "codex-mcp/src/rmcp_client.rs"; line = 677; end_line = 677;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = initial_measurement.set(measurement);" };

  { source = "codex-mcp/src/rmcp_client.rs"; line = 691; end_line = 691;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = initial_measurement.set(StartupMeasurement::new(s\
      tarted_at, &outcome));" };

  { source = "codex-mcp/src/rmcp_client.rs"; line = 794; end_line = 794;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = startup_reconnect.reconnect_in_background();" };

  { source = "codex-mcp/src/rmcp_client.rs"; line = 1497; end_line = 1497;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _ = metrics.counter(\"codex.mcp.protocol_discovery\",\
       1, &tags);" };

  { source = "codex-mcp/src/rmcp_client.rs"; line = 1498; end_line = 1502;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = metrics.record_duration( \"codex.mcp.protocol_dis\
      covery.duration_ms\", started_at.elapsed(), &tags, );" };

  { source = "codex-mcp/src/runtime.rs"; line = 602; end_line = 602;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = publish.send(true);" };

  { source = "codex-mcp/src/runtime.rs"; line = 823; end_line = 823;
    pattern_kind = "underscore"; init_kind = "field-access";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = client.client.await;" };

  { source = "codex-mcp/src/runtime.rs"; line = 951; end_line = 953;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _auth = auth_changes .as_ref() .map(tokio::sync::watc\
      h::Receiver::borrow);" };

  { source = "codex-mcp/src/runtime.rs"; line = 1512; end_line = 1512;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = metrics.record_duration(metric, duration, tags);" };

  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 113; end_line = 127;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _replacement = tokio::time::timeout( Duration::from_s\
      ecs(1), pool.connect( Arc::default(), key.clone(), Arc::defaul\
      t(), None, CancellationToken::new(), &*launch, ), ) .await .ex\
      pect(\"forced refresh must not wait for the old startup\") .re\
      sult .unwrap();" };

  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 143; end_line = 154;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _joined = pool .connect( Arc::default(), key, Arc::de\
      fault(), None, CancellationToken::new(), &*launch, ) .await .r\
      esult .unwrap();" };
]
