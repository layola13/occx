(* Shallow-pin deepening round 12 (2026-12-24), protocol line:
   executable semantic 1:1 pins for 42 Registered_semantics cases:
   state delivered_prompt_tests.rs 4, extract.rs tests 16,
   model/thread_metadata.rs tests 4; rollout
   reverse_jsonl_scanner_tests.rs 9, model_context_tests.rs 7,
   rollout_file_name_tests.rs 1, maintenance_tests.rs 1. Each
   check is named by its upstream test fn and transcribes that
   test's assertion semantics against the production bodies:
   Codex_state_db delivered-prompt/extract fold,
   Codex_pubfn_residual_state_store automation_instructions /
   prefer_existing_explicit_title / diff_fields,
   Codex_state_thread_row_projection row conversion,
   Codex_rollout_reverse_jsonl_scanner,
   Codex_rollout_model_context_projection, rollout file-name
   render/parse, and the maintenance lock in
   Codex_rollout_filesystem.
   Modelled deltas pinned at their observable surface, as in prior
   rounds: typed items are fed to the extract fold (which renders
   events through wire JSON internally), delivered prompts as the
   FunctionCallOutput wire JSON, model-context records compared
   through canonical serde wire rendering (object field order is
   not observable in serde_json::Value), the scanner over an
   in-memory byte string, and Arc guard clones as a drop count
   (only the last drop releases). Current-dir-relative upstream
   cwd fixtures are pinned as the absolute paths they construct.
   ococ overlap registered only: ococ has no codex state/rollout
   projection surface; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Models = Codex_models
module Cfg = Codex_config_types
module Items = Codex_items
module Payloads = Codex_event_payloads
module Rollout = Codex_rollout
module Rollout_fs = Codex_rollout_filesystem
module State = Codex_state_db
module Residual = Codex_pubfn_residual_state_store
module Row = Codex_state_thread_row_projection
module Scanner = Codex_rollout_reverse_jsonl_scanner
module Model_context = Codex_rollout_model_context_projection

let all cases = List.for_all (fun ok -> ok) cases

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let rec canonical = function
  | J.Object fields ->
      J.Object
        (List.sort (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (key, value) -> (key, canonical value)) fields))
  | J.Array values -> J.Array (List.map canonical values)
  | other -> other

let json_eq a b = canonical a = canonical b

let field json key =
  match J.find key json with Some value -> value | None -> J.Null

let set_field json key value =
  match json with
  | J.Object fields ->
      J.Object
        (if List.mem_assoc key fields then
           List.map
             (fun (k, v) -> if k = key then (k, value) else (k, v))
             fields
         else fields @ [ (key, value) ])
  | _ -> J.Object [ (key, value) ]

let remove_field json key =
  match json with
  | J.Object fields ->
      J.Object (List.filter (fun (k, _) -> k <> key) fields)
  | _ -> json

let set_path json path value =
  let rec go json = function
    | [] -> value
    | key :: rest -> set_field json key (go (field json key) rest)
  in
  go json path

let remove_path json path =
  let rec go json = function
    | [] -> json
    | [ key ] -> remove_field json key
    | key :: rest -> set_field json key (go (field json key) rest)
  in
  go json path

let repeat text count =
  let buf = Buffer.create (String.length text * count) in
  for _ = 1 to count do
    Buffer.add_string buf text
  done;
  Buffer.contents buf

let replace_all text from repl =
  let n = String.length text and m = String.length from in
  let buf = Buffer.create n in
  let rec go i =
    if i >= n then ()
    else if i + m <= n && String.sub text i m = from then begin
      Buffer.add_string buf repl;
      go (i + m)
    end
    else begin
      Buffer.add_char buf text.[i];
      go (i + 1)
    end
  in
  go 0;
  Buffer.contents buf

(* ---------- state delivered_prompt_tests.rs ---------- *)

let output_item kind namespace name output =
  J.obj
    [
      ("id", J.some (J.String "output"));
      ("kind", J.opt (fun s -> J.String s) kind);
      ("name", J.some (J.String name));
      ("namespace", J.opt (fun s -> J.String s) namespace);
      ("output", J.some output);
    ]

let preview kind namespace name text =
  State.delivered_prompt_preview_of_output
    (output_item kind namespace name (J.String text))

let automation kind namespace name text =
  Residual.automation_instructions
    ~cron_instructions:State.cron_instructions
    ~heartbeat_instructions:State.heartbeat_instructions kind namespace
    name
    (J.obj
       [ ("type", J.some (J.String "text"));
         ("text", J.some (J.String text)) ])

