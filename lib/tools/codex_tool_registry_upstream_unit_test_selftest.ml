(* Upstream unit-test surface, fourteenth round (tools
   line): core/src/tools/registry_tests.rs identity /
   reserved-name / readiness / hook-payload clusters (16
   named cases counting test_case expansions) truly run
   semantic 1:1 against the production bodies in
   codex_registry.ml (register_external / prepend_trusted /
   tool / remove / first_collision / tool_exposure /
   supports_parallel_tool_calls / dispatch_any_with_state /
   pre_tool_use_payload / post_tool_use_payload /
   with_updated_hook_input / function_hook_tool_name) and
   the assembly hook wiring that consumes them.  Lion
   classification per cluster is registered in
   DIFFERENTIAL_SCAN_VERDICTS.md.  Assertions are
   upstream-verbatim; a failure means the production body
   deviates, not the assertion.  Session/turn construction
   enters through seams: the post-hook matcher is the
   has_post_tool_use_match predicate the session hook
   engine supplies upstream, and handler overrides
   (code-mode wait, write_stdin) are the runtime override
   fields those handlers set in production. *)

module Registry = Codex_tools.Codex_registry
module Spec = Codex_tools.Codex_tool_spec
module Json = Codex_tools.Codex_json

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let fn_spec name : Spec.tool_spec =
  Spec.Function
    {
      Spec.name;
      description = "Test tool.";
      strict = false;
      defer_loading = None;
      parameters = Spec.empty_schema;
      output_schema = None;
    }

(* registry_tests.rs TestHandler *)
let handler tool_name : Registry.handler =
  {
    Registry.tool_name;
    spec = fn_spec tool_name.Spec.name;
    supports_parallel_tool_calls = false;
    handle =
      (fun _ -> Ok (Registry.tool_output_of_text "ok" (Some true)));
  }

let runtime tool_name = Registry.make_runtime (handler tool_name)

let from_tools runtimes =
  let registry = Registry.create_registry () in
  List.iter (Registry.register_runtime_trusted registry) runtimes;
  registry

let invocation ?(call_id = "call-1") ?(arguments = "{}") tool_name :
    Registry.invocation =
  {
    Registry.call_id;
    tool_name;
    payload = Registry.Function_payload { arguments };
    source = Registry.Direct_source;
  }

(* registry_tests.rs handler_normalizes_only_the_default_namespace *)
let () =
  let namespace = "mcp__codex_apps__gmail" in
  let tool_name = "gmail_get_recent_emails" in
  let plain_name = Spec.plain tool_name in
  let namespaced_name = Spec.namespaced namespace tool_name in
  let plain_handler = runtime plain_name in
  let namespaced_handler = runtime namespaced_name in
  let registry = from_tools [ plain_handler; namespaced_handler ] in
  let plain = Registry.registered_tool registry plain_name in
  let default_namespaced =
    Registry.registered_tool registry
      (Spec.namespaced Spec.default_function_namespace tool_name)
  in
  let empty_namespaced =
    Registry.registered_tool registry (Spec.namespaced "" tool_name)
  in
  let namespaced = Registry.registered_tool registry namespaced_name in
  let missing_namespaced =
    Registry.registered_tool registry
      (Spec.namespaced "mcp__codex_apps__calendar" tool_name)
  in
  check "handler_normalizes plain is_some" (plain <> None);
  check "handler_normalizes namespaced is_some" (namespaced <> None);
  check "handler_normalizes missing is_none" (missing_namespaced = None);
  check "handler_normalizes plain identity"
    (match plain with Some h -> h == plain_handler | None -> false);
  check "handler_normalizes default identity"
    (match default_namespaced with
     | Some h -> h == plain_handler
     | None -> false);
  check "handler_normalizes empty identity"
    (match empty_namespaced with
     | Some h -> h == plain_handler
     | None -> false);
  check "handler_normalizes namespaced identity"
    (match namespaced with
     | Some h -> h == namespaced_handler
     | None -> false)

