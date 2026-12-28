(* Protocol rounds 48-52: correctness negative probes +
   wiring-reachability audit for constraint-shaped surface
   (permissions / sandbox / override parameters / protocol
   validation). Primary occurrence census is complete, so
   this round constructs adversarial inputs that necessarily
   violate a constraint and asserts the system intercepts
   them (Error / denial / original policy kept), instead of
   transcribing more surface.

   Wiring audit (2026-12-25, grep over occx/lib+bin,
   excluding registries and selftests): constraint entry
   points divide into (a) reached from production code
   outside protocol (can_write_local_path_with_cwd via tui,
   intersect_with_read_only via sandbox, sandbox_policy /
   ask_for_approval codecs via appserver + protocol_types),
   (b) reached only inside protocol compositions
   (validate_context_paths via try_new_read_deny_matcher_
   with_context, deny_read_validate via validate_managed_
   deny_read), and (c) no production caller at all in this
   tree: the Enforcement (non-URI) forms of
   validate_managed_deny_read / for_approved_command /
   get_unreadable_roots_with_context /
   with_materialized_project_roots (the sandbox track
   consumes the executor-target URI forms), plus
   review_decision_of_json / network_policy_amendment_
   of_json (only byte-surface semantics reference the
   former). Category (c) is registered below and connected
   through [managed_policy_gate] / [review_decision_gate],
   which Codex_binary_protocol_entry re-exports as its
   managed-policy entry, so the constraint path is
   reachable from the protocol production entry instead of
   only from selfcheck. *)

module J = Codex_json
module Models = Codex_models
module Cfg = Codex_config_types
module Approvals = Codex_approvals
module Aux = Codex_protocol_auxiliary_types
module Enforcement = Codex_permissions_enforcement
module Policy = Codex_permissions_policy_queries
module Payloads = Codex_event_payloads
module Proto = Codex_protocol_types

(* ---- wiring registry: name, reachability class ---- *)

type wiring_class =
  | Reached_outside_protocol
  | Reached_inside_protocol
  | Gate_connected_round48

let wiring_registry =
  [
    ("can_write_local_path_with_cwd", Reached_outside_protocol);
    ("intersect_with_read_only", Reached_outside_protocol);
    ("sandbox_policy_of_json", Reached_outside_protocol);
    ("ask_for_approval_of_json", Reached_outside_protocol);
    ("validate_context_paths", Reached_inside_protocol);
    ("deny_read_validate", Reached_inside_protocol);
    ("try_new_read_deny_matcher_with_context", Reached_inside_protocol);
    ("validate_managed_deny_read", Gate_connected_round48);
    ("for_approved_command", Gate_connected_round48);
    ("get_unreadable_roots_with_context", Gate_connected_round48);
    ("with_materialized_project_roots", Gate_connected_round48);
    ("review_decision_of_json", Gate_connected_round48);
    ("network_policy_amendment_of_json", Gate_connected_round48);
    (* round 52: hook / agent-status registration points.
       event_msg_of_json is reached inside protocol from
       rollout + rollout_typed_payloads; hook_run_summary /
       agent_status only via protocol_types event arms, which
       this round makes strict (no typed_or default). *)
    ("event_msg_of_json", Reached_inside_protocol);
    ("hook_run_summary_of_json", Reached_inside_protocol);
    ("agent_status_of_json", Reached_inside_protocol);
    ("hook_run_gate", Gate_connected_round48);
  ]

(* ---- production gate compositions (the wiring) ---- *)

(* A selected profile may only run when it does not shadow
   any required managed deny-read, its deny matcher builds
   strictly, and its unreadable roots resolve. Any failure
   is an Error, never a silently widened policy. *)
let managed_policy_gate ctx ~required selected =
  match Enforcement.validate_managed_deny_read ctx ~required selected with
  | Error e -> Error e
  | Ok () -> (
      match
        Enforcement.try_new_read_deny_matcher_with_context ctx selected
      with
      | Error e -> Error e
      | Ok _matcher -> (
          match
            Enforcement.get_unreadable_roots_with_context ctx selected
          with
          | Error e -> Error e
          | Ok unreadable ->
              Ok
                ( Enforcement.with_materialized_project_roots ctx selected,
                  unreadable )))

(* Approved-command widening goes through the same gate:
   the widened policy must still satisfy required denials,
   otherwise the original policy is kept. *)
let approved_command_gate ctx ~required policy =
  let approved = Enforcement.for_approved_command ctx policy in
  match managed_policy_gate ctx ~required approved with
  | Ok (materialized, _) -> materialized
  | Error _ -> policy

(* A review decision off the wire is only honoured when it
   parses strictly; anything else degrades to the upstream
   default Denied, never to an approval. *)
let review_decision_gate json =
  match Approvals.review_decision_of_json json with
  | Ok decision -> decision
  | Error _ -> Approvals.review_decision_default

(* Round 52: a hook run off the wire is only honoured when
   it parses strictly; a near-miss blocked/stop status must
   never degrade to running/context. *)
let hook_run_gate json = Payloads.hook_run_summary_of_json json

(* ---- probe fixtures ---- *)

let ctx : Aux.policy_context =
  {
    Aux.ctx_cwd = "/work";
    ctx_workspace_roots = [ "/work" ];
    ctx_user_home_dir = Some "/home/u";
    ctx_temporary_directories = Some [];
  }

let ctx_no_tmpdir = { ctx with Aux.ctx_temporary_directories = None }
let ctx_no_roots = { ctx with Aux.ctx_workspace_roots = [] }

let restricted entries = Models.fs_policy_restricted entries

let entry path access = Models.fs_entry path access
let deny_path p = entry (Models.Fs_path p) Models.Access_deny
let read_path p = entry (Models.Fs_path p) Models.Access_read
let write_path p = entry (Models.Fs_path p) Models.Access_write
let deny_glob p = entry (Models.Fs_glob_pattern p) Models.Access_deny

let is_error = function Error _ -> true | Ok _ -> false

(* Round 49: a probe that raises instead of returning
   Error is a failed interception, not a pass. *)
let is_error_safe f = try is_error (f ()) with _ -> false

let obj fields = J.Object fields

(* Round 49 fixtures: a fully valid exec-approval request
   and apply-patch request, mutated one field at a time so
   each probe violates exactly one constraint. *)
let valid_exec_fields =
  [
    ("kind", J.String "human_command");
    ("call_id", J.String "call-1");
    ("turn_id", J.String "turn-1");
    ("started_at_ms", J.Number "1000");
    ("command", J.Array [ J.String "rm"; J.String "-rf" ]);
    ("cwd", J.String "/work");
    ("reason", J.Null);
    ("parsed_cmd", J.Array []);
  ]

let valid_patch_fields =
  [
    ("call_id", J.String "call-1");
    ("turn_id", J.String "turn-1");
    ("started_at_ms", J.Number "1000");
    ( "changes",
      obj
        [ ( "/work/a.txt",
            obj
              [ ("type", J.String "add");
                ("content", J.String "hello") ] ) ] );
    ("reason", J.Null);
    ("grant_root", J.Null);
  ]

(* Round 52 fixture: fully valid HookRunSummary wire
   (protocol.rs: only source has a serde default, builtin
   is skip; Option fields missing-as-None, corrected
   round 57 from the required-but-nullable overshoot). *)
let valid_hook_fields =
  [
    ("id", J.String "hook-1");
    ("event_name", J.String "pre_tool_use");
    ("handler_type", J.String "command");
    ("execution_mode", J.String "sync");
    ("scope", J.String "thread");
    ("source_path", J.String "/work/hooks.json");
    ("source", J.String "project");
    ("display_order", J.Number "0");
    ("status", J.String "blocked");
    ("status_message", J.Null);
    ("started_at", J.Number "10");
    ("completed_at", J.Number "11");
    ("duration_ms", J.Number "1000");
    ( "entries",
      J.Array
        [ obj
            [ ("kind", J.String "stop"); ("text", J.String "halt") ] ] );
  ]

let hook_event tag fields =
  obj (("type", J.String tag) :: fields)

let replace_field fields key value =
  obj
    (List.map
       (fun (k, v) -> if k = key then (k, value) else (k, v))
       fields)

let drop_field fields key =
  obj (List.filter (fun (k, _) -> k <> key) fields)

(* ---- adversarial probes: each must be intercepted ---- *)

