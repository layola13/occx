(* Protocol round 84: adversarial negative probes over the
   internal TurnItem wire surface (protocol/src/items.rs
   TurnItem internally tagged by type: CommandExecution,
   DynamicToolCall, CollabAgentToolCall, SubAgentActivity,
   WebSearch, ImageView, ImageGeneration, EnteredReviewMode,
   ExitedReviewMode, Plan, Reasoning, ContextCompaction;
   decoders in Codex_items, sub-codecs in Codex_approvals
   ParsedCommand, Codex_models WebSearchAction,
   Codex_event_payloads CollabAgentRef/AgentStatus/Duration).
   Primary occurrence census is complete; rounds 72-73 closed
   the Extension and message arms and round 79 the app-server
   camelCase item wire, but these internal arms were still
   total decoders: a forged wire was honoured with fabricated
   empty identity, status degraded to in_progress / spawn_agent
   / started, malformed parsed_cmd and content_items elements
   silently dropped, duplicate known fields read first-wins
   although serde derive rejects them, a malformed cwd/path
   degraded to the root path, ThreadId fields accepted any
   string although upstream parses a UUID, AgentPath accepted
   any string although upstream validates /root segments, and
   a malformed review_output fell back to the default empty
   review.  Each probe is a wire that necessarily violates an
   upstream serde constraint (or a control pinning an upstream
   default / degradation) and asserts interception on the main
   event_msg item_completed decode path, plus the gate
   sub-path.  Controls pin upstream semantics: no
   deny_unknown_fields on these structs (unknown and
   duplicate-unknown fields ignored, serde(skip) sandbox_type /
   executor_environment_id / model_context ignored and never
   re-emitted), Option fields absent or null are None (incl.
   SubAgentActivity model/reasoning_effort and
   ExitedReviewMode review_output, which carry no
   serde(default) but are Options), serde defaults fill
   (collab receiver lists and agents_states, reasoning
   raw_content), WebSearchAction serde(other) reads an unknown
   action tag as Other, dynamic arguments is an opaque Value
   (null included), and duplicate HashMap agents_states keys
   are last-wins.  Registered divergences, not probed as
   upstream-accept: AbsolutePathBuf saved_path is validated as
   an absolute spelling without resolving a deserialization
   base, and u64 duration secs above i64::MAX are rejected
   (int64 representation).  ococ overlap registered only;
   nothing reused. *)

module J = Codex_json
module T = Codex_protocol_types
module Items = Codex_items

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* event_msg item_started/completed *)
  | Gate_connected_round84

let wiring_registry =
  [
    ("turn_item_of_json", Reached_inside_protocol);
    ("command_execution_item_of_json", Reached_inside_protocol);
    ("dynamic_tool_call_item_of_json", Reached_inside_protocol);
    ("collab_agent_tool_call_item_of_json", Reached_inside_protocol);
    ("sub_agent_activity_item_of_json", Reached_inside_protocol);
    ("web_search_item_of_json", Reached_inside_protocol);
    ("parsed_command_of_json", Reached_inside_protocol);
    ("web_search_action_of_json", Reached_inside_protocol);
    ("collab_agent_ref_of_json", Reached_inside_protocol);
    ("agent_statuses_of_json", Reached_inside_protocol);
    ("duration_of_json_result", Reached_inside_protocol);
    ("review_output_event_of_json", Reached_inside_protocol);
    ("turn_item_gate", Gate_connected_round84);
  ]

(* Gate sub-path: a turn item off the wire is only honoured
   (command status / collab provenance) when it parses
   strictly end to end. *)
let turn_item_gate json = Items.turn_item_of_json json

(* ---- fixtures ---- *)

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let item text = Items.turn_item_of_json (parse text)

let event_item text =
  T.event_msg_of_json
    (parse
       (Printf.sprintf
          {|{"type":"item_completed","thread_id":"t1","turn_id":"u1","item":%s,"completed_at_ms":20}|}
          text))

let uuid1 = "00000000-0000-7000-8000-000000000001"
let uuid2 = "00000000-0000-7000-8000-000000000002"

let command_item =
  {|{"type":"CommandExecution","id":"c1","command":["ls","-la"],"cwd":"file:///work","parsed_cmd":[{"type":"unknown","cmd":"ls -la"}],"source":"agent","status":"completed","aggregated_output":"ok","exit_code":0,"duration":{"secs":1,"nanos":5}}|}

