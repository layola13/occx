(* Protocol unit-test surface round 12 (2026-12-27, protocol
   line): strict / absent-wire probing of the last remaining
   zero-upstream-test protocol-crate production files:
   legacy_events.rs and permissions/{deny_read_validator,
   enforcement,path_access,protected_targets}.rs.  No upstream
   cases are transcribed (these files have none), so the 399
   denominator is unchanged; every pin is the upstream
   production semantics read directly from those files,
   semantic 1:1, no assertion weakened to pass.
   Lion four-way: pure semantics 24 checks; mock IO 5 checks
   (the protected-targets filesystem probe is injected, the
   mock point outside the object under test); blocked 0 in
   this surface (the single blocked case stays the round-2
   macOS intersection case; Seatbelt/macOS arms are pinned
   through the convention-parameterized bodies); impl detail 0.
   Fail-open surfaces: a moderated answer must never lose its
   wellbeing results or split into unmoderated events; an
   in-progress / unknown-status item must never fabricate a
   completion; null MCP result+error must never fabricate an
   Err; an equally specific deny must never lose to a write
   grant; an invalid required deny glob must never validate;
   a metadata symlink fold must never leave a Linux-mount
   root writable through a link ancestor.  Deviations are
   fixed in production bodies, never in these pins. *)

module J = Codex_json
module Models = Codex_models
module Aux = Codex_protocol_auxiliary_types
module Legacy = Codex_legacy_event_conversion
module Enforcement = Codex_permissions_enforcement
module Executor = Codex_permissions_executor_target
module Uri_matcher = Codex_permissions_uri_matcher
module Uri = Codex_path_uri
module Protected = Codex_permissions_protected_targets

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let field j k = J.find k j
let read = Models.Access_read
let write = Models.Access_write
let deny = Models.Access_deny
let entry path access = Models.fs_entry path access
let path_entry path access = entry (Models.Fs_path path) access
let special value access = entry (Models.Fs_special value) access
let glob_entry pattern = entry (Models.Fs_glob_pattern pattern) deny
let restricted entries = Models.fs_policy_restricted entries

let aux_ctx : Aux.policy_context =
  { ctx_cwd = "/work";
    ctx_workspace_roots = [ "/work" ];
    ctx_user_home_dir = Some "/home/u";
    ctx_temporary_directories = Some [ "/tmp" ] }

let uri s =
  match Uri.path_uri_parse s with
  | Ok u -> u
  | Error _ -> Uri.from_abs_path "/"

let uri_ctx cwd : Uri_matcher.uri_context =
  { uc_cwd = uri cwd;
    uc_workspace_roots = [ uri cwd ];
    uc_user_home_dir = None;
    uc_temporary_directories = Some [ uri "file:///tmp" ] }

(* ---------- legacy_events.rs ---------- *)