let checks_delivered_prompt =
  [
    ( "delegated_previews_unwrap_only_recognized_inputs",
      let wrapped =
        "<codex_delegation>\n  <source_thread_id>source</source_thread_id>\n  <input>Check &lt;main&gt; &amp; &amp;lt;literal&amp;gt;</input>\n</codex_delegation>"
      in
      all
        (List.map
           (fun (namespace, name, text, expected) ->
             preview None namespace name text = expected
             && all
                  (List.map
                     (fun kind ->
                       preview (Some kind) namespace name text = None)
                     [ "automation"; "toolResult" ]))
           [
             ( Some "codex_app", "create_thread", wrapped,
               Some "Check <main> & &lt;literal&gt;" );
             ( Some "codex_tui", "send_message_to_thread", wrapped,
               Some "Check <main> & &lt;literal&gt;" );
             ( Some "codex_app", "create_thread", "plain &lt;text&gt;",
               Some "plain &lt;text&gt;" );
             (Some "codex_tui", "create_thread", "  ", None);
             (Some "other", "create_thread", wrapped, None);
             (None, "create_thread", wrapped, None);
             (Some "codex_app", "shell", wrapped, None);
             ( Some "codex_app", "create_thread",
               "<codex_delegation>incomplete",
               Some "<codex_delegation>incomplete" );
           ]) );
    ( "explicit_delegations_preview_text_without_requiring_a_known_tool",
      let content =
        J.Array
          [
            J.obj
              [ ("type", J.some (J.String "input_text"));
                ("text", J.some (J.String "Check the build.")) ];
          ]
      in
      all
        (List.map
           (fun (output, expected) ->
             State.delivered_prompt_preview_of_output
               (output_item (Some "delegation") None "assign" output)
             = expected
             && State.delivered_prompt_preview_of_output
                  (output_item None None "assign" output)
                = None)
           [
             (J.String "Check the build.", Some "Check the build.");
             (content, None);
             (J.String "  ", None);
             ( J.String
                 "<codex_delegation><source_thread_id>source</source_thread_id><source_orbit_id>orbit</source_orbit_id><input>Check &lt;main&gt;</input></codex_delegation>",
               Some "Check <main>" );
           ]) );
    ( "automation_instructions_preserve_verbatim_prompts",
      let prompt =
        "    git status\n    git diff\n\nCheck `&lt;main&gt;`.\n\n- Report <changes>"
      in
      let cron =
        Printf.sprintf
          "Automation: Review\r\nAutomation ID: review\r\nAutomation memory: /private/path\r\nLast run: never\r\n\r\n%s"
          prompt
      in
      let heartbeat =
        Printf.sprintf
          "<heartbeat>\r\n<current_time_iso>2026-12-14T12:00:00Z</current_time_iso>\r\n<instructions>\r\n%s\r\n</instructions>\r\n</heartbeat>"
          prompt
      in
      let desktop_heartbeat =
        Printf.sprintf
          "<heartbeat>\n  <automation_id>review</automation_id>\n  <current_time_iso>2026-12-14T12:00:00Z</current_time_iso>\n  <instructions>\n%s\n  </instructions>\n</heartbeat>\n"
          prompt
      in
      let compact_heartbeat =
        Printf.sprintf
          "<heartbeat><current_time_iso>now</current_time_iso><instructions>%s</instructions></heartbeat>"
          prompt
      in
      all
        (List.map
           (fun text ->
             automation (Some "automation") (Some "tasks") "assign" text
             = Some prompt
             && automation None (Some "tasks") "assign" text = None
             && automation (Some "toolResult") (Some "agent")
                  "automation_run" text
                = None)
           [ cron; heartbeat; desktop_heartbeat; compact_heartbeat ]) );
    ( "automation_instructions_reject_incomplete_or_empty_envelopes",
      all
        (List.map
           (fun text ->
             automation (Some "automation") (Some "agent")
               "automation_run" text
             = None)
           [
             "Automation: Daily\nAutomation ID: daily\nAutomation memory: /private/path\nLast run: never\n\n   ";
             "Automation: Daily\nAutomation ID: daily\n\nAutomation memory: /private/path\nLast run: never\n\nCheck the build.";
             "Automation: Daily\nAutomation ID: x\nAutomation memory: x\nLast run: never\n\nNotes\nAutomation ID: daily\nAutomation memory: /private/path\nLast run: never\n\nCheck the build.";
             "<heartbeat><instructions>Check the build.</instructions></heartbeat>";
             "<heartbeat><current_time_iso>now</current_time_iso><instructions>Check the build.</heartbeat>";
             "<heartbeat><current_time_iso>now</current_time_iso><instructions> </instructions></heartbeat>";
           ]) );
  ]

(* ---------- state extract.rs tests ---------- *)

let test_thread_id = "00000000-0000-0000-0000-00000000002a"
let user_message_begin = "## My request for Codex:"

let metadata_for_test () =
  let base =
    State.builder_build ~rollout_path:"/tmp/a.jsonl"
      ~created_at_ms:1_735_689_600_000L ~source:"cli" None
      ~default_provider:"openai"
  in
  {
    base with
    State.id = test_thread_id;
    cwd = "/tmp";
    cli_version = Some "0.0.0";
    tokens_used = 1L;
  }

let apply metadata item =
  State.apply_rollout_item ~default_provider:"test-provider" metadata item

let event_item event =
  Rollout.Item_event_msg { event; rejected_audio_file_ids = [] }

let user_message_event ?(images = None) ?(audio = None) message =
  Proto.User_message_event
    {
      Proto.user_message_event_default with
      message;
      images;
      audio;
    }

