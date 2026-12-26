(* Protocol unit-test surface round 13 (2026-12-27, protocol
   line): residual wire/serde strictness cluster left after
   the zero-test-file surface was exhausted in round 12.
   Surfaces: EngineTiming / InferenceTimingBoundary
   (protocol.rs, camelCase with snake_case aliases, every
   non-Option field required), SecurityRiskScore sampled_at
   (security_risk.rs, chrono DateTime<Utc> RFC 3339 calendar
   validity on the rollout main path), std Duration serde
   normalization (Duration::new carries nanos into secs),
   and locking pins for the already-strict ParsedCommand
   (parse_command.rs internally tagged), MemoryCitation
   (memory_citation.rs camelCase u32) and
   ResponseUsageMetadata (response_usage.rs Option fields)
   codecs.  No upstream cases are transcribed (these types
   have no upstream unit cases of their own), so the 399
   denominator is unchanged; every pin is the upstream
   production serde semantics, semantic 1:1, no assertion
   weakened to pass.
   Lion four-way: pure semantics 25 checks; mock IO 0;
   blocked 0 in this surface (the single blocked case stays
   the round-2 macOS intersection case); impl detail 0.
   Fail-open surfaces: a forged EngineTiming must never
   fabricate version/complete/boundary/call-count defaults
   or swallow an unknown boundary as first-output; a forged
   security-risk sampled_at must never enter the rollout
   with an impossible calendar date, an out-of-range clock
   or no timezone; a Duration must never re-serialize with
   unnormalized nanos upstream would have carried; a forged
   parsed command / memory citation / usage metadata must
   never fabricate required fields.  Deviations are fixed
   in production bodies, never in these pins. *)

module J = Codex_json
module Payloads = Codex_event_payloads
module Approvals = Codex_approvals
module Rollout = Codex_rollout

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let field j k = J.find k j

(* ---------- EngineTiming (protocol.rs) ---------- *)

let timing_ok s =
  match Payloads.engine_timing_of_json (parse s) with
  | Ok t -> Some t
  | Error _ -> None

