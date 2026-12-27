(* Upstream unit-test surface, fifteenth round (tools
   line): core/src/tools/approvals_tests.rs resolution /
   network-hook-cwd clusters (5 named cases),
   handlers/permission_preapproval_tests.rs (3), and
   core/src/tools/user_messaging_tests.rs (6 expansions)
   truly run semantic 1:1 against the production bodies in
   codex_approval_policy_objects.ml (into_tool_result /
   permission_request_payload), codex_request_permissions.ml
   (preapproved_permission_profile, new this round) and
   codex_registry.ml (capture_delivery /
   delivered_mcp_message / guardian_truncate_text, new this
   round).  Lion classification per cluster is registered
   in DIFFERENTIAL_SCAN_VERDICTS.md.  Assertions are
   upstream-verbatim; a failure means the production body
   deviates, not the assertion.  Blocked (live session /
   extension stack, not fake-pinned):
   non_utf8_cwd_preserves_approval_routing (2 expansions)
   and explicit_mcp_reviewer_override_takes_precedence_
   over_action_context. *)

module Approvals = Codex_tools.Codex_approval_policy_objects
module Perms = Codex_tools.Codex_request_permissions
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

let resolution decision source : Approvals.approval_resolution =
  { Approvals.decision; source }

(* approvals_tests.rs
   approval_resolution_rejects_denied_network_policy_amendment *)
let () =
  check "denied network amendment rejected by user"
    (Approvals.into_tool_result ~timeout_instructions:"unused"
       (resolution Perms.Network_policy_amendment_deny Approvals.User)
     = Error (Approvals.Rejected "rejected by user"))

(* approvals_tests.rs approval_resolution_rejects_mcp_policy_amendment *)
let () =
  check "mcp policy amendment is an approval error, never approval"
    (Approvals.into_tool_result ~timeout_instructions:"unused"
       (resolution Perms.Approved_mcp_policy_amendment Approvals.User)
     = Error (Approvals.Rejected "Error while requesting approval"))

(* approvals_tests.rs
   approval_resolution_aborts_turn_when_approval_is_aborted *)
let () =
  check "abort resolution aborts the turn"
    (Approvals.into_tool_result ~timeout_instructions:"unused"
       (resolution Perms.Abort Approvals.User)
     = Error Approvals.Turn_aborted)

(* approvals_tests.rs
   approval_resolution_uses_acting_model_timeout_instructions *)
let () =
  List.iter
    (fun timeout_instructions ->
      check
        ("timeout instructions verbatim: " ^ timeout_instructions)
        (Approvals.into_tool_result ~timeout_instructions
           (resolution Perms.Timed_out Approvals.Guardian)
         = Error (Approvals.Rejected timeout_instructions)))
    [ "Catalog timeout instructions."; "" ]

(* approvals_tests.rs network_hook_cwd_overrides_only_local_commands *)
let () =
  let local_cwd = "/tmp" in
  List.iter
    (fun (environment_id, uri) ->
      let expected_cwd = Option.value uri ~default:local_cwd in
      let action =
        Approvals.Network_access
          {
            id = "network-1";
            turn_id = "turn-1";
            environment_id;
            target = "https://example.com:443";
            host = "example.com";
            protocol = "https";
            port = 443;
            hook_command = "curl https://example.com";
            hook_run_id = "hook-1";
            command = [ "network-access"; "https://example.com:443" ];
            cwd = local_cwd;
            trigger_cwd = uri;
          }
      in
      let payload = Approvals.permission_request_payload action in
      check
        ("network hook cwd " ^ environment_id ^ " "
        ^ Option.value uri ~default:"none")
        (payload.Approvals.tool_name = Registry.hook_tool_name_bash
        && payload.Approvals.tool_input
           = Json.Object
               [
                 ("command", Json.String "curl https://example.com");
                 ( "description",
                   Json.String "network-access https://example.com:443" );
               ]
        && payload.Approvals.tool_cwd
           = (if environment_id = Approvals.local_environment_id then
                Some expected_cwd
              else None)))
    [
      (Approvals.local_environment_id, None);
      (Approvals.local_environment_id, Some "file:///local/repo");
      ("remote", None);
      ("remote", Some "file:///remote/repo");
      ("remote", Some "file:///C:/remote/repo");
    ]

(* ---- handlers/permission_preapproval_tests.rs ---- *)

let fs_entry path access : Perms.fs_entry =
  { Perms.path = Perms.Path path; access; missing_path_behavior = None }

let fs_profile entries : Perms.profile =
  {
    Perms.network = None;
    file_system =
      Some { Perms.entries; glob_scan_max_depth = None };
  }

let local_context cwd : Perms.policy_context =
  {
    Perms.cwd;
    user_home_dir = None;
    workspace_roots = [ cwd ];
    temporary_directories = None;
  }