let completed_item thread_id item =
  Proto.ItemCompleted_event
    {
      thread_id;
      turn_id = "turn-1";
      item;
      content_token_count = None;
      started_at_ms = Some 0L;
      completed_at_ms = 0L;
      extra = [];
    }

let user_message_item text =
  Items.Item_user_message
    {
      Items.umi_id = "";
      umi_client_id = None;
      umi_content =
        [ Models.User_text { text; text_elements = [] } ];
    }

let session_meta_item id source ?(cwd = "") ?(originator = "")
    ?(cli_version = "") ?(model_provider = None) () =
  let meta =
    {
      (Proto.session_meta_default ()) with
      Proto.session_id = id;
      id;
      cwd;
      originator;
      cli_version;
      source;
      model_provider;
    }
  in
  Rollout.Item_session_meta { Proto.meta; git = None }

let turn_context_item ?(effort = None) cwd approval_policy
    permission_profile model =
  Rollout.Item_turn_context
    {
      Proto.turn_id = Some "turn-1";
      root_turn_id = None;
      direct_only_tool_namespaces = None;
      disabled_plugin_ids = None;
      cwd;
      approval_policy;
      approvals_reviewer = None;
      permission_profile = Some permission_profile;
      legacy_sandbox_policy = None;
      active_permission_profile = None;
      model;
      comp_hash = None;
      collaboration_mode = None;
      multi_agent_version = None;
      realtime_active = None;
      cyber_access_program = None;
      effort;
      summary = Some Cfg.Summary_auto;
    }

let sandbox_json profile =
  J.to_string (Models.permission_profile_to_json profile)

