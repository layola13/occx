(* Protocol round 85: adversarial negative probes over the
   compaction resume-metadata wire surface
   (history/src/compaction_resume_metadata.rs
   CompactionResumeMetadata / SpawnEnvironmentGrant /
   DynamicToolsSnapshot / PreviousTurnSettings, nested
   TurnAttribution and DynamicToolSpec; decoder in
   Codex_history, reached from the compacted rollout item
   main decode path and the typed-payload path).  Primary
   occurrence census is complete; round 62 closed the
   compacted envelope but only checked resume_metadata was
   an object, and the typed decoder was total: a forged
   spawn-environment grant or dynamic-tool catalog was
   honoured with fabricated empty thread identity, malformed
   catalog elements and rejected-audio ids silently dropped,
   a forged multi_agent_version / cyber_access_program
   degraded to None, duplicate known fields read first-wins
   although serde derive rejects them, required Option
   fields (multi_agent_version, last_started_turn_id,
   previous_turn_settings, comp_hash, realtime_active)
   fabricated as None when absent, and a negative
   next_item_ordinal (u64 upstream) cleared.  Each probe is
   a wire that necessarily violates an upstream serde
   constraint (or a control pinning an upstream default /
   degradation) and asserts interception on the main
   compacted rollout decode path, plus the gate sub-path.
   Controls pin upstream semantics: no deny_unknown_fields
   (unknown and duplicate-unknown fields ignored), serde
   defaults fill (next_item_ordinal, rejected_audio_file_ids,
   spawn_environment_grant, dynamic_tools,
   observation_clock_floor_ms, turn_attribution,
   cyber_access_program absent-or-null is None),
   rejected_audio_file_ids is a BTreeSet (duplicates
   deduped, sorted), required Options may be null.
   Registered divergence, not probed as upstream-accept:
   u64 next_item_ordinal above i64::MAX is rejected
   (int64 representation).  ococ overlap registered only;
   nothing reused. *)

module J = Codex_json
module History = Codex_history
module Rollout = Codex_rollout

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* compacted rollout item decode *)
  | Gate_connected_round85

let wiring_registry =
  [
    ("compaction_resume_metadata_full_of_json_result", Reached_inside_protocol);
    ("compaction_resume_metadata_validate_r", Reached_inside_protocol);
    ("spawn_environment_grant_validate_r", Reached_inside_protocol);
    ("dynamic_tools_snapshot_validate_r", Reached_inside_protocol);
    ("previous_turn_settings_validate_r", Reached_inside_protocol);
    ("turn_attribution_of_json_result", Reached_inside_protocol);
    ("dynamic_tool_spec_of_json_result", Reached_inside_protocol);
    ("compaction_resume_gate", Gate_connected_round85);
  ]

(* Gate sub-path: resume metadata off the wire is only
   honoured (spawn grant / dynamic catalog / previous
   settings) when it parses strictly end to end. *)
let compaction_resume_gate json =
  History.compaction_resume_metadata_full_of_json_result json

(* ---- fixtures ---- *)

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let gate text = compaction_resume_gate (parse text)

let compacted text =
  Rollout.rollout_item_of_json
    (parse
       (Printf.sprintf
          {|{"type":"compacted","payload":{"message":"summary","resume_metadata":%s}}|}
          text))

let uuid1 = "00000000-0000-7000-8000-000000000001"

let required =
  {|"multi_agent_version":"v2","last_started_turn_id":"turn-1","previous_turn_settings":null|}

let full =
  Printf.sprintf
    {|{"next_item_ordinal":42,"rejected_audio_file_ids":["file-2","file-1"],"spawn_environment_grant":{"thread_id":"%s","environment_ids":["env-1"]},"dynamic_tools":{"thread_id":"%s","tools":[{"type":"function","name":"lookup","description":"look up","inputSchema":{"type":"object"}}]},"observation_clock_floor_ms":1000,"multi_agent_version":"v2","last_started_turn_id":"turn-1","turn_attribution":{"turn_id":"turn-1","turn_trigger":null,"parent_turn_id":null,"initiating_agent_path":"/root","root_turn_id":"turn-0"},"previous_turn_settings":{"model":"gpt-5","cyber_access_program":"standard","comp_hash":"abc","realtime_active":false}}|}
    uuid1 uuid1