(* registry_tests.rs registry_rejects_default_namespace_alias_collisions *)
let () =
  let plain_name = Spec.plain "lookup" in
  let namespaced_name =
    Spec.namespaced Spec.default_function_namespace "lookup"
  in
  List.iter
    (fun (first_name, duplicate_name) ->
      let winner = runtime first_name in
      let registry = from_tools [ winner ] in
      check "alias_collision external refused"
        (not
           (Registry.register_runtime_external registry
              (runtime duplicate_name)));
      check "alias_collision winner kept"
        (match Registry.registered_tool registry duplicate_name with
         | Some h -> h == winner
         | None -> false);
      check "alias_collision exposure direct"
        (Registry.tool_exposure registry duplicate_name
        = Some Registry.Direct);
      check "alias_collision parallel false"
        (Registry.supports_parallel_tool_calls registry duplicate_name
        = Some false);
      check "alias_collision remove winner"
        (match Registry.remove registry duplicate_name with
         | Some h -> h == winner.Registry.handler
         | None -> false);
      check "alias_collision gone after remove"
        (Registry.registered_tool registry first_name = None))
    [ (plain_name, namespaced_name); (namespaced_name, plain_name) ]

(* registry_tests.rs
   registry_preserves_external_winners_and_trusted_synthetic_order *)
let () =
  let first_name = Spec.plain "first" in
  let second_name = Spec.plain "second" in
  let synthetic_name = Spec.plain "synthetic" in
  let first_handler = runtime first_name in
  let registry = from_tools [ first_handler ] in
  check "preserves_winners duplicate external refused"
    (not (Registry.register_runtime_external registry (runtime first_name)));
  check "preserves_winners first_collision canonical"
    (Registry.first_collision registry
    = Some (Spec.with_default_namespace first_name));
  check "preserves_winners second external accepted"
    (Registry.register_runtime_external registry (runtime second_name));
  Registry.prepend_trusted registry (handler synthetic_name);
  check "preserves_winners entry order"
    (List.map
       (fun r -> r.Registry.handler.Registry.tool_name)
       (Registry.entries registry)
    = [ synthetic_name; first_name; second_name ]);
  check "preserves_winners remove first identity"
    (match Registry.remove registry first_name with
     | Some h -> h == first_handler.Registry.handler
     | None -> false)

(* registry_tests.rs
   reserved_command_tools_reject_external_runtimes_without_a_builtin *)
let () =
  let registry = Registry.create_registry () in
  List.iter
    (fun reserved_name ->
      let tool_name = Spec.plain reserved_name in
      let namespaced_tool_name = Spec.namespaced "client" reserved_name in
      check "reserved external refused"
        (not (Registry.register_runtime_external registry (runtime tool_name)));
      check "reserved external_with_exposure refused"
        (not
           (Registry.register_external_with_exposure registry
              (handler tool_name) Registry.Direct));
      check "reserved default-namespaced refused"
        (not
           (Registry.register_runtime_external registry
              (runtime
                 (Spec.namespaced Spec.default_function_namespace
                    reserved_name))));
      check "reserved not registered"
        (Registry.registered_tool registry tool_name = None);
      check "reserved no collision recorded"
        (Registry.first_collision registry = None);
      let namespaced_handler = runtime namespaced_tool_name in
      check "reserved client-namespaced accepted"
        (Registry.register_runtime_external registry namespaced_handler);
      check "reserved client-namespaced identity"
        (match Registry.registered_tool registry namespaced_tool_name with
         | Some h -> h == namespaced_handler
         | None -> false))
    [ "exec_command"; "shell_command" ]

(* registry_tests.rs
   external_tool_named_like_async_send_does_not_record_a_delivery *)