let merged replay granted =
  match Perms.merge_permission_profiles (Some replay) (Some granted) with
  | Some profile -> profile
  | None -> failwith "merge_permission_profiles returned None"

(* preapproval_accepts_reordered_replay_of_one_accumulated_grant *)
let () =
  let root = "/tmp/preapproval-replay" in
  let write = fs_entry root Perms.Write in
  let granted =
    {
      (fs_profile
         [
           fs_entry (root ^ "/secrets") Perms.Deny;
           write;
           fs_entry (root ^ "/readonly") Perms.Read;
         ])
      with
      Perms.network = Some { Perms.enabled = Some true };
    }
  in
  let replay = fs_profile [ write ] in
  let effective = merged replay granted in
  check "reordered replay of accumulated grant preapproves"
    (Perms.preapproved_permission_profile effective granted
       (local_context root)
     = Some granted)

(* preapproval_requires_fresh_read_and_write_beneath_a_deny *)
let () =
  let root = "/tmp/preapproval-deny" in
  let granted =
    fs_profile
      [
        fs_entry root Perms.Write;
        fs_entry (root ^ "/secrets") Perms.Deny;
      ]
  in
  let context = local_context root in
  List.iter
    (fun access ->
      let requested =
        fs_profile [ fs_entry (root ^ "/secrets/token.txt") access ]
      in
      let effective = merged requested granted in
      check
        ("fresh access beneath deny needs approval: "
        ^ Perms.access_mode_to_string access)
        (Perms.preapproved_permission_profile effective granted context
         = None))
    [ Perms.Read; Perms.Write ]

(* preapproval_fails_closed_when_materialization_rejects_both_profiles *)
let () =
  let invalid : Perms.profile =
    {
      Perms.network = None;
      file_system =
        Some
          {
            Perms.entries =
              [
                {
                  Perms.path = Perms.Glob_pattern "**/secrets";
                  access = Perms.Write;
                  missing_path_behavior = None;
                };
              ];
            glob_scan_max_depth = None;
          };
    }
  in
  check "materialization failure fails closed"
    (Perms.preapproved_permission_profile invalid invalid
       (local_context "/tmp/preapproval-invalid")
     = None)

(* ---- user_messaging_tests.rs ---- *)

let messaging_runtime () =
  Registry.make_runtime
    {
      Registry.tool_name = Spec.plain "send_message";
      spec =
        Spec.Function
          {
            Spec.name = "send_message";
            description = "Test tool.";
            strict = false;
            defer_loading = None;
            parameters = Spec.empty_schema;
            output_schema = None;
          };
      supports_parallel_tool_calls = false;
      handle =
        (fun _ -> Ok (Registry.tool_output_of_text "ok" (Some true)));
    }

let capture_messages name inputs success budgeting =
  let state = Registry.create_call_state () in
  let runtime = messaging_runtime () in
  List.iter
    (fun input ->
      let invocation : Registry.invocation =
        {
          Registry.call_id = "message-call";
          tool_name = Spec.plain "send_message";
          payload =
            Registry.Function_payload
              {
                arguments =
                  "{\"text\":\"Original question before hooks\"}";
              };
          source = Registry.Direct_source;
        }
      in
      let output =
        Registry.tool_output_of_text "Message sent." (Some success)
      in
      let post_payload : Registry.post_tool_use_payload =
        {
          Registry.post_tool_cwd = None;
          post_tool_name = Registry.hook_tool_name_new name;
          post_tool_use_id = "message-call";
          post_parent_tool_use_id = None;
          post_tool_input = input;
          post_tool_response = Json.Object [];
        }
      in
      Registry.capture_delivery ~budgeting
        ~parse_builtin_message:(fun _ -> Error "not builtin")
        ~record_code_mode_delivery:(fun _ -> ())
        runtime invocation output (Some post_payload) (Some state))
    inputs;
  state

let text_input text = Json.Object [ ("text", Json.String text) ]

(* undelivered_or_unrelated_messages_have_no_evidence (4 expansions) *)
let () =
  List.iter
    (fun (label, name, input, success) ->
      let state =
        capture_messages name [ input ] success Registry.Budgeting_fixed
      in
      check ("no evidence: " ^ label)
        (state.Registry.delivered_assistant_message = None))
    [
      ( "other_app",
        "mcp__codex_apps__slack__send_message",
        text_input "Staging only?",
        true );
      ( "other_user_message_action",
        "mcp__codex_apps__user_message__send_message_to_thread",
        text_input "Staging only?",
        true );
      ( "failed_send",
        "mcp__codex_apps__user_messaging__send_message",
        text_input "Staging only?",
        false );
      ( "empty_text",
        "mcp__codex_apps__user_messaging__send_message",
        text_input " ",
        true );
    ]

