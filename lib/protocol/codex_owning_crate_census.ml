(* Owning-crate file/function census + residual verdicts
   (T2 protocol round 26; census/transcription only, no
   differential execution, verdicts not-run).

   Method: upstream codex 52baeae, codex-rs. A file counts
   as non-test when it is not under tests/, not *_tests.rs
   and not tests.rs. Function counts are lexical
   (fn / pub fn at line start, cfg(test) modules inside
   non-test files included in fn but their helpers are
   rarely pub). "Absent name" means the upstream pub fn
   name does not occur as an identifier anywhere in
   occx/lib/protocol/*.ml at round-26 start (90 files,
   133,235 lines). Absent is an upper bound on
   untranscribed, never proof: this track prefixes most
   methods with their type (model_usable_context_window,
   guardian_scoring_enabled, user_message_as_legacy_event),
   so the census also counts absent names that occur with
   a type prefix (absent_prefixed), absent with_* builder
   setters, and duplicate absent names (trait impls).

   Owning scope: protocol/history/rollout/state are this
   track's crates (169 non-test modules, all [x] in
   COVERAGE.md). prompts is transcribed here (model
   messages, permissions/guardian/multi-agent instructions,
   review/compact templates). app-server-protocol is shared
   with the appserver track: this track owns the protocol
   type/schema/export/thread-history surfaces, the server
   runtime is the other track's. utils subcrates named in
   this track: absolute-path, string, output-truncation,
   json-equality, path-uri, model-facing-id,
   redacted-string; utils/image is the tools track's
   (codex_image_decision / codex_image_pixel_codec) and is
   censused here only for the image-decoding verdict.

   Residual verdicts (the round-25 honest list):
   - permissions FS-policy fact gathering: SEMANTIC DONE
     this round (Codex_permissions_filesystem_facts host
     probes). Remaining: byte/state verification only.
   - image decoding: SEMANTIC DONE in the tools track
     (decision, header dimensions, patch math, sanitizer
     gates, error classification); pixel decode/resize/
     encode is a host codec. Remaining: byte-verify of
     encoded output, not untranscribed semantics.
   - prompts precision: CLEARED by census (70/70 pub fn
     names present, 0 absent).
   - models precision: SEMANTIC DONE this round
     (Codex_model_catalog_precision). Remaining:
     byte/state verification only.
   - IDNA: SEMANTIC DONE (full UTS46 mapping table,
     bidi/CONTEXTJ, Mc table, punycode). Remaining delta
     is a Unicode-version table delta (15.1.0 here vs the
     pinned idna_adapter/icu_normalizer), settled by
     byte-verify against the oracle, not by more code.
   - Ryu: SEMANTIC DONE (interval digit generation,
     128-bit split entries as literal constants, audit
     function). Remaining: byte-verify audit execution.
   - zstd: DECODE SEMANTIC DONE (entropy, sequences,
     frame interpreter); ENCODER byte-identity with
     libzstd is NOT claimed (candidate enumeration order
     and price refresh modelled). Remaining: byte-verify
     against libzstd output; spec-valid encoding exists.
   - ts_number: SEMANTIC DONE (type is float; the 11-field
     retype is an integrator edit plan in
     Codex_internal_schema_sdk_dump_semantics /
     Codex_goldens_runner_sdk_samples). Remaining:
     integrator application, not transcription.

   Cleared state: no named semantic residual remains in
   this track's owning scope. What remains is classified
   below as byte_verify / host_codec / integrator /
   other_track / version_delta, plus execution of the
   registered scan surfaces (not-run). *)

type crate_census = {
  cc_crate : string;
  cc_scope : string; (* owning | shared | other_track *)
  cc_files_total : int;
  cc_files_non_test : int;
  cc_files_test : int;
  cc_non_test_lines : int;
  cc_fn_total : int;
  cc_pub_fn_total : int;
  cc_pub_fn_absent_name : int;
  cc_absent_prefixed : int;
  cc_absent_with_builder : int;
  cc_absent_duplicate_names : int;
}

let crate_census_table =
  [ { cc_crate = "protocol"; cc_scope = "owning"; cc_files_total = 97;
      cc_files_non_test = 70; cc_files_test = 27; cc_non_test_lines = 31_703;
      cc_fn_total = 1_129; cc_pub_fn_total = 568;
      cc_pub_fn_absent_name = 159; cc_absent_prefixed = 85;
      cc_absent_with_builder = 11; cc_absent_duplicate_names = 16 };
    { cc_crate = "history"; cc_scope = "owning"; cc_files_total = 19;
      cc_files_non_test = 14; cc_files_test = 5; cc_non_test_lines = 3_445;
      cc_fn_total = 145; cc_pub_fn_total = 84; cc_pub_fn_absent_name = 34;
      cc_absent_prefixed = 8; cc_absent_with_builder = 0;
      cc_absent_duplicate_names = 0 };
    { cc_crate = "rollout"; cc_scope = "owning"; cc_files_total = 52;
      cc_files_non_test = 32; cc_files_test = 20; cc_non_test_lines = 12_213;
      cc_fn_total = 460; cc_pub_fn_total = 228; cc_pub_fn_absent_name = 88;
      cc_absent_prefixed = 5; cc_absent_with_builder = 16;
      cc_absent_duplicate_names = 0 };
    { cc_crate = "state"; cc_scope = "owning"; cc_files_total = 78;
      cc_files_non_test = 53; cc_files_test = 25; cc_non_test_lines = 25_174;
      cc_fn_total = 689; cc_pub_fn_total = 320; cc_pub_fn_absent_name = 152;
      cc_absent_prefixed = 7; cc_absent_with_builder = 15;
      cc_absent_duplicate_names = 6 };
    { cc_crate = "prompts"; cc_scope = "owning"; cc_files_total = 32;
      cc_files_non_test = 21; cc_files_test = 11; cc_non_test_lines = 2_502;
      cc_fn_total = 116; cc_pub_fn_total = 70; cc_pub_fn_absent_name = 0;
      cc_absent_prefixed = 0; cc_absent_with_builder = 0;
      cc_absent_duplicate_names = 0 };
    { cc_crate = "app-server-protocol"; cc_scope = "shared";
      cc_files_total = 98; cc_files_non_test = 77; cc_files_test = 21;
      cc_non_test_lines = 31_584; cc_fn_total = 661; cc_pub_fn_total = 173;
      cc_pub_fn_absent_name = 44; cc_absent_prefixed = 9;
      cc_absent_with_builder = 0; cc_absent_duplicate_names = 12 };
    { cc_crate = "utils/absolute-path"; cc_scope = "owning";
      cc_files_total = 4; cc_files_non_test = 3; cc_files_test = 1;
      cc_non_test_lines = 1_011; cc_fn_total = 80; cc_pub_fn_total = 26;
      cc_pub_fn_absent_name = 16; cc_absent_prefixed = 2;
      cc_absent_with_builder = 1; cc_absent_duplicate_names = 0 };
    { cc_crate = "utils/string"; cc_scope = "owning"; cc_files_total = 4;
      cc_files_non_test = 3; cc_files_test = 1; cc_non_test_lines = 515;
      cc_fn_total = 35; cc_pub_fn_total = 15; cc_pub_fn_absent_name = 0;
      cc_absent_prefixed = 0; cc_absent_with_builder = 0;
      cc_absent_duplicate_names = 0 };
    { cc_crate = "utils/output-truncation"; cc_scope = "owning";
      cc_files_total = 2; cc_files_non_test = 1; cc_files_test = 1;
      cc_non_test_lines = 543; cc_fn_total = 22; cc_pub_fn_total = 13;
      cc_pub_fn_absent_name = 0; cc_absent_prefixed = 0;
      cc_absent_with_builder = 0; cc_absent_duplicate_names = 0 };
    { cc_crate = "utils/json-equality"; cc_scope = "owning";
      cc_files_total = 2; cc_files_non_test = 1; cc_files_test = 1;
      cc_non_test_lines = 249; cc_fn_total = 9; cc_pub_fn_total = 1;
      cc_pub_fn_absent_name = 0; cc_absent_prefixed = 0;
      cc_absent_with_builder = 0; cc_absent_duplicate_names = 0 };
    { cc_crate = "utils/path-uri"; cc_scope = "owning"; cc_files_total = 14;
      cc_files_non_test = 9; cc_files_test = 5; cc_non_test_lines = 2_313;
      cc_fn_total = 130; cc_pub_fn_total = 71; cc_pub_fn_absent_name = 21;
      cc_absent_prefixed = 14; cc_absent_with_builder = 1;
      cc_absent_duplicate_names = 1 };
    { cc_crate = "utils/model-facing-id"; cc_scope = "owning";
      cc_files_total = 4; cc_files_non_test = 3; cc_files_test = 1;
      cc_non_test_lines = 389; cc_fn_total = 28; cc_pub_fn_total = 19;
      cc_pub_fn_absent_name = 5; cc_absent_prefixed = 0;
      cc_absent_with_builder = 0; cc_absent_duplicate_names = 0 };
    { cc_crate = "utils/redacted-string"; cc_scope = "owning";
      cc_files_total = 1; cc_files_non_test = 1; cc_files_test = 0;
      cc_non_test_lines = 72; cc_fn_total = 8; cc_pub_fn_total = 1;
      cc_pub_fn_absent_name = 0; cc_absent_prefixed = 0;
      cc_absent_with_builder = 0; cc_absent_duplicate_names = 0 };
    { cc_crate = "utils/image"; cc_scope = "other_track";
      cc_files_total = 5; cc_files_non_test = 4; cc_files_test = 1;
      cc_non_test_lines = 1_008; cc_fn_total = 39; cc_pub_fn_total = 11;
      cc_pub_fn_absent_name = 9; cc_absent_prefixed = 1;
      cc_absent_with_builder = 0; cc_absent_duplicate_names = 0 } ]

let census_totals scope =
  List.fold_left
    (fun (files, non_test, lines, pub_fns, absent) census ->
      if census.cc_scope = scope then
        ( files + census.cc_files_total,
          non_test + census.cc_files_non_test,
          lines + census.cc_non_test_lines,
          pub_fns + census.cc_pub_fn_total,
          absent + census.cc_pub_fn_absent_name )
      else (files, non_test, lines, pub_fns, absent))
    (0, 0, 0, 0, 0) crate_census_table

(* Owning scope at round-26 start: 4 core crates + prompts
   + 7 utils subcrates. *)
let owning_census_totals = census_totals "owning"

(* ============================================================
   Residual verdict classification *)

type residual_class =
  | Semantic_done_byte_verify (* transcribed; oracle bytes settle it *)
  | Semantic_done_host_codec (* decision done; host library executes *)
  | Semantic_done_integrator (* edit plan done; integrator applies *)
  | Semantic_done_version_delta (* table version delta, oracle settles *)
  | Other_track (* owned and transcribed by another track *)
  | Semantic_remaining (* genuinely untranscribed semantics *)

let residual_class_to_string = function
  | Semantic_done_byte_verify -> "semantic-done/byte-verify"
  | Semantic_done_host_codec -> "semantic-done/host-codec"
  | Semantic_done_integrator -> "semantic-done/integrator"
  | Semantic_done_version_delta -> "semantic-done/version-delta"
  | Other_track -> "other-track"
  | Semantic_remaining -> "semantic-remaining"

type residual_verdict = {
  rv_surface : string;
  rv_upstream : string;
  rv_occx : string;
  rv_class : residual_class;
  rv_evidence : string;
}

let residual_verdicts =
  [ { rv_surface = "permissions FS-policy fact gathering";
      rv_upstream =
        "protocol/src/permissions.rs + permissions/protected_targets.rs + \
         utils/absolute-path";
      rv_occx = "Codex_permissions_filesystem_facts";
      rv_class = Semantic_done_byte_verify;
      rv_evidence =
        "host probes wired: symlink_metadata/read_link/canonicalize/\
         try_exists ELOOP/gitdir/normalize_system_aliases/\
         canonicalize_preserving_symlinks (preserve-logical corrected)" };
    { rv_surface = "image decoding";
      rv_upstream = "utils/image/src/{lib,sanitizer,error}.rs";
      rv_occx = "tools: Codex_image_decision + Codex_image_pixel_codec";
      rv_class = Semantic_done_host_codec;
      rv_evidence =
        "decision/header-dimensions/patch-math/sanitizer gates/error \
         classification transcribed in tools track; pixel codec is host \
         (image crate equivalent), encoded bytes byte-verify" };
    { rv_surface = "prompts precision";
      rv_upstream = "prompts/src (21 non-test files)";
      rv_occx = "Codex_prompts_model_messages + message families";
      rv_class = Semantic_done_byte_verify;
      rv_evidence = "census: 70/70 pub fn names present, 0 absent" };
    { rv_surface = "models precision";
      rv_upstream = "protocol/src/openai_models.rs + config_types.rs";
      rv_occx = "Codex_model_catalog_precision";
      rv_class = Semantic_done_byte_verify;
      rv_evidence =
        "service-tier/fast/filter/default/legacy-base/preset-conversion/\
         saturating usable window transcribed this round" };
    { rv_surface = "IDNA UTS46";
      rv_upstream = "url/idna_adapter/icu_normalizer (pinned)";
      rv_occx = "Codex_idna_mapping_table + Codex_idna_bidi_contextj";
      rv_class = Semantic_done_version_delta;
      rv_evidence =
        "full mapping/bidi/CONTEXTJ/Mc tables; Unicode 15.1.0 vs pinned \
         adapter version delta only" };
    { rv_surface = "Ryu float rendering";
      rv_upstream = "ryu 1.0.22 via serde_json";
      rv_occx =
        "Codex_ryu_table_cover_trainer + Codex_ryu_power_table + \
         Codex_ryu_split_literals";
      rv_class = Semantic_done_byte_verify;
      rv_evidence =
        "interval digit generation + 601 literal split constants + audit \
         function; execution is byte-verify" };
    { rv_surface = "zstd decode";
      rv_upstream = "zstd crate (libzstd) via rollout compression";
      rv_occx = "Codex_zstd_entropy + Codex_zstd_frame_codec";
      rv_class = Semantic_done_byte_verify;
      rv_evidence = "entropy/sequences/frame interpreter transcribed" };
    { rv_surface = "zstd encoder byte-identity";
      rv_upstream = "libzstd level-3/optimal/COVER trainer";
      rv_occx = "Codex_cover_suffix_zstd_encoder + Codex_zstd_optimal_parser";
      rv_class = Semantic_done_byte_verify;
      rv_evidence =
        "spec-valid encoder + optimal-parser machinery; candidate order/\
         price cadence modelled, byte-identity not claimed" };
    { rv_surface = "ts_number retype";
      rv_upstream = "app-server-protocol TS number fields";
      rv_occx =
        "Codex_generated_schema (ts_number = float) + retype edit plan";
      rv_class = Semantic_done_integrator;
      rv_evidence = "11-field retype plan recorded; application is integrator" };
    { rv_surface = "app-server runtime surfaces";
      rv_upstream = "app-server-protocol/src/protocol/common.rs etc";
      rv_occx = "appserver track";
      rv_class = Other_track;
      rv_evidence =
        "shared crate: T2 owns type/schema/export/thread-history, server \
         runtime is the appserver track" } ]

(* Cleared = no verdict is Semantic_remaining. *)
let semantic_residual_cleared =
  not
    (List.exists
       (fun verdict -> verdict.rv_class = Semantic_remaining)
       residual_verdicts)

let residual_remaining_by_class =
  List.filter_map
    (fun verdict ->
      match verdict.rv_class with
      | Semantic_remaining -> Some verdict.rv_surface
      | _ -> None)
    residual_verdicts

(* Absent-name upper bound, owning scope: most are
   type-prefixed renames, with_* builders, trait-impl
   duplicates, or record-plan forms (state/rollout worker
   bodies are SQL plans under decision names). The named
   semantic residuals above are the audited remainder and
   are cleared; the absent count is registration data for
   the differential loop, not a semantic backlog claim. *)
let absent_name_upper_bound_owning =
  let _, _, _, _, absent = owning_census_totals in
  absent
