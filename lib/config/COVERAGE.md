# T1 config coverage checklist (second pass, OCCX-023/024)

Upstream baseline 52baeae: codex-rs/config + cloud-config + config-schema + model-provider-info.
Files: 149 total (94 non-test, 55 test), 50580 lines upstream.
Every file is inventoried with its public surface in codex_config_upstream_surface_inventory.ml
(917 items: struct fields / enum variants / consts / fns) and carried
semantically by the occx module named below. Test files are checklist
references for the differential pass; occx self-checks live in
codex_config_test.ml (89 checks).

| Upstream file | Lines | Kind | occx module |
|---|---:|---|---|
| config/examples/generate-proto.rs | 20 | src | Codex_config_toml_types |
| config/src/application_requirements.rs | 74 | src | Codex_config_requirements |
| config/src/application_requirements_tests.rs | 348 | test | Codex_config_requirements |
| config/src/application_storage_requirements.rs | 75 | src | Codex_config_requirements |
| config/src/application_storage_requirements_tests.rs | 171 | test | Codex_config_requirements |
| config/src/auth_policy.rs | 62 | src | Codex_config_extensions |
| config/src/bedrock_runtime_tests.rs | 49 | test | Codex_config_toml_types |
| config/src/browser_computer_use_requirements.rs | 144 | src | Codex_config_requirements |
| config/src/browser_computer_use_requirements_tests.rs | 137 | test | Codex_config_requirements |
| config/src/browser_use.rs | 27 | src | Codex_config_extensions |
| config/src/browser_use_tests.rs | 53 | test | Codex_config_extensions |
| config/src/cloud_config_bundle.rs | 595 | src | Codex_config_cloud_bundle_delivery |
| config/src/cloud_config_bundle_tests.rs | 331 | test | Codex_config_cloud_bundle_delivery |
| config/src/cloud_config_layers.rs | 129 | src | Codex_config_cloud_bundle_delivery |
| config/src/cloud_config_layers_tests.rs | 252 | test | Codex_config_cloud_bundle_delivery |
| config/src/codex_home_symlink.rs | 29 | src | Codex_config_layer_stack_state |
| config/src/computer_use.rs | 40 | src | Codex_config_extensions |
| config/src/computer_use_tests.rs | 55 | test | Codex_config_extensions |
| config/src/config_layer_source.rs | 162 | src | Codex_config_layer_source |
| config/src/config_requirements.rs | 2986 | src | Codex_config_requirements |
| config/src/config_requirements_tests.rs | 1879 | test | Codex_config_requirements |
| config/src/config_server.rs | 127 | src | Codex_config_cloud_bundle_delivery |
| config/src/config_toml.rs | 1280 | src | Codex_config_toml_types |
| config/src/config_toml_tests.rs | 332 | test | Codex_config_toml_types |
| config/src/constraint.rs | 348 | src | Codex_config_requirements |
| config/src/diagnostics.rs | 538 | src | Codex_config_diagnostics |
| config/src/feature_policy.rs | 96 | src | Codex_config_extensions |
| config/src/filesystem_constraints.rs | 63 | src | Codex_config_requirements |
| config/src/fingerprint.rs | 73 | src | Codex_config_layer_stack_state |
| config/src/fingerprint_tests.rs | 27 | test | Codex_config_layer_stack_state |
| config/src/guardian.rs | 113 | src | Codex_config_extensions |
| config/src/guardian_policy.rs | 102 | src | Codex_config_extensions |
| config/src/guardian_tests.rs | 154 | test | Codex_config_extensions |
| config/src/hook_config.rs | 79 | src | Codex_config_extensions |
| config/src/hooks_tests.rs | 394 | test | Codex_config_extensions |
| config/src/host_name.rs | 120 | src | Codex_config_layer_stack_state |
| config/src/in_app_browser_requirements.rs | 15 | src | Codex_config_requirements |
| config/src/in_app_browser_requirements_tests.rs | 145 | test | Codex_config_requirements |
| config/src/key_aliases.rs | 127 | src | Codex_config_layer_stack_state |
| config/src/lib.rs | 276 | src | Codex_config_toml_types |
| config/src/loader/application.rs | 99 | src | Codex_config_layer_stack_state |
| config/src/loader/cloud_layers_tests.rs | 452 | test | Codex_config_cloud_bundle_delivery |
| config/src/loader/diagnostics_tests.rs | 191 | test | Codex_config_layer_stack_state |
| config/src/loader/layer_io.rs | 219 | src | Codex_config_layer_stack_state |
| config/src/loader/layer_precedence_tests.rs | 808 | test | Codex_config_layer_stack_state |
| config/src/loader/layer_selection_tests.rs | 344 | test | Codex_config_layer_stack_state |
| config/src/loader/local.rs | 457 | src | Codex_config_layer_stack_state |
| config/src/loader/macos.rs | 280 | src | Codex_config_layer_stack_state |
| config/src/loader/macos_tests.rs | 140 | test | Codex_config_layer_stack_state |
| config/src/loader/managed_preferences_tests.rs | 273 | test | Codex_config_layer_stack_state |
| config/src/loader/managed_project_discovery_tests.rs | 715 | test | Codex_config_layer_stack_state |
| config/src/loader/managed_requirements.rs | 297 | src | Codex_config_requirements |
| config/src/loader/mod.rs | 2231 | src | Codex_config_layer_stack_state |
| config/src/loader/project_discovery.rs | 43 | src | Codex_config_layer_stack_state |
| config/src/loader/project_layers_tests.rs | 217 | test | Codex_config_layer_stack_state |
| config/src/loader/project_trust_tests.rs | 996 | test | Codex_config_layer_stack_state |
| config/src/loader/projectless_directory_tests.rs | 176 | test | Codex_config_layer_stack_state |
| config/src/loader/requirements_tests.rs | 477 | test | Codex_config_requirements |
| config/src/loader/test_support.rs | 188 | src | Codex_config_layer_stack_state |
| config/src/loader/windows.rs | 69 | src | Codex_config_layer_stack_state |
| config/src/loader/worktree_hooks_tests.rs | 386 | test | Codex_config_extensions |
| config/src/marketplace_edit.rs | 385 | src | Codex_toml_edit |
| config/src/mcp_edit.rs | 57 | src | Codex_toml_edit |
| config/src/mcp_ema.rs | 425 | src | Codex_config_mcp |
| config/src/mcp_ema_cancellation.rs | 85 | src | Codex_config_mcp |
| config/src/mcp_ema_tests.rs | 328 | test | Codex_config_mcp |
| config/src/mcp_header_helper.rs | 141 | src | Codex_config_mcp |
| config/src/mcp_header_helper_tests.rs | 104 | test | Codex_config_mcp |
| config/src/mcp_requirements.rs | 95 | src | Codex_config_requirements |
| config/src/mcp_requirements_tests.rs | 259 | test | Codex_config_requirements |
| config/src/mcp_types.rs | 762 | src | Codex_config_mcp |
| config/src/mcp_types_tests.rs | 819 | test | Codex_config_mcp |
| config/src/merge.rs | 257 | src | Codex_config_layer_stack_state |
| config/src/merge_tests.rs | 759 | test | Codex_config_layer_stack_state |
| config/src/model_provider_defaults.rs | 28 | src | Codex_config_model_provider |
| config/src/model_provider_requirements.rs | 113 | src | Codex_config_model_provider |
| config/src/model_provider_requirements_tests.rs | 100 | test | Codex_config_model_provider |
| config/src/overrides.rs | 101 | src | Codex_config_layer_stack_state |
| config/src/path_context.rs | 116 | src | Codex_config_layer_stack_state |
| config/src/path_context_tests.rs | 256 | test | Codex_config_layer_stack_state |
| config/src/permission_config.rs | 108 | src | Codex_config_permissions |
| config/src/permission_config_tests.rs | 168 | test | Codex_config_permissions |
| config/src/permissions_toml.rs | 740 | src | Codex_config_permissions |
| config/src/permissions_toml_tests.rs | 322 | test | Codex_config_permissions |
| config/src/plugin_edit.rs | 308 | src | Codex_toml_edit |
| config/src/profile_toml.rs | 84 | src | Codex_config_toml_types |
| config/src/project_root_markers.rs | 51 | src | Codex_config_layer_stack_state |
| config/src/project_trust.rs | 109 | src | Codex_config_layer_stack_state |
| config/src/project_trust_tests.rs | 92 | test | Codex_config_layer_stack_state |
| config/src/requirements_exec_policy.rs | 211 | src | Codex_config_requirements |
| config/src/requirements_exec_policy_tests.rs | 209 | test | Codex_config_requirements |
| config/src/requirements_layers/gateway.rs | 222 | src | Codex_config_requirements |
| config/src/requirements_layers/hooks.rs | 246 | src | Codex_config_requirements |
| config/src/requirements_layers/layer.rs | 411 | src | Codex_config_requirements |
| config/src/requirements_layers/mod.rs | 16 | src | Codex_config_requirements |
| config/src/requirements_layers/models.rs | 61 | src | Codex_config_requirements |
| config/src/requirements_layers/network.rs | 324 | src | Codex_config_requirements |
| config/src/requirements_layers/permissions.rs | 85 | src | Codex_config_requirements |
| config/src/requirements_layers/policy_tests.rs | 1032 | test | Codex_config_requirements |
| config/src/requirements_layers/rules.rs | 27 | src | Codex_config_requirements |
| config/src/requirements_layers/stack.rs | 532 | src | Codex_config_requirements |
| config/src/requirements_layers/stack_tests.rs | 1575 | test | Codex_config_requirements |
| config/src/requirements_merge_tests.rs | 943 | test | Codex_config_requirements |
| config/src/schema.rs | 333 | src | Codex_config_schema |
| config/src/shell_environment_policy.rs | 174 | src | Codex_config_toml_types |
| config/src/shell_environment_policy_tests.rs | 110 | test | Codex_config_toml_types |
| config/src/skills_config.rs | 230 | src | Codex_config_extensions |
| config/src/skills_config_tests.rs | 281 | test | Codex_config_extensions |
| config/src/state.rs | 1200 | src | Codex_config_layer_stack_state |
| config/src/state_tests.rs | 499 | test | Codex_config_layer_stack_state |
| config/src/strict_config.rs | 408 | src | Codex_config_diagnostics |
| config/src/strict_config_tests.rs | 371 | test | Codex_config_diagnostics |
| config/src/test_support.rs | 94 | src | Codex_config_layer_stack_state |
| config/src/test_support_tests.rs | 26 | test | Codex_config_layer_stack_state |
| config/src/thread_config.rs | 328 | src | Codex_config_thread_scoped_config |
| config/src/thread_config/proto/codex.thread_config.v1.rs | 420 | src | Codex_config_thread_scoped_config |
| config/src/thread_config/remote.rs | 651 | src | Codex_config_thread_scoped_config |
| config/src/tui_config_tests.rs | 244 | test | Codex_config_tui |
| config/src/tui_effects.rs | 38 | src | Codex_config_tui |
| config/src/tui_keymap.rs | 971 | src | Codex_config_tui |
| config/src/tui_keymap_chord_tests.rs | 94 | test | Codex_config_tui |
| config/src/tui_mouse_scroll.rs | 27 | src | Codex_config_tui |
| config/src/tui_rendering.rs | 32 | src | Codex_config_tui |
| config/src/types.rs | 1419 | src | Codex_config_toml_types |
| config/src/types_tests.rs | 223 | test | Codex_config_toml_types |
| config/src/workspace_announcements.rs | 81 | src | Codex_config_tui |
| cloud-config/src/backend.rs | 208 | src | Codex_config_cloud_bundle_delivery |
| cloud-config/src/bundle_loader.rs | 345 | src | Codex_config_cloud_bundle_delivery |
| cloud-config/src/cache.rs | 293 | src | Codex_config_cloud_bundle_delivery |
| cloud-config/src/cache_tests.rs | 213 | test | Codex_config_cloud_bundle_delivery |
| cloud-config/src/chatgpt.rs | 110 | src | Codex_config_cloud_bundle_delivery |
| cloud-config/src/config_server.rs | 518 | src | Codex_config_cloud_bundle_delivery |
| cloud-config/src/config_server_tests.rs | 561 | test | Codex_config_cloud_bundle_delivery |
| cloud-config/src/config_source.rs | 44 | src | Codex_config_cloud_bundle_delivery |
| cloud-config/src/discovery.rs | 115 | src | Codex_config_cloud_bundle_delivery |
| cloud-config/src/discovery_tests.rs | 287 | test | Codex_config_cloud_bundle_delivery |
| cloud-config/src/lib.rs | 36 | src | Codex_config_cloud_bundle_delivery |
| cloud-config/src/metrics.rs | 96 | src | Codex_config_cloud_bundle_delivery |
| cloud-config/src/service.rs | 561 | src | Codex_config_cloud_bundle_delivery |
| cloud-config/src/service_tests.rs | 1877 | test | Codex_config_cloud_bundle_delivery |
| cloud-config/src/validation.rs | 43 | src | Codex_config_cloud_bundle_delivery |
| cloud-config/src/validation_tests.rs | 112 | test | Codex_config_cloud_bundle_delivery |
| config-schema/src/main.rs | 44 | src | Codex_config_schema |
| model-provider-info/src/capabilities.rs | 37 | src | Codex_config_model_provider |
| model-provider-info/src/gateway_oauth.rs | 327 | src | Codex_config_model_provider |
| model-provider-info/src/gateway_oauth_tests.rs | 196 | test | Codex_config_model_provider |
| model-provider-info/src/lib.rs | 981 | src | Codex_config_model_provider |
| model-provider-info/src/model_provider_info_tests.rs | 1129 | test | Codex_config_model_provider |
| model-provider-info/src/oauth_session.rs | 42 | src | Codex_config_model_provider |

## Vertical depth pass (2026-12-23, T1 config)

Transcribed/wired this pass (code-first, verification deferred per
user instruction; build sanity only):

- Config write-back full: core/src/config/edit.rs ConfigEdit (all 19
  variants) + ConfigEditsBuilder + constructors (syntax_theme, tui_pet,
  session_picker, status_line, terminal_title, keymap,
  model_availability_nux) + edit/document_helpers.rs (MCP server table
  serialization, inline merge) + edit/bedrock.rs, in
  codex_toml_edit.ml. Comment-preserving engine: multiline value spans,
  inline-table in-place splicing (sibling decor preserved), scalar /
  structured-feature-bool ancestor conversion, [[skills.config]] and
  [[tool_suggest.disabled_tools]] array-of-tables, project-trust
  inline-table migration, full symlink-chain write-path resolution
  with cycle detection, empty/no-mutation edits never create/write.
- Requirements effective path: loader reads system
  /etc/codex/requirements.toml + caller bundle layers + legacy
  /etc/codex/managed_config.toml (legacy allowlist conversion),
  composes, then apply_exact_to_config + feature pins + otel exact +
  constrained fallback (approval/reviewer/sandbox/web-search) with
  upstream startup-warning wording really change the loader effective
  config; load_result carries requirements + constrained values.
  try_into construction (empty allowlist, must-include-read-only,
  web-search initial preference, windows prefer-elevated + allow_mxc,
  enforce_residency), exact_requirement_for_config_path, into_toml
  normalization in codex_config_requirements.ml.
- Diagnostics span lookup path-aware (section/dotted/inline/quoted),
  mirroring span_for_toml_key_path.
- normalize_host transcribed from network-proxy domain_matcher.
- Golden fixtures (class b) in test/fixtures/: valid, invalid,
  layering, trust, strict, requirements, writeback before/after.
  Expected files follow upstream source wording; differential
  verification deferred (no-network/no-debug window).

STUBs eliminated this pass: toml_edit multiline/inline/symlink,
requirements into_toml/try_into, diagnostics span, merge
normalize_host (4 registered groups).

## Depth pass 2 (2026-12-23, T1 config, transcription window)

All 8 previously registered STUB groups transcribed as decision
logic / pure engines over injected transport, auth and platform
callbacks (the sockets, OAuth session manager, keyring and OS FFI
belong to provider/auth/exec-server tracks upstream too):

- cloud: HMAC-SHA256 signed disk cache (sign/verify, load check
  order + status wording, staged prepare, publish-if-current),
  bundle policy revisions/bindings, service retry (5 attempts,
  backoff, auth-recovery loop) / cache / refresh state machine,
  backend response + error mapping, ChatGPT eligibility and
  recovery mapping, OAuth discovery resolution, config-server
  source identity/cache-namespace/recovery, loader-after-failure,
  bundle-loader choices, metrics tags; validated_base_url now uses
  validate_endpoint_url semantics with normalized return.
- gateway_oauth: full validate() cross-field order/wording,
  delivery header() encoding, reserved/custom header rules, and
  codex_http_client validate_endpoint_url /
  validate_https_endpoint_url over a local endpoint URL parser
  (origin computation, loopback, userinfo/fragment rejection).
- schema: schemars annotation rules (integer format/minimum,
  NonZero, float/double, allOf-$ref + description, unit enums as
  oneOf, deny_unknown_fields, required), root/definition/variant
  doc descriptions from upstream core/config.schema.json, union
  shapes (AskForApproval, GatewayOAuth*, OpenAiDelivery,
  McpServerEnvVar, FeatureToml anyOf, apps_mcp_path_override),
  shell-environment-policy allOf-not constraints.
- platform: macOS managed-preferences forced-only read protocol +
  base64 TOML parsing, Windows namespace probe decision order +
  system-dir/registry constants, allowed_symlinked_codex_home.
- thread remote: protobuf wire codec for
  codex.thread_config.v1 (all messages, ModelProvider tags 1-24),
  proto<->domain conversion with parse-error wording, gRPC framing,
  status-code mapping, 5s grpc-timeout; HTTP/2 call injected.
- MCP regex: regex_lite -> OCaml Str translator (classes, groups,
  scoped (?i)/(?s), {m,n}, lazy/possessive, anchors, escapes,
  backreferences; lookaround rejected as upstream).
- network/credentials requirements: typed NetworkRequirementsToml
  incl. header_injections (names-only Debug), legacy/keyed domain
  composition per requirements_layers/network.rs, canonical domain
  patterns from network-proxy, credential file rules
  (constrain_with, credential_files_for_profile, shared-table
  rename errors), wired into compose_requirements.
- toml_edit: preserve_decor recursion for table-vs-table
  replacement (inline entries and section lines).

STUB markers in semantic modules: 0 (surface inventory header
mention only).  Build sanity only (no tests run, per instruction):
dune build -j 2 occx/lib/config/codex_config.cma OK
(OCaml 4.14.1, dune 3.14.0).  Minimal compile fixes registered:
rec set_value, unused-variable renames, record-type annotations
for fragment records, exhaustive match in regex flag parsing.

## Depth pass 3 (2026-12-23, T1 config, transcription window)

Precision / injection-point long tail transcribed as real logic:

- requirements_layers/network.rs compose: non-table network
  spelling is attributed to the layer carrying it (upstream
  in-loop return), and domain-field table equality is
  order-insensitive (toml::Table equality, nested domains map
  included) in same_domain_operation and the mirror-alternative
  check.
- cloud cache timestamps: chrono DateTime<Utc> serde semantics --
  RFC3339 parse with any offset/fraction, reserialization
  normalized to UTC with SecondsFormat::AutoSi fractional digits
  (0/3/6/9) for the signed payload bytes, fractional emission
  from cache_prepare, and expiry compared by instant.
- MCP regex: regex_lite backtracking engine over codepoints
  replacing the Str translation for validation/matching -- \B,
  negated class escapes inside [...] ([\D], [a\W] union), POSIX
  classes, (?m) multiline anchors, (?x) verbose mode, scoped/bare
  flags, lazy/possessive quantifiers, backreferences, Unicode
  \d/\w/\s approximations.  Str translation retained for
  Str.regexp consumers.
- toml_edit preserve_decor: dotted assignments inside a replaced
  section table survive with dotted/leaf decor and comments
  (new leaves append as dotted assignments); [[array-of-tables]]
  replacement recurses element by element (header + body decor
  preserved, surplus blocks drop, extra tables append), wired
  into set_value and section-table recursion.
- thread proto: unknown-field preservation variants
  (decode/encode *_with_unknown per message) and compressed
  gRPC frames decompressed (gzip: header/trailer, CRC32/ISIZE,
  multi-member; inflate tables carried from sqrequest).
- schema: nested property descriptions, default values and
  #[schemars(range(..))] minimum/maximum transcribed for 661
  annotated properties from upstream core/config.schema.json and
  applied to definition and root properties.
- endpoint URL: WHATWG parsing precision -- C0 trim, tab/LF/CR
  removal, special-scheme backslashes and missing slashes, host
  percent-decoding, IDNA punycode labels, WHATWG IPv4
  (hex/octal/single-number) and IPv6 parse + canonical
  serialization, dot-segment normalization, percent-encode sets
  for path/query/fragment/userinfo.

Build sanity only (no tests run, per instruction):
dune build -j 2 occx/lib/config/codex_config.cma OK
(OCaml 4.14.1, dune 3.14.0; toolchain reinstalled offline from
the apt package cache, separate --build-dir to avoid other
tracks' build lock).

## Depth pass 4 (2026-12-23, T1 config, transcription window)

Long-tail precision transcribed as real logic:

- MCP regex (config/src/mcp_requirements.rs, the only upstream
  regex_lite use in this track; patterns wrap as
  \A(?:expression)\z, now parsed literally so a trailing (?x)
  comment swallowing the \z fails as upstream):
  \p{..}/\P{..} Unicode classes (general categories from
  transcribed Unicode 15 range tables, common scripts,
  Alphabetic/Uppercase/Lowercase/White_Space/ID_Start etc.,
  gc=/sc= key spellings), nested character classes and set
  intersection [a&&b] (subtraction via [a&&[^b]]), Unicode
  \d (full Nd) / \w (Alphabetic+M+Nd+Pc+Join_Control) / \s
  (White_Space), Unicode-aware POSIX classes, (?u)/(?-u)
  toggle for \d\w\s\b and POSIX classes, (?R) CRLF anchors,
  \b{start|end|start-half|end-half}, atomic groups (?>..),
  named backreferences \k<name> / (?P=name), multi-digit
  backreferences, possessive quantifiers committing to the
  longest match, Unicode simple case folding (transcribed
  fold table) for literals/classes/backreferences, and
  regex_lite error Display shape (pattern + caret span +
  message).  Character classes, greedy/lazy quantifiers,
  anchors and capture groups were already carried; this pass
  aligns their Unicode semantics with the regex crate subset
  regex_lite exposes.
- IDNA/UTS46 (url crate domain_to_ascii, WHATWG
  domainToASCII: CheckBidi + CheckJoiners on, CheckHyphens +
  STD3 + transitional off): UTS46 mapping (ignored code
  points, fullwidth/halfwidth forms, compatibility letters,
  case folding, final-sigma and İ specials, ß/ZWJ/ZWNJ
  deviations kept), NFC normalization (canonical ordering +
  transcribed composition table), label validation
  (disallowed code points, leading combining mark, CONTEXTJ
  virama/joining rules, CONTEXTO middle-dot/geresh/katakana/
  Arabic-Indic digit rules, RFC 5893 bidi rules), punycode
  encode + decode with xn-- round-trip validation, label
  1..63 and domain 253/254 octet limits, ideographic/
  fullwidth dot separators, strict UTF-8 host decoding.
- WHATWG URL remaining corners: opaque paths (mailto:/data:/
  custom:path, cannot-be-a-base), path-absolute non-special
  URLs, opaque hosts for non-special authorities (no IDNA,
  case preserved), empty path kept empty for non-special
  authority URLs, file URLs (empty/localhost host, drive
  letters file:C:/path, file:/C|/path, file://C:/path,
  drive segment never popped by .., userinfo/port rejected),
  opaque origin serialization ("null") for file/non-special.
- Schema annotations remaining: the only exclusiveMinimum /
  minLength / maxLength / pattern occurrences in upstream
  core/config.schema.json (MultiAgentV2ConfigToml.tool_namespace,
  TokenBudgetConfigToml message lengths,
  RolloutBudgetConfigToml.limit_budget, Tui.mouse_scroll_speed)
  plus the ReasoningEffort definition (minLength 1).
- toml_edit preserve_decor: nested [path.sub] sections and
  [[path.sub]] array-of-tables under an [[array]] element are
  recursed per element (rewritten against the element table,
  dropped with removed keys/surplus elements, extra nested
  tables append); appended elements render nested tables as
  sections.

Reuse: no ococ module is linked into occx config (unix/str
only); ococ lib/unicode_norm.ml table style was followed for
the transcribed Unicode category/fold/NFC tables, and ococ
has no regex_lite engine, IDNA/UTS46, WHATWG URL parser or
schemars emitter to reuse (module headers record this).

STUB markers in semantic modules: 0.  Build sanity only (no
tests run, per instruction): dune build -j 2 with a separate
--build-dir (other tracks hold the default build lock)
occx/lib/config/codex_config.cma OK.

## Depth pass 5 (2026-12-23, T1 config, transcription window)

Long-tail precision transcribed as real logic:

- Unicode tables (new codex_config_unicode.ml, 8,418 lines):
  full Unicode 15.1.0 UCD transcribed as merged sorted ranges
  (24,812 ranges) -- general categories incl. major classes and
  Cn complement, all 163 scripts (long name + ISO 15924 code +
  PropertyValueAliases aliases), script extensions, all 64
  derived/binary properties (DerivedCoreProperties, PropList,
  emoji-data, DerivedBinaryProperties) plus Any/ASCII/Assigned,
  328 blocks, DerivedAge, DerivedBidiClass (with @missing
  defaults), DerivedJoiningType, IndicSyllabicCategory and
  canonical combining class.  Binary-search lookup API.
- regex_lite \p{..}: bare names resolve category -> script ->
  property -> Perl alias; gc=/sc=/scx=/blk=/age= keys and
  boolean-property keys with true/false values; POSIX
  alpha/alnum/upper/lower and \w now use the exact Alphabetic /
  Uppercase / Lowercase derived properties (the approximated
  Other_Alphabetic table and block-range script table are
  deleted).  Error texts aligned to regex-syntax wording
  (unrecognized Unicode property name/value, look-around...,
  invalid character class range..., counted-repetition range,
  unrecognized capture group name, unclosed Unicode character
  class, invalid POSIX character class).
- IDNA derived property: exact RFC 5892 classification over
  general categories + Default_Ignorable/White_Space/
  Noncharacter/Join_Control properties with the Appendix A
  exception table (PVALID/CONTEXTJ/CONTEXTO/DISALLOWED),
  replacing the block approximation -- unassigned code points
  inside assigned blocks are Cn/UNASSIGNED and rejected.
  Bidi class, joining type (CONTEXTJ ZWNJ), virama
  (Indic_Syllabic_Category=Virama), combining class/mark and
  CONTEXTO script contexts (Greek/Hebrew/Hiragana/Katakana/Han)
  all use the exact tables.
- Thread proto unknown fields: raw wire bytes retained per
  field (non-canonical varints and relative order survive),
  group wire type 3 captured whole (nested, mismatched
  end-group rejected), known-ness is (number, wire_type) so a
  known number with the wrong wire type is unknown as in
  prost, nested unknown extraction for every message instance
  (sources/session/providers/auth/capabilities/string maps/
  map entries/features/user) with paths, and *_preserved
  variants whose re-encode is byte-identical to the input.
- Injection-point semantics (new codex_config_callback_boundaries.ml):
  NetworkPolicyDenied + DestinationPolicy::allows,
  TransportError shapes/wording, Retry-After delay-seconds and
  IMF-fixdate parsing, backend RequestError status/unauthorized
  with is_runtime_auth_denial terminal codes, bundle-fetch
  classification wiring, OAuthSessionError wording + io-kind
  classification + session-manager callback shape, KeyringStore
  callback shape with NoEntry mapping, CredentialStoreError
  failure_reason tags and native io-kind classification
  (macOS Security / Linux secret-service / Windows codes),
  CoreFoundation forced-string probe shape over
  load_managed_preference_with, Windows trusted-owner labels +
  TrustedInstaller SID, standard-user mutation mask, generic
  mask mapping, DACL allow-ACE scope semantics
  (effective/explicit/child-file, null DACL allows, invalid
  DACL errors verbatim), owner-fetch error wording, and the
  Linux inert arms for both platform probes.
- Schema generation: features_schema now also skips Artifact
  and GuardianThreadContext/GuardianV3Shadow keys per
  schema.rs; draft07 settings record (option_add_null_type =
  false), config-schema CLI argument shape and help text,
  default_out_path resolution (CARGO_MANIFEST_DIR, cwd
  ancestor checkout search, bail wording verbatim) and
  run_write_config_schema wiring.

Reuse: no ococ module is linked into occx config (unix/str
only).  ococ lib/unicode_norm.ml has no script/property/bidi/
joining tables (table style followed, UCD data transcribed);
sqrequest's transport carries opencode gateway semantics and
stays the provider track's to inject behind the callback
shapes; ococ platform/auth code has no CoreFoundation, Windows
ACL or keyring probes.  Classification logic reuses
Codex_config_cloud_bundle_delivery / Codex_config_layer_stack_state decision functions.

STUB markers in semantic modules: 0.  Build sanity only (no
tests run, per instruction): dune build -j 2 with a separate
--build-dir occx/lib/config/codex_config.cma OK.

## Depth pass 6 (2026-12-23, T1 config, transcription window)

Requirements/cloud constraint evaluation, write-back fidelity,
profile-v2 migration, project-trust, environment expansion, path
normalization, error classification and schema corners:

- Gateway enrollment (requirements_layers/gateway.rs, previously
  untranscribed): highest-priority [gateway] expands into
  config_server + model_providers.gateway (root/v1, catalog and
  usage URLs, wire_api, requires_openai_auth, explicit-OAuth
  gateway_oauth with delivery; discovery overrides stay on
  config_server), validated_base_url with config_server->gateway
  error renaming, reserved-name rejection (built-in auth names,
  azure), provider validate(), lower non-enterprise layers lose
  allowed_model_providers/model_provider/model_providers,
  separate config_server/model_providers.gateway conflicts with
  upstream wording, include_gateway (gateway first, bootstrap
  truncation + pin, pin-not-allowed conflict, gateway-only pin),
  MDM allowlist extension from the highest enterprise layer only,
  MDM ChatGPT-route chatgpt_base_url drop.  Wired into
  compose_requirements (?bootstrap for the config-server-less
  composition); resolution-supplied OAuth (ConfigServerResolution)
  is not an input yet.
- Layer preparation (requirements_layers/layer.rs): gateway /
  enterprise config_server / enterprise daemon_updates / OTel
  headers-helper source guards and absolute-path check, cloud
  auth stripping (allowed_login_methods, allowed_chatgpt_workspaces,
  cli_auth_credentials_store, chatgpt_base_url), provider
  auth.cwd resolution against the layer base (missing-base error
  wording), sqlite_home/log_dir/model_catalog_json materialization,
  feature_requirements -> features alias rename.  config_server
  merges atomically (endpoint+credentials from one layer).
  Empty composition returns None.
- Hooks composition (requirements_layers/hooks.rs): event groups
  append high-priority-first across all 14 events, active
  managed_dir conflict fails closed with Conflict error shape,
  windows_managed_dir first-filled.  Composition errors also map
  to the redacted cloud-bundle message and InvalidData io kind
  (stack.rs).
- New codex_config_path_and_shell_env.ml: config-path resolution at the
  native boundary (config_path.rs + api_path_string.rs error
  wording, home-relative suffix, Windows colon/mixed-separator/
  bare-drive rejection, UNC host validation + lowercasing, drive
  uppercasing, share-root trailing separator, glob-directory
  checks, unused facts unvalidated, POSIX drive-shaped segment
  literal), AbsolutePathBuf lexical normalization / home
  expansion / device-path aliases / deserialization-base error
  (utils/absolute-path; ${HOME} is NOT expanded and is rejected
  where absolute is required), shell-environment policy
  validation/conversion + populate_env/create_env_from_vars
  (inherit core/all/none, default KEY/SECRET/TOKEN excludes,
  wildmatch patterns, set/include_only order, thread id,
  non-inheritable scrub, Windows PATHEXT), ProjectTrustLookup +
  decision_for_dir + disabled-reason wording, profile-v2
  migration plan (legacy conflict wording, settings extraction,
  unknown-field rejection, selector/table removal with pruning)
  and full validate_client_config (thread-store endpoint, legacy
  profile, untrusted approval, tui presets) with io error kinds.
- Shell-environment decode in Codex_config_toml_types now enforces
  filters/legacy mixing, include/exclude values and
  case-insensitive duplicate filter patterns; get_active_project
  gained the Windows convention variant (exact key, then smallest
  case-insensitive candidate; cwd entry without trust level wins).
- TOML write-back document fidelity: UTF-8 BOM, CRLF line
  endings (inserted lines adopt CRLF) and missing final newline
  survive set_value/remove_key/remove_table (and therefore the
  ConfigEdit engine); unchanged edits return the original bytes.
- Schema JSON: config_schema_json no longer appends a trailing
  newline (serde_json::to_vec_pretty / checked-in fixture).

Reuse: no ococ module linked (unix/str only); gateway validation
reuses Codex_config_model_provider validate/validate_endpoint_url/
uses_builtin_auth, composition reuses Codex_config_merge, profile
migration reuses Codex_config_toml_types field set + name validation.
ococ has no gateway enrollment, config-path resolver, shell-env
policy, trust lookup or profile migration to reuse.

STUB markers in semantic modules: 0.  Build sanity only (no tests
run, per instruction): dune build -j 2 with a separate
--build-dir occx/lib/config/codex_config.cma and
codex_config_test.exe OK.  Self-checks for the new semantics were
added to codex_config_test.ml (compile-checked only).

## Depth pass 7 (2026-12-23, T1 config, transcription window)

IDNA UTS #46 full table + gateway discovery config side:

- New codex_config_idna.ml (3,404 lines): the complete Unicode
  15.1.0 IdnaMappingTable as 8,176 sparse range entries covering
  all 1,114,112 code points (valid / mapped / deviation /
  ignored / disallowed / disallowed_STD3_valid /
  disallowed_STD3_mapped, every mapping target), replacing the
  rule approximation in Codex_config_model_provider (which
  wrongly ignored e.g. U+115F/U+17B4/U+3164/U+FFA0 -- disallowed
  in the table -- and missed most compatibility mappings).
  WHATWG domainToASCII parameters as constants (CheckHyphens
  off, CheckBidi/CheckJoiners on, transitional off so the four
  deviation code points U+00DF/U+03C2/U+200C/U+200D are kept,
  UseSTD3ASCIIRules off); map_cp/map_cps also carry the
  transitional and STD3 variants.  Full NFC: 2,061-entry
  canonical decomposition table, 945-pair primary composition
  table (minus Full_Composition_Exclusion), algorithmic Hangul
  decomposition/composition, canonical ordering -- replacing
  the partial composition-only table (no decomposition step,
  no Hangul).  RFC 3492 punycode encode/decode moved here with
  overflow failure; provider delegates.
- Label validation now follows UTS #46 validity over the table
  status (valid/deviation/STD3 statuses pass, disallowed fails
  mapping, mapped/ignored reaching validation via a decoded
  xn-- label fails; C0/space/DEL rejected), so emoji/symbol
  labels (valid status) and STD3 punctuation in mixed labels
  pass, instead of the RFC 5892 derived-property approximation
  that rejected them.  CONTEXTJ/CONTEXTO context checks kept.
  Bidi (RFC 5893) now applies only to labels containing
  R/AL/AN (so "_dmarc", "-foo", symbol/emoji labels pass),
  with the valid-ending rule (trailing NSM transparent) and
  EN/AN mixing ban.  Joiner context corrected: virama is
  combining class 9, ZWNJ needs L/D-joining before and
  R/D-joining after skipping transparent (T) code points
  (was dual-joining both sides skipping combining marks).
- Host rewrite order corrected to WHATWG: percent-decode,
  IPv4-if-ends-in-number, domainToASCII, then the forbidden
  domain code point check on the ASCII result -- a mapping
  that produces a forbidden character (fullwidth "#"/"@",
  U+2100 -> "a/c") is now rejected like a literal one.
- Gateway discovery (requirements_layers/gateway.rs +
  stack.rs, config_server.rs, cloud_config_bundle.rs,
  cloud-config discovery.rs): ConfigServerResolution /
  BundleConfigServer shapes on both the requirements side
  (gateway_discovery_resolution / bundle_config_server) and
  the cloud side, with conversion; gateway expansion takes
  ?resolution and reuses the discovered explicit OAuth only
  when resolution.configured equals the enrolled server
  (normalized slash-trimmed root + configured OAuth), explicit
  enrollment OAuth still wins, config_server keeps the
  discovery overrides, delivery comes from the enrollment;
  compose_requirements ?resolution and
  compose_requirements_with_config_server (bootstrap exactly
  when no applied config server).  Config-shape strictness:
  gateway.auth / config_server.oauth parsed with untagged
  semantics (explicit variant ignores unknown keys,
  discovery variant deny_unknown_fields, so a client_di typo
  is the expecting error prefixed gateway.auth; mistyped
  scopes / out-of-u16 redirect_port likewise), delivery
  deny_unknown_fields with unknown-variant wording,
  gateway name/requires_openai_auth type checks, and
  [config_server] shape + validated_base_url checked per
  requirements layer (a replaced invalid enrollment still
  fails its layer).  Discovery error kinds transcribed
  (TimedOut for the 5s bound, InvalidInput for the missing
  client ID wording, Other otherwise) with
  resolve_config_server_with_discovery in upstream order
  (validate configured, previous-resolution reuse on
  configured+proxy-policy match, explicit wins without a
  discovery call, overrides win field-by-field over metadata,
  anonymous only without overrides, validate resolved).

Reuse: no ococ module linked (unix/str only).  ococ has no
UTS #46 table/NFC composer (sqrequest idna_label is ASCII
folding + punycode for TLS SAN matching; its RFC 3492 bias
algorithm is the one carried), no gateway enrollment or
discovery resolution.  Gateway validation reuses
Codex_config_model_provider validate/validate_endpoint_url/
decode_delivery; cloud conversion reuses the existing
config_server/resolution records.

STUB markers in semantic modules: 0.  Build sanity only (no
tests run, per instruction): dune build -j 2 with a separate
--build-dir occx/lib/config/codex_config.cma and
codex_config_test.exe OK.  Self-checks for the new semantics
were added to codex_config_test.ml (compile-checked only).

## Remaining long tail (not STUB-registered in code)

- Actual HTTP/OAuth/keyring/HTTP-2 sockets behind the injected
  callbacks (provider/auth/exec-server tracks); CoreFoundation
  FFI and Windows owner/ACL syscalls behind injected probes
  (platform modules are inert on Linux upstream as well).
- regex_lite error texts follow regex-syntax wording, which
  regex_lite mirrors, but are not byte-verified against the
  regex-lite 0.1.8 crate source (not vendored locally,
  no-network window); span widths are single-caret.
- IdnaMappingTable/NFC data is Unicode 15.1.0, matching this
  track's other tables; upstream idna_adapter/icu may carry a
  newer Unicode, so code points assigned after 15.1 read as
  disallowed here.  CONTEXTO context checks are retained from
  RFC 5892 (UTS #46 validity proper does not require them);
  differential verification is deferred to the online pass.
- Thread proto: plain decode/encode drops unknown fields
  (prost semantics); preservation is via the *_with_unknown /
  *_preserved variants by design.
- Gateway expansion takes a ConfigServerResolution as of
  depth pass 7; per-field Sourced attribution is still not
  carried; otel requirements still merge by regular TOML
  merge in compose (exact/exporter-atomic merge is in
  apply_requirements_to_config).  Config-path resolution is at
  the native-string boundary, so URI-only facts (percent-encoded
  separators, non-UTF-8 segments, opaque fallback spellings in
  base/home facts) are not distinguishable there.


## Semantic round 7 (T1 config): bundle download + signature verification

New module codex_config_plugin_archive_download.ml (2765 lines), executable
semantics over injected transport/clock/auth/filesystem facts:

- plugin-archive-verification/src/archive_verification.rs:
  RemotePluginArchiveDownload serde shape (only
  bundle_download_url serializes; size/release-id/diagnostic/
  signing absorbed or deferred exactly as upstream),
  BundleDownloadError, ArchiveVerification Absent/Present/
  Malformed deferral, DetachedSignature guard order (algorithm,
  lowercase-hex sha256, 2048-byte signature / 512-byte key-id
  bounds, strict STANDARD base64), 12-variant failure taxonomy
  (Display + slug), verify() order (absent -> not-required,
  malformed, shape, digest, digest-compare before key fetch,
  key lookup, key algorithm, SPKI parse, RSA PKCS#1 v1.5
  signature over the digest), telemetry outcome/archive_kind/
  scope/release-id records, install telemetry constructors.
  RSA verification is real: SPKI DER parser (rsaEncryption OID,
  BIT STRING, RSAPublicKey, 2048-8192-bit modulus, odd modulus,
  3 <= e < 2^33) over a Montgomery bignum carried from ococ
  sqrequest/bear_tls_server.ml; SHA-256/base64 from
  Codex_config_layer_stack_state, JSON from Codex_config_cloud_bundle_delivery, trim from
  Codex_config_path_and_shell_env.
- archive_signing_keys.rs: credential-scoped cache (endpoint +
  sorted-header SHA-256 fingerprint, missing/empty Authorization
  always fetches, 8-scope LRU), scoped single-flight state
  transitions (fresh hit, clear-before-fetch, stored failure,
  wrapping completed_fetches), fetch validation order (redirect/
  status -> unavailable, content-length and cumulative 128 KiB
  bounds, shape, 1..=64 keys, per-key purpose scoping with
  eval_keys separation, duplicate/empty/oversize key rejection,
  TTL expiry with overflow collapse).
- plugin-materialization/src/remote_bundle.rs + remote.rs:
  RemotePluginScope labels/names, ensure_chatgpt_auth +
  same-origin guard collapsing to AuthenticationRequired,
  validate_remote_plugin_bundle guard order, URL scheme
  allowlist (https; loopback http only under debug test env),
  download body handling (final-URL scheme before status, 8 KiB
  lossy error-body capture with verbatim suffixes, content-length
  and per-chunk 100 MiB limit), install-error Display /
  download_failure_reason / sub_error_type, download->verify
  binding, stage/checkout materialization preconditions,
  manifest-overwrite decisions, workspace-hook detection,
  replacement cleanup, cached-version reuse decision.
- core-plugin-common plugin_id.rs/installed.rs: PluginId
  new/parse (last '@'), segment and version-segment validation,
  MAX_REMOTE_PLUGIN_ID_BYTES.
- Requirements corner: OtelHeadersHelperTargets::merge_layer
  grant/revoke semantics, headers_helper_targets,
  is_empty/has_metadata, merge_otel_requirements contributed
  flag + metadata/tracestate key-wise merge
  (config/src/config_requirements.rs).

Self-checks added to codex_config_test.ml (compile-checked only,
per instruction), including the upstream RSA-2048 test vector
(plugin-archive-verification/testdata/plugin_archive_signing_v1.json)
as a verify check.  Build sanity only: dune build -j 2 with a
separate --build-dir, codex_config.cma + codex_config_test.exe OK.

Remaining bundle long tail: actual HTTP transport/redirect
following and chunk streaming behind the injected facts
(http-client track); tar.gz unpack + store replacement mechanics
behind the precondition facts (tools track); concurrent
single-flight interleavings (waiter sharing / cancelled refresh)
modelled as state transitions, not threads; aws-lc SPKI parser
edge spellings beyond the DER/parameter/key-constraint checks
transcribed here are not byte-verified (no-network window);
curated-marketplace git/zipball startup sync
(core-plugins/src/startup_sync.rs) is not archive-signed
upstream and stays with the marketplace track.

## Round 8 T1: cloud backend semantics (codex_config_cloud_backend.ml)

New module `codex_config_cloud_backend.ml` (registered last in dune),
closing the config-relevant cloud/backend gap left by earlier rounds.
Per-module checklist also lives in-code as `cloud_backend_coverage`.

- [x] cloud-config crate (lib/backend/bundle_loader/cache/chatgpt/
  config_server/config_source/discovery/metrics/service/validation,
  2,322 non-test lines): already in Codex_config_cloud_bundle_delivery; this round
  adds the upstream-named fragment converters
  (config_fragment_from_delivered / requirements_fragment_from_delivered)
  and pins the managed_layers drop. Test files (3,081 lines) remain
  differential references, covered by decision checks, not transcribed
  test-by-test.
- [x] codex-backend-openapi-models config models (config_bundle_response,
  delivered_config_toml, delivered_requirements_toml,
  delivered_managed_layers, delivered_toml_fragment,
  config_file_response): full serde shapes incl. double_option
  (absent vs null vs value) decode and skip_serializing_if encode;
  bundle_from_openapi_response flattens exactly like upstream
  backend.rs (managed_layers baseline/system_overlay delivered but
  dropped).
- [x] backend-client config slice: lib.rs export list verbatim;
  client.rs PathStyle/from_base_url, with_http normalization
  (trailing-slash trim, chatgpt.com/chat.openai.com -> /backend-api),
  constructor redirect/cookie postures, for_config_endpoint,
  config_bundle_url (config-server /codex/config/bundle vs
  /api/codex/... vs /wham/...), accounts_check/user_settings/
  workspace_messages URLs, headers assembly order (user-agent or
  "codex-cli", auth, chatgpt-account-id, X-OpenAI-Fedramp: true),
  with_bearer_token fedramp-claim decision + verbatim bail wording,
  RequestError/DeleteRequestError + Display + status/is_unauthorized
  (runtime-auth-denial via Codex_config_callback_boundaries), From conversions,
  exec_bootstrap_get 5s + system-proxy fallback decision, decode_json
  wording, get_config_bundle/get_user_settings/get_accounts_check
  wiring order over injected transport (cache-control headers
  verbatim). Non-config backend-client surface (rate limits, usage,
  analytics, profile, statsig, ...) stays with provider track.
- [x] backend-client types.rs config slice: AccountsCheckResponse /
  AccountEntry full deserialize (list + legacy map forms,
  inventory_complete computation, "default" duplicate handling,
  enableAccountSwitching alias, defaults, malformed-SKU -> None,
  is_government_workspace incl. https://gov.chatgpt.com origin),
  CodexUserSettingsResponse (commit_attribution_enabled default
  false), CodexWorkspaceMessage(s)Response (unknown type -> Unknown),
  VoiceSettings/VoiceOption, "Invalid accounts response." wording.
- [x] cloud-client config slice: environments.rs SavedEnvironment
  catalog (scope user->workspace, limit=100/omitDraft=true query,
  filter guard order revision>1/ready-version/status/id/default-id/
  non-blank name, cursor-repeat = unavailable, id dedup first-wins,
  10s catalog timeout, 1 MiB page bound), environment file preview
  (id ""/"."/".." guard, /v1/environments/<id>/file URL + form query,
  30s timeout, error collapsing), prewarm.rs ProjectEnvironment
  (redacted Debug) / EnvironmentSelection -> ManagedEnvironment
  mapping, deferred_environment flag, PrewarmRequest wire tags,
  product_sku "codex", RPC path, tag-31 empty ThreadTurns prefix;
  types.rs Credentials header guard + Error wording for the
  environment/config variants; lib.rs timeout/size constants.

Reuse: JSON value/parser/printer + bundle model from
Codex_config_cloud_bundle_delivery (ococ lib/json.ml value shape), trim from
Codex_config_path_and_shell_env, is_runtime_auth_denial from
Codex_config_callback_boundaries, "chatgpt-account-id" spelling from ococ
lib/runner_provider.ml. New code only where ococ has no counterpart
(double_option serde, accounts/check map inventory, catalog filter,
prewarm wire mapping -- opencode has no cloud config bundle).

Remaining long tail: real HTTP/gRPC transport, proxy routing, auth
header application and JWT claim parsing behind injected facts
(provider/http tracks); cloud-client thread discovery/turns/history/
items/realtime/activation/transport (owning tracks, not config);
backend-client non-config endpoints (provider track); serde_json
error-message byte-exactness for malformed payloads (differential
pass); cloud-config *_tests.rs transcribed only as decision checks.

Self-checks: +9 in codex_config_test.ml (127 checks, 0 failures).
Build sanity only: dune build -j 2 (separate --build-dir)
codex_config.cma + codex_config_test.exe OK. No network testing,
no login/dialogue testing, per hard instruction.

## Round 9 T1: live wiring / JWT / proxy / serde_json / pins / schema keywords

New module `codex_config_auth_claims_proxy_routing.ml` (registered last in dune),
closing the round-8 remaining long tail on the config side.
Per-module checklist also lives in-code as `live_coverage`.

- [x] JWT claim parsing (login/src/token_data.rs, 250 lines):
  base64 URL_SAFE_NO_PAD decoder with base64-crate DecodeError
  wording (invalid byte/length/last-symbol/padding, trailing-bit
  strictness), decode_jwt_payload envelope incl. the unchecked
  fourth segment quirk, parse_chatgpt_jwt_claims (email/profile
  fallback, auth-namespace absent = all-None, user_id fallback),
  parse_jwt_expiration (chrono range collapse to None),
  parse_chatgpt_account_user_id guard order, IdTokenInfoError
  Display, serialize/deserialize id_token, PlanType raw-value
  table (protocol/src/auth.rs), and with_bearer_token outcome
  over the real parser (config-server skip, data-error bail
  "Invalid ChatGPT access token claims", opaque otherwise).
- [x] Auth header application + request construction order
  (backend-client/src/client.rs config slice): headers_with
  six-step order over injected resolve/apply/validate (account
  and fedramp inserts after auth application, validate error
  always Other), exec_request vs exec_request_detailed error
  classification (validate_destination first, identity_error_code
  capture, bail string vs UnexpectedStatus), exec_bootstrap_get
  retry sequence (5s bound, retryable shapes, header rebuild),
  per-endpoint bootstrap/cache-control asymmetry.
- [x] Proxy routing (http-client/src/outbound_proxy.rs, 965
  lines): OutboundProxyPolicy/route/factory semantics,
  resolve order system -> env -> direct, per-scheme env fallback
  chains (https never reads HTTP_PROXY; wss reads both),
  proxy_env_value case/empty rules, RequestOrigin parse,
  NO_PROXY matching incl. wildcard/port/suffix, PAC proxy-list
  token parsing, system-proxy cache TTLs (60s/5s), 256-entry
  eviction, sha256 cache-key shape (digest injected),
  BuildRouteAwareHttpClientError wording, route/failure class
  Display strings. Platform PAC/WinHTTP resolver stays injected;
  Linux unavailable decision transcribed.
- [x] serde_json malformed-payload wording (1.0.157 pin):
  ErrorCode message table, category classification
  (io/syntax/data/eof), "at line L column C" position semantics
  (byte columns), serde derive data-error templates (missing /
  unknown / duplicate field, unknown variant, invalid
  type/value with Unexpected spellings), and a structural
  scanner mirroring read.rs decisions (trailing comma/characters,
  expected colon/comma-or-end/ident/value, key must be a string,
  escapes, surrogate pairs, control characters, recursion
  limit 128).
- [x] UCD/IDNA version pins + differential registration:
  Cargo.lock pins (url 2.5.9, idna 1.1.0, idna_adapter 1.2.1,
  icu 2.2.0, unicode-normalization 0.1.25) vs transcribed
  Unicode 15.1.0 tables; upstream ICU Unicode version recorded
  as unverified (not in Cargo.lock, not guessed); diff-entry
  registry shape (kind taxonomy, golden line round-trip,
  normalize/dedup later-wins, pin gate) labelled occx-side
  bookkeeping, no fabricated upstream counts.
- [x] Config JSON Schema constraint keywords: inventory counted
  from core/config.schema.json (232 definitions; type 1422,
  $ref 512, allOf 337, additionalProperties 189, enum 117,
  format 100, minimum 85, oneOf 37, anyOf 25, not 2,
  exclusiveMinimum 2, pattern 1, ...; absent: const,
  exclusiveMaximum, minItems, uniqueItems, multipleOf, if/then),
  draft-07 semantics + schemars 0.8.22 source per keyword, and a
  validator-lite for the emitted subset (annotations never fail).

Reuse: JSON value/parser from Codex_config_cloud_bundle_delivery (ococ
lib/json.ml shape), backend client/RequestError/URL builders
from Codex_config_cloud_backend, trim from Codex_config_path_and_shell_env,
schema JSON type from Codex_config_schema. New code where ococ
has no counterpart: JWT claims (ococ auth is the opencode OAuth
surface, rewritten per lion criterion), system/PAC/env proxy
routing, serde_json error taxonomy/scanner, diff registry,
schema validator-lite.

Remaining long tail: real HTTP transport + platform PAC/WinHTTP
resolvers behind injected facts (http/provider tracks);
serde_json scanner byte-exactness vs the crate (number-out-of-
range and invalid-UTF8 offsets) for the differential pass;
upstream ICU Unicode version + post-15.1 differential goldens
after the no-network window; full JSON Schema validation
(pattern regex, format assertions) beyond the emitted subset.

Self-checks: +8 in codex_config_test.ml (compile-checked only,
per instruction). Build sanity only: dune build -j 2
codex_config.cma + codex_config_test.exe OK (build-dir under
~/.cache; /tmp tmpfs was full with other tracks' build dirs).
No network testing, no login/dialogue testing, per hard
instruction.

## Round 10 T1: injected-body本体 / PAC / WinHTTP / serde corners / full schema / ICU registry v2

New module `codex_config_http_transport_decisions.ml` (registered last in dune),
closing the round-9 remaining long tail on the config side.
Per-module checklist also lives in-code as `body_coverage`.

- [x] Real HTTP transport本体 behind injected sockets
  (http-client transport.rs/error.rs/request.rs/response.rs/
  retry_after.rs/route_aware_redirect.rs): execute vs stream
  error-body classification asymmetry (bounded failures
  collapse to body=None on error status except
  ResponseTooLarge/Policy; unbounded execute propagates,
  unbounded stream collapses except Policy), bounded body
  state machine (content-length early reject, whole-chunk
  drop over budget), deadline = TransportError::Timeout,
  map_error/map_route_aware_error variant mapping, request
  body preparation (raw+compression refusal, prepared
  passthrough, content-encoding conflict wording, zstd
  injected, content-type insertion), into_prepared trace-byte
  retention (private/omit/compression+trace), EncodedJsonBody
  Debug redaction, method-token fallback to GET, Retry-After
  deadline/remaining capture, redirect rules (301/302 POST
  rewrite, 303, 307/308 replay requirement, MAX_REDIRECTS=10,
  sensitive-header stripping, Referer downgrade/origin
  collapse, private-body redirect prevention).
- [x] macOS PAC resolver本体 (outbound_proxy/macos.rs, CF
  facts injected): proxy-array first-win accumulation
  (unsupported outranks unavailable, empty = Direct), entry
  decisions (HTTPS type tunnels as http, SOCKS unsupported,
  missing PAC URL/script unavailable), PAC result collapse,
  resolve() error asymmetry (bad URL = InvalidProxyConfig,
  missing settings/array = ProxyResolutionUnavailable),
  configuration classification without executing PAC,
  HTTPEnable/HTTPSEnable manual-proxy switches, PAC run-loop
  state machine (null source, callback error/null, 5s
  ConnectTimeout + invalidate, first callback wins), concrete
  entry host/port/IPv6 bracketing, CF value coercions.
- [x] Windows WinHTTP resolver本体 (outbound_proxy/windows.rs,
  WinHTTP injected): IE-config ERROR_FILE_NOT_FOUND -> WPAD
  fallback, empty wide strings -> None, autoproxy option
  shapes (PAC URL autologon TRUE, WPAD DHCP|DNS_A autologon
  FALSE), session agent/access, access-type handling
  (NO_PROXY Direct, NAMED_PROXY via shared proxy-list parser,
  other/missing = unavailable, returned bypass ignored),
  resolve order PAC -> WPAD -> static+bypass -> unavailable/
  direct with Unavailable-only fall-through, bypass splitting
  + <local>, UTF-16 wide_null / from_utf16_lossy, WinHTTP
  error-code table + classify arms (default ResolverError).
- [x] serde_json scanner corners (1.0.157): number
  classification (i64/u64/f64 fallback, float overflow =
  number out of range, underflow accepted, -0.0 sign),
  number Display, BOM rejection, ident/number edge spellings
  (01 trailing, 1./1e invalid number), from_slice invalid
  UTF-8 = invalid unicode code point, container depth
  accounting (128 ok, 129th opener fails), lone trailing
  surrogate message, derive expected-list grammar, Value
  duplicate-key last-wins + sorted keys (preserve_order
  registered as unverified Cargo-feature fact), data-error
  end-position display.
- [x] Full JSON Schema validation (draft-07 + later
  keywords): boolean schemas, local $ref pointers with
  ~0/~1 unescaping, type (incl. integer-valued numbers and
  type arrays), const/enum numeric equality, numeric bounds
  incl. draft-04 boolean exclusiveMinimum, multipleOf,
  string length in code points, pattern as unanchored
  ECMA search over the Codex_config_mcp regex_lite engine
  (invalid pattern = schema error, fixture pattern
  ^[a-zA-Z0-9_-]+$ covered), format assertions for all
  fixture formats (uint/uint64/int64/uint16/uint32/double/
  uint8/int32 ranges) + draft-07 standard formats
  (date-time/date/time/duration/email/hostname/ipv4/ipv6/
  uri/uuid/regex/json-pointer/...; unknown = annotation),
  array items/tuple/additionalItems/contains/uniqueItems,
  object properties/patternProperties/propertyNames/
  required/additionalProperties/dependencies/
  dependentRequired/dependentSchemas, allOf/anyOf/oneOf/not/
  if-then-else, path-qualified error list.  Registered
  divergence: $ref siblings are applied (2019-09+), draft-07
  ignores them; fixture wraps described refs in allOf.
- [x] ICU Unicode-version differential registration v2:
  full Cargo.lock icu_*/idna/url pin table + dependency edges
  (url->idna->idna_adapter->icu_normalizer/icu_properties
  +_data), affected-surface taxonomy mapped to occx modules,
  diff-kind -> surface expansion, deterministic probe plan
  (deviation/CONTEXT controls + unassigned block starts),
  registry merge/summarize/serialize/parse with v2 header,
  pin-bump gate (unverified first_seen blocks silent bump),
  dotted version comparison.  Upstream ICU Unicode version
  remains unverified (not in Cargo.lock); no counts or
  post-15.1 assignments fabricated.

Reuse: proxy-list/origin/route-failure from
Codex_config_auth_claims_proxy_routing, TransportError/Retry-After from
Codex_config_callback_boundaries, regex_lite engine from
Codex_config_mcp, JSON values from Codex_config_schema/
Codex_config_cloud_bundle_delivery (ococ lib/json.ml shape), trim from
Codex_config_path_and_shell_env.  ococ has no PAC/WinHTTP resolver,
route-aware redirect policy, serde_json scanner or JSON
Schema validator to reuse (sqrequest fixed egress, opencode
config unvalidated); those bodies are new, surface rewritten.

Remaining long tail: actual sockets/TLS/zstd/CFNetwork/
WinHTTP syscalls behind the injected facts (provider/http
tracks; inert on Linux upstream for PAC/WinHTTP); ECMA-262
regex constructs regex_lite rejects (lookahead, (?<name>))
reported as invalid pattern; ryu f64 digit choice and
serde_json preserve_order feature byte-verify in the
differential pass; upstream ICU Unicode version + post-15.1
goldens after the no-network window.

Self-checks: +8 in codex_config_test.ml (compile-checked
only, per instruction).  Build sanity only: dune build -j 2
(separate --build-dir ~/.cache/occx-config-r10)
codex_config.cma + codex_config_test.exe OK.  No network
testing, no login/dialogue testing, per hard instruction.

## Round 11 T1: ECMA regex / ryu-zmij / preserve_order / ICU v3 / live effects / crate goldens

New module `codex_config_ecma_regexp_json_rendering.ml` (registered last in dune),
closing the round-10 remaining long tail on the semantic side.
Per-module checklist also lives in-code as `effects_coverage`.

- [x] ECMA-262 RegExp本体 (draft-07 pattern): full parser +
  backtracking matcher with lookahead (?= (?! and lookbehind
  (?<= (?<! (the constructs regex_lite rejects), named groups
  (?<name>) + \k<name> incl. forward references, numeric
  backreferences with Annex B octal fallback, unmatched group
  = empty, capture clearing in quantified atoms, positive
  lookahead capture retention vs negative discard, ECMA ASCII
  \d\w\b, ECMA \s set (incl. U+FEFF, excl. U+0085), dot
  excluding \n \r U+2028 U+2029, ^/$ multiline on all line
  terminators, [] empty / [^] any class, \p{...} under u/v
  via the mcp property tables, \u{...}/\xHH/\cX/identity
  escapes with Annex B vs u/v error split, flags d g i m s u
  v y incl. sticky + lastIndex advance/reset, duplicate-name
  rejection.  ecma_pattern_matches supersedes round 10's
  regex_lite-backed schema pattern for lookaround patterns.
  regex_construct_inventory registers every ECMA<->regex_lite
  disposition (same / differs-why / rejected-by-whom / Annex
  B); ecma_to_regex_lite translates the shared subset with
  divergent classes spelled out, lookaround = hard boundary.
- [x] ryu f64 digit choice: shortest round-trip, closest,
  ties-to-even (printf %.*e search shape reused from ococ
  lib/json.ml js_number_text, spelling thresholds rewritten
  to ryu pretty), -0.0 sign, integral .0, scientific spelling
  without +/leading zeros, f32 variant, digit proof
  (round-trip + minimality).  Lock evidence: serde_json
  1.0.157's float backend is zmij 1.0.19, NOT ryu; ryu 1.0.22
  is in the lock via aws-smithy-types/compact_str/csv/
  serde_yaml/serde_urlencoded.  serde_number_display_v2
  supersedes round 10's %.15g.
- [x] serde_json preserve_order: tui/Cargo.toml enables it,
  feature unification turns it on workspace-wide, Cargo.lock
  confirms (indexmap 2.14.0 + foldhash in serde_json deps) --
  so Value objects are IndexMap-ordered, not round 10's
  BTreeMap-sorted default.  IndexMap semantics transcribed
  (insert keeps position, shift_remove vs swap_remove,
  append, retain, pop, get_index, sort_keys,
  sort_all_objects, order-insensitive equality), duplicate
  keys keep first position + last value.  Cargo.lock parser +
  feature-evidence inference (manifest scan + lock witness
  dependency) + resolver-v2 caveats; toml preserve_order
  (config/agent-roles) registered as a separate feature.
- [x] ICU Unicode-version registration v3: evidence taxonomy
  (crate-source > runtime-probe > release-notes > lock >
  inferred-from-crate-version=never sufficient), verdict
  procedure (verified/conflicting/unverified), probe
  observation -> diff entry attribution, v3 registry header
  with SHA-256 pin fingerprint, closure steps.  Upstream ICU
  Unicode version remains unverified; nothing fabricated.
- [x] Live-effect execution semantics (decisions only, no
  sockets/PAC-JS/WinHTTP/zstd actually run): effect plan
  order (route/PAC/WinHTTP -> zstd level-3 compress -> DNS/
  TCP -> proxy CONNECT -> TLS -> send/headers/body ->
  gzip/zstd decode), one-step decide (Windows 407 curl-auth
  retry once, TLS negotiation rustls retry once, timeout/
  policy/connect classification), tls_backend_fallback marker
  classification (cert/hostname veto, macOS/Linux/Schannel
  protocol-version markers, 16-destination cache),
  client_builder defaults + transitions (http2 prior
  knowledge forces rustls, build_with_tls enables fallback,
  macOS platform verifier does not), client_tls material
  (explicit root replaces built-ins, identity requires
  HTTPS+rustls, Windows PEM rebuild, missing-key wording),
  custom_ca (CODEX_CA_CERTIFICATE > SSL_CERT_FILE, empty =
  unset, has_custom_trust asymmetry, PEM CERTIFICATE/TRUSTED
  CERTIFICATE normalization, first-DER-item stripping, error
  Display + io-kind mapping), native_roots (SSL_CERT_*
  fresh reads vs in-flight coalescing, macOS trust domains
  0/1/2, errSecNoTrustSettings), windows platform verifier
  exclusion under custom CA, windows_proxy_auth sequencing
  (curl Negotiate + separately advertised NTLM, HTTPS-proxy
  TLS-bound auth unsupported), zstd frame header grammar
  (magic, descriptor flags, dict-id/content-size forms),
  reqwest content-decode decisions.
- [x] Crate goldens registry: serde_json/zmij/ryu/indexmap/
  regex-lite/ECMA-262/icu/zstd/rustls/toml pins + checksums
  where the lock carries them, semantics notes, golden cases
  split computed (offline-verifiable against the transcribed
  semantics, crate_goldens_verify) vs pending-differential /
  pending-platform -- pending is never presented as verified.

Reuse: regex_lite engine + Unicode property tables + case
folding from Codex_config_mcp; JSON values from
Codex_config_cloud_bundle_delivery (ococ lib/json.ml shape); shortest-digit
search shape from ococ lib/json.ml / lib/config_load.ml;
SHA-256 from Codex_config_layer_stack_state; transport/route/PAC/WinHTTP
decisions from Codex_config_http_transport_decisions / Codex_config_auth_claims_proxy_routing;
TransportError from Codex_config_callback_boundaries; trim from
Codex_config_path_and_shell_env.  ococ has no ECMA lookaround engine,
IndexMap, custom-CA or TLS-fallback policy (sqrequest fixed
egress, opencode surface rewritten); those bodies are new.

Remaining long tail: real socket/TLS/zstd/CFNetwork/WinHTTP
execution and PAC JavaScript evaluation (provider/http
tracks, online pass); ECMA lookbehind capture choice
(right-to-left), v-flag set notation, ES2025 duplicate named
groups; ryu/zmij fixed-vs-scientific boundary + digit choice
byte-verification against the real crates; upstream ICU
Unicode version evidence + post-15.1 goldens; regex_lite
error Display span widths vs the crate.

Self-checks: +6 in codex_config_test.ml (compile-checked
only, per instruction).  Build sanity only: dune build -j 2
(separate --build-dir ~/.cache/occx-config-r11, TMPDIR under
~/.cache -- /tmp tmpfs full) codex_config.cma +
codex_config_test.exe OK.  No network testing, no
login/dialogue testing, per hard instruction.

## Round 12 T1: live interpreter本体 / precomputed比对 / crate goldens语义

New module `codex_config_pac_javascript_interpreter.ml` (4,043 lines, registered last
in dune), closing the round-11 remaining long tail on the semantic
side. Per-module checklist also lives in-code as `interp_coverage`.

- [x] PAC interpreter本体 (CFNetwork/WinHTTP FindProxyForURL):
  JS-subset lexer/parser/evaluator (function declarations,
  var/let/const, if/while/do/for/switch, ternary, logical/
  equality/relational/arithmetic/bitwise, assignment ops,
  ++/--, arrays + indexing, string methods, Math, parseInt/
  parseFloat/isNaN, typeof, sloppy globals, hoisting, step
  bound for the 5s platform timeout) + classic Netscape PAC
  helpers (isPlainHostName, dnsDomainIs, localHostOrDomainIs,
  isResolvable, isInNet, dnsResolve, convert_addr,
  myIpAddress, dnsDomainLevels, shExpMatch, weekdayRange/
  dateRange/timeRange all documented overloads incl. GMT and
  wrap-around ranges, alert collected) + Microsoft extensions
  (isInNetEx, dnsResolveEx, myIpAddressEx, sortIpAddressList,
  getClientVersion), over injected DNS/clock/local-IP facts.
  pac_resolve feeds the returned string through the shared
  proxy-list parser, upstream order. Non-string return /
  missing FindProxyForURL / throw = Pac_failure.
- [x] ECMA-262 v2 parser+matcher: lookbehind evaluated
  RIGHT-TO-LEFT (one engine, two directions; greedy capture
  choice inside lookbehind, nested lookahead/behind,
  reversed backreferences, capture clearing), v-flag set
  notation (nested classes, && intersection, -- subtraction,
  mixing &&/-- rejected, \q{...} string literals, string
  properties \p{RGI_Emoji}/Basic_Emoji/keycap/flag/modifier/
  tag/ZWJ sequence recognizers, v reserved punctuators +
  double-punctuator errors, string property without v and
  negated string property rejected), ES2025 duplicate named
  groups (allowed iff separated by a disjunction branch,
  same-alternative rejected; \k<name> resolves to whichever
  index matched, forward references patched). UTF-16
  code-unit index mapping for JS lastIndex precision.
- [x] Precomputed comparison semantics: per-kind
  normalization/verdict (float digits exact spelling, proxy
  list + PAC result compare by collapsed decision, regex
  error by offset:width:message, ECMA capture text, ICU
  probe, JSON IndexMap order, generic text), pending entries
  never pass (gate: pass / pass-with-pending / fail),
  registry TSV serialize/parse with SHA-256 fingerprint
  header, merge later-wins, first-diff offset. r12 golden
  set: 9 computed + 3 pending (zmij-vs-ryu, regex-lite span
  bytes, ICU Unicode version).
- [x] Crate goldens语义: ryu/zmij fixed-vs-scientific
  boundary table (e<-4 or e>=16 scientific; 1e15 fixed,
  1e16 = "1e16", 0.0001 fixed, 0.00001 = "1e-5") + digit
  proof obligations (round-trip bit-exact, minimality,
  closest/ties-even neighbour check, ulp distance), f32
  boundary table, serde float rendering decision;
  regex_lite error Display span widths per error kind
  (lookaround opener width 3/4, unclosed constructs to end,
  range width 3, escape width 2, ...) with regex-syntax
  message table + render v2; ICU evidence chain with the
  data-crate pins/checksums Cargo.lock actually carries
  (icu_properties_data / icu_normalizer_data 2.2.0,
  idna_adapter 1.2.1, idna 1.1.0), probe controls
  (deviation/CONTEXT/disallowed code points), verdict still
  unverified -- Unicode version not fabricated.

Reuse: ococ lib/js_subset.ml lexer/parser/coercion shape
carried for the PAC interpreter (not linked; its value type
is opencode Message.json, no function declarations/loops/PAC
helpers -- those bodies new, surface rewritten); ococ
lib/json.ml js_number_text shortest-digit shape via
Codex_config_ecma_regexp_json_rendering.ryu_*; ECMA flags/property names/class
items + regex_lite engine/Unicode tables from
Codex_config_ecma_regexp_json_rendering/Codex_config_mcp; proxy-list parsing
from Codex_config_auth_claims_proxy_routing; SHA-256 from Codex_config_layer_stack_state;
trim from Codex_config_path_and_shell_env.

Remaining long tail: real socket/TLS/zstd/CFNetwork/WinHTTP
execution (provider/http tracks, online pass; PAC evaluation
本体 is here, the platform call into it is not); PAC regex
literals/prototypes/Date host object are loud errors outside
the PAC subset; v-flag negated string classes complement
over single code points, \q longest-first order and exact
RGI_Emoji membership are golden items; ryu/zmij digit choice,
regex_lite span widths and ICU Unicode version byte-verify
against the real crates (3 pending goldens above).

Self-checks: +3 in codex_config_test.ml (compile-checked
only, per instruction). Build sanity only: dune build -j 2
(separate --build-dir ~/.cache/occx-config-r12, TMPDIR under
~/.cache) occx/lib/config/ + codex_config_test.exe OK.
No network testing, no login/dialogue testing, per hard
instruction.

## Round 13 T1: live execution backend本体 / cloud backend / generated schema / PAC host / goldens

New module `codex_config_execution_backend.ml` (5,790 lines, registered last
in dune), closing the round-12 remaining long tail on the
semantic side. Per-module checklist also lives in-code as
`exec_coverage`.

- [x] Live execution backend本体 (injection boundary后):
  header_map.rs CodexHeaderMap (case-insensitive multi-value
  map, sensitive flag, to_str visibility, request-id table /
  preferred chain / summary Display+Debug / copy-all),
  openai_headers.rs constants + RUNTIME_AUTH_HEADERS stripping,
  chatgpt_hosts.rs exact/suffix table, openai_endpoints.rs
  classify (supported/unsupported/other, trailing-dot quirks),
  chatgpt_cloudflare_cookies.rs allowlist + RFC 6265 cookie
  jar本体 (Set-Cookie parse, domain/path/secure/expiry,
  Max-Age precedence, replacement creation-time, send order,
  __Secure-/__Host- prefixes) + configured-cookie merge,
  chatgpt_routing_affinity.rs __oailb/__cflb pin (duplicate /
  >8192-byte rejection, same origin+path, merge replacing
  routing cookies), network_policy.rs full state machine
  (controller publish/unavailable, policy
  restrict_to_endpoints intersection, for_current_account,
  with_account_binding controller/account mismatch, acquire
  endpoint-first order, unsupported-SDK, permit revocation,
  invalidate revision/account advance), request_draft.rs
  header-update replay + URL-auth Basic insertion +
  prevent_body_redirects replayability, route_aware_client_pool
  (16-route cache eviction, custom-CA fallback matrix,
  unix-socket identity eviction, follows_redirects_manually,
  error Display + failure_class chain) and execution.rs loop
  (outer + per-hop permit, draft build once + default headers,
  proxy-authorization removal on unix socket / route change,
  remaining-timeout gate, private-body first hop, Windows
  connect-407 retry before rustls retry, redirect gate order
  scheme -> count -> same-origin -> sensitive strip -> referer).
- [x] Socket/TLS/zstd/CFNetwork/WinHTTP本体: Happy-Eyeballs
  connect schedule (interleave, 250ms stagger, 50ms resolution
  delay, first-success, last-error), HTTP/1.1 wire
  serialize/parse (origin/absolute/CONNECT forms, obs-fold
  rejection, conflicting Content-Length, chunked wins,
  no-body statuses, keep-alive, chunked decode + trailers,
  interim 1xx), TLS record layer, ClientHello builder (SNI
  omitted for IP literals, ALPN, key_share, cookie, PSK last
  with binder truncation), ServerHello/HRR parse, ALPN
  select/validate, certificate decision chain (validity, SAN
  wildcard, EKU, CA/path-length, root termination, alert
  mapping), PSK resumption decision; zstd frame codec本体
  (xxHash64, encode single-segment raw/RLE + checksum, decode
  skippable/window/dictionary-ID, raw/RLE/Huffman
  compressed/treeless literals 1X1/4X1 direct+FSE weights,
  sequences predefined/RLE/FSE/repeat tables, repeat offsets,
  LL/OF/ML extra-bit and state-update order, checksum verify);
  CFNetwork proxy-stream callback/runloop state machine (5s
  timeout invalidate, first callback wins, error domain/code
  classification, settings keys + CF coercions); WinHTTP
  handle lifecycle (close order/double-close), autoproxy
  option shapes (PAC autologon TRUE, WPAD DHCP|DNS_A FALSE),
  proxy-info decision, error-code table + classify,
  callback status sequence, UTF-16 wide/lossy conversion.
- [x] Cloud backend execution: refresh coalescing generations
  (lead/wait/cached, complete wakes waiters, cancelled leader
  promotes next), bootstrap plan (permit -> route -> 5s GET ->
  system-proxy fallback once only on retryable transport
  error with replayable request; HTTP/auth never fall back),
  cache publish atomicity plan (temp/fsync/rename/fsync-dir,
  superseded generation dropped), bundle-loader decision
  (fresh/stale/missing/corrupt x fetch outcome x allow-empty).
- [x] Generated schema体: schemars-0.8.22-style generator
  engine over descriptors (rename rules, struct
  properties/required/flatten allOf/deny_unknown_fields/
  default/deprecated/description allOf-$ref wrap, enum
  external/internal/adjacent/untagged + unit string enum,
  transparent, alias, Option null-type off, primitive
  format/minimum/maximum, definition registration/dedup/
  recursion, root draft-07 assembly with sorted definitions,
  features_schema FeatureToml anyOf generation).
- [x] PAC host-object本体 (round-12 residue): ECMA Date
  (time clip, MakeDay overflow, UTC/local parts over injected
  offset, toISOString/toUTCString, Date.parse ISO + RFC 2822),
  RegExp host object (exec/test lastIndex UTF-16 advance +
  empty-match + failure reset, String match/search/replace
  GetSubstitution/split with captures), String/Array/Object/
  Number prototypes (slice/substring/indexOf/repeat/padStart,
  join/slice/includes SameValueZero, keys/values/entries/
  assign, toString radix/toFixed, parseInt/parseFloat).
- [x] Precision corners + crate goldens: \q longest-first
  order, negated string-class complement match, RGI_Emoji
  sequence recognizer (keycap/flag/modifier/tag/ZWJ/
  presentation), ryu golden spellings; r13 precomputed set
  8 computed + 4 pending (libzstd level-3 bytes, CFNetwork,
  WinHTTP, ICU Unicode version) -- pending never passes.

Reuse: sqrequest/sq_tls.ml ClientHello extension shape +
record framing carried/rewritten (not linked); sqrequest
chunked/content-length decisions; protocol track
codex_zstd_entropy.ml entropy semantics + provider track
codex_compress.ml ML table copy-style re-expressed (config
links only unix/str, never ocaml_opencode_lib); Live route/
policy types, Body redirect decisions, Cloud/Schema JSON,
Effects/Interp ECMA engines, Longtail trim. ococ has no
route-aware pool, network-policy permits, cookie jar, zstd
codec, schemars generator or Date/RegExp host object.

Remaining long tail: real socket/TLS crypto + CFNetwork/
WinHTTP syscalls (provider/http tracks, online pass; bodies
here, platform call is not); libzstd level-3 encoder byte
output (pending golden); exact RGI_Emoji membership list;
Date.parse implementation-defined formats beyond ISO/
RFC 2822; ICU Unicode version + ryu/zmij + regex_lite span
byte-verification vs real crates (pending goldens).

Self-checks: +6 in codex_config_test.ml (compile-checked
only, per instruction). Build sanity only: dune build -j 2
(separate --build-dir ~/.cache/occx-config-r13, TMPDIR under
~/.cache) codex_config.cma + codex_config_test.exe OK.
No network testing, no login/dialogue testing, per hard
instruction. No git commit/push.

## Round 14 T1: live crypto本体 / zstd压缩编码 / RGI精确表 / request_builder / goldens

New modules (each <=2000 lines, registered last in dune in
order): codex_config_tls_crypto.ml (1620),
codex_config_tls_public_key.ml (1270), codex_config_zstd_encoder.ml
(1306), codex_config_emoji_rgi.ml (720),
codex_config_http_request_builder.ml (1055).  Closing the round-13
remaining long tail on the semantic side; per-module
checklists live in-code (crypto_coverage, ec_coverage,
zstd_encoder_coverage, live14_coverage).

- [x] TLS handshake/record crypto本体: SHA-256/384/512, HMAC,
  MGF1, HKDF + HKDF-Expand-Label/Derive-Secret, AES-128/256-GCM
  and ChaCha20-Poly1305 AEAD, X25519 with small-order check,
  TLS 1.3 key schedule (early/binder/early-data/handshake/
  master/application/exporter/resumption secrets, Finished,
  PSK binder, KeyUpdate), TLS 1.3 record seal/open (nonce =
  iv xor seq, inner type byte, padding strip, alert mapping),
  CertificateVerify signed content + signature-scheme table,
  TLS 1.2 PRF/P_hash, master/extended-master secret, key
  block, Finished, AEAD AAD/nonce shapes (AES-GCM explicit
  nonce, RFC 7905 ChaCha), RFC 5705 exporters.
- [x] Public-key本体: Montgomery bignum + prime field,
  secp256r1/secp384r1 Jacobian arithmetic, ECDHE public share
  + shared secret with peer-point validation and contributory
  checks, ECDSA verify (DER parsing, range checks), Ed25519
  verify, RSA-PSS and RSA PKCS#1 v1.5 verify, named-group and
  signature-scheme dispatch.  secp521r1/x448/ed448 registered
  only (not negotiated by the rustls default provider).
- [x] zstd compressed-block encoder本体: LZ77 hash-chain
  match finder with lazy step and repeat-offset candidates,
  sequence coding with FSE normalized counts + RFC 8878
  count-header writer and predefined/RLE/repeat/custom table
  choice by exact bit cost, Huffman literals (package-merge
  length limit 11, direct-nibble and FSE weight headers,
  1X1/4X1 streams, treeless reuse), block splitting at
  min(window,128KiB), raw/RLE/compressed choice by size,
  single-segment and window-descriptor frame headers with FCS
  widths and checksum, stateful chunk compressor carrying
  history/repeat-offsets/tables.  Frames are spec-valid;
  libzstd exact cParams/heuristics byte-identity remains the
  pending golden (honesty boundary in the module header).
- [x] Exact RGI_Emoji membership: all 3,782 UTS #51 Unicode
  15.1 sequences (1,386 basic, 12 keycap, 655 modifier, 258
  flag, 3 tag, 1,468 ZWJ) packed as sorted UTF-8 lines with
  kind tags, trie longest-match/prefix/segmentation queries
  replacing the round-13 grammar recognizer for membership.
- [x] config-adjacent uncopied surface: http-client
  request_builder.rs + client.rs method surface (deferred-
  error builder chain, Debug URL redaction, same-origin gate,
  bearer sensitivity, json content-type rule, query/body/
  body_stream, send dispatch over injected executors), http
  crate Method/Version/HeaderName/HeaderValue validation,
  serde_urlencoded serializer本体 (map/seq/option/enum
  shapes, form-urlencoding byte set, error wording) with
  query_pairs_mut append + empty-query cleanup.
- [x] Date.parse implementation-defined formats beyond
  ISO/RFC 2822: slash/dot/dash numeric dates with day-month
  swap, month-name dates both orders, ordinal suffixes,
  two-digit years, AM/PM, GMT/UTC offset forms, named US
  zones, parenthesized comments, ISO week and ordinal dates,
  over an injected local offset.
- [x] Crate goldens r14: 10 computed (SHA-384, HKDF RFC 5869,
  X25519 RFC 7748, AES-GCM NIST, TLS 1.3 schedule + Finished
  precomputed independently, zstd compressed round-trip +
  census, exact RGI membership, request-builder, Date.parse)
  + 6 pending (libzstd bytes, ICU Unicode version, ryu/zmij
  bytes, regex_lite span bytes, CFNetwork, WinHTTP); pending
  never passes.

Reuse (copy-style, not linked; config links only unix/str):
SHA/AES-GCM/HMAC/MGF1 bodies carried verbatim from ococ
sqrequest/bear_tls_server.ml, ChaCha20-Poly1305 from
sqrequest/bear_chacha.ml, X25519 ladder from lib/x25519.ml,
Montgomery bignum/curve/Ed25519/RSA bodies from
bear_tls_server.ml (module-wrapped Bear_ec); RequestDraft/
header-map/URL facts, decoder FSE/Huffman tables, xxHash64,
JSON and trim from earlier occx config modules (ococ
lib/json.ml shape).  New where ococ has no counterpart: TLS
key-schedule/record layer as pure functions, ECDH/ECDSA
verify surface, zstd compressor, RGI table, RequestBuilder,
serde_urlencoded, Date.parse grammar.

Self-checks: +5 in codex_config_test.ml (compile-checked
only, per instruction).  Build sanity only: dune build -j 2
(separate --build-dir ~/.cache/occx-config-r14, TMPDIR under
~/.cache -- /tmp tmpfs full) codex_config.cma +
codex_config_test.exe OK.  No network testing, no
login/dialogue testing, per hard instruction.  No git
commit/push.

Remaining long tail: real socket/TLS/CFNetwork/WinHTTP
execution and entropy generation driving these bodies
(provider/http tracks, online pass); libzstd byte output,
ICU Unicode version, ryu/zmij + regex_lite span
byte-verification (pending goldens r14-*); secp521r1/x448/
ed448 verify; zstd dictionary compression and long-distance
matching; constant-time hardening of carried crypto bodies.

## Round 15 T1: secp521r1/x448/ed448 verify / zstd字典+LDM / constant-time形状 / goldens登记

New modules (each <=2000 lines, registered last in dune in
order): codex_config_secp521_x448_ed448.ml (487),
codex_config_zstd_dictionary.ml (483), codex_config_constant_time.ml
(260), codex_config_crate_golden_pins.ml (304).  Closing the
round-14 remaining long tail on the semantic side;
per-module checklists live in-code (ec448_coverage,
zstd_dict_coverage, ct_coverage, goldens15_coverage).

- [x] secp521r1 verify本体: SEC 2 P-521 parameters as one
  more Bear_ec.make_curve instantiation (a=-3 Jacobian
  formulas are curve-generic), live named group 0x0019
  with 133-byte share, ECDHE shared secret + peer
  validation and ECDSA-SHA512 verify through the round-14
  dispatch unchanged; scheme 0x0603 in the extended
  dispatch.
- [x] x448本体: Curve448 field p=2^448-2^224-1 over the
  carried Montgomery bignum, decodeScalar448 clamp
  (k[0]&=252, k[55]|=128), a24=39081 ladder in the carried
  X25519 shape, basepoint u=5, all-zero contributory
  rejection (RFC 8446 7.4.2).
- [x] ed448 verify本体: Keccak-f1600 + SHAKE256 (FIPS 202,
  rate 1088, suffix 0x1f..0x80), twisted Edwards a=-1
  d=-39081 extended-coordinate addition, point decode
  (57-byte y + sign bit, y>=p rejected, x recovery via
  u^((p+1)/4) since p=3 mod 4), basepoint y=19 x even,
  dom4 pure-Ed448, cofactorless [S]B = R + [k]A with
  k=SHAKE256(dom4||R||A||M,114); S range bound 2^446
  (exact L registered pending, not written from memory);
  scheme 0x0808.
- [x] zstd字典压缩: RFC 8878 section 5 formatted
  dictionary parse (magic 0xEC30A437, dictID, Huffman
  weights, OF/ML/LL FSE tables with decoder caps, repeat
  offsets, content), raw-content dictionary with
  xxh64-low-32 dictID (>=8 bytes rule), dictID flag width
  choice 0/1/2/4, frame header with dictID (single-segment
  suppressed when dictionary history present),
  dictionary-seeded compressor state (history tail +
  repeat offsets) over the round-14 encode_block,
  decoder-side dictID acceptance decision.
- [x] zstd长距离匹配: ZSTD_ldmParams_t shape + defaults
  (windowLog 27, minMatch 64, bucketSizeLog 3,
  hashRateLog 7), parameter validation bounds, window
  descriptor encode/decode with mantissa to 128 MiB,
  two-tier long-match census (hash table, bucket,
  hashRate insertion spacing), LDM encode via round-14
  encoder with raised window; COVER training parameter
  shape + validation (100 KiB cap, 8x sample guidance,
  k/d ranges), trainer本体 pending golden.
- [x] constant-time形状: masked select/swap/copy over
  bytes and limbs, ct is-zero/leq/scalar-range shapes,
  double-and-add-always scalar multiplication over
  carried Jacobian ops, ladder cswap replacement, RSA
  blinding shape (injected r), zeroize shape, timing
  registry classifying all 18 carried crypto bodies
  (constant/masked/variable/public) + hardening checklist.
  Honesty boundary: OCaml GC/boxing, shape only, no
  machine-level claim.
- [x] goldens语义登记: crate pins read from Cargo.lock at
  52baeae (zstd 0.13.3 + 0.14.5, zstd-safe 7.2.4/8.4.0,
  zstd-sys 2.2.0+zstd.1.6.0, ryu 1.0.22, zmij 1.0.19,
  serde_json 1.0.157, regex-lite 0.1.8,
  icu_properties_data/icu_normalizer_data 2.2.0,
  idna_adapter 1.2.1); 10 pending differentials each with
  capture procedure, normalization and closing evidence
  (libzstd level-3/dict/LDM/COVER bytes, ICU Unicode
  version, ryu/zmij bytes, regex-lite span, Ed448 exact
  L, CFNetwork, WinHTTP) -- pending never passes;
  7 computed goldens (SHAKE256 FIPS vector, P-521/X448
  symmetry shapes, Ed448 decode, dict/LDM/ct shapes).

Reuse (copy-style, not linked; config links only unix/str):
Montgomery bignum/field/Jacobian bodies from
Codex_config_tls_public_key.Bear_ec (carried from ococ
sqrequest/bear_tls_server.ml), X25519 ladder shape and
ct_equal from the same carried bodies, decoder entropy
primitives + xxh64 from Codex_config_execution_backend, round-14
compressor/encode_block/frame machinery, round-12
precomputed registry/gate.  New where ococ has no
counterpart: P-521 parameters, X448/Ed448, Keccak/SHAKE,
zstd dictionary/LDM/COVER shapes, masked-select layer.

Self-checks: +5 in codex_config_test.ml (compile-checked
only, per instruction).  Build sanity only: dune build
-j 2 (separate --build-dir ~/.cache/occx-config-r15,
TMPDIR under ~/.cache) codex_config.cma +
codex_config_test.exe OK.  No network testing, no
login/dialogue testing, per hard instruction.  No git
commit/push.

Remaining long tail: real socket/TLS/CFNetwork/WinHTTP
execution and entropy generation driving these bodies
(provider/http tracks, online pass); pending goldens
r15-* (libzstd bytes incl. dictionary entropy repeat-mode
and COVER trainer本体, ICU Unicode version, ryu/zmij +
regex_lite span byte-verification, Ed448 exact L);
complete-formula point arithmetic + table-free AES/ChaCha
bodies and machine-level constant-time (shape/registry
here, differential pass); Ed448ph/ctx variants.

## Round 16 T1: Ed448ph/ctx+exact L / COVER trainer+repeat-mode / complete-formula+table-free / live fold+entropy+statsig / goldens

New modules (each <=2000 lines, registered last in dune in
order): codex_config_ed448_variants.ml (372),
codex_config_zstd_cover_trainer.ml (494),
codex_config_complete_formula_ct.ml (455), codex_config_execution_fold.ml
(659).  Closing the round-15 remaining long tail on the
semantic side; per-module checklists live in-code
(ed448_16_coverage, cover16_coverage, ct16_coverage,
live16_coverage).

- [x] Ed448 exact group order L (RFC 8032 5.2 constant;
  S < L replaces the round-15 2^446 bound, closing the
  constant half of pending r15-ed448-order), Ed448ctx
  (dom4 F=0, context <= 255 bytes, longer is an error
  never truncation) and Ed448ph (dom4 F=1,
  PH(M) = SHAKE256(M, 64)) verify, signing本体 (secret
  expansion SHAKE256(sk,114), prune h[0]&=252 /
  h[55]|=128 / h[56]=0, deterministic nonce, S = r + k*s
  mod L), point encode (inverse of decode), small-order
  ([4]P) and prime-subgroup ([L]P) predicates kept
  separate from cofactorless verify, batch verification
  equation over injected nonzero 128-bit coefficients
  (zero coefficient / S >= L fails closed).
- [x] COVER trainer本体: d-mer occurrence frequencies,
  k-byte segment scoring (distinct d-mers per segment),
  greedy selection with frequency decay to zero,
  worst-first dictionary layout (best segment at the
  tail), fastcover split-parameter shape/validation,
  parameter search over k/d neighbours in [steps]
  rounds scored by actually compressing the samples
  with each trained dictionary; formatted-dictionary
  writer (RFC 8878 5: magic, dictID, Huffman weights,
  OF/ML/LL predefined FSE count headers, repeat
  offsets, content; raw-content fallback when no
  Huffman table exists); dictionary entropy repeat-mode
  seeding (cs_tables + cs_huff from dictionary tables
  so the first block may emit mode 3 / treeless
  literals) and CDict parameter adjustment
  (window/hash/chain raised to cover the dictionary,
  capped, never lowered).
- [x] Complete-formula point arithmetic:
  Renes-Costello-Batina algorithm 4 projective addition
  specialised to a=-3 (b3=3b) -- one straight-line
  formula for add/double/identity/inverse, no
  infinity/equality branch -- with Jacobian conversion,
  fixed-width double-and-add-always (loop width is the
  curve size, not the scalar length) and ECDHE shared
  secret over it; Montgomery ladder-always for
  X25519/X448 with the round-15 masked cswap in the
  ladder body; Ed448 double-and-add-always over the
  already-complete Hisil formulas; table-free AES
  (arithmetic S-box: GF inverse by masked
  exponentiation + affine transform, masked xtime /
  MixColumns, no secret-indexed table) with key
  expansion; ChaCha20 quarter-round re-expressed as
  ARX registration (no table by construction);
  timing registry v2.
- [x] Live execution本体 fold: injected syscall surface
  (resolve/connect/TLS/send/recv/close/platform-proxy),
  fd table with state transitions, one-hop pool order
  proxy -> resolve -> connect -> tls -> send -> recv
  with failure closing the fd and naming the step, TLS
  client driver state fold (out-of-order =
  unexpected_message 10, Finished MAC mismatch =
  decrypt_error 51); entropy generation semantics
  (getrandom/ring fill-or-fail, no partial success,
  consumer lengths for client random/session id/key
  shares/batch coefficient/RSA blinding, zero batch
  coefficient redraw, Cargo.lock pins getrandom
  0.2.17/0.3.4/0.4.2, ring 0.17.14, aws-lc-rs 1.18.1,
  rustls 0.23.46); Statsig bootstrap本体
  (backend-client/src/client/statsig.rs, previously
  registered only): context serde shape/order, endpoint
  path constants copied 1:1 per PathStyle, destination
  validation before request build, 10s timeout,
  transport error without URL, non-success status as
  the error, decode failure = status with the upstream
  context wording, payload returned verbatim.  The
  backend maps target_app to a client SDK key; no
  credential value exists on this side.
- [x] goldens语义登记 r16: 10 computed (Ed448
  sign/verify roundtrip per variant, exact-L boundary,
  COVER train+parse, repeat-mode frame, RCB complete
  vs identity/double, table-free AES vs carried table
  body, ladder-always vs carried ladder, Statsig
  shape, entropy consumers, live fold step order) +
  8 pending precomputed / 10 pending differentials
  (libzstd COVER/repeat/level-3 bytes, RFC 8032
  vectors, ICU Unicode version, ryu/zmij bytes,
  regex-lite span, CFNetwork, WinHTTP, machine CT) --
  pending never passes.

Reuse (copy-style, not linked; config links only
unix/str): SHAKE256/point ops/field from
Codex_config_secp521_x448_ed448 over Bear_ec carried from ococ
sqrequest/bear_tls_server.ml, scalar mod-L via Bear_ec
bn_reduce/bn_mul_plain; dictionary parse/frame/COVER
shape from Codex_config_zstd_dictionary, encoder/Huffman/
FSE machinery from Codex_config_zstd_encoder, entropy
primitives from Codex_config_execution_backend; masked select/cswap
from Codex_config_constant_time, AES round layout from
Codex_config_tls_crypto with the table replaced;
backend client/path style from
Codex_config_cloud_backend, JSON from
Codex_config_cloud_bundle_delivery (ococ lib/json.ml shape), registry
from Codex_config_pac_javascript_interpreter.  New where ococ has no
counterpart: dom4 variants/signing, COVER trainer,
RCB formulas, arithmetic S-box, live fold, Statsig.

Self-checks: +4 in codex_config_test.ml (compile-checked
only, per instruction).  Build sanity only: dune build
-j 2 (separate --build-dir ~/.cache/occx-config-r16,
TMPDIR under ~/.cache) codex_config.cma +
codex_config_test.exe OK.  No network testing, no
login/dialogue testing, per hard instruction.  No git
commit/push.

Remaining long tail: real socket/TLS/CFNetwork/WinHTTP
syscalls and OS entropy behind the injected surfaces
(provider/http tracks, online pass; fold/driver/
consumers here); pending goldens r16-* (libzstd bytes
incl. COVER segment order/dictID and repeat-mode
choice, RFC 8032 vectors, ICU Unicode version,
ryu/zmij + regex_lite span byte-verification, platform
behaviour); machine-level constant-time and bitsliced
AES performance shape (structure here, differential
pass).

## Round 17 T1: live syscall层 / 精度边角 / goldens + differential扫描清单

New modules (each <=2000 lines, registered last in dune in
order): codex_config_socket_decisions.ml (994),
codex_config_numeric_precision.ml (679),
codex_config_differential_scan.ml (749).  Closing the round-16
remaining long tail on the semantic side; per-module
checklists live in-code (live17_coverage,
precision17_coverage, goldens17_coverage).

- [x] Live execution backend语义 (injected fold之下): Linux
  errno taxonomy (numbers copied 1:1, std io-kind mapping,
  per-syscall-site disposition EINTR/EAGAIN/EPIPE, connect
  fall-through vs abort), getrandom(2) fill loop (flags
  GRND_NONBLOCK/RANDOM/INSECURE, partial+EINTR continue,
  EAGAIN fails closed, /dev/urandom fallback decision),
  nonblocking connect completion (EINPROGRESS -> poll
  POLLOUT/POLLERR -> SO_ERROR verdict, EISCONN), poll
  deadline accounting (monotonic remaining, ceil-ms timeout
  arg, EINTR recompute), getaddrinfo (EAI codes/messages/
  retryability, AI_* flags, RFC 6724-style preference sort,
  happy-eyeballs family interleave), redirect executor
  (301/302/303/307/308 rewrite, replayable-body gate,
  cross-origin/downgrade sensitive-header strip, body-header
  removal, 10-hop cap, Location-less redirect is final),
  retry executor (idempotent transport retry, 429/503,
  Retry-After wins but capped, backoff+jitter schedule),
  streamed body fold (content-length complete/truncated/
  overrun, chunked terminal, whole-chunk limit), TLS alert
  table (RFC 8446 codes, fatal vs close_notify/user_canceled,
  legacy level byte) + epoch transitions (key-update
  generation + update_requested, ticket only in application
  epoch, fatal abort, half-close), platform proxy dispatch
  (Linux env-only inert, macOS CF, Windows WinHTTP,
  unavailable falls through to env, unsupported fails closed).
- [x] 精度边角: binary64 decomposition (zero/subnormal/
  normal/inf/NaN, integer significand + binary exponent),
  exact decimal expansion of any finite f64 (m*2^e /
  m*5^-e terminating expansion), fixed-scale formatting
  half-even over the exact value (Rust {:.N} tie semantics),
  ulp + nextafter + steps-between, TOML number grammar
  (based integers, underscore placement, inf/nan, leading
  zeros) and JSON number classification (i64/u64 bit
  pattern/f64 fallback, overflow = number out of range),
  regex_lite error rendering v3 (multi-line pattern line
  extraction, tab-aware caret column, span clamping) +
  span-width table, ICU probe generation (deviation/
  CONTEXT controls + Cn-range boundary probes from the
  transcribed Unicode 15.1 tables, evidence predicate).
- [x] Crate goldens语义 r17: 10 computed (errno disposition,
  getrandom fill, connect completion, redirect/retry
  executors, body fold, TLS epoch, exact decimal, number
  grammar, scan registry) + 8 pending differentials
  (ryu/zmij bytes, regex-lite span, ICU Unicode version,
  libzstd bytes, RFC 8032 vectors, CFNetwork, WinHTTP,
  machine CT), each pending mapped to a scan-registry id;
  pending never passes.
- [x] Differential scan registry (code mirror in
  codex_config_differential_scan.ml): 48 surfaces with upstream
  source, occx module, comparison method and known version
  deviation; validation (unique ids, non-empty fields),
  method census, TSV serialize/parse round-trip, later-wins
  merge.  Registration only, no comparison executed.

Reuse (copy-style, not linked; config links only unix/str):
ococ sqrequest errno/EINTR/EAGAIN + connect-timeout
discipline re-expressed (not linked); Unicode tables from
Codex_config_unicode, shortest-digit shape from
Codex_config_ecma_regexp_json_rendering (ococ lib/json.ml lineage),
precomputed registry/gate from Codex_config_pac_javascript_interpreter.
ococ has no redirect/retry executor, getaddrinfo ordering,
TLS alert/epoch machine, exact decimal expansion,
half-even fixed formatting, regex_lite renderer, ICU probe
generator or differential scan registry; those bodies new.
照抄登记: errno/EAI/AI_*/poll/GRND flag numeric values,
TLS alert codes, redirect status set + 10-hop cap, retry
statuses, upstream endpoint/constant values already in
earlier modules unchanged; values live in code only.

Self-checks: +3 in codex_config_test.ml (compile-checked
only, per instruction).  Build sanity only: dune build
-j 2 (separate --build-dir ~/.cache/occx-config-r17,
TMPDIR under ~/.cache) codex_config.cma +
codex_config_test.exe OK.  No network testing, no
login/dialogue testing, per hard instruction.
No git commit/push.

Remaining long tail: real socket/TLS/CFNetwork/WinHTTP
syscalls and OS entropy behind the injected surfaces
(provider/http tracks, online pass; decision layer here);
pending goldens r17-* (libzstd bytes, RFC 8032 vectors,
ICU Unicode version, ryu/zmij + regex_lite span
byte-verification, platform behaviour, machine CT);
differential scan execution itself (48 surfaces below).

## Differential scan registry (round 17, registration only)

For the post-hard-rule differential loop (lion method:
scan differences vs the original, fix item by item,
rescan, repeat).  Upstream baseline 52baeae; oracle
binary codex-cli 0.164.0-alpha.9 predates it, so skew
is classified per CONTRACT.md section 7 (version-skew
known diffs registered, never roll the spec back;
version-independent diffs fixed immediately).  Methods:
oracle 字节 = byte-diff stdout/stderr/exit vs oracle;
PTY = pty screen capture; mock SSE = local mock
Responses/backend replay; 状态对比 = filesystem/state
tree compare; crate golden = capture pinned crate
output; 平台捕获 = capture on macOS/Windows.
Code mirror: differential_scan_registry in
codex_config_differential_scan.ml (48 entries).

| ID | 差异面 | 上游来源文件 | occx 对应模块 | 对拍方法 | 已知版本偏差 |
|---|---|---|---|---|---|
| cfg-01 | config discovery order + layer precedence | config/src/loader/mod.rs, config_layer_source.rs | Codex_config_layer_stack_state/Codex_config_loader | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-02 | config.toml decode (all fields, defaults) | config/src/config_toml.rs, types.rs, lib.rs | Codex_config_toml_types/Codex_config_toml_field_tables | oracle 字节 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-03 | strict config unknown-field diagnostics | config/src/strict_config.rs, diagnostics.rs | Codex_config_diagnostics | oracle 字节 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-04 | TOML parse errors (span, wording) | config/src/diagnostics.rs (toml crate) | Codex_toml/Codex_config_diagnostics | oracle 字节 | crate pin @52baeae Cargo.lock |
| cfg-05 | config write-back edits (comment preserving) | core/src/config/edit.rs, config/src/marketplace_edit.rs, plugin_edit.rs, mcp_edit.rs | Codex_toml_edit | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-06 | requirements composition + constraints | config/src/config_requirements.rs, constraint.rs, requirements_layers/* | Codex_config_requirements | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-07 | gateway enrollment + discovery resolution | config/src/requirements_layers/gateway.rs, config_server.rs, cloud-config/src/discovery.rs | Codex_config_requirements/Codex_config_cloud_bundle_delivery | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-08 | cloud config bundle fetch/cache/refresh | cloud-config/src/{service,cache,backend,bundle_loader}.rs | Codex_config_cloud_bundle_delivery/Codex_config_cloud_backend | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-09 | cloud bundle signature + key cache | plugin-archive-verification/src/*.rs | Codex_config_plugin_archive_download | crate golden | crate pin @52baeae Cargo.lock |
| cfg-10 | model provider info + gateway OAuth | model-provider-info/src/{lib,gateway_oauth,capabilities}.rs | Codex_config_model_provider | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-11 | endpoint URL validation (WHATWG/IDNA) | codex-http-client validate_endpoint_url (url/idna crates) | Codex_config_model_provider/Codex_config_idna | crate golden | crate pin @52baeae Cargo.lock |
| cfg-12 | ICU Unicode version vs 15.1 tables | idna_adapter 1.2.1 / icu_*_data 2.2.0 (Cargo.lock) | Codex_config_unicode/Codex_config_numeric_precision | crate golden | crate pin @52baeae Cargo.lock |
| cfg-13 | MCP server config + requirements regex | config/src/{mcp_types,mcp_requirements,mcp_ema}.rs | Codex_config_mcp | oracle 字节 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-14 | regex_lite error Display spans | regex-lite 0.1.8 (Cargo.lock) | Codex_config_mcp/Codex_config_numeric_precision | crate golden | crate pin @52baeae Cargo.lock |
| cfg-15 | permissions TOML + approval wording | config/src/{permissions_toml,permission_config}.rs | Codex_config_permissions | PTY | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-16 | project trust discovery + denylist strip | config/src/{project_trust,loader/project_discovery}.rs | Codex_config_layer_stack_state/Codex_config_path_and_shell_env | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-17 | profile-v2 migration + selector | config/src/profile_toml.rs, loader/mod.rs | Codex_config_path_and_shell_env/Codex_config_toml_types | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-18 | shell environment policy expansion | config/src/shell_environment_policy.rs | Codex_config_toml_types/Codex_config_path_and_shell_env | 状态对比 | none known |
| cfg-19 | thread config proto + remote (gRPC framing) | config/src/thread_config/{remote.rs,proto/*} | Codex_config_thread_scoped_config | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-20 | config JSON schema generation | config/src/schema.rs, config-schema/src/main.rs, core/config.schema.json | Codex_config_schema/Codex_config_schemars_generator | oracle 字节 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-21 | JSON Schema validation (pattern/format) | core/config.schema.json (draft-07 subset) | Codex_config_http_transport_decisions/Codex_config_ecma_regexp_json_rendering | crate golden | crate pin @52baeae Cargo.lock |
| cfg-22 | serde_json decode errors + float digits | serde_json 1.0.157 / zmij 1.0.19 (Cargo.lock) | Codex_config_auth_claims_proxy_routing/Codex_config_ecma_regexp_json_rendering/Codex_config_numeric_precision | crate golden | crate pin @52baeae Cargo.lock |
| cfg-23 | IndexMap preserve_order object order | serde_json preserve_order + indexmap 2.14.0 | Codex_config_ecma_regexp_json_rendering | crate golden | crate pin @52baeae Cargo.lock |
| cfg-24 | TUI config: keymap/theme/pet/status line | config/src/{tui_keymap,tui_effects,tui_rendering,workspace_announcements}.rs | Codex_config_tui | PTY | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-25 | extensions config (hooks/skills/guardian) | config/src/{hook_config,skills_config,guardian*,browser_use,computer_use,feature_policy}.rs | Codex_config_extensions | oracle 字节 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-26 | auth policy + login method constraints | config/src/auth_policy.rs | Codex_config_extensions/Codex_config_requirements | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-27 | JWT claims parsing (ChatGPT token) | login/src/token_data.rs, protocol/src/auth.rs | Codex_config_auth_claims_proxy_routing | crate golden | none known |
| cfg-28 | proxy routing env/NO_PROXY/PAC list | http-client/src/outbound_proxy.rs | Codex_config_auth_claims_proxy_routing/Codex_config_http_transport_decisions | 状态对比 | none known |
| cfg-29 | PAC interpreter + helpers | http-client/src/outbound_proxy/{macos,windows}.rs | Codex_config_pac_javascript_interpreter/Codex_config_pac_host_objects | 平台捕获 | 平台行为, Linux oracle 不可定 |
| cfg-30 | CFNetwork / WinHTTP resolver behaviour | http-client/src/outbound_proxy/{macos,windows}.rs | Codex_config_http_transport_decisions/Codex_config_platform_proxy_execution | 平台捕获 | 平台行为, Linux oracle 不可定 |
| cfg-31 | HTTP transport errors/redirects/Retry-After | http-client/src/{transport,route_aware_redirect,retry_after,error}.rs | Codex_config_http_transport_decisions/Codex_config_socket_decisions | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-32 | route-aware pool + network policy permits | http-client/src/{route_aware_client_pool,network_policy,request_draft}.rs | Codex_config_route_aware_client_pool | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-33 | TLS handshake/record/alerts + fallback | http-client/src/{client_tls,tls_backend_fallback,custom_ca,native_roots}.rs (rustls 0.23.46) | Codex_config_tls_crypto/Codex_config_tls_public_key/Codex_config_socket_decisions | mock SSE | crate pin @52baeae Cargo.lock |
| cfg-34 | zstd frame encode bytes (level 3/dict/COVER) | zstd 0.13.3 / zstd-sys 2.2.0+zstd.1.6.0 (Cargo.lock) | Codex_config_zstd_encoder/Codex_config_zstd_cover_trainer | crate golden | crate pin @52baeae Cargo.lock |
| cfg-35 | zstd decode (dictionary/LDM/checksum) | zstd 0.13.3 (Cargo.lock) | Codex_config_zstd_frame_codec/Codex_config_zstd_dictionary | crate golden | crate pin @52baeae Cargo.lock |
| cfg-36 | Ed448/X448/P-521 verify + RFC 8032 vectors | ring 0.17.14 / aws-lc-rs 1.18.1 (Cargo.lock) | Codex_config_secp521_x448_ed448/Codex_config_ed448_variants | crate golden | crate pin @52baeae Cargo.lock |
| cfg-37 | Statsig bootstrap request/outcome | backend-client/src/client/statsig.rs | Codex_config_execution_fold | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-38 | backend config bundle/accounts/settings | backend-client/src/{client,types}.rs, codex-backend-openapi-models | Codex_config_cloud_backend | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-39 | cloud-client environments/prewarm | cloud-client/src/{environments,prewarm,types}.rs | Codex_config_cloud_backend | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-40 | config path resolution (native boundary) | config/src/path_context.rs, utils/absolute-path | Codex_config_path_and_shell_env | 状态对比 | none known |
| cfg-41 | macOS managed preferences (MDM layer) | config/src/loader/macos.rs | Codex_config_layer_stack_state/Codex_config_platform_proxy_execution | 平台捕获 | 平台行为, Linux oracle 不可定 |
| cfg-42 | Windows registry/ACL/owner probes | config/src/loader/windows.rs | Codex_config_layer_stack_state/Codex_config_callback_boundaries | 平台捕获 | 平台行为, Linux oracle 不可定 |
| cfg-43 | keyring/credential store error mapping | config/src/mcp_header_helper.rs + credential store | Codex_config_callback_boundaries/Codex_config_mcp | 平台捕获 | 平台行为, Linux oracle 不可定 |
| cfg-44 | ECMA-262 pattern (schema pattern keyword) | draft-07 pattern via ECMA-262 RegExp | Codex_config_ecma_regexp_json_rendering/Codex_config_pac_javascript_interpreter | crate golden | crate pin @52baeae Cargo.lock |
| cfg-45 | RGI_Emoji membership (v-flag classes) | UTS #51 Unicode 15.1 sequence list | Codex_config_emoji_rgi | crate golden | crate pin @52baeae Cargo.lock |
| cfg-46 | live syscall layer (errno/connect/DNS) | http-client transport over std::net (Linux) | Codex_config_socket_decisions | 状态对比 | none known |
| cfg-47 | entropy consumers + getrandom failure | getrandom 0.2.17/0.3.4/0.4.2, ring 0.17.14 | Codex_config_execution_fold/Codex_config_socket_decisions | 状态对比 | crate pin @52baeae Cargo.lock |
| cfg-48 | machine constant-time structure | ring 0.17.14 / aws-lc-rs 1.18.1 bodies | Codex_config_constant_time/Codex_config_complete_formula_ct | crate golden | crate pin @52baeae Cargo.lock |

Method census (48 total): PTY 2, crate golden 14, mock SSE 11, oracle 字节 6, 平台捕获 5, 状态对比 10.

## Round 18 T1: windows proxy auth本体 / CA probe / fingerprint精度 / goldens + 扫描扩充

New modules (each <=2000 lines, registered last in dune in
order): codex_config_windows_proxy_auth.ml (798),
codex_config_fingerprint_precision.ml (692),
codex_config_scan_proxy_fingerprint.ml (551).  Closing the round-17
remaining long tail on the semantic side where upstream
source exists locally; per-module checklists live in-code
(live18_coverage, precision18_coverage, goldens18_coverage).

- [x] Live execution本体 (http-client/src/windows_proxy_auth.rs
  282 + windows_proxy_auth/pipe.rs 121, previously only a
  plan note in Codex_config_ecma_regexp_json_rendering): can_authenticate_route
  gate (Proxy route + https target + parseable proxy),
  parse_proxy_url guards (http/https scheme, empty username,
  no password incl. empty), invalid_proxy InvalidInput
  wording, curl option sequence in upstream order (proxy to
  local listener, resolve entry keeping the real proxy host
  for the HTTP/<host> identity, noproxy "", target URL,
  tunnel + connect-only, empty proxy credentials, Auth
  gssnegotiate+ntlm, progress cancellation), open_socket
  handler (bind 127.0.0.1:0, readiness clone, expected_peer,
  any failure = None), authentication select fold
  (expected-peer accept gate, poisoned-lock wording,
  reconnect shutdown of earlier jobs, join completions
  ignored), per-connection job (selected by curl local port,
  shutdown to-curl only, copy pair try_join), authenticated
  selection (send_replace, first Some halves, verbatim
  exhaustion/readiness errors), prefix drain (8192 buffer,
  Again -> readable wait -> WouldBlock mapping, Cursor
  prefix chain), connect_to_proxy (domain/IPv4/IPv6 host,
  port_or_known_default, set_nodelay, HTTPS-proxy TLS
  Default/Custom + ServerName failure = invalid_proxy),
  named-pipe adapter (NEXT_PIPE counter, pipe path format,
  first-instance + reject-remote options, prepare-next-
  before-serve, first-upstream reuse vs reconnect,
  copy_bidirectional, debug-log wording, Drop abort,
  connect_with_timeout TimedOut wording, pipe TLS selection
  with io::Error::other parse failure).
- [x] custom_ca_probe binary (http-client/src/bin/
  custom_ca_probe.rs 100, previously untranscribed): env
  names copied 1:1, env::var vs var_os distinction
  (non-UTF8 proxy/url = absent, TLS13 presence counts),
  5s timeout iff target URL, min TLS 1.3 switch, proxy vs
  subprocess-tests client branch + verbatim error wordings,
  POST shape (content type + fixed grant body copied),
  status-before-body verdict wordings, runtime/main exit
  codes and ok output.
- [x] 精度边角 (config/src/fingerprint.rs, key_aliases.rs,
  host_name.rs): precise canonical JSON for
  version_for_toml (toml->serde_json conversion: datetime
  private-key map, non-finite float = null, zmij/ryu
  shortest float via Codex_config_ecma_regexp_json_rendering, serde_json
  escape table incl. b/f, sort_all_objects byte order,
  last-wins dedup) + divergence classifier vs the earlier
  Codex_config_layer_stack_state body (float/datetime/escape);
  record_origins exact (include gate, array index paths,
  structured-toggle double recording only for guardianv2 /
  network_proxy / send_message_to_user_async);
  key-alias normalization exact (remove-first drop when
  destination parent is non-table or canonical present,
  preserve_order append, base-only overlay-reached variant);
  host_name exact (Unicode White_Space trim via transcribed
  tables, all trailing dots stripped, ASCII-only lowercase,
  from_utf8_lossy maximal-subpart U+FFFD, FQDN candidate
  rule, unix canonname find_map / windows
  PhysicalDnsFullyQualified / other-platform fallback order,
  LazyLock cache shape).
- [x] Crate goldens语义 r18: 11 computed (proxy-auth gate,
  curl plan, auth-loop fold, prefix drain, pipe adapter,
  CA probe, fingerprint canonical, record_origins, key
  aliases, host name, scan expansion) + 8 pending
  differentials (Windows Negotiate/NTLM, pipe lifecycle,
  toml Datetime Display, fingerprint bytes, host-name
  platform, CA probe live, curl setter errors, ryu/zmij
  bytes), each pending mapped to a scan-registry id;
  pending never passes.
- [x] Differential scan registry expansion: cfg-49..cfg-72
  (24 new surfaces, table below; code mirror
  differential_scan_expansion_r18 in
  codex_config_scan_proxy_fingerprint.ml, merged registry 72 entries
  validated unique/non-empty).  Registration only, no
  comparison executed.

Reuse (copy-style, not linked; config links only unix/str):
route/407 decision shape from Codex_config_ecma_regexp_json_rendering, SHA-256
from Codex_config_layer_stack_state, ryu/zmij digits from
Codex_config_ecma_regexp_json_rendering (ococ lib/json.ml lineage), structured
toggle field + alias table from Codex_config_merge, Unicode
White_Space from Codex_config_unicode, registry types from
Codex_config_differential_scan, precomputed gate from
Codex_config_pac_javascript_interpreter.  ococ has no Windows proxy
Negotiate/NTLM auth, named-pipe adapter, custom-CA probe,
config fingerprint/origins/key-alias/FQDN bodies; those are
new, transcribed from upstream.  照抄登记: curl Auth flags,
resolve-entry and pipe-path formats, probe env names /
timeout / POST body / expected body, invalid-proxy and
timeout wordings, toml private datetime key, toggle leaf
names; values live in code only, none in this report beyond
names already in upstream source.

Self-checks: +3 in codex_config_test.ml (compile-checked
only, per instruction).  Build sanity only: dune build
-j 2 (separate --build-dir ~/.cache/occx-config-r18,
TMPDIR under ~/.cache) codex_config.cma +
codex_config_test.exe OK.  No network testing, no
login/dialogue testing, per hard instruction.
No git commit/push.

Remaining long tail: real libcurl/SSPI + named-pipe OS
behaviour and getaddrinfo/computer-name platform calls
behind the injected surfaces (Windows/macOS capture);
toml Datetime Display normalization spellings and
fingerprint byte identity (crate/oracle capture);
integrator swap of Codex_config_layer_stack_state canonical_json /
origins / host_name call sites to the precise r18 bodies;
pending goldens r18-*; differential scan execution itself
(72 surfaces: cfg-01..cfg-48 above + cfg-49..cfg-72 below).

### Differential scan registry expansion (round 18, registration only)

| ID | 差异面 | 上游来源文件 | occx 对应模块 | 对拍方法 | 已知版本偏差 |
|---|---|---|---|---|---|
| cfg-49 | windows proxy CONNECT 407 auth (Negotiate/NTLM) | http-client/src/windows_proxy_auth.rs | Codex_config_windows_proxy_auth | 平台捕获 | 平台行为, Linux oracle 不可定 |
| cfg-50 | custom CA probe binary env/exit behaviour | http-client/src/bin/custom_ca_probe.rs, custom_ca.rs | Codex_config_windows_proxy_auth | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-51 | toml Datetime Display normalization in fingerprint | config/src/fingerprint.rs (toml crate Datetime) | Codex_config_fingerprint_precision | crate golden | crate pin @52baeae Cargo.lock |
| cfg-52 | config version fingerprint canonical JSON bytes | config/src/fingerprint.rs, state.rs | Codex_config_fingerprint_precision/Codex_config_layer_stack_state | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-53 | host name FQDN resolution + normalization | config/src/host_name.rs | Codex_config_fingerprint_precision/Codex_config_layer_stack_state | 平台捕获 | 平台行为, Linux oracle 不可定 |
| cfg-54 | config origins map incl. structured toggles | config/src/fingerprint.rs record_origins, merge.rs | Codex_config_fingerprint_precision/Codex_config_merge | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-55 | key alias normalization + base-only variant | config/src/key_aliases.rs | Codex_config_fingerprint_precision/Codex_config_merge | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-56 | windows proxy named-pipe adapter lifecycle | http-client/src/windows_proxy_auth/pipe.rs | Codex_config_windows_proxy_auth | 平台捕获 | 平台行为, Linux oracle 不可定 |
| cfg-57 | application + storage requirements | config/src/application_requirements.rs, application_storage_requirements.rs | Codex_config_requirements | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-58 | browser/computer-use + in-app browser requirements | config/src/browser_computer_use_requirements.rs, in_app_browser_requirements.rs, browser_use.rs, computer_use.rs | Codex_config_requirements/Codex_config_extensions | oracle 字节 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-59 | filesystem constraints + permission profiles | config/src/filesystem_constraints.rs, permission_config.rs | Codex_config_requirements/Codex_config_permissions | PTY | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-60 | OTel requirements exact merge + headers helper | config/src/config_requirements.rs (otel), requirements_layers/* | Codex_config_requirements | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-61 | network requirements domains + header injections | config/src/requirements_layers/network.rs | Codex_config_requirements | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-62 | credential file requirements + profile rename | config/src/requirements_layers/* (credentials) | Codex_config_requirements | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-63 | marketplace/plugin/mcp edit write-back details | config/src/marketplace_edit.rs, plugin_edit.rs, mcp_edit.rs | Codex_toml_edit | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-64 | TUI keymap chords + mouse scroll + announcements | config/src/tui_keymap.rs, tui_mouse_scroll.rs, workspace_announcements.rs | Codex_config_tui | PTY | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-65 | guardian policy + feature policy constraints | config/src/guardian.rs, guardian_policy.rs, feature_policy.rs | Codex_config_extensions | oracle 字节 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-66 | skills config + hooks composition conflicts | config/src/skills_config.rs, hook_config.rs, requirements_layers/hooks.rs | Codex_config_extensions/Codex_config_requirements | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-67 | cloud config metrics tags + validation errors | cloud-config/src/metrics.rs, validation.rs | Codex_config_cloud_bundle_delivery | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-68 | config-server source identity + cache namespace | config/src/config_server.rs, cloud-config/src/config_server.rs, config_source.rs | Codex_config_cloud_bundle_delivery | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-69 | MCP header helper + EMA cancellation | config/src/mcp_header_helper.rs, mcp_ema.rs, mcp_ema_cancellation.rs | Codex_config_mcp | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-70 | model provider defaults + requirements fallback | config/src/model_provider_defaults.rs, model_provider_requirements.rs | Codex_config_model_provider | oracle 字节 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-71 | exec policy requirements rules composition | config/src/requirements_exec_policy.rs, requirements_layers/rules.rs | Codex_config_requirements | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-72 | codex-home symlink + project root markers | config/src/codex_home_symlink.rs, project_root_markers.rs, loader/project_discovery.rs | Codex_config_layer_stack_state | 状态对比 | none known |

Method census (72 total): PTY 4, crate golden 15, mock SSE 14, oracle 字节 9, 平台捕获 8, 状态对比 22.

## Round 19 T1: toml Datetime本体 / custom_ca+native_roots本体 / goldens + 扫描扩充

New modules (each <=2000 lines, registered last in dune in
order): codex_config_toml_datetime.ml (701),
codex_config_custom_ca_native_roots.ml (881),
codex_config_scan_datetime_ca.ml (566).  Closing the round-18
remaining long tail on the semantic side where upstream
source exists locally; per-module checklists live in-code
(datetime19_coverage, live19_coverage, goldens19_coverage).

- [x] toml Datetime本体 (toml crate Datetime as used by
  config/src/fingerprint.rs; round 18 kept the source
  token verbatim in the private-key map and only flagged
  normalization): full parse of offset/local date-time,
  local date, local time (T/t/space separator, mandatory
  seconds, leap second rejected, Gregorian leap rule and
  month lengths, hour/minute/second and offset ranges),
  fractional seconds stored as nanoseconds (right-pad,
  truncate past 9 digits, no rounding), Display
  normalization (uppercase T/Z, fraction omitted at zero
  else trailing zeros trimmed, numeric zero offset stays
  +00:00 because Offset::Z is distinct from
  Offset::Custom(0)), Ord/equality (Z vs +00:00 unequal),
  days-from-civil/civil-from-days/weekday, offset
  date-time Unix seconds + same-instant reading, and
  canonical_json19/version_for_toml19 re-issued over the
  Display string so spelling variants fingerprint
  identically upstream-style; divergence classifier vs
  the round-18 token-verbatim bytes.
- [x] custom_ca.rs 本体 (836 incl. tests; previously only
  the probe binary + effects plan summary): PEM section
  iterator with SectionKind classification, base64 body
  decode (invalid byte/padding/length errors, RFC1421
  header lines fail decode), mismatched/missing END
  errors, outside text ignored; NormalizedPem substring
  trigger (comment mention flips the branch) + label
  rewrite + trusted-only DER trim; der_item_length exact
  (short/long form, indefinite 0x80 rejected, unbounded
  length-octet count with checked mul/add, past-input
  rejected; effects body capped count at 4);
  parse_certificates fold (CRL ignored with exactly one
  info log, malformed CRL bails before classification,
  other kinds skipped, zero certs = NoItemsFound detail,
  read failure = ReadCaFile kind preserved);
  load_certificates log wrap; reqwest fold (use_rustls_tls
  only with bundle, 1-based register index, build
  branches, subprocess-tests no_proxy variant); rustls
  fold (native roots + bundle, maybe_ None without bundle
  vs always_ builds, enable_sni/no-client-auth shape).
- [x] native_roots.rs 本体 (113): SSL_CERT_FILE/
  SSL_CERT_DIR presence (empty counts) forces fresh read,
  otherwise Weak/OnceLock coalescing of overlapping loads
  with later callers reloading, poisoned mutex recovered
  via into_inner, load errors warn count-only, parsable-
  only registration; macOS PlatformTrust three domains
  (user 0/admin 1/system 2) compared separately,
  errSecNoTrustSettings -25263 = empty domain, other
  failure = None snapshot.
- [x] Crate goldens语义 r19: 11 computed (datetime parse,
  display, calendar, fingerprint v19, PEM sections,
  trusted normalization, DER length, CA fold,
  registration folds, native-roots loader, scan
  expansion) + 8 pending differentials (fraction
  grouping, offset Ord, pem error Display, registration
  verdicts, native roots platform, fingerprint datetime
  bytes, trusted comment trigger, loader platform
  layers), each pending mapped to a scan-registry id;
  pending never passes.
- [x] Differential scan registry expansion: cfg-73..cfg-96
  (24 new surfaces, table below; code mirror
  differential_scan_expansion_r19 in
  codex_config_scan_datetime_ca.ml, merged registry 96 entries
  validated unique/non-empty).  Registration only, no
  comparison executed.

Reuse (copy-style, not linked; config links only unix/str):
canonical escape/sort/dedup + private datetime key +
lossy UTF-8 from Codex_config_fingerprint_precision, SHA-256 from
Codex_config_layer_stack_state, ryu/zmij digits from
Codex_config_ecma_regexp_json_rendering (ococ lib/json.ml lineage), env
names/hint/bundle selection/error Display from
Codex_config_ecma_regexp_json_rendering, registry types from
Codex_config_differential_scan + merged registry from
Codex_config_scan_proxy_fingerprint, precomputed gate from
Codex_config_pac_javascript_interpreter.  ococ has no toml Datetime
parse/Display, PEM section iterator, DER trim, custom-CA
registration fold or native-roots coalescing loader;
those are new, transcribed from upstream.  照抄登记:
private datetime key, env names, hint, error/log
wordings, PEM labels, DER detail string, trust domain
numbers; values live in code only.

Self-checks: +3 in codex_config_test.ml (compile-checked
only by integrator, per instruction: no build this
round).  No network testing, no login/dialogue testing,
no debugging, per hard instruction.  No git commit/push.

Remaining long tail: real reqwest/rustls registration
verdicts + native root contents + SecTrustSettings
bytes (platform capture); pinned-crate Datetime
fraction grouping / Offset Ord / pem::Error Display
(crate goldens); integrator swap of
Codex_config_fingerprint_precision canonical and
Codex_config_ecma_regexp_json_rendering pem_blocks/der_first_item_length
call sites to the r19 bodies; pending goldens r19-*;
differential scan execution itself (96 surfaces:
cfg-01..cfg-72 above + cfg-73..cfg-96 below).

### Differential scan registry expansion (round 19, registration only)

| ID | 差异面 | 上游来源文件 | occx 对应模块 | 对拍方法 | 已知版本偏差 |
|---|---|---|---|---|---|
| cfg-73 | toml Datetime fractional Display grouping | config/src/fingerprint.rs (toml crate Datetime) | Codex_config_toml_datetime | crate golden | crate pin @52baeae Cargo.lock |
| cfg-74 | toml Datetime Offset Ord + equality | config/src/fingerprint.rs (toml crate Datetime) | Codex_config_toml_datetime | crate golden | crate pin @52baeae Cargo.lock |
| cfg-75 | rustls-pki-types pem::Error Display | http-client/src/custom_ca.rs (rustls-pki-types pem) | Codex_config_custom_ca_native_roots | crate golden | crate pin @52baeae Cargo.lock |
| cfg-76 | custom CA certificate registration verdicts | http-client/src/custom_ca.rs | Codex_config_custom_ca_native_roots | 平台捕获 | 平台行为, Linux oracle 不可定 |
| cfg-77 | native roots store + macOS PlatformTrust bytes | http-client/src/native_roots.rs | Codex_config_custom_ca_native_roots | 平台捕获 | 平台行为, Linux oracle 不可定 |
| cfg-78 | config diagnostics rendering + spans | config/src/diagnostics.rs, loader/diagnostics_tests.rs | Codex_config_diagnostics | oracle 字节 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-79 | strict config unknown-field errors | config/src/strict_config.rs | Codex_config_loader | oracle 字节 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-80 | config constraint checking + messages | config/src/constraint.rs | Codex_config_requirements | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-81 | config overrides application order | config/src/overrides.rs | Codex_config_merge | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-82 | loader local/managed layer selection | config/src/loader/local.rs, loader/managed_requirements.rs, loader/layer_io.rs | Codex_config_loader | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-83 | loader macOS/Windows platform layers | config/src/loader/macos.rs, loader/windows.rs | Codex_config_loader | 平台捕获 | 平台行为, Linux oracle 不可定 |
| cfg-84 | requirements gateway layer composition | config/src/requirements_layers/gateway.rs | Codex_config_requirements | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-85 | requirements layer stack merge order | config/src/requirements_layers/stack.rs, layer.rs, models.rs | Codex_config_requirements | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-86 | cloud config discovery + source choice | cloud-config/src/discovery.rs, config_source.rs | Codex_config_cloud_bundle_delivery | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-87 | cloud config cache read/write shape | cloud-config/src/cache.rs | Codex_config_cloud_bundle_delivery | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-88 | cloud bundle loader fetch + fallback | cloud-config/src/bundle_loader.rs, backend.rs, service.rs | Codex_config_cloud_backend | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-89 | config-schema generator output | config-schema/src/main.rs, config/src/schema.rs | Codex_config_schema | crate golden | crate pin @52baeae Cargo.lock |
| cfg-90 | chatgpt hosts + routing affinity | http-client/src/chatgpt_hosts.rs, chatgpt_routing_affinity.rs, chatgpt_cloudflare_cookies.rs | Codex_config_auth_claims_proxy_routing | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-91 | openai endpoints + default headers | http-client/src/openai_endpoints.rs, openai_headers.rs | Codex_config_auth_claims_proxy_routing | mock SSE | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-92 | header map construction + casing | http-client/src/header_map.rs | Codex_config_http_transport_decisions | crate golden | crate pin @52baeae Cargo.lock |
| cfg-93 | transport error taxonomy + Display | http-client/src/error.rs, transport.rs | Codex_config_http_transport_decisions | oracle 字节 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-94 | client builder defaults + TLS config | http-client/src/client_builder.rs, client.rs, client_tls.rs | Codex_config_ecma_regexp_json_rendering | 状态对比 | oracle 0.164.0-alpha.9 < source 52baeae |
| cfg-95 | TLS backend fallback decision | http-client/src/tls_backend_fallback.rs, windows_tls.rs | Codex_config_ecma_regexp_json_rendering | 平台捕获 | 平台行为, Linux oracle 不可定 |
| cfg-96 | route-aware client pool reuse keys | http-client/src/route_aware_client_pool.rs | Codex_config_route_aware_client_pool | 平台捕获 | 平台行为, Linux oracle 不可定 |

Method census (96 total): PTY 4, crate golden 20, mock SSE 18, oracle 字节 12, 平台捕获 13, 状态对比 29.

## Round 20 T1: headers-helper/codex-home/keyring本体 + diagnostics + goldens + 扫描扩充

New modules (each <=2000 lines, registered last in dune in
order): codex_config_diagnostics_gauges.ml (602),
codex_config_headers_helper_keyring.ml (758),
codex_config_scan_helper_keyring.ml (793).  Closing config-adjacent
crates earlier rounds only touched through injected shapes
or scan rows; per-module checklists live in-code
(precision20_coverage, live20_coverage, goldens20_coverage).

- [x] http-headers-helper本体 (lib.rs 193 + utils/process
  background_command): shell_command shapes (Windows COMSPEC
  var_os present-but-empty kept, /Q /D /C + quoted raw arg,
  CREATE_NO_WINDOW; unix sh -c), run fold (job created before
  spawn on Windows, pid-unavailable after spawn, stdin/stderr
  null, stdout piped, process_group(0), 10s timeout racing
  read+wait, take(64KiB+1) bound checked before wait,
  HelperProcess drop kill-group/terminate-job + start_kill on
  every path, no drop events on spawn failure),
  parse_headers (strict UTF-8, Unicode trim, wire-order
  string map, name -> value -> sensitive -> duplicate order,
  credential-free fixed error wordings).
- [x] codex-home instructions本体 (mod.rs 113): override
  before default, metadata/read gates with NotFound silent
  vs other-error warning asymmetry, non-file skip, lossy
  UTF-8 + Unicode trim, empty fallthrough, first non-empty
  immediate return; provider state (last-good retained only
  on warning-only refresh, confirmed absence clears,
  warnings once until disappear-and-return, intra-load
  duplicates once, poisoned mutex into_inner).
- [x] keyring-store residue (lib.rs 277, error_kind.rs 51,
  secret_service_read.rs 53): DefaultKeyringStore trace
  order (Entry::new failure = start trace only), NoEntry
  load/delete mapping, secret-service headless gate
  (DISPLAY/WAYLAND_DISPLAY non-empty, target=default,
  unlocked-then-locked, zero-item legacy pop, many-item
  Ambiguous construction), MockKeyringStore (account-keyed,
  service ignored, creation points, delete map removal
  after Ok incl. NoEntry-false, kept on error),
  CredentialStoreError Display/Debug/source hiding,
  classify chain walk (io -> Arc io -> native per node,
  Linux secret-service other falls through, Ambiguous/
  BadEncoding chain ends).
- [x] diagnostics本体 (lib.rs 210): gauge register-on-
  increment/track only (decrement never registers),
  wrapping u64 increment, saturating decrement, guard drop,
  snapshot sort by name, Linux statm field-2 pages x
  sysconf page size (filter >0, saturating mul, footprint
  None), macOS rusage resident+footprint, Windows working
  set, failure/other-platform id-only.
- [x] Precision: serde_json deserialize_map string-map
  scanner (wire order + exact duplicates, string-only
  entries, surrogate-pair rules, control-char/trailing-
  comma/trailing-data rejection, JSON ws vs caller Unicode
  trim so NBSP parses and BOM does not), ExitStatus Unix
  Display, HeaderMap Debug sensitive redaction shape.
- [x] Crate goldens语义 r20: 13 computed (helper command/
  run/parse, codex-home load/state, keyring default/secret-
  service/mock/error-surface, diagnostics gauges/process,
  string-map scanner, scan expansion) + 8 pending
  differentials (process lifetime, COMSPEC empty, header
  OWS, HeaderMap Debug bytes, ExitStatus windows, gauge
  equal-name order, secret-service decode, AGENTS path
  display), each pending mapped to a scan-registry id;
  pending never passes.
- [x] Differential scan registry expansion: cfg-97..cfg-120
  (24 new surfaces, table below with concrete command/
  input/expected per entry; code mirror
  differential_scan_expansion_r20 +
  differential_scan_detail_r20 in codex_config_scan_helper_keyring.ml,
  merged registry 120 entries validated unique/non-empty,
  detail completeness checked).  Registration only, no
  comparison executed.

Reuse (copy-style, not linked; config links only unix/str):
header validation from Codex_config_http_client_surface, rust_trim +
maximal-subpart lossy UTF-8 from Codex_config_fingerprint_precision,
strict UTF-8 from Codex_config_http_transport_decisions, keyring error type/
failure_reason/io-kind from Codex_config_callback_boundaries,
registry types from Codex_config_differential_scan + merged
registry from Codex_config_scan_datetime_ca, precomputed gate
from Codex_config_pac_javascript_interpreter.  ococ has no headers helper,
AGENTS.md home provider, keyring store or diagnostics
gauge registry; those bodies are new, transcribed from
upstream.  照抄登记: env/file names, timeout/size constants,
creation flag, trace labels, error/warning/Display
wordings; values live in code only.

Self-checks: +3 in codex_config_test.ml (compile-checked
only).  Build sanity only: dune build -j 2 (separate
--build-dir ~/.cache/occx-config-r20, TMPDIR=~/.cache/tmp)
codex_config.cma + codex_config_test.exe OK.  No network
testing, no login/dialogue testing, no debugging, per hard
instruction.  No git commit/push.

Remaining long tail: real process spawn/job-object/
process-group kill + tokio timeout race, secret-service
D-Bus decode_error/legacy matching, keyring crate
Entry::new validation + native Display, AGENTS.md path
display for non-UTF8/Windows home, HeaderValue OWS +
HeaderMap Debug byte shape, ExitStatus Windows/stopped
wording, sort_unstable equal-name gauge order (all
platform/crate capture, pending r20-*); differential scan
execution itself (120 surfaces: cfg-01..cfg-96 above +
cfg-97..cfg-120 below).

### Differential scan registry expansion (round 20, registration only)

| ID | 差异面 | 上游来源文件 | occx 对应模块 | 对拍方法 | 命令/输入 | 预期表面 |
|---|---|---|---|---|---|---|
| cfg-97 | headers helper shell command (unix) | http-headers-helper/src/lib.rs, utils/process/src/lib.rs | Codex_config_headers_helper_keyring | 状态对比 | strace execve; command=printf JSON | sh -c argv; x-test sensitive |
| cfg-98 | headers helper shell command (windows COMSPEC) | http-headers-helper/src/lib.rs, utils/process/src/lib.rs | Codex_config_headers_helper_keyring | 平台捕获 | COMSPEC absent/empty/custom | /Q /D /C quoted raw arg; CREATE_NO_WINDOW; empty kept |
| cfg-99 | headers helper run timeout + output bound | http-headers-helper/src/lib.rs | Codex_config_headers_helper_keyring | 状态对比 | sleep 11; 65536/65537 bytes; exit 3 | timeout/exceeds/accepted/status wordings |
| cfg-100 | headers helper parse + duplicate/sensitive | http-headers-helper/src/lib.rs, headers_helper_tests.rs | Codex_config_headers_helper_keyring | crate golden | dup case variants, bad name, CRLF value, [] | fixed wordings; no secret substring |
| cfg-101 | codex-home AGENTS.md candidate precedence | codex-home/src/instructions/mod.rs | Codex_config_headers_helper_keyring | 状态对比 | temp home override/default variants, invalid UTF-8 | first non-empty wins; lossy; source path |
| cfg-102 | codex-home warning retention + last-good | codex-home/src/instructions/mod.rs, tests.rs | Codex_config_headers_helper_keyring | 状态对比 | symlink loop load sequence loop/loop/removed/loop | warn once/suppress/silent/again; retention rule |
| cfg-103 | keyring default store trace + NoEntry | keyring-store/src/lib.rs | Codex_config_headers_helper_keyring | 状态对比 | tracing capture load/save/delete, Entry failure | trace sequence; Entry failure start only |
| cfg-104 | keyring secret-service headless gate | keyring-store/src/secret_service_read.rs | Codex_config_headers_helper_keyring | 平台捕获 | 0/1/2 items, DISPLAY set/unset/empty | direct vs fallback; legacy pop; Ambiguous count |
| cfg-105 | keyring mock store account keying | keyring-store/src/lib.rs (pub mod tests) | Codex_config_headers_helper_keyring | 状态对比 | save svc A, load svc B, delete, error arm | service ignored; removal/keep rules |
| cfg-106 | diagnostics gauge registry + snapshot sort | diagnostics/src/lib.rs, tests.rs | Codex_config_diagnostics_gauges | 状态对比 | dup names, decrement-fresh, guard drop | register once; saturate; sorted names |
| cfg-107 | diagnostics linux statm resident | diagnostics/src/lib.rs | Codex_config_diagnostics_gauges | 平台捕获 | snapshot vs statm field 2 + PAGESIZE | resident=pages*size; footprint None |
| cfg-108 | diagnostics macOS/Windows snapshot | diagnostics/src/lib.rs | Codex_config_diagnostics_gauges | 平台捕获 | macOS/Windows live snapshot | resident/footprint Some/None per platform |
| cfg-109 | serde_json string-map visitor | http-headers-helper/src/lib.rs (HeaderEntries) | Codex_config_diagnostics_gauges | crate golden | dup keys, trailing comma, lone surrogates, NBSP, BOM | wire-order entries or collapsed error |
| cfg-110 | ExitStatus Display in helper wording | http-headers-helper/src/lib.rs (std) | Codex_config_diagnostics_gauges | crate golden | exit 3; kill -9 self | exit code: 3 / signal: 9 (SIGKILL) |
| cfg-111 | HeaderMap Debug sensitive redaction | headers_helper_tests.rs (http crate) | Codex_config_diagnostics_gauges | crate golden | sensitive + plain header map | Sensitive redaction bytes |
| cfg-112 | config layer source display + ordering | config/src/config_layer_source.rs | Codex_config_layer_source | oracle 字节 | layered sources config dump | source labels + precedence |
| cfg-113 | profile TOML decode + selector errors | config/src/profile_toml.rs | Codex_config_toml_types | oracle 字节 | partial profile; absent selector | defaults + error wording |
| cfg-114 | workspace announcements rendering | config/src/workspace_announcements.rs | Codex_config_tui | PTY | TUI with announcements fixture | rendered text + dismissal |
| cfg-115 | tui effects/rendering/mouse-scroll gates | config/src/tui_effects.rs, tui_rendering.rs, tui_mouse_scroll.rs | Codex_config_tui | PTY | toggle values, scroll extremes | frame diffs + accepted ranges |
| cfg-116 | hook config decode + managed hooks | config/src/hook_config.rs, hooks_tests.rs | Codex_config_extensions | 状态对比 | hook fixtures, managed_dir twice | decoded hooks + conflict wording |
| cfg-117 | MCP EMA config + cancellation | config/src/mcp_ema.rs, mcp_ema_cancellation.rs | Codex_config_mcp | mock SSE | EMA endpoint cancel mid-stream | cancellation wording + terminal state |
| cfg-118 | cloud config validation wording | cloud-config/src/validation.rs, validation_tests.rs | Codex_config_cloud_bundle_delivery | mock SSE | malformed delivered fragments | validation error per rule |
| cfg-119 | gateway OAuth session store | model-provider-info/src/oauth_session.rs, gateway_oauth.rs | Codex_config_model_provider | mock SSE | store file/keyring, expired session | path, refresh decision, wording |
| cfg-120 | thread config remote auth + capabilities | config/src/thread_config/remote.rs | Codex_config_thread_scoped_config | mock SSE | capability/auth variants | wire fields + domain mapping |

Method census (120 total): PTY 6, crate golden 24, mock SSE 22, oracle 字节 14, 平台捕获 17, 状态对比 37.

## Round 21 T1: features本体 / feature_configs census / network-policy / sanitizer / install-context / model-facing-id + 扫描扩充

New modules (each <=2000 lines, registered last in dune in
order): codex_config_features_registry.ml (1092),
codex_config_feature_configs.ml (1787),
codex_config_scan_features.ml (805).  Closing
config-adjacent crates earlier rounds only touched
through schema generation, injected shapes or scan
rows; per-module checklists live in-code
(live21_coverage, precision21_coverage,
goldens21_coverage).

- [x] features本体 (lib.rs 3227 + legacy.rs 115 +
  feature_policy.rs 38 + runtime_auth.rs 31): Stage
  accessors (empty announcement = None), full FEATURES
  registry (265 specs id/key/stage/audience/default,
  enum declaration order kept for BTreeSet iteration,
  stage census under-development 116 / stable 88 /
  removed 53 / deprecated 4 / experimental 4 incl. the
  one platform-conditional arm, two non-literal
  defaults resolved from injected build facts),
  with_defaults (default && General audience),
  derived gates (service tier, apps-for-auth, plugin
  recommendations, persistent execution, image
  generation, legacy landlock), apply_map every
  special-key arm in upstream order (silent-ignored,
  record-and-continue, record-then-toggle, imagegenext
  shadowing, TuiAppServer never toggles, unknown-key
  warning), legacy_usage_notice all arms, 10 legacy
  aliases + log wording, FeaturesToml entries()
  (daemon_updates drop, typed fields over flatten map,
  guardian side entries), apply_toml send-message side
  fields, from_sources order + overrides + normalize,
  feature_for_key/canonical/toggle-field/known-key,
  FeaturePolicy allows/first_disallowed, RuntimeAuthMode.
- [x] feature_configs census (777 lines): 24 structs
  (field/type/required, deny_unknown_fields all) + 9
  enums with serde rename spellings, FeatureConfig
  enabled-field map (root_agent / experimental_mode /
  enabled / none), FeatureToml untagged enabled(),
  table unknown/missing checks, schemars constraint
  notes, guardian v2 custom deserializer validation
  order+wording (threshold, positive limit, seven
  100..=100000 token fields, recent-entries, entry<=
  total) and v3 shadow split sum (u8 overflow fails).
- [x] network-policy-types本体 (199): Environment
  NetworkPolicy camelCase serde shape (skip false/
  empty, null options, required keys), domain
  permission precedence + effective_entries (first-
  seen order, deny wins) + map-sorted wire, unix
  socket map, decision/source as_str tables,
  CredentialProviderConfig shape + auth spellings.
- [x] secrets sanitizer本体 (131): redact_secrets
  four passes in order (bearer, key, AWS id,
  assignment) and redact_command_history (whole-text
  gate, bearer/AWS pass, fast-path early return,
  URL-userinfo / token-prefix / assignment-to-EOL
  matcher with capture preservation) as hand scanners;
  regex Unicode boundary approximated at byte level.
- [x] install-context本体 (376): package layout arms
  (bin/resources/MacOS bundle/WinGet metadata),
  standalone-under-codex-home + macOS brew + other,
  env override precedence, rg/bundled-resource/host
  fallback chains, package manifest version gate,
  executable stamp match; filesystem facts injected,
  unix-separator path algebra.
- [x] environment-id + model-facing-id本体 (37+386):
  pair/registered/model ids (env prefix, padded
  digits, exact-width case-insensitive parse),
  generator (BLAKE3 seed derivation, pool walk,
  four-round Feistel + cycle-walking, wrapping
  ordinal), snapshot/restore/id_at RestoreError
  wording, ModelIdMap lookup/get_or_assign; BLAKE3
  single-chunk本体 with XOF.
- [x] Crate goldens语义 r21: 13 computed (registry
  census, defaults, apply_map arms, entries/sources,
  legacy notices, config census, guardian validation,
  network policy, sanitizer, install context,
  blake3/model-id, model-id map, scan expansion) + 8
  pending differentials (oracle census skew, cfg arms
  platform, guardian decode path, sanitizer unicode +
  matcher backtracking, install windows paths, model
  id sequence, semver manifest), each pending mapped
  to a scan-registry id; pending never passes.
- [x] Differential scan registry expansion:
  cfg-121..cfg-144 (24 new surfaces, table below with
  concrete command/input/expected per entry; code
  mirror differential_scan_expansion_r21 +
  differential_scan_detail_r21 in
  codex_config_scan_features.ml, merged registry 144
  entries validated unique/non-empty, detail
  completeness checked).  Registration only, no
  comparison executed.

Reuse (copy-style, not linked; config links only
unix/str): sorted-map/set ordering style from
Codex_config_merge, [features] census style from
Codex_config_toml_field_tables, redaction shape from
Codex_config_headers_helper_keyring, path algebra from
Codex_config_path_and_shell_env, registry types/validation from
Codex_config_differential_scan, merged registry from
Codex_config_scan_helper_keyring, precomputed gate from
Codex_config_pac_javascript_interpreter.  ococ has no feature registry,
typed feature-config census, network policy types,
secret sanitizer, install-context classifier,
model-facing ID generator or BLAKE3; those bodies are
new, transcribed from upstream.  照抄登记: feature
keys/stage strings/aliases, deprecation and validation
wordings, serde key spellings, redaction patterns and
replacement text, directory/file/env names, ID
prefixes and error wordings, compile-time default
arms; values live in code only.

Self-checks: +3 in codex_config_test.ml (compile-checked
only).  Build sanity only: dune build -j 2 (separate
--build-dir ~/.cache/occx-config-r21, TMPDIR=~/.cache/tmp)
codex_config.cma + codex_config_test.exe OK.  No network
testing, no login/dialogue testing, no debugging, per hard
instruction.  No git commit/push.

Remaining long tail: oracle-vs-52baeae registry skew
classification, cfg stage/default arms on real
platforms, serde/toml decode path prefixes on guardian
custom errors, regex-crate Unicode boundary/fold +
matcher backtracking byte shape, install-context
Windows separators/canonicalize + semver prerelease
detail, model-facing-id sequence vs pinned crate,
feature_configs per-field TOML value decode (census +
table checks here), BLAKE3 multi-chunk (unreachable
from model-facing-id), experimental menu rendering
(TUI track), statsig gate evaluation (provider track;
all platform/crate capture, pending r21-*); differential
scan execution itself (144 surfaces: cfg-01..cfg-120
above + cfg-121..cfg-144 below).

### Differential scan registry expansion (round 21, registration only)

| ID | 差异面 | 上游来源文件 | occx 对应模块 | 对拍方法 | 命令/输入 | 预期表面 |
|---|---|---|---|---|---|---|
| cfg-121 | features registry census + defaults | features/src/lib.rs (FEATURES) | Codex_config_features_registry | oracle 字节 | oracle config dump with empty [features]; default config; --enable/--disable probes per key | 265 keys, stage/default per registry, enum order |
| cfg-122 | features apply_map special-key arms | features/src/lib.rs (apply_map) | Codex_config_features_registry | 状态对比 | oracle with [features] special keys; silent, record-continue, record-toggle, unknown keys | toggle state + legacy usage records per arm |
| cfg-123 | legacy feature aliases + notices | features/src/legacy.rs, lib.rs (legacy_usage_notice) | Codex_config_features_registry | oracle 字节 | oracle with legacy alias keys; each of 10 aliases true/false | canonical toggle + deprecation summary/details |
| cfg-124 | FeaturesToml entries + from_sources order | features/src/lib.rs (entries, from_sources) | Codex_config_features_registry | 状态对比 | oracle base+profile feature tables; typed tables over flatten entries, daemon_updates key | entries merge order, profile wins, normalize |
| cfg-125 | experimental menu stage strings | features/src/lib.rs (Stage) | Codex_config_features_registry | PTY | PTY /experimental menu; experimental-stage features present | menu name/description, announcement or none |
| cfg-126 | platform-conditional stage + windows default | features/src/lib.rs (cfg arms) | Codex_config_features_registry | 平台捕获 | windows/macos/linux oracle feature dump; prevent-idle-sleep stage, secret-auth-storage default | stage/default flip exactly on cfg arms |
| cfg-127 | feature_configs typed table decode | features/src/feature_configs.rs | Codex_config_feature_configs | crate golden | pinned serde/toml decode of typed tables; each struct: valid, unknown field, missing required | decode or unknown/missing field wording |
| cfg-128 | guardian v2/v3 custom deserializer errors | features/src/feature_configs.rs | Codex_config_feature_configs | crate golden | pinned decode guardianv2/guardianv3 tables; threshold, token bounds, entry>total, split sums | custom error wording in validation order |
| cfg-129 | network policy types serde shape | network-policy-types/src/lib.rs | Codex_config_feature_configs | crate golden | pinned serde_json round-trip policy; all fields, false/empty skip arms, null options | camelCase keys, skip rules, required keys |
| cfg-130 | network domain effective entries precedence | network-policy-types/src/lib.rs | Codex_config_feature_configs | 状态对比 | harness effective_entries duplicates; allow/deny/none duplicates in mixed order | first-seen order, deny wins, map-sorted wire |
| cfg-131 | secrets redact_secrets patterns | secrets/src/sanitizer.rs | Codex_config_feature_configs | crate golden | pinned regex crate redact_secrets; bearer/key/aws/assignment positives and near-misses | redacted text byte-exact, order of passes |
| cfg-132 | secrets redact_command_history gate + matcher | secrets/src/sanitizer.rs | Codex_config_feature_configs | crate golden | pinned regex crate redact_command_history; gate triggers, url userinfo, token prefixes, env lines | whole-text vs per-match redaction bytes |
| cfg-133 | install-context package layout arms | install-context/src/lib.rs | Codex_config_feature_configs | 状态对比 | temp package trees + oracle rg/host lookup; bin/resources/MacOS layouts, missing metadata | layout recognized or none per arm |
| cfg-134 | install-context method + env override precedence | install-context/src/lib.rs | Codex_config_feature_configs | 状态对比 | env override matrix launch; managed-by env combos, standalone release tree, brew path | method precedence vite>pnpm>npm>bun, standalone, brew |
| cfg-135 | install-context rg/host fallback chains | install-context/src/lib.rs | Codex_config_feature_configs | 状态对比 | temp trees with/without bundled helpers; path dir, resources dir, exe dir helper presence | rg/host program path fallback order |
| cfg-136 | install-context WinGet + macOS bundle arms | install-context/src/lib.rs | Codex_config_feature_configs | 平台捕获 | windows WinGet + macOS bundle capture; metadata layoutVersion/entrypoint variants, .app tree | layout recognition per platform arm |
| cfg-137 | model-facing id generator sequence | utils/model-facing-id/src/lib.rs | Codex_config_feature_configs | crate golden | pinned generator sequence capture; fixed seed/salt, ordinals across pool boundary 999/1000 | shuffled ids byte-exact, padding groups of three |
| cfg-138 | model environment id parse/display | environment-id/src/lib.rs, utils/model-facing-id/src/environment.rs | Codex_config_feature_configs | crate golden | pinned parse/display env ids; env731, ENV731, env0731, env0, overflow digits | accept/reject + error wording |
| cfg-139 | model id map assignment + restore | utils/model-facing-id/src/bindings.rs | Codex_config_feature_configs | 状态对比 | harness map assign/lookup/restore; two namespaces, repeat keys, bad version/salt state | stable assignment order, RestoreError wording |
| cfg-140 | feature policy audience gate | features/src/feature_policy.rs | Codex_config_features_registry | 状态对比 | harness policy check over enabled set; production policy, all-general registry | allows all, first_disallowed none |
| cfg-141 | runtime auth mode + instances table | features/src/runtime_auth.rs | Codex_config_features_registry | mock SSE | mock backend runtime-auth headers; dual_header vs assertion_only, instances table | header shape per mode, enabled resolution |
| cfg-142 | service tier / apps / plugin derived gates | features/src/lib.rs (derived gates) | Codex_config_features_registry | mock SSE | mock backend tier/apps/plugin surfaces; flex/ultrafast/other tiers, apps+auth combos | derived gate truth table |
| cfg-143 | unknown feature key warning surface | features/src/lib.rs (apply_map warn) | Codex_config_features_registry | oracle 字节 | oracle stderr with unknown feature key; unknown key true and false | warning wording once per key, no toggle |
| cfg-144 | credential provider config shape | network-policy-types/src/lib.rs (CredentialProviderConfig) | Codex_config_feature_configs | mock SSE | mock proxy credential provider config; env/patterns/url prefixes/auth methods/header/prefix | config decode, deny-unknown, injection shape |

Method census (144 total): PTY 7, crate golden 31, mock SSE 25, oracle 字节 17, 平台捕获 19, 状态对比 45.

## Semantic rename + home-directory/json-value/approval-presets + scan expansion

User instruction (strict): no serial-number filenames
(roundNN, _rNN, precisionNN, liveNN), and expanded: every
non-normative, indexed or vague-suffix filename (_2, part1,
v2, tail, longtail, deep, misc, extra, live/body/effects/
interp-style filler) is renamed to a true semantic class /
module name.  Rename first, semantics unchanged: 49 files
git-mv'd (history preserved), dune modules list, every
in-directory Module reference (incl. scan-registry module
strings and local module aliases) and COVERAGE.md references
updated.  No other directory touched; cross-line references
to the old module names are the coordinator's to fix from
the mapping table below (old module -> new module is the
capitalized form of old file -> new file).

RESIDENT SCAN ITEM (cfg-145, every round): filename norm
scan -- re-scan this directory's filenames for serial /
index / non-semantic names and rename any residue to a
semantic class/module name before other work.  Executable
checker: filename_norm_violations in
codex_config_scan_home_json_values.ml.  Algorithm names
carrying digits as identity (ed448, x448, secp521, zstd)
are semantic and pass.

### Rename mapping (old file -> new file; module = capitalized stem)

| Old file | New file | Old module | New module |
|---|---|---|---|
| codex_config_r14_crypto.ml | codex_config_tls_crypto.ml | Codex_config_r14_crypto | Codex_config_tls_crypto |
| codex_config_r14_ec.ml | codex_config_tls_public_key.ml | Codex_config_r14_ec | Codex_config_tls_public_key |
| codex_config_r14_zstd.ml | codex_config_zstd_encoder.ml | Codex_config_r14_zstd | Codex_config_zstd_encoder |
| codex_config_r14_rgi.ml | codex_config_emoji_rgi.ml | Codex_config_r14_rgi | Codex_config_emoji_rgi |
| codex_config_r14_live.ml | codex_config_http_request_builder.ml | Codex_config_r14_live | Codex_config_http_request_builder |
| codex_config_r15_ec448.ml | codex_config_secp521_x448_ed448.ml | Codex_config_r15_ec448 | Codex_config_secp521_x448_ed448 |
| codex_config_r15_zstd_dict.ml | codex_config_zstd_dictionary.ml | Codex_config_r15_zstd_dict | Codex_config_zstd_dictionary |
| codex_config_r15_ct.ml | codex_config_constant_time.ml | Codex_config_r15_ct | Codex_config_constant_time |
| codex_config_r15_goldens.ml | codex_config_crate_golden_pins.ml | Codex_config_r15_goldens | Codex_config_crate_golden_pins |
| codex_config_r16_ed448.ml | codex_config_ed448_variants.ml | Codex_config_r16_ed448 | Codex_config_ed448_variants |
| codex_config_r16_zstd_cover.ml | codex_config_zstd_cover_trainer.ml | Codex_config_r16_zstd_cover | Codex_config_zstd_cover_trainer |
| codex_config_r16_ct.ml | codex_config_complete_formula_ct.ml | Codex_config_r16_ct | Codex_config_complete_formula_ct |
| codex_config_r16_live.ml | codex_config_execution_fold.ml | Codex_config_r16_live | Codex_config_execution_fold |
| codex_config_r17_live.ml | codex_config_socket_decisions.ml | Codex_config_r17_live | Codex_config_socket_decisions |
| codex_config_r17_precision.ml | codex_config_numeric_precision.ml | Codex_config_r17_precision | Codex_config_numeric_precision |
| codex_config_r17_goldens.ml | codex_config_differential_scan.ml | Codex_config_r17_goldens | Codex_config_differential_scan |
| codex_config_r18_live.ml | codex_config_windows_proxy_auth.ml | Codex_config_r18_live | Codex_config_windows_proxy_auth |
| codex_config_r18_precision.ml | codex_config_fingerprint_precision.ml | Codex_config_r18_precision | Codex_config_fingerprint_precision |
| codex_config_r18_goldens.ml | codex_config_scan_proxy_fingerprint.ml | Codex_config_r18_goldens | Codex_config_scan_proxy_fingerprint |
| codex_config_r19_datetime.ml | codex_config_toml_datetime.ml | Codex_config_r19_datetime | Codex_config_toml_datetime |
| codex_config_r19_live.ml | codex_config_custom_ca_native_roots.ml | Codex_config_r19_live | Codex_config_custom_ca_native_roots |
| codex_config_r19_goldens.ml | codex_config_scan_datetime_ca.ml | Codex_config_r19_goldens | Codex_config_scan_datetime_ca |
| codex_config_r20_precision.ml | codex_config_diagnostics_gauges.ml | Codex_config_r20_precision | Codex_config_diagnostics_gauges |
| codex_config_r20_live.ml | codex_config_headers_helper_keyring.ml | Codex_config_r20_live | Codex_config_headers_helper_keyring |
| codex_config_r20_goldens.ml | codex_config_scan_helper_keyring.ml | Codex_config_r20_goldens | Codex_config_scan_helper_keyring |
| codex_config_r21_live.ml | codex_config_features_registry.ml | Codex_config_r21_live | Codex_config_features_registry |
| codex_config_r21_precision.ml | codex_config_feature_configs.ml | Codex_config_r21_precision | Codex_config_feature_configs |
| codex_config_r21_goldens.ml | codex_config_scan_features.ml | Codex_config_r21_goldens | Codex_config_scan_features |
| codex_config_fields.ml | codex_config_toml_field_tables.ml | Codex_config_fields | Codex_config_toml_field_tables |
| codex_config_surface.ml | codex_config_upstream_surface_inventory.ml | Codex_config_surface | Codex_config_upstream_surface_inventory |
| codex_config_types.ml | codex_config_toml_types.ml | Codex_config_types | Codex_config_toml_types |
| codex_config_layer.ml | codex_config_layer_source.ml | Codex_config_layer | Codex_config_layer_source |
| codex_config_state.ml | codex_config_layer_stack_state.ml | Codex_config_state | Codex_config_layer_stack_state |
| codex_config_cloud.ml | codex_config_cloud_bundle_delivery.ml | Codex_config_cloud | Codex_config_cloud_bundle_delivery |
| codex_config_thread.ml | codex_config_thread_scoped_config.ml | Codex_config_thread | Codex_config_thread_scoped_config |
| codex_config_injection.ml | codex_config_callback_boundaries.ml | Codex_config_injection | Codex_config_callback_boundaries |
| codex_config_longtail.ml | codex_config_path_and_shell_env.ml | Codex_config_longtail | Codex_config_path_and_shell_env |
| codex_config_bundle.ml | codex_config_plugin_archive_download.ml | Codex_config_bundle | Codex_config_plugin_archive_download |
| codex_config_live.ml | codex_config_auth_claims_proxy_routing.ml | Codex_config_live | Codex_config_auth_claims_proxy_routing |
| codex_config_body.ml | codex_config_http_transport_decisions.ml | Codex_config_body | Codex_config_http_transport_decisions |
| codex_config_effects.ml | codex_config_ecma_regexp_json_rendering.ml | Codex_config_effects | Codex_config_ecma_regexp_json_rendering |
| codex_config_interp.ml | codex_config_pac_javascript_interpreter.ml | Codex_config_interp | Codex_config_pac_javascript_interpreter |
| codex_config_exec_http.ml | codex_config_http_client_surface.ml | Codex_config_exec_http | Codex_config_http_client_surface |
| codex_config_exec_pool.ml | codex_config_route_aware_client_pool.ml | Codex_config_exec_pool | Codex_config_route_aware_client_pool |
| codex_config_exec_zstd.ml | codex_config_zstd_frame_codec.ml | Codex_config_exec_zstd | Codex_config_zstd_frame_codec |
| codex_config_exec_platform.ml | codex_config_platform_proxy_execution.ml | Codex_config_exec_platform | Codex_config_platform_proxy_execution |
| codex_config_exec_schema.ml | codex_config_schemars_generator.ml | Codex_config_exec_schema | Codex_config_schemars_generator |
| codex_config_exec_pac.ml | codex_config_pac_host_objects.ml | Codex_config_exec_pac | Codex_config_pac_host_objects |
| codex_config_exec.ml | codex_config_execution_backend.ml | Codex_config_exec | Codex_config_execution_backend |

New modules (each <=2000 lines, registered last in dune in
order): codex_config_home_directory.ml (248),
codex_config_json_value_conversion.ml (505),
codex_config_approval_presets.ml (140),
codex_config_scan_home_json_values.ml (790).  Closing
config-adjacent utility crates earlier rounds only met
through injected facts or serde shapes; per-module
checklists live in-code (home_directory_coverage,
json_value_conversion_coverage, approval_presets_coverage,
scan_home_json_values_coverage).

- [x] home-dir本体 (lib.rs 134): find_codex_home env gate
  (set non-empty wins, empty = unset), missing /
  not-a-directory / metadata / canonicalize error arms with
  verbatim wording + io kinds, default home_dir + .codex
  without existence check, no-home NotFound; filesystem
  facts injected.
- [x] absolute-path system_aliases本体 (35):
  normalize_system_aliases resolves only a top-level symlink
  component, missing/non-symlink unchanged, other metadata
  errors propagate, suffix spelling preserved.
- [x] json-to-toml本体 (83): Null -> empty string, number
  i64 -> f64 -> Display-string arms, array/object recursion
  in wire order over Codex_toml.value.
- [x] json-equality本体 (248): equivalent() ignores
  formatting/key order, exact decimal number comparison
  (sign of zero kept, huge exponents decline), repeated-key
  ambiguity declines after the in-order prefix, depth cap
  64 with byte-identical fast path.
- [x] redacted-string本体 (71): RedactedString transparent
  serde + "<redacted>" Debug; SerdeRedactedString serialize
  always "[redacted]".
- [x] cached-str本体 (116): interned sharing for long
  strings (physical equality), inline short strings,
  transparent wire, plain Debug/Display, TS name = string.
- [x] approval-presets本体 (77): read-only / auto /
  full-access presets verbatim (ids, labels, descriptions,
  approval + active profile + profile kind), active-profile
  lookup (extends declines, built-in ids map, unknown
  declines).
- [x] Crate goldens语义 home/json/presets: 13 computed
  (filename norm, codex-home env/default, system aliases,
  json-to-toml scalars/nested, json equality
  order/decimal/repeated-keys, redacted, cached sharing,
  approval presets, scan expansion) + 8 pending
  differentials (home-dir platform arms, Debug escapes,
  macOS alias, number fallback spelling, depth boundary,
  inline capacity, preset rendering, cross-line filename
  residue), each pending mapped to a scan-registry id;
  pending never passes.
- [x] Differential scan registry expansion: cfg-145..cfg-169
  (25 new surfaces incl. resident cfg-145 filename norm
  scan, table below with concrete command/input/expected
  per entry; code mirror
  differential_scan_expansion_home_json +
  differential_scan_detail_home_json in
  codex_config_scan_home_json_values.ml, merged registry
  169 entries validated unique/non-empty, detail
  completeness checked).  Registration only, no comparison
  executed.

Reuse (copy-style, not linked; config links only unix/str):
TOML value model from Codex_toml, path spelling from
Codex_config_path_and_shell_env, io-kind naming from
Codex_config_callback_boundaries, registry types/validation
from Codex_config_differential_scan, merged registry from
Codex_config_scan_features, precomputed gate from
Codex_config_pac_javascript_interpreter.  ococ has no
find_codex_home, system-alias, json-to-toml, exact-decimal
JSON equality, redacted/cached string or approval-preset
body; those are new, transcribed from upstream.  照抄登记:
env/dir names, error wordings, placeholder/debug spellings,
depth cap, preset ids/labels/descriptions/profile ids;
values live in code only.

Self-checks: +3 in codex_config_test.ml (compile-checked
only).  Build sanity only: dune build -j 2 (separate
--build-dir ~/.cache/occx-config-rename, TMPDIR=~/.cache/tmp)
codex_config.cma + codex_config_test.exe OK, after the
rename and again with the new modules.  No network testing,
no login/dialogue testing, no debugging, per hard
instruction.  No git commit/push.

Remaining long tail: dirs::home_dir platform arms + dunce
canonicalize Windows spelling, Rust Debug escape table,
macOS /tmp alias bytes, serde_json Number fallback
spelling, json-equality depth-64 boundary, string_cache
inline capacity/static atoms, approval-preset PTY
rendering (all platform/crate/PTY capture, pending
home/json/presets); internal serial identifiers inside
renamed files (live20_coverage-style names) are not
filenames and were left untouched this round; differential
scan execution itself (169 surfaces: cfg-01..cfg-144 above
+ cfg-145..cfg-169 below); resident cfg-145 filename norm
scan re-runs every round.

### Differential scan registry expansion (home/json/presets, registration only)

| ID | 差异面 | 上游来源文件 | occx 对应模块 | 对拍方法 | 命令/输入 | 预期表面 |
|---|---|---|---|---|---|---|
| cfg-145 | filename norm scan (resident, every round) | occx/lib/config directory listing | Codex_config_scan_home_json_values | 状态对比 | ls occx/lib/config/*.ml; serial/index/vague probe | zero violations; residue renamed first |
| cfg-146 | find_codex_home CODEX_HOME missing/file errors | utils/home-dir/src/lib.rs | Codex_config_home_directory | 状态对比 | CODEX_HOME missing; regular file | NotFound/InvalidInput wording byte-exact |
| cfg-147 | find_codex_home canonicalize + default .codex | utils/home-dir/src/lib.rs | Codex_config_home_directory | 状态对比 | symlinked dir; empty/unset CODEX_HOME | canonical path; ~/.codex, no creation |
| cfg-148 | dirs::home_dir platform arms | utils/home-dir/src/lib.rs (dirs) | Codex_config_home_directory | 平台捕获 | no HOME, passwd-only, Windows profile env | home result per platform arm |
| cfg-149 | CODEX_HOME Debug quoting | utils/home-dir/src/lib.rs (std) | Codex_config_home_directory | crate golden | quote/backslash/control/non-UTF8 values | Debug escape bytes in wording |
| cfg-150 | normalize_system_aliases top-level symlink | utils/absolute-path/src/system_aliases.rs | Codex_config_home_directory | 平台捕获 | macOS /tmp/x, missing descendant | only top-level resolved, suffix kept |
| cfg-151 | normalize_system_aliases missing/non-symlink | utils/absolute-path/src/system_aliases.rs | Codex_config_home_directory | 状态对比 | missing/regular top, metadata errors | unchanged vs propagated error |
| cfg-152 | json_to_toml null/bool/number arms | utils/json-to-toml/src/lib.rs | Codex_config_json_value_conversion | crate golden | null, true, 123, 1.25, -0, 1e2 | empty-string/bool/int/float arms |
| cfg-153 | json_to_toml nested wire order | utils/json-to-toml/src/lib.rs | Codex_config_json_value_conversion | crate golden | nested object/array, empty containers | shape + order preserved |
| cfg-154 | json number u64/f64 fallback | utils/json-to-toml/src/lib.rs (serde_json) | Codex_config_json_value_conversion | crate golden | u64 max, i64 min-1, 1e400 | float or Display-string arm |
| cfg-155 | json equality key order + formatting | utils/json-equality/src/lib.rs | Codex_config_json_value_conversion | crate golden | reordered keys, whitespace, escaped keys | equivalent true/false per value |
| cfg-156 | json equality exact decimal + sign zero | utils/json-equality/src/lib.rs | Codex_config_json_value_conversion | crate golden | 0.0120 vs 12e-3, -0 vs 0, huge exponent | exact equal, sign-zero unequal, decline |
| cfg-157 | json equality repeated-key ambiguity | utils/json-equality/src/lib.rs | Codex_config_json_value_conversion | crate golden | in-order vs diverged repeats | prefix equal, ambiguous unequal |
| cfg-158 | json equality depth cap boundary | utils/json-equality/src/lib.rs | Codex_config_json_value_conversion | crate golden | nesting 63/64/65, identical deep text | cap behaviour per depth |
| cfg-159 | redacted string Debug + transparent serde | utils/redacted-string/src/lib.rs | Codex_config_json_value_conversion | crate golden | serialize/deserialize/Debug | transparent wire, redacted debug |
| cfg-160 | serde redacted placeholder serialize | utils/redacted-string/src/lib.rs | Codex_config_json_value_conversion | crate golden | any inner incl. empty | always placeholder on wire |
| cfg-161 | cached string interning sharing | utils/cached-str/src/lib.rs (string_cache) | Codex_config_json_value_conversion | crate golden | long decode twice + clone ptr eq | shared storage, plain wire |
| cfg-162 | cached string inline capacity | utils/cached-str/src/lib.rs (string_cache) | Codex_config_json_value_conversion | crate golden | lengths around capacity, multibyte | is_inline flip byte-exact |
| cfg-163 | approval presets list + wording | utils/approval-presets/src/lib.rs | Codex_config_approval_presets | oracle 字节 | preset surface dump | ids/labels/descriptions/order verbatim |
| cfg-164 | approval preset active-profile lookup | utils/approval-presets/src/lib.rs | Codex_config_approval_presets | 状态对比 | built-in ids, extends, unknown | profile kind or None per arm |
| cfg-165 | approval preset TUI/MCP rendering | utils/approval-presets/src/lib.rs (consumers) | Codex_config_approval_presets | PTY | open preset picker, cycle | rendered labels + applied policy |
| cfg-166 | config path home expansion vs CODEX_HOME | utils/path-uri/src/config_path.rs, utils/home-dir | Codex_config_path_and_shell_env/Codex_config_home_directory | oracle 字节 | ~/, env spelling, relative path | tilde expands, env rejected |
| cfg-167 | shell environment policy conversion | config/src/shell_environment_policy.rs | Codex_config_path_and_shell_env | 状态对比 | inherit/all/none, patterns | converted env per arm |
| cfg-168 | project trust lookup | config/src/project_trust.rs | Codex_config_path_and_shell_env | 状态对比 | nested dirs, trust levels | active project selection |
| cfg-169 | profile migration + validate_client_config | config/src/loader/mod.rs, profile_toml.rs | Codex_config_path_and_shell_env | oracle 字节 | profile conflict, invalid config | migration + validation wording |

Method census (169 total): PTY 8, crate golden 43, mock SSE 25, oracle 字节 20, 平台捕获 21, 状态对比 52.

## CLI config overrides / string truncation / template + scan expansion

New modules (each <=2000 lines, registered last in dune in
order): codex_config_cli_override_vocabulary.ml (1175),
codex_config_cli_config_overrides.ml (1204),
codex_config_string_truncation_template.ml (621),
codex_config_scan_cli_overrides.ml (806).  Closing the
utils/cli crate (config-adjacent, previously only met
through -c surfaces in other lines) plus utils/string and
utils/template; per-module checklists live in-code
(cli_override_vocabulary_coverage,
cli_config_overrides_coverage,
string_truncation_template_coverage,
scan_cli_overrides_coverage).  Resident cfg-145 filename
norm scan re-run first: zero violations in this directory,
no renames needed; new filenames are semantic class names.

- [x] legacy_fields本体 (355): frozen field vocabulary
  verbatim, 125 match arms / 295 paths, root 109 fields,
  features 244 (incl. guardianv2.thread_context and
  guardianv3.shadow_enabled dotted spellings), `*` one map
  key, `**` opaque payload, unlisted path yields empty.
- [x] config_override本体 (384): CliConfigOverrides arg
  spec, entries (validating filter drops missing-= and
  empty-key, first-= split, trim, sentinel-wrapped TOML
  parse, literal fallback with quote-run strip,
  canonicalize use_legacy_landlock), legacy_field unknown
  wording, name_guardian_positions (profiles.* strip,
  validating converts all three guardian arrays, loading
  recurses except housekeeper which converts, too-many
  wording, table child-path walk), collect_legacy_keys
  (table/array recursion, five alias coalescings),
  legacy_keys masking/dedup, prepend_root_overrides,
  collect_config_overrides scope flatten +
  localize_config_arg tree transform (clap modelled as
  data).
- [x] override_usage + conversation_flag本体 (66+57):
  capture/contains/explicit_entries, record analytics gate
  (Some false or empty suppresses, None records), launch
  and per-key counters with wildcard masked in tag values;
  conversation keys table (9 keys, model bare), eight named
  flags with usage spellings, select warning wording,
  apply pushes key=<toml Display>.
- [x] cloud_options + shared_options本体 (87+228):
  inherit rules, validate every rejection arm in upstream
  order (env-without-cloud, local-option bundle, blank env
  id, saved-settings model/env, allowed override keys incl.
  tui.* prefix); SharedCliOptions field/flag/help census,
  take_auto_review three-override expansion, inherit_exec_
  root_options (root images/add-dir prepend, sandbox bundle
  only when self unselected, usage cloned from root),
  apply_subcommand_overrides (images replace, add-dir
  extend, sandbox bundle only when subcommand selected).
- [x] server_startup本体 (191): five options with flag/help
  census, credential_stores dev-build arm (keyring withheld
  when version is 0.0.0), startup_path tilde-component rule
  with injected absolute/UTF-8 check, options() order
  log/forced-login/catalog/provider/auth-store with
  dev-build flag wording, apply warnings + appends,
  tui_migration_hint grouping and warn_about_server_options
  wording (stderr returned as values).
- [x] approval/sandbox cli args, format_env_display,
  resume_command, terminal_text本体 (25+46+72+103+79):
  kebab value tables + protocol mapping; env display
  sorted map keys then env_vars in order, dash when empty
  (upstream tests disagree with the body on the env_vars
  placeholder; body transcribed, discrepancy cfg-185);
  resume command/hint (name over id, dash double-dash,
  shlex single-token quoting, NUL placeholder); sanitize
  terminal text CSI (ESC[ and C1), OSC 8 (BEL/ST/C1
  terminators), other controls stripped, tab/newline kept,
  unterminated sequences swallow the tail.
- [x] utils/string本体 (lib 168 + json 190 + truncate
  319): take_bytes_at_char_boundary, sanitize_metric_tag_
  value (replace/trim/unspecified/256 cap), find_uuids
  leftmost non-overlapping shape, markdown hash location
  conversion without digit validation; truncate.rs
  approx-token arithmetic, split_budget/split_string,
  plan_token_truncation marker outside budget,
  truncate_middle_chars/marker/token_budget arms incl.
  marker-overflow prefix; json.rs byte counter saturating
  add, ascii formatter \uXXXX per UTF-16 unit over string
  fragments, bounded writer WriteZero wording (serde
  modelled over serialized text).
- [x] utils/template本体 (442): parse with literal
  delimiter escapes and segment merging, empty/nested/
  unmatched/unterminated errors with byte positions,
  sorted unique placeholders, render duplicate-then-
  missing-then-extra precedence, error Display wordings.
- [x] Crate goldens语义 cli/string/template: 13 computed
  (vocabulary census, legacy-keys masking, guardian
  positions, parse fallback, usage record + migration
  hint, conversation/cloud/shared, server startup, env/
  resume/terminal, truncation, string helpers + json,
  template, filename-norm rescan, scan expansion) + 8
  pending differentials (clap scope flatten, toml-crate
  edges, format-env discrepancy, shlex table, server
  platform arms, serde chunking, template unicode trim,
  cli help rendering), each pending mapped to a
  scan-registry id; pending never passes.
- [x] Differential scan registry expansion:
  cfg-170..cfg-193 (24 new surfaces, table below with
  concrete command/input/expected per entry; code mirror
  differential_scan_expansion_cli_overrides +
  differential_scan_detail_cli_overrides in
  codex_config_scan_cli_overrides.ml, merged registry 193
  entries validated unique/non-empty, detail completeness
  checked).  Registration only, no comparison executed.

Reuse (copy-style, not linked; config links only
unix/str): TOML value model/parser/rendering from
Codex_toml, sorted-set ordering style from
Codex_config_merge, UTF-8 boundary walking from
Codex_config_unicode, registry types/validation from
Codex_config_differential_scan, merged registry and
filename-norm checker from
Codex_config_scan_home_json_values, precomputed gate from
Codex_config_pac_javascript_interpreter.  ococ has no
frozen config-field vocabulary, legacy override gate,
override-usage accounting, conversation-flag migration,
cloud validation, shared-option inheritance, server
startup expansion, token-budget truncation, metric-tag
sanitizer, ASCII JSON formatter or strict template
engine; those bodies are new, transcribed from upstream.
照抄登记: frozen field names and wildcard arms, flag
spellings/aliases/help text, deprecation and validation
wordings, counter and tag names, allowed cloud override
keys, auto-review override strings, credential-store
spellings, truncation markers, template error wordings;
values live in code only.

Self-checks: +3 in codex_config_test.ml (compile-checked
only).  Syntax sanity only per instruction:
ocamlc -stop-after parsing on each new file and the test
file, all OK after fixing one comment terminator; no
build, no network testing, no login/dialogue testing, no
debugging.  No git commit/push.

Remaining long tail: clap derive help/error rendering and
global-arg localization on the real command tree,
ProfileV2Name validation and ThreadId parsing (cli /
protocol lines), toml-crate parse edges and Unicode trim,
format_env_display test/body placeholder discrepancy,
shlex quoting safe-char table, std::path::absolute and
dev-build arms on real platforms, serde_json formatter
chunking at the bounded writer, template Unicode trim,
utils/cli consumers in cli/app-server lines (all
oracle/crate/platform/PTY capture, pending
cli/string/template); differential scan execution itself
(193 surfaces: cfg-01..cfg-169 above + cfg-170..cfg-193
below); resident cfg-145 filename norm scan re-runs every
round.

### Differential scan registry expansion (cli overrides, registration only)

| ID | 差异面 | 上游来源文件 | occx 对应模块 | 对拍方法 | 命令/输入 | 预期表面 |
|---|---|---|---|---|---|---|
| cfg-170 | legacy field vocabulary census | utils/cli/src/legacy_fields.rs | Codex_config_cli_override_vocabulary | oracle 字节 | oracle -c probes over frozen vocabulary; root/features/profile field names, wildcard map keys | accepted set matches 295-path table, no new fields |
| cfg-171 | unknown legacy field error wording | utils/cli/src/config_override.rs (legacy_field) | Codex_config_cli_config_overrides | oracle 字节 | oracle -c unknown fields; future_setting=true, nested unknown, unknown in table | unknown configuration field wording byte-exact |
| cfg-172 | legacy_keys masking dedup alias coalescing | utils/cli/src/config_override.rs (legacy_keys) | Codex_config_cli_config_overrides | 状态对比 | harness legacy_keys over override sets; mcp env secrets, aliases, dotted table keys, dup spellings | masked sorted key set, dynamic names never returned |
| cfg-173 | guardian positional field naming | utils/cli/src/config_override.rs (name_guardian_positions) | Codex_config_cli_config_overrides | 状态对比 | harness guardian positional arrays; guardianv3/housekeeper/reviewer arrays, profiles prefix, extra item | named fields per frozen order, too-many wording |
| cfg-174 | parse_overrides TOML-or-literal fallback | utils/cli/src/config_override.rs (entries, toml crate) | Codex_config_cli_config_overrides | crate golden | pinned toml crate parse_toml_value; scalars, arrays, inline tables, bare words, quoted runs, = in value | TOML value or literal-string fallback per arm |
| cfg-175 | collect_config_overrides clap scope flatten | utils/cli/src/config_override.rs (collect/localize) | Codex_config_cli_config_overrides | oracle 字节 | oracle -c before/after subcommand; root and subcommand -c interleavings, deepest scope only | argument-order flatten, root lower precedence |
| cfg-176 | override usage launch/key counters | utils/cli/src/override_usage.rs | Codex_config_cli_config_overrides | 状态对比 | harness override usage record; analytics on/off/unset, single/multiple keys, wildcard keys | launch + per-key counters, wildcard masked in tags |
| cfg-177 | conversation flag deprecation warnings | utils/cli/src/conversation_flag.rs | Codex_config_cli_config_overrides | oracle 字节 | oracle deprecated conversation keys; each conversation key via -c with and without flag | deprecation warning wording, flag value wins |
| cfg-178 | cloud options validation arms | utils/cli/src/cloud_options.rs | Codex_config_cli_config_overrides | 状态对比 | harness cloud validate matrix; --env without --cloud, local options, saved-settings resume | rejection wording per arm in upstream order |
| cfg-179 | shared options inherit/apply merging | utils/cli/src/shared_options.rs | Codex_config_cli_config_overrides | 状态对比 | harness shared options merge; root vs subcommand sandbox/images/add-dir/model combos | inherit and apply results per merge rule |
| cfg-180 | auto-review override expansion order | utils/cli/src/shared_options.rs (take_auto_review) | Codex_config_cli_config_overrides | oracle 字节 | oracle --approve-for-me expansion; flag alone, with -c approvals keys, conflict flags | three overrides appended in order, conflicts rejected |
| cfg-181 | server startup apply order and warnings | utils/cli/src/server_startup.rs | Codex_config_cli_config_overrides | 状态对比 | harness server startup apply; all five options set, matching -c keys present/absent | append order log/forced/catalog/provider/auth, warnings |
| cfg-182 | credential stores dev arm + startup path | utils/cli/src/server_startup.rs (credential_stores) | Codex_config_cli_config_overrides | 平台捕获 | dev vs release build credential stores; version 0.0.0 vs release, ~/relative/absolute/non-UTF8 paths | keyring offered only in release, tilde left unresolved |
| cfg-183 | tui migration hint + server option warnings | utils/cli/src/server_startup.rs (OverrideUsage impl) | Codex_config_cli_config_overrides | oracle 字节 | oracle tui migration hint surfaces; model only, migrating keys, path keys, server keys | hint and warning wording byte-exact |
| cfg-184 | approval/sandbox CLI arg kebab values | utils/cli/src/approval_mode_cli_arg.rs, sandbox_mode_cli_arg.rs | Codex_config_cli_config_overrides | oracle 字节 | oracle --approval-mode/--sandbox values; valid kebab values, invalid values, help listing | accepted values and possible-values error wording |
| cfg-185 | format_env_display redaction placeholder | utils/cli/src/format_env_display.rs | Codex_config_cli_config_overrides | 状态对比 | harness format_env_display; env map + env_vars, empty, duplicates (upstream test/impl disagree) | placeholder spelling settled against live body |
| cfg-186 | resume command/hint shlex quoting | utils/cli/src/resume_command.rs (shlex crate) | Codex_config_cli_config_overrides | crate golden | pinned shlex try_join quoting; dash names, spaces, quotes, empty, NUL, unicode names | quoted resume command byte-exact |
| cfg-187 | sanitize terminal text CSI/OSC8/controls | utils/cli/src/terminal_text.rs | Codex_config_cli_config_overrides | crate golden | pinned sanitize_terminal_text; CSI, OSC8 open/close, C1 controls, unterminated sequences | visible text only, tab/newline preserved |
| cfg-188 | middle truncation token/chars/marker budgets | utils/string/src/truncate.rs | Codex_config_string_truncation_template | crate golden | pinned truncate.rs budgets; token/chars/marker at boundaries, multibyte ends, marker overflow | retained head/tail and marker counts byte-exact |
| cfg-189 | metric tag sanitize, uuid find, hash location | utils/string/src/lib.rs | Codex_config_string_truncation_template | crate golden | pinned string lib helpers; metric tags over cap, uuid adjacency, #L ranges without digits | sanitized/found/normalized results per arm |
| cfg-190 | ascii JSON escape + bounded JSON writer | utils/string/src/json.rs (serde_json) | Codex_config_string_truncation_template | crate golden | pinned serde_json ascii/bounded; non-ascii keys/values, astral chars, bound at/over limit | \\uXXXX fragments, WriteZero wording on overflow |
| cfg-191 | template parse errors and positions | utils/template/src/lib.rs | Codex_config_string_truncation_template | crate golden | pinned template parse; empty/nested/unmatched/unterminated, delimiter escapes, unicode | error variant and byte position per case |
| cfg-192 | template render duplicate/extra/missing | utils/template/src/lib.rs | Codex_config_string_truncation_template | crate golden | pinned template render; duplicate, extra, missing, repeated placeholder, sorted order | error precedence duplicate then missing then extra |
| cfg-193 | shared/cloud/server flag help surfaces | utils/cli/src/shared_options.rs, cloud_options.rs, server_startup.rs | Codex_config_cli_config_overrides | PTY | PTY --help for shared/cloud/server flags; root, exec, app-server help frames | flag spellings, aliases, conflicts, help text verbatim |

Method census (193 total): PTY 9, crate golden 51, mock SSE 25, oracle 字节 27, 平台捕获 22, 状态对比 59.

## Path utilities / blocking LRU cache / capped buffer + scan expansion

New modules (each <=2000 lines, registered last in dune in
order): codex_config_path_utilities.ml (957),
codex_config_blocking_lru_cache.ml (502),
codex_config_capped_output_buffer.ml (219),
codex_config_scan_path_cache_buffer.ml (815).  Closing the
config-adjacent utility crates earlier rounds only met
through injected path/cache/output facts (utils/path-utils,
utils/cache, utils/elapsed, utils/oss,
utils/head-tail-buffer, utils/process); per-module
checklists live in-code (path_utilities_coverage,
blocking_lru_cache_coverage, capped_output_buffer_coverage,
scan_path_cache_buffer_coverage).  Resident cfg-145 filename
norm scan re-run first: zero violations in this directory,
no renames needed; new filenames are semantic class names.

- [x] path-utils lib本体 (272): symlink_metadata_if_exists
  (NotFound-only None), normalize_for_path_comparison
  (canonicalize then WSL /mnt/<drive> ASCII lowering,
  component-checked), paths_match_after_normalization
  (identical-spelling shortcut, raw component-equality
  fallback), replace_path_and_deduplicate (descendants
  untouched, first-seen order), normalize_for_native_workdir
  (dunce simplified verbatim drive/UNC arms),
  resolve_symlink_write_paths (relative/absolute chain,
  visited-set cycle fallback to root, dangling target),
  write_atomically (parent gate wording, temp-in-parent,
  keep, rename-not-persist, cleanup disable only after
  rename) over injected filesystem ops.
- [x] env is_wsl本体 (19): WSL_DISTRO_NAME presence wins,
  /proc/version microsoft substring, read error false,
  non-Linux false.
- [x] regular_file本体 (91): Read/ReadNoFollow/Replace open
  options (truncate deferred to post-validation set_len),
  unix O_NONBLOCK/O_NOFOLLOW and Windows reparse/QoS flag
  policy, validate_regular_file handle checks with verbatim
  InvalidInput wordings, open-validate-truncate order.
- [x] system_commands本体 (180): trusted installation roots
  and system directory tables verbatim, WSL pair only for
  All scope, canonicalize+root-filter (nix profiles must
  resolve into the store), executable_in_directories bare-
  name guard / installed-root check / file+execute-bit
  gates / first match, system_path empty-directory Other
  wording and join, Windows Git-layout candidate expansion
  and known-folder roots as injected facts.
- [x] windows_private本体 (330, cfg(windows) upstream):
  private_path parent-only canonicalize, trailing-separator
  rejection, SDDL owner-only protected DACL shape with
  directory inheritance arm, validate_handle trust matrix
  (reparse, owner, single allow ACE, protected-or-sidecar,
  directory flags/mask) with verbatim PermissionDenied
  wordings, prepare/open/create/check step order and
  AlreadyExists tolerance, tokens_have_same_user decision.
- [x] cache本体 (167): lru core (get promotes, put returns
  previous, eviction drops LRU, MRU-first iter, unbounded),
  BlockingLruCache runtime gate (disabled insert/get/remove/
  clear no-ops, factory runs uncached, with_mut over a fresh
  discarded unbounded cache, blocking_lock None),
  get_or_try_insert_with failure never cached,
  try_with_capacity zero gate, get_or_init OnceLock cells
  (init outside the lock, evicted in-flight cell
  re-initializes; upstream initialization trace as a state
  transition), sha1_digest written out (20-byte SHA-1).
- [x] elapsed本体 (71): format_duration arms (ms,
  two-decimal seconds incl. 59_999ms rounding to 60.00s,
  unbounded minutes), as_millis truncation.
- [x] oss本体 (114): default model per provider id,
  ensure_oss_provider_ready base_url gate (NotFound missing
  provider, InvalidData missing base_url), wrapping
  asymmetry transcribed exactly (LM Studio setup-wrapped
  early return; Ollama base_url/connect/responses errors
  bare, only final ensure wrapped; unknown provider Ok
  without evaluating the gate), Ollama connect ->
  responses-support -> ensure order.
- [x] head-tail-buffer本体 (170): symmetric budgets (head
  MAX/2 floor, tail remainder), push_chunk fill-head then
  newest-tail with omission accounting, saturating
  counters, to_bytes / omission-marker line, push_buffer
  concatenation summary (full-tail displacement counts old
  tail + overflow omitted, partial-tail adoption), Eq/Debug
  shape.
- [x] process本体: background_command CREATE_NO_WINDOW
  decision on Windows, plain elsewhere, flag-retention
  composition.
- [x] Crate goldens语义 path/cache/buffer: 13 computed
  (WSL normalization, path match/replace, symlink write
  resolution, atomic/regular-file, system executable,
  windows private, LRU blocking, get-or-init eviction,
  sha1/elapsed, oss readiness, capped chunks, push_buffer,
  scan expansion) + 8 pending differentials (dunce safety
  table, tempfile mechanics, regular-file platform flags,
  real system installs, windows DACL syscalls, lru
  unexposed surfaces, Tokio contention, oss HTTP probes),
  each pending mapped to a scan-registry id; pending never
  passes.
- [x] Differential scan registry expansion:
  cfg-194..cfg-217 (24 new surfaces, table below with
  concrete command/input/expected per entry; code mirror
  differential_scan_expansion_path_cache_buffer +
  differential_scan_detail_path_cache_buffer in
  codex_config_scan_path_cache_buffer.ml, merged registry
  217 entries validated unique/non-empty, detail
  completeness checked).  Registration only, no comparison
  executed.

Reuse (copy-style, not linked; config links only
unix/str): io error shape from
Codex_config_home_directory, absolute-path lexical
normalization from Codex_config_path_and_shell_env,
provider-id spellings from Codex_config_model_provider,
byte-string handling from
Codex_config_string_truncation_template, registry
types/validation from Codex_config_differential_scan,
merged registry and filename-norm checker from
Codex_config_scan_home_json_values via
Codex_config_scan_cli_overrides, precomputed gate from
Codex_config_pac_javascript_interpreter.  ococ has no
trusted-system-executable discovery, symlink write-path
resolution, regular-file no-follow policy, Windows
private-path DACL body, runtime-gated blocking LRU,
OnceLock-cell cache initialization, elapsed formatter with
these arms, OSS readiness gate, symmetric capped buffer or
CREATE_NO_WINDOW policy; those bodies are new, transcribed
from upstream.
照抄登记: trusted directory tables, WSL mount spelling,
error wordings and kinds, open-flag values, SDDL template
and DACL trust conditions, provider ids and default model
names, duration format arms, omission marker wording,
creation-flag value; values live in code only.

Self-checks: +3 in codex_config_test.ml (compile-checked
only).  Syntax sanity only per instruction:
ocamlc -stop-after parsing on each new file and the test
file, all OK after fixing one parenthesis; no build, no
network testing, no login/dialogue testing, no debugging.
No git commit/push.

Remaining long tail: real std::fs/tempfile/dunce mechanics
and Windows known-folder/token/DACL syscalls behind the
injected facts (platform capture, inert on Linux upstream
for windows_private), Tokio runtime detection and
concurrent init waits behind the runtime flag, lru crate
surfaces the wrapper never exposes, lmstudio/ollama HTTP
readiness probes (provider track), VecDeque allocation
shape of the capped buffer, join_paths Windows quoting;
differential scan execution itself (217 surfaces:
cfg-01..cfg-193 above + cfg-194..cfg-217 below); resident
cfg-145 filename norm scan re-runs every round.

### Differential scan registry expansion (path/cache/buffer, registration only)

| ID | 差异面 | 上游来源文件 | occx 对应模块 | 对拍方法 | 命令/输入 | 预期表面 |
|---|---|---|---|---|---|---|
| cfg-194 | symlink metadata missing vs error | utils/path-utils/src/lib.rs (symlink_metadata_if_exists) | Codex_config_path_utilities | 状态对比 | harness symlink_metadata_if_exists; file, directory, dangling link, missing, NUL spelling | Some metadata / None only on NotFound, errors propagate |
| cfg-195 | WSL mnt drive case lowering | utils/path-utils/src/lib.rs (normalize_for_wsl) | Codex_config_path_utilities | 状态对比 | harness normalize_for_wsl_with_flag; /mnt/C/Users, /mnt/cc, /home/Dev, flag off | drive paths ASCII-lowered, others unchanged |
| cfg-196 | paths match after normalization fallback | utils/path-utils/src/lib.rs (paths_match_after_normalization) | Codex_config_path_utilities | 状态对比 | harness paths_match_after_normalization; identical, dot-relative, missing pair, canonical pair | shortcut, normalized equality, raw component fallback |
| cfg-197 | replace path and deduplicate order | utils/path-utils/src/lib.rs (replace_path_and_deduplicate) | Codex_config_path_utilities | 状态对比 | harness replace_path_and_deduplicate; old/extra/descendant/new/extra list | replaced first-seen order, descendant untouched |
| cfg-198 | native workdir dunce simplification | utils/path-utils/src/lib.rs (dunce crate) | Codex_config_path_utilities | 平台捕获 | platform dunce simplified capture; verbatim drive, verbatim UNC, device path, long path | simplified only where dunce deems it safe |
| cfg-199 | symlink write path chain and cycle | utils/path-utils/src/lib.rs (resolve_symlink_write_paths) | Codex_config_path_utilities | 状态对比 | harness resolve_symlink_write_paths; relative chain, absolute chain, cycle, dangling, error | target read/write path or None plus root fallback |
| cfg-200 | atomic write temp rename sequence | utils/path-utils/src/lib.rs (write_atomically, tempfile) | Codex_config_path_utilities | 状态对比 | harness write_atomically ops; no-parent path, rename failure, success sequence | verbatim parent wording, cleanup only after rename |
| cfg-201 | is_wsl env and proc version probe | utils/path-utils/src/env.rs | Codex_config_path_utilities | 平台捕获 | platform is_wsl capture; WSL_DISTRO_NAME set/empty, proc version variants | env presence wins, microsoft substring, error false |
| cfg-202 | regular file open mode flags | utils/path-utils/src/regular_file.rs | Codex_config_path_utilities | 平台捕获 | platform regular file open capture; FIFO, final symlink, replace with denied metadata | nonblock/no-follow arms, contents preserved on denial |
| cfg-203 | validate regular file wording | utils/path-utils/src/regular_file.rs (validate_regular_file) | Codex_config_path_utilities | 状态对比 | harness validate_regular_file; disk file, directory handle, non-disk handle | InvalidInput wording per arm, metadata error propagates |
| cfg-204 | trusted system directories filter | utils/path-utils/src/system_commands.rs (system_directories) | Codex_config_path_utilities | 平台捕获 | platform system_directories capture; nix profile, workspace-symlinked bin, WSL scopes | only canonical dirs under installation roots survive |
| cfg-205 | executable in trusted directories | utils/path-utils/src/system_commands.rs (executable_in_directories) | Codex_config_path_utilities | 状态对比 | harness executable_in_directories; bare name, ../ escape, workspace symlink, non-exec file | first trusted executable or None per guard |
| cfg-206 | system path empty and join | utils/path-utils/src/system_commands.rs (system_path) | Codex_config_path_utilities | 状态对比 | harness system_path; empty directory list, separator-bearing directory | Other wording on empty, joined PATH otherwise |
| cfg-207 | windows private SDDL and DACL trust | utils/path-utils/src/windows_private.rs | Codex_config_path_utilities | 平台捕获 | platform windows private capture; trailing separator, dangling link, foreign DACL, sidecar | SDDL owner-only, trust decision per ACE condition |
| cfg-208 | LRU promotion and eviction order | utils/cache/src/lib.rs (lru crate) | Codex_config_blocking_lru_cache | crate golden | pinned lru crate put/get/pop; capacity two, promotion, eviction, replace existing | MRU-first order, previous value, LRU dropped |
| cfg-209 | blocking cache disabled without runtime | utils/cache/src/lib.rs (lock_if_runtime) | Codex_config_blocking_lru_cache | 状态对比 | harness blocking cache no runtime; insert/get/remove/clear/with_mut/blocking_lock disabled | all no-ops, factory runs, disabled cache discarded |
| cfg-210 | get_or_init cell eviction re-init | utils/cache/src/lib.rs (get_or_init) | Codex_config_blocking_lru_cache | 状态对比 | harness get_or_init eviction trace; hot resident, busy in flight, other evicts busy cell | resident busy/other, both initializers return value |
| cfg-211 | sha1 digest cache key vectors | utils/cache/src/lib.rs (sha1 crate) | Codex_config_blocking_lru_cache | crate golden | pinned sha1 crate digest; empty, abc, multi-block and padding-boundary inputs | 20-byte digest byte-exact |
| cfg-212 | elapsed duration format arms | utils/elapsed/src/lib.rs | Codex_config_blocking_lru_cache | crate golden | pinned elapsed format_duration; 0ms, 250ms, 1.5s, 59.999s, 60s, 3601s | ms / two-decimal / minutes arms verbatim |
| cfg-213 | oss default model per provider | utils/oss/src/lib.rs (get_default_model_for_oss_provider) | Codex_config_blocking_lru_cache | 状态对比 | harness oss default models; lmstudio, ollama, unknown provider ids | default model per known id, None otherwise |
| cfg-214 | oss readiness error wrapping asymmetry | utils/oss/src/lib.rs (ensure_oss_provider_ready) | Codex_config_blocking_lru_cache | 状态对比 | harness ensure_oss_provider_ready; missing provider/base_url, connect failure, ready failure | wrapping asymmetry per provider and stage |
| cfg-215 | capped buffer head tail omission | utils/head-tail-buffer/src/lib.rs (push_chunk) | Codex_config_capped_output_buffer | crate golden | pinned head-tail buffer push_chunk; budget 10 overflow, budget 0, budget 1, oversize chunk | head/tail retained, omitted count exact |
| cfg-216 | capped buffer push_buffer and marker | utils/head-tail-buffer/src/lib.rs (push_buffer) | Codex_config_capped_output_buffer | crate golden | pinned head-tail push_buffer; full-tail displacement, partial tail, marker rendering | concatenation summary and marker line preserved |
| cfg-217 | background command console flag | utils/process/src/lib.rs (background_command) | Codex_config_capped_output_buffer | 平台捕获 | platform background_command capture; windows and non-windows command construction | CREATE_NO_WINDOW set only on Windows |

Method census (217 total): PTY 9, crate golden 56, mock SSE 25, oracle 字节 27, 平台捕获 28, 状态对比 72.

## Plugin namespace / sandbox summary / fuzzy matching / git discovery / sleep inhibition / rustls provider + scan expansion

Census first: config/cloud-config/config-schema/model-provider-info
files are all inventoried above; the remaining config-adjacent
semantic surface in this line was the utility crates earlier
rounds only met through injected facts.  New modules (each
<=2000 lines, registered last in dune in order):
codex_config_plugin_namespace.ml (419),
codex_config_sandbox_summary.ml (262),
codex_config_fuzzy_matching.ml (241),
codex_config_git_root_discovery.ml (242),
codex_config_sleep_inhibition.ml (528),
codex_config_rustls_provider.ml (147),
codex_config_scan_plugin_sandbox_discovery.ml (786).
Resident cfg-145 filename norm scan re-run first: zero
violations in this directory.  Per-module checklists live
in-code (*_coverage lists).

- [x] utils/plugins本体 (lib.rs 95 + mcp_connector.rs 21 +
  mention_syntax.rs 7 + plugin_namespace.rs 249 incl. tests):
  marketplace names, SkillDiscoveryMode, PluginIdentity,
  PluginIndex (BTreeMap order, replace on insert),
  PluginMetadata, PluginPriority::for_local_id (last-@
  bundled arms), PluginSkillRoot, migrated command skills
  root, sanitize_slug/sanitize_name (per-scalar hyphen,
  trim, fallback), mention sigils, Agent Plugins schema
  status (supported/unsupported-prefix/unrelated over
  serde_json shape, duplicate key last wins),
  find_plugin_manifest_path guard order (root schema
  manifest, legacy codex/claude/cursor precedence,
  symlink/nonregular fail-closed at root, parent and
  manifest, NotFound fall-through) over injected fs facts.
- [x] utils/sandbox-summary本体 (330 incl. tests):
  summarize_permission_profile and category variant;
  disabled/external/managed arms, full-disk network
  asymmetry, entry scan flags (project roots, root, tmpdir,
  slash-tmp, ignored minimal/metadata/unknown/glob),
  workspace-write listing (workdir, /tmp, $TMPDIR, extra
  writable roots in order), custom vs read-only with the
  POSIX slash-tmp condition, opaque-cwd arm, network suffix
  only off the early-return arms; policy evaluation and
  PathUri spelling injected.
- [x] utils/fuzzy-match本体 (177 incl. tests): fuzzy_match
  subsequence over folded haystack with original-index
  mapping, sorted/deduped indices, window score over lowered
  positions, prefix bonus, empty-needle i32::MAX,
  fold_for_match, fold_char (ASCII lower, simple case fold
  via Codex_config_mcp.rl_fold, lowercase expansion incl.
  dotted capital I; sharp S never expands to ss).
- [x] utils/git-discovery本体 (120 + 185 tests) +
  git-utils get_git_repo_root/find_ancestor_git_entry:
  capacity 8, join/start/wait state transitions, join at
  full capacity, entry inserted before spawn with waiter
  notification, cancellation retains entry and slot,
  guard-drop-before-send completion, no completed cache,
  spawn-failure frees entry and resolves waiters to None
  with the warning wording, uncanonicalized keys; ancestor
  walk with gitfile/HEAD rule and file-base parent arm.
- [x] utils/sleep-inhibitor本体 (lib 113 + linux 230 +
  macos 107 + iokit bindings 27 + windows 119 + dummy 12):
  enabled/turn-running effects, Linux backend order and
  preferred fallback, live/dead/unqueryable child arms,
  immediate-exit and probe-error kill/reap arms, spawn
  NotFound silence, missing-backend log-once latch,
  release/drop kill-then-wait with exited-error silence,
  backend command args/null stdio/PDEATHSIG pre-exec guard,
  macOS assertion create/release lifecycle and warnings,
  Windows power request create/set/clear/close order,
  wide-reason encoding and error wordings, dummy backend.
- [x] utils/rustls-provider本体 (39 + 42 tests):
  Once-guarded aws-lc-rs installation, preinstalled-provider
  preservation without the scheme assert, installed-default
  panic and required-scheme assert wordings,
  provider_supports_required_signature_scheme membership.

Reuse: no ococ module linked (unix/str only); JSON shape
from Codex_config_cloud_bundle_delivery, io kinds from
Codex_config_home_directory, simple case fold from
Codex_config_mcp, registry/gate/filename-norm from the
existing scan modules.  ococ has no plugin manifest
discovery, sandbox summary, fuzzy matcher, bounded git
probe registry, sleep inhibition or rustls provider body.
照抄登记: marketplace/schema/manifest spellings, sigils,
summary category and listing spellings, scoring constants,
probe capacity/thread name/warning, assertion reason/type,
backend programs/args, blocker duration, required scheme
and panic/assert wordings; values live in code only.

Self-checks: +3 in codex_config_test.ml (compile-checked
only).  Syntax sanity only per instruction: ocamlc
-stop-after parsing on each new file and the test file,
all OK; no dune build, no network testing, no
login/dialogue testing, no differential execution.  No git
commit/push.

Remaining long tail, classified: semantic surface for the
six crates above is transcribed (清零 for this bundle);
what remains is only live execution / differential
capture, registered below with verdict not-run -- real
filesystem metadata/reads, sandbox policy evaluation and
PathUri native spelling, nucleo/serde_json crate byte
shape, detached threads and Tokio shutdown, helper
processes and PDEATHSIG delivery, IOKit/power-request
syscalls, real rustls registration; differential scan
execution itself (241 surfaces: cfg-01..cfg-217 above +
cfg-218..cfg-241 below); resident cfg-145 filename norm
scan re-runs every round.  Other config-adjacent utility
crates not yet in this line (audio, cargo-bin,
critical-path, image, output-truncation, pty, stream-parser)
belong to their owning tracks or a later config bundle;
they are not silently claimed here.

### Differential scan registry expansion (plugin/sandbox/discovery, registration only, verdict not-run)

| ID | 差异面 | 上游来源文件 | occx 对应模块 | 对拍方法 | 命令/输入 | 预期表面 |
|---|---|---|---|---|---|---|
| cfg-218 | plugin priority marketplace arms | utils/plugins/src/lib.rs (PluginPriority::for_local_id) | Codex_config_plugin_namespace | 状态对比 | harness plugin priority; bundled, alpha, primary-runtime, other, no-at ids | Bundled only on bundled marketplace last segment |
| cfg-219 | plugin slug and name sanitizing | utils/plugins/src/mcp_connector.rs | Codex_config_plugin_namespace | 状态对比 | harness sanitize slug; mixed case, punctuation runs, unicode, empty, dashes | lowercase hyphen slug, app fallback, underscore name |
| cfg-220 | mention sigils and migrated skills root | utils/plugins/src/mention_syntax.rs, lib.rs | Codex_config_plugin_namespace | 状态对比 | harness mention sigils; tool and plugin sigils, migrated skills root join | dollar and at-sign, metadata path verbatim |
| cfg-221 | agent plugin schema status arms | utils/plugins/src/plugin_namespace.rs (serde_json) | Codex_config_plugin_namespace | crate golden | pinned serde_json schema probe; supported, unsupported prefix, unrelated, malformed | status per arm, duplicate schema key last wins |
| cfg-222 | plugin manifest precedence order | utils/plugins/src/plugin_namespace.rs | Codex_config_plugin_namespace | 状态对比 | harness manifest precedence; root related, root unrelated, legacy triple present | root wins, else codex then claude then cursor |
| cfg-223 | plugin manifest symlink fail-closed | utils/plugins/src/plugin_namespace.rs | Codex_config_plugin_namespace | 状态对比 | harness manifest rejection; symlinked root, parent, manifest; nonregular entries | fail closed with no lower-precedence fallback |
| cfg-224 | sandbox summary disabled external arms | utils/sandbox-summary/src/sandbox_summary.rs | Codex_config_sandbox_summary | 状态对比 | harness sandbox summary arms; disabled, external, managed full-disk with/without net | danger-full-access early return, suffix asymmetry |
| cfg-225 | sandbox summary workspace-write roots | utils/sandbox-summary/src/sandbox_summary.rs | Codex_config_sandbox_summary | 状态对比 | harness workspace-write summary; tmp entries, extra roots, category-only variant | workdir listing order, category without roots |
| cfg-226 | sandbox summary custom read-only network | utils/sandbox-summary/src/sandbox_summary.rs | Codex_config_sandbox_summary | 状态对比 | harness custom and read-only summary; other writes, subpath writes, slash-tmp posix/windows | custom permissions vs read-only, network suffix |
| cfg-227 | sandbox summary opaque executor roots | utils/sandbox-summary/src/sandbox_summary.rs (PathUri) | Codex_config_sandbox_summary | 平台捕获 | platform executor root spelling; opaque cwd, windows and UNC workspace roots | native spelling preserved, opaque subpath custom |
| cfg-228 | fuzzy match indices and score | utils/fuzzy-match/src/lib.rs | Codex_config_fuzzy_matching | crate golden | pinned fuzzy match; subsequence hits, spread vs contiguous, case mix | original indices and window score byte-exact |
| cfg-229 | fuzzy match unicode folding | utils/fuzzy-match/src/lib.rs (nucleo fold) | Codex_config_fuzzy_matching | crate golden | pinned nucleo folding; dotted I, sharp S, final sigma, long S | folded match or none per upstream tests |
| cfg-230 | fuzzy match empty and prefix arms | utils/fuzzy-match/src/lib.rs | Codex_config_fuzzy_matching | crate golden | pinned fuzzy empty prefix; empty needle, prefix hit, non-prefix contiguous | max score empty, prefix bonus only at zero |
| cfg-231 | git repo root ancestor walk | git-utils/src/info.rs (get_git_repo_root) | Codex_config_git_root_discovery | 状态对比 | harness git root walk; nested dir, file base, gitfile, HEAD-less .git dir | nearest qualifying ancestor or none |
| cfg-232 | git discovery sharing and capacity | utils/git-discovery/src/lib.rs | Codex_config_git_root_discovery | 状态对比 | harness git discovery capacity; duplicate cwd at full capacity, queued third cwd | join never consumes capacity, queue starts on free |
| cfg-233 | git discovery cancellation no cache | utils/git-discovery/src/lib.rs | Codex_config_git_root_discovery | 状态对比 | harness git discovery lifecycle; cancel all waiters, complete, rediscover same cwd | entry retained, result shared, never cached |
| cfg-234 | git discovery spawn failure arm | utils/git-discovery/src/lib.rs | Codex_config_git_root_discovery | 状态对比 | harness git spawn failure; thread spawn error with waiters attached | entry freed, waiters resolve none, warning wording |
| cfg-235 | sleep inhibitor turn toggle arms | utils/sleep-inhibitor/src/lib.rs | Codex_config_sleep_inhibition | 状态对比 | harness sleep toggle; enabled and disabled, repeated true, toggle cycle | acquire/release effects per arm, state retained |
| cfg-236 | linux sleep backend fallback order | utils/sleep-inhibitor/src/linux_inhibitor.rs | Codex_config_sleep_inhibition | 状态对比 | harness linux sleep fallback; dead child, immediate exit, missing programs, retry | preferred order, log-once latch, silent NotFound |
| cfg-237 | linux sleep command and pre-exec guard | utils/sleep-inhibitor/src/linux_inhibitor.rs | Codex_config_sleep_inhibition | 平台捕获 | platform linux sleep command; both backends, parent death race, prctl failure | args and null stdio verbatim, SIGTERM guard arms |
| cfg-238 | macos sleep assertion lifecycle | utils/sleep-inhibitor/src/macos.rs | Codex_config_sleep_inhibition | 平台捕获 | platform macos assertion; create, repeat acquire, release, failure codes | single assertion, warning wording per failure |
| cfg-239 | windows sleep power request lifecycle | utils/sleep-inhibitor/src/windows_inhibitor.rs | Codex_config_sleep_inhibition | 平台捕获 | platform windows power request; create failure, set failure, clear/close failure | error wording and close-on-set-failure order |
| cfg-240 | rustls provider install and preserve | utils/rustls-provider/src/lib.rs | Codex_config_rustls_provider | 状态对比 | harness rustls provider; fresh global, preinstalled global, repeat ensure | aws-lc-rs installed once, preinstalled preserved |
| cfg-241 | rustls required scheme assert | utils/rustls-provider/src/lib.rs | Codex_config_rustls_provider | 状态对比 | harness rustls scheme assert; provider without required scheme on install arm | assert wording, preinstalled arm never asserts |

Method census (241 total): PTY 9, crate golden 60, mock SSE 25, oracle 字节 27, 平台捕获 32, 状态对比 88.  Verdict: all not-run.

## Round 26 T1: config clear-zero census + utility ownership

Census first, no new semantic body transcribed this round:
the owning surface is already carried, and the named
config-adjacent utilities belong to other tracks (below).
New module (<=2000 lines, registered last in dune):
codex_config_scan_census_ownership.ml (555).  Resident
cfg-145 filename norm scan re-run first: zero violations
in this directory; dune module list matches the .ml
listing (84 library modules + test after this round).
Counting method: .rs files per crate, wc -l lines, fn
declarations at line start (optional pub/pub(..), async,
unsafe, const); inline #[cfg(test)] fns count with their
src file, *_tests.rs/tests.rs count as test.

Core owning crates (upstream 52baeae):

| Crate | Files (src+test) | Lines (src+test) | fn (src+test) | pub fn |
|---|---|---|---|---:|
| config | 126 (78+48) | 42279 (24011+18268) | 1379 (839+540) | 451 |
| cloud-config | 16 (11+5) | 5403 (2358+3045) | 201 (105+96) | 53 |
| config-schema | 1 (1+0) | 43 (43+0) | 2 (2+0) | 0 |
| model-provider-info | 6 (4+2) | 2706 (1383+1323) | 103 (54+49) | 41 |
| total | 149 (94+55) | 50431 (27795+22636) | 1685 (1000+685) | 545 |

The inventory table at the top of this file has exactly
149 unique rows, no missing and no extra upstream file;
its line column is wc -l + 1 per file (50580 vs 50431).
Src type surface: 281 struct / 97 enum / 100 const /
4 trait / 30 type-alias declarations; public items are
inventoried in codex_config_upstream_surface_inventory.ml
(917 items).  555 of 809 unique src fn names appear
verbatim as tokens in this directory; the rest are
semantic renames (e.g. set_plugin_enabled ->
set_plugin_enabled_text), trait-impl arms (as_ref, deref,
visit_*) or inline test fns, not untranscribed surface.
occx side: 85 .ml files in this directory after this
round, 0 STUB markers in semantic modules (inventory
header mention only).

Utils partition (31 crates, 148 files, 31321 lines,
1374 fn): 23 claimed and carried by this line in
earlier rounds (70 files, 9262 lines, 498 fn):
absolute-path, approval-presets, cache, cached-str, cli,
elapsed, fuzzy-match, git-discovery, head-tail-buffer,
home-dir, json-equality, json-to-toml, model-facing-id,
oss, path-utils, plugins, process, redacted-string,
rustls-provider, sandbox-summary, sleep-inhibitor,
string, template.  8 owned and already carried by
other tracks (78 files, 22059 lines, 876 fn), not
claimed here:

- [x] audio (4 files, 1140 lines, 53 fn): tools,
  codex_utils_cli_audio_body.ml (897).
- [x] cargo-bin (2, 320, 11): provider,
  codex_cargo_binary_resources.ml (586).
- [x] critical-path (4, 1183, 51): tools,
  codex_timing_terminal_detection_body.ml (865); config
  keeps only the critical_path_timing feature key.
- [x] image (5, 1553, 60): tools,
  codex_image_decision.ml (415) +
  codex_image_pixel_codec.ml (267).
- [x] output-truncation (2, 1148, 51): protocol
  codex_output_truncation_utils.ml (1028) + provider
  codex_output_truncation_budget.ml (725).
- [x] pty (39, 10270, 343): sandbox
  codex_pty_spawn_helper.ml (803) + tools
  codex_pty_spawn_contract.ml (458).
- [x] stream-parser (8, 1506, 76): provider
  codex_assistant_stream_parsing.ml (851) + tools
  codex_stream_parser_body.ml (850).
- [x] path-uri (14, 4939, 231): protocol
  codex_path_uri.ml (1877); config keeps only the
  native-string boundary in
  codex_config_path_and_shell_env.ml.

Reuse: no ococ module linked (unix/str only); registry
types/validation from Codex_config_differential_scan,
merged registry + filename-norm checker from
Codex_config_scan_home_json_values via
Codex_config_scan_plugin_sandbox_discovery, precomputed
gate from Codex_config_pac_javascript_interpreter.  ococ
has no census/ownership registry.  照抄登记: no new
upstream constants this round; census numbers and
ownership spellings live in code only.

Self-checks: +2 in codex_config_test.ml (compile-checked
only).  Syntax sanity only per instruction: ocamlc
-stop-after parsing on the new file and the test file,
all OK; no dune build, no network testing, no
login/dialogue testing, no differential execution.  No
git commit/push.

Remaining long tail, classified: semantic surface for
the core crates and the 23 claimed utilities is
transcribed (清零 for this line); what remains is only
live execution (real fs/cloud/keyring/helper processes
behind injected facts), integrator wiring (config
library into the occx binary), platform capture (macOS
managed preferences, Windows ACL/proxy, pty arms in
owning tracks) and differential execution itself (253
surfaces: cfg-01..cfg-241 above + cfg-242..cfg-253
below), every verdict not-run; resident cfg-145
filename norm scan re-runs every round.

### Differential scan registry expansion (census/ownership, registration only, verdict not-run)

| ID | 差异面 | 上游来源文件 | occx 对应模块 | 对拍方法 | 命令/输入 | 预期表面 |
|---|---|---|---|---|---|---|
| cfg-242 | core crate file census vs inventory | config/cloud-config/config-schema/model-provider-info (149 .rs) | Codex_config_scan_census_ownership | oracle 字节 | harness core file census; upstream listing vs COVERAGE rows | no missing/extra row, line column wc+1 |
| cfg-243 | core fn and type surface census | core crates (1685 fn, 545 pub fn) | Codex_config_scan_census_ownership | 状态对比 | harness core fn census; src/test/pub counts | counts reproduce, renames not gaps |
| cfg-244 | claimed utility census partition | utils/* (23 of 31 crates) | Codex_config_scan_census_ownership | 状态对比 | harness utils partition; claimed vs other-track | disjoint complete partition, totals reproduce |
| cfg-245 | audio ownership verdict | utils/audio (4 files, 53 fn) | Codex_utils_cli_audio_body (tools) | 状态对比 | harness ownership audio | tools carries it, config claims nothing |
| cfg-246 | cargo-bin ownership verdict | utils/cargo-bin (2 files, 11 fn) | Codex_cargo_binary_resources (provider) | 状态对比 | harness ownership cargo-bin | provider carries it, config claims nothing |
| cfg-247 | critical-path ownership verdict | utils/critical-path (4 files, 51 fn) | Codex_timing_terminal_detection_body (tools) | 状态对比 | harness ownership critical-path | tools carries it, config feature key only |
| cfg-248 | image ownership verdict | utils/image (5 files, 60 fn) | Codex_image_decision/Codex_image_pixel_codec (tools) | 状态对比 | harness ownership image | tools carries it, config claims nothing |
| cfg-249 | output-truncation ownership verdict | utils/output-truncation (2 files, 51 fn) | Codex_output_truncation_utils/Codex_output_truncation_budget | 状态对比 | harness ownership output-truncation | protocol+provider carry it |
| cfg-250 | pty ownership verdict | utils/pty (39 files, 343 fn) | Codex_pty_spawn_helper/Codex_pty_spawn_contract | 平台捕获 | platform ownership pty | sandbox+tools carry it, platform arms theirs |
| cfg-251 | stream-parser ownership verdict | utils/stream-parser (8 files, 76 fn) | Codex_assistant_stream_parsing/Codex_stream_parser_body | 状态对比 | harness ownership stream-parser | provider+tools carry it |
| cfg-252 | path-uri ownership verdict | utils/path-uri (14 files, 231 fn) | Codex_path_uri (protocol) | 状态对比 | harness ownership path-uri | protocol URI form, config native boundary |
| cfg-253 | filename norm and dune sync re-scan | occx/lib/config listing and dune | Codex_config_scan_census_ownership | 状态对比 | ls occx/lib/config/*.ml; dune module list | zero violations, every module registered |

Method census (253 total): PTY 9, crate golden 60, mock SSE 25, oracle 字节 28, 平台捕获 33, 状态对比 98.  Verdict: all not-run.

## Differential loop first pass verdicts (T1 config, 2026-12-23)

Registry 253 entries (cfg-01..cfg-253). Code mirror with per-entry
verdict + evidence: codex_config_differential_verdict.ml (304 lines,
registered in dune). Register only: no semantic code changed, no
commit/push. Oracle /opt/hatch-image/bin/codex 0.164.0-alpha.9 vs
source 52baeae per CONTRACT.md s7 (never roll spec back to oracle);
occx _build/default/occx/bin/main.exe at HEAD 34a5b8f7, not rebuilt.
Isolation: CODEX_HOME ~/workspace/occx-scan-home/config/{oracle,occx},
mock ports 18101/18102, dummy env key only, no real login.

Counts: consistent 191, version-drift 6, true-diff 25,
blocked-live 31. Total 253.

Evidence groups (shared evidence covers many entries; per-entry
group in the verdict module):
- G1 oracle/occx harness 38 cases: help surfaces, features
  list/enable/disable, config decode errors (TOML unclosed/bad-key/
  duplicate, unknown field, model int, approval/sandbox/reasoning
  enums, features unknown/type, mcp command type, provider bad
  URL/wire_api, profile legacy, tui keymap, shell-env inherit),
  -c overrides, --enable unknown, approval/sandbox flag errors
  (byte-identical, rc2), mcp/plugin list, doctor.
- G2 state harness 15 cases: profile file/missing, project
  untrusted/trusted/explicit-untrusted, CODEX_HOME
  missing/file/symlink, features enable/disable write-back
  (comment preservation), mcp add/remove/get, logout, login status.
- G3 mock SSE: mock_responses.py + responses-hi.sse, custom
  provider base_url 127.0.0.1:18101/18102, exec --json hi.
  Oracle needs --skip-git-repo-check (trusted-dir gate); occx has
  no such gate. Oracle request 40,331 B with developer
  instructions + model-metadata error item before turn.started;
  occx request 2,035 B, no developer item, no metadata item.
- G4 self-check exe _build/default/occx/lib/config/
  codex_config_test.exe (built 13:45 UTC, stale vs HEAD 15:21 UTC,
  not rebuilt per instruction): 163 checks, 3 composite failures
  (live effects + custom ca + zstd; crate goldens offline verify;
  r14 request builder + date parse + goldens).
- G5 source对照 52baeae: strict_config.rs unknown-field warning,
  config_layer_source.rs display (user (path), session-flags),
  protocol.rs AskForApproval on-failure is serde alias (so oracle
  variant list incl. on-failure is drift, occx list matches
  source), cli cloud_config.rs bootstrap context.
- G6 census: 85 .ml, all in dune (86 with verdict module), zero
  serial filenames, zero STUB markers, 15 files >2000 lines
  (pre-existing, registered earlier).
- G7 features: oracle list 182 names, all present in occx
  registry; occx extras are source-newer names/aliases.

True diffs, by density/severity (register only, not fixed):
1. CLI wiring stubs (densest): features list/enable/disable,
   mcp list/add/remove/get, plugin list, doctor, login
   status/logout, --enable unknown validation all return
   "occx vertical slice ... execution not yet implemented" rc1
   and write-back leaves config.toml unchanged, while oracle
   performs them (cfg-05, cfg-13, cfg-26, cfg-63, cfg-121,
   cfg-181; G1+G2). Library semantics are transcribed; the
   binary surface is not wired.
2. Config error shape: occx lacks "Error: failed to load
   bootstrap configuration / Caused by:" wrapper, the
   "in `path`" suffix, integer values, and full nested paths
   (mcp_servers.x.command rendered as command); CODEX_HOME
   errors lack WARNING + "failed to resolve CODEX_HOME"
   wrapper (cfg-02, cfg-78, cfg-146, cfg-147; G1+G2).
3. TOML parse diagnostics: wording/span/caret differ
   (unclosed array at 1:10 vs expected `]` at 2:1; empty key
   wording; duplicate-key span/wording) (cfg-04; G1).
4. Load-time validation gaps: [features] apps="yes" and
   wire_api="bogus" accepted by occx, rejected by oracle
   (cfg-02, cfg-10; G1). Reasoning bogus, provider bad URL and
   bad tui keymap are accepted by both (consistent).
5. Project trust/profile: project layer counted regardless of
   trust, trusted project unknown-field warning absent,
   --profile applicability gate missing on features list
   (cfg-01, cfg-16, cfg-17, cfg-82, cfg-168; G2).
6. Mock exec shape: no trusted-dir gate, request body and
   event items as G3 (cfg-10; provider/cli tracks own most of
   this surface, config provider resolution implicated).
7. Self-check composite failures (stale exe caveat):
   cfg-34, cfg-50, cfg-76, cfg-92, cfg-94, and crate-goldens
   failure registered under cfg-14 (G4).
8. Registered deviations/unverified: hybrid approval popup
   (cfg-15, cfg-165, CONTRACT s9 user decision);
   regex_lite error spans single-caret, not byte-verified
   (cfg-14).

Version drift (6; occx follows source, oracle older):
cfg-03/cfg-79/cfg-143 unknown-field/feature warning present in
source, absent in oracle; cfg-81 -c deprecated help wording +
unknown-override warning; cfg-193 help surfaces (apply/cloud
removed, agents wording); cfg-12 Unicode 15.1 tables vs icu 2.2
pin (post-15.1 codepoints). Approval on-failure variant-list
difference is also drift (G5) but cfg-02 is true-diff overall.

Blocked-live (31; no real login performed): cfg-07 gateway
discovery, cfg-08 cloud bundle fetch, cfg-19 thread remote
gRPC, cfg-30 CFNetwork/WinHTTP, cfg-33 TLS live handshake,
cfg-37 Statsig, cfg-38 backend bundle/accounts, cfg-39
cloud-client, cfg-41 macOS MDM, cfg-42 Windows registry/ACL,
cfg-43 keyring store, cfg-46 live syscall/DNS, cfg-47 entropy
failure, cfg-48 constant-time machine structure, cfg-49
Windows proxy CONNECT auth, cfg-56 Windows named pipe,
cfg-77 macOS PlatformTrust, cfg-83 loader macOS/Windows,
cfg-86 cloud discovery choice, cfg-98 headers helper COMSPEC,
cfg-103 keyring trace, cfg-104 secret-service gate, cfg-108
macOS/Windows diagnostics, cfg-119 gateway OAuth session,
cfg-120 thread remote auth, cfg-136 WinGet/macOS bundle,
cfg-148 dirs::home_dir platform arms, cfg-182 credential
stores, cfg-207 Windows SDDL/DACL, cfg-238 macOS sleep,
cfg-239 Windows sleep. Reasons: real ChatGPT/cloud/gateway
credentials, or non-Linux platform behaviour the Linux oracle
cannot decide.

Consistent (191): source对照 + G4/G5/G6/G7 group evidence, no
diff found this pass; deep library entries (crypto, zstd
decode, unicode/idna, schema, requirements composition,
extensions, plugin/sandbox-summary/fuzzy/git/sleep-linux,
census/ownership cfg-242..253) rest on transcription +
self-checks, not per-entry oracle bytes. Next pass should
prioritise wiring-stub surfaces once implemented, error-shape
byte diffs, and re-running G4 with a fresh build.

## Differential fix round 1 (T1 config, 2026-12-24)

Library-side fixes for first-pass true diffs (binary dispatch for
features/mcp/plugin/doctor/login stays cli-track; root codex_home
wiring stays integrator).  Oracle probes re-run in isolation
(CODEX_HOME under ~/.cache/occx-config-fix, dummy config only).

- Error shape (cfg-02, cfg-78 -> consistent/drift): diagnostics
  renderers for the anyhow chain (bootstrap context, single-cause
  4-space indent, numbered multi-cause), toml::de::Error Display
  snippet, serde_path_to_error "in `path`" cause, and the
  CODEX_HOME alias WARNING + "failed to resolve CODEX_HOME" chain.
  Loader returns fully rendered strings; callers must not re-wrap.
  Typed decode now renders serde Unexpected values (integer `123`,
  string "yes", boolean `true`, floating point, sequence, map),
  full nested paths (mcp_servers.x.command), unit-variant enum
  wording, and validates at load: [features] bool flattening
  (path stops at `features`), structured FeatureToml untagged
  mismatch, tool_registry struct, wire_api responses/chat/bogus.
  Approval variant list keeps source spelling (on-failure is a
  serde alias; oracle listing it is version drift).
- TOML diagnostics (cfg-04 -> consistent): error record carries
  span_length; duplicate key underlines the key token, empty key /
  unclosed array / unclosed inline table / unclosed table /
  invalid basic+literal string / invalid boolean+float / leading
  zero / underscore placement / missing comma / unquoted string /
  key-with-no-value wordings and positions match oracle probes.
  Inline-table trailing comma accepted (TOML 1.1, cfg-258).
- Project trust (cfg-01/16 -> drift, cfg-82/168 -> consistent):
  loader derives trust from merged-so-far [projects] (incl.
  session overrides) instead of requiring the caller to supply
  it; decision order layer-dir then project root (marker from
  project_root_markers, default .git); disabled_reason uses
  upstream wording; load_result carries project_trust/key.
  Trusted-project unknown-field warning now fires per source
  (absent in oracle = drift).
- Write-back wiring (cfg-05/13/63/121 narrowed, still true-diff
  at the binary): codex_toml_edit entry points
  set_feature_enabled (unknown flag error verbatim),
  add_mcp_server, remove_mcp_server (missing = rc0 not-found
  line) with upstream stdout messages, ready for cli dispatch.
- CODEX_HOME (cfg-146/147 narrowed): render_find_codex_home_error
  in codex_config_home_directory; root codex_home.ml still
  returns the bare message.
- New findings: cfg-254 projects trust_level location wrapper
  (0:/1: chain) not yet rendered; cfg-255 exec-path
  "Error loading config.toml:" context vs bootstrap anyhow chain
  (per-command context, cli wiring); cfg-256 unsigned
  expected/range (u16 port, u64 retries, usize max_bytes)
  fixed; cfg-257 datetime-in-string-field fixed; cfg-258 above.
- Still true-diff in this line: cfg-10 mock request shape
  (provider/cli), cfg-14 regex_lite span widths, cfg-15/165
  hybrid approval (registered deviation), cfg-17 --profile gate
  (cli), cfg-26 login/logout dispatch (cli), cfg-34/50/76/92/94
  self-check composites (pending fresh run), cfg-181 startup
  dispatch stubs (cli), cfg-254/255 above.  Blocked-live
  unchanged (31).

Verdict counts after fix round 1: consistent 198, version-drift
9, true-diff 20, blocked-live 31 (258 total; was 191/6/25/31 =
253).  Fixed 7 true diffs (4 -> consistent, 3 -> drift),
narrowed 7, new findings 5 (2 true-diff, 3 consistent-fixed).
Self-checks: 206 checks, 8 failures -- the 5 new fix-round
checks pass; failures are pre-existing composites (live
effects/custom-ca/zstd, crate goldens, r14 request builder,
r15 x448/constant-time/goldens, r16 live+goldens, r21 goldens)
plus a pre-existing r16 precomputed crash (Ed448 L 56-byte BE
indexed as 57) fixed in codex_config_execution_fold.ml.

## Fix round 2 / third-pass acceptance (2026-12-24)

Verdict ledger: 258 -> 262 rows; consistent 198 -> 207,
version-drift 9, true-diff 20 -> 15 (6 flipped consistent
incl. cfg-254 at the binary, 1 new true-diff cfg-259, net -5), blocked-live 31 unchanged.
Self-check: 209 checks, 0 failures (was 206 checks, 8 failures
at round start; +3 fix-round checks).

### Self-check composites root-caused (cfg-34/50/76/92/94, cfg-262)

- `codex_config_ecma_regexp_json_rendering.ml`: zstd magic
  constant byte order (0xfd2fb528), reserved frame-header bit
  rejected, truncated header -> None; zstd-frame-1 golden
  input replaced with a legal frame.
- `codex_config_zstd_encoder.ml`: fwd_write MSB-first vs
  parser LSB-first broke every FSE counts header (COVER dict
  parse); now LSB-first.
- `codex_config_feature_configs.ml`: BLAKE3 IV typo
  0x1F83D9AC -> 0x1F83D9AB.
- `codex_config_constant_time.ml`: ct_leq_be borrow direction.
- `codex_config_complete_formula_ct.ml`: Montgomery ladder
  x3 aliased x1, in-place cswap corrupted the base point.
- `codex_config_secp521_x448_ed448.ml` +
  `codex_config_ed448_variants.ml` (cfg-261): Ed448 is an
  a=1 curve (decode/add were a=-1); scalar_mod_l truncated
  114-byte hashes at 24 limbs. Verified against independent
  python RFC 8032 computation.
- `codex_config_http_request_builder.ml`: Date.parse ISO gate
  matched the T in GMT; AES-128-GCM empty golden expectation
  corrected to the NIST GCM case-1 tag (openssl-checked).

### Validation semantics (cfg-254/255/260)

- Loader validates project_root_markers then projects trust
  in merged-so-far (upstream order), relocating failures to
  the first file layer carrying the value
  (first_layer_config_error): bootstrap 0:/1: chain and exec
  located block byte-checked against oracle probes, incl.
  non-string trust_level (layer "wanted string or table" vs
  cause "invalid type: unit variant, expected string only")
  and marker element spans. `load_detailed` exposes both
  renderings; root must pick exec_rendered for exec/tui
  (cfg-255 remains true-diff at the binary).
- Merged decode errors now record the structured form too
  (exec "Error loading config.toml: <cause>" + empty line).

### Config origins / read / write (cfg-259, new)

- New `codex_config_origins_read_write.ml` (1072 lines):
  origins_with_path_filter (aliases, feature-policy filter,
  profiles network_proxy/credentials retention, tui
  status_line retention), effective_config, flattened leaf
  keys, config/read shaping (exclude_origins, exact-
  requirement filter, apps origins injection, packaged-
  defaults removal, high-to-low layers), exact
  version_for_toml digest (canonical JSON sha256; the older
  layer-stack digest is float/datetime-imprecise), and the
  full config/batchWrite decision (keyPath parsing, merge/
  upsert + structured-feature retention, shell-environment
  filter representation switching, credential provider
  edits, override metadata, expected_version conflict,
  legacy profile/profiles errors, hooks trusted_hash split).
  Digest byte-checked against oracle app-server config/read
  (user layer sha256:cbe9262a... for the probe config).
- Binary still returns origins={} / layers=[] and a partial
  config object; appserver/root wiring pending (parallel
  appserver track has its own codex_appserver_config_origins
  in flight - coordinator to reconcile).

### Third-pass binary probes (root wiring flips)

- features enable <unknown>: now byte-consistent (flip).
- Still true-diff at binary (cli/root/provider owned):
  features list empty; enable unified_exec -> Unknown feature
  flag; --profile gate missing; CODEX_HOME nonexistent
  ignored on features list; mcp list/add/remove, plugin list,
  doctor stub; login status/logout auth store not wired.

## Fix round 3 / fourth-pass acceptance (2026-12-24)

Verdict ledger: 262 -> 265 rows; consistent 207 -> 211,
version-drift 9 -> 11, true-diff 15 -> 12 (4 flipped:
cfg-05/255 consistent, cfg-17/121 drift; 1 new true-diff
cfg-263; net -3), blocked-live 31 unchanged.
Self-check: 217 checks, 0 failures (+8 fix-round checks).

### Root-wiring acceptance flips (binary probes vs oracle)

- cfg-05 write-back: features enable/disable and mcp
  add/remove wired; config.toml bytes match oracle including
  comment preservation. cfg-255 exec config errors byte-exact
  (located block + `Error loading config.toml:` cause).
- cfg-17 `--profile` gate present, source wording with
  migrate-nfs-db (oracle older = drift). cfg-121 features
  list populated: 265 keys, exactly the source registry key
  set and stages (oracle 182 = drift).
- cfg-259 origins: config/read origins, user layer and
  version digest byte-exact; empty-home layers exposed the
  required-layer gap below. Remaining: features expansion
  (appserver), 109 vs 106 config keys (source-newer).
- Still true-diff narrowed: cfg-26 forced_login_method not
  applied in login status; cfg-63 marketplace add/remove
  stub + plugin list --json shape; cfg-146/147 CODEX_HOME
  bare message on features list, ignored on mcp list
  (library renderer ready); cfg-181 doctor 44 vs 151 lines;
  cfg-13 root drops mcp add --env / rejects --url (library
  entries below); cfg-10/14/15/165 unchanged.

### Library fixes

- Loader required layers (cfg-264): system, base user and
  profile-v2 layers always in the stack as empty tables when
  the file is missing or ignore_user_config is set
  (load_config_toml_for_required_layer /
  load_user_config_layer), so config/read lists user+system
  for an empty CODEX_HOME like oracle.
- toml_edit decor (cfg-265): remove_table drops the table's
  decor prefix (blank/comment block above the header, incl.
  document-leading comments), keeps the following section's
  decor (sibling first-child normalization drops it, later
  sibling drops only its comment lines, EOF trailing decor
  kept), emptied document renders "", and mcp remove prunes
  the empty [mcp_servers] parent. All oracle-probed.
- MCP add entries: add_mcp_server_full (--env sub-table in
  flag order) and add_mcp_server_url (--url,
  --bearer-token-env-var) returning mcp_add_outcome with the
  login-hint decision (stdio/bearer Unsupported = no hint,
  plain HTTP Unknown = hint; discovery/disabled-store arms
  stay caller/provider).

### New finding

- cfg-263 mcp text rendering (cli/root): stdio add prints
  the OAuth login hint, list Auth column lowercase/unpadded
  vs `Unsupported`, get missing `remove:` line. JSON forms
  byte-consistent.

## Fix round 4 / fifth-pass acceptance (2026-12-24)

Verdict ledger: 265 -> 266 rows; consistent 211, version-drift
11, true-diff 12 -> 13 (no flips; 1 new true-diff cfg-266),
blocked-live 31 unchanged.
Self-check: 227 checks, 0 failures (+10 fix-round checks);
dune build occx/lib/config passes.  Remaining true-diff is almost all
root/cli/appserver wiring; this round narrowed the library side
of cfg-13/14/26/263 and re-probed every true-diff entry at the
HEAD 721ecc94 binary vs oracle.

### Library fixes

- mcp add --env order (cfg-13): add_mcp_server_full writes the
  env sub-table alphabetically with last-value dedup
  (upstream table_from_pairs sorts; --env pairs collect into a
  HashMap first).  Oracle-probed: ZULU/ALPHA/MIKE/BRAVO flags
  write ALPHA/BRAVO/MIKE/ZULU.  Root still drops --env and
  rejects --url at the binary.
- regex_lite span widths (cfg-14): rl_parse errors carry
  (message, start, width) codepoint spans; look-around opener
  3/4 carets, unrecognized escape 2, class range whole
  construct, counted repetition whole {..} (wording corrected
  to "in a counted repetition"), \p{..} whole construct,
  unclosed group/class caret on the opener, POSIX class and
  capture-name spans.  Renderer underlines the span on the
  containing pattern line (tab-aware prefix).  No binary
  surface byte-probes this (requirements regex loads only from
  managed /etc/codex/requirements.toml); crate golden still
  pending, entry stays true-diff.
- forced_login_method visibility (cfg-26):
  codex_config_extensions gains auth_mode_uses_codex_backend,
  auth_mode_is_allowed, auth_restriction_error,
  stored_auth_visible (AuthConfig::load_auth filtering: stored
  api key under forced chatgpt is invisible, login status
  prints Not logged in rc1) and forced_login_method_violation
  logout wordings, transcribed from login/src/auth/manager.rs.
  Root login status still shows the API key.
- mcp text rendering (cfg-263): new
  codex_config_mcp_text_rendering.ml renders mcp list/get text
  byte-exact vs oracle probes -- McpAuthStatus Display
  (Unsupported/Not logged in/Bearer token/OAuth), padded
  columns incl. final column, format_env_display masking
  (KEY=*****, env sorted then env_vars), http_headers_helper
  and remove:/profile-settings lines, disabled get form.
  Binary still renders lowercase unpadded Auth, unmasked
  env_vars, and omits helper/remove lines; cli/root must call
  the library renderer and the login_hint decision.

### Fifth-pass binary probes (root-wiring acceptance)

- cfg-63 plugin list --json flipped: {installed,available}
  object byte-consistent; plugin/marketplace list text
  consistent.  Marketplace add/remove still stub rc1 vs oracle
  "failed to resolve local marketplace source path" /
  "marketplace `x` is not configured or installed".
- cfg-259 config/read (params {}): origins consistent,
  features expanded (19 keys vs oracle 12, source-newer),
  config keys 109 vs 106 (code_mode/responses/rollout_trace).
  Remaining: approval_policy/sandbox_mode/model_provider
  defaults materialized vs oracle null (source effective
  ConfigToml leaves unset; appserver shaping).
- cfg-266 new: config/read includeLayers=true hangs at the
  binary (no response in 25s, empty and populated home;
  params {} answers, oracle answers both).  Appserver
  dispatch; library origins/layers ready.
- Still true-diff unchanged at binary: cfg-10 mock request
  shape (provider/cli), cfg-13/263 above, cfg-15/165 hybrid
  approval deviation, cfg-26 above, cfg-146/147 CODEX_HOME
  bare message on features list and ignored on mcp list
  (library renderer ready), cfg-181 doctor 44 vs 153 lines
  (cli-owned sections).
- Fresh scan, no new diffs beyond cfg-263 extensions: mcp
  get --json, mcp get/remove missing, plugin list text,
  plugin marketplace list, -c unknown key, -c model int,
  reasoning/approval/sandbox enum decode (approval variant
  list is cfg-02 drift), tui keymap, shell-env inherit, mcp
  env_vars/disabled/url list+get.

## Fix round 5 / sixth-pass acceptance (2026-12-24, HEAD 3bec1ed1)

Fresh scan: all 109 ConfigToml fields probed with a wrong-typed
value (`<field> = 1.5`, features list, stderr+rc vs oracle).
44 same, ~55 fields unvalidated in decode (rc0 vs oracle
bootstrap rc1: daybreak, auto_review, browser_use, computer_use,
permissions, tui, analytics, feedback, apps, otel, windows,
notice, agents, goals, memories, skills, hooks, plugins,
marketplaces, profiles, orchestrator, cloud, audio, realtime,
tools, tool_suggest, ghost_snapshot, desktop, experimental_*
strings/tables, ...), expected-name drift (sqlite_home/log_dir
"path string", project_doc_max_bytes/tool_output_token_limit
usize, background_terminal_max_timeout u64,
ShellEnvironmentPolicyTomlRaw), and first-error order was
struct order vs serde document order (analytics-before-model
probe).  Nested probes: tui.notifications untagged, otel
exporter variants/table form + protocol, goals/otel NonZero,
missing-field idp (mcp_enterprise_managed_auth) and type
(experimental_thread_store), flatten path truncation
(permissions/plugins/apps), tui keymap binding shape,
forced_chatgpt_workspace_id untagged Repr, audio
microphone_channel untagged.

Fix (codex_config_toml_types.ml): decode pre-validates every
field in document order (validate_fields_in_document_order);
typed fields reuse their decoders (sandbox_workspace_write/
history/projects/features/shell_environment_policy extracted
to decode_* functions), remaining fields use a transcribed
field-check table (scalar/enum/string-map/nested-table/
map-of/flatten-map/array-of-table/untagged shapes, nested
scalar fields per upstream struct).  Unknown keys ignored
(serde default).  Source-newer validations registered as
cfg-268 version-drift (otel gateway, osc777, rollout_trace,
code_mode, responses.process_mode, skills.catalog_layout,
realtime.session_type, tui.max_conversation_width >= 20).
Self-check 228/228 (new document-order check).  Binary flip
expected on rebuild: root already routes config.toml and -c
overrides through loader decode (pre-fix binary: -c
analytics.enabled="yes" rc0 vs oracle rc1).

Sixth-pass verdicts: cfg-267 consistent (new+fixed), cfg-268
version-drift (new), cfg-266 narrowed (includeLayers answers
in communicate-style probe, layers=[]; pass-5 hang not
reproduced under this shape; appserver-owned).  Other 12
true-diff unchanged at pre-fix binary: cfg-10/13/14/15/26/63/
146/147/165/181/259/263 (root/cli/provider/appserver wiring
or registered deviation).  Counts: 212 consistent / 12 drift
/ 13 true / 31 blocked = 268 (was 211/11/13/31 = 266).

Remaining library long tail in this cluster: complex nested
tables checked for shape + scalar fields only (tui
effects/rendering/presets/model_availability_nux, hooks
events, permissions profile bodies, agents roles, skills
config entries, tool_suggest entries, browser/computer-use
origin/app policies, mcp idp body, otel tls/tool_result);
keymap contexts checked for binding shape, not action names.

## ococ overlap candidates (registered 2026-12-24, not replaced)

Per new-stage instruction: differential convergence first,
then ococ overlap scan.  Candidates only; no replacement
this round.  Summary table occx/OCOC-OVERLAP.md is
coordinator-maintained.

| occx config module | ococ counterpart | overlap |
|---|---|---|
| codex_config_cloud_bundle_delivery / cloud_backend / origins_read_write (JSON value/parse/print) | lib/json.ml | JSON codec; occx shape already follows ococ, serde_json wording layer stays |
| codex_toml_edit (comment-preserving edit) | lib/jsonc_edit.ml, lib/config_update.ml | decor-preserving edit engine pattern; TOML vs JSONC grammar differs |
| codex_config_loader / layer_stack_state (discovery, layering) | lib/config_discovery.ml, lib/config_load.ml, lib/config_watch.ml | config discovery/merge/watch; codex layer precedence + trust is codex-specific |
| codex_config_unicode / codex_config_idna (UCD/UTS46/NFC) | lib/unicode_norm.ml | NFC/normalization tables; occx tables are fuller (15.1 UCD), ococ verified in TUI use |
| codex_config_model_provider (endpoint URL/IDNA/punycode) | sqrequest/sq_tls.ml (idna_label), lib/runner_provider.ml | punycode/IDNA label, provider header spellings |
| codex_config_fuzzy_matching | lib/fuzzy.ml, lib/fuzzy_accents.ml | fuzzy scoring/accent folding |
| codex_config_path_and_shell_env (wildmatch, shell env) | lib/tool_glob.ml | glob/wildmatch matching |
| codex_config_toml_datetime / diagnostics datetime | lib/json.ml / sqrequest date parsing (bear_tls_server) | RFC3339/IMF-fixdate parse+format |
| codex_config_plugin_archive_download (RSA verify, bignum) | sqrequest/bear_tls_server.ml | Montgomery bignum already copy-carried from there |
| codex_config_execution_* / tls_* / zstd_* / complete_formula_ct / constant_time (crypto/compression primitives) | sqrequest/bear_chacha.ml, sqrequest/bear_mlkem.ml, sqrequest/sq_tls.ml, lib/x25519.ml, lib/push_crypto.ml | ChaCha/X25519/TLS primitives; zstd has no ococ counterpart found |
| codex_config_http_* (request builder/transport decisions) | lib/http_engine.ml, lib/ai_http_runtime.ml, sqrequest/sqrequest.ml | HTTP request shape/transport |
| codex_config_auth_claims_proxy_routing (JWT, proxy env) | lib/auth_login.ml, lib/oauth_refresh.ml, lib/credential_chain.ml | JWT/OAuth claim handling, credential store |
| codex_config_mcp / mcp_text_rendering | lib/mcp.ml, lib/mcp_remote.ml, lib/mcp_wiring.ml | MCP server config shape/rendering |
| codex_config_schema / schemars_generator | lib/schema_contracts.ml, lib/tool_schema_projection.ml | JSON-schema generation |
| codex_config_git_root_discovery | lib/worktree.ml, lib/fs_util.ml | git root/worktree discovery |
| codex_config_home_directory / path_utilities | lib/platform.ml, lib/fs_util.ml | home/platform path handling |
| codex_config_blocking_lru_cache / capped_output_buffer / string_truncation_template | lib/shared_cache.ml, lib/tool_output.ml | LRU cache, output capping/truncation |

## Fix round 6 / seventh-pass acceptance (2026-12-24, HEAD a0fd191e)

Binary probes at the fix5 binary: the 13 true-diff unchanged
(cfg-10/13/14/15/26/63/146/147/165/181/259/263/266 — root/cli/
appserver wiring or registered hybrid deviation; mcp add --url
still unwired, --env written but stdio login hint printed,
forced_login_method still not applied, marketplace add/remove
still stub, CODEX_HOME bare/ignored, doctor short).

Fresh nested-table scan (32 wrong-type cases, `features list`
stderr+rc vs oracle) closed the round-5 long tail (cfg-269):
empty-field tables now validate nested scalar/enum/required
fields — tui effects/rendering, presets (required input),
model_availability_nux (flatten u32, parent path), browser/
computer-use allow-deny origin/app policies + windows exes,
permissions profile bodies (description/extends, workspace_roots
bool map, filesystem untagged access modes incl. scoped tables
and glob_scan_max_depth, network scalars/mode/domains/
unix_sockets/mitm hooks+actions, credentials mask_files/files),
mcp idp (required issuer/client_id), tools web_search untagged
bool-or-config input + location, experimental_request_user_input/
update_plan/image_generation/notes, tool_suggest discoverables/
disabled_tools (required type/id), agents roles, skills bundled
+ config (required enabled), hooks events matcher groups +
tagged handlers (command/mcp_tool/prompt/agent), otel tool_result
max_bytes, exporter table form (required endpoint, protocol for
otlp-http) + tls certificate paths, apps/plugins nested
(omit_tools_from, approval modes/reviewers, tools/links,
plugin mcp_servers overlays). Flatten-buffered error paths now
truncate at the flatten parent (apps, plugins, permissions,
model_availability_nux), matching oracle `in \`apps\``.

Semantic validation (cfg-270): loader validate_client_config
extended to approval_policy="untrusted" rejection, tui.presets
slot-digit + input empty/shell-command/8000-byte rules, and
permission-profile selection (profiles without
default_permissions unless legacy sandbox_mode, default requires
[permissions] table, undefined profile, unknown built-in
`:bogus`, extends undefined/unsupported built-in/cycle) —
wording oracle-probed on features/mcp/plugin list.

Source-newer nested validations the oracle accepts (tools.notes
recent, image_generation storage, agents.roles fields, hooks
events shape, mcp idp auth-method/secret fields) registered
cfg-271 version-drift. Keymap unknown context/action/binding and
tui.status_line_provider scalar are accepted by oracle and left
unvalidated (source keymap is a map; binding parse is TUI-side).

Self-check: 230 checks, 0 failures (+2 fix-round checks).
Binary rebuild blocked this round by another track's mid-edit
syntax error in appserver schema driver; library flips expected
on rebuild (root already routes config through loader
decode/validate). Verdict counts: 214 consistent / 13 drift /
13 true / 31 blocked = 271 (was 212/12/13/31 = 268).

## Fix round 7 / eighth-pass acceptance (2026-12-24, HEAD 02c9c30f)

Binary re-probes of the 13 true-diff: unchanged, all root/cli/
appserver consumption of ready library supply (cfg-13 mcp add
drops --env, rejects --url; cfg-263 stdio login hint, lowercase
unpadded Auth, env unmasked, get missing helper/remove lines;
cfg-26 forced_login_method not applied in login status; cfg-63
marketplace add/remove stub; cfg-146/147 CODEX_HOME bare message
on features list, ignored rc0 on mcp/plugin list; cfg-181 doctor
short; cfg-259 config/read defaults materialized vs oracle null,
109 vs 106 keys; cfg-266 includeLayers layers=[] vs oracle
user+system; cfg-10/14 provider/crate-golden surfaces, cfg-15/165
registered hybrid deviation).

Fresh semantic scan (89 cases: unknown nested keys, numeric
bounds, mcp/provider/approval combinations, features list
stderr+rc vs oracle) found 30 diffs, fixed in
codex_config_toml_types.ml decode (cfg-272):

- MCP TryFrom<RawMcpServerConfig>: command+url / neither
  ("url is not supported for stdio" / "invalid transport"),
  cross-transport field rejection both arms in source order,
  startup/tool timeout Duration conversion (negative / too big
  or NaN; tool path keeps field, startup reports server path),
  env_vars source local/remote (stdio arm), http_headers_helper
  empty and non-local environment_id, oauth client_secret
  empty / requires client_id, tool_input_schema_max_bytes
  NonZeroUsize.
- validate_model_providers: reserved built-in IDs
  (openai/ollama/lmstudio; bedrock/gcp overridable, openai only
  model_catalog_url per source), provider name non-empty
  (bedrock/gcp/openai exempt per source), aws only on bedrock,
  bedrock override field restriction, gcp credential_file
  absolute, auth.command non-empty and auth conflicts
  (env_key/experimental_bearer_token/requires_openai_auth).
  Errors report the model_providers path.
- AgentsToml flatten roles: unknown [agents] keys are role
  names (scalar value or bad description/config_file/
  nickname_candidates = AgentRoleToml error truncated to the
  agents path; [agents.roles.x] is a role named "roles" and is
  not deep-validated -- occx previously over-validated it);
  max_threads alias checked as usize.
- GranularApprovalConfig: sandbox_approval/rules/
  mcp_elicitations required (missing-field in struct order at
  approval_policy), skill_approval/request_permissions default
  false, field type errors at approval_policy.<field>.

Source-newer exemptions the oracle rejects registered cfg-273
version-drift (openai empty/catalog-only override, gcp name
exemption). After fix: 89/89 scan cases byte-same stderr+rc;
self-check 231 checks, 0 failures (+1 fix-round check).
Verdict counts: 215 consistent / 14 drift / 13 true / 31
blocked = 273 (was 214/13/13/31 = 271). Remaining true-diff is
entirely root/cli/appserver wiring or registered deviation;
library supply ready: add_mcp_server_full/url + login-hint
decision, mcp text renderer, stored_auth_visible +
forced_login_method_violation, marketplace_edit upsert/remove,
render_codex_home_error, config_read_layers/origins.

## Fix round 8 / ninth-pass acceptance (2026-12-24, HEAD 901db8ff)

Binary re-probes of the 13 true-diff: verdicts unchanged, all
root/cli/appserver consumption of ready library supply.
Narrowed: cfg-263 env masking (FOO=*****) now at binary,
Auth lowercase/unpadded + mcp get helper/remove lines +
stdio login hint remain; cfg-266 includeLayers now answers
with the user layer only (system layer missing vs oracle
user+system). cfg-13 mcp add still drops --env and rejects
--url, cfg-63 marketplace add/remove stub, cfg-146/147
CODEX_HOME handling, cfg-181 doctor short, cfg-259
config/read defaults materialized vs oracle null,
cfg-26 forced_login_method, cfg-10/14 provider/crate-golden
surfaces, cfg-15/165 registered hybrid deviation.

Fresh scans (51 + 45 cases, `features list` stderr+rc vs
oracle, plus mcp/plugin/login arms) found the structured
features + Config-load semantic long tail, fixed in library:

- decode_features (codex_config_toml_types.ml): every
  structured [features.*] table now validates against the
  feature_configs.rs/runtime_auth.rs field tables
  (deny_unknown_fields, field types incl. NonZero/u8 bounds,
  enum spellings, nested structs, string maps, credential
  providers, elastic sections, adjacently-tagged
  housekeeper batch_limit, ReasoningEffort custom strings);
  failures render the untagged FeatureToml wording at
  features.<key>. tool_registry unknown-field/wrong-type
  serde wording at full path. Guardian v2/v3 custom
  deserializer bounds (review_threshold, transcript token
  ranges 100..=100000, entry<=total, split sum=100) surface
  their own wording (cfg-274).
- validate_config_load_semantics (codex_config_loader.ml,
  chained after validate_client_config in load):
  model_post_turn_compact_threshold_percent <= 100,
  async-compaction percent 1..=100, token_budget validate
  when enabled (threshold positive, template non-empty/
  <=2000 bytes, guidance/fallback bounds, fallback buffer
  required/positive), rollout_budget resolve (both-set,
  missing limit, finite positive allowance, reminder
  thresholds, weights), model_provider existence against
  built-ins + configured (ollama-chat removed wording),
  multi_agent_v2 threads/timeouts (0..=3600000, ordering
  with 10000/30000/3600000 defaults) and tool_namespace
  rules (empty/whitespace/charset/64/reserved incl.
  mcp/mcp__/image_gen), agents thread cap >= 1 (cfg-275).
- Source-newer vs oracle registered cfg-276 version-drift:
  guardianv3/send_message_to_user_async structured tables
  (oracle flatten-bool), rollout_budget limit_budget
  wording (oracle limit_tokens-only).

Self-check: 232 checks, 0 failures (+1 fix-round check).
Verdict counts: 217 consistent / 15 drift / 13 true / 31
blocked = 276 (was 215/14/13/31 = 273). Remaining true-diff
is entirely root/cli/appserver wiring or registered
deviation; library supply ready: add_mcp_server_full/url +
login-hint decision, mcp text renderer, stored_auth_visible
+ forced_login_method_violation, marketplace_edit
upsert/remove, render_codex_home_error,
config_read_layers/origins.

## Fix round 9 / tenth-pass acceptance (2026-12-24, HEAD 30d23212)

Binary re-probes of the 13 true-diff: unchanged, all root/cli/
appserver consumption of ready library supply (cfg-13 mcp add
drops --env, rejects --url; cfg-263 stdio login hint, lowercase
unpadded Auth, mcp get helper/remove lines; cfg-26
forced_login_method not applied; cfg-63 marketplace add/remove
stub; cfg-146/147 CODEX_HOME bare/ignored; cfg-181 doctor
short; cfg-259/266 config/read defaults/layers; cfg-10/14
provider/crate-golden surfaces; cfg-15/165 registered hybrid
deviation).

Fresh scan (47 cases, `features list` stderr+rc vs oracle plus
mcp add/list/get, login status, marketplace add/remove, doctor
arms) found the next Config-load tail, fixed in library
(cfg-277 consistent):

- validate_extra_metadata (responses_api_metadata): >16
  entries, key >64 bytes or non-ASCII-identifier, reserved keys
  (session_id etc.; backward-compatible sampling_request_id /
  analytics_enabled pass), value >128 bytes.
- windows.allow_mxc=false + sandbox="mxc" rejection.
- model_instructions_file / experimental_compact_prompt_file:
  read failure ("failed to read <context> <path>: <os error>")
  and empty-after-trim, relative paths resolved against
  CODEX_HOME; model_catalog_json: missing file bare os error,
  parse failure / missing `models` / empty models / missing
  `slug` with serde_json-style wording.
- Per-layer shell-environment filter validation
  (validate_enabled_config_layers): filter variant/type,
  filters-vs-legacy mix, duplicate pattern ignoring case,
  exclude/include_only element types now surface as the
  located `path:line:col: message` bootstrap cause (toml
  table span: exact header at bracket, implicit parent at
  key, dotted key at key, inline at value); session-flags
  keeps "invalid shell environment policy in session-flags".
- TOML integer overflow wording: positive past i64::MAX is
  "u64 value was too large" (incl. hex), negative past
  i64::MIN is the i128 Unexpected form (single-spaced).

Source-newer vs oracle registered cfg-278 version-drift:
guardianv2 elastic-budgeting resolve (sync_elastic_budgeting
requires nonempty sync_elastic_sections; section names,
nested_tool_names, token limits, duplicates) and
http_headers_helper_env_vars grant validation per layer
(oracle predates both fields).

Self-check: 233 checks, 0 failures (+1 fix-round check).
After fix all 47 scan cases byte-same stderr+rc vs oracle
except the registered true-diff arms and cfg-278 drift.
Verdict counts: 218 consistent / 16 drift / 13 true / 31
blocked = 278 (was 217/15/13/31 = 276). Remaining true-diff
is entirely root/cli/appserver wiring or registered
deviation; library supply ready: add_mcp_server_full/url +
login-hint decision, mcp text renderer, stored_auth_visible
+ forced_login_method_violation, marketplace_edit
upsert/remove, render_codex_home_error,
config_read_layers/origins.

## Fix round 10 / eleventh-pass acceptance (2026-12-24, HEAD fc540bd5)

Binary re-probes of the 13 true-diff: unchanged, all root/cli/
appserver consumption of ready library supply (cfg-13 mcp add
drops --env, stdio login hint, --url not wired; cfg-146/147
CODEX_HOME ignored rc0 on features/mcp list vs oracle alias
WARNING + failed to resolve CODEX_HOME; cfg-181 doctor 45 vs
oracle 156 lines; cfg-26/63/259/263/266 root wiring; cfg-10/14
provider/crate-golden; cfg-15/165 registered hybrid).

Fresh scan (96 cases, `features list` stderr+rc vs oracle)
found decode validation gaps, fixed in library (cfg-279
consistent):

- tui.keymap: binding strings normalized/rejected at decode
  (KeybindingSpec deserialize) at tui.keymap.<ctx>.<action>;
  unknown-key wording completed (printable character /
  f1-f24 / named keys sentence), empty segments filtered so
  `ctrl-` is missing-key and `-` alone is invalid.
- hooks: HookEventsToml is #[serde(flatten)] under [hooks],
  not [hooks.events]; known events validated (matcher/group/
  handler type, missing command, timeout u64) with errors at
  the `hooks` path, unknown keys ignored, state map kept.
- realtime: serde renames type (not session_type) and voice
  (legacy_voice, not legacy_voice spelling).
- reasoning_effort empty wording (`reasoning_effort`, was
  `reasoning effort`) + agents.default_subagent_reasoning_effort
  and profile effort fields validated.
- network.mitm: hook required host/methods/path_prefixes/
  action, empty hook action, empty action definition,
  version != 2 unsupported, scoped version=2 rules, ports
  Vec<u16>, query/headers/body fields (validate_action_
  definitions order, errors at `permissions`).
- mcp_enterprise_managed_auth + idp deny_unknown_fields:
  unknown field in document order before missing-required.
- thread_unload_delay_secs Instant checked_add overflow
  ("thread_unload_delay_secs is too large").

Source-newer vs oracle registered cfg-280 version-drift:
realtime.voice legacy string (oracle voice enum), mitm
version/scoped/ports-u16 (oracle unknown-field version,
ports 70000 accepted), idp expected-field list includes
client_secret/token_endpoint_auth_method.

Self-check: 234 checks, 0 failures (+1 fix-round check).
Binary rebuild blocked by other tracks' mid-edit tree
(tools C stubs in separate build dir); flips expected on
rebuild since root routes through loader decode/validate.
Verdict counts: 219 consistent / 17 drift / 13 true / 31
blocked = 280 (was 218/16/13/31 = 278).

## Fix round 11 / twelfth-pass acceptance (2026-12-24, HEAD 9d95a25a)

Binary re-probes of the 13 true-diff: none flip, several narrow.
cfg-63 marketplace remove byte-same modulo the source-newer
PATH-alias warning (add still stub); cfg-146 features list now
rc1 with bare CODEX_HOME message, mcp/plugin list still ignore
rc0; cfg-259 config/read approval/sandbox/provider defaults now
null like oracle (109 keys source-newer); cfg-266 includeLayers
layers=[] in the stdin-EOF probe shape; cfg-13 mcp add drops
--env, rejects --url, stdio login hint; cfg-263 Auth lowercase
unpadded, env_vars unmasked, get missing helper/remove lines;
cfg-26 forced_login_method still not applied (dummy stored key
shown rc0 vs oracle Not logged in rc1); cfg-181 doctor 44 vs
oracle 153 lines; cfg-10/14 provider/crate-golden surfaces,
cfg-15/165 registered hybrid deviation.

Fresh scan (56 + 34 cases, `features list` stderr+rc vs oracle)
found sub-table decode gaps, fixed in library (cfg-281
consistent):

- tui.keymap: unknown contexts/actions were validated (quit=1,
  bogus context rc1 vs oracle rc0 -- TuiKeymap is a plain struct,
  unknown keys ignored); known context non-table reported
  "a map" vs struct TuiGlobalKeymap.  FKeymap now consults
  Codex_config_tui.keymap_contexts/keymap_actions and validates
  known actions only.
- MCP RawMcpServerConfig tail: oauth client_id/client_secret/
  callback_url/authorization_server_issuer/callback_port (u16),
  token_endpoint_auth_method enum, tools.<t> approval_mode +
  output_token_limit (NonZero), auth (oauth/chatgpt/ema_auth),
  startup_readiness (connection/catalog), startup_timeout_ms,
  supports_parallel_tool_calls, scopes, oauth_resource, name,
  http_headers_helper_env_vars, omit_tools_from.
- Provider ModelProviderInfo tail: auth command (required)/
  args/timeout_ms (NonZero)/refresh_interval_ms/cwd (path
  string), aws profile/region/credential_export/auth_refresh
  (command required), gateway_oauth (untagged credential_export
  arm else OAuth settings, required authorization_url/token_url/
  client_id, deny-unknown), capabilities (cyber/external bool,
  remote_compaction enum), model_catalog_url/usage_url/
  experimental_bearer_token/project_id/location/credential_file
  (path string), websocket_connect_timeout_ms,
  requires_openai_auth/supports_websockets/
  supports_standalone_web_search.  Type errors now beat
  validate_model_providers semantic errors (aws.region).
- Profiles: approval_policy (AskForApproval incl. granular
  missing-field at profiles.<p>.approval_policy, via generalized
  decode_approval_value), tui.session_picker_view, features
  (FeaturesToml via decode_features with path remap).
- sandbox_workspace_write.writable_roots elements report
  "path string" (Vec<AbsolutePathBuf>), was "a string".
- network.mitm actions aws_sigv4/body_secret_substitution shape
  (required fields, port u16, max_body_bytes) at the permissions
  flatten path, was FAny.

Source-newer vs oracle registered cfg-282 version-drift:
gateway_oauth credential_export arm + device_authorization_url/
credentials_store/openai_delivery, mcp oauth
token_endpoint_auth_method enum, provider credential_file type,
profile approval variant list (cfg-02).  Self-check 235 checks,
0 failures (+1 fix-round check).  Verdict counts: 220
consistent / 18 drift / 13 true / 31 blocked = 282 (was
219/17/13/31 = 280).  /tmp tmpfs was full mid-round (other
tracks' builds); scan homes and the independent build dir lived
under ~/workspace/occx-scan-home/ this round.

### Root consumption supply list (coordinator wiring, cfg-13/26/63/146/147/181/259/263/266)

Library supply is ready; each item flips its verdict when root/
cli/appserver calls it:

- cfg-13 mcp add: Codex_toml_edit.add_mcp_server_full
  ~codex_home ~name ~command ~args ~env (env sub-table
  alphabetical, last-value dedup, login_hint=None) and
  add_mcp_server_url ~codex_home ~name ~url
  ~bearer_token_env_var (login_hint=Some mcp_login_hint name
  unless bearer var set).  Root must parse --env/--url/
  --bearer-token-env-var, print outcome.message then
  outcome.login_hint when present, and stop printing the hint
  for stdio add.
- cfg-263 mcp list/get text: Codex_config_mcp_text_rendering.
  render_mcp_list ~stdio ~http (stdio_row/http_row records,
  Auth Display Unsupported/Unknown/Bearer <redacted>, padded
  columns, format_env_display masking KEY=*****) and
  render_mcp_get get_server (http_headers_helper <redacted>,
  remove: line).  Cli must build rows from decoded servers
  instead of its lowercase unpadded renderer.
- cfg-26 login status: Codex_config_extensions.
  stored_auth_visible policy ~forced_login_method
  ~forced_workspaces ~mode gates whether stored auth is shown
  (false -> "Not logged in", rc1); forced_login_method_
  violation ~forced_login_method ~mode and
  auth_restriction_error ~allowed_login_methods ~mode carry
  the logout/restriction wordings.
- cfg-63 marketplace add/remove: Codex_toml_edit.
  record_user_marketplace ~codex_home ~marketplace_name update
  and remove_user_marketplace ~codex_home ~marketplace_name
  (remove already byte-same at binary; add must resolve the
  local source path first -- oracle error "failed to resolve
  local marketplace source path: No such file or directory
  (os error 2)" -- then record instead of the stub line).
- cfg-146/147 CODEX_HOME: Codex_config_diagnostics.
  render_codex_home_error message renders alias WARNING +
  "Error: failed to resolve CODEX_HOME" anyhow chain; root
  codex_home resolution must use it on every arm (features
  list currently bare message rc1; mcp/plugin list ignore
  rc0).  Codex_config_home_directory.
  render_find_codex_home_error is the io_error form.
- cfg-259/266 config/read: Codex_config_origins_read_write.
  config_read_layers layers (user+system for empty home via
  loader required layers, cfg-264), config_read_origins
  ~allows ~exclude_origins ~exact_requirement, origins/
  effective_config ~allows layers.  Appserver must populate
  layers when includeLayers=true (currently []) and keep
  approval/sandbox/provider null when unset (now done).
- cfg-181 doctor: cli-owned sections (44 vs 153 lines); no
  config-library supply pending beyond loader/diagnostics
  renderers already consumed.
- cfg-10/14: provider request shape and regex_lite crate
  golden, not root config wiring.  cfg-15/165: registered
  hybrid approval deviation (CONTRACT s9), not wiring.

## Fix round 12 / thirteenth-pass acceptance (2026-12-24, HEAD ae71e179)

Binary re-probes of the 13 true-diff at the pre-round binary:
none flip (cfg-13 mcp add drops --env, rejects --url, stdio
login hint; cfg-263 Auth lowercase unpadded, env_vars
unmasked FOO, get missing helper/remove lines; cfg-26
forced_login_method=chatgpt still shows dummy API key rc0 vs
oracle Not logged in rc1; cfg-63 marketplace add stub vs
oracle resolve error; cfg-146/147 CODEX_HOME missing ignored
rc0 on features/mcp/plugin list, login status bare
Not logged in; cfg-181 doctor short; cfg-259/266
config/read; cfg-10/14 provider/crate-golden; cfg-15/165
registered hybrid deviation).

Fresh scan (38 mcp/login binary cases + 17 login/mcp
config-key decode cases vs oracle; SAME on env-pair clap
errors, add no-command/both-transports, mcp login/logout/get
missing, login status none, logout none, forced_* decode)
found the mcp/login consumption supply incomplete; completed
in library (cfg-283 consistent):

- codex_toml_edit: validate_mcp_server_name (gated into
  add_mcp_server_entry/remove_mcp_server, which root already
  calls; 'bad name!' rc1 oracle wording, 'a:b@c/d.e-f_g'
  valid), parse_env_pair (key trimmed, value verbatim),
  add_mcp_server_url_oauth (oauth client_id/secret/resource/
  callback_url write-back byte-shaped vs oracle, callback
  line, secret empty/requires-id gates),
  mcp_add_discovery_needed + mcp_add_login_action (hint only
  on Unknown discovery; Unsupported plain --url prints no
  hint, unparseable URL Unknown prints it; disabled store
  suppresses), env+url command-required wording, mcp
  write/load error contexts. set_table_section now renders
  scalar leaves before sub-tables (oauth_resource was
  landing inside [mcp_servers.r1.oauth]).
- codex_config_mcp_text_rendering: mcp_login_gate /
  mcp_logout_gate decision order + lines (storage-disabled
  first on login, existence first on logout with
  found-in-configuration wording, EMA, stdio transport
  errors, disabled-store skip), default_auth_status
  (disabled/stdio unsupported, bearer bearer_token, plain
  http unknown).
- codex_config_extensions: login_status_outcome per mode
  (lines + exit), safe_format_key, api-key notice,
  render_login_status/config/override/logout error
  prefixes, logout_outcome_line, stored_workspace_allowed.
- codex_config_diagnostics: render_codex_home_error_for
  per arm (resolve-chain vs login Error loading
  configuration, both after the alias WARNING).
- codex_config_origins_read_write:
  config_read_allow_login_shell_default (true),
  redact_otel_exporter_headers / redact_config_otel
  ([redacted] header values, effective + layers).

Source-newer mcp_oauth_credentials_store="disabled"
registered cfg-284 version-drift (oracle expects
auto/file/keyring only). Self-check 236 checks, 0 failures
(+1 composite). Main rebuild blocked by another track's
mid-edit appserver type error (codex_transport.ml); the
name-validation flip is expected on rebuild since root
calls add_mcp_server/remove_mcp_server. Verdict counts:
221 consistent / 19 drift / 13 true / 31 blocked = 284
(was 220/18/13/31 = 282).

### Root consumption supply list, round 12 additions

- cfg-13 mcp add: parse --env via
  Codex_toml_edit.parse_env_pair, --url/--bearer-token-env-var/
  --oauth-client-id/--oauth-client-secret/--oauth-resource
  via add_mcp_server_url_oauth (callback_url from rmcp
  resolve arm, support from discovery, store_disabled from
  config); print oauth_message, oauth_callback_line, then
  act on oauth_login_action (Start_oauth_login /
  Print_login_hint with oauth_login_hint / nothing). Stdio
  via add_mcp_server_full (login_hint always None). --env
  with --url answers mcp_add_env_with_url_error.
- cfg-263 mcp list/get/login/logout: render_mcp_list/get
  with default_auth_status when discovery has not run;
  mcp_login_gate/mcp_logout_gate before provider flow.
- cfg-26 login status/logout: filter stored auth through
  stored_auth_visible + stored_workspace_allowed, render
  via login_status_outcome / logout_outcome_line and the
  render_login_* prefixes; CODEX_HOME failures via
  render_codex_home_error_for Codex_home_login_config.
- cfg-146/147 CODEX_HOME: resolve on every arm (features/
  mcp/plugin list currently ignore rc0) and render
  Codex_home_resolve_chain.
- cfg-259/266 config/read: config_read_layers when
  includeLayers, config_read_origins, plus
  config_read_allow_login_shell_default on the effective
  config and redact_config_otel on effective + each layer.
- cfg-63 marketplace add: resolve local source path first
  (oracle error wording in round-11 list), then
  record_user_marketplace. cfg-181 doctor: cli-owned.

## Fix round 13 / fourteenth-pass acceptance (2026-12-24, HEAD 78b76b1c)

Root fix12 wired mcp add --env/--url/oauth, narrowing cfg-13
(support hardcoded Login_unknown, store_disabled hardcoded
false, callback_url None).  The other 12 true-diff remain
root/cli/appserver consumption or registered deviation:
mcp list/get/login/logout (cfg-263), login status (cfg-26),
CODEX_HOME arms (cfg-146/147), config/read (cfg-259/266),
marketplace add (cfg-63), doctor (cfg-181), provider/
crate-golden (cfg-10/14), hybrid approval (cfg-15/165).

Fresh scans vs oracle (mcp list/get text+JSON with helper/
bearer/disabled/timeouts, mcp login/logout gates, login
status forced-method/workspace arms with dummy auth, CODEX_HOME
missing/file/relative per command arm, 25-case mcp/login
config-key decode via features list) found, fixed in library
(cfg-285 consistent):

- mcp list/get --json diverged beyond simple cases:
  transport http_headers_helper missing (oracle null /
  "<redacted>"), auth_status hardcoded "unsupported" (oracle
  bearer_token/unknown), integral timeouts printed 5 (oracle
  serde_json 5.0).  Decoded-server adapters supplied:
  Codex_config_mcp_text_rendering.mcp_list_text_of_servers /
  mcp_get_text_of_servers / mcp_list_json_of_servers /
  mcp_get_json_of_servers (sorted, default_auth_status,
  helper/auth/default-approval read from raw, ryu f64
  spelling), mcp_login_gate_of_servers /
  mcp_logout_gate_of_servers, mcp_store_disabled_of_config.
  disabled_reason in config is ignored upstream (null /
  "(disabled)"), adapters match.
- CODEX_HOME arms: features enable/disable print bare
  "Error: <message>", exec prints "Error finding codex
  home: <message>", both after the alias WARNING; doctor is
  its own notes surface and login --with-api-key reads stdin
  first.  Codex_config_diagnostics gains
  Codex_home_bare_error / Codex_home_exec_error and
  codex_home_error_arm_of_command classifier.
- forced_chatgpt_workspace_id="a,b" was accepted in decode;
  now rejected with the upstream guidance wording (list
  element containing a comma still accepted, datetime still
  accepted).  Login-status one-call decision:
  Codex_config_extensions.login_status_decision_of_config
  (forced method + forced workspace over decoded config;
  oracle workspace-mismatch and forced-api ChatGPT arms are
  Not logged in rc1).
- config/read one-call assembly:
  Codex_config_origins_read_write.config_read_parts
  (effective + allow_login_shell default + otel redaction,
  shaped origins, layers option redacted per layer).

Self-check 237 checks, 0 failures (+1 composite).  Verdict
counts: 222 consistent / 19 drift / 13 true / 31 blocked =
285 (was 221/19/13/31 = 284).  /tmp tmpfs full again; builds
used TMPDIR + build dir under ~/workspace/occx-scan-home/.

### Root consumption supply list, round 13 (pending flips)

- cfg-263: root mcp_list_output/mcp_get_output replace own
  renderer with mcp_list_text_of_servers /
  mcp_list_json_of_servers / mcp_get_text_of_servers /
  mcp_get_json_of_servers over config.mcp_servers; mcp_login
  call mcp_login_gate_of_servers ~store_disabled:
  (mcp_store_disabled_of_config config) before provider flow;
  mcp_logout call mcp_logout_gate_of_servers and render
  skip/removed/none-stored lines instead of the unconditional
  removed line.
- cfg-13: pass real discovery support, store_disabled from
  config, and callback_url into add_mcp_server_url_oauth
  instead of Login_unknown/false/None.
- cfg-26: login status render via
  login_status_decision_of_config config ~mode ~api_key
  ~account_id.
- cfg-146/147: resolve CODEX_HOME on every arm and render
  render_codex_home_error_for (codex_home_error_arm_of_command
  argv) message.
- cfg-259/266: appserver config/read answer from
  config_read_parts ~include_layers (layers null vs list).
- cfg-63 marketplace add, cfg-181 doctor: unchanged from
  round-11 list.
- ococ overlap (round 13, registered only): mcp JSON adapter
  reuses the in-library serde_json pretty printer + ryu f64
  spelling (copy-style from ococ lib/json.ml shape, as already
  registered); no replacement this round.

## Fix round 14 / fifteenth-pass acceptance (2026-12-24, HEAD 4011ee14)

Root fix13 wired the round-13 mcp list/get adapters, so the
remaining 13 true-diff narrow to: mcp login/logout gates
(cfg-263), login status forced arms (cfg-26), CODEX_HOME arms
(cfg-146/147), config/read (cfg-259/266), marketplace add
(cfg-63), doctor (cfg-181), mcp add discovery/store/callback
(cfg-13), provider/crate-golden (cfg-10/14), hybrid approval
(cfg-15/165).  Frozen fix list this round (lion scan
technique: pin failing case first, one root at a time,
consumers listed before shared-layer edits); new findings
past the freeze are registered for pass 15, not expanded.

Fresh oracle scans (mcp list/get text+JSON with env_vars
object form, EMA/chatgpt auth, helper, unreachable vs
discoverable http; login status forced/workspace/store arms
with dummy auth; CODEX_HOME missing/file/relative/empty per
command arm; marketplace local add success/missing/no-
manifest; doctor --json config/mcp sections; app-server
config/read includeLayers) found, fixed in library
(cfg-286 consistent):

- startup_timeout_ms was decoded but dropped: oracle
  2500 -> startup_timeout_sec 2.5.  Decode now folds ms when
  sec is absent (sec wins, TryFrom order).  Consumers: every
  loader decode; flip on rebuild.
- env_vars {name, source="remote"} entries lost their object
  form in list/get --json (decoded names only).  Transport
  JSON now reads the untagged form from raw.  Consumers:
  root mcp_list_output/mcp_get_output (already wired).
- auth="ema_auth" with no mcp_enterprise_managed_auth listed
  enabled=true; oracle lists disabled / enabled=false / get
  "(disabled)" (catalog EMA denial).  effective_enabled +
  ema_idp_present_of_config + *_of_config adapters; plain
  *_of_servers adapters assume no IdP so existing root calls
  flip the no-IdP arm, root switches to *_of_config for the
  IdP-present arm.
- Auth status: plain http is discovery-decided (example.com
  Unsupported, unreachable Unknown, helper Unknown, bearer/
  Authorization Bearer <redacted>, EMA no-registration
  Unsupported, EMA no-scope Not logged in).
  mcp_auth_status_decision + mcp_auth_status_of_discovery
  supply the pure decision; provider/root runs discovery
  and stored-credential reads.
- mcp logout on an EMA server without sign-in is rc1
  "Sign in to your Codex account before removing enterprise
  authorization", not the removed/none lines.
  mcp_logout_decision_of_config / mcp_login_gate_of_config
  one-call gates over the decoded config.
- Doctor assembly supply (new
  codex_config_doctor_assembly.ml): config_check_parts
  (detail order, feature-flag enabled/overrides/legacy rows
  from registry state -- oracle apps=false+connectors=true
  keeps apps enabled, overrides memories=true only,
  legacy connectors -> apps), config_load_failure_parts
  (typed metadata only), mcp_check_parts (invalid/missing-
  env/reachability buckets, required failure, env_vars
  remote-source invalid on local, summaries/remediation),
  startup_warning_count_details.  Effects are callbacks
  (env_present/cwd_exists/command_resolves/http_probe).
- Marketplace local add supply in codex_toml_edit:
  resolve_local_marketplace_source (canonicalize, oracle
  missing-path wording, manifest search over the four
  supported relative paths, manifest name) and
  add_local_marketplace (resolve + record + oracle added
  lines).
- CODEX_HOME live resolution in
  codex_config_home_directory: live_home_facts +
  resolve_codex_home_for_command argv (Ok home / Error full
  stderr per arm; empty CODEX_HOME = unset).

Source-newer vs oracle registered cfg-287 version-drift
(oracle predates source, not copied-old): transport JSON
http_headers_helper_env_vars field + get-text helper env
line, doctor mcp remediation hint joining, config/read
otel exporter header redaction (oracle shows the header
value; source masks "[redacted]").

Self-check 238 checks, 0 failures (+1 composite).
Verdict counts: 223 consistent / 20 drift / 13 true /
31 blocked = 287 (was 222/19/13/31 = 285).  True-diff
unchanged at 13: every remaining arm is root/cli/appserver
consumption or registered deviation; decode/adapter arms
above flip on rebuild through already-wired root calls.

### Root consumption supply list, round 14 (pending flips)

- cfg-263: mcp_login effect -> mcp_login_gate_of_config
  config ~name, then provider OAuth flow; mcp_logout ->
  mcp_logout_decision_of_config config ~name ~signed_in
  ~stored (stored from credential deletion result).
  mcp list/get switch to mcp_list_text_of_config /
  mcp_list_json_of_config / mcp_get_text_of_config /
  mcp_get_json_of_config for the EMA-IdP arm; auth column
  from mcp_auth_status_decision + discovery outcome.
- cfg-26: login status via login_status_decision_of_config
  (round 13, unchanged).
- cfg-146/147: codex_home resolution ->
  Codex_config_home_directory.resolve_codex_home_for_command
  argv on every arm; print Error text, exit 1.
- cfg-259/266: appserver config/read from config_read_parts
  (round 13, unchanged).
- cfg-63: marketplace add local arm ->
  Codex_toml_edit.add_local_marketplace ~codex_home ~cwd
  ~source; print lines / Error wording.  Git arm stays cli.
- cfg-181: doctor config/mcp checks ->
  Codex_config_doctor_assembly.config_check_parts /
  mcp_check_parts / config_load_failure_parts feeding cli
  assembly inputs (feature rows via
  feature_flag_rows_of_config).
- cfg-13: pass real discovery support, store_disabled from
  config, callback_url into add_mcp_server_url_oauth
  (unchanged).
- ococ overlap (round 14, registered only): doctor feature
  rows reuse the in-library registry state (copy-style, as
  registered); no replacement this round.

## Fix round 15 / sixteenth-pass acceptance (2026-12-24, HEAD a920e208)

Frozen list = pass-15 true-diff 13 (cfg-13/263 mcp add/list/
get/login/logout, cfg-26 login status, cfg-146/147 CODEX_HOME,
cfg-259/266 config/read, cfg-63 marketplace, cfg-181 doctor,
cfg-10 provider, cfg-14 regex_lite, cfg-15/165 hybrid
approval).  Root fix14 wired mcp login/logout gates and doctor
supply: doctor --json now matches oracle modulo paths/time/
duration in the probed arm; config/read layers populated but
system layer still missing at binary (oracle user+system,
occx user only; loader.load includes system, appserver must
pass its layers into config_read_parts).

Pinned failing cases first (self-check 239, then 240), one
root cluster at a time, fixed in library (cfg-288/290
consistent, cfg-289 drift):

- cfg-13 callback: oracle `mcp add --url --oauth-client-id`
  persists callback_url = global mcp_oauth_callback_url (or
  http://127.0.0.1/callback) + "/" + base64url(sha256(
  normalized server URL minus fragment)[..9]) and prints
  "OAuth callback URL: ..."; occx passed callback_url None.
  Codex_toml_edit.resolve_mcp_oauth_callback_url
  ~server_url ~global_callback_url and
  mcp_add_callback_url_of_config config ~server_url
  ~oauth_client_id (None without client id) supply it;
  normalization oracle-probed (host lowercase, default port
  dropped, empty path "/", fragment stripped, query/fragment
  of redirect preserved, trailing slash, already-suffixed
  unchanged, invalid server/redirect wording + cause).
  Source-newer IssuerBound arm registered in cfg-288 note.
- cfg-63 marketplace: add_local_marketplace now returns
  marketplace_add_outcome {marketplace_name; installed_root;
  source_display; already_added}; same-source re-add answers
  already-added lines without rewrite, same name different
  source errors "marketplace '<name>' is already added from
  a different source; remove it before adding this source".
  marketplace_add_text/json, marketplace_remove_json,
  marketplace_list_json, marketplace_remove_missing_error,
  marketplace_upgrade_not_git_error supplied (oracle --json
  shapes probed).
- cfg-263 gates: login/logout/enterprise gate errors carried
  "Error: " and the binary printed "Error: Error: ...".
  Gate errors are now bare messages (root dispatcher adds
  the prefix; mcp add errors in codex_toml_edit keep their
  prefix because that dispatch prints raw -- both probed).
- Pass-16 fresh scan (10-case config-key decode + otel arms,
  new coverage): present-field type/variant errors were
  masked by missing-required in FTableDeny/FTableReq/
  FArrayTableReq (otel protocol=bogus answered missing
  endpoint).  Decode now follows serde derive order:
  document-order entry errors, then missing-required
  (cfg-290).  Oracle does not validate otel tls at bootstrap
  (ca_certificate float/bool accepted) -- source-strict
  registered cfg-289 drift, not copied-old.  Store-disabled
  variant list and features stage rows remain cfg-284/
  registry drift.

Self-check 240 checks, 0 failures (238 + 2 composite).
Verdict counts: 225 consistent / 21 drift / 13 true /
31 blocked = 290 (was 223/20/13/31 = 287).  True-diff
unchanged at 13: every remaining arm is root/cli/appserver
consumption or registered deviation; decode precedence and
gate-prefix flips land on rebuild through wired root calls.
No regressions: full config selftest green; the one pin
changed is the otel tls precedence arm (cfg-289).

### Root consumption supply list, round 15 (pending flips)

- cfg-13: mcp add --url arm: callback_url from
  Codex_toml_edit.mcp_add_callback_url_of_config config
  ~server_url:url ~oauth_client_id (Error is bare, print
  with Error: prefix, rc1, no write); store_disabled from
  Codex_config_mcp_text_rendering.mcp_store_disabled_of_config
  config; support from real discovery (example.com
  Unsupported = no hint).  Pass all three into
  add_mcp_server_url_oauth instead of None/false/Login_unknown.
- cfg-63: marketplace add local arm ->
  add_local_marketplace outcome, print marketplace_add_text
  or marketplace_add_json (--json); remove missing ->
  marketplace_remove_missing_error, remove --json ->
  marketplace_remove_json ~installed_root; list --json ->
  marketplace_list_json; upgrade non-git ->
  marketplace_upgrade_not_git_error.
- cfg-263: gate errors now bare -- no root change needed,
  rebuild flips double-prefix.  Auth column still needs
  discovery outcome via mcp_auth_status_decision; logout
  credential deletion failure arm (oracle keyring rc1) is
  provider/root.
- cfg-26: login_status_decision_of_config (round 13) plus
  auth.json parse errors must keep serde location ("invalid
  ID token format at line 1 column 25", occx drops location)
  -- auth/provider surface, registered.
- cfg-146/147: resolve_codex_home_for_command on every arm
  (round 14); binary still ignores missing CODEX_HOME on
  features/mcp/plugin/marketplace/login arms (rc0/bare).
- cfg-259/266: config_read_parts over Loader.load layers
  (includes system layer; binary currently user-only).
- cfg-181: doctor --json probed consistent modulo
  paths/time; CODEX_HOME-missing doctor notes arm remains
  cli-owned.
- ococ overlap (round 15, registered only): callback id
  reuses in-library sha256 (tls_crypto) + new base64url
  encoder (auth_claims has decoder only); no replacement.

## Fix round 16 / seventeenth-pass acceptance (2026-12-24, HEAD 4512af83)

Frozen list = pass-16 true-diff 13 (cfg-13/263 mcp, cfg-26 login
status, cfg-146/147 CODEX_HOME, cfg-259/266 config/read, cfg-63
marketplace, cfg-181 doctor, cfg-10 provider, cfg-14 regex_lite,
cfg-15/165 hybrid approval).  Root fix15 wired mcp add
callback_url + store_disabled and doctor supply: binary re-probe
shows callback_url persisted byte-identical with the OAuth
callback URL line, and mcp login/logout unknown-server errors
single-prefixed (gate bare-error flip landed).  Remaining on
those arms: login hint still printed for example.com (discovery
Unsupported must suppress it, cfg-13), mcp list Auth column
Unknown without trailing newline vs oracle Unsupported
(cfg-263), CODEX_HOME-missing mcp list still rc0 bare (cfg-146/
147; features arm now rc1 but bare message, oracle anyhow chain).

Pinned failing case first (self-check 241, red then green), one
root cluster at a time, fixed in library (cfg-291 consistent,
cfg-292 drift):

- Fresh scan: 51-case bootstrap decode sweep (approval/sandbox/
  model/verbosity/history/projects/shell-env/features/tui/keymap/
  hooks/agents/memories/skills/mcp-servers/providers/otel/
  analytics/feedback/windows/notice/tool_suggest/profiles/
  personality/web_search/file_opener/login/store/reviewer/
  sandbox-write/permissions/apps arms) oracle vs library decode.
  40+ arms already byte-exact in library; binary mcp list does
  not run bootstrap validation at all (invalid config rc0 vs
  oracle rc1 "failed to load bootstrap configuration") -- root
  consumption, counted under cfg-263, supply below.
- cfg-291 approval: unknown-variant list omitted the on-failure
  alias (string + table forms; earlier cfg-02/cfg-282 drift note
  was wrong -- source serde lists aliases, oracle agrees).
  Table form now also: variant name in message, exactly-1-element
  arms (0 / more than 1), unit-variant table values accepted
  (non-table "expected table, found <kind>"), granular scalar
  "expected struct GranularApprovalConfig".
- cfg-291 agents: max_threads alias type errors reported
  agents.max_threads; oracle reports the canonical
  agents.max_concurrent_threads_per_session.  Alias path mapped.
- cfg-291 apps: _default errors stopped at [apps]; oracle
  reports apps._default.<field> (named AppsDefaultConfig field,
  own field set: enabled/approvals_reviewer/destructive_enabled/
  open_world_enabled/default_tools_approval_mode; unknown keys
  ignored) while named apps stay flatten-buffered at [apps].
  New FApps check; _default scalar = struct AppsDefaultConfig.
- cfg-292 drift (source-newer, not copied-old): oracle ignores
  marketplaces.x auto_update type and skills catalog_layout
  variant at bootstrap; source validates both, library follows
  source.

Self-check 241 checks, 0 failures (240 + 1 composite).
Verdict counts: 226 consistent / 22 drift / 13 true /
31 blocked = 292 (was 225/21/13/31 = 290).  True-diff held at
13: callback + gate-prefix flips landed at the binary but their
entries keep residual root arms (hint/Auth/bootstrap/CODEX_HOME),
so no entry flips this pass.  No regressions: full config
selftest green; re-probed consistent decode arms (51-case sweep)
unchanged apart from the three fixed clusters.

### Root consumption supply list, round 16 (pending flips)

- cfg-263 bootstrap: mcp list/get/add/login/logout (and plugin/
  marketplace/features arms) must run loader bootstrap validation
  before dispatch and print the rendered chain
  (Codex_config_loader.load / diagnostics bootstrap_rendered,
  "Error: failed to load bootstrap configuration" + Caused by:
  <message> in `<path>`), exit 1.  Library decode already
  byte-exact on the 51-case sweep; binary currently rc0.
- cfg-13: login hint only when discovery support is not
  Unsupported (example.com = no hint); callback/store arms done.
- cfg-263: mcp list/get Auth column from discovery outcome
  (Unsupported for plain http example.com) via
  mcp_auth_status_decision / mcp_list_text_of_config, with
  trailing newline.
- cfg-146/147: resolve_codex_home_for_command on mcp/plugin/
  marketplace/login arms (missing CODEX_HOME rc1 anyhow chain);
  features arm prints the chain, not the bare message.
- cfg-63: marketplace outcome/json supply from round 15 still
  pending root consumption (invalid-manifest arm already matches).
- cfg-259/266: config_read_parts over Loader.load layers
  including the system layer (round 15, unchanged).
- cfg-26: login_status_decision_of_config + auth.json serde
  location (round 15, unchanged).
- ococ overlap (round 16, registered only): no new overlap;
  decode fixes reuse in-library field-check machinery.

## Upstream unit-test semantic scan (2026-12-24, user redirect)

Semantic 1:1 against upstream unit assertions (input ->
output/state/error), not test-shape copying.  Selected subset by
main path + true-diff clusters: config_toml_tests (14),
merge_tests (25), strict_config_tests (14), types_tests (11),
shell_environment_policy_tests (4), permissions_toml_tests (8),
fingerprint_tests (1), mcp_types_tests (34), marketplace_edit
tests (7), loader layer_precedence (14) + layer_selection (9) +
diagnostics (6) = 147 cases, registered per-case in
`codex_config_upstream_unit_test.ml` (second dune test in this
directory).  Verdicts: 132 consistent / 1 drift
(max_conversation_width >= 20, source-newer, cfg-268) / 0 true /
14 blocked; 133 checks executed, 0 failures.  Full config
selftest still 241/241 (no regressions).

Initial run: 17 failures, fixed by root cluster in-library
(cfg-293): strict unknown-field paths (tui notification flatten
fields accepted, features.tool_registry subfields checked,
warning fields sorted); mouse_scroll_speed finite-positive and
status_line_provider shape decode validation; Unicode lowercase
for shell-environment filter keys (merge, decode, loader --
Cyrillic duplicates now rejected/merged); mcp env_vars source
validation and per-tool output_token_limit positivity; mitm
deny_unknown_fields (hook/action/aws_sigv4/inject-header);
marketplace inline-table upsert/remove (auto_update only kept
for the same source, inline entry removal); loader reads an
explicit packaged-defaults file (missing explicit file errors
`packaged defaults config file <path> not found`), legacy
managed_config.toml also loads as the precedence-40 config
layer, strict mode typed-decodes each layer (type errors before
ignored fields; packaged status_line_provider validated though
stripped from effective), relative AbsolutePathBuf fields
resolve against the layer directory, explicit user/project
`features.multi_agent` emits the deprecation warning; memories
clamp/defaults and plugins allows_plugin supplied in
codex_config_extensions.

### Blocked / root supply list (cfg-294, 14 cases)

- generic_validation_does_not_apply_config_toml_tui_fields,
  wrapped_config_toml_still_rejects_unknown_feature_key:
  type-level generic/Box forms, no distinct occx surface.
- sandbox_policy_must_precede_workspace_announcements,
  managed_network_unknown_fields_are_reported_for_each_spelling:
  requirements unknown-field warning assembly missing
  (ignored_config_warning covers config layers only).
- includes_thread_config_layers_in_stack: thread layer supply
  exists (codex_config_thread_scoped_config) but loader options
  do not consume a thread config loader; root/loader wiring.
- local_layer_projection_preserves_override_blockers_and_cloud_position,
  local_layers_keep_raw_paths_order_and_legacy_requirements:
  LocalConfigLayers projection / cloud insertion index surface
  not in the loader.
- memory_preference_preserves_siblings_and_checks_policy_on_reload:
  use_memories loader override + reload policy check missing.
- ignore_rules_marks_config_stack_for_exec_policy_rule_skip:
  loader option missing (flag exists in layer_stack_state).
- project_diagnostic_uses_the_current_file_and_ignores_its_provider:
  first_layer_config_error_from_entries re-read surface missing.
- windows_* layer selection (4): platform-blocked on Linux.

- ococ overlap (registered only): Unicode lowercase tables in
  ococ lib/unicode_norm.ml are not linked into this library;
  codex_config_unicode.lowercase_string covers the scripts
  config keys carry.  No replacement made.

## Completeness transcription round (2026-12-24, user redirect)

Copy complete first, correctness/acceptance postponed.  Registry
surface: upstream config crate (52baeae) 75 production files /
23,712 lines and 534 unit-test fns (486 in *_tests.rs + 48 inline;
test_case expansions counted per fn).  Previously registered 147;
remaining 387 now all registered with executable assertion-semantics
pins (input -> output/state/error, no test-shape copying):
codex_config_requirements_unit_surface_test (160: config_requirements
49, requirements_merge 21, mcp_requirements 10, exec_policy 7,
requirements_layers policy 23 + stack 41, loader/requirements 9),
codex_config_loader_unit_surface_test (92: state 13, project_trust
19+2, project_layers 4, managed_project_discovery 10,
projectless 6, worktree_hooks 5, macos 5, managed_preferences 5,
cloud_layers 9, cloud_bundle 7, cloud_config_layers 7),
codex_config_misc_unit_surface_test (135: application 9, storage 4,
in_app_browser 4, browser/computer 8, bedrock 2, guardian 4,
hooks 11, skills 10, tui 16, keymap 7+6, constraint 8, host_name 4,
config_toml inline 8, mcp_ema 8, header_helper 1,
model_provider_requirements 2, path_context 8, permission_config 3,
plugin_edit 5, thread_config 2+4, test_support 1).
Total registered 147 + 387 = 534/534; remaining unregistered 0.

New production transcription: codex_config_requirements_typed_surface
(typed ConfigRequirementsToml validation incl. aliases, semantic
is_empty, merge_unset_fields/into_toml with sources, apps descending
merge, constrained defaults, otel exact projection, MCP identity/
matcher, exec-policy decode, application/storage/browser/computer
validation) and codex_config_loader_state_surface (skills rule
resolution, hooks file/handler validation, tui defaults, guardian
resolution, state origins/user layer/session MCP, project trust
lookup + sanitization, cloud layer order/bundle memoization, path
context, permission config, plugin edit, fqdn, config_toml inline
validations, EMA authority/credential naming, provider merge,
legacy backfill).  Also: decode_requirements accepts serde aliases
(features/network_proxy/experimental_network); keymap rejects
formatting characters and decode errors name context.action.

Shallow pins (registered + transcribed surface, assertion depth
postponed): gateway enrollment arms, cloud daemon-update/helper
install bans, provider-auth missing-command composition, worktree
hook inheritance, managed-discovery broker gates, thread-config
remote proto roundtrip, plugin symlink following.  Correctness
acceptance (full dune build + all selftests) pending: exec-side
filesystem writes returned EPERM mid-round (dune temp output /
build log), so final build could not run in this session; library
built green before the block and all five new files typecheck
(ocamlc -i) against the built cma, pins executed via toplevel
against that cma (misc 132/135 before the keymap transcription
above, requirements 154/160 before alias/input-shape fixes).

## Completeness re-verification + shallow-pin deepening (2026-12-24)

Registry re-counted name-by-name against upstream config crate
(52baeae): 75 production files / 23,712 lines (excluding the two
test_support files) confirmed; unit-test fns are 533, not 534
(488 in *_tests.rs incl. test_case::test_case fns + 45 inline;
the round above miscounted both halves).  All 533 upstream
names are registered exactly once across
codex_config_upstream_unit_test (146) +
codex_config_requirements_unit_surface_test (160) +
codex_config_loader_unit_surface_test (92) +
codex_config_misc_unit_surface_test (135); remaining
unregistered 0 confirmed.

Shallow pins deepened to upstream assertion semantics (all
`|| true` tautologies removed): gateway enrollment arms
(MDM replaces system as a unit, server providers without
trusting a lower local file, stale-provider fallback,
effective-server-list allowlist, provider auth kept out of
config_server OAuth incl. delivery, remote cannot
enroll/reroute, loopback HTTP, invalid enrollment matrix);
cloud daemon-update and OTel helper-install bans;
provider-auth missing command rejected after composition
(production: decode_requirements now rejects auth without
command); worktree hook inheritance (production:
codex_config_shallow_pin_semantics transcribes git-utils
trust.rs checkout validation incl. forged-pointer rejection
and loader root-checkout hooks merge; loader records
hooks_config_folder_override, empty disabled layers for
missing/malformed-untrusted project config, project layers
bounded to project_root..cwd); managed-discovery broker
gates (broker state from trusted network_proxy + managed
network requirements strips project shell_snapshot;
self-contained strip-only policy gate; project cannot define
permissions.credentials); thread-config remote proto
roundtrip through the wire codec (capabilities matrix,
defaults); plugin symlink following (edits write through a
symlinked config.toml atomically, symlink preserved).

Also fixed from the completeness round's failing pins:
network mirror same-policy check wired into layer validation
(describes_same_policy), windows project-trust lookup order
(normalized exact key, then sorted aliases), keybinding
validation errors preserved with context.action, windows
drive deny-read patterns.  Build + config selftests green
(dune -j 2): requirements 160/160, loader 92/92, misc
135/135, upstream 133 checks, codex_config_test 241 checks.

## Registry recheck + cloud/provider deepening (2026-12-24)

Independent name-by-name recount against upstream 52baeae found
the registry scope incomplete: config crate unit-test fns are 534
(not 533; upstream_unit registry is 147, not 146) and all 534 are
registered exactly once, but cloud-config (59) and
model-provider-info (47) test fns -- inside the COVERAGE crate
scope -- were entirely unregistered.  Now registered with
executable assertion-semantics pins: codex_config_cloud_unit_
surface_test (59: cache 7, validation 4, discovery 6,
config_server 6, service 36) and codex_config_model_provider_
unit_surface_test (47: gateway_oauth 8, model_provider_info 39).
Total 640/640, remaining unregistered 0.  Async transport / OAuth
session manager / loader-task ownership stay with their tracks;
their decision semantics are pinned through the injected-callback
service surface (counts, cache files, binding status, intervals).

Production deepening from the new pins (all were shallow/wrong):
plan aliases hc/education in plan_requires_managed_config;
provider auth defaults 5000/300000 (was 30000/3000000);
is_allowed_chatgpt_host verbatim (staging hosts in, api.openai.com
out); serde-skip include_internal_metadata accepted+ignored;
gateway credential_export rejects OAuth settings; staged cache
discard removes the temp file; binding status verbatim
(Active+match Current, Active+mismatch Stale, else Suspended);
recovered auth propagates to cache identity; validate_bundle
resolves relative auth.cwd against the service codex_home
(fragments combine before provider validation);
validate_model_providers upstream-complete (reserved ids, bedrock
override fields, aws placement, non-empty name, gcp credential
file); decode_requirements rejects unknown allowed_approval_
policies variants; to_api_provider/build_header_map/
provider_to_toml_value/auth_refresh_interval transcribed
(residency header replacement, auth-mode default base_url,
header insert/replace/skip-invalid, serde-skip fields unemitted).

Build + tests green (dune -j 2, separate build dir): config_test
241, upstream 133 checks (147 cases), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider 47/47.

## Completeness deepening round 2 (2026-12-24): blocked 14 -> 0

Registry recheck name-by-name against upstream 52baeae: config
crate has 537 unit-test fn occurrences / 533 unique names (4
names occur twice); all 533 unique names are now registered
exactly once with executable assertion-semantics pins across
upstream_unit (147) + requirements (160) + loader (92) + misc
(135) = 534 checks (the extra check is the
set_user_plugin_enabled_follows_config_symlink production pin).
With cloud-config 59 + model-provider-info 47 the total is
640/640, remaining unregistered 0, blocked 0 (was 14).

The fourteen formerly blocked cases deepened to production
semantics in new codex_config_loader_blocked_surfaces (1020
lines): strict generic/Boxed ignored-field targets (TUI
round-trip only for exact ConfigToml, feature keys always);
ignored_config_warning assembly over merged effective config
with per-layer attribution plus original requirements layers
(array-element paths, network_proxy / experimental_network /
permissions.network spellings, header_injections elements,
cloud auth strip) -- loader warnings now use this assembly
instead of per-layer unknown fields; thread-config layers
inserted by precedence above CLI session flags;
with_memory_preference (positional MemoriesToml siblings
preserved, masked-override and managed --no-read-memories
errors verbatim); ignore_user_and_project_exec_policy_rules
stack marker; LocalConfigLayers projection (selector trie,
non-table blocker ancestors, cloud index recompute) and
load_local_config_layers raw-path loading (system/user/trusted
project/legacy managed + system/legacy requirements, cloud
index 1/1, denylist strip, untrusted project excluded);
Windows ProgramData OpenAI\Codex dir + config.toml suffix,
default CODEX_HOME/managed_config.toml ignored with the
deprecation warning (explicit override still loads),
has_local_managed_configuration ignoring the legacy file on
Windows; first_layer_config_error_from_entries re-reading the
current file through layer effective values (project
status_line_provider ignored).  checks_merged_config pin also
deepened from hand-assembled fields to the real assembly with
a disabled layer.

Build + tests green (dune -j 2, separate build dir + TMPDIR
redirect, /tmp full from concurrent tracks): config_test 241,
upstream 147 cases (146 consistent / 1 drift / 0 blocked),
requirements 160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47.  Remaining: 0 unregistered, 0 blocked;
root consumption of thread/memory/ignore-rules/windows
options and LocalConfigLayers RPC wiring stay with cli/root.

## Completeness deepening round 3 (2026-12-24): shallow pins -> semantics

Registry recheck name-by-name against upstream 52baeae, counting
test_case fns explicitly: config 534 fns (530 plain #[test]/
#[tokio::test] + 4 test_case-only fns carrying 36 cases across 6
fns), cloud-config 59, model-provider-info 47, config-schema 0
(no tests, no tests/ dir, no doctests in scope).  Total 640/640
registered exactly once (upstream 147 + requirements 160 +
loader 92 + misc 135 + cloud 59 + model-provider 47), remaining
unregistered 0, blocked 0.  Leak check beyond the cloud/provider
miss of the previous round: config-schema, examples/generate-proto,
defaults.toml, thread_config proto and the inline-test-free
cloud/provider modules carry no unregistered test fns.

43 shallow pins deepened to upstream assertion semantics:
loader 15 (managed-preferences config/requirements precedence,
path resolution against codex_home, MDM-over-cloud ConstraintError
source, projectless classification matrix, incomplete/broken/
completed .git boundaries, MDM marker override incl. empty list,
remapped credential bindings, relative-path CLI override trust,
enterprise speed requirements, cloud-over-system requirements);
misc 14 (keymap context/action binding decode incl. disable via
[], super-alias/chord normalization, deny-read glob-fact rejection
and UNC/stream roots, EMA source matrix, plugin clear, FQDN
trim); requirements 10 (apps/browser/computer/guardian/new-thread
leaf values + invalid-variant rejection, hostname resolver
laziness); upstream 4 (tools.web_search bool -> None, MITM
signing/substitution resolution).

Production fixes from the deepened pins: new
codex_config_managed_discovery_semantics (203 lines; MDM config
layer application with raw-TOML preservation, MDM requirements
composition, marker/checkout-root discovery, is_projectless,
marker selection); MDM requirements layer base_dir = codex_home;
per-field requirement_sources so constrained ConstraintErrors
attribute to the highest layer that set the field (was composite);
compose_requirements_with_hostname_resolver (resolver only when
remote_sandbox_config present, at most once); deny_read rejects
glob syntax in base/home facts and UNC roots, normalizes ./;
normalize_fqdn_candidate trims all trailing dots;
tools_web_search_config bool -> None; apps tool approval_mode
variant validation.

Build + tests green (dune -j 2, separate build dir): config_test
241, upstream 147 (146 consistent / 1 drift / 0 blocked),
requirements 160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47.  Remaining: 0 unregistered, 0 blocked;
root consumption of managed-preferences/projectless surfaces
stays with cli/root.

## Completeness deepening round 4 (2026-12-24): shallow pins -> semantics

Registry recheck name-by-name against upstream 52baeae (scripted):
config 534 test fns (531 plain #[test]/#[tokio::test] + 3
test_case-only fns the plain-attr scan misses:
removed_settings_have_migration_hints,
otel_requirements_project_exact_values_and_lock_only_managed_map_entries,
single_or_empty_web_search_allowlist), cloud-config 59,
model-provider-info 47, config-schema 0.  Total 640/640 registered
exactly once (upstream 147 + requirements 160 + loader 92 + misc
135 + cloud 59 + model-provider 47), remaining unregistered 0,
blocked 0, duplicates 0.

Deepened pins (weakest upstream-assertion/pin ratio first):
requirements 16 (merge_unset copies-every-field/fills/does-not-
overwrite with exact sourced equality, guardian refresh full
scenario, otel exact/atomic/metadata compose, inactive hook dirs,
managed credential file rules, MCP identity/matcher/plugin
deserialize, network aliases both orders, load_requirements
constraints, plus the 6 mcp_requirements_tests shape pins);
loader 8 (project layers disabled untrusted+unknown, project
unsupported keys with exact warning, credential-masking 11-case
broker matrix, codex_home in project tree, managed discovery
markers + managed trust, bundle execution-host paths, enterprise
layer order/effective); misc 8 (header-helper grant matrix +
validation errors, permission selector precedence matrix, legacy
merge sources/translation, computer/browser round-trips, sandbox
mode executor matrix, hook windows override snake+camel).

Production fixes from the deepened pins:
- New codex_config_guardian_policy_refresh (426 lines):
  guardian_policy.rs snapshot/fallback projection +
  copy_guardian_requirements field set, state.rs
  apply/retain/threshold/pinned/binding/guardian_config/
  refresh_mcp_requirements, loader/managed_requirements.rs
  load_guardian_policy_snapshot pure core (enterprise fragments
  lowest-first, legacy projection, layer key retention,
  config-server gate).  Filesystem/bundle fetch stays with loader.
- MCP requirements identity decode now matches protocol
  mcp_policy.rs: identity required (missing-field error), exact
  command/url, command matcher {executable,args=[{match,value|
  expression}]}, url matcher incl. prefix, sibling fields ignored,
  unknown matcher fields rejected (was invented shapes).
- compose_requirements: otel exact-field atomic merge + metadata
  key merge + empty-metadata/empty-otel dropping + TLS relative
  paths resolved per layer base; network aliases canonicalize to
  [network] + permissions.network mirror (alias tables dropped);
  hooks events use PascalCase HookEventsToml names (snake_case
  read alias); remote_sandbox_config materializes per layer
  (hostname match replaces allowed_sandbox_modes, selector table
  dropped); deny_read patterns resolve against layer base/$HOME;
  decode_requirements reads [features] alias for
  feature_requirements.
- Loader: sanitize_project_config full upstream semantics
  (denylist order, guardianv3/multi_agent_v2/respect-system-proxy/
  credential-masking feature filtering, broker-configured
  network_proxy stripping, broker-enabled shell_snapshot/profile/
  provider-env stripping, tui keymap permission keys) for trusted
  and disabled project layers, ignored-keys startup warning for
  enabled layers; broker state from trusted config +
  credential-masking/network-proxy pins + managed network;
  legacy managed config merges into discovery (markers/trust/
  broker) while its layer stays above project.
- mcp_header_helper resolve/validate transcribed
  (grant displacement, user/admin gate, same-entry URL+absolute
  path+valid names); sandbox_mode_for_executor corrected to
  effective_sandbox_mode matrix.

Build + tests green (dune -j 2, separate build dir + TMPDIR in
workspace, /tmp full from concurrent tracks): config_test 241,
upstream 147 (146 consistent / 1 drift / 0 blocked),
requirements 160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47.  Remaining: 0 unregistered, 0 blocked;
root consumption of guardian refresh / header-helper env /
LocalConfigLayers wiring stays with cli/root.  The Windows-active
arm of inactive_hook_dir_conflicts is platform-gated upstream
(HookDirectoryField::current_platform); the Linux arm is pinned.

## Completeness deepening round 5 (2026-12-24): shallow pins -> semantics

Registry recheck name-by-name against upstream 52baeae (scripted):
639 unique upstream test-fn names across config + cloud-config +
model-provider-info + config-schema, every one registered exactly
once, no duplicates, none missing; registry totals remain
640/640 (upstream 147 + requirements 160 + loader 92 + misc 135 +
cloud 59 + model-provider 47), remaining unregistered 0,
blocked 0.

52 shallow pins deepened to upstream assertion semantics
(weakest upstream-assertion/pin ratio first): misc 16
(application network defaults/domain normalization, preserved
from each managed source, cloud managed precedence, workload
grants source/strict table, deny-read composition to policy,
native/supplied path facts, missing home, forced workspace id
list/single, empty-tui defaults, vim_mode_default, pet_anchor
deser/reject, formatting-char keybindings, constrained
allow-only); requirements 13 (allow_local matrix, permissions
network preserved + header-injection Debug redaction, deny_read
glob/parent resolution with source, network+filesystem merge,
host-only upstream_url, network container projections,
provider-auth fragment merge cwd matrix, marketplace path
unresolved, per-layer relative paths, constrained field
sources, legacy network preserved, reviewer deserialize);
loader 14 (active user layer + effective user config, getter
latest across clones + default, bundle bucket order, strict
bundle/unknown cloud key, home/relative cloud path resolution
with raw TOML retained, enterprise raw-TOML diagnostics
path/line/column/message, platform-case credential env keys,
origins feature toggles + canonical aliases, trust alias,
cloud between system and user, project env filters through
populate_env for all five policies); upstream 8 (agents alias
serialization, oauth secret round-trip + Debug redaction,
schema error span, oauth callback port fallback, parallel
tool calls serialization round-trip, disabled server,
allow_managed_hooks_only not a requirements policy, invalid
TOML error); cloud 1 (missing/malformed/empty/non-object cache).

Production fixes from the deepened pins:
- New codex_config_filesystem_constraints (244 lines):
  filesystem_constraints.rs apply_to_policy + requirements
  DenyReadMergeState high-priority-first union + path_context
  per-layer base/home/convention resolution; literal denials
  become file URIs (drive root, UNC share root), globs keep
  native spelling, re-apply deduplicates, foreign-convention
  denials error before the policy changes, missing supplied
  home never falls back to native.
- sanitize_project_config_broker gains ?windows: custom
  credential env keys match case-insensitively on Windows,
  exact on POSIX.
- Tui view: vim_mode_default (serde default false, was reading
  vim_mode defaulting true), pet_anchor composer/screen-bottom
  (was bottom-left etc.), and the default-true fields
  (animations, show_tooltips, show_server_version_notice,
  auto_recap, question_esc_back, fullscreen_transcript,
  collapse_turn_details) + alternate_screen auto.
- MCP: oauth_client_secret / oauth_callback_port accessors,
  mcp_server_to_toml_value (upstream_url never serializes,
  oauth secret does), mcp_server_debug (secret and upstream
  URL redacted).
- Cloud layers: cloud_config_layers_from_fragments_with_base
  (AbsolutePathBuf fields resolve against base, ~/ against
  supplied home, raw TOML retained, stack order) and
  bundle_layers_from_bundle_strict (unknown-field message with
  fragment identity).
- Origins: boolean feature toggles also own features.<k>.enabled;
  memories.no_memories_if_mcp_or_web_search canonicalizes to
  memories.disable_on_external_context; effective_user_config.
- Bundle getter loader: from_getter re-reads latest across
  clones, default yields Ok None (distinct from memoized).
- Application requirements normalization in merge_unset_fields:
  network.enabled defaults true, domain keys lowercase +
  trailing-dot stripped.
- Features decode: non-bool flatten values report
  features.<key> (serde_path_to_error), so schema diagnostics
  point at the value span.
- Shell policy: shell_environment_policy_toml_of_value decode
  for populate_env; forced_chatgpt_workspace_id list rejects
  non-string elements.

Build + tests green (dune -j 2, separate build dir + TMPDIR
outside the repo so projectless classification is not polluted
by the repo .git; /tmp full from concurrent tracks):
config_test 241, upstream 147 (146 consistent / 1 drift /
0 blocked), requirements 160/160, loader 92/92, misc 135/135,
cloud 59/59, model-provider 47/47.  Remaining: 0 unregistered,
0 blocked; root consumption of filesystem-constraints policy
apply / cloud strict layers / getter loader stays with
cli/root.  Windows arms are pinned through explicit convention
facts, not cfg!(windows).

## Completeness deepening round 6 (2026-12-24)

Registry recheck: 640/640 upstream test fns registered
(upstream 147, requirements 160, loader 92, misc 135, cloud 59,
model-provider 47); remaining unregistered 0, blocked 0.
(The scripted cross-check's apparent missing `layer` and six
extras are false positives: a nested helper fn and generic
check strings in codex_config_test.ml.)  61 shallow pins were
deepened to upstream assertion semantics: misc 21 (application
network precedence/invalid-policy matrix, cloud storage,
storage desktop projection, webmcp/import four-state +
invalid-import, guardian catalog precedence, typed hooks JSON /
MCP-tool / null-input / managed flatten, bedrock-runtime + GCP
partial overrides, EMA authority matrix x7), loader 16
(credential-broker sanitize x4, permission keymap, guardianv3
x2, protected features, project MITM definition/rebind/strip
gates x2, executor MCP legacy credentials, bundle relative
paths, legacy speed denial, project-root cwd fallback, trust
alias canonicalization, shell env filters), requirements 17
(empty allowlists x2, apps merge-unset x2, browser/computer +
top-level TOML priority, non-cloud composition strategy, OTEL
managed headers per exporter layer, deny-read glob deserialize,
remote sandbox precedence, cloud auth non-override, keyed-grant
clear/replacement, wildcard ports, IPv6 spellings, allowed
sandbox modes, constraint error sources, merged-table composite
source), cloud 3 (cache identity prime/replacement x2, recovery
cache identity), model-provider 1 (ollama full defaults),
upstream 3 (type-error precedence with exact span, MCP unknown
fields full defaults, permission profiles full decode).

Production fixes from the deepened pins:
- New codex_config_ema_authority (400 lines): mcp_ema.rs typed
  IdP profile selection (managed-first, project-only selects
  none, atomic trusted layer), exact credential-name framing
  (length-prefixed SHA-256, base64url), transport validation,
  atomic non-project source validation incl. re-enable denial,
  XAA opt-in source, resolve order.
- New codex_config_hook_handler_config (335 lines): typed hook
  handler decode (command/mcp_tool/prompt/agent), onFailure is
  continue/block only, MCP input null / u64-overflow rejection,
  hooks file + managed requirements flattening.
- New codex_config_guardian_model_policy (245 lines): guardian
  model policy, disable_scoring, legacy loader, reviewer /
  required-model constraints, catalog precedence, protected
  model name matching.
- Requirements: application storage projects onto desktop
  config and wins exact-path checks (zip semantics); merged
  table fields carry high-to-low composite sources
  (config_server and non-table winners keep the winning layer);
  per-layer [application]/[in_app_browser] typed validation in
  compose (invalid layers rejected even when overridden),
  application domain normalization per layer with enabled=true
  defaulted only after merging.
- Loader surface: sanitize_project_config delegates to the exact
  broker sanitizer (was stripping whole protected tables);
  protected project features corrected; legacy rbac-fast-mode
  speed denial normalization; project MITM profile validation
  (definition/rebind/inheritance, strip-only exception);
  project-root cwd fallback; bedrock runtime provider id.
- MCP enterprise-managed-auth decode: token_endpoint_auth_method
  parsed, deny-unknown-fields on both tables.
- OTEL requirements TOML decode + layer composition appended to
  codex_config_plugin_archive_download (exporter forms, helper
  grant per owning layer).

Build + tests green (dune -j 2, separate build dir + TMPDIR
outside the repo; toolchain restored once via
occx-toolchain/restore-toolchain.sh after it disappeared):
config_test 241, upstream 147 (146 consistent / 1 drift /
0 blocked), requirements 160/160, loader 92/92, misc 135/135,
cloud 59/59, model-provider 47/47.  Remaining: 0 unregistered,
0 blocked.  Long tail, honestly: async transport / OAuth
session manager / loader-task ownership stay with their owning
tracks (decision semantics pinned through injected surfaces);
root consumption of some surfaces stays cli/root; not every
registered pin is maximally deep — the weakest-ratio tail
remains for later rounds.

## Completeness deepening round 7 (2026-12-24)

Registry recheck name-by-name against upstream 52baeae (scripted):
640/640 upstream test fns registered exactly once (upstream 147,
requirements 160, loader 92, misc 135, cloud 59, model-provider
47); remaining unregistered 0, blocked 0, duplicates 0.  (The
scripted cross-check's apparent missing `layer` is a nested helper
fn, `removed_settings_have_migration_hints` is test_case-only, and
the five other extras are generic check strings in
codex_config_test.ml.)

66 shallow pins deepened to upstream assertion semantics
(weakest upstream-assertion/pin ratio first): requirements 16
(empty layers, allow_managed_hooks_only=false, parse error naming
the layer with the typed error, app-tool result-source merge
matrix incl. unknown formats and incomplete-rule rejection,
login-requirements filtering, windows sandbox allow_mxc matrix,
deny-read-only exact table shape, regex full-match, marketplace
unknown-field through compose, single-layer enterprise source,
approval/reviewer defaults, plugin MCP regex error text, managed
permission profiles, head any_of exec evaluation, managed browser
import denial surviving user + session config); misc 19
(request-header Debug redaction in parent requirements, tui
status-line / terminal-resize-reflow max rows / model-availability
NUX / pet / theme / resume_cwd exact values and defaults, F1-F24
keybindings, constrained allow-any set/get, hook handler JSON
serialization omissions, malformed bundled skills, Windows
drive/root-relative deny-read parsing, failed nested composition
restoring outer/native contexts, guardian legacy scope vs catalog
with reviewer restriction, workload-grant atomic composition
matrix, in-app-browser import precedence matrix, legacy
whole-table merge for in-app-browser and application with
sources, remote thread-config load through the injected gRPC
call with request/response round-trip); upstream 20 (selected
user config layer names/order, managed layer on top, MCP stdio /
args / required / streamable-http full defaults, default tool
approval serialization round-trip, strict-config span, legacy
memories/agents merge + decode, desktop opaque round-trip,
Windows system config suffix, ignore-user empty layer identity,
hooks allow_managed_hooks_only not enabling requirements,
packaged-defaults layer order, scoped-rules rollback, memories
version defaults, ignore-rules flag, auto-review policy);
cloud 6 (missing/malformed cache shapes, empty bundle cached,
retry sleep, invalid cached bundle refetch, invalid remote bundle
redaction, agent-identity business eligibility); loader 4
(active user layer, shared future clone, unforced preferences
both keys, displaced credential-provider origins both scopes);
model-provider 1 (bedrock runtime vs bedrock).

Production fixes from the deepened pins:
- compose_requirements now deserializes each layer as
  ConfigRequirementsToml before composition (model_providers
  removed, fragments may be incomplete): unknown top-level fields
  and ill-typed allowed_approval_policies fail naming the layer
  even when overridden; marketplace allowed-source rules are
  deny-unknown-fields name-keyed tables (typed validator accepts
  the map form, not only arrays).
- Whole-table domain fields (application, in_app_browser) are
  sourced from the highest non-empty table layer, not a composite
  of every contributing table layer; an empty table is
  unconfigured and does not displace a lower denial.
- MCP server serialization carries the full McpServerConfig
  surface: auth (non-default), environment_id, startup_readiness,
  tool_input_schema_max_bytes, omit_tools_from,
  default_tools_approval_mode, scopes, oauth_resource, and
  per-tool approval_mode/output_token_limit (was dropping
  default approval mode and tools entirely).
- Hook handler JSON serialization (protocol/hooks.rs):
  commandWindows/timeout/statusMessage as null, async always,
  includeWorkspaceRoots skipped when false, onFailure /
  additionalContextLimit skipped when unset.
- Windows deny-read supplied-fact parsing: drive-relative
  C:private resolves against the same-drive base cwd,
  root-relative \private keeps the base drive, glob segments join
  with '/' while literal segments keep '\' (D:\/*.key).
- Origins: credential-provider leaves (incl. profiles.<name>
  scopes) and tui.status_line_provider are retained only when
  still present in the effective config, so a provider displaced
  by a same-env higher provider leaves no origins.
- Tui view: terminal_resize_reflow_max_rows (u64 option) replaces
  the invented terminal_resize_reflow bool.
- RequestHeaderToml Debug is exact
  (`RequestHeaderToml { name: "...", value: "[REDACTED]" }`) and
  the parent requirements Debug inherits the redaction; exec
  policy evaluation over decoded prefix rules (longest match,
  forbidden beats prompt).

ococ overlap registration (registration only, no linking; unix/str
only): ococ lib/config*.ml is opencode JSON config loading
(config_load/config_discovery/config_model), not codex TOML
requirements/layering; lib/mcp*.ml is the opencode MCP client
schema, lib/permission.ml the opencode permission rule engine,
lib/provider_bedrock.ml / provider_gateway.ml opencode provider
wire shapes, lib/skill_discovery.ml, lib/tui_keybind.ml /
tui_theme*.ml, lib/tool_hooks.ml, lib/plugin*.ml and
lib/jsonc_edit.ml overlap in topic only -- none carries codex
requirements composition, workload grants, guardian policy,
managed preferences, cloud bundle cache, or thread-config proto
semantics, so no verified-code reuse was available this round
beyond the unicode_norm table style already registered.

Build + tests green (dune -j 2, separate build dir + TMPDIR in
workspace): config_test 241, upstream 147 (146 consistent / 1
drift / 0 blocked), requirements 160/160, loader 92/92, misc
135/135, cloud 59/59, model-provider 47/47.  Remaining: 0
unregistered, 0 blocked.  Long tail, honestly: the weakest-ratio
tail is now dominated by async transport tests (policy fetch
credential replacement, production loader refresh timing) whose
decision semantics are pinned through injected surfaces; root
consumption of some surfaces stays cli/root.

## Completeness deepening round 8 (2026-12-24)

Registry recheck name-by-name against upstream 52baeae (scripted,
config + cloud-config + model-provider-info): 640/640 upstream test
fns registered exactly once (upstream 147, requirements 160, loader
92, misc 135, cloud 59, model-provider 47); remaining unregistered
0, blocked 0, duplicates 0.  (The scripted cross-check's four
apparent extras are scanner artifacts -- a "{" string literal in
cache_tests.rs unbalances its brace counter; all four fns exist
upstream.)

65 shallow pins deepened to upstream assertion semantics (weakest
upstream-body/pin ratio first): requirements 27 (browser/computer
leaf matrix x22, feature requirements exact table+source, hooks
append/conflict exact groups+error sources, inactive hook-dir
conflicts both active fields, regular TOML merge recursion,
network-map merge incl. case-variant domains, marketplace
allowed-sources merge, browser bypass + webmcp precedence matrices,
blank guardian override with sources, missing-decision index,
managed-hooks drift, exec-policy parse/evaluation, remote-sandbox
first-match can_set error exact, auto-review union order +
composite source, workspace announcements unicode lengths + clear,
network surfaces agree/conflict/shadowed, list replacements keyed
hosts, app merge descending exact tables), loader 14 (cloud layer
stack order, codex-home not a project layer, project layer
without config x3 trust states, dot-codex layer identity,
closest-cwd order incl. .hg markers, forced preference redaction
x2 keys, session MCP replacement restore/clear, layer iterators
enabled vs all, shell-policy validation exact message + malformed
x4 + representation-sensitive, header-helper grant rejection,
posix trust lookup alias order/case, unforced-during-read x2x2),
misc 13 (provider requirements field/nested merge exact, hooks
file unknown-field, extension headers templates/disablement, hook
events + state map exact defaults, plugin set/clear exact tables,
guardian required-model CUA preservation, skill name selector,
two-stroke chord ctrl-x ctrl-t, pet-anchor variant error),
upstream 9 (legacy merge decode-of-merged x4, provider aws/auth
error prefixes, tools experimental input, shell mixed legacy/
filters message, memories clamp full default), cloud 2 (refresh
interval timeout->non-timeout sequence, unauthorized recovery
identity update).

Production fixes from the deepened pins:
- compose_requirements takes hook_directory_field (upstream
  compose_requirements_for_hostname_and_hook_directory): the
  inactive hook directory no longer conflicts, whichever field is
  active; conflict errors name hooks.windows_managed_dir too.
- auto_review field source is the composite of only the layers
  contributing a new required slug (AutoReviewModelsMergeState);
  an empty required_on_models layer contributes no source.
- State.layers_low_to_high/high_to_low yield enabled layers only
  (upstream state.rs); all_layers_* include disabled.  New
  with_session_config (precedence-partition insert) and
  with_session_mcp_servers/with_session_section (highest session
  layer gains the section, others lose it, empty table restores
  inherited servers) with http_headers_helper_env_vars grant
  validation (user/administrator layers only, URL + absolute
  helper in the same entry, valid env names).
- ManagedHooksRequirementsToml constrained construction
  (typed surface): present only when handler_count > 0, set()
  drift rejects with InvalidValue field_name "hooks" and the
  sourced requirement source.
- RequirementsExecPolicyToml raw parse (typed surface): pattern
  token/any_of alternatives unexpanded, canonical_matching
  default, kebab-case decision enum.
- ProjectTrustLookup::from_paths semantics: cwd keys before
  repo-root keys, canonical before original, posix case-sensitive,
  trust-less entry still wins.
- pet_anchor unknown-variant error lists composer/screen-bottom;
  exec-policy missing-decision/justification messages lose stray
  continuation spaces.

ococ overlap registration (registration only, no linking): the
deepened surfaces (requirements composition sources, hook
directory fields, session MCP replacement, header-helper grants,
guardian CUA allowance, cloud refresh intervals) have no ococ
counterpart beyond the topic-only overlaps registered in round 7;
no verified-code reuse was available this round.

Build + tests green (dune -j 2, separate build dir + TMPDIR in
workspace; /tmp was full from concurrent tracks): config_test
241, upstream 147 (146 consistent / 1 drift / 0 blocked),
requirements 160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: async transport / OAuth session manager /
production-loader timing stay with their owning tracks (decision
semantics pinned through injected surfaces); root consumption of
some surfaces stays cli/root; the weakest-ratio tail is now
mostly pins whose upstream body is setup-heavy but whose
assertions are already exact.

## Completeness deepening round 9 (2026-12-24)

Registry recheck against upstream 52baeae (scripted): 637/637
upstream test fns matched by name in pins, plus the 3 test_case-only
registrations = 640/640 (upstream 147, requirements 160, loader 92,
misc 135, cloud 59, model-provider 47); remaining unregistered 0,
blocked 0.

56 shallow pins deepened to upstream assertion semantics (pins whose
input values, expected values, or error text differed from upstream,
found by literal-level diffing rather than body-length ratio):
requirements 23 (marketplace source switch whole-table merge,
new-thread defaults all fields, extension headers both higher forms,
shadowed allows both spellings, app descending exact ids/approval,
blank guardian both keys, allow_local string through compose,
composite source exact MDM+legacy order, remote sandbox exact
hostname case/trailing-dot + whole composed TOML, unmatched remote
sandbox, active windows managed-dir conflict via
hook_directory_field with exact source names, deny_read glob exact
parent resolution + source file, allowed approval policies exact
can_set error, managed hooks handler count/dirs, invalid MCP regex
url form, exec-policy missing-decision exact error+source,
composite-source can_set error, feature aliases both orders whole
table, allow decision index, apps/allow-managed-hooks/remote-control
exact), upstream 11 (tools experimental typed defaults, legacy
agents defaults absent, otel headers_helper value, shell set overlay
all six case-distinct values + credentials table, strict profile
span end, max-conversation-width / mouse-scroll typed tui view,
shell case-variant duplicate error text, per-tool approval exact,
MCP command+url error), misc 13 (skills order path-then-name exact,
key chord alternatives exact values, chord normalization exact
input, notification condition exact variants, constrained normalizer
-1/-5, constrained allow-only/new exact errors, FQDN ci names,
os_host_name = normalize(kernel), permission translation exact
read-only profile, thread loader exact session layer, grpc-timeout
captured from the request call), loader 5 (forced preferences both
keys x empty/unicode/base64 contents, forced-absent both keys,
strict forged MCP upstream exact fragment, managed preferences
base/managed_config/MDM precedence + raw TOML, system remote
sandbox exact can_set error with cloud source), cloud 3 (cache
payload identity/cached_at, refreshed fragment id/name + request
counts), model-provider 1 (credential-export Debug redaction).

Production fixes from the deepened pins:
- notification_condition accepts only unfocused/always (was also
  accepting "never"); error is the serde unknown-variant form
  naming both variants.  Tui view gains typed
  max_conversation_width / mouse_scroll_speed (integer multipliers
  decode to float).
- New ToolsToml typed view (tools_toml_of_raw): web_search table
  presence, experimental_request_user_input enabled default true,
  update_plan default false, image_generation storage default
  codex_home, history, notes enabled/recent optionals.
- compose_requirements rejects non-boolean top-level
  ConfigRequirementsToml bool fields (allow_local,
  allow_managed_hooks_only, allow_remote_control, allow_login_shell,
  check_for_update_on_startup, unsafe_enforce_sqlite_journal_mode,
  allow_browser_and_computer_use, allow_appshots) per layer with a
  field-naming typed error, even when overridden.
- Thread session layer serializes model providers via
  provider_to_toml_value (upstream toml::Value::try_from) instead
  of the retained raw table, so programmatically constructed
  providers keep name/base_url/wire_api/flags.
- credential_export_debug: CredentialExportConfig Debug with args
  redacted as <redacted> (RedactedString).

ococ overlap registration (registration only, no linking): the
deepened surfaces (ToolsToml defaults, notification variants,
requirements bool typing, thread provider serialization,
credential-export redaction) have no ococ counterpart beyond the
topic-only overlaps registered in rounds 7-8; no verified-code
reuse was available this round.

Build + tests green (dune -j 2, separate build dir + TMPDIR in
workspace): config_test 241, upstream 147 (146 consistent / 1
drift / 0 blocked), requirements 160/160, loader 92/92, misc
135/135, cloud 59/59, model-provider 47/47.  Remaining: 0
unregistered, 0 blocked.  Long tail, honestly: async transport /
OAuth session manager / production-loader timing stay with their
owning tracks (decision semantics pinned through injected
surfaces); root consumption of some surfaces stays cli/root; the
weakest remaining pin by body ratio is the async
policy-fetch credential replacement test, whose decision semantics
are pinned through the injected config-server surface.

## Completeness deepening round 10 (2026-12-24)

Registry recheck against upstream 52baeae (scripted): 637/637
upstream test fns matched by name in pins, plus the 3 test_case-only
registrations = 640/640 (upstream 147, requirements 160, loader 92,
misc 135, cloud 59, model-provider 47); remaining unregistered 0,
blocked 0, duplicates 0.

45 shallow pins deepened to upstream assertion semantics, targeted
at pins whose input/expected values were invented rather than the
upstream literals: requirements 10 (plugin MCP command matcher exact
executable/args + plugins source, network_proxy/experimental_network
canonical equality + dual-spelling IPv6 agreement + duplicate-alias
rejection both forms, single prefix rule full raw+expanded shape,
empty allowlist clearing both tables with exact surviving deny,
network/filesystem reserved-profile full error text, filesystem
deny_read exact list + source, apps tool approval with absent
enabled/analytics fields, plugin MCP identities + source, matcher
identity unknown-field naming), misc 15 (extension headers scoped
to extension with iab ignored + combined=extension, malformed
header entries all four upstream forms, required provider
definitions validated without local defaults x3, bedrock auth
whitespace command exact error, webmcp non-booleans x3, storage
unknown misspellings x2 + relative/non-path x4, thread unload delay
-1/1.5/"60", gcp relative credential_file x3 at the upstream path,
custom provider aws exact error, hook onFailure deny for command +
mcp_tool, skills later-path/later-name exact demo rules, chord
stroke exact inputs x2), upstream 8 (invalid managed config exact
contents, packaged status_line_provider strict line, mitm
misspelled matchers in both config and requirements, omitted tool
exposure serialization + round-trip x8, remote stdio foreign cwd
full tuple + environment, tools web_search=false full ToolsToml
defaults, profile-v2 legacy profiles effective model, stdio cwd
full defaults), loader 5 (cloud hook requirements exact
matcher/handler/timeout/statusMessage + enterprise source, cloud
bundle never + can_set exact ConstraintError + source, strict cloud
layer exact fragment identity + message, disabled-layer shell
policy upstream contents with enabled-layer contrast, getter
latest across clones with managed fragment + default), cloud 3
(cache identity replacement exact req_2 fragment, dropping loader
both starts-from-cache arms, valid cache zero requests + latest),
model-provider 4 (merge custom provider preserving builtins,
bedrock mantle header both providers with names, azure/example
deserialize + serialization round-trip).

Production fixes from the deepened pins:
- BrowserUseRequirementsToml has no deny_unknown_fields upstream:
  unknown subtables (browser_use.iab) are now ignored by validation,
  is_empty, and merge_unset normalization instead of rejected or
  retained; RequestHeaderToml entries are deny-unknown-fields
  (typo key rejected).
- decode_requirements validates composed model_providers
  (validate_model_providers semantics): reserved built-in IDs
  (openai override / ollama / lmstudio), aws only on
  amazon-bedrock(-runtime), non-empty provider name, gcp
  credential_file absolute.  Per-layer fragments still decode
  without providers, so incomplete fragments merge first.
- validate_permissions_requirements rejects unknown fields under a
  profile's network.mitm (version/hooks/actions only) and under
  mitm hooks (schemes/ports/host/methods/path_prefixes/query/
  headers/body/action only), matching NetworkMitmTomlUnchecked /
  NetworkMitmHookToml deny_unknown_fields in requirements too.
- MCP identity unknown-field errors name the field
  (unknown field `unknown`); bedrock auth command error is the
  upstream "model_providers.amazon-bedrock: provider auth.command
  must not be empty".

ococ overlap registration (registration only, no linking): the
deepened surfaces (browser-use extension headers, required provider
validation, mitm matcher fields, cloud hook requirements) have no
ococ counterpart beyond the topic-only overlaps registered in
rounds 7-9; no verified-code reuse was available this round.

Build + tests green (TMPDIR in workspace, dune build -j 2, separate
build dir): config_test 241, upstream 147 (146 consistent / 1
drift / 0 blocked), requirements 160/160, loader 92/92, misc
135/135, cloud 59/59, model-provider 47/47.  Remaining: 0
unregistered, 0 blocked.  Long tail, honestly: async transport /
OAuth session manager / production-loader timing stay with their
owning tracks (decision semantics pinned through injected
surfaces); root consumption of some surfaces stays cli/root.

## Completeness deepening round 11 (2026-12-24)

Registry recheck against upstream 52baeae (scripted): every upstream
test fn in config + cloud-config + model-provider-info +
config-schema matched by name in pins, 640/640 registrations
(upstream 147, requirements 160, loader 92, misc 135, cloud 59,
model-provider 47); remaining unregistered 0, blocked 0,
duplicates 0.  No missing-registration surface found; no new file
was needed (all deepening landed in existing semantic modules,
each well under the 2000-line cap for new files).

48 shallow pins deepened to upstream assertion semantics, targeted
by literal-overlap ranking at pins whose values were invented or
whose assertions were weaker than upstream: requirements 14
(apps descending merge x3 with exact connector_123123 /
connector_high / connector_low whole tables, windows and MCP
regular-TOML merge as whole composed TOML, rules appended in
priority order with upstream npm/git rules whole-table, exec-policy
conversion exact rule + rm -rf /tmp evaluation, missing/allow/empty
prefix-rule exact error text, higher-priority config_server
replacing old oauth settings whole-table + MDM legacy source,
legacy reviewer canonical allowed list, windows allowed list on
both deserialize and elevated-fallback pins), misc 15 (tui
notifications true/false/custom ['foo'] as the untagged enum,
notification method all variants + rejection, session-picker
dense/comfortable/absent + rejection, resume_cwd current/session +
rejection, empty-tui defaults, skill path rule exact
disable-by-path/SKILL.md entry, session flags re-enable/disable
exact entry lists at skills/demo/SKILL.md, clear_user_plugin
demo@market missing-entry creates no plugins table,
non-project auth changes exact ema_auth/user and oauth/project
layer pairs, enterprise requirements fixture exact req_1/req_2
fragments, thread loader exact local provider + plugins=false +
thread-1, forced workspace ids exact upstream UUIDs single and
list), upstream 5 (bedrock unsupported-override full error text,
mitm empty action list and empty action definition full
network.mitm.* error text, tools experimental disabled whole
ToolsToml record, MCP parallel tool calls whole stdio defaults),
loader 5 (shared future exact empty bundle + counter, otel
headers helper exact untrusted-command input + ignored ["otel"],
forced/unforced managed preferences exact config_toml_base64 /
requirements_toml_base64 keys, unmarked directory projectless
before and after saved trust), cloud 5 (without-cache preserves
the exact empty bundle and unchanged cache bytes, without-cache
fails closed with request count = max attempts 5 and cache
retained, invalid cache exact cfg_invalid/Invalid config fragment
refetched, retries-until-success with status-less request error
and 200ms-class backoff, stops-after-max-retries status-less with
exact attempt count), model-provider 4 (header and
personal-access-token auth exact chatgpt.com/backend-api/codex
URL, bedrock runtime exact provider ids, GCP endpoint override
whole provider-map equality).

Production fixes from the deepened pins:
- decode_tui_config notifications is now the upstream untagged
  enum (Notifications_enabled bool | Notifications_custom list,
  default Enabled(true)): notifications=false was previously
  indistinguishable from true/absent, non-string custom entries
  were silently filtered, and non-bool/non-array values were
  silently accepted.  notification_method, alternate_screen,
  session_picker_view and resume_cwd are now enum-validated in
  the tui view (unknown variant / invalid type rejected) instead
  of passing arbitrary strings through.
- requirements exec-policy allow-decision error now carries the
  full upstream text (most-restrictive-result explanation with
  prompt/prompt-user/forbidden alternatives); it was truncated
  with literal runs of spaces.
- merge_apps_descending returns apps and per-app tools sorted by
  key, matching the upstream BTreeMap ordering (incoming apps
  previously came first).
- test_support.rs CloudConfigBundleFixture transcribed in
  codex_config_cloud_bundle_delivery (enterprise requirement /
  config builders with req_N/cfg_N ids and Base/Requirements N /
  Config N names); the adds_enterprise_requirements_in_order pin
  previously exercised an invented layer-ordering surface.

ococ overlap registration (registration only, no linking): the
deepened surfaces (tui notification settings, cloud bundle
fixture, apps requirements merge, exec-policy prefix rules) have
no ococ counterpart beyond topic-only notification/TUI modules
(lib/tui_attention.ml et al.); no verified-code reuse was
available this round.

Build + tests green (TMPDIR in workspace, dune -j 2, separate
build dir): config_test 241, upstream 147 (146 consistent / 1
drift / 0 blocked), requirements 160/160, loader 92/92, misc
135/135, cloud 59/59, model-provider 47/47.  Remaining: 0
unregistered, 0 blocked.  Long tail, honestly: async transport /
OAuth session manager / production-loader timing stay with their
owning tracks (decision semantics pinned through injected
surfaces); root consumption of some surfaces stays cli/root.

## Completeness deepening round 12 (2026-12-24)

Registry recheck against upstream 52baeae (scripted): 636 upstream
#[test]/#[tokio::test] fns in config + cloud-config +
model-provider-info + config-schema all matched by name in pins,
plus the 4 test_case-only registrations = 640/640 (upstream 147,
requirements 160, loader 92, misc 135, cloud 59, model-provider
47); remaining unregistered 0, blocked 0, duplicates 0.  No
missing-registration surface found; no new file was needed (all
deepening landed in existing semantic modules).

40 shallow pins deepened to upstream assertion semantics, targeted
by literal-overlap ranking at pins whose values were invented or
whose assertions were weaker than upstream: requirements 12
(single/empty web-search can_set exact ConstraintError for all
four test_case arms, remote-sandbox non-match exact
sandbox_mode/DangerFullAccess/[ReadOnly] error, marketplace and
parse-error pins now name the layer as upstream "Bad marketplace
layer (req_bad)" / "Bad layer (req_bad)" instead of the invented
"Layer req_bad", command matcher exact company-cli/mcp/regex
positional arms incl. extra-arg and /usr/local/bin path
rejection, legacy command identity exact argument list, hostname
resolver called-once/not-called with whole composed TOML and
req_low/req_high Low/High names, invalid MCP regex error carries
the <unspecified> source, network surfaces all four
legacy/nested spellings publishing legacy domains + review list,
exact allow/deny shadowed pair published with legacy text both
ways, empty/description-only network table and explicit empty
domains map, allow_local Baseline/Other-settings source,
local marketplace whole composed TOML, deny-read High layer,
single regular layer Security baseline source), misc 8
(browser_use and computer_use round-trips assert every policy
field and reparse, formatting characters assert the "unknown
key" error and the exact visible bindings incl. Cyrillic/CJK/
accented, catalog_layout descriptions/descriptions_and_names/
legacy arms, EMA credential names 16-combination uniqueness +
sensitive identifiers absent raw and base64url-encoded +
ema-idp: prefix, confidential EMA exact trusted registration
incl. client_secret_basic + as.example issuer, application
network enabled=true materialized with empty domains skipped,
hooks file rejected through the JSON entry with the exact
SessionStart structure), upstream 6 (packaged defaults whole
effective config, packaged-defaults user layer exact source,
sandbox-policy/workspace-announcements can_set rejection,
invalid user/managed config exact path:2:12 unclosed-array
diagnostic and ConfigError fields, managed layer nested table
exact, default tool approval serialized exact lines), loader 6
(cloud bundle requirements source req_1/Base requirements with
sourced value, origins displaced-provider exact metadata,
bundle strict fragment "Cloud config (cfg)" exact, strict
forged upstream_url with non-strict contrast, forced non-string
preference exact com.openai.codex diagnostic, project
status_line_provider preserves empty and tui=42 user configs
whole), cloud 3 (external-auth second fetch exact
rejected/request-error/still-rejected sequence, invalid remote
bundle cfg_invalid/Invalid config fragment, explicit OAuth
whole session record), model-provider 2 (aws credential-export
absolute command is the current executable, managed residency
whole header sets + original provider unchanged).

Production fix from the deepened pins:
- validate_catalog_layout accepted the invented "grouped"
  variant and rejected the real SkillCatalogLayout variants
  "descriptions" / "descriptions_and_names"; it now accepts
  exactly legacy/descriptions/descriptions_and_names (the
  grouped notion is is_grouped upstream, not a variant).

Registered divergence found while deepening (not changed this
round): the packaged-defaults precedence pin cannot use
upstream's model_provider key because the occx loader validates
provider existence at load time ("Model provider
`system-provider` not found"), which upstream performs at
core config resolution, not in load_config_layers_state; the
pin keeps the precedence shape on review_model and now asserts
the whole effective config.

ococ overlap registration (registration only, no linking): the
deepened surfaces (catalog layout, EMA credential naming,
network requirements surfaces, cloud bundle identity) have no
ococ counterpart beyond topic-only overlaps registered in
rounds 7-11; no verified-code reuse was available this round.

Build + tests green (TMPDIR in workspace, dune build -j 2,
separate build dir): config_test 241, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider 47/47.
Remaining: 0 unregistered, 0 blocked.  Long tail, honestly:
async transport / OAuth session manager / production-loader
timing stay with their owning tracks (decision semantics pinned
through injected surfaces); root consumption of some surfaces
stays cli/root; loader provider-existence validation timing
registered above.

## Completeness deepening round 13 (2026-12-24)

Registry recheck against upstream 52baeae (scripted): every upstream
#[test]/#[tokio::test]/test_case fn in config + cloud-config +
model-provider-info + config-schema matched by name in pins
(640 registrations: upstream 147, requirements 160, loader 92,
misc 135, cloud 59, model-provider 47); remaining unregistered 0,
blocked 0, duplicate check names 0.  Leak check beyond tests:
every upstream pub fn/struct/enum/trait/const/type, every pub
struct field, and every serde rename in the four crates is present
in the inventory or occx config sources; no missing-registration
surface found, no new file needed.

28 shallow pins deepened to upstream assertion semantics:
requirements 5 (workspace-announcement 501/101-char rejections with
exact messages plus 500/100-char boundary acceptance, counted in
chars; constrained-fields exact sourced field list with the
features->feature_requirements alias pinned and the || fallback
removed; MDM gateway allowlist composite([mdm, cloud]) source with
upstream layer names; load-requirements exact can_set allowlists
for approval and web search incl. live rejection; plugin MCP regex
exact server/source prefix), misc 9 (keymap whole-keymap equality
for chord/alternative/minus/activity-focus pins; constrained
can_set/set exact ConstraintError records and probe-without-setting;
forced workspace comma rejection with the upstream UUID pair;
plugin write/clear exact value + serialized form), upstream 8
(tools web_search=true whole ToolsToml; MCP env_vars/env-var/headers
full transport tuples plus TOML serialize round-trip; command+url
and env-for-http exact error strings; hooks whole-table equality;
packaged status_line_provider exact diagnostic path:2:24 + snippet;
ignore-project with the workspace trusted first, as upstream),
loader 3 (disabled_reason exact unknown-trust wording keyed by cwd;
project-discovery local-vs-canonical identical error strings;
shell-policy exact error), cloud 2 (invalid-bundle exact error
record with no secret; config-server identity exact tuples incl.
anonymous default), model-provider 1 (catalog URL Debug redaction).

Production fixes from the deepened pins:
- MDM gateway allowlist field source is composite([mdm, server])
  when the effective enterprise server list extends the MDM list
  (extend_mdm_allowlist); it was attributed to MDM alone.
- Executor-local load (load_local_config_layers) now composes the
  broker-projected requirements (features/feature_requirements
  network_proxy + credential_masking, experimental_network,
  network_proxy, permissions.network) and rejects mixed/reserved
  network declarations with the canonical composition error,
  matching startup; it previously returned them unvalidated.
- MCP server TOML serialization keeps http_headers_helper and
  http_headers_helper_env_vars; both were silently dropped, so a
  serialize/reparse round-trip lost the helper.
- provider_debug transcribed (derived Debug): RedactedString
  fields (model_catalog_url, usage_url, experimental_bearer_token,
  query_params/http_headers values, auth/aws args) render as
  <redacted>, never the secret.

ococ overlap registration (registration only, no linking): topic
overlaps exist in ococ lib/config*.ml and lib/mcp.ml, but none of
the deepened surfaces (MDM gateway allowlist sourcing, local
broker-requirements composition, MCP helper serialization,
provider Debug redaction) has a verified ococ counterpart to reuse.

Build + tests green (TMPDIR in workspace, dune build -j 2,
separate build dir): config_test 241, upstream 147 (146 consistent
/ 1 drift / 0 blocked), requirements 160/160, loader 92/92, misc
135/135, cloud 59/59, model-provider 47/47.  Remaining: 0
unregistered, 0 blocked.  Long tail, honestly: async transport /
OAuth session manager / production-loader timing stay with their
owning tracks (decision semantics pinned through injected
surfaces); root consumption of some surfaces stays cli/root.

## Completeness deepening round 14 (2026-12-25)

Registry unchanged: 640/640 (upstream 147, requirements 160,
loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  No new file needed.

34 shallow pins deepened from contains/is_ok/<>None/range
assertions to exact upstream assertion semantics: misc 10
(storage unknown-field exact per key, webmcp non-boolean exact
per type, hook onFailure exact unknown-variant for command and
mcp_tool plus case-sensitive Block and non-string rejection with
continue/block acceptance, pet_anchor/notification_condition
exact unknown-variant plus non-string/bool/theme type rejection,
thread_unload_delay exact message for -1/1.5/"60"/true with 0
accepted, forced workspace list/single/comma exact errors with
comma-in-list-element accepted, gcp credential_file exact error
path + message), requirements 9 (empty reviewers exact
constraint message, regex cannot-wrap exact full parse error,
matchers-outside-identity exact, matcher unknown-field exact in
both positions with exact decoded identity, exec-policy
missing/allow/empty exact composed messages, allow_local exact
validate + composed layer errors, marketplace unknown-field
exact validate + composed layer errors), model-provider 5
(device_authorization_url exact HTTPS/loopback/userinfo/
fragment/invalid-URL outcomes incl. localhost and 127.0.0.1
acceptance, usage_url exact origin and HTTPS errors, builtin
usage_url exact rejection, chat wire_api exact full message),
upstream 3 (tools web_search string/integer exact type errors,
agents alias exact serialized form, max_conversation_width exact
decode error plus boundary/type matrix), loader 5 (disabled
project layer exact disabled_reason wording for unknown and
untrusted decisions: alias trust, invalid project config,
no-config project layer, forged worktree, malformed untrusted
worktree), cloud 2 (bundle timeout exact message with seconds
and no status, retry sleep exact [200]ms at unit jitter).

Production fixes from the deepened pins:
- decode_tui_config silently defaulted wrong-typed fields:
  pet_anchor/notification_condition non-strings, all bool fields
  (animations, show_tooltips, vim_mode_default, etc.),
  theme/pet non-strings, and max_conversation_width below 20 /
  negative / above u16 / float / string were accepted, where
  upstream Tui serde (types.rs) and
  deserialize_max_conversation_width (Option<u16>, >= 20) reject
  them; they now error exactly.
- forced_chatgpt_workspaces comma-string error was truncated;
  it now carries upstream's full guidance message with the TOML
  list example, matching config_toml.rs and the typed decoder.

ococ overlap registration (registration only, no linking): the
deepened surfaces (tui field typing, forced workspace guidance,
disabled_reason wording, endpoint URL policy) have no verified
ococ counterpart beyond topic-only overlaps registered in
earlier rounds; no reuse was available this round.

Build + tests green (TMPDIR in workspace, dune build -j 2,
separate build dir; toolchain restored offline from cache after
disappearing mid-round): config_test 241, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160, loader
92/92, misc 135/135, cloud 59/59, model-provider 47/47.
Remaining: 0 unregistered, 0 blocked.  Long tail, honestly:
async transport / OAuth session manager / production-loader
timing stay with their owning tracks (decision semantics pinned
through injected surfaces); root consumption of some surfaces
stays cli/root.

## Completeness deepening round 15 (2026-12-25)

Registry unchanged: 640/640 (upstream 147, requirements 160,
loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  No new file needed.

49 shallow pins deepened from contains/is_ok/is_error/<>None to
exact upstream assertion semantics: upstream 13 (tool_registry
unknown exact diagnostic + range; scoped-MITM rollback exact
version error; misspelled matcher exact decode expected-fields
list + exact composed layer error per key; unknown_placeholder
exact expected-fields; omit_tools_from / approval-mode /
parallel-tool-calls exact whole serialized TOML; nonpositive
output_token_limit exact per limit; profile-v2 legacy conflict
exact full message for both table and selector forms; invalid
user/managed TOML exact bootstrap error incl. TOML snippet;
multi_agent exact warnings list; generic-vs-config_toml ignored
fields exact diagnostics + ranges), misc 11 (in_app_browser
import exact validate + composed errors per wrong type; custom
aws exact path + message; MCP hook input and hooks-file unknown
field exact; formatting-char keybinding exact per binding;
f25/f0 exact unknown-key; >2 strokes and invalid second stroke
exact; insert_newline decode error exactly action-prefixed
normalize error; constrained allow-any/add-validator exact Ok
plus probe-without-setting and exact ConstraintErrors),
loader 10 (session MCP helper exact grant error; session
relative path verbatim; credentials-profile reserved exact full
guidance; project MITM change/inheritance exact per profile;
strip-hook exact; forged upstream_url exact; home-relative raw
verbatim; enterprise diag exact message + range; strict cloud
exact fragment + message; bundle loader exact), requirements
7 (matcher regex expression exact; MCP/plugin regex exact full
errors; hooks managed_dir and windows_managed_dir exact composed
conflicts; provider auth missing command exact; deny_read exact
resolved paths with .. normalized), cloud 4 (fragment conflict
exact redacted record; discovery metadata-unavailable and
client-id exact error records; explicit OAuth exact session +
exact discovery_failed; invalid requirements exact redacted
message per failure class across 8 contents, cache preserved),
model-provider 4 (unsafe base/token URL exact endpoint errors
per URL with no secret echo; reserved/invalid delivery header
and header/cookie collision exact; credential_export exact
choose-one; catalog origin and omitted-delivery header conflict
exact).  The cloud test file no longer needs its contains
helper at all.

Production fix from the deepened pins:
- MCP tool output_token_limit error carried a run of literal
  spaces from a broken string continuation ("expected
  <spaces>output_token_limit"); it now reads "expected
  output_token_limit to be a positive integer".

ococ overlap registration (registration only, no linking): the
deepened surfaces (endpoint/delivery policy, discovery errors,
MITM project guards, keymap errors, composed conflicts) have no
verified ococ counterpart beyond topic-only overlaps registered
in earlier rounds; no reuse was available this round.

Build + tests green (TMPDIR in workspace, dune build -j 2,
separate build dir): config_test 241, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160, loader
92/92, misc 135/135, cloud 59/59, model-provider 47/47.
Remaining: 0 unregistered, 0 blocked.  Long tail, honestly:
async transport / OAuth session manager / production-loader
timing stay with their owning tracks (decision semantics pinned
through injected surfaces); root consumption of some surfaces
stays cli/root.

## Completeness deepening round 16 (2026-12-25)

Registry re-verified mechanically: 640/640 (upstream 147,
requirements 160, loader 92, misc 135, cloud 59, model-provider
47), every check name registered exactly once, no duplicates, no
unregistered checks; all 105 config .ml files are in the dune
module list.  Remaining unregistered 0, blocked 0.  No new file.

~95 shallow pins deepened from contains/is_ok/is_error/<>None/>=
to exact upstream assertion semantics across all six suites plus
config_test: the err_contains helpers became err_exact in the
upstream and requirements suites (provider auth/aws/bedrock
overrides, mouse_scroll_speed, shell filter mixing and ASCII +
unicode duplicate filters, empty MITM reference/definition,
oauth secret requirements, stdio header/oauth rejections,
bearer_token, diagnostic and memory-preference messages;
workspace announcements, reserved filesystem/network tables,
hostname_patterns type error, mixed legacy/canonical network,
layered-mirror replacement vs disagreement errors, socket-table
spelling, daemon-updates/OTel-helper locality, layer-named parse
errors, remote gateway rerouting, the eight gateway enrollment
rejections, config_server locality), exact debug renderings
(MCP oauth/upstream_url redaction, header injection,
credential_export, provider catalog URL, browser request
headers), loader exactness (disabled/enabled shell-policy
validation, four with_user_config filter errors, identical
executor/canonical requirements errors with file path, both
disabled_reason wordings, project MITM validation, MDM raw TOML,
constrained Invalid_value field/candidate/allowed, legacy
speed-denial fast_mode values, strict cloud upstream_url error),
misc exactness (workload_grants value, browser/computer decode
identity and origin-policy variant error, catalog_layout
variants, EMA credential-name hashes, seven EMA transport
rejections, confidential EMA resolve errors, helper-grant
errors, merged-requirements provider errors, filesystem
deny_read convention/missing-base/missing-home/glob-fact errors,
plugin write-back serialization), and config_test exactness
(legacy profile and strict unknown-field errors incl. snippet,
schema head, surface counts 149/94/917/351, gateway/config_server
OAuth expecting messages, crate-golden pass/pending counts,
ECMA set-notation match span, zstd dict_id/window size,
timing-registry/crate-pin counts, leap-day datetime rendering,
filename-norm violations, project-trust warning, MCP list/get
text tables).  The upstream, requirements, loader and
model-provider suites no longer need a contains helper.

Production fix from the deepened pins:
- MCP env_vars unknown-source error dropped the expected-values
  suffix; it now reads "unsupported env_vars source `x`; expected
  `local` or `remote`", matching upstream mcp_types.rs and the
  typed decoder's existing wording.

ococ overlap registration (registration only, no linking): the
deepened surfaces (error-message exactness, debug redaction,
EMA/helper grants, deny_read facts, MCP text rendering) have no
verified ococ counterpart beyond topic-only overlaps registered
in earlier rounds; no reuse was available this round.

Build + tests green (TMPDIR in workspace, dune build -j 2,
separate build dir): config_test 241, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160, loader
92/92, misc 135/135, cloud 59/59, model-provider 47/47.
Remaining: 0 unregistered, 0 blocked.  Long tail, honestly:
valid/decode_ok boolean helpers remain where the exact value is
a unit/record already pinned by sibling assertions; a few
negative redaction contains remain beside exact hashes/debug
strings; one CODEX_HOME check is environment-dependent by
construction; async transport / OAuth session manager /
production-loader timing stay with their owning tracks.

## Completeness deepening round 17 (2026-12-25)

Registry unchanged: 640/640 (upstream 147, requirements 160,
loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  No new file needed.

~100 shallow pins deepened from contains/is_ok/not-valid/<>None/
length/range assertions to exact upstream assertion semantics
across all seven suites: upstream (skills max_context_tokens
0/-1 exact nonzero-usize errors; web_search table exact value,
unknown-key acceptance, and context_size/allowed_domains/
location type errors exact untagged-enum; agents alias raw
values; otel interval 0 exact; plugins empty table exact;
memories v3 exact unknown-variant; MITM version/host raw exact;
multiple-signing and unknown-signing-parameter exact errors;
MCP http_headers_helper stdio/blank/remote exact errors),
requirements (workspace_announcements ten exact per-case
errors; allow_appshots exact; origin-policy/computer_use
unknown-variant and type errors exact with value + expected;
models effort custom/persistent acceptance with empty/non-string
exact; apps enabled/approval exact; dual network-spelling exact
duplicate-field plus canonical denied-domain exact; reviewer
exact list; managed-hooks group exact table; ten new exact
type errors for models/computer/windows/feedback/auto_review/
marketplaces fields), misc (application policy nine exact
validate + composed layer errors; storage four exact; extension
request_headers four exact), cloud (cache expiry exact TTL
equality; four malformed-cache exact parse messages; retry
sleeps exact reversed 200ms-doubling list), loader (nine
broker-sanitize ignored paths exact per input), model-provider
(merged provider id list exact; bedrock headers exact list),
config_test (keymap actions exact 189; mouse-scroll matrix
exact; version_for_toml exact hash + key-order invariance;
schema JSON exact length/head/tail; MCP list JSON exact whole
document for both entry points; doctor MCP details exact list
and config details exact length/positions; feature-flag exact
count/head/tail/membership).  The upstream suite no longer
needs its mcp_ok helper; requirements no longer needs
composed_ok.

Production fixes from the deepened pins:
- tools.web_search unknown keys were rejected as untagged-enum
  mismatch; WebSearchToolConfig has no serde deny_unknown_fields
  (only schemars), so unknown keys are ignored like every other
  table, while known-field type errors still fail untagged.
- models.new_thread.model_reasoning_effort rejected custom
  values and "persistent"; ReasoningEffort accepts any non-empty
  string (Custom), rejecting only "" with "reasoning_effort must
  not be empty".
- Typed requirements validation silently accepted wrong-typed
  models.model/service_tier, computer_use allow_* booleans,
  windows allow_mxc/require_mxc, feedback.enabled,
  auto_review required_on_models/ignore_rules, and
  marketplaces.restrict_to_allowed_sources; all now error
  exactly.
- Unknown-variant diagnostics in typed requirements (origin
  policy, computer_use, application domains in both validators,
  allowed_approval_policies) now carry the offending value and
  expected variants; non-strings report as type errors.

ococ overlap registration (registration only, no linking): the
deepened surfaces (web_search untagged decode, reasoning-effort
custom values, typed requirements field typing, doctor/MCP JSON
rendering) have no verified ococ counterpart beyond topic-only
overlaps registered in earlier rounds; no reuse was available
this round.

Build + tests green (TMPDIR in workspace, dune build -j 2,
separate build dir): config_test 241, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160, loader
92/92, misc 135/135, cloud 59/59, model-provider 47/47.
Remaining: 0 unregistered, 0 blocked.  Long tail, honestly:
valid/decode_ok boolean helpers remain where the exact value is
already pinned by sibling assertions in the same check; negative
redaction contains remain beside exact hashes; one CODEX_HOME
check is environment-dependent by construction; async transport
/ OAuth session manager / production-loader timing stay with
their owning tracks.

## Completeness deepening round 18 (2026-12-25)

Registry unchanged: 640/640 (upstream 147, requirements 160,
loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  No new file needed.

Typed requirements validation (`validate_requirements_toml`)
audited field-by-field against upstream serde derives on
ConfigRequirementsToml and its nested tables; ~120 shallow /
missing pins deepened to exact accept/reject semantics inside
existing checks across requirements, misc, upstream, cloud and
config_test suites (otel matrix, enum fields, granular approval
policies, marketplace source entries, scalar-table matrix,
unknown-field matrix, web_search context_size/location exact
tables, built-in provider id list, field/feature table
head+tail, surface inventory first/last paths, cloud configured
server exact record).

Production fixes from the deepened pins:
- Unknown top-level requirements keys were rejected;
  ConfigRequirementsToml has no deny_unknown_fields (older
  clients ignore unknown top-level keys), in both the typed
  validator and decode_requirements/compose.
- Unknown nested keys were over-rejected for tables without
  deny_unknown_fields (computer_use, browser origin policies,
  apps/app tools, windows, models/new_thread, auto_review,
  feedback, in_app_browser); deny stays where upstream has it
  (application, marketplaces + allowed_sources,
  analytics_result_source, request_headers entries, otel).
- Enum-typed fields accepted any string: cli_auth_credentials_
  store (file/keyring/auto/ephemeral), enforce_residency (us),
  allowed_login_methods entries (chatgpt/api), marketplace
  allowed_sources source (git/host_pattern/local) plus its
  url/ref/host_pattern/path string types, and
  analytics_result_source.format (detailed_message_search_v1).
- Table-typed fields accepted scalars as empty tables
  (application, browser_use + extension/origins/origin policy,
  computer_use + macos/windows/bundle_ids/aumids, apps + app/
  tools/tool, windows, models + new_thread, marketplaces,
  auto_review, feedback, in_app_browser, features,
  allowed_permission_profiles, otel + sub-tables); all now
  error exactly.  computer_use.windows.exes binary_name is
  type-checked when present.
- allowed_approval_policies accepted the plain string
  "granular" and any granular table; AskForApproval requires
  the table variant with sandbox_approval/rules/
  mcp_elicitations booleans (skill_approval/
  request_permissions optional booleans).
- otel requirements were unvalidated: now deny_unknown_fields
  plus headers_helper/environment strings, nonzero-u64 refresh
  interval, log_* booleans, tool_result.max_bytes, exporter
  kinds (none/gateway/statsig/otlp-http/otlp-grpc with
  endpoint/protocol/headers/tls), span/resource attribute and
  tracestate string maps.  marketplaces.allowed_sources is a
  map upstream, not an array.

ococ overlap registration (registration only, no linking): the
deepened surfaces (typed requirements serde validation, otel
requirements, granular approval config) have no verified ococ
counterpart beyond topic-only overlaps registered in earlier
rounds; no reuse was available this round.

Build + tests green (TMPDIR in workspace, dune test -j 2,
separate build dir): config_test 241, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160, loader
92/92, misc 135/135, cloud 59/59, model-provider 47/47.
Remaining: 0 unregistered, 0 blocked.  Long tail, honestly:
compose_requirements still drops some invalid layers to empty
instead of erroring (pre-existing, outside this round's typed
validator surface); valid/decode_ok boolean helpers remain
where the exact value is already pinned by sibling assertions;
async transport / OAuth session manager / production-loader
timing stay with their owning tracks.

## Completeness deepening round 19 (2026-12-25)

Registry unchanged: 640/640 (upstream 147, requirements 160,
loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  No new file needed.

Closed round 18's long-tail item: compose_requirements no
longer silently defaults ill-typed layers.  Upstream
parse_layer_requirements (requirements_layers/layer.rs)
deserializes every layer as ConfigRequirementsToml (minus
model_providers fragments) before composition, and stack.rs
deserializes the merged regular TOML again; occx only checked
bool fields, allowed_approval_policies and marketplace source
rules per layer, and decode_requirements defaulted everything
else.  The full typed validator (validate_requirements_toml,
~970 lines) moved from
Codex_config_requirements_typed_surface into
Codex_config_requirements (typed surface keeps an alias, so
existing pins are unchanged) and now runs per layer in
prepare_requirements_layer and on the merged table in
compose_requirements.  The synthesized network /
permissions.network mirrors are stripped before the composed
validation, matching upstream's merged regular TOML (network
is domain-composed separately; an empty mirror would
otherwise trip the shared-table rename error).

Production fixes from the deepened pins:
- Ill-typed requirements fields (string/enum/list/table
  shapes, granular approval missing fields, otel unknown
  fields, duplicate features/feature_requirements alias,
  workspace_announcements, models/windows/feedback/auto_review
  typing, ...) now fail composition naming the layer, even
  when a higher layer overrides the field; unknown top-level
  keys stay ignored.
- Enterprise local-only auth fields are stripped before the
  per-layer deserialize (strip_cloud_auth_requirements order),
  so an ill-typed allowed_login_methods /
  cli_auth_credentials_store / chatgpt_base_url in a cloud
  layer is ignored instead of failing composition.
- Compose error messages now match the typed validator
  exactly (allow_local, allowed_approval_policies entry type,
  marketplace unknown field context).

Pins deepened inside existing checks: parse_error_names_layer
gained a 15-case exact compose-error matrix plus
higher-layer-does-not-rescue and unknown-key-ignored pins;
allow_local_rejects_non_boolean_requirements gained the
enterprise strip-before-validate pins.

ococ overlap registration (registration only, no linking):
typed requirements validation / composition error semantics
have no verified ococ counterpart beyond topic-only overlaps
registered in earlier rounds; no reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2
--force, separate build dir): config_test 241, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.  Long tail,
honestly: hooks/mcp_servers/plugins/rules/gateway/
config_server/network nested shapes still validate through
their domain composers rather than the typed validator;
valid/decode_ok boolean helpers remain where the exact value
is already pinned by sibling assertions; async transport /
OAuth session manager / production-loader timing stay with
their owning tracks.

## Completeness deepening round 20 (2026-12-25)

Registry unchanged: 640/640 (upstream 147, requirements 160,
loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  No new file needed.

Closed round 19's long-tail item: hooks / mcp_servers / plugins /
rules / gateway / config_server / network nested shapes now
validate through the typed validator (`validate_requirements_toml`)
instead of falling through to their domain composers, which
silently dropped ill-typed fields.  89 exact pins deepened inside
existing checks (75 exact-error + 14 exact-accept across the
managed-hooks, network-alias, mcp-requirements, empty-prefix-rules,
gateway-enrollment and parse-error-names-layer checks).

Production fixes from the deepened pins:
- network (network_proxy / experimental_network /
  permissions.network): non-boolean flags, out-of-u16 or
  non-integer http/socks ports, non-allow/deny domain and
  unix-socket permission values, non-string review/legacy lists,
  and ill-typed header_injections (missing host/methods/
  path_prefixes/headers, non-string header values) were dropped
  to None by decode_network_requirements; all now fail their own
  layer exactly, with the two legacy-combination errors verbatim.
- hooks: scalar hooks/managed_dir/windows_managed_dir, non-list
  events, non-string matcher, and HookHandlerConfig shape errors
  (unknown/missing type, missing command/server/tool, negative
  timeout/additionalContextLimit, unknown onFailure, duplicate
  commandWindows/command_windows alias, non-table mcp_tool input)
  were ignored by the hooks composer; all now error exactly.
  Unknown hook keys stay ignored (flatten), prompt/agent handlers
  stay field-free.
- mcp_servers / plugins: scalar maps/entries, missing identity,
  identity with neither command nor url, command-matcher
  missing/ill-typed executable/args and unknown fields, and
  value-matcher unknown match kind / missing value/expression /
  unknown fields now error exactly.  Untagged order preserved:
  exact command/url strings win and ignore extra keys; a regex
  expression is only a string at deserialize time (compile
  failures stay with loader-side validation naming the server).
- rules: scalar rules, missing prefix_rules (no serde default),
  missing/ill-typed pattern and pattern tokens, non-boolean
  canonical_matching, non-string justification, and unknown
  decision variants now error exactly.  Empty prefix_rules,
  missing decision and decision = "allow" stay deserialize-valid
  (to_policy errors, already pinned).
- gateway / config_server: the typed validator now applies the
  same deny_unknown_fields, required base_url, auth delivery +
  flattened OAuth, validated-base-url and reserved-name checks
  composition already surfaced, so direct validation and merged
  re-validation agree with per-layer composition wording.
- permissions and model_providers scalar shapes (and scalar
  provider entries in the merged/direct table; per-layer provider
  fragments stay exempt) now error instead of being ignored.

ococ overlap registration (registration only, no linking): typed
requirements nested-shape validation has no verified ococ
counterpart beyond topic-only overlaps registered in earlier
rounds; no reuse was available this round.

Build + tests green (TMPDIR in workspace, dune runtest -j 2
--force, separate build dir): config_test 241, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider 47/47.
Remaining: 0 unregistered, 0 blocked.  Long tail, honestly:
model_providers entries validate shape-only in the typed
validator (full ModelProviderInfo typing stays with the provider
composer / merged validation); permissions profile tables beyond
permissions.network still validate through their domain composer;
snake_case hook event spellings remain an occx read extension
(shape-checked, canonicalized by the composer); valid/decode_ok
boolean helpers remain where the exact value is already pinned by
sibling assertions; async transport / OAuth session manager /
production-loader timing stay with their owning tracks.

## Completeness deepening round 21 (2026-12-25)

Registry re-verified mechanically: 640/640 (upstream 147,
requirements 160, loader 92, misc 135, cloud 59, model-provider
47), every check name registered exactly once, no duplicates;
all 105 config .ml files are in the dune module list.
Remaining unregistered 0, blocked 0.  No new file.

Closed round 20's long-tail items: model_providers entries and
permissions profile tables now validate through the typed
validator (`validate_requirements_toml`) instead of shape-only /
domain-composer fall-through, which silently dropped ill-typed
fields.  65 exact pins deepened inside existing checks (59
exact-error + 6 exact-accept across the managed-permission-
profiles and provider-auth checks).

Production fixes from the deepened pins:
- permissions: scalar permissions/profile/workspace_roots/
  filesystem/network/credentials tables, non-string
  description/extends, non-boolean workspace_roots values,
  filesystem access values outside read/write/deny (legacy none
  alias and scoped tables included), negative
  glob_scan_max_depth, profile-network boolean/string/mode
  (limited/full) and domains/unix_sockets allow/deny typing,
  and shared filesystem deny_read non-list/non-string shapes
  were ignored; all now error exactly.  Unknown profile/
  network/credential/filesystem-constraint keys stay ignored
  (schemars-only deny upstream).
- mitm (profile network): version outside u8, hooks missing
  host/methods/path_prefixes/action, non-string-list
  schemes/methods/path_prefixes/action, ports outside u16,
  query/headers values that are not string lists, action
  unknown fields / non-string-list strip_request_headers, and
  injected-header unknown fields / non-string fields were
  ignored (only mitm/hook unknown keys were checked); all now
  error exactly.  aws_sigv4 / body_secret_substitution payloads
  are table-checked only (network-proxy secret-source shapes).
- credentials: mask_files typing, files non-list, and
  CredentialFileRule deny_unknown_fields with required
  path/url_prefixes and typed extract now error exactly, for
  both shared and per-profile tables.
- model_providers (merged table; per-layer fragments stay
  exempt as upstream): scalar provider entries, non-string
  name/base_url/catalog/usage/env/project/location/
  credential_file fields, non-boolean requires_openai_auth/
  supports_websockets/supports_standalone_web_search, negative
  or fractional u64 retry/timeout fields, wire_api outside
  responses (chat keeps the verbatim migration error), non-table
  or non-string-valued query_params/http_headers/
  env_http_headers, auth missing/non-string command, non-list
  args, zero timeout_ms (NonZeroU64), negative
  refresh_interval_ms, non-string cwd, aws profile/region
  typing and credential_export/auth_refresh command/args/
  nonzero-timeout shapes, capabilities booleans and
  remote_compaction outside unsupported/v2, and gateway_oauth
  untagged shapes (missing authorization_url/token_url/
  client_id, redirect_port outside u16, credentials_store
  outside keyring/file, unknown fields, credential_export
  nonzero timeout, delivery kind/unknown-field and
  openai_delivery kind errors) were dropped to defaults; all
  now error exactly.  Unknown provider/auth/aws/capabilities
  keys stay ignored (schemars-only deny; include_internal_
  metadata is serde-skipped), and missing command keeps the
  serde wording "missing field `command`".

ococ overlap registration (registration only, no linking):
typed requirements permissions-profile / model-provider
validation has no verified ococ counterpart beyond topic-only
overlaps registered in earlier rounds; no reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2
--force, separate build dir): config_test 241, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.  Long tail,
honestly: mitm aws_sigv4/body_secret_substitution payload
shapes and deny_read pattern validity validate through their
domain composers (layer facts); snake_case hook event
spellings remain an occx read extension; valid/decode_ok
boolean helpers remain where the exact value is already pinned
by sibling assertions; async transport / OAuth session manager
/ production-loader timing stay with their owning tracks.

## Completeness deepening round 22 (2026-12-25)

Registry re-verified mechanically: 640/640 (upstream 147,
requirements 160, loader 92, misc 135, cloud 59, model-provider
47), every check name registered exactly once, no duplicates.
Remaining unregistered 0, blocked 0.  No new file.

Closed round 21's long-tail item: mitm aws_sigv4 /
body_secret_substitution payload shapes.  36 exact pins deepened
inside existing checks (28 exact-error + 2 exact-accept in the
managed-permission-profiles check, 6 exact-error in the
keymap/hooks/realtime/mitm/idp check).

Production fixes from the deepened pins:
- requirements typed validator (`validate_mitm`): payloads were
  table-checked only, so ill-typed AwsSigV4Config /
  BodySecretSubstitutionConfig fields were dropped.  Now exact:
  deny_unknown_fields on both payloads and on
  BodySecretReplacement; required placeholder_access_key_id /
  region / service strings; required replacements list with
  required placeholder string; port u16 and max_body_bytes
  nonnegative (usize) on both payloads.
- ProxySecretSource (network-proxy externally tagged enum) now
  validates exactly in both paths: exactly one of env_var/file
  with a string payload; scalar sources, unknown variants,
  two-key and empty tables, and non-string payloads error
  (requirements context wording; config.toml decode via the new
  FSecretSource field check, replacing the FAny placeholders for
  access_key_id / secret_access_key / session_token / replacement
  secret).  Unknown body_secret_substitution / replacement keys
  also error in config.toml decode (only aws_sigv4 unknown keys
  were checked).
- validate_action_definitions now runs in the requirements
  typed validator too (upstream NetworkMitmToml custom
  Deserialize applies it in requirements.toml as well; only the
  loader/config path checked it): unsupported version != 2,
  scoped MITM actions/hooks without version = 2, empty action
  definitions, hooks selecting more than one AWS signing or
  body substitution action, and empty hook action lists error
  verbatim, in upstream order after shape validation.

ococ overlap registration (registration only, no linking):
mitm payload / secret-source validation has no verified ococ
counterpart beyond topic-only overlaps registered in earlier
rounds; no reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 241, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.  Long tail,
honestly: deny_read pattern validity still validates through
its domain composer (layer facts); ProxySecretSource /
AwsSigV4Config / BodySecretSubstitutionConfig runtime validate()
rules (placeholder charset/length, region/service charset,
port != 0, 16 MiB body cap, replacement count/overlap) run at
proxy compile time upstream, not deserialize, and stay with
the network-proxy owning track; snake_case hook event
spellings remain an occx read extension; valid/decode_ok
boolean helpers remain where the exact value is already pinned
by sibling assertions; async transport / OAuth session manager
/ production-loader timing stay with their owning tracks.

## Completeness deepening round 23 (2026-12-25)

Registry re-verified mechanically against upstream: 640/640
(upstream 147, requirements 160, loader 92, misc 135, cloud 59,
model-provider 47), every check name registered exactly once.
Upstream recount: 639 unique #[test]/#[tokio::test] fns across
config + cloud-config + model-provider-info + config-schema,
all registered, plus the rstest-parameterized helper
removed_settings_have_migration_hints = 640.  Remaining
unregistered 0, blocked 0.  No new file.

Closed round 22's long-tail item: deny_read pattern validity.
69 exact pins deepened inside existing checks (34 deny_read
from_input resolution/rejection, 12 typed-validator text
validity, 10 plain-[network] ignorance, 13 AbsolutePathBuf
field resolution).

Production fixes from the deepened pins:
- FilesystemDenyReadPattern::from_input now runs in
  prepare_requirements_layer instead of silent lexical
  resolution: literal patterns resolve against layer base /
  $HOME and must be glob-directory-clean (metacharacters
  introduced by base/home facts, and ] { } / backslash in the
  literal itself, reject with the UnsupportedConfigPath
  wording); glob patterns resolve only their literal directory
  prefix (split_glob_pattern, "." for a bare glob) and append
  the suffix verbatim; missing base/home facts fail the layer
  with the LegacyAppPathStringError wording ("path `x` is not
  absolute using POSIX path syntax", "cannot resolve
  home-relative path `~/x` without an executor home").
- The typed validator rejects fact-independent deny_read text
  violations at deserialize (NUL anywhere, glob-directory
  violations in an absolute literal or absolute glob prefix);
  relative spellings stay valid there and resolve in the
  composer.  sqlite_home/log_dir/model_catalog_json NUL
  spellings reject likewise.
- AbsolutePathBuf requirements fields (sqlite_home, log_dir,
  model_catalog_json) deserialize through path_context::resolve:
  relative spellings without a layer base fail the layer
  instead of passing through unresolved; home-relative
  spellings resolve against $HOME; glob characters in a
  literal path remain ordinary characters.
- A plain [network] table is an unknown top-level key (serde
  rename = "network_proxy", alias = "experimental_network"):
  the typed validator no longer validates it as network
  requirements, and composition drops it instead of letting it
  pose as the synthesized [network] mirror / network
  requirements view.

ococ overlap registration (registration only, no linking):
deny_read pattern validation, AbsolutePathBuf layer resolution
and requirements network-alias handling have no verified ococ
counterpart beyond topic-only overlaps registered in earlier
rounds; no reuse was available this round.

Build + tests green (TMPDIR in workspace, dune runtest -j 2
--force, separate build dir): config_test 241, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.  Long tail,
honestly: Windows-convention deny_read resolution stays with
the supplied-facts modules (filesystem_constraints /
loader_state_surface); the native compose path is POSIX, as
upstream native resolution is on this host; HOME="" is treated
as no home; valid/decode_ok boolean helpers remain where the
exact value is already pinned by sibling assertions; async
transport / OAuth session manager / production-loader timing
stay with their owning tracks.

## Completeness deepening round 24 (2026-12-25)

Registry re-verified mechanically: 640/640 (upstream 147,
requirements 160, loader 92, misc 135, cloud 59, model-provider
47).  Remaining unregistered 0, blocked 0.  No new file.

Closed round 23's long-tail item: snake_case hook event
spellings.  63 exact pins deepened inside existing checks (30
requirements snake-event validator/composer pins, 25 hook
handler / hooks-file JSON null + duplicate-field pins, 8
config.toml [hooks] decode pins).

Production fixes from the deepened pins:
- HookEventsToml fields are PascalCase serde renames only
  (protocol hooks.rs); the requirements typed validator
  shape-checked snake_case spellings and the hooks composer
  canonicalized them into composed requirements.  Both now drop
  them as unknown flatten keys: ill-typed snake events no longer
  fail a layer, well-typed ones no longer compose, and a
  snake-only hooks table composes to absent (managed_dir still
  composes, PascalCase siblings still append high-to-low).
- config.toml [hooks] decode: mcp_tool input was unchecked
  (scalar/array/string accepted); deserialize_mcp_tool_input
  requires a map, so non-table input now errors at the hooks
  flatten path.  commandWindows + command_windows together now
  error duplicate field `commandWindows` (before the
  missing-command check, as serde reports it during the map).
  FHookEvents likewise ignores unknown keys instead of
  shape-checking every key as an event.
- Hook handler / hooks-file JSON decode: only Option fields
  accept JSON null.  Plain bool fields (async,
  includeWorkspaceRoots), Vec fields (event groups, matcher
  hooks), required Strings (command/server/tool) and the
  HooksFile hooks table now reject null exactly instead of
  defaulting; commandWindows + command_windows together are a
  duplicate-field error even when one is null; a non-string
  handler type is a type error, not missing-field.

ococ overlap registration (registration only, no linking): hook
event naming / handler null and duplicate-field semantics have
no verified ococ counterpart beyond topic-only overlaps
registered in earlier rounds; no reuse was available this round.

Build + tests green (TMPDIR in workspace, dune runtest -j 2
--force, separate build dir): config_test 241, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.  Long tail,
honestly: Windows-convention deny_read resolution stays with
the supplied-facts modules; HOME="" is treated as no home;
valid/decode_ok boolean helpers remain where the exact value is
already pinned by sibling assertions; async transport / OAuth
session manager / production-loader timing stay with their
owning tracks.

## Completeness deepening round 25 (2026-12-25)

Registry re-verified mechanically: 640/640 (upstream 147,
requirements 160, loader 92, misc 135, cloud 59, model-provider
47); upstream recount 636 #[test]/#[tokio::test] fns across
config + cloud-config + model-provider-info + config-schema,
all registered, plus 4 test_case/rstest-only registrations.
Remaining unregistered 0, blocked 0.  No new file.

Cluster: serde field-alias exactness (AgentsToml.max_threads,
MemoriesToml.no_memories_if_mcp_or_web_search, GhostSnapshotToml
ignore_untracked_files_over_bytes /
large_untracked_dir_warning_threshold), contrasted with the
key_aliases.rs merge spellings (those three minus ghost, plus
tui.whimsy).  63 exact pins deepened inside existing checks
(agents alias ill-typed matrix + duplicate order semantics,
merge canonical-wins both orders / whimsy scalar-effects drop /
ghost non-normalization, memories+ghost alias ill-typed and
duplicate matrices, strict unknown-field alias acceptance vs
whimsy rejection, origins canonical attribution).

Production fixes from the deepened pins:
- config.toml decode: memories/ghost alias values were unknown
  keys, so ill-typed alias values were silently dropped; they
  now type-check at the canonical path, as agents.max_threads
  already did.  Alias + canonical in one table now errors
  duplicate field `canonical` at the struct path in direct
  (strict per-layer) decode, in document order: duplicate is
  raised before the second value is type-checked, an ill-typed
  first value errors first.  The merged loader path is
  unchanged for the three key aliases (normalize removes the
  legacy spelling, canonical wins); ghost aliases are not key
  aliases, so merged ghost dual-spelling still duplicates.
- strict unknown-field diagnostics: alias keys were reported
  unknown (inventory carries canonical names only); serde_ignored
  consumes aliases, so agents/memories/ghost alias keys are now
  known.  tui.whimsy stays unknown (merge spelling only, not a
  Tui field).
- origins canonical attribution: tui.whimsy now attributes to
  tui.effects.starfield (origins come from normalized layer
  values); ghost alias origins keep the alias spelling.

ococ overlap registration (registration only, no linking):
serde alias / duplicate-field semantics have no verified ococ
counterpart beyond topic-only overlaps registered in earlier
rounds; no reuse was available this round.

Verification this round: parse-checked only
(ocamlc -stop-after parsing on the five touched files); dune
not run per round instructions, coordinator to run the suite.
Remaining: 0 unregistered, 0 blocked.  Long tail, honestly:
Windows-convention deny_read resolution stays with the
supplied-facts modules; HOME="" is treated as no home;
valid/decode_ok boolean helpers remain where the exact value is
already pinned by sibling assertions; async transport / OAuth
session manager / production-loader timing stay with their
owning tracks.

## Completeness deepening round 26 (2026-12-25)

Registry unchanged: 640/640 (upstream 147, requirements 160,
loader 92, misc 135, cloud 59, model-provider 47); no new check
names, remaining unregistered 0, blocked 0.  No new file.

Cluster: serde present-field error precedence over
missing-required (cfg-290's rule, remaining arms).  67 exact pins
deepened inside existing checks (33 config.toml decode pins in
the pass16 check, 34 requirements typed-validator pins in the
managed-permission-profiles check).

Production fixes from the deepened pins:
- config.toml decode: granular approval reported missing
  sandbox_approval/rules/mcp_elicitations before ill-typed
  present fields; present fields now decode in document order
  first (unknown keys still ignored).  Provider auth,
  credential_export/auth_refresh and gateway_oauth likewise
  reported missing command / authorization_url / token_url /
  client_id before ill-typed args/timeout/cwd/scopes/
  redirect_port; present fields now error first, missing is
  reported in declaration order.
- McpServerEnvVar is untagged + deny_unknown_fields upstream:
  {source} without name, non-string name/source, unknown keys
  and non-string scalars were accepted or reported as missing
  field `name`; all now fail as data-did-not-match-any-variant
  of untagged enum McpServerEnvVar.
- ThreadStoreToml (internally tagged): in_memory without id
  loaded, and a non-string id was unchecked; both now error at
  the parent path.  local / in_memory extra keys stay ignored,
  unknown type keeps the variant list.
- Hook handlers (config.toml): missing command/server/tool was
  reported before ill-typed timeout/onFailure/input and before
  the commandWindows duplicate; present-field and duplicate
  errors now win, with command_windows canonicalized as a serde
  alias so duplicate-vs-type order follows document order.
- Flatten-buffered required tables (mitm hooks/actions,
  credential files, injected headers) and FRequiredTable
  reported missing-required before present-field errors, unlike
  their non-flat arms; both now check present fields first.
- Requirements typed validator: otel exporter, gateway,
  config_server, hook handlers, mcp command matcher, network
  header_injections, credential files, aws_sigv4 /
  body_secret_substitution / replacements, mitm hooks, provider
  auth, credential-export command configs, gateway_oauth,
  granular approval policies and remote_sandbox_config all
  reported missing-required before ill-typed present fields;
  present fields now error first and missing fields report in
  declaration order.  App tool analytics_result_source now
  reports an unknown format variant before the missing
  format/type tail.

ococ overlap registration (registration only, no linking):
serde missing-field precedence / untagged env-var shape /
thread-store id have no verified ococ counterpart beyond
topic-only overlaps registered in earlier rounds; no reuse was
available this round.

Verification this round: parse-checked only
(ocamlc -stop-after parsing on the four touched files); dune
not run per round instructions, coordinator to run the suite.
Remaining: 0 unregistered, 0 blocked.  Long tail, honestly:
requirements validators still check present fields in hardcoded
field order rather than document order (only missing-required
moved to the end); internally-tagged missing-tag / unknown-tag
still win over buffered content errors, as upstream;
Windows-convention deny_read resolution stays with the
supplied-facts modules; HOME="" is treated as no home;
valid/decode_ok boolean helpers remain where the exact value is
already pinned by sibling assertions; async transport / OAuth
session manager / production-loader timing stay with their
owning tracks.

## Completeness deepening round 27 (2026-12-25)

Registry unchanged: 640/640 (upstream 147, requirements 160,
loader 92, misc 135, cloud 59, model-provider 47); no new check
names, remaining unregistered 0, blocked 0.  No new file.

Cluster: serde present-field error order is document order
(round 26's long-tail item).  133 exact pins deepened inside the
managed-permission-profiles check, mostly swapped pairs of
ill-typed fields pinning the first in the document.

Production fixes from the deepened pins:
- Requirements typed validator: nested validators checked
  present fields in hardcoded field order and unknown fields
  (deny_unknown_fields) unconditionally first.  All nested
  validators now run per-field checks in document order via
  validate_fields_in_document_order, with the unknown-field
  error at its own position: application (+network/storage),
  browser/computer use, apps (+analytics result source),
  windows, models, marketplaces, otel (+exporter body/tls),
  gateway, hook handlers, hooks, mcp matchers, rules, network
  requirements (+header injections), credential permissions,
  aws_sigv4 / body_secret_substitution (+replacements), mitm
  (version/hooks/actions, hook/action/injected-header fields),
  profile network, permission profiles, command configs,
  gateway delivery / openai delivery / gateway_oauth, model
  providers (+auth/aws/capabilities), granular approval,
  auto_review, remote_sandbox_config.  Missing-required and
  post-deserialize semantic checks stay in the tail.
- Flatten carriers follow serde buffering: hooks events
  (HookEventsToml flatten) and permission profiles
  (PermissionsRequirementsToml flatten) are processed after the
  direct fields (managed_dir / windows_managed_dir; shared
  filesystem/network/credentials) however the document
  interleaves them, and in document order among themselves.
  The shared-table reservation/rename checks moved from a
  whole-table pre-check into the permissions validator at the
  shared table's position: filesystem reservation after the raw
  table (deny_read) deserializes, network/credentials rename
  before typed validation of the captured table, scalar shared
  tables are type errors.  Mitm unknown-field bare wording
  preserved.
- Top-level alias duplicates (network_proxy /
  experimental_network, features / feature_requirements) error
  when the second spelling is encountered, not before the whole
  table; the first spelling type-checks, the second value does
  not.  Hook commandWindows/command_windows duplicate likewise
  errors at the second spelling, after the first type-checks.
- Application network domains: permission values type-check in
  document order during raw deserialize; domain-name validity
  and duplicate-after-normalization then run over the BTreeMap
  (sorted by original spelling).  Scalar application.storage /
  domains tables are type errors instead of empty tables.
- Network combination errors (domains/legacy, unix_sockets/
  legacy) are custom-Deserialize tail checks: they now run
  after the whole raw struct, header_injections included.
- Analytics result source format/type and gateway delivery
  name/kind ill-typed values are type errors, not
  missing-field / requires-format-and-type.

ococ overlap registration (registration only, no linking):
serde document-order / flatten-buffering error precedence has
no verified ococ counterpart beyond topic-only overlaps
registered in earlier rounds; no reuse was available this round.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 241, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.  Long tail,
honestly: config.toml decode field order was aligned in
earlier rounds only where pinned; untagged-enum variant
selection (gateway_oauth, mcp identity) still reports the
chosen variant's errors in document order rather than
did-not-match-any-variant; BTreeMap-valued fields other than
application domains have no post-deserialize semantic pass to
order; Windows-convention deny_read resolution stays with the
supplied-facts modules; HOME="" is treated as no home;
valid/decode_ok boolean helpers remain where the exact value is
already pinned by sibling assertions; async transport / OAuth
session manager / production-loader timing stay with their
owning tracks.

## Completeness deepening round 28 (2026-12-25)

Registry unchanged: 640/640 (upstream 147, requirements 160,
loader 92, misc 135, cloud 59, model-provider 47); one new
config_test check name, remaining unregistered 0, blocked 0.
No new file.

Cluster: config.toml decode error order (round 27's long-tail
item).  87 exact pins deepened in one new check, mostly swapped
pairs of ill-typed fields pinning the first error (path +
message).

Production fixes from the deepened pins:
- Typed decoders checked present fields in hardcoded field
  order: decode_mcp_server (incl. oauth and per-tool tables),
  decode_model_provider (incl. auth / aws / credential_export /
  gateway_oauth / capabilities), decode_sandbox_workspace_write,
  decode_history and decode_shell_environment_policy now
  pre-check present fields in document order with the same
  wording; missing-required and semantic tails (TryFrom,
  provider validate, shell mix/duplicate-case) stay last.
- Custom Deserialize conversions fire at their field position:
  tool_timeout_sec's option_duration_secs duration error and
  wire_api's chat-removal guidance / unknown variant beat
  ill-typed fields after them and lose to ill-typed fields
  before them (startup_timeout_sec stays plain f64, its
  conversion is TryFrom tail).  Shell filter enum values
  likewise error at the filters position, before the custom
  mix-with-legacy and duplicate-case tail checks.
- #[serde(flatten)] carriers are buffered after direct fields
  however the document interleaves them, in document order
  among themselves: FeaturesToml bool toggles after
  tool_registry/structured keys, AgentsToml roles after known
  scalar fields, AppsConfigToml per-app entries after
  _default, HooksToml events after state, Tui notification
  settings after direct tui fields, and
  FilesystemPermissionsToml permission entries after
  glob_scan_max_depth.
- PluginsConfigToml _default was checked as a PluginConfig
  entry at the flatten path; it is the direct
  PluginsDefaultConfig field (only `enabled`, full
  plugins._default path, unknown keys ignored), checked
  before the buffered per-plugin entries.

ococ overlap registration (registration only, no linking):
serde document-order / flatten-buffering error precedence in
config.toml decode has no verified ococ counterpart beyond
topic-only overlaps registered in earlier rounds; no reuse was
available this round.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 242, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.  Long tail,
honestly: untagged-enum variant selection (gateway_oauth,
mcp identity) still reports the chosen variant's errors in
document order rather than did-not-match-any-variant;
gateway_oauth delivery/credentials_store and other
unchecked sub-fields stay unchecked in this decoder;
BTreeMap-valued fields other than application domains have
no post-deserialize semantic pass to order;
Windows-convention deny_read resolution stays with the
supplied-facts modules; HOME="" is treated as no home;
valid/decode_ok boolean helpers remain where the exact value
is already pinned by sibling assertions; async transport /
OAuth session manager / production-loader timing stay with
their owning tracks.

## Completeness deepening round 29 (2026-12-25)

Registry unchanged: 640/640 (upstream 147, requirements 160,
loader 92, misc 135, cloud 59, model-provider 47); one new
config_test check name, remaining unregistered 0, blocked 0.
No new file.

Cluster: GatewayOAuthConfig untagged exactness (round 28's
long-tail item; gateway_oauth.rs).  83 exact pins deepened in
one new check (45 config.toml tables matching neither variant,
8 valid config.toml tables, 6 scalar/document-order pins, 16
provider-decoder rejections, 4 provider-decoder exact values,
4 requirements-validator accept-set pins), plus 7 round 26/28
gateway pins updated from field-level errors to the untagged
expecting error.

Production fixes from the deepened pins:
- config.toml decode reported the chosen variant's field
  errors (scopes/redirect_port/unknown-field at their own
  paths) and left delivery, openai_delivery and
  credentials_store unchecked, and ignored unknown/OAuth keys
  beside credential_export.  It now tries the OAuth settings
  variant (deny_unknown_fields, authorization_url/token_url/
  client_id required, u16 redirect_port, keyring/file
  credentials_store) then the credential_export variant
  (deny_unknown_fields), with delivery/openai_delivery
  internally tagged on kind with deny_unknown_fields in both;
  a table matching neither reports the expecting message
  ("choose one gateway credential source: ...") at the
  gateway_oauth path, a non-table reports invalid type against
  that message, and the error still fires at the field's
  document position among provider fields.
- Provider decode (decode_gateway_oauth) likewise: unknown
  keys in either arm, a bogus credentials_store (previously
  silently Keyring), out-of-range/ill-typed redirect_port,
  ill-typed scopes elements, delivery/openai_delivery shape
  (missing/unknown kind, cookie scheme, unknown fields) and
  credential_export timeout_ms = 0/negative (NonZeroU64) all
  matched a variant before; all now report the bare expecting
  message.  Unknown keys inside credential_export stay
  accepted (no serde deny_unknown_fields there), and the
  direct gateway.auth delivery decoder keeps its field-level
  wording.
- Requirements validator: openai_delivery without kind was
  accepted (name-only table); OpenAiDelivery is internally
  tagged, so kind is now required in both gateway arms, with
  the validator's field-level wording and accept set otherwise
  unchanged.

ococ overlap registration (registration only, no linking):
gateway OAuth untagged/delivery semantics have no verified
ococ counterpart beyond topic-only overlaps registered in
earlier rounds; no reuse was available this round.

Build + tests green (TMPDIR in workspace, dune build -j 2,
separate build dir): config_test 243, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.  Long tail,
honestly: mcp identity untagged variant selection still
reports the chosen variant's errors in document order rather
than did-not-match-any-variant; BTreeMap-valued fields other
than application domains have no post-deserialize semantic
pass to order; Windows-convention deny_read resolution stays
with the supplied-facts modules; HOME="" is treated as no
home; valid/decode_ok boolean helpers remain where the exact
value is already pinned by sibling assertions; async
transport / OAuth session manager / production-loader timing
stay with their owning tracks.

## Completeness deepening round 30 (2026-12-25)

Registry re-verified mechanically and independently: upstream
config + cloud-config + model-provider-info + config-schema
carry 637 #[test]/#[tokio::test] fns plus 3 test_case-only fns
(otel_requirements_project_exact_values_and_lock_only_managed_map_entries,
single_or_empty_web_search_allowlist,
removed_settings_have_migration_hints) = 640, and the six
unit-surface files register exactly those 640 names once each
(upstream 147, requirements 160, loader 92, misc 135, cloud
59, model-provider 47); remaining unregistered 0, blocked 0.
One new config_test check name.  No new file.

Cluster: McpServerRequirement identity untagged exactness
(round 29's long-tail item; protocol mcp_policy.rs).  86 exact
pins deepened in one new check (20 typed-decode exact values /
variant precedence, 42 typed-decode no-variant rejections, 10
requirements-validator accept-set pins, 14 validator
field-wording rejections).

Production fixes from the deepened pins:
- Typed decode (decode_mcp_identity) required the identity
  table to carry exactly one key, so a legacy string identity
  with any sibling (unknown key, the other key in any shape,
  even a well-formed matcher table) was rejected, and
  command+url strings errored instead of resolving.  It now
  follows the untagged order: Exact first (Command{command:
  String} then Url{url: String}, neither deny_unknown_fields,
  so command wins over url and either string wins over every
  sibling), then the deny-unknown command matcher, then the
  deny-unknown url value matcher.
- Requirements validator (validate_mcp_server_requirement,
  shared by mcp_servers and plugins.*.mcp_servers) accepted a
  matcher table with sibling keys (unknown key, the other
  matcher table, an ill-typed command beside a url matcher)
  because it dispatched on whichever of command/url was a
  table and ignored the rest.  Matcher identities now require
  the single key; a sibling reports unknown field at the
  identity path, keeping the validator's field-level wording
  and the same accept set as upstream deserialize.  Exact
  string identities with siblings stay accepted, and a regex
  expression stays a plain string at deserialize time.

ococ overlap registration (registration only, no linking):
mcp identity/matcher untagged semantics have no verified ococ
counterpart beyond topic-only overlaps registered in earlier
rounds; no reuse was available this round.

Build + tests green (TMPDIR in workspace, dune build -j 2 +
dune runtest -j 2 occx/lib/config): config_test 244, upstream
147 (146 consistent / 1 drift / 0 blocked), requirements
160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: the typed decoder and requirements
validator keep their field-level wording for a no-variant
identity instead of serde's bare did-not-match-any-variant
message (accept set is exact); typed regex-matcher decode
still rejects an uncompilable expression at decode time where
upstream rejects it in loader-side validation naming the
server (validate_mcp_requirements wraps it with the same
server/source wording, reason text differs); BTreeMap-valued
fields other than application domains have no
post-deserialize semantic pass to order; Windows-convention
deny_read resolution stays with the supplied-facts modules;
HOME="" is treated as no home; valid/decode_ok boolean
helpers remain where the exact value is already pinned by
sibling assertions; async transport / OAuth session manager /
production-loader timing stay with their owning tracks.

## Completeness deepening round 31 (2026-12-25)

Registry unchanged: 640/640 (upstream 147, requirements 160,
loader 92, misc 135, cloud 59, model-provider 47); one new
config_test check name, remaining unregistered 0, blocked 0.
No new file.

Cluster: mcp identity serde wording + regex-matcher loader
validation + BTreeMap iteration order (round 30's long-tail
items; protocol mcp_policy.rs, config mcp_requirements.rs,
config_requirements.rs validate_mcp_server_requirements).
88 exact pins deepened in one new check (23 no-variant decode
shapes, 10 uncompilable-regex decode accepts, 15 loader
validation exact wordings incl. 3 source spellings, 6
no-regex-to-compile accepts, 10 BTreeMap order pins, 18
regex_lite matcher semantics, 6 non-table requirement), plus
round 30's 38 no-variant pins, 2 requirements-unit regex
pins and 2 requirements-unit unknown-field pins updated to the exact wording, and the later-alternative
pin restored to the upstream `|` spelling.

Production fixes from the deepened pins:
- Typed decode (decode_mcp_identity) reported field-level
  reasons (unknown field / matcher requires / invalid matcher /
  exactly-one) for a no-variant identity; serde's untagged
  RawMcpServerIdentity buffers and discards every inner error,
  so all no-variant shapes now report the bare "data did not
  match any variant of untagged enum RawMcpServerIdentity".
  Missing identity stays missing-field; a non-table requirement
  is invalid type against struct RawMcpServerRequirement.
- Regex compilability was a decode error with a bare
  "invalid regex `..`" reason (Str-based validity); upstream
  deserialize accepts any expression string and loader-side
  validate_mcp_server_requirements compiles it.  Decode now
  accepts, and validate_mcp_requirements reports the regex_lite
  Display verbatim ("invalid regex `..`: regex parse error:
  ..."), the cannot-be-used-for-full-value-matching wrap
  failure, the command-args index wrapper, and the
  server/plugin + source ConstraintError wrapper, delegating
  to Codex_config_mcp's regex_lite engine.
- validate_mcp_requirements iterated document order;
  mcp_servers and plugins are BTreeMaps upstream, so servers
  and plugins now iterate sorted by name (byte order),
  top-level before plugins.
- matcher_matches used OCaml Str (so `\|` alternation, `\d`
  literal, backreferences rejected); it now delegates to the
  regex_lite full-value matcher (\A(?:..)\z).

ococ overlap registration (registration only, no linking):
mcp identity wording / regex loader validation / BTreeMap
order have no verified ococ counterpart beyond topic-only
overlaps registered in earlier rounds; no reuse was available
this round (the regex_lite engine reused is occx's own
Codex_config_mcp).

Build + tests green (TMPDIR in workspace, dune runtest -j 1,
separate build dir): config_test 245, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.  Long tail,
honestly: the requirements validator keeps its field-level
wording for a no-variant identity instead of serde's bare
did-not-match-any-variant message (accept set exact; the
typed decoder now matches serde); validate_mcp_requirements
still wraps decode shape failures in the server/source
ConstraintError where upstream fails earlier at deserialize;
BTreeMap-valued fields other than application domains and
mcp_servers/plugins have no post-deserialize semantic pass to
order; Windows-convention deny_read resolution stays with the
supplied-facts modules; HOME="" is treated as no home;
valid/decode_ok boolean helpers remain where the exact value
is already pinned by sibling assertions; async transport /
OAuth session manager / production-loader timing stay with
their owning tracks.

## Completeness deepening round 32 (2026-12-25)

Registry re-verified mechanically against upstream
(config + cloud-config + model-provider-info + config-schema):
639 #[test]/#[tokio::test] fns + 1 test_case
(removed_settings_have_migration_hints) = 640, and the six
unit-surface files register exactly those 640 names once each
(upstream 147, requirements 160, loader 92, misc 135, cloud 59,
model-provider 47); remaining unregistered 0, blocked 0.
One new config_test check name.  No new file.

Cluster: mcp requirements deserialize wording + phase order
(round 31's long-tail items; protocol mcp_policy.rs, config
config_requirements.rs validate_mcp_server_requirements /
TryFrom).  69 new exact pins in one new check (24 validator
container/struct/identity wordings across value types, 8
validator document-order first-error pins, 13 loader
deserialize failures bare and unwrapped incl. 3 non-table
document shapes, 10 whole-document-deserialize-before-regex
phase pins, 8 loader ignored-key/exact-identity accepts, 6
validator regex-is-a-string accepts), plus 39 existing pins
updated to the exact wording (14 round-30 validator pins, 25
requirements-unit pins incl. 5 document-order and 2
layer-naming pins).

Production fixes from the deepened pins:
- The requirements validator (validate_requirements_toml)
  reported field-level context wording for mcp shapes
  ("missing field `identity` in mcp_servers.docs",
  "unknown field `bogus` in ...identity.url",
  "invalid type for `mcp_servers`, expected a table"); serde
  reports the bare shapes, so it now emits exactly:
  BTreeMap containers "invalid type: <type>, expected a map",
  a plugin "expected struct PluginMcpRequirements", a
  requirement "expected struct RawMcpServerRequirement",
  missing identity the bare missing-field error, and every
  no-variant identity (non-table identity, bad matcher
  tag/payload, unknown fields, missing executable/args,
  sibling keys beside a matcher table) the bare
  did-not-match-any-variant message.  Entries check in
  document order, as serde encounters them filling the
  BTreeMap.
- Typed.validate_mcp_requirements wrapped decode shape
  failures in the server/source ConstraintError and silently
  accepted non-table mcp_servers/plugins/plugin shapes
  (entries_of a non-table is empty), interleaving decode and
  regex validation per server in sorted order.  It now runs
  two phases as upstream: deserialize the whole document
  first in document order (shape failures bare, never
  wrapped; unknown top-level/plugin keys ignored), then
  loader-side regex validation over the deserialized maps,
  sorted top-level before plugins, wrapped with server name
  + source.  A shape failure anywhere therefore beats a bad
  regex anywhere, and a non-table document is invalid type
  against struct ConfigRequirementsToml.

ococ overlap registration (registration only, no linking):
mcp deserialize wording / phase order have no verified ococ
counterpart beyond topic-only overlaps registered in earlier
rounds; no reuse was available this round.

Build + tests green (TMPDIR in workspace, dune runtest -j 1,
separate build dir): config_test 246, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.  Long tail,
honestly: invalid-type wordings carry the type only, not
serde's Unexpected value spelling ("integer `7`"), matching
the typed-surface convention pinned since round 31;
duplicate mcp_servers/plugins/identity keys in a
programmatically built raw table are not modeled as serde
duplicate-field errors (the TOML parser rejects them before
either validator runs); BTreeMap-valued fields other than
application domains and mcp_servers/plugins have no
post-deserialize semantic pass to order; Windows-convention
deny_read resolution stays with the supplied-facts modules;
HOME="" is treated as no home; valid/decode_ok boolean
helpers remain where the exact value is already pinned by
sibling assertions; async transport / OAuth session manager
/ production-loader timing stay with their owning tracks.

## Completeness deepening round 33 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  One new config_test check name.  No
new file.

Cluster: serde Unexpected value spelling (round 32's long-tail
item; serde::de::Unexpected Display as toml's deserializer
reports it, cf. upstream strict_config_tests "invalid type:
string \"wide\", expected i64" and cloud_config_layers_tests
"invalid type: integer `1`").  74 new exact pins in one new
check (32 unexpected-spelling matrix: integer bounds, Rust
Debug string escaping incl. control/Unicode, Rust f64 Display
incl. -0, 0.30000000000000004, 1e20 expanded, 1e-7, inf/NaN;
32 requirements-validator surfaces: gateway/config_server
struct, base_url, gateway auth, config_server oauth, mcp
containers, document, network, web_search; 6 config.toml
decoder; 4 typed loader), plus 51 existing pins updated from
bare type names to the exact spelling (37 config_test round
30-32, 12 requirements-unit, 2 upstream-unit).

Production fixes from the deepened pins:
- Requirements validator, typed mcp loader, gateway /
  config_server / network decoders and the web_search untagged
  decoder reported the bare type name ("invalid type: integer,
  expected struct RawMcpServerRequirement", "invalid type:
  float, expected a map"); serde reports the value.  All 25
  sites now use the new Codex_toml.unexpected: integer `7`,
  string "x", boolean `true`, floating point `1.5`, sequence,
  map (datetime keeps the config-decode convention of its
  string spelling).
- The config.toml decoder's unexpected used OCaml %S (non-ASCII
  escaped as \ddd) and %.15g floats (1e+20, 1e-07, truncated
  0.30000000000000004).  Codex_toml.unexpected implements Rust
  Debug string escaping (printable Unicode verbatim, \n \r \t
  \0 named, other controls \u{..}) and Rust f64 Display
  (shortest round-trip digits, never exponent notation, no
  trailing .0, -0/inf/-inf/NaN named); toml_types delegates.

ococ overlap registration (registration only, no linking):
serde Unexpected / Rust float-Display spelling has no verified
ococ counterpart (ococ lib/json.ml float rendering is a
different surface); no reuse was available this round.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 247, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.  Long tail,
honestly: other decoders (model_provider, mcp, permissions,
tui, extensions, path/shell-env, ema) still report bare type
names in their "invalid type: %s, expected ..." wordings, and
the requirements validator's field-level "invalid type for
`x`, expected ..." wordings carry no Unexpected value;
duplicate keys in a programmatically built raw table are not
modeled as serde duplicate-field errors; Rust Debug
grapheme-extend (combining mark) escaping and the datetime
Unexpected spelling follow the config-decode convention rather
than a verified toml-crate probe; BTreeMap-valued fields other
than application domains and mcp_servers/plugins have no
post-deserialize semantic pass to order; Windows-convention
deny_read resolution stays with the supplied-facts modules;
HOME="" is treated as no home; valid/decode_ok boolean helpers
remain where the exact value is already pinned by sibling
assertions; async transport / OAuth session manager /
production-loader timing stay with their owning tracks.

## Completeness deepening round 34 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  One new config_test check name.  No
new file.

Cluster: serde Unexpected value spelling in the remaining TOML
decoders (round 33's long-tail item).  70 new exact pins in one
new check (20 model_provider decode_provider, 4 gateway delivery
direct decode, 18 mcp decode_mcp_server, 7 mcp-ema / ema
authority, 2 permissions profile, 5 tui keymap, 4 extensions
hooks/application-network, 5 shell-environment-policy filter
config, 3 legacy profiles migration, 2 requirements
hostname_patterns), plus 5 existing pins updated from bare type
names to the exact spelling (1 config_test gateway_oauth,
3 requirements-unit hostname_patterns, 1 loader-unit shell-env
sequence element).

Production fixes from the deepened pins:
- model_provider (20 sites), mcp (19), permissions (1), tui (4),
  extensions (3), path/shell-env (5) and ema authority (3)
  reported the bare type name ("invalid type: integer, expected
  enum WireApi", "invalid type: string, expected struct
  McpServerConfig"); serde reports the value.  All 55 sites now
  use Codex_toml.unexpected; no T.type_name call remains in the
  config track.
- Two hardcoded wordings fixed the same way: the requirements
  validator's hostname_patterns ("invalid type: string, expected
  a sequence") now spells the string value, and the shell-env
  filter config's "invalid type: sequence element" now spells
  the first ill-typed element.

ococ overlap registration (registration only, no linking):
serde Unexpected spelling has no verified ococ counterpart
(round 33 registration stands); no reuse was available.

Build + tests green (TMPDIR in workspace, dune build/runtest
-j 2): config_test 248, upstream 147 (146 consistent / 1 drift /
0 blocked), requirements 160/160, loader 92/92, misc 135/135,
cloud 59/59, model-provider 47/47.  Remaining: 0 unregistered,
0 blocked.  Long tail, honestly: the requirements validator's
field-level "invalid type for `x`, expected ..." wordings carry
no Unexpected value; JSON-side decoders (cloud backend
fragments, plugin archive download, loader ModelsResponse)
still report "invalid type: expected ..." with no value
spelling; duplicate keys in a programmatically built raw table
are not modeled as serde duplicate-field errors; Rust Debug
grapheme-extend (combining mark) escaping and the datetime
Unexpected spelling follow the config-decode convention rather
than a verified toml-crate probe; BTreeMap-valued fields other
than application domains and mcp_servers/plugins have no
post-deserialize semantic pass to order; Windows-convention
deny_read resolution stays with the supplied-facts modules;
HOME="" is treated as no home; valid/decode_ok boolean helpers
remain where the exact value is already pinned by sibling
assertions; async transport / OAuth session manager /
production-loader timing stay with their owning tracks.

## Completeness deepening round 35 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  One new config_test check name.  No
new file.

Cluster: serde Unexpected value spelling on the JSON side
(round 34's long-tail item; rounds 33/34 did the TOML side).
74 new exact pins in one new check (45 cloud backend: fragment /
managed-layers / delivered / bundle / config-file / user-settings /
workspace-messages / voices / accounts decoders; 6 plugin archive
download; 8 JWT claims incl. exp i64; 12 hook handler config;
3 loader ModelsResponse), plus 12 existing misc hook pins updated
from "invalid type for key `x`, expected ..." to the exact
spelling.

Production fixes from the deepened pins:
- New Codex_config_cloud_bundle_delivery.json_unexpected (null =
  unit value, floats spelled by f64 value not raw token, strings
  Rust-Debug quoted) shared by cloud backend, plugin archive
  download, JWT claims (serde_unexpected_of_json now delegates;
  it spelled null "unit" and floats/strings raw) and loader
  ModelsResponse; hook handler config gets the same spelling over
  its own json_value (u64 above i64::MAX spells unsigned).
- Cloud backend field errors carried no expected type and no
  value ("invalid type for field `id`"); req/opt string, opt/
  default bool, default string and the messages/voices/
  commit_attribution_enabled arms now spell both.  The accounts
  arm is the exact untagged-enum wording (RawAccounts).
- Non-object input to a struct decoder was missing-field or a
  silent default (config-file response, user settings, workspace
  messages, accounts check all accepted e.g. `[]`/`null`); 14
  decoders now return the serde struct error with the upstream
  struct name (RawAccountsCheckResponse for accounts/check, whose
  public AccountsCheckResponse is not the Deserialize type).
- Hook onFailure / hooks-table / matcher-group arms named no
  expected type; now enum HookFailurePolicy / struct
  HookEventsToml / struct MatcherGroup.

ococ overlap registration (registration only, no linking):
serde Unexpected spelling has no verified ococ counterpart
(round 33 registration stands); the appserver track's params
unexpected helper is occx-internal, not ococ, and was not reused
across tracks.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune build/runtest
-j 2, separate build dir to avoid the shared lock): config_test
249, upstream 147 (146 consistent / 1 drift / 0 blocked),
requirements 160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: the requirements validator's field-level
"invalid type for `x`, expected ..." wordings carry no Unexpected
value; duplicate keys in a programmatically built raw table are
not modeled as serde duplicate-field errors; Rust Debug
grapheme-extend (combining mark) escaping and the datetime
Unexpected spelling follow the config-decode convention rather
than a verified toml-crate probe; BTreeMap-valued fields other
than application domains and mcp_servers/plugins have no
post-deserialize semantic pass to order; Windows-convention
deny_read resolution stays with the supplied-facts modules;
HOME="" is treated as no home; valid/decode_ok boolean helpers
remain where the exact value is already pinned by sibling
assertions; async transport / OAuth session manager /
production-loader timing stay with their owning tracks.

## Completeness deepening round 36 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  One new config_test check name.  No
new file.

Cluster: requirements-validator field-level Unexpected value
spelling (round 35's long-tail item; rounds 33-35 did the config
TOML/JSON sides).  70 new exact pins in one new check (top-level
bool/string/string-list/enum fields, otel/windows/models/
marketplaces/browser/computer/apps/hooks/gateway/rules/
application tables, remote-sandbox enum list, granular, and the
direct arms below), plus 216 existing pins in the requirements
and misc unit-surface files updated from "invalid type for `x`,
expected ..." to the exact spelling.

Production fixes from the deepened pins:
- New invalid_type / string_list_error helpers in
  codex_config_requirements.ml; the central validate_bool_field /
  validate_string_field / validate_string_list_field /
  validate_enum_list / require_table / unknown_variant helpers
  and the top-level bool/string/string-list arms now spell the
  value (T.unexpected) instead of naming only the field.
- A string-list field reports its first non-string element
  ("invalid type: integer `7`, expected a string for `x`"), as
  serde's Vec<String> does, not the whole sequence.
- Direct arms fixed the same way: features, browser_use bool
  fields and origin-policy persistent_approval, apps enabled,
  application.network.enabled / domains / storage (both the
  typed validator and validate_and_normalize_application_layer),
  in_app_browser import flag (both validators),
  workspace_announcements / remote_sandbox_config list arms,
  hostname_patterns, granular approval bools, otel string maps
  (span/resource/tracestate), models.new_thread reasoning
  effort.  Arms that carried no expected type at all
  (application.network.enabled, application.storage.*) now name
  a boolean / a string.

ococ overlap registration (registration only, no linking):
serde Unexpected spelling has no verified ococ counterpart
(round 33 registration stands).  No reuse was available.

Build + tests green (TMPDIR in workspace, dune build/runtest
-j 2, separate build dir to avoid the shared lock): config_test
250, upstream 147 (146 consistent / 1 drift / 0 blocked),
requirements 160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: 36 direct arms in codex_config_requirements
still report "invalid type for `x`, expected ..." with no
Unexpected value (network-proxy/permissions/hooks/rules/mcp/
marketplace/otel-exporter shapes), plus the guardian-policy,
loader-state and loader-blocked surfaces (10 arms) and the
typed-surface rules arms (2); duplicate keys in a
programmatically built raw table are not modeled as serde
duplicate-field errors; Rust Debug grapheme-extend (combining
mark) escaping and the datetime Unexpected spelling follow the
config-decode convention rather than a verified toml-crate
probe; BTreeMap-valued fields other than application domains
and mcp_servers/plugins have no post-deserialize semantic pass
to order; Windows-convention deny_read resolution stays with
the supplied-facts modules; HOME="" is treated as no home;
valid/decode_ok boolean helpers remain where the exact value is
already pinned by sibling assertions; async transport / OAuth
session manager / production-loader timing stay with their
owning tracks.

## Completeness deepening round 37 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  One new config_test check name.  No
new file.

Cluster: the remaining direct-arm Unexpected value spelling
(round 36's long-tail item; rounds 33-36 did the config TOML/JSON
sides and the validator's central helpers).  70 new exact pins in
one new check (9 browser/computer/apps/marketplaces/approval,
7 otel exporter/numeric, 7 hooks/rules, 5 network-proxy,
20 permissions/mitm/credentials, 6 model-provider maps/numeric,
10 loader-state tui, 6 guardian/typed/blocked), plus 59 existing
pins updated from "invalid type for `x`, expected ..." to the
exact spelling (50 requirements-unit, 5 misc, 4 upstream-unit).
No "invalid type for" wording remains in config production code.

Production fixes from the deepened pins:
- The last 37 requirements-validator arms now spell the value
  via invalid_type (browser extension request_headers, computer
  exes, apps approval_mode, analytics format, marketplaces
  allowed_sources, otel exporter endpoint/headers/fallback,
  refresh interval, tool_result max_bytes, hooks event/group
  lists, rules pattern/prefix_rules, network u16 ports and
  header injections, required-string / opt-u16 / string-map
  helpers, credential files, secret-source payload/exactly-one/
  non-table, replacements, mitm version/ports/query/headers/
  inject_request_headers, workspace_roots, glob_scan_max_depth,
  allowed_approval_policies list, allowed_permission_profiles),
  as do the compose-path approval-policy element, guardian
  auto_review policy/table (colon wording dropped), loader-state
  tui fields (new local invalid_type helper), loader-blocked
  memories struct arm and typed-surface decision/prefix_rules.
  Arms that named no expected type now name one (a list for
  request_headers/exes/allowed_approval_policies, a table for
  allowed_sources, a string for decision).
- Integer values outside the unsigned range are invalid-value,
  not invalid-type, as serde reports them: negative
  nonnegative-integer fields (hook timeout/additionalContextLimit,
  max_body_bytes, glob_scan_max_depth, otel max_bytes, provider
  retries/refresh), zero/negative nonzero-integer fields
  (timeout_ms) and max_conversation_width outside u16 now read
  "invalid value: integer `n`, expected ... for `path`";
  non-integer values keep invalid-type with the Unexpected
  spelling.
- Mitm hook query/headers string-list map values report their
  first non-string element (string_list_error), as serde's
  Vec<String> does, not the whole sequence.

ococ overlap registration (registration only, no linking):
serde Unexpected spelling has no verified ococ counterpart
(round 33 registration stands).  No reuse was available.

Build + tests green (TMPDIR in workspace, dune build -j 2,
separate build dir to avoid the shared lock): config_test 251,
upstream 147 (146 consistent / 1 drift / 0 blocked),
requirements 160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: duplicate keys in a programmatically built
raw table are not modeled as serde duplicate-field errors; Rust
Debug grapheme-extend (combining mark) escaping and the datetime
Unexpected spelling follow the config-decode convention rather
than a verified toml-crate probe; BTreeMap-valued fields other
than application domains and mcp_servers/plugins have no
post-deserialize semantic pass to order; Windows-convention
deny_read resolution stays with the supplied-facts modules;
HOME="" is treated as no home; valid/decode_ok boolean helpers
remain where the exact value is already pinned by sibling
assertions; async transport / OAuth session manager /
production-loader timing stay with their owning tracks.

## Completeness deepening round 38 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  One new config_test check name.  No
new file.

Cluster: Rust Debug string/bytes exactness (round 37's
grapheme-extend long-tail item).  75 new exact pins in one new
check (33 escape_debug_ext codepoint classes, 7 Bytes Debug,
8 Unexpected/decoder-error spellings, 27 Debug renderers).

Production fixes from the deepened pins:
- rust_debug_string (codex_toml) now escapes grapheme-extend
  codepoints as \u{..}, per char::escape_debug_ext with
  grapheme-extended escaping on and single-quote escaping off;
  the table is the Unicode 15.1.0 prop_graphemeextend already
  transcribed in Codex_config_unicode.  Combining marks, ZWNJ,
  variation selectors, tag chars and keycap sequences escape;
  ZWJ, NBSP, soft hyphen, U+2028, FEFF, private use and
  unassigned codepoints stay verbatim; Cc (incl. C1) and the
  named \n \r \t \0 spellings were already exact.  This flows
  into every serde Unexpected string spelling (rounds 33-37).
- The two byte-wise rust_debug_string copies (path_and_shell_env,
  requirements) delegate to the shared spelling; they kept C1
  controls and grapheme-extend verbatim.
- Every production %S (OCaml octal escaping of non-ASCII) became
  rust_debug_string: transport error body, cloud Client debug,
  doctor stdio command, duplicate-domain errors (extensions +
  requirements x2), RequestIdSummary debug, CachedStr debug,
  McpServerConfig debug, ModelProviderInfo / credential-export /
  auth / aws debug, plugin archive + validated bundle debug,
  NetworkHeaderInjectionToml debug, ManagedHooksRequirementsToml
  managed dirs, RequestHeaderToml debug, thread-config auth cwd
  error, HeaderMap debug names.  The one remaining %S is the
  HeaderValue value in header_map_debug20 (see long tail).
- Two byte-typed renderers were outright deviations, not just
  escaping: HeadTailBuffer head/tail are Vec<u8>/VecDeque<u8>
  upstream, so capped_buffer_debug now renders byte lists
  ([104, 105]) instead of quoted strings; EncodedJsonBody
  bytes/trace_bytes are bytes::Bytes, so encoded_json_debug now
  renders b"..." via new Codex_toml.rust_debug_bytes
  (ascii::escape_default per byte: both quotes escaped, \xNN
  for non-printable, no \0 spelling) instead of a bare quoted
  string.

ococ overlap registration (registration only, no linking):
ococ lib/unicode_norm.ml carries decomposition/case tables but
no grapheme-extend property table; the UCD table already in
Codex_config_unicode was reused.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir to avoid the shared lock; toolchain restored
from cache mid-round after another VM-layer disappearance):
config_test 252, upstream 147 (146 consistent / 1 drift /
0 blocked), requirements 160/160, loader 92/92, misc 135/135,
cloud 59/59, model-provider 47/47.  Remaining: 0 unregistered,
0 blocked.
Long tail, honestly: duplicate keys in a programmatically built
raw table are not modeled as serde duplicate-field errors; the
datetime Unexpected spelling follows the config-decode convention
rather than a verified toml-crate probe; BTreeMap-valued fields
other than application domains and mcp_servers/plugins have no
post-deserialize semantic pass to order; Windows-convention
deny_read resolution stays with the supplied-facts modules;
HOME="" is treated as no home; valid/decode_ok boolean helpers
remain where the exact value is already pinned by sibling
assertions; HeaderValue Debug quoting for obs-text bytes stays
%S pending an http-crate golden (names are exact); managed_hooks
debug renders the hooks field as TOML text, not the derived
HookEventsToml/MatcherGroup Debug struct; PathBuf Debug for
non-UTF8 paths (byte \xNN escapes) is not modeled -- the shared
spelling assumes valid UTF-8, as String fields guarantee; the
grapheme-extend table is Unicode 15.1.0 while the Rust std table
tracks its toolchain's Unicode version, so codepoints added
after 15.1 may differ; async transport / OAuth session manager /
production-loader timing stay with their owning tracks.

## Completeness deepening round 39 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  One new config_test check name.  No
new file.

Cluster: derived Debug for the hook surface + http-crate
HeaderValue Debug (round 38's two long-tail items).  39 new
exact pins in one new check (11 HeaderValue, 1 HeaderMap,
13 serde_json Value/Map, 2 HookFailurePolicy, 5 handler
variants, 2 MatcherGroup, 2 HookEventsToml, 3 managed-hooks),
plus the round-38 managed-hooks pin updated to the struct
spelling.

Production fixes from the deepened pins:
- ManagedHooksRequirementsToml Debug rendered the hooks field
  as TOML text (empty table gave "hooks:  }"); upstream hooks is
  Box<HookEventsToml> deriving Debug.  New本体化 renderers in
  codex_config_hook_handler_config: json_value_debug /
  json_map_debug (serde_json Value/Map/Number derived Debug,
  ryu spelling for f64 via ryu_format_finite, insertion order --
  preserve_order is unified on workspace-wide via tui),
  failure_policy_debug, handler_debug (Command/McpTool struct
  variants in declaration order, async field name, Prompt/Agent
  bare), matcher_group_debug, hook_events_debug (all 14 fields
  in declaration order, snake_case names -- serde renames do not
  apply to Debug), managed_hooks_debug.  The typed-surface
  managed_hooks_debug decodes the raw table and delegates;
  unknown flattened keys stay ignored, as upstream.
- HeaderValue Debug is the http crate's own quoting, not %S:
  sensitive renders as the bare word Sensitive, otherwise only
  the double quote is escaped -- backslash and HTAB stay
  verbatim, every non-visible-ASCII byte (obs-text included)
  becomes \xNN with lowercase hex and no zero padding.
  header_value_debug本体化 in codex_config_http_client_surface;
  header_map_debug20 uses it.  No production %S remains in
  config (only two comments naming the old deviation).
  RequestIdSummary Debug stays rust_debug_string: upstream it
  is debug_map over &str entries, not HeaderValue.

ococ overlap registration (registration only, no linking):
no verified ococ counterpart for hook derived Debug or
http-crate HeaderValue quoting.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir to avoid the shared lock): config_test 253,
upstream 147 (146 consistent / 1 drift / 0 blocked),
requirements 160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: duplicate keys in a programmatically built
raw table are not modeled as serde duplicate-field errors; the
datetime Unexpected spelling follows the config-decode convention
rather than a verified toml-crate probe; BTreeMap-valued fields
other than application domains and mcp_servers/plugins have no
post-deserialize semantic pass to order; Windows-convention
deny_read resolution stays with the supplied-facts modules;
HOME="" is treated as no home; valid/decode_ok boolean helpers
remain where the exact value is already pinned by sibling
assertions; PathBuf Debug for non-UTF8 paths (byte \xNN escapes)
is not modeled -- the shared spelling assumes valid UTF-8, as
String fields guarantee; the grapheme-extend table is Unicode
15.1.0 while the Rust std table tracks its toolchain's Unicode
version, so codepoints added after 15.1 may differ; serde_json
Number Debug for exponent-range f64 follows ryu_format_finite
rather than a fresh crate golden; async transport / OAuth
session manager / production-loader timing stay with their
owning tracks.

## Completeness deepening round 40 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  One new config_test check name.  No
new file.

Cluster: secrets sanitizer Unicode semantics
(secrets/src/sanitizer.rs, the feature_configs module's registered
byte-approximation long-tail item).  73 new exact pins in one new
check (42 redact_secrets, 31 redact_command_history).

Production fixes from the deepened pins:
- The sanitizer scanners approximated regex-crate \b/\w at byte
  level (every non-ASCII byte a word byte), \s as ASCII minus VT,
  (?i) as ASCII-only, and counted the assignment value repetition
  in bytes.  They now run over codepoints (strict UTF-8 decode,
  invalid bytes neither word nor space) with rl_is_word /
  rl_is_space / rl_fold from Codex_config_mcp: \w is Alphabetic +
  M + Nd + Pc + Join_Control (combining marks and ZWJ are word,
  symbols/NBSP are boundary neighbours), \s is White_Space (VT,
  NEL, NBSP, U+2028, U+3000 included) for the assignment
  separators, URL userinfo scheme/segment/tail and the
  split_whitespace gate, (?i) is Unicode simple case folding
  (Kelvin sign matches k, long s matches s, in keywords and in
  command-assignment [a-z] segments, advancing by the fold
  letter's byte width), and the secret-assignment value
  repetition counts chars, not bytes (7 CJK chars no longer
  redact, 8 do).  precision21_remaining_long_tail drops the
  sanitizer item.

ococ overlap registration (registration only, no linking):
no verified ococ counterpart for the secrets sanitizer or the
regex-crate Unicode classes; the in-track regex_lite tables were
reused.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune build/runtest
-j 2; waited out another track's build lock): config_test 254,
upstream 147 (146 consistent / 1 drift / 0 blocked),
requirements 160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: duplicate keys in a programmatically built
raw table are not modeled as serde duplicate-field errors; the
datetime Unexpected spelling follows the config-decode convention
rather than a verified toml-crate probe; BTreeMap-valued fields
other than application domains and mcp_servers/plugins have no
post-deserialize semantic pass to order; Windows-convention
deny_read resolution stays with the supplied-facts modules;
HOME="" is treated as no home; valid/decode_ok boolean helpers
remain where the exact value is already pinned by sibling
assertions; PathBuf Debug for non-UTF8 paths (byte \xNN escapes)
is not modeled -- the shared spelling assumes valid UTF-8, as
String fields guarantee; the grapheme-extend table is Unicode
15.1.0 while the Rust std table tracks its toolchain's Unicode
version, so codepoints added after 15.1 may differ; serde_json
Number Debug for exponent-range f64 follows ryu_format_finite
rather than a fresh crate golden; async transport / OAuth
session manager / production-loader timing stay with their
owning tracks.

## Completeness deepening round 41 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  One new config_test check name.  No
new file.

Cluster: PathBuf/OsStr Debug for non-UTF8 paths (the registered
long-tail item) + the home-directory byte-wise Debug copy.
74 new exact pins in one new check (68 rust_debug_path,
1 managed-hooks struct, 4 debug_quoted, 1 CODEX_HOME error).

Production fixes from the deepened pins:
- New Codex_toml.rust_debug_path本体化 std's Unix OsStr Debug:
  Utf8Chunks walk -- valid chunks escape exactly like String
  Debug (escape_debug_ext, grapheme-extended on, single quote
  verbatim), each byte of an invalid sequence renders \xNN
  with uppercase hex (bytes::Bytes Debug stays lowercase).
  The shared rust_debug_string decoder was loose (continuation
  bytes unchecked, overlong/surrogate/truncated sequences
  rendered verbatim or as bogus \u{..}); it is now a strict
  Table 3-7 decoder (second-byte ranges reject overlong,
  surrogates, >U+10FFFF) shared by both spellings, with
  byte-at-a-time \xNN resync -- observably identical to
  maximal-subpart chunking since continuation bytes can never
  start a valid sequence and invalid bytes escape one by one.
  For String inputs the invalid arm is unreachable upstream.
- ManagedHooksRequirementsToml managed_dir/windows_managed_dir
  are Option<PathBuf> upstream (hook_config.rs), so
  managed_hooks_debug now renders them via rust_debug_path.
- home_directory debug_quoted was a byte-wise copy keeping C1
  controls, DEL, NUL (as \u{0}) and grapheme-extend verbatim;
  it delegates to the shared spelling, and its long-tail item
  is dropped.

ococ overlap registration (registration only, no linking):
ococ lib/unicode_norm.ml and the tui grapheme helpers carry no
OsStr/Path Debug or grapheme-extend escape table; the in-track
Codex_config_unicode table was reused.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir to avoid the shared lock): config_test 255,
upstream 147 (146 consistent / 1 drift / 0 blocked),
requirements 160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: duplicate keys in a programmatically built
raw table are not modeled as serde duplicate-field errors; the
datetime Unexpected spelling follows the config-decode convention
rather than a verified toml-crate probe; BTreeMap-valued fields
other than application domains and mcp_servers/plugins have no
post-deserialize semantic pass to order; Windows-convention
deny_read resolution stays with the supplied-facts modules;
HOME="" is treated as no home; valid/decode_ok boolean helpers
remain where the exact value is already pinned by sibling
assertions; Windows WTF-8 OsStr Debug (unpaired surrogates)
is platform capture; the grapheme-extend table is Unicode
15.1.0 while the Rust std table tracks its toolchain's Unicode
version, so codepoints added after 15.1 may differ; serde_json
Number Debug for exponent-range f64 follows ryu_format_finite
rather than a fresh crate golden; async transport / OAuth
session manager / production-loader timing stay with their
owning tracks.

## Completeness deepening round 42 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  One new config_test check name.  No
new file.

Cluster: keybinding literal-character semantics
(config/src/tui_keymap.rs is_literal_character +
normalize_keybinding_spec/stroke/name).  68 new exact pins in
one new check (12 accepted literals, 14 Cf rejections, 5 Cc
rejections, 7 invalid-UTF-8 rejections, 10 function-key
spellings, 10 whitespace-split/trim forms, 10 direct
is_literal_character values).

Production fixes from the deepened pins:
- normalize_key_name approximated a literal character by byte
  counting: any single byte above space (including 0xFF) and
  any one-lead-byte multibyte sequence passed, with only a
  16-entry formatting list rejected.  C1 controls, Unicode
  whitespace, most Cf (soft hyphen, U+0600, U+180E, U+2060,
  tag characters, ...) and invalid/truncated/overlong UTF-8
  were all accepted as keys.  It now本体化
  is_literal_character over a strictly decoded single
  codepoint (Codex_toml.utf8_decode_at): not Cc, not
  White_Space, not '-', general category not Cf, using the
  transcribed category tables in Codex_config_unicode, in
  upstream order (literal, named, f1-f24).  A formatting
  character now falls through to the same long unknown-key
  error as any unknown key; the short Cf-only error form an
  earlier round emitted (and the misc surface test enshrined)
  was not upstream and is corrected there.
- normalize_keybinding_spec split strokes on ASCII space
  only and stroke trim was ASCII; upstream split_whitespace
  and str::trim run over the Unicode White_Space property,
  so tab/NBSP/ideographic-space separated chords and leader
  forms now parse, an all-White_Space spec is the empty
  error, and ZWSP (Cf, not White_Space) stays inside a
  stroke.  New is_white_space / trim_white_space /
  split_white_space in Codex_config_tui.
- Function-key numbers went through OCaml int_of_string,
  which accepted f0x1 and f1_0; they now parse with Rust
  u8 grammar (optional '+', ASCII digits only, at most 255)
  before the 1..=24 range check, spelling kept verbatim
  (f+1, f01 stay as written, as upstream).

ococ overlap registration (registration only, no linking):
ococ tui_keybind carries opencode keybind semantics with no
is_literal_character / Cf-Cc-White_Space predicate (already
registered as rewritten in the module header); the in-track
Codex_config_unicode category tables and the strict UTF-8
decoder were reused.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir; the dpkg lock was held by the
system toolchain replay, so the cached toolchain debs were
extracted under the track TMPDIR and used from there):
config_test 256, upstream 147 (146 consistent / 1 drift /
0 blocked), requirements 160/160, loader 92/92, misc
135/135, cloud 59/59, model-provider 47/47.  Remaining:
0 unregistered, 0 blocked.
Long tail, honestly: duplicate keys in a programmatically built
raw table are not modeled as serde duplicate-field errors; the
datetime Unexpected spelling follows the config-decode convention
rather than a verified toml-crate probe; BTreeMap-valued fields
other than application domains and mcp_servers/plugins have no
post-deserialize semantic pass to order; Windows-convention
deny_read resolution stays with the supplied-facts modules;
HOME="" is treated as no home; valid/decode_ok boolean helpers
remain where the exact value is already pinned by sibling
assertions; Windows WTF-8 OsStr Debug (unpaired surrogates)
is platform capture; the grapheme-extend and general-category
tables are Unicode 15.1.0 while the Rust std and
unicode-general-category tables track their own Unicode
versions, so codepoints added or recategorized after 15.1 may
differ; serde_json Number Debug for exponent-range f64 follows
ryu_format_finite rather than a fresh crate golden; async
transport / OAuth session manager / production-loader timing
stay with their owning tracks.

## Completeness deepening round 43 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  One new config_test check name.  No
new file.

Cluster: AbsolutePathBuf::from_absolute_path absolutize + "~"
guard expansion + dirs $HOME gate (utils/absolute-path lib.rs /
absolutize.rs, the HOME="" long-tail item).  58 new exact pins
in one new check (12 absolute normalize, 12 relative against
cwd, 4 cwd-consultation/error arms, 12 "~" expansion, 6
missing/relative guard home, 5 dirs_home_dir_from_env, 7
find_codex_home joins).

Production fixes from the deepened pins:
- default_from_absolute_path was the from_absolute_path_checked
  gate: relative spellings errored "path is not absolute" and
  absolute spellings kept "/home/./u/../u//.codex" verbatim.
  Upstream from_absolute_path expands a leading "~" against
  the guard home, then absolutizes: absolute paths are only
  normalized (CurDir dropped, ParentDir pops, root pop stays,
  separators collapse), relative paths join onto the cwd
  first, and the only failure is the cwd lookup, consulted
  only for relative spellings.  New from_absolute_path_with
  injects cwd/guard home so every arm is pinnable; the live
  default reads Sys.getcwd and the dirs $HOME gate.
- live_home_facts.home_dir passed $HOME through raw, so
  HOME="" joined ".codex" onto "" and resolved "/.codex";
  dirs::home_dir treats empty as unset (passwd fallback is
  platform capture), so the live facts now read it as no
  home.  A relative $HOME now resolves against the cwd
  instead of erroring, matching dirs + absolutize.

ococ overlap registration (registration only, no linking):
ococ reads $HOME ad hoc per module (browser_tools,
claude_agent_proc's non-empty gate, credential_chain) with no
dirs::home_dir / absolutize / "~"-guard body; nothing verified
to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 257, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: duplicate keys in a programmatically built
raw table are not modeled as serde duplicate-field errors; the
datetime Unexpected spelling follows the config-decode convention
rather than a verified toml-crate probe; BTreeMap-valued fields
other than application domains and mcp_servers/plugins have no
post-deserialize semantic pass to order; Windows-convention
deny_read resolution stays with the supplied-facts modules;
dirs::home_dir passwd fallback and the Windows "~\\" expansion
arm are platform capture, and a cwd-lookup failure renders the
OCaml error_message without std's " (os error N)" suffix;
valid/decode_ok boolean helpers remain where the exact value is
already pinned by sibling assertions; Windows WTF-8 OsStr Debug
(unpaired surrogates) is platform capture; the grapheme-extend
and general-category tables are Unicode 15.1.0 while the Rust
std and unicode-general-category tables track their own Unicode
versions, so codepoints added or recategorized after 15.1 may
differ; serde_json Number Debug for exponent-range f64 follows
ryu_format_finite rather than a fresh crate golden; async
transport / OAuth session manager / production-loader timing
stay with their owning tracks.

## Completeness deepening round 44 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  One new config_test check name.  No
new file.

Cluster: sandbox-summary category scan + writable-root listing
(utils/sandbox-summary sandbox_summary.rs, previously one shape
pin).  60 new exact pins in one new check (10 early/external/
full-disk/network-policy, 22 read-only/custom scan arms incl.
ignored Minimal/InheritedMetadata/Unknown/GlobPattern writes and
the POSIX-only slash-tmp arm, 17 workspace-write listing incl.
entry-order-independent /tmp-before-$TMPDIR, duplicate extra
roots kept, cwd roots dropped, opaque-cwd arm, 11 access
predicates and constructor entry shapes).

Production fixes from the deepened pins:
- Special_unknown carried only the token; upstream
  FileSystemSpecialPath::Unknown is { path, subpath }, so the
  arm now carries string * string option (the scan ignores
  both spellings, as upstream).
- workspace_write_profile stopped after the tmp entries;
  upstream workspace_write_template appends the protected
  project subpaths .git/.agents/.codex/.aws as ProjectRoots
  Read entries (no earlier entry shares their target, so the
  if-no-explicit-rule guard always fires).  Summary wording
  is unchanged; the constructor shape now matches.
- access_can_write's comment invented a
  WriteWithAllowlistedGlobs variant that does not exist at
  baseline (only Write writes); corrected, and the sibling
  access_can_read (Deny cannot) transcribed.

ococ overlap registration (registration only, no linking):
ococ lib has no danger-full-access / external-sandbox /
custom-permissions summary rendering; nothing verified to
reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 258, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: full-disk-write and can_write_path policy
evaluation and PathUri inferred native spelling stay behind
the injected facts (protocol track, platform capture);
duplicate keys in a programmatically built raw table are not
modeled as serde duplicate-field errors; the datetime
Unexpected spelling follows the config-decode convention
rather than a verified toml-crate probe; BTreeMap-valued
fields other than application domains and mcp_servers/plugins
have no post-deserialize semantic pass to order;
Windows-convention deny_read resolution stays with the
supplied-facts modules; dirs::home_dir passwd fallback and
the Windows "~\" expansion arm are platform capture, and a
cwd-lookup failure renders the OCaml error_message without
std's " (os error N)" suffix; valid/decode_ok boolean helpers
remain where the exact value is already pinned by sibling
assertions; Windows WTF-8 OsStr Debug (unpaired surrogates)
is platform capture; the grapheme-extend and general-category
tables are Unicode 15.1.0 while the Rust std and
unicode-general-category tables track their own Unicode
versions, so codepoints added or recategorized after 15.1 may
differ; serde_json Number Debug for exponent-range f64 follows
ryu_format_finite rather than a fresh crate golden; async
transport / OAuth session manager / production-loader timing
stay with their owning tracks.

## Completeness deepening round 45 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  One new config_test check name.  No
new file.

Cluster: approval-presets exact wording/lookup + fuzzy-match
scoring/fold (utils/approval-presets lib.rs, utils/fuzzy-match
lib.rs incl. its unit tests; previously one length pin and two
fuzzy pins).  72 new exact pins in one new check (38 approval:
9 preset shape incl. verbatim descriptions, 6 by-id incl.
case-sensitive misses, 11 active-profile lookup incl.
extends-declines even for an empty parent and near-miss ids,
12 built-in id constants / approval spellings / granular
allows predicates and serde-default fields; 34 fuzzy: 15
upstream unit-test arms incl. dotted-I expansion dedup,
sharp-s non-expansion and final-sigma folding, 10 greedy-scan
/ scoring / no-match arms, 9 fold_for_match arms incl.
capital sharp S, Kelvin sign and long s).

Production fixes from the deepened pins:
- ask_for_approval carried an Approval_on_failure variant;
  upstream AskForApproval has no such variant ("on-failure" is
  a serde alias of OnRequest), and Granular was a unit
  constructor where upstream carries GranularApprovalConfig.
  The type now matches protocol: untrusted / on-request
  (default) / granular of the five-field config / never, with
  the allows_* predicates and the false serde defaults for
  skill_approval / request_permissions / mcp_elicitations.
- active_permission_profile_read_only transcribed
  (ActivePermissionProfile::read_only), previously missing.

ococ overlap registration (registration only, no linking):
ococ lib/fuzzy.ml is fuzzysort scoring (normalized float
scores, UTF-16 units, accent folding), a different algorithm
from the subsequence window score here; ococ has no approval
preset list.  Nothing verified to reuse.  No reuse was
available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 259, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: nucleo to_lower_case table vs the
simple-fold table carried here and Rust char::to_lowercase
full-mapping corners beyond the transcribed expansions stay
crate-golden items; PermissionProfile read_only /
workspace_write field-level shape is the protocol/sandbox
tracks' body and preset rendering in TUI/MCP is PTY capture;
duplicate keys in a programmatically built raw table are not
modeled as serde duplicate-field errors; the datetime
Unexpected spelling follows the config-decode convention
rather than a verified toml-crate probe; BTreeMap-valued
fields other than application domains and mcp_servers/plugins
have no post-deserialize semantic pass to order;
Windows-convention deny_read resolution stays with the
supplied-facts modules; dirs::home_dir passwd fallback and
the Windows "~\" expansion arm are platform capture, and a
cwd-lookup failure renders the OCaml error_message without
std's " (os error N)" suffix; valid/decode_ok boolean helpers
remain where the exact value is already pinned by sibling
assertions; Windows WTF-8 OsStr Debug (unpaired surrogates)
is platform capture; the grapheme-extend and general-category
tables are Unicode 15.1.0 while the Rust std and
unicode-general-category tables track their own Unicode
versions, so codepoints added or recategorized after 15.1 may
differ; serde_json Number Debug for exponent-range f64 follows
ryu_format_finite rather than a fresh crate golden; async
transport / OAuth session manager / production-loader timing
stay with their owning tracks.

## Completeness deepening round 46 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Two new config_test check names.  No
new file.

Cluster: git-discovery sharing/root-walk + sleep-inhibitor
backend semantics (utils/git-discovery lib.rs incl. its unit
tests, git-utils get_git_repo_root, utils/sleep-inhibitor
lib.rs/linux/macos/windows/dummy; previously one capacity pin
and one acquire arm in config_test, shallow shape pins in the
scan module).  Exact pins in two new checks (git: 3 constants,
10 Path::pop arms, 4 join spellings, 10 root-walk arms incl.
nearest-ancestor, gitfile without HEAD, headless inner .git
skipped to the outer repo, file base, filesystem root and
relative bases resolving through the empty parent, the
capacity-2 share/cancel-at-full/queued-start scenario mirroring
the upstream unit test with waiter and notification counts,
no-cache fresh finder answers, spawn-failure freeing plus
fresh restart, saturated instance not blocking another
instance, uncanonicalized keys probing separately, joined/wait
outcomes not running the finder, cancel flooring at zero,
zero capacity waiting; sleep: enabled/disabled toggle arms
from the upstream unit tests, dummy no-ops, exact backend
args/command/preferred order, pre-exec guard precedence,
child_exited kind gate, linux keep-running-child, exited and
unqueryable fallback with exact warning records and spawn
order, immediate-exit log-once latch set/silence/clear,
non-NotFound spawn warning vs silent NotFound, probe-error
kill-then-wait order with InvalidInput silence, latch-set
probe warning suppressed while the kill-failure warning still
logs, release/drop kill-then-wait wording, macos assertion
create-once/retry/release wording with captured type/level/
reason, windows create/set/clear/close order with captured
version/flags/wide-reason length, null and INVALID_HANDLE_VALUE
create failures, set-failure close-before-warning, clear+close
failure wording, encode_wide BMP/astral/empty arms).

Production fixes from the deepened pins:
- path_pop stopped at a single relative component and kept
  repeated separators in the parent ("a" and "a//b" popped
  wrong); Rust Path::pop yields "" for "a"/"a/" and "a" for
  "a//b", so the ancestor walk now probes ".git" for relative
  bases and a relative file base resolves through parent ""
  exactly as get_git_repo_root upstream.
- windows_acquire accepted a Some (-1) handle; upstream
  rejects INVALID_HANDLE_VALUE alongside null from
  PowerCreateRequest, with the same failure wording.
- encode_wide_reason emitted astral surrogate pairs
  low-then-high (the reverse accumulation was pushed in
  reading order); OsStr::encode_wide yields high-then-low,
  now pinned with U+1F600.

ococ overlap registration (registration only, no linking):
ococ lib has no sleep-inhibition backend, no bounded shared
git-root probe registry and no systemd/gnome/IOKit/power-request
spelling; worktree/fs_util git handling is a different surface.
Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 261, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: real detached probe threads, Tokio Notify
wakeup ordering and runtime-shutdown behaviour stay platform
capture; the waiter count is the model's rendering of Shared
future clones, and guard-drop-before-send ordering is pinned
only through entry removal plus notification counts; real
systemd/gnome helper processes, PDEATHSIG delivery, IOKit and
Windows power-request syscalls stay behind the injected facts,
and tracing warn field rendering byte shape is a crate golden;
duplicate keys in a programmatically built raw table are not
modeled as serde duplicate-field errors; the datetime
Unexpected spelling follows the config-decode convention
rather than a verified toml-crate probe; BTreeMap-valued
fields other than application domains and mcp_servers/plugins
have no post-deserialize semantic pass to order;
Windows-convention deny_read resolution stays with the
supplied-facts modules; dirs::home_dir passwd fallback and
the Windows "~\" expansion arm are platform capture, and a
cwd-lookup failure renders the OCaml error_message without
std's " (os error N)" suffix; valid/decode_ok boolean helpers
remain where the exact value is already pinned by sibling
assertions; Windows WTF-8 OsStr Debug (unpaired surrogates)
is platform capture; the grapheme-extend and general-category
tables are Unicode 15.1.0 while the Rust std and
unicode-general-category tables track their own Unicode
versions, so codepoints added or recategorized after 15.1 may
differ; serde_json Number Debug for exponent-range f64 follows
ryu_format_finite rather than a fresh crate golden; async
transport / OAuth session manager / production-loader timing
stay with their owning tracks.

## Completeness deepening round 47 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Two new config_test check names
(263 total).  No new file.

Cluster: head-tail buffer budgets/push_buffer matrix +
background-command flags + blocking LRU core/runtime gate +
SHA-1 padding boundaries + elapsed arms + OSS readiness
order/kinds (utils/head-tail-buffer, utils/process,
utils/cache, utils/elapsed, utils/oss; previously one shape
pin each in config_test plus scan-module goldens).  Exact pins
in two new checks (~128 assertion arms: head/tail budgets for
MAX 0/1/2/7, odd-budget state and marker, chunked-vs-single
equality, MAX 0/1 marker rendering with empty head, empty
chunks, marker wording at 0/1/123456, derived Debug byte
lists, nine push_buffer arms incl. empty destination,
partial-head top-up, overflow displacing the old tail,
full source tail displacing tail+overflow with combined
omission accounting, MAX 1/0 push_buffer, CREATE_NO_WINDOW
value/decision/retain composition; LRU put-return,
peek-without-promote vs get-promote iter order, eviction,
replace-at-capacity, pop/clear, unbounded and capacity-1,
try_with_capacity 0/1, blocking insert/remove/clear returns,
get_or_insert factory call counts across hit and eviction,
get_or_try_insert error never cached, disabled-runtime arms
for every operation incl. fresh with_mut cache per call,
get_or_init call counts enabled/disabled and the exact
eviction trace, SHA-1 at 55/56/64/119/1000-byte padding
boundaries plus the 56-char vector and digest shape,
elapsed boundaries 999/1000/1005/1015/1025/59995/119999ms,
negative millis, secs/nanos truncation arms, OSS provider
ids/default models case-sensitivity, ollama connect ->
responses -> ensure order log, lmstudio order, unknown
provider short-circuit with no ops called, missing-provider
and missing-base_url kind/message per provider, and
connect/responses/ensure error wrapping per stage).

Production fix from the deepened pins:
- ensure_oss_provider_ready reported a missing base_url as
  InvalidInput; upstream utils/oss uses
  io::ErrorKind::InvalidData (its unit test pins the kind),
  so the shared io_error_kind gained Kind_invalid_data /
  "InvalidData" and both the production arm and the scan
  golden now use it.  Ollama still returns it bare, LM
  Studio wrapped once as Other.

ococ overlap registration (registration only, no linking):
ococ lib carries its own SHA-1 (machine_link ws_accept_key,
mcp_wiring sha1_hex) for different surfaces; no head/tail
capped buffer, no CREATE_NO_WINDOW command policy, no
runtime-gated blocking LRU and no OSS readiness gate.
Nothing replaced; the transcribed SHA-1 stays.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 263, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: real Tokio runtime detection,
block_in_place, mutex contention and concurrent same-key
initialization waits stay modelled as state transitions;
lmstudio/ollama HTTP readiness probes stay behind the
injected ops; real Windows console allocation stays behind
the background-command decision; VecDeque tail chunking is
modelled by value; duplicate keys in a programmatically
built raw table are not modeled as serde duplicate-field
errors; the datetime Unexpected spelling follows the
config-decode convention rather than a verified toml-crate
probe; Windows-convention deny_read resolution stays with
the supplied-facts modules; dirs::home_dir passwd fallback
and the Windows "~\" expansion arm are platform capture;
Windows WTF-8 OsStr Debug (unpaired surrogates) is platform
capture; the grapheme-extend and general-category tables
are Unicode 15.1.0 while the Rust std tables track their
own Unicode versions; async transport / OAuth session
manager / production-loader timing stay with their owning
tracks.

## Completeness deepening round 48 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Two new config_test check names
(265 total).  No new file.

Cluster: json-to-toml conversion arms + json-equality
exact-decimal/repeated-key/depth-limit semantics + redacted
and cached string wrapper bodies (utils/json-to-toml,
utils/json-equality incl. its unit tests,
utils/redacted-string, utils/cached-str incl. its unit
tests; previously one shape pin each in config_test plus
scan-module goldens).  Exact pins in two new checks (~105
assertion arms: null/bool/string, i64 max/min, u64-only
magnitudes falling to Float, -0 integer vs -0.0 float sign,
1.0/1e2 float arms, upstream array/object cases, repeated
object keys collapsing to the last value at the first
position; the upstream reordered-fields escape/bracket case,
60-level reorder around a nested leaf, the 1000-deep
recursion-limit pair, 63-vs-64-vs-65 array nesting boundary
for semantic vs byte-identical comparison, all 17 upstream
different-values/repeated-keys pairs, 2000-row reordered
objects, 1000-field reversed object, decimal_parts sign/
digits/exponent incl. i64 exponent extremes, checked
add/sub overflow declines and leading-zero exponents,
huge-exponent identical spelling nested under reorder,
surrogate-pair and slash escapes, prefix vs divergent
repeated keys; redacted default/clone independence/
DerefMut write/schema type, serde-redacted placeholder/
derived Debug/move-on-wrap/equality, cached long-string
storage sharing across deserialize and clone, short é
inline with borrowed cow, 7/8 inline boundary, default,
Ord arms, Debug escaping, schema/TS spellings).

Production fixes from the deepened pins:
- json_equivalent compared semantically at every depth, so
  a 1000-deep 0 vs 0.0 (and any respelling past the limit)
  wrongly matched, and an identical huge-exponent number
  nested under a reorder wrongly declined (decimal_parts
  overflow).  Nodes now keep their exact source slice and
  compare() mirrors upstream: byte-compare leaves and
  subtrees with at most one indexed span entry, and at
  remaining depth 0 only byte identity matches.
- json_to_toml kept repeated object keys as duplicate table
  entries; collect into toml::value::Table replaces the
  earlier value in place, now modelled.
- RedactedString had no Default/DerefMut/Clone-independence
  body and SerdeRedactedString aliased its source; the
  inner string is now mutable per handle, clones copy, and
  wrapping moves (copies) as upstream.  CachedStr gained
  Default/Clone/as_cow/Borrow/schema/TS-flattened arms.

ococ overlap registration (registration only, no linking):
ococ lib has no json-to-toml conversion, no exact-decimal
JSON equality, no redacted-string wrapper and no interned
cached-string body.  Nothing verified to reuse.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 265, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: string_cache DefaultAtom exact inline
capacity and static-atom set are crate goldens (7-byte model
pinned as-is); serde_json Number Display at the unreachable
json_to_toml fallback arm is a crate golden; json-equality
inputs are serde-validated RawValue text, so invalid-text
behaviour is outside the surface, and its span-index
performance shape is not observable; ts-rs decl/
decl_concrete spellings for String are crate goldens;
duplicate keys in a programmatically built raw table are
not modeled as serde duplicate-field errors; the datetime
Unexpected spelling follows the config-decode convention
rather than a verified toml-crate probe; Windows-convention
deny_read resolution stays with the supplied-facts modules;
dirs::home_dir passwd fallback and the Windows "~\\"
expansion arm are platform capture; Windows WTF-8 OsStr
Debug (unpaired surrogates) is platform capture; the
grapheme-extend and general-category tables are Unicode
15.1.0 while the Rust std tables track their own Unicode
versions; async transport / OAuth session manager /
production-loader timing stay with their owning tracks.

## Completeness deepening round 49 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Two new config_test check names
(267 total).  No new file.

Cluster: string helpers + truncation arms + json.rs helpers +
strict template parse/render (utils/string lib.rs/truncate.rs
incl. its unit tests/json.rs incl. its unit tests,
utils/template lib.rs incl. its unit tests; previously one
shape pin in config_test plus scan-module goldens).  Exact pins
in two new checks (~140 assertion arms: take_bytes floor/ceil
boundaries incl. inside-emoji and over-length, sanitize
trim/unspecified/all-punctuation/internal-underscore/non-ASCII
arms and the 256 cap re-exposing a trailing underscore, all
three upstream find_uuids cases plus adjacent and
shifted-prefix matches, hash-location single/range/empty-line/
empty-column/repeated-C/empty-end arms and six None arms,
approx token arithmetic incl. saturating bytes-for-tokens,
all upstream split_string cases, truncate_middle_chars
fit/empty/zero/odd-budget and the upstream UTF-8 case,
truncate_middle_with_marker upstream four plus
marker-exactly-fits, empty marker, zero budget and
partial-emoji prefix, token-budget upstream cases incl. the
three partial-character pairs and plan fields/apply,
serialized byte counting, ascii JSON upstream payload plus
existing-escape pass-through and fragment surrogate pairs,
bounded JSON UTF-8 byte counting with WriteZero wording;
template upstream render/reuse/sorted-placeholders/multiline/
escape cases and all parse/render error positions, Unicode
trim arms, escape-precedence corners, nested-escape,
single-brace literals, duplicate-before-missing and
first-repeated order, missing-sorted-before-extra and
extra-sorted order, empty value/template/name, all Display
wordings, derived Debug, From and Error::source bodies).

Production fixes from the deepened pins:
- trim_template_name trimmed only ASCII space/tab/newline/CR/FF;
  Rust str::trim uses the Unicode White_Space property, so a
  placeholder padded with NBSP, ideographic space or VT kept
  the padding in its name (and an NBSP-only placeholder was
  not empty).  The full White_Space set is now trimmed;
  U+200B stays part of the name, as upstream.
- floor/ceil_char_boundary now clamp a negative index to 0
  instead of walking off the string (usize domain guard).
- Template derived Debug (Template/segments/both error enums),
  From conversions, Error::source and the placeholders()
  accessor had no bodies; added with Rust String Debug
  escaping for quotes, backslash, \n/\r/\t and controls.

ococ overlap registration (registration only, no linking):
ococ lib/tui_util truncate_middle is the opencode locale.ts
UTF-16-unit width truncation with a single in-budget ellipsis,
a different algorithm from the byte-budget middle truncation
here; ococ has no metric-tag sanitizer, UUID finder, ASCII
JSON formatter or strict template engine.  Nothing verified
to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 267, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: serde Serialize itself and the
serializer's chunking for serialized_json_bytes /
to_json_string_bounded stay the injected serialized-text
boundary, and the bounded error's serde_json Display suffix
(line/column) is a crate golden; String Debug for
grapheme-extend / unassigned codepoints follows the
printable-carry-through model rather than a fresh crate
golden; duplicate keys in a programmatically built raw table
are not modeled as serde duplicate-field errors; the datetime
Unexpected spelling follows the config-decode convention
rather than a verified toml-crate probe; Windows-convention
deny_read resolution stays with the supplied-facts modules;
dirs::home_dir passwd fallback and the Windows "~\\"
expansion arm are platform capture; Windows WTF-8 OsStr Debug
(unpaired surrogates) is platform capture; the
grapheme-extend and general-category tables are Unicode
15.1.0 while the Rust std tables track their own Unicode
versions; async transport / OAuth session manager /
production-loader timing stay with their owning tracks.

## Completeness deepening round 50 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(270 total).  No new file.

Cluster: config layer source + layer merge + CLI overrides
(config/src/config_layer_source.rs, merge.rs, key_aliases.rs,
overrides.rs, utils/cli config_override.rs entries arm,
network-proxy domain_matcher normalize_host).  Exact pins in
three new checks (~110 assertion arms: all ten precedence
values, all nine format arms incl. the project double-slash,
allows_status_line_provider per variant, status-line validity
(default/Default/empty server+tool/extra field/missing tool/
mistyped server/array/non-table tui/non-table config),
effective_values strip arms with empty-tui removal and
sibling preservation, invalid-selection rewrite, insert-by-
precedence, effective_config with a disabled project layer,
origin lookup skipping disabled, hooks folder override,
denylist verbatim + strip; merge table recursion/key order/
array replacement/scalar-table swaps, alias canonical-wins,
destination-parent-not-table dropping the legacy key,
base-alias only-when-reached both ways, structured-feature
paths/toggle fields/bool-table arms, shell-environment
representation/displaced fields/switching both ways,
case-insensitive filter merge, network-domain normalization
on both domain paths, overlay-only filters/domains inserting
wholesale unnormalized exactly as upstream, status-line
wholesale replacement, credentials env-source eviction,
normalize_host bracket/port/trailing-dot/scoped-IP arms;
override first-= split, trim arms, empty key/value, quote-run
strip fallback, landlock canonicalization, guardian
housekeeper naming/too-many wording/reviewer array kept/
profiles prefix/table-form recursion, parse_overrides order
and first error, build_cli_overrides_layer scalar-table
swaps, structured toggle both ways, empty path segment,
non-table root).

Production fixes from the deepened pins:
- effective_values invalid status-line rewrite moved
  status_line_provider to the front of the tui table; toml
  preserve_order assignment keeps the existing key position,
  now rewritten in place.
- Codex_config_merge.parse_override (the loader's entry)
  lacked canonicalize_override_key and name_guardian_positions
  that the cli-overrides module already carried, so
  use_legacy_landlock stayed uncanonicalized and guardian
  housekeeper positional arrays stayed arrays on the loader
  path; both now run in upstream order (naming before
  canonicalization), frozen guardian field lists carried
  copy-style because the vocabulary module sits after merge
  in dune order.
- parse_override key/value trim and normalize_host trim used
  ASCII String.trim; Rust str::trim is Unicode White_Space,
  so NBSP-padded keys/hosts kept the padding.  A rust_trim
  over the White_Space set now serves both.
- normalize_host scoped-IP detection accepted non-IP
  spellings as IP literals (leading-zero IPv4, 256.x, nine
  IPv6 groups, :::, overlong hex groups) and rewrote their
  %25 scope delimiter; is_ip_literal now follows Rust std
  IpAddr::from_str strictness (no leading zeros, :: at most
  once and compressing at least one group, IPv4 tail counts
  as two groups).

ococ overlap registration (registration only, no linking):
ococ lib/browser_egress.ml normalize_host is the opencode
egress-policy helper (strip one leading [ and one trailing ],
trailing dots, ASCII lowercase; no port strip, no scoped-IP
rewrite, no Unicode trim), a different algorithm from
network-proxy normalize_host here.  ococ has no config layer
sources, TOML layer merge, key aliases or -c override parsing.
Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 270, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: the frozen guardian field lists are now
carried in two config modules (merge + cli vocabulary) and
must move together if upstream refreezes; merge parse_value_str
is the local TOML value parser rather than the sentinel-wrap
parse_toml_value, so trailing-comment/newline spellings follow
the local parser; duplicate keys in a programmatically built
raw table are not modeled as serde duplicate-field errors; the
datetime Unexpected spelling follows the config-decode
convention rather than a verified toml-crate probe;
Windows-convention deny_read resolution stays with the
supplied-facts modules; dirs::home_dir passwd fallback and the
Windows "~\\" expansion arm are platform capture; Windows
WTF-8 OsStr Debug (unpaired surrogates) is platform capture;
the grapheme-extend and general-category tables are Unicode
15.1.0 while the Rust std tables track their own Unicode
versions; async transport / OAuth session manager /
production-loader timing stay with their owning tracks.

## Completeness deepening round 51 (2026-12-25)

Registry re-verified mechanically: the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(273 total).  No new file.

Cluster: config fingerprint + record_origins + key aliases +
host_name + project_root_markers (config/src/fingerprint.rs
incl. fingerprint_tests.rs, key_aliases.rs, host_name.rs incl.
its unit tests, project_root_markers.rs; previously two shape
pins).  Exact pins in three new checks (~85 assertion arms:
upstream fingerprint hash both nested key orders, empty
table/array hashes, recursive sort with array order preserved,
duplicate-key last-wins, full serde_json escape table incl.
\b/\f and DEL/non-ASCII pass-through, i64 bounds, float
1.0/-0.0/0.1 and non-finite null arms, datetime private-key
map, datetime-display normalization flags, all divergence
classes; record_origins root/empty/array-index/nested arms,
guardianv2/network_proxy leaf+enabled, send_message root_agent,
code_mode toggle-field-only, profile path, non-bool and unknown
feature leaves, include gating the toggle leaf, later-layer
overwrite; alias table verbatim, all three aliases,
canonical-wins, non-table parent and existing-starfield drops,
outside-subtree untouched, array same-path, base-alias
overlay-reached-only incl. the upstream doc example; host_name
upstream FQDN cases, trim-before-dot-strip inner-space arm,
empty/dots, NBSP/ideographic/VT trim, U+200B kept, ASCII-only
lowercase, lossy maximal-subpart arms, compute_host_name
unix/windows/other fallback order, LazyLock cache-once incl.
cached None; project_root_markers absent/non-table/empty/
order/empty-string/error arms and the [".git"] default).

Production fixes from the deepened pins:
- State.normalize_host_name trimmed with ASCII String.trim;
  Rust str::trim is Unicode White_Space, so an NBSP- or
  ideographic-space-padded kernel hostname kept its padding.
  A strict-UTF-8 White_Space trim now serves it (copy-style,
  over the unicode property tables).
- FingerprintPrecision.utf8_decode_at accepted overlong and
  surrogate sequences, so an overlong-encoded U+0020 decoded
  as whitespace and rust_trim stripped bytes a Rust str can
  never contain; second-byte ranges are now strict
  (E0 A0..BF, ED 80..9F, F0 90..BF, F4 80..8F).

ococ overlap registration (registration only, no linking):
ococ lib/platform hostname helpers carry opencode XDG/platform
semantics and browser_egress normalize_host is the egress
policy helper (round 50); ococ has no config fingerprint,
origins map, key aliases, FQDN host-name resolution or
project-root markers.  Nothing verified to reuse.  No reuse
was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 273, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: State.canonical_json/origins legacy
bodies still diverge from the precise fingerprint bodies
(float spelling, datetime shape, \b/\f escapes, toggle
double-recording) pending the integrator swap registered in
round 18, since the state module sits before the ryu module
in dune order; toml Datetime Display normalization spellings
stay the cfg-51 crate-golden flag rather than a rewritten
token; real getaddrinfo AI_CANONNAME / Windows computer name
stay platform capture behind injected facts; duplicate keys
in a programmatically built raw table are not modeled as
serde duplicate-field errors; the datetime Unexpected
spelling follows the config-decode convention rather than a
verified toml-crate probe; Windows-convention deny_read
resolution stays with the supplied-facts modules;
dirs::home_dir passwd fallback and the Windows "~\\"
expansion arm are platform capture; Windows WTF-8 OsStr
Debug (unpaired surrogates) is platform capture; the
grapheme-extend and general-category tables are Unicode
15.1.0 while the Rust std tables track their own Unicode
versions; async transport / OAuth session manager /
production-loader timing stay with their owning tracks.

## Completeness deepening round 52 (2026-12-25)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(276 total).  No new file.

Cluster: auth_policy + workspace_announcements + tui
effects/rendering/mouse_scroll + codex_home_symlink
(config/src/auth_policy.rs, workspace_announcements.rs incl.
the config_requirements_tests rejects arm, tui_effects.rs,
tui_rendering.rs, tui_mouse_scroll.rs, codex_home_symlink.rs
over utils/absolute-path from_absolute_path; previously shape
pins).  Exact pins in three new checks (~85 assertion arms:
allowed-login-methods fixed [api; chatgpt] order with allowlist
duplicates/reversal, forced-method intersection, workspace gate
chatgpt-only, Some [] vs None on both sides, effective-workspace
intersection order/duplicates/case, empty-string workspace,
managed_auth_policy construction trim/drop/absent-vs-empty;
announcement char-count code-point boundaries at 500/501 and
100/101 (two-byte, astral, combining), Unicode-blank vs
ZWSP/BOM content, exact-string uniqueness, field-order arms,
two-phase structural-then-semantic validation with document
order and unknown-key ignore; effects/rendering all-true
defaults, independent flips, unknown-key serde ignore,
struct/bool type errors, mouse-scroll integer-as-f64,
inf/nan custom wording, string f64 error, denormal and -0.0;
symlink opt-in only from the first enabled plain user layer,
disabled/profile/project/non-bool/nested arms, alias fallback
arms, absolutize normalization, relative-against-cwd, cwd-less
arms, "~" expansion arms incl. "~user" literal).

Production fixes from the deepened pins:
- Announcement blank checks (tui + requirements) and
  managed_auth_policy workspace trimming used ASCII String.trim;
  Rust str::trim is Unicode White_Space, so NBSP/ideographic
  padding survived and an NBSP-only workspace passed the
  non-empty filter.  A strict-UTF-8 White_Space trim now serves
  the requirements module (copy-style, over the unicode property
  tables; it precedes the tui/fingerprint trims in dune order).
- The requirements announcement validator interleaved structural
  and semantic checks per entry; upstream deserializes the whole
  Vec first, so a later entry's type error (and a mistyped title)
  precedes an early entry's blank id/message.  Validation is now
  two-phase, structural errors in document order.
- allowed_symlinked_codex_home required a leading '/' and
  returned the raw CODEX_HOME spelling; upstream runs it through
  AbsolutePathBuf::from_absolute_path, so relative and
  "~"-prefixed aliases absolutize and "." / ".." / duplicate or
  trailing separators normalize before the canonicalize compare.
  A facts-injected variant carries cwd/home; the existing entry
  points keep their signatures.

ococ overlap registration (registration only, no linking):
ococ has no managed auth policy, workspace announcements, TUI
effects/rendering gates or symlinked-home opt-in; its platform
path helpers carry opencode XDG semantics.  Nothing verified to
reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 276, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: duplicate keys in a programmatically built
announcement table are not modeled as serde duplicate-field
errors; the symlink alias Windows drive/UNC arms and the
dirs::home_dir passwd fallback stay platform capture behind
injected facts; decode_tui_effects/rendering remain lenient
post-validation extractors (typed decode owns the serde type
errors); State.canonical_json/origins legacy bodies still
diverge from the precise fingerprint bodies pending the
integrator swap registered in round 18; the datetime Unexpected
spelling follows the config-decode convention rather than a
verified toml-crate probe; Windows-convention deny_read
resolution stays with the supplied-facts modules; Windows WTF-8
OsStr Debug (unpaired surrogates) is platform capture; the
grapheme-extend and general-category tables are Unicode 15.1.0
while the Rust std tables track their own Unicode versions;
async transport / OAuth session manager / production-loader
timing stay with their owning tracks.

## Completeness deepening round 53 (2026-12-25)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(279 total).  No new file.

Cluster: constraint.rs Constrained/ConstraintError +
feature_policy.rs blocked/filter/validate/warnings +
project_trust.rs lookup (config/src/constraint.rs incl. its unit
tests, feature_policy.rs over features feature_for_key/legacy
aliases, project_trust.rs incl. project_trust_tests.rs;
previously shape pins).  Exact pins in three new checks (~95
assertion arms: allow_any/default/allow_only int+string Debug
spellings, new/set/can_set rejection leaving the old value,
normalizer init/set with can_set probing the raw candidate,
add_validator composition order/first-failure/not-installed on
current-value failure, clone value/validator independence,
Constrained Debug/PartialEq value-only, all six ConstraintError
Display arms and the InvalidInput io conversion; canonical
feature-key resolution for all ten legacy aliases plus
tool_registry/unknown/case/empty non-features, blocked_request
value arms (only boolean false opts out, table/string/int/array
count), filter raw removed order with [features] position
preserved, blocked_requests sorted canonical dedup with
disabled/editing-by-name layer skips, validate_requests
requirements-pin merge reporting the first sorted key as
InvalidData, warnings sorted canonical; project-trust key order
cwd-canonical/cwd-original/repo-canonical/repo-original,
equal/missing/empty canonical, Windows ASCII-only folding,
upstream posix removal order with no-trust-level entries
winning, upstream windows exact-then-smallest-alias order,
literal trailing-separator/empty spellings, typed ConfigToml
arm agreement).

Production fixes from the deepened pins:
- blocked_feature_keys blocked any key the predicate rejected,
  including unknown keys and the structured tool_registry table,
  and consulted the predicate with the raw key; upstream
  blocked_request resolves feature_for_key first (unknown keys
  never block) and FeaturePolicy::allows sees the resolved
  feature, so a legacy alias is denied via its canonical key
  while the removed list keeps the raw spelling.  A
  canonical_feature_key resolver (canonical census + the ten
  legacy aliases, copy-style ahead of the features registry in
  dune order) now serves it.
- filter_feature_settings rebuilt the document with [features]
  moved to the front; upstream retain mutates in place under
  toml preserve_order, so the table now keeps its top-level
  position and every other entry is untouched.
- blocked_requests / validate_requests / feature_warnings had
  no body: canonical BTreeSet-ordered blocked keys over enabled
  layers with the editing layer skipped by name, requirements
  pins merged (enabled only, aliases canonicalized), first key
  reported as FeatureNotAllowed in InvalidData (not the plain
  From conversion's InvalidInput), warnings in sorted order.
- Constrained had no clone/Debug/PartialEq/empty_field/
  allow_any_from_default bodies; added with upstream semantics
  (clone copies the value, shares validator/normalizer at clone
  time, later add_validator stays per-copy; Debug and equality
  see only the value).

ococ overlap registration (registration only, no linking):
ococ has no Constrained/constraint-error type, host feature
policy or project-trust lookup (its permission ruleset carries
opencode semantics, registered in earlier rounds).  Nothing
verified to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 279, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: duplicate keys in a programmatically built
[features]/projects table are not modeled as toml-map uniqueness
(filter replaces the first [features] entry in place and leaves
later duplicates untouched; project lookup takes the first
exact entry); the feature-policy layer facts (name/disabled/
config, requirements entries) arrive injected rather than
reading a live ConfigLayerStack, and the allows predicate is
keyed by canonical feature key, so the integrator must supply
FeaturePolicy::allows over the resolved feature; dirs::home_dir
passwd fallback and the Windows "~\\" expansion arm are platform
capture; Windows WTF-8 OsStr Debug (unpaired surrogates) is
platform capture; the grapheme-extend and general-category
tables are Unicode 15.1.0 while the Rust std tables track their
own Unicode versions; async transport / OAuth session manager /
production-loader timing stay with their owning tracks.

## Completeness deepening round 54 (2026-12-25)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(282 total).  No new file.

Cluster: plugin_edit.rs + marketplace_edit.rs + mcp_edit.rs
config write-back (previously shape pins over the generic TOML
line editor).  Exact pins in three new checks (~82 assertion
arms: fresh plugin entry quoted/bare/dotted key spelling, set
always mutated with value decor spacing/comment preserved,
non-boolean enabled replacement, scalar/array/inline [plugins]
and entry conversion, array-of-tables ancestors as no-ops,
dotted ancestor edit; clear last/inline/dotted/AoT-entry,
explicit [plugins] header surviving empty, clear no-ops;
file-level empty-edits-touch-nothing, nested-home creation,
clear-missing creates nothing, set+clear batch writes the empty
document, symlink and dangling-symlink write-through, parse
error leaves the file, home-is-file create_dir_all failure;
marketplace entry field order incl. empty ref / omitted empty
sparse_paths, auto_update kept-first only for the same
source_type+source and cloned at any type, sibling position and
comments preserved on re-add, inline/scalar/AoT/dotted upsert
state, paths_match_after_normalization canonicalize vs
component-equality fallback (abs-vs-relative, nonexistent ..,
leading ./, symlink and .. equivalence, "." vs cwd), local
equivalent-path auto_update vs git spelling not normalized;
remove last/inline/exact-over-case/first-ASCII-variant/
ASCII-only folding/non-table/AoT/dotted, missing-file and
mismatch write nothing, record nested-home + symlink
write-through, parse/ENOTDIR propagation; mcp missing
file/table, document-order entries, bearer gate first offender
incl. quoted key, nested/env-var/case variants ungated,
non-table [mcp_servers] BTreeMap decode wording for
string/integer/sequence/boolean, ENOTDIR/EISDIR/parse
propagation).

Production fixes from the deepened pins (all in
codex_toml_edit.ml):
- set_plugin_enabled reported unmutated for a same-value set
  (upstream always rewrites) and appended a duplicate section
  over array-of-tables [plugins]/entry ancestors (upstream
  ensure_table_for_write returns None there); clear_plugin
  missed inline/dotted/AoT entries entirely.  Both bodies now
  verify the intended parsed state (position/order included)
  and fall back to value-level reconstruction for shapes the
  line surgery cannot splice.
- apply_user_plugin_config_edits wrote atomically over the
  config path itself, replacing a symlink instead of writing
  its target; it now goes through resolve_symlink_write_paths
  (moved ahead of the plugin section) like core edit.
- Single-line value replacement normalized key spelling and
  spacing; it now preserves the original line prefix and the
  value decor suffix (preserve_decor).
- upsert_marketplace put auto_update last, moved a re-added
  entry to the end of [marketplaces], and produced invalid or
  stale text for scalar/AoT/dotted ancestors; the entry is now
  rebuilt in upstream field order, replaced in place when a
  section exists, and state-verified with reconstruction
  fallback.  record/remove used atomic rename (replacing a
  config symlink); upstream is plain fs::write, now followed.
  remove_marketplace reported Removed for AoT/dotted entries
  it had not actually removed.
- paths_match_after_normalization was lexical ..-resolution
  (absolute matched relative, nonexistent .. matched); it now
  canonicalizes both sides with the Rust Path component
  equality fallback, matching utils/path-utils.
- load_global_mcp_servers_raw read a non-table [mcp_servers]
  as empty; it now fails with the BTreeMap decode wording.
  read_or_create treated every missing-looking path as empty
  and leaked exceptions; only ENOENT is empty now, other io
  errors propagate as "<strerror> (os error N)", ensure_dir
  matches create_dir_all on an existing file, and
  write_atomically creates its parent.

ococ overlap registration (registration only, no linking):
ococ's jsonc_edit/config_update carry opencode JSON config
semantics (registered when the TOML editor was written); ococ
has no plugin/marketplace/mcp config write-back.  Nothing
verified to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 282, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47, sandbox surface 56.  Remaining: 0 unregistered,
0 blocked.
Long tail, honestly: inline [plugins]/[marketplaces] documents
keep inline rendering where upstream converts to section
tables (parsed state and key order exact, rendering differs);
the reconstruction fallback for dotted/AoT/scalar ancestors
drops comments/formatting of the exotic shape; the WSL
/mnt/<drive> lowering in paths_match_after_normalization stays
with the injected-facts body in codex_config_path_utilities;
toml parse-error wording is the config parser's, not a verified
toml_edit probe; Windows symlink/verbatim-path arms are
platform capture; async spawn_blocking panic wording
("config persistence task panicked") has no synchronous
counterpart here.

## Completeness deepening round 55 (2026-12-25)

Registry unchanged this round (unit-surface check names
untouched; two misc assertions corrected to upstream, see
below): the six unit-surface files register 640 check names,
all unique (upstream 147, requirements 160, loader 92, misc
135, cloud 59, model-provider 47); remaining unregistered 0,
blocked 0.  Three new config_test check names (285 total).
No new file.

Cluster: skills_config.rs rule resolution + bundled toggle +
shell_environment_policy.rs decode/From (previously shape
pins over the lenient extractors).  Exact pins in three new
checks (~100 assertion arms: selector both/neither ignored,
name Unicode-White_Space trim incl. NBSP/ideographic space and
empty-after-trim ignored, path canonicalize-existing vs
verbatim-nonexistent/relative, same-selector replacement
taking the later position, resolve_disabled_paths
path-unconditional / name-exact / later-override / sorted
arms, strict SkillsConfig validity matrix (unknown fields
accepted, catalog_layout enum, NonZeroUsize, required
enabled, duplicate known field), bundled over effective
config (absent/malformed re-enables, unknown field does not),
ScopedSkillsConfig deny_unknown_fields wording; layer arms
(merged-table malformation re-enabling bundled over a lower
false, malformed layer skipped whole, trimmed-name dedup
across layers); shell policy strict decode (document-order
first error, decode errors before mix/duplicate, empty
filters+empty legacy still mixes, duplicate reported at the
later BTreeMap key incl. Cyrillic case folding, duplicate
field, unknown fields ignored), From fold BTreeMap order vs
legacy order/duplicates preserved, filter-config validator
constructed-field precedence and non-filter fields ignored,
WildMatchPattern ?/* /Unicode case-fold arms).

Production fixes from the deepened pins:
- skill_rules_of_config took the path when both selectors
  were present, never trimmed names, kept empty names, and
  kept duplicate selectors; skill_config_rule_selector now
  transcribes upstream (exactly one selector, trimmed
  non-empty name, canonicalize-or-verbatim path) and rule
  accumulation retains-and-pushes like
  skill_config_rules_from_stack.  resolve_disabled_paths had
  no body; added.  The two misc unit-surface pins that
  expected both the user and session rule to survive now pin
  upstream's single surviving rule.
- bundled_skills_enabled picked the highest layer setting a
  boolean; upstream strict-decodes the merged effective
  [skills] table, so a malformed field anywhere in the merge
  defaults to enabled.  It now merges low-to-high and uses
  the new strict validity + bundled_skills_enabled_of_effective.
  skill_rules_from_layers likewise skipped nothing on a
  malformed layer (missing enabled defaulted true); a layer
  failing the strict decode is now skipped whole, and dedup
  applies across layers.
- shell_environment_policy_toml_of_value was a lenient
  extractor (ill-typed inherit/filters/set/exclude entries
  silently dropped); it is now the strict Deserialize:
  document-order field errors, unknown fields ignored,
  duplicate known field rejected, then mix/duplicate
  validation.
- The loader's per-layer shell filter validator checked
  filter variants in sorted key order and spelled a
  non-string filter value as the unit-variant wording; it
  now reports variant errors in document order (toml
  preserve_order) with the enum Unexpected spelling, keeping
  sorted order only for the duplicate check, matching the
  filter-config validator.
- decode_scoped_skills_config had no body; added with
  deny_unknown_fields wording.

ococ overlap registration (registration only, no linking):
ococ plugin/skill surfaces carry opencode semantics
(registered in the extensions header) and it has no
shell-environment-policy or skill-config-rule surface.
Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 285, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47, sandbox surface 56.  Remaining: 0 unregistered,
0 blocked.
Long tail, honestly: skill_rules_from_layers takes the
caller-filtered User/SessionFlags layer configs (layer-source
filtering stays with the stack owner) and the selector path
spelling is the absolute path, not a PathUri rendering;
canonicalize is posix realpath for absolute paths only
(Windows verbatim/UNC arms are platform capture); the strict
skills validity does not model AbsolutePathBuf base-path
rejection of relative skill paths; warn! side effects have no
synchronous counterpart; HashMap set iteration order in From
is unspecified upstream and kept as document order here.

## Completeness deepening round 56 (2026-12-25)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(288 total).  No new file.

Cluster: browser_use.rs + computer_use.rs typed config
(previously field lists only, with the config.toml decode
carried by the generic field-check table).  Exact pins in
three new checks (~85 assertion arms: both upstream
round-trip fixtures typed, encode/decode round trip and
declaration-order encoding with None omitted, derived Debug
spellings incl. BTreeMap rendering, defaults and empty
tables, origins/bundle_ids/aumids BTreeMap key order with
exe list order kept, schemars-only deny_unknown_fields so
unknown and requirements-only spellings are ignored at
every level incl. duplicated unknown keys, document-order
first error, duplicate known field, AllowDeny unknown
variant vs unit-variant wording, struct/map/sequence
expected spellings, exe missing-required field order with
present-field errors beating missing-required; config.toml
decode agreement for the same arms; requirements is_empty
unknown-field arms for browser/computer/in-app-browser).

Production fixes from the deepened pins:
- BrowserUseConfigToml / BrowserUseOriginPolicyConfigToml /
  ComputerUseConfigToml / macos / windows / exe had no typed
  bodies in codex_config_extensions.ml (field-name lists
  only); strict decode, Serialize-shaped encode and derived
  Debug bodies added with upstream semantics (unknown fields
  ignored, BTreeMap sorting, duplicate/missing wording).
- FArrayTableReq spelled a non-array value "a sequence of
  struct X" and a non-table element "a map"; serde's Vec
  expects "a sequence" and the element struct expects
  "struct X" (both the direct and flatten arms).  This also
  corrects skills.config / tool_suggest / credential-file /
  mitm replacement+header lists sharing the arm.
- requirements_toml_is_empty counted unknown fields as
  content for browser origin policies, computer_use
  (top level and macos/windows subtables) and in_app_browser;
  upstream is_empty runs over the decoded structs where
  unknown fields were ignored, so only present known fields
  count now.

ococ overlap registration (registration only, no linking):
ococ has no browser/computer-use config surface (its
permission ruleset carries opencode semantics, registered
in earlier rounds).  Nothing verified to reuse.  No reuse
was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): config_test 288, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47, sandbox surface 56.  Remaining: 0 unregistered,
0 blocked.
Long tail, honestly: the typed encode is a T.value in
declaration order, not toml text rendering (table-header
placement is the toml serializer's); duplicate known fields
are only reachable programmatically since TOML text rejects
duplicate keys at parse; the requirements validator keeps
its own pinned wording for exes/request_headers entries
rather than the serde struct wording; Windows WTF-8 OsStr
Debug (unpaired surrogates) is platform capture; async
transport / OAuth session manager / production-loader
timing stay with their owning tracks.

## Completeness deepening round 57 (2026-12-25)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(291 total).  No new file.

Cluster: GuardianModelPolicy catalog JSON + GuardianScope
classification (protocol openai_models/guardian.rs, previously
only the legacy loader/resolve arms plus a string-pair
policy_of_fields that dropped the boolean fields).  Exact pins
in three new checks (~55 assertion arms: upstream future
mode/scope/null fixture, empty object defaults, initial_cua_call
/ sandboxed_exec_commands carried and null-as-None, unknown
unscored string to InvalidateScore, duplicate known field vs
duplicated unknown ignored, document-order first error, enum /
boolean / struct Unexpected wording incl. unit value for null;
encode skip-None + always other_tools/unscored in declaration
order, Unknown round trip, derived Debug spelling,
scoring_enabled ignoring other_tools, disable_scoring forcing
other_tools Synchronous and keeping Unknown,
allows_initial_cua_call explicit-over-inferred; review_mode
omitted-Disabled / NativeTool-Synchronous, mcp server and
codex_apps connector classification, node-repl namespace
precedence over flat names, request_permissions namespace arms,
shell/patch/unknown tool arms, multi-agent NativeTool arms,
ModelInfo legacy-bit override arms).

Production fixes from the deepened pins (all in
codex_config_guardian_model_policy.ml): decode_policy_json /
encode_policy_json / debug_policy had no bodies (catalog bool
fields were silently dropped by policy_of_fields, which stays
for its string-pair callers); GuardianScope, review_mode,
scope_for_tool / for_mcp_server / for_mcp_connector /
for_multi_agent_tool, is_node_repl_backed_* and the ModelInfo
guardian_review_mode / computer_use_review_required arms had
no bodies; all added with upstream semantics.

ococ overlap registration (registration only, no linking):
ococ has no guardian model-policy surface.  Nothing verified
to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 291, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: policy_of_fields remains a string-pair
shim for the misc unit-surface pins (bool fields only via
decode_policy_json); JSON number Unexpected spelling keeps the
wire spelling for floats rather than Rust f64 Display
normalization; ts-rs/schemars shapes for the policy stay with
the schema track; async guardian refresh stays in
codex_config_guardian_policy_refresh.

## Completeness deepening round 58 (2026-12-25)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(294 total).  No new file.

Cluster: hook_config.rs HooksToml / HookStateToml typed serde
surface plus HooksFile / ManagedHooksRequirementsToml encode
(previously only the shallow raw-events extractor in
Codex_config_extensions, which silently dropped ill-typed state
entries, and decode-only HooksFile/managed with no encode or
Debug).  Exact pins in three new checks (~45 assertion arms:
upstream inline-events-and-state fixture typed, empty/default,
BTreeMap sort + repeated-key last-wins, unknown keys dropped at
both levels, null Option fields, trusted_content_hash carried;
enabled/trusted_hash/state/state-entry Unexpected wording,
duplicate enabled/state, non-table struct wording; encode
14 flattened events in declaration order + state last sorted
skip-None, empty-state skip, matcher null, HooksFile
description skip-None + round trip, managed dirs null-when-unset
then flattened events, handler_count; derived Debug spelling
for HookStateToml/HooksToml/HooksFile; flatten order: state
decodes inline so its error beats an earlier ill-typed event,
events error in document order, repeated known event is
duplicate-field at second sighting with ill-typed first
sighting erroring first, HooksFile single-pass unknown vs
ill-typed order + duplicate description/hooks, managed JSON
dirs-inline-before-events + duplicate managed_dir).

Production fixes from the deepened pins (all in
codex_config_hook_handler_config.ml): hook_state/hooks_toml
types with defaults, decode_hook_state_json/_toml,
decode_hooks_toml_json/_toml, decode_managed_hooks_
requirements_json, matcher_group/events/hook_state/hooks_toml/
hooks_file/managed_hooks encode, hook_state/hooks_toml/
hooks_file Debug, managed_hooks_handler_count had no bodies;
decode_events previously errored in declaration order and
accepted repeated event keys (now document order +
duplicate-field); decode_hooks_file_json previously reported
an unknown key ahead of an earlier ill-typed field and
accepted repeated fields (now single document-order pass).

ococ overlap registration (registration only, no linking):
ococ has no hook state / HooksToml surface (trusted_hash hits
are occx-side only).  Nothing verified to reuse.  No reuse was
available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 294, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: the shallow Ext.decode_hooks_toml raw
extractor remains for its misc unit-surface pins (typed path
is decode_hooks_toml_toml); handler/group duplicate-field
checks stay out (lookup-based decode); TOML serialization of
None managed dirs (toml crate None handling) stays with the
write-back surface, encode here is the JSON-value spelling;
schemars shapes stay with the schema track.

## Completeness deepening round 59 (2026-12-25)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(297 total).  No new file.

Cluster: tui_effects.rs + tui_rendering.rs + tui_mouse_scroll.rs
+ workspace_announcements.rs typed serde surface (previously
only the lenient decode_tui_effects/decode_tui_rendering
extractors that silently defaulted ill-typed fields, the bare
mouse-scroll validator, and announcement validation over
already-typed records).  Exact pins in three new checks
(~45 assertion arms: serde(default) all-true defaults and
partial tables, unknown keys ignored even repeated/ill-typed
(deny_unknown_fields is schemars-only), document-order first
error, duplicate known field at second sighting with ill-typed
first sighting erroring first, struct/boolean Unexpected
wording, encode all-fields declaration order + round trip,
derived Debug spellings; mouse-scroll integer widening,
finite-positive custom wording beating type wording for
0/-0.0/inf/nan, f64 type wording, schema exclusiveMinimum;
announcement required/Option fields, missing-field declaration
order after the map with present ill-typed beating missing,
duplicate id/title, deserialize_map expecting wording, Vec arm
always Some with file order, whole-Vec element decode before
validation, duplicate-id validation wording, derived Debug
with Option rendering and string escapes).

Production fixes from the deepened pins (all in
codex_config_tui.ml): decode_tui_effects_toml /
decode_tui_rendering_toml strict Deserialize, encode and Debug
for both structs, decode_mouse_scroll_speed_toml plus the
schema exclusive-minimum pin, and
decode_workspace_announcement_toml /
decode_workspace_announcements_toml / debug_workspace_
announcement had no bodies; all added with upstream semantics.
The lenient extractors and the requirements validator's own
pinned wording stay for their existing callers.

ococ overlap registration (registration only, no linking):
ococ's tui_effects surface carries opencode animation
semantics and it has no TuiEffects/TuiRendering config,
mouse-scroll-speed, or workspace-announcement surface.
Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 297, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: the lenient decode_tui_effects /
decode_tui_rendering extractors remain for their existing
callers (strict path is the _toml decode); encode is a T.value
in declaration order, not toml text rendering; duplicate known
fields are only reachable programmatically since TOML text
rejects duplicate keys at parse; WorkspaceAnnouncementToml has
no Serialize upstream so no encode arm exists; schemars shapes
stay with the schema track.

## Completeness deepening round 60 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(300 total).  No new file.

Cluster: application_requirements.rs +
application_storage_requirements.rs +
in_app_browser_requirements.rs typed serde surface (previously
only the lenient decode_application_network extractor, which
silently defaulted ill-typed enabled, ignored unknown keys,
accepted any permission string, left domains in document
order, and invented its enum/map error wording, plus bare
storage record helpers and the import-allowed predicate).
Exact pins in three new checks (~85 assertion arms: network
enabled default/explicit, domain normalization + BTreeMap
order, exact-duplicate last-wins vs ill-typed first sighting,
unknown-variant and enum Unexpected wording, deny_unknown
document order vs ill-typed fields, duplicate enabled/domains,
struct Network wording, domain validation only after the whole
struct decodes, invalid-domain matrix incl. label/total length
boundaries and the 253-char valid edge, duplicate-after-
normalization naming the colliding original in sorted order;
application/storage deny_unknown + duplicate + struct wording,
document order across sub-tables, present-network vs
present-empty-storage is_empty asymmetry, absolutize
normalization, relative-path original-spelling errors,
path-string Unexpected wording, home expansion for ~, ~/ and
~// with ~user still rejected, desktop apply projection, and
exact-requirement zip overlap incl. extension segments;
in-app-browser unknown keys ignored even repeated/ill-typed
(no deny_unknown_fields), duplicate known field, boolean
Unexpected wording, only-Some(false)-denies, derived Debug
spellings for all four structs).

Production fixes from the deepened pins (all in
codex_config_extensions.ml): decode_application_network is now
the strict custom Deserialize (inner Network deny_unknown,
BTreeMap raw decode, post-struct normalization/validation);
decode_application_requirements_toml,
decode_application_storage_toml (deserialize_absolute_path
with supplied effective home), application_storage_apply_to_
desktop, application_storage_exact_requirement,
application_requirements_is_empty,
decode_in_app_browser_requirements_toml,
in_app_browser_import_allowed and the four Debug bodies had
no bodies; all added with upstream semantics.  The two older
shallow pins that asserted the invented enum/map wording were
corrected to the serde wording.

ococ overlap registration (registration only, no linking):
ococ has no application-network/storage or in-app-browser
requirements surface.  Nothing verified to reuse.  No reuse
was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 300, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: none of the three tables derives
Serialize upstream so no encode arm exists; home expansion
takes the effective home as a parameter (the guard/thread-
local lookup stays with the loader), and Windows path
normalization stays platform capture; desktop apply models
the HashMap as an assoc list (replacement in place, append
otherwise); duplicate known fields are only reachable
programmatically since TOML text rejects duplicate keys at
parse; schemars shapes stay with the schema track.

## Completeness deepening round 61 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(303 total).  One new semantic file
(codex_config_browser_computer_requirements.ml, ~430 lines).

Cluster: browser_computer_use_requirements.rs typed serde
surface (previously only field-name lists plus the raw-table
is_empty approximation; the config.toml variants were typed in
round 56).  Exact pins in three new checks (~80 assertion arms:
browser requirements defaults and explicit false, unknown keys
ignored even repeated/ill-typed incl. sibling iab spellings,
boolean Unexpected wording, duplicate known field,
document-order first error across sub-tables, struct wording;
origin policy requirements-only auto_review/persistent_approval
and the turn/thread lifetime enum unknown-variant and
enum-Unexpected wording, AllowDeny unknown-variant and
enum-Unexpected wording, origins BTreeMap order with
exact-duplicate last-wins after decoding every sighting,
is_empty present-but-empty extension/default-policy/origins
vs present empty request_headers and present false scalars;
request header deny_unknown_fields document order vs ill-typed
and missing fields, missing name/value declaration order,
duplicate name, sequence/struct wording, extension unknown
keys ignored, list order kept, hand-written redacted Debug
incl. inside the parent with the secret absent; computer
requirements scalars, macos/windows struct wording,
bundle_ids/aumids BTreeMap order with duplicate last-wins,
windows exe missing publisher/product/access order with
present-field errors beating missing, is_empty present empty
maps/list, derived Debug spellings for all structs).

Production fixes from the deepened pins: the requirements
structs had no typed bodies; decode, is_empty and Debug for
BrowserUseRequirementsToml / BrowserUseOriginPolicyToml /
BrowserUseExtensionRequirementsToml / RequestHeaderToml /
ComputerUseRequirementsToml / macos / windows / exe added in
the new file with upstream semantics.  bc_allow_deny spelled a
non-string value with invented wording ("invalid type: unit
variant, expected string only"); serde expects "enum
AllowDenyRequirementToml" — fixed, and the three round-56 pins
asserting the invented wording corrected.  bc_allow_deny_map
kept exact-duplicate keys; BTreeMap insert is last-wins —
fixed (also corrects the config variants sharing the arm).

ococ overlap registration (registration only, no linking):
ococ has no browser/computer-use requirements surface.
Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 303, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: only AllowDenyRequirementToml derives
Serialize upstream so no encode arm exists; the raw-table
is_empty approximation in requirements_typed_surface stays for
its existing callers; duplicate known fields and duplicate
map keys are only reachable programmatically since TOML text
rejects duplicate keys at parse; schemars shapes stay with
the schema track.

## Completeness deepening round 62 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(306 total).  One new semantic file
(codex_config_provider_requirement_projection.ml, 230 lines).

Cluster: mcp_requirements.rs matching/validation edges +
model_provider_requirements.rs selection rules and projection
arms.  Exact pins in three new checks (~78 assertion arms:
cross-transport requirement/server pairs never match, identity
command exact/case-sensitive with args ignored, command matcher
arity and positional exact/prefix incl. empty prefix/exact and
over-long prefix, regex full-value anchoring with later
alternative and invalid regex matching nothing, url matcher
against upstream_url incl. empty-string override, validation
identity/exact/prefix always ok, url invalid-regex wording with
no index prefix, command arg index wording with first-invalid
wins, valid-but-unwrappable (?x) comment wording; provider
default pin precedence incl. pin outside the allowed list and
empty-string pin, manages_chatgpt_route openai/managed
supports_codex_backend_routes arms incl. trailing-slash suffix
and non-OpenAI name, check_model_provider PermissionDenied kind
with exact empty-allowed / not-permitted / missing-definition
wording incl. toml key quoting for spaced and dotted ids,
openai exempt from managed definition, allows mirror;
to_config absent vs empty definitions, serde shape of a valid
definition, InvalidData kind with exact empty-name / reserved
openai / sorted lmstudio+ollama / aws-on-gateway wording,
openai model_catalog_url-only allowed; apply non-table config
untouched, default or_insert with local model_providers and
openai_base_url stripped and chatgpt_base_url kept when the
route is unmanaged, existing model_provider kept even when not
allowed with chatgpt_base_url stripped when managed, empty
allowed list strips and inserts nothing, no allowed list
strips nothing while definitions still merge overwriting
same-id locals in place, non-table local model_providers
replaced, definitions without a model_providers table merge
nothing).

Production fixes from the deepened pins: to_config and apply
had no bodies; both added in the new file with upstream
semantics, together with the typed validate_model_providers
form (reserved IDs first, then bedrock-override / aws-only /
non-empty name / gcp credential file / validate) and the
io::ErrorKind tagging (check PermissionDenied, to_config
InvalidData) that the existing string-only check dropped.
Selection rules and MCP matching/validation bodies already
matched upstream; no deviation found there.

ococ overlap registration (registration only, no linking):
ococ has no managed-provider or MCP server requirements
surface.  Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 306, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: HashMap iteration order upstream is
unspecified, so which invalid definition errors first among
several is unspecified there and assoc order decides here;
the toml::Table assoc model replaces in place and appends new
keys; apply is a pure projection of the upstream in-place
mutation; schemars shapes stay with the schema track.

## Completeness deepening round 63 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(309 total).  One new semantic file
(codex_config_profile_toml.ml, 908 lines).

Cluster: profile_toml.rs ConfigProfile / ProfileTui typed serde
surface (previously only the field-name list plus the scalar
field-check table in codex_config_toml_types).  Exact pins in
three new checks (~78 assertion arms: empty/default and full
scalar decode, unknown keys ignored even repeated/ill-typed
(programmatic table; TOML text rejects duplicate keys at
parse), duplicate known field before the second value decodes
vs ill-typed first sighting, document-order first error,
string/boolean Unexpected wording, approvals_reviewer
guardian_subagent alias decoding with canonical-only
unknown-variant wording and unit-variant wording, sandbox /
summary / verbosity / personality / web_search unknown-variant
lists, open-ended reasoning effort incl. Custom and the empty
rejection, approval on-failure alias / granular missing-field
/ unknown-variant list, AbsolutePathBuf resolution against the
supplied base/home incl. ~, ~/ and ~user-relative joins,
absolute normalization, path-string and sequence wording,
struct ConfigProfile wording; tools web_search untagged
bool-to-None / table-to-config / ill-typed-known-field and
non-bool-non-table untagged wording, unknown keys ignored in
tools and web_search, materialized defaults
experimental_request_user_input=true / update_plan=false /
image_generation=codex_home, enabled/storage/history wording,
duplicate history, struct ToolsToml wording, notes recent
variants; analytics/tui/windows struct and enum wording with
unknown keys ignored; features reusing the top-level
FeaturesToml decoder incl. untagged FeatureToml and struct
FeaturesToml wording; Serialize arm canonical spellings
(guardian_subagent -> auto_review, on-failure -> on-request,
granular externally-tagged table), None omitted in declaration
order, materialized tool defaults encoded; derived Debug
spellings for ProfileTui / AnalyticsConfigToml / WindowsToml /
ToolsToml / NotesToolConfig; loader Ty.decode wiring for
profile tools paths and approvals_reviewer wording at top
level and under profiles).

Production fixes from the deepened pins: profile_fields was
missing the tools field entirely, so a profile's ToolsToml
sub-table was never shape-checked (fail-open) — tools_toml_check
is now shared by the top-level [tools] table and
ConfigProfile.tools, and profile_fields follows declaration
order (tui before windows).  ApprovalsReviewer unknown-variant
wording listed the guardian_subagent alias as a third variant
at every FEnum site (top level, profile, apps default/per-app/
tool/link); the new FEnumAlias field check accepts the alias
but lists only `user` or `auto_review`, matching serde.  The
typed ConfigProfile / ProfileTui / AnalyticsConfigToml /
WindowsToml / ToolsToml decode, encode and sub-struct Debug
bodies had no bodies; all added in the new file with upstream
semantics.

ococ overlap registration (registration only, no linking):
ococ has no ConfigProfile surface.  Nothing verified to
reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 309, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: features keeps the raw entries after
validation, so FeaturesToml structured-field Debug/Serialize
order stays unpinned; AbsolutePathBuf resolution takes the
guard base/home as parameters (the loader guard lookup stays
with the loader) and Windows path normalization stays platform
capture; duplicate known fields are only reachable
programmatically since TOML text rejects duplicate keys at
parse; schemars shapes stay with the schema track.

## Completeness deepening round 64 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(312 total).  One new semantic file
(codex_config_permission_profile_toml.ml, 1599 lines).

Cluster: permissions_toml.rs typed serde surface (previously
field-name lists, the loader shape-check table, and a lenient
extractor in codex_config_permissions).  Exact pins in three
new checks (~110 assertion arms: profile/network unknown keys
ignored even repeated/ill-typed (schemars-only deny), duplicate
known field before the second value decodes vs ill-typed first
sighting, document-order first error, struct wording;
workspace_roots/domains/unix_sockets/permissions flatten
BTreeMaps sorted with exact-duplicate last-wins after decoding
every sighting; filesystem untagged Access/Scoped incl. the
none alias, empty-table Scoped, one-bad-scoped-value untagged
wording, glob_scan_max_depth direct-field-before-buffered-
entries, usize wording, serde-legal 0, duplicate glob,
is_empty ignoring glob; credentials unknown-ignored outside
vs CredentialFileRule deny_unknown_fields, missing
path/url_prefixes declaration order with present errors
beating missing, is_credentials_only, constrain_with sticky
false; mode/domain/socket derive-enum unknown-variant and
enum-Unexpected wording, allowed/denied/allow_unix_sockets;
mitm unchecked deny_unknown shape, version u8 range and
unsupported-version, hook required/defaults with ports u16
error beating missing host, query/headers string-list maps,
body raw, validate order version/actions/hooks incl. scoped
action/hook and empty action/operation, action/header
serde(default) missing name decoding to "", ProxySecretSource
externally-tagged arms, aws/body deny_unknown with port 443 /
max_body_bytes 8 MiB defaults, two-field unknown wording
(`placeholder` or `secret`), IndexMap duplicate hook
last-wins at first position; Serialize None omitted in
declaration order, unknown dropped, none re-encoded as deny,
sorted flatten maps, hook/action defaults materialized;
derived Debug spellings; apply_to_network_proxy_config
defaults, domain overlay normalize_host replacement keeping
the original spelling, mitm flag from limited mode, runtime
hooks skipping unknown actions with strip/inject extending
in selection order; legacy decode_profile strictness,
resolve merge over encoded typed profiles, loader wiring for
credential-rule unknown field, valid query/headers maps, and
mitm document order both ways).

Production fixes from the deepened pins: decode_profile
rejected unknown profile keys (serde ignores them) while
silently dropping ill-typed known fields (description = 1
decoded to None, non-bool workspace roots and malformed
credential rules vanished) -- fail-open on a security surface;
it is now the strict typed decode, and resolve_profile merges
the encoded typed profiles like upstream serialize-then-merge
(unknown keys drop, defaults materialize, none -> deny) with
the DeserializeProfileToml error wording instead of a bogus
undefined-profile name.  The loader check_mitm ran a
whole-tree unknown-field pre-scan before any shape check and
range-checked hook ports only after the missing-field check,
so an unknown key beat an earlier ill-typed field and
ports = [70000] without host reported missing host; it now
decodes in document order (unknown/duplicate/present-field
interleaved, missing at end of struct) and validates over
the effective IndexMaps.  Hook query/headers were checked as
maps of maps instead of maps of string lists, rejecting
valid hooks.  CredentialFileRule deny_unknown_fields was not
enforced in the loader (new FArrayTableDeny/FIntList/
FStringListMap checks, FTableDeny duplicate-field arm), and
duplicate known profile fields and duplicate
glob_scan_max_depth passed the loader check.  Two old pins
corrected to upstream: ports-before-missing-host and the
two-field unknown-field wording.

ococ overlap registration (registration only, no linking):
ococ lib/permission.ml is opencode ruleset semantics; it has
no permission-profile TOML surface.  Nothing verified to
reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 312, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: the legacy profile record still keeps
raw filesystem/network tables (now only after shape-checking);
mitm hook body is kept as the raw TOML value (JSON Debug
rendering approximated for float/table bodies); duplicate
known fields and duplicate map keys are only reachable
programmatically since TOML text rejects duplicate keys at
parse; schemars shapes stay with the schema track.

## Completeness deepening round 65 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(315 total).  One new semantic file
(codex_config_shell_environment_policy_toml.ml, 191 lines).

Cluster: shell_environment_policy.rs typed serde surface
(previously the round-55 decode/validate/From bodies, with no
Serialize/Debug/Default bodies).  Exact pins in three new
checks (~90 assertion arms: unknown keys ignored even
repeated/ill-typed (schemars-only deny), duplicate known field
before the second value decodes vs ill-typed first sighting,
document-order first error both directions, struct wording;
inherit/filter derive-enum unknown-variant and enum-Unexpected
wording incl. table/sequence/bool arms and case-sensitive
spellings; bool/list/map scalar arms, datetime deserializing
into String fields and variant spellings; filters BTreeMap
sorted with exact-duplicate last-wins after decoding every
sighting, set HashMap exact-duplicate last-wins in canonical
sorted form; mix validation after decode with empty-Some
still mixing and present-field errors beating mix,
case-duplicate later key in BTreeMap order (incl. Unicode),
mix beating case-duplicate; overlay validator extracting
only exclude/include_only/filters in fixed order over document
order, non-filter fields ignored ill-typed, non-table policy
passing, extracted-key first sighting winning vs filter
pattern last sighting; Serialize None omitted in declaration
order, unknown dropped, empty arrays/maps materialized,
sorted maps, no re-validation on encode, round trip; derived
Debug spellings; From defaults, filters fold, legacy
order/duplicates; ConfigToml wiring path+wording incl.
duplicate known field and exact-duplicate filter through
Ty.decode).

Production fixes from the deepened pins: inherit is a derive
enum, but both decoders reported a non-string with the
custom string-only "unit variant" wording, and the ConfigToml
decoder reported a non-string filter value as "expected a
string" instead of the enum wording.  An exact-duplicate
filter key was reported as a case duplicate (the BTreeMap
keeps the last sighting) in both decoders, a duplicated known
field silently kept its first sighting in the ConfigToml
decoder, set duplicates were kept instead of HashMap
last-wins, and datetime values in exclude/include_only/set
were rejected instead of deserializing into String.  The
loader carried a private copy of the overlay validator whose
string-list errors lacked the shared validator's
"at shell_environment_policy.<field>" suffix; it now delegates
to the one validator.  Two old pins corrected to upstream
(inherit = 1 and filters A = 1 wordings).

ococ overlap registration (registration only, no linking):
ococ has no shell-environment policy surface.  Nothing
verified to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 315, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: set iteration order is unspecified
upstream (HashMap) and canonicalized sorted here, including
in Debug; duplicate known fields and duplicate map keys are
only reachable programmatically since TOML text rejects
duplicate keys at parse; the runtime ShellEnvironmentPolicy
Debug (WildMatchPattern rendering) stays unpinned; schemars
shapes stay with the schema track.

## Completeness deepening round 66 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(318 total).  One new semantic file
(codex_config_skills_config_toml.ml, 408 lines).

Cluster: skills_config.rs typed serde surface (previously the
round-55 selector/rules bodies and a bool-only strict-validity
gate, with no decode/encode/Debug bodies).  Exact pins in three
new checks (~117 assertion arms: schemars-only deny unknown keys
ignored even repeated/ill-typed at SkillsConfig/Bundled/
SkillConfig level vs ScopedSkillsConfig serde
deny_unknown_fields in document order both directions;
duplicate known field before the second value decodes vs
ill-typed first sighting, document-order first error both
directions, struct wording at every level; catalog_layout
derive-enum unknown-variant (case-sensitive, datetime spelling)
and enum-Unexpected wording incl. table/sequence/bool/float
arms; NonZeroUsize zero/negative invalid-value vs other-type
invalid-type arms and i64-max; SkillConfig.enabled required
with missing-field at end of entry beating the next element and
losing to present-field errors; datetime name decoding;
AbsolutePathBuf path absolutize-normalized, relative/dot/empty/
tilde/~user spellings failing without a base before home
expansion, and with a base resolving relative, expanding
~/~ against the guard home, ~user staying relative, absolute
ignoring the base, empty meaning the base; Scoped duplicate
required and datetime elements; Serialize None/empty-vec
skipped in declaration order, unknown dropped,
bundled/enabled materialized, no re-validation on encode,
round trip; derived Debug incl. AbsolutePathBuf tuple and
NonZeroUsize inner; catalog default/is_grouped; ConfigToml
wiring path+wording incl. datetime/relative path under the
guard, missing enabled, duplicate known field through
Ty.decode).

Production fixes from the deepened pins: the ConfigToml
decoder reported a non-string catalog_layout with the custom
string-only "unit variant" wording instead of the derive-enum
"expected enum SkillCatalogLayout" (new FDeriveEnum check;
other FEnum fields keep their wording pending their own pins),
and rejected a datetime path spelling (FPath/FPathList now
accept Datetime like FString).  skills_config_strictly_valid
accepted a relative SkillConfig.path, but the
TryFrom<toml::Value> decode bundled/rules use installs no
base guard, so upstream fails the whole decode (bundled
re-enables, the rules layer skips); it now requires an
absolute spelling and accepts a datetime name.
decode_skills_config silently dropped ill-typed fields and
defaulted a missing/ill-typed enabled to true -- fail-open on
an enablement surface; a malformed table now decodes to the
default whole, mirroring warn-and-skip.  The scoped consumer
pre-scanned unknown keys over the whole table (beating an
earlier ill-typed required), kept the first duplicate
required, and rejected datetime elements; it now decodes in
document order like the typed body.

ococ overlap registration (registration only, no linking):
ococ has no skills-config surface.  Nothing verified to
reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 318, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: the typed decode takes base/home as
injected facts (the live guard thread-locals and dirs
home_dir passwd fallback stay platform capture); Windows
path spellings (drive/UNC/backslash tilde arm) are not
pinned; duplicate known fields and duplicate unknown keys
are only reachable programmatically since TOML text rejects
duplicate keys at parse; schemars shapes stay with the
schema track.

## Completeness deepening round 67 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(321 total).  One new semantic file
(codex_config_apps_config_toml.ml, 668 lines).

Cluster: types.rs AppsConfigToml typed serde surface
(previously the round-28 flatten field-check table, with no
decode/encode/Debug bodies).  Exact pins in three new checks
(~110 assertion arms: schemars-only deny unknown keys ignored
even repeated/ill-typed at AppsDefaultConfig/AppConfig/
AppToolConfig/AppLinkConfig level; duplicate known field before
the second value decodes vs ill-typed first sighting,
document-order first error; _default direct decode with
duplicate _default beating buffered per-app errors and an
ill-typed first _default beating the duplicate; flatten apps /
tools / links HashMaps sorted canonical with exact-duplicate
last-wins after decoding every sighting; enabled /
destructive / open-world true defaults; ApprovalsReviewer
guardian_subagent alias with canonical-only unknown-variant
wording, AppToolApproval and ToolExposureSurface derive-enum
unknown-variant and enum-Unexpected wording incl. sequence and
datetime arms; struct wording at every level incl.
AppToolsConfig/AppLinksConfig; for_tool name-then-title,
restrict_to matrix, remove_tool_preapprovals at
default/app/tool/link scopes with None preserved; Serialize
enabled materialized, destructive/open-world skipped when true,
None skipped in declaration order with _default first, empty
tools/links/omit list materialized, alias canonicalized, round
trip; derived Debug incl. HashMap braces; ConfigToml wiring
path+wording incl. duplicate _default, plugin apps, and
approvals_reviewer at top level and under profiles).

Production fixes from the deepened pins: a duplicate _default
in [apps] (and the identical [plugins] shape) was silently
dropped -- the second sighting was never shape-checked
(fail-open); it is now a duplicate-field error before its
value decodes, beating buffered flatten errors.  PluginConfig
.apps was missing from the plugin field table entirely, so a
plugin's per-app settings (enabled, tools, links, approval
modes) were never shape-checked; the app field table is now
shared between [apps] and PluginConfig.apps.  ApprovalsReviewer,
AppToolApproval and ToolExposureSurface are derive enums, but
the ConfigToml decoder reported a non-string with the custom
string-only "unit variant" wording (FEnumAlias/FEnum/FEnumList;
new named FEnumAlias and FEnumList arms, FDeriveEnum for
approval modes, incl. the plugin mcp_servers approval mode and
the profile typed decoder, one old pin corrected); a datetime
spelling now deserializes as its string.  Non-table [apps] /
[plugins] reported "expected a map" instead of struct
AppsConfigToml / PluginsConfigToml, tools/links non-tables
reported "a map" instead of struct AppToolsConfig /
AppLinksConfig (new FStructMapOf check), and a non-table entry
inside a flatten map reported "a map" instead of its struct
name.  The typed AppsConfigToml cluster decode, encode, Debug,
for_tool, restrict_to and remove_tool_preapprovals bodies had
no bodies; all added in the new file with upstream semantics.

ococ overlap registration (registration only, no linking):
ococ has no apps-config surface.  Nothing verified to reuse.
No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 321, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: HashMap iteration order is unspecified
upstream and canonicalized sorted here, including in Debug and
encode; duplicate known fields and duplicate map keys are only
reachable programmatically since TOML text rejects duplicate
keys at parse; PluginMcpServerConfig.tools / ema_auth are
still missing from the plugin field table (plugins cluster);
the remaining FEnum fields keep their unit-variant wording
pending their own pins; schemars shapes stay with the schema
track.

## Completeness deepening round 68 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(324 total).  One new semantic file
(codex_config_plugins_config_toml.ml).

Cluster: types.rs PluginsConfigToml typed serde surface
(previously the round-28 FPlugins flatten field-check table,
with PluginConfig.apps added round 67, but no decode/encode/
Debug bodies).  Exact pins in three new checks (~95 assertion
arms: upstream types_tests plugin-activation scenario at all
three _default arms incl. allows_plugin matrix and round trip;
schemars-only deny unknown keys ignored even repeated/ill-typed
at PluginsDefaultConfig/PluginConfig/PluginMcpServerConfig/
McpServerToolConfig level and the Rust field name
has_unsupported_ema_auth ignored as unknown; ema_auth IgnoredAny
presence decode for boolean/integer/string/sequence/table
values with duplicate ema_auth erroring before its second
value; duplicate known field before the second value decodes
vs ill-typed first sighting, document-order first error;
_default direct decode with duplicate _default beating buffered
per-plugin errors and an ill-typed first _default beating the
duplicate; flatten plugins map sorted canonical with
exact-duplicate last-wins after decoding every sighting, same
for mcp_servers/tools entries; NonZeroUsize output_token_limit
zero/negative invalid-value and string/float/boolean
invalid-type wording; string and string-list wording with
datetime spellings decoding; AppToolApproval derive-enum
wording at server and tool level; struct wording at every level
incl. a-map wording for mcp_servers/apps/tools non-tables;
Serialize _default.enabled materialized, ema_auth = true
materialized exactly when present (renamed key, declaration
order), None and empty mcp_servers/apps/tools skipped, empty
enabled_tools materialized, _default first, maps sorted, round
trip incl. ema_auth presence; derived Debug incl. HashMap
braces and NonZeroUsize; restrict_output_token_limit matrix;
ConfigToml wiring path+wording incl. duplicate ema_auth).

Production fixes from the deepened pins:
PluginMcpServerConfig.tools and .ema_auth were missing from the
plugin field table entirely (registered as the round-67 long
tail), so a plugin MCP server's per-tool approval modes and
output_token_limit were never shape-checked -- an ill-typed or
zero output_token_limit and a bogus approval_mode loaded
silently (fail-open on a tool-policy surface), and a duplicate
ema_auth was silently dropped instead of the duplicate-field
error.  Both fields are now in the table in declaration order
(ema_auth as FAny for the IgnoredAny decode, tools as a
McpServerToolConfig map with the derive-enum approval check and
FNonZero usize).  The typed PluginsConfigToml cluster decode,
encode, Debug, allows_plugin and restrict_output_token_limit
bodies had no bodies; all added in the new file with upstream
semantics, reusing the round-67 AppConfig/AppToolApproval
bodies for PluginConfig.apps.

ococ overlap registration (registration only, no linking):
ococ has no plugins-config surface.  Nothing verified to
reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 324, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: HashMap iteration order is unspecified
upstream and canonicalized sorted here, including in Debug and
encode; duplicate known fields and duplicate map keys are only
reachable programmatically since TOML text rejects duplicate
keys at parse; PluginsDefaultConfig and PluginConfig derive no
Default upstream, so the default_* values are the empty-table
decode, not a Default impl; the raw-table
plugins_allows_plugin consumer in extensions still treats an
ill-typed enabled as absent (only reachable on an already
validated table); marketplaces ref_name vs the serde rename
"ref" is still unpinned (marketplaces cluster); the remaining
FEnum fields keep their unit-variant wording pending their own
pins; schemars shapes stay with the schema track.

## Completeness deepening round 69 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(327 total).  One new semantic file
(codex_config_marketplaces_config_toml.ml).

Cluster: types.rs MarketplaceConfig / MarketplaceSourceType
typed serde surface (previously only the FMapOf field-check
table; the round-68 long tail named the ref_name vs serde
rename "ref" pin).  Exact pins in three new checks (~96
assertion arms: empty/default decode incl. derived Default
value; full git + local entries with sorted canonical map and
round trip; schemars-only deny unknown keys ignored even
repeated/ill-typed and the Rust field name ref_name ignored as
unknown; duplicate known field (ref/auto_update/source_type)
before the second value decodes vs ill-typed first sighting,
document-order first error both directions; auto_update
string/integer/sequence/map wording; string-field wording with
datetime spellings decoding; MarketplaceSourceType derive-enum
wording for bogus/case/empty spellings, non-string arms and a
datetime spelling as unknown variant; sparse_paths non-sequence
and element wording, empty list, datetime element; struct
wording for non-table entries, a-map wording at top level;
duplicate map key last-wins after decoding every sighting;
Serialize auto_update always materialized, None options
skipped, empty sparse_paths materialized, renamed ref key in
declaration order with no ref_name key, maps sorted, round
trip; derived Debug incl. Rust field name ref_name and HashMap
braces; ConfigToml wiring path+wording incl. duplicate ref and
ignored duplicate ref_name).

Production fixes from the deepened pins: the marketplace field
table named the Rust field ref_name instead of its serde rename
"ref", so a marketplace's git ref was never shape-checked -- an
ill-typed `ref` loaded silently and a duplicate `ref` was
dropped instead of the duplicate-field error (fail-open), while
the unknown key ref_name was wrongly shape-checked and could
reject a config upstream accepts.  The table now uses "ref".
MarketplaceSourceType is a derive enum, but the table used the
custom string-only "unit variant" wording (FEnum); it is now
FDeriveEnum, so a non-string reports "expected enum
MarketplaceSourceType" and a datetime spelling deserializes as
its string (unknown variant).  The typed MarketplaceConfig
cluster decode, encode and Debug bodies had no bodies; all
added in the new file with upstream semantics.

ococ overlap registration (registration only, no linking):
ococ has no marketplaces-config surface.  Nothing verified to
reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 327, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: HashMap iteration order is unspecified
upstream and canonicalized sorted here, including in Debug and
encode; duplicate known fields and duplicate map keys are only
reachable programmatically since TOML text rejects duplicate
keys at parse; the raw-table marketplace consumers
(marketplace_edit upsert/remove) read/write the "ref" key
directly and were already rename-correct, not re-pinned here;
the remaining FEnum fields keep their unit-variant wording
pending their own pins; schemars shapes stay with the schema
track.

## Completeness deepening round 70 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(330 total).  One new semantic file
(codex_config_otel_config_toml.ml, 680 lines).

Cluster: types.rs OtelConfigToml / OtelExporterKind /
OtelHttpProtocol / OtelTlsConfig / OtelConfig typed serde
surface (previously only the FOtelExporter field-check arm,
with ToolResultLogConfig and RedactedString nested).
Exact pins in three new checks (~130 assertion arms: empty /
derived-Default decode; full document with every field, maps
sorted canonical, tls path absolutize-normalized, round trip;
unit variants as bare strings in each exporter slot vs the
struct-variant names as bare strings; unknown-variant wording
for bogus/case/empty/datetime spellings; enum-expectation
wording for integer/boolean/sequence/float exporter shapes;
map form with unit-variant payload ignored, unknown key,
empty and multi-key single-key error, struct-variant payload
shape wording for both variants; required endpoint/protocol
missing order with present-field errors beating missing;
OtelHttpProtocol derive-enum wording incl. datetime; headers
RedactedString transparency, ill-typed arms, datetime value,
duplicate header last-wins; tls snake_case Rust names ignored
ill-typed vs kebab ill-typed path-string wording, relative
path without a base, base resolution and ~/ expansion with
~user staying relative; protocol unknown inside otlp-grpc;
unknown keys ignored repeated/ill-typed, duplicate known
field before its second value, document-order first error
both directions; NonZeroU64 zero/negative invalid-value vs
other-type invalid-type arms; ToolResultLogConfig container
default 2048, usize negative/string arms, duplicate
max_bytes; scalar/map/tracestate ill-typed arms and struct
wording; Serialize all-None empty table, declaration order,
empty maps and empty headers materializing, tls None skipped
and empty tls materializing, kebab tls keys, unit exporters
as bare strings, no protocol key in otlp-grpc; is_explicit_otlp
matrix; effective defaults and overrides; agent/guardian
content-logging gates; derived Debug incl. redacted headers,
AbsolutePathBuf tuple, snake_case tls field names, NonZeroU64
inner, OtelConfig effective Debug; ConfigToml wiring
path+wording incl. duplicate ca-certificate and duplicate
exporter through Ty.decode).

Production fixes from the deepened pins: the FOtelExporter arm
accepted exporter = "otlp-http" / "otlp-grpc" as bare strings
-- the struct variants loaded silently instead of the
unit-variant error (fail-open on an exporter surface).  It
also rejected the map form of the unit variants
({none = ...}) as unknown variants, reported empty/multi-key
tables and every non-string shape with the custom string-only
"unit variant" wording instead of "expected map with a single
key" / "expected enum OtelExporterKind", and reported a
non-table struct-variant payload as an unknown variant
instead of the struct-variant wording.  The tls field table
shape-checked the snake_case Rust field names
(ca_certificate etc.) beside the kebab renames, so an
ill-typed unknown key could reject a config upstream accepts
(one old pin corrected to the kebab spelling); only the kebab
keys remain.  A `protocol` key inside otlp-grpc was
shape-checked though it is unknown there, and OtelHttpProtocol
used the unit-variant wording instead of the derive-enum
wording (now FDeriveEnum, datetime spelling included).  The
typed OtelConfigToml cluster decode, encode, Debug,
is_explicit_otlp, OtelConfig default/effective defaults and
content-logging gates had no bodies; all added in the new
file with upstream semantics.

ococ overlap registration (registration only, no linking):
ococ has no OTEL-config surface.  Nothing verified to reuse.
No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 330, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: HashMap iteration order is unspecified
upstream and canonicalized sorted here, including in Debug
and encode; duplicate known fields and duplicate map keys
are only reachable programmatically since TOML text rejects
duplicate keys at parse; the typed decode takes base/home as
injected facts (the live guard thread-locals stay platform
capture) and Windows path spellings are not pinned;
effective_of_toml applies defaults only -- the span/resource
attribute and tracestate sanitization with startup warnings
is core's resolve_config and stays with the otel provider
track; the remaining FEnum fields keep their unit-variant
wording pending their own pins; schemars shapes stay with
the schema track.

## Completeness deepening round 71 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(333 total).  One new semantic file
(codex_config_memories_config_toml.ml, 469 lines).

Cluster: types.rs MemoriesToml / MemoriesConfig plus
protocol memory_version.rs MemoryVersion typed serde surface
(previously only the FTable field-check arm, with the
no_memories_if_mcp_or_web_search alias already canonicalized
there).  Exact pins in three new checks (~120 assertion arms:
empty/derived-Default decode; full document with every field
and round trip; MemoryVersion v1/v2 vs bogus/case/empty/datetime
unknown-variant wording and integer/boolean/sequence/float/map
enum-expectation wording; alias decode, ill-typed alias,
alias+canonical in both orders and alias twice as duplicate
naming the canonical field before the second value, duplicate
known field and ill-typed-first ordering; unknown keys ignored
repeated/ill-typed; boolean fields not coerced; usize negative
invalid-value vs string/float invalid-type, zero and
over-clamp values decoding; i64 negatives and i64 extremes
decoding, float/string/bool not coercing; string fields
accepting a datetime spelling; document-order first error both
directions; non-table struct wording; Serialize all-None empty
table, declaration order, canonical alias key, out-of-clamp
values encoding as-is; MemoriesConfig Serialize-only body with
models skipping when None; derived Debug for both structs;
MemoryVersion to/of string, default and directory_name;
effective defaults, full override, version-only override
keeping other defaults; all six clamps at low/high/boundary;
consolidation service-tier normalization matrix fast/priority
to priority, flex, default, case variant, empty and custom
passing through; ConfigToml wiring path+wording incl. alias
canonical path, duplicate version through Ty.decode).

Production fixes from the deepened pins: the version field
used the custom string-only "unit variant" wording (FEnum)
instead of the derive-enum wording, so a non-string version
reported the wrong error and a datetime spelling was not an
unknown variant; now FDeriveEnum "MemoryVersion".  The typed
MemoriesToml decode/encode/Debug, MemoryVersion surface and
the MemoriesConfig effective defaults/clamps/service-tier
normalization, Serialize body and Debug had no bodies; all
added in the new file with upstream semantics.  The schemars
range annotations stay schema-only: serde accepts any in-type
value and only the effective conversion clamps (pinned).

ococ overlap registration (registration only, no linking):
ococ has no memories-config surface.  Nothing verified to
reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 333, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: usize values above the TOML i64 range are
unreachable from TOML text and not pinned programmatically;
the fresh-profile v2/dual-write selection described in the
field comments lives in core profile resolution, not in
MemoriesConfig::from (which defaults V1/false, pinned as
upstream); the remaining FEnum fields keep their unit-variant
wording pending their own pins; schemars shapes stay with the
schema track.

## Completeness deepening round 72 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(336 total).  One new semantic file
(codex_config_history_tool_suggest_toml.ml, 388 lines).

Cluster: types.rs History / HistoryPersistence /
AnalyticsConfigToml / FeedbackConfigToml /
ToolSuggestDiscoverableType / ToolSuggestDiscoverable /
ToolSuggestDisabledTool / ToolSuggestConfig typed serde surface
(previously only the field-check table arms for analytics /
feedback / tool_suggest and the hand-rolled decode_history
extractor).  Exact pins in three new checks (~140 assertion
arms: empty/derived-Default decode for the whole cluster; full
documents and round trips; HistoryPersistence derive-enum
wording for bogus/case/underscore/empty/datetime spellings and
integer/boolean/sequence/float/map enum-expectation wording;
max_bytes usize negative invalid-value vs string/float/boolean
invalid-type, zero and i64-max decoding; analytics/feedback
boolean not coerced; schemars-only deny unknown keys ignored
even repeated/ill-typed at every level and the Rust field name
kind ignored as unknown; duplicate known field before the
second value decodes vs ill-typed first sighting at history,
analytics, feedback, tool-suggest and entry level;
ToolSuggestDiscoverableType derive-enum wording incl. datetime;
id string wording with datetime spelling decoding and empty id
decoding; required type/id missing order with present-field
errors beating missing; container sequence/struct wording;
document-order first error both directions; non-table struct
wording for all four structs; Serialize persistence always
materialized with max_bytes skipping when None, enabled
skipping when None, both tool-suggest vectors materializing
even empty, entry type-then-id renamed key; enum to/of string;
derived Debug incl. Rust field name kind; plugin/connector
constructors and normalized trim matrix incl. Unicode
Pattern_White_Space (NBSP, ideographic space) trimming and
zero-width space not trimming; ConfigToml wiring path+wording
incl. duplicate history fields through Ty.decode).

Production fixes from the deepened pins: HistoryPersistence
and ToolSuggestDiscoverableType are derive enums, but
decode_history and the tool_suggest field table used the
custom string-only "unit variant" wording (FEnum), so a
non-string persistence/type reported the wrong error and a
datetime spelling was not an unknown variant; both now report
"expected enum HistoryPersistence" /
"expected enum ToolSuggestDiscoverableType" (FDeriveEnum in
the table).  decode_history also silently kept the first
sighting of a duplicate persistence/max_bytes (T.get
first-wins, no duplicate check in its document-order walk);
a duplicate known field is now the duplicate-field error at
the history path before its second value decodes.  The typed
cluster decode, encode, Debug, constructors and normalized
bodies had no bodies; all added in the new file with upstream
semantics.

ococ overlap registration (registration only, no linking):
ococ has no history / analytics / feedback / tool-suggest
config surface.  Nothing verified to reuse.  No reuse was
available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 336, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: duplicate known fields are only
reachable programmatically since TOML text rejects duplicate
keys at parse; usize values above the TOML i64 range are
unreachable from TOML text and not pinned programmatically;
normalized trims the Unicode Pattern_White_Space set (pinned
for NBSP/ideographic space) but invalid UTF-8 ids are
unreachable from TOML text; the remaining FEnum fields keep
their unit-variant wording pending their own pins; schemars
shapes stay with the schema track.

## Completeness deepening round 73 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(339 total).  One new semantic file
(codex_config_mode_enums_toml.ml, 329 lines).

Cluster: types.rs AgentsOverviewGrouping /
SessionPickerViewMode / ResumeCwdMode /
AuthCredentialsStoreMode / OAuthCredentialsStoreMode /
AuthKeyringBackendKind / WindowsSandboxModeToml /
UriBasedFileOpener typed serde surface (previously only
field-check table arms, opt_enum extraction and the profile
module's decode_enum).  Exact pins in three new checks
(~200 assertion arms: every variant of all eight enums
decodes, round-trips through to_string / of_string / encode
and prints derived Debug; bogus, empty, Rust-name/case and
datetime spellings are unknown variants listing canonical
spellings in declaration order; integer/boolean/float/
sequence/map shapes carry the derive "expected enum <Name>"
wording for all eight; derived Defaults Project / Dense /
File / Auto; AuthKeyringBackendKind manual Default both
cfg arms, Secrets on Windows and Direct elsewhere; as_str
for the three enums that define it and Display for
SessionPickerViewMode; defaults encode to their variant
strings; ConfigToml wiring path+wording for
cli_auth_credentials_store / mcp_oauth_credentials_store /
file_opener, tui.session_picker_view /
agents_overview_grouping / resume_cwd, windows.sandbox at
top level and under profiles, profiles.*.tui, and the typed
ProfileTui / WindowsToml decoders).

Production fixes from the deepened pins: all eight are
derive enums, but every wiring site used the custom
string-only "unit variant" wording (FEnum in the tui /
profile / windows field tables and the top-level
validate_field arms, opt_enum in the typed extraction,
decode_enum in Codex_config_profile_toml), so a non-string
value reported the wrong error and a datetime spelling was
not an unknown variant; all now report "expected enum
<Name>" (FDeriveEnum in the tables, new opt_derive_enum
extraction, new decode_derive_enum in the profile module).
The typed decode/encode/Debug/Default/as_str bodies had no
bodies; all added in the new file with upstream semantics.

ococ overlap registration (registration only, no linking):
ococ has no config mode-enum surface.  Nothing verified to
reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 339, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: AuthKeyringBackendKind has no
ConfigToml field upstream (consumed by the auth/keyring
layer), so only its typed surface is pinned, no wiring;
ResumeCwdMode / WindowsSandboxModeToml / UriBasedFileOpener
derive no Default upstream and none is invented here; the
remaining FEnum / opt_enum / decode_enum fields keep their
unit-variant wording pending their own pins; schemars
shapes stay with the schema track.

## Completeness deepening round 74 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(342 total).  One new semantic file
(codex_config_protocol_enums_toml.ml, 286 lines).

Cluster: protocol/src/config_types.rs
AutoCompactTokenLimitScope / ReasoningSummary / Verbosity /
SandboxMode / ApprovalsReviewer / Personality / WebSearchMode /
ForcedLoginMethod typed serde surface (previously only field-check
table arms, opt_enum extraction and the profile module's
decode_enum; ApprovalsReviewer was already derive-worded in the
field tables from round 67 but its extraction still used
opt_enum).  Exact pins in three new checks (~200 assertion arms:
every variant of all eight enums decodes, round-trips through
to_string / of_string / encode / Display and prints derived
Debug; bogus, empty, Rust-name/case/underscore and datetime
spellings are unknown variants listing canonical spellings in
declaration order; integer/boolean/float/sequence/map shapes
carry the derive "expected enum <Name>" wording for all eight;
ApprovalsReviewer guardian_subagent alias decoding, canonical
encode/Display and absence from unknown-variant wording; derived
Defaults Total / Auto / Medium / ReadOnly / User / Cached and
their encodings; Personality EnumIter declaration order and
derived Ord; WebSearchMode::restrict_to full 16-arm matrix;
ConfigToml wiring path+wording for all eight top-level fields
incl. datetime arms, profiles.* sandbox_mode /
model_reasoning_summary / model_verbosity / personality /
web_search, and the typed ConfigProfile decoder incl. valid
decode of all six profile fields).

Production fixes from the deepened pins: all eight are derive
enums, but the wiring sites used the custom string-only
"unit variant" wording (FEnum in the profile and remaining
field-check tables and the top-level validate_field arms,
opt_enum in the typed extraction, decode_enum in
Codex_config_profile_toml), so a non-string value reported the
wrong error and a datetime spelling was not an unknown variant;
all now report "expected enum <Name>" (FDeriveEnum in the
tables, opt_derive_enum extraction for its last seven callers,
decode_derive_enum in the profile module).  The typed
decode/encode/Debug/Default/Display/EnumIter/Ord bodies had no
bodies; all added in the new file with upstream semantics,
reusing the Codex_config_toml_types variant types.

ococ overlap registration (registration only, no linking):
ococ has no protocol config-enum TOML surface.  Nothing verified
to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 342, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: TrustLevel and AskForApproval are
deliberately excluded from this cluster because their loader /
approval wording is oracle-probed ("wanted string or table" vs
the merged unit-variant cause) and stays as is; Personality and
ForcedLoginMethod derive no Default upstream and none is
invented here; AutoCompactTokenLimitScope / ForcedLoginMethod
have no ConfigProfile field upstream, so only top-level wiring
is pinned; the remaining FEnum / decode_enum fields (tui
notification/copy/paste/alt-screen/pet-anchor, tools
image-generation storage and notes recent, browser-use /
auto-review / realtime and other nested tables) keep their
unit-variant wording pending their own pins; schemars shapes
stay with the schema track.

## Completeness deepening round 75 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(345 total).  One new semantic file
(codex_config_tui_tools_enums_toml.ml, 308 lines).

Cluster: config/src/types.rs NotificationMethod /
NotificationCondition / TuiPetAnchor / RightClickPaste /
CopyOnSelect, protocol/src/config_types.rs AltScreenMode /
WebSearchContextSize, config/src/config_toml.rs
ImageGenerationStorage / RecentNotes typed serde surface
(previously only field-check table arms and, for the three tools
enums, decode_enum in Codex_config_profile_toml).  Exact pins in
three new checks (~230 assertion arms: every variant of all nine
enums decodes, round-trips through to_string / of_string /
encode and prints derived Debug; bogus, empty, Rust-name/case/
underscore and datetime spellings are unknown variants listing
canonical spellings in declaration order; integer/boolean/float/
sequence/map shapes carry the derive "expected enum <Name>"
wording for all nine; derived Defaults Auto / Unfocused /
Composer / Auto / Auto / Auto / CodexHome / None and their
encodings; Display for the four enums that derive or implement
it upstream, every variant; [tui] wiring path+wording for all
six incl. the flattened notification pair at the parent path and
datetime arms, [tools] storage / recent wiring incl. datetime
arms, context_size staying inside the untagged
WebSearchToolConfigInput wording, profiles.*.tools storage /
recent, and the typed ToolsToml decoder incl. valid decode of
all three tools fields).

Production fixes from the deepened pins: all nine are derive
enums, but the wiring sites used the custom string-only
"unit variant" wording (FEnum / FEnumAtParent in the field-check
tables, decode_enum in Codex_config_profile_toml), so a
non-string value reported the wrong error and a datetime spelling
was not an unknown variant; all now report "expected enum
<Name>" (FDeriveEnum in the tables, new FDeriveEnumAtParent
keeping the flattened notification pair's parent path,
decode_derive_enum in the profile module, whose decode_enum had
no remaining callers and was removed).  The typed
decode/encode/Debug/Default/Display bodies had no bodies; all
added in the new file with upstream semantics, reusing the
Codex_config_profile_toml variant types for the tools enums.

ococ overlap registration (registration only, no linking):
ococ has no TUI / tools config-enum TOML surface.  Nothing
verified to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 345, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: WebSearchContextSize derives no Default
upstream and none is invented here; TuiPetAnchor /
RightClickPaste / CopyOnSelect / ImageGenerationStorage /
RecentNotes derive no Display upstream and none is invented
here; the loader-state generic validation wording ("expected a
string for `pet_anchor`" etc.) is a separate surface and stays
as is; the remaining FEnum fields (browser-use / auto-review /
realtime / responses process_mode and other nested tables) keep
their unit-variant wording pending their own pins; schemars
shapes stay with the schema track.

## Completeness deepening round 76 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check names
(348 total).  One new semantic file
(codex_config_policy_realtime_enums_toml.ml, 255 lines).

Cluster: config/src/browser_computer_use_requirements.rs
AllowDenyRequirementToml, config/src/config_toml.rs
CircuitBreakAction / ResponseProcessMode / RealtimeWsMode /
RealtimeTransport, protocol/src/protocol.rs
RealtimeConversationVersion (RealtimeWsVersion alias),
config/src/mcp_ema.rs McpEmaTokenEndpointAuthMethod typed serde
surface (previously only field-check table arms and the typed
browser/computer/EMA decoders).  Exact pins in three new checks
(~200 assertion arms: every variant of all seven enums decodes,
round-trips through to_string / of_string / encode and prints
derived Debug; bogus, empty, Rust-name/case/other-protocol
(private_key_jwt / none / web_rtc) and datetime spellings are
unknown variants listing canonical spellings in declaration
order; integer/boolean/float/sequence/map shapes carry the
derive "expected enum <Name>" wording for all seven; derived
Defaults Default / Streaming / V2 / Conversational / WebRtc /
ClientSecretBasic and their encodings; as_str for the EMA
method, every variant; [browser_use] default/origin policy
path+wording incl. datetime, [computer_use] default_app_access /
bundle_ids / aumids map-entry / windows exes access wiring,
[auto_review] / [responses] / [realtime] version/type/transport
wiring incl. datetime and legacy voice string, EMA method at
mcp_enterprise_managed_auth.idp and mcp_servers.*.oauth, and the
typed browser/computer/oauth/enterprise decoders incl. valid
decode).

Production fixes from the deepened pins: all seven are derive
enums, but the wiring sites used the custom string-only
"unit variant" wording (FEnum / FEnumMap in the field-check
tables, the mcp oauth checks), so a non-string value reported
the wrong error and a datetime spelling was not an unknown
variant; all now report "expected enum <Name>" (FDeriveEnum in
the tables, new FDeriveEnumMap keeping the bundle_ids / aumids
entry path).  The typed decoders also fail-opened or mis-worded:
decode_oauth silently mapped a bogus / private_key_jwt / none /
datetime / non-string token_endpoint_auth_method to None (now
unknown-variant / derive wording), the two enterprise decoders
omitted the expected-variant list (and the ema-authority one
rejected a datetime as an invalid type), and bc_allow_deny
rejected a datetime as an invalid type.  The typed
decode/encode/Debug/Default/as_str bodies had no bodies; all
added in the new file with upstream semantics, reusing the
Codex_config_extensions allow_deny type.

ococ overlap registration (registration only, no linking):
ococ has no browser/computer-use, auto-review, responses,
realtime or EMA config-enum TOML surface.  Nothing verified to
reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 348, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: AllowDenyRequirementToml derives no
Default upstream and none is invented here; none of the seven
implements Display upstream and none is invented here; the
Codex_config_mcp record type keeps its non-serde
Private_key_jwt / None_auth_method constructors for other
consumers, but they are unknown variants at every serde site;
the remaining FEnum fields (hooks onFailure, permissions
network mode / domains / unix_sockets, thread_store tag) keep
their unit-variant wording pending their own pins; schemars
shapes stay with the schema track.

## Completeness deepening round 77 (2026-12-26)

Registry unchanged this round (unit-surface files untouched
except three misc pin wordings; counts from the test run
below): the six unit-surface files register 640 check names,
all unique (upstream 147, requirements 160, loader 92, misc
135, cloud 59, model-provider 47); remaining unregistered 0,
blocked 0.  Three new config_test check names (351 total).
One new semantic file
(codex_config_hook_network_thread_store_toml.ml, 229 lines).

Cluster: protocol/src/hooks.rs HookFailurePolicy,
config/src/permissions_toml.rs NetworkDomainPermissionToml /
NetworkUnixSocketPermissionToml, network-proxy/src/config.rs
NetworkMode, config/src/config_toml.rs ThreadStoreToml typed
serde surface -- the last FEnum / FEnumMap field-check sites
(hooks onFailure, permissions network mode / domains /
unix_sockets, thread-store tag; no FEnum / FEnumMap /
FEnumAtParent site remains in the tables).  Exact pins in
three new checks (~165 assertion arms: every variant of the
four unit enums decodes, round-trips through to_string /
of_string / encode and prints derived Debug; bogus, empty,
Rust-name/case/other-surface (deny / none / read-only) and
datetime spellings are unknown variants listing canonical
spellings in declaration order; integer/boolean/float/
sequence/map shapes carry the derive "expected enum <Name>"
wording for all four; derived Defaults Continue / Full and
their encodings; Display and derived Ord (Allow < Deny) for
both permission enums; allows_method Full-everything vs
Limited GET/HEAD/OPTIONS incl. case arms; ThreadStoreToml
local/in_memory decode, tag-first encode, Debug, extra-key
ignoring, datetime id, missing/unknown/datetime/non-string
tag, duplicated tag/id, unknown-tag-beats-content and
non-table shapes; hooks onFailure command+mcp_tool wiring
incl. datetime and duplicated type/onFailure, permissions
network mode/domains/unix_sockets wiring incl. datetime,
experimental_thread_store wiring incl. datetime tag/id and
duplicated tag/id, and the typed hook / permission-profile /
application-network decoders incl. duplicate arms).

Production fixes from the deepened pins: all four unit enums
are derives, but the wiring sites used the custom string-only
"unit variant" wording, so a non-string value reported the
wrong error and a datetime spelling was not an unknown
variant; all now report "expected enum <Name>" (FDeriveEnum /
FDeriveEnumMap in the tables).  The typed decoders also
fail-opened or mis-worded: the hook handler decoder omitted
the expected-variant list for onFailure and for the handler
tag and silently kept the first duplicated onFailure / type
(duplicate first-wins; the table check likewise kept the
first duplicated handler type and rejected a datetime tag as
an invalid type), the permission-profile derive-enum decoder
and the application domain decoder rejected a datetime as an
invalid type, and the thread-store check kept the first
duplicated type / id, rejected a datetime id, and reported
a non-string tag as unit-variant.  The typed
decode/encode/Debug/Default/Display/Ord/allows_method bodies
had no exact bodies (ThreadStoreToml had no typed body at
all); all added in the new file with upstream semantics,
reusing the Codex_config_hook_handler_config and
Codex_config_permission_profile_toml types.  The three misc
hook_failure_policy pins now carry the derive expected list
(upstream asserts only is_err).

ococ overlap registration (registration only, no linking):
ococ has no hook-failure-policy, network permission-profile
or thread-store config-enum TOML surface.  Nothing verified
to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 351, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: NetworkDomainPermissionToml /
NetworkUnixSocketPermissionToml / ThreadStoreToml derive no
Default upstream and none is invented here; HookFailurePolicy
/ NetworkMode / ThreadStoreToml implement no Display upstream
and none is invented here; the requirements-validator enum
sites (all enums, this cluster included) keep their
"expected a string for <path>" convention pending that
validator's own pass; schemars shapes (incl. the
NetworkModeSchema mirror) stay with the schema track.

## Completeness deepening round 78 (2026-12-26)

Registry unchanged this round (unit-surface files untouched
except four analytics-format pin wordings; counts from the test
run below): the six unit-surface files register 640 check names,
all unique (upstream 147, requirements 160, loader 92, misc
135, cloud 59, model-provider 47); remaining unregistered 0,
blocked 0.  Three new config_test check names (354 total).
One new semantic file
(codex_config_requirements_enums_toml.ml, 293 lines).

Cluster: config/src/config_requirements.rs
MarketplaceAllowedSourceKind / WebSearchModeRequirement /
WindowsSandboxImplementationToml / AppToolResultSourceFormat /
SandboxModeRequirement, config/src/browser_computer_use_
requirements.rs BrowserUseAccessApprovalLifetimeToml,
config/src/requirements_exec_policy.rs
RequirementsExecPolicyDecisionToml typed serde surface
(previously only the requirements validator's enum-field /
enum-list helpers and the origin-policy fold).  Exact pins in
three new checks (~190 assertion arms: every variant of the
six derive enums decodes, round-trips through to_string /
of_string and prints derived Debug; bogus, empty, Rust-name/
case/other-surface (host-pattern / prompt_user / session /
read_only) and datetime spellings are unknown variants listing
canonical spellings in declaration order; integer/boolean/
float/sequence/map shapes carry the derive "expected enum
<Name>" wording for all six; AppToolResultSourceFormat known /
unknown / empty / datetime strings kept verbatim, non-string
shapes are the String wording, FromStr and derived Debug incl.
Unknown(".."); WebSearchModeRequirement Display, derived Ord
and From conversions both ways; SandboxModeRequirement encode
round-trip for all four variants incl. requirements-only
external-sandbox and From<SandboxMode>; wiring for
allowed_sandbox_modes / allowed_web_search_modes (element
order: early bogus beats later non-string and vice versa,
datetime elements), windows allowed_sandbox_implementations,
marketplaces allowed_sources source, browser_use origin-policy
access_approval_lifetime (default and per-origin), rules
prefix_rules decision, analytics_result_source format kept /
datetime / ill-typed, duplicated cluster fields at all seven
sites, and decode_requirements extraction strictness incl.
datetime-spelling decode).

Production fixes from the deepened pins: the validator
mis-worded or dropped arms -- a TOML datetime spelling was an
invalid type instead of an unknown variant (unknown_variant /
validate_enum_field / validate_enum_list / origin-policy fold,
so every enum site using those helpers is fixed), validate_
enum_list pre-scanned for non-strings and reported a later
ill-typed element ahead of an earlier bogus variant instead of
serde's element order, an unknown AppToolResultSourceFormat
was rejected even though upstream keeps it as Unknown(String)
so a higher-priority rule still overrides (four requirements
pins updated to the upstream semantics), duplicated cluster
fields were first-wins silent (origin policy fold;
validate_fields_in_document_order gained an opt-in
duplicate_in used by windows / marketplace allowed-source /
rules prefix rule / apps tool / analytics_result_source, the
second sighting erroring at its own document position; top-
level allowed_sandbox_modes / allowed_web_search_modes), and
decode_requirements silently dropped bogus / ill-typed /
duplicated allowed_*_modes elements (filter_map extraction;
now a document-order scan with the validator's wording, and
datetime spellings decode).  The typed decode/Debug/Display/
Ord/FromStr/From/encode bodies had no exact bodies; all added
in the new file with upstream semantics, reusing the
Codex_config_requirements sandbox_mode_requirement and
Codex_config_toml_types web_search_mode types.

ococ overlap registration (registration only, no linking):
ococ has no requirements-enum TOML surface.  Nothing verified
to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 354, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: only SandboxModeRequirement derives
Serialize upstream, so only it gets an encode body; the other
six are Deserialize-only and no Serialize / Default / Display
is invented (WebSearchModeRequirement Display and Ord are
upstream; its derived Hash is not pinned); SandboxMode_
Requirement::for_allowlist stays with the permission-profile
consumer; RequirementsExecPolicyDecisionToml::as_decision
stays with the exec-policy consumer; validate_fields sites
that did not opt into duplicate_in keep first-wins duplicate
behaviour pending their own pins; the requirements-validator
"for `path`" wording convention is kept as is; schemars
shapes stay with the schema track.

## Completeness deepening round 79 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147,
requirements 160, loader 92, misc 135, cloud 59,
model-provider 47); remaining unregistered 0, blocked 0.
Three new config_test check names (357 total).  One new
semantic file (codex_config_nested_config_toml.ml, 571
lines).

Cluster: config/src/config_toml.rs ForcedChatgptWorkspaceIds /
OrchestratorToml / CloudToml / FeatureToggleToml /
RolloutTraceToml / AutoReviewToml / ProjectConfig /
GoalsToml / GhostSnapshotToml / CodeModeToml / ResponsesToml
plus protocol/src/config_types.rs TrustLevel typed serde
surface (previously only the generic field-check table, the
hand-rolled decode_projects extractor and the loader-state
forced_chatgpt_workspaces extraction).  Exact pins in three
new checks (~140 assertion arms: empty tables decode to the
derived defaults and encode back to empty tables; full
tables incl. nested feature toggles, u32/usize/u64/i64/
NonZero widths at their edges, datetime string spellings;
unknown keys ignored repeated and ill-typed (schemars-only
deny, AutoReviewToml not even that); duplicated known fields
at every struct incl. ghost_snapshot alias + canonical in
both orders; non-table struct wording for all ten structs;
integer range/sign/nonzero/float wordings; CircuitBreakAction
/ ResponseProcessMode / TrustLevel derive-enum wordings incl.
datetime spellings; ghost aliases decode canonical with
negative i64 accepted; ForcedChatgptWorkspaceIds single /
empty / datetime / list-with-comma-element / empty-list,
comma guidance for string and datetime spellings, untagged
Repr wording for integer/table/boolean/mixed-list; encode
declaration order with None skipping and canonical ghost
keys, decode/encode round-trips, into_vec, is_trusted /
is_untrusted, TrustLevel Display, derived Debug for every
struct and both workspace-id variants; wiring through
Ty.decode for the valid full cluster document, per-field
path + message pins, duplicated trust_level, duplicated
project path last-wins with every sighting decoded,
duplicated cluster root fields before the second value
decodes with ill-typed-first precedence, the datetime comma
rejection, and loader-state extraction of datetime
spellings).

Production fixes from the deepened pins: decode_projects
kept the first sighting of a duplicated trust_level
(first-wins silent), reported a non-string trust_level as
"wanted string or table" instead of the TrustLevel derive
wording (datetime spellings likewise), and kept the first
sighting of a duplicated project path instead of the
HashMap last-wins with every sighting decoded; the
FWorkspaceIds check let a comma-bearing datetime spelling
through the custom comma-separated rejection; duplicated
cluster fields at the ConfigToml root (orchestrator / cloud /
rollout_trace / auto_review / goals / ghost_snapshot /
code_mode / responses / projects /
forced_chatgpt_workspace_id) were checked twice and
extracted first-wins instead of duplicate-field; and the
loader-state forced_chatgpt_workspaces extraction rejected
TOML datetimes that deserialize as their string spelling
(single and list elements).  The typed decode/encode/Debug/
Default/into_vec/is_trusted/Display bodies had no exact
bodies; all added in the new file with upstream semantics,
reusing the Codex_config_toml_types trust_level /
project_config types and the round-76 CircuitBreakAction /
ResponseProcessMode bodies.

ococ overlap registration (registration only, no linking):
ococ has no nested config-TOML struct surface.  Nothing
verified to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2, separate
build dir): config_test 357, upstream 147 (146 consistent /
1 drift / 0 blocked), requirements 160/160, loader 92/92,
misc 135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56.  Remaining: 0 unregistered, 0 blocked.
Long tail, honestly: ProjectConfig and
ForcedChatgptWorkspaceIds derive no Default upstream and
none is invented here; duplicated ConfigToml root fields
outside this cluster keep their existing checked-twice /
first-wins extraction behaviour pending their own pins;
schemars shapes stay with the schema track.

## Completeness deepening round 80 (2026-12-26)

Registry unchanged this round (unit-surface files' check
names untouched; counts from the test run below): the six
unit-surface files register 640 check names, all unique
(upstream 147, requirements 160, loader 92, misc 135, cloud
59, model-provider 47); remaining unregistered 0, blocked
0.  Three new config_test check names (360 total).  One new
semantic file (codex_config_realtime_tools_toml.ml, 571
lines).

Cluster: config/src/config_toml.rs MicrophoneChannels /
RealtimeAudioConfig / RealtimeConfig / RealtimeToml /
RealtimeAudioToml / ToolsToml / NotesToolConfig /
ExperimentalRequestUserInput / UpdatePlanToolConfig /
ImageGenerationToolConfig / WebSearchToolConfigInput plus
protocol/src/config_types.rs WebSearchLocation /
WebSearchToolConfig typed serde surface (previously only
the generic field-check table, the flattened profile-side
ToolsToml bodies of round 63 and the hand-rolled tools
extractor).  Exact pins in three new checks (~150
assertion arms: MicrophoneChannels untagged NonZeroU16
edges 1/65535/0/negative/65536/float/string/datetime/
boolean/table/list-with-ill-typed-element, as_slice,
untagged encode, derived Debug; empty tables decode to
the derived defaults; full realtime/audio/tools tables
incl. datetime string and enum spellings; RealtimeConfig
missing-field arms in declaration order with
present-field errors first (its fields carry no serde
default despite the derived Default); unknown keys
ignored repeated and ill-typed at every struct;
duplicated known fields at every struct incl. the
type/voice deserialize spellings; non-table struct
wording for all nine structs; legacy boolean web_search
decoding to None either way and the untagged
WebSearchToolConfigInput wording swallowing inner
context_size/allowed_domains/location/duplicate errors;
materialized sub-struct defaults (enabled true/false,
storage codex_home) with no invented Default for the
three sub-structs; WebSearchLocation/WebSearchToolConfig
merge overlay-wins with recursive location; encode
declaration order with None skipping, voice
skip_serializing and the legacy boolean never
re-emitted, decode/encode round-trips; derived Debug for
every struct; wiring through Ty.decode for the valid
full cluster document, per-field path + message pins,
duplicated tools/audio/realtime root fields before the
second value decodes with ill-typed-first precedence,
and extractor strictness below).

Production fixes from the deepened pins:
tools_web_search_config reported a non-bool non-table
web_search as "invalid type: ..., expected a boolean or
struct WebSearchToolConfig" instead of the untagged
WebSearchToolConfigInput wording, returned an ill-typed
web_search table unvalidated, and kept the first
sighting of duplicated tools / web_search fields;
tools_toml_of_raw silently defaulted an ill-typed
enabled / storage, dropped a non-table sub-table, an
ill-typed history and datetime storage / recent
spellings, and kept the first sighting of duplicated
fields at every level; and duplicated tools / audio /
realtime fields at the ConfigToml root were checked
twice and extracted first-wins instead of
duplicate-field.  The typed decode/encode/Debug/Default/
as_slice/merge bodies had no exact struct-level bodies;
all added in the new file with upstream semantics,
reusing the round-63 profile-side WebSearchLocation /
WebSearchToolConfig / NotesToolConfig types and
decoders, the round-75 ImageGenerationStorage /
RecentNotes / WebSearchContextSize bodies and the
round-76 realtime enum bodies.  Two config_test and two
upstream-unit expectations updated to the untagged
wording (check names and counts unchanged).

ococ overlap registration (registration only, no
linking): ococ has no realtime / audio / tools
config-TOML struct surface.  Nothing verified to reuse.
No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2,
separate build dir): config_test 360, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47, sandbox surface 56.  Remaining: 0 unregistered,
0 blocked.  Long tail, honestly: RealtimeAudioConfig
derives no serde upstream so no decode/encode body is
invented; the core consumer's RealtimeToml ->
RealtimeConfig resolution over the defaults and its
RealtimeAudioToml -> RealtimeAudioConfig field copy
stay with the consumer; From<WebSearchToolConfig> for
WebSearchConfig and the WebSearchFilters /
WebSearchUserLocation cluster stay for their own pin;
duplicated ConfigToml root fields outside the pinned
clusters keep their existing checked-twice / first-wins
extraction behaviour pending their own pins; schemars
shapes stay with the schema track.

## Completeness deepening round 81 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147,
requirements 160, loader 92, misc 135, cloud 59,
model-provider 47); remaining unregistered 0, blocked 0.
Three new config_test check names (363 total).  One new
semantic file (codex_config_agents_notice_toml.ml, 605
lines).

Cluster: config/src/config_toml.rs AgentsToml /
AgentRoleToml plus config/src/types.rs Notice /
ExternalConfigMigrationPrompts / SandboxWorkspaceWrite
typed serde surface (previously only the generic field-check
table and the hand-rolled sandbox_workspace_write
extractor).  Exact pins in three new checks (~105 assertion
arms: empty tables decode to the derived defaults; full
agents table incl. the max_threads alias, usize zero
(schemars range is schema-only), i32 edges, u64
job_max_runtime_seconds, datetime model spelling;
ReasoningEffort known / Custom / datetime / empty-custom-
error / non-string String wording and every variant's
derived Debug plus the Medium Default; flatten roles sorted
with direct fields interleaved, duplicated role last-wins
with every sighting decoded, flatten buffering (direct
error beats an earlier role error), role config_file
path-string wording and datetime spelling,
nickname_candidates sequence/element wordings; duplicated
direct fields incl. alias + canonical in both orders before
the second value; full notice incl. the renamed
hide_gpt-5.1-codex-max_migration_prompt key with the
snake_case Rust spelling ignored as unknown, BTreeMap
model_migrations / projects / project_last_prompted_at
sorted last-wins with every sighting decoded, map and
nested-struct shape wordings, duplicated known fields at
every struct; sandbox workspace write full table with
datetime writable_roots element, sequence / path-string /
boolean wordings, duplicated known fields; encode
declaration order with None skipping, canonical
max_concurrent_threads_per_session and renamed notice
spellings, flattened roles sorted after the direct fields,
materialized model_migrations / external prompts / sandbox
defaults always encoding, decode/encode round-trips;
derived Debug for every struct incl. AbsolutePathBuf tuple
spelling; wiring through Ty.decode for the valid full
cluster document, per-field path + message pins incl. the
alias canonical path and the flatten agents path, duplicated
agents / notice / sandbox_workspace_write root fields
before the second value with ill-typed-first precedence,
and extractor strictness below).

Production fixes from the deepened pins: duplicated agents
/ notice / sandbox_workspace_write fields at the ConfigToml
root were checked twice and extracted first-wins instead of
duplicate-field; duplicated known fields inside
sandbox_workspace_write kept the first sighting silently
(the extractor's document-order check had no duplicate
tracking); and a datetime writable_roots element was
rejected by the extractor even though AbsolutePathBuf
deserializes from the datetime string spelling (the
FPathList field check already accepted it).  The typed
decode/encode/Debug/Default bodies had no exact
struct-level bodies; all added in the new file with upstream
semantics, reusing the Codex_config_toml_types
reasoning_effort and sandbox_workspace_write types.

ococ overlap registration (registration only, no linking):
ococ has no agents / notice / sandbox-workspace-write
config-TOML struct surface.  Nothing verified to reuse.  No
reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2,
separate build dir): config_test 363, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47, sandbox surface 56.  Remaining: 0 unregistered, 0
blocked.  Long tail, honestly: AgentRoleToml.config_file /
writable_roots keep their path spelling here; resolution
against the defining config's base (AbsolutePathBufGuard)
and the relative-path rejection without a base stay with
the consumer; duplicated ConfigToml root fields outside
the pinned clusters keep their existing checked-twice /
first-wins extraction behaviour pending their own pins;
schemars shapes stay with the schema track.

## Completeness deepening round 82 (2026-12-26)

Registry unchanged this round (unit-surface files' check
names untouched; one upstream-unit expectation updated to
the untagged wording below; counts from the test run):
the six unit-surface files register 640 check names, all
unique (upstream 147, requirements 160, loader 92, misc
135, cloud 59, model-provider 47); remaining
unregistered 0, blocked 0.  Three new config_test check
names (366 total).  One new semantic file
(codex_config_tui_auxiliary_toml.ml, 513 lines).

Cluster: config/src/types.rs WindowsToml /
AnalyticsConfigToml / FeedbackConfigToml / Notifications /
TuiNotificationSettings / ModelAvailabilityNuxConfig /
QuickDial / StatusLineProviderId / StatusLineSelection /
BuiltinStatusLine typed serde surface (previously only
the generic field-check table).  Exact pins in three new
checks (~140 assertion arms: empty tables decode to the
derived defaults incl. materialized Enabled(true) / Auto /
Unfocused notification settings; full windows / analytics /
feedback / notification tables incl. datetime sandbox
spelling, renamed notification keys with the Rust field
names ignored as unknown, unknown keys ignored repeated
and ill-typed; duplicated known fields at every struct
before the second value with ill-typed-first precedence;
non-table struct wording for all seven structs;
Notifications untagged boolean / custom-list / empty-list
arms with bare-string, mixed-list, table and integer
shapes swallowed into the untagged wording; nux flatten
map sorted last-wins with every sighting decoded and u32
edges; QuickDial required input with present-field errors
beating missing, presets BTreeMap sorted last-wins, and
validate empty / unicode-whitespace-only / shell-prefix /
8,000-byte arms in upstream order; StatusLineProviderId
real deny_unknown_fields wording, missing server / tool
in declaration order, duplicate and ill-typed fields;
BuiltinStatusLine single-variant unknown-variant wording;
StatusLineSelection untagged builtin / datetime-default /
strict provider table with bogus-string, unknown / missing
/ duplicated provider fields and integer / list / boolean
shapes all swallowed; encode declaration order with None
skipping and materialized notification settings always
encoding, decode/encode round-trips; derived Debug for
every struct and untagged variant; wiring through
Ty.decode for the valid full cluster document, per-field
path + message pins incl. profiles.*.analytics / windows,
flattened notification keys at the tui path with a direct
theme error beating an earlier buffered notifications
error, duplicated analytics / feedback / windows / tui
root fields before the second value with ill-typed-first
precedence, and extractor strictness below).

Production fixes from the deepened pins: the
status_line_provider field check accepted any string
(only "default" decodes upstream), reported a bad
provider table as "struct StatusLineProviderSelection"
instead of the untagged StatusLineSelection wording,
rejected datetime server / tool spellings, and worded
other shapes as "enum StatusLineSelection" (now the full
untagged semantics); a non-table model_availability_nux
was "a map" instead of "struct
ModelAvailabilityNuxConfig"; and duplicated analytics /
feedback / windows / tui fields at the ConfigToml root
were checked twice and extracted first-wins instead of
duplicate-field.  The typed decode/encode/Debug/Default/
validate bodies had no exact struct-level bodies; all
added in the new file with upstream semantics, reusing
the round-73 WindowsSandboxModeToml and round-75
NotificationMethod / NotificationCondition bodies.  One
upstream-unit expectation updated to the untagged wording
(check names and counts unchanged).

ococ overlap registration (registration only, no
linking): ococ has no windows / analytics / feedback /
TUI-auxiliary config-TOML struct surface.  Nothing
verified to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2,
separate build dir): config_test 366, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47, sandbox surface 56.  Remaining: 0 unregistered, 0
blocked.  Long tail, honestly: the Tui struct itself
(effects / rendering / keymap / scalar fields) and the
single-digit preset slot rule stay with their consumers
pending their own pins; HashMap shown_count order is
canonical sorted here as it is not observable upstream;
duplicated ConfigToml root fields outside the pinned
clusters keep their existing checked-twice / first-wins
extraction behaviour pending their own pins; schemars
shapes stay with the schema track.

## Completeness deepening round 83 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147,
requirements 160, loader 92, misc 135, cloud 59,
model-provider 47); remaining unregistered 0, blocked 0.
Three new config_test check names (369 total).  One new
semantic file (codex_config_tui_toml.ml, 845 lines).

Cluster: config/src/types.rs Tui / TuiPetAnchor /
RightClickPaste / CopyOnSelect plus
protocol/src/config_types.rs AltScreenMode,
config/src/tui_keymap.rs TuiKeymap + the twelve context
structs and config/src/profile_toml.rs ProfileTui typed
serde surface (previously only the generic field-check
table; the Tui struct itself was round 82's long tail).
Exact pins in three new checks (~140 assertion arms: empty
table decodes the serde defaults, which differ from the
derived Default on the eight default_true fields; full
table incl. flattened notification keys, nested
default_hosts BTreeMap last-wins with every sighting
decoded, datetime theme / status_line element spellings,
materialized effects / rendering / keymap / presets / nux;
shape and scalar wordings; max_conversation_width u16
range before the at-least-20 custom wording,
sidebar_width_percent 0/100 decoding (schemars range is
schema-only) with u8 edges, mouse_scroll_speed integer
widening and finite-positive wording, usize reflow rows;
the four derive enums incl. kebab-case screen-bottom,
datetime spellings, unknown-variant and expected-enum
wordings, AltScreenMode Display and all four Defaults;
duplicated known fields with ill-typed-first precedence;
flatten buffering (a direct theme error beats an earlier
buffered notification_method error, duplicated
notifications in the second pass); ProfileTui empty /
full / duplicate / shape; keymap One / Many / empty-unbind
normalization, unknown context/action ignored repeated,
duplicated known context/action before the second value
with ill-typed-first precedence, context struct wording;
encode declaration order with the flattened keys in the
notification_settings slot, None skipping, all twelve
keymap contexts materializing, decode/encode round-trips;
derived Debug for the enums, KeybindingsSpec, ProfileTui
and Tui incl. Some(2.0) float and the keymap action
listing; wiring through Ty.decode for the valid full tui
document, per-field path + message pins, the flatten
precedence and profiles.*.tui session_picker_view).

Production fixes from the deepened pins: duplicated known
keymap contexts and duplicated known actions inside a
context were checked twice and passed silently in the
FKeymap field check instead of duplicate-field before the
second value (unknown contexts/actions stay ignored
repeated, ill-typed first sightings still error first).
The typed decode/encode/Debug/Default/Display bodies had
no exact struct-level bodies; all added in the new file
with upstream semantics, reusing the round-59 effects /
rendering / mouse-scroll bodies, the round-73 mode enums,
the round-82 notification-settings / quick-dial / nux /
status-line-selection bodies and the existing keybinding
normalization.

ococ overlap registration (registration only, no
linking): ococ has no Tui config-TOML struct surface.
Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2,
separate build dir): config_test 369, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47, sandbox surface 56.  Remaining: 0 unregistered, 0
blocked.  Long tail, honestly: the single-digit preset
slot rule and runtime keymap resolution stay with their
consumers; a datetime keybinding spelling keeps the
existing string-or-list wording (the deserialize_any
datetime arm is not separately pinned); duplicated
ConfigToml root fields outside the pinned clusters keep
their existing checked-twice / first-wins extraction
behaviour pending their own pins; schemars shapes stay
with the schema track.

## Completeness deepening round 84 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147,
requirements 160, loader 92, misc 135, cloud 59,
model-provider 47); remaining unregistered 0, blocked 0.
Four new config_test check names (373 total).  No new file:
the typed bodies already lived in
codex_config_extensions.ml (round 56) and
codex_config_browser_computer_requirements.ml (round 61);
this round exact-pins their wiring and the arms those
rounds dropped.

Cluster: config/src/browser_use.rs BrowserUseConfigToml /
BrowserUseOriginPolicyConfigToml plus
config/src/computer_use.rs ComputerUseConfigToml /
ComputerUseMacosConfigToml / ComputerUseWindowsConfigToml /
ComputerUseWindowsExeConfigToml and the requirements twins'
shared scalar arms.  Exact pins in four new checks (~165
assertion arms: empty and materialized-empty tables /
maps / lists; full tables with origins / bundle_ids /
aumids sorted and exe order kept; duplicated map keys at
origins / bundle_ids / aumids with every sighting decoded
and last-wins; unknown keys ignored repeated and ill-typed
at every level incl. requirements-only spellings;
duplicated known fields at every struct before the second
value with ill-typed-first precedence; exe required-field
missing order with present-field errors beating missing;
shape wordings for every struct, map, sequence, boolean,
string and derive-enum field incl. float / array / table /
datetime spellings; encode declaration order with None
skipping, empty collections materializing and hand-built
BTreeMaps sorting; derived Debug with hand-built maps
sorting; decode/encode round-trips; wiring through
Ty.decode for the valid full cluster document, per-field
path + message pins, duplicated browser_use / computer_use
root fields before the second value with ill-typed-first
precedence, duplicated inner fields at the struct path,
duplicate map sightings both checked at the entry path,
exe missing / ill-typed at the exes path, and the
requirements twins' datetime and sorted-Debug arms).

Production fixes from the deepened pins: duplicated
browser_use / computer_use fields at the ConfigToml root
were checked twice and extracted first-wins instead of
duplicate-field (fail-open); a duplicated origins key kept
both sightings in the typed decode instead of BTreeMap
last-wins (encode then emitted the key twice); the shared
bc_string decoder rejected a TOML datetime spelling for
the exe / request-header String fields; the
BrowserUseAccessApprovalLifetimeToml decoder worded a
datetime as an invalid type instead of an unknown variant;
and encode / Debug of hand-built origins / bundle_ids /
aumids maps kept insertion order instead of BTreeMap
sorted order (config and requirements Debug alike).

ococ overlap registration (registration only, no
linking): ococ has no browser-use / computer-use
config-TOML struct surface.  Nothing verified to reuse.
No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2,
separate build dir): config_test 373, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47, sandbox surface 56.  Remaining: 0 unregistered, 0
blocked.  Long tail, honestly: duplicated ConfigToml root
fields outside the pinned clusters keep their existing
checked-twice / first-wins extraction behaviour pending
their own pins; schemars shapes stay with the schema
track.

## Completeness deepening round 85 (2026-12-26)

Registry unchanged this round (unit-surface files untouched;
counts from the test run below): the six unit-surface files
register 640 check names, all unique (upstream 147,
requirements 160, loader 92, misc 135, cloud 59,
model-provider 47); remaining unregistered 0, blocked 0.
Three new config_test check names (376 total).  No new file.

Cluster: config/src/config_toml.rs ConfigToml root typed
serde surface, completing the duplicate-field pins rounds
79-84 started on the nested clusters.  Upstream has no
rename / alias / flatten at the root, so the known set is
exactly the 109 declared fields.  Exact pins in three new
checks (~450 assertion arms: the pinned field table equals
the production known set in upstream declaration order;
every one of the 109 fields decodes a single valid sighting,
reports duplicate-field at the root path before an ill-typed
float second sighting decodes, and reports duplicate-field
for a second valid sighting; security escalations in a
second sighting -- sandbox_mode read-only then
danger-full-access, approval_policy never then on-request,
model first-wins -- all duplicate-field; for every field an
ill-typed float first sighting errors with exactly its
single-sighting path + message, beating the duplicate, with
representative exact wordings for string / boolean / i64 /
derive-enum unknown-variant / string-list element / map /
empty reasoning_effort; unknown keys ignored repeated and
ill-typed also between sightings, case and dotted spellings
are unknown not aliases, earlier ill-typed beats later
duplicate and earlier duplicate beats later ill-typed,
triple sighting reports at the second, duplicate after a
valid multi-field document).

Production fix from the deepened pins: duplicated known
fields at the ConfigToml root outside the round 79-84
clusters (87 of 109 fields, incl. model, approval_policy,
sandbox_mode, default_permissions, permissions, features,
mcp_servers, model_providers, profiles, history,
shell_environment_policy, hooks, plugins, marketplaces,
apps, desktop, otel, forced_login_method and
cli_auth_credentials_store) were checked twice and
extracted first-wins instead of duplicate-field
(fail-open: a second sandbox_mode / approval_policy /
permissions sighting was silently dropped).  The root
duplicate check now covers all 109 declared fields in
declaration order; unknown keys stay ignored repeated.

ococ overlap registration (registration only, no
linking): ococ has no ConfigToml root struct surface.
Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2,
separate build dir): config_test 376, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47, sandbox surface 56.  Remaining: 0 unregistered, 0
blocked.  Long tail, honestly: duplicated-field behaviour
inside nested structs not yet exact-pinned stays with
their clusters; schemars shapes stay with the schema
track.

## Completeness deepening round 86 (2026-12-26)

Registry unchanged this round (unit-surface files untouched
except one model-provider Debug expectation; counts from
the test run below): the six unit-surface files register
640 check names, all unique (upstream 147, requirements
160, loader 92, misc 135, cloud 59, model-provider 47);
remaining unregistered 0, blocked 0.  Three new
config_test check names (379 total).  One new semantic
file (codex_config_model_provider_toml.ml, 249 lines).

Cluster: model-provider-info/src/lib.rs
ResidencyRequirement / WireApi / ModelProviderInfo /
ModelProviderAwsAuthInfo / CredentialExportConfig /
AwsAuthRefreshConfig, capabilities.rs
ModelProviderCapabilities / RemoteCompactionSupport,
protocol/src/config_types.rs ModelProviderAuthInfo typed
serde surface (previously the hand-rolled decode_provider
extraction plus the generic field-check wiring, with no
exact enum / sub-struct bodies).  Exact pins in three new
checks (~150 assertion arms: residency / wire_api /
remote_compaction variants, bogus / case / datetime
unknown-variant wordings, derive vs custom-String
non-string wordings, Defaults and Display; credential
export / auth refresh / auth defaults incl. zero refresh,
missing command after present-field errors, NonZeroU64
zero / negative and u64 negative wordings, datetime
command / args / cwd spellings, unknown keys ignored
repeated and ill-typed, duplicated known fields at every
struct before the second value with ill-typed-first
precedence, shape wordings naming each struct incl.
AwsAuthRefreshConfig; provider empty = derived Default,
skip key ignored, full table with datetime base_url /
credential_file and HashMap last-wins, duplicated fields
across the 25-field table, document-order precedence,
map element / shape and wire_api chat / non-string
wordings, gateway duplicated key swallowed into the
untagged expecting wording; encode declaration order
with None skipping, skip fields never encoding,
hand-built map duplicates last-wins, decode/encode
round-trip; derived Debug incl. redacted args,
capabilities exact, gateway delivery-only form and
include_internal_metadata; wiring through Ty.decode for
the valid full document, per-level duplicate paths,
remote_compaction datetime / non-string, auth_refresh
struct name, missing / nonzero / negative paths, gateway
duplicate, map last-wins extraction and duplicated
provider id last-wins with every sighting decoded).

Production fixes from the deepened pins: decode_provider
rejected unknown fields (schemars-only deny upstream;
include_internal_metadata excepted by name) and extracted
every known field first-wins, so a duplicated name /
base_url / auth / aws / wire_api sighting was silently
dropped; the same first-wins applied inside auth / aws /
credential_export / auth_refresh / capabilities and in
the Ty.decode wiring checks at every level.  Datetime
string spellings were rejected for provider / sub-struct
String fields, args elements, map values, credential_file
and auth cwd; negative u64 retries / refresh and zero /
negative NonZeroU64 timeouts decoded silently; wire_api
worded a non-string as "expected enum WireApi" instead of
the custom String deserialize wording; the wiring
remote_compaction arm worded datetime / non-string as
unit-variant instead of derive-enum; auth_refresh shape
errors named CredentialExportConfig; string maps and the
model_providers map kept duplicate keys (both sightings,
first-wins extraction) instead of HashMap last-wins with
every sighting decoded; a duplicated gateway_oauth key
decoded first-wins instead of failing both untagged
variants; provider Debug omitted
include_internal_metadata and placeholder-rendered
capabilities and gateway_oauth, and auth cwd Debug
wrapped the path in Some.  The typed enum / sub-struct
decode/encode/Debug/Default bodies had no exact bodies;
all added in the new file with upstream semantics,
reusing the Codex_config_model_provider types and the
fixed decoders.  Two round-34 pins and one
unknown-field pin updated to the upstream semantics.

ococ overlap registration (registration only, no
linking): ococ has no model-provider config-TOML struct
surface.  Nothing verified to reuse.  No reuse was
available.

Build + tests green (TMPDIR cache, dune runtest -j 2,
separate build dir): config_test 379, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47, sandbox surface 56.  Remaining: 0 unregistered, 0
blocked.  Long tail, honestly: auth cwd keeps its path
spelling here (None = the default AbsolutePathBuf);
resolution against the defining config's base stays with
the consumer, as does its Debug when absent; gateway
delivery duplicate-field wording inside the internally
tagged delivery table and the requirements-validator
model_providers duplicate arms stay with their own pins;
HashMap order is insertion order here as it is not
observable upstream; schemars shapes stay with the
schema track.

## Completeness deepening round 87 (2026-12-26)

Registry caliber, recounted this round: the upstream
denominator is 637 test fns across the four config crates
(config, cloud-config, config-schema, model-provider-info
at 52baeae).  All 637 are registered by exact upstream fn
name across the six unit-surface files, plus 3 extra
semantic cases, for 640 check names (upstream 147,
requirements 160, loader 92, misc 135, cloud 59,
model-provider 47); remaining unregistered 0, blocked 0.
The 147 figure is only the upstream-file subset, not the
config total.  Expansion this round is at assertion-arm
level below fn granularity, in config_test (379 -> 382
checks, three new check names).  No new file.  The
structured feature structs live in the features crate,
outside the 637 denominator; they are pinned here as
config wiring surface (root [features] and
[profiles.<name>.features] both reach decode_features),
not counted into the registry.

Cluster: FeaturesToml duplicate-field arms
(features/src/lib.rs direct fields beside the flatten
BTreeMap toggles, feature_configs.rs deny_unknown_fields
structs under untagged FeatureToml, ToolRegistryConfigToml).
Exact pins in three new checks: every one of the 16
structured keys plus tool_registry duplicated at the
features level reports duplicate-field at [features]
before an ill-typed second sighting decodes and for a
second valid sighting, with ill-typed-first and
guardian-custom-first precedence; a network_proxy
dangerously_allow_non_loopback_proxy escalation in a
second sighting is duplicate-field, not silently dropped;
flatten toggles keep BTreeMap semantics (every sighting
decodes, ill-typed either sighting errors, valid duplicate
decodes) and direct duplicates beat buffered flatten
errors in either document order; duplicated fields inside
structured structs at every depth (code_mode.enabled,
network_proxy dangerously_allow_*, guardianv2 transcript
and elastic-section entries, guardianv3
shadow_variant_split, multi_agent_v2 message_board_remote,
network_proxy credential entries) fail the struct arm
into the untagged FeatureToml wording, while map entries
(domains) keep every-sighting-decodes last-wins;
tool_registry inner duplicates report duplicate-field at
[features; tool_registry] before the second value, with
ill-typed-first precedence; profile-scoped features pin
the same arms through the remapped
[profiles; p; features; ...] paths (wiring reachability).

Production fixes from the deepened pins: decode_features
checked every sighting of a duplicated direct field and
extraction kept the first (fail-open: a second code_mode /
network_proxy sighting was silently dropped); the
structured struct validator accepted duplicated known
fields at every depth for the same first-wins drop; and
tool_registry inner duplicates were checked twice instead
of duplicate-field.  Flatten toggles and map entries were
already every-sighting-decodes and stay so.

ococ overlap registration (registration only, no
linking): ococ has no FeaturesToml config struct surface.
Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2,
separate build dir): config_test 382, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47, sandbox surface 56.  Remaining: 0 unregistered, 0
blocked.  Long tail, honestly: schemars shapes stay with
the schema track; HashMap order is insertion order here
as it is not observable upstream.

## Unit-test transcription: features crate (2026-12-26)

Scope note: the 640-case registry above covers config +
cloud-config + model-provider-info (config-schema 0) and
stays as its own caliber.  The features crate
(features/src/tests.rs, 53 fns) is config-adjacent,
previously unregistered, and is transcribed here as a
separate series in
codex_config_features_unit_surface_test.ml: 53/53
registered, 53 checks executed, 0 failures, 0 blocked
(no platform/live/credential cases in the file).
Semantics run through production paths only: ConfigToml
decode of the [features] table, FeaturesToml value ->
entries extraction, Features resolution
(with_defaults / apply_map / apply_toml / from_sources),
legacy-alias lookup and deprecation notices, and the
unstable-features warning decision.  Negative probes
resident inside the checks: suppressed/absent warning
table, ill-typed and over-long positional forms,
positional guardian split summing to 99, unknown
structured fields, zero NonZero limits, out-of-range
guardian token bounds.

Production deviations found by the transcription and
fixed: (1) no FeaturesToml value -> typed-toggle
extraction existed in the config line (consumers
hand-rolled boolean/table extraction and missed
guardian thread_context / shadow_enabled side entries,
send-message side fields and positional forms);
features_toml21_of_value now carries it (bool shorthand,
table by name, seq by declaration-order index;
tool_registry and removed apps_mcp_path_override never
enter entries).  (2) unstable_features_warning_event
had no config-line body; features21_unstable_warning_
message now carries the decision and exact wording
(Event envelope stays with the protocol track).
(3) decode_features rejected the serde struct seq form
outright (guardianv3 = [512, true, true, false, {},
{}, 1] failed the untagged arm); structured tables,
nested structs and tool_registry now accept positional
seqs in declaration order with trailing-Option
omission, required-field presence and over-long
rejection, and the guardian v2/v3 custom bounds run
on the normalized positional entries (no fail-open).

ococ overlap registration (registration only, no
linking): ococ has no feature-registry / FeaturesToml
surface.  Nothing verified to reuse.  No reuse was
available.

Build + tests green (TMPDIR cache, dune runtest -j 2,
separate build dir): config_test 382, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements
160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47, sandbox surface 56, features
53/53.  Remaining in this series: 0 unregistered, 0
blocked.  Long tail, honestly: typed-table field
bodies beyond toggle/side-field extraction stay with
the feature-config census; main/tools-runtime feature
extraction still hand-rolls its own boolean/table read
(outside this line's paths) and does not yet call
features_toml21_of_value.

## Unit-test transcription round 2: codex-home / keyring-store / secrets (2026-12-26)

Scope note: the 640-case registry (config + cloud-config +
model-provider-info) and the features-crate series (53)
stay as their own calibers.  This round expands the
pinned surface to the three config-adjacent crates whose
production bodies already live in this partition:
codex-home instructions (7 fns), keyring-store error
surface (9) and secrets (12: lib 2, local 5, sanitizer 2,
local_cache 3), transcribed in
codex_config_home_keyring_secrets_unit_surface_test.ml:
28/28 registered, 28 checks executed, 0 failures,
0 blocked.  Lion four-class split: pure semantic 11
(keyring display/classify incl. macOS/Linux cfg arms run
through the platform-parameterized native-code model,
sanitizer bearer arms), mock IO 17 (real temp-home
filesystem through the production metadata/read gates;
mock keyring + real age files), blocked 0,
implementation detail 1 sub-arm (concurrent cold-read
thread interleaving pinned by shared-snapshot identity,
not scheduling).  Negative probes resident: credential
payloads absent from error formatting, cache never
serving plaintext after file removal / key rotation /
keyring error, bearer false positives unchanged,
failed atomic replace retaining the committed snapshot.

Failure clusters frozen before fixing (fail-open first):
(1) secrets local backend had no production body at all
in this partition (only the sanitizer): manager,
namespaces, cache authority, atomic save, version gate,
keyring account and environment-id are now
codex_config_secrets_local_store.ml, including a real
age scrypt file format (scrypt recipient stanza, header
MAC, STREAM payload; scrypt vector-checked against an
independent implementation).  Registered deviations:
encrypt work factor logN=14 vs upstream age target 18
(pure-OCaml scrypt cost on the shared VM; decryption
accepts up to the upstream excessive-work bound 22 and
rejects above it before working), age interop shapes
are spec-derived with no local age oracle to cross-check
against, Windows rename-replace arm not carried.
(2) Keyring error Display dropped the native source and
misspelled BadEncoding / TooLong, and the Invalid
variant was absent: keyring_error now carries the full
Display for PlatformFailure / NoStorageAccess / Invalid
(spellings cross-checked against the provider line's
verified keyring surface), BadEncoding is "Data is not
UTF-8 encoded", TooLong is "<attr> is longer than the
platform limit of <n>".  (3) The mock keyring error was
persistent; upstream (and the provider line's verified
mock) consume it on the next operation, saved_value
included: mock_take_error20 now consumes, and the one
scan pin that asserted the old persistence was updated
to the upstream semantics.  (4) codex-home provider had
the state machine but no filesystem wiring:
candidate_fact_of_path20 / provider_load_from_home_fs20
now run the real metadata-then-read gates with Rust
io::Error Display shape in warnings.

ococ overlap registration (registration only, no
linking): ococ has no codex-home / keyring-store /
secrets surface.  Nothing verified to reuse.  Provider
line's verified keyring Display and mock one-shot
semantics were used as cross-checks, not linked.

Build + tests green (TMPDIR on home, /tmp was full from
parallel lines; dune runtest -j 2, separate build dir):
config_test 382, upstream 147 (146 consistent / 1 drift
/ 0 blocked), requirements 160/160, loader 92/92, misc
135/135, cloud 59/59, model-provider 47/47, sandbox
surface 56, features 53/53, home/keyring/secrets 28/28.
Remaining in this series: 0 unregistered, 0 blocked.
Long tail, honestly: real OS keyring / secret-service
D-Bus and macOS keychain stay platform capture; the
secrets manager is not yet wired into root consumers
from this line; encrypt logN deviation above.

## Unit-test transcription round 3: path crates (2026-12-26)

Scope note: the 640-case registry, features series (53)
and home/keyring/secrets series (28) stay as their own
calibers.  This round expands to the three config-adjacent
path crates whose bodies live in this partition:
utils/absolute-path (35 fns incl. the #[ignore]
removed-cwd child), utils/path-utils (18) and
utils/home-dir (4), transcribed in
codex_config_path_crates_unit_surface_test.ml: 57/57
registered, 57 checks executed, 0 failures, 0 blocked.
Lion four-class split: pure semantic (absolutize unix +
windows root/drive-relative arms, checked/device-path/
guard/home-expansion, WSL + native-workdir flags,
replace/deduplicate, verbatim matching), mock IO (real
temp-dir canonicalize, symlink chain/cycle, regular-file
modes, executable discovery, find_codex_home, removed
cwd), platform arms through the convention/facts model
(windows verbatim strip, home backslash, dunce verbatim
avoidance, macOS system aliases, windows private files),
blocked 0.  Implementation detail: the ignored child fn
runs its removed-cwd scenario inline.  Negative probes
resident: "~/code" without a guard fails (guard checked
before home expansion), nested guard drop clears instead
of restoring the outer base, join_literal keeps "~"
literal, NUL path is InvalidInput not missing,
non-executable / workspace-symlinked helpers rejected,
metadata-denied Replace never truncates.

Production gaps found and fixed: (1) no AbsolutePathBuf
guard/deserialize/canonicalize-preserving body existed
(only lexical helpers): codex_config_absolute_path.ml now
carries guard base/home state (overwrite on new, clear
on drop, home save/restore), deserialize decision,
from_absolute_path / relative_to_current_dir cwd
consultation order, join vs join_literal, and
canonicalize_preserving_symlinks /
canonicalize_existing_preserving_symlinks (nested symlink
preserves logical, top-level alias does not, missing
falls back only in the non-existing variant).
(2) symlink_metadata_if_exists let an embedded NUL reach
the injected facts; std rejects it InvalidInput first,
now gated in production.  (3) regular-file and windows
private-file surfaces were decision shapes only:
open_regular_file_live executes the real open/validate/
truncate order (ReadNoFollow lstat-gated, OCaml 4.14 Unix
has no O_NOFOLLOW constructor -- race window registered,
not hidden), and create/open_private_file_with_ops run
gate -> private-path -> CREATE_NEW/OPEN_EXISTING order
so a dangling link fails creation on the link and its
target is never created.

ococ overlap registration (registration only, no
linking): ococ has no AbsolutePathBuf guard, path-utils
or find_codex_home surface.  Nothing verified to reuse.
No reuse was available.

Build + tests green (TMPDIR cache, dune runtest -j 2,
separate build dir): config_test 382, upstream 147 (146
consistent / 1 drift / 0 blocked), requirements 160/160,
loader 92/92, misc 135/135, cloud 59/59, model-provider
47/47, sandbox surface 56, features 53/53,
home/keyring/secrets 28/28, path crates 57/57.
Remaining in this series: 0 unregistered, 0 blocked.
Long tail, honestly: dunce canonicalize Windows
verbatim stripping, dirs::home_dir platform arms and
Win32 private-file syscalls stay platform capture behind
the facts model; ReadNoFollow race window above; root
consumers do not yet call the new guard/live-open bodies
from this line.

## Unit-test transcription round 4: utils crates (2026-12-26)

Scope note: the 640-case registry, features series (53),
home/keyring/secrets series (28) and path-crates series
(57) stay as their own calibers.  This round expands to
the nine config-adjacent utils crates whose bodies live in
this partition: fuzzy-match (8 fns), head-tail-buffer (6),
json-to-toml (6), json-equality (6), cached-str (2),
cache (4 incl. initialization), git-discovery (4),
sandbox-summary (6) and sleep-inhibitor (4), transcribed
in codex_config_utils_unit_surface_test.ml: 46/46
registered, 46 checks executed, 0 failures.  Lion
four-class: consistent 46, version drift 0, true
difference 0, blocked 0.  Split: pure semantic (fuzzy
indices/scores incl. sharp-s non-expansion and deduped
expansion indices, head/tail budgets and omission marker,
json-to-toml arms, json-equality equivalence with symmetry
plus repeated-key/signed-zero/huge-exponent declines at
upstream scale, cached-str wire/inline/physical sharing,
sandbox summary wording incl. executor native spellings
and opaque-subpath custom arm, sleep state/effects), mock
IO (git no-cache over a real temp directory through the
production root finder), state-machine arms through the
production models (cache runtime gate and get_or_init
eviction interleaving with resident order, git probe
sharing/cancellation/capacity/instance independence,
blocked-probe retention through waiter cancellation).
Implementation detail: thread/runtime scheduling pinned by
observable state outcomes, not timing.

Failure cluster frozen before fixing: first run 44/46,
both sleep-inhibitor sequence checks.  Root cause was the
test harness, not production: OCaml list-literal
evaluation order is unspecified, so the ordered upstream
calls ran right-to-left and the final state was running.
Assertions were not weakened; the calls are now sequenced
with lets and the same effect/state expectations hold.
No production change was needed this round; every
fail-open-sensitive arm (json-equality declines, disabled
cache storing nothing, git capacity retained through
cancellation, extra-root-only and opaque-subpath writes
staying custom permissions) already matched upstream.

ococ overlap registration (registration only, no
linking): ococ has no fuzzy-match / head-tail-buffer /
json-to-toml / json-equality / cached-str / blocking-LRU /
git-discovery / sandbox-summary / sleep-inhibitor surface.
Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir): config_test 382, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements
160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47, sandbox surface 56, features
53/53, home/keyring/secrets 28/28, path crates 57/57,
utils 46/46.  Remaining in this series: 0 unregistered,
0 blocked.  Long tail, honestly: real Tokio runtime /
detached-thread shutdown timing, OS sleep-inhibition
backends and PathUri native-spelling inference stay
platform/protocol capture behind the facts/state models;
utils/string, utils/template and utils/output-truncation
unit surfaces are not yet transcribed as a series.

## Unit-test transcription round 5: string/template crates (2026-12-26)

Scope note: the 640-case registry and the features (53),
home/keyring/secrets (28), path-crates (57) and utils (46)
series stay as their own calibers.  This round closes the
round-4 long-tail note: utils/string (24 upstream fns:
lib.rs 7, truncate/tests.rs 15, json.rs 2) and
utils/template (14) are now transcribed as a series in
codex_config_string_template_unit_surface_test.ml: 38/38
registered, 38 checks executed, 0 failures.  Individual
inputs were already pinned inside codex_config_test; the
per-fn registry was the missing piece, so this is series
registration plus fresh negative probes, not 38 newly
discovered semantics.  Lion four-class: consistent 38,
version drift 0, true difference 0, blocked 0.  Split:
pure semantic (uuid finding, metric-tag sanitizing,
hash-location normalization, split/middle truncation
budgets and UTF-8 boundaries, template parse/render and
error precedence), mock IO (the two json.rs cases over
the serialized-text boundary; serde Serialize is the
injected boundary, ascii formatter and bounded writer
asserted exactly incl. WriteZero wording and the 100k
upstream scale).  Implementation detail: serde
parse-back of the ascii output is serializer-side, pinned
by exact escaped text plus an ascii-only check;
floor/ceil char-boundary clamping outside the upstream
index contract (Rust panics) is not pinned as upstream
semantics.  Negative probes resident inside the checks:
short/underscore-separated uuid groups never match,
all-punctuation tags stay unspecified and the 256 cap
re-exposes a trailing underscore, lowercase/dangling
hash locations decline, exact-fit budgets do not
truncate, an over-long marker still returns a fitting
input untouched, bounded JSON fails one byte over,
template missing beats extra and duplicate beats both,
escapes adjacent to a literal name stay literal, a
single-brace placeholder name renders.

No failure cluster this round: first run 38/38 green, no
production change needed, no assertion weakened.  Every
fail-open-sensitive arm (uuid non-matches, unspecified
fill, exact-fit non-truncation, bounded-JSON refusal,
template error precedence) already matched upstream.

ococ overlap registration (registration only, no
linking): ococ has no token-budget middle truncation,
metric-tag sanitizer, UUID finder, ASCII JSON formatter
or strict template engine.  Nothing verified to reuse.
No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir): config_test 382, upstream 147
(146 consistent / 1 drift / 0 blocked), requirements
160/160, loader 92/92, misc 135/135, cloud 59/59,
model-provider 47/47, sandbox surface 56, features
53/53, home/keyring/secrets 28/28, path crates 57/57,
utils 46/46, string/template 38/38.  Remaining in this
series: 0 unregistered, 0 blocked.  Long tail, honestly:
claimed utils crates without a unit series yet are
approval-presets (0 upstream tests), redacted-string
(0), elapsed (4), oss (4), process (1, windows-only),
rustls-provider (2), plugins (9), model-facing-id (10)
and cli (28); utils/output-truncation stays
protocol+provider owned.  Root consumers do not yet call
the string/template bodies from this line (config-internal
scan/selftest callers only), same registered wiring tail
as the path crates.

## Unit-test transcription round 6: remaining utils crates (2026-12-26)

Scope note: the 640-case registry and the features (53),
home/keyring/secrets (28), path-crates (57), utils (46)
and string/template (38) series stay as their own
calibers.  This round closes the round-5 long-tail list:
elapsed (4 fns), oss (4), process (1, windows-only),
rustls-provider (2 integration), plugins (9),
model-facing-id (10 integration) and cli (28), transcribed
in codex_config_remaining_utils_unit_surface_test.ml:
58/58 registered, 58 checks executed, 0 failures.
Lion four-class: pure semantic (elapsed arms, oss default
models, model-facing pools/snapshots/known outputs, cli
legacy keys / guardian positions / TOML values / usage /
env display / resume / sandbox mapping / worktree
inheritance), mock IO (oss readiness over injected ops,
plugin manifest discovery over a real temp filesystem,
rustls install/preserve over the injected global),
blocked 1 sub-arm (the process crate's real Windows
detached-console probe needs a Windows host; the
CREATE_NO_WINDOW decision and flag retention run here, the
console observation is not claimed), implementation
detail (serde_json round-trips pinned by exact fields).
Negative probes resident: unknown oss provider never
evaluates the base_url gate, symlinked/non-regular plugin
manifests fail closed before lower precedence, unsupported
snapshot version and empty salt rejected, analytics
opt-out suppresses every counter, malformed -c entries do
not hide unknown fields, extra guardian positional fields
rejected, env values never displayed.

Failure cluster frozen before fixing: first run 54/58
with a crash -- exhausts_three_digit, v1_known_outputs and
pool-boundary checks failed and wraps_after_the_last_u64
crashed on a negative display.  One root in
codex_config_feature_configs.ml: the model-facing pool
walk advanced the pool start by +1000 instead of x1000
(pools are 0..=999, 1000..=999999, ...), negative (u64
high-bit) ordinals were special-cased into the first pool,
and size/bits/slot/display used signed i64 semantics, so
every ID past ordinal 999 was drawn from the wrong pool
and the final pool rendered signed.  Fixed production to
upstream u64 semantics: checked-multiply pool ends with
the final pool ending at u64::MAX, unsigned comparisons,
bits from leading zeros of size-1, unsigned pool-index
division and unsigned decimal rendering.  No assertion
was weakened; the upstream known outputs (incl. every
pool boundary and the 825109 six-digit opener) now match
exactly.

ococ overlap registration (registration only, no
linking): ococ has no elapsed formatter arms, oss
readiness gate, CREATE_NO_WINDOW policy, rustls provider
installation, plugin manifest discovery, model-facing-id
generator or -c legacy gate.  Nothing verified to reuse.
No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir): see round report.  Remaining
in this series: 0 unregistered, 1 blocked sub-arm above.
Long tail, honestly: approval-presets and
redacted-string have 0 upstream tests (nothing to
transcribe); utils/output-truncation stays
protocol+provider owned; real rustls/aws-lc registration,
lmstudio/ollama HTTP probes and the Windows console stay
platform/provider capture behind the injected facts.

## Unit-test transcription round 7: plugin archive verification (2026-12-26)

Scope note: the 640-case registry and the features (53),
home/keyring/secrets (28), path-crates (57), utils (46),
string/template (38) and remaining-utils (58) series stay as
their own calibers.  This round opens the next claimed series
whose bodies live in this partition: plugin-archive-verification
(21 fns: archive_signing_keys_tests 7, archive_verification_tests
6, tests/app_server 5, tests/cli 2, tests/measurement 1) and
core-plugin-common (plugin_id_tests 4), transcribed in
codex_config_plugin_archive_unit_surface_test.ml: 25/25
registered, 25 checks executed, 0 failures.  The signed archive
and key are the upstream public test vector.  Lion four-class:
pure semantic (signing presence/malformed deferral, detached
guard order, diagnostic bounds, metadata retention, plugin-id
segments), mock IO (signing-key fetch/cache over injected
response facts with exact fetch counts, RSA verification,
download->verify pipeline, checkout/cache preconditions),
blocked sub-arms only (true concurrent single-flight timing;
app-server/CLI/measurement harness observations -- real install,
reconcile, share-checkout writes, OTLP export, trusted roots --
whose decision semantics run through the production facts
boundary), implementation detail (serde round-trips pinned by
exact serialized fields).  Negative probes resident: tampered
bytes digest-rejected before any key fetch, redirect to the
exact verifying key still unavailable, eval-purpose key in the
marketplace list never verifies, stale unsigned_blocked never
overrides a delivered archive or a verifier failure, malformed
signing never degrades to not-required, unknown keys force a
refetch and a denied refresh invalidates the known key, eval
keys bound to endpoint+account+token, dot-alias plugin names
rejected.

Failure cluster frozen before fixing: first run crashed in
rejects_malformed_and_unsupported_signing_metadata -- a
non-canonical base64 signature ("AB==", non-zero trailing bits)
was accepted by base64_standard_decode and reached the key
lookup instead of failing as MalformedMetadata; the same check's
serde probe showed duplicate unknown signing fields were
rejected as malformed where the serde derive ignores them.
Both fixed in production
(codex_config_plugin_archive_download.ml): STANDARD trailing-bit
strictness (low 4 bits with "==" padding, low 2 bits with "="
padding) and duplicate detection limited to the four known
signing fields (duplicate known stays malformed).  One test-side
expectation was corrected to the upstream exact value
(http_5xx sub-error for a 503, plugin-materialization
error_subtype.rs); no assertion was weakened.

ococ overlap registration (registration only, no linking):
ococ has no plugin archive signing/verification, signing-key
cache or plugin-id segment validation.  Nothing verified to
reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir): see round report.  Remaining in this
series: 0 unregistered; blocked sub-arms above.  Long tail,
honestly: plugin-materialization (122) and core-plugins (451)
stay with their owning tracks; only the archive-verification
decision surface claimed by this partition is pinned here.

## Unit-test transcription round 8: install-context / diagnostics / headers-helper (2026-12-26)

Scope note: the 640-case registry and the features (53),
home/keyring/secrets (28), path-crates (57), utils (46),
string/template (38), remaining-utils (58) and
plugin-archive (25) series stay as their own calibers.
This round opens the next claimed series whose bodies live
in this partition: install-context (17 fns: lib_tests 15
incl. bundle_tests 2, one windows-only), diagnostics (2)
and http-headers-helper (1), transcribed in
codex_config_install_context_unit_surface_test.ml: 20/20
registered, 20 checks executed, 0 failures.  Lion
four-class: pure semantic (override precedence, brew
prefixes, host fallback naming, gauge guard lifetime,
headers credential non-exposure), mock IO (real
temp-package filesystem through the production
layout/method/rg/bundled-resource/host/stamp decisions,
real /proc statm resident shape), blocked sub-arms only
(real Windows WinGet host observation -- the metadata gate
runs here through the windows facts flag over a real
package dir; macOS/Windows process-memory syscalls),
implementation detail (stamp as size+mtime pair identity,
gauge identity by declaration id).  Negative probes
resident: directory never satisfies a file lookup,
symlinked host file does, standalone requires the
releases root (sibling prefix does not count), brew
requires macOS plus a component prefix, WinGet requires
layoutVersion exactly the number 1 naming the exact
executable, decrement never registers and saturates,
every invalid headers output fails without the credential
in the error or Debug shape.

Failure cluster frozen before fixing: first run 17/20.
(1) package_manifest was a naive substring scan for the
first "version" key: duplicate version fields, trailing
garbage and a nested-first version key were accepted or
misread, and semver validation ignored prerelease/build
shape ("1.2.3-", "1.2.3-alpha..1", "1.2.3-01" passed).
Fixed in production (codex_config_feature_configs.ml):
strict UTF-8 + serde_json scanner gate over the whole
document, duplicate version is a derive error while
duplicate unknown fields stay ignored, full semver
core/prerelease/build validation.  (2) The WinGet arm
only consumed caller-pre-extracted metadata; upstream
reads codex-package.json itself.  layout21_from_exe now
derives it from the metadata file on the windows arm
(serde Value semantics: duplicate keys last-wins,
layoutVersion 1.0 is not 1).  (3) The snapshot check
failure was the test harness reading /proc with
in_channel_length (0); chunked read, assertion unchanged.
No assertion was weakened.

ococ overlap registration (registration only, no
linking): ococ has no install-context classifier,
diagnostics gauge registry or headers-helper credential
gate.  Nothing verified to reuse.  No reuse was
available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir): see round report.  Remaining
in this series: 0 unregistered; blocked sub-arms above.
Long tail, honestly: real Windows/macOS host observations
above; root consumers do not yet call the install-context
bodies from this line.

## Unit-test transcription round 9: http-client identity slice (2026-12-26)

Scope note: the 640-case registry and the features (53),
home/keyring/secrets (28), path-crates (57), utils (46),
string/template (38), remaining-utils (58), plugin-archive
(25) and install-context/diagnostics/headers-helper (20)
series stay as their own calibers.  This round opens the
next claimed series whose bodies live in this partition
(cfg-90/91/92/94): the http-client identity/cookie/header/
request slice -- chatgpt_cloudflare_cookies (12 fns),
chatgpt_hosts (1), chatgpt_routing_affinity (1),
openai_endpoints (2), header_map (2), request_builder (2)
and retry_after (2), transcribed in
codex_config_http_identity_unit_surface_test.ml: 22/22
registered, 22 checks executed, 0 failures.  The rest of
http-client (outbound proxy, route-aware pool, transport,
TLS, custom CA) is not in this series and is not claimed
here.  Lion four-class: pure semantic (host/endpoint
classification incl. trailing-dot and userinfo arms,
cookie-name allowlist, request-id summary, retry advice,
draft header precedence), mock IO (cookie jar / shared
store / affinity state over injected time), blocked
sub-arms only (reqwest's built request as oracle -- the
exact header/body/timeout/sensitivity it produces is
pinned; tokio paused-clock identity -- deadline arithmetic
pinned over injected receipt time), implementation detail
(header-map order compared as a multiset).  Negative
probes resident, fail-open first: session/account cookies
never enter or leave the shared store (mixed headers keep
only the allowlisted name), plain-http and non-ChatGPT
URLs neither store nor receive cookies, suffix-trick hosts
and http/userinfo/non-443 OpenAI origins are never
Supported, sensitive/unreadable request ids are omitted
from both summary formats, duplicate/expired/wrong-path/
wrong-domain routing pins are rejected whole, same-origin
redirects on an unprotected transport are a build error,
oversized/malformed Retry-After advice is no advice.

Failure cluster frozen before fixing: first run 19/22.
(1) The factory cookie surface had no production body:
no shared process-global store, no sensitive marking on
the factory read.  Added to
codex_config_http_client_surface.ml (shared jar,
chatgpt_cookie_header marking sensitive,
store_chatgpt_response_cookies retaining only allowlisted
names) plus sensitive header-value forms of the affinity
pin/merge and its redacted Debug.  (2) draft_build URL
authentication used the raw percent-encoded userinfo and
skipped an empty username, so user:p%40ss, :snowman and
%FF:password all produced the wrong (or no) Basic header.
Fixed to reqwest semantics: percent-decode, lossy UTF-8
(U+FFFD), trigger on username or password presence; an
explicit Authorization header still wins.  (3) Retry-After
only parsed IMF-fixdate, accepted impossible calendar
fields (day 32, hour 25) and turned a u64-max delay into
a far-future deadline.  Fixed in
codex_config_callback_boundaries.ml: all three httpdate
formats (RFC 850 two-digit-year pivot at 70, asctime
space-padded day), calendar validation, and delays past
the i64-second horizon are no advice (checked_add
overflow upstream).  No assertion was weakened.

ococ overlap registration (registration only, no
linking): ococ has no ChatGPT cookie store, routing
affinity pin, OpenAI destination classifier, request-id
summary or Retry-After capture.  Nothing verified to
reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir): see round report.  Remaining
in this series: 0 unregistered; blocked sub-arms above.
Long tail, honestly: the remaining http-client test
surface (proxy/pool/transport/TLS/custom-CA, ~127 fns)
stays unopened as a series; root consumers do not yet
call the factory cookie bodies from this line.

## Unit-test transcription round 10: outbound proxy route (2026-12-26)

Scope note: the 640-case registry and the features (53),
home/keyring/secrets (28), path-crates (57), utils (46),
string/template (38), remaining-utils (58), plugin-archive
(25), install-context/diagnostics/headers-helper (20) and
http-identity (22) series stay as their own calibers.  This
round opens the next http-client slice claimed by this
partition: outbound_proxy_tests (23 fns, incl. two macOS-cfg
and two windows/macos-cfg async fns),
outbound_proxy_redirect_coverage_tests (6) and
outbound_proxy/windows_tests (1), transcribed in
codex_config_outbound_proxy_unit_surface_test.ml: 30/30
registered, 30 checks executed, 0 failures.  The rest of
http-client (pool census 24+4, transport 15, TLS/custom-CA,
network policy 6, client/builder/request 8, windows proxy
auth) is not in this series and is not claimed here.
Lion four-class: pure semantic (env casing/masking, route
resolution order, PAC/WinHTTP tokens, NO_PROXY/bypass,
cache key/TTL/bounds, factory equality), mock IO (real
loopback TCP listeners through the production pool
execution state machine -- proxy absolute-form, redirect
re-resolution, credential strip/retain, final-outcome
logging; single-flight cache over a real mutex/thread;
injected env/system decisions), blocked sub-arms only
(real CFNetwork/WinHTTP host observation -- the macOS
decision bodies run over injected settings facts; tokio
permit/executor identity -- cached-before-permit and
locked-cache yielding pinned as resolution decisions over
the real cache lock; reqwest as wire oracle -- the exact
request line/headers/body it produces are pinned),
implementation detail (cache-key digest spelling pinned
to the upstream sha256 construction, log field layout
beyond the upstream-asserted substrings/absences).
Negative probes resident, fail-open first: an empty
uppercase proxy var masks the lowercase one, ReqwestDefault
never touches env or the system resolver, an invalid
origin fails closed to Direct without resolving, invalid
proxy URLs (empty host, non-u16 port, non-http scheme)
are build errors before any socket, credentials never
cross origins or survive a route change, redirect/failure
logs and transport errors never carry the target URL or
its secrets, unsupported PAC schemes never stop the scan,
a bare suffix never matches a subdomain, hex/underscore
ports never host-match.

Failure cluster frozen before fixing: the first build
failed on the missing production bodies (factory cookie
store identity/equality, the mutex system-proxy cache and
its global priming/try-lock, async cached-before-permit
resolution, pool request logging and default-header
installation, redirect_next_request, transport error
classification from pool errors), and reading the upstream
assertions against the existing bodies showed the semantic
deviations behind them.  One root per cluster, fixed in
production, no assertion weakened:
(1) proxy_env_value let an empty uppercase value fall
through to the lowercase one; upstream masks it
(env.var(upper).or_else(lower).filter(non-empty)).
(2) configure_builder_decision accepted any string
containing "://" as a proxy URL ("://invalid" included);
now reqwest Proxy::all acceptance (http/https, non-empty
host, u16 port) and empty no_proxy collapses to None.
(3) RequestOrigin::parse treated a non-numeric port as
part of the host and used the scheme default; now the
origin is None and routing fails closed to Direct.
(4) NO_PROXY entries stripped only one bracket per side
and parsed ports with OCaml int syntax ("0x1bb" matched
443); now trim_matches brackets and Rust u16 parsing.
(5) The factory carried only a cookies-present bool, so
clone sharing and value equality had no body; it now
carries the shared store cell and compares configured
cookies (plus policy/fallback/protection/network-policy
key).  reusable_default_proxy now takes env plus the OS
lookup thunk, which must not run on the complete/partial
arms.  (6) The system-proxy cache was pure list functions
only; it now has the mutex body (single-flight miss,
try-lock async fast path, global priming) and the config
library links threads.  (7) Pool execution logged nothing
and could not classify its errors for the transport;
it now emits the final-outcome log (summary form on
manual-mode failure, never the target URL), carries
is_connect/is_timeout/status facts, installs builder
default headers, and maps to TransportError with the
request URL stripped (without_url).  redirect_next_request
(Location join, 301/302/303 rewrite, 307/308 replay
requirement) is a production body instead of a callback
the caller had to invent.

ococ overlap registration (registration only, no
linking): ococ has no outbound proxy routing, system/PAC
resolution, NO_PROXY matching or route-aware pool.
Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir): see round report.  Remaining
in this series: 0 unregistered; blocked sub-arms above.
Long tail, honestly: the remaining http-client test
surface (~97 fns: pool/policy/redirect census, transport
and limits, TLS fallback, custom CA/native roots,
network policy, client/builder/request, windows proxy
auth) stays unopened as series; root consumers do not
yet call the factory/cache/logging bodies from this line.

## Unit-test transcription round 11: transport / limits / network policy / builder (2026-12-27)

Scope note: the 640-case registry and the features (53),
home/keyring/secrets (28), path-crates (57), utils (46),
string/template (38), remaining-utils (58), plugin-archive
(25), install-context/diagnostics/headers-helper (20),
http-identity (22) and outbound-proxy (30) series stay as
their own calibers.  This round opens the next http-client
slice claimed by this partition: transport_tests (4 fns),
transport_limit_tests (11), network_policy_tests (6),
client_builder_tests (2) and the request.rs inline tests
(5), transcribed in
codex_config_transport_unit_surface_test.ml: 28/28
registered, 28 checks executed, 0 failures.  The rest of
http-client (pool census 24, policy 4, redirect 5, TLS
fallback 8+7, custom-CA/native-roots/windows-TLS/ca-env
19, client trace headers 1) is not in this series and is
not claimed here.  Lion four-class: pure semantic
(network-policy destination/account/revocation, body
preparation and Debug redaction, charset decoding, limit
accounting), mock IO (real loopback TCP fixtures through
the new production transport execution body
codex_config_http_transport_execution.ml -- HTTP/1.1
framing, chunked streaming, connection reuse, direct and
routed log capture, builder fallback), blocked sub-arms
only (tokio executor identity -- permit.run cancellation
and paused-clock deadline arithmetic pinned over the
production permit/clock facts, a blocked pull is woken by
revocation through the production slice loop;
reqwest/hyper as wire oracle -- the exact request
line/headers/body and response classification pinned;
https proxy CONNECT tunnels and TLS stay with the
injected byte-connection layer and are refused, never
silently downgraded), implementation detail (header-map
multiset comparison, log field layout beyond the
upstream-asserted substrings/absences).  Negative probes
resident, fail-open first: disabled logging suppresses
URL and body secrets on direct and routed clients while
the original keeps logging, connection errors never carry
the request URL, oversized success and error bodies
(declared and observed, chunked and content-length) fail
without sensitive diagnostics, endpoint restrictions
intersect and never widen through credential binding,
revoked accounts cannot be revived by republication,
unsupported SDK work is denied and cancelled under
restriction, a Connection: close request is never pooled
even when the server answers keep-alive, and an omitted
body stays redacted after enrichment and compression.

Failure cluster frozen before fixing: the first build
failed on the missing production bodies (no transport
execute/stream execution, no HTTP/1.1 framing or
connection pool, no builder/factory construction, no
network-policy changes receiver, no charset decoding),
and reading the upstream assertions against the existing
bodies showed the semantic deviations behind them.  One
root per cluster, fixed in production, no assertion
weakened: (1) endpoint restrictions compared raw URL text,
so case/default-port/empty-path spellings of an allowed
endpoint were denied (and a fragment spelling could not
be distinguished); endpoint identity is now canonicalized
to reqwest::Url equality (percent-encoding and
dot-segment spellings remain a registered residual that
can only narrow).  (2) Json request bodies serialized in
insertion order; serde_json::Value is a BTreeMap, so keys
now sort recursively on the wire, in traces and in
prepared trace bytes.  (3) A blocked body pull that hit
its revocation/deadline slice timeout terminated the
framing stream, so a stalled error body was reported as
the partial body instead of collapsing to body=None under
the stream-open deadline; slice timeouts are now
retryable with partial-line state retained.  (4) The
unbounded streamed error-body arm skipped charset
decoding (raw windows-1252 bytes reached the caller);
both arms now decode through reqwest text() semantics
(BOM sniff, WHATWG label mapping, unknown label falls
back to UTF-8 lossy).

ococ overlap registration (registration only, no
linking): ococ has no bounded transport, network-policy
permit lifecycle, charset-decoding error body or
connection-pool reuse rule.  Nothing verified to reuse.
No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir): see round report.  Remaining
in this series: 0 unregistered; blocked sub-arms above.
Long tail, honestly: the remaining http-client test
surface (69 fns: pool/policy/redirect census, TLS
fallback, custom CA/native roots/windows TLS/ca-env,
client trace headers) stays unopened as series; root
consumers do not yet call the transport execution bodies
from this line.

## Unit-test transcription round 12: route-aware pool / policy / redirect (2026-12-27)

Scope note: the 640-case registry and the features (53),
home/keyring/secrets (28), path-crates (57), utils (46),
string/template (38), remaining-utils (58), plugin-archive
(25), install-context/diagnostics/headers-helper (20),
http-identity (22), outbound-proxy (30) and transport (28)
series stay as their own calibers.  This round opens the
route-aware pool slice claimed by this partition:
route_aware_client_pool_tests (24 fns),
route_aware_policy_tests (4), route_aware_redirect_tests
(4) and route_aware_redirect_integration_tests (1),
transcribed in codex_config_route_pool_unit_surface_test.ml:
33/33 registered, 33 checks executed, 0 failures.  The rest
of http-client (TLS fallback 8+7, custom-CA/native-roots/
windows-TLS/ca-env 19, client trace headers 1) is not in
this series and is not claimed here.  Lion four-class: pure
semantic (redirect method/body/referer/credential-origin
rules, failure classification, builder Debug redaction,
route cache bounds), mock IO (real loopback TCP and
unix-socket fixtures through the production pool execution,
HTTP/1.1 exchange, request builder and policy bodies; env
injected for the CA arms instead of subprocess isolation),
blocked sub-arms only (real rustls/native-tls handshake as
oracle -- the untrusted-certificate verdict and its failure
classification are pinned, a TLS client execution body is
what a full arm needs; tokio executor identity -- deadline
covering route selection, queued construction and redirect
hops and revocation cancelling route selection are pinned
over the production clock/permit facts, eight-way queued
concurrency is the executor's; reqwest as wire oracle -- the
exact request line/headers/body it produces are pinned),
implementation detail (header order through the wire text
both clients produce, log layout beyond the asserted
substrings/absences/completion count).  Negative probes
resident, fail-open first: credentials and sensitive-marked
headers never cross origins in either protection arm, URL
auth is built once and stripped cross-origin,
proxy-authorization never reaches a unix socket or survives
a route change, an unavailable or revoked policy never
opens a socket, unsupported redirect schemes and redirect
overflow are errors, disabled logging exposes no
request/response secret, an untrusted certificate is a TLS
failure never a downgrade.

Failure cluster frozen before fixing: the first build
failed on the missing production bodies (request-builder
query/bearer/json/body-stream/debug and draft-carrying
send, pool_with_builder/without_redirects/for_unix_socket/
with_account_binding, redirect tracking, unix-socket
execution with listener-identity eviction, CONNECT tunnel
exchange, without_url), and reading the upstream
assertions against the existing bodies showed the semantic
deviations behind them.  One root per cluster, fixed in
production, no assertion weakened: (1) pool_execute took a
frozen now_ms snapshot, so route selection, queued
construction and later redirect hops spent nothing from
the request deadline; it now takes a clock and the
deadline discards a hop that overruns it.  (2) The hop
permit was never re-checked, so an account change during
redirect route selection still sent the next hop
(fail-open); revocation now cancels before the socket and
after the hop.  (3) A ReqwestDefault routed client returned
the 302 instead of following it, because the per-route
client never executed with transport redirect following;
manual and non-manual dispatch are now distinct, and a
no-redirect pool still returns the redirect response.
(4) An https proxy CONNECT was refused without contacting
the proxy, so a 407 challenge could not classify; the
CONNECT exchange now runs and a tunnel 407 is a connect
failure carrying its status, while a 200 tunnel is refused
rather than downgraded to plaintext.  (5) RequestBuilder
header() inserted instead of appending and the builder
carried no draft, so header precedence, sensitive marks
and replayability were lost on the routed path; it now
carries the draft with append/extend/query/bearer/json/
body-stream semantics.  (6) Wire serialization duplicated
an explicit content-length on streamed bodies.

ococ overlap registration (registration only, no
linking): ococ has no route-aware pool, network-policy
permit lifecycle or redirect credential rules.  Nothing
verified to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir): see round report.  Remaining
in this series: 0 unregistered; blocked sub-arms above.
Long tail, honestly: the remaining http-client test
surface (36 fns: TLS fallback, custom CA/native roots/
windows TLS/ca-env, client trace headers) stays unopened
as series; root consumers do not yet call the builder/
unix-socket bodies from this line.

## Unit-test transcription round 13: strict decode field retention (2026-12-27)

Scope note: prior series stay as their own calibers.  This
round opens the strict-decode surface on the config decode
main path (Ty.decode, the loader path), transcribing the
retention semantics of config_toml_tests / mcp_types_tests /
strict_config_tests where they land on the decoded record:
28/28 checks executed, 0 failures, in
codex_config_strict_decode_unit_surface_test.ml.  Lion
four-class: pure semantic (retention, defaults,
unknown-ignored, ill-typed retained fields, inline
bearer_token rejection on both transports, strict
unknown-field vocabulary), mock IO none, blocked none in
this series, implementation detail (record field order, raw
retained alongside typed fields).  Negative probes resident,
fail-open first: inline bearer_token never decodes on either
transport, an ill-typed retained field errors instead of
silently defaulting, unknown fields stay ignored and are
reported by the strict surface, legacy mcp name is accepted
and dropped as upstream _name.

Failure cluster frozen before fixing: the new checks did not
compile -- the decoded records had no fields for them.
Reading decode_model_provider / decode_mcp_server showed
the bearer-dropping class in production: known fields were
validated then discarded (let* _ = ...), surviving only in
raw, so decoded-record consumers silently lost them.
Provider dropped model_catalog_url, usage_url, project_id,
location, credential_file, websocket_connect_timeout_ms,
requires_openai_auth, supports_websockets,
supports_standalone_web_search and the auth / gateway_oauth
/ aws / capabilities sub-tables (experimental_bearer_token
itself was retained); mcp dropped auth, startup_readiness,
supports_parallel_tool_calls, tool_input_schema_max_bytes,
omit_tools_from, scopes, oauth_resource,
http_headers_helper(+env_vars) and the oauth / tools
sub-tables.  One root, fixed in production, no assertion
weakened: both records now retain every field upstream
retains after decode (sub-tables as values alongside raw),
with upstream defaults for absent fields.  Fixture note:
aws retention is pinned on amazon-bedrock and auth on a
provider without env_key, because upstream validation
rejects aws on custom providers and auth conflicting with
env_key/bearer -- those rejections are upstream semantics,
not weakened.

ococ overlap registration (registration only, no linking):
ococ has no codex config decode record surface.  Nothing
verified to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir ut13-config-build): config line
full runtest rc0, strict-decode 28/28.  Remaining in this
series: 0 unregistered.  Long tail, honestly: the remaining
http-client test surface (36 fns: TLS fallback, custom
CA/native roots/windows TLS/ca-env, client trace headers)
stays unopened as series; root consumers reading the newly
retained fields is root wiring, not this line.

## Unit-test transcription round 14: TLS fallback / custom CA / native roots / trace headers (2026-12-27)

Scope note: prior series stay as their own calibers.  This
round opens the remaining http-client surface:
tls_backend_fallback_tests (7 fns),
route_aware_tls_fallback_tests (8), custom_ca inline
tests (5), custom_ca_tls_tests (1), native_roots_tests
(2), windows_tls_tests (1), tests/ca_env.rs (10) and the
client.rs trace-header test (1), transcribed in
codex_config_tls_ca_unit_surface_test.ml: 35/35
registered, 35 checks executed, 0 failures.  (The round-13
long-tail note said 36; recount is 35.)  Lion four-class:
pure semantic (negotiation recognition and certificate
veto over the source chain, rustls cache bounds, CA env
selection and PEM acceptance/hint wording, traceparent
injection), mock IO (pool execution over injected hop
outcomes with attempt/body/backend counts, real temp CA
files read fresh per build, real threads coalescing one
roots load), blocked sub-arms only (real
rustls/native-tls/Schannel/platform-verifier handshakes:
custom-intermediate hostname validation, Windows
self-signed rejection, TLS 1.3 and intercepting-proxy
posts, ca_env subprocess env isolation -- env injected,
files real; the verdicts feeding them are pinned),
implementation detail (which destination a full cache
evicts, log layout beyond asserted substrings).  Negative
probes resident, fail-open first: a certificate marker
anywhere in the chain vetoes fallback, a cached rustls
destination never retries against itself, a
non-replayable body is never resent, empty/malformed CA
never builds, custom CA never selects the Windows
platform verifier, a panicking roots load never poisons
later reads.

Failure cluster frozen before fixing: the first build
failed on the missing production bodies (no chain
recognition, no retry handler, no fresh-file CA entry
points, no coalescing loader, no trace headers), and
reading the upstream assertions against the existing
bodies showed the semantic deviations behind them.  One
root per cluster, fixed in production, no assertion
weakened: (1) negotiation recognition was single-message
only, so a certificate veto in a source (or recognition
in a source under a plain outer message, or the raw
Schannel code) was misjudged; it now walks the
(Display, raw_os_error) chain with veto-anywhere
semantics, and should_retry adds is_connect/!is_timeout.
(2) The pool rustls cache was unbounded, remembered http
destinations, and never dropped unshared route clients;
remember is now https-only, duplicate-no-op, bounded at
16 with eviction dropping unshared routes.  (3) The
transport execution rustls_retry was a stub returning
the original error, so no native-TLS protocol failure
ever recovered; pool_rustls_retry_handler implements
retry_with_rustls (gate order, replay clone, remember
only after a successful retry, URL text never vetoes)
and the transport wires it.  (4) CA builds took injected
file bytes, so replaced/emptied/removed bundles had no
fresh-read semantics; env/bundle entry points now re-read
the file per build.  (5) Native roots had only a
decision table; the coalescing loader本体 now shares one
in-flight load across threads, never reuses a completed
load, recovers from a panicking load, and bypasses on
SSL env presence.  (6) No trace-header injection existed;
W3C traceparent/tracestate injection and extraction now
live in the client surface, invalid contexts inject
nothing.

ococ overlap registration (registration only, no
linking): ococ has no TLS backend fallback, custom-CA
bundle selection, native-roots coalescing or traceparent
injection.  Nothing verified to reuse.  No reuse was
available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir): see round report.  Remaining
in this series: 0 unregistered; blocked sub-arms above.
Long tail, honestly: http-client test surface is now
fully opened as series; root consumers do not yet call
the trace-header or fresh-file CA bodies from this line.

## Unit-test transcription round 15: cloud backend config slice (2026-12-27)

Scope note: prior series stay as their own calibers.  This
round opens the backend-client + cloud-client config slice
whose bodies live in this partition
(codex_config_cloud_backend; the rest of both crates stays
with their owning tracks): backend-client client.rs
workspace-messages / user-settings (4 fns), types.rs
workspace-messages decode (1), client_request_tests.rs
fedramp / factory-policy / bootstrap GETs / identity
headers (9), cloud-client client_tests.rs prewarm /
environment file / saved-environment catalog / origin
guard / loopback policy / model-catalog currency (7),
transcribed in
codex_config_cloud_backend_unit_surface_test.ml: 21/21
registered, 21 checks executed, 0 failures.  Lion
four-class: pure semantic (path-style endpoints, decode
defaults and unknown-type arm, fedramp validation scope,
prewarm wire bytes and deferred-environment arm, origin
guard, credential redaction), mock IO (user-settings GET
with cache-control revalidation, bootstrap GET execution
over injected route outcomes with destination/header/retry
counts, catalog pagination and file preview over injected
REST transport, policy acquire verdicts), blocked sub-arms
only (real wiremock/proxy discovery and subprocess env
isolation, real stalled-body socket timing, prewarm
response settings decode on the activation wire, real
TLS/gRPC transport; the verdicts they feed are pinned),
implementation detail (header order beyond asserted pairs,
error layout beyond typed variant and status).  Negative
probes resident, fail-open first: a policy denial sends
nothing on either route, a status response never
proxy-retries, a disabled fallback never retries, an
invalid account header is dropped, ill-typed user settings
error instead of defaulting, a repeated catalog cursor is
unavailable rather than a silent stop, a file-preview
failure never surfaces the response body, unsafe origins
and newline credentials are rejected, a revoked catalog
policy stays stale after republish.

Failure cluster frozen before fixing: the checks had no
production bodies to run against for the execution half of
the slice -- no cloud origin guard or client, no prewarm
wire encoder (tags and request record only), no catalog /
file-preview execution (filter and URL pieces only, and
the file bound was not enforced on returned bytes), no
bootstrap GET execution (decision table only), and the
backend client preserved no supplied factory, so a typed
policy denial could not fail a config GET before sending.
One root per cluster, fixed in production, no assertion
weakened: codex_config_cloud_backend_execution now carries
bootstrap execution (policy gate first, response returned
without retry, connect/timeout/request/stalled-body retry
once with URL and headers preserved, disabled fallback
never retries) wired into bundle/accounts variants, the
prost prewarm encoder in upstream field order with
deferred-environment only for explicit selections, the
origin guard (HTTPS except loopback http, userinfo/query/
fragment/path rejected, loopback http rejected under
managed or endpoint-restricted policy), catalog execution
(user then workspace scope, cursor pagination with
repeated-cursor unavailable, page bound, first-id dedup,
all failures collapse to unavailable) and file preview
(id guard before any request, non-200/transport collapse
without surfacing the body, oversize too-large); the
backend client record now preserves the supplied factory
(outbound proxy policy, fallback opt-in, network-policy
acquire) and get_config_bundle / get_accounts_check fail
with the typed policy denial before transport.

ococ overlap registration (registration only, no
linking): ococ has no backend-client/cloud-client config
slice, bootstrap proxy fallback, prewarm wire encoding or
saved-environment catalog.  Nothing verified to reuse.
No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir): see round report.  Remaining
in this series: 0 unregistered; blocked sub-arms above.
Long tail, honestly: root consumers do not yet call the
bootstrap/catalog/file execution bodies from this line;
backend-client and cloud-client surfaces outside the
config slice stay with their owning tracks and are not
claimed here.

## Unit-test transcription round 16: decode strictness / execpolicy loading (2026-12-27)

Scope note: prior series stay as their own calibers.  This
round opens the decode-strictness cluster on the config decode
main paths (Ty.decode, decode_exec_policy): duplicate fields,
unknown fields, path expansion, and execpolicy rules loading
priority, transcribed in
codex_config_decode_strictness_unit_surface_test.ml: 40/40
registered, 40 checks executed, 0 failures.  Sources:
requirements_exec_policy_tests (7 fns) + parse_pattern_token
arms, policy_tests rules_are_appended_in_priority_order,
layer_selection ignore_rules arm, strict_config unknown-field
arms, absolute-path deserialize/join semantics, serde struct
duplicate/unknown semantics.  Lion four-class: pure semantic
(rule conversion, decision severity, duplicate/unknown
handling, path expansion), mock IO (layer folders over
in-memory entries, guard state), blocked sub-arms only (real
.rules discovery / Starlark parsing in the execpolicy crate,
real dirs::home_dir, Windows canonical-matching host arms;
verdicts pinned here), implementation detail (tail any_of
cartesian expansion representation, matched-prefix attribution
among equal severity).  Negative probes resident, fail-open
first: short forbidden beats longer prompt, canonical_matching
never dropped, blank/both/neither pattern tokens never become
live rules, allow never accepted from requirements, ill-typed
rule fields error instead of dropping, duplicate known fields
error instead of first/last-wins.

Failure cluster frozen before fixing: 12/40 failed.  One root
per cluster, fixed in production, no assertion weakened:
(1) exec_policy_check was longest-match-wins, so a short
forbidden rule lost to a longer prompt rule; upstream
Evaluation::from_matches takes the most restrictive decision
(allow < prompt < prompt-user < forbidden, prompt-user
severity was also missing).  (2) decode_exec_policy dropped
canonical_matching (caseless matching) in conversion, joined
tail any_of alternatives into a literal "a|b" token that never
matches, accepted blank tokens / blank or empty any_of /
both-or-neither token forms, checked pattern before blank
justification (upstream order reversed), silently dropped
ill-typed justification/canonical_matching/token/any_of
elements, first-won duplicate known fields, and reported an
unknown decision with non-upstream wording; the typed surface
now strict-decodes (duplicate/ill-typed/unknown-variant
errors, unknown fields still ignored as upstream carries no
deny_unknown_fields) and converts in upstream to_policy
order with canonical_matching retained and tail alternatives
expanded.  (3) decode_mcp_server used the non-duplicate
document-order walk, so a duplicated known mcp field
first-won; it now uses the duplicate-tracking walk like
root/provider.  Existing requirements record literals gained
canonical_matching = false (representation, not assertion
change).

ococ overlap registration (registration only, no linking):
ococ has no codex config decode or execpolicy requirements
surface.  Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest -j 2,
separate build dir ut16-config-build): config line full
runtest rc0, decode-strictness 40/40, requirements 160/160,
upstream 147 (146 consistent / 1 drift), loader 92/92, misc
135/135, cloud 59/59, model-provider 47/47, config_test 382.
Remaining in this series: 0 unregistered; blocked sub-arms
above.  Long tail, honestly: canonical matching folds via
Unicode lowercase here vs NFD + full case folding upstream;
root consumers do not yet call exec_policy_check from this
line.

## Unit-test transcription round 17: external-agent config migration slice (2026-12-27)

Scope note: prior series stay as their own calibers.  This
round opens the previously unregistered config-translation
slice of external-agent-migration (config_values.rs, mcp.rs,
rewrite.rs, scope.rs, utils.rs), transcribed in
codex_config_external_migration_unit_surface_test.ml against
new production codex_config_external_agent_migration.ml:
45/45 registered, 45 checks executed, 0 failures.  Sources:
rewrite_tests (2 fns), scope_tests (3 fns), lib_tests MCP
arms (8 fns), plus code-derived arms for the untested
config_values/mcp/utils bodies in the same slice.  Lion
four-class: pure semantic (merge-missing, MCP table
translation, placeholder parsing, rewrite boundaries and
link preservation); mock IO (real temp dirs for .mcp.json /
.claude.json discovery, scope walk, copy_dir_recursive);
blocked sub-arms only (Windows reparse-point redirect arm,
real linkify TLD table beyond the pinned domains);
implementation detail (toml pretty-print blank lines, JSON
object key order -- sorted, serde_json default Map).
Negative probes resident, fail-open first: a symlinked
.codex or .agents/skills destination yields no scope,
existing config values and same-named MCP servers are never
overwritten, disabled / placeholder-arg / unsupported-
transport servers never become live entries, header and env
secrets become env-var references or drop the server instead
of landing literally, other projects' MCP entries never
leak in, symlinks are never followed by copy_dir_recursive.

Failure cluster: none -- the slice had no production bodies
in this line at all (no merge-missing, no MCP JSON
translation, no rewrite profile, no scope guard), so the
production module was written to the upstream bodies first
and all 45 checks passed on first run; no assertion was
weakened and no upstream deviation was found in this slice.
LinkFinder (url_must_have_scheme=false) is emulated for
scheme / mailto / www / bare-domain / email links with
trailing-punctuation and unbalanced-bracket trimming; the
upstream doc-file :line[:column] special case is kept.

ococ overlap registration (registration only, no linking):
ococ has no external-agent config migration surface.
Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir ut17-config-build): config line
full runtest rc0, external-migration 45/45, decode-
strictness 40/40, requirements 160/160, loader 92/92,
upstream 147 (146 consistent / 1 drift), config_test 382.
Remaining in this series: 0 unregistered; blocked sub-arms
above.  Long tail, honestly: detection, hooks, plugins,
sessions, memory, subagents and service orchestration in
external-agent-migration stay with their owning tracks and
are not claimed here; root consumers do not yet call the
migration bodies from this line.

## Unit-test transcription round 18: login token-data claims slice (2026-12-27)

Scope note: prior series stay as their own calibers.  This
round opens the login token-data slice whose bodies live in
this partition (codex_config_auth_claims_proxy_routing, round
9 semantic): token_data_tests (14 fns), account_user_id_tests
(6 fns, pinned at the parse_chatgpt_account_user_id boundary
the CodexAuth wrapper delegates to), protocol auth
plan_type_deserializes_raw_aliases (1 fn), plus code-derived
arms for the untested bodies in the same slice, transcribed
in codex_config_token_data_unit_surface_test.ml against new
production codex_config_token_data_claims.ml: 42/42
registered, 42 checks executed, 0 failures.  Lion four-class:
pure semantic (claim extraction, plan display/raw/workspace
table, expiration bounds, membership scoping, TokenData
serde round-trip, managed_session_id); mock IO none; blocked
sub-arms only (real auth.json storage / CodexAuth
construction in the account-user wrapper tests -- the parse
verdicts they assert are pinned); implementation detail
(JSON key order on encode, error layout beyond typed
variant/category).  Negative probes resident, fail-open
first: an uppercase or unknown plan never becomes a
known/workspace plan through serde claims, a non-object auth
namespace or top-level claims value errors instead of
silently defaulting fedramp/workspace off, duplicate known
claim fields error instead of first-wins, membership never
synthesizes from user_id/chatgpt_user_id and never crosses
workspaces, legacy TokenData never infers OAuth provenance
from unverified token claims.

Failure cluster frozen before fixing: the checks did not
compile -- no plan display/workspace accessors, no TokenData
record, no managed_session_id in this partition.  Reading
the upstream bodies against the existing claim parser then
showed three semantic deviations in production, one root per
cluster, fixed without weakening any assertion: (1) claims
parsed chatgpt_plan_type through the lowercasing
from_raw_value, so "PRO"/"Enterprise"/"HC" became known (and
workspace) plans; upstream AuthClaims deserializes PlanType
untagged over KnownPlan, case-sensitive, so those are
Unknown with raw spelling -- the claims path now uses
plan_type_of_serde_raw, from_raw_value keeps its lowercasing
for its own callers.  (2) Non-object top-level claims and
non-object profile/auth namespaces silently defaulted every
claim (fedramp false, no plan) instead of the serde struct
data error, so with_bearer_token treated ill-typed claims as
opaque instead of bailing; struct shape is now validated on
the claims, expiration and membership paths.  (3) Duplicate
known claim fields first-won; serde derive errors, and now
so does this parser.  New production carries the KnownPlan
display/workspace tables, IdTokenInfo plan accessors, the
TokenData record (oauth_provenance/login_owner_id default +
skip-when-None, account_id encodes null, unknown fields
ignored, duplicate known fields error) and
managed_session_id (empty user id is None even with a login
owner).

ococ overlap registration (registration only, no linking):
ococ has no codex token-data record or plan classification;
provider track carries its own auth copy and is not linked.
Nothing verified to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir ut18-config-build): config line
full runtest rc0, token-data 42/42.  Remaining in this
series: 0 unregistered; blocked sub-arms above.  Long tail,
honestly: the rest of login/ (auth manager, OAuth session,
storage, device code) stays with its owning track and is
not claimed here; root consumers do not yet call the
TokenData bodies from this line.

## Unit-test transcription round 19: agent-identity slice (2026-12-27)

Scope note: prior series stay as their own calibers.  This
round opens the agent-identity crate, whose neighbours already
live in this partition (auth claims/plan serde, allowed
ChatGPT hosts, Ed25519 sign/verify, RSA PKCS#1 verify):
lib.rs tests (16 fns) plus code-derived arms for the untested
bodies in the same slice, transcribed in
codex_config_agent_identity_unit_surface_test.ml against new
production codex_config_agent_identity.ml: 47/47 registered,
47 checks executed, 0 failures.  Lion four-class: pure
semantic (environment mapping, URL joining, retry
classification, JWT claims serde, JWKS verification verdicts,
signing payload formats, key derivation, ABOM, task-id
selection); mock IO (injected clock, timestamp, seed material
and unseal boundary); blocked sub-arms only (live HTTP
registration/JWKS fetch, OsRng draw, crypto_box
XSalsa20Poly1305 unseal body -- selection and error taxonomy
around it pinned, not faked); implementation detail (error
layout beyond upstream context wording).  Negative probes
resident, fail-open first: a custom or lookalike ChatGPT host,
non-443 port, userinfo, query, fragment or custom path never
maps to a production/staging environment; an untrusted or
missing kid, alg confusion, tampered payload, wrong
issuer/audience or expired-beyond-60s-leeway JWT never
verifies through the JWKS path; the payload-only path's
non-verification is pinned as the upstream contract, not
widened; duplicate/ill-typed/missing claim fields error
instead of defaulting plan/fedramp; non-retryable statuses
never retry; an omitted task id errors instead of inventing
one.

Failure cluster frozen before fixing: 46/47 on first run --
environment_rejects_query_fragment_password.  Root cause in
production, not the assertion: parse_url_facts drops a
non-numeric port to None, so
https://chatgpt.com:443.evil.example/backend-api read as host
chatgpt.com on the known-default port 443 and mapped to
Production, while upstream Url::parse rejects it.  Fixed by
re-checking authority port syntax in validate_endpoint_url
before the facts are consumed.  No assertion was weakened and
no other upstream deviation was found in this slice.  The
slice had no production bodies in this line before (only
feature/provider vocabulary mentions), so the production
module was written to the upstream bodies first: environment
mapping over validate_endpoint_url, claims serde with the
case-sensitive plan table (hc -> Enterprise, PRO -> Unknown),
JWKS RS256 verification with jsonwebtoken leeway/iss/aud
defaults, Ed25519 PKCS#8/SSH/assertion signing, key-material
and Curve25519 derivation, ABOM and register request shapes,
retry taxonomy and task-id precedence (Some("") wins, pinned).

ococ overlap registration (registration only, no linking):
ococ has no agent-identity surface.  Nothing verified to
reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune -j 2, separate
build dir config-ut19-build): config line full runtest rc0,
agent-identity 47/47.  Remaining in this series: 0
unregistered; blocked sub-arms above.  Long tail, honestly:
live registration/JWKS HTTP, the sealed-box unseal body and
root consumers wiring the assertion header stay with their
owning tracks and are not claimed here.

## Unit-test transcription round 20: websocket-auth slice (2026-12-27)

Scope note: prior series stay as their own calibers.  The cli
line pinned the upstream 14 fns in its own adjacent caliber
(round 18); this round carries the bodies in the config
partition and adds code-derived depth arms, a separate
caliber, never merged.  Sources: websocket-auth lib.rs +
auth_tests.rs (14 fns), transcribed in
codex_config_websocket_auth_unit_surface_test.ml against new
production codex_config_websocket_auth.ml: 44/44 registered,
44 checks executed, 0 failures.  Lion four-class: pure
semantic (args -> settings cross-flag guards and order,
digest arg, bearer header parsing, HS256 JWT verdicts, claim
validation order/boundaries, loopback classification); mock
IO (real temp secret files, injected cwd/home/clock); blocked
sub-arms only (clap derive parsing itself, http crate
HeaderMap construction validation, Windows path convention,
the live listener upgrade -- verdicts pinned here);
implementation detail (Debug layout beyond secret redaction,
io error Display beyond kind + upstream message).  Negative
probes resident, fail-open first: mode-specific flags without
--ws-auth, cross-mode flags, both token sources, a
malformed/short/empty/non-UTF-8 secret, a non-loopback
listener (incl. the v4-mapped IPv6 spelling) with no policy,
alg=none / alg confusion, a tampered/wrong-key/expired/
not-yet-valid JWT, issuer or audience mismatch, and a wrong
capability token never authorize; the no-mode policy
authorizing everything is pinned as the upstream contract,
gated separately by the non-loopback listener check, not
widened.  An RFC 7515 Appendix A.1 HS256 vector anchors the
signing helper independently of production HMAC.

Failure cluster frozen before fixing: the checks did not
compile -- no websocket-auth bodies in this partition.  First
run 42/43: capability_token_file_trimmed expected padded
header whitespace to fail, but upstream bearer_token_from_
headers trims the token, so padding authorizes and only
interior whitespace is part of the token; the assertion was
corrected to the upstream semantics (not weakened -- the
interior-whitespace negative probe replaced it) and the
RFC 7515 anchor was added.  No production deviation was
found; the slice had no bodies in this line before, so the
production module was written to the upstream bodies first:
cross-flag guard order with presence (not normalized)
checks, AbsolutePathBuf absolutization of relative/~ path
flags despite the absolute-path help wording, trimmed-secret
loading with the 32-byte floor checked before the u64 -> i64
skew conversion, digest-only capability retention with
constant-time compare, redacted policy Debug, HS256-only
JWT decode with exp required by the claims struct and
exp/nbf/issuer/audience validation in upstream order with
saturating skew arithmetic, and the loopback listener gate.

ococ overlap registration (registration only, no linking):
ococ has no websocket-auth surface; the cli partition carries
its own copy and is not linked.  Nothing verified to reuse.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir _build-ut20-config): config line
full runtest rc0, websocket-auth 44/44.  Remaining in this
series: 0 unregistered; blocked sub-arms above.  Long tail,
honestly: clap parsing, HeaderMap construction, the Windows
path convention and the live upgrade stay with their owning
tracks; root consumers do not yet call the policy bodies from
this line.

## Unit-test transcription round 21: config edit persistence slice (2026-12-27)

Scope note: prior series stay as their own calibers.  This
round opens the config write-back persistence surface whose
bodies live in this partition (codex_toml_edit): core
config/edit_tests.rs (46 fns incl. test_case arms: model /
service-tier / custom-path persistence, structured feature
toggles, tui keymap/session-picker/nux edits, skill config,
legacy-profile isolation, symlink chain/cycle, batch comment
preservation, notice edits, clear-path noop, subagent limit,
notification toggle, builder round trips, realtime audio/voice,
selected user config file, project trust, oss provider) plus
code-derived arms for the untested bodies in the same slice,
transcribed in
codex_config_edit_persistence_unit_surface_test.ml: 55/55
registered, 55 checks executed, 0 failures.  Lion four-class:
pure semantic (edit -> persisted document, exact bytes where
upstream asserts exact bytes, parsed equality where upstream
parses); mock IO (real temp codex homes, real symlink
chain/cycle, selected config file); blocked sub-arms only
(tokio spawn_blocking apply wrapper -- the blocking verdict it
delegates to is pinned; core ConfigBuilder
effective_agent_max_threads -- CLI-over-user precedence pinned
at the merge layer here, the builder body stays with its
owning track; Windows project-trust key spelling -- POSIX arm
pinned); implementation detail (atomic-write temp naming,
nux count ordering).  Negative probes resident, fail-open
first: a symlink cycle never writes through the cycle,
clearing a missing path and empty edits never create
config.toml, custom notification filters reject a boolean
toggle leaving the file byte-identical, an invalid or legacy
oss provider never persists, legacy profile contents are
never rewritten by root model edits, a structured feature
toggle never drops nested settings (credential broker
included), an invalid existing document is never overwritten.

Failure cluster frozen before fixing: 54/55 on first run --
multi_agent_v2_nested_edit_preserves_legacy_boolean_toggle.
Root cause in production, not the assertion: after the nested
edit spelled the structured table as dotted assignments
(multi_agent_v2.enabled = ... under [features]), ClearPath
was a noop -- remove_key found no exact assignment and
remove_table found no section, so clearing the feature left
it live (fail-open).  remove_table now also drops dotted
assignments under an ancestor section whose full key path is
under the removed table, and an inline-table assignment at
the table path itself, matching toml_edit removal.  No
assertion was weakened.  Two bodies had no production entry
point in this partition and were written to the upstream
bodies: builder_for_config (selected user config file wins,
codex_home/config.toml fallback) and validate_oss_provider /
set_default_oss_provider (lmstudio/ollama only, legacy
ollama-chat removal wording, InvalidInput, rejection never
touches config.toml, persist failure wrapped as upstream).

ococ overlap registration (registration only, no linking):
ococ has no codex config write-back surface (its config
update writes opencode JSON).  Nothing verified to reuse.
No reuse was available.

Build + tests green (TMPDIR in workspace, dune runtest
-j 2, separate build dir _build-ut21-config): config line
full runtest rc0, edit-persistence 55/55, config_test 382,
upstream 147 (146 consistent / 1 drift), loader 92/92,
requirements 160/160, misc 135/135.  Remaining in this
series: 0 unregistered; blocked sub-arms above.  Long tail,
honestly: mcp_edit_tests and the rest of core/src/config
test files (permission profile, runtime settings, network
config) stay unopened as series; root consumers do not yet
call builder_for_config / set_default_oss_provider from this
line.

## Unit-test transcription round 22: MCP edit persistence slice (2026-12-27)

Scope note: prior series stay as their own calibers.  This
round opens mcp_edit_tests (core/src/config/mcp_edit_tests.rs,
19 fns / 21 arms incl. test_case arms) plus code-derived arms
for the untested bodies in the same slice (document_helpers
serialize_mcp_server_table ordering/dropping, merge_inline_table
key removal, load gate), transcribed in
codex_config_mcp_edit_unit_surface_test.ml: 41 checks executed
(21 upstream arms, 20 code-derived), 0 failures, 1 blocked arm.
Boundary: ReplaceMcpServers in this partition takes raw TOML
tables, so typed servers are spelled as the raw table upstream
serialize consumes and load_global_mcp_servers is pinned as
load_global_mcp_servers_raw + decode_mcp_server; exact bytes
where upstream asserts exact bytes.  Lion four-class: pure
semantic (serialize ordering, default dropping, inline merge);
mock IO (real temp codex homes); blocked sub-arm (1):
output_token_limit = usize::MAX exceeds the i64 raw-table
boundary and needs the typed serialize body in this partition
to pin the TOML-integer-range error -- counted blocked, not
faked, i64::MAX boundary pinned instead; implementation
detail (HashMap order upstream, sorted by serialize here).
Negative probes resident, fail-open first: an inline bearer
token never loads and never persists, removing keys from an
inline entry really removes them, a stale server is removed on
replace, unknown/default fields never persist, an invalid
existing document is never overwritten, ill-typed and
zero-limit servers error on decode.

Failure cluster frozen before fixing: 14/41 failed.  Roots,
fixed in production, no assertion weakened: (1) serialize did
not sort env/http_headers/env_http_headers (table_from_pairs
sorts) nor tools by name, oauth fields kept input order with
empty client_id and unknown fields persisting; serialize now
canonicalizes all three.  (2) set_table_section rendered
tools.search as an inline table under a [tools] header instead
of the implicit-tools [mcp_servers.docs.tools.search] section;
section rendering is now recursive with all-table sub-tables
implicit.  (3) set_mcp_server_entry_text treated an inline
entry as an explicit section (get_value cannot distinguish),
so inline comments/decor were lost and removed keys stayed
live (fail-open); the assignment check now comes first and
merge retains only replacement keys.  (4) inline_remove
rebuilt the table losing decor spacing, inline_set dropped
entry trailing decor, and inline tables rendered compact
{name = ...} instead of toml_edit { name = ... } (sourced
env_vars).  No upstream deviation beyond these.

ococ overlap registration (registration only, no linking):
ococ has no codex MCP config write-back surface.  Nothing
verified to reuse.  No reuse was available.

Build + tests green (TMPDIR in workspace, dune -j 2, separate
build dir _build-ut22-config): mcp-edit 41/41, 1 blocked;
config line full runtest rc0 (see commit).  Remaining in this
series: 0 unregistered; blocked arm above.  Long tail,
honestly: the rest of core/src/config test files (permission
profile, runtime settings, network config, mcp_config) stay
unopened as series; root consumers do not yet call the typed
serialize body from this line.
