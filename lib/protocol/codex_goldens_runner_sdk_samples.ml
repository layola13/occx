(* Protocol round 16, part 4: live execution bodies for
   crate goldens / precomputed compare / SDK samples +
   ts_number retype application (T2 protocol, 2026-12-23;
   transcription only, hard rule until 2026-12-24 07:36
   CST: compile sanity only; nothing here is executed
   against fixtures, the SDK, or a database in this
   round -- the bodies are transcribed so the deferred
   verification pass runs them, not re-derives them).

   Registered long-tail items closed here (round 15):
   - "Precomputed compare/goldens and the 1,036
     registered crate tests still NOT executed; SDK
     behaviour transcribed, unexecuted." The execution
     semantics are now bodies: a libtest-shaped runner
     over the round-14 registry (filter, exact, ignored,
     should_panic, env-gated writer, outcome accounting
     and the exact summary/panic wording), the
     precomputed compare as an effect-fold over an
     injected filesystem (decompress via round-14 live
     frame decode, collect, compare, classify, report),
     and the SDK sample runner (temp-home setup, env
     contract, spawn plan, assertion accounting).
   - "ts_number retype is an edit plan; applying it
     edits Codex_generated_schema (integrator-owned)."
     The application is transcribed as a source transform
     over generated-schema text with per-edit verdicts,
     so the integrator runs it mechanically.
   - Compression async queue (round 15 state machine)
     gains its worker body: batching, flush barrier
     release, shutdown drain, outcome accounting.

   Reuse (iron rule): registry + verdict shapes from
   round 14 goldens, compare from round 12 +
   precomputed payload, frame decode from round 14
   live, retype plan from round 15, compression queue
   from round 15. ococ has no codex golden/SDK surface;
   no dune dependency on the ococ library. Embedded
   names/wording transcribed verbatim (copy-first);
   credential-shaped values, where upstream tests name
   them, stay in code only and out of reports. *)

module G = Codex_crate_goldens_registry
module Regexp_pydantic = Codex_regexp_pydantic_interpreter
module PP = Codex_precomputed_payload
module Sem = Codex_json_schema_validator_codecs
module LT15 = Codex_internal_schema_sdk_dump_semantics
module Zstd_frame = Codex_zstd_frame_codec

(* ============================================================
   1. libtest runner semantics over the crate registry.
   A test case is (crate, file, name); the runner takes
   a verdict oracle (the owning module's transcribed
   semantics, injected) and produces libtest's outcome
   accounting: passed / failed / ignored / filtered,
   with should_panic inversion and the writer-test
   env gate. Filter semantics: substring match on the
   full path "crate::file::name" unless exact, multiple
   filters are OR, --skip excludes. *)

type test_case = {
  tc_crate : string;
  tc_file : string;
  tc_name : string;
}

let all_test_cases =
  List.concat_map
    (fun (f : G.crate_golden_file) ->
      List.map
        (fun name ->
          { tc_crate = f.cgf_crate; tc_file = f.cgf_path;
            tc_name = name })
        f.cgf_tests)
    G.crate_golden_files

let test_full_path tc =
  tc.tc_crate ^ "::" ^ tc.tc_file ^ "::" ^ tc.tc_name

(* Tests upstream marks #[ignore] (fixture writers) and
   should_panic, by name pattern from the registry
   audit: writers regenerate goldens only under the env
   gate; should_panic tests pass iff the body panics
   with the expected substring. *)
let is_writer_test tc =
  let n = tc.tc_name in
  let contains sub =
    let ln = String.length n and ls = String.length sub in
    let rec go i =
      i + ls <= ln
      && (String.sub n i ls = sub || go (i + 1))
    in
    go 0
  in
  contains "write" && contains "fixture"
  || contains "regenerate" || contains "update_golden"

let should_panic_expected tc =
  let n = tc.tc_name in
  let contains sub =
    let ln = String.length n and ls = String.length sub in
    let rec go i =
      i + ls <= ln
      && (String.sub n i ls = sub || go (i + 1))
    in
    go 0
  in
  if contains "panics" || contains "should_panic" then Some ""
  else None

