(* Completeness deepening round 47 (2026-12-25): analytics
   auxiliary-event execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as schema
   shaping — guardian_v2.rs whole (untagged kind flatten,
   kind-selected event_type, params order), mcp_runtime_
   refresh.rs whole, model_fallback.rs whole (mode/phase tag,
   skip reasons, outcomes, cyber programs, requested vs
   resolved), thread_hint.rs whole, turn_critical_path.rs whole
   (status/durations ladder, null duration fields, reasons
   skipped when empty, truncation slack), product_attribution.rs
   whole (register/evict, 16-batch cap, event thread-id arms),
   accepted_lines.rs whole (diff counting ladder, fingerprint
   hash domain, repo-hash remote choice, empty fingerprints).
   Overlap registered only: shaping from
   Codex_analytics_events_traces, Codex_analytics_statsig_otel
   and Codex_provider_analytics_events_execution_semantics;
   nothing replaced.  ococ overlap unchanged. *)

module E = Codex_analytics_events_traces
module S = Codex_analytics_statsig_otel
module A = Codex_provider_analytics_events_execution_semantics
module J = Codex_json

let registry =
  [
    "guardian v2 event fields flatten kind untagged";
    "guardian v2 classification arm fields order";
    "guardian v2 fast decision arm decision only";
    "guardian v2 event type selected by kind";
    "guardian v2 params session runtime source order";
    "guardian v2 classifier turn id shared retries";
    "mcp runtime refresh fields reasons order";
    "mcp runtime refresh params thread session order";
    "mcp runtime refresh event type pinned";
    "model fallback event type schema version one";
    "model fallback params flatten event after runtime";
    "model fallback mode offer auto wire";
    "model fallback phase evaluated skip reason null eligible";
    "model fallback phase retry started tag only";
    "model fallback phase retry finished outcome duration";
    "model fallback skip reasons thirteen wire";
    "model fallback outcomes eight wire";
    "model fallback cyber programs three wire";
    "model fallback requested resolved program split";
    "model fallback recovery id opaque shared phases";
    "thread hint status succeeded failed wire";
    "thread hint params status occurred last";
    "thread hint event type pinned";
    "critical path default disabled status";
    "critical path incomplete reasons status";
    "critical path complete durations present";
    "critical path durations none unless complete";
    "critical path null duration fields kept";
    "critical path reasons skipped when empty";
    "critical path incomplete reasons seven wire";
    "critical path duration field order fourteen";
    "critical path inference sampling compaction total";
    "critical path truncation slack six and one";
    "critical path engine subcomponents not leaf";
    "product attribution max thread products 4096";
    "product attribution register clear reregister newest";
    "product attribution evict oldest at capacity";
    "product attribution batches sixteen cap drops sku";
    "product attribution batches first appearance order";
    "product attribution event thread id arms";
    "accepted lines diff git resets hunk";
    "accepted lines hunk header lookalikes count";
    "accepted lines file headers outside hunk skipped";
    "accepted lines fingerprint hash domain separator";
    "accepted lines event fingerprints statically empty";
    "accepted lines repo hash origin else any remote";
    "accepted lines canonical fallback raw remote";
    "production agrees analytics auxiliary execution";
  ]

let registry_count = List.length registry

(* ---------- guardian_v2.rs ---------- *)

let guardian_v2_event_fields =
  [ "thread_id"; "turn_id"; "item_id"; "model"; "occurred_at_ms" ]

let guardian_v2_classification_fields =
  [ "guardian_context_mode"; "outcome"; "risk_level"; "duration_ms";
    "classifier_turn_id" ]

let guardian_v2_fast_decision_fields = [ "decision" ]
let guardian_v2_event_type = E.guardian_v2_event_type
let guardian_v2_event_request = A.guardian_v2_event_request

let guardian_v2_params_fields =
  [ "session_id"; "app_server_client"; "runtime"; "thread_source";
    "subagent_source"; "parent_thread_id" ]
  @ guardian_v2_event_fields

(* ---------- mcp_runtime_refresh.rs / thread_hint.rs ---------- *)

let mcp_runtime_refresh_event_fields =
  [ "thread_id"; "reasons"; "occurred_at_ms" ]

