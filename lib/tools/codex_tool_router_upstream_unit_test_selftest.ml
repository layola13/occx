(* Upstream unit-test surface, thirteenth round (tools
   line): core/src/tools/router_tests.rs (all 11 named
   cases) truly run semantic 1:1 against the production
   bodies in codex_tool_router_turn_pipeline.ml
   build_tool_call / dynamic_tool_runtime /
   append_extension_tool_runtime, codex_registry.ml
   parallel/deferred views and the assembly namespace
   merge.  Lion classification per cluster is registered
   in DIFFERENTIAL_SCAN_VERDICTS.md.  Assertions are
   upstream-verbatim; a failure means the production
   body deviates, not the assertion.  Session/turn
   construction enters through seams: each case builds
   exactly the registry upstream's test router would
   hold for the tools under test (core tools not under
   test are absent, which no assertion observes), the
   MCP encrypted-argument schema predicate and the
   extension conversation history are supplied values. *)

module Router = Codex_tools.Codex_tool_router_turn_pipeline
module Registry = Codex_tools.Codex_registry
module Spec = Codex_tools.Codex_tool_spec
module Assembly = Codex_tools.Codex_tool_registry_assembly
module Parallel = Codex_tools.Codex_parallel_call_scheduler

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
      description = "test tool";
      strict = false;
      defer_loading = None;
      parameters = Spec.empty_schema;
      output_schema = None;
    }

let handler ?(parallel = false) tool_name : Registry.handler =
  {
    Registry.tool_name;
    spec = fn_spec tool_name.Spec.name;
    supports_parallel_tool_calls = parallel;
    handle =
      (fun _ -> Ok (Registry.tool_output_of_text "ok" (Some true)));
  }

let build registry item =
  match
    Router.build_tool_call registry
      ~mcp_has_encrypted_arguments:(fun _ -> false)
      item
  with
  | Ok (Some call) -> call
  | Ok None -> failwith "expected a tool call"
  | Error err -> failwith err

let function_item ?namespace ?encrypted name call_id arguments :
    Router.response_item =
  Router.Function_call_item
    {
      name;
      namespace;
      arguments;
      call_id;
      encrypted_function_args = encrypted;
    }

(* router_tests.rs
   build_tool_call_retains_native_evidence_only_for_reviewed_mav2_tools *)
let () =
  List.iter
    (fun review_enabled ->
      List.iter
        (fun namespace ->
          let registry = Registry.create_registry () in
          List.iter
            (fun name ->
              let tool_name =
                match namespace with
                | Some ns -> Spec.namespaced ns name
                | None -> Spec.plain name
              in
              Registry.register_trusted_with_native_review registry
                (handler tool_name) Registry.Direct
                (Router.multi_agent_v2_native_review
                   ~guardian_native_history_enabled:review_enabled name))
            [
              "spawn_agent";
              "send_message";
              "followup_task";
              "interrupt_agent";
              "list_agents";
              "wait_agent";
            ];
          List.iter
            (fun (name, mutating) ->
              let call =
                build registry
                  (function_item ?namespace
                     ~encrypted:[ "message" ] name "call-review"
                     {|{"message":"opaque-message"}|})
              in
              check
                (Printf.sprintf
                   "retains_native_evidence %s ns=%s review=%b" name
                   (Option.value namespace ~default:"none")
                   review_enabled)
                (call.Router.native_call_retained
                = (review_enabled && mutating)))
            [
              ("spawn_agent", true);
              ("send_message", true);
              ("followup_task", true);
              ("interrupt_agent", true);
              ("list_agents", false);
              ("wait_agent", false);
            ])
        [ None; Some "team" ])
    [ false; true ]

(* tool_log_payload_redacts_plaintext_multi_agent_messages *)
let () =
  let payload =
    Registry.Function_payload
      {
        arguments =
          {|{"target":"/root/worker","message":"secret message"}|};
      }
  in
  let call : Router.tool_call =
    {
      tool_name = Spec.namespaced "collaboration" "send_message";
      call_id = "call-log";
      payload;
      encrypted_function_args = Some [];
      native_call_retained = false;
    }
  in
  check "tool_log_payload plaintext redacted"
    (Router.tool_log_payload call Parallel.Direct_plaintext_message
    = "[plaintext arguments]");
  check "tool_log_payload direct verbatim"
    (Router.tool_log_payload call Parallel.Direct
    = Registry.payload_log_payload payload)