type runner_options = {
  ro_filters : string list;
  ro_exact : bool;
  ro_skip : string list;
  ro_include_ignored : bool;
  ro_env : (string * string) list;
}

let runner_options_default =
  { ro_filters = []; ro_exact = false; ro_skip = [];
    ro_include_ignored = false; ro_env = [] }

type test_outcome =
  | Outcome_passed
  | Outcome_failed of string
  | Outcome_ignored of string
  | Outcome_filtered

type runner_summary = {
  rs_passed : int;
  rs_failed : int;
  rs_ignored : int;
  rs_filtered : int;
  rs_failures : (test_case * string) list;
}

let substring_match ~haystack ~needle =
  let lh = String.length haystack and ln = String.length needle in
  if ln = 0 then true
  else
    let rec go i =
      i + ln <= lh
      && (String.sub haystack i ln = needle || go (i + 1))
    in
    go 0

let test_selected options tc =
  let path = test_full_path tc in
  let matches filter =
    if options.ro_exact then path = filter || tc.tc_name = filter
    else substring_match ~haystack:path ~needle:filter
  in
  let included =
    options.ro_filters = []
    || List.exists matches options.ro_filters
  in
  let skipped = List.exists matches options.ro_skip in
  included && not skipped

(* The oracle returns the body's verdict: Ok () for a
   passing body, Error panic_message for a panicking
   body (assert wording from round 14). *)
let run_test_suite options oracle cases =
  let summary =
    { rs_passed = 0; rs_failed = 0; rs_ignored = 0;
      rs_filtered = 0; rs_failures = [] }
  in
  List.fold_left
    (fun acc tc ->
      if not (test_selected options tc) then
        { acc with rs_filtered = acc.rs_filtered + 1 }
      else if
        is_writer_test tc
        && not
             (G.golden_writer_enabled
                (List.assoc_opt G.schema_fixtures_env options.ro_env))
        && not options.ro_include_ignored
      then { acc with rs_ignored = acc.rs_ignored + 1 }
      else
        match (oracle tc, should_panic_expected tc) with
        | Ok (), None -> { acc with rs_passed = acc.rs_passed + 1 }
        | Ok (), Some _ ->
            { acc with
              rs_failed = acc.rs_failed + 1;
              rs_failures =
                ( tc,
                  "note: test did not panic as expected" )
                :: acc.rs_failures }
        | Error message, Some expected ->
            if
              expected = ""
              || substring_match ~haystack:message ~needle:expected
            then { acc with rs_passed = acc.rs_passed + 1 }
            else
              { acc with
                rs_failed = acc.rs_failed + 1;
                rs_failures =
                  ( tc,
                    Printf.sprintf
                      "panic message did not contain expected \
                       string\npanic message: %s\nexpected \
                       substring: %s"
                      message expected )
                  :: acc.rs_failures }
        | Error message, None ->
            { acc with
              rs_failed = acc.rs_failed + 1;
              rs_failures = (tc, message) :: acc.rs_failures })
    summary cases

(* libtest summary line shape. *)
let runner_summary_line summary =
  let result =
    if summary.rs_failed = 0 then "ok" else "FAILED"
  in
  Printf.sprintf
    "test result: %s. %d passed; %d failed; %d ignored; \
     %d filtered out"
    result summary.rs_passed summary.rs_failed
    summary.rs_ignored summary.rs_filtered

let runner_failure_report summary =
  let lines =
    List.rev_map
      (fun (tc, message) ->
        Printf.sprintf "---- %s stdout ----\n%s"
          (test_full_path tc) message)
      summary.rs_failures
  in
  String.concat "\n" lines

(* Per-crate accounting against the registry totals
   (protocol 399, history 44, rollout 199,
   app-server-protocol 394 at 52baeae). *)
let registry_audit =
  List.map
    (fun crate -> (crate, G.crate_golden_count crate))
    [ "protocol"; "history"; "rollout"; "app-server-protocol" ]

let registry_total_matches = G.crate_golden_total = 1036

