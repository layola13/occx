(* Protocol round 76: adversarial negative probes over the
   app-server v2 wire codecs (app-server-protocol protocol/v2
   thread.rs / thread_data.rs / command_exec.rs / fs.rs /
   permissions.rs / config.rs structs: Turn, ThreadTurnsListParams,
   ThreadItemsListParams + untagged cursor, Thread background
   terminals, ThreadResumeParams, ThreadListParams, CommandExec /
   ProcessSpawn params, Fs params + FsChangedNotification,
   command/permissions approval params+response, managed-hooks
   requirements, MCP oauth login + external-agent-config detect /
   migration responses). Primary occurrence census is complete;
   round 75 closed the JSON-RPC envelope, but the v2 payload
   codecs (round 15) were only exercised by positive surface
   semantics, so a forged v2 wire was honoured: duplicate known
   fields first-spelling-won (serde derived structs error on
   duplicate fields), required fields forged to null were kept
   (threadId / status / command / fs path null still decoded,
   the absolute-path validator treating null as absent),
   bool-default and vec fields accepted wrong types, and
   serde-default vec / enum / string fields accepted null or
   wrong-typed spellings a derived Deserialize rejects. Each
   probe is a wire that necessarily violates an upstream serde
   constraint (or a control pinning an upstream default /
   degradation) and asserts interception on the main decode
   path of each codec, plus the gate sub-path. Controls pin
   upstream semantics: no deny_unknown_fields on these structs
   (unknown and duplicate-unknown fields ignored), Option
   fields absent or null are None, bool-default false is
   omitted, double-option limits distinguish omitted / null /
   value, default-Option fields (loginId, environmentId,
   itemsRevision) may be absent or null, the untagged items
   cursor accepts an opaque string or the item anchor, the
   thread-list cwd filter accepts one or many, and an empty
   resume path reads as None. Registered divergences, not
   probed as upstream-accept: required / optional inner types
   beyond null / bool / vec / default shape are not modelled
   by the field specs (e.g. a numeric threadId or a string
   limit still decodes), and Thread is Serialize-only upstream
   so its duplicate-environments probe pins the typed-wire
   normalization, not an upstream Deserialize. ococ overlap
   registered only; nothing reused. *)

module J = Codex_json
module W = Codex_app_server_v2_wire_codecs

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* v2 codec decoders *)
  | Gate_connected_round76

let wiring_registry =
  [
    ("normalize_specs duplicate/null/bool/vec/default checks",
     Reached_inside_protocol);
    ("thread_of_json duplicate environments check",
     Reached_inside_protocol);
    ("thread_items_list_cursor_of_json duplicate anchor check",
     Reached_inside_protocol);
    ("turn_of_json", Reached_inside_protocol);
    ("thread_turns_list_params_of_json", Reached_inside_protocol);
    ("thread_items_list_params_of_json", Reached_inside_protocol);
    ("thread_background_terminals_list_response_of_json",
     Reached_inside_protocol);
    ("command_exec_params_of_json", Reached_inside_protocol);
    ("process_spawn_params_of_json", Reached_inside_protocol);
    ("fs_read_file_params_of_json", Reached_inside_protocol);
    ("fs_copy_params_of_json", Reached_inside_protocol);
    ("fs_changed_notification_of_json", Reached_inside_protocol);
    ("permissions_request_approval_response_of_json",
     Reached_inside_protocol);
    ("command_execution_request_approval_params_of_json",
     Reached_inside_protocol);
    ("managed_hooks_requirements_of_json", Reached_inside_protocol);
    ("external_agent_config_detect_response_of_json",
     Reached_inside_protocol);
    ("external_agent_config_migration_item_of_json",
     Reached_inside_protocol);
    ("app_server_v2_wire_gate", Gate_connected_round76);
  ]

(* Gate sub-path: a command/exec params wire off the wire is
   only honoured when it parses strictly end to end. *)
let app_server_v2_wire_gate json = W.command_exec_params_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let field json key =
  match J.find key json with Some value -> value | None -> J.Null

let ok_json = function Ok value -> value | Error _ -> J.Null

let turn_json =
  parse
    {|{"id":"turn_123","items":[],"status":"completed","error":null,"startedAt":null,"completedAt":null,"durationMs":null}|}

let turns_params_json =
  parse
    {|{"threadId":"thr_123","cursor":null,"limit":25,"sortDirection":"desc","itemsView":"notLoaded"}|}

let thread_json =
  parse
    {|{"id":"thr_123","environments":[],"extra":null,"sessionId":"thr_123","forkedFromId":null,"attachedToThreadId":null,"parentThreadId":null,"preview":"","ephemeral":false,"section":null,"sectionEnteredAt":null,"projectId":null,"historyMode":"legacy","modelProvider":"openai","model":null,"reasoningEffort":null,"createdAt":1,"updatedAt":1,"recencyAt":null,"status":{"type":"idle"},"path":null,"cwd":"/tmp","cliVersion":"0.0.0","originator":null,"source":"exec","canAcceptDirectInput":null,"threadSource":null,"agentNickname":null,"agentRole":null,"gitInfo":null,"name":null,"daybreakEnabled":null,"daybreakProgramPropagationEnrolled":null,"turns":[]}|}