let () =
  let name = Spec.namespaced "message_user" "send_message_to_user_async" in
  let registry = Registry.create_registry () in
  check "external_async_send registered"
    (Registry.register_runtime_external registry (runtime name));
  let state = Registry.create_call_state () in
  let result =
    Registry.dispatch_any_with_state registry
      Registry.default_dispatch_hooks (Some state)
      (invocation ~call_id:"external"
         ~arguments:"{\"message\":\"May I publish?\"}" name)
  in
  check "external_async_send succeeds"
    (match result with
     | Ok r -> Registry.success_for_logging r.Registry.output
     | Error _ -> false);
  check "external_async_send no delivery recorded"
    (state.Registry.delivered_assistant_message = None)

(* registry_tests.rs
   registry_records_reserved_exec_command_when_a_matching_tool_exists *)
let () =
  let tool_name = Spec.plain "exec_command" in
  let registry = from_tools [ runtime tool_name ] in
  check "records_reserved external refused"
    (not (Registry.register_runtime_external registry (runtime tool_name)));
  check "records_reserved collision canonical"
    (Registry.first_collision registry
    = Some (Spec.with_default_namespace tool_name))

(* registry_tests.rs registry_allows_identical_names_in_different_namespaces *)
let () =
  let registry =
    from_tools [ runtime (Spec.namespaced "first" "lookup") ]
  in
  check "identical_names other namespace accepted"
    (Registry.register_runtime_external registry
       (runtime (Spec.namespaced "second" "lookup")));
  check "identical_names no collision"
    (Registry.first_collision registry = None)

(* registry_tests.rs readiness_selects_exact_tool_with_registry_owned_exposure *)
let () =
  let plain_name = Spec.plain "echo" in
  let namespaced_name = Spec.namespaced "mcp__server__" "echo" in
  check "readiness default handler has no wait"
    ((runtime plain_name).Registry.wait_until_ready = None);
  let plain_waits = ref 0 in
  let namespaced_waits = ref 0 in
  let plain_handler =
    Registry.make_runtime
      ~wait_until_ready:(fun () -> incr plain_waits)
      (handler plain_name)
  in
  let namespaced_handler =
    Registry.make_runtime
      ~wait_until_ready:(fun () -> incr namespaced_waits)
      (handler namespaced_name)
  in
  let registry = from_tools [ plain_handler ] in
  Registry.register_runtime_trusted registry
    { namespaced_handler with Registry.exposure = Registry.Direct_model_only };
  check "readiness registry-owned exposure"
    (Registry.tool_exposure registry namespaced_name
    = Some Registry.Direct_model_only);
  (match Registry.registered_tool registry plain_name with
   | Some r -> (
       match r.Registry.wait_until_ready with
       | Some wait -> wait ()
       | None -> check "readiness plain wait present" false)
   | None -> check "readiness plain registered" false);
  check "readiness plain waited once" (!plain_waits = 1 && !namespaced_waits = 0);
  (match Registry.registered_tool registry namespaced_name with
   | Some r -> (
       match r.Registry.wait_until_ready with
       | Some wait -> wait ()
       | None -> check "readiness namespaced wait present" false)
   | None -> check "readiness namespaced registered" false);
  check "readiness namespaced waited once"
    (!plain_waits = 1 && !namespaced_waits = 1);
  check "readiness missing namespace none"
    (Registry.registered_tool registry
       (Spec.namespaced "mcp__missing__" "echo")
    = None);
  check "readiness waits unchanged" (!plain_waits = 1 && !namespaced_waits = 1)

(* registry_tests.rs function_tools_expose_default_hook_payloads_and_rewrites
   (four test_case expansions) *)