let checks_engine_timing =
  [
    ( "engine_timing_camel_case_roundtrip",
      match
        timing_ok
          {|{"version":2,"complete":true,"boundary":"response_end","numEngineCalls":3,"engineServiceTtftMs":12.5,"engineServiceSamplingMs":null}|}
      with
      | Some t ->
          t.Payloads.et_version = 2L && t.Payloads.et_complete
          && t.Payloads.et_boundary = Payloads.Timing_response_end
          && t.Payloads.et_num_engine_calls = 3L
          && t.Payloads.et_engine_service_ttft_ms = Some 12.5
          && t.Payloads.et_engine_service_sampling_ms = None
          && Payloads.engine_timing_to_json t
             = parse
                 {|{"version":2,"complete":true,"boundary":"response_end","numEngineCalls":3,"engineServiceTtftMs":12.5,"engineServiceSamplingMs":null}|}
      | None -> false );
    ( "engine_timing_snake_aliases_accepted_camel_serialized",
      match
        timing_ok
          {|{"version":1,"complete":false,"boundary":"first_output_text_or_refusal","num_engine_calls":1,"engine_service_ttft_ms":7,"engine_service_sampling_ms":8.25}|}
      with
      | Some t ->
          t.Payloads.et_num_engine_calls = 1L
          && t.Payloads.et_engine_service_ttft_ms = Some 7.0
          && field (Payloads.engine_timing_to_json t) "numEngineCalls"
             = Some (J.Number "1")
          && field (Payloads.engine_timing_to_json t) "num_engine_calls"
             = None
      | None -> false );
    ( "engine_timing_required_fields_never_defaulted",
      (* version / complete / boundary / numEngineCalls have
         no serde(default): each absence is an error, never
         a fabricated 0 / false / first-output. *)
      is_error
        (Payloads.engine_timing_of_json
           (parse
              {|{"complete":true,"boundary":"response_end","numEngineCalls":1}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":1,"boundary":"response_end","numEngineCalls":1}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":1,"complete":true,"numEngineCalls":1}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":1,"complete":true,"boundary":"response_end"}|}))
      && is_error (Payloads.engine_timing_of_json (parse {|{}|}))
      && is_error (Payloads.engine_timing_of_json (parse {|null|}))
      && is_error (Payloads.engine_timing_of_json (parse {|[]|})) );
    ( "engine_timing_unknown_boundary_never_first_output",
      is_error
        (Payloads.engine_timing_of_json
           (parse
              {|{"version":1,"complete":true,"boundary":"done","numEngineCalls":1}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":1,"complete":true,"boundary":"ResponseEnd","numEngineCalls":1}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":1,"complete":true,"boundary":null,"numEngineCalls":1}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":1,"complete":true,"boundary":2,"numEngineCalls":1}|})) );
    ( "engine_timing_u32_bounds",
      (* version and numEngineCalls are u32 upstream. *)
      (match
         timing_ok
           {|{"version":4294967295,"complete":true,"boundary":"response_end","numEngineCalls":4294967295}|}
       with
       | Some t ->
           t.Payloads.et_version = 4294967295L
           && t.Payloads.et_num_engine_calls = 4294967295L
       | None -> false)
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":4294967296,"complete":true,"boundary":"response_end","numEngineCalls":1}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":-1,"complete":true,"boundary":"response_end","numEngineCalls":1}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":1.0,"complete":true,"boundary":"response_end","numEngineCalls":1}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":"1","complete":true,"boundary":"response_end","numEngineCalls":1}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":1,"complete":true,"boundary":"response_end","numEngineCalls":-2}|})) );
    ( "engine_timing_complete_and_optionals_strict",
      is_error
        (Payloads.engine_timing_of_json
           (parse
              {|{"version":1,"complete":null,"boundary":"response_end","numEngineCalls":1}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":1,"complete":"yes","boundary":"response_end","numEngineCalls":1}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":1,"complete":true,"boundary":"response_end","numEngineCalls":1,"engineServiceTtftMs":"fast"}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":1,"complete":true,"boundary":"response_end","numEngineCalls":1,"engine_service_sampling_ms":true}|}))
      && (match
            timing_ok
              {|{"version":1,"complete":true,"boundary":"response_end","numEngineCalls":1}|}
          with
          | Some t ->
              t.Payloads.et_engine_service_ttft_ms = None
              && t.Payloads.et_engine_service_sampling_ms = None
          | None -> false) );
    ( "engine_timing_duplicate_and_alias_duplicate_error",
      (* serde derive: canonical+alias for one field is a
         duplicate-field error, as is a repeated field. *)
      is_error
        (Payloads.engine_timing_of_json
           (parse
              {|{"version":1,"version":2,"complete":true,"boundary":"response_end","numEngineCalls":1}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":1,"complete":true,"boundary":"response_end","numEngineCalls":1,"num_engine_calls":2}|}))
      && is_error
           (Payloads.engine_timing_of_json
              (parse
                 {|{"version":1,"complete":true,"boundary":"response_end","numEngineCalls":1,"engineServiceTtftMs":1.0,"engine_service_ttft_ms":2.0}|})) );
    ( "engine_timing_unknown_fields_ignored",
      match
        timing_ok
          {|{"version":1,"complete":true,"boundary":"response_end","numEngineCalls":1,"futureField":{"x":1}}|}
      with
      | Some t -> t.Payloads.et_version = 1L
      | None -> false );
  ]

(* ---------- SecurityRiskScore sampled_at (security_risk.rs) ---------- *)

let risk payload =
  Rollout.rollout_item_of_json
    (parse (Printf.sprintf {|{"type":"security_risk_score","payload":%s}|} payload))

let risk_at ts =
  risk (Printf.sprintf {|{"scores":{"a":0.5},"sampled_at":"%s"}|} ts)

let checks_security_risk =
  [
    ( "security_risk_sampled_at_valid_forms",
      (match risk_at "2026-12-26T00:00:00Z" with Ok _ -> true | _ -> false)
      && (match risk_at "2024-02-29T23:59:59.123456789+14:00" with
          | Ok _ -> true
          | _ -> false)
      && (match risk_at "2026-01-31t12:00:00-05:30" with
          | Ok _ -> true
          | _ -> false)
      && (match risk_at "2026-06-15T08:30:00z" with
          | Ok _ -> true
          | _ -> false) );
    ( "security_risk_sampled_at_impossible_calendar_rejected",
      (* chrono DateTime<Utc>: no month 13/00, no Feb 30, no
         Feb 29 in a non-leap year, no Apr 31, no day 00. *)
      List.for_all
        (fun ts -> is_error (risk_at ts))
        [
          "2026-13-01T00:00:00Z";
          "2026-00-10T00:00:00Z";
          "2026-02-30T00:00:00Z";
          "2026-02-29T00:00:00Z";
          "2026-04-31T00:00:00Z";
          "2026-01-00T00:00:00Z";
          "2026-01-32T00:00:00Z";
        ] );
    ( "security_risk_sampled_at_impossible_clock_rejected",
      List.for_all
        (fun ts -> is_error (risk_at ts))
        [
          "2026-01-01T24:00:00Z";
          "2026-01-01T99:00:00Z";
          "2026-01-01T00:60:00Z";
          "2026-01-01T00:00:61Z";
          "2026-01-01T00:00:99Z";
        ] );
    ( "security_risk_sampled_at_timezone_required",
      List.for_all
        (fun ts -> is_error (risk_at ts))
        [
          "2026-01-01T00:00:00";
          "2026-01-01";
          "2026-01-01T00:00:00+0200";
          "2026-01-01T00:00:00+02";
          "2026-01-01T00:00:00Zjunk";
          "2026-01-01T00:00Z";
          "2026-01-01T00:00:00.";
          "2026-01-01T00:00:00+99:00";
        ] );
    ( "security_risk_fields_strict_defaults_kept",
      (match risk {|{"scores":{}}|} with Ok _ -> true | _ -> false)
      && (match
            risk
              {|{"scores":{"a":1},"call_id":null,"action":null,"sampled_at":null,"future":true}|}
          with
          | Ok _ -> true
          | _ -> false)
      && is_error (risk {|{"call_id":"c"}|})
      && is_error (risk {|{"scores":{"a":"high"}}|})
      && is_error (risk {|{"scores":{"a":true}}|})
      && is_error (risk {|{"scores":[],"call_id":7}|})
      && is_error (risk {|{"scores":{},"call_id":7}|})
      && is_error (risk {|{"scores":{},"sampled_at":7}|})
      && is_error (risk {|{"scores":{},"scores":{}}|}) );
  ]

(* ---------- std Duration serde normalization ---------- *)

let checks_duration =
  [
    ( "duration_nanos_carry_normalized",
      (* Duration::new(1, 1_500_000_000) is 2.5s upstream and
         serializes as secs 2 / nanos 500_000_000. *)
      match
        Payloads.duration_of_json_result
          (parse {|{"secs":1,"nanos":1500000000}|})
      with
      | Ok d ->
          d.Payloads.secs = 2L && d.Payloads.nanos = 500_000_000L
          && Payloads.duration_to_json d
             = parse {|{"secs":2,"nanos":500000000}|}
          && Payloads.duration_to_ms d = 2500L
      | Error _ -> false );
    ( "duration_nanos_u32_max_carries",
      match
        Payloads.duration_of_json_result
          (parse {|{"secs":0,"nanos":4294967295}|})
      with
      | Ok d -> d.Payloads.secs = 4L && d.Payloads.nanos = 294_967_295L
      | Error _ -> false );
    ( "duration_strict_shape",
      is_error (Payloads.duration_of_json_result (parse {|{"secs":1}|}))
      && is_error
           (Payloads.duration_of_json_result (parse {|{"nanos":1}|}))
      && is_error
           (Payloads.duration_of_json_result
              (parse {|{"secs":-1,"nanos":0}|}))
      && is_error
           (Payloads.duration_of_json_result
              (parse {|{"secs":1.5,"nanos":0}|}))
      && is_error
           (Payloads.duration_of_json_result
              (parse {|{"secs":0,"nanos":4294967296}|}))
      && is_error
           (Payloads.duration_of_json_result
              (parse {|{"secs":1,"secs":2,"nanos":0}|}))
      && (match
            Payloads.duration_of_json_result
              (parse {|{"secs":1,"nanos":2,"future":true}|})
          with
          | Ok d -> d.Payloads.secs = 1L && d.Payloads.nanos = 2L
          | Error _ -> false) );
  ]

(* ---------- ParsedCommand (parse_command.rs) ---------- *)

let checks_parsed_command =
  [
    ( "parsed_command_variants_roundtrip",
      (match
         Approvals.parsed_command_of_json
           (parse {|{"type":"read","cmd":"cat f","name":"f","path":"/f"}|})
       with
       | Ok (Approvals.Parsed_read { cmd; name; path }) ->
           cmd = "cat f" && name = "f" && path = "/f"
       | _ -> false)
      && (match
            Approvals.parsed_command_of_json
              (parse {|{"type":"list_files","cmd":"ls"}|})
          with
          | Ok (Approvals.Parsed_list_files { path = None; _ }) -> true
          | _ -> false)
      && (match
            Approvals.parsed_command_of_json
              (parse
                 {|{"type":"search","cmd":"rg x","query":null,"path":"/w"}|})
          with
          | Ok (Approvals.Parsed_search { query = None; path = Some "/w"; _ }) ->
              true
          | _ -> false)
      && Approvals.parsed_command_to_json
           (Approvals.Parsed_unknown { cmd = "make" })
         = parse {|{"type":"unknown","cmd":"make"}|} );
    ( "parsed_command_forged_never_fabricated",
      is_error
        (Approvals.parsed_command_of_json
           (parse {|{"type":"read","cmd":"cat f","name":"f"}|}))
      && is_error
           (Approvals.parsed_command_of_json
              (parse {|{"type":"read","cmd":"cat f","name":"f","path":7}|}))
      && is_error
           (Approvals.parsed_command_of_json
              (parse {|{"type":"exec","cmd":"rm"}|}))
      && is_error
           (Approvals.parsed_command_of_json (parse {|{"cmd":"ls"}|}))
      && is_error
           (Approvals.parsed_command_of_json
              (parse {|{"type":7,"cmd":"ls"}|}))
      && is_error
           (Approvals.parsed_command_of_json
              (parse {|{"type":"unknown","cmd":"a","cmd":"b"}|}))
      && is_error
           (Approvals.parsed_command_of_json
              (parse {|{"type":"list_files","cmd":"ls","path":7}|})) );
    ( "parsed_command_irrelevant_fields_ignored",
      (* Internally tagged derive ignores fields the variant
         does not carry. *)
      match
        Approvals.parsed_command_of_json
          (parse
             {|{"type":"unknown","cmd":"make","path":"/x","query":"q","future":1}|})
      with
      | Ok (Approvals.Parsed_unknown { cmd = "make" }) -> true
      | _ -> false );
  ]

(* ---------- MemoryCitation (memory_citation.rs) ---------- *)

let checks_memory_citation =
  [
    ( "memory_citation_camel_case_roundtrip",
      match
        Payloads.memory_citation_of_json
          (parse
             {|{"entries":[{"path":"/m","lineStart":1,"lineEnd":4294967295,"note":"n"}],"rolloutIds":["r1"]}|})
      with
      | Ok c ->
          Payloads.memory_citation_to_json c
          = parse
              {|{"entries":[{"path":"/m","lineStart":1,"lineEnd":4294967295,"note":"n"}],"rolloutIds":["r1"]}|}
      | Error _ -> false );
    ( "memory_citation_u32_and_required_strict",
      is_error
        (Payloads.memory_citation_of_json
           (parse
              {|{"entries":[{"path":"/m","lineStart":-1,"lineEnd":2,"note":"n"}],"rolloutIds":[]}|}))
      && is_error
           (Payloads.memory_citation_of_json
              (parse
                 {|{"entries":[{"path":"/m","lineStart":1,"lineEnd":4294967296,"note":"n"}],"rolloutIds":[]}|}))
      && is_error
           (Payloads.memory_citation_of_json
              (parse
                 {|{"entries":[{"path":"/m","lineStart":1.0,"lineEnd":2,"note":"n"}],"rolloutIds":[]}|}))
      && is_error
           (Payloads.memory_citation_of_json
              (parse
                 {|{"entries":[{"path":"/m","line_start":1,"lineEnd":2,"note":"n"}],"rolloutIds":[]}|}))
      && is_error
           (Payloads.memory_citation_of_json
              (parse {|{"rolloutIds":[]}|}))
      && is_error
           (Payloads.memory_citation_of_json
              (parse {|{"entries":null,"rolloutIds":[]}|}))
      && is_error
           (Payloads.memory_citation_of_json
              (parse {|{"entries":[],"rolloutIds":[7]}|})) );
    ( "memory_citation_duplicate_error_unknown_ignored",
      is_error
        (Payloads.memory_citation_of_json
           (parse
              {|{"entries":[{"path":"/m","path":"/x","lineStart":1,"lineEnd":2,"note":"n"}],"rolloutIds":[]}|}))
      && (match
            Payloads.memory_citation_of_json
              (parse {|{"entries":[],"rolloutIds":[],"future":1}|})
          with
          | Ok c -> c.Payloads.mc_entries = [] && c.Payloads.mc_rollout_ids = []
          | Error _ -> false) );
  ]

(* ---------- ResponseUsageMetadata (response_usage.rs) ---------- *)

let checks_response_usage =
  [
    ( "response_usage_option_fields",
      (match Payloads.response_usage_metadata_of_json (parse {|{}|}) with
       | Ok m ->
           m.Payloads.rum_amount = None && m.Payloads.rum_metadata = None
           && Payloads.response_usage_metadata_to_json m
              = parse {|{"amount":null,"metadata":null}|}
       | Error _ -> false)
      && (match
            Payloads.response_usage_metadata_of_json
              (parse {|{"amount":"1.00","metadata":{"k":[1,true]}}|})
          with
          | Ok m ->
              m.Payloads.rum_amount = Some "1.00"
              && m.Payloads.rum_metadata = Some (parse {|{"k":[1,true]}|})
          | Error _ -> false)
      && (match
            Payloads.response_usage_metadata_of_json
              (parse {|{"amount":null,"metadata":null}|})
          with
          | Ok m -> m.Payloads.rum_amount = None && m.Payloads.rum_metadata = None
          | Error _ -> false) );
    ( "response_usage_forged_amount_never_cleared",
      is_error
        (Payloads.response_usage_metadata_of_json
           (parse {|{"amount":7,"metadata":null}|}))
      && is_error
           (Payloads.response_usage_metadata_of_json
              (parse {|{"amount":"a","amount":"b"}|}))
      && (match
            Payloads.response_usage_metadata_of_json
              (parse {|{"amount":"a","future":1}|})
          with
          | Ok m -> m.Payloads.rum_amount = Some "a"
          | Error _ -> false) );
  ]

(* ---------- GuardianResponseAttribution locking pins ---------- *)

let checks_guardian_attribution =
  [
    ( "guardian_attribution_strict",
      (match
         Payloads.guardian_response_attribution_of_json
           (parse {|{"parent_turn_id":"t","model":"m"}|})
       with
       | Ok a ->
           not a.Payloads.gra_incomplete_error
           && Payloads.guardian_response_attribution_to_json a
              = parse
                  {|{"parent_turn_id":"t","model":"m","incomplete_error":false}|}
       | Error _ -> false)
      && is_error
           (Payloads.guardian_response_attribution_of_json
              (parse {|{"parent_turn_id":"t"}|}))
      && is_error
           (Payloads.guardian_response_attribution_of_json
              (parse
                 {|{"parent_turn_id":"t","model":"m","incomplete_error":null}|}))
      && is_error
           (Payloads.guardian_response_attribution_of_json
              (parse
                 {|{"parent_turn_id":"t","model":"m","model":"x"}|})) );
  ]

let checks =
  checks_engine_timing @ checks_security_risk @ checks_duration
  @ checks_parsed_command @ checks_memory_citation @ checks_response_usage
  @ checks_guardian_attribution

(* Zero upstream cases for these types: nothing transcribed
   into the 399 denominator, which stays unchanged. *)
let transcribed_case_count = 0
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: the gate re-exports the EngineTiming strict
   decoder so the cluster is reachable on the sub path, not
   only from the selfcheck. *)
let residual_wire_strict_depth_gate wire =
  Payloads.engine_timing_of_json wire

let wiring_registry =
  [
    ("engine_timing_of_json", "main");
    ("engine_timing_to_json", "main");
    ("security_risk_score_payload_r", "main");
    ("duration_of_json_result", "main");
    ("parsed_command_of_json", "main");
    ("memory_citation_of_json", "main");
    ("response_usage_metadata_of_json", "main");
    ("guardian_response_attribution_of_json", "main");
    ("residual_wire_strict_depth_gate", "sub");
  ]