(* parallel_support_does_not_match_namespaced_local_tool_names *)
let () =
  let registry = Registry.create_registry () in
  Registry.register_trusted registry
    (handler ~parallel:true (Spec.plain "exec_command"));
  let call tool_name : Router.tool_call =
    {
      tool_name;
      call_id = "call-parallel-tool";
      payload = Registry.Function_payload { arguments = "{}" };
      encrypted_function_args = None;
      native_call_retained = false;
    }
  in
  check "parallel plain exec_command"
    (Router.router_tool_supports_parallel registry
       (call (Spec.plain "exec_command")));
  check "parallel registered name exact"
    (match
       Registry.registered_tool registry (Spec.plain "exec_command")
     with
     | Some runtime ->
         runtime.Registry.handler.Registry.tool_name
         = Spec.plain "exec_command"
     | None -> false);
  check "parallel namespaced lookalike rejected"
    (not
       (Router.router_tool_supports_parallel registry
          (call (Spec.namespaced "mcp__server__" "exec_command"))))

(* build_tool_call_uses_namespace_for_registry_name *)
let () =
  let registry = Registry.create_registry () in
  let call =
    build registry
      (function_item ~namespace:"mcp__codex_apps__calendar"
         ~encrypted:[] "create_event" "call-namespace" "{}")
  in
  check "build namespace name"
    (call.Router.tool_name
    = Spec.namespaced "mcp__codex_apps__calendar" "create_event");
  check "build namespace call_id" (call.Router.call_id = "call-namespace");
  check "build namespace encrypted empty"
    (call.Router.encrypted_function_args = Some []);
  check "build namespace direct source"
    (Router.direct_source call = Parallel.Direct);
  check "build namespace function payload"
    (call.Router.payload
    = Registry.Function_payload { arguments = "{}" })

(* build_custom_tool_call_uses_namespace_for_registry_name *)
let () =
  let registry = Registry.create_registry () in
  let call =
    build registry
      (Router.Custom_tool_call_item
         {
           name = "exec";
           namespace = Some "mcp__python";
           input = "print('hello')";
           call_id = "call-namespace";
         })
  in
  check "build custom exact call"
    (call
    = {
        Router.tool_name = Spec.namespaced "mcp__python" "exec";
        call_id = "call-namespace";
        payload =
          Registry.Custom_payload { input = "print('hello')" };
        encrypted_function_args = None;
        native_call_retained = false;
      })

(* build_tool_call_normalizes_default_function_and_custom_namespaces *)
let () =
  let registry = Registry.create_registry () in
  List.iter
    (fun namespace ->
      let function_call =
        build registry
          (function_item ?namespace "lookup" "call-function" "{}")
      in
      let custom_call =
        build registry
          (Router.Custom_tool_call_item
             {
               name = "apply_patch";
               namespace;
               input = "patch";
               call_id = "call-custom";
             })
      in
      check
        (Printf.sprintf "normalize default namespace %s"
           (Option.value namespace ~default:"none"))
        ([ function_call.Router.tool_name; custom_call.Router.tool_name ]
        = [
            Spec.namespaced Spec.default_function_namespace "lookup";
            Spec.namespaced Spec.default_function_namespace "apply_patch";
          ]))
    [ None; Some ""; Some Spec.default_function_namespace ]

(* build_tool_call_resolves_mcp_resource_namespace_after_model_switch *)
let () =
  List.iter
    (fun (current, previous) ->
      let registry = Registry.create_registry () in
      Registry.register_trusted registry
        (handler (Spec.namespaced current "list_mcp_resources"));
      let call =
        build registry
          (function_item ~namespace:previous "list_mcp_resources"
             "call-resource" "{}")
      in
      check
        (Printf.sprintf "mcp resource namespace %s -> %s" previous current)
        (call.Router.tool_name
        = Spec.namespaced current "list_mcp_resources"))
    [
      (Spec.default_function_namespace, "mcp_utils");
      ("mcp_utils", Spec.default_function_namespace);
    ]