(* capture_keeps_the_first_confirmed_rewritten_message (2 expansions) *)
let () =
  let name = "mcp__codex_apps__user_message__send_message" in
  let rewritten = String.make 4_000 'x' in
  List.iter
    (fun (label, budgeting, expected) ->
      let state =
        capture_messages name
          [ text_input rewritten; text_input "Replace the question?" ]
          true budgeting
      in
      check ("first confirmed rewritten message: " ^ label)
        (state.Registry.delivered_assistant_message = Some expected))
    [
      ( "fixed",
        Registry.Budgeting_fixed,
        Registry.guardian_truncate_text rewritten
          Registry.guardian_max_root_message_tokens );
      ("elastic", Registry.Budgeting_elastic, rewritten);
    ]

(* ---- resident negative probes ---- *)

let () =
  (* Denied wording follows the source; an approved decision
     passes through; Denied None defaults to rejected by user. *)
  check "probe network deny by hook wording"
    (Approvals.into_tool_result ~timeout_instructions:"unused"
       (resolution Perms.Network_policy_amendment_deny Approvals.Hook)
     = Error (Approvals.Rejected "rejected by configuration"));
  check "probe network deny by guardian wording"
    (Approvals.into_tool_result ~timeout_instructions:"unused"
       (resolution Perms.Network_policy_amendment_deny Approvals.Guardian)
     = Error
         (Approvals.Rejected
            "automatic approval review denied the action"));
  check "probe approved passes through"
    (Approvals.into_tool_result ~timeout_instructions:"unused"
       (resolution Perms.Approved Approvals.User)
     = Ok Perms.Approved);
  check "probe denied none defaults"
    (Approvals.into_tool_result ~timeout_instructions:"unused"
       (resolution (Perms.Denied None) Approvals.User)
     = Error (Approvals.Rejected "rejected by user"));
  (* Remote exec/write-stdin hook payloads drop tool_cwd too. *)
  let remote_exec =
    Approvals.Exec_command
      {
        id = "exec-1";
        environment_id = "remote";
        command = [ "ls" ];
        hook_command = "ls";
        cwd = "/remote/repo";
        sandbox_permissions = Approvals.Use_default;
        has_additional_permissions = false;
        justification = None;
        tty = false;
        proposed_execpolicy_amendment = None;
      }
  in
  check "probe remote exec hook cwd dropped"
    ((Approvals.permission_request_payload remote_exec)
       .Approvals.tool_cwd
     = None);
  (* Preapproval: network widening and tmpdir/project-roots
     without context never preapprove. *)
  let root = "/tmp/preapproval-probe" in
  let granted = fs_profile [ fs_entry root Perms.Write ] in
  let widened =
    {
      granted with
      Perms.network = Some { Perms.enabled = Some true };
    }
  in
  check "probe network widening not preapproved"
    (Perms.preapproved_permission_profile widened granted
       (local_context root)
     = None);
  let tmpdir_profile : Perms.profile =
    {
      Perms.network = None;
      file_system =
        Some
          {
            Perms.entries =
              [
                {
                  Perms.path = Perms.Special Perms.Tmpdir;
                  access = Perms.Write;
                  missing_path_behavior = None;
                };
              ];
            glob_scan_max_depth = None;
          };
    }
  in
  check "probe tmpdir without temporary directories not preapproved"
    (Perms.preapproved_permission_profile tmpdir_profile tmpdir_profile
       (local_context root)
     = None);
  (* Delivery capture: flat spellings capture, lookalike
     builtin never qualifies, no post payload no evidence. *)
  List.iter
    (fun name ->
      let state =
        capture_messages name [ text_input "hello" ] true
          Registry.Budgeting_elastic
      in
      check ("probe flat spelling captures: " ^ name)
        (state.Registry.delivered_assistant_message = Some "hello"))
    [
      "mcp__codex_apps__user_messaging_send_message";
      "mcp__codex_apps__user_message_send_message";
    ];
  let untrusted = messaging_runtime () in
  check "probe untrusted builtin lookalike does not qualify"
    (not
       (Registry.is_builtin_async_send untrusted
          (Spec.plain "send_message_to_user_async")));
  untrusted.Registry.is_trusted <- true;
  check "probe trusted builtin in message_user qualifies"
    (Registry.is_builtin_async_send untrusted
       (Spec.namespaced "message_user" "send_message_to_user_async"));
  check "probe trusted builtin in other namespace does not qualify"
    (not
       (Registry.is_builtin_async_send untrusted
          (Spec.namespaced "evil" "send_message_to_user_async")));
  check "probe no post payload no delivered message"
    (Registry.delivered_mcp_message None = None)

let () =
  Printf.printf "codex_approvals_upstream_unit_test_selftest %d/%d\n%!"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