let checks =
  [
    (* ---- controls: upstream defaults / degradations ---- *)
    ( "valid full resume metadata wire",
      is_ok (compacted full) && is_ok (gate full) );
    ( "serde defaults fill and required options may be null",
      is_ok
        (gate
           {|{"multi_agent_version":null,"last_started_turn_id":null,"previous_turn_settings":null}|})
      && is_ok
           (compacted
              {|{"next_item_ordinal":null,"spawn_environment_grant":null,"dynamic_tools":null,"observation_clock_floor_ms":null,"turn_attribution":null,"multi_agent_version":"disabled","last_started_turn_id":null,"previous_turn_settings":{"model":"gpt-5","comp_hash":null,"realtime_active":null}}|}) );
    ( "unknown and duplicate unknown fields ignored",
      is_ok
        (gate
           (Printf.sprintf {|{"future":1,"future":2,%s}|} required)) );
    ( "rejected audio ids btreeset deduped sorted",
      match
        gate
          (Printf.sprintf
             {|{"rejected_audio_file_ids":["file-2","file-1","file-2"],%s}|}
             required)
      with
      | Ok m ->
          m.History.crm_rejected_audio_file_ids = [ "file-1"; "file-2" ]
      | Error _ -> false );
    (* ---- envelope adversarial ---- *)
    ( "duplicate known fields rejected",
      is_error
        (compacted
           {|{"multi_agent_version":"v2","multi_agent_version":"v1","last_started_turn_id":null,"previous_turn_settings":null}|})
      && is_error
           (gate
              (Printf.sprintf
                 {|{"spawn_environment_grant":{"thread_id":"%s","environment_ids":[]},"spawn_environment_grant":null,%s}|}
                 uuid1 required)) );
    ( "missing required option fields rejected",
      is_error
        (gate {|{"last_started_turn_id":null,"previous_turn_settings":null}|})
      && is_error
           (gate {|{"multi_agent_version":null,"previous_turn_settings":null}|})
      && is_error
           (compacted
              {|{"multi_agent_version":null,"last_started_turn_id":null}|}) );
    ( "forged multi agent version rejected not degraded",
      is_error
        (gate
           {|{"multi_agent_version":"v9","last_started_turn_id":null,"previous_turn_settings":null}|})
      && is_error
           (gate
              {|{"multi_agent_version":2,"last_started_turn_id":null,"previous_turn_settings":null}|}) );
    ( "next item ordinal u64 strict",
      is_error
        (gate (Printf.sprintf {|{"next_item_ordinal":-1,%s}|} required))
      && is_error
           (gate (Printf.sprintf {|{"next_item_ordinal":1.5,%s}|} required))
      && is_error
           (compacted
              (Printf.sprintf {|{"next_item_ordinal":"42",%s}|} required)) );
    ( "rejected audio ids strict not dropped",
      is_error
        (gate
           (Printf.sprintf
              {|{"rejected_audio_file_ids":["file-1",7],%s}|} required))
      && is_error
           (gate
              (Printf.sprintf {|{"rejected_audio_file_ids":null,%s}|} required))
      && is_error
           (gate
              (Printf.sprintf {|{"rejected_audio_file_ids":"file-1",%s}|} required)) );
    ( "observation clock floor i64 strict",
      is_error
        (gate
           (Printf.sprintf {|{"observation_clock_floor_ms":"1000",%s}|} required))
      && is_error
           (gate
              (Printf.sprintf {|{"observation_clock_floor_ms":1.5,%s}|} required)) );
    ( "last started turn id wrong type rejected",
      is_error
        (gate
           {|{"multi_agent_version":null,"last_started_turn_id":7,"previous_turn_settings":null}|})
      && is_error
           (gate
              {|{"multi_agent_version":null,"last_started_turn_id":"turn-1","last_started_turn_id":null,"previous_turn_settings":null}|}) );
    ( "resume metadata non object rejected",
      is_error (gate {|"forged"|}) && is_error (gate {|[1,2]|})
      && is_error (compacted {|"forged"|}) );
    (* ---- spawn environment grant adversarial ---- *)
    ( "spawn grant missing identity rejected not fabricated",
      is_error
        (compacted
           (Printf.sprintf
              {|{"spawn_environment_grant":{"environment_ids":["env-1"]},%s}|}
              required))
      && is_error
           (gate
              (Printf.sprintf
                 {|{"spawn_environment_grant":{"thread_id":"%s"},%s}|} uuid1
                 required)) );
    ( "spawn grant thread id must be uuid",
      is_error
        (gate
           (Printf.sprintf
              {|{"spawn_environment_grant":{"thread_id":"evil","environment_ids":["env-1"]},%s}|}
              required))
      && is_error
           (gate
              (Printf.sprintf
                 {|{"spawn_environment_grant":{"thread_id":7,"environment_ids":[]},%s}|}
                 required)) );
    ( "spawn grant environment ids strict",
      is_error
        (gate
           (Printf.sprintf
              {|{"spawn_environment_grant":{"thread_id":"%s","environment_ids":["env-1",7]},%s}|}
              uuid1 required))
      && is_error
           (gate
              (Printf.sprintf
                 {|{"spawn_environment_grant":{"thread_id":"%s","environment_ids":"env-1"},%s}|}
                 uuid1 required))
      && is_error
           (compacted
              (Printf.sprintf {|{"spawn_environment_grant":"env-1",%s}|} required)) );
    ( "spawn grant duplicate fields rejected",
      is_error
        (gate
           (Printf.sprintf
              {|{"spawn_environment_grant":{"thread_id":"%s","thread_id":"%s","environment_ids":[]},%s}|}
              uuid1 uuid1 required)) );
    (* ---- dynamic tools snapshot adversarial ---- *)
    ( "dynamic snapshot missing identity rejected",
      is_error
        (compacted
           (Printf.sprintf {|{"dynamic_tools":{"tools":[]},%s}|} required))
      && is_error
           (gate
              (Printf.sprintf
                 {|{"dynamic_tools":{"thread_id":"%s"},%s}|} uuid1 required)) );
    ( "dynamic snapshot thread uuid and tools array strict",
      is_error
        (gate
           (Printf.sprintf
              {|{"dynamic_tools":{"thread_id":"evil","tools":[]},%s}|} required))
      && is_error
           (gate
              (Printf.sprintf
                 {|{"dynamic_tools":{"thread_id":"%s","tools":{}},%s}|} uuid1
                 required)) );
    ( "dynamic tool malformed element rejected not dropped",
      is_error
        (compacted
           (Printf.sprintf
              {|{"dynamic_tools":{"thread_id":"%s","tools":[{"type":"function","description":"x","inputSchema":{}}]},%s}|}
              uuid1 required))
      && is_error
           (gate
              (Printf.sprintf
                 {|{"dynamic_tools":{"thread_id":"%s","tools":[{"type":"namespace","name":"n","description":"d","tools":[{"type":"function","name":"f"}]}]},%s}|}
                 uuid1 required)) );
    ( "dynamic tool forged type and duplicate rejected",
      is_error
        (gate
           (Printf.sprintf
              {|{"dynamic_tools":{"thread_id":"%s","tools":[{"type":"builtin","name":"f","description":"d","inputSchema":{}}]},%s}|}
              uuid1 required))
      && is_error
           (gate
              (Printf.sprintf
                 {|{"dynamic_tools":{"thread_id":"%s","tools":[{"type":"function","name":"f","name":"evil","description":"d","inputSchema":{},"deferLoading":"yes"}]},%s}|}
                 uuid1 required)) );
    (* ---- turn attribution adversarial ---- *)
    ( "turn attribution identity and agent path strict",
      is_error
        (gate
           (Printf.sprintf
              {|{"turn_attribution":{"turn_trigger":null,"parent_turn_id":null,"initiating_agent_path":null,"root_turn_id":null},%s}|}
              required))
      && is_error
           (compacted
              (Printf.sprintf
                 {|{"turn_attribution":{"turn_id":"turn-1","turn_trigger":null,"parent_turn_id":null,"initiating_agent_path":"worker","root_turn_id":null},%s}|}
                 required)) );
    ( "turn attribution required options and duplicates strict",
      is_error
        (gate
           (Printf.sprintf
              {|{"turn_attribution":{"turn_id":"turn-1"},%s}|} required))
      && is_error
           (gate
              (Printf.sprintf
                 {|{"turn_attribution":{"turn_id":"turn-1","turn_id":"evil","turn_trigger":null,"parent_turn_id":null,"initiating_agent_path":null,"root_turn_id":null},%s}|}
                 required)) );
    (* ---- previous turn settings adversarial ---- *)
    ( "previous settings missing model and required options rejected",
      is_error
        (compacted
           {|{"multi_agent_version":null,"last_started_turn_id":null,"previous_turn_settings":{"comp_hash":null,"realtime_active":null}}|})
      && is_error
           (gate
              {|{"multi_agent_version":null,"last_started_turn_id":null,"previous_turn_settings":{"model":"gpt-5","realtime_active":null}}|})
      && is_error
           (gate
              {|{"multi_agent_version":null,"last_started_turn_id":null,"previous_turn_settings":{"model":"gpt-5","comp_hash":null}}|}) );
    ( "previous settings forged cyber program rejected",
      is_error
        (gate
           {|{"multi_agent_version":null,"last_started_turn_id":null,"previous_turn_settings":{"model":"gpt-5","cyber_access_program":"daybreak_purple","comp_hash":null,"realtime_active":null}}|})
      && is_error
           (gate
              {|{"multi_agent_version":null,"last_started_turn_id":null,"previous_turn_settings":{"model":"gpt-5","cyber_access_program":7,"comp_hash":null,"realtime_active":null}}|}) );
    ( "previous settings wrong types and duplicate rejected",
      is_error
        (gate
           {|{"multi_agent_version":null,"last_started_turn_id":null,"previous_turn_settings":{"model":"gpt-5","comp_hash":7,"realtime_active":null}}|})
      && is_error
           (gate
              {|{"multi_agent_version":null,"last_started_turn_id":null,"previous_turn_settings":{"model":"gpt-5","comp_hash":null,"realtime_active":"yes"}}|})
      && is_error
           (compacted
              {|{"multi_agent_version":null,"last_started_turn_id":null,"previous_turn_settings":{"model":"gpt-5","model":"evil","comp_hash":null,"realtime_active":null}}|}) );
    ( "previous settings non object rejected",
      is_error
        (gate
           {|{"multi_agent_version":null,"last_started_turn_id":null,"previous_turn_settings":"gpt-5"}|})
      && is_error
           (gate
              (Printf.sprintf
                 {|{"dynamic_tools":{"thread_id":"%s","tools":[],"tools":[]},%s}|}
                 uuid1 required)) );
  ]

let check_count = List.length checks
