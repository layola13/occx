(* Protocol long-tail deepening (T2 protocol, round 11).
   Upstream (52baeae): codex-rs/app-server-protocol/src/
   {precomputed_exports,schema_fixtures,export}.rs (+ tests),
   codex-rs/history RolloutLine/RolloutItem,
   sdk/python/src/openai_codex/generated/v2_all.py (pydantic
   >=2.12, locked 2.13.4) + client.py model_dump call site,
   sdk/{typescript,python} samples/tests/examples/docs,
   ECMA-262 RegExp v-flag class-set notation.
   This module clears the round-10 remaining-long-tail list
   item by item as transcribed semantics (plans, registries,
   validators); nothing here decompresses a precomputed
   payload, runs an SDK test/sample, or executes a compare
   against the trees (hard rule until 2026-12-24 07:36 CST:
   semantic transcription only, minimal compile sanity).
   Reuse (iron rule): Codex_json.t (ococ lib/json.ml shape,
   source-text numbers), Codex_precomputed_payload registry/
   compare semantics, Codex_record_codecs plans/validate_type/
   pydantic catalog/ts_number migrations,
   Codex_json_schema_validator_codecs codec plans + encode/decode_record,
   Codex_pattern_ecma property tables, Codex_sdk_samples_tests_registry
   registry. ococ has no codex precomputed/pydantic/ECMA-v/
   SDK-test semantics (its schema modules are opencode
   semantics), so the engines below are new but built on the
   reused shapes; no dune dependency on the ococ library. *)

module J = Codex_json
module Sem = Codex_json_schema_validator_codecs
module PP = Codex_precomputed_payload
module RC = Codex_record_codecs
module EC = Codex_pattern_ecma
module SDK = Codex_sdk_samples_tests_registry

