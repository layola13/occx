(* Completeness deepening round 43 (2026-12-25, tools
   line): body-level remaining type-ascribed let
   bindings [let <pattern>: <type> =
   <initializer>;] (457 occurrences over 17 of
   the 18 owning crates; see
   codex_body_let_typed_semantics for the census
   definition, the 64,250 primary-lens total and
   the shared semantic core).  This module bodies
   the remaining crates share: 138 occurrences
   (test-file 29; apply-patch 8, code-mode 2, code-mode-host 4, code-mode-protocol 5, code-mode-runtime 18, exec-server-protocol 19, execpolicy 7, ext/goal 3, file-search 4, file-watcher 4, git-utils 25, shell-command 30, tools 9) semantic 1:1,
   each occurrence a record of source, line,
   end_line, pattern_kind ([ident]/[ident-mut]/
   [tuple]/[slice]), type_kind (ascription-head
   category), context (what immediately precedes
   the binding), terminator ([semicolon]/
   [try-semicolon]) and binding text verbatim
   with whitespace outside string literals
   collapsed (comments dropped where collapsing
   would let them swallow code), in source
   order.  ococ overlap: OCaml spells this
   [let (x : t) = ..] with the annotation inside
   the pattern parentheses; registered only, no
   replacement. *)

open Codex_body_let_typed_semantics

let bodied_occurrences = 138