let checks_extract =
  [
    ( "response_item_user_messages_do_not_set_title_or_first_user_message",
      let metadata =
        apply (metadata_for_test ())
          (Rollout.Item_response_item
             {
               item =
                 Models.Message
                   {
                     encrypted_content = None;
                     status = None;
                     id = None;
                     role = "user";
                     content =
                       [
                         Models.Input_text
                           { text = "hello from response item" };
                       ];
                     phase = None;
                     passthrough = None;
                   };
               metadata = None;
             })
      in
      metadata.State.first_user_message = None
      && metadata.preview = None && metadata.title = "" );
    ( "event_msg_user_messages_set_title_and_first_user_message",
      let metadata =
        apply (metadata_for_test ())
          (event_item
             (user_message_event ~images:(Some [])
                (user_message_begin ^ " actual user request")))
      in
      metadata.State.first_user_message = Some "actual user request"
      && metadata.preview = Some "actual user request"
      && metadata.title = "actual user request" );
    ( "delegated_turn_preview_preserves_user_message_metadata",
      let start = metadata_for_test () in
      let step (metadata, expected) text =
        let item =
          event_item
            (completed_item metadata.State.id
               (Items.Item_function_call_output
                  {
                    Items.fcoi_id = "output-1";
                    fcoi_name = "create_thread";
                    fcoi_namespace = Some "codex_app";
                    fcoi_kind = None;
                    fcoi_is_steer = false;
                    fcoi_output = Models.Fco_text text;
                  }))
        in
        let metadata = apply metadata item in
        let expected =
          if text = "delegated task" then
            { expected with State.preview = Some text }
          else expected
        in
        (metadata, expected, State.rollout_item_affects_thread_metadata item
          && metadata = expected)
      in
      let metadata, expected, oks =
        List.fold_left
          (fun (m, e, oks) text ->
            let m, e, ok = step (m, e) text in
            (m, e, ok :: oks))
          (start, start, [])
          [ "  "; "delegated task"; "later output" ]
      in
      let metadata =
        apply metadata
          (event_item (user_message_event "actual user follow-up"))
      in
      let expected =
        {
          expected with
          State.first_user_message = Some "actual user follow-up";
          title = "actual user follow-up";
          (* has_user_event is the SQLite column the OCaml record
             carries beside upstream ThreadMetadata. *)
          has_user_event = true;
        }
      in
      all oks && metadata = expected );
    ( "completed_user_message_items_set_title_and_first_user_message",
      let metadata =
        apply (metadata_for_test ())
          (event_item
             (completed_item "00000000-0000-0000-0000-000000000000"
                (user_message_item
                   (user_message_begin ^ " actual user request"))))
      in
      metadata.State.first_user_message = Some "actual user request"
      && metadata.preview = Some "actual user request"
      && metadata.title = "actual user request" );
    ( "guardian_projection_skips_prompts_and_preserves_custom_names",
      let thread_id = "00000000-0000-0000-0000-0000000000aa" in
      let source = Proto.Source_sub_agent (Proto.Sub_other "guardian") in
      let meta =
        {
          (Proto.session_meta_default ()) with
          Proto.session_id = thread_id;
          id = thread_id;
          source;
        }
      in
      let metadata =
        State.builder_build ~rollout_path:"" ~created_at_ms:0L
          ~source:(State.source_to_db_string source) (Some meta)
          ~default_provider:"test-provider"
      in
      let session_meta =
        Rollout.Item_session_meta { Proto.meta; git = None }
      in
      let metadata = apply metadata session_meta in
      let expected =
        {
          metadata with
          State.title = State.guardian_thread_title;
          name = None;
          preview = Some State.guardian_thread_preview;
          first_user_message = None;
        }
      in
      let user = user_message_item "large synthetic guardian prompt" in
      let after_events =
        List.fold_left apply metadata
          [
            event_item
              (user_message_event "large synthetic guardian prompt");
            event_item (completed_item thread_id user);
          ]
      in
      let row title first =
        J.obj
          [
            ("title", J.some (J.String title));
            ( "first_user_message",
              J.opt (fun s -> J.String s) first );
            ( "source",
              J.some (J.String (State.source_to_db_string source)) );
          ]
      in
      let preferred =
        Residual.prefer_existing_explicit_title
          ~metadata_is_guardian_review:(fun m ->
            State.is_guardian_review_source
              (Option.value (J.opt_string m "source") ~default:""))
          (row State.guardian_thread_title None)
          (row "Named Guardian review" None)
      in
      let renamed =
        {
          after_events with
          State.title = "Named Guardian review";
          name = Some "Named Guardian review";
        }
      in
      after_events = expected
      && J.opt_string preferred "title" = Some "Named Guardian review"
      && apply renamed session_meta = renamed );
    ( "event_msg_image_only_user_message_sets_image_placeholder_preview",
      let metadata =
        apply (metadata_for_test ())
          (event_item
             (user_message_event
                ~images:(Some [ "https://example.com/image.png" ])
                ""))
      in
      metadata.State.first_user_message = Some "[Image]"
      && metadata.preview = Some "[Image]" && metadata.title = "" );
    ( "event_msg_audio_only_user_message_sets_audio_placeholder_preview",
      let metadata =
        apply (metadata_for_test ())
          (event_item
             (user_message_event
                ~audio:(Some [ "https://example.com/audio.mp3" ])
                ""))
      in
      metadata.State.first_user_message = Some "[Audio]"
      && metadata.preview = Some "[Audio]" && metadata.title = "" );
    ( "event_msg_blank_user_message_without_images_keeps_first_user_message_empty",
      let metadata =
        apply (metadata_for_test ())
          (event_item
             (user_message_event ~images:(Some []) "   "))
      in
      metadata.State.first_user_message = None
      && metadata.preview = None && metadata.title = "" );
    ( "event_msg_thread_goal_sets_preview_only_and_later_user_sets_message_title",
      let start = metadata_for_test () in
      let goal_item =
        event_item
          (Proto.ThreadGoalUpdated_event
             {
               thread_id = start.State.id;
               turn_id = None;
               goal =
                 {
                   Payloads.goal_thread_id = start.id;
                   goal_objective = "optimize the benchmark";
                   goal_status = Payloads.Goal_active;
                   goal_token_budget = None;
                   goal_tokens_used = 0L;
                   goal_time_used_seconds = 0L;
                   goal_created_at = 1L;
                   goal_updated_at = 1L;
                 };
               extra = [];
             })
      in
      let metadata = apply start goal_item in
      let after_user =
        apply metadata
          (event_item
             (user_message_event ~images:(Some [])
                (user_message_begin ^ " next normal prompt")))
      in
      metadata.State.preview = Some "optimize the benchmark"
      && metadata.first_user_message = None && metadata.title = ""
      && after_user.preview = Some "optimize the benchmark"
      && after_user.first_user_message = Some "next normal prompt"
      && after_user.title = "next normal prompt" );
    ( "turn_context_does_not_override_session_cwd",
      let start = { (metadata_for_test ()) with State.cwd = "" } in
      let metadata =
        apply start
          (session_meta_item start.id Proto.Source_cli
             ~cwd:"/child/worktree" ~originator:"codex_cli_rs"
             ~cli_version:"0.0.0" ~model_provider:(Some "openai") ())
      in
      let metadata =
        apply metadata
          (turn_context_item "/parent/workspace" Cfg.Never
             Models.Permission_disabled "gpt-5")
      in
      metadata.State.cwd = "/child/worktree"
      && metadata.sandbox_policy
         = sandbox_json Models.Permission_disabled
      && metadata.approval_mode = "never" );
    ( "turn_context_sets_permission_profile_metadata",
      let profile = Models.permission_profile_workspace_write () in
      let metadata =
        apply (metadata_for_test ())
          (turn_context_item "/workspace" Cfg.On_request profile "gpt-5")
      in
      metadata.State.sandbox_policy = sandbox_json profile );
    ( "turn_context_sets_cwd_when_session_cwd_missing",
      let start = { (metadata_for_test ()) with State.cwd = "" } in
      let metadata =
        apply start
          (turn_context_item ~effort:(Some Cfg.Effort_high)
             "/fallback/workspace" Cfg.On_request
             (Models.permission_profile_read_only ()) "gpt-5")
      in
      metadata.State.cwd = "/fallback/workspace" );
    ( "turn_context_sets_model_and_reasoning_effort",
      let metadata =
        apply (metadata_for_test ())
          (turn_context_item ~effort:(Some Cfg.Effort_high)
             "/fallback/workspace" Cfg.On_request
             (Models.permission_profile_read_only ()) "gpt-5")
      in
      metadata.State.model = Some "gpt-5"
      && metadata.reasoning_effort = Some "high" );
    ( "thread_settings_applied_updates_resume_metadata",
      let profile = Models.permission_profile_workspace_write () in
      let snapshot : Payloads.thread_settings_snapshot =
        {
          tss_spawn_environment_ids = None;
          tss_spawn_service_tier_override = None;
          tss_model = "gpt-5.2-codex";
          tss_model_provider_id = "updated-provider";
          tss_service_tier = None;
          tss_approval_policy = Cfg.Never;
          tss_approvals_reviewer = Cfg.Reviewer_user;
          tss_requested_approvals_reviewer = None;
          tss_permission_profile = profile;
          tss_active_permission_profile = None;
          tss_cwd = "/updated/workspace";
          tss_runtime_workspace_roots = None;
          tss_reasoning_effort = Some Cfg.Effort_ultra;
          tss_reasoning_summary = Some Cfg.Summary_auto;
          tss_personality = None;
          tss_collaboration_mode =
            {
              Cfg.mode = Cfg.Mode_default;
              settings =
                {
                  Cfg.model = "gpt-5.2-codex";
                  reasoning_effort = Some Cfg.Effort_ultra;
                  developer_instructions = None;
                };
            };
          tss_disabled_plugin_ids = [];
          tss_guardian_retention = None;
          tss_extra = [];
        }
      in
      let item =
        event_item
          (Proto.ThreadSettingsApplied_event
             { thread_id = None; thread_settings = snapshot; extra = [] })
      in
      let metadata = apply (metadata_for_test ()) item in
      State.rollout_item_affects_thread_metadata item
      && metadata.State.model = Some "gpt-5.2-codex"
      && metadata.model_provider = "updated-provider"
      && metadata.reasoning_effort = Some "ultra"
      && metadata.cwd = "/updated/workspace"
      && metadata.approval_mode = "never"
      && metadata.sandbox_policy = sandbox_json profile );
    ( "session_meta_does_not_set_model_or_reasoning_effort",
      let start =
        { (metadata_for_test ()) with State.history_mode = "paginated" }
      in
      let metadata =
        apply start
          (session_meta_item start.id Proto.Source_cli ~cwd:"/workspace"
             ~originator:"codex_cli_rs" ~cli_version:"0.0.0"
             ~model_provider:(Some "openai") ())
      in
      metadata.State.model = None && metadata.reasoning_effort = None
      && metadata.history_mode = "paginated" );
    ( "diff_fields_detects_changes",
      let row title tokens =
        J.obj
          [
            ("id", J.some (J.String test_thread_id));
            ("title", J.some (J.String title));
            ("tokens_used", J.some (J.int64 tokens));
          ]
      in
      Residual.diff_fields (row "hello" 1L) (row "world" 2L)
      = [ "title"; "tokens_used" ] );
  ]

