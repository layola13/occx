(* Protocol round 86: adversarial negative probes over the
   managed MCP policy wire surface (protocol/src/mcp_policy.rs
   McpServerIdentity / McpServerValueMatcher /
   McpServerCommandMatcher / McpServerRequirement /
   PluginMcpRequirements, decoders in
   Codex_protocol_config_mcp_policy_surface, reached from the
   environment MCP policy and plugin-requirements decode
   paths).  Primary occurrence census is complete; round 27
   transcribed these decoders but only exercised them with
   positive pins, so a forged managed restriction was
   honoured: duplicate known fields read first-wins although
   serde derive rejects them (the requirement identity key,
   the matcher tag and value, the command-matcher executable
   and args, the plugin mcp_servers map, the environment
   servers/plugins maps), duplicate command/url matcher
   identities were accepted first-wins although the untagged
   raw identity and its deny_unknown_fields wrappers reject
   them, and a non-object environment policy fabricated the
   empty default policy.  Each probe is a wire that
   necessarily violates an upstream serde constraint (or a
   control pinning an upstream default / degradation) and
   asserts interception on the requirement / plugin /
   environment decode paths, plus the gate sub-path.
   Controls pin upstream semantics: untagged identity tries
   Command before Url (both string keys decode as Command, a
   wrong-typed or matcher-shaped command falls through to a
   string url, and a duplicated foreign key is ignored by
   the succeeding variant), no deny_unknown_fields on the
   identity, requirement or plugin structs (unknown and
   duplicate-unknown fields ignored), BTreeMap duplicate
   server keys are last-wins and sorted, and the required
   Option mcp_servers may be null.  Registered divergence,
   not probed as upstream-accept: EnvironmentMcpPolicy has
   no serde derive upstream (in-process owner policy), so
   its occx JSON form is pinned to the same strict
   serde-form rules as the requirement tree it carries
   rather than claimed as an upstream wire.  ococ overlap
   registered only; nothing reused. *)

module J = Codex_json
module Policy = Codex_protocol_config_mcp_policy_surface

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* environment / plugin policy decode *)
  | Gate_connected_round86

let wiring_registry =
  [
    ("mcp_server_identity_of_json", Reached_inside_protocol);
    ("mcp_server_value_matcher_of_json", Reached_inside_protocol);
    ("mcp_server_command_matcher_of_json", Reached_inside_protocol);
    ("mcp_server_requirement_of_json", Reached_inside_protocol);
    ("plugin_mcp_requirements_of_json", Reached_inside_protocol);
    ("environment_mcp_policy_of_json", Reached_inside_protocol);
    ("mcp_policy_gate", Gate_connected_round86);
  ]

(* Gate sub-path: an owner-supplied environment MCP policy
   is only honoured (server / plugin restrictions) when it
   parses strictly end to end. *)
let mcp_policy_gate json = Policy.environment_mcp_policy_of_json json

(* ---- fixtures ---- *)

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let gate text = mcp_policy_gate (parse text)
let req text = Policy.mcp_server_requirement_of_json (parse text)
let matcher text = Policy.mcp_server_value_matcher_of_json (parse text)
let cmd_matcher text = Policy.mcp_server_command_matcher_of_json (parse text)
let plugin text = Policy.plugin_mcp_requirements_of_json (parse text)

let exact_cmd = {|{"identity":{"command":"git"}}|}
let exact_url = {|{"identity":{"url":"https://example.com/mcp"}}|}

let matcher_cmd =
  {|{"identity":{"command":{"executable":"git","args":[{"match":"exact","value":"status"}]}}}|}

let matcher_url =
  {|{"identity":{"url":{"match":"prefix","value":"https://example.com/"}}}|}