let all_occurrences : let_typed list = [

  { source = "apply-patch/src/file_update.rs"; line = 65; end_line = 65;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let mut replacements: Vec<Replacement> = Vec::new();" };

  { source = "apply-patch/src/file_update.rs"; line = 66; end_line = 66;
    pattern_kind = "ident-mut"; type_kind = "scalar-string-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut line_index: usize = 0;" };

  { source = "apply-patch/src/file_update.rs"; line = 102; end_line = 102;
    pattern_kind = "ident-mut"; type_kind = "reference";
    context = "file-head"; terminator = "semicolon";
    text = "let mut pattern: &[String] = &chunk.old_lines;" };

  { source = "apply-patch/src/file_update.rs"; line = 106; end_line = 106;
    pattern_kind = "ident-mut"; type_kind = "reference";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut new_slice: &[String] = &chunk.new_lines;" };

  { source = "apply-patch/src/lib.rs"; line = 451; end_line = 451;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut added: Vec<PathBuf> = Vec::new();" };

  { source = "apply-patch/src/lib.rs"; line = 452; end_line = 452;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut modified: Vec<PathBuf> = Vec::new();" };

  { source = "apply-patch/src/lib.rs"; line = 453; end_line = 453;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut deleted: Vec<PathBuf> = Vec::new();" };

  { source = "apply-patch/src/parser.rs"; line = 190; end_line = 190;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let lines: Vec<&str> = patch.trim().lines().collect();" };

  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 214; end_line = 214;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut response: Response = backends[index].clone().call(\
      request).await.unwrap();" };

  { source = "code-mode-host/tests/grpc_timing.rs"; line = 189; end_line = 194;
    pattern_kind = "ident"; type_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let providers: [Arc<dyn CodeModeSessionProvider>; 2] = [ A\
      rc::new(ProcessOwnedGrpcCodeModeSessionProvider::with_host\
      _program( codex_utils_cargo_bin::cargo_bin(\"codex-code-mo\
      de-host\")?, )), Arc::new(GrpcCodeModeSessionProvider::new\
      (host.endpoint)), ];" };

  { source = "code-mode-host/tests/stdio.rs"; line = 309; end_line = 312;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "block-head"; terminator = "semicolon";
    text = "let provider: Arc<dyn CodeModeSessionProvider> = Arc::new(\
      ProcessOwnedGrpcCodeModeSessionProvider::with_host_program\
      ( codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\
      \").expect(\"host binary\"), ));" };

  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 49; end_line = 54;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let packet: Packet<serde_json::Value> = serde_json::from_s\
      lice( &output .next() .await .context(\"plugin child close\
      d stdout\")??, )?;" };

  { source = "code-mode-protocol/src/description.rs"; line = 242; end_line = 246;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let value: serde_json::Value = serde_json::from_str(direct\
      ive).map_err(|err| { format!( \"exec pragma must be valid \
      JSON with supported fields `yield_time_ms` and `max_output\
      _tokens`: {err}\" ) })?;" };

  { source = "code-mode-protocol/src/description.rs"; line = 262; end_line = 266;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let pragma: CodeModeExecPragma = serde_json::from_value(va\
      lue).map_err(|err| { format!( \"exec pragma fields `yield_\
      time_ms` and `max_output_tokens` must be non-negative safe\
       integers: {err}\" ) })?;" };

  { source = "code-mode-protocol/src/description.rs"; line = 412; end_line = 412;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "block-head"; terminator = "semicolon";
    text = "let mut current_namespace: Option<&str> = None;" };

  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 504; end_line = 507;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut sorted_properties: BTreeMap<_, _> = properties .it\
      er() .map(|(name, value)| (name.as_str(), value)) .collect\
      ();" };

  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 661; end_line = 671;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let parts: Vec<_> = parts .into_iter() .map(|part| { let s\
      ource = part.to_string(); if source.contains(\" | \") { fo\
      rmat!(\"({source})\") } else { source } }) .collect();" };

  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 124; end_line = 126;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let task_failure_handler: TaskFailureHandler = Arc::new(mo\
      ve |reason| { let _ = failure_tx.send(reason); });" };

  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 137; end_line = 137;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut yield_timer: Option<std::pin::Pin<Box<tokio::time:\
      :Sleep>>> = None;" };

  { source = "code-mode-runtime/src/output/output_render.rs"; line = 38; end_line = 38;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut boundaries: Vec<_> = gaps.iter().map(|gap| gap.bou\
      ndary).collect();" };

  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 36; end_line = 47;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let mut images: Vec<_> = [ None, Some(ImageDetail::Auto), \
      Some(ImageDetail::Low), Some(ImageDetail::High), Some(Imag\
      eDetail::Original), ] .map(|detail| Item::InputImage { ima\
      ge_url: \"img:one\".to_owned(), detail, }) .into();" };

  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 117; end_line = 122;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let items: Vec<_> = (0..128) .map(|n| Item::InputImage { i\
      mage_url: format!(\"img:{n}\"), detail: None, }) .collect(\
      );" };

  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 227; end_line = 231;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let positions: Vec<_> = collected .gaps .iter() .map(|gap|\
       (gap.boundary.item_index, gap.boundary.text_offset)) .col\
      lect();" };

  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 68; end_line = 72;
    pattern_kind = "ident"; type_kind = "scalar-string-path";
    context = "block-head"; terminator = "semicolon";
    text = "let binding: String = preload .tool .chars() .take(MAX_PRE\
      LOAD_BINDING_CHARS) .collect();" };

  { source = "code-mode-runtime/src/runtime/mcp_result.rs"; line = 75; end_line = 75;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let mut result: Object<'_> = serde_json::from_str(serializ\
      ed).ok()?;" };

  { source = "code-mode-runtime/src/runtime/mcp_result.rs"; line = 83; end_line = 83;
    pattern_kind = "slice"; type_kind = "array";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let [block]: [Object; 1] = serde_json::from_str(result.fie\
      ld(\"content\")?.get()).ok()?;" };

  { source = "code-mode-runtime/src/runtime/mcp_result.rs"; line = 87; end_line = 87;
    pattern_kind = "ident"; type_kind = "scalar-string-path";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let text: String = serde_json::from_str(block.field(\"text\
      \")?.get()).ok()?;" };

  { source = "code-mode-runtime/src/runtime/mcp_result.rs"; line = 88; end_line = 88;
    pattern_kind = "ident"; type_kind = "reference";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let fallback: &RawValue = serde_json::from_str(&text).ok()\
      ?;" };

  { source = "code-mode-runtime/src/service.rs"; line = 115; end_line = 131;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools: Vec<EnabledToolMetadata> = request .enabled_too\
      ls .into_iter() .map(|tool| EnabledToolMetadata { global_n\
      ame: normalize_code_mode_identifier(&tool.name), namespace\
      _instructions: tool .tool_name .namespace .as_ref() .and_t\
      hen(|name| instructions.get(name)) .cloned(), tool_name: t\
      ool.tool_name, description: tool.description, signature: t\
      ool.signature, kind: tool.kind, }) .collect();" };

  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 265; end_line = 271;
    pattern_kind = "ident"; type_kind = "scalar-string-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let total_text_bytes: usize = content_items .iter() .map(|\
      item| match item { FunctionCallOutputContentItem::InputTex\
      t { text } => text.len(), _ => 0, }) .sum();" };

  { source = "code-mode-runtime/src/service_tests.rs"; line = 66; end_line = 66;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let service: Arc<dyn CodeModeSession> = Arc::new(InProcess\
      CodeModeSession::new());" };

  { source = "code-mode-runtime/src/ui/engine.rs"; line = 220; end_line = 225;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completed: Vec<_> = self .pending_promises .extract_if\
      (|_, promise| { v8::Local::new(&tc, &*promise).state() != \
      v8::PromiseState::Pending }) .collect();" };

  { source = "code-mode-runtime/src/ui/workers.rs"; line = 87; end_line = 88;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let packet: Packet<HostMessage> = serde_json::from_slice(&\
      block_on(input.next()).ok_or(io::ErrorKind::UnexpectedEof)\
      ??)?;" };

  { source = "code-mode-runtime/src/ui/workers_tests.rs"; line = 54; end_line = 57;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let packets: Vec<_> = outgoing_rx .into_iter() .flat_map(|\
      output| output.packets) .collect();" };

  { source = "code-mode-runtime/tests/settled.rs"; line = 45; end_line = 53;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual: Vec<Value> = content_items .into_iter() .map(|\
      item| { let FunctionCallOutputContentItem::InputText { tex\
      t } = item else { panic!(\"unexpected output: {item:?}\");\
       }; serde_json::from_str(&text).expect(\"JSON output\") })\
       .collect();" };

  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 71; end_line = 74;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegates: Vec<Arc<dyn codex_code_mode_protocol::CodeM\
      odeSessionDelegate>> = vec![ Arc::new(NoopCodeModeSessionD\
      elegate), Arc::new(NoopCodeModeSessionDelegate), ];" };

  { source = "code-mode/src/grpc_session/transport.rs"; line = 107; end_line = 109;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let origin: Uri = endpoint .parse() .map_err(|error| forma\
      t!(\"invalid gRPC code-mode host origin: {error}\"))?;" };

  { source = "exec-server-protocol/src/network_policy_tests.rs"; line = 33; end_line = 34;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decoded_request: NetworkPolicyRequestParams = serde_js\
      on::from_value(request_json.clone()).expect(\"deserialize \
      policy request\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 1383; end_line = 1383;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let legacy: super::EnvironmentCapabilities = serde_json::f\
      rom_value(serde_json::json!({}))?;" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 1515; end_line = 1516;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let round_trip: ExecParams = serde_json::from_value(serial\
      ized.clone()).expect(\"deserialize exec params\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 1528; end_line = 1529;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let legacy: ExecParams = serde_json::from_value(serialized\
      ).expect(\"deserialize legacy exec params\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 1558; end_line = 1558;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wire: WireExecParams = serde_json::from_value(json.clo\
      ne()).expect(\"wire exec\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 1566; end_line = 1566;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let legacy: WireExecParams = serde_json::from_value(json).\
      expect(\"legacy wire exec\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 1576; end_line = 1589;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let legacy: ExecParams = serde_json::from_value(serde_json\
      ::json!({ \"processId\": \"legacy-managed-network\", \"arg\
      v\": [\"true\"], \"cwd\": cwd, \"env\": {}, \"tty\": false\
      , \"arg0\": null, \"enforceManagedNetwork\": true, \"manag\
      edNetwork\": { \"loopbackPorts\": [43123], \"allowLocalBin\
      ding\": true, }, })) .expect(\"deserialize legacy managed \
      network context\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 1620; end_line = 1623;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let info: EnvironmentInfo = serde_json::from_value(serde_j\
      son::json!({ \"shell\": { \"name\": \"zsh\", \"path\": \"/\
      bin/zsh\" } })) .expect(\"legacy environment info should d\
      eserialize\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 1647; end_line = 1651;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let capabilities: EnvironmentCapabilities = serde_json::fr\
      om_value(serde_json::json!({ \"networkProxyLaunch\": true,\
       \"capabilityDiscoverySandbox\": true, })) .expect(\"legac\
      y environment capabilities should deserialize\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 1732; end_line = 1732;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decoded: EnvironmentCapabilities = serde_json::from_va\
      lue(input).unwrap();" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 1817; end_line = 1818;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let info: EnvironmentInfo = serde_json::from_value(expecte\
      d.clone()) .expect(\"environment info with executor metada\
      ta should deserialize\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 2073; end_line = 2073;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wire: WireFsReadFileParams = serde_json::from_value(js\
      on).expect(\"wire read\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 2086; end_line = 2090;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let wire: WireFsOpenParams = serde_json::from_value(serde_\
      json::json!({ \"handleId\": \"legacy-handle\", \"path\": \
      \"file:///tmp/existing.txt\", })) .expect(\"legacy open sh\
      ould deserialize\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 2198; end_line = 2203;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let omitted: HttpRequestParams = serde_json::from_value(se\
      rde_json::json!({ \"method\": \"GET\", \"url\": \"https://\
      example.test\", \"requestId\": \"req-omitted-timeout\", })\
      ) .expect(\"omitted timeout should deserialize\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 2204; end_line = 2210;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let null_timeout: HttpRequestParams = serde_json::from_val\
      ue(serde_json::json!({ \"method\": \"GET\", \"url\": \"htt\
      ps://example.test\", \"requestId\": \"req-null-timeout\", \
      \"timeoutMs\": null, })) .expect(\"null timeout should des\
      erialize\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 2211; end_line = 2217;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let explicit_timeout: HttpRequestParams = serde_json::from\
      _value(serde_json::json!({ \"method\": \"GET\", \"url\": \
      \"https://example.test\", \"requestId\": \"req-explicit-ti\
      meout\", \"timeoutMs\": 1234, })) .expect(\"numeric timeou\
      t should deserialize\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 2238; end_line = 2243;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let notification: ExecExitedNotification = serde_json::fro\
      m_value(serde_json::json!({ \"processId\": \"proc-1\", \"s\
      eq\": 3, \"exitCode\": 1, })) .expect(\"legacy exited noti\
      fication should deserialize\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 2250; end_line = 2253;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let unknown: ExecResponse = serde_json::from_value(serde_j\
      son::json!({ \"processId\": \"legacy\", })) .expect(\"lega\
      cy response should deserialize\");" };

  { source = "exec-server-protocol/src/protocol.rs"; line = 2254; end_line = 2258;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let unsandboxed: ExecResponse = serde_json::from_value(ser\
      de_json::json!({ \"processId\": \"current\", \"sandboxType\
      \": \"none\", })) .expect(\"explicitly unsandboxed respons\
      e should deserialize\");" };

  { source = "execpolicy/src/parser.rs"; line = 174; end_line = 178;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "try-semicolon";
    text = "let tokens: Vec<PatternToken> = pattern .items .into_iter(\
      ) .map(parse_pattern_token) .collect::<Result<_>>()?;" };

  { source = "execpolicy/src/parser.rs"; line = 190; end_line = 204;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "try-semicolon";
    text = "let tokens: Vec<String> = list .content() .iter() .map(|va\
      lue| { value .unpack_str() .ok_or_else(|| { Error::Invalid\
      Pattern(format!( \"pattern alternative must be a string (g\
      ot {})\", value.get_type() )) }) .map(str::to_string) }) .\
      collect::<Result<_>>()?;" };

  { source = "execpolicy/src/parser.rs"; line = 297; end_line = 311;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "try-semicolon";
    text = "let tokens: Vec<String> = list .content() .iter() .map(|va\
      lue| { value .unpack_str() .ok_or_else(|| { Error::Invalid\
      Example(format!( \"example tokens must be strings (got {})\
      \", value.get_type() )) }) .map(str::to_string) }) .collec\
      t::<Result<_>>()?;" };

  { source = "execpolicy/src/parser.rs"; line = 358; end_line = 359;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let matches: Vec<Vec<String>> = r#match.map(parse_examples\
      ).transpose()?.unwrap_or_default();" };

  { source = "execpolicy/src/parser.rs"; line = 360; end_line = 363;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let not_matches: Vec<Vec<String>> = not_match .map(parse_e\
      xamples) .transpose()? .unwrap_or_default();" };

  { source = "execpolicy/src/parser.rs"; line = 375; end_line = 375;
    pattern_kind = "ident"; type_kind = "smart-pointer";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rest: Arc<[PatternToken]> = remaining_tokens.to_vec().\
      into();" };

  { source = "execpolicy/src/parser.rs"; line = 377; end_line = 391;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rules: Vec<RuleRef> = first_token .alternatives() .ite\
      r() .map(|head| { Arc::new(PrefixRule { pattern: PrefixPat\
      tern { canonical_matching: canonical_matching.unwrap_or(fa\
      lse), first: Arc::from(head.as_str()), rest: rest.clone(),\
       }, decision, justification: justification.clone(), }) as \
      RuleRef }) .collect();" };

  { source = "ext/goal/src/tool.rs"; line = 218; end_line = 218;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let mut request: CreateGoalRequest = parse_arguments(invoc\
      ation.function_arguments()?)?;" };

  { source = "ext/goal/src/tool.rs"; line = 275; end_line = 275;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let args: UpdateGoalArgs = parse_arguments(invocation.func\
      tion_arguments()?)?;" };

  { source = "ext/goal/tests/steering.rs"; line = 31; end_line = 34;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected: ResponseItem = ContextualUserFragment::into(\
      InternalModelContextFragment::new( InternalContextSource::\
      from_static(\"goal\"), original, ));" };

  { source = "file-search/src/lib.rs"; line = 403; end_line = 403;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "block-head"; terminator = "semicolon";
    text = "let mut best_match: Option<(usize, &Path)> = None;" };

  { source = "file-search/src/lib.rs"; line = 453; end_line = 461;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let seen_paths: Vec<_> = roots .iter() .map(|root| { root.\
      ancestors() .skip(1) .any(|parent| walk_roots.contains(par\
      ent)) .then(|| Mutex::new(HashSet::new())) }) .collect();" };

  { source = "file-search/src/lib_tests.rs"; line = 24; end_line = 24;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let haystack: Utf32Str<'_> = Utf32Str::new(line, &mut utf3\
      2buf);" };

  { source = "file-search/src/lib_tests.rs"; line = 148; end_line = 152;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut paths: Vec<_> = result .matches .into_iter() .map(\
      |m| (m.root, m.path)) .collect();" };

  { source = "file-watcher/src/lib.rs"; line = 484; end_line = 484;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut inner_guard: Option<std::sync::MutexGuard<'_, File\
      WatcherInner>> = None;" };

  { source = "file-watcher/src/lib.rs"; line = 551; end_line = 551;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut inner_guard: Option<std::sync::MutexGuard<'_, File\
      WatcherInner>> = None;" };

  { source = "file-watcher/src/lib.rs"; line = 598; end_line = 598;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut inner_guard: Option<std::sync::MutexGuard<'_, File\
      WatcherInner>> = None;" };

  { source = "file-watcher/src/lib.rs"; line = 797; end_line = 797;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut inner_guard: Option<std::sync::MutexGuard<'_, File\
      WatcherInner>> = None;" };

  { source = "git-utils/src/apply.rs"; line = 56; end_line = 56;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut args: Vec<String> = vec![\"apply\".into(), \"--3wa\
      y\".into()];" };

  { source = "git-utils/src/apply.rs"; line = 62; end_line = 62;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut cfg_parts: Vec<String> = Vec::new();" };

  { source = "git-utils/src/apply.rs"; line = 180; end_line = 180;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let mut parts: Vec<String> = Vec::new();" };

  { source = "git-utils/src/apply.rs"; line = 324; end_line = 324;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut existing: Vec<String> = Vec::new();" };

  { source = "git-utils/src/apply.rs"; line = 365; end_line = 365;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut last_seen_path: Option<String> = None;" };

  { source = "git-utils/src/branch.rs"; line = 109; end_line = 109;
    pattern_kind = "ident"; type_kind = "scalar-string-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _left: i64 = parts.next().unwrap_or(\"0\").parse().unw\
      rap_or(0);" };

  { source = "git-utils/src/branch.rs"; line = 110; end_line = 110;
    pattern_kind = "ident"; type_kind = "scalar-string-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let right: i64 = parts.next().unwrap_or(\"0\").parse().unw\
      rap_or(0);" };

  { source = "git-utils/src/diff_tests.rs"; line = 80; end_line = 85;
    pattern_kind = "ident"; type_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let files: [(&str, &[u8]); 4] = [ (\"tracked.txt\", b\"aft\
      er\\n\"), (\"-new.txt\", b\"leading dash\\n\"), (\"a space\
      .txt\", b\"space in filename\\n\"), (\"z.bin\", b\"\\x00\\\
      x01\\xffbinary\\x00\\xfe\"), ];" };

  { source = "git-utils/src/diff_tests.rs"; line = 157; end_line = 168;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut gates: Vec<_> = paths .iter() .map(|path| { std::f\
      s::OpenOptions::new() .read(true) .write(true) .open(path)\
       .expect(\"open FIFO\") }) .collect();" };

  { source = "git-utils/src/diff_tests.rs"; line = 271; end_line = 279;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let collections: Vec<_> = (0..counts.len()) .map(|batch| {\
       let git = fixture.directory.path().join(\"git\"); let cwd\
       = fixture.directory.path().join(format!(\"batch-{batch}\"\
      )); tokio::spawn( async move { diff_against_sha(&git, &cwd\
      , &GitSha::new(\"HEAD\")).await }, ) }) .collect();" };

  { source = "git-utils/src/info.rs"; line = 291; end_line = 291;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut args: Vec<String> = vec![\"log\".to_string()];" };

  { source = "git-utils/src/info.rs"; line = 297; end_line = 297;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let arg_refs: Vec<&str> = args.iter().map(String::as_str).\
      collect();" };

  { source = "git-utils/src/info.rs"; line = 306; end_line = 306;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut entries: Vec<CommitLogEntry> = Vec::new();" };

  { source = "git-utils/src/info.rs"; line = 417; end_line = 421;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut remotes: Vec<String> = String::from_utf8(output.st\
      dout) .ok()? .lines() .map(str::to_string) .collect();" };

  { source = "git-utils/src/info.rs"; line = 531; end_line = 531;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut ancestry: Vec<String> = Vec::new();" };

  { source = "git-utils/src/info.rs"; line = 532; end_line = 532;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut seen: HashSet<String> = HashSet::new();" };

  { source = "git-utils/src/info.rs"; line = 591; end_line = 591;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "block-head"; terminator = "semicolon";
    text = "let mut found_remote_sha: Option<GitSha> = None;" };

  { source = "git-utils/src/info.rs"; line = 592; end_line = 592;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut found_remote_ref: Option<String> = None;" };

  { source = "git-utils/src/info.rs"; line = 666; end_line = 666;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "block-head"; terminator = "semicolon";
    text = "let mut closest_sha: Option<(GitSha, usize)> = None;" };

  { source = "git-utils/src/info.rs"; line = 717; end_line = 722;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let untracked: Vec<String> = String::from_utf8(untracked_o\
      utput.stdout) .ok()? .lines() .map(str::to_string) .filter\
      (|s| !s.is_empty()) .collect();" };

  { source = "git-utils/src/info.rs"; line = 729; end_line = 739;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let args_vec: Vec<&str> = vec![ \"diff\", \"--no-textconv\
      \", \"--no-ext-diff\", \"--binary\", \"--no-index\", \"--\
      \", null_device, &file_owned, ];" };

  { source = "git-utils/src/info/remotes.rs"; line = 128; end_line = 128;
    pattern_kind = "tuple"; type_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (known, ambiguous): (Vec<_>, Vec<_>) = pending.into_it\
      er().partition(|(_, empty)| !empty);" };

  { source = "git-utils/src/operations.rs"; line = 26; end_line = 26;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let overrides: Vec<_> = overrides.into_iter().collect();" };

  { source = "git-utils/src/status.rs"; line = 119; end_line = 129;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut args: Vec<OsString> = [ \"status\", \"--porcelain=\
      v2\", \"--branch\", \"--no-ahead-behind\", \"--ignore-subm\
      odules=dirty\", \"--\", ] .into_iter() .map(OsString::from\
      ) .collect();" };

  { source = "git-utils/src/worktree.rs"; line = 109; end_line = 113;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut registered: Vec<_> = fs::read_dir(&worktrees) .ok(\
      )? .filter_map(Result::ok) .filter(|entry| entry.file_type\
      ().is_ok_and(|file_type| file_type.is_dir())) .collect();" };

  { source = "shell-command/src/bash.rs"; line = 18; end_line = 18;
    pattern_kind = "ident"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let old_tree: Option<&Tree> = None;" };

  { source = "shell-command/src/bash.rs"; line = 332; end_line = 337;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected: Vec<Vec<String>> = vec![ vec![\"ls\".to_stri\
      ng()], vec![\"pwd\".to_string()], vec![\"echo\".to_string(\
      ), \"hi there\".to_string()], vec![\"wc\".to_string(), \"-\
      l\".to_string()], ];" };

  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 313; end_line = 313;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let chars: Vec<char> = command_text.trim().chars().collect\
      ();" };

  { source = "shell-command/src/command_safety/powershell_tree_sitter_tests.rs"; line = 17; end_line = 19;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let cases: Vec<FixtureCase> = serde_json::from_str(include\
      _str!(\"fixtures/powershell_lowering.json\")) .expect(\"va\
      lid PowerShell lowering fixture\");" };

  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 105; end_line = 108;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let tokens_lc: Vec<String> = words .iter() .map(|t| t.trim\
      _matches('\\'').trim_matches('\"').to_ascii_lowercase()) .\
      collect();" };

  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 180; end_line = 180;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let remaining: Vec<String> = iter.cloned().collect();" };

  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 191; end_line = 194;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tokens: Vec<String> = cmd_tokens .into_iter() .flat_ma\
      p(|t| split_embedded_cmd_operators(&t)) .collect();" };

  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 301; end_line = 301;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut segments: Vec<Vec<String>> = vec![Vec::new()];" };

  { source = "shell-command/src/parse_command.rs"; line = 57; end_line = 57;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut deduped: Vec<ParsedCommand> = Vec::with_capacity(p\
      arsed.len());" };

  { source = "shell-command/src/parse_command.rs"; line = 889; end_line = 889;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let empty: Vec<String> = Vec::new();" };

  { source = "shell-command/src/parse_command.rs"; line = 1486; end_line = 1486;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut commands: Vec<ParsedCommand> = Vec::new();" };

  { source = "shell-command/src/parse_command.rs"; line = 1487; end_line = 1487;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cwd: Option<String> = None;" };

  { source = "shell-command/src/parse_command.rs"; line = 1594; end_line = 1594;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parts: Vec<&str> = core.split(',').collect();" };

  { source = "shell-command/src/parse_command.rs"; line = 1639; end_line = 1643;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let non_flags: Vec<String> = candidates .into_iter() .filt\
      er(|arg| !arg.starts_with('-')) .cloned() .collect();" };

  { source = "shell-command/src/parse_command.rs"; line = 1680; end_line = 1680;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let mut out: Vec<Vec<String>> = Vec::new();" };

  { source = "shell-command/src/parse_command.rs"; line = 1681; end_line = 1681;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cur: Vec<String> = Vec::new();" };

  { source = "shell-command/src/parse_command.rs"; line = 1725; end_line = 1725;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let mut out: Vec<&'a String> = Vec::new();" };

  { source = "shell-command/src/parse_command.rs"; line = 1808; end_line = 1808;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut pattern: Option<String> = None;" };

  { source = "shell-command/src/parse_command.rs"; line = 1874; end_line = 1877;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let non_flags: Vec<&String> = candidates .into_iter() .fil\
      ter(|arg| !arg.starts_with('-')) .collect();" };

  { source = "shell-command/src/parse_command.rs"; line = 1919; end_line = 1919;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut target: Option<String> = None;" };

  { source = "shell-command/src/parse_command.rs"; line = 1988; end_line = 1988;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut path: Option<String> = None;" };

  { source = "shell-command/src/parse_command.rs"; line = 1996; end_line = 1996;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut query: Option<String> = None;" };

  { source = "shell-command/src/parse_command.rs"; line = 2036; end_line = 2036;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut commands: Vec<ParsedCommand> = Vec::new();" };

  { source = "shell-command/src/parse_command.rs"; line = 2037; end_line = 2037;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cwd: Option<String> = None;" };

  { source = "shell-command/src/parse_command.rs"; line = 2392; end_line = 2395;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let non_flags: Vec<&String> = candidates .into_iter() .fil\
      ter(|p| !p.starts_with('-')) .collect();" };

  { source = "shell-command/src/parse_command.rs"; line = 2476; end_line = 2479;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let non_flags: Vec<&String> = candidates .into_iter() .fil\
      ter(|p| !p.starts_with('-')) .collect();" };

  { source = "shell-command/src/parse_command.rs"; line = 2607; end_line = 2607;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let mut candidates: Vec<&String> = Vec::new();" };

  { source = "shell-command/src/parse_command.rs"; line = 2660; end_line = 2660;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let mut candidates: Vec<&String> = Vec::new();" };

  { source = "shell-command/src/powershell.rs"; line = 27; end_line = 30;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut command: Vec<String> = command[..(command.len() - \
      1)] .iter() .map(std::string::ToString::to_string) .collec\
      t();" };

  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 198; end_line = 198;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut command_words: Vec<(std::ops::Range<usize>, Option\
      <Vec<u8>>)> = Vec::new();" };

  { source = "tools/benches/tool_catalog.rs"; line = 34; end_line = 34;
    pattern_kind = "ident-mut"; type_kind = "json-value";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut fixture: Value = serde_json::from_slice(&fixture).\
      expect(\"decode connector fixture\");" };

  { source = "tools/src/catalog_tool_message_tests.rs"; line = 40; end_line = 40;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_parameters: JsonSchema = serde_json::from_val\
      ue(catalog).unwrap();" };

  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 63; end_line = 63;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let configured: ToolMessages = serde_json::from_value(mess\
      ages).unwrap();" };

  { source = "tools/src/json_schema.rs"; line = 59; end_line = 60;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let parameters: JsonValue = serde_json::from_str(parameter\
      s).map_err(|_| \"schema is not valid JSON\")?;" };

  { source = "tools/src/output_schema_tests.rs"; line = 11; end_line = 14;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let raw: serde_json::Map<String, Value> = serde_json::from\
      _str( r#\"{\"properties\":{\"z\":{\"enum\":[90071992547409\
      93,1.0]},\"a\":{\"type\":\"string\"}},\"required\":[\"z\",\
      \"a\"]}\"#, ) .unwrap();" };

  { source = "tools/src/responses_api_tests.rs"; line = 30; end_line = 31;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut tool: FreeformTool = serde_json::from_value(expect\
      ed_wire_shape.clone()) .expect(\"deserialize legacy freefo\
      rm tool\");" };

  { source = "tools/src/responses_api_tests.rs"; line = 160; end_line = 162;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let properties: serde_json::Map<String, serde_json::Value>\
       = (0..1_024) .map(|index| (format!(\"property_{index}\"),\
       json!({\"type\": \"string\"}))) .collect();" };

  { source = "tools/src/responses_api_tests.rs"; line = 189; end_line = 191;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let properties: serde_json::Map<String, serde_json::Value>\
       = (0..1_024) .map(|index| (format!(\"property_{index}\"),\
       json!({\"type\": \"string\"}))) .collect();" };

  { source = "tools/tests/json_schema_policy_fixtures.rs"; line = 123; end_line = 123;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let fixture: FixtureFile = load_fixture(OVERSIZED_NOTION_C\
      REATE_PAGE_SCHEMA_PATH);" };
]