(* ---------- state model/thread_metadata.rs tests ---------- *)

let thread_row reasoning_effort : Row.thread_row =
  {
    row_attached_thread_parent_id = None;
    row_originator = None;
    row_creator_user_id = None;
    row_creator_account_id = None;
    row_id = "00000000-0000-0000-0000-000000000123";
    row_rollout_path = "/tmp/rollout-123.jsonl";
    row_created_at = 1_700_000_000L;
    row_updated_at = 1_700_000_100L;
    row_recency_at = 1_700_000_100L;
    row_source = "cli";
    row_history_mode = "legacy";
    row_thread_source = None;
    row_agent_nickname = None;
    row_agent_role = None;
    row_agent_path = None;
    row_model_provider = "openai";
    row_model = Some "gpt-5";
    row_reasoning_effort = reasoning_effort;
    row_cwd = "/tmp/workspace";
    row_cli_version = "0.0.0";
    row_title = "";
    row_name = None;
    row_preview = "";
    row_sandbox_policy = "read-only";
    row_approval_mode = "on-request";
    row_tokens_used = 1L;
    row_first_user_message = "";
    row_archived_at = None;
    row_section = None;
    row_section_name = None;
    row_section_appearance = None;
    row_section_position = None;
    row_section_entered_at_ms = None;
    row_project_id = None;
    row_daybreak_enabled = None;
    row_git_sha = None;
    row_git_branch = None;
    row_git_origin_url = None;
  }

let expected_metadata reasoning_effort : Row.thread_metadata =
  {
    attached_thread_parent_id = None;
    originator = None;
    creator_user_id = None;
    creator_account_id = None;
    id = "00000000-0000-0000-0000-000000000123";
    rollout_path = "/tmp/rollout-123.jsonl";
    created_at_ms = 1_700_000_000_000L;
    updated_at_ms = 1_700_000_100_000L;
    recency_at_ms = 1_700_000_100_000L;
    source = "cli";
    history_mode = Proto.History_legacy;
    thread_source = None;
    agent_nickname = None;
    agent_role = None;
    agent_path = None;
    model_provider = "openai";
    model = Some "gpt-5";
    reasoning_effort;
    cwd = "/tmp/workspace";
    cli_version = "0.0.0";
    title = "";
    name = None;
    preview = None;
    sandbox_policy = "read-only";
    approval_mode = "on-request";
    tokens_used = 1L;
    first_user_message = None;
    archived_at_ms = None;
    section = None;
    section_position = None;
    section_entered_at_ms = None;
    project_id = None;
    daybreak_enabled = None;
    git_sha = None;
    git_branch = None;
    git_origin_url = None;
  }