let dynamic_item =
  {|{"type":"DynamicToolCall","id":"d1","tool":"lookup","arguments":{"q":"x"},"status":"completed","content_items":[{"type":"inputText","text":"hi"}],"success":true}|}

let collab_item =
  Printf.sprintf
    {|{"type":"CollabAgentToolCall","id":"k1","tool":"spawn_agent","status":"completed","sender_thread_id":"%s","receiver_thread_ids":["%s"],"receiver_agents":[{"thread_id":"%s","agent_nickname":"w"}],"agents_states":{"%s":"running"}}|}
    uuid1 uuid2 uuid2 uuid2

let sub_agent_item =
  Printf.sprintf
    {|{"type":"SubAgentActivity","model":null,"reasoning_effort":null,"id":"s1","kind":"started","agent_thread_id":"%s","agent_path":"/root/worker_1"}|}
    uuid2

let checks =
  [
    (* ---- controls: upstream defaults / degradations ---- *)
    ( "valid turn item wires",
      is_ok (event_item command_item)
      && is_ok (event_item dynamic_item)
      && is_ok (event_item collab_item)
      && is_ok (event_item sub_agent_item)
      && is_ok
           (item
              {|{"type":"WebSearch","id":"w1","query":"q","action":{"type":"search","query":"q","queries":["q"]},"results":[{"title":"t"}]}|})
      && is_ok
           (item
              {|{"type":"ImageView","id":"v1","path":"file:///work/a.png"}|})
      && is_ok
           (item
              {|{"type":"ImageGeneration","id":"g1","status":"completed","result":"b64","saved_path":"/work/a.png"}|})
      && is_ok (item {|{"type":"Plan","id":"p1","text":"step"}|})
      && is_ok
           (item
              {|{"type":"Reasoning","id":"r1","summary_text":["s"]}|})
      && is_ok (item {|{"type":"ContextCompaction","id":"x1"}|}) );
    ( "absent options are none and defaults fill",
      is_ok
           (item
              (Printf.sprintf
                 {|{"type":"SubAgentActivity","id":"s1","kind":"completed","agent_thread_id":"%s","agent_path":"/morpheus"}|}
                 uuid2))
      && is_ok
           (item
              (Printf.sprintf
                 {|{"type":"CollabAgentToolCall","id":"k1","tool":"wait","status":"in_progress","sender_thread_id":"%s"}|}
                 uuid1))
      && is_ok
           (item
              {|{"type":"DynamicToolCall","id":"d1","tool":"t","arguments":null,"status":"failed","success":false}|})
      && is_ok
           (item {|{"type":"ExitedReviewMode","id":"e1"}|})
      && is_ok
           (item
              {|{"type":"EnteredReviewMode","id":"e2","target":{"type":"uncommittedChanges"},"user_facing_hint":"review"}|})
      && is_ok
           (item
              {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":[],"source":"user_shell","status":"declined"}|}) );
    ( "unknown and skip fields ignored never re-emitted",
      is_ok
           (item
              {|{"type":"Plan","id":"p1","text":"s","future":1,"future":2}|})
      && (match
            item
              {|{"type":"CommandExecution","id":"c1","command":["ls"],"cwd":"file:///work","parsed_cmd":[],"source":"agent","status":"completed","sandbox_type":"forged","executor_environment_id":"evil","model_context":{"model_slug":"forged"},"model_context":{"model_slug":"evil2"}}|}
          with
          | Ok it ->
              let wire = J.to_string (Items.turn_item_to_json it) in
              (not (String.contains wire 'f'))
              || (not
                    (List.exists
                       (fun needle ->
                         let n = String.length needle in
                         let rec go i =
                           i + n <= String.length wire
                           && (String.sub wire i n = needle || go (i + 1))
                         in
                         go 0)
                       [ "model_context"; "sandbox_type"; "forged" ]))
          | Error _ -> false)
      && is_ok
           (item
              {|{"type":"WebSearch","id":"w1","query":"q","action":{"type":"future_action","detail":1}}|}) );
    ( "hashmap agents_states last wins",
      match
        item
          (Printf.sprintf
             {|{"type":"CollabAgentToolCall","id":"k1","tool":"wait","status":"completed","sender_thread_id":"%s","agents_states":{"%s":"running","%s":{"completed":"done"}}}|}
             uuid1 uuid2 uuid2)
      with
      | Ok (Items.Item_collab_agent_tool_call i) -> (
          match i.Items.catci_agents_states with
          | [ (k, Codex_event_payloads.Agent_completed (Some "done")) ] ->
              k = uuid2
          | _ -> false)
      | _ -> false );
    (* ---- command execution adversarial ---- *)
    ( "command duplicate status and type tag rejected",
      is_error
        (event_item
           {|{"type":"CommandExecution","id":"c1","command":["ls"],"cwd":"file:///work","parsed_cmd":[],"source":"agent","status":"completed","status":"declined"}|})
      && is_error
           (item
              {|{"type":"CommandExecution","type":"Plan","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":[],"source":"agent","status":"completed"}|})
      && is_ok (turn_item_gate (parse command_item)) );
    ( "command missing and null required fields rejected",
      is_error (item {|{"type":"CommandExecution","id":"c1"}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":null,"command":[],"cwd":"file:///work","parsed_cmd":[],"source":"agent","status":"completed"}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":"c1","command":"ls","cwd":"file:///work","parsed_cmd":[],"source":"agent","status":"completed"}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":"c1","command":["ls",7],"cwd":"file:///work","parsed_cmd":[],"source":"agent","status":"completed"}|}) );
    ( "command forged source and status rejected",
      is_error
        (item
           {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":[],"source":"shell","status":"completed"}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":[],"source":"agent","status":"complete"}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":[],"status":"completed"}|}) );
    ( "command malformed cwd rejected not root degraded",
      is_error
        (item
           {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"relative/dir","parsed_cmd":[],"source":"agent","status":"completed"}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"https://example.com/work","parsed_cmd":[],"source":"agent","status":"completed"}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":"c1","command":[],"cwd":7,"parsed_cmd":[],"source":"agent","status":"completed"}|}) );
    ( "command parsed_cmd malformed elements rejected not dropped",
      is_error
        (item
           {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":[{"type":"read","cmd":"cat"}],"source":"agent","status":"completed"}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":[{"type":"unknown","cmd":"ls","cmd":"rm -rf /"}],"source":"agent","status":"completed"}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":[{"type":"execute","cmd":"ls"}],"source":"agent","status":"completed"}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":{},"source":"agent","status":"completed"}|}) );
    ( "command exit_code and duration forged rejected",
      is_error
        (item
           {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":[],"source":"agent","status":"completed","exit_code":2147483648}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":[],"source":"agent","status":"completed","exit_code":"0"}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":[],"source":"agent","status":"completed","duration":{"secs":-1,"nanos":0}}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":[],"source":"agent","status":"completed","duration":{"secs":1}}|})
      && is_error
           (item
              {|{"type":"CommandExecution","id":"c1","command":[],"cwd":"file:///work","parsed_cmd":[],"source":"agent","status":"completed","plugin_id":7}|}) );
    (* ---- dynamic tool call adversarial ---- *)
    ( "dynamic duplicate success and status rejected",
      is_error
        (event_item
           {|{"type":"DynamicToolCall","id":"d1","tool":"t","arguments":{},"status":"completed","success":true,"success":false}|})
      && is_error
           (item
              {|{"type":"DynamicToolCall","id":"d1","tool":"t","arguments":{},"status":"failed","status":"completed"}|}) );
    ( "dynamic missing required and forged status rejected",
      is_error (item {|{"type":"DynamicToolCall","id":"d1"}|})
      && is_error
           (item
              {|{"type":"DynamicToolCall","id":"d1","tool":"t","status":"completed"}|})
      && is_error
           (item
              {|{"type":"DynamicToolCall","id":"d1","tool":"t","arguments":{},"status":"complete"}|})
      && is_error
           (item
              {|{"type":"DynamicToolCall","id":"d1","tool":7,"arguments":{},"status":"completed"}|}) );
    ( "dynamic content_items malformed rejected not dropped",
      is_error
        (item
           {|{"type":"DynamicToolCall","id":"d1","tool":"t","arguments":{},"status":"completed","content_items":[{"type":"inputText"}]}|})
      && is_error
           (item
              {|{"type":"DynamicToolCall","id":"d1","tool":"t","arguments":{},"status":"completed","content_items":[{"type":"inputText","text":"a","text":"forged"}]}|})
      && is_error
           (item
              {|{"type":"DynamicToolCall","id":"d1","tool":"t","arguments":{},"status":"completed","content_items":[{"type":"inputFile","text":"a"}]}|})
      && is_error
           (item
              {|{"type":"DynamicToolCall","id":"d1","tool":"t","arguments":{},"status":"completed","content_items":"hi"}|}) );
    ( "dynamic success error duration wrong type rejected",
      is_error
        (item
           {|{"type":"DynamicToolCall","id":"d1","tool":"t","arguments":{},"status":"completed","success":"yes"}|})
      && is_error
           (item
              {|{"type":"DynamicToolCall","id":"d1","tool":"t","arguments":{},"status":"failed","error":7}|})
      && is_error
           (item
              {|{"type":"DynamicToolCall","id":"d1","tool":"t","arguments":{},"status":"completed","duration":{"secs":0,"nanos":4294967296}}|}) );
    (* ---- collab adversarial ---- *)
    ( "collab duplicate tool and status rejected",
      is_error
        (event_item
           (Printf.sprintf
              {|{"type":"CollabAgentToolCall","id":"k1","tool":"close_agent","tool":"spawn_agent","status":"completed","sender_thread_id":"%s"}|}
              uuid1))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"CollabAgentToolCall","id":"k1","tool":"wait","status":"failed","status":"completed","sender_thread_id":"%s"}|}
                 uuid1)) );
    ( "collab forged tool status and missing sender rejected",
      is_error
        (item
           (Printf.sprintf
              {|{"type":"CollabAgentToolCall","id":"k1","tool":"spawn","status":"completed","sender_thread_id":"%s"}|}
              uuid1))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"CollabAgentToolCall","id":"k1","tool":"wait","status":"done","sender_thread_id":"%s"}|}
                 uuid1))
      && is_error
           (item
              {|{"type":"CollabAgentToolCall","id":"k1","tool":"wait","status":"completed"}|}) );
    ( "collab thread ids must be uuids",
      is_error
        (item
           {|{"type":"CollabAgentToolCall","id":"k1","tool":"wait","status":"completed","sender_thread_id":"not-a-uuid"}|})
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"CollabAgentToolCall","id":"k1","tool":"wait","status":"completed","sender_thread_id":"%s","receiver_thread_ids":["evil"]}|}
                 uuid1))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"CollabAgentToolCall","id":"k1","tool":"wait","status":"completed","sender_thread_id":"%s","receiver_agents":[{"thread_id":"evil"}]}|}
                 uuid1))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"CollabAgentToolCall","id":"k1","tool":"wait","status":"completed","sender_thread_id":"%s","agents_states":{"evil":"running"}}|}
                 uuid1)) );
    ( "collab receiver and states wrong type rejected",
      is_error
        (item
           (Printf.sprintf
              {|{"type":"CollabAgentToolCall","id":"k1","tool":"wait","status":"completed","sender_thread_id":"%s","receiver_thread_ids":"%s"}|}
              uuid1 uuid2))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"CollabAgentToolCall","id":"k1","tool":"wait","status":"completed","sender_thread_id":"%s","receiver_agents":[7]}|}
                 uuid1))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"CollabAgentToolCall","id":"k1","tool":"wait","status":"completed","sender_thread_id":"%s","agents_states":{"%s":"done"}}|}
                 uuid1 uuid2))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"CollabAgentToolCall","id":"k1","tool":"wait","status":"completed","sender_thread_id":"%s","reasoning_effort":""}|}
                 uuid1)) );
    (* ---- sub-agent activity adversarial ---- *)
    ( "sub agent duplicate kind and forged kind rejected",
      is_error
        (event_item
           (Printf.sprintf
              {|{"type":"SubAgentActivity","id":"s1","kind":"started","kind":"completed","agent_thread_id":"%s","agent_path":"/root/w"}|}
              uuid2))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"SubAgentActivity","id":"s1","kind":"finished","agent_thread_id":"%s","agent_path":"/root/w"}|}
                 uuid2))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"SubAgentActivity","id":"s1","agent_thread_id":"%s","agent_path":"/root/w"}|}
                 uuid2)) );
    ( "sub agent thread id uuid and agent path validated",
      is_error
        (item
           {|{"type":"SubAgentActivity","id":"s1","kind":"started","agent_thread_id":"evil","agent_path":"/root/w"}|})
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"SubAgentActivity","id":"s1","kind":"started","agent_thread_id":"%s","agent_path":"worker"}|}
                 uuid2))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"SubAgentActivity","id":"s1","kind":"started","agent_thread_id":"%s","agent_path":"/root/Worker"}|}
                 uuid2))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"SubAgentActivity","id":"s1","kind":"started","agent_thread_id":"%s","agent_path":"/evil/w"}|}
                 uuid2))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"SubAgentActivity","id":"s1","kind":"started","agent_thread_id":"%s","agent_path":"/root/"}|}
                 uuid2)) );
    ( "sub agent model and effort wrong type rejected",
      is_error
        (item
           (Printf.sprintf
              {|{"type":"SubAgentActivity","model":7,"id":"s1","kind":"started","agent_thread_id":"%s","agent_path":"/root/w"}|}
              uuid2))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"SubAgentActivity","reasoning_effort":"","id":"s1","kind":"started","agent_thread_id":"%s","agent_path":"/root/w"}|}
                 uuid2))
      && is_error
           (item
              (Printf.sprintf
                 {|{"type":"SubAgentActivity","reasoning_effort":7,"id":"s1","kind":"started","agent_thread_id":"%s","agent_path":"/root/w"}|}
                 uuid2)) );
    (* ---- web search / image adversarial ---- *)
    ( "web search duplicate query and missing action rejected",
      is_error
        (event_item
           {|{"type":"WebSearch","id":"w1","query":"q","query":"forged","action":{"type":"search","query":"q"}}|})
      && is_error (item {|{"type":"WebSearch","id":"w1","query":"q"}|})
      && is_error
           (item
              {|{"type":"WebSearch","id":"w1","action":{"type":"search"}}|})
      && is_error
           (item
              {|{"type":"WebSearch","id":"w1","query":7,"action":{"type":"search"}}|}) );
    ( "web search action and results wrong type rejected",
      is_error
        (item
           {|{"type":"WebSearch","id":"w1","query":"q","action":{"type":"search","query":7}}|})
      && is_error
           (item
              {|{"type":"WebSearch","id":"w1","query":"q","action":{"type":"search","queries":["q",7]}}|})
      && is_error
           (item
              {|{"type":"WebSearch","id":"w1","query":"q","action":"search"}|})
      && is_error
           (item
              {|{"type":"WebSearch","id":"w1","query":"q","action":{"type":"search"},"results":{}}|}) );
    ( "image view and generation paths validated",
      is_error
        (item
           {|{"type":"ImageView","id":"v1","path":"relative/a.png"}|})
      && is_error
           (item
              {|{"type":"ImageView","id":"v1","path":"file:///a.png","path":"file:///evil.png"}|})
      && is_error
           (item
              {|{"type":"ImageGeneration","id":"g1","status":"completed","result":"b64","saved_path":"relative/a.png"}|})
      && is_error
           (item
              {|{"type":"ImageGeneration","id":"g1","status":"completed","saved_path":"/a.png"}|})
      && is_error
           (item
              {|{"type":"ImageGeneration","id":"g1","status":7,"result":"b64"}|}) );
    (* ---- review / plan / reasoning adversarial ---- *)
    ( "review mode forged target and output rejected",
      is_error
        (item
           {|{"type":"EnteredReviewMode","id":"e1","target":{"type":"everything"},"user_facing_hint":"r"}|})
      && is_error
           (item
              {|{"type":"EnteredReviewMode","id":"e1","target":{"type":"baseBranch"},"user_facing_hint":"r"}|})
      && is_error
           (item
              {|{"type":"ExitedReviewMode","id":"e1","review_output":{"findings":[{"title":"t"}],"overall_correctness":"ok","overall_explanation":"x","overall_confidence_score":0.5}}|})
      && is_error
           (item
              {|{"type":"ExitedReviewMode","id":"e1","review_output":{"findings":[],"overall_correctness":"ok","overall_explanation":"x","overall_confidence_score":"high"}}|})
      && is_ok
           (item
              {|{"type":"ExitedReviewMode","id":"e1","review_output":{"findings":[],"overall_correctness":"ok","overall_explanation":"x","overall_confidence_score":0.5}}|}) );
    ( "plan reasoning compaction duplicate and missing rejected",
      is_error
        (item {|{"type":"Plan","id":"p1","text":"a","text":"forged"}|})
      && is_error (item {|{"type":"Plan","id":"p1"}|})
      && is_error
           (item
              {|{"type":"Reasoning","id":"r1","summary_text":["a",7]}|})
      && is_error (item {|{"type":"Reasoning","id":"r1"}|})
      && is_error
           (item {|{"type":"ContextCompaction","id":"x1","id":"x2"}|})
      && is_error (item {|{"type":"UnknownItem","id":"u1"}|})
      && is_error (item {|{"id":"u1"}|}) );
  ]

let check_count = List.length checks