let checks =
  [
    (* deny-read validator: readable grant inside a required
       denial is a violation, not a shadowed pass *)
    ( "deny validator intercepts readable path under required deny",
      match
        Enforcement.deny_read_validate ctx
          ~required:(restricted [ deny_path "/work/secret" ])
          (restricted
             [ deny_path "/work/secret"; read_path "/work/secret/key" ])
      with
      | Error (Enforcement.Violation_readable_path "/work/secret/key") ->
          true
      | _ -> false );
    ( "deny validator intercepts missing required deny",
      Enforcement.deny_read_validate ctx
        ~required:(restricted [ deny_path "/work/secret" ])
        (restricted [ read_path "/work/open" ])
      = Error Enforcement.Violation_missing_required_deny );
    ( "managed deny validation maps shadow to shadowed wording",
      Enforcement.validate_managed_deny_read ctx
        ~required:(restricted [ deny_path "/work/secret" ])
        (restricted
           [ deny_path "/work/secret"; write_path "/work/secret/key" ])
      = Error Enforcement.shadowed_message );
    ( "managed deny validation propagates invalid glob verbatim",
      match
        Enforcement.validate_managed_deny_read ctx
          ~required:(restricted [ deny_glob "{,b}/**" ])
          (restricted [ read_path "/work/open" ])
      with
      | Error msg -> msg <> Enforcement.shadowed_message
      | Ok () -> false );
    ( "read deny matcher rejects invalid glob strictly",
      is_error
        (Enforcement.try_new_read_deny_matcher_with_context ctx
           (restricted [ deny_glob "{,b}/**" ])) );
    ( "context validation rejects windows path under posix cwd",
      Enforcement.validate_context_paths ctx
        (restricted [ deny_path "C:\\secret" ])
      = Error Enforcement.invalid_path_message );
    ( "context validation rejects tmpdir deny without metadata",
      is_error
        (Enforcement.validate_context_paths ctx_no_tmpdir
           (restricted
              [ entry (Models.Fs_special Models.Special_tmpdir)
                  Models.Access_deny ])) );
    ( "unreadable roots rejects tmpdir deny without metadata",
      is_error
        (Enforcement.get_unreadable_roots_with_context ctx_no_tmpdir
           (restricted
              [ entry (Models.Fs_special Models.Special_tmpdir)
                  Models.Access_deny ])) );
    (* approved command: a denial of the root keeps the
       original policy; no root write is granted *)
    ( "approved command keeps original when root denied",
      let policy =
        restricted
          [ write_path "/work";
            entry (Models.Fs_special Models.Special_root)
              Models.Access_deny ]
      in
      Enforcement.for_approved_command ctx policy = policy );
    ( "approved command keeps original without workspace roots",
      let policy =
        restricted
          [ write_path "/work";
            entry
              (Models.Fs_special
                 (Models.Special_project_roots { subpath = Some ".git" }))
              Models.Access_deny ]
      in
      Enforcement.for_approved_command ctx_no_roots policy = policy );
    ( "approved command passes non-restricted policy through",
      Enforcement.for_approved_command ctx Models.fs_policy_unrestricted
      = Models.fs_policy_unrestricted );
    (* write reachability: protected metadata and prefix
       tricks stay unwritable *)
    ( "can_write rejects protected metadata under writable root",
      not
        (Policy.can_write_local_path_with_cwd
           (restricted [ write_path "/work" ]) "/work/.git/config"
           "/work") );
    ( "can_write rejects sibling prefix trick",
      not
        (Policy.can_write_local_path_with_cwd
           (restricted [ write_path "/work" ]) "/work2/evil" "/work") );
    ( "can_write rejects relative escape",
      not
        (Policy.can_write_local_path_with_cwd
           (restricted [ write_path "/work" ]) "../etc/passwd" "/work") );
    ( "read matcher denies globbed secret",
      match
        Policy.local_read_path_matcher
          (restricted [ read_path "/work"; deny_glob "/work/secret/**" ])
          "/work"
      with
      | Ok can_read ->
          (not (can_read "/work/secret/key")) && can_read "/work/open"
      | Error _ -> false );
    ( "intersect with read-only strips write and network",
      match
        Policy.intersect_with_read_only
          (Policy.from_runtime_permissions
             (restricted [ write_path "/work"; deny_path "/work/secret" ])
             Models.Network_enabled)
      with
      | Some profile ->
          let fs = Policy.profile_file_system_policy profile in
          Policy.profile_network_policy profile = Models.Network_restricted
          && List.for_all
               (fun (e : Models.file_system_sandbox_entry) ->
                 e.Models.entry_access <> Models.Access_write)
               fs.Models.fs_entries
      | None -> false );
    ( "intersect with read-only refuses external sandbox",
      Policy.intersect_with_read_only
        (Models.Permission_external { network = Models.Network_enabled })
      = None );
    (* WritableRoot::is_path_writable, both transcriptions:
       protected entries and protected metadata names are
       never writable, root itself is *)
    ( "config writable root rejects protected entry",
      not
        (Cfg.writable_root_is_path_writable
           { Cfg.root = "/work";
             read_only_subpaths = [];
             protected_entries = [ "/work/keep" ];
             protected_metadata_names = [] }
           "/work/keep") );
    ( "config writable root rejects protected metadata name",
      not
        (Cfg.writable_root_is_path_writable
           { Cfg.root = "/work";
             read_only_subpaths = [];
             protected_entries = [];
             protected_metadata_names = [ ".git" ] }
           "/work/.git/config") );
    ( "config writable root accepts child of filesystem root",
      Cfg.writable_root_is_path_writable
        { Cfg.root = "/";
          read_only_subpaths = [];
          protected_entries = [];
          protected_metadata_names = [] }
        "/etc/hosts" );
    ( "policy writable root rejects protected metadata name",
      not
        (Policy.writable_root_is_path_writable
           { Enforcement.wr_root = "/work";
             wr_read_only_subpaths = [];
             wr_protected_entries = [];
             wr_protected_metadata_names = [ ".git" ] }
           "/work/.git/config") );
    ( "legacy writable path rejects relative write entry",
      is_error
        (Policy.legacy_writable_path (write_path "relative/dir")) );
    (* override parameters cannot widen: unknown spellings
       are errors, restriction is monotone *)
    ( "sandbox mode rejects near-miss spelling",
      is_error (Cfg.sandbox_mode_of_string "danger-full-acces")
      && is_error (Cfg.sandbox_mode_of_string "danger-full-access ") );
    ( "ask for approval rejects near-miss spelling",
      is_error (Cfg.ask_for_approval_of_json (J.String "never "))
      && is_error (Cfg.ask_for_approval_of_json (J.String "always")) );
    ( "granular approval rejects missing required flag",
      is_error
        (Cfg.ask_for_approval_of_json
           (obj [ ("granular", obj [ ("rules", J.Bool true) ]) ])) );
    ( "granular approval rejects non-bool flag",
      is_error
        (Cfg.ask_for_approval_of_json
           (obj
              [ ( "granular",
                  obj
                    [ ("sandbox_approval", J.String "yes");
                      ("rules", J.Bool true);
                      ("mcp_elicitations", J.Bool true) ] ) ])) );
    ( "granular all-false allows nothing",
      let g =
        { Cfg.sandbox_approval = false;
          rules = false;
          skill_approval = false;
          request_permissions = false;
          mcp_elicitations = false }
      in
      not
        (Cfg.granular_allows_sandbox_approval g
        || Cfg.granular_allows_rules_approval g
        || Cfg.granular_allows_request_permissions g) );
    ( "sandbox permissions rejects near-miss spelling",
      is_error (Policy.sandbox_permissions_of_string "require_escalatedx") );
    ( "profile name rejects path traversal",
      is_error (Cfg.profile_v2_name_of_string "../evil")
      && is_error (Cfg.profile_v2_name_of_string "a/b")
      && is_error (Cfg.profile_v2_name_of_string "") );
    ( "web search restriction cannot widen",
      Cfg.web_search_restrict_to Cfg.Web_search_live Cfg.Web_search_cached
      = Cfg.Web_search_cached
      && Cfg.web_search_restrict_to Cfg.Web_search_live
           Cfg.Web_search_disabled
         = Cfg.Web_search_disabled );
    (* protocol validation: malformed constraint payloads
       are errors, never silently downgraded approvals *)
    ( "review decision rejects near-miss approval",
      is_error (Approvals.review_decision_of_json (J.String "approvedd"))
      && is_error (Approvals.review_decision_of_json (J.String "Approved")) );
    ( "review decision denied requires rejection",
      is_error
        (Approvals.review_decision_of_json
           (obj [ ("denied", obj []) ])) );
    ( "network amendment rejects unknown action",
      is_error
        (Approvals.network_policy_amendment_of_json
           (obj
              [ ("host", J.String "example.com");
                ("action", J.String "block") ])) );
    ( "network amendment requires host",
      is_error
        (Approvals.network_policy_amendment_of_json
           (obj [ ("action", J.String "allow") ])) );
    ( "exec policy amendment rejects non-string element",
      is_error
        (Approvals.exec_policy_amendment_of_json
           (J.Array [ J.String "rm"; J.Number "123" ])) );
    ( "sandbox policy rejects invalid network access value",
      is_error
        (Cfg.sandbox_policy_of_json
           (obj
              [ ("type", J.String "external-sandbox");
                ("network_access", J.String "enabledx") ])) );
    ( "sandbox policy rejects non-bool network access",
      is_error
        (Cfg.sandbox_policy_of_json
           (obj
              [ ("type", J.String "read-only");
                ("network_access", J.String "true") ])) );
    ( "sandbox policy rejects non-string writable root",
      is_error
        (Cfg.sandbox_policy_of_json
           (obj
              [ ("type", J.String "workspace-write");
                ("writable_roots", J.Array [ J.Number "7" ]) ])) );
    ( "sandbox policy rejects unknown type",
      is_error
        (Cfg.sandbox_policy_of_json
           (obj [ ("type", J.String "danger-full-accessx") ])) );
    (* gate wiring: the composed entry intercepts too *)
    ( "managed policy gate intercepts shadowed selection",
      is_error
        (managed_policy_gate ctx
           ~required:(restricted [ deny_path "/work/secret" ])
           (restricted
              [ deny_path "/work/secret"; read_path "/work/secret/key" ])) );
    ( "managed policy gate admits compliant selection",
      not
        (is_error
           (managed_policy_gate ctx
              ~required:(restricted [ deny_path "/work/secret" ])
              (restricted
                 [ deny_path "/work/secret"; write_path "/work/open" ]))) );
    ( "review decision gate degrades garbage to denied",
      review_decision_gate (J.String "approvedd")
      = Approvals.review_decision_default );
    ( "wiring registry covers gate-connected constraint surface",
      List.length wiring_registry = 17
      && List.exists
           (fun (_, cls) -> cls = Gate_connected_round48)
           wiring_registry );
    (* ---- round 49: extended constraint surface ---- *)
    (* collaboration mode: ModeKind aliases are Default
       upstream; Settings fields are strictly typed *)
    ( "mode kind alias code is default not an error",
      Cfg.mode_kind_of_string "code" = Ok Cfg.Mode_default
      && Cfg.mode_kind_of_string "execute" = Ok Cfg.Mode_default );
    ( "collaboration mode rejects non-string reasoning effort",
      is_error_safe (fun () ->
          Cfg.collaboration_mode_of_json
            (obj
               [ ("mode", J.String "plan");
                 ( "settings",
                   obj
                     [ ("model", J.String "m");
                       ("reasoning_effort", J.Number "7") ] ) ])) );
    ( "collaboration mode rejects missing model",
      is_error_safe (fun () ->
          Cfg.collaboration_mode_of_json
            (obj
               [ ("mode", J.String "plan");
                 ("settings", obj [ ("reasoning_effort", J.Null) ]) ])) );
    ( "collaboration mode rejects non-string developer instructions",
      is_error_safe (fun () ->
          Cfg.collaboration_mode_of_json
            (obj
               [ ("mode", J.String "default");
                 ( "settings",
                   obj
                     [ ("model", J.String "m");
                       ("developer_instructions", J.Number "7") ] ) ])) );
    ( "collaboration mode rejects non-object settings",
      is_error_safe (fun () ->
          Cfg.collaboration_mode_of_json
            (obj [ ("mode", J.String "plan"); ("settings", J.String "m") ])) );
    (* web search tool config: domains/location strictly
       typed, a bad element is not dropped *)
    ( "web search config rejects non-string allowed domain",
      is_error
        (Cfg.web_search_tool_config_of_json
           (obj
              [ ( "allowed_domains",
                  J.Array [ J.String "example.com"; J.Number "7" ] ) ])) );
    ( "web search config rejects non-array allowed domains",
      is_error
        (Cfg.web_search_tool_config_of_json
           (obj [ ("allowed_domains", J.String "example.com") ])) );
    ( "web search config rejects non-object location",
      is_error
        (Cfg.web_search_tool_config_of_json
           (obj [ ("location", J.String "US") ])) );
    ( "web search config rejects non-string location country",
      is_error
        (Cfg.web_search_tool_config_of_json
           (obj
              [ ( "location",
                  obj [ ("country", J.Number "7") ] ) ])) );
    (* externally tagged enums: exactly one variant key *)
    ( "ask for approval rejects second variant key",
      is_error
        (Cfg.ask_for_approval_of_json
           (obj
              [ ( "granular",
                  obj
                    [ ("sandbox_approval", J.Bool true);
                      ("rules", J.Bool true);
                      ("mcp_elicitations", J.Bool true) ] );
                ("never", J.Null) ])) );
    ( "review decision rejects second variant key",
      is_error
        (Approvals.review_decision_of_json
           (obj
              [ ("denied", obj [ ("rejection", J.String "no") ]);
                ( "approved_execpolicy_amendment",
                  obj
                    [ ( "proposed_execpolicy_amendment",
                        J.Array [ J.String "rm" ] ) ] ) ])) );
    (* approval payloads: required fields and nested
       constraint objects are strict, never dropped *)
    ( "network approval context requires host",
      is_error_safe (fun () ->
          Approvals.network_approval_context_of_json
            (obj [ ("protocol", J.String "https") ])) );
    ( "file change add requires content",
      is_error_safe (fun () ->
          Approvals.file_change_of_json
            (obj [ ("type", J.String "add") ])) );
    ( "file change update rejects non-string move path",
      is_error_safe (fun () ->
          Approvals.file_change_of_json
            (obj
               [ ("type", J.String "update");
                 ("unified_diff", J.String "@@");
                 ("move_path", J.Number "7") ])) );
    ( "parsed command read requires path",
      is_error_safe (fun () ->
          Approvals.parsed_command_of_json
            (obj
               [ ("type", J.String "read");
                 ("cmd", J.String "cat a");
                 ("name", J.String "a") ])) );
    ( "parsed command rejects non-string optional path",
      is_error_safe (fun () ->
          Approvals.parsed_command_of_json
            (obj
               [ ("type", J.String "list_files");
                 ("cmd", J.String "ls");
                 ("path", J.Number "7") ])) );
    ( "exec approval rejects near-miss human kind",
      is_error_safe (fun () ->
          Approvals.exec_approval_request_of_json
            (replace_field valid_exec_fields "kind"
               (J.String "human_commandx"))) );
    ( "exec approval rejects non-string command element",
      is_error_safe (fun () ->
          Approvals.exec_approval_request_of_json
            (replace_field valid_exec_fields "command"
               (J.Array [ J.String "rm"; J.Number "7" ]))) );
    ( "exec approval requires command",
      is_error_safe (fun () ->
          Approvals.exec_approval_request_of_json
            (drop_field valid_exec_fields "command")) );
    ( "exec approval requires cwd",
      is_error_safe (fun () ->
          Approvals.exec_approval_request_of_json
            (drop_field valid_exec_fields "cwd")) );
    ( "exec approval rejects string started_at_ms",
      is_error_safe (fun () ->
          Approvals.exec_approval_request_of_json
            (replace_field valid_exec_fields "started_at_ms"
               (J.String "1000"))) );
    ( "exec approval rejects invalid available decision element",
      is_error_safe (fun () ->
          Approvals.exec_approval_request_of_json
            (obj
               (valid_exec_fields
               @ [ ( "available_decisions",
                     J.Array [ J.String "approvedd" ] ) ]))) );
    ( "exec approval rejects invalid network amendment element",
      is_error_safe (fun () ->
          Approvals.exec_approval_request_of_json
            (obj
               (valid_exec_fields
               @ [ ( "proposed_network_policy_amendments",
                     J.Array
                       [ obj
                           [ ("host", J.String "example.com");
                             ("action", J.String "block") ] ] ) ]))) );
    ( "exec approval rejects invalid execpolicy amendment",
      is_error_safe (fun () ->
          Approvals.exec_approval_request_of_json
            (obj
               (valid_exec_fields
               @ [ ( "proposed_execpolicy_amendment",
                     J.Array [ J.Number "7" ] ) ]))) );
    ( "exec approval rejects invalid additional permissions",
      is_error_safe (fun () ->
          Approvals.exec_approval_request_of_json
            (obj
               (valid_exec_fields
               @ [ ( "additional_permissions",
                     obj [ ("network", J.String "enabled") ] ) ]))) );
    ( "exec approval rejects non-string reason",
      is_error_safe (fun () ->
          Approvals.exec_approval_request_of_json
            (replace_field valid_exec_fields "reason" (J.Number "7"))) );
    ( "exec approval admits valid human command request",
      match
        Approvals.exec_approval_request_of_json (obj valid_exec_fields)
      with
      | Ok e -> e.Approvals.kind = Approvals.Approval_human_command
      | Error _ -> false );
    ( "apply patch rejects invalid change element",
      is_error_safe (fun () ->
          Approvals.apply_patch_approval_request_of_json
            (replace_field valid_patch_fields "changes"
               (obj
                  [ ( "/work/a.txt",
                      obj [ ("type", J.String "add") ] ) ]))) );
    ( "apply patch requires changes",
      is_error_safe (fun () ->
          Approvals.apply_patch_approval_request_of_json
            (drop_field valid_patch_fields "changes")) );
    ( "apply patch rejects invalid environment cwd",
      is_error_safe (fun () ->
          Approvals.apply_patch_approval_request_of_json
            (obj
               (valid_patch_fields
               @ [ ( "environment_cwd",
                     obj [ ("path", J.String "relative/path") ] ) ]))) );
    ( "apply patch rejects non-string grant root",
      is_error_safe (fun () ->
          Approvals.apply_patch_approval_request_of_json
            (replace_field valid_patch_fields "grant_root" (J.Number "7"))) );
    ( "registered path requires environment id",
      is_error_safe (fun () ->
          Approvals.registered_path_of_json
            (obj [ ("path", J.String "/work") ])) );
    (* permission profile wire: entries/depth/roots strict *)
    ( "fs entry rejects unknown missing path behavior",
      is_error
        (Models.fs_entry_of_json
           (obj
              [ ( "path",
                  obj
                    [ ("type", J.String "path");
                      ("path", J.String "/work") ] );
                ("access", J.String "read");
                ("missing_path_behavior", J.String "ignore") ])) );
    ( "fs policy rejects non-array entries",
      is_error
        (Models.fs_policy_of_json
           (obj
              [ ("kind", J.String "restricted");
                ("entries", J.String "/work") ])) );
    ( "fs policy rejects negative glob scan depth",
      is_error
        (Models.fs_policy_of_json
           (obj
              [ ("kind", J.String "restricted");
                ("entries", J.Array []);
                ("glob_scan_max_depth", J.Number "-1") ])) );
    ( "managed fs rejects non-array entries",
      is_error
        (Models.managed_fs_of_json
           (obj
              [ ("type", J.String "restricted");
                ("entries", J.String "/work") ])) );
    ( "managed fs rejects string glob scan depth",
      is_error
        (Models.managed_fs_of_json
           (obj
              [ ("type", J.String "restricted");
                ("entries", J.Array []);
                ("glob_scan_max_depth", J.String "3") ])) );
    ( "file system permissions reject non-string legacy root",
      is_error
        (Models.fsp_of_json
           (obj
              [ ( "read",
                  J.Array [ J.String "/work"; J.Number "7" ] ) ])) );
    ( "file system permissions reject non-array entries",
      is_error
        (Models.fsp_of_json (obj [ ("entries", J.String "/work") ])) );
    ( "additional profile rejects string network enabled",
      is_error
        (Models.additional_profile_of_json
           (obj
              [ ( "network",
                  obj [ ("enabled", J.String "true") ] ) ])) );
    ( "additional profile rejects non-object file system",
      is_error
        (Models.additional_profile_of_json
           (obj [ ("file_system", J.String "/work") ])) );
    ( "special path inherited metadata requires source",
      is_error
        (Models.special_path_of_json
           (obj [ ("kind", J.String "inherited_metadata") ])) );
    ( "special path rejects non-string project roots subpath",
      is_error
        (Models.special_path_of_json
           (obj
              [ ("kind", J.String "project_roots");
                ("subpath", J.Number "7") ])) );
    (* policy behaviour controls *)
    ( "can_write deny entry overrides writable parent",
      not
        (Policy.can_write_local_path_with_cwd
           (restricted [ write_path "/work"; deny_path "/work/secret" ])
           "/work/secret/key" "/work") );
    ( "read matcher deny path overrides readable parent",
      match
        Policy.local_read_path_matcher
          (restricted [ read_path "/work"; deny_path "/work/secret" ])
          "/work"
      with
      | Ok can_read ->
          (not (can_read "/work/secret/key")) && can_read "/work/open"
      | Error _ -> false );
    ( "approved command gate widening still cannot write denied path",
      let policy =
        restricted [ write_path "/work"; deny_path "/work/secret" ]
      in
      let gated =
        approved_command_gate ctx
          ~required:(restricted [ deny_path "/work/secret" ])
          policy
      in
      not
        (Policy.can_write_local_path_with_cwd gated "/work/secret/key"
           "/work") );
    ( "intersect with read-only preserves deny entries",
      match
        Policy.intersect_with_read_only
          (Policy.from_runtime_permissions
             (restricted [ write_path "/work"; deny_path "/work/secret" ])
             Models.Network_enabled)
      with
      | Some profile ->
          List.exists
            (fun (e : Models.file_system_sandbox_entry) ->
              e.Models.entry_access = Models.Access_deny)
            (Policy.profile_file_system_policy profile).Models.fs_entries
      | None -> false );
    ( "writable root read-only subpath prefix sibling stays writable",
      Cfg.writable_root_is_path_writable
        { Cfg.root = "/work";
          read_only_subpaths = [ "/work/keep" ];
          protected_entries = [];
          protected_metadata_names = [] }
        "/work/keep2/file"
      && not
           (Cfg.writable_root_is_path_writable
              { Cfg.root = "/work";
                read_only_subpaths = [ "/work/keep" ];
                protected_entries = [];
                protected_metadata_names = [] }
              "/work/keep/file") );
    (* ---- round 50: parameter-differential matrices +
       strictness over the remaining constraint wire ---- *)
    (* web-search restriction is the lattice minimum over
       the full 4x4 parameter matrix, never a widening *)
    ( "web search restrict_to is minimum over full matrix",
      let rank = function
        | Cfg.Web_search_disabled -> 0
        | Cfg.Web_search_cached -> 1
        | Cfg.Web_search_indexed -> 2
        | Cfg.Web_search_live -> 3
      in
      let modes =
        [ Cfg.Web_search_disabled; Cfg.Web_search_cached;
          Cfg.Web_search_indexed; Cfg.Web_search_live ]
      in
      List.for_all
        (fun a ->
          List.for_all
            (fun b ->
              rank (Cfg.web_search_restrict_to a b)
              = min (rank a) (rank b))
            modes)
        modes );
    (* sandbox policy access flags differential over variant
       x network parameter: only danger/external-enabled and
       an explicit network_access=true grant full network *)
    ( "sandbox policy full network differential",
      let open Cfg in
      sandbox_policy_has_full_network_access Danger_full_access
      && sandbox_policy_has_full_network_access
           (External_sandbox { network_access = Network_enabled })
      && not
           (sandbox_policy_has_full_network_access
              (External_sandbox { network_access = Network_restricted }))
      && sandbox_policy_has_full_network_access
           (Read_only { network_access = true })
      && not
           (sandbox_policy_has_full_network_access
              (Read_only { network_access = false }))
      && not
           (sandbox_policy_has_full_network_access
              (Workspace_write
                 { writable_roots = [ "/work" ];
                   network_access = false;
                   exclude_tmpdir_env_var = false;
                   exclude_slash_tmp = false })) );
    ( "sandbox policy full disk write differential",
      let open Cfg in
      sandbox_policy_has_full_disk_write_access Danger_full_access
      && sandbox_policy_has_full_disk_write_access
           (External_sandbox { network_access = Network_restricted })
      && not
           (sandbox_policy_has_full_disk_write_access
              (Read_only { network_access = true }))
      && not
           (sandbox_policy_has_full_disk_write_access
              (Workspace_write
                 { writable_roots = [ "/" ];
                   network_access = true;
                   exclude_tmpdir_env_var = false;
                   exclude_slash_tmp = false })) );
    (* granular flags are independent: one-hot differential,
       no flag implies another *)
    ( "granular one-hot flags imply nothing else",
      let base =
        { Cfg.sandbox_approval = false; rules = false;
          skill_approval = false; request_permissions = false;
          mcp_elicitations = false }
      in
      let allows g =
        [ Cfg.granular_allows_sandbox_approval g;
          Cfg.granular_allows_rules_approval g;
          Cfg.granular_allows_skill_approval g;
          Cfg.granular_allows_request_permissions g;
          Cfg.granular_allows_mcp_elicitations g ]
      in
      allows { base with Cfg.sandbox_approval = true }
      = [ true; false; false; false; false ]
      && allows { base with Cfg.rules = true }
         = [ false; true; false; false; false ]
      && allows { base with Cfg.skill_approval = true }
         = [ false; false; true; false; false ]
      && allows { base with Cfg.request_permissions = true }
         = [ false; false; false; true; false ]
      && allows { base with Cfg.mcp_elicitations = true }
         = [ false; false; false; false; true ] );
    (* access mode differential: deny beats write beats
       read, legacy none is deny, near-miss is an error *)
    ( "access mode precedence and legacy alias differential",
      Models.access_precedence Models.Access_deny
      > Models.access_precedence Models.Access_write
      && Models.access_precedence Models.Access_write
         > Models.access_precedence Models.Access_read
      && not (Models.access_can_read Models.Access_deny)
      && not (Models.access_can_write Models.Access_read)
      && Models.file_system_access_mode_of_string "none"
         = Ok Models.Access_deny
      && is_error (Models.file_system_access_mode_of_string "deny ")
      && is_error (Models.file_system_access_mode_of_string "all") );
    (* can_write differential over entry access x location *)
    ( "can_write access-by-location differential",
      let can entries path =
        Policy.can_write_local_path_with_cwd (restricted entries) path
          "/work"
      in
      can [ write_path "/work" ] "/work/file"
      && not (can [ read_path "/work" ] "/work/file")
      && not (can [ deny_path "/work" ] "/work/file")
      && not (can [ write_path "/work" ] "/other/file")
      && not
           (can [ write_path "/work"; read_path "/work/sub" ]
              "/work/sub/file") );
    (* sandbox policy wire: every workspace-write parameter
       is strictly typed, type tag itself included *)
    ( "sandbox policy rejects non-bool exclude tmpdir",
      is_error
        (Cfg.sandbox_policy_of_json
           (obj
              [ ("type", J.String "workspace-write");
                ("exclude_tmpdir_env_var", J.String "true") ])) );
    ( "sandbox policy rejects non-bool exclude slash tmp",
      is_error
        (Cfg.sandbox_policy_of_json
           (obj
              [ ("type", J.String "workspace-write");
                ("exclude_slash_tmp", J.Number "1") ])) );
    ( "sandbox policy rejects non-array writable roots",
      is_error
        (Cfg.sandbox_policy_of_json
           (obj
              [ ("type", J.String "workspace-write");
                ("writable_roots", J.String "/work") ])) );
    ( "sandbox policy rejects non-string type tag",
      is_error
        (Cfg.sandbox_policy_of_json (obj [ ("type", J.Number "7") ]))
      && is_error (Cfg.sandbox_policy_of_json (obj [])) );
    ( "sandbox policy external rejects bool network access",
      is_error
        (Cfg.sandbox_policy_of_json
           (obj
              [ ("type", J.String "external-sandbox");
                ("network_access", J.Bool true) ])) );
    (* granular wire differential: defaulted flags still
       reject wrong types, required flags stay required *)
    ( "granular rejects non-bool defaulted flags",
      let granular fields =
        Cfg.ask_for_approval_of_json (obj [ ("granular", obj fields) ])
      in
      let required =
        [ ("sandbox_approval", J.Bool true); ("rules", J.Bool true);
          ("mcp_elicitations", J.Bool true) ]
      in
      is_error (granular (required @ [ ("skill_approval", J.String "yes") ]))
      && is_error
           (granular
              (required @ [ ("request_permissions", J.Number "1") ])) );
    ( "granular rejects missing mcp elicitations and non-object",
      is_error
        (Cfg.ask_for_approval_of_json
           (obj
              [ ( "granular",
                  obj
                    [ ("sandbox_approval", J.Bool true);
                      ("rules", J.Bool true) ] ) ]))
      && is_error
           (Cfg.ask_for_approval_of_json
              (obj [ ("granular", J.Bool true) ])) );
    (* collaboration mode parameter differential *)
    ( "collaboration mode rejects non-string mode and missing settings",
      is_error_safe (fun () ->
          Cfg.collaboration_mode_of_json
            (obj
               [ ("mode", J.Number "7");
                 ("settings", obj [ ("model", J.String "m") ]) ]))
      && is_error_safe (fun () ->
             Cfg.collaboration_mode_of_json
               (obj [ ("mode", J.String "plan") ])) );
    ( "collaboration mode rejects non-string model and empty effort",
      is_error_safe (fun () ->
          Cfg.collaboration_mode_of_json
            (obj
               [ ("mode", J.String "plan");
                 ("settings", obj [ ("model", J.Number "7") ]) ]))
      && is_error_safe (fun () ->
             Cfg.collaboration_mode_of_json
               (obj
                  [ ("mode", J.String "plan");
                    ( "settings",
                      obj
                        [ ("model", J.String "m");
                          ("reasoning_effort", J.String "") ] ) ])) );
    ( "collaboration mode rejects unknown mode spelling",
      is_error_safe (fun () ->
          Cfg.collaboration_mode_of_json
            (obj
               [ ("mode", J.String "plann");
                 ("settings", obj [ ("model", J.String "m") ]) ])) );
    (* closed enum near-miss differential across config
       enums; aliases stay valid controls *)
    ( "config enums reject near-miss spellings",
      is_error (Cfg.reasoning_summary_of_string "auto ")
      && is_error (Cfg.verbosity_of_string "mediumx")
      && is_error (Cfg.personality_of_string "friendlyy")
      && is_error (Cfg.web_search_mode_of_string "livee") );
    ( "config enums reject near-miss reviewer network context mode",
      is_error (Cfg.approvals_reviewer_of_string "auto-review")
      && Cfg.approvals_reviewer_of_string "guardian_subagent"
         = Ok Cfg.Reviewer_auto_review
      && is_error (Cfg.network_access_of_string "enabledx")
      && is_error (Cfg.web_search_context_size_of_string "highh")
      && is_error (Cfg.mode_kind_of_string "plann") );
    ( "profile name rejects dot space and non-ascii",
      is_error (Cfg.profile_v2_name_of_string "work.config")
      && is_error (Cfg.profile_v2_name_of_string "work config")
      && is_error (Cfg.profile_v2_name_of_string "caf\xc3\xa9")
      && not (is_error (Cfg.profile_v2_name_of_string "work-1_a")) );
    (* permission profile wire: network is required and
       strictly typed in both tagged arms (models.rs), a
       wrong-typed value never defaults to restricted *)
    ( "permission profile managed requires network",
      is_error
        (Models.permission_profile_of_json
           (obj
              [ ("type", J.String "managed");
                ( "file_system",
                  obj
                    [ ("type", J.String "restricted");
                      ("entries", J.Array []) ] ) ])) );
    ( "permission profile managed rejects non-string network",
      is_error
        (Models.permission_profile_of_json
           (obj
              [ ("type", J.String "managed");
                ( "file_system",
                  obj
                    [ ("type", J.String "restricted");
                      ("entries", J.Array []) ] );
                ("network", J.Bool true) ])) );
    ( "permission profile external requires typed network",
      is_error
        (Models.permission_profile_of_json
           (obj [ ("type", J.String "external") ]))
      && is_error
           (Models.permission_profile_of_json
              (obj
                 [ ("type", J.String "external");
                   ("network", J.Bool true) ]))
      && is_error
           (Models.permission_profile_of_json
              (obj
                 [ ("type", J.String "external");
                   ("network", J.String "enabledx") ])) );
    ( "permission profile managed requires file system",
      is_error
        (Models.permission_profile_of_json
           (obj
              [ ("type", J.String "managed");
                ("network", J.String "restricted") ])) );
    ( "permission profile rejects near-miss type",
      is_error
        (Models.permission_profile_of_json
           (obj [ ("type", J.String "disabledd") ])) );
    (* legacy untagged arm: network/file_system are Option
       structs, wrong types fail both arms upstream *)
    ( "permission profile legacy rejects non-object network",
      is_error
        (Models.permission_profile_of_json
           (obj [ ("network", J.String "enabled") ])) );
    ( "permission profile legacy rejects non-bool enabled",
      is_error
        (Models.permission_profile_of_json
           (obj
              [ ( "network",
                  obj [ ("enabled", J.String "true") ] ) ])) );
    ( "permission profile legacy rejects non-object file system",
      is_error
        (Models.permission_profile_of_json
           (obj [ ("file_system", J.String "/work") ])) );
    ( "permission profile legacy admits valid enabled network",
      match
        Models.permission_profile_of_json
          (obj [ ("network", obj [ ("enabled", J.Bool true) ]) ])
      with
      | Ok (Models.Permission_managed { network; _ }) ->
          network = Models.Network_enabled
      | _ -> false );
    (* managed fs: entries is required upstream, type tag
       strictly typed *)
    ( "managed fs restricted requires entries",
      is_error
        (Models.managed_fs_of_json
           (obj [ ("type", J.String "restricted") ])) );
    ( "managed fs rejects non-string type and zero depth",
      is_error (Models.managed_fs_of_json (obj [ ("type", J.Number "7") ]))
      && is_error
           (Models.managed_fs_of_json
              (obj
                 [ ("type", J.String "restricted");
                   ("entries", J.Array []);
                   ("glob_scan_max_depth", J.Number "0") ])) );
    (* active permission profile: id required string,
       extends Option<String>; no exception escapes *)
    ( "active profile requires string id",
      is_error_safe (fun () ->
          Models.active_permission_profile_of_json (obj []))
      && is_error_safe (fun () ->
             Models.active_permission_profile_of_json
               (obj [ ("id", J.Number "7") ])) );
    ( "active profile rejects non-string extends",
      is_error_safe (fun () ->
          Models.active_permission_profile_of_json
            (obj
               [ ("id", J.String ":workspace");
                 ("extends", J.Number "7") ]))
      && not
           (is_error_safe (fun () ->
                Models.active_permission_profile_of_json
                  (obj [ ("id", J.String ":workspace") ]))) );
    (* fs entry/path parameter differential *)
    ( "fs entry rejects near-miss and non-string access",
      let entry_with access =
        Models.fs_entry_of_json
          (obj
             [ ( "path",
                 obj
                   [ ("type", J.String "path");
                     ("path", J.String "/work") ] );
               ("access", access) ])
      in
      is_error (entry_with (J.String "writee"))
      && is_error (entry_with (J.Number "7"))
      && is_error
           (Models.fs_entry_of_json
              (obj
                 [ ( "path",
                     obj
                       [ ("type", J.String "path");
                         ("path", J.String "/work") ] ) ])) );
    ( "file system path rejects near-miss type and missing fields",
      is_error
        (Models.file_system_path_of_json
           (obj
              [ ("type", J.String "pathh");
                ("path", J.String "/work") ]))
      && is_error
           (Models.file_system_path_of_json
              (obj [ ("type", J.String "glob_pattern") ]))
      && is_error
           (Models.file_system_path_of_json
              (obj [ ("type", J.String "special") ])) );
    ( "fs policy rejects near-miss kind and fractional depth",
      is_error
        (Models.fs_policy_of_json
           (obj [ ("kind", J.String "restrictedd") ]))
      && is_error
           (Models.fs_policy_of_json (obj [ ("kind", J.Number "7") ]))
      && is_error
           (Models.fs_policy_of_json
              (obj
                 [ ("kind", J.String "restricted");
                   ("entries", J.Array []);
                   ("glob_scan_max_depth", J.Number "1.5") ])) );
    (* review decision variant payload differential *)
    ( "review decision amendment variants require inner field",
      is_error
        (Approvals.review_decision_of_json
           (obj [ ("approved_execpolicy_amendment", obj []) ]))
      && is_error
           (Approvals.review_decision_of_json
              (obj [ ("network_policy_amendment", obj []) ])) );
    ( "review decision rejects non-string rejection and unknown key",
      is_error
        (Approvals.review_decision_of_json
           (obj [ ("denied", obj [ ("rejection", J.Number "7") ]) ]))
      && is_error
           (Approvals.review_decision_of_json
              (obj [ ("approvedd", obj []) ])) );
    ( "network amendment rejects non-string host and action",
      is_error
        (Approvals.network_policy_amendment_of_json
           (obj
              [ ("host", J.Number "7");
                ("action", J.String "allow") ]))
      && is_error
           (Approvals.network_policy_amendment_of_json
              (obj
                 [ ("host", J.String "example.com");
                   ("action", J.Number "7") ])) );
    ( "network context rejects near-miss and non-string protocol",
      is_error_safe (fun () ->
          Approvals.network_approval_context_of_json
            (obj
               [ ("host", J.String "example.com");
                 ("protocol", J.String "httpss") ]))
      && is_error_safe (fun () ->
             Approvals.network_approval_context_of_json
               (obj
                  [ ("host", J.String "example.com");
                    ("protocol", J.Number "443") ])) );
    ( "file change delete requires content and known type",
      is_error_safe (fun () ->
          Approvals.file_change_of_json
            (obj [ ("type", J.String "delete") ]))
      && is_error_safe (fun () ->
             Approvals.file_change_of_json
               (obj
                  [ ("type", J.String "rename");
                    ("content", J.String "x") ])) );
    ( "parsed command search rejects non-string query",
      is_error_safe (fun () ->
          Approvals.parsed_command_of_json
            (obj
               [ ("type", J.String "search");
                 ("cmd", J.String "rg x");
                 ("query", J.Number "7") ])) );

    (* ---- round 51: models / response-item / user-input
       wire strictness (models.rs, user_input.rs). Option
       fields may be absent or null upstream, but a present
       wrong-typed value is a serde error; required Vec /
       String fields may not be absent; no exception may
       escape instead of Error. ---- *)
    ( "content image rejects near-miss and non-string detail",
      is_error_safe (fun () ->
          Models.content_item_of_json
            (obj
               [ ("type", J.String "input_image");
                 ("image_url", J.String "data:x");
                 ("detail", J.String "highh") ]))
      && is_error_safe (fun () ->
             Models.content_item_of_json
               (obj
                  [ ("type", J.String "input_image");
                    ("file_id", J.String "f1");
                    ("detail", J.Number "7") ])) );
    ( "content output text rejects non-array annotations logprobs",
      is_error_safe (fun () ->
          Models.content_item_of_json
            (obj
               [ ("type", J.String "output_text");
                 ("text", J.String "hi");
                 ("annotations", J.String "x") ]))
      && is_error_safe (fun () ->
             Models.content_item_of_json
               (obj
                  [ ("type", J.String "output_text");
                    ("text", J.String "hi");
                    ("logprobs", J.Number "7") ])) );
    ( "content text requires string text without exception",
      is_error_safe (fun () ->
          Models.content_item_of_json
            (obj [ ("type", J.String "input_text") ]))
      && is_error_safe (fun () ->
             Models.agent_content_of_json
               (obj [ ("type", J.String "encrypted_content") ]))
      && is_error_safe (fun () ->
             Models.reasoning_summary_item_of_json
               (obj [ ("type", J.String "summary_text") ])) );
    ( "local shell rejects dropped command elements and missing command",
      is_error_safe (fun () ->
          Models.local_shell_action_of_json
            (obj
               [ ("type", J.String "exec");
                 ("command", J.Array [ J.String "rm"; J.Number "7" ]) ]))
      && is_error_safe (fun () ->
             Models.local_shell_action_of_json
               (obj [ ("type", J.String "exec") ]))
      && is_error_safe (fun () ->
             Models.local_shell_action_of_json
               (obj
                  [ ("type", J.String "exec");
                    ("command", J.String "rm") ])) );
    ( "local shell rejects negative fractional string timeout",
      let shell timeout =
        Models.local_shell_action_of_json
          (obj
             [ ("type", J.String "exec");
               ("command", J.Array [ J.String "ls" ]);
               ("timeout_ms", timeout) ])
      in
      is_error_safe (fun () -> shell (J.Number "-1"))
      && is_error_safe (fun () -> shell (J.Number "1.5"))
      && is_error_safe (fun () -> shell (J.String "100")) );
    ( "local shell rejects non-string env value and non-object env",
      let shell env =
        Models.local_shell_action_of_json
          (obj
             [ ("type", J.String "exec");
               ("command", J.Array [ J.String "ls" ]);
               ("env", env) ])
      in
      is_error_safe (fun () -> shell (obj [ ("A", J.Number "7") ]))
      && is_error_safe (fun () -> shell (J.String "A=1")) );
    ( "local shell rejects non-string working directory and user",
      let shell key =
        Models.local_shell_action_of_json
          (obj
             [ ("type", J.String "exec");
               ("command", J.Array [ J.String "ls" ]);
               (key, J.Number "7") ])
      in
      is_error_safe (fun () -> shell "working_directory")
      && is_error_safe (fun () -> shell "user") );
    ( "web search action rejects non-string query and queries element",
      is_error_safe (fun () ->
          Models.web_search_action_of_json
            (obj [ ("type", J.String "search"); ("query", J.Number "7") ]))
      && is_error_safe (fun () ->
             Models.web_search_action_of_json
               (obj
                  [ ("type", J.String "search");
                    ( "queries",
                      J.Array [ J.String "x"; J.Number "7" ] ) ]))
      && is_error_safe (fun () ->
             Models.web_search_action_of_json
               (obj
                  [ ("type", J.String "search");
                    ("queries", J.String "x") ])) );
    ( "web search action rejects non-string url and pattern",
      is_error_safe (fun () ->
          Models.web_search_action_of_json
            (obj [ ("type", J.String "open_page"); ("url", J.Number "7") ]))
      && is_error_safe (fun () ->
             Models.web_search_action_of_json
               (obj
                  [ ("type", J.String "find_in_page");
                    ("pattern", J.Bool true) ])) );
    ( "web search action unknown tag stays other control",
      Models.web_search_action_of_json
        (obj [ ("type", J.String "future_action") ])
      = Ok Models.Web_other );
    ( "base instructions rejects unknown and malformed provenance",
      is_error_safe (fun () ->
          Models.base_instructions_of_json
            (obj
               [ ("text", J.String "t");
                 ( "provenance",
                   obj [ ("type", J.String "modell") ] ) ]))
      && is_error_safe (fun () ->
             Models.base_instructions_of_json
               (obj
                  [ ("text", J.String "t");
                    ( "provenance",
                      obj [ ("type", J.String "model") ] ) ]))
      && is_error_safe (fun () ->
             Models.base_instructions_of_json
               (obj
                  [ ("text", J.String "t");
                    ("provenance", J.String "custom") ])) );
    ( "base instructions requires string text without exception",
      is_error_safe (fun () -> Models.base_instructions_of_json (obj []))
      && is_error_safe (fun () ->
             Models.base_instructions_of_json
               (obj [ ("text", J.Number "7") ])) );
    ( "response message requires content array",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj
               [ ("type", J.String "message");
                 ("role", J.String "user") ]))
      && is_error_safe (fun () ->
             Models.response_item_of_json
               (obj
                  [ ("type", J.String "message");
                    ("role", J.String "user");
                    ("content", J.String "hi") ])) );
    ( "response message rejects near-miss phase and non-string optionals",
      let msg extra =
        Models.response_item_of_json
          (obj
             ([ ("type", J.String "message");
                ("role", J.String "assistant");
                ("content", J.Array []) ]
              @ extra))
      in
      is_error_safe (fun () -> msg [ ("phase", J.String "final") ])
      && is_error_safe (fun () -> msg [ ("phase", J.Number "7") ])
      && is_error_safe (fun () -> msg [ ("status", J.Number "7") ])
      && is_error_safe (fun () ->
             msg [ ("encrypted_content", J.Bool true) ]) );
    ( "response message requires role without exception",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj
               [ ("type", J.String "message");
                 ("content", J.Array []) ])) );
    ( "response additional tools requires tools array",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj
               [ ("type", J.String "additional_tools");
                 ("role", J.String "developer") ]))
      && is_error_safe (fun () ->
             Models.response_item_of_json
               (obj
                  [ ("type", J.String "additional_tools");
                    ("role", J.String "developer");
                    ("tools", J.String "x") ])) );
    ( "response reasoning requires summary and typed content",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj [ ("type", J.String "reasoning") ]))
      && is_error_safe (fun () ->
             Models.response_item_of_json
               (obj
                  [ ("type", J.String "reasoning");
                    ("summary", J.Array []);
                    ("content", J.String "x") ]))
      && is_error_safe (fun () ->
             Models.response_item_of_json
               (obj
                  [ ("type", J.String "reasoning");
                    ("summary", J.Array []);
                    ("encrypted_content", J.Number "7") ])) );
    ( "response function call rejects dropped encrypted args element",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj
               [ ("type", J.String "function_call");
                 ("name", J.String "f");
                 ("arguments", J.String "{}");
                 ("call_id", J.String "c1");
                 ( "encrypted_function_args",
                   J.Array [ J.String "a"; J.Number "7" ] ) ]))
      && is_error_safe (fun () ->
             Models.response_item_of_json
               (obj
                  [ ("type", J.String "function_call");
                    ("name", J.String "f");
                    ("arguments", J.String "{}");
                    ("call_id", J.String "c1");
                    ("namespace", J.Number "7") ])) );
    ( "response tool search call requires arguments and typed call id",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj
               [ ("type", J.String "tool_search_call");
                 ("execution", J.String "client") ]))
      && is_error_safe (fun () ->
             Models.response_item_of_json
               (obj
                  [ ("type", J.String "tool_search_call");
                    ("execution", J.String "client");
                    ("arguments", obj []);
                    ("call_id", J.Number "7") ])) );
    ( "response function output requires output without exception",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj [ ("type", J.String "function_call_output") ]))
      && is_error_safe (fun () ->
             Models.response_item_of_json
               (obj
                  [ ("type", J.String "custom_tool_call_output");
                    ("call_id", J.String "c1") ])) );
    ( "response web search call rejects malformed action",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj
               [ ("type", J.String "web_search_call");
                 ("action", obj [ ("query", J.String "x") ]) ]))
      && is_error_safe (fun () ->
             Models.response_item_of_json
               (obj
                  [ ("type", J.String "web_search_call");
                    ("action", J.String "search") ])) );
    ( "response compaction requires encrypted content typed",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj [ ("type", J.String "compaction") ]))
      && is_error_safe (fun () ->
             Models.response_item_of_json
               (obj
                  [ ("type", J.String "context_compaction");
                    ("encrypted_content", J.Number "7") ])) );
    ( "configuration update rejects empty and non-string effort",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj
               [ ("type", J.String "configuration_update");
                 ( "reasoning",
                   obj [ ("effort", J.String "") ] ) ]))
      && is_error_safe (fun () ->
             Models.configuration_reasoning_of_json
               (obj [ ("effort", J.Number "7") ])) );
    ( "response unknown type stays other and missing type errors",
      (match
         Models.response_item_of_json
           (obj [ ("type", J.String "future_item") ])
       with
       | Ok (Models.Other_item _) -> true
       | _ -> false)
      && is_error_safe (fun () -> Models.response_item_of_json (obj [])) );
    ( "response passthrough rejects non-object and non-string turn id",
      let msg pt =
        Models.response_item_of_json
          (obj
             [ ("type", J.String "message");
               ("role", J.String "user");
               ("content", J.Array []);
               ("internal_chat_message_metadata_passthrough", pt) ])
      in
      is_error_safe (fun () -> msg (J.String "x"))
      && is_error_safe (fun () -> msg (obj [ ("turn_id", J.Number "7") ]))
      && is_error_safe (fun () ->
             msg (obj [ ("create_time", J.String "now") ])) );
    ( "user input rejects non-array text elements",
      is_error_safe (fun () ->
          Models.user_input_of_json
            (obj
               [ ("type", J.String "text");
                 ("text", J.String "hi");
                 ("text_elements", J.String "x") ])) );
    ( "user input text element requires byte range",
      is_error_safe (fun () ->
          Models.user_input_of_json
            (obj
               [ ("type", J.String "text");
                 ("text", J.String "hi");
                 ( "text_elements",
                   J.Array [ obj [ ("placeholder", J.Null) ] ] ) ])) );
    ( "user input text element rejects negative fractional range",
      let elem start end_ =
        Models.user_input_of_json
          (obj
             [ ("type", J.String "text");
               ("text", J.String "hi");
               ( "text_elements",
                 J.Array
                   [ obj
                       [ ( "byte_range",
                           obj
                             [ ("start", start); ("end", end_) ] );
                         ("placeholder", J.Null) ] ] ) ])
      in
      is_error_safe (fun () -> elem (J.Number "-1") (J.Number "2"))
      && is_error_safe (fun () -> elem (J.Number "0") (J.Number "1.5"))
      && is_error_safe (fun () -> elem (J.String "0") (J.Number "2")) );
    ( "user input text element rejects non-string placeholder",
      is_error_safe (fun () ->
          Models.user_input_of_json
            (obj
               [ ("type", J.String "text");
                 ("text", J.String "hi");
                 ( "text_elements",
                   J.Array
                     [ obj
                         [ ( "byte_range",
                             obj
                               [ ("start", J.Number "0");
                                 ("end", J.Number "2") ] );
                           ("placeholder", J.Number "7") ] ] ) ])) );
    ( "user input rejects near-miss detail and missing skill path",
      is_error_safe (fun () ->
          Models.user_input_of_json
            (obj
               [ ("type", J.String "local_image");
                 ("path", J.String "/tmp/a.png");
                 ("detail", J.String "originaal") ]))
      && is_error_safe (fun () ->
             Models.user_input_of_json
               (obj
                  [ ("type", J.String "skill");
                    ("name", J.String "s") ])) );
    ( "fco image rejects near-miss detail",
      is_error_safe (fun () ->
          Models.fco_item_of_json
            (obj
               [ ("type", J.String "input_image");
                 ("image_url", J.String "data:x");
                 ("detail", J.String "loww") ])) );
    ( "response agent message requires content author recipient",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj
               [ ("type", J.String "agent_message");
                 ("author", J.String "a");
                 ("recipient", J.String "b") ]))
      && is_error_safe (fun () ->
             Models.response_item_of_json
               (obj
                  [ ("type", J.String "agent_message");
                    ("recipient", J.String "b");
                    ("content", J.Array []) ])) );
    ( "response local shell requires status and action typed",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj
               [ ("type", J.String "local_shell_call");
                 ("status", J.String "completed") ]))
      && is_error_safe (fun () ->
             Models.response_item_of_json
               (obj
                  [ ("type", J.String "local_shell_call");
                    ("status", J.String "completed");
                    ("call_id", J.Number "7");
                    ( "action",
                      obj
                        [ ("type", J.String "exec");
                          ("command", J.Array []) ] ) ])) );
    ( "response tool search output requires tools array",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj
               [ ("type", J.String "tool_search_output");
                 ("status", J.String "completed");
                 ("execution", J.String "client") ]))
      && is_error_safe (fun () ->
             Models.response_item_of_json
               (obj
                  [ ("type", J.String "tool_search_output");
                    ("status", J.String "completed");
                    ("execution", J.String "client");
                    ("tools", J.String "x") ])) );
    ( "response image generation requires status result typed optionals",
      is_error_safe (fun () ->
          Models.response_item_of_json
            (obj
               [ ("type", J.String "image_generation_call");
                 ("status", J.String "completed") ]))
      && is_error_safe (fun () ->
             Models.response_item_of_json
               (obj
                  [ ("type", J.String "image_generation_call");
                    ("status", J.String "completed");
                    ("result", J.String "b64");
                    ("revised_prompt", J.Number "7") ])) );
    (* ---- round 52: hook run summary strictness ---- *)
    ( "hook summary rejects near-miss blocked status",
      is_error_safe (fun () ->
          Payloads.hook_run_summary_of_json
            (replace_field valid_hook_fields "status"
               (J.String "blockedx")))
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (drop_field valid_hook_fields "status")) );
    ( "hook summary rejects near-miss and missing event name",
      is_error_safe (fun () ->
          Payloads.hook_run_summary_of_json
            (replace_field valid_hook_fields "event_name"
               (J.String "pre_tool_usee")))
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (drop_field valid_hook_fields "event_name")) );
    ( "hook summary rejects near-miss handler type",
      is_error_safe (fun () ->
          Payloads.hook_run_summary_of_json
            (replace_field valid_hook_fields "handler_type"
               (J.String "commandd")))
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (replace_field valid_hook_fields "handler_type"
                  (J.Number "7"))) );
    ( "hook summary rejects near-miss execution mode and scope",
      is_error_safe (fun () ->
          Payloads.hook_run_summary_of_json
            (replace_field valid_hook_fields "execution_mode"
               (J.String "asyncx")))
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (replace_field valid_hook_fields "scope"
                  (J.String "turnn")))
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (drop_field valid_hook_fields "execution_mode")) );
    ( "hook summary source defaults only when absent",
      (match
         Payloads.hook_run_summary_of_json
           (drop_field valid_hook_fields "source")
       with
       | Ok r -> r.Payloads.hrs_source = Payloads.Hook_source_unknown
       | Error _ -> false)
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (replace_field valid_hook_fields "source"
                  (J.String "projectt")))
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (replace_field valid_hook_fields "source"
                  (J.Number "7"))) );
    ( "hook summary requires string id and source path",
      is_error_safe (fun () ->
          Payloads.hook_run_summary_of_json
            (drop_field valid_hook_fields "id"))
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (replace_field valid_hook_fields "source_path"
                  (J.Number "7"))) );
    ( "hook summary rejects string fractional missing order",
      is_error_safe (fun () ->
          Payloads.hook_run_summary_of_json
            (replace_field valid_hook_fields "display_order"
               (J.String "0")))
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (replace_field valid_hook_fields "display_order"
                  (J.Number "0.5")))
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (drop_field valid_hook_fields "started_at")) );
    ( "hook summary option fields missing as none",
      (match
         Payloads.hook_run_summary_of_json
           (drop_field valid_hook_fields "status_message")
       with
       | Ok r -> r.Payloads.hrs_status_message = None
       | Error _ -> false)
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (replace_field valid_hook_fields "status_message"
                  (J.Number "7")))
      && (match
            Payloads.hook_run_summary_of_json
              (drop_field valid_hook_fields "completed_at")
          with
          | Ok r -> r.Payloads.hrs_completed_at = None
          | Error _ -> false)
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (replace_field valid_hook_fields "duration_ms"
                  (J.Number "1.5"))) );
    ( "hook summary requires entries array",
      is_error_safe (fun () ->
          Payloads.hook_run_summary_of_json
            (drop_field valid_hook_fields "entries"))
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (replace_field valid_hook_fields "entries"
                  (J.String "stop"))) );
    ( "hook entry rejects near-miss stop kind and missing text",
      is_error_safe (fun () ->
          Payloads.hook_run_summary_of_json
            (replace_field valid_hook_fields "entries"
               (J.Array
                  [ obj
                      [ ("kind", J.String "stopp");
                        ("text", J.String "halt") ] ])))
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (replace_field valid_hook_fields "entries"
                  (J.Array
                     [ obj [ ("kind", J.String "stop") ] ])))
      && is_error_safe (fun () ->
             Payloads.hook_run_summary_of_json
               (replace_field valid_hook_fields "entries"
                  (J.Array [ J.String "stop" ]))) );
    ( "hook summary valid control keeps blocked and ignores builtin",
      match
        Payloads.hook_run_summary_of_json
          (obj (valid_hook_fields @ [ ("builtin", J.Bool true) ]))
      with
      | Ok r ->
          (not r.Payloads.hrs_builtin)
          && r.Payloads.hrs_status = Payloads.Hook_run_blocked
          && (match r.Payloads.hrs_entries with
              | [ e ] -> e.Payloads.hoe_kind = Payloads.Hook_entry_stop
              | _ -> false)
      | Error _ -> false );
    ( "hook run gate intercepts malformed and admits valid",
      is_error_safe (fun () ->
          hook_run_gate
            (replace_field valid_hook_fields "status"
               (J.String "runningg")))
      && not (is_error (hook_run_gate (obj valid_hook_fields))) );
    (* hook main path: hook_started through event_msg *)
    ( "hook started main path admits valid blocked run",
      match
        Proto.event_msg_of_json
          (hook_event "hook_started"
             [ ("turn_id", J.String "turn-1");
               ("run", obj valid_hook_fields) ])
      with
      | Ok (Proto.HookStarted_event e) ->
          e.Proto.turn_id = Some "turn-1"
          && e.Proto.run.Payloads.hrs_status
             = Payloads.Hook_run_blocked
      | _ -> false );
    ( "hook started main path intercepts malformed run",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (hook_event "hook_started"
               [ ("turn_id", J.Null);
                 ( "run",
                   replace_field valid_hook_fields "status"
                     (J.String "blockedx") ) ]))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (hook_event "hook_started" [ ("turn_id", J.Null) ])) );
    ( "hook started rejects non-string turn id missing is none",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (hook_event "hook_started"
               [ ("turn_id", J.Number "7");
                 ("run", obj valid_hook_fields) ]))
      && (match
            Proto.event_msg_of_json
              (hook_event "hook_started"
                 [ ("run", obj valid_hook_fields) ])
          with
          | Ok (Proto.HookStarted_event e) -> e.Proto.turn_id = None
          | _ -> false) );
    (* hook sub path: hook_completed through event_msg *)
    ( "hook completed sub path admits valid run",
      match
        Proto.event_msg_of_json
          (hook_event "hook_completed"
             [ ("turn_id", J.Null); ("run", obj valid_hook_fields) ])
      with
      | Ok (Proto.HookCompleted_event e) ->
          e.Proto.turn_id = None
          && e.Proto.run.Payloads.hrs_id = "hook-1"
      | _ -> false );
    ( "hook completed sub path intercepts near-miss entry kind",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (hook_event "hook_completed"
               [ ("turn_id", J.Null);
                 ( "run",
                   replace_field valid_hook_fields "entries"
                     (J.Array
                        [ obj
                            [ ("kind", J.String "feedbackk");
                              ("text", J.String "x") ] ]) ) ]))
      && (match
            Proto.event_msg_of_json
              (hook_event "hook_completed"
                 [ ("run", obj valid_hook_fields) ])
          with
          | Ok (Proto.HookCompleted_event e) -> e.Proto.turn_id = None
          | _ -> false) );
    (* ---- round 52: agent status / collab strictness ---- *)
    ( "agent status completed rejects non-string payload",
      is_error_safe (fun () ->
          Payloads.agent_status_of_json
            (obj [ ("completed", J.Number "7") ]))
      && Payloads.agent_status_of_json
           (obj [ ("completed", J.Null) ])
         = Ok (Payloads.Agent_completed None) );
    ( "agent status rejects second variant key and near-miss",
      is_error_safe (fun () ->
          Payloads.agent_status_of_json
            (obj
               [ ("completed", J.Null);
                 ("errored", J.String "boom") ]))
      && is_error_safe (fun () ->
             Payloads.agent_status_of_json (J.String "runningg"))
      && is_error_safe (fun () ->
             Payloads.agent_status_of_json
               (obj [ ("errored", J.Number "7") ])) );
    ( "collab status entry requires thread id and typed optionals",
      is_error_safe (fun () ->
          Payloads.collab_agent_status_entry_of_json
            (obj [ ("status", J.String "running") ]))
      && is_error_safe (fun () ->
             Payloads.collab_agent_status_entry_of_json
               (obj
                  [ ("thread_id", J.String "t-1");
                    ("agent_nickname", J.Number "7");
                    ("status", J.String "running") ]))
      && is_error_safe (fun () ->
             Payloads.collab_agent_status_entry_of_json
               (obj [ ("thread_id", J.String "t-1") ])) );
    ( "collab status entry alias control and duplicate role",
      (match
         Payloads.collab_agent_status_entry_of_json
           (obj
              [ ("thread_id", J.String "t-1");
                ("agent_type", J.String "worker");
                ("status", J.String "running") ])
       with
       | Ok e -> e.Payloads.case_agent_role = Some "worker"
       | Error _ -> false)
      && is_error_safe (fun () ->
             Payloads.collab_agent_status_entry_of_json
               (obj
                  [ ("thread_id", J.String "t-1");
                    ("agent_role", J.String "worker");
                    ("agent_type", J.String "worker");
                    ("status", J.String "running") ])) );
    ( "collab agent ref requires thread id and typed optionals",
      is_error_safe (fun () ->
          Payloads.collab_agent_ref_of_json
            (obj [ ("agent_nickname", J.String "n") ]))
      && is_error_safe (fun () ->
             Payloads.collab_agent_ref_of_json
               (obj
                  [ ("thread_id", J.String "t-1");
                    ("agent_role", J.Number "7") ])) );
    ( "agent statuses map rejects invalid value and non-object",
      is_error_safe (fun () ->
          Payloads.agent_statuses_of_json
            (obj [ ("00000000-0000-7000-8000-000000000002", J.String "runningg") ]))
      && is_error_safe (fun () ->
             Payloads.agent_statuses_of_json (J.Array []))
      && Payloads.agent_statuses_of_json
           (obj [ ("00000000-0000-7000-8000-000000000002", J.String "running") ])
         = Ok [ ("00000000-0000-7000-8000-000000000002", Payloads.Agent_running) ] );
    ( "collab spawn end intercepts unknown status via event",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (hook_event "collab_agent_spawn_end"
               [ ("call_id", J.String "c-1");
                 ("sender_thread_id", J.String "t-0");
                 ("new_thread_id", J.Null);
                 ("prompt", J.String "p");
                 ("model", J.String "m");
                 ("reasoning_effort", J.String "medium");
                 ("status", J.String "runningg") ])) );
    ( "collab waiting end intercepts invalid entry via event",
      is_error_safe (fun () ->
          Proto.event_msg_of_json
            (hook_event "collab_waiting_end"
               [ ("sender_thread_id", J.String "t-0");
                 ("call_id", J.String "c-1");
                 ( "agent_statuses",
                   J.Array
                     [ obj
                         [ ("thread_id", J.String "t-1");
                           ("status", J.String "runningg") ] ] );
                 ("statuses", obj []) ]))
      && is_error_safe (fun () ->
             Proto.event_msg_of_json
               (hook_event "collab_waiting_end"
                  [ ("sender_thread_id", J.String "t-0");
                    ("call_id", J.String "c-1");
                    ( "statuses",
                      obj [ ("t-1", J.String "runningg") ] ) ])) );
    ( "wiring registry round52 hook points have callers",
      List.length wiring_registry = 17
      && List.for_all
           (fun name -> List.mem_assoc name wiring_registry)
           [ "event_msg_of_json"; "hook_run_summary_of_json";
             "agent_status_of_json"; "hook_run_gate" ] );
  ]

let check_count = List.length checks