let checks_thread_row =
  [
    ( "thread_row_parses_reasoning_effort",
      Row.thread_metadata_of_row (thread_row (Some "high"))
      = Ok (expected_metadata (Some Cfg.Effort_high)) );
    ( "thread_row_preserves_model_defined_reasoning_effort_values",
      Row.thread_metadata_of_row (thread_row (Some "future"))
      = Ok (expected_metadata (Some (Cfg.Effort_custom "future"))) );
    ( "thread_row_rejects_unknown_history_mode",
      match
        Row.thread_metadata_of_row
          { (thread_row None) with Row.row_history_mode = "future" }
      with
      | Error _ -> true
      | Ok _ -> false );
    ( "paginated_rollout_git_info_keeps_rollout_values_until_sqlite_mode_is_paginated",
      let reconciled =
        {
          (expected_metadata None) with
          Row.history_mode = Proto.History_paginated;
          git_sha = Some "rollout-sha";
          git_branch = Some "rollout-branch";
          git_origin_url =
            (match
               Proto.sanitize_git_url "https://example.com/rollout-origin"
             with
             | Ok url -> Some url
             | Error _ -> None);
        }
      in
      Row.prefer_existing_git_info reconciled (expected_metadata None)
      = reconciled );
  ]

(* ---------- rollout reverse_jsonl_scanner_tests.rs ---------- *)

let record_json value =
  J.to_string
    (J.obj [ ("value", J.some (J.String value)) ])

let scanner_of input =
  match Scanner.create input with
  | Ok scanner -> scanner
  | Error _ -> assert false

let parsed_value outcome =
  match outcome with
  | Some (Scanner.Parsed json) -> J.opt_string json "value"
  | _ -> None

let assert_records scanner expected =
  all
    (List.map
       (fun value ->
         parsed_value (Scanner.scan_next_json scanner) = Some value)
       expected)
  && Scanner.scan_next_json scanner = None

let checks_reverse_scanner =
  [
    ( "scans_jsonl_records_from_end",
      assert_records
        (scanner_of
           "{\"value\":\"first\"}\n{\"value\":\"second\"}\n{\"value\":\"third\"}\n")
        [ "third"; "second"; "first" ] );
    ( "rejects_invalid_json_and_continues_scanning",
      let scanner =
        scanner_of "{\"value\":\"first\"}\nnot-json\n{\"value\":\"third\"}\n"
      in
      parsed_value (Scanner.scan_next_json scanner) = Some "third"
      && (match Scanner.scan_next_json scanner with
          | Some (Scanner.Rejected error) ->
              error.Scanner.kind = Scanner.Syntax_error
          | _ -> false)
      && parsed_value (Scanner.scan_next_json scanner) = Some "first" );
    ( "skips_records_over_the_configured_limit",
      let input =
        record_json "first" ^ "\n"
        ^ record_json (repeat "x" 128)
        ^ "\n" ^ record_json "third" ^ "\n"
      in
      assert_records
        (Scanner.with_max_record_bytes (scanner_of input) 32)
        [ "third"; "first" ] );
    ( "accepts_valid_json_at_eof",
      assert_records
        (scanner_of "{\"value\":\"first\"}\n{\"value\":\"second\"}")
        [ "second"; "first" ] );
    ( "scans_from_a_frozen_prefix_end",
      let prefix = "{\"value\":\"first\"}\n{\"value\":\"second\"}\n" in
      let input = prefix ^ "{\"value\":\"later\"}\n" in
      match Scanner.new_at input (String.length prefix) with
      | Ok scanner -> assert_records scanner [ "second"; "first" ]
      | Error _ -> false );
    ( "rejects_invalid_json_at_eof_and_continues_scanning",
      let scanner = scanner_of "{\"value\":\"first\"}\n{\"value\":" in
      (match Scanner.scan_next_json scanner with
       | Some (Scanner.Rejected error) ->
           error.Scanner.kind = Scanner.Eof_error
       | _ -> false)
      && parsed_value (Scanner.scan_next_json scanner) = Some "first" );
    ( "skips_blank_lines_with_or_without_termination",
      assert_records
        (scanner_of "{\"value\":\"first\"}\r\n\n \t\r")
        [ "first" ] );
    ( "scans_across_read_chunk_boundaries",
      let empty_record_len = String.length (record_json "") in
      all
        (List.map
           (fun distance_from_eof ->
             let large_value =
               repeat "x" (distance_from_eof - empty_record_len - 2)
             in
             let input =
               record_json "first" ^ "\n" ^ record_json large_value
               ^ "\n"
             in
             let scanner = scanner_of input in
             parsed_value (Scanner.scan_next_json scanner)
             = Some large_value
             && parsed_value (Scanner.scan_next_json scanner)
                = Some "first")
           [
             Scanner.read_chunk_size - 1;
             Scanner.read_chunk_size;
             Scanner.read_chunk_size + 1;
           ]) );
    ( "scans_record_spanning_three_read_chunks",
      let large_value = repeat "x" (Scanner.read_chunk_size * 2) in
      let input =
        record_json "first" ^ "\n" ^ record_json large_value ^ "\n"
        ^ record_json "third" ^ "\n"
      in
      assert_records (scanner_of input)
        [ "third"; large_value; "first" ] );
  ]