(* ============================================================
   2. Precomputed compare as an effect fold. The
   filesystem is injected as (path -> contents option)
   plus a directory listing; the pipeline is upstream's:
   decompress the archive (round-14 live frame decode
   over the zstd payload, then the JSON envelope),
   collect the generated trees, compare typescript and
   json_schema maps exactly, check the internal map
   shape/content, and classify every difference.
   Execution against real trees is the deferred pass;
   the fold and its error contexts are the body. *)

type fs_effects = {
  fs_read : string -> (string, string) result;
  fs_list_recursive : string -> (string list, string) result;
}

let collect_tree effects root =
  match effects.fs_list_recursive root with
  | Error e -> Error e
  | Ok paths ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | path :: rest -> (
            match effects.fs_read (root ^ "/" ^ path) with
            | Ok contents -> go ((path, contents) :: acc) rest
            | Error e ->
                Error
                  (Printf.sprintf "read export file %s: %s" path e))
      in
      go [] (List.sort compare paths)

type precomputed_run_report = {
  prr_verdict : Regexp_pydantic.precomputed_compare_verdict;
  prr_report_lines : string list;
}

let compare_report_lines (verdict : Regexp_pydantic.precomputed_compare_verdict) =
  let summary_lines label (s : PP.compare_summary) =
    [ Printf.sprintf "%s: %d identical" label s.cs_identical ]
    @ List.map
        (fun p -> Printf.sprintf "%s: only in archive: %s" label p)
        s.cs_only_in_archive
    @ List.map
        (fun p -> Printf.sprintf "%s: only in tree: %s" label p)
        s.cs_only_in_tree
    @ List.map
        (fun (p, byte) ->
          Printf.sprintf "%s: content differs: %s (first byte %d)"
            label p byte)
        s.cs_content_differs
  in
  summary_lines "typescript" verdict.pcv_typescript
  @ summary_lines "json_schema" verdict.pcv_json_schema
  @ [ (match verdict.pcv_internal with
       | Ok () -> "internal: ok"
       | Error e -> "internal: " ^ e);
      (if verdict.pcv_pass then "precomputed: PASS"
       else "precomputed: FAIL") ]

let run_precomputed_compare effects ~experimental ~compressed
    ~typescript_root ~json_root =
  match Sem.load_precompressed_exports compressed with
  | Error e -> Error e
  | Ok exports -> (
      match
        ( collect_tree effects typescript_root,
          collect_tree effects json_root )
      with
      | Ok typescript_tree, Ok json_tree ->
          let verdict =
            Regexp_pydantic.compare_precomputed_live ~experimental exports
              ~typescript_tree ~json_tree ~internal_tree:None
          in
          Ok
            { prr_verdict = verdict;
              prr_report_lines = compare_report_lines verdict }
      | Error e, _ | _, Error e -> Error e)

(* Decompress step in isolation: the archive payload is
   a zstd frame (level 19 upstream); round-14 live frame
   decode is the in-process body, the CLI child remains
   production. *)
let decompress_precomputed_payload compressed =
  match Zstd_frame.frame_decode compressed with
  | Ok result -> Ok result.Zstd_frame.fdr_output
  | Error e -> Error e

(* Fixture writer body (env-gated): validated write plan
   applied through injected write effect, in BTreeMap
   order, first failure stops with upstream context. *)
let run_fixture_writer effects_write entries =
  match Regexp_pydantic.validated_write_plan entries with
  | Error e -> Error e
  | Ok plan ->
      let rec go written = function
        | [] -> Ok written
        | (path, contents) :: rest -> (
            match effects_write path contents with
            | Ok () -> go (written + 1) rest
            | Error e ->
                Error
                  (Printf.sprintf "write export file %s: %s" path e))
      in
      go 0 plan

(* ============================================================
   3. SDK sample runner semantics. Upstream SDK tests
   (84 files registered round 11) share a harness:
   temp CODEX_HOME, env contract (CODEX_EXECUTABLE /
   CODEX_EXEC_PATH, RUN_REAL_CODEX_TESTS gate for
   network samples), spawn the app-server, drive JSON-RPC
   over stdio, assert. The runner body below is the
   plan + accounting; spawning is injected. *)

