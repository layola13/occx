(* Cli unit-test surface, third executable-pinning round
   (2026-12-26; upstream 52baeae).  Cluster: exec output
   processors + exec lib pure semantics.

   Registry (cli line only, no cross-track sum):
   - Denominator 447; pinned before: 106; remaining was 341.
   - This round: +48 pinned executably --
     event_processor_with_human_output_tests 22/22,
     event_processor_with_jsonl_output_tests 3/4,
     exec lib_tests 23/33 (review 3, decode_prompt_bytes 6,
     prompt_with_stdin_context 2, lagged warning 1,
     goal updates 1, notification filters 3, turn items 1,
     backfill 1, elicitation cancel 1, active profile 1,
     session-configured 3).
     Cumulative pinned: 154 of 447.  Remaining: 293.
   - Blocked, not fake-pinned: jsonl
     raw_events_fill_gaps_without_duplicating_typed_items
     (raw-response collector state machine not yet in the cli
     partition), lib_tests tracing pair (otel subscriber),
     resume_lookup_model_providers + 7 thread-params cases
     (ConfigBuilder/config track).  10 blocked this cluster.
   - Deviation found and fixed (fail-open first):
     should_process_notification accepted any notification for
     the primary thread regardless of turn, and unknown
     notifications for that thread; upstream drops both and
     admits a cloud turn/started only once.  Fixed to the
     exact upstream table in codex_exec_run_logic.
   - Missing production surface added so cases run real
     semantics: sanitize_terminal_text, human processor state
     (mcp progress/diff dedup, turn-completed final-message
     recovery/clearing, turn-started recovered render),
     summarize_permission_profile, jsonl final-message state,
     turn_items_for_thread, backfill gate, elicitation cancel
     response, session-configured mapping.
   - ococ overlap: none (no codex exec output surface in ococ).

   Assertions are upstream input -> output/state/error
   semantics 1:1, never loosened; neighbouring negative forms
   and parameter differentials are pinned alongside. *)

open Codex_cli_parse

module E = Exec_run_logic
module Ev = Exec_events

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

(* ---- human output (22) ---- *)