let () =
  List.iter
    (fun (namespace, name, hook_name) ->
      let tool_name = Spec.namespaced namespace name in
      let handler_runtime = runtime tool_name in
      let inv =
        invocation ~arguments:"{\"message\":\"hello\"}" tool_name
      in
      let output = Registry.tool_output_of_text "echoed" (Some true) in
      check "function_hook pre payload"
        (Registry.pre_tool_use_payload handler_runtime inv
        = Some
            {
              Registry.pre_tool_name = Registry.hook_tool_name_new hook_name;
              pre_tool_input =
                Json.Object [ ("message", Json.String "hello") ];
            });
      check "function_hook post payload"
        (Registry.post_tool_use_payload
           ~has_post_tool_use_match:(fun h ->
             h.Registry.hook_name = hook_name)
           handler_runtime inv output
        = Some
            {
              Registry.post_tool_cwd = None;
              post_tool_name = Registry.hook_tool_name_new hook_name;
              post_tool_use_id = "call-1";
              post_parent_tool_use_id = None;
              post_tool_input =
                Json.Object [ ("message", Json.String "hello") ];
              post_tool_response = Json.String "echoed";
            });
      (match
         Registry.with_updated_hook_input inv Registry.Environments_all
           (Json.Object [ ("message", Json.String "rewritten") ])
       with
       | Ok (Registry.Function_payload { arguments }) ->
           check "function_hook rewritten payload"
             (Json.of_string arguments
             = Ok (Json.Object [ ("message", Json.String "rewritten") ]))
       | _ -> check "function_hook rewritten payload" false);
      let unmatched =
        { inv with Registry.tool_name = Spec.plain "other" }
      in
      check "function_hook unmatched post none"
        (Registry.post_tool_use_payload
           ~has_post_tool_use_match:(fun h ->
             h.Registry.hook_name = hook_name)
           handler_runtime unmatched output
        = None))
    [
      ("functions.", "echo", "functions.echo");
      ("goals", "create_goal", "create_goal");
      ("goals", "get_goal", "get_goal");
      ("goals", "update_goal", "update_goal");
    ]

(* registry_tests.rs function_hook_input_defaults_empty_arguments_to_object *)
let () =
  let tool_name = Spec.plain "echo" in
  check "function_hook empty arguments object"
    (Registry.pre_tool_use_payload (runtime tool_name)
       (invocation ~arguments:"  " tool_name)
    = Some
        {
          Registry.pre_tool_name = Registry.hook_tool_name_new "echo";
          pre_tool_input = Json.Object [];
        })

(* registry_tests.rs spawn_agent_function_tools_use_agent_matcher_alias *)
let () =
  let payloads =
    List.map
      (fun tool_name ->
        Registry.pre_tool_use_payload (runtime tool_name)
          (invocation ~arguments:"{\"message\":\"inspect this repo\"}"
             tool_name))
      [
        Spec.plain "spawn_agent";
        Spec.namespaced Spec.default_function_namespace "spawn_agent";
        Spec.namespaced "multi_agent_v1" "spawn_agent";
      ]
  in
  let expected =
    Some
      {
        Registry.pre_tool_name = Registry.hook_tool_name_spawn_agent;
        pre_tool_input =
          Json.Object [ ("message", Json.String "inspect this repo") ];
      }
  in
  check "spawn_agent hook payloads alias"
    (payloads = [ expected; expected; expected ])

(* registry_tests.rs code_mode_wait_does_not_expose_default_hook_payloads *)
let () =
  let wait_runtime =
    Registry.make_runtime
      ~pre_tool_use_payload_override:(fun _ -> None)
      ~post_tool_use_payload_override:(fun _ _ -> None)
      (handler (Spec.plain "wait"))
  in
  let inv = invocation ~call_id:"wait-call" (Spec.plain "wait") in
  let output = Registry.tool_output_of_text "ok" (Some true) in
  check "code_mode_wait pre none"
    (Registry.pre_tool_use_payload wait_runtime inv = None);
  check "code_mode_wait post none"
    (Registry.post_tool_use_payload ~has_post_tool_use_match:(fun _ -> true)
       wait_runtime inv output
    = None)

(* registry_tests.rs write_stdin_does_not_expose_default_pre_tool_use_payload *)
let () =
  let write_stdin_runtime =
    Registry.make_runtime
      ~pre_tool_use_payload_override:(fun _ -> None)
      (handler (Spec.plain "write_stdin"))
  in
  check "write_stdin pre none"
    (Registry.pre_tool_use_payload write_stdin_runtime
       (invocation ~call_id:"write-stdin-call" (Spec.plain "write_stdin"))
    = None)