(* ============================================================
   1. Precomputed decompress-compare plan semantics
   (registry / digest / compare plan; transcribed, the
   compare itself is NOT executed this round)

   Upstream pipeline, in order:
   - load_exports(set): include_bytes! archive ->
     zstd::stream::decode_all (context "decompress
     precomputed app-server protocol exports") ->
     serde_json::from_slice::<PrecomputedExports> (context
     "decode precomputed app-server protocol exports");
     struct field order typescript, json_schema,
     internal_json_schema; each a BTreeMap<String,String>
     (sorted relative path -> contents, CRLF already
     normalized to LF by collect_export_files_recursive at
     write time).
   - write side per map: write_typescript_exports (index.ts
     skipped unless generate_indices; GENERATED_TS_HEADER
     stripped unless ensure_headers or the file is an index;
     then optional Prettier --write --log-level warn, then
     trim_trailing_whitespace_in_ts_files) and write_exports
     for json/internal; every path passes
     validated_relative_path (non-empty, all components
     Normal; bail "invalid precomputed export path: {path}")
     and write_export (create_dir_all parent, fs::write;
     contexts "Failed to create {parent}" / "Failed to
     write {path}").
   - compare side (tests): collect_export_files_recursive
     of each written tempdir must equal the decoded map
     exactly (BTreeMap equality). Fixture-tree comparison
     instead uses read_file_bytes normalization (round 10
     tf_sha256_fixture). Digest-first triage below mirrors
     that equality without materializing contents: an
     archive entry matches the tree iff its SHA-256 equals
     the registry tf_sha256_export (collect_export shape),
     because the archive stores exactly that byte shape. *)

type compare_step = {
  cs_order : int;
  cs_name : string;
  cs_detail : string; (* upstream call / context wording *)
  cs_executes : bool;
    (* false for every step this round: plan only *)
}

let precomputed_compare_plan ~experimental : compare_step list =
  let set = if experimental then "experimental" else "stable" in
  [ { cs_order = 1; cs_name = "select_archive";
      cs_detail =
        "include_bytes!(schema/precomputed/app-server-exports-"
        ^ set ^ ".json.zst)"; cs_executes = false };
    { cs_order = 2; cs_name = "decompress";
      cs_detail =
        "zstd::stream::decode_all, context \"decompress \
         precomputed app-server protocol exports\"";
      cs_executes = false };
    { cs_order = 3; cs_name = "decode_json";
      cs_detail =
        "serde_json::from_slice::<PrecomputedExports>, context \
         \"decode precomputed app-server protocol exports\"; \
         fields typescript/json_schema/internal_json_schema";
      cs_executes = false };
    { cs_order = 4; cs_name = "validate_paths";
      cs_detail =
        "validated_relative_path per key: non-empty, every \
         component Normal, else bail \"invalid precomputed \
         export path: {path}\"";
      cs_executes = false };
    { cs_order = 5; cs_name = "write_typescript";
      cs_detail =
        "write_typescript_exports(default options: indices + \
         headers kept, prettier None in tests) then \
         trim_trailing_whitespace_in_ts_files";
      cs_executes = false };
    { cs_order = 6; cs_name = "write_json_schema";
      cs_detail =
        "generate_json_with_experimental("
        ^ string_of_bool experimental ^ ") -> write_exports";
      cs_executes = false };
    { cs_order = 7; cs_name = "write_internal_json_schema";
      cs_detail =
        (if experimental then
           "experimental internal map is BTreeMap::new() \
            (empty); nothing written"
         else
           "generate_internal_json_schema(stable) -> \
            write_exports of the internal map");
      cs_executes = false };
    { cs_order = 8; cs_name = "collect_and_compare";
      cs_detail =
        "collect_export_files_recursive(tempdir) == decoded \
         map per tree (BTreeMap equality, sorted keys); \
         digest-first equivalent: sha256(contents) == \
         registry tf_sha256_export";
      cs_executes = false };
    { cs_order = 9; cs_name = "fixture_compare";
      cs_detail =
        "schema_fixtures_tests: read_schema_fixture_tree \
         under read_file_bytes normalization == generated \
         tree (tf_sha256_fixture equality)";
      cs_executes = false } ]

(* Frame registry summary derived from the round-10 header
   parse (no decompression): block-kind census per archive. *)
type frame_summary = {
  fs_name : string;
  fs_compressed_bytes : int;
  fs_sha256 : string;
  fs_blocks : int;
  fs_raw_blocks : int;
  fs_rle_blocks : int;
  fs_compressed_blocks : int;
  fs_reserved_blocks : int;
  fs_last_block_offset : int;
  fs_single_frame : bool; (* end offset == compressed bytes *)
}

let frame_summaries : frame_summary list =
  List.map
    (fun (f : PP.zstd_frame) ->
      let count kind =
        List.length
          (List.filter (fun (b : PP.zstd_block) -> b.zb_kind = kind)
             f.zf_blocks)
      in
      { fs_name = f.zf_name;
        fs_compressed_bytes = f.zf_compressed_bytes;
        fs_sha256 = f.zf_sha256;
        fs_blocks = List.length f.zf_blocks;
        fs_raw_blocks = count PP.Block_raw;
        fs_rle_blocks = count PP.Block_rle;
        fs_compressed_blocks = count PP.Block_compressed;
        fs_reserved_blocks = count PP.Block_reserved;
        fs_last_block_offset =
          (match List.rev f.zf_blocks with
           | b :: _ -> b.zb_offset
           | [] -> -1);
        fs_single_frame = f.zf_end_offset = f.zf_compressed_bytes })
    PP.frames

(* Digest-first compare classification. Input is a digest
   map (path -> sha256 hex of archive contents, as a future
   decompression would produce); the registry side is the
   round-10 tree_files. This is the plan's compare step in
   executable form over digests only -- running it on real
   archive digests is the deferred verification. *)
type digest_diff =
  | Digest_identical of string (* tree/path *)
  | Digest_only_in_archive of string
  | Digest_only_in_tree of string
  | Digest_differs of string (* tree/path, sha mismatch *)

let digest_diff_path = function
  | Digest_identical p | Digest_only_in_archive p
  | Digest_only_in_tree p | Digest_differs p -> p

(* Triage order for a failing compare: structural key-set
   drift first (only-in-archive, then only-in-tree), then
   content drift, identical last; path order within a class
   (BTreeMap union order). *)
let digest_diff_rank = function
  | Digest_only_in_archive _ -> 0
  | Digest_only_in_tree _ -> 1
  | Digest_differs _ -> 2
  | Digest_identical _ -> 3

let sort_digest_diffs diffs =
  List.sort
    (fun a b ->
      match compare (digest_diff_rank a) (digest_diff_rank b) with
      | 0 -> String.compare (digest_diff_path a) (digest_diff_path b)
      | c -> c)
    diffs

let compare_digests ~tree archive_digests =
  let registry = PP.tree_files_of tree in
  let paths =
    List.sort_uniq String.compare
      (List.map fst archive_digests
       @ List.map (fun (t : PP.tree_file) -> t.tf_path) registry)
  in
  List.map
    (fun path ->
      let key = tree ^ "/" ^ path in
      match
        ( List.assoc_opt path archive_digests,
          List.find_opt
            (fun (t : PP.tree_file) -> t.tf_path = path)
            registry )
      with
      | Some _, None -> Digest_only_in_archive key
      | None, Some _ -> Digest_only_in_tree key
      | Some sha, Some t ->
          if sha = t.tf_sha256_export then Digest_identical key
          else Digest_differs key
      | None, None -> Digest_identical key)
    paths

type digest_compare_summary = {
  dcs_identical : int;
  dcs_only_in_archive : string list;
  dcs_only_in_tree : string list;
  dcs_differs : string list;
  dcs_passes : bool;
    (* upstream assert_eq! shape: no drift of any class *)
}

let summarize_digest_diffs diffs =
  let pick rank =
    List.filter_map
      (fun d ->
        if digest_diff_rank d = rank then Some (digest_diff_path d)
        else None)
      diffs
  in
  let only_archive = pick 0 and only_tree = pick 1 in
  let differs = pick 2 in
  { dcs_identical = List.length (pick 3);
    dcs_only_in_archive = only_archive;
    dcs_only_in_tree = only_tree;
    dcs_differs = differs;
    dcs_passes =
      only_archive = [] && only_tree = [] && differs = [] }

(* Registry self-consistency expectations the compare plan
   relies on (key sets per tree/dir, totals): re-exported
   from round 10 so the plan is self-contained. *)
let registry_totals = PP.tree_totals
let registry_dir_counts = PP.tree_dir_counts

let registry_export_digests ~tree =
  List.map
    (fun (t : PP.tree_file) -> (t.tf_path, t.tf_sha256_export))
    (PP.tree_files_of tree)

(* ============================================================
   2. internal_json_schema shape registry

   export::generate_internal_json_schema writes exactly one
   schema: write_json_schema::<RolloutLine>(out_dir,
   "RolloutLine") -> RolloutLine.json (no namespace, so no
   v2/ subdir; include_in_json_codegen true; not in
   IGNORED_DEFINITIONS). write_pretty_json sorts all object
   keys recursively (sort_all_objects) and pretty-prints
   (2-space). Stable archive: internal map = that one entry
   collected from a tempdir; experimental archive: empty
   BTreeMap (schema_fixtures write_experimental_...).
   RolloutLine (codex-history): { timestamp: String,
   ordinal: Option<u64> (serde default, skip_serializing_if
   none), #[serde(flatten)] item: RolloutItem } and
   deliberately no Deserialize (canonical parser in
   codex-rollout). Schemars shape: title RolloutLine,
   required [timestamp] plus the flattened RolloutItem
   oneOf; definitions carry the item payload types. *)

type internal_schema_entry = {
  ise_archive : string; (* "stable" | "experimental" *)
  ise_path : string; (* map key; "" when the map is empty *)
  ise_title : string;
  ise_required : string list;
  ise_properties : (string * string) list;
    (* property -> schemars shape summary *)
  ise_flattened : string; (* flattened enum name, "" if none *)
  ise_definitions : string list;
    (* definition names the schema is expected to carry *)
}

let rollout_item_variants =
  [ "SessionMeta"; "DynamicToolsUpdated"; "ResponseItem";
    "InterAgentCommunication"; "InterAgentCommunicationMetadata";
    "Compacted"; "TurnContext"; "TokenUsageRecord"; "WorldState";
    "SecurityRiskScore"; "RetainedContext"; "EventMsg";
    "RealtimeItem" ]

let internal_json_schema_registry : internal_schema_entry list =
  [ { ise_archive = "stable";
      ise_path = "RolloutLine.json";
      ise_title = "RolloutLine";
      ise_required = [ "timestamp" ];
      ise_properties =
        [ ("timestamp", "{type:string}");
          ("ordinal",
           "{format:uint64,minimum:0,type:[integer,null]} \
            (serde default + skip_serializing_if none)") ];
      ise_flattened = "RolloutItem";
      ise_definitions = rollout_item_variants };
    { ise_archive = "experimental";
      ise_path = ""; ise_title = ""; ise_required = [];
      ise_properties = []; ise_flattened = "";
      ise_definitions = [] } ]

let internal_expected_entries ~experimental =
  if experimental then []
  else
    List.filter_map
      (fun e ->
        if e.ise_archive = "stable" && e.ise_path <> "" then
          Some e.ise_path
        else None)
      internal_json_schema_registry

(* Shape check for a decoded internal map (plan semantics;
   contents themselves are not registered -- no on-disk
   tree exists to digest, and the archive is not opened). *)
type internal_shape_verdict =
  | Internal_shape_ok
  | Internal_unexpected_keys of string list
  | Internal_missing_keys of string list

let check_internal_shape ~experimental keys =
  let expected = internal_expected_entries ~experimental in
  let unexpected =
    List.filter (fun k -> not (List.mem k expected)) keys
  in
  let missing =
    List.filter (fun k -> not (List.mem k keys)) expected
  in
  if unexpected <> [] then Internal_unexpected_keys unexpected
  else if missing <> [] then Internal_missing_keys missing
  else Internal_shape_ok

(* ============================================================
   3. Field bounds per-field wiring

   v2_all.py carries numeric/length constraints only as
   Annotated[T, Field(ge=...)] (datamodel-codegen from JSON
   Schema minimum; census: 83 fields, ge=0 x80, ge=1 x2,
   one RootModel str with min_length=max_length=4; no
   le/gt/lt/multiple_of/pattern anywhere). Round 10
   catalogued the wording (greater_than_equal etc.) but the
   codec plan field rows carry no constraint, so bounds
   were not wired. Registry below is the per-field table
   (owner class, python field, wire alias, bounds in
   declaration order); check_field_bounds applies it in
   both decode and encode typed paths (section 4), keyed
   by (owner, wire) with (owner, python field) fallback,
   matching populate_by_name. None/absent skips the check
   (Optional[int] = None fields); a non-number where a
   numeric bound applies is left to the type validator. *)

type field_bound = {
  fb_owner : string;
  fb_python_field : string;
  fb_wire : string;
  fb_bounds : (string * string) list;
    (* (ge|le|gt|lt|multiple_of|min_length|max_length, value) *)
}

let field_bounds_registry : field_bound list = [
  { fb_owner = "AppsListParams"; fb_python_field = "limit"; fb_wire = "limit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "BrowserTab"; fb_python_field = "id"; fb_wire = "id"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ByteRange"; fb_python_field = "end"; fb_wire = "end"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ByteRange"; fb_python_field = "start"; fb_wire = "start"; fb_bounds = [("ge", "0")] };
  { fb_owner = "HttpConnectionFailed"; fb_python_field = "http_status_code"; fb_wire = "httpStatusCode"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ResponseStreamConnectionFailed"; fb_python_field = "http_status_code"; fb_wire = "httpStatusCode"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ResponseStreamDisconnected"; fb_python_field = "http_status_code"; fb_wire = "httpStatusCode"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ResponseTooManyFailedAttempts"; fb_python_field = "http_status_code"; fb_wire = "httpStatusCode"; fb_bounds = [("ge", "0")] };
  { fb_owner = "CommandExecTerminalSize"; fb_python_field = "cols"; fb_wire = "cols"; fb_bounds = [("ge", "0")] };
  { fb_owner = "CommandExecTerminalSize"; fb_python_field = "rows"; fb_wire = "rows"; fb_bounds = [("ge", "0")] };
  { fb_owner = "CommandConfiguredHookHandler"; fb_python_field = "additional_context_limit"; fb_wire = "additionalContextLimit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "CommandConfiguredHookHandler"; fb_python_field = "timeout_sec"; fb_wire = "timeoutSec"; fb_bounds = [("ge", "0")] };
  { fb_owner = "McpToolConfiguredHookHandler"; fb_python_field = "additional_context_limit"; fb_wire = "additionalContextLimit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "McpToolConfiguredHookHandler"; fb_python_field = "timeout_sec"; fb_wire = "timeoutSec"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ExperimentalFeatureListParams"; fb_python_field = "limit"; fb_wire = "limit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ExperimentalFeatureState1"; fb_python_field = "root"; fb_wire = "root"; fb_bounds = [("max_length", "4"); ("min_length", "4")] };
  { fb_owner = "ExternalAgentConfigDetectParams"; fb_python_field = "max_session_age_days"; fb_wire = "maxSessionAgeDays"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ExternalAgentConfigDetectParams"; fb_python_field = "max_sessions"; fb_wire = "maxSessions"; fb_bounds = [("ge", "0")] };
  { fb_owner = "FsGetMetadataResponse"; fb_python_field = "size_bytes"; fb_wire = "sizeBytes"; fb_bounds = [("ge", "0")] };
  { fb_owner = "Indice"; fb_python_field = "root"; fb_wire = "root"; fb_bounds = [("ge", "0")] };
  { fb_owner = "FuzzyFileSearchResult"; fb_python_field = "score"; fb_wire = "score"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ExecLocalShellAction"; fb_python_field = "timeout_ms"; fb_wire = "timeout_ms"; fb_bounds = [("ge", "0")] };
  { fb_owner = "McpServerStatusUpdatedNotification"; fb_python_field = "duration_ms"; fb_wire = "durationMs"; fb_bounds = [("ge", "0")] };
  { fb_owner = "MemoryCitationEntry"; fb_python_field = "line_end"; fb_wire = "lineEnd"; fb_bounds = [("ge", "0")] };
  { fb_owner = "MemoryCitationEntry"; fb_python_field = "line_start"; fb_wire = "lineStart"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ModelListParams"; fb_python_field = "limit"; fb_wire = "limit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "NetworkRequirements"; fb_python_field = "http_port"; fb_wire = "httpPort"; fb_bounds = [("ge", "0")] };
  { fb_owner = "NetworkRequirements"; fb_python_field = "socks_port"; fb_wire = "socksPort"; fb_bounds = [("ge", "0")] };
  { fb_owner = "OtelToolResultLogConfig"; fb_python_field = "max_bytes"; fb_wire = "max_bytes"; fb_bounds = [("ge", "0")] };
  { fb_owner = "PermissionProfileListParams"; fb_python_field = "limit"; fb_wire = "limit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ProcessTerminalSize"; fb_python_field = "cols"; fb_wire = "cols"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ProcessTerminalSize"; fb_python_field = "rows"; fb_wire = "rows"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ServerDiagnosticsGauge"; fb_python_field = "value"; fb_wire = "value"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ServerDiagnosticsProcess"; fb_python_field = "id"; fb_wire = "id"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ServerDiagnosticsProcess"; fb_python_field = "physical_footprint_bytes"; fb_wire = "physicalFootprintBytes"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ServerDiagnosticsProcess"; fb_python_field = "resident_memory_bytes"; fb_wire = "residentMemoryBytes"; fb_bounds = [("ge", "0")] };
  { fb_owner = "TextPosition"; fb_python_field = "column"; fb_wire = "column"; fb_bounds = [("ge", "0")] };
  { fb_owner = "TextPosition"; fb_python_field = "line"; fb_wire = "line"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadAttachmentListParams"; fb_python_field = "limit"; fb_wire = "limit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadAttachmentOwnerListParams"; fb_python_field = "limit"; fb_wire = "limit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadImageRef"; fb_python_field = "height"; fb_wire = "height"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadImageRef"; fb_python_field = "index"; fb_wire = "index"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadImageRef"; fb_python_field = "width"; fb_wire = "width"; fb_bounds = [("ge", "0")] };
  { fb_owner = "SleepThreadItem"; fb_python_field = "duration_ms"; fb_wire = "durationMs"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadItemsListParams"; fb_python_field = "limit"; fb_wire = "limit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadLoadedListParams"; fb_python_field = "limit"; fb_wire = "limit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadRealtimeAudioChunk"; fb_python_field = "num_channels"; fb_wire = "numChannels"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadRealtimeAudioChunk"; fb_python_field = "sample_rate"; fb_wire = "sampleRate"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadRealtimeAudioChunk"; fb_python_field = "samples_per_channel"; fb_wire = "samplesPerChannel"; fb_bounds = [("ge", "0")] };
  { fb_owner = "InlineVisualizationThreadRealtimeBemItemPresentation"; fb_python_field = "index"; fb_wire = "index"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadSectionListParams"; fb_python_field = "limit"; fb_wire = "limit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "TurnStartedThreadTimelineEntry"; fb_python_field = "position"; fb_wire = "position"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ParticipantThreadTurnAgentActivity"; fb_python_field = "receiver_index"; fb_wire = "receiverIndex"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadTurnMetadataFileEdit"; fb_python_field = "added"; fb_wire = "added"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadTurnMetadataFileEdit"; fb_python_field = "removed"; fb_wire = "removed"; fb_bounds = [("ge", "0")] };
  { fb_owner = "SteerInlineImageThreadTurnMetadataRecord"; fb_python_field = "content_index"; fb_wire = "contentIndex"; fb_bounds = [("ge", "0")] };
  { fb_owner = "WindowsWorldWritableWarningNotification"; fb_python_field = "extra_count"; fb_wire = "extraCount"; fb_bounds = [("ge", "0")] };
  { fb_owner = "CommandExecParams"; fb_python_field = "output_bytes_cap"; fb_wire = "outputBytesCap"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ExternalAgentDetectedConnectorCandidate"; fb_python_field = "session_count"; fb_wire = "sessionCount"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ExternalAgentImportedConnectorCandidate"; fb_python_field = "session_count"; fb_wire = "sessionCount"; fb_bounds = [("ge", "0")] };
  { fb_owner = "NetworkAccessGuardianApprovalReviewAction"; fb_python_field = "port"; fb_wire = "port"; fb_bounds = [("ge", "0")] };
  { fb_owner = "HookMetadata1"; fb_python_field = "additional_context_limit"; fb_wire = "additionalContextLimit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "HookMetadata1"; fb_python_field = "timeout_sec"; fb_wire = "timeoutSec"; fb_bounds = [("ge", "0")] };
  { fb_owner = "HookMetadata2"; fb_python_field = "additional_context_limit"; fb_wire = "additionalContextLimit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "HookMetadata2"; fb_python_field = "timeout_sec"; fb_wire = "timeoutSec"; fb_bounds = [("ge", "0")] };
  { fb_owner = "PromptHookMetadata"; fb_python_field = "additional_context_limit"; fb_wire = "additionalContextLimit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "PromptHookMetadata"; fb_python_field = "timeout_sec"; fb_wire = "timeoutSec"; fb_bounds = [("ge", "0")] };
  { fb_owner = "AgentHookMetadata"; fb_python_field = "additional_context_limit"; fb_wire = "additionalContextLimit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "AgentHookMetadata"; fb_python_field = "timeout_sec"; fb_wire = "timeoutSec"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ListMcpServerStatusParams"; fb_python_field = "limit"; fb_wire = "limit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "OtelRequirements"; fb_python_field = "headers_helper_refresh_interval_ms"; fb_wire = "headers_helper_refresh_interval_ms"; fb_bounds = [("ge", "1")] };
  { fb_owner = "HourlyScheduledTaskSchedule"; fb_python_field = "interval_hours"; fb_wire = "intervalHours"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadListParams"; fb_python_field = "limit"; fb_wire = "limit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadResumeInitialTurnsPageParams"; fb_python_field = "limit"; fb_wire = "limit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "RealtimeThreadTimelineEntry"; fb_python_field = "position"; fb_wire = "position"; fb_bounds = [("ge", "0")] };
  { fb_owner = "SteerThreadTurnMetadataRecord"; fb_python_field = "content_index"; fb_wire = "contentIndex"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadTurnProviderCredit"; fb_python_field = "delay_minutes"; fb_wire = "delayMinutes"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadTurnsListParams"; fb_python_field = "limit"; fb_wire = "limit"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ThreadRealtimeEntry"; fb_python_field = "position"; fb_wire = "position"; fb_bounds = [("ge", "0")] };
  { fb_owner = "ItemThreadTimelineEntry"; fb_python_field = "position"; fb_wire = "position"; fb_bounds = [("ge", "0")] };
  { fb_owner = "TurnCompletedThreadTimelineEntry"; fb_python_field = "position"; fb_wire = "position"; fb_bounds = [("ge", "0")] };
  { fb_owner = "AdditionalFileSystemPermissions"; fb_python_field = "glob_scan_max_depth"; fb_wire = "globScanMaxDepth"; fb_bounds = [("ge", "1")] };
  { fb_owner = "ItemCompletedNotification"; fb_python_field = "content_token_count"; fb_wire = "contentTokenCount"; fb_bounds = [("ge", "0")] };
]

let field_bound_count = List.length field_bounds_registry

let find_field_bounds ~owner ~wire ~python_field =
  List.find_opt
    (fun b ->
      b.fb_owner = owner
      && (b.fb_wire = wire
          || (match python_field with
              | Some py -> b.fb_python_field = py
              | None -> b.fb_python_field = wire)))
    field_bounds_registry

(* One bound against one JSON value; None = satisfied or
   not applicable (null / wrong JSON kind: type validation
   reports those). Error types are pydantic-core's. *)
let check_one_bound ~loc (kind, bound_text) value =
  let bound = float_of_string_opt bound_text in
  let num_error typ ctx =
    Some (RC.make_error ~loc ~typ ~input:value ~ctx ())
  in
  match (kind, value, bound) with
  | _, J.Null, _ -> None
  | ("ge" | "le" | "gt" | "lt" | "multiple_of"), J.Number text,
    Some b -> (
      match float_of_string_opt text with
      | None -> None
      | Some x -> (
          match kind with
          | "ge" ->
              if x >= b then None
              else num_error "greater_than_equal" [ ("ge", bound_text) ]
          | "le" ->
              if x <= b then None
              else num_error "less_than_equal" [ ("le", bound_text) ]
          | "gt" ->
              if x > b then None
              else num_error "greater_than" [ ("gt", bound_text) ]
          | "lt" ->
              if x < b then None
              else num_error "less_than" [ ("lt", bound_text) ]
          | _ ->
              (* multiple_of: exact for integral bounds/values *)
              if b <> 0.0 && Float.rem x b = 0.0 then None
              else
                num_error "multiple_of"
                  [ ("multiple_of", bound_text) ]))
  | ("min_length" | "max_length"), J.String s, Some b ->
      let len = Array.length (Sem.utf8_decode s) in
      if kind = "min_length" && float_of_int len < b then
        num_error "string_too_short"
          [ ("min_length", bound_text) ]
      else if kind = "max_length" && float_of_int len > b then
        num_error "string_too_long"
          [ ("max_length", bound_text) ]
      else None
  | ("min_length" | "max_length"), J.Array xs, Some b ->
      let len = List.length xs in
      if kind = "min_length" && float_of_int len < b then
        num_error "too_short"
          [ ("min_length", bound_text);
            ("actual_length", string_of_int len) ]
      else if kind = "max_length" && float_of_int len > b then
        num_error "too_long"
          [ ("max_length", bound_text);
            ("actual_length", string_of_int len) ]
      else None
  | _ -> None

let check_field_bounds ~owner ~wire ~python_field ~loc value =
  match find_field_bounds ~owner ~wire ~python_field with
  | None -> []
  | Some row ->
      List.filter_map
        (fun bound -> check_one_bound ~loc bound value)
        row.fb_bounds

(* ============================================================
   4. Record codec encode nested validation + union
   smart-mode branch choice

   Pydantic v2 semantics transcribed:
   - Smart union (default, union_mode='smart'): an exact
     type match wins over a coercion match regardless of
     branch order (e.g. int | str given "1" picks str;
     str | int given 1 picks int; bool is exact for bool,
     only a subclass match for int); among exact matches
     left-to-right order decides; if no branch is exact,
     the first coercion match wins; if none match, errors
     from every branch are reported under the union loc.
     Round 10 was first-match (left-to-right) only.
   - Encode (model_dump): by default serialization does
     NOT re-validate (values are already model instances);
     upstream client.py calls model_dump(by_alias=True,
     exclude_none=True). Re-validation happens with
     validate_assignment / explicit model_validate on the
     dumped shape, and strict serialization rejects values
     whose runtime type is not the declared one (a string
     where int is declared fails instead of coercing).
     encode_typed below therefore takes ~revalidate and
     ~strict: nested typed values are walked recursively
     (record fields, union branches via smart choice,
     list/dict elements through RC.validate_type) and
     Field bounds are re-checked per field. *)

type branch_match =
  | Branch_exact (* runtime JSON kind is the declared kind *)
  | Branch_coerced (* validates only via lax coercion *)
  | Branch_no_match

(* Exactness of one union branch for one value, without
   running full validation: scalar kind identity, literal
   membership, container kind, named model = object. *)
let branch_exactness branch value =
  let t = String.trim branch in
  match (t, value) with
  | ("None" | "null"), J.Null -> Branch_exact
  | ("str" | "string"), J.String _ -> Branch_exact
  | ("bool" | "boolean"), J.Bool _ -> Branch_exact
  | ("int" | "bigint"), J.Number text ->
      if Sem.number_is_integer text then Branch_exact
      else Branch_no_match
  | ("float" | "number"), J.Number _ -> Branch_exact
  | ("dict" | "object"), J.Object _ -> Branch_exact
  | "list", J.Array _ -> Branch_exact
  | ("Any" | "unknown" | "any"), _ -> Branch_coerced
    (* Any matches everything but is never the exact pick
       over a concrete branch *)
  | _ ->
      if String.length t > 8 && String.sub t 0 8 = "Literal[" then
        Branch_coerced (* literal hit is decided by validation *)
      else if
        String.length t > 5 && String.sub t 0 5 = "list["
        || String.length t > 4 && String.sub t 0 4 = "dict"
      then
        (match value with
         | J.Array _ | J.Object _ -> Branch_coerced
         | _ -> Branch_no_match)
      else
        (* named model / enum / alias: object for models,
           string for enums; validation decides, exactness
           is only a tie-break hint *)
        (match value with
         | J.Object _ | J.String _ -> Branch_coerced
         | _ -> Branch_no_match)

type smart_union_choice = {
  suc_branch_index : int; (* -1 when no branch matched *)
  suc_branch : string;
  suc_exact : bool;
  suc_errors : RC.py_error list;
    (* every branch's errors when nothing matched *)
}

(* Smart-mode choice over pre-split branches. Validation of
   each candidate branch reuses RC.validate_type (typed,
   recursive); exactness only reorders preference. *)
let smart_union_choose ~depth ~loc branches value =
  let evaluated =
    List.mapi
      (fun i branch ->
        ( i, branch, branch_exactness branch value,
          RC.validate_type ~depth:(depth + 1) ~loc branch value ))
      branches
  in
  let ok_of exactness =
    List.find_opt
      (fun (_, _, ex, result) ->
        ex = exactness
        && (match result with Ok _ -> true | Error _ -> false))
      evaluated
  in
  match (ok_of Branch_exact, ok_of Branch_coerced) with
  | Some (i, branch, _, _), _ ->
      { suc_branch_index = i; suc_branch = branch;
        suc_exact = true; suc_errors = [] }
  | None, Some (i, branch, _, _) ->
      { suc_branch_index = i; suc_branch = branch;
        suc_exact = false; suc_errors = [] }
  | None, None ->
      (* a branch scored no-match by exactness may still
         validate by coercion (e.g. int from "1"): fall back
         to first validating branch in declaration order *)
      (match
         List.find_opt
           (fun (_, _, _, result) ->
             match result with Ok _ -> true | Error _ -> false)
           evaluated
       with
       | Some (i, branch, _, _) ->
           { suc_branch_index = i; suc_branch = branch;
             suc_exact = false; suc_errors = [] }
       | None ->
           { suc_branch_index = -1; suc_branch = "";
             suc_exact = false;
             suc_errors =
               List.concat_map
                 (fun (_, _, _, result) ->
                   match result with
                   | Error es -> es
                   | Ok _ -> [])
                 evaluated })

(* Validate a type expression with smart-union branch
   choice at the top level; non-union expressions delegate
   to RC.validate_type unchanged. *)
let validate_type_smart ~depth ~loc type_expr value =
  let branches = RC.split_top "|" (String.trim type_expr) in
  if List.length branches <= 1 then
    RC.validate_type ~depth ~loc type_expr value
  else
    let choice = smart_union_choose ~depth ~loc branches value in
    if choice.suc_branch_index >= 0 then
      RC.validate_type ~depth:(depth + 1) ~loc choice.suc_branch
        value
    else Error choice.suc_errors

(* Strict-encode scalar guard: serialization with strict
   checks rejects a runtime kind that validation would
   only accept by coercion. *)
let strict_encode_error ~loc type_expr value =
  let t = String.trim type_expr in
  let scalar_kind =
    match t with
    | "int" | "bigint" | "float" | "number" | "str" | "string"
    | "bool" | "boolean" -> Some t
    | _ -> None
  in
  match scalar_kind with
  | None -> None
  | Some _ ->
      if branch_exactness t value = Branch_exact then None
      else
        Some
          (RC.make_error ~loc
             ~typ:
               (match t with
                | "int" | "bigint" -> "int_type"
                | "float" | "number" -> "float_type"
                | "str" | "string" -> "string_type"
                | _ -> "bool_type")
             ~input:value ())

type encode_options = {
  eo_by_alias : bool; (* upstream client.py: true *)
  eo_exclude_none : bool; (* upstream client.py: true *)
  eo_revalidate : bool;
    (* false = plain model_dump (no re-validation);
       true = validate_assignment / re-validate shape *)
  eo_strict : bool; (* strict serialization kind checks *)
}

let upstream_encode_options =
  { eo_by_alias = true; eo_exclude_none = true;
    eo_revalidate = false; eo_strict = false }

let plan_of_name name =
  match Sem.ts_codec_plan name with
  | Some _ as plan -> plan
  | None -> Sem.python_codec_plan name

(* Per-field typed validation shared by decode and encode:
   smart-union type validation + Field bounds wiring.
   [fields] is the canonical (wire-keyed) object. *)
let validate_plan_fields ~depth ~loc (plan : Sem.codec_plan)
    fields =
  List.concat_map
    (fun (f : Sem.codec_field) ->
      match List.assoc_opt f.cf_wire fields with
      | None -> []
      | Some v ->
          let field_loc = loc @ [ f.cf_wire ] in
          let type_errors =
            match
              validate_type_smart ~depth:(depth + 1)
                ~loc:field_loc f.cf_type v
            with
            | Ok _ -> []
            | Error es -> es
          in
          let bound_errors =
            if type_errors = [] then
              check_field_bounds ~owner:plan.cp_name
                ~wire:f.cf_wire ~python_field:f.cf_python
                ~loc:field_loc v
            else []
          in
          type_errors @ bound_errors)
    plan.cp_fields

(* Decode with bounds + smart union (round-10 decode plus
   sections 3/4 wiring). *)
let decode_typed name value =
  match plan_of_name name with
  | None -> RC.validate_type ~depth:0 ~loc:[] name value
  | Some plan -> (
      match Sem.decode_record plan value with
      | Error errs ->
          Error (List.map (RC.codec_error_to_py ~input:value) errs)
      | Ok (J.Object fields as canonical) ->
          let errors =
            validate_plan_fields ~depth:0 ~loc:[] plan fields
          in
          if errors = [] then Ok canonical else Error errors
      | Ok other -> Ok other)

(* Encode with nested validation semantics: presence/extra
   handling via Sem.encode_record (by_alias wire keys,
   exclude_none), then -- only when eo_revalidate -- every
   nested typed field is re-validated recursively (smart
   union choice, bounds), with eo_strict additionally
   rejecting coercion-only scalar kinds. Plain model_dump
   (upstream default) skips the walk, as pydantic does. *)
let encode_typed ~options name value =
  match plan_of_name name with
  | None -> Ok value
  | Some plan -> (
      match
        Sem.encode_record ~exclude_none:options.eo_exclude_none
          plan value
      with
      | Error errs ->
          Error (List.map (RC.codec_error_to_py ~input:value) errs)
      | Ok (J.Object fields as encoded) ->
          if not options.eo_revalidate then Ok encoded
          else
            let errors =
              validate_plan_fields ~depth:0 ~loc:[] plan fields
            in
            let strict_errors =
              if not options.eo_strict then []
              else
                List.filter_map
                  (fun (f : Sem.codec_field) ->
                    match List.assoc_opt f.cf_wire fields with
                    | None -> None
                    | Some v ->
                        strict_encode_error ~loc:[ f.cf_wire ]
                          f.cf_type v)
                  plan.cp_fields
            in
            let errors = errors @ strict_errors in
            if errors = [] then Ok encoded else Error errors
      | Ok other -> Ok other)

(* ============================================================
   5. Pydantic wording for types absent from v2_all +
   input_value truncation

   v2_all uses only str/int/float/bool/list/dict/Literal/
   union/model/enum shapes; the round-10 catalog already
   carries the wording for the rest of pydantic-core's
   error family. Below, those catalog-only types gain
   validators with the same wording (url/uuid/date/
   datetime/time/decimal/complex/timezone/frozen/callable/
   bytes/generator/arguments), so the semantics are
   executable if a future schema introduces them.
   Lax-mode acceptance transcribed per type; strict mode
   accepts only the exact JSON kind (string for the
   string-parsed family). *)

type absent_type_spec = {
  ats_name : string; (* pydantic type name *)
  ats_error_types : string list; (* catalog keys it can raise *)
  ats_lax_accepts : string;
  ats_in_v2_all : bool; (* all false this round *)
}

let absent_type_specs : absent_type_spec list =
  [ { ats_name = "AnyUrl"; ats_in_v2_all = false;
      ats_error_types = [ "url_type"; "url_parsing"; "url_too_long";
                          "url_scheme" ];
      ats_lax_accepts = "string with scheme://host (or scheme:path)" };
    { ats_name = "UUID"; ats_in_v2_all = false;
      ats_error_types = [ "uuid_type"; "uuid_parsing" ];
      ats_lax_accepts =
        "hyphenated 8-4-4-4-12 hex, braces/urn:uuid: prefix, \
         or 32 bare hex digits" };
    { ats_name = "date"; ats_in_v2_all = false;
      ats_error_types = [ "date_type"; "date_parsing";
                          "date_from_datetime_parsing" ];
      ats_lax_accepts = "YYYY-MM-DD string" };
    { ats_name = "datetime"; ats_in_v2_all = false;
      ats_error_types = [ "datetime_type"; "datetime_parsing";
                          "datetime_from_date_parsing";
                          "timezone_aware"; "timezone_naive" ];
      ats_lax_accepts =
        "ISO 8601 date-time, optional offset/Z, space or T \
         separator" };
    { ats_name = "time"; ats_in_v2_all = false;
      ats_error_types = [ "time_type"; "time_parsing" ];
      ats_lax_accepts = "HH:MM[:SS[.ffffff]] string" };
    { ats_name = "Decimal"; ats_in_v2_all = false;
      ats_error_types = [ "decimal_type"; "decimal_parsing";
                          "decimal_max_digits";
                          "decimal_max_places";
                          "decimal_whole_digits" ];
      ats_lax_accepts = "decimal string, int, or float" };
    { ats_name = "complex"; ats_in_v2_all = false;
      ats_error_types = [ "complex_type"; "complex_str_parsing" ];
      ats_lax_accepts = "a+bj string, int, or float (real part)" };
    { ats_name = "bytes"; ats_in_v2_all = false;
      ats_error_types = [ "bytes_type"; "bytes_too_short";
                          "bytes_too_long" ];
      ats_lax_accepts = "string (utf-8 encoded) in JSON mode" };
    { ats_name = "Callable"; ats_in_v2_all = false;
      ats_error_types = [ "callable_type" ];
      ats_lax_accepts = "never from JSON input" };
    { ats_name = "frozen"; ats_in_v2_all = false;
      ats_error_types = [ "frozen_field"; "frozen_instance" ];
      ats_lax_accepts =
        "assignment-time only: frozen field/instance rejects \
         mutation after construction" } ]

let is_digit_char c = c >= '0' && c <= '9'
let is_hex_char c =
  is_digit_char c || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')

let all_chars pred s =
  let ok = ref true in
  String.iter (fun c -> if not (pred c) then ok := false) s;
  !ok

let valid_uuid_text s =
  let s =
    let lower = String.lowercase_ascii s in
    if String.length lower >= 9 && String.sub lower 0 9 = "urn:uuid:"
    then String.sub s 9 (String.length s - 9)
    else if
      String.length s >= 2 && s.[0] = '{'
      && s.[String.length s - 1] = '}'
    then String.sub s 1 (String.length s - 2)
    else s
  in
  let bare = String.concat "" (String.split_on_char '-' s) in
  String.length bare = 32 && all_chars is_hex_char bare
  && (String.length s = 32
      || (String.length s = 36 && s.[8] = '-' && s.[13] = '-'
          && s.[18] = '-' && s.[23] = '-'))

let valid_date_text s =
  (* YYYY-MM-DD with real month/day ranges (leap years) *)
  let parts = String.split_on_char '-' s in
  match parts with
  | [ y; m; d ] ->
      String.length y = 4 && all_chars is_digit_char y
      && String.length m = 2 && all_chars is_digit_char m
      && String.length d = 2 && all_chars is_digit_char d
      &&
      let yi = int_of_string y and mi = int_of_string m in
      let di = int_of_string d in
      mi >= 1 && mi <= 12 && di >= 1
      && di
         <= (match mi with
             | 2 ->
                 if yi mod 4 = 0 && (yi mod 100 <> 0 || yi mod 400 = 0)
                 then 29 else 28
             | 4 | 6 | 9 | 11 -> 30
             | _ -> 31)
  | _ -> false

let valid_time_text s =
  let core =
    match String.index_opt s '.' with
    | Some i ->
        let frac =
          String.sub s (i + 1) (String.length s - i - 1)
        in
        if frac <> "" && all_chars is_digit_char frac then
          String.sub s 0 i
        else ""
    | None -> s
  in
  match String.split_on_char ':' core with
  | [ h; m ] | [ h; m; _ ] as parts ->
      List.for_all
        (fun p -> String.length p = 2 && all_chars is_digit_char p)
        parts
      && int_of_string h <= 23 && int_of_string m <= 59
      && (match parts with
          | [ _; _; sec ] -> int_of_string sec <= 60
          | _ -> true)
  | _ -> false

let valid_url_text s =
  match String.index_opt s ':' with
  | None -> false
  | Some i ->
      let scheme = String.sub s 0 i in
      scheme <> ""
      && all_chars
           (fun c ->
             (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
             || is_digit_char c || c = '+' || c = '-' || c = '.')
           scheme
      && String.length s > i + 1
      && not (String.contains s ' ')

(* Validator for the absent family; error wording comes
   from the round-10 catalog via RC.make_error. *)
let validate_absent_type ~loc type_name value =
  let err typ ?ctx () =
    Error [ RC.make_error ~loc ~typ ~input:value ?ctx () ]
  in
  match (type_name, value) with
  | ("AnyUrl" | "HttpUrl" | "Url"), J.String s ->
      if String.length s > 2083 then
        err "url_too_long" ~ctx:[ ("max_length", "2083") ] ()
      else if valid_url_text s then Ok value
      else
        err "url_parsing"
          ~ctx:[ ("error", "relative URL without a base") ] ()
  | ("AnyUrl" | "HttpUrl" | "Url"), _ -> err "url_type" ()
  | "UUID", J.String s ->
      if valid_uuid_text s then Ok value
      else
        err "uuid_parsing"
          ~ctx:
            [ ( "error",
                "invalid length: expected length 32 for simple \
                 format, found " ^ string_of_int (String.length s) )
            ]
          ()
  | "UUID", _ -> err "uuid_type" ()
  | "date", J.String s ->
      if valid_date_text s then Ok value
      else
        Error
          [ { (RC.make_error ~loc ~typ:"date_type" ~input:value ())
              with
              RC.pe_type = "date_parsing";
              RC.pe_msg =
                "Input should be a valid date or datetime, \
                 invalid date separator, expected `-`" } ]
  | "date", _ -> err "date_type" ()
  | "datetime", J.String s -> (
      (* split date and time on T or space *)
      let sep =
        match String.index_opt s 'T' with
        | Some _ as i -> i
        | None -> String.index_opt s ' '
      in
      match sep with
      | Some i ->
          let date_part = String.sub s 0 i in
          let rest =
            String.sub s (i + 1) (String.length s - i - 1)
          in
          let time_part =
            (* strip trailing Z or +/-HH:MM offset *)
            let n = String.length rest in
            if n > 0 && rest.[n - 1] = 'Z' then
              String.sub rest 0 (n - 1)
            else
              let offset_at =
                match String.rindex_opt rest '+' with
                | Some _ as j -> j
                | None -> String.rindex_opt rest '-'
              in
              (match offset_at with
               | Some j when j > 0 -> String.sub rest 0 j
               | _ -> rest)
          in
          if valid_date_text date_part && valid_time_text time_part
          then Ok value
          else
            Error
              [ { (RC.make_error ~loc ~typ:"datetime_type"
                     ~input:value ())
                  with
                  RC.pe_type = "datetime_parsing";
                  RC.pe_msg =
                    "Input should be a valid datetime, invalid \
                     datetime separator, expected `T`, `t`, `_` \
                     or space" } ]
      | None ->
          if valid_date_text s then
            Error
              [ { (RC.make_error ~loc ~typ:"datetime_type"
                     ~input:value ())
                  with
                  RC.pe_type = "datetime_from_date_parsing";
                  RC.pe_msg =
                    "Input should be a valid datetime, dates \
                     are not allowed" } ]
          else err "datetime_type" ())
  | "datetime", J.Number _ -> Ok value (* unix timestamp, lax *)
  | "datetime", _ -> err "datetime_type" ()
  | "time", J.String s ->
      if valid_time_text s then Ok value
      else
        Error
          [ { (RC.make_error ~loc ~typ:"time_type" ~input:value ())
              with
              RC.pe_type = "time_parsing";
              RC.pe_msg =
                "Input should be a valid time, invalid time \
                 separator, expected `:`" } ]
  | "time", _ -> err "time_type" ()
  | "Decimal", J.Number _ -> Ok value
  | "Decimal", J.String s -> (
      match float_of_string_opt (String.trim s) with
      | Some _ -> Ok value
      | None -> err "decimal_parsing" ())
  | "Decimal", _ -> err "decimal_type" ()
  | "complex", J.Number _ -> Ok value
  | "complex", J.String s ->
      let s = String.trim s in
      if
        String.length s > 0
        && (s.[String.length s - 1] = 'j'
            || s.[String.length s - 1] = 'J')
      then Ok value
      else err "complex_str_parsing" ()
  | "complex", _ -> err "complex_type" ()
  | "bytes", J.String _ -> Ok value
  | "bytes", _ -> err "bytes_type" ()
  | "Callable", _ -> err "callable_type" ()
  | _ -> Ok value (* not in the absent family: opaque *)

(* input_value truncation: pydantic-core's ValidationError
   display truncates the input repr so one huge input does
   not flood the message. Modelled semantics: repr longer
   than the cap is cut and terminated with "..." (the
   errors() dict itself keeps the full input; only the
   str() display truncates). The exact core cap is not
   re-verified this round (no execution; see COVERAGE). *)
let input_value_repr_cap = 50

let truncate_input_repr repr =
  if String.length repr <= input_value_repr_cap then repr
  else
    String.sub repr 0 (input_value_repr_cap - 3) ^ "..."

let py_repr_truncated value = truncate_input_repr (RC.py_repr value)

(* str(ValidationError) with truncated input_value, else
   identical to RC.render_validation_error. *)
let render_validation_error_truncated ~title errors =
  let n = List.length errors in
  let header =
    string_of_int n ^ " validation error"
    ^ (if n = 1 then "" else "s") ^ " for " ^ title
  in
  let body =
    List.concat_map
      (fun (e : RC.py_error) ->
        [ String.concat "." e.RC.pe_loc;
          "  " ^ e.RC.pe_msg ^ " [type=" ^ e.RC.pe_type
          ^ ", input_value=" ^ py_repr_truncated e.RC.pe_input
          ^ ", input_type=" ^ RC.input_type_name e.RC.pe_input
          ^ "]";
          "    For further information visit \
           https://errors.pydantic.dev/"
          ^ RC.pydantic_version ^ "/v/" ^ e.RC.pe_type ])
      errors
  in
  String.concat "\n" (header :: body)

(* ============================================================
   6. ECMA v-flag class set notation

   The v flag (unicodeSets) replaces u-flag class grammar:
   - u and v together are a SyntaxError ("Invalid flags
     supplied to RegExp constructor"); v implies unicode
     semantics (code-point matching, strict escapes).
   - ClassSetExpression: union by juxtaposition,
     intersection with &&, subtraction with --; && and --
     do not mix at one level, and neither may appear at
     the start/end or doubled (&&&& / ---- are errors).
   - Nested classes [ ... ] are operands; [^...] negates.
   - \q{...} string literals (possibly multi-code-point,
     alternatives separated by |) make the class match
     strings, not just code points; property-of-strings
     escapes \p{RGI_Emoji} etc. likewise.
   - Reserved punctuators ( ) [ ] { } / - \ | must be
     escaped inside a v class; unescaped - is only the
     subtraction operator or a range hyphen between two
     single code points (a range endpoint may not be a
     class/string operand).
   - \p{...}/\P{...}, \d\w\s and negations are operands.
   Upstream schema pattern count is 0; this is validator
   completeness, transcribed from ECMA-262. Property
   ranges reuse Codex_pattern_ecma.property_of_spec. *)

type class_set =
  | CS_empty
  | CS_ranges of (int * int) list (* code-point ranges *)
  | CS_strings of string list (* \q{...} alternatives, utf8 *)
  | CS_union of class_set list
  | CS_intersect of class_set list
  | CS_subtract of class_set * class_set
  | CS_negate of class_set
  | CS_property of (int * int) list * bool (* ranges, negated *)
  | CS_kind of Sem.re_class_kind * bool

exception Class_set_error of string

let v_flag_error = "Invalid flags supplied to RegExp constructor"

(* Flags with v: extends round-10 flags parsing. *)
type flags_v = { fv_base : EC.flags; fv_unicode_sets : bool }

let flags_v_of_string s =
  if String.contains s 'v' && String.contains s 'u' then
    Error v_flag_error
  else
    let without_v =
      String.concat "" (String.split_on_char 'v' s)
    in
    (* EC.flags_of_string rejects unknown flags incl. v;
       parse the rest, then fold v in as unicode *)
    match EC.flags_of_string without_v with
    | Error _ as e -> e
    | Ok base ->
        let dup_v =
          let n = ref 0 in
          String.iter (fun c -> if c = 'v' then incr n) s;
          !n > 1
        in
        if dup_v then Error "Duplicate flag 'v'"
        else
          Ok
            { fv_base =
                { base with
                  EC.fl_unicode =
                    base.EC.fl_unicode || String.contains s 'v' };
              fv_unicode_sets = String.contains s 'v' }

let property_of_strings_names =
  [ "RGI_Emoji"; "RGI_Emoji_Modifier_Sequence";
    "RGI_Emoji_Flag_Sequence"; "RGI_Emoji_Tag_Sequence";
    "RGI_Emoji_ZWJ_Sequence"; "RGI_Emoji_Basic_Emoji";
    "RGI_Emoji_Keycap_Sequence" ]

(* Recursive-descent parser for one v-mode class, input is
   the class body without the outer brackets. *)
let parse_class_set body =
  let cps = Sem.utf8_decode body in
  let n = Array.length cps in
  let pos = ref 0 in
  let peek () = if !pos < n then Some cps.(!pos) else None in
  let peek_at k =
    if !pos + k < n then Some cps.(!pos + k) else None
  in
  let bump () = incr pos in
  let reserved = [ 0x28; 0x29; 0x5B; 0x5D; 0x7B; 0x7D; 0x2F;
                   0x2D; 0x5C; 0x7C ] in
  let rec parse_expression () =
    (* one level: operands joined by one operator kind *)
    let first = parse_operand () in
    let rec collect op acc =
      match (peek (), peek_at 1) with
      | Some 0x26, Some 0x26 ->
          (* && intersection *)
          if op = Some `Subtract then
            raise
              (Class_set_error
                 "Invalid character class: cannot mix && and --");
          bump (); bump ();
          (match (peek (), peek_at 1) with
           | Some 0x26, Some 0x26 ->
               raise (Class_set_error "Invalid character class: &&&&")
           | _ -> ());
          collect (Some `Intersect) (parse_operand () :: acc)
      | Some 0x2D, Some 0x2D ->
          if op = Some `Intersect then
            raise
              (Class_set_error
                 "Invalid character class: cannot mix && and --");
          bump (); bump ();
          (match (peek (), peek_at 1) with
           | Some 0x2D, Some 0x2D ->
               raise (Class_set_error "Invalid character class: ----")
           | _ -> ());
          collect (Some `Subtract) (parse_operand () :: acc)
      | _ -> (op, List.rev acc)
    in
    match collect None [ first ] with
    | None, [ single ] -> single
    | None, operands -> CS_union operands
    | Some `Intersect, operands -> CS_intersect operands
    | Some `Subtract, base :: rest ->
        List.fold_left
          (fun acc operand -> CS_subtract (acc, operand))
          base rest
    | Some `Subtract, [] -> CS_empty
  and parse_operand () =
    match peek () with
    | None -> CS_empty
    | Some 0x5D -> CS_empty (* end of (nested) class *)
    | Some 0x5B ->
        (* nested class, possibly negated *)
        bump ();
        let negated =
          if peek () = Some 0x5E then (bump (); true) else false
        in
        let inner = parse_union_operands () in
        (match peek () with
         | Some 0x5D -> bump ()
         | _ -> raise (Class_set_error "Unterminated character class"));
        if negated then CS_negate inner else inner
    | Some 0x5C -> parse_escape_operand ()
    | Some c when List.mem c reserved ->
        raise
          (Class_set_error
             "Invalid character class: reserved punctuator must \
              be escaped in v mode")
    | Some c ->
        bump ();
        (* range: c - d, single code points only; -- is the
           subtraction operator, handled by the caller *)
        (match (peek (), peek_at 1) with
         | Some 0x2D, Some d
           when d <> 0x2D && d <> 0x5D && d <> 0x26 ->
             bump ();
             let hi =
               if d = 0x5C then
                 match parse_escape_operand () with
                 | CS_ranges [ (lo, hi) ] when lo = hi -> lo
                 | _ ->
                     raise
                       (Class_set_error
                          "Invalid character class range: endpoint \
                           must be a single character")
               else (bump (); d)
             in
             if hi < c then
               raise
                 (Class_set_error
                    "Range out of order in character class");
             CS_ranges [ (c, hi) ]
         | _ -> CS_ranges [ (c, c) ])
  and parse_union_operands () =
    (* juxtaposed operands until ] or an operator at this
       level; operators bind the whole expression *)
    let first = parse_expression () in
    let rec more acc =
      match peek () with
      | None | Some 0x5D -> List.rev acc
      | Some _ -> more (parse_expression () :: acc)
    in
    (match more [ first ] with
     | [ single ] -> single
     | operands -> CS_union operands)
  and parse_escape_operand () =
    bump (); (* backslash *)
    match peek () with
    | None -> raise (Class_set_error "Trailing backslash in class")
    | Some c ->
        bump ();
        (match c with
         | 0x64 -> CS_kind (Sem.Re_digit, false) (* \d *)
         | 0x44 -> CS_kind (Sem.Re_digit, true)
         | 0x77 -> CS_kind (Sem.Re_word, false) (* \w *)
         | 0x57 -> CS_kind (Sem.Re_word, true)
         | 0x73 -> CS_kind (Sem.Re_space, false) (* \s *)
         | 0x53 -> CS_kind (Sem.Re_space, true)
         | 0x71 ->
             (* \q{...} string literal(s), | separated *)
             (match peek () with
              | Some 0x7B ->
                  bump ();
                  let alternatives = ref [] in
                  let current = Buffer.create 8 in
                  let rec read () =
                    match peek () with
                    | None ->
                        raise
                          (Class_set_error
                             "Unterminated \\q{...} in class")
                    | Some 0x7D ->
                        bump ();
                        alternatives :=
                          Buffer.contents current :: !alternatives
                    | Some 0x7C ->
                        bump ();
                        alternatives :=
                          Buffer.contents current :: !alternatives;
                        Buffer.clear current;
                        read ()
                    | Some cp ->
                        bump ();
                        J.utf8_encode current cp;
                        read ()
                  in
                  read ();
                  CS_strings (List.rev !alternatives)
              | _ ->
                  raise
                    (Class_set_error
                       "Invalid escape in v mode: \\q must be \
                        followed by {...}"))
         | 0x70 | 0x50 ->
             (* \p{...} / \P{...} *)
             let negated = c = 0x50 in
             (match peek () with
              | Some 0x7B ->
                  bump ();
                  let start = !pos in
                  while
                    match peek () with
                    | Some cp -> cp <> 0x7D
                    | None -> false
                  do
                    bump ()
                  done;
                  if peek () <> Some 0x7D then
                    raise
                      (Class_set_error
                         "Unterminated unicode property escape");
                  let spec =
                    String.init (!pos - start) (fun i ->
                        Char.chr cps.(start + i))
                  in
                  bump ();
                  if List.mem spec property_of_strings_names then
                    (* property of strings: matches strings;
                       registered, ranges not approximated *)
                    CS_strings []
                  else
                    (match EC.property_of_spec spec with
                     | Some ranges -> CS_property (ranges, negated)
                     | None ->
                         raise
                           (Class_set_error
                              ("Invalid unicode property: " ^ spec)))
              | _ ->
                  raise
                    (Class_set_error
                       "Invalid escape in v mode: \\p must be \
                        followed by {...}"))
         | 0x6E -> CS_ranges [ (0x0A, 0x0A) ]
         | 0x72 -> CS_ranges [ (0x0D, 0x0D) ]
         | 0x74 -> CS_ranges [ (0x09, 0x09) ]
         | 0x66 -> CS_ranges [ (0x0C, 0x0C) ]
         | 0x76 -> CS_ranges [ (0x0B, 0x0B) ]
         | 0x30 -> CS_ranges [ (0, 0) ]
         | c when List.mem c reserved || c = 0x26 || c = 0x5E
                  || c = 0x24 || c = 0x2E || c = 0x2A || c = 0x2B
                  || c = 0x3F ->
             CS_ranges [ (c, c) ] (* syntax-character escape *)
         | _ ->
             raise
               (Class_set_error "Invalid escape in v mode class"))
  in
  let result = parse_union_operands () in
  if !pos <> n then
    raise (Class_set_error "Invalid character class: trailing input");
  result

let rec class_set_matches_cp set cp =
  match set with
  | CS_empty -> false
  | CS_ranges ranges ->
      List.exists (fun (lo, hi) -> cp >= lo && cp <= hi) ranges
  | CS_strings _ -> false (* string operand, not a code point *)
  | CS_union operands ->
      List.exists (fun s -> class_set_matches_cp s cp) operands
  | CS_intersect operands ->
      List.for_all (fun s -> class_set_matches_cp s cp) operands
  | CS_subtract (base, removed) ->
      class_set_matches_cp base cp
      && not (class_set_matches_cp removed cp)
  | CS_negate inner -> not (class_set_matches_cp inner cp)
  | CS_property (ranges, negated) ->
      let inside =
        List.exists (fun (lo, hi) -> cp >= lo && cp <= hi) ranges
      in
      if negated then not inside else inside
  | CS_kind (kind, negated) ->
      let inside = Sem.re_class_matches kind cp in
      if negated then not inside else inside

(* String alternatives a class can match (\q{...} and
   property-of-strings operands); a v class with any of
   these matches strings in addition to code points. *)
let rec class_set_strings = function
  | CS_strings alternatives -> alternatives
  | CS_union operands | CS_intersect operands ->
      List.concat_map class_set_strings operands
  | CS_subtract (base, _) -> class_set_strings base
  | CS_negate _ | CS_empty | CS_ranges _ | CS_property _
  | CS_kind _ -> []

let class_set_has_strings set = class_set_strings set <> []

(* Parse + match one code point, v-flag entry point.
   [body] excludes the outer [ ]; a leading ^ negates. *)
let v_class_matches body cp =
  let negated, body =
    if String.length body > 0 && body.[0] = '^' then
      (true, String.sub body 1 (String.length body - 1))
    else (false, body)
  in
  let set = parse_class_set body in
  let inside = class_set_matches_cp set cp in
  if negated then not inside else inside

(* ============================================================
   7. ts_number retype registry (status登记)

   Round 8 typed 11 fields ts_number = float in
   Codex_generated_schema; round 9 resolved precision,
   round 10 defined the retyped shapes + exact codec
   (RC.ts_number_migrations / retyped_decode / encode).
   The OCaml field types themselves remain float -- only
   the integrator may retype generated fields (contract).
   This registry records, per field, the current site, the
   target type, and the exact integrator action, so the
   retype is a mechanical edit when authorized. *)

type ts_number_site = {
  tns_owner : string;
  tns_field : string; (* OCaml label / constructor *)
  tns_wire : string;
  tns_precision : string;
  tns_current_type : string; (* in Codex_generated_schema *)
  tns_target_type : string;
  tns_action : string;
  tns_lossy_today : bool;
    (* float field can already lose precision on the wire *)
}

let ts_number_sites : ts_number_site list =
  List.map
    (fun (m : RC.ts_number_migration) ->
      let action =
        match m.RC.mig_precision with
        | "uint32" ->
            "retype label to int64; decode range-checks \
             0..4294967295 (RC.retyped_decode), encode via \
             Int64.to_string"
        | "int64" ->
            "retype constructor payload to int64; exact via \
             source text, no float round-trip"
        | "uint64" ->
            "retype label to uint64_text (source text); may \
             exceed int64, never via float"
        | "double" ->
            "keep float (genuine JSON number); only rename \
             ts_number -> float for clarity"
        | _ ->
            "retype payload to arbitrary_number (source \
             text); preserves serde_json::Number exactly"
      in
      { tns_owner = m.RC.mig_owner;
        tns_field = m.RC.mig_field;
        tns_wire = m.RC.mig_wire;
        tns_precision = m.RC.mig_precision;
        tns_current_type = m.RC.mig_old_type;
        tns_target_type = m.RC.mig_new_type;
        tns_action = action;
        tns_lossy_today = m.RC.mig_precision <> "double" })
    RC.ts_number_migrations

let ts_number_site_count = List.length ts_number_sites

let ts_number_lossy_sites =
  List.filter (fun s -> s.tns_lossy_today) ts_number_sites

(* Conversion refusal matrix (round-10 codec, registered):
   float -> retyped refuses non-integral / >2^53 for exact
   precisions; retyped -> float refuses inexact int64. *)
let ts_number_conversion_rules =
  [ ("float->uint32/int64",
     "integral and |x| <= 2^53, else \"float is not an exact \
      integer within 2^53\"");
    ("float->uint64",
     "integral, 0 <= x <= 2^53, else refusal");
    ("float->double/arbitrary", "always (source-text render)");
    ("int64->float", "only when exactly representable");
    ("uint32->float", "always exact (<= 2^32 < 2^53)");
    ("uint64_text/arbitrary->float",
     "parse; may round above 2^53 (caller-visible)") ]

(* ============================================================
   8. SDK test/sample behaviour surface registry

   Round 10 registered declarations (test names, imports,
   symbols, method surface). This registry adds the
   behaviour shape per file -- describe blocks, environment
   variables read/set, assertion count (expect(/assert/
   pytest.raises), and capability markers (child-process
   spawn, HTTP/SSE proxy, temp CODEX_HOME, mocks, network,
   login/auth, skip guards, timeouts, fs writes) -- as
   transcribed surface. Nothing is executed: spawning
   app-server, login flows and dialogue belong to the
   appserver/cli tracks and are barred this round anyway. *)

type sdk_behaviour = {
  sb_path : string;
  sb_describes : string list; (* jest describe names *)
  sb_env : string list; (* env vars read or set *)
  sb_assertions : int;
  sb_markers : string list;
}

let sdk_behaviour_registry : sdk_behaviour list = [
  { sb_path = "sdk/python/docs/api-reference.md"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["network"; "login_auth"] };
  { sb_path = "sdk/python/docs/faq.md"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["network"; "login_auth"; "timeout"] };
  { sb_path = "sdk/python/docs/getting-started.md"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["network"; "login_auth"] };
  { sb_path = "sdk/python/examples/01_quickstart_constructor/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/01_quickstart_constructor/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/02_turn_run/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/02_turn_run/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/03_turn_stream_events/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["sse_stream"] };
  { sb_path = "sdk/python/examples/03_turn_stream_events/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/04_models_and_metadata/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/04_models_and_metadata/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/05_existing_thread/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/05_existing_thread/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/06_thread_lifecycle_and_controls/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/06_thread_lifecycle_and_controls/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/07_image_and_text/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/07_image_and_text/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/08_local_image_and_text/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/08_local_image_and_text/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/09_async_parity/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/10_error_handling_and_retry/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/10_error_handling_and_retry/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/11_cli_mini_app/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["sse_stream"] };
  { sb_path = "sdk/python/examples/11_cli_mini_app/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/12_turn_params_kitchen_sink/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/12_turn_params_kitchen_sink/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/13_model_select_and_turn_params/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/13_model_select_and_turn_params/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/14_turn_controls/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["sse_stream"] };
  { sb_path = "sdk/python/examples/14_turn_controls/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/15_login_and_account/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["login_auth"] };
  { sb_path = "sdk/python/examples/15_login_and_account/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["login_auth"] };
  { sb_path = "sdk/python/examples/16_external_message/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["login_auth"] };
  { sb_path = "sdk/python/examples/16_external_message/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["login_auth"] };
  { sb_path = "sdk/python/examples/17_structured_output/async.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/17_structured_output/sync.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/examples/README.md"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["login_auth"] };
  { sb_path = "sdk/python/examples/_bootstrap.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["temp_home"] };
  { sb_path = "sdk/python/notebooks/sdk_walkthrough.ipynb"; sb_describes = []; sb_env = ["CODEX_PYTHON_SDK_DIR"]; sb_assertions = 0; sb_markers = ["sse_stream"; "login_auth"] };
  { sb_path = "sdk/python/tests/app_server_harness.py"; sb_describes = []; sb_env = ["CODEX_EXEC_PATH"]; sb_assertions = 0; sb_markers = ["http_server"; "sse_stream"; "temp_home"; "mock"; "network"; "login_auth"; "timeout"; "fs_write"] };
  { sb_path = "sdk/python/tests/app_server_helpers.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["sse_stream"; "mock"] };
  { sb_path = "sdk/python/tests/conftest.py"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/tests/installed_sdk_smoke.py"; sb_describes = []; sb_env = []; sb_assertions = 3; sb_markers = ["temp_home"] };
  { sb_path = "sdk/python/tests/requirements-uv.txt"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/python/tests/test_app_server_approvals.py"; sb_describes = []; sb_env = []; sb_assertions = 6; sb_markers = ["temp_home"] };
  { sb_path = "sdk/python/tests/test_app_server_goal_operations.py"; sb_describes = []; sb_env = []; sb_assertions = 1; sb_markers = ["temp_home"] };
  { sb_path = "sdk/python/tests/test_app_server_inputs.py"; sb_describes = []; sb_env = []; sb_assertions = 29; sb_markers = ["temp_home"; "login_auth"; "timeout"; "fs_write"] };
  { sb_path = "sdk/python/tests/test_app_server_lifecycle.py"; sb_describes = []; sb_env = []; sb_assertions = 9; sb_markers = ["temp_home"; "mock"] };
  { sb_path = "sdk/python/tests/test_app_server_login.py"; sb_describes = []; sb_env = []; sb_assertions = 2; sb_markers = ["temp_home"; "network"; "login_auth"] };
  { sb_path = "sdk/python/tests/test_app_server_run.py"; sb_describes = []; sb_env = []; sb_assertions = 14; sb_markers = ["temp_home"; "mock"] };
  { sb_path = "sdk/python/tests/test_app_server_streaming.py"; sb_describes = []; sb_env = []; sb_assertions = 7; sb_markers = ["sse_stream"; "temp_home"; "timeout"] };
  { sb_path = "sdk/python/tests/test_app_server_turn_controls.py"; sb_describes = []; sb_env = []; sb_assertions = 2; sb_markers = ["temp_home"] };
  { sb_path = "sdk/python/tests/test_artifact_workflow_and_binaries.py"; sb_describes = []; sb_env = ["GH_TOKEN"]; sb_assertions = 132; sb_markers = ["spawn_child"; "temp_home"; "mock"; "network"; "login_auth"; "skip_guard"; "fs_write"] };
  { sb_path = "sdk/python/tests/test_async_client_behavior.py"; sb_describes = []; sb_env = []; sb_assertions = 2; sb_markers = [] };
  { sb_path = "sdk/python/tests/test_client_rpc_methods.py"; sb_describes = []; sb_env = []; sb_assertions = 56; sb_markers = ["spawn_child"; "temp_home"; "mock"; "network"; "login_auth"; "timeout"; "fs_write"] };
  { sb_path = "sdk/python/tests/test_contract_generation.py"; sb_describes = []; sb_env = []; sb_assertions = 15; sb_markers = ["spawn_child"; "temp_home"; "mock"] };
  { sb_path = "sdk/python/tests/test_mcp_conformance_fixtures.py"; sb_describes = []; sb_env = []; sb_assertions = 2; sb_markers = ["spawn_child"; "timeout"] };
  { sb_path = "sdk/python/tests/test_public_api_runtime_behavior.py"; sb_describes = []; sb_env = []; sb_assertions = 21; sb_markers = ["mock"] };
  { sb_path = "sdk/python/tests/test_public_api_signatures.py"; sb_describes = []; sb_env = []; sb_assertions = 47; sb_markers = ["login_auth"] };
  { sb_path = "sdk/python/tests/test_real_app_server_integration.py"; sb_describes = []; sb_env = ["RUN_REAL_CODEX_TESTS"]; sb_assertions = 65; sb_markers = ["spawn_child"; "temp_home"; "skip_guard"; "timeout"] };
  { sb_path = "sdk/python/tests/test_structured_output.py"; sb_describes = []; sb_env = []; sb_assertions = 39; sb_markers = ["temp_home"; "mock"] };
  { sb_path = "sdk/python/tests/test_turn_subscriptions.py"; sb_describes = []; sb_env = []; sb_assertions = 47; sb_markers = ["mock"; "timeout"] };
  { sb_path = "sdk/typescript/samples/basic_streaming.ts"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["sse_stream"] };
  { sb_path = "sdk/typescript/samples/helpers.ts"; sb_describes = []; sb_env = ["CODEX_EXECUTABLE"]; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/typescript/samples/structured_output.ts"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/typescript/samples/structured_output_zod.ts"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/typescript/tests/abort.test.ts"; sb_describes = ["AbortSignal support"]; sb_env = ["CODEX_HOME"]; sb_assertions = 8; sb_markers = ["http_server"; "sse_stream"; "temp_home"; "mock"; "timeout"] };
  { sb_path = "sdk/typescript/tests/appServer.test.ts"; sb_describes = []; sb_env = []; sb_assertions = 70; sb_markers = ["sse_stream"; "mock"; "network"; "login_auth"] };
  { sb_path = "sdk/typescript/tests/appServerAuth.test.ts"; sb_describes = []; sb_env = []; sb_assertions = 9; sb_markers = ["mock"; "login_auth"] };
  { sb_path = "sdk/typescript/tests/appServerAuthIntegration.test.ts"; sb_describes = []; sb_env = ["CODEX_HOME"; "PATH"]; sb_assertions = 4; sb_markers = ["http_server"; "temp_home"; "login_auth"; "timeout"; "fs_write"] };
  { sb_path = "sdk/typescript/tests/appServerEvents.test.ts"; sb_describes = []; sb_env = []; sb_assertions = 9; sb_markers = [] };
  { sb_path = "sdk/typescript/tests/appServerGoals.test.ts"; sb_describes = []; sb_env = []; sb_assertions = 26; sb_markers = ["mock"; "timeout"] };
  { sb_path = "sdk/typescript/tests/appServerOptions.test.ts"; sb_describes = []; sb_env = ["CODEX_HOME"]; sb_assertions = 12; sb_markers = ["http_server"; "temp_home"; "mock"; "network"; "fs_write"] };
  { sb_path = "sdk/typescript/tests/appServerSpy.ts"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["spawn_child"; "mock"] };
  { sb_path = "sdk/typescript/tests/appServerTools.test.ts"; sb_describes = []; sb_env = []; sb_assertions = 34; sb_markers = ["http_server"; "sse_stream"; "timeout"] };
  { sb_path = "sdk/typescript/tests/cli.test.ts"; sb_describes = ["CodexCli"]; sb_env = ["CODEX_HOME"]; sb_assertions = 22; sb_markers = ["spawn_child"; "temp_home"; "mock"; "network"; "login_auth"; "fs_write"] };
  { sb_path = "sdk/typescript/tests/cliSpawn.test.ts"; sb_describes = []; sb_env = ["CODEX_HOME"]; sb_assertions = 2; sb_markers = ["temp_home"; "fs_write"] };
  { sb_path = "sdk/typescript/tests/mcpConformance.test.ts"; sb_describes = ["MCP client conformance"]; sb_env = ["RUNNER_TEMP"]; sb_assertions = 0; sb_markers = ["spawn_child"; "login_auth"; "timeout"] };
  { sb_path = "sdk/typescript/tests/mcpContentBlock.ts"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = [] };
  { sb_path = "sdk/typescript/tests/responsesProxy.ts"; sb_describes = []; sb_env = []; sb_assertions = 0; sb_markers = ["http_server"; "sse_stream"; "mock"; "network"] };
  { sb_path = "sdk/typescript/tests/run.test.ts"; sb_describes = ["Codex"]; sb_env = ["CODEX_HOME"]; sb_assertions = 71; sb_markers = ["http_server"; "sse_stream"; "temp_home"; "mock"; "network"; "login_auth"; "timeout"; "fs_write"] };
  { sb_path = "sdk/typescript/tests/runStreamed.test.ts"; sb_describes = ["Codex"]; sb_env = ["CODEX_HOME"]; sb_assertions = 16; sb_markers = ["http_server"; "sse_stream"; "temp_home"; "mock"; "network"] };
  { sb_path = "sdk/typescript/tests/setupCodexHome.ts"; sb_describes = []; sb_env = ["CODEX_HOME"]; sb_assertions = 0; sb_markers = ["temp_home"] };
  { sb_path = "sdk/typescript/tests/testCodex.ts"; sb_describes = []; sb_env = ["CODEX_EXEC_PATH"]; sb_assertions = 0; sb_markers = ["temp_home"; "mock"; "login_auth"] };
]

let sdk_behaviour_count = List.length sdk_behaviour_registry

let sdk_behaviour_of_path path =
  List.find_opt (fun b -> b.sb_path = path) sdk_behaviour_registry

(* Join with the round-10 surface registry: every behaviour
   row must have a surface row and vice versa. *)
let sdk_registry_join_gaps =
  let surface_paths =
    List.map (fun (s : SDK.sdk_surface_file) -> s.ss_path)
      SDK.sdk_surface_files
  in
  let behaviour_paths =
    List.map (fun b -> b.sb_path) sdk_behaviour_registry
  in
  ( List.filter
      (fun p -> not (List.mem p surface_paths)) behaviour_paths,
    List.filter
      (fun p -> not (List.mem p behaviour_paths)) surface_paths )

let sdk_marker_census =
  let markers =
    List.concat_map (fun b -> b.sb_markers) sdk_behaviour_registry
  in
  List.sort_uniq String.compare markers
  |> List.map (fun marker ->
         ( marker,
           List.length
             (List.filter
                (fun b -> List.mem marker b.sb_markers)
                sdk_behaviour_registry) ))

let sdk_total_assertions =
  List.fold_left (fun n b -> n + b.sb_assertions) 0
    sdk_behaviour_registry

let sdk_env_var_census =
  List.sort_uniq String.compare
    (List.concat_map (fun b -> b.sb_env) sdk_behaviour_registry)
