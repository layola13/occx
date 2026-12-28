(* Live execution backend本体 + cloud backend execution +
   generated-schema body + crate goldens + precision corners
   (round 13, T1 config line).  Closes the round-12 remaining
   long tail on the semantic side:

   - Live execution backend semantics behind the injection
     boundary: http-client/src/{header_map,request_draft,
     network_policy,chatgpt_hosts,chatgpt_cloudflare_cookies,
     chatgpt_routing_affinity,openai_headers,openai_endpoints,
     route_aware_client_pool,route_aware_client_pool/execution}
     .rs transcribed as executable state machines (header map,
     cookie jar, network-policy permits/revocation, request
     draft replay, route-aware pool cache + execution loop with
     redirect / Windows-407 / rustls-fallback retries), plus the
     socket/TLS/zstd/CFNetwork/WinHTTP本体 those decisions drive:
     Happy-Eyeballs connect scheduling, TLS record layer +
     ClientHello/ServerHello grammar + certificate decision
     chain, a real zstd frame codec (encode raw/RLE blocks,
     decode raw/RLE/Huffman/FSE compressed blocks, xxHash64
     content checksum), CFNetwork proxy-stream callback state
     machine and WinHTTP handle/option/callback lifecycle.
     Nothing here opens a socket, resolves DNS, calls CFNetwork
     or WinHTTP (hard instruction to 2026-12-24 07:36 CST: no
     network testing, no login/dialogue testing, transcription
     only, minimal build sanity); the platform call into these
     bodies is the provider/http track's, exactly as upstream
     splits reqwest/hyper/rustls from codex-http-client.
   - Cloud backend execution: the config-bundle fetch sequence
     composed over the pool/policy/cache semantics (permit per
     hop, bootstrap system-proxy fallback, cache publish only
     when current, refresh coalescing generations), wiring
     Codex_config_cloud_bundle_delivery / Codex_config_cloud_backend decisions
     into one executable order.
   - Generated schema体: a schemars-0.8.22-style generator
     engine over type descriptors (struct/enum representations:
     externally/adjacently/internally tagged, untagged,
     transparent, flatten, rename rules, deny_unknown_fields,
     defaults, definition registration/dedup/recursion, root
     assembly with $schema/title/definitions), so the schema
     body is generated, not only inventoried/validated.
   - PAC host-object本体 (round-12 residue: regex literals,
     prototypes, Date): ECMA Date time-value arithmetic +
     parsing/formatting, RegExp host object (exec/test/
     lastIndex, String match/replace $-substitution/split/
     search) over the round-11/12 ECMA engines, and String/
     Array/Object/Number prototype method semantics.
   - Precision corners: v-flag negated string-class complement,
     \q{...} longest-first alternation order, RGI_Emoji
     sequence recognizer (keycap/flag/modifier/tag/ZWJ/
     presentation), additional ryu/zmij + regex_lite span
     goldens.
   - Crate goldens r13: computed goldens over the bodies above
     plus pending-differential entries (real zstd level-3 byte
     output, CFNetwork/WinHTTP platform behaviour, ICU Unicode
     version) that are never presented as verified.

   Reuse (iron rule, copy-style; occx config links only
   unix/str, never ocaml_opencode_lib): sqrequest/sq_tls.ml
   ClientHello extension shape (SNI omitted for IP literals,
   pre_shared_key last, binder truncation) and record-layer
   framing carried and rewritten to the rustls/reqwest surface;
   sqrequest/sqrequest.ml chunked/content-length response
   decisions carried into the HTTP/1.1 wire parser; ococ
   lib/js_subset.ml coercion shape via the PAC host values;
   Codex_config_auth_claims_proxy_routing route/policy/failure types,
   Codex_config_http_transport_decisions redirect/header decisions,
   Codex_config_cloud_bundle_delivery JSON + cache decisions,
   Codex_config_schema JSON value/printer,
   Codex_config_ecma_regexp_json_rendering/interp ECMA engines,
   Codex_config_layer_stack_state SHA-256, Codex_config_path_and_shell_env trim.
   ococ has no route-aware pool, network-policy permits,
   cookie jar, zstd codec, schemars generator or ECMA Date/
   RegExp host object (sqrequest fixed egress, opencode config
   unvalidated); those bodies are new, surface rewritten. *)

(* Split note: this file is now a facade.  The body above was
   split verbatim (<=2000-line source-file rule) into
   codex_config_exec_{http,pool,zstd,platform,schema,pac}.ml,
   an include chain in original order; including the last part
   re-exports every name, so Codex_config_execution_backend.* references are
   unchanged. *)

include Codex_config_pac_host_objects
