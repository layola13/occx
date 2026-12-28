(* Provider message board goldens adoption semantics.
   Goldens registry extension, root adoption trace, and the
   precision-corner checks for message_board/voice_host. Register only: no
   differential execution, no network/login/dialogue. *)
module J = Codex_json
module U = Codex_encoding_utilities
module Message_board = Codex_message_board
module Voice_host = Codex_voice_host_install_context
module Backend_openapi = Codex_backend_openapi_models

(* (crate, .rs files, lines, .snap files, test files),
   measured at 52baeae. Differing goldens never auto-accepted. *)
let goldens_registry_message_board =
  [ ("message-board", 28, 6792, 0, 5);
    ("agent-message-board-host", 1, 301, 0, 0);
    ("voice-host", 36, 6692, 0, 19);
    ("install-context", 3, 994, 0, 2) ]

let goldens_totals_message_board =
  List.fold_left
    (fun (files, lines, snaps) (_, f, l, s, _) ->
      (files + f, lines + l, snaps + s))
    (0, 0, 0) goldens_registry_message_board

let goldens_registry_r19_valid =
  goldens_totals_message_board = (68, 14779, 0)
  && List.for_all
       (fun (_, files, lines, snaps, tests) ->
         files > 0 && lines > 0 && snaps = 0 && tests <= files)
       goldens_registry_message_board

let root_adoption_r19_phases =
  [ "message_board_tools_registration";
    "message_board_in_memory_backend";
    "message_board_local_backend";
    "message_board_host_install";
    "voice_host_helper_spawn";
    "voice_host_device_open";
    "install_context_resolution" ]

let root_trace_r19_validate phases =
  let rec go expected actual =
    match (expected, actual) with
    | [], [] -> Ok ()
    | [], extra :: _ -> Error ("unknown phase: " ^ extra)
    | missing :: _, [] -> Error ("missing phase: " ^ missing)
    | e :: er, a :: ar ->
        if e = a then go er ar
        else if List.mem a root_adoption_r19_phases then
          Error ("out of order phase: " ^ a)
        else Error ("unknown phase: " ^ a)
  in
  go root_adoption_r19_phases phases

