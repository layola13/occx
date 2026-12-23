(* Protocol round 13 (T2 protocol, 2026-12-23; transcription
   only, hard rule until 2026-12-24 07:36 CST: no network, no
   login/dialogue testing, no debugging, no compare/golden
   execution; minimal compile sanity only).

   This round clears the registered long tail by transcribing
   the generator BODIES and precision layers earlier rounds
   registered as plans/tables:
   - app-server-protocol/src/export.rs (cfg(test) generation
     body, 3,142 lines upstream): experimental TS/JSON
     filtering, schema bundle + flat-v2 bundle construction,
     ref rewriting, variant-title annotation, index.ts
     generation, header/trim rules, and its 7 unit tests as
     verdict functions (crate goldens).
   - experimental_api.rs + codex-experimental-api-macros:
     ExperimentalApi derive semantics and the inventory
     registry (86 experimental client methods, 94 struct
     fields, 5 enum variants at 52baeae).
   - sdk/python/scripts/update_sdk_artifacts.py generation
     body: bundle normalization (flatten/open-ended enum,
     annotate, email/guardian/ThreadItem patches), datamodel-
     codegen invocation shape, post-passes (open enums,
     inline-media renames, legacy alias, display fallback,
     timestamp normalization), notification registry
     generation, public-API field tables.
   - Generated schema codec bodies: TS declaration rendering,
     Python class rendering and JSON Schema (schemars shape)
     rendering from a schema AST, plus encode/decode codecs
     executing over that AST (the per-type bodies the
     generators emit, as one interpreter).
   - Precomputed compare deepening: internal RolloutLine
     schema construction (the one internal_json_schema
     entry), stable/experimental write plans over decoded
     maps, per-map diff classification with upstream
     contexts. Transcribed, NOT executed against archives.
   - Precision corners: serde_json strict parser with
     upstream error wording/positions, pretty formatter,
     sort_all_objects, Number classification; Ryu shortest
     float rendering (f64/f32, JSON shape) and ECMA-262
     Number::toString / parseFloat / parseInt contrast;
     ECMA string UTF-16 indexing; zstd frame/window/
     dictionary/block precision tables.

   Reuse (iron rule): Codex_json.t (ococ lib/json.ml value
   shape, source-text numbers), Codex_regexp_pydantic_interpreter scan/
   filter helpers and golden verdict shapes,
   Codex_precomputed_payload registry/compare,
   Codex_json_schema_validator_codecs plans, Codex_zstd_entropy frame
   primitives. ococ has no codex export/python-codegen/
   precomputed semantics (its codemode_schema/schema_
   contracts are opencode schema semantics), so the
   generator bodies are re-transcribed from upstream; no
   dune dependency on the ococ library. *)


(* File-size split (2026-12-23, user rule: no source file
   over 2000 lines): the original 6,513-line
   codex_schema_generator_facade.ml is split at its section boundaries
   into five codex_schema_generator_*.ml modules, code moved
   verbatim with no semantic change. Later parts [open]
   earlier parts (sequential dependency, as in the original
   single file); codex_schema_generator_facade.ml remains as a facade
   re-exporting all five parts via [include], so existing
   references to Codex_schema_generator_facade are unchanged. *)

(* Facade: re-export every part in original section order;
   later definitions shadow earlier ones exactly as in the
   original single file. *)
include Codex_experimental_api_registry
include Codex_app_server_export_generator
include Codex_python_sdk_artifact_generator
include Codex_schema_codecs_precomputed
include Codex_export_goldens_number_rendering