(* ---------- rollout model_context_tests.rs ---------- *)

let completion item =
  J.obj
    [
      ("type", J.some (J.String "event_msg"));
      ( "payload",
        J.some
          (J.obj
             [
               ("type", J.some (J.String "item_completed"));
               ( "thread_id",
                 J.some
                   (J.String "00000000-0000-0000-0000-000000000001") );
               ("turn_id", J.some (J.String "turn"));
               ("completed_at_ms", J.some (J.int64 1L));
               ("item", J.some item);
             ]) );
    ]

let mcp_completion arguments =
  completion
    (J.obj
       [
         ("type", J.some (J.String "McpToolCall"));
         ("id", J.some (J.String "call"));
         ("server", J.some (J.String "codex_apps"));
         ("tool", J.some (J.String "lookup"));
         ("status", J.some (J.String "completed"));
         ("arguments", J.some arguments);
         ( "result",
           J.some
             (parse
                {|{"content":[],"structuredContent":{"ratio":0.125,"arguments":[1,2]}}|})
         );
       ])

let projected_json record =
  match Model_context.parse_model_context_item (J.to_string record) with
  | Ok item -> Some (Rollout.rollout_item_to_json item)
  | Error _ -> None

let projected_eq record expected =
  match projected_json record with
  | Some json -> json_eq json expected
  | None -> false

let checks_model_context =
  [
    ( "model_context_omits_only_arguments_and_results_for_non_widget_mcp_calls",
      let small =
        mcp_completion (parse {|{"link_id":"requested"}|})
      in
      let large =
        mcp_completion
          (J.obj
             [
               ( "rows",
                 J.some
                   (J.Array
                      (List.init 1024 (fun _ ->
                           parse {|{"value":"δ"}|}))) );
             ])
      in
      let large_result =
        set_path small
          [ "payload"; "item"; "result"; "structuredContent"; "arguments" ]
          (J.String (repeat "x" 8192))
      in
      let failed =
        large
        |> fun r ->
        set_path r [ "payload"; "item"; "status" ] (J.String "failed")
        |> fun r ->
        set_path r [ "payload"; "item"; "error" ]
          (parse {|{"message":"failed"}|})
        |> fun r -> remove_path r [ "payload"; "item"; "result" ]
      in
      Model_context.project_mcp_completion (J.to_string large) <> None
      && all
           (List.map
              (fun record ->
                let expected =
                  record
                  |> fun r ->
                  set_path r [ "payload"; "item"; "arguments" ] J.Null
                  |> fun r -> remove_path r [ "payload"; "item"; "result" ]
                in
                projected_eq record expected)
              [ small; large; large_result; failed ]) );
    ( "reverse_model_context_scan_checks_the_line_envelope",
      let record =
        mcp_completion
          (J.obj
             [ ("data", J.some (J.String (repeat "x" 8192))) ])
      in
      let missing_timestamp = J.to_string record in
      let valid_record =
        set_field record "timestamp" (J.String "2025-01-03T13:00:01Z")
      in
      let valid = J.to_string valid_record in
      let invalid_ordinal =
        J.to_string
          (set_field valid_record "ordinal" (J.String "invalid"))
      in
      let scanner =
        scanner_of
          (valid ^ "\n" ^ missing_timestamp ^ "\n" ^ invalid_ordinal
         ^ "\n")
      in
      let rejected () =
        match Scanner.scan_next_model_context_item scanner with
        | Some (Scanner.Rejected _) -> true
        | _ -> false
      in
      rejected () && rejected ()
      && (match Scanner.scan_next_model_context_item scanner with
          | Some (Scanner.Parsed item) -> (
              match Model_context.parse_model_context_item valid with
              | Ok expected ->
                  json_eq (Rollout.rollout_item_to_json item)
                    (Rollout.rollout_item_to_json expected)
              | Error _ -> false)
          | _ -> false)
      && Scanner.scan_next_model_context_item scanner = None );
    ( "model_context_omits_only_command_output",
      let record =
        completion
          (parse
             {|{"type":"CommandExecution","id":"cmd","command":["ls"],"cwd":"file:///tmp","parsed_cmd":[],"source":"agent","status":"completed","aggregated_output":"stdout","exit_code":0}|})
      in
      let expected =
        remove_path record [ "payload"; "item"; "aggregated_output" ]
      in
      projected_eq record expected );
    ( "model_context_preserves_the_requested_widget_account",
      let record =
        mcp_completion
          (J.obj
             [
               ("link_id", J.some (J.String "requested"));
               ("data", J.some (J.String (repeat "x" 8192)));
             ])
        |> fun r ->
        set_path r [ "payload"; "item"; "mcpAppResourceUri" ]
          (J.String "ui://widget")
        |> fun r ->
        set_path r [ "payload"; "item"; "connectorId" ]
          (J.String "app")
        |> fun r ->
        set_path r [ "payload"; "item"; "linkId" ]
          (J.String "resolved")
      in
      let encoded = J.to_string record in
      let escaped =
        replace_all encoded "mcpAppResourceUri" "mcpAppResource\\u0055ri"
      in
      let expected =
        record
        |> fun r ->
        set_path r [ "payload"; "item"; "arguments" ]
          (parse {|{"link_id":"requested"}|})
        |> fun r -> remove_path r [ "payload"; "item"; "result" ]
      in
      all
        (List.map
           (fun input ->
             match Model_context.parse_model_context_item input with
             | Ok item ->
                 json_eq (Rollout.rollout_item_to_json item) expected
             | Error _ -> false)
           [ encoded; escaped ]) );
    ( "model_context_rejects_missing_arguments_even_when_the_result_is_large",
      let record =
        mcp_completion J.Null
        |> fun r -> remove_path r [ "payload"; "item"; "arguments" ]
        |> fun r ->
        set_path r
          [ "payload"; "item"; "result"; "structuredContent" ]
          (J.String (repeat "x" 8192))
      in
      match
        Model_context.parse_model_context_item (J.to_string record)
      with
      | Error _ -> true
      | Ok _ -> false );
    ( "model_context_preserves_function_arguments_with_an_mcp_marker",
      let record =
        J.obj
          [
            ("type", J.some (J.String "response_item"));
            ( "payload",
              J.some
                (J.obj
                   [
                     ("type", J.some (J.String "function_call"));
                     ("name", J.some (J.String "McpToolCall"));
                     ("call_id", J.some (J.String "call"));
                     ( "arguments",
                       J.some (J.String (repeat "x" 8192)) );
                   ]) );
          ]
      in
      projected_eq record record );
    ( "model_context_keeps_mcp_arguments_until_completion",
      let record =
        mcp_completion
          (J.obj
             [ ("rows", J.some (J.String (repeat "x" 8192))) ])
        |> fun r ->
        set_path r [ "payload"; "type" ] (J.String "item_started")
        |> fun r -> remove_path r [ "payload"; "completed_at_ms" ]
        |> fun r ->
        set_path r [ "payload"; "started_at_ms" ] (J.int64 1L)
        |> fun r ->
        set_path r [ "payload"; "item"; "status" ]
          (J.String "inProgress")
        |> fun r -> remove_path r [ "payload"; "item"; "result" ]
      in
      projected_eq record record );
  ]