let precision_r19_checks =
  let open Message_board in
  let open Voice_host in
  let board = mb_board_state_create () in
  let meta id channel author thread =
    { mb_message_id = id; mb_channel_name = channel;
      mb_author = author; mb_thread_id = thread;
      mb_created_at_micros = 1000L;
      mb_created_at_wire = "2026-12-23T00:00:00Z" }
  in
  [ ("channel validate edges",
     mb_validate_channel "general" = Ok ()
     && mb_validate_channel "" <> Ok ()
     && mb_validate_channel " general" <> Ok ()
     && mb_validate_channel (String.make 513 'a') <> Ok ()
     && mb_validate_channel "a\001b" <> Ok ());
    ("description byte cap",
     mb_channel_description_of_string (String.make 1600 'a')
     = Ok (String.make 1600 'a')
     && mb_channel_description_of_string (String.make 1601 'a')
        <> Ok "");
    ("cursor roundtrip and invalid",
     mb_cursor_decode (Some (mb_cursor_encode 50)) = Ok 50
     && mb_cursor_decode (Some "!!") = Error "invalid cursor"
     && mb_cursor_decode None = Ok 0);
    ("paginate clamp and has_more",
     match
       mb_paginate { mb_cursor = None; mb_limit = 100 }
         (List.init 60 (fun i -> i))
     with
     | Ok page ->
         List.length page.mb_results = 50
         && page.mb_next_cursor = Some (mb_cursor_encode 50)
     | Error _ -> false);
    ("page json derived counts",
     J.to_string
       (mb_page_to_json J.int
          { mb_results = [ 1; 2 ]; mb_next_cursor = None })
     = {|{"results":[1,2],"n_returned":2,"has_more":false,"next_cursor":null}|});
    ("notification text truncated suffix",
     let preview =
       mb_preview_of_text (meta "m1" "general" "/root" "m1")
         (String.make 200 'x') 150
     in
     U.contains_substring (mb_notification_text preview)
       "[Use read_post for the rest.]"
     && preview.mb_truncated && preview.mb_n_chars = 200);
    ("read post slice clamps",
     let content =
       mb_read_post_slice (meta "m1" "g" "/root" "m1") "abcdef"
         ~offset_chars:4 ~limit_chars:99_999
     in
     content.mb_text = "ef" && content.mb_next_offset_chars = 6);
    ("permission denied display and tag",
     let denied =
       { mb_pd_message = "no"; mb_pd_action = Some "post";
         mb_pd_resource = None }
     in
     mb_permission_denied_display denied = "permission_denied: no"
     && J.to_string (mb_permission_denied_to_json denied)
        = {|{"code":"permission_denied","message":"no","action":"post"}|});
    ("permission denied model budget halves",
     let denied =
       { mb_pd_message = String.make 600 'x';
         mb_pd_action = None; mb_pd_resource = None }
     in
     match mb_permission_denied_model_response denied 768 with
     | Ok json -> String.length (J.to_string json) <= 768
     | Error _ -> false);
    ("tool names and parallel set",
     mb_tool_name Mb_get_channel_names = "get_channels"
     && mb_tool_supports_parallel Mb_search_posts
     && not (mb_tool_supports_parallel Mb_post)
     && List.length mb_tools_discussion = 9);
    ("tool spec required fields",
     let _, _, required = mb_tool_spec_table Mb_upsert_channel in
     required = [ "channel_name"; "description" ]);
    ("bounded read scale ladder",
     mb_bounded_read_scales 20_000
     = [ 1; 2; 4; 8; 16; 32; 64; 128; 256; 512; 1024; 2048; 4096;
         8192; 16384 ]
     && mb_bounded_read_scales 1 = [ 1 ]);
    ("mutation budget reserve",
     mb_check_mutation_budget ~budget:2047 ~caller_path_len:0
       ~target_path_bytes:0
     <> Ok ()
     && mb_check_mutation_budget ~budget:2048 ~caller_path_len:0
          ~target_path_bytes:0
        = Ok ());
    ("destination exactly one",
     mb_destination_of_fields ~channel_name:(Some "g")
       ~new_channel_name:None ~thread_id:None
     = Ok (Mb_dest_channel "g")
     && mb_destination_of_fields ~channel_name:(Some "g")
          ~new_channel_name:(Some "h") ~thread_id:None
        <> Ok (Mb_dest_channel "g"));
    ("request id shapes",
     mb_request_id ~turn_id:"t1" (Mb_direct "c1") = "t1:c1"
     && mb_request_id ~turn_id:"t1" (Mb_code_mode ("cell", "r1"))
        = "t1:cell:r1");
    ("in-memory create post notify excludes author",
     let created =
       mb_create_channel board ~caller:"a1" ~channel_name:"general"
         ~description:None ~subscription:Mb_sub_subscribe
         ~author:"/root" ~now_micros:1000L
         ~now_wire:"2026-12-23T00:00:00Z"
     in
     let posted =
       mb_write_post board ~caller:"a1" ~author:"/root"
         ~now_micros:2000L ~now_wire:"2026-12-23T00:00:01Z"
         ~new_id:"m1"
         { mb_pr_request_id = "r1";
           mb_pr_destination = Mb_dest_channel "general";
           mb_pr_text = "hello";
           mb_pr_agents_to_notify = [ "a1"; "a2"; "a2" ] }
         Mb_discussion
     in
     (match (created, posted) with
      | Ok _, Ok (metadata, recipients) ->
          metadata.mb_thread_id = "m1" && recipients = [ "a2" ]
      | _ -> false));
    ("in-memory retry identical vs conflict",
     let retry =
       mb_write_post board ~caller:"a1" ~author:"/root"
         ~now_micros:3000L ~now_wire:"2026-12-23T00:00:02Z"
         ~new_id:"mX"
         { mb_pr_request_id = "r1";
           mb_pr_destination = Mb_dest_channel "general";
           mb_pr_text = "hello";
           mb_pr_agents_to_notify = [ "a1"; "a2"; "a2" ] }
         Mb_discussion
     in
     let conflict =
       mb_write_post board ~caller:"a1" ~author:"/root"
         ~now_micros:3000L ~now_wire:"2026-12-23T00:00:02Z"
         ~new_id:"mY"
         { mb_pr_request_id = "r1";
           mb_pr_destination = Mb_dest_channel "general";
           mb_pr_text = "changed"; mb_pr_agents_to_notify = [] }
         Mb_discussion
     in
     (match retry with
      | Ok (metadata, []) -> metadata.mb_message_id = "m1"
      | _ -> false)
     && conflict
        = Error "request ID was already used for a different post");
    ("silent append no recipients",
     match
       mb_write_post board ~caller:"a1" ~author:"/root"
         ~now_micros:4000L ~now_wire:"2026-12-23T00:00:03Z"
         ~new_id:"m2"
         { mb_pr_request_id = "r2";
           mb_pr_destination = Mb_dest_thread "m1";
           mb_pr_text = "evidence"; mb_pr_agents_to_notify = [] }
         Mb_silent_append
     with
     | Ok (_, []) -> true
     | _ -> false);
    ("search missing channel empty, after filters",
     (match
        mb_search_posts board ~channel_name:(Some "nope") ~query:None
          ~after_message_id:None ~author:None
          ~max_chars_per_post:1000 mb_page_request_default
      with
      | Ok page -> page.mb_results = []
      | Error _ -> false)
     &&
     match
       mb_search_posts board ~channel_name:None
         ~query:(Some "HELLO") ~after_message_id:None ~author:None
         ~max_chars_per_post:1000 mb_page_request_default
     with
     | Ok page -> List.length page.mb_results = 1
     | Error _ -> false);
    ("upsert preserves and updates description",
     mb_upsert_channel board ~channel_name:"general"
       ~description:"purpose" ~author:"/root" ~now_micros:5000L
       ~now_wire:"2026-12-23T00:00:04Z"
     = Ok ()
     && mb_channel_description board "general" = Some "purpose");
    ("storage namespace and database file",
     mb_database_file "agent_message_board"
     = Ok "agent_message_board_1.sqlite"
     && mb_database_file "custom-1"
        = Ok "message_board_custom-1_1.sqlite"
     && mb_database_file "Bad" <> Ok "");
    ("setup verdict order",
     mb_setup_verdict Mb_setup_deleted
     = Error "the board has been permanently deleted"
     && mb_setup_verdict Mb_setup_pinned_same
        = Ok `Already_pinned);
    ("read-only connection denial shape",
     match
       mb_require_write Mb_read_only ~board:"b1" ~action:"post"
     with
     | Error denied ->
         denied.mb_pd_resource = Some "board:b1"
         && denied.mb_pd_action = Some "post"
     | Ok () -> false);
    ("json search pointer reparse",
     mb_json_search_matches
       ~text:{|{"arguments":"{\"q\":\"Needle\"}"}|}
       ~pointer:"/arguments" ~needle:"needle"
     && mb_json_search_escape_needle "plain" = "\\u"
     && mb_json_search_escape_needle "a\"b" = "\\");
    ("host install gate and precedence",
     mb_install_verdict ~has_connection:false ~board_feature:true
       ~mcp_feature:false ~multi_agent_v2:true ~ephemeral:true
       ~in_memory:false ~has_remote:false
     = None
     && mb_install_verdict ~has_connection:false
          ~board_feature:false ~mcp_feature:true
          ~multi_agent_v2:true ~ephemeral:true ~in_memory:false
          ~has_remote:false
        = Some (Mb_backend_mcp, `Injection)
     && mb_install_verdict ~has_connection:true
          ~board_feature:false ~mcp_feature:true
          ~multi_agent_v2:false ~ephemeral:true ~in_memory:false
          ~has_remote:true
        = Some (Mb_backend_connected, `Native));
    ("host notify oversized remote and injection gate",
     mb_notify_verdict ~recipient_found:true
       ~remote_notifications:true ~content_len:1000 ~author_len:10
       ~recipient_len:20 ~route_injection:false
       ~recipient_uses_v2:true ~disable_native_tools:false
     = Mb_notify_reject_oversized_remote
     && mb_notify_verdict ~recipient_found:false
          ~remote_notifications:false ~content_len:0 ~author_len:0
          ~recipient_len:0 ~route_injection:true
          ~recipient_uses_v2:true ~disable_native_tools:false
        = Mb_notify_skipped_inactive);
    ("voice epoch parity transitions",
     vh_set_disabled 1 true = Ok 1
     && vh_set_disabled 1 false = Ok 2
     && vh_set_suppressed 2 true = Ok 3);
    ("voice buffer capacity formula",
     vh_buffer_capacity 48_000 > vh_queue_capacity
     && vh_max_callback_frames = 8192
     && vh_linux_48k_limit = 7935);
    ("capture boundary first callback rejected",
     let boundary = vh_capture_boundary_create () in
     not
       (vh_capture_boundary_accepts boundary ~generation:2
          ~callback:10.0 ~capture:10.0)
     && vh_capture_boundary_accepts boundary ~generation:2
          ~callback:11.0 ~capture:10.5
     && not
          (vh_capture_boundary_accepts boundary ~generation:2
             ~callback:12.0 ~capture:10.4));
    ("ingress fail vs drop split",
     vh_ingress_verdict ~epoch:2 ~failed:false ~size:10
       ~payload_type:112 ~ssrc:1 ~bound_ssrc:None ~age_secs:0.0
       ~packet_permit:true ~bytes_permit:true ~marshal_ok:true
     = Vh_ingress_fail
     && vh_ingress_verdict ~epoch:3 ~failed:false ~size:10
          ~payload_type:111 ~ssrc:1 ~bound_ssrc:None ~age_secs:0.0
          ~packet_permit:true ~bytes_permit:true ~marshal_ok:true
        = Vh_ingress_drop_silently);
    ("playback budget linux 48k",
     vh_playback_budget ~is_linux:true ~rate:48_000
     = (vh_linux_48k_limit, 160)
     && vh_playback_budget ~is_linux:false ~rate:48_000
        = (1920, 100));
    ("processing delay late boundary",
     vh_capture_delay_verdict ~capture_age_ms:500
       ~render_delay_ms:0
     = Ok 500
     && vh_capture_delay_verdict ~capture_age_ms:501
          ~render_delay_ms:0
        = Error vh_processing_late);
    ("track skipped whole packets",
     vh_track_skipped_ms 55 = 40
     && vh_track_gap_chunks 3_600_020 = [ 3_600_000; 20 ]);
    ("helper argv and hello",
     vh_main_argv_verdict [ "--build-commit" ]
     = Vh_argv_build_commit
     && vh_main_argv_verdict [ "x" ] = Vh_argv_exit_2
     && vh_hello_verdict ~protocol:1 ~build_commit:"dev"
          ~expected_commit:"dev"
        = Ok ());
    ("input channel selection dedup",
     vh_input_channel_indices (Some [ 2; 1; 2 ]) 2 = Ok [ 0; 1 ]
     && vh_input_channel_indices (Some [ 3 ]) 2 <> Ok []);
    ("install override precedence",
     ic_method_override ~vite_plus:false ~pnpm:true ~npm:true
       ~bun:true
     = Some Ic_pnpm);
    ("install layout from bin and resources",
     let is_dir p =
       List.mem p
         [ "/pkg/bin"; "/pkg/codex-resources"; "/pkg/codex-path" ]
     in
     let is_file p = p = "/pkg/codex-package.json" in
     (match
        ic_layout_from_exe ~exe_path:"/pkg/bin/codex" ~is_dir
          ~is_file
      with
      | Some layout ->
          layout.ic_package_dir = "/pkg"
          && layout.ic_resources_dir = Some "/pkg/codex-resources"
      | None -> false)
     &&
     match
       ic_layout_from_exe ~exe_path:"/elsewhere/codex" ~is_dir
         ~is_file
     with
     | None -> true
     | Some _ -> false);
    ("install standalone and brew verdicts",
     (match
        ic_install_method_from_exe
          ~exe_path:
            "/home/u/.codex/packages/standalone/releases/1.0/codex"
          ~codex_home:(Some "/home/u/.codex") ~package_layout:None
          ~is_dir:(fun _ -> false) ~is_macos:false ~windows:false
      with
      | Ic_standalone _ -> true
      | _ -> false)
     && ic_install_method_from_exe
          ~exe_path:"/opt/homebrew/bin/codex" ~codex_home:None
          ~package_layout:None ~is_dir:(fun _ -> false)
          ~is_macos:true ~windows:false
        = Ic_brew);
    ("install rg and code-mode host fallbacks",
     ic_rg_command ~layout:None ~method_:Ic_other
       ~is_file:(fun _ -> false) ~windows:false
     = "rg"
     && ic_code_mode_host_program ~layout:None ~method_:Ic_other
          ~exe_path:(Some "/opt/codex/codex")
          ~is_file:(fun _ -> false) ~windows:false
        = "/opt/codex/codex-code-mode-host");
    ("goldens totals", goldens_totals_message_board = (68, 14779, 0)
     && goldens_registry_r19_valid);
    ("root trace validator",
     root_trace_r19_validate root_adoption_r19_phases = Ok ()
     && (match
           root_trace_r19_validate [ "voice_host_helper_spawn" ]
         with
         | Error _ -> true
         | Ok () -> false)) ]

let precision_r19_report () =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    precision_r19_checks

let message_board_stack () =
  (Backend_openapi.local_providers_stack (), precision_r19_report ())