(* mcp_parallel_support_uses_handler_data *)
let () =
  let registry = Registry.create_registry () in
  let add namespace exposure parallel =
    ignore
      (Registry.register_runtime_external registry
         (Registry.make_runtime ~exposure
            (handler ~parallel
               (Spec.namespaced namespace "query_with_delay"))))
  in
  add "mcp__echo__" Registry.Direct true;
  add "mcp__hello_echo__" Registry.Direct_model_only false;
  add "mcp__hidden_echo__" Registry.Hidden true;
  add "mcp__nested_echo__" Registry.Code_mode_only true;
  let call namespace : Router.tool_call =
    {
      tool_name = Spec.namespaced namespace "query_with_delay";
      call_id = "call-handler";
      payload = Registry.Function_payload { arguments = "{}" };
      encrypted_function_args = None;
      native_call_retained = false;
    }
  in
  check "mcp parallel handler true"
    (Router.router_tool_supports_parallel registry (call "mcp__echo__"));
  check "mcp parallel registered exact"
    (Registry.registered_tool registry
       (Spec.namespaced "mcp__echo__" "query_with_delay")
    <> None);
  check "mcp parallel other server false"
    (not
       (Router.router_tool_supports_parallel registry
          (call "mcp__hello_echo__")));
  check "mcp parallel hidden false but registered"
    (not
       (Router.router_tool_supports_parallel registry
          (call "mcp__hidden_echo__"))
    && Registry.registered_tool registry
         (Spec.namespaced "mcp__hidden_echo__" "query_with_delay")
       <> None);
  check "mcp parallel code-mode-only true"
    (Router.router_tool_supports_parallel registry
       (call "mcp__nested_echo__"))

(* tools_without_handlers_do_not_support_parallel *)
let () =
  let registry = Registry.create_registry () in
  check "web_search without handler not parallel"
    (not
       (Router.router_tool_supports_parallel registry
          {
            Router.tool_name = Spec.plain "web_search";
            call_id = "call-web-search";
            payload = Registry.Function_payload { arguments = "{}" };
            encrypted_function_args = None;
            native_call_retained = false;
          }))

(* specs_filter_deferred_dynamic_tools *)
let namespace_function_names specs namespace_name =
  let rec find = function
    | [] -> []
    | Spec.Namespace ns :: _ when ns.Spec.name = namespace_name ->
        List.map Router.namespace_member_name ns.Spec.tools
    | _ :: rest -> find rest
  in
  find specs

let () =
  let registry = Registry.create_registry () in
  let dynamic name description defer_loading =
    Router.dynamic_tool_runtime ~namespace_name:"codex_app"
      ~namespace_description:"Codex app tools."
      {
        Router.dynamic_name = name;
        dynamic_description = description;
        dynamic_defer_loading = defer_loading;
        dynamic_parameters = Spec.empty_schema;
      }
      (fun _ -> Ok (Registry.tool_output_of_text "ok" (Some true)))
  in
  Router.append_dynamic_tool_runtimes registry
    [
      dynamic "hidden_dynamic_tool" "Hidden until discovered." true;
      dynamic "visible_dynamic_tool" "Visible immediately." false;
    ];
  let visible_specs =
    Assembly.merge_into_namespaces
      (Registry.model_visible_specs registry)
      []
  in
  check "deferred dynamic specs stable"
    (visible_specs
    = Assembly.merge_into_namespaces
        (Registry.model_visible_specs registry)
        []);
  check "deferred dynamic filtered from specs"
    (namespace_function_names visible_specs "codex_app"
    = [ "visible_dynamic_tool" ]);
  check "deferred dynamic namespaces"
    (Registry.deferred_tool_namespaces registry
    = [ ("codex_app", "Codex app tools.") ]);
  let updated = Registry.create_registry () in
  check "deferred dynamic removed router empty"
    (namespace_function_names
       (Assembly.merge_into_namespaces
          (Registry.model_visible_specs updated)
          [])
       "codex_app"
    = [])