let mcp_runtime_refresh_params_fields =
  [ "thread_id"; "session_id"; "app_server_client"; "runtime";
    "reasons"; "occurred_at_ms"; "thread_source"; "subagent_source";
    "parent_thread_id" ]

let mcp_runtime_refresh_event_type = "codex_mcp_runtime_refresh_event"
let mcp_runtime_refresh_event_request = A.mcp_runtime_refresh_event_request

let thread_hint_status_wire = E.thread_hint_status_wire
let thread_hint_event_fields = [ "thread_id"; "status"; "occurred_at_ms" ]

let thread_hint_params_fields =
  [ "thread_id"; "session_id"; "app_server_client"; "runtime";
    "thread_source"; "subagent_source"; "parent_thread_id"; "status";
    "occurred_at_ms" ]

let thread_hint_event_type = "codex_thread_hint_status"
let thread_hint_status_event_request = A.thread_hint_status_event_request

(* ---------- model_fallback.rs ---------- *)

let model_fallback_event_type = E.model_fallback_event_type
let model_fallback_schema_version = E.model_fallback_schema_version
let model_fallback_event_fields = E.model_fallback_event_fields
let model_fallback_mode_wire = E.model_fallback_mode_wire
let model_fallback_skip_reasons = E.model_fallback_skip_reasons
let model_fallback_outcomes = E.model_fallback_outcomes

(* CyberAccessProgram (protocol turn_input.rs) snake_case. *)
let cyber_access_program_wire =
  [ ("Standard", "standard"); ("DaybreakBlue", "daybreak_blue");
    ("DaybreakRed", "daybreak_red") ]

let model_fallback_params_fields =
  [ "schema_version"; "occurred_at_ms"; "session_id";
    "app_server_client"; "runtime" ]
  @ model_fallback_event_fields

let model_fallback_phase_json = A.model_fallback_phase_json
let model_fallback_event_request = A.model_fallback_event_request

(* Evaluated with no skip reason is eligible; visibility is
   measured by the client, not this event. *)
let model_fallback_eligible skip_reason = skip_reason = None

(* ---------- turn_critical_path.rs ---------- *)

type critical_path =
  | Disabled
  | Incomplete of string list
  | Complete of (string * int option) list

let critical_path_status = function
  | Disabled -> "disabled"
  | Incomplete _ -> "incomplete"
  | Complete _ -> "complete"

let critical_path_fields = E.critical_path_fields
let critical_path_incomplete_reasons = E.critical_path_incomplete_reasons

(* Duration keys in wire order, after the status. *)
let critical_path_duration_fields =
  [ "critical_path_duration_ms"; "critical_path_inference_ms";
    "critical_path_sampling_ms";
    "critical_path_sampling_engine_ttft_ms";
    "critical_path_sampling_engine_generation_ms";
    "critical_path_compaction_ms"; "critical_path_auto_review_ms";
    "critical_path_auto_review_overhead_ms";
    "critical_path_user_wait_ms"; "critical_path_tools_ms";
    "critical_path_overhead_ms"; "critical_path_unknown_ms" ]

(* From<TurnCriticalPath>: duration fields are always present
   (null unless Complete); incomplete_reasons is skipped when
   empty, so Disabled/Complete omit it entirely. *)
let critical_path_params_json path =
  let durations =
    match path with Complete values -> values | _ -> []
  in
  let fields =
    ("critical_path_status", J.str (critical_path_status path))
    :: List.map
         (fun field ->
           ( field,
             match List.assoc_opt field durations with
             | Some (Some value) -> J.int value
             | _ -> J.null ))
         critical_path_duration_fields
  in
  let fields =
    match path with
    | Incomplete reasons ->
        fields
        @ [ ( "critical_path_incomplete_reasons",
              J.arr (List.map J.str reasons) ) ]
    | Disabled | Complete _ -> fields
  in
  J.obj fields

(* Independent millisecond truncation: the seven leaf categories
   may sum up to 6ms below duration_ms, sampling + compaction
   up to 1ms below inference_ms.  Missing capture is never a
   zero measurement. *)
let critical_path_leaf_truncation_slack_ms = 6
let critical_path_inference_truncation_slack_ms = 1

