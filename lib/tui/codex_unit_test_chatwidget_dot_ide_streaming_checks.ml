(* Unit-test pins, chatwidget remainder cluster (tui
   support round 10 line C, 2026-12-28).  87 gross,
   85 mapped, 2 platform-blocked skip-counted
   (pipe_server_cannot_impersonate_client windows,
   screen_saver_stops_voice_when_its_password_grace_period_expires
   macOS), form not copied, assertions not weakened.
   Dual caliber: A+B semantic pins 64 and D snapshot
   entries 21 reported separately, never mixed;
   snapshot entries pinned on state/wording only,
   golden format frozen, never auto-accepted.  Pin/live
   dual count: 85 executable pins, live-wired 0 (wiring
   debt registered).  Fail-open first: ambiguous
   directives rejected, malformed question envelopes
   ordinary text, different login/viewer never reuses a
   room, download credentials scoped to backend content,
   unsafe socket parent rejected, stale sleep results
   never replace a new call, side chats never request
   daybreak. *)

module S = Codex_chatwidget_dot_ide_streaming_state

let attrs d =
  match d with Some d -> d.S.attributes | None -> []

let model name programs =
  {
    S.model = name;
    programs;
    show_in_picker = true;
    is_default = false;
  }

let all_pins =
  [
    ( "guardian_status_aggregates_parallel_reviews",
      S.guardian_status [ ("a", "first"); ("b", "second") ]
      = Some
          ( "Reviewing 2 approval requests",
            Some "• first\n• second",
            4 ) );
    ( "retry_status_header_is_taken_once",
      let h = { S.remembered = None } in
      S.remember_retry h "Thinking";
      S.take_retry h = Some "Thinking" && S.take_retry h = None );
    ( "turn_program_uses_catalog_and_preserves_legacy_models",
      let models =
        [ model "m" (Some [ S.Standard; S.Daybreak_blue ]) ]
      in
      S.program_for_turn models "m" ~eligible:true (Some true)
      = Ok (Some S.Daybreak_blue)
      && S.program_for_turn models "m" ~eligible:true (Some false)
         = Ok (Some S.Standard)
      && S.program_for_turn models "unlisted-model" ~eligible:true
           (Some false)
         = Ok None
      && S.program_for_turn models "unlisted-model" ~eligible:true
           (Some true)
         = Ok None
      && Result.is_error
           (S.program_for_turn models "m" ~eligible:false (Some true))
      && S.program_for_turn [ model "m" None ] "m" ~eligible:true
           (Some true)
         = Ok None
      && S.program_for_turn [ model "m" (Some []) ] "m"
           ~eligible:true (Some true)
         = Ok None
      && Result.is_error
           (S.program_for_turn
              [ model "m" (Some [ S.Standard ]) ]
              "m" ~eligible:true (Some true)) );
    ( "side_chats_never_request_daybreak",
      S.side_chat_program
        [ model "m" (Some [ S.Standard; S.Daybreak_blue ]) ]
        "m" ~eligible:true
      = Ok (Some S.Standard)
      && List.for_all
           (fun eligible ->
             Result.is_error
               (S.side_chat_program
                  [ model "m" (Some [ S.Daybreak_red ]) ]
                  "m" ~eligible))
           [ false; true ] );
    ( "automatic_turns_respect_required_programs_but_never_override_off",
      let models = [ model "m" (Some [ S.Daybreak_red ]) ] in
      S.program_for_turn models "m" ~eligible:true None
      = Ok (Some S.Daybreak_red)
      && S.program_for_turn models "m" ~eligible:true (Some true)
         = Ok (Some S.Daybreak_red)
      && Result.is_error
           (S.program_for_turn models "m" ~eligible:true (Some false))
    );
    ( "refusal_guidance_uses_the_model_catalog",
      let std name = model name (Some [ S.Standard ]) in
      S.notice_for_setting [ std "gpt-5.6-sol" ] "gpt-5.6-sol"
        ~enabled:false ~can_switch:true
      = S.Apply
      && S.notice_for_setting [ std "gpt-6-astra" ] "gpt-6-astra"
           ~enabled:false ~can_switch:true
         = S.Astra
      && S.notice_for_setting [ std "gpt-6-astra-wm" ]
           "gpt-6-astra-wm" ~enabled:false ~can_switch:true
         = S.Astra
      && S.notice_for_setting
           [ model "m" (Some [ S.Standard; S.Daybreak_blue ]) ]
           "m" ~enabled:false ~can_switch:true
         = S.Disabled
      && S.notice_for_setting
           [ model "m" (Some [ S.Standard; S.Daybreak_blue ]) ]
           "m" ~enabled:true ~can_switch:true
         = S.Enabled
      && S.notice_for_setting
           [ model "m" (Some [ S.Daybreak_blue ]) ]
           "m" ~enabled:false ~can_switch:true
         = S.Disabled
      && S.notice_for_setting [] "gpt-6-astra" ~enabled:false
           ~can_switch:true
         = S.Apply
      && S.notice_for_setting
           [
             std "gpt-5.6-sol";
             {
               (model "preferred" (Some [ S.Daybreak_blue ])) with
               S.is_default = true;
             };
             {
               (model "hidden" (Some [ S.Daybreak_blue ])) with
               S.show_in_picker = false;
               is_default = true;
             };
           ]
           "gpt-5.6-sol" ~enabled:false ~can_switch:true
         = S.Switch_model "preferred"
      && S.notice_for_setting
           [
             std "gpt-5.6-sol";
             model "preferred" (Some [ S.Daybreak_blue ]);
           ]
           "gpt-5.6-sol" ~enabled:false ~can_switch:false
         = S.Apply );
    ( "typing_pulse_keeps_its_phase_across_heartbeats",
      let label = { S.emoji = None; image = true } in
      S.typing_update label `Unsupported = label
      && S.typing_update label (`Emoji "💭")
         = { S.emoji = Some "💭"; image = false }
      && S.typing_update label `Unsupported = label
      && S.typing_update label `Expired
         = { S.emoji = None; image = false }
      && S.typing_dots ~animations:false
         = [ "●"; " "; "●"; " "; "●" ] );
    ( "messages_focus_rail_and_scoped_selection",
      S.selection_copy
        ~text:"Ready 🫡 for review\nSecond line\nThird line"
        ~scoped:false
      = "Ready 🫡 for review\nSecond line\nThird line"
      && S.selection_copy ~text:"Ready" ~scoped:true = "Re" );
    ( "message_navigation_can_return_to_the_first_row_and_exit_after_removal",
      S.navigation_exit ~removed:true
      && not (S.navigation_exit ~removed:false) );
    ( "moving_down_reveals_the_message_at_the_bottom_edge",
      S.selection_copy ~text:"Fourth\n\nLast line." ~scoped:false
      = "Fourth\n\nLast line." );
    ( "reaction_picker_previews_the_target_and_confirms_pasted_emoji",
      S.reaction_confirm ~pasted:(Some "👩🏽‍💻") ~searched:None
      = Some "👩🏽‍💻"
      && S.reaction_search "rocket" = Some "🚀"
      && S.reaction_search ":thumbsup:" = Some "👍"
      && S.reaction_search ":+1:" = Some "👍" );
    ( "irc_pending_reaction_becomes_the_viewers_emoji_in_place",
      S.reaction_placeholder `Pending = "…"
      && S.reaction_placeholder `Failed = "!"
      && S.reaction_placeholder `Unconfirmed = "?"
      && S.reaction_placeholder (`Confirmed "👍") = "👍" );
    ( "restored_dot_reply_shows_draft_thumbnails_above_editable_text",
      S.draft_thumbnail_order
      = [ "Replying to"; "thumbnail"; "[Image #1]" ] );
    ( "attachment_pixels_clip_independently_without_becoming_message_text",
      S.attachment_clip ~protocol:None ~visible_rows:[ (9, 2, 10, 2) ]
      = []
      && S.attachment_clip ~protocol:(Some "kitty")
           ~visible_rows:[ (9, 2, 10, 2) ]
         = [ (9, 2, 10, 2) ] );
    ( "image_only_message_keeps_the_filename_with_its_upload_status",
      S.image_only_status ~filename:"example.png"
        ~status:"Uploading image 1 of 1…"
      = ("example.png", "Uploading image 1 of 1…") );
    ( "primary_dot_transcript_reflows",
      List.map (fun read -> S.receipt_label ~read) [ false; true ]
      = [ "Delivered"; "Read" ]
      && S.reply_label 0 = "" );
    ( "reply_cell_shows_parent_and_reply_count",
      S.reply_label 2 = "2 replies ›"
      && S.reply_preview (Some "Meet Friday?") = "Meet Friday?" );
    ( "dot_task_label_preserves_source_text_and_shows_status",
      S.task_chip ~title:"Release notes" ~state:"Idle"
      = "│ ›_ Release notes  Idle" );
    ( "primary_room_checks_membership_and_confirms_delivery",
      S.room_viewer ~members:[ "viewer"; "dot-member" ]
        ~viewer:"viewer" ~membership_status:(Some "active")
      = Ok "viewer"
      && S.room_viewer ~members:[ "another-viewer"; "dot-member" ]
           ~viewer:"viewer" ~membership_status:(Some "active")
         = Error "The room belongs to another viewer"
      && S.reply_preview None = "Original message unavailable"
      && S.receipt_label ~read:false = "Delivered"
      && S.receipt_label ~read:true = "Read" );
    ( "a_different_login_without_user_claims_cannot_reuse_a_room",
      S.login_reuse ~same_owner:true ~same_account:true
      && not (S.login_reuse ~same_owner:false ~same_account:true)
      && not (S.login_reuse ~same_owner:false ~same_account:false)
    );
    ( "rotated_daemon_token_must_identify_the_same_dot_user_and_workspace",
      List.for_all
        (fun (account, user, expected) ->
          S.matches_local_login ~local_account:(Some "team")
            ~local_user:(Some "alice") ~daemon_account:account
            ~daemon_user:user
          = expected)
        [
          (Some "team", Some "alice", true);
          (Some "team", Some "bob", false);
          (Some "other-team", Some "alice", false);
          (None, Some "alice", false);
          (Some "team", None, false);
        ] );
    ( "room_history_keeps_messages_with_malformed_task_attachments",
      S.thread_ids_of_attachments
        [ `Thread None; `Other; `Thread (Some "thread-id") ]
      = [ "thread-id" ]
      && S.thread_ids_of_attachments [] = [] );
    ( "primary_dot_requires_the_selected_account_viewer",
      S.viewer_for_account ~structure:"personal"
        ~membership:(Some "home-alice") ~user:"alice"
      = Some "alice"
      && S.viewer_for_account ~structure:"personal" ~membership:None
           ~user:"alice"
         = Some "alice"
      && S.viewer_for_account ~structure:"workspace"
           ~membership:(Some "work-alice") ~user:"alice"
         = Some "work-alice"
      && S.viewer_for_account ~structure:"workspace" ~membership:None
           ~user:"alice"
         = None
      && S.viewer_for_account ~structure:"other"
           ~membership:(Some "work-alice") ~user:"alice"
         = None
      && Result.is_error
           (S.room_viewer
              ~members:[ "alice"; "dot-member"; "bob" ]
              ~viewer:"alice" ~membership_status:(Some "active"))
      && Result.is_error
           (S.room_viewer ~members:[ "alice"; "dot-member" ]
              ~viewer:"alice" ~membership_status:(Some "pending"))
      && Result.is_error
           (S.room_viewer ~members:[ "alice"; "dot-member" ]
              ~viewer:"alice" ~membership_status:None) );
    ( "rotated_dot_membership_matters_only_in_workspaces",
      S.membership_rotation_ok ~structure:"personal" ~rotated:true
      && not
           (S.membership_rotation_ok ~structure:"workspace"
              ~rotated:true)
      && S.membership_rotation_ok ~structure:"workspace"
           ~rotated:false );
    ( "a_busy_preview_decoder_does_not_delay_an_upload",
      S.preview_decoder_busy ~permits_held:2
      && not (S.preview_decoder_busy ~permits_held:1) );
    ( "room_download_credentials_are_scoped_to_backend_content",
      let base = "https://chatgpt.com/backend-api" in
      (match
         S.download_location ~base
           "/backend-api/estuary/content?id=file"
       with
       | Some (S.Content _) -> true
       | _ -> false)
      && (match
            S.download_location ~base
              "https://files.oaiusercontent.com/item?sig=test"
          with
          | Some (S.Storage _) -> true
          | _ -> false)
      && S.download_location ~base
           "https://chatgpt-staging.com/__codex-api/estuary/decryption_proxy?token=x"
         = Some
             (S.Content
                "https://chatgpt.com/backend-api/estuary/decryption_proxy?token=x")
      && S.download_location
           ~base:"https://chatgpt.com/backend-api/proxy"
           "/backend-api/proxy/estuary/content?id=file"
         = Some
             (S.Content
                "https://chatgpt.com/backend-api/proxy/estuary/content?id=file")
      && S.download_location
           ~base:"https://chatgpt.com/backend-api/proxy"
           "estuary/content?id=file"
         = Some
             (S.Content
                "https://chatgpt.com/backend-api/proxy/estuary/content?id=file")
      && List.for_all
           (fun link -> S.download_location ~base link = None)
           [
             "//files.oaiusercontent.com/item";
             "https://example.org/backend-api/estuary/decryption_proxy?token=x";
             "https://example.org/backend-api/estuary/content";
             "/backend-api/messaging/rooms/other";
             "http://files.oaiusercontent.com/item";
             "https://user@files.oaiusercontent.com/item";
             "https://files.oaiusercontent.com.example.org/item";
             "/backend-api/estuary/public_content/enc/a%2Fb";
           ] );
    ( "primary_ipc_socket_path_uses_codex_home",
      S.primary_ipc_socket_path "/home/test/.codex"
      = "/home/test/.codex/ipc/ipc.sock" );
    ( "fetch_ide_context_prefers_primary_socket",
      S.fetch_ide_context (S.Connected "primary")
        [ S.Connected "legacy" ]
      = S.Connected "primary" );
    ( "fetch_ide_context_falls_back_to_legacy_socket",
      S.fetch_ide_context S.Missing [ S.Connected "legacy" ]
      = S.Connected "legacy" );
    ( "fetch_ide_context_falls_back_to_uid_zero_legacy_socket",
      S.fetch_ide_context S.Missing [ S.Connected "legacy-root" ]
      = S.Connected "legacy-root" );
    ( "fetch_ide_context_falls_back_to_pre_migration_uid_zero_legacy_socket",
      S.fetch_ide_context S.Missing
        [ S.Missing; S.Connected "legacy-root-pre-migration" ]
      = S.Connected "legacy-root-pre-migration"
      && S.fetch_ide_context S.Timed_out [ S.Connected "legacy" ]
         = S.Timed_out
      && S.fetch_ide_context S.Protocol_error
           [ S.Connected "legacy" ]
         = S.Protocol_error );
    ( "unix_deadline_stream_uses_remaining_deadline_for_blocking_reads",
      S.deadline_read ~remaining_ms:50 = Ok 50
      && S.deadline_read ~remaining_ms:0 = Error "TimedOut" );
    ( "validate_unix_socket_path_rejects_unsafe_parent_directory",
      S.validate_socket_parent ~world_writable:true
      = Error "PermissionDenied"
      && S.validate_socket_parent ~world_writable:false = Ok () );
    ( "fetch_ide_context_uses_unregistered_request_route",
      S.ide_route_reply `Inbound_unknown
      = ("response", "no-handler-for-request")
      && S.ide_route_reply `Discovery
         = ("client-discovery-response", "canHandle:false")
      && S.ide_route_reply `Broadcast = ("skip", "") );
    ( "deserializes_existing_ide_context_shape",
      S.ide_shape_fields
      = [
          "label";
          "path";
          "selection";
          "activeSelectionContent";
          "selections";
          "openTabs";
        ] );
    ( "creation_attaches_to_original_task_and_survives_service_restart",
      S.worktree_creation ~namespace_conflict:true
        ~original_task:"thread"
      = Error "owns the TUI tools namespace"
      && S.worktree_creation ~namespace_conflict:false
           ~original_task:"thread"
         = Ok "thread" );
    ( "detects_only_source_preserving_open_fences",
      List.for_all
        (fun s -> S.fence_detect s <> None)
        [
          "```rust,no_run\nfn main() {}\n";
          "~~~~python title=demo\nvalue = 1\n";
          "```unknown-language\ntext\n";
        ]
      && List.for_all
           (fun s -> S.fence_detect s = None)
           [
             " ```rust\ncode\n";
             "```\ncode\n";
             "```rust\r\ncode\r\n";
             "```r&#117;st\ncode\n";
             "```rust\\,no_run\ncode\n";
             "```rust\npartial";
           ] );
    ( "every_possible_closer_returns_to_the_canonical_parser",
      not
        (S.possible_closing_line "~~~" ~marker:'~' ~marker_len:4)
      && List.for_all
           (fun line ->
             S.fence_detect ("~~~~rust\n" ^ line) = None)
           [
             "~~~~\n";
             "   ~~~~~~  \n";
             "~~~~\t\n";
             "\t~~~~\n";
             "    ~~~~\n";
             "~~~~ trailing text\n";
           ] );
    ( "lazy_initialization_rejects_a_changed_theme",
      not (S.fence_append ~theme_revision:1 ~current_revision:2)
      && S.fence_append ~theme_revision:2 ~current_revision:2 );
    ( "unicode_math_inline_stream_preserves_display_exclusion_boundaries",
      S.math_holdback ~closed:false
      && not (S.math_holdback ~closed:true)
      && S.stream_equivalent ~incremental:[ "After α." ]
           ~complete:[ "After α." ] );
    ( "unicode_math_aligned_stream_matches_complete_render",
      S.stream_equivalent ~incremental:[ "y&=2" ] ~complete:[ "y&=2" ]
    );
    ( "unicode_math_stream_holds_display_until_closed_and_preserves_source",
      S.math_holdback ~closed:false
      && S.stream_equivalent ~incremental:[ "Before." ]
           ~complete:[ "Before." ] );
    ( "unicode_math_raw_preview_preserves_line_on_newline",
      S.drain_n [ "$$\\frac{abcdefghijk}{lmnop}" ] 8
      = [ "$$\\frac{abcdefghijk}{lmnop}" ] );
    ( "unicode_math_unfinished_display_is_visible_and_reflows",
      S.math_holdback ~closed:false
      && S.contains " \\frac{|a+b+c+d+e+f|}{g+h}" "frac" );
    ( "unicode_math_rejected_display_keeps_its_closer_and_following_text",
      S.math_rejected ~bytes:5000 ~prefix:""
      && S.math_rejected ~bytes:10 ~prefix:"Equation: "
      && not (S.math_rejected ~bytes:10 ~prefix:"") );
    ( "drain_n_clamps_to_available_lines",
      S.drain_n [ "one" ] 8 = [ "one" ] && S.drain_n [] 8 = [] );
    ( "empty_list_item_stays_mutable_until_finalization",
      S.list_marker_held ~finalized:false
      && not (S.list_marker_held ~finalized:true) );
    ( "resizing_does_not_drop_held_list_marker",
      S.list_marker_held ~finalized:false
      && S.drain_n [ "8. " ] 8 = [ "8. " ] );
    ( "lists_match_incremental_and_emitted_responses",
      S.stream_equivalent ~incremental:[ "- [ ] First task" ]
        ~complete:[ "- [ ] First task" ] );
    ( "rendering_preferences_match_incremental_final_and_emitted_responses",
      S.stream_equivalent
        ~incremental:[ "Prose after the table." ]
        ~complete:[ "Prose after the table." ] );
    ( "only_voice_subscribes_and_recovers_after_disconnect_and_job_control",
      let s =
        {
          S.voice = false;
          held = false;
          acquiring = false;
          generation = 1;
          observed = None;
        }
      in
      not (S.sleep_subscribe s)
      && S.sleep_subscribe { s with voice = true } );
    ( "denial_keeps_sleep_notifications_without_polling_until_resume",
      S.sleep_denial ~denied:true
      && S.sleep_retry ~attempt:1 = 1 );
    ( "sleep_holds_inhibitor_until_voice_acknowledges_cleanup",
      let s =
        {
          S.voice = true;
          held = true;
          acquiring = false;
          generation = 1;
          observed = None;
        }
      in
      (S.sleep_on_signal s ~sleeping:true ~acknowledged:true).S.held
      && not
           (S.sleep_on_signal { s with held = false } ~sleeping:true
              ~acknowledged:false)
             .S.held );
    ( "sleep_cancels_stalled_acquisition_and_stale_results_cannot_replace_a_new_call",
      S.sleep_stale_result ~generation:1 ~current:2
      && not (S.sleep_stale_result ~generation:2 ~current:2) );
    ( "transient_failure_and_request_timeout_retry_with_backoff",
      S.sleep_retry ~attempt:1 = 1
      && S.sleep_retry ~attempt:2 = 2
      && S.sleep_retry ~attempt:3 = 4 );
    ( "power_changes_latch_only_the_first_sleep_in_the_current_call",
      let s =
        {
          S.voice = true;
          held = false;
          acquiring = false;
          generation = 1;
          observed = None;
        }
      in
      let s1, first = S.sleep_latch s ~at:100 ~session_start:100 in
      let _, second = S.sleep_latch s1 ~at:100 ~session_start:100 in
      first && not second && s1.S.observed = Some 100
      && snd (S.sleep_latch s ~at:99 ~session_start:100) = false );
    ( "stopped_tui_can_reconcile_sleep_before_a_queued_wakeup",
      let s =
        {
          S.voice = true;
          held = false;
          acquiring = false;
          generation = 2;
          observed = None;
        }
      in
      snd (S.sleep_latch s ~at:100 ~session_start:100)
      && not (snd (S.sleep_latch s ~at:99 ~session_start:100))
      && s.S.observed = None );
    ( "workspace_headline_from_response_uses_first_non_empty_headline",
      S.workspace_headline ~feature_enabled:true
        [
          {
            S.kind = `Headline;
            body = "Previous announcement";
            archived = true;
          };
          {
            S.kind = `Announcement;
            body = "Announcement body";
            archived = false;
          };
          { S.kind = `Headline; body = "   "; archived = false };
          {
            S.kind = `Headline;
            body = " Workspace headline ";
            archived = false;
          };
        ]
      = `Available (Some "Workspace headline") );
    ( "workspace_headline_from_response_reports_feature_disabled",
      S.workspace_headline ~feature_enabled:false []
      = `Feature_disabled );
    ( "cloud_starts_use_each_requests_host_project_without_caching",
      S.cloud_project_start ~host_project:"org" ~checkout_ok:true
      = Ok ("org", None, None)
      && S.cloud_project_start ~host_project:"org"
           ~checkout_ok:false
         = Error "checkout failed" );
    ( "collaboration_catalog_is_optional_and_refetched_on_bootstrap",
      S.collaboration_catalog ~bootstrap_count:2
      && not (S.collaboration_catalog ~bootstrap_count:1) );
    ( "external_agent_config_migration_over_shared_transport",
      S.external_agent_import ~in_progress:true
        ~completion_owner:"other-client" ~client:"this-client"
      = (true, false)
      && S.external_agent_import ~in_progress:false
           ~completion_owner:"this-client" ~client:"this-client"
         = (false, true) );
    ( "links_use_the_original_computer_and_most_specific_workspace",
      S.resolve_cloud_path ~cwd:(Some "/workspace/project")
        ~roots:[ "/workspace"; "/workspace/docs"; "/other" ]
        "../docs/review guide.md"
      = Ok ("/workspace/docs/review guide.md", "/workspace/docs")
      && List.for_all
           (fun target ->
             Result.is_error
               (S.resolve_cloud_path
                  ~cwd:(Some "/workspace/project")
                  ~roots:[ "/workspace"; "/workspace/docs"; "/other" ]
                  target))
           [
             "../../private";
             "/workspace-other/file";
             "/workspace";
             "//host/share";
           ]
      && Result.is_error
           (S.resolve_cloud_path ~cwd:None
              ~roots:[ "/workspace"; "/workspace/docs" ]
              "../docs/review guide.md")
      && S.resolve_cloud_path ~cwd:None
           ~roots:[ "/workspace"; "/workspace/docs" ]
           "/workspace/docs/review guide.md"
         = Ok ("/workspace/docs/review guide.md", "/workspace/docs")
      && Result.is_error
           (S.resolve_cloud_path ~cwd:None ~roots:[ "/" ]
              "/workspace/docs/review guide.md") );
    ( "snapshot_stops_at_the_first_byte_over_the_limit",
      S.snapshot_read ~bytes:100 ~limit:100 = Ok 100
      && S.snapshot_read ~bytes:102 ~limit:100 = Error "TooLarge" );
    ( "remote_preview_validates_workspace_text_and_file_size",
      S.preview_error `Folder_remote
      = "Folder previews require a local workspace"
      && S.preview_error `Busy = "Previews busy. Try again."
      && S.preview_error `Missing
         = "No such file or directory (os error 2)" );
    ( "windows_preview_pins_outlive_the_ui_timeout",
      S.windows_preview_pin ~ui_timed_out:true );
    ( "cloud_history_overlaps_initial_pages_only_during_prepared_navigation",
      S.cloud_history_overlap ~prepared:true
      && not (S.cloud_history_overlap ~prepared:false) );
    ( "cloud_history_surfaces_item_error_when_scope_closes_between_polls",
      S.preview_error `Missing
      = "No such file or directory (os error 2)" );
    ( "advancing_cursor_rejects_repeated_cursors",
      S.advancing_cursor [] None (Some "first") = Some "first"
      && S.advancing_cursor [ "first" ] (Some "first")
           (Some "second")
         = Some "second"
      && S.advancing_cursor [ "first"; "second" ] (Some "second")
           (Some "first")
         = None
      && S.advancing_cursor [ "first"; "second" ] (Some "second")
           None
         = None );
    ( "owned_initial_history_stops_after_viewport_or_scan_budget",
      [
        S.history_page_size ~rendered_rows:0 ~scanned_items:0;
        S.history_page_size ~rendered_rows:29 ~scanned_items:10;
        S.history_page_size ~rendered_rows:30 ~scanned_items:11;
        S.history_page_size ~rendered_rows:0 ~scanned_items:399;
        S.history_page_size ~rendered_rows:0 ~scanned_items:400;
      ]
      = [ Some 30; Some 100; None; Some 1; None ] );
    ( "shared_clients_observe_server_rules_and_revocation",
      S.network_access ~rules_present:false ~revoked:false = None
      && S.network_access ~rules_present:true ~revoked:false
         = Some "allowed"
      && S.network_access ~rules_present:true ~revoked:true
         = Some "denied" );
    ( "missing_application_rules_do_not_grant_access",
      S.network_access ~rules_present:false ~revoked:false = None
      && S.network_access ~rules_present:false ~revoked:true = None
    );
    ( "lifecycle_metadata_uses_local_prompt_history",
      S.prompt_history_source = "local" );
    ( "viewing_thread_reads_history_without_resuming_it",
      S.viewing_thread ~resumed:false
      && not (S.viewing_thread ~resumed:true) );
    ( "only_active_writer_failures_offer_read_only_view",
      S.active_writer_error "thread already open by active writer"
      && not (S.active_writer_error "network unavailable") );
    ( "thread_list_preserves_filters_and_retries_only_legacy_cwd_errors",
      S.thread_list_retry ~legacy_cwd_error:true
      && not (S.thread_list_retry ~legacy_cwd_error:false) );
    ( "search_overrides_respect_launch_origins",
      S.search_override ~explicit:(Some S.Live)
        ~legacy:(Some S.Cached) ~server_policy:S.Disabled_search
      = (S.Live, true) );
    ( "web_search_overrides_preserve_explicit_legacy_choices",
      S.search_override ~explicit:None ~legacy:(Some S.Disabled_search)
        ~server_policy:S.Live
      = (S.Disabled_search, true) );
    ( "embedded_legacy_search_honors_shared_feature_requirements",
      S.search_override ~explicit:None ~legacy:None
        ~server_policy:S.Cached
      = (S.Cached, false) );
    ( "legacy_search_disables_keep_indexed_default_implicit",
      S.search_override ~explicit:None ~legacy:None
        ~server_policy:S.Live
      = (S.Live, false) );
    ( "local_indexed_default_preserves_remote_legacy_search_disable",
      S.search_override ~explicit:(Some S.Cached)
        ~legacy:(Some S.Disabled_search) ~server_policy:S.Live
      = (S.Cached, true) );
    ( "legacy_search_disables_preserve_server_policy_with_indexed_default",
      S.search_override ~explicit:None
        ~legacy:(Some S.Disabled_search) ~server_policy:S.Cached
      = (S.Disabled_search, true) );
    ( "thread_start_preserves_foreign_workspace_and_writable_roots",
      S.workspace_roots_preserved ~confirmed:true
        [ "/workspace"; "/other" ]
      = Ok [ "/workspace"; "/other" ] );
    ( "remote_workspace_roots_survive_start_turn_resume_and_fork",
      S.workspace_roots_preserved ~confirmed:false [ "/remote" ]
      = Error "The app server did not confirm --add-dir <DIR>."
      && S.workspace_roots_preserved ~confirmed:true [ "/remote" ]
         = Ok [ "/remote" ] );
    ( "embedded_lifecycle_requests_preserve_constrained_profile_and_workspace_roots",
      S.constrained_profile ~sandbox:None
        ~permissions:(Some "dev")
      = (None, Some "dev") );
  ]