(* extension_tool_executors_are_model_visible_and_dispatchable *)
let () =
  let registry = Registry.create_registry () in
  let history_item = "extension history" in
  let echo_handler : Registry.handler =
    {
      tool_name = Spec.namespaced "extension/" "echo";
      spec =
        Spec.Namespace
          {
            Spec.name = "extension/";
            description = Spec.default_namespace_description "extension/";
            tools =
              [
                Spec.Namespace_function
                  {
                    Spec.name = "echo";
                    description = "Echoes arguments through an extension tool.";
                    strict = true;
                    defer_loading = None;
                    parameters = Spec.empty_schema;
                    output_schema = None;
                  };
              ];
          };
      supports_parallel_tool_calls = false;
      handle =
        (fun payload ->
          match payload with
          | Registry.Function_payload { arguments } ->
              Ok
                (Registry.tool_output_of_text
                   (Printf.sprintf
                      {|{"arguments":%s,"callId":"call-extension","conversationHistory":[%S],"ok":true}|}
                      arguments history_item)
                   (Some true))
          | _ -> Error "expected function payload");
    }
  in
  check "extension runtime registered external"
    (Router.append_extension_tool_runtime registry
       (Registry.make_runtime echo_handler));
  check "extension tool model visible"
    (namespace_function_names (Registry.model_visible_specs registry)
       "extension/"
    = [ "echo" ]);
  let call =
    build registry
      (function_item ~namespace:"extension/" "echo" "call-extension"
         {|{"message":"hello"}|})
  in
  let result =
    Registry.dispatch_any registry Registry.default_dispatch_hooks
      {
        Registry.call_id = call.Router.call_id;
        tool_name = call.Router.tool_name;
        payload = call.Router.payload;
        source = Registry.Direct_source;
      }
  in
  check "extension dispatch output"
    (match result with
     | Ok dispatch ->
         dispatch.Registry.call_id = "call-extension"
         && dispatch.Registry.output.Registry.text
            = {|{"arguments":{"message":"hello"},"callId":"call-extension","conversationHistory":["extension history"],"ok":true}|}
     | Error _ -> false)

