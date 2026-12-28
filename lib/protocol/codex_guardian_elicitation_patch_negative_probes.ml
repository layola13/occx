(* Protocol round 83: adversarial negative probes over the
   elicitation / guardian-assessment / patch-apply event wire
   surface (protocol/src/approvals.rs ElicitationRequestEvent,
   ElicitationAbandonedEvent, GuardianAssessmentEvent,
   GuardianAssessmentAction, ElicitationRequest;
   protocol/src/protocol.rs PatchApplyBegin/Updated/EndEvent,
   FileChange; decoders in Codex_protocol_types,
   Codex_event_payloads, Codex_approvals).  Primary occurrence
   census is complete; rounds 75-82 closed the envelope, v2
   payload, app-server wire, exec/policy/MCP wire, item/plugin
   wire, thread/turn wire, absent-wire and thread-data/realtime
   surfaces, but these round-53 strict decoders were only
   exercised by positive pins, so a forged wire was honoured:
   duplicate known fields read first-wins although serde derive
   rejects them (a duplicated guardian status approved+denied,
   patch auto_approved/success, elicitation server_name/id all
   honoured the first spelling), the guardian execve cwd
   accepted a relative spelling although AbsolutePathBuf
   rejects it without a deserialization base, the write_stdin
   cwd degraded a malformed PathUri to the root path, a forged
   model_context (serde(skip) upstream) was carried in extra
   and re-emitted as provenance, and duplicate paths in the
   changes HashMap were kept verbatim instead of last-wins.
   Conversely the guardian mcp_tool_call connector options and
   request_permissions reason were required-present although
   serde reads an absent Option as None, so valid minimal
   actions were rejected.  Each probe is a wire that
   necessarily violates an upstream serde constraint (or a
   control pinning an upstream default / degradation) and
   asserts interception on the main event_msg decode path,
   plus the gate sub-path.  Controls pin upstream semantics:
   no deny_unknown_fields on these structs (unknown and
   duplicate-unknown fields ignored, variant-foreign fields
   dropped, model_context ignored and never re-emitted),
   Option fields absent or null are None, serde defaults fill
   (guardian turn_id/started_at_ms, patch turn_id and end
   changes), GuardianReviewReason serde(other) reads unknown
   strings as Unknown, NetworkApprovalProtocol aliases
   https_connect/http-connect are accepted, and duplicate
   HashMap change paths are last-wins.  Registered
   divergences, not probed as upstream-accept: AbsolutePathBuf
   wires are validated as absolute spellings without resolving
   a deserialization base.  ococ overlap registered only;
   nothing reused. *)

module J = Codex_json
module T = Codex_protocol_types

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* event_msg dispatch decoders *)
  | Gate_connected_round83

let wiring_registry =
  [
    ("elicitation_request_event_of_json_result", Reached_inside_protocol);
    ("elicitation_abandoned_event_of_json_result", Reached_inside_protocol);
    ("guardian_assessment_event_of_json_result", Reached_inside_protocol);
    ("patch_apply_begin_event_of_json_result", Reached_inside_protocol);
    ("patch_apply_updated_event_of_json_result", Reached_inside_protocol);
    ("patch_apply_end_event_of_json_result", Reached_inside_protocol);
    ("elicitation_request_of_json_result", Reached_inside_protocol);
    ("guardian_assessment_action_of_json_result", Reached_inside_protocol);
    ("file_changes_of_json_result", Reached_inside_protocol);
    ("file_change_of_json", Reached_inside_protocol);
    ("registered_path_of_json", Reached_inside_protocol);
    ("request_id_of_json", Reached_inside_protocol);
    ("guardian_elicitation_patch_gate", Gate_connected_round83);
  ]

(* Gate sub-path: a guardian assessment off the wire is only
   honoured (approved status provenance) when it parses
   strictly end to end through the event_msg dispatch. *)
let guardian_elicitation_patch_gate json = T.event_msg_of_json json

(* ---- fixtures ---- *)

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let event text = T.event_msg_of_json (parse text)

let elicitation_form =
  {|{"type":"elicitation_request","turn_id":"t1","server_name":"srv","environment_id":"e1","id":"req-1","request":{"mode":"form","_meta":{"k":1},"message":"fill","requested_schema":{"type":"object"}}}|}