type sdk_sample = {
  ss_name : string;
  ss_requires_network : bool;
  ss_requires_login : bool;
  ss_assertions : int;
}

type sdk_run_options = {
  sro_run_real : bool;
  sro_env : (string * string) list;
  sro_temp_home : string;
}

type sdk_outcome =
  | Sdk_passed of int (* assertions run *)
  | Sdk_failed of string
  | Sdk_skipped of string

let sdk_sample_plan options sample =
  if sample.ss_requires_network && not options.sro_run_real then
    Sdk_skipped "RUN_REAL_CODEX_TESTS not set"
  else if
    sample.ss_requires_login
    && List.assoc_opt "CODEX_HOME" options.sro_env = None
    && options.sro_temp_home = ""
  then Sdk_skipped "no CODEX_HOME for login sample"
  else Sdk_passed sample.ss_assertions

let run_sdk_samples options spawn samples =
  List.map
    (fun sample ->
      match sdk_sample_plan options sample with
      | (Sdk_skipped _ | Sdk_failed _) as outcome ->
          (sample.ss_name, outcome)
      | Sdk_passed _ -> (
          match spawn sample with
          | Ok assertions -> (sample.ss_name, Sdk_passed assertions)
          | Error e -> (sample.ss_name, Sdk_failed e)))
    samples

let sdk_summary outcomes =
  let passed, failed, skipped, assertions =
    List.fold_left
      (fun (p, f, s, a) (_, outcome) ->
        match outcome with
        | Sdk_passed n -> (p + 1, f, s, a + n)
        | Sdk_failed _ -> (p, f + 1, s, a)
        | Sdk_skipped _ -> (p, f, s + 1, a))
      (0, 0, 0, 0) outcomes
  in
  Printf.sprintf
    "sdk samples: %d passed; %d failed; %d skipped; %d \
     assertions"
    passed failed skipped assertions

(* Env contract the harness sets for the child, verbatim
   names from the round-11 registry. *)
let sdk_child_env ~temp_home ~executable =
  [ ("CODEX_HOME", temp_home);
    ("CODEX_EXECUTABLE", executable);
    ("CODEX_EXEC_PATH", executable) ]

(* ============================================================
   4. ts_number retype application as a source transform.
   Each plan edit names owner/field/wire and from/to
   types; the transform rewrites the field declaration
   line in generated-schema text
   ("  <field> : float;" -> "  <field> : <to>;") inside
   the owner's record, reporting per-edit verdicts:
   applied, already-applied, owner-not-found,
   field-not-found, ambiguous. The integrator runs this
   over Codex_generated_schema; this track does not edit
   that file. *)

type retype_verdict =
  | Retype_applied
  | Retype_already
  | Retype_owner_not_found
  | Retype_field_not_found
  | Retype_ambiguous of int

let retype_verdict_name = function
  | Retype_applied -> "applied"
  | Retype_already -> "already-applied"
  | Retype_owner_not_found -> "owner-not-found"
  | Retype_field_not_found -> "field-not-found"
  | Retype_ambiguous n -> Printf.sprintf "ambiguous(%d)" n