let checks_legacy =
  [
    ( "legacy_moderated_agent_single_event_results_kept",
      (* Moderation collapses the parts into one event carrying
         promptWellbeingResults under its wire name, omitted
         when None; display omitted when null. *)
      (match
         Legacy.agent_message_as_legacy_events
           (parse
              {|{"id":"m1","content":[{"type":"text","text":"a"},{"type":"text","text":"b"}],"moderation":{"promptWellbeingResults":[{"inputItemId":"i1"}],"moderated":true,"display":null},"phase":null}|})
       with
       | [ ev ] ->
           field ev "message" = Some (J.String "ab")
           && (match field ev "moderation" with
               | Some moderation ->
                   field moderation "item_id" = Some (J.String "m1")
                   && field moderation "promptWellbeingResults"
                      = Some
                          (J.Array
                             [ parse {|{"inputItemId":"i1"}|} ])
                   && field moderation "prompt_wellbeing_results" = None
                   && field moderation "moderated" = Some (J.Bool true)
                   && field moderation "display" = None
               | None -> false)
       | _ -> false)
      && (match
            Legacy.agent_message_as_legacy_events
              (parse
                 {|{"id":"m2","content":[{"type":"text","text":"x"}],"moderation":{"moderated":false}}|})
          with
          | [ ev ] -> (
              match field ev "moderation" with
              | Some moderation ->
                  field moderation "promptWellbeingResults" = None
                  && field moderation "prompt_wellbeing_results" = None
              | None -> false)
          | _ -> false) );
    ( "legacy_unmoderated_agent_per_text_part",
      let events =
        Legacy.agent_message_as_legacy_events
          (parse
             {|{"id":"m1","content":[{"type":"text","text":"a"},{"type":"text","text":"b"}],"moderation":null,"phase":"final_answer"}|})
      in
      List.map (fun ev -> field ev "message") events
      = [ Some (J.String "a"); Some (J.String "b") ]
      && List.for_all
           (fun ev ->
             field ev "moderation" = None
             && field ev "phase" = Some (J.String "final_answer"))
           events );
    ( "legacy_unknown_status_never_fabricates_completion",
      (* Dynamic/collab/file-change end events exist only for
         the upstream terminal status spellings; absent,
         in_progress and forged statuses decline.  Collab
         interrupted is terminal upstream. *)
      List.for_all
        (fun status ->
          let item =
            parse
              (Printf.sprintf
                 {|{"id":"d1","tool":"t","status":%s}|} status)
          in
          Legacy.dynamic_tool_call_as_legacy_response_event item "turn" 1L
          = None)
        [ {|"in_progress"|}; {|"done"|}; "null"; "7" ]
      && Legacy.dynamic_tool_call_as_legacy_response_event
           (parse {|{"id":"d1","tool":"t"}|}) "turn" 1L
         = None
      && Legacy.dynamic_tool_call_as_legacy_response_event
           (parse {|{"id":"d1","tool":"t","status":"failed"}|})
           "turn" 1L
         <> None
      && List.for_all
           (fun status ->
             Legacy.collab_as_legacy_end_event
               (parse
                  (Printf.sprintf
                     {|{"id":"c1","tool":"wait","status":%s,"sender_thread_id":"s"}|}
                     status))
               1L
             = None)
           [ {|"in_progress"|}; {|"done"|}; "null" ]
      && Legacy.collab_as_legacy_end_event
           (parse
              {|{"id":"c1","tool":"wait","status":"interrupted","sender_thread_id":"s"}|})
           1L
         <> None
      && List.for_all
           (fun status ->
             Legacy.file_change_as_legacy_end_event
               (parse
                  (Printf.sprintf {|{"id":"f1","status":%s}|} status))
               "turn"
             = None)
           [ {|"in_progress"|}; {|"done"|}; "null"; "true" ]
      && (match
            Legacy.file_change_as_legacy_end_event
              (parse {|{"id":"f1","status":"declined"}|}) "turn"
          with
          | Some ev -> field ev "success" = Some (J.Bool false)
          | None -> false) );
    ( "legacy_mcp_end_nulls_decline_result_wins",
      (* Option result/error: both null (or absent) declines;
         a present result wins over a present error; an error
         alone is Err(message); missing duration declines. *)
      let item extra =
        parse
          (Printf.sprintf
             {|{"id":"t1","server":"s","tool":"x","arguments":null,%s}|}
             extra)
      in
      Legacy.mcp_as_legacy_end_event
        (item {|"result":null,"error":null,"duration":{"secs":1,"nanos":0}|})
        "turn"
      = None
      && Legacy.mcp_as_legacy_end_event
           (item {|"duration":{"secs":1,"nanos":0}|}) "turn"
         = None
      && Legacy.mcp_as_legacy_end_event
           (item {|"result":{"content":[]}|}) "turn"
         = None
      && (match
            Legacy.mcp_as_legacy_end_event
              (item
                 {|"result":{"content":[]},"error":{"message":"boom"},"duration":{"secs":1,"nanos":0}|})
              "turn"
          with
          | Some ev -> (
              match field ev "result" with
              | Some result -> field result "Ok" <> None
              | None -> false)
          | None -> false)
      && (match
            Legacy.mcp_as_legacy_end_event
              (item
                 {|"result":null,"error":{"message":"boom"},"duration":{"secs":1,"nanos":0}|})
              "turn"
          with
          | Some ev -> (
              match field ev "result" with
              | Some result ->
                  field result "Err" = Some (J.String "boom")
              | None -> false)
          | None -> false) );
    ( "legacy_command_end_defaults_and_decline",
      Legacy.command_execution_as_legacy_end_event
        (parse {|{"id":"e1","status":"in_progress"}|}) "turn" 5L
      = None
      && Legacy.command_execution_as_legacy_end_event
           (parse {|{"id":"e1","status":"done"}|}) "turn" 5L
         = None
      && (match
            Legacy.command_execution_as_legacy_end_event
              (parse {|{"id":"e1","status":"completed"}|}) "turn" 5L
          with
          | Some ev ->
              field ev "aggregated_output" = Some (J.String "")
              && field ev "exit_code" = Some (J.int64 0L)
              && field ev "status" = Some (J.String "completed")
          | None -> false) );
    ( "legacy_collab_private_and_receiverless_decline",
      List.for_all
        (fun tool ->
          let item =
            parse
              (Printf.sprintf
                 {|{"id":"c1","tool":"%s","status":"completed","sender_thread_id":"s","receiver_thread_ids":["r"]}|}
                 tool)
          in
          Legacy.collab_as_legacy_begin_event item 1L = None
          && Legacy.collab_as_legacy_end_event item 2L = None)
        [ "send_message"; "followup_task"; "interrupt_agent";
          "list_agents" ]
      && List.for_all
           (fun tool ->
             let item =
               parse
                 (Printf.sprintf
                    {|{"id":"c1","tool":"%s","status":"completed","sender_thread_id":"s","receiver_thread_ids":[]}|}
                    tool)
             in
             Legacy.collab_as_legacy_begin_event item 1L = None
             && Legacy.collab_as_legacy_end_event item 2L = None)
           [ "send_input"; "resume_agent"; "close_agent" ]
      && (match
            Legacy.collab_as_legacy_end_event
              (parse
                 {|{"id":"c1","tool":"spawn_agent","status":"completed","sender_thread_id":"s","receiver_thread_ids":[]}|})
              2L
          with
          | Some ev ->
              field ev "new_thread_id" = Some J.Null
              && field ev "status" = Some (J.String "not_found")
          | None -> false) );
    ( "legacy_reasoning_raw_gate_and_lifecycle_ownership",
      let reasoning =
        parse
          {|{"type":"Reasoning","id":"r1","summary_text":["s1"],"raw_content":["raw1"]}|}
      in
      List.length (Legacy.turn_item_as_legacy_events reasoning false) = 1
      && List.length (Legacy.turn_item_as_legacy_events reasoning true) = 2
      && List.for_all
           (fun ty ->
             Legacy.turn_item_as_legacy_events
               (parse (Printf.sprintf {|{"type":"%s","id":"x"}|} ty))
               true
             = [])
           [ "CommandExecution"; "DynamicToolCall";
             "CollabAgentToolCall"; "SubAgentActivity";
             "EnteredReviewMode"; "ExitedReviewMode"; "Plan";
             "FunctionCallOutput"; "HookPrompt"; "Extension";
             "ForgedItem" ]
      && List.for_all
           (fun ty ->
             Legacy.event_msg_as_legacy_events
               (parse (Printf.sprintf {|{"type":"%s"}|} ty))
               true
             = [])
           [ "agent_message_content_delta";
             "reasoning_content_delta";
             "reasoning_raw_content_delta"; "agent_message";
             "forged_event" ] );
    ( "legacy_review_events_only_on_completion",
      let started item =
        Legacy.event_msg_as_legacy_events
          (J.Object
             [ ("type", J.String "item_started");
               ("turn_id", J.String "turn");
               ("started_at_ms", J.int64 1L);
               ("item", item) ])
          false
      in
      let completed item =
        Legacy.event_msg_as_legacy_events
          (J.Object
             [ ("type", J.String "item_completed");
               ("turn_id", J.String "turn");
               ("completed_at_ms", J.int64 2L);
               ("item", item) ])
          false
      in
      let entered =
        parse
          {|{"type":"EnteredReviewMode","id":"r1","target":{"type":"uncommittedChanges"},"user_facing_hint":"hint"}|}
      in
      started entered = []
      && (match completed entered with
          | [ ev ] ->
              field ev "type" = Some (J.String "entered_review_mode")
              && field ev "turn_id" = Some (J.String "turn")
              && field ev "item_id" = Some (J.String "r1")
          | _ -> false) );
  ]