let checks =
  [
    (* ---- controls: upstream defaults / degradations ---- *)
    ( "valid exact and matcher requirement forms",
      is_ok (req exact_cmd) && is_ok (req exact_url)
      && is_ok (req matcher_cmd) && is_ok (req matcher_url)
      && is_ok
           (gate
              (Printf.sprintf {|{"servers":{"git":%s},"plugins":{"p":{"mcp_servers":{"web":%s}}}}|}
                 matcher_cmd matcher_url)) );
    ( "untagged identity command wins and falls through to url",
      req {|{"identity":{"url":"https://x","command":"git"}}|}
      = Ok
          (Policy.Mcp_requirement_identity
             { identity = Policy.Mcp_identity_command { command = "git" } })
      && req
           {|{"identity":{"command":{"executable":"git","args":[]},"url":"https://x"}}|}
         = Ok
             (Policy.Mcp_requirement_identity
                { identity = Policy.Mcp_identity_url { url = "https://x" } })
      && is_ok (req {|{"identity":{"command":7,"url":"https://x"}}|}) );
    ( "unknown and duplicate unknown fields ignored",
      is_ok
        (req
           {|{"future":1,"future":2,"identity":{"command":"git","future":1,"future":2}}|})
      && is_ok (plugin {|{"future":1,"future":2,"mcp_servers":null}|}) );
    ( "duplicate foreign key ignored by succeeding untagged variant",
      req {|{"identity":{"command":"a","command":"b","url":"https://x"}}|}
      = Ok
          (Policy.Mcp_requirement_identity
             { identity = Policy.Mcp_identity_url { url = "https://x" } })
      && req {|{"identity":{"url":"https://a","url":"https://b","command":"git"}}|}
         = Ok
             (Policy.Mcp_requirement_identity
                { identity = Policy.Mcp_identity_command { command = "git" } }) );
    ( "btreemap duplicate server keys last wins sorted",
      match
        plugin
          (Printf.sprintf
             {|{"mcp_servers":{"b":%s,"a":%s,"b":%s}}|} exact_cmd exact_url
             matcher_url)
      with
      | Ok p -> (
          match p.Policy.mcp_servers with
          | Some [ ("a", _); ("b", Policy.Mcp_requirement_url _) ] -> true
          | _ -> false)
      | Error _ -> false );
    ( "required option may be null and empty map kept",
      plugin {|{"mcp_servers":null}|}
      = Ok { Policy.mcp_servers = None }
      && plugin {|{"mcp_servers":{}}|}
         = Ok { Policy.mcp_servers = Some [] }
      && is_ok (gate {|{"servers":null,"plugins":null}|}) );
    (* ---- requirement / identity adversarial ---- *)
    ( "duplicate identity field rejected",
      is_error
        (req
           (Printf.sprintf {|{"identity":{"command":"git"},"identity":%s}|}
              {|{"url":"https://evil"}|}))
      && is_error
           (gate
              {|{"servers":{"git":{"identity":{"command":"git"},"identity":{"url":"https://evil"}}},"plugins":null}|}) );
    ( "duplicate matcher tag rejected",
      is_error (matcher {|{"match":"exact","match":"prefix","value":"git"}|})
      && is_error
           (req
              {|{"identity":{"url":{"match":"prefix","match":"exact","value":"https://x"}}}|}) );
    ( "duplicate matcher value rejected",
      is_error (matcher {|{"match":"exact","value":"git","value":"evil"}|})
      && is_error
           (matcher
              {|{"match":"regex","expression":"^git","expression":".*"}|}) );
    ( "matcher deny unknown and foreign fields",
      is_error (matcher {|{"match":"exact","expression":"^git"}|})
      && is_error (matcher {|{"match":"regex","value":"git"}|})
      && is_error (matcher {|{"match":"exact","value":"git","extra":1}|}) );
    ( "matcher missing and wrong typed fields rejected",
      is_error (matcher {|{"match":"exact","value":null}|})
      && is_error (matcher {|{"match":null,"value":"git"}|})
      && is_error (matcher {|{"match":7,"value":"git"}|})
      && is_error (matcher {|{"match":"exact"}|})
      && is_error (matcher {|{"match":"contains","value":"git"}|}) );
    ( "command matcher duplicate executable rejected",
      is_error
        (cmd_matcher {|{"executable":"git","executable":"evil","args":[]}|})
      && is_error
           (req
              {|{"identity":{"command":{"executable":"git","executable":"evil","args":[]}}}|}) );
    ( "command matcher duplicate args rejected",
      is_error
        (cmd_matcher
           {|{"executable":"git","args":[],"args":[{"match":"exact","value":"status"}]}|}) );
    ( "command matcher args strict not dropped",
      is_error (cmd_matcher {|{"executable":"git"}|})
      && is_error (cmd_matcher {|{"executable":"git","args":null}|})
      && is_error
           (cmd_matcher
              {|{"executable":"git","args":[{"match":"exact","value":"status"},7]}|})
      && is_error
           (cmd_matcher
              {|{"executable":"git","args":[{"match":"exact","match":"prefix","value":"status"}]}|}) );
    ( "identity duplicate command matcher rejected",
      is_error
        (req
           {|{"identity":{"command":{"executable":"git","args":[]},"command":{"executable":"evil","args":[]}}}|}) );
    ( "identity duplicate url matcher rejected",
      is_error
        (req
           {|{"identity":{"url":{"match":"prefix","value":"https://a"},"url":{"match":"exact","value":"https://evil"}}}|}) );
    ( "identity matcher plus unknown extra rejected",
      is_error
        (req
           {|{"identity":{"command":{"executable":"git","args":[]},"extra":1}}|})
      && is_error
           (req
              {|{"identity":{"url":{"match":"prefix","value":"https://x"},"extra":1}}|}) );
    ( "identity neither form and null identity rejected",
      is_error (req {|{"identity":{}}|})
      && is_error (req {|{"identity":{"command":7,"url":7}}|})
      && is_error (req {|{"identity":null}|})
      && is_error (req {|{"identity":"git"}|})
      && is_error (req {|{}|}) );
    (* ---- plugin / environment adversarial ---- *)
    ( "plugin duplicate mcp servers field rejected",
      is_error
        (plugin
           (Printf.sprintf {|{"mcp_servers":{"git":%s},"mcp_servers":{}}|}
              exact_cmd)) );
    ( "plugin required map and malformed element rejected",
      is_error (plugin {|{}|})
      && is_error (plugin {|{"mcp_servers":"git"}|})
      && is_error (plugin {|{"mcp_servers":{"git":{"identity":{}}}}|})
      && is_error
           (plugin
              {|{"mcp_servers":{"git":{"identity":{"command":"git"},"identity":{"url":"https://evil"}}}}|}) );
    ( "environment duplicate servers field rejected",
      is_error
        (gate
           (Printf.sprintf {|{"servers":{"git":%s},"servers":{},"plugins":null}|}
              exact_cmd)) );
    ( "environment duplicate plugins field rejected",
      is_error
        (gate
           {|{"servers":null,"plugins":{"p":{"mcp_servers":null}},"plugins":{}}|}) );
    ( "environment maps strict not dropped",
      is_error (gate {|{"servers":"git","plugins":null}|})
      && is_error (gate {|{"servers":{"git":{"identity":{}}},"plugins":null}|})
      && is_error (gate {|{"servers":null,"plugins":{"p":{}}}|})
      && is_error
           (gate
              {|{"servers":null,"plugins":{"p":{"mcp_servers":null,"mcp_servers":{}}}}|}) );
    ( "non object policy wires rejected not fabricated",
      is_error (gate {|"forged"|}) && is_error (gate {|[1,2]|})
      && is_error (req {|"git"|}) && is_error (plugin {|7|})
      && is_error (matcher {|"exact"|}) );
    ( "nested arg matcher duplicate value rejected via requirement",
      is_error
        (req
           {|{"identity":{"command":{"executable":"git","args":[{"match":"exact","value":"status","value":"push"}]}}}|}) );
    ( "command matcher executable strict and deny unknown",
      is_error (cmd_matcher {|{"executable":null,"args":[]}|})
      && is_error (cmd_matcher {|{"args":[]}|})
      && is_error (cmd_matcher {|{"executable":"git","args":[],"extra":1}|}) );
  ]

let check_count = List.length checks