(* ---- resident negative probes ---- *)
let () =
  (* moved-namespace bare names only in their own namespace *)
  check "probe request tool bare in message_user"
    ((Registry.function_hook_tool_name
        (Spec.namespaced "message_user" "request_user_input"))
       .Registry.hook_name
    = "request_user_input");
  check "probe request tool flat elsewhere"
    ((Registry.function_hook_tool_name
        (Spec.namespaced "client" "request_user_input"))
       .Registry.hook_name
    = "clientrequest_user_input");
  check "probe mcp resource bare in mcp_utils"
    ((Registry.function_hook_tool_name
        (Spec.namespaced "mcp_utils" "read_mcp_resource"))
       .Registry.hook_name
    = "read_mcp_resource");
  check "probe spawn_agent flat in other namespace"
    (let h =
       Registry.function_hook_tool_name
         (Spec.namespaced "client" "spawn_agent")
     in
     h.Registry.hook_name = "clientspawn_agent" && h.matcher_aliases = []);
  check "probe goal flat outside goals"
    ((Registry.function_hook_tool_name
        (Spec.namespaced "client" "create_goal"))
       .Registry.hook_name
    = "clientcreate_goal");
  (* custom / tool-search payloads expose no default hook payload *)
  let custom_inv =
    {
      (invocation (Spec.plain "echo")) with
      Registry.payload = Registry.Custom_payload { input = "x" };
    }
  in
  check "probe custom pre none"
    (Registry.pre_tool_use_payload (runtime (Spec.plain "echo")) custom_inv
    = None);
  check "probe custom post none"
    (Registry.post_tool_use_payload ~has_post_tool_use_match:(fun _ -> true)
       (runtime (Spec.plain "echo")) custom_inv
       (Registry.tool_output_of_text "ok" (Some true))
    = None);
  (* failed results expose no post payload *)
  check "probe failed post none"
    (Registry.post_tool_use_payload ~has_post_tool_use_match:(fun _ -> true)
       (runtime (Spec.plain "echo"))
       (invocation (Spec.plain "echo"))
       (Registry.tool_output_of_text "bad" (Some false))
    = None);
  (* unparseable arguments become a JSON string hook input *)
  check "probe invalid json hook input string"
    (match
       Registry.pre_tool_use_payload (runtime (Spec.plain "echo"))
         (invocation ~arguments:"invalid-json" (Spec.plain "echo"))
     with
     | Some p -> p.Registry.pre_tool_input = Json.String "invalid-json"
     | None -> false);
  (* delivered message: first confirmed wins *)
  let state = Registry.create_call_state () in
  Registry.record_delivered_assistant_message state "first";
  Registry.record_delivered_assistant_message state "second";
  check "probe delivered first wins"
    (state.Registry.delivered_assistant_message = Some "first");
  (* missing tool views *)
  let registry = Registry.create_registry () in
  check "probe exposure missing none"
    (Registry.tool_exposure registry (Spec.plain "nope") = None);
  check "probe parallel missing none"
    (Registry.supports_parallel_tool_calls registry (Spec.plain "nope")
    = None);
  check "probe remove missing none"
    (Registry.remove registry (Spec.plain "nope") = None);
  (* hidden exposure forces parallel false *)
  let hidden =
    Registry.make_runtime ~exposure:Registry.Hidden
      {
        (handler (Spec.plain "echo")) with
        Registry.supports_parallel_tool_calls = true;
      }
  in
  let registry = from_tools [ hidden ] in
  check "probe hidden parallel false"
    (Registry.supports_parallel_tool_calls registry (Spec.plain "echo")
    = Some false)

let () =
  Printf.printf
    "codex_tool_registry_upstream_unit_test_selftest %d/%d\n%!"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