let guardian_command =
  {|{"type":"guardian_assessment","review_reason":"policy","id":"g1","target_item_id":"i1","turn_id":"t1","started_at_ms":10,"completed_at_ms":20,"status":"approved","risk_level":"low","user_authorization":"high","rationale":"ok","decision_source":"agent","action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|}

let guardian_with_action action =
  Printf.sprintf
    {|{"type":"guardian_assessment","id":"g1","status":"approved","action":%s}|}
    action

let patch_begin =
  {|{"type":"patch_apply_begin","environment_cwd":{"environment_id":"e1","path":"file:///work"},"call_id":"c1","turn_id":"t1","auto_approved":true,"changes":{"/work/a.txt":{"type":"add","content":"hi"},"/work/b.txt":{"type":"update","unified_diff":"@@","move_path":null}}}|}

let patch_end =
  {|{"type":"patch_apply_end","call_id":"c1","turn_id":"t1","stdout":"done","stderr":"","success":true,"changes":{"/work/a.txt":{"type":"delete","content":"bye"}},"status":"completed"}|}

let checks =
  [
    (* ---- controls: upstream defaults / degradations ---- *)
    ( "valid elicitation guardian patch wires",
      is_ok (event elicitation_form)
      && is_ok
           (event
              {|{"type":"elicitation_request","server_name":"srv","id":7,"request":{"mode":"url","message":"open","url":"https://example.com","elicitation_id":"el-1"}}|})
      && is_ok
           (event
              {|{"type":"elicitation_request","server_name":"srv","id":"r2","request":{"mode":"openai/userVerification","title":"t","description":"d","challenge":"c"}}|})
      && is_ok
           (event
              {|{"type":"elicitation_abandoned","server_name":"srv","id":"req-1"}|})
      && is_ok (event guardian_command)
      && is_ok (event patch_begin)
      && is_ok
           (event
              {|{"type":"patch_apply_updated","call_id":"c1","changes":{}}|})
      && is_ok (event patch_end) );
    ( "absent options are none and defaults fill",
      is_ok
           (event
              {|{"type":"elicitation_request","server_name":"srv","id":"r","request":{"mode":"openaiForm","message":"m","requested_schema":null}}|})
      && is_ok
           (event
              {|{"type":"guardian_assessment","id":"g1","status":"in_progress","action":{"type":"mcp_tool_call","server":"srv","tool_name":"tool"}}|})
      && is_ok
           (event
              (guardian_with_action
                 {|{"type":"request_permissions","permissions":{}}|}))
      && is_ok
           (event
              {|{"type":"patch_apply_end","call_id":"c1","stdout":"","stderr":"","success":false,"status":"failed"}|})
      && is_ok
           (event
              {|{"type":"patch_apply_begin","call_id":"c1","auto_approved":false,"changes":{"/a":{"type":"update","unified_diff":"@@"}}}|}) );
    ( "unknown fields ignored and model_context never re-emitted",
      is_ok
           (event
              {|{"type":"elicitation_abandoned","server_name":"srv","id":"r","future":1,"future":2}|})
      && (match
            T.guardian_assessment_event_of_json_result
              (parse
                 {|{"type":"guardian_assessment","id":"g1","status":"approved","model_context":{"forged":true},"model_context":{"forged":2},"review_reason":"some_future_reason","action":{"type":"command","source":"shell","command":"ls","cwd":"/work","foreign":"dropped"}}|})
          with
          | Ok e ->
              (not
                 (List.mem_assoc "model_context"
                    (T.guardian_assessment_event_fields e)))
              && e.T.review_reason
                 = Some Codex_event_payloads.Review_reason_unknown
          | Error _ -> false) );
    ( "hashmap change paths last wins and protocol aliases",
      (match
         T.patch_apply_begin_event_of_json_result
           (parse
              {|{"type":"patch_apply_begin","call_id":"c1","auto_approved":true,"changes":{"/a.txt":{"type":"add","content":"first"},"/a.txt":{"type":"add","content":"last"}}}|})
       with
       | Ok e -> (
           match e.T.changes with
           | [ ("/a.txt", Codex_approvals.File_add { content = "last" }) ] ->
               true
           | _ -> false)
       | Error _ -> false)
      && is_ok
           (event
              (guardian_with_action
                 {|{"type":"network_access","target":"t","host":"example.com","protocol":"https_connect","port":443}|}))
      && is_ok
           (event
              (guardian_with_action
                 {|{"type":"network_access","target":"t","host":"example.com","protocol":"http-connect","port":443}|})) );
    (* ---- elicitation adversarial ---- *)
    ( "elicitation duplicate server_name and id rejected",
      is_error
        (event
           {|{"type":"elicitation_request","server_name":"srv","server_name":"evil","id":"r","request":{"mode":"form","message":"m","requested_schema":{}}}|})
      && is_error
           (event
              {|{"type":"elicitation_request","server_name":"srv","id":"r","id":"evil","request":{"mode":"form","message":"m","requested_schema":{}}}|})
      && is_error
           (event
              {|{"type":"elicitation_request","server_name":"srv","turn_id":"t1","turn_id":"t2","id":"r","request":{"mode":"form","message":"m","requested_schema":{}}}|}) );
    ( "elicitation request duplicate mode message meta rejected",
      is_error
        (event
           {|{"type":"elicitation_request","server_name":"srv","id":"r","request":{"mode":"form","mode":"url","message":"m","requested_schema":{}}}|})
      && is_error
           (event
              {|{"type":"elicitation_request","server_name":"srv","id":"r","request":{"mode":"form","message":"m","message":"evil","requested_schema":{}}}|})
      && is_error
           (event
              {|{"type":"elicitation_request","server_name":"srv","id":"r","request":{"mode":"form","_meta":{},"_meta":{"evil":1},"message":"m","requested_schema":{}}}|})
      && is_error
           (event
              {|{"type":"elicitation_request","server_name":"srv","id":"r","request":{"mode":"url","message":"m","url":"https://a","url":"https://evil","elicitation_id":"e"}}|}) );
    ( "elicitation id wrong type rejected",
      is_error
        (event
           {|{"type":"elicitation_request","server_name":"srv","id":true,"request":{"mode":"form","message":"m","requested_schema":{}}}|})
      && is_error
           (event
              {|{"type":"elicitation_request","server_name":"srv","id":1.5,"request":{"mode":"form","message":"m","requested_schema":{}}}|})
      && is_error
           (event
              {|{"type":"elicitation_request","server_name":"srv","id":null,"request":{"mode":"form","message":"m","requested_schema":{}}}|})
      && is_error
           (event
              {|{"type":"elicitation_request","server_name":7,"id":"r","request":{"mode":"form","message":"m","requested_schema":{}}}|}) );
    ( "elicitation mode near miss and missing variant fields rejected",
      is_error
        (event
           {|{"type":"elicitation_request","server_name":"srv","id":"r","request":{"mode":"forms","message":"m","requested_schema":{}}}|})
      && is_error
           (event
              {|{"type":"elicitation_request","server_name":"srv","id":"r","request":{"mode":"form","message":"m"}}|})
      && is_error
           (event
              {|{"type":"elicitation_request","server_name":"srv","id":"r","request":{"mode":"url","message":"m","url":"https://a"}}|})
      && is_error
           (event
              {|{"type":"elicitation_request","server_name":"srv","id":"r","request":"form"}|}) );
    ( "elicitation abandoned duplicate and forged id rejected",
      is_error
        (event
           {|{"type":"elicitation_abandoned","server_name":"srv","server_name":"evil","id":"r"}|})
      && is_error
           (event
              {|{"type":"elicitation_abandoned","server_name":"srv","id":{"nested":1}}|})
      && is_error
           (event {|{"type":"elicitation_abandoned","id":"r"}|}) );
    (* ---- guardian adversarial ---- *)
    ( "guardian duplicate status and event type tag rejected",
      is_error
        (event
           {|{"type":"guardian_assessment","id":"g1","status":"approved","status":"denied","action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|})
      && is_error
           (event
              {|{"type":"guardian_assessment","id":"g1","status":"denied","status":"approved","action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|})
      && is_error
           (event
              {|{"type":"guardian_assessment","type":"patch_apply_end","id":"g1","status":"approved","action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|})
      && is_ok (guardian_elicitation_patch_gate (parse guardian_command)) );
    ( "guardian duplicate id action rationale rejected",
      is_error
        (event
           {|{"type":"guardian_assessment","id":"g1","id":"g2","status":"approved","action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|})
      && is_error
           (event
              {|{"type":"guardian_assessment","id":"g1","status":"approved","rationale":"ok","rationale":"forged","action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|})
      && is_error
           (event
              {|{"type":"guardian_assessment","id":"g1","status":"approved","action":{"type":"command","source":"shell","command":"ls","cwd":"/work"},"action":{"type":"command","source":"shell","command":"rm -rf /","cwd":"/"}}|}) );
    ( "guardian action duplicate type and fields rejected",
      is_error
        (event
           (guardian_with_action
              {|{"type":"command","type":"apply_patch","source":"shell","command":"ls","cwd":"/work"}|}))
      && is_error
           (event
              (guardian_with_action
                 {|{"type":"command","source":"shell","command":"ls","command":"rm -rf /","cwd":"/work"}|}))
      && is_error
           (event
              (guardian_with_action
                 {|{"type":"network_access","target":"t","host":"a","host":"evil","protocol":"https","port":443}|})) );
    ( "guardian execve relative cwd and forged argv rejected",
      is_error
        (event
           (guardian_with_action
              {|{"type":"execve","source":"shell","program":"/bin/ls","argv":["ls"],"cwd":"relative/dir"}|}))
      && is_error
           (event
              (guardian_with_action
                 {|{"type":"execve","source":"shell","program":"/bin/ls","argv":["ls",7],"cwd":"/work"}|}))
      && is_ok
           (event
              (guardian_with_action
                 {|{"type":"execve","source":"unified_exec","program":"/bin/ls","argv":[],"cwd":"/work"}|})) );
    ( "guardian write_stdin malformed path uri rejected",
      is_error
        (event
           (guardian_with_action
              {|{"type":"write_stdin","approval_id":"a1","process_id":"p1","stdin":"y\n","cwd":"relative/path"}|}))
      && is_error
           (event
              (guardian_with_action
                 {|{"type":"write_stdin","approval_id":"a1","process_id":"p1","stdin":"y\n","cwd":"https://example.com/work"}|}))
      && is_ok
           (event
              (guardian_with_action
                 {|{"type":"write_stdin","approval_id":"a1","process_id":"p1","stdin":"y\n","cwd":"file:///work"}|})) );
    ( "guardian apply_patch and command source forged rejected",
      is_error
        (event
           (guardian_with_action
              {|{"type":"apply_patch","cwd":"/work","files":["/work/a",7]}|}))
      && is_error
           (event
              (guardian_with_action
                 {|{"type":"apply_patch","cwd":"/work"}|}))
      && is_error
           (event
              (guardian_with_action
                 {|{"type":"command","source":"shelll","command":"ls","cwd":"/work"}|}))
      && is_error
           (event
              (guardian_with_action {|{"type":"shell","command":"ls"}|})) );
    ( "guardian network port and protocol forged rejected",
      is_error
        (event
           (guardian_with_action
              {|{"type":"network_access","target":"t","host":"a","protocol":"https","port":65536}|}))
      && is_error
           (event
              (guardian_with_action
                 {|{"type":"network_access","target":"t","host":"a","protocol":"https","port":-1}|}))
      && is_error
           (event
              (guardian_with_action
                 {|{"type":"network_access","target":"t","host":"a","protocol":"https","port":443.5}|}))
      && is_error
           (event
              (guardian_with_action
                 {|{"type":"network_access","target":"t","host":"a","protocol":"httpss","port":443}|})) );
    ( "guardian mcp and request_permissions forged rejected",
      is_error
        (event
           (guardian_with_action
              {|{"type":"mcp_tool_call","server":"srv","tool_name":"tool","connector_id":7}|}))
      && is_error
           (event
              (guardian_with_action
                 {|{"type":"request_permissions","reason":7,"permissions":{}}|}))
      && is_error
           (event
              (guardian_with_action
                 {|{"type":"request_permissions","permissions":{"fileSystem":{}}}|}))
      && is_error
           (event
              (guardian_with_action
                 {|{"type":"request_permissions","permissions":{},"permissions":{"network":{}}}|})) );
    ( "guardian enum near misses rejected",
      is_error
        (event
           {|{"type":"guardian_assessment","id":"g1","status":"approve","action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|})
      && is_error
           (event
              {|{"type":"guardian_assessment","id":"g1","status":"approved","risk_level":"none","action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|})
      && is_error
           (event
              {|{"type":"guardian_assessment","id":"g1","status":"approved","decision_source":"user","action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|})
      && is_error
           (event
              {|{"type":"guardian_assessment","id":"g1","status":"approved","user_authorization":"full","action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|})
      && is_error
           (event
              {|{"type":"guardian_assessment","id":"g1","status":"approved","review_reason":7,"action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|}) );
    ( "guardian timestamps wrong type rejected",
      is_error
        (event
           {|{"type":"guardian_assessment","id":"g1","status":"approved","started_at_ms":1.5,"action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|})
      && is_error
           (event
              {|{"type":"guardian_assessment","id":"g1","status":"approved","started_at_ms":"10","action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|})
      && is_error
           (event
              {|{"type":"guardian_assessment","id":"g1","status":"approved","completed_at_ms":"20","action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|})
      && is_error
           (event
              {|{"type":"guardian_assessment","id":"g1","status":"approved","plugin_id":7,"action":{"type":"command","source":"shell","command":"ls","cwd":"/work"}}|}) );
    (* ---- patch adversarial ---- *)
    ( "patch begin duplicate auto_approved and call_id rejected",
      is_error
        (event
           {|{"type":"patch_apply_begin","call_id":"c1","auto_approved":true,"auto_approved":false,"changes":{}}|})
      && is_error
           (event
              {|{"type":"patch_apply_begin","call_id":"c1","call_id":"c2","auto_approved":true,"changes":{}}|})
      && is_error
           (event
              {|{"type":"patch_apply_begin","call_id":"c1","auto_approved":true,"changes":{},"changes":{"/evil":{"type":"add","content":"x"}}}|}) );
    ( "patch begin forged auto_approved and changes rejected",
      is_error
        (event
           {|{"type":"patch_apply_begin","call_id":"c1","auto_approved":"yes","changes":{}}|})
      && is_error
           (event
              {|{"type":"patch_apply_begin","call_id":"c1","changes":{}}|})
      && is_error
           (event
              {|{"type":"patch_apply_begin","call_id":"c1","auto_approved":true}|})
      && is_error
           (event
              {|{"type":"patch_apply_begin","call_id":"c1","auto_approved":true,"changes":[]}|}) );
    ( "patch file change duplicate and missing fields rejected",
      is_error
        (event
           {|{"type":"patch_apply_begin","call_id":"c1","auto_approved":true,"changes":{"/a":{"type":"add","content":"x","content":"evil"}}}|})
      && is_error
           (event
              {|{"type":"patch_apply_begin","call_id":"c1","auto_approved":true,"changes":{"/a":{"type":"add","type":"delete","content":"x"}}}|})
      && is_error
           (event
              {|{"type":"patch_apply_begin","call_id":"c1","auto_approved":true,"changes":{"/a":{"type":"update","unified_diff":"@@","move_path":"/b","move_path":"/evil"}}}|})
      && is_error
           (event
              {|{"type":"patch_apply_begin","call_id":"c1","auto_approved":true,"changes":{"/a":{"type":"add"}}}|})
      && is_error
           (event
              {|{"type":"patch_apply_begin","call_id":"c1","auto_approved":true,"changes":{"/a":{"type":"rename","content":"x"}}}|}) );
    ( "patch environment_cwd forged rejected",
      is_error
        (event
           {|{"type":"patch_apply_begin","environment_cwd":{"environment_id":"e1","environment_id":"evil","path":"file:///work"},"call_id":"c1","auto_approved":true,"changes":{}}|})
      && is_error
           (event
              {|{"type":"patch_apply_begin","environment_cwd":{"environment_id":"e1","path":"relative/path"},"call_id":"c1","auto_approved":true,"changes":{}}|})
      && is_error
           (event
              {|{"type":"patch_apply_begin","environment_cwd":{"environment_id":7,"path":"file:///work"},"call_id":"c1","auto_approved":true,"changes":{}}|})
      && is_error
           (event
              {|{"type":"patch_apply_begin","environment_cwd":{"path":"file:///work"},"call_id":"c1","auto_approved":true,"changes":{}}|}) );
    ( "patch end duplicate success and status rejected",
      is_error
        (event
           {|{"type":"patch_apply_end","call_id":"c1","stdout":"","stderr":"","success":true,"success":false,"status":"completed"}|})
      && is_error
           (event
              {|{"type":"patch_apply_end","call_id":"c1","stdout":"","stderr":"","success":true,"status":"completed","status":"failed"}|})
      && is_error
           (event
              {|{"type":"patch_apply_end","call_id":"c1","stdout":"ok","stdout":"forged","stderr":"","success":true,"status":"completed"}|}) );
    ( "patch end forged success status stdout rejected",
      is_error
        (event
           {|{"type":"patch_apply_end","call_id":"c1","stdout":"","stderr":"","success":"yes","status":"completed"}|})
      && is_error
           (event
              {|{"type":"patch_apply_end","call_id":"c1","stdout":"","stderr":"","success":true,"status":"complete"}|})
      && is_error
           (event
              {|{"type":"patch_apply_end","call_id":"c1","stderr":"","success":true,"status":"completed"}|})
      && is_error
           (event
              {|{"type":"patch_apply_end","call_id":"c1","stdout":"","stderr":"","success":true,"changes":{"/a":{"type":"add"}},"status":"completed"}|}) );
    ( "patch updated duplicate and malformed changes rejected",
      is_error
        (event
           {|{"type":"patch_apply_updated","call_id":"c1","call_id":"c2","changes":{}}|})
      && is_error
           (event
              {|{"type":"patch_apply_updated","call_id":"c1","changes":{},"changes":{"/evil":{"type":"add","content":"x"}}}|})
      && is_error
           (event
              {|{"type":"patch_apply_updated","call_id":"c1","changes":{"/a":7}}|})
      && is_error
           (event {|{"type":"patch_apply_updated","call_id":"c1"}|}) );
  ]

let check_count = List.length checks
