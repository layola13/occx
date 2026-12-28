(* Protocol unit-test-surface expansion (absent-wire small
   surfaces): adversarial negative probes over protocol-crate
   files that carry zero upstream #[test] cases and so sat
   outside the 399-case registry denominator
   (network_policy.rs, memory_version.rs,
   guardian_transcript.rs, mcp_approval_meta.rs,
   budget_units.rs, hooks.rs constant).  The network-policy
   payload was an untyped {decision:string; raw} pair and
   is_ask_from_decider string-compared the raw wire, so a
   forged duplicate-field / wrong-typed / out-of-range
   ask+decider provenance was honoured; the small closed
   enums had no wire codec at all (any string degraded
   silently at callers); MAX_MCP_HOOK_CONTEXT_TOKENS was
   2000 here against upstream 10_000.  Each probe is a wire
   that necessarily violates an upstream serde constraint
   (or a control pinning an upstream default/degradation)
   and asserts interception on the strict decode path plus
   the gate sub-path.  Controls pin upstream semantics: no
   deny_unknown_fields (unknown and duplicate-unknown
   fields ignored), protocol is #[serde(default)] Option
   (absent or null is None, https aliases accepted),
   host/reason/port are required-but-nullable Options,
   budget charges that are invalid or overflow leave the
   sum intact.  ococ overlap registered only; nothing
   reused. *)

module J = Codex_json
module Aux = Codex_protocol_auxiliary_types
module Residual = Codex_pubfn_residual_protocol

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* strict payload decode + is_ask *)
  | Gate_connected_absent_wire

let wiring_registry =
  [
    ("network_policy_decision_payload_of_json_result", Reached_inside_protocol);
    ("network_policy_decision_payload_is_ask_from_decider", Reached_inside_protocol);
    ("is_ask_from_decider", Reached_inside_protocol);
    ("memory_version_of_string", Reached_inside_protocol);
    ("transcript_format_of_string", Reached_inside_protocol);
    ("mcp_approval_cancellation_reason_of_string", Reached_inside_protocol);
    ("budget_units_checked_add", Reached_inside_protocol);
    ("network_policy_absent_wire_gate", Gate_connected_absent_wire);
  ]

(* Gate sub-path: a network-policy decision wire is only
   honoured as ask-from-decider provenance when it parses
   strictly end to end. *)
let network_policy_absent_wire_gate json =
  match Aux.network_policy_decision_payload_of_json_result json with
  | Ok p -> Aux.network_policy_decision_payload_is_ask_from_decider p
  | Error _ -> false

(* ---- fixtures ---- *)

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let decode text = Aux.network_policy_decision_payload_of_json_result (parse text)

let ask_decider =
  {|{"decision":"ask","source":"decider","protocol":"https","host":"example.com","reason":"policy","port":443}|}

let required_nulls =
  {|{"decision":"deny","source":"baseline_policy","host":null,"reason":null,"port":null}|}

let budget_add sum units = Aux.budget_units_checked_add sum units