(* ---------- rollout file name + maintenance ---------- *)

let checks_rollout_misc =
  [
    ( "canonical_rollout_file_names_round_trip",
      let timestamp = "2026-08-11T18-42-07" in
      let thread_id = "019ff1a2-b3c4-7d5e-8f60-112233445566" in
      let rollout_id = "019ff1a2-b3c4-7d5e-8f60-667788990011" in
      all
        (List.map
           (fun (file_name, expected) ->
             let rendered = Rollout.render_rollout_file_name file_name in
             rendered = expected
             && Rollout.parse_rollout_file_name rendered = Some file_name)
           [
             ( {
                 Rollout.timestamp;
                 thread_id;
                 rollout_id = thread_id;
               },
               "rollout-2026-08-11T18-42-07-019ff1a2-b3c4-7d5e-8f60-112233445566.jsonl"
             );
             ( { Rollout.timestamp; thread_id; rollout_id },
               "rollout-2026-08-11T18-42-07-019ff1a2-b3c4-7d5e-8f60-112233445566_019ff1a2-b3c4-7d5e-8f60-667788990011.jsonl"
             );
           ]) );
    ( "dropping_last_guard_releases_lock_with_duplicated_handle",
      let home =
        Printf.sprintf "/tmp/occx-round12-%d-maintenance" (Unix.getpid ())
      in
      let rec mkdir_p path =
        if path <> "" && path <> "/" && not (Sys.file_exists path) then begin
          mkdir_p (Filename.dirname path);
          try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
        end
      in
      mkdir_p home;
      match Rollout_fs.try_acquire_rollout_maintenance_lock home with
      | None -> false
      | Some guard ->
          (* Arc clones: two owners; only the last drop releases. *)
          let owners = ref 2 in
          let duplicated_file = Unix.dup guard in
          let blocked () =
            Rollout_fs.try_acquire_rollout_maintenance_lock home = None
          in
          let first = blocked () in
          decr owners;
          let second = blocked () in
          decr owners;
          if !owners = 0 then Rollout_fs.release_lock guard;
          (match Rollout_fs.try_acquire_rollout_maintenance_lock home with
           | None -> false
           | Some next_guard ->
               Unix.close duplicated_file;
               let third = blocked () in
               Rollout_fs.release_lock next_guard;
               let fourth =
                 match
                   Rollout_fs.try_acquire_rollout_maintenance_lock home
                 with
                 | Some guard ->
                     Rollout_fs.release_lock guard;
                     true
                 | None -> false
               in
               first && second && third && fourth) );
  ]

let checks =
  checks_delivered_prompt @ checks_extract @ checks_thread_row
  @ checks_reverse_scanner @ checks_model_context @ checks_rollout_misc

let check_count = List.length checks