(* ---------- deny_read_validator.rs ---------- *)

let checks_validator =
  [
    ( "validator_first_readable_beats_missing_required",
      let required = restricted [ path_entry "/work/secret" deny ] in
      let selected =
        restricted
          [ path_entry "/work/secret/key" read;
            path_entry "/work/other" read ]
      in
      Enforcement.deny_read_validate aux_ctx ~required selected
      = Error (Enforcement.Violation_readable_path "/work/secret/key")
      && Enforcement.deny_read_validate aux_ctx ~required
           (restricted [ path_entry "/work/other" read ])
         = Error Enforcement.Violation_missing_required_deny
      && Enforcement.deny_read_validate aux_ctx ~required
           (restricted
              [ path_entry "/work/secret" deny;
                path_entry "/work/other" read ])
         = Ok () );
    ( "validator_equal_deny_does_not_exempt_readable_grant",
      (* Symbolic entries are not expanded and an equally
         specific deny in the selected policy does not exempt
         the concrete readable grant. *)
      let required = restricted [ path_entry "/work/secret" deny ] in
      let selected =
        restricted
          [ path_entry "/work/secret" deny;
            path_entry "/work/secret" read;
            special Models.Special_root read ]
      in
      Enforcement.deny_read_validate aux_ctx ~required selected
      = Error (Enforcement.Violation_readable_path "/work/secret")
      && Enforcement.deny_read_validate aux_ctx ~required
           (restricted
              [ path_entry "/work/secret" deny;
                special Models.Special_root read ])
         = Ok () );
    ( "validator_required_entry_presence_is_exact",
      let required = restricted [ path_entry "/work/secret" deny ] in
      Enforcement.deny_read_validate aux_ctx ~required
        (restricted [ path_entry "/work/secret" read ])
      <> Ok ()
      && Enforcement.deny_read_validate aux_ctx ~required
           (restricted
              [ Models.fs_entry_skip_missing
                  (Models.Fs_path "/work/secret") deny ])
         = Error Enforcement.Violation_missing_required_deny );
    ( "validator_context_denials_slash_tmp_convention",
      let slash_tmp = restricted [ special Models.Special_slash_tmp deny ] in
      Enforcement.has_context_read_denials aux_ctx slash_tmp
      && not
           (Enforcement.has_context_read_denials
              { aux_ctx with ctx_cwd = "C:\\work" } slash_tmp)
      && not
           (Enforcement.has_context_read_denials aux_ctx
              Models.fs_policy_unrestricted)
      && not
           (Enforcement.has_context_read_denials aux_ctx
              (restricted [ path_entry "/work/secret" read ])) );
    ( "validator_invalid_required_glob_never_validates",
      (* DenyReadValidator::new prepares strict and errors;
         no selected shape (even one with no readable concrete
         grant) may validate against a malformed required
         deny glob, and validate_managed propagates the
         preparation error verbatim, not the shadowed wording. *)
      let required = restricted [ glob_entry "/work/**a/*.key" ] in
      is_error
        (Enforcement.deny_read_validate aux_ctx ~required
           (restricted [ glob_entry "/work/**a/*.key" ]))
      && is_error
           (Enforcement.deny_read_validate aux_ctx ~required
              (restricted
                 [ glob_entry "/work/**a/*.key";
                   special Models.Special_root read ]))
      && (match
            Enforcement.validate_managed_deny_read aux_ctx ~required
              (restricted [ glob_entry "/work/**a/*.key" ])
          with
          | Error message ->
              message <> Enforcement.shadowed_message
              && String.length message > 0
          | Ok () -> false)
      && is_error
           (Executor.deny_read_validator_new
              (uri_ctx "file:///work") required) );
    ( "validator_cross_convention_grant_skipped",
      (* A readable grant whose convention differs from the
         executor cwd is not this validator's conflict. *)
      let required = restricted [ path_entry "/work/secret" deny ] in
      Enforcement.deny_read_validate aux_ctx ~required
        (restricted
           [ path_entry "/work/secret" deny;
             path_entry "C:\\work\\secret\\key" read ])
      = Ok () );
  ]

(* ---------- path_access.rs ---------- *)

let protected_matcher entries =
  let context : Protected.policy_context =
    { pc_cwd = "/work";
      pc_workspace_roots = [ "/work" ];
      pc_temporary_directories = Some [ "/tmp" ];
      pc_user_home_dir = Some "/home/u";
      pc_convention = Some Protected.Convention_posix;
      pc_path_convention =
        (fun path ->
          if String.length path > 0 && path.[0] = '/' then
            Some Protected.Convention_posix
          else None);
      pc_lexical_depth =
        (fun path ->
          if String.length path > 0 && path.[0] = '/' then
            Some (Protected.path_depth path)
          else None) }
  in
  Protected.path_access_matcher_new ~kind:Protected.Kind_restricted
    ~resolved_entries:(fun _ _ -> entries)
    ~is_opaque:(fun _ -> false) context
    { Protected.sp_kind = Protected.Kind_restricted; sp_entries = [] }

let checks_path_access =
  [
    ( "path_access_equal_depth_deny_wins_both_matchers",
      (* matching_rule max() over (depth, access): upstream
         declaration order read < write < deny, so an equally
         specific deny beats a write grant in either entry
         order, on the URI matcher and the callback matcher. *)
      let policy order =
        restricted
          (List.map (fun access -> path_entry "/work" access) order)
      in
      List.for_all
        (fun order ->
          Uri_matcher.resolve_access_uri (policy order)
            (uri "file:///work/file") (uri_ctx "file:///work")
          = deny
          && not
               (Uri_matcher.can_write_path_uri (policy order)
                  (uri "file:///work/file") (uri_ctx "file:///work")))
        [ [ write; deny ]; [ deny; write ]; [ read; write; deny ] ]
      && List.for_all
           (fun order ->
             Protected.resolve_access
               (protected_matcher
                  (List.map (fun access -> ("/work", access)) order))
               "/work/file"
             = Protected.Access_deny)
           [ [ Protected.Access_write; Protected.Access_deny ];
             [ Protected.Access_deny; Protected.Access_write ];
             [ Protected.Access_read; Protected.Access_write;
               Protected.Access_deny ] ] );
    ( "path_access_deepest_root_and_default_deny",
      let policy =
        restricted
          [ path_entry "/work" write; path_entry "/work/secret" deny;
            path_entry "/work/secret/public" read ]
      in
      let resolve path =
        Uri_matcher.resolve_access_uri policy (uri path)
          (uri_ctx "file:///work")
      in
      resolve "file:///work/src/main.ml" = write
      && resolve "file:///work/secret/key" = deny
      && resolve "file:///work/secret/public/readme" = read
      && resolve "file:///elsewhere/file" = deny
      && resolve "file:///work2/file" = deny );
    ( "path_access_convention_mismatch_denies_unrestricted_writes",
      let policy = restricted [ path_entry "/work" write ] in
      Uri_matcher.resolve_access_uri policy
        (uri "file:///C:/work/file") (uri_ctx "file:///work")
      = deny
      && Uri_matcher.resolve_access_uri Models.fs_policy_unrestricted
           (uri "file:///C:/work/file") (uri_ctx "file:///work")
         = write
      && Uri_matcher.resolve_access_uri Models.fs_policy_external
           (uri "file:///work/file") (uri_ctx "file:///work")
         = write );
    ( "path_access_metadata_denial_and_reopen",
      let policy =
        restricted [ path_entry "/work" write ]
      in
      let matcher =
        Uri_matcher.path_access_matcher_new policy
          (uri_ctx "file:///work")
      in
      Uri_matcher.metadata_write_denial_matcher matcher
        (uri "file:///work/.git/config")
      = Some Uri_matcher.Protected_git
      && not
           (Uri_matcher.can_write_path_matcher matcher
              (uri "file:///work/.git/config"))
      && Uri_matcher.can_write_path_matcher matcher
           (uri "file:///work/src/main.ml")
      && (let reopened =
            restricted
              [ path_entry "/work" write;
                path_entry "/work/.git" write ]
          in
          Uri_matcher.can_write_path_uri reopened
            (uri "file:///work/.git/config")
            (uri_ctx "file:///work"))
      && Uri_matcher.metadata_write_denial_matcher
           (Uri_matcher.path_access_matcher_new
              Models.fs_policy_unrestricted (uri_ctx "file:///work"))
           (uri "file:///work/.git/config")
         = None );
    ( "path_access_allows_reopening_needs_deeper_rule",
      let matcher entries = protected_matcher entries in
      let reopen entries requested can_write =
        Protected.allows_reopening (matcher entries)
          ~target:"/work/secret/public/file" ~denied:"/work/secret"
          ~requested ~can_write_local_path:(fun _ -> can_write)
      in
      (* An alias grant at the denied depth never suffices. *)
      not
        (reopen
           [ ("/work/secret", Protected.Access_read) ]
           Protected.Access_read true)
      && reopen
           [ ("/work/secret/public", Protected.Access_read) ]
           Protected.Access_read true
      && not
           (reopen
              [ ("/work/secret/public", Protected.Access_write) ]
              Protected.Access_write false)
      && reopen
           [ ("/work/secret/public", Protected.Access_write) ]
           Protected.Access_write true
      && not
           (reopen
              [ ("/work/secret/public", Protected.Access_write) ]
              Protected.Access_deny true)
      && not
           (Protected.allows_reopening
              (matcher
                 [ ("/work/other", Protected.Access_write) ])
              ~target:"/work/other/file" ~denied:"/work/secret"
              ~requested:Protected.Access_read
              ~can_write_local_path:(fun _ -> true)) );
  ]

(* ---------- enforcement.rs ---------- *)

let writable_root_paths resolved =
  List.map
    (fun root -> root.Enforcement.wr_root)
    resolved.Enforcement.rfp_writable_roots

let checks_enforcement =
  [
    ( "enforcement_presandbox_optional_read_flip_only",
      (* Optional-read (skip-missing) entries count as writable
         only for PreSandboxExecutable helper selection, never
         for launch projections; plain reads never flip. *)
      let policy =
        restricted
          [ Models.fs_entry_skip_missing (Models.Fs_path "/work/gitdir")
              read;
            path_entry "/work/plain" read ]
      in
      (match
         Enforcement.resolve_for_enforcement aux_ctx policy
           Enforcement.Projection_pre_sandbox_executable
       with
       | Ok resolved ->
           writable_root_paths resolved = [ "/work/gitdir" ]
       | Error _ -> false)
      && (match
            Enforcement.resolve_for_enforcement aux_ctx policy
              Enforcement.Projection_native
          with
          | Ok resolved -> writable_root_paths resolved = []
          | Error _ -> false)
      && (match
            Enforcement.resolve_for_enforcement aux_ctx policy
              Enforcement.Projection_linux_mounts
          with
          | Ok resolved -> writable_root_paths resolved = []
          | Error _ -> false) );
    ( "enforcement_full_disk_early_return_keeps_globs",
      let policy =
        { (restricted
             [ special Models.Special_root write;
               glob_entry "/work/**/*.key" ])
          with
          Models.glob_scan_max_depth = Some 3 }
      in
      (* A deny glob narrows full-disk write, so this is not
         the early return; the unrestricted kind is. *)
      (match
         Enforcement.resolve_for_enforcement aux_ctx policy
           Enforcement.Projection_native
       with
       | Ok resolved ->
           not resolved.Enforcement.rfp_has_full_disk_write_access
           && resolved.Enforcement.rfp_unreadable_globs <> []
           && resolved.Enforcement.rfp_glob_scan_max_depth = Some 3
       | Error _ -> false)
      && (match
            Enforcement.resolve_for_enforcement aux_ctx
              { Models.fs_policy_unrestricted with
                Models.glob_scan_max_depth = Some 2 }
              Enforcement.Projection_native
          with
          | Ok resolved ->
              resolved.Enforcement.rfp_has_full_disk_read_access
              && resolved.Enforcement.rfp_has_full_disk_write_access
              && resolved.Enforcement.rfp_readable_roots = []
              && resolved.Enforcement.rfp_writable_roots = []
              && resolved.Enforcement.rfp_unreadable_roots = []
              && resolved.Enforcement.rfp_glob_scan_max_depth = Some 2
          | Error _ -> false) );
    ( "enforcement_empty_and_deny_only_grant_nothing",
      (match
         Enforcement.resolve_for_enforcement aux_ctx (restricted [])
           Enforcement.Projection_native
       with
       | Ok resolved ->
           resolved.Enforcement.rfp_readable_roots = []
           && resolved.Enforcement.rfp_writable_roots = []
           && resolved.Enforcement.rfp_unreadable_roots = []
       | Error _ -> false)
      && (match
            Enforcement.resolve_for_enforcement aux_ctx
              (restricted [ path_entry "/work/secret" deny ])
              Enforcement.Projection_native
          with
          | Ok resolved ->
              resolved.Enforcement.rfp_readable_roots = []
              && resolved.Enforcement.rfp_writable_roots = []
              && resolved.Enforcement.rfp_unreadable_roots
                 = [ "/work/secret" ]
          | Error _ -> false) );
    ( "enforcement_linux_mounts_unassigned_reads",
      let policy =
        restricted
          [ path_entry "/work" write; path_entry "/elsewhere" read ]
      in
      match
        Enforcement.resolve_for_linux_mounts aux_ctx policy None
      with
      | Ok (resolved, unassigned) ->
          writable_root_paths resolved = [ "/work" ]
          && unassigned = [ "/elsewhere" ]
      | Error _ -> false );
  ]

(* ---------- protected_targets.rs (mock IO) ---------- *)

let mock_probe ~dirs ~files ~links ?(canonical = fun path -> path)
    ?(canonical_errors = []) () : Protected.fs_probe =
  { symlink_metadata =
      (fun path ->
        if List.mem_assoc path links then Ok (true, false)
        else if List.mem path dirs then Ok (false, true)
        else if List.mem path files then Ok (false, false)
        else Error "NotFound");
    read_link =
      (fun path ->
        match List.assoc_opt path links with
        | Some target -> Ok target
        | None -> Error "InvalidInput");
    canonicalize =
      (fun path ->
        match List.assoc_opt path canonical_errors with
        | Some kind -> Error kind
        | None ->
            if
              List.mem path dirs || List.mem path files
              || List.mem_assoc path links
            then Ok (canonical path)
            else Error "NotFound");
    is_git_pointer_file = (fun _ -> false);
    read_gitdir_pointer = (fun _ -> Ok None);
    normalize_system_aliases = (fun path -> Ok path) }

let checks_protected =
  [
    ( "protected_resolve_denied_missing_suffix_and_cycle",
      let probe =
        mock_probe ~dirs:[ "/"; "/work" ] ~files:[]
          ~links:[ ("/work/loop", "loop") ] ()
      in
      Protected.resolve_denied_path probe ~is_macos:false
        ~is_linux:true "/work/missing/deep/secret"
      = Ok "/work/missing/deep/secret"
      && (match
            Protected.resolve_denied_path probe ~is_macos:false
              ~is_linux:true "/work/loop/secret"
          with
          | Error message ->
              message = "cyclic denied path /work/loop/secret"
          | Ok _ -> false) );
    ( "protected_resolve_denied_parent_below_unresolved_errors",
      let probe =
        mock_probe ~dirs:[ "/"; "/work" ] ~files:[] ~links:[] ()
      in
      is_error
        (Protected.resolve_denied_path probe ~is_macos:false
           ~is_linux:true "/work/missing/../secret") );
    ( "protected_ambient_folded_subpath_link_falls_back",
      (* protect_ambient_metadata checks the subpaths the fold
         just added: a folded exclusion under a symlink
         ancestor cannot be pinned by a Linux mount, so the
         whole root stays read-only. *)
      let probe =
        mock_probe
          ~dirs:[ "/"; "/work"; "/work/real"; "/work/real/.git" ]
          ~files:[]
          ~links:
            [ ("/work/.git", "sub/.git"); ("/work/sub", "real") ]
          ()
      in
      let root : Enforcement.writable_root =
        { wr_root = "/work";
          wr_read_only_subpaths = [];
          wr_protected_entries = [];
          wr_protected_metadata_names = [ ".git" ] }
      in
      let protected =
        Protected.protect_ambient_metadata probe ~is_macos:false
          ~is_linux:true root Protected.Linux_mounts
      in
      protected.Enforcement.wr_read_only_subpaths = [ "/work" ]
      && protected.Enforcement.wr_protected_metadata_names = [] );
    ( "protected_seatbelt_grant_strict_descendant_both_names",
      let entries : Protected.seatbelt_entries =
        { se_protected = [];
          se_denials =
            [ { sd_named = "/work/secret";
                sd_target = Some "/vault/secret";
                sd_spellings = [ "/work/secret"; "/vault/secret" ] } ] }
      in
      not
        (Protected.seatbelt_allows_grant entries "/work/secret"
           "/vault/secret/public")
      && not
           (Protected.seatbelt_allows_grant entries
              "/work/secret/public" "/vault/secret")
      && Protected.seatbelt_allows_grant entries
           "/work/secret/public" "/vault/secret/public"
      && not
           (Protected.seatbelt_allows_grant entries "/work/other"
              "/vault/secret/public")
      && Protected.seatbelt_allows_grant entries "/work/other"
           "/elsewhere/public" );
    ( "protected_seatbelt_denial_breaks_at_canonical_prefix",
      (* The spelling walk breaks at the first prefix that
         canonicalizes to itself; shallower prefixes are never
         probed (their errors cannot fail the denial). *)
      let probe =
        mock_probe ~dirs:[ "/"; "/a"; "/a/b" ] ~files:[] ~links:[]
          ~canonical_errors:[ ("/a", "PermissionDenied") ] ()
      in
      match
        Protected.seatbelt_denial_of_unreadable probe ~is_linux:false
          "/a/b/secret"
      with
      | Ok (_, denial) ->
          denial.Protected.sd_named = "/a/b/secret"
          && denial.Protected.sd_spellings = [ "/a/b/secret" ]
      | Error _ -> false );
    ( "protected_seatbelt_non_utf8_denial_errors",
      let probe =
        mock_probe ~dirs:[ "/"; "/a" ] ~files:[] ~links:[] ()
      in
      Protected.seatbelt_denial_of_unreadable probe ~is_linux:false
        "/a/\255secret"
      = Error Protected.seatbelt_utf8_deny_error );
  ]

let checks =
  checks_legacy @ checks_validator @ checks_path_access
  @ checks_enforcement @ checks_protected

(* Zero upstream cases in these files: nothing transcribed
   into the 399 denominator, which stays unchanged. *)
let transcribed_case_count = 0
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: the gate re-exports the legacy-event fanout so the
   cluster is reachable on the sub path, not only from the
   selfcheck. *)
let legacy_permissions_depth_gate wire =
  Legacy.event_msg_as_legacy_events wire false

let wiring_registry =
  [
    ("agent_message_as_legacy_events", "main");
    ("dynamic_tool_call_as_legacy_response_event", "main");
    ("collab_as_legacy_end_event", "main");
    ("file_change_as_legacy_end_event", "main");
    ("mcp_as_legacy_end_event", "main");
    ("event_msg_as_legacy_events", "main");
    ("deny_read_validate", "main");
    ("has_context_read_denials", "main");
    ("validate_managed_deny_read", "main");
    ("deny_read_validator_new", "main");
    ("resolve_access_uri", "main");
    ("metadata_write_denial_matcher", "main");
    ("allows_reopening", "main");
    ("resolve_for_enforcement", "main");
    ("resolve_for_linux_mounts", "main");
    ("resolve_denied_path", "main");
    ("protect_ambient_metadata", "main");
    ("seatbelt_allows_grant", "main");
    ("seatbelt_denial_of_unreadable", "main");
    ("legacy_permissions_depth_gate", "sub");
  ]