(* ---------- product_attribution.rs ---------- *)

let max_thread_products = S.analytics_max_thread_products
let max_product_batches = S.analytics_max_product_batches
let thread_products_create = S.analytics_thread_products_create
let thread_product_get = S.analytics_product_get
let thread_product_register = S.analytics_product_register
let product_event_batches = S.analytics_product_event_batches
let event_thread_id_kind = S.analytics_event_thread_id_kind

(* ---------- accepted_lines.rs ---------- *)

let accepted_line_counts_from_unified_diff =
  A.accepted_line_counts_from_unified_diff

let fingerprint_hash = A.fingerprint_hash

let accepted_line_fingerprint_event_requests =
  A.accepted_line_fingerprint_event_requests

(* Repo hash: origin remote wins, else an arbitrary other
   remote (HashMap values().next()); canonicalization failure
   falls back to the raw remote URL; no remotes is None. *)
let repo_remote_choice remotes =
  match List.assoc_opt "origin" remotes with
  | Some _ as origin -> origin
  | None -> (
      match remotes with (_, url) :: _ -> Some url | [] -> None)

let production_agrees () =
  (* Schema flatten markers for the two flattened params. *)
  (match E.event_schema_of_variant "GuardianV2" with
   | Some schema -> schema.E.flatten_fields = [ "guardian_v2" ]
   | None -> false)
  && (match E.event_schema_of_variant "ModelFallback" with
      | Some schema -> schema.E.flatten_fields = [ "event" ]
      | None -> false)
  && guardian_v2_event_type "FastDecision"
     = Some "codex_guardian_v2_fast_decision"
  && List.length model_fallback_skip_reasons = 13
  && List.length model_fallback_outcomes = 8
  && List.assoc_opt "DaybreakBlue" cyber_access_program_wire
     = Some "daybreak_blue"
  && model_fallback_eligible None
  && not (model_fallback_eligible (Some "gate_disabled"))
  (* Critical path: reasons key absent unless Incomplete,
     duration keys present as null. *)
  && (let params = critical_path_params_json Disabled in
      J.get "critical_path_incomplete_reasons" params = None
      && J.get "critical_path_duration_ms" params = Some J.null
      && J.get_string "critical_path_status" params = Some "disabled")
  && (let params =
        critical_path_params_json (Incomplete [ "missing_turn_start" ])
      in
      J.get "critical_path_incomplete_reasons" params
      = Some (J.arr [ J.str "missing_turn_start" ]))
  && (let params =
        critical_path_params_json
          (Complete [ ("critical_path_duration_ms", Some 10) ])
      in
      J.get "critical_path_duration_ms" params = Some (J.int 10)
      && J.get "critical_path_incomplete_reasons" params = None)
  (* Accepted lines: header lookalikes inside a hunk count. *)
  && accepted_line_counts_from_unified_diff
       "diff --git a/x b/x\n--- a/x\n+++ b/x\n@@ -1,2 +1,2 @@\n--- old\n+++ new\n"
     = (1, 1)
  && accepted_line_counts_from_unified_diff
       "diff --git a/x b/x\n--- /dev/null\n+++ b/x\n@@ -0,0 +1 @@\n+hi\n"
     = (1, 0)
  && String.length (fingerprint_hash ~domain:"repo" ~value:"x") = 40
  && repo_remote_choice [ ("upstream", "u"); ("origin", "o") ] = Some "o"
  && repo_remote_choice [] = None
  (* Product batches: >16 distinct products drops attribution. *)
  && (let tp = thread_products_create () in
      for i = 1 to 17 do
        thread_product_register tp
          ~thread_id:(Printf.sprintf "t%d" i)
          ~product:(Some (Printf.sprintf "p%d" i))
      done;
      let events =
        List.init 17 (fun i ->
            (i, Some (Printf.sprintf "t%d" (i + 1))))
      in
      match product_event_batches events tp with
      | [ (None, batch) ] -> List.length batch = 17
      | _ -> false)
  && event_thread_id_kind "PluginInstalled" = `None
  && event_thread_id_kind "GuardianV2" = `Required
  && registry_count = 48