(* Resident negative probes (semantic 1:1). *)
let () =
  (* An untrusted alternate-namespace registration must
     not capture a default-namespace call. *)
  let registry = Registry.create_registry () in
  ignore
    (Registry.register_runtime_external registry
       (Registry.make_runtime
          (handler (Spec.namespaced "message_user" "request_user_input"))));
  let call =
    build registry
      (function_item "request_user_input" "call-untrusted" "{}")
  in
  check "probe untrusted alternate not resolved"
    (call.Router.tool_name
    = Spec.namespaced Spec.default_function_namespace
        "request_user_input");
  check "probe assembly untrusted alternate not resolved"
    (Assembly.resolve_tool_name registry ~namespace:None
       ~name:"request_user_input"
    = None);
  (* The trusted alternate resolves; a registered primary
     wins over it. *)
  let registry = Registry.create_registry () in
  Registry.register_trusted registry
    (handler (Spec.namespaced "message_user" "request_user_input"));
  let call =
    build registry
      (function_item "request_user_input" "call-trusted" "{}")
  in
  check "probe trusted alternate resolved"
    (call.Router.tool_name
    = Spec.namespaced "message_user" "request_user_input");
  Registry.register_trusted registry
    (handler (Spec.plain "request_user_input"));
  let call =
    build registry
      (function_item "request_user_input" "call-primary" "{}")
  in
  check "probe registered primary wins"
    (call.Router.tool_name
    = Spec.namespaced Spec.default_function_namespace
        "request_user_input");
  (* Custom calls never alternate-resolve. *)
  let registry = Registry.create_registry () in
  Registry.register_trusted registry
    (handler (Spec.namespaced "mcp_utils" "list_mcp_resources"));
  let call =
    build registry
      (Router.Custom_tool_call_item
         {
           name = "list_mcp_resources";
           namespace = None;
           input = "x";
           call_id = "call-custom-alt";
         })
  in
  check "probe custom no alternate retry"
    (call.Router.tool_name
    = Spec.namespaced Spec.default_function_namespace
        "list_mcp_resources");
  (* Tool-search and other items. *)
  let registry = Registry.create_registry () in
  let outcome item =
    Router.build_tool_call registry
      ~mcp_has_encrypted_arguments:(fun _ -> false)
      item
  in
  check "probe tool search non-client none"
    (outcome
       (Router.Tool_search_call_item
          {
            call_id = Some "c";
            execution = "server";
            arguments = {|{"query":"x"}|};
          })
    = Ok None);
  check "probe tool search no call id none"
    (outcome
       (Router.Tool_search_call_item
          {
            call_id = None;
            execution = "client";
            arguments = {|{"query":"x"}|};
          })
    = Ok None);
  check "probe other item none" (outcome Router.Other_item = Ok None);
  check "probe tool search parse error wording"
    (match
       outcome
         (Router.Tool_search_call_item
            {
              call_id = Some "c";
              execution = "client";
              arguments = "not json";
            })
     with
     | Error message ->
         String.length message
         > String.length "failed to parse tool_search arguments: "
         && String.sub message 0
              (String.length "failed to parse tool_search arguments: ")
            = "failed to parse tool_search arguments: "
     | Ok _ -> false);
  (* Native retention through the MCP encrypted seam
     requires a registered tool. *)
  let registry = Registry.create_registry () in
  let retained =
    match
      Router.build_tool_call registry
        ~mcp_has_encrypted_arguments:(fun _ -> true)
        (function_item ~namespace:"mcp__x__" "echo" "call-enc" "{}")
    with
    | Ok (Some call) -> call.Router.native_call_retained
    | _ -> true
  in
  check "probe unregistered mcp encrypted not retained" (not retained);
  ignore
    (Registry.register_runtime_external registry
       (Registry.make_runtime
          (handler (Spec.namespaced "mcp__x__" "echo"))));
  let retained =
    match
      Router.build_tool_call registry
        ~mcp_has_encrypted_arguments:(fun _ -> true)
        (function_item ~namespace:"mcp__x__" "echo" "call-enc" "{}")
    with
    | Ok (Some call) -> call.Router.native_call_retained
    | _ -> false
  in
  check "probe registered mcp encrypted retained" retained;
  (* Plaintext direct source needs empty encrypted args
     on a collaboration mutating tool. *)
  let source namespace name encrypted =
    Router.direct_source
      {
        Router.tool_name = Spec.namespaced namespace name;
        call_id = "c";
        payload = Registry.Function_payload { arguments = "{}" };
        encrypted_function_args = encrypted;
        native_call_retained = false;
      }
  in
  check "probe plaintext source empty encrypted"
    (source "collaboration" "spawn_agent" (Some [])
    = Parallel.Direct_plaintext_message);
  check "probe plaintext source nonempty encrypted direct"
    (source "collaboration" "spawn_agent" (Some [ "message" ])
    = Parallel.Direct);
  check "probe plaintext source none encrypted direct"
    (source "collaboration" "spawn_agent" None = Parallel.Direct);
  check "probe plaintext source other namespace direct"
    (source "team" "spawn_agent" (Some []) = Parallel.Direct);
  (* Deferred dynamic spec marker cleared, blank namespace
     description defaulted, duplicate external refused. *)
  let runtime =
    Router.dynamic_tool_runtime ~namespace_name:"codex_app"
      ~namespace_description:"  "
      {
        Router.dynamic_name = "hidden_dynamic_tool";
        dynamic_description = "Hidden until discovered.";
        dynamic_defer_loading = true;
        dynamic_parameters = Spec.empty_schema;
      }
      (fun _ -> Ok (Registry.tool_output_of_text "ok" (Some true)))
  in
  check "probe dynamic deferred exposure"
    (runtime.Registry.exposure = Registry.Deferred);
  check "probe dynamic spec marker cleared and description defaulted"
    (match runtime.Registry.handler.Registry.spec with
     | Spec.Namespace ns ->
         ns.Spec.description
         = Spec.default_namespace_description "codex_app"
         &&
         (match ns.Spec.tools with
          | [ Spec.Namespace_function tool ] ->
              tool.Spec.defer_loading = None
          | _ -> false)
     | _ -> false);
  let registry = Registry.create_registry () in
  check "probe duplicate external refused first wins"
    (Router.append_extension_tool_runtime registry
       (Registry.make_runtime
          (handler (Spec.namespaced "extension/" "echo")))
    && not
         (Router.append_extension_tool_runtime registry
            (Registry.make_runtime
               (handler (Spec.namespaced "extension/" "echo")))))

let () =
  Printf.printf
    "codex_tool_router_upstream_unit_test_selftest %d/%d\n%!"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