let human_probes =
  [
    ( "mcp_progress_prints_changed_messages_for_active_calls",
      let p = E.human_processor () in
      let started =
        E.human_mcp_started p ~item_id:"mcp-1" ~server:"data" ~tool:"query"
      in
      let lines =
        List.concat_map
          (fun (item_id, message) -> E.human_mcp_progress p ~item_id ~message)
          [
            ("mcp-1", "\x1b[31mQueued\x1b[0m");
            ("mcp-1", "\x1b[2J");
            ("other", "Ignored");
            ("mcp-1", " ");
            ("mcp-1", "Queued");
            ("mcp-1", "Scanning\n12 of 30 partitions");
            ("mcp-1", "Scanning 12 of 30 partitions");
          ]
      in
      started = [ "mcp: data/query started" ]
      && lines
         = [
             "mcp: data/query Queued";
             "mcp: data/query Scanning 12 of 30 partitions";
           ]
      (* parameter differential: another server/tool/message
         renders its own label and text *)
      && E.human_mcp_started p ~item_id:"mcp-2" ~server:"fs" ~tool:"read"
         = [ "mcp: fs/read started" ]
      && E.human_mcp_progress p ~item_id:"mcp-2" ~message:"Halfway"
         = [ "mcp: fs/read Halfway" ] );
    ( "turn_diff_notifications_render_only_changes",
      let p = E.human_processor () in
      let first = "@@ -1 +1 @@\n-value=1\n+value=2" in
      let changed = "@@ -1 +1 @@\n-value=1\n+value=3" in
      let turn1 =
        List.concat_map (E.human_turn_diff p)
          [ ""; " \n"; first; first; changed; changed; first; ""; first; " \n"; first ]
      in
      (* turn-2: recovered message renders at turn start, diff
         state resets so the same diff prints again once *)
      p.E.hp_final_message <- Some "Still working";
      let started = E.human_turn_started p in
      let turn2 = List.concat_map (E.human_turn_diff p) [ first; first ] in
      turn1 = [ first; changed; first; first; first ]
      && started = [ "codex\nStill working" ]
      && turn2 = [ first ]
      (* negative: blank-only diff never renders *)
      && E.human_turn_diff p "  \n " = [] );
    ( "suppresses_final_stdout_message_when_both_streams_are_terminals",
      not
        (E.should_print_final_message_to_stdout ~final_message:(Some "hello")
           ~stdout_is_terminal:true ~stderr_is_terminal:true) );
    ( "prints_final_stdout_message_when_stdout_is_not_terminal",
      E.should_print_final_message_to_stdout ~final_message:(Some "hello")
        ~stdout_is_terminal:false ~stderr_is_terminal:true );
    ( "prints_final_stdout_message_when_stderr_is_not_terminal",
      E.should_print_final_message_to_stdout ~final_message:(Some "hello")
        ~stdout_is_terminal:true ~stderr_is_terminal:false );
    ( "suppresses_final_stdout_message_when_missing",
      not
        (E.should_print_final_message_to_stdout ~final_message:None
           ~stdout_is_terminal:false ~stderr_is_terminal:false)
      (* negative neighbour: empty string is still a message *)
      && E.should_print_final_message_to_stdout ~final_message:(Some "")
           ~stdout_is_terminal:false ~stderr_is_terminal:false );
    ( "prints_final_tty_message_when_not_yet_rendered",
      E.should_print_final_message_to_tty ~final_message:(Some "hello")
        ~final_message_rendered:false ~stdout_is_terminal:true
        ~stderr_is_terminal:true
      (* negative: piped stdout is not the tty path *)
      && not
           (E.should_print_final_message_to_tty ~final_message:(Some "hello")
              ~final_message_rendered:false ~stdout_is_terminal:false
              ~stderr_is_terminal:true) );
    ( "suppresses_final_tty_message_when_already_rendered",
      not
        (E.should_print_final_message_to_tty ~final_message:(Some "hello")
           ~final_message_rendered:true ~stdout_is_terminal:true
           ~stderr_is_terminal:true) );
    ( "reasoning_text_prefers_summary_when_raw_reasoning_is_hidden",
      E.reasoning_text ~summary:[ "summary" ] ~content:[ "raw" ]
        ~show_raw_agent_reasoning:false
      = Some "summary"
      (* negative: no summary and raw hidden yields nothing *)
      && E.reasoning_text ~summary:[] ~content:[ "raw" ]
           ~show_raw_agent_reasoning:false
         = None );
    ( "reasoning_text_uses_raw_content_when_enabled",
      E.reasoning_text ~summary:[ "summary" ] ~content:[ "raw" ]
        ~show_raw_agent_reasoning:true
      = Some "raw"
      (* negative: raw enabled but empty falls back to summary *)
      && E.reasoning_text ~summary:[ "summary" ] ~content:[]
           ~show_raw_agent_reasoning:true
         = Some "summary" );
    ( "summarizes_disabled_permission_profile_as_danger_full_access",
      E.summarize_permission_profile E.Profile_disabled ~cwd:"/tmp"
        ~workspace_roots:[ "/tmp" ]
      = "danger-full-access" );
    ( "summarizes_external_permission_profile",
      E.summarize_permission_profile
        (E.Profile_external { network_enabled = true })
        ~cwd:"/tmp" ~workspace_roots:[ "/tmp" ]
      = "external-sandbox (network access enabled)"
      (* parameter differential: network off drops the suffix *)
      && E.summarize_permission_profile
           (E.Profile_external { network_enabled = false })
           ~cwd:"/tmp" ~workspace_roots:[ "/tmp" ]
         = "external-sandbox" );
    ( "summarizes_managed_workspace_write_permission_profile",
      E.summarize_permission_profile
        (E.Profile_managed
           {
             entries =
               [
                 (E.Summary_plain_path "/tmp/project", E.Summary_write);
                 (E.Summary_plain_path "/tmp/cache", E.Summary_write);
               ];
             network_enabled = false;
             full_disk_write = false;
           })
        ~cwd:"/tmp/project" ~workspace_roots:[ "/tmp/project"; "/tmp/cache" ]
      = "workspace-write [workdir, /tmp/cache]"
      (* negative: a write root outside workspace_roots is not
         listed, and read-only cwd is not workspace-write *)
      && E.summarize_permission_profile
           (E.Profile_managed
              {
                entries = [ (E.Summary_plain_path "/tmp/cache", E.Summary_write) ];
                network_enabled = false;
                full_disk_write = false;
              })
           ~cwd:"/tmp/project" ~workspace_roots:[ "/tmp/project" ]
         = "custom permissions" );
    ( "summarizes_managed_read_only_permission_profile",
      E.summarize_permission_profile
        (E.Profile_managed
           { entries = []; network_enabled = false; full_disk_write = false })
        ~cwd:"/tmp/project" ~workspace_roots:[ "/tmp/project" ]
      = "read-only"
      (* parameter differential: network on appends the suffix *)
      && E.summarize_permission_profile
           (E.Profile_managed
              { entries = []; network_enabled = true; full_disk_write = false })
           ~cwd:"/tmp/project" ~workspace_roots:[ "/tmp/project" ]
         = "read-only (network access enabled)" );
    ( "config_summary_entries_include_only_writable_workspace_roots",
      let sandbox =
        E.config_summary_sandbox
          (E.Profile_managed
             {
               entries =
                 [
                   (E.Summary_plain_path "/work/cwd", E.Summary_write);
                   (E.Summary_plain_path "/work/ro", E.Summary_read);
                   (E.Summary_plain_path "/work/extra", E.Summary_write);
                 ];
               network_enabled = false;
               full_disk_write = false;
             })
          ~cwd:"/work/cwd"
          ~workspace_roots:[ "/work/cwd"; "/work/ro"; "/work/extra" ]
      in
      sandbox = "workspace-write [workdir, /work/extra]"
      && not (contains sandbox "/work/ro") );
    ( "final_message_from_turn_items_uses_latest_agent_message",
      E.final_message_from_turn_items
        [
          E.Turn_agent_message "first";
          E.Turn_plan "plan";
          E.Turn_agent_message "second";
        ]
      = Some "second" );
    ( "final_message_from_turn_items_falls_back_to_latest_plan",
      E.final_message_from_turn_items
        [ E.Turn_other_item; E.Turn_plan "first plan"; E.Turn_plan "final plan" ]
      = Some "final plan"
      (* negative: neither agent nor plan yields None *)
      && E.final_message_from_turn_items [ E.Turn_other_item ] = None
      && E.final_message_from_turn_items [] = None );
    ( "turn_completed_recovers_final_message_from_turn_items",
      let p = E.human_processor () in
      let status, _ =
        E.human_turn_completed p ~status:E.Turn_completed
          ~items:[ E.Turn_agent_message "final answer" ] ~error:None
      in
      status = E.Initiate_shutdown
      && p.E.hp_final_message = Some "final answer"
      && p.E.hp_emit_final_on_shutdown );
    ( "turn_completed_overwrites_stale_final_message_from_turn_items",
      let p = E.human_processor () in
      p.E.hp_final_message <- Some "stale answer";
      p.E.hp_final_message_rendered <- true;
      let status, _ =
        E.human_turn_completed p ~status:E.Turn_completed
          ~items:[ E.Turn_agent_message "final answer" ] ~error:None
      in
      status = E.Initiate_shutdown
      && p.E.hp_final_message = Some "final answer"
      && not p.E.hp_final_message_rendered
      (* negative neighbour: same text already rendered stays
         rendered, so it is not printed twice *)
      && (let q = E.human_processor () in
          q.E.hp_final_message <- Some "final answer";
          q.E.hp_final_message_rendered <- true;
          ignore
            (E.human_turn_completed q ~status:E.Turn_completed
               ~items:[ E.Turn_agent_message "final answer" ] ~error:None);
          q.E.hp_final_message_rendered) );
    ( "turn_completed_preserves_streamed_final_message_when_turn_items_are_empty",
      let p = E.human_processor () in
      p.E.hp_final_message <- Some "streamed answer";
      let status, _ =
        E.human_turn_completed p ~status:E.Turn_completed ~items:[] ~error:None
      in
      status = E.Initiate_shutdown
      && p.E.hp_final_message = Some "streamed answer"
      && p.E.hp_emit_final_on_shutdown );
    ( "turn_failed_clears_stale_final_message",
      let p = E.human_processor () in
      p.E.hp_final_message <- Some "partial answer";
      p.E.hp_final_message_rendered <- true;
      p.E.hp_emit_final_on_shutdown <- true;
      let status, lines =
        E.human_turn_completed p ~status:E.Turn_failed ~items:[]
          ~error:(Some "boom")
      in
      status = E.Initiate_shutdown
      && p.E.hp_final_message = None
      && not p.E.hp_final_message_rendered
      && not p.E.hp_emit_final_on_shutdown
      && lines = [ "ERROR: boom" ] );
    ( "turn_interrupted_clears_stale_final_message",
      let p = E.human_processor () in
      p.E.hp_final_message <- Some "partial answer";
      p.E.hp_final_message_rendered <- true;
      p.E.hp_emit_final_on_shutdown <- true;
      let status, lines =
        E.human_turn_completed p ~status:E.Turn_interrupted ~items:[] ~error:None
      in
      status = E.Initiate_shutdown
      && p.E.hp_final_message = None
      && not p.E.hp_final_message_rendered
      && not p.E.hp_emit_final_on_shutdown
      && lines = [ "turn interrupted" ]
      (* negative: in-progress completion does not shut down *)
      && fst
           (E.human_turn_completed p ~status:E.Turn_in_progress ~items:[]
              ~error:None)
         = E.Running );
  ]

