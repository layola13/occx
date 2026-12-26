(* Protocol round 78: adversarial negative probes over the
   app-server v2 exec/policy/MCP wire codecs (protocol/v2
   command_exec.rs / process.rs / permissions.rs sandbox
   policy / config.rs config-requirements + network
   requirements / mcp.rs elicitation schema, request,
   response and server status / item.rs guardian approval
   review action / turn.rs audio reference). Primary
   occurrence census is complete; rounds 75-77 closed the
   envelope, v2 payload and app-server wire, but these
   hand-written round-16 decoders were only exercised by
   positive surface semantics, so a forged wire was
   honoured: duplicate known fields first-spelling-won in
   the elicitation primitive/schema/request, audio and
   legacy sandbox-access decoders (serde derived structs
   and internally tagged variants error on duplicate
   fields -- provenance forgery), guardian execve source
   and networkAccess protocol/port were never validated,
   applyPatch files / execve argv accepted non-string
   shapes, network requirements kept wrong-typed
   Option<bool> / Option<u16> / Option<Vec<String>>
   spellings and duplicate BTreeMap domain keys verbatim,
   MCP status tools/resources and process/command-exec
   scalar fields kept wrong types, elicitation minLength
   accepted values past u32, and elicitation Option
   fields forged to null were rejected although upstream
   Option reads null as None (fail-closed). Each probe is
   a wire that necessarily violates an upstream serde
   constraint (or a control pinning an upstream default /
   degradation) and asserts interception on the main
   decode path of each codec, plus the gate sub-path.
   Controls pin upstream semantics: no deny_unknown_fields
   outside the elicitation schema family (unknown and
   duplicate-unknown fields ignored, variant-foreign
   fields dropped), Option fields absent or null are
   None, bool-default false omitted, sandbox defaults and
   the legacy fullAccess drop, the untagged audio
   reference falls through a null url to fileId and
   inline wins over fileId, the anyOf/oneOf alias, and
   terminal-size u16 bounds. Registered divergences, not
   probed as upstream-accept: inner record types beyond
   the validated scalar/vec/map shapes (McpTool rows,
   RequestPermissionProfile, ConfigRequirements vec
   element types) are carried verbatim, and duplicate
   BTreeMap property names in the elicitation schema
   keep serde map last-wins. ococ overlap registered
   only; nothing reused. *)

module J = Codex_json
module E = Codex_app_server_v2_exec_policy_mcp_codecs

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* exec/policy/mcp decoders *)
  | Gate_connected_round78

let wiring_registry =
  [
    ("check_no_duplicates in elicitation/audio/sandbox decoders",
     Reached_inside_protocol);
    ("command_exec_write_params_of_json", Reached_inside_protocol);
    ("command_exec_resize_params_of_json", Reached_inside_protocol);
    ("command_exec_output_delta_notification_of_json",
     Reached_inside_protocol);
    ("process_exited_notification_of_json", Reached_inside_protocol);
    ("sandbox_policy_of_json", Reached_inside_protocol);
    ("config_requirements_of_json", Reached_inside_protocol);
    ("elicitation_primitive_schema_of_json", Reached_inside_protocol);
    ("elicitation_schema_of_json", Reached_inside_protocol);
    ("elicitation_request_of_json", Reached_inside_protocol);
    ("elicitation_response_of_json", Reached_inside_protocol);
    ("mcp_server_status_of_json", Reached_inside_protocol);
    ("mcp_server_status_updated_notification_of_json",
     Reached_inside_protocol);
    ("guardian_approval_review_action_of_json",
     Reached_inside_protocol);
    ("network_requirements_of_json", Reached_inside_protocol);
    ("user_input_audio_of_json", Reached_inside_protocol);
    ("exec_policy_mcp_gate", Gate_connected_round78);
  ]

(* Gate sub-path: a sandbox policy off the wire is only
   honoured when it parses strictly end to end. *)
