(* Executable pins for tui support round 9 line B:
   picker/popup/list remainder (backtrack prompt list,
   external-agent migration picker, pets picker,
   slash-command list, update popup), 84 pins over
   Codex_picker_popup_backtrack_pets_state.
   A+B semantic versus D snapshot frozen reported in
   the census; pin/live dual count 84/0, wiring debt
   registered.  Assertions follow upstream semantics,
   not weakened; fail-open first. *)

module S = Codex_picker_popup_backtrack_pets_state

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh
    && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let migration_items =
  [ "config"; "sessions"; "plugins"; "skills" ]

let migration_screen () =
  S.migration_new migration_items migration_items

let pet_validate ?(path = "spritesheet.webp") ?(w = 192)
    ?(h = 208) ?(cols = 8) ?(rows = 9) ?(animations = []) () =
  S.validate_pet_manifest ~spritesheet_path:path ~width:w
    ~height:h ~columns:cols ~rows
    ~sheet_width:(192 * 8) ~sheet_height:(208 * 9)
    ~animations

let is_error_with needle = function
  | Error message -> contains message needle
  | Ok () -> false

let all_pins =
  [
    (* backtrack prompt list *)
    ("pending_select_exit_key_ends_on_completion_or_release",
     let pending, handed =
       S.finish_pending_exit (Some (7, "enter"))
         ~completed_id:7 ~select_mode_closed:false
     in
     pending = None && handed = None
     && S.observe_pending_exit (Some (8, "enter"))
          ~released:true
        = None
     && S.finish_pending_exit (Some (9, "enter"))
          ~completed_id:9 ~select_mode_closed:true
        = (None, Some "enter"));
    ("backtrack_revert_before_turn_id_resolves_first_and_later_prompts",
     let turns =
       [ S.turn ~hidden_review:true "hidden" S.Completed
           [ "\x07" ];
         S.turn "turn-1" S.Completed [ "turn-1-prompt-0" ];
         S.turn "turn-compaction" S.Completed [];
         S.turn "turn-2" S.Completed [ "turn-2-prompt-0" ] ]
     in
     S.backtrack_revert turns 0 "turn-1-prompt-0"
     = Ok "turn-1"
     && S.backtrack_revert turns 1 "turn-2-prompt-0"
        = Ok "turn-2");
    ("backtrack_revert_before_turn_id_rejects_mid_turn_steers",
     S.backtrack_revert
       [ S.turn "turn-1" S.Completed
           [ "turn-1-prompt-0"; "turn-1-prompt-1" ] ]
       1 "turn-1-prompt-1"
     = Error S.steer_error);
    ("backtrack_revert_skips_unloaded_prompts_after_a_late_item",
     S.backtrack_revert
       [ S.turn ~unloaded:true "first" S.Completed
           [ "first-prompt-0" ];
         S.turn ~unloaded:true "second" S.Completed
           [ "second-prompt-0" ];
         S.turn ~unloaded:true "third" S.Completed
           [ "third-prompt-0" ];
         S.turn "fourth" S.Interrupted [ "second-prompt-0" ] ]
       0 "second-prompt-0"
     = Ok "fourth");
    ("backtrack_revert_partial_history_does_not_make_a_steer_editable",
     S.backtrack_revert
       [ S.turn ~mid_turn:true "turn-1" S.Completed
           [ "turn-1-prompt-1" ] ]
       0 "turn-1-prompt-1"
     = Error S.steer_error);
    ("backtrack_revert_before_turn_id_rejects_in_progress_and_missing_prompts",
     let turns =
       [ S.turn "turn-1" S.In_progress [ "turn-1-prompt-0" ] ]
     in
     S.backtrack_revert turns 0 "turn-1-prompt-0"
     = Error S.in_progress_error
     && S.backtrack_revert turns 1 "missing prompt"
        = Error S.not_found_error
     && S.backtrack_revert
          [ S.turn "turn-1" S.Completed [ "turn-1-prompt-0" ] ]
          0 "different prompt"
        = Error S.mismatch_error);
    ("backtrack_revert_before_turn_id_skips_hidden_review_prompts",
     let turns =
       [ S.turn "turn-1" S.Completed [ "turn-1-prompt-0" ];
         S.turn ~hidden_review:true "turn-review"
           S.Completed [ "review-prompt" ];
         S.turn "turn-2" S.Completed [ "turn-2-prompt-0" ] ]
     in
     S.backtrack_revert turns 1 "turn-2-prompt-0"
     = Ok "turn-2"
     && S.backtrack_revert_clipped turns 1 "turn-2-prompt-0"
        = Ok "turn-2");
    ("backtrack_revert_before_turn_id_skips_hidden_nested_review_prompts",
     let review =
       S.turn ~hidden_review:true "turn-review" S.Completed []
     in
     let steered =
       S.turn ~mid_turn:true "turn-interrupted-steer"
         S.Interrupted [ "review"; "review" ]
     in
     (not
        (S.is_hidden_nested_review_turn ~review_turn:review
           ~candidate:steered))
     && S.backtrack_revert
          [ review;
            S.turn ~nested:true "turn-review-child"
              S.Interrupted [ "review"; "review" ];
            S.turn "turn-2" S.Completed [ "turn-2-prompt-0" ] ]
          0 "turn-2-prompt-0"
        = Ok "turn-2");
    ("backtrack_matches_the_display_before_restoring_a_question_for_editing",
     S.restore_question_reply ~question:"Use $prompt?"
       ~answer:"No, use $other"
     = "> Re: Use $prompt?\n\nNo, use $other"
     && S.question_reply_mentions ~answer:"No, use $other"
        = [ "other" ]);
    ("cloud_backtrack_restores_an_unannotated_desktop_plugin",
     S.restore_mention_bindings
       [ ('@', "Team Site", "plugin://sites@custom") ]
     = [ { S.sigil = '@'; mention = "Team Site";
           path = "plugin://sites@custom" } ]);
    ("backtrack_revert_before_turn_id_restores_canonical_mention_bindings",
     S.restore_mention_bindings
       [ ('$', "skill", "/tmp/skills/skill/SKILL.md");
         ('@', "sample", "plugin://sample@test");
         ('$', "google-calendar", "app://google_calendar") ]
     = [ { S.sigil = '$'; mention = "skill";
           path = "/tmp/skills/skill/SKILL.md" };
         { S.sigil = '@'; mention = "sample";
           path = "plugin://sample@test" };
         { S.sigil = '$'; mention = "google-calendar";
           path = "app://google_calendar" } ]);
    ("backtrack_target_requires_user_message",
     (not
        (S.has_backtrack_target
           [ `Assistant_message; `Info_event ]))
     && S.has_backtrack_target
          [ `Assistant_message; `Info_event; `User_message ]);
    ("backtrack_unavailable_info_message_snapshot",
     (* D: wording frozen, golden never auto-accepted *)
     S.no_previous_message = "No previous message to edit.");
    (* external-agent migration flow *)
    ("external_agent_config_migration_messages_snapshot",
     let started =
       S.migration_started_lines
         [ ("Settings", 1, []); ("Memory", 2, [ "project-a" ]) ]
     in
     List.hd started
     = "• Import started. You can keep working while it \
        finishes."
     && contains S.migration_no_items_message "No importable"
     && contains S.migration_in_progress_message
          "in progress");
    ("memory_without_a_selection_counts_as_zero",
     S.migration_item_count ~item_type:"Memory"
       ~has_selection:false
     = 0);
    ("external_agent_config_migration_status_lines_use_semantic_colors",
     S.migration_started_lines
       [ ("Settings", 1, []);
         ("Memory", 2, [ "project-a"; "project-b" ]);
         ("Skills", 4,
          [ "triage"; "release-notes"; "risk-check";
            "+1 more" ]);
         ("MCP servers", 2, [ "docs"; "issues" ]);
         ("Chat sessions", 3,
          [ "Alpha rollout"; "Beta review"; "Gamma notes" ]);
         ("Plugins", 2, [ "formatter"; "reviewer" ]) ]
     |> List.length = 9
     && S.migration_finished_lines ~imported:4 ~failed:1
          [ ("Settings", 1, 0); ("Memory", 2, 0);
            ("Plugins", 1, 1) ]
        |> List.hd
        = "• Import finished: 4 imported, 1 failed."
     && S.migration_line_color ~kind:`Label ~failed:false
        = "cyan"
     && S.migration_line_color ~kind:`Count ~failed:true
        = "red"
     && S.migration_line_color ~kind:`Count ~failed:false
        = "green");
    ("external_agent_config_detection_keeps_one_or_multiple_available_sources",
     let one =
       S.detection_empty
       |> fun d ->
       S.detection_record_items d S.Cla [ "first" ]
       |> fun d -> S.detection_record_items d S.Cur []
     in
     S.detection_finish one = S.Sources [ (S.Cla, [ "first" ]) ]
     && S.detection_finish
          (S.detection_record_items
             (S.detection_record_items S.detection_empty S.Cla
                [ "first" ])
             S.Cur [ "second" ])
        = S.Sources
            [ (S.Cla, [ "first" ]); (S.Cur, [ "second" ]) ]);
    ("external_agent_config_detection_tolerates_a_partial_failure",
     S.detection_finish
       (S.detection_record_items
          (S.detection_record_error S.detection_empty S.Cla
             "unavailable")
          S.Cur [ "available" ])
     = S.Sources [ (S.Cur, [ "available" ]) ]);
    ("external_agent_config_detection_distinguishes_no_items_from_total_failure",
     S.detection_finish S.detection_empty = S.No_items
     && S.detection_finish
          (S.detection_record_error
             (S.detection_record_error S.detection_empty S.Cla
                "first failure")
             S.Cur "second failure")
        = S.Failed
            "Could not check for importable setup: Claude \
             Code: first failure; Cursor: second failure");
    (* migration prompt snapshots: D, state/wording *)
    ("prompt_snapshot",
     S.migration_actions (migration_screen ())
     = [ "Proceed"; "Customize"; "Skip" ]);
    ("customize_snapshot",
     (S.migration_customize_view (migration_screen ())).view
     = S.Customize);
    ("secondary_source_customize_snapshot",
     let screen =
       S.migration_customize_view
         (S.migration_new [ "config" ] [ "config" ])
     in
     screen.view = S.Customize && screen.items = [ "config" ]);
    ("customize_action_snapshot",
     S.migration_action_rows
       { (migration_screen ()) with
         view = S.Customize; focus_actions = true }
     = [ "› 1. Proceed"; "  2. Customize"; "  3. Skip" ]);
    ("action_rows_keep_single_line_allocation_and_focus_style",
     let rows =
       S.migration_action_rows
         { (migration_screen ()) with
           view = S.Customize; focus_actions = false }
     in
     List.length rows = 3
     && List.for_all
          (fun row -> not (contains row "\n"))
          rows
     && List.hd rows = "  1. Proceed");
    ("proceed_returns_selected_items",
     (S.migration_handle_key (migration_screen ()) S.M_enter)
       .outcome
     = S.Proceed migration_items);
    ("toggle_item_then_proceed_keeps_remaining_selection",
     let screen = migration_screen () in
     let screen =
       S.migration_handle_key screen (S.M_char 'c')
     in
     let screen = S.migration_handle_key screen S.M_space in
     let screen =
       S.migration_handle_key screen (S.M_char 'b')
     in
     let screen =
       S.migration_handle_key screen (S.M_char '1')
     in
     screen.outcome
     = S.Proceed [ "sessions"; "plugins"; "skills" ]);
    ("escape_skips_prompt",
     (S.migration_handle_key (migration_screen ()) S.M_esc)
       .outcome
     = S.Skip);
    ("numeric_shortcuts_follow_visible_actions_when_proceed_is_disabled",
     let screen = migration_screen () in
     let screen =
       S.migration_handle_key screen (S.M_char 'c')
     in
     let screen =
       S.migration_handle_key screen (S.M_char 'n')
     in
     let screen =
       S.migration_handle_key screen (S.M_char 'b')
     in
     let screen =
       S.migration_handle_key screen (S.M_char '1')
     in
     screen.view = S.Customize
     && screen.outcome = S.Pending);
    ("empty_selection_enter_opens_customize_instead_of_proceeding",
     let screen =
       S.migration_handle_key
         (S.migration_new migration_items [])
         S.M_enter
     in
     screen.outcome = S.Pending
     && screen.view = S.Customize);
    ("control_exit_shortcuts_cancel_prompt",
     (S.migration_handle_key (migration_screen ())
        S.M_ctrl_exit)
       .outcome
     = S.Skip);
    ("numeric_shortcuts_choose_actions",
     (S.migration_handle_key (migration_screen ())
        (S.M_char '1'))
       .outcome
     = S.Proceed migration_items
     && (let screen =
           S.migration_handle_key (migration_screen ())
             (S.M_char '2')
         in
         screen.view = S.Customize
         && (S.migration_handle_key screen (S.M_char '1'))
              .view
            = S.Summary)
     && (S.migration_handle_key (migration_screen ())
           (S.M_char '3'))
          .outcome
        = S.Skip);
    ("summary_does_not_toggle_selection",
     (S.migration_handle_key (migration_screen ()) S.M_space)
       .selected
     = migration_items);
    ("external_agent_config_source_prompt_snapshot",
     S.source_prompt_lines
     = [ "Import setup from"; "› Claude Code"; "  Cursor" ]);
    ("external_agent_config_source_prompt_selects_highlighted_source",
     let screen = S.source_screen_new [ S.Cla; S.Cur ] in
     let screen = S.source_handle_key screen S.Down in
     (S.source_handle_key screen S.Enter).selection
     = Some S.Cur);
    ("external_agent_config_source_prompt_can_cancel",
     let screen =
       S.source_handle_key
         (S.source_screen_new [ S.Cla; S.Cur ])
         S.Esc
     in
     screen.selection = None && screen.cancelled);
    (* pets ambient *)
    ("notification_labels_match_codex_app_vocabulary",
     S.pet_notification_label S.Running = "Running"
     && S.pet_notification_label S.Waiting = "Needs input"
     && S.pet_notification_label S.Review = "Ready"
     && S.pet_notification_label S.Failed = "Blocked");
    ("active_pet_tracks_keep_playing_but_ready_settles_into_idle",
     S.pet_notification_row_after ~kind:S.Running
       ~elapsed_secs:181
     = 7
     && S.pet_notification_row_after ~kind:S.Waiting
          ~elapsed_secs:181
        = 6
     && S.pet_notification_row_after ~kind:S.Failed
          ~elapsed_secs:181
        = 5
     && S.pet_notification_row_after ~kind:S.Review
          ~elapsed_secs:181
        = 0
     && S.sync_notification ~current:(Some S.Running)
          ~next:(Some S.Running) ~started_at:42
        = 42);
    ("animation_frame_uses_per_frame_duration",
     S.animation_frame_at ~durations_ms:[ 10; 10 ]
       ~elapsed_ms:15 ~loop_start:None
     = Some (1, Some 5)
     && S.animation_frame_at ~durations_ms:[ 10; 10 ]
          ~elapsed_ms:10 ~loop_start:(Some 1)
        = Some (1, None));
    ("reduced_motion_uses_stable_first_frame_and_schedules_no_follow_up",
     S.reduced_motion_frame ~animations_enabled:false
     = (Some "frame-0.png", None));
    ("builtin_pet_url_uses_public_cdn_path",
     S.builtin_pet_url "dewey"
     = "https://persistent.oaistatic.com/codex/pets/v1/\
        dewey-spritesheet-v4.webp");
    ("oversized_download_chunk_is_rejected",
     S.append_download_chunk "1234" "56789" ~max_bytes:8
       ~url:"https://example.com/pet.webp"
     = Error
         "pet asset download from \
          https://example.com/pet.webp exceeded 8 bytes"
     && S.append_download_chunk "" "1234" ~max_bytes:8
          ~url:"https://example.com/pet.webp"
        = Ok "1234");
    ("write_test_pack_installs_all_builtins",
     List.length (S.test_pack_paths "/home") = 8
     && List.mem "/home/pets/dewey-spritesheet-v4.webp"
          (S.test_pack_paths "/home"));
    ("ambient_pet_image_restores_cursor_after_drawing",
     S.pet_draw_sequence ~protocol:S.Kitty ~x:2 ~y:3
       ~payload:"cG5n"
     = [ "\x1b7"; "\x1b[4;3H"; "cG5n"; "\x1b8" ]);
    ("kitty_pet_image_clear_deletes_without_moving_cursor",
     S.pet_clear_sequence ~protocol:S.Kitty ~x:2 ~y:3
     = [ "Ga=d,d=I,i=49374,q=2;" ]
     && S.kitty_slot_deletions [ 8388608; 8388609; 8388608 ]
        = [ "d=I,i=8388608,"; "d=I,i=8388609," ]);
    ("kitty_local_file_pet_image_uses_file_reference_without_inline_payload",
     let seq =
       S.pet_draw_sequence ~protocol:S.Kitty_local_file ~x:2
         ~y:3 ~payload:"L3RtcC9mcmFtZS5wbmc="
     in
     List.mem "a=d,d=I,i=49374,q=2;" seq
     && List.exists
          (fun s ->
            contains s
              "a=T,t=f,f=100,c=4,r=2,q=2,i=49374,C=1;")
          seq
     && List.nth seq (List.length seq - 1) = "\x1b8");
    ("sixel_pet_image_clears_cell_area_before_redrawing",
     let seq =
       S.pet_draw_sequence ~protocol:S.Sixel ~x:2 ~y:3
         ~payload:"fake-sixel"
     in
     String.concat "" seq
     |> fun joined ->
     contains joined
       "\x1b[2;3H    \x1b[3;3H    \x1b[4;3H    \
        \x1b[5;3H    \x1b[4;3H"
     && contains joined "fake-sixel"
     && contains joined "\x1b8");
    ("sixel_pet_image_clear_erases_last_drawn_area",
     let joined =
       String.concat ""
         (S.pet_clear_sequence ~protocol:S.Sixel ~x:2 ~y:3)
     in
     (not (contains joined "Ga=d,d=I,i=49374,q=2;"))
     && contains joined "\x1b7"
     && contains joined
          "\x1b[2;3H    \x1b[3;3H    \x1b[4;3H    \
           \x1b[5;3H    "
     && contains joined "\x1b8"
     && not (contains joined "fake-sixel"));
    ("missing_frame_is_an_asset_error",
     S.pet_render_result ~frame_exists:false ~writer_ok:true
     = Error S.Asset_error);
    ("writer_failure_is_a_terminal_error",
     S.pet_render_result ~frame_exists:true ~writer_ok:false
     = Error S.Terminal_error);
    (* pets model *)
    ("load_builtin_pet_uses_app_catalog_storage",
     S.pet_load_path ~selector_kind:`Builtin
       ~codex_home:"/home" ~id:"dewey"
     = "/home/pets/dewey-spritesheet-v4.webp"
     && S.pet_frame_defaults = (192, 208, 8, 9));
    ("app_idle_animation_uses_calm_loop",
     S.idle_animation
     = ( [ 0; 1; 2; 3; 4; 5 ],
         [ 1680; 660; 660; 840; 840; 1920 ], Some 0 ));
    ("app_notification_states_use_expected_rows",
     S.notification_animation_frames "waiting" 6
     = [ 48; 49; 50; 51; 52; 53 ]
     && S.notification_animation_frames "review" 6
        = [ 64; 65; 66; 67; 68; 69 ]
     && S.notification_animation_frames "failed" 8
        = [ 40; 41; 42; 43; 44; 45; 46; 47 ]);
    ("custom_task_tracks_follow_state_and_other_tracks_honor_manifest",
     S.animation_loop_start ~name:"running"
       ~manifest_loop:false ~frame_count:2
     = Some 0
     && S.animation_loop_start ~name:"review"
          ~manifest_loop:false ~frame_count:6
        = Some 6
     && S.animation_loop_start ~name:"custom"
          ~manifest_loop:false ~frame_count:2
        = None
     && S.animation_durations_ms ~fps:2.0 [ 1; 2 ]
        = [ 500; 500 ]);
    ("load_pet_directory_uses_app_pet_manifest_defaults",
     S.pet_frame_defaults = (192, 208, 8, 9)
     && S.pet_frame_count ~columns:8 ~rows:9 = 72
     && pet_validate () = Ok ());
    ("frame_cache_key_changes_with_spritesheet_contents",
     S.frame_cache_key ~contents_hash:"a" ~width:192
       ~height:208 ~columns:8 ~rows:9
     <> S.frame_cache_key ~contents_hash:"b" ~width:192
          ~height:208 ~columns:8 ~rows:9);
    ("frame_cache_key_changes_with_frame_spec",
     S.frame_cache_key ~contents_hash:"a" ~width:192
       ~height:208 ~columns:8 ~rows:9
     <> S.frame_cache_key ~contents_hash:"a" ~width:384
          ~height:104 ~columns:4 ~rows:18);
    ("load_pet_json_path_uses_containing_directory",
     S.pet_load_path ~selector_kind:`Directory ~codex_home:""
       ~id:"/pets/chefito"
     = "/pets/chefito/spritesheet.webp");
    ("custom_pet_selector_loads_codex_home_pet_manifest",
     S.pet_selector_id "chefito" = "custom-chefito"
     && S.pet_load_path ~selector_kind:`Custom
          ~codex_home:"/home" ~id:"chefito"
        = "/home/pets/chefito/spritesheet.webp");
    ("custom_pet_selector_falls_back_to_legacy_avatar_manifest",
     S.pet_selector_id "legacy" = "custom-legacy"
     && S.pet_load_path ~selector_kind:`Legacy_avatar
          ~codex_home:"/home" ~id:"legacy"
        = "/home/avatars/legacy/spritesheet.webp");
    ("custom_pet_rejects_spritesheet_path_escape",
     is_error_with "spritesheet path must stay inside"
       (pet_validate ~path:"../spritesheet.webp" ()));
    ("custom_pet_rejects_zero_frame_dimensions",
     is_error_with
       "pet frame dimensions and grid counts must be \
        non-zero"
       (pet_validate ~w:0 ()));
    ("custom_pet_rejects_frame_grid_that_does_not_cover_spritesheet",
     is_error_with "pet frame grid must cover spritesheet exactly"
       (pet_validate ~cols:7 ()));
    ("custom_pet_rejects_excessive_frame_count",
     is_error_with "exceeds maximum"
       (pet_validate ~w:8 ~h:8 ~cols:192 ~rows:234 ()));
    ("custom_pet_rejects_empty_animation_frames",
     is_error_with "animation idle must include at least one frame"
       (pet_validate
          ~animations:[ ("idle", [], None, None) ]
          ()));
    ("custom_pet_rejects_animation_frame_outside_grid",
     is_error_with "animation idle references sprite index 72"
       (pet_validate
          ~animations:[ ("idle", [ 72 ], None, None) ]
          ()));
    ("custom_pet_rejects_invalid_animation_fps",
     is_error_with "animation idle fps must be finite and between"
       (pet_validate
          ~animations:
            [ ("idle", [ 0 ], Some 120.0, None) ]
          ()));
    ("custom_pet_rejects_animation_fallback_to_missing_animation",
     is_error_with "animation wave fallback missing does not exist"
       (pet_validate
          ~animations:
            [ ("wave", [ 1 ], None, Some "missing") ]
          ()));
    (* pets picker *)
    ("picker_lists_app_bundled_and_custom_pets",
     let items =
       S.pet_picker_items ~current:(Some "chefito")
         ~custom:[ ("chefito", "Chefito") ]
     in
     List.map (fun i -> i.S.name) items
     = [ "Disable terminal pets"; "BSOD"; "Chefito"; "Codex";
         "Dewey"; "Fireball"; "Null Signal"; "Rocky";
         "Seedy"; "Stacky" ]
     && S.pet_picker_initial_index ~current:(Some "chefito")
          items
        = Some 2
     && (List.nth items 2).search_value
        = Some "custom:chefito");
    ("picker_preselects_codex_without_marking_it_current_when_no_pet_is_configured",
     let items =
       S.pet_picker_items ~current:None ~custom:[]
     in
     S.pet_picker_initial_index ~current:None items = Some 2
     && (List.nth items 2).name = "Codex"
     && not (List.nth items 2).is_current);
    ("picker_marks_disabled_pet_as_current",
     let items =
       S.pet_picker_items ~current:(Some "disabled")
         ~custom:[]
     in
     S.pet_picker_initial_index ~current:(Some "disabled")
       items
     = Some 0
     && (List.hd items).name = "Disable terminal pets"
     && (List.hd items).description = None
     && (List.hd items).is_current
     && (List.hd items).search_value
        = Some "disable disabled hide hidden off none");
    ("picker_imports_legacy_avatar_manifests",
     let items =
       S.pet_picker_items ~current:(Some "custom:legacy")
         ~custom:[ ("legacy", "Legacy") ]
     in
     let legacy =
       List.find (fun i -> i.S.name = "Legacy") items
     in
     legacy.is_current
     && legacy.search_value = Some "custom:legacy");
    ("centered_text_area_centers_vertically",
     S.centered_text_area ~x:5 ~y:10 ~width:20 ~height:8
       ~content_height:2
     = (5, 13, 20, 2));
    (* slash command list *)
    ("stop_command_is_canonical_name",
     S.slash_command_name S.Stop = "stop");
    ("clean_alias_parses_to_stop_command",
     S.slash_command_of_string "clean" = Some S.Stop);
    ("pet_alias_parses_to_pets_command",
     S.slash_command_name S.Pets = "pets"
     && S.slash_command_of_string "pet" = Some S.Pets);
    ("certain_commands_are_available_during_task",
     List.for_all S.slash_available_during_task
       [ S.Goal; S.Ide; S.Title; S.Statusline; S.Raw; S.App ]
     && S.slash_available_in_side_conversation S.Raw
     && S.slash_supports_inline_args S.Raw);
    ("auto_review_command_is_approve",
     S.slash_command_name S.Auto_review = "approve"
     && S.slash_command_of_string "approve"
        = Some S.Auto_review);
    (* update popup *)
    ("update_prompt_snapshot",
     S.update_prompt_lines "9.9.9"
     = [ "Update available! 9.9.9"; "› 1. Update now";
         "  2. Skip"; "  3. Skip until next version";
         "enter continue · esc skip" ]);
    ("update_prompt_confirm_selects_update",
     let prompt =
       S.update_handle_key S.update_prompt_new S.Enter
     in
     S.update_is_done prompt
     && prompt.selection = Some S.Update_now);
    ("update_prompt_dismiss_option_leaves_prompt_in_normal_state",
     let prompt =
       S.update_handle_key
         (S.update_handle_key S.update_prompt_new S.Down)
         S.Enter
     in
     S.update_is_done prompt
     && prompt.selection = Some S.Not_now);
    ("update_prompt_dont_remind_selects_dismissal",
     let prompt =
       S.update_handle_key
         (S.update_handle_key
            (S.update_handle_key S.update_prompt_new S.Down)
            S.Down)
         S.Enter
     in
     S.update_is_done prompt
     && prompt.selection = Some S.Dont_remind);
    ("update_prompt_ctrl_c_skips_update",
     let prompt =
       S.update_handle_key S.update_prompt_new S.Ctrl_c
     in
     S.update_is_done prompt
     && prompt.selection = Some S.Not_now);
    ("update_prompt_navigation_wraps_between_entries",
     let prompt =
       S.update_handle_key S.update_prompt_new S.Up
     in
     prompt.highlighted = S.Dont_remind
     && (S.update_handle_key prompt S.Down).highlighted
        = S.Update_now);
    ("long_update_command_keeps_selected_skip_visible_in_a_short_viewport",
     let prompt =
       S.update_handle_key S.update_prompt_new S.Up
     in
     S.update_short_viewport_lines ~selected_skip:true
     = [ "› 3. Skip until next version";
         "enter continue · esc skip" ]
     && prompt.selection = None
     && (S.update_handle_key prompt S.Esc).selection
        = Some S.Not_now);
  ]