(* ---- jsonl output (3 of 4) ---- *)

let jsonl_probes =
  [
    ( "failed_turn_does_not_overwrite_output_last_message_file",
      let p = E.jsonl_processor () in
      let running = E.jsonl_agent_message_completed p "partial answer" in
      let before = p.E.jp_final_message in
      let status =
        E.jsonl_turn_completed p ~status:E.Turn_failed ~items:[]
      in
      (* real file semantics: print_final_output writes only
         when armed, so the seeded file survives a failed turn *)
      let dir = Filename.temp_file "occx-jsonl" "" in
      Sys.remove dir;
      Unix.mkdir dir 0o700;
      let path = Filename.concat dir "last-message.txt" in
      let write s =
        let oc = open_out_bin path in
        output_string oc s;
        close_out oc
      in
      write "keep existing contents";
      if E.jsonl_writes_last_message p then
        write (Option.value p.E.jp_final_message ~default:"");
      let ic = open_in_bin path in
      let kept = really_input_string ic (in_channel_length ic) in
      close_in ic;
      Sys.remove path;
      Unix.rmdir dir;
      running = E.Running && before = Some "partial answer"
      && status = E.Initiate_shutdown
      && p.E.jp_final_message = None
      && kept = "keep existing contents"
      (* negative neighbour: a completed turn does arm the write *)
      && (let q = E.jsonl_processor () in
          ignore (E.jsonl_agent_message_completed q "done");
          ignore (E.jsonl_turn_completed q ~status:E.Turn_completed ~items:[]);
          E.jsonl_writes_last_message q && q.E.jp_final_message = Some "done") );
    ( "runtime_warning_emits_a_non_fatal_error_item",
      let p = E.jsonl_processor () in
      let id = E.jsonl_warning_item_id p in
      let event =
        Ev.Item_completed
          {
            item =
              {
                Ev.id;
                details =
                  Ev.Error_item
                    {
                      message = "invalid global instructions";
                      severity = Some Ev.Warning;
                    };
              };
          }
      in
      Ev.event_to_json event
      = "{\"type\":\"item.completed\",\"item\":{\"id\":\"item_0\",\"type\":\"error\",\"message\":\"invalid global instructions\",\"severity\":\"warning\"}}"
      (* parameter differential: ids advance, message is carried *)
      && E.jsonl_warning_item_id p = "item_1" );
    ( "mcp_tool_call_result_preserves_meta_in_jsonl_event",
      let meta =
        Ev.Json_object
          [
            ( "raw_messages",
              Ev.Json_array
                [ Ev.Json_object [ ("ref_id", Ev.Json_string "turn0search0") ] ]
            );
          ]
      in
      let event =
        Ev.Item_completed
          {
            item =
              {
                Ev.id = "item_0";
                details =
                  Ev.Mcp_tool_call
                    {
                      server = "search service";
                      tool = "web_run";
                      arguments =
                        Ev.Json_object
                          [
                            ( "search_query",
                              Ev.Json_array
                                [
                                  Ev.Json_object
                                    [
                                      ( "q",
                                        Ev.Json_string
                                          "OpenAI Codex CLI documentation" );
                                    ];
                                ] );
                          ];
                      progress = None;
                      result =
                        Some
                          {
                            Ev.content =
                              [
                                Ev.Json_object
                                  [
                                    ("type", Ev.Json_string "text");
                                    ("text", Ev.Json_string "search result");
                                  ];
                              ];
                            meta = Some meta;
                            structured_content = None;
                          };
                      error_message = None;
                      status = Ev.Mcp_completed;
                    };
              };
          }
      in
      let json = Ev.event_to_json event in
      contains json
        "\"_meta\":{\"raw_messages\":[{\"ref_id\":\"turn0search0\"}]}"
      (* negative: never serialized under the bare meta key *)
      && not (contains json "\"meta\":") );
  ]