let exec_policy_mcp_gate json = E.sandbox_policy_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let checks =
  [
    (* ---- controls: upstream defaults / degradations ---- *)
    ( "valid exec, guardian, network and audio wires roundtrip",
      is_ok
        (E.command_exec_write_params_of_json
           (parse {|{"processId":"p-1","deltaBase64":"aGk="}|}))
      && is_ok
           (E.guardian_approval_review_action_of_json
              (parse
                 {|{"type":"command","source":"shell","command":"ls","cwd":"/tmp"}|}))
      && is_ok
           (E.guardian_approval_review_action_of_json
              (parse
                 {|{"type":"networkAccess","target":"example.com:443","host":"example.com","protocol":"https","port":443}|}))
      && is_ok
           (E.network_requirements_of_json
              (parse
                 {|{"enabled":true,"httpPort":8080,"domains":{"example.com":"allow"}}|}))
      && is_ok
           (E.user_input_audio_of_json
              (parse {|{"type":"audio","fileId":"file-1"}|})) );
    ( "unknown and duplicate-unknown fields ignored off deny types",
      is_ok
        (E.command_exec_write_params_of_json
           (parse {|{"processId":"p-1","futureField":1,"futureField":2}|}))
      && is_ok
           (E.guardian_approval_review_action_of_json
              (parse
                 {|{"type":"command","source":"shell","command":"ls","cwd":"/tmp","program":"ignored"}|}))
      && is_ok
           (E.network_requirements_of_json (parse {|{"futureField":1}|}))
      && is_ok
           (E.sandbox_policy_of_json
              (parse {|{"type":"dangerFullAccess","networkAccess":true}|})) );
    ( "option fields absent or null read as none",
      is_ok
        (E.elicitation_response_of_json
           (parse {|{"action":"decline","content":null,"_meta":null}|}))
      && is_ok
           (E.mcp_server_status_updated_notification_of_json
              (parse
                 {|{"threadId":null,"name":"srv","status":"ready","durationMs":null,"error":null}|}))
      && is_ok
           (E.network_requirements_of_json
              (parse {|{"enabled":null,"httpPort":null,"domains":null}|}))
      && (match E.config_requirements_of_json (parse {|{}|}) with
          | Ok normalized -> J.find "allowLocal" normalized = Some (J.Bool true)
          | Error _ -> false) );
    ( "elicitation option fields forged to null read as none",
      is_ok
        (E.elicitation_primitive_schema_of_json
           (parse
              {|{"type":"string","title":null,"minLength":null,"format":null,"default":null}|}))
      && is_ok
           (E.elicitation_primitive_schema_of_json
              (parse {|{"type":"boolean","default":null}|}))
      && is_ok
           (E.elicitation_primitive_schema_of_json
              (parse {|{"type":"number","minimum":null,"default":null}|}))
      && is_ok
           (E.elicitation_schema_of_json
              (parse
                 {|{"$schema":null,"type":"object","properties":{},"required":null}|})) );
    ( "sandbox defaults and legacy fullAccess drop",
      is_ok (E.sandbox_policy_of_json (parse {|{"type":"readOnly"}|}))
      && is_ok
           (E.sandbox_policy_of_json
              (parse
                 {|{"type":"readOnly","access":{"type":"fullAccess"}}|}))
      && is_ok
           (E.sandbox_policy_of_json (parse {|{"type":"externalSandbox"}|}))
      && is_ok
           (E.sandbox_policy_of_json (parse {|{"type":"workspaceWrite"}|}))
      && is_ok
           (E.sandbox_policy_of_json
              (parse {|{"type":"readOnly","access":null}|})) );
    ( "audio untagged fallthrough, inline wins, unknown ignored",
      is_ok
        (E.user_input_audio_of_json
           (parse {|{"type":"audio","url":null,"fileId":"file-1"}|}))
      && (match
            E.user_input_audio_of_json
              (parse
                 {|{"type":"audio","url":"https://example.com/a.wav","fileId":"file-1","durationMs":10}|})
          with
          | Ok normalized -> J.find "fileId" normalized = None
          | Error _ -> false) );
    ( "elicitation enum alias and request modes valid",
      is_ok
        (E.elicitation_primitive_schema_of_json
           (parse
              {|{"type":"array","items":{"oneOf":[{"const":"a","title":"A"}]}}|}))
      && is_ok
           (E.elicitation_request_of_json
              (parse
                 {|{"mode":"url","message":"open","url":"https://example.com","elicitationId":"e-1","_meta":{"k":1}}|}))
      && is_ok
           (E.elicitation_request_of_json
              (parse
                 {|{"mode":"form","message":"fill","requestedSchema":{"type":"object","properties":{"name":{"type":"string"}}}}|})) );
    ( "terminal size u16 bounds and bool-default omission",
      is_ok
        (E.command_exec_resize_params_of_json
           (parse {|{"processId":"p-1","size":{"rows":0,"cols":65535}}|}))
      && (match
            E.command_exec_write_params_of_json
              (parse {|{"processId":"p-1","closeStdin":false}|})
          with
          | Ok normalized -> J.find "closeStdin" normalized = None
          | Error _ -> false)
      && is_ok
           (E.mcp_server_status_of_json
              (parse
                 {|{"name":"srv","tools":{},"resources":[],"resourceTemplates":[],"authStatus":"unknown"}|})) );
    (* ---- adversarial: provenance forgery via duplicates ---- *)
    ( "duplicate elicitation primitive type, title and default rejected",
      is_error
        (E.elicitation_primitive_schema_of_json
           (parse {|{"type":"string","type":"boolean"}|}))
      && is_error
           (E.elicitation_primitive_schema_of_json
              (parse {|{"type":"string","title":"a","title":"forged"}|}))
      && is_error
           (E.elicitation_primitive_schema_of_json
              (parse
                 {|{"type":"string","default":"a","default":"forged"}|})) );
    ( "duplicate elicitation enum, const option and items rejected",
      is_error
        (E.elicitation_primitive_schema_of_json
           (parse
              {|{"type":"string","enum":["a"],"enum":["forged"]}|}))
      && is_error
           (E.elicitation_primitive_schema_of_json
              (parse
                 {|{"type":"string","oneOf":[{"const":"a","const":"forged","title":"A"}]}|}))
      && is_error
           (E.elicitation_primitive_schema_of_json
              (parse
                 {|{"type":"array","items":{"type":"string","enum":["a"]},"items":{"type":"string","enum":["forged"]}}|})) );
    ( "duplicate elicitation schema fields rejected",
      is_error
        (E.elicitation_schema_of_json
           (parse
              {|{"type":"object","type":"object","properties":{}}|}))
      && is_error
           (E.elicitation_schema_of_json
              (parse
                 {|{"type":"object","properties":{},"properties":{"x":{"type":"string"}}}|}))
      && is_error
           (E.elicitation_schema_of_json
              (parse
                 {|{"type":"object","properties":{},"required":[],"required":["x"]}|})) );
    ( "duplicate elicitation request mode and fields rejected",
      is_error
        (E.elicitation_request_of_json
           (parse
              {|{"mode":"url","mode":"form","message":"open","url":"https://example.com","elicitationId":"e-1"}|}))
      && is_error
           (E.elicitation_request_of_json
              (parse
                 {|{"mode":"url","message":"open","url":"https://example.com","url":"https://forged.example","elicitationId":"e-1"}|}))
      && is_error
           (E.elicitation_request_of_json
              (parse
                 {|{"mode":"openai/userVerification","title":"t","description":"d","challenge":"c1","challenge":"forged"}|})) );
    ( "duplicate audio type, url and fileId rejected",
      is_error
        (E.user_input_audio_of_json
           (parse
              {|{"type":"audio","type":"audio","url":"https://example.com/a.wav"}|}))
      && is_error
           (E.user_input_audio_of_json
              (parse
                 {|{"type":"audio","url":"https://example.com/a.wav","url":"https://forged.example/a.wav"}|}))
      && is_error
           (E.user_input_audio_of_json
              (parse
                 {|{"type":"audio","fileId":"file-1","fileId":"file-forged"}|})) );
    ( "duplicate legacy sandbox access type rejected",
      is_error
        (E.sandbox_policy_of_json
           (parse
              {|{"type":"readOnly","access":{"type":"fullAccess","type":"restricted"}}|}))
      && is_error
           (E.sandbox_policy_of_json
              (parse
                 {|{"type":"workspaceWrite","readOnlyAccess":{"type":"fullAccess","type":"restricted"}}|})) );
    (* ---- adversarial: forged enum / scalar shapes ---- *)
    ( "guardian execve source and network protocol forged rejected",
      is_error
        (E.guardian_approval_review_action_of_json
           (parse
              {|{"type":"execve","source":"forged","program":"ls","argv":[],"cwd":"/tmp"}|}))
      && is_error
           (E.guardian_approval_review_action_of_json
              (parse
                 {|{"type":"networkAccess","target":"h:1","host":"h","protocol":"forged","port":443}|}))
      && is_error
           (E.guardian_approval_review_action_of_json
              (parse
                 {|{"type":"networkAccess","target":"h:1","host":"h","protocol":"https","port":65536}|}))
      && is_error
           (E.guardian_approval_review_action_of_json
              (parse
                 {|{"type":"networkAccess","target":"h:1","host":"h","protocol":"https","port":"443"}|})) );
    ( "guardian argv, files and permissions shapes rejected",
      is_error
        (E.guardian_approval_review_action_of_json
           (parse
              {|{"type":"execve","source":"shell","program":"ls","argv":"-la","cwd":"/tmp"}|}))
      && is_error
           (E.guardian_approval_review_action_of_json
              (parse
                 {|{"type":"applyPatch","cwd":"/tmp","files":"/tmp/a"}|}))
      && is_error
           (E.guardian_approval_review_action_of_json
              (parse
                 {|{"type":"applyPatch","cwd":"/tmp","files":[7]}|}))
      && is_error
           (E.guardian_approval_review_action_of_json
              (parse
                 {|{"type":"requestPermissions","permissions":"all"}|})) );
    ( "network requirement scalar shapes rejected",
      is_error
        (E.network_requirements_of_json (parse {|{"enabled":"yes"}|}))
      && is_error
           (E.network_requirements_of_json (parse {|{"httpPort":65536}|}))
      && is_error
           (E.network_requirements_of_json (parse {|{"socksPort":-1}|}))
      && is_error
           (E.network_requirements_of_json
              (parse {|{"dangerouslyAllowAllUnixSockets":"yes"}|})) );
    ( "network requirement vec shapes and duplicate map keys",
      is_error
        (E.network_requirements_of_json
           (parse {|{"allowedDomains":"example.com"}|}))
      && is_error
           (E.network_requirements_of_json
              (parse {|{"deniedDomains":[7]}|}))
      && (match
            E.network_requirements_of_json
              (parse
                 {|{"domains":{"example.com":"allow","example.com":"deny"}}|})
          with
          | Ok normalized -> (
              match J.find "domains" normalized with
              | Some (J.Object entries) ->
                  entries = [ ("example.com", J.String "deny") ]
              | _ -> false)
          | Error _ -> false) );
    ( "mcp status collection shapes and duration rejected",
      is_error
        (E.mcp_server_status_of_json
           (parse
              {|{"name":"srv","tools":[],"resources":[],"resourceTemplates":[],"authStatus":"unknown"}|}))
      && is_error
           (E.mcp_server_status_of_json
              (parse
                 {|{"name":"srv","tools":{},"resources":{},"resourceTemplates":[],"authStatus":"unknown"}|}))
      && is_error
           (E.mcp_server_status_updated_notification_of_json
              (parse
                 {|{"name":"srv","status":"ready","durationMs":-1}|}))
      && is_error
           (E.mcp_server_status_updated_notification_of_json
              (parse
                 {|{"name":"srv","status":"ready","durationMs":"10"}|})) );
    ( "process exited and output delta scalar shapes rejected",
      is_error
        (E.process_exited_notification_of_json
           (parse
              {|{"processHandle":"h-1","exitCode":"0","stdout":"","stdoutCapReached":false,"stderr":"","stderrCapReached":false}|}))
      && is_error
           (E.process_exited_notification_of_json
              (parse
                 {|{"processHandle":"h-1","exitCode":0,"stdout":"","stdoutCapReached":"no","stderr":"","stderrCapReached":false}|}))
      && is_error
           (E.command_exec_output_delta_notification_of_json
              (parse
                 {|{"processId":"p-1","stream":"stdout","deltaBase64":7,"capReached":false}|}))
      && is_error
           (E.command_exec_output_delta_notification_of_json
              (parse
                 {|{"processId":"p-1","stream":"stdout","deltaBase64":"aGk=","capReached":"no"}|})) );
    ( "command exec write scalar shapes rejected",
      is_error
        (E.command_exec_write_params_of_json (parse {|{"processId":7}|}))
      && is_error
           (E.command_exec_write_params_of_json
              (parse {|{"processId":"p-1","deltaBase64":7}|}))
      && is_error
           (E.command_exec_write_params_of_json
              (parse {|{"processId":"p-1","closeStdin":"yes"}|}))
      && is_error
           (E.command_exec_write_params_of_json
              (parse {|{"processId":null}|})) );
    ( "elicitation length bounds past u32 rejected",
      is_error
        (E.elicitation_primitive_schema_of_json
           (parse {|{"type":"string","minLength":4294967296}|}))
      && is_error
           (E.elicitation_primitive_schema_of_json
              (parse {|{"type":"string","maxLength":-1}|}))
      && is_error
           (E.elicitation_primitive_schema_of_json
              (parse {|{"type":"string","minLength":1.5}|}))
      && is_ok
           (E.elicitation_primitive_schema_of_json
              (parse {|{"type":"string","minLength":4294967295}|})) );
    ( "required fields forged to null rejected",
      is_error
        (E.elicitation_request_of_json
           (parse
              {|{"mode":"url","message":null,"url":"https://example.com","elicitationId":"e-1"}|}))
      && is_error
           (E.guardian_approval_review_action_of_json
              (parse
                 {|{"type":"command","source":"shell","command":null,"cwd":"/tmp"}|}))
      && is_error
           (E.mcp_server_status_of_json
              (parse
                 {|{"name":null,"tools":{},"resources":[],"resourceTemplates":[],"authStatus":"unknown"}|}))
      && is_error
           (E.elicitation_schema_of_json
              (parse {|{"type":"object","properties":null}|})) );
    ( "non-object wires rejected by all-option structs",
      is_error (E.network_requirements_of_json (parse {|[]|}))
      && is_error (E.network_requirements_of_json J.Null)
      && is_error (E.config_requirements_of_json (parse {|"x"|}))
      && is_error (E.elicitation_primitive_schema_of_json (parse {|[]|}))
      && is_error (E.sandbox_policy_of_json (parse {|"readOnly"|})) );
    ( "config requirements allowLocal and path shapes rejected",
      is_error
        (E.config_requirements_of_json (parse {|{"allowLocal":"yes"}|}))
      && is_error
           (E.config_requirements_of_json (parse {|{"allowLocal":null}|}))
      && is_error
           (E.config_requirements_of_json (parse {|{"sqliteHome":7}|}))
      && is_error
           (E.config_requirements_of_json
              (parse {|{"allowManagedHooksOnly":"yes"}|})) );
    ( "sandbox forged bool, roots and network shapes rejected",
      is_error
        (E.sandbox_policy_of_json
           (parse {|{"type":"workspaceWrite","writableRoots":[7]}|}))
      && is_error
           (E.sandbox_policy_of_json
              (parse {|{"type":"readOnly","networkAccess":null}|}))
      && is_error
           (E.sandbox_policy_of_json
              (parse
                 {|{"type":"externalSandbox","networkAccess":true}|}))
      && is_error
           (E.sandbox_policy_of_json
              (parse
                 {|{"type":"readOnly","access":{"type":"restricted"}}|})) );
  ]

let check_count = List.length checks