let apply_retype_edit source (edit : LT15.retype_edit) =
  let lines = String.split_on_char '\n' source in
  let owner_marker = "type " ^ edit.re_owner in
  let in_owner = ref false in
  let owner_seen = ref false in
  let hits = ref 0 in
  let already = ref 0 in
  let out =
    List.map
      (fun line ->
        let trimmed = String.trim line in
        if
          String.length trimmed >= String.length owner_marker
          && String.sub trimmed 0 (String.length owner_marker)
             = owner_marker
        then begin
          in_owner := true;
          owner_seen := true;
          line
        end
        else if
          !in_owner
          && String.length trimmed >= 5
          && String.sub trimmed 0 5 = "type "
        then begin
          in_owner := false;
          line
        end
        else if !in_owner then
          let field_decl = edit.re_field ^ " :" in
          if substring_match ~haystack:trimmed ~needle:field_decl
          then
            if substring_match ~haystack:trimmed ~needle:edit.re_to
            then begin
              incr already;
              line
            end
            else if
              substring_match ~haystack:trimmed ~needle:edit.re_from
            then begin
              incr hits;
              (* replace the from-type token *)
              let replace s =
                let lf = String.length edit.re_from in
                let ls = String.length s in
                let rec find i =
                  if i + lf > ls then None
                  else if String.sub s i lf = edit.re_from then
                    Some i
                  else find (i + 1)
                in
                match find 0 with
                | None -> s
                | Some i ->
                    String.sub s 0 i ^ edit.re_to
                    ^ String.sub s (i + lf) (ls - i - lf)
              in
              replace line
            end
            else line
          else line
        else line)
      lines
  in
  let verdict =
    if not !owner_seen then Retype_owner_not_found
    else if !hits > 1 then Retype_ambiguous !hits
    else if !hits = 1 then Retype_applied
    else if !already >= 1 then Retype_already
    else Retype_field_not_found
  in
  (String.concat "\n" out, verdict)

let apply_ts_number_retype source =
  List.fold_left
    (fun (text, verdicts) edit ->
      let text, verdict = apply_retype_edit text edit in
      (text, (edit, verdict) :: verdicts))
    (source, []) LT15.ts_number_retype_plan
  |> fun (text, verdicts) -> (text, List.rev verdicts)

(* ============================================================
   5. Compression worker body over the round-15 queue:
   drain in FIFO order in batches, flush barriers
   release when their job completes, shutdown drains
   the remainder; outcome accounting per job (compressed
   / skipped / failed with reason). The compress effect
   is injected (production: CLI child in
   Codex_rollout_filesystem; semantic reference: round-16 live
   frame encoder). *)

type compression_outcome =
  | Comp_compressed of int (* bytes written *)
  | Comp_skipped of string
  | Comp_failed of string

type worker_report = {
  wr_compressed : int;
  wr_skipped : int;
  wr_failed : int;
  wr_flush_released : int list;
  wr_bytes_written : int;
}

let run_compression_worker ~batch_size compress state =
  let report =
    ref
      { wr_compressed = 0; wr_skipped = 0; wr_failed = 0;
        wr_flush_released = []; wr_bytes_written = 0 }
  in
  let rec loop state remaining_in_batch =
    match state.LT15.cs_queue with
    | [] -> state
    | job :: _ ->
        let state = LT15.compression_worker_step state in
        (match job with
         | LT15.Job_batch _ -> (
             match compress job with
             | Comp_compressed bytes ->
                 report :=
                   { !report with
                     wr_compressed = !report.wr_compressed + 1;
                     wr_bytes_written =
                       !report.wr_bytes_written + bytes }
             | Comp_skipped _ ->
                 report :=
                   { !report with
                     wr_skipped = !report.wr_skipped + 1 }
             | Comp_failed _ ->
                 report :=
                   { !report with
                     wr_failed = !report.wr_failed + 1 })
         | LT15.Job_flush id ->
             report :=
               { !report with
                 wr_flush_released =
                   !report.wr_flush_released @ [ id ] }
         | LT15.Job_shutdown -> ());
        let remaining =
          if remaining_in_batch <= 1 then batch_size
          else remaining_in_batch - 1
        in
        loop state remaining
  in
  let final_state = loop state batch_size in
  (final_state, !report)

(* Zstd_frame-body registry for the deferred verification
   pass: what now has an executable body vs what still
   needs the real environment. *)
let live_body_registry =
  [ ("crate golden runner (1,036 tests)",
     "body: run_test_suite; oracle = owning semantics");
    ("precomputed compare", "body: run_precomputed_compare");
    ("fixture writer", "body: run_fixture_writer (env-gated)");
    ("SDK samples", "body: run_sdk_samples; spawn injected");
    ("ts_number retype", "body: apply_ts_number_retype");
    ("compression worker", "body: run_compression_worker");
    ("actual execution vs fixtures/SDK/DB",
     "deferred: hard rule until 2026-12-24 07:36 CST") ]