(* ---- exec lib pure semantics (23) ---- *)

let notify method_ nt nu =
  E.should_process_notification ~method_ ~thread_id:"thread-1"
    ~turn_id:"turn-1" ~notification_thread_id:nt ~notification_turn_id:nu ()

let lib_probes =
  [
    ( "builds_uncommitted_review_request",
      E.build_review_target ~uncommitted:true ~base:None ~commit:None
        ~title:None ~prompt:None
      = Ok E.Uncommitted_changes
      (* negative: no target at all is an error, not a default *)
      && (match
            E.build_review_target ~uncommitted:false ~base:None ~commit:None
              ~title:None ~prompt:None
          with
         | Error _ -> true
         | Ok _ -> false) );
    ( "builds_commit_review_request_with_title",
      E.build_review_target ~uncommitted:false ~base:None
        ~commit:(Some "123456789") ~title:(Some "Add review command")
        ~prompt:None
      = Ok (E.Commit { sha = "123456789"; title = Some "Add review command" })
      (* parameter differential: base branch is its own target *)
      && E.build_review_target ~uncommitted:false ~base:(Some "main")
           ~commit:None ~title:None ~prompt:None
         = Ok (E.Base_branch "main") );
    ( "builds_custom_review_request_trims_prompt",
      E.build_review_target ~uncommitted:false ~base:None ~commit:None
        ~title:None ~prompt:(Some "  custom review instructions  ")
      = Ok (E.Custom "custom review instructions")
      (* negative: whitespace-only custom prompt errors *)
      && (match
            E.build_review_target ~uncommitted:false ~base:None ~commit:None
              ~title:None ~prompt:(Some "   ")
          with
         | Error _ -> true
         | Ok _ -> false) );
    ( "decode_prompt_bytes_strips_utf8_bom",
      E.decode_prompt_bytes "\xEF\xBB\xBFhi\n" = Ok "hi\n"
      (* parameter differential: no BOM passes through verbatim *)
      && E.decode_prompt_bytes "hi\n" = Ok "hi\n" );
    ( "decode_prompt_bytes_decodes_utf16le_bom",
      E.decode_prompt_bytes "\xFF\xFEh\x00i\x00\n\x00" = Ok "hi\n" );
    ( "decode_prompt_bytes_decodes_utf16be_bom",
      E.decode_prompt_bytes "\xFE\xFF\x00h\x00i\x00\n" = Ok "hi\n"
      (* negative: LE bytes under a BE BOM do not decode to hi *)
      && E.decode_prompt_bytes "\xFE\xFFh\x00i\x00\n\x00" <> Ok "hi\n" );
    ( "decode_prompt_bytes_rejects_utf32le_bom",
      E.decode_prompt_bytes
        "\xFF\xFE\x00\x00h\x00\x00\x00i\x00\x00\x00\n\x00\x00\x00"
      = Error (E.Unsupported_bom "UTF-32LE") );
    ( "decode_prompt_bytes_rejects_utf32be_bom",
      E.decode_prompt_bytes
        "\x00\x00\xFE\xFF\x00\x00\x00h\x00\x00\x00i\x00\x00\x00\n"
      = Error (E.Unsupported_bom "UTF-32BE") );
    ( "decode_prompt_bytes_rejects_invalid_utf8",
      E.decode_prompt_bytes "\xC3\x28" = Error (E.Invalid_utf8 0)
      (* parameter differential: valid prefix shifts the offset *)
      && E.decode_prompt_bytes "ok\xC3\x28" = Error (E.Invalid_utf8 2) );
    ( "prompt_with_stdin_context_wraps_stdin_block",
      E.prompt_with_stdin_context "Summarize this concisely" "my output"
      = "Summarize this concisely\n\n<stdin>\nmy output\n</stdin>" );
    ( "prompt_with_stdin_context_preserves_trailing_newline",
      E.prompt_with_stdin_context "Summarize this concisely" "my output\n"
      = "Summarize this concisely\n\n<stdin>\nmy output\n</stdin>"
      (* negative: no double newline is introduced either way *)
      && not
           (contains
              (E.prompt_with_stdin_context "p" "x\n")
              "x\n\n</stdin>") );
    ( "lagged_event_warning_message_is_explicit",
      E.lagged_event_warning 7
      = "in-process app-server event stream lagged; dropped 7 events"
      (* parameter differential: count is carried *)
      && E.lagged_event_warning 1
         = "in-process app-server event stream lagged; dropped 1 events" );
    ( "goal_updates_take_effect_in_turn_completion_order",
      let g = E.goal_updates () in
      E.goal_update g ~turn_id:(Some "first") ~active:true;
      E.goal_update g ~turn_id:(Some "second") ~active:false;
      E.goal_complete_turn g "first";
      let a = g.E.goal_active in
      E.goal_update g ~turn_id:(Some "first") ~active:false;
      let b = g.E.goal_active in
      E.goal_update g ~turn_id:(Some "first") ~active:true;
      let c = g.E.goal_active in
      E.goal_complete_turn g "second";
      let d = g.E.goal_active in
      E.goal_complete_turn g "prompt";
      a && not b && c && not d && not g.E.goal_active );
    ( "mcp_progress_is_filtered_to_the_primary_turn",
      [
        notify "item/mcpToolCall/progress" (Some "thread-1") (Some "turn-1");
        notify "item/mcpToolCall/progress" (Some "thread-2") (Some "turn-1");
        notify "item/mcpToolCall/progress" (Some "thread-1") (Some "turn-2");
      ]
      = [ true; false; false ]
      (* negative: unknown notifications are dropped even for
         the primary thread/turn (fail-open fix) *)
      && not (notify "thread/started" (Some "thread-1") (Some "turn-1")) );
    ( "runtime_warnings_are_filtered_to_the_primary_thread",
      [
        notify "warning" None None;
        notify "warning" (Some "thread-1") None;
        notify "warning" (Some "thread-2") None;
      ]
      = [ true; true; false ]
      && [
           notify "modelProvider/authRecoveryStarted" (Some "thread-1")
             (Some "turn-1");
           notify "modelProvider/authRecoveryCompleted" (Some "thread-1")
             (Some "turn-1");
           notify "modelProvider/authRecoveryStarted" (Some "thread-2")
             (Some "turn-1");
           notify "modelProvider/authRecoveryCompleted" (Some "thread-1")
             (Some "turn-2");
         ]
         = [ true; true; false; false ] );
    ( "cloud_exec_emits_only_the_first_start_for_the_admitted_turn",
      let started = ref false in
      let emitted =
        List.map
          (fun id ->
            E.should_process_notification ~method_:"turn/started"
              ~thread_id:"thread" ~turn_id:"admitted"
              ~notification_thread_id:(Some "thread")
              ~notification_turn_id:(Some id)
              ~cloud_turn_started:(Some started) ())
          [ "other"; "admitted"; "admitted" ]
      in
      emitted = [ false; true; false ]
      (* negative neighbour: without the cloud gate, a repeated
         start for the primary turn still processes *)
      && notify "turn/started" (Some "thread-1") (Some "turn-1") );
    ( "turn_items_for_thread_returns_matching_turn_items",
      let turns =
        [
          ("turn-1", [ E.Turn_agent_message "hello" ]);
          ("turn-2", [ E.Turn_plan "ship it" ]);
        ]
      in
      E.turn_items_for_thread turns "turn-1"
      = Some [ E.Turn_agent_message "hello" ]
      && E.turn_items_for_thread turns "missing-turn" = None );
    ( "should_backfill_turn_completed_items_backfills_persisted_summaries_only",
      (not
         (E.should_backfill_turn_completed_items ~thread_ephemeral:true
            ~is_turn_completed:true ~items_view_full:false))
      && E.should_backfill_turn_completed_items ~thread_ephemeral:false
           ~is_turn_completed:true ~items_view_full:false
      (* negative: full items need no backfill *)
      && not
           (E.should_backfill_turn_completed_items ~thread_ephemeral:false
              ~is_turn_completed:true ~items_view_full:true) );
    ( "canceled_mcp_server_elicitation_response_uses_cancel_action",
      E.canceled_mcp_elicitation_response
        ~approval_kind:(Some "mcp_tool_call")
      = ( "cancel",
          None,
          Some [ ("codex_approval_cancellation_reason", "non_interactive") ] )
      (* negative: non-approval elicitations get no reason meta *)
      && E.canceled_mcp_elicitation_response ~approval_kind:None
         = ("cancel", None, None)
      && E.canceled_mcp_elicitation_response
           ~approval_kind:(Some "browser_auth")
         = ("cancel", None, None) );
    ( "active_profile_selection_uses_profile_id_only",
      E.permission_profile_id_from_active_profile
        ~id:E.built_in_permission_profile_workspace
      = ":workspace" );
    ( "session_configured_from_thread_response_uses_live_permissions_and_review_policy",
      match
        E.session_configured_from_thread_response
          ~session_id:"67e55044-10b1-426f-9247-bb680e5fe0c7"
          ~thread_id:"67e55044-10b1-426f-9247-bb680e5fe0c8" ~forked_from_id:None
          ~parent_thread_id:None ~thread_source:(Some "user")
          ~thread_name:(Some "thread") ~model:"gpt-5.4"
          ~model_provider_id:"openai" ~approvals_reviewer:"auto_review"
          ~permission_profile:"read-only"
      with
      | Ok ev ->
          ev.E.sc_session_id = "67e55044-10b1-426f-9247-bb680e5fe0c7"
          && ev.E.sc_thread_id = "67e55044-10b1-426f-9247-bb680e5fe0c8"
          && ev.E.sc_approvals_reviewer = "auto_review"
          && ev.E.sc_permission_profile = "read-only"
      | Error _ -> false );
    ( "session_configured_from_thread_response_preserves_thread_source",
      match
        E.session_configured_from_thread_response
          ~session_id:"67e55044-10b1-426f-9247-bb680e5fe0c7"
          ~thread_id:"67e55044-10b1-426f-9247-bb680e5fe0c8" ~forked_from_id:None
          ~parent_thread_id:None ~thread_source:(Some "user") ~thread_name:None
          ~model:"gpt-5.4" ~model_provider_id:"openai"
          ~approvals_reviewer:"auto_review" ~permission_profile:"read-only"
      with
      | Ok ev -> ev.E.sc_thread_source = Some "user"
      | Error _ -> false );
    ( "session_configured_from_thread_response_preserves_parent_thread_id",
      let parent = "67e55044-10b1-426f-9247-bb680e5fe0c9" in
      let forked = "67e55044-10b1-426f-9247-bb680e5fe0ca" in
      (match
         E.session_configured_from_thread_response
           ~session_id:"67e55044-10b1-426f-9247-bb680e5fe0c7"
           ~thread_id:"67e55044-10b1-426f-9247-bb680e5fe0c8"
           ~forked_from_id:(Some forked) ~parent_thread_id:(Some parent)
           ~thread_source:(Some "user") ~thread_name:None ~model:"gpt-5.4"
           ~model_provider_id:"openai" ~approvals_reviewer:"auto_review"
           ~permission_profile:"read-only"
       with
      | Ok ev ->
          ev.E.sc_parent_thread_id = Some parent
          && ev.E.sc_forked_from_id = Some forked
      | Error _ -> false)
      (* negative: a non-UUID session id is rejected by name *)
      && (match
            E.session_configured_from_thread_response ~session_id:"nope"
              ~thread_id:"67e55044-10b1-426f-9247-bb680e5fe0c8"
              ~forked_from_id:None ~parent_thread_id:None ~thread_source:None
              ~thread_name:None ~model:"gpt-5.4" ~model_provider_id:"openai"
              ~approvals_reviewer:"auto_review"
              ~permission_profile:"read-only"
          with
         | Error msg -> contains msg "session id `nope` is invalid"
         | Ok _ -> false) );
  ]

let probes () = human_probes @ jsonl_probes @ lib_probes