let hooks_json =
  parse
    {|{"managedDir":null,"windowsManagedDir":null,"PreToolUse":[],"PermissionRequest":[],"PostToolUse":[],"PreCompact":[],"PostCompact":[],"SessionStart":[],"UserPromptSubmit":[],"SubagentStart":[],"SubagentStop":[],"Stop":[]}|}

let checks =
  [
    (* ---- controls: upstream defaults / degradations ---- *)
    ( "valid turn defaults itemsView and roundtrips",
      let parsed = ok_json (W.turn_of_json turn_json) in
      field parsed "itemsView" = J.String "full"
      && field parsed "clientTurnId" = J.Null
      && is_ok (W.turn_to_json parsed) );
    ( "unknown and duplicate-unknown fields ignored",
      is_ok
        (W.thread_turns_list_params_of_json
           (parse
              {|{"threadId":"thr_123","futureField":1,"futureField":2}|})) );
    ( "option absent or null, bool-default false omitted",
      let parsed =
        ok_json
          (W.thread_turns_list_params_of_json
             (parse {|{"threadId":"thr_123","deferImages":false}|}))
      in
      field parsed "cursor" = J.Null
      && J.find "deferImages" parsed = None
      && is_ok
           (W.thread_turns_list_params_of_json
              (parse {|{"threadId":"thr_123","deferImages":true}|})) );
    ( "double-option spawn limits omitted vs null vs value",
      let base = {|"command":["ls"],"processHandle":"h1","cwd":"/tmp"|} in
      let omitted =
        ok_json (W.process_spawn_params_of_json (parse ("{" ^ base ^ "}")))
      in
      let nulled =
        ok_json
          (W.process_spawn_params_of_json
             (parse ("{" ^ base ^ {|,"outputBytesCap":null}|})))
      in
      let valued =
        ok_json
          (W.process_spawn_params_of_json
             (parse ("{" ^ base ^ {|,"outputBytesCap":1024}|})))
      in
      J.find "outputBytesCap" omitted = None
      && field nulled "outputBytesCap" = J.Null
      && field valued "outputBytesCap" = J.int 1024 );
    ( "default-option fields absent or null, default vec fills",
      is_ok
        (W.mcp_server_oauth_login_response_of_json
           (parse {|{"authorizationUrl":"https://example.com/a"}|}))
      && is_ok
           (W.mcp_server_oauth_login_response_of_json
              (parse
                 {|{"authorizationUrl":"https://example.com/a","loginId":null}|}))
      && field
           (ok_json
              (W.external_agent_config_detect_response_of_json
                 (parse {|{"items":[]}|})))
           "connectors"
         = J.Array [] );
    ( "items cursor opaque string and item anchor valid",
      is_ok
        (W.thread_items_list_params_of_json
           (parse {|{"threadId":"thr_123","cursor":"cursor_1"}|}))
      && is_ok
           (W.thread_items_list_params_of_json
              (parse
                 {|{"threadId":"thr_123","cursor":{"type":"item","itemId":"item-1"}}|}))
      && is_error
           (W.thread_items_list_params_of_json
              (parse
                 {|{"threadId":"thr_123","cursor":{"type":"other","itemId":"item-1"}}|})) );
    ( "thread list cwd one or many, section double-option null",
      is_ok (W.thread_list_params_of_json (parse {|{"cwd":"/tmp"}|}))
      && is_ok
           (W.thread_list_params_of_json
              (parse {|{"cwd":["/tmp","/var"],"sectionId":null}|}))
      && is_error
           (W.thread_list_params_of_json (parse {|{"cwd":[1]}|})) );
    ( "empty resume path reads as none, serviceTier omitted",
      let parsed =
        ok_json
          (W.thread_resume_params_of_json
             (parse {|{"threadId":"thr_123","path":""}|}))
      in
      field parsed "path" = J.Null
      && J.find "serviceTier" parsed = None );
    (* ---- adversarial: duplicate known fields ---- *)
    ( "duplicate threadId in turns list params rejected",
      is_error
        (W.thread_turns_list_params_of_json
           (parse {|{"threadId":"thr_123","threadId":"thr_forged"}|})) );
    ( "duplicate turn id rejected",
      is_error
        (W.turn_of_json
           (parse
              {|{"id":"turn_123","id":"turn_forged","items":[],"status":"completed"}|})) );
    ( "duplicate nested size rows in command exec rejected",
      is_error
        (W.command_exec_params_of_json
           (parse
              {|{"command":["ls"],"size":{"rows":24,"rows":1,"cols":80}}|})) );
    ( "duplicate field inside array element rejected",
      is_error
        (W.thread_background_terminals_list_response_of_json
           (parse
              {|{"data":[{"itemId":"item_1","itemId":"item_forged","processId":"42","command":"run","cwd":"/tmp"}],"nextCursor":null}|})) );
    ( "duplicate environments in thread rejected",
      is_error
        (W.thread_of_json
           (match thread_json with
            | J.Object fields ->
                J.Object (fields @ [ ("environments", J.Array []) ])
            | other -> other)) );
    ( "duplicate cursor anchor itemId rejected",
      is_error
        (W.thread_items_list_params_of_json
           (parse
              {|{"threadId":"thr_123","cursor":{"type":"item","itemId":"item-1","itemId":"item-forged"}}|})) );
    (* ---- adversarial: required fields forged to null ---- *)
    ( "null threadId in turns list params rejected",
      is_error
        (W.thread_turns_list_params_of_json (parse {|{"threadId":null}|})) );
    ( "null turn status and items rejected",
      is_error
        (W.turn_of_json
           (parse {|{"id":"turn_123","items":[],"status":null}|}))
      && is_error
           (W.turn_of_json
              (parse {|{"id":"turn_123","items":null,"status":"completed"}|})) );
    ( "null fs path rejected despite absolute-path validator",
      is_error (W.fs_read_file_params_of_json (parse {|{"path":null}|}))
      && is_error
           (W.fs_write_file_params_of_json
              (parse {|{"path":"/tmp/x","dataBase64":null}|})) );
    ( "null command in command exec and spawn rejected",
      is_error (W.command_exec_params_of_json (parse {|{"command":null}|}))
      && is_error
           (W.process_spawn_params_of_json
              (parse
                 {|{"command":["ls"],"processHandle":"h1","cwd":null}|})) );
    ( "null required vec and string in hooks and oauth rejected",
      is_error
        (W.managed_hooks_requirements_of_json
           (parse
              {|{"PreToolUse":null,"PermissionRequest":[],"PostToolUse":[],"PreCompact":[],"PostCompact":[],"SessionStart":[],"UserPromptSubmit":[],"SubagentStart":[],"SubagentStop":[],"Stop":[]}|}))
      && is_error
           (W.mcp_server_oauth_login_response_of_json
              (parse {|{"authorizationUrl":null}|}))
      && is_ok (W.managed_hooks_requirements_of_json hooks_json) );
    ( "null changedPaths and nested size rows rejected",
      is_error
        (W.fs_changed_notification_of_json
           (parse {|{"watchId":"w1","changedPaths":null}|}))
      && is_error
           (W.command_exec_params_of_json
              (parse
                 {|{"command":["ls"],"size":{"rows":null,"cols":80}}|})) );
    (* ---- adversarial: wrong-typed bool / vec fields ---- *)
    ( "string deferImages rejected",
      is_error
        (W.thread_turns_list_params_of_json
           (parse {|{"threadId":"thr_123","deferImages":"yes"}|})) );
    ( "numeric tty and string recursive rejected",
      is_error
        (W.command_exec_params_of_json
           (parse {|{"command":["ls"],"tty":1}|}))
      && is_error
           (W.fs_copy_params_of_json
              (parse
                 {|{"sourcePath":"/tmp/a","destinationPath":"/tmp/b","recursive":"true"}|})) );
    ( "string memory vec in migration details rejected",
      is_error
        (W.external_agent_config_migration_item_of_json
           (parse
              {|{"itemType":"MEMORY","description":"d","details":{"memory":"x"}}|}))
      && is_ok
           (W.external_agent_config_migration_item_of_json
              (parse
                 {|{"itemType":"MEMORY","description":"d","details":{"memory":[]}}|})) );
    (* ---- adversarial: serde-default fields forged ---- *)
    ( "null or wrong-typed default vec connectors rejected",
      is_error
        (W.external_agent_config_detect_response_of_json
           (parse {|{"items":[],"connectors":null}|}))
      && is_error
           (W.external_agent_config_detect_response_of_json
              (parse {|{"items":[],"connectors":"x"}|}))
      && is_error
           (W.managed_hooks_requirements_of_json
              (match hooks_json with
               | J.Object fields ->
                   J.Object (fields @ [ ("Interrupt", J.Null) ])
               | other -> other)) );
    ( "null default enum itemsView and scope rejected",
      is_error
        (W.turn_of_json
           (parse
              {|{"id":"turn_123","items":[],"status":"completed","itemsView":null}|}))
      && is_error
           (W.permissions_request_approval_response_of_json
              (parse {|{"permissions":{},"scope":null}|}))
      && is_ok
           (W.permissions_request_approval_response_of_json
              (parse {|{"permissions":{}}|})) );
    ( "null or wrong-typed default kind and historyMode rejected",
      is_error
        (W.command_execution_request_approval_params_of_json
           (parse
              {|{"kind":null,"threadId":"thr_123","turnId":"turn_1","itemId":"item_1","startedAtMs":1}|}))
      && is_error
           (W.command_execution_request_approval_params_of_json
              (parse
                 {|{"kind":1,"threadId":"thr_123","turnId":"turn_1","itemId":"item_1","startedAtMs":1}|}))
      && is_ok
           (W.command_execution_request_approval_params_of_json
              (parse
                 {|{"threadId":"thr_123","turnId":"turn_1","itemId":"item_1","startedAtMs":1}|})) );
  ]

let check_count = List.length checks