let checks =
  [
    (* ---- controls: upstream defaults / degradations ---- *)
    ( "valid ask decider wire honoured on main and gate paths",
      (match decode ask_decider with
       | Ok p ->
           Aux.network_policy_decision_payload_is_ask_from_decider p
           && p.Aux.npd_port = Some 443
           && p.Aux.npd_host = Some "example.com"
       | Error _ -> false)
      && network_policy_absent_wire_gate (parse ask_decider)
      && Residual.is_ask_from_decider (parse ask_decider) );
    ( "required options nullable and protocol default absent",
      match decode required_nulls with
      | Ok p ->
          p.Aux.npd_decision = Aux.Npd_deny
          && p.Aux.npd_source = Aux.Nds_baseline_policy
          && p.Aux.npd_protocol = None && p.Aux.npd_host = None
          && p.Aux.npd_reason = None && p.Aux.npd_port = None
          && not (Aux.network_policy_decision_payload_is_ask_from_decider p)
      | Error _ -> false );
    ( "protocol https aliases and null accepted",
      List.for_all
        (fun proto ->
          match
            decode
              (Printf.sprintf
                 {|{"decision":"ask","source":"proxy_state","protocol":%s,"host":null,"reason":null,"port":0}|}
                 proto)
          with
          | Ok p -> p.Aux.npd_port = Some 0
          | Error _ -> false)
        [ {|"https"|}; {|"https_connect"|}; {|"http-connect"|}; "null" ] );
    ( "unknown and duplicate unknown fields ignored",
      match
        decode
          {|{"future":1,"future":2,"decision":"ask","source":"mode_guard","host":null,"reason":null,"port":65535}|}
      with
      | Ok p -> p.Aux.npd_port = Some 65535
      | Error _ -> false );
    ( "payload round trips through to_json",
      match decode ask_decider with
      | Ok p ->
          Aux.network_policy_decision_payload_of_json_result
            (Aux.network_policy_decision_payload_to_json p)
          = Ok p
      | Error _ -> false );
    (* ---- adversarial: forged provenance / closed enums ---- *)
    ( "duplicate decision field rejected not first wins",
      is_error
        (decode
           {|{"decision":"deny","decision":"ask","source":"decider","host":null,"reason":null,"port":null}|})
      && not
           (Residual.is_ask_from_decider
              (parse
                 {|{"decision":"ask","decision":"deny","source":"decider","host":null,"reason":null,"port":null}|})) );
    ( "duplicate source field rejected",
      is_error
        (decode
           {|{"decision":"ask","source":"baseline_policy","source":"decider","host":null,"reason":null,"port":null}|}) );
    ( "unknown decision variant rejected",
      is_error
        (decode
           {|{"decision":"allow","source":"decider","host":null,"reason":null,"port":null}|})
      && is_error
           (decode
              {|{"decision":"Ask","source":"decider","host":null,"reason":null,"port":null}|}) );
    ( "unknown source variant rejected",
      is_error
        (decode
           {|{"decision":"ask","source":"user","host":null,"reason":null,"port":null}|})
      && is_error
           (decode
              {|{"decision":"ask","source":"baselinePolicy","host":null,"reason":null,"port":null}|}) );
    ( "missing decision or source rejected",
      is_error
        (decode {|{"source":"decider","host":null,"reason":null,"port":null}|})
      && is_error
           (decode {|{"decision":"ask","host":null,"reason":null,"port":null}|}) );
    ( "wrong typed decision or source rejected",
      is_error
        (decode
           {|{"decision":1,"source":"decider","host":null,"reason":null,"port":null}|})
      && is_error
           (decode
              {|{"decision":"ask","source":null,"host":null,"reason":null,"port":null}|}) );
    ( "unknown protocol variant rejected",
      is_error
        (decode
           {|{"decision":"ask","source":"decider","protocol":"websocket","host":null,"reason":null,"port":null}|})
      && is_error
           (decode
              {|{"decision":"ask","source":"decider","protocol":443,"host":null,"reason":null,"port":null}|}) );
    ( "absent required option fields rejected",
      is_error (decode {|{"decision":"ask","source":"decider"}|})
      && is_error
           (decode
              {|{"decision":"ask","source":"decider","host":null,"reason":null}|}) );
    ( "wrong typed host or reason rejected",
      is_error
        (decode
           {|{"decision":"ask","source":"decider","host":7,"reason":null,"port":null}|})
      && is_error
           (decode
              {|{"decision":"ask","source":"decider","host":null,"reason":false,"port":null}|}) );
    ( "port outside u16 rejected",
      List.for_all
        (fun port ->
          is_error
            (decode
               (Printf.sprintf
                  {|{"decision":"ask","source":"decider","host":null,"reason":null,"port":%s}|}
                  port)))
        [ "65536"; "-1"; "443.0"; {|"443"|}; "true" ] );
    ( "non object payload rejected",
      is_error (decode {|"ask"|}) && is_error (decode "null")
      && is_error (decode "[]")
      && not (network_policy_absent_wire_gate (parse {|"ask"|})) );
    (* ---- small closed enums + constants ---- *)
    ( "memory version wire closed and default v1",
      Aux.memory_version_default = Aux.Memory_v1
      && Aux.memory_version_of_string "v1" = Ok Aux.Memory_v1
      && Aux.memory_version_of_string "v2" = Ok Aux.Memory_v2
      && Aux.memory_version_to_string Aux.Memory_v2 = "v2"
      && Aux.memory_version_dir Aux.Memory_v1 = "memories"
      && Aux.memory_version_dir Aux.Memory_v2 = "memories_v2"
      && is_error (Aux.memory_version_of_string "V1")
      && is_error (Aux.memory_version_of_string "v3")
      && is_error (Aux.memory_version_of_string "") );
    ( "transcript format wire closed and default line",
      Aux.transcript_format_default = Aux.Transcript_plain
      && Aux.transcript_format_of_string "line" = Ok Aux.Transcript_plain
      && Aux.transcript_format_of_string "json" = Ok Aux.Transcript_structured
      && Aux.transcript_format_to_string Aux.Transcript_structured = "json"
      && is_error (Aux.transcript_format_of_string "plain")
      && is_error (Aux.transcript_format_of_string "structured")
      && is_error (Aux.transcript_format_of_string "JSON") );
    ( "mcp approval cancellation reason wire closed",
      Aux.mcp_approval_cancellation_reason_of_string "user"
      = Ok Aux.Cancellation_user
      && Aux.mcp_approval_cancellation_reason_of_string "interrupted"
         = Ok Aux.Cancellation_interrupted
      && Aux.mcp_approval_cancellation_reason_of_string "non_interactive"
         = Ok Aux.Cancellation_non_interactive
      && Aux.mcp_approval_cancellation_reason_to_string
           Aux.Cancellation_non_interactive
         = "non_interactive"
      && is_error (Aux.mcp_approval_cancellation_reason_of_string "timeout")
      && is_error
           (Aux.mcp_approval_cancellation_reason_of_string "nonInteractive") );
    ( "mcp approval meta privileged keys verbatim",
      Aux.approval_kind_key = "codex_approval_kind"
      && Aux.approval_kind_browser_auth = "browser_auth"
      && Aux.approval_kind_tool_suggestion = "tool_suggestion"
      && Aux.requires_user_input_key = "codex_requires_user_input"
      && Aux.request_type_key = "codex_request_type"
      && Aux.strict_auto_review_key = "codex_strict_auto_review"
      && Aux.sensitive_action_key = "codex_sensitive_action"
      && Aux.cancellation_reason_key = "codex_approval_cancellation_reason" );
    ( "hooks mcp context token ceiling is upstream 10000",
      Aux.max_mcp_hook_context_tokens = 10_000
      && Aux.hook_timing_target = "codex_hook_timing" );
    (* ---- budget_units: invalid charges leave sum intact ---- *)
    ( "budget rejects nan infinite and negative charges",
      budget_add Aux.budget_units_sum_default Float.nan = None
      && budget_add Aux.budget_units_sum_default Float.infinity = None
      && budget_add Aux.budget_units_sum_default (-1.0) = None
      && budget_add Aux.budget_units_sum_default (-0.5) = None );
    ( "budget zero charge is identity and total reads back",
      match budget_add Aux.budget_units_sum_default 0.0 with
      | Some s -> Aux.budget_units_total s = 0.0
      | None -> false );
    ( "budget small charges after large are not dropped",
      let step sum units =
        match budget_add sum units with Some s -> s | None -> sum
      in
      let s =
        List.fold_left step Aux.budget_units_sum_default
          [ 1e16; 1.0; 1.0 ]
      in
      Aux.budget_units_total s = 10000000000000002.0 );
    ( "budget overflow charge leaves sum intact",
      let big = 1.7976931348623157e308 in
      match budget_add Aux.budget_units_sum_default big with
      | Some s -> budget_add s big = None && Aux.budget_units_total s = big
      | None -> false );
    ( "budget subnormal charge accumulates",
      match budget_add Aux.budget_units_sum_default 5e-324 with
      | Some s -> Aux.budget_units_total s = 5e-324
      | None -> false );
  ]

let check_count = List.length checks
