(* Provider remote mcp goldens adoption semantics.
   Goldens registry extension, root adoption trace, and the
   precision-corner checks for board_mcp/remote_home. Register only: no
   differential execution, no network/login/dialogue. *)
module J = Codex_json
module Message_board = Codex_message_board
module Board_mcp = Codex_message_board_mcp_remote
module Remote_home = Codex_remote_client_home

(* (crate, .rs files, lines, .snap files, test files),
   measured at 52baeae. Differing goldens never auto-accepted. *)
let goldens_registry_board_mcp =
  [ ("message-board-mcp", 8, 1167, 0, 2);
    ("app-server-remote-client", 6, 1923, 0, 1);
    ("codex-home", 3, 325, 0, 1);
    ("build-info", 3, 360, 0, 1);
    ("utils/redacted-string", 1, 71, 0, 0);
    ("utils/rustls-provider", 3, 81, 0, 2);
    ("utils/home-dir", 1, 134, 0, 0) ]

let goldens_totals_board_mcp =
  List.fold_left
    (fun (files, lines, snaps) (_, f, l, s, _) ->
      (files + f, lines + l, snaps + s))
    (0, 0, 0) goldens_registry_board_mcp

let goldens_registry_r20_valid =
  goldens_totals_board_mcp = (25, 4061, 0)
  && List.for_all
       (fun (_, files, lines, snaps, tests) ->
         files > 0 && lines > 0 && snaps = 0 && tests <= files)
       goldens_registry_board_mcp

let root_adoption_r20_phases =
  [ "message_board_mcp_http_serve";
    "message_board_mcp_local_launch";
    "message_board_mcp_app_server_notifications";
    "remote_client_connect";
    "remote_client_initialize";
    "remote_client_worker";
    "codex_home_instructions_provider";
    "home_dir_resolution";
    "build_info_initialize";
    "rustls_provider_ensure" ]

let root_trace_r20_validate phases =
  let rec go expected actual =
    match (expected, actual) with
    | [], [] -> Ok ()
    | [], extra :: _ -> Error ("unknown phase: " ^ extra)
    | missing :: _, [] -> Error ("missing phase: " ^ missing)
    | e :: er, a :: ar ->
        if e = a then go er ar
        else if List.mem a root_adoption_r20_phases then
          Error ("out of order phase: " ^ a)
        else Error ("unknown phase: " ^ a)
  in
  go root_adoption_r20_phases phases

let precision_r20_checks =
  let open Board_mcp in
  let open Remote_home in
  [ ( "mcp list tools cursor refused",
      (match mbmcp_list_tools ~cursor:(Some "x") Message_board.mb_tools_discussion with
       | Error e -> e.mbmcp_message = mbmcp_pagination_message
       | Ok _ -> false)
      && (match mbmcp_http_list_tools ~cursor:None with
          | Ok tools -> List.length tools = 9
          | Error _ -> false) );
    ( "mcp call plan identity and defaults",
      let server = mbmcp_server_new Message_board.mb_tools_discussion "scope-1" in
      (match
         mbmcp_call_plan server ~name:"post" ~request_id_json:(J.int 7)
           ~arguments:None
       with
       | Ok plan ->
           plan.mbmcp_plan_turn_id = "scope-1"
           && plan.mbmcp_plan_call_id = "7"
           && plan.mbmcp_plan_arguments = "{}"
           && plan.mbmcp_plan_truncation_bytes = None
       | Error _ -> false)
      && (match
            mbmcp_call_plan server ~name:"nope"
              ~request_id_json:(J.str "7") ~arguments:None
          with
          | Error e -> e.mbmcp_message = mbmcp_unknown_tool_message
          | Ok _ -> false) );
    ( "mcp result shaping",
      mbmcp_shape_result (Ok (J.obj [], true))
      = Ok (Mbmcp_structured (J.obj [], false))
      && mbmcp_shape_result (Ok (J.null, false))
         = Ok (Mbmcp_text ("null", true))
      && mbmcp_shape_result (Error (`Blocked "no"))
         = Ok (Mbmcp_error_text "no")
      && (match mbmcp_shape_result (Error (`Fatal "boom")) with
          | Error e -> e.mbmcp_message = mbmcp_tool_failed_message
          | Ok _ -> false) );
    ( "mcp http auth gate",
      mbmcp_serve_admission "" = Error mbmcp_empty_token_message
      && mbmcp_http_authorized ~token:"t"
           ~authorization_header:(Some "Bearer t")
      && not
           (mbmcp_http_authorized ~token:"t"
              ~authorization_header:(Some "Bearer x"))
      && not (mbmcp_http_authorized ~token:"t" ~authorization_header:None) );
    ( "mcp caller metadata",
      mbmcp_parse_caller
        (J.obj
           [ ("threadId", J.str "018f0000-0000-7000-8000-000000000001");
             ("sessionId", J.str "018f0000-0000-7000-8000-000000000002") ])
      = Ok
          ( "018f0000-0000-7000-8000-000000000001",
            "018f0000-0000-7000-8000-000000000002" )
      && (match mbmcp_parse_caller (J.obj [ ("threadId", J.str "th") ]) with
          | Error e -> e.mbmcp_message = mbmcp_caller_metadata_message
          | Ok _ -> false) );
    ( "mcp bind scope rewrite and cancellation",
      mbmcp_bind_verdict ~cancelled:false ~session_scope:"s"
        ~caller_thread_id:"th" (Ok ())
      = Mbmcp_bind_ready "s:th"
      && (match
            mbmcp_bind_verdict ~cancelled:true ~session_scope:"s"
              ~caller_thread_id:"th" (Ok ())
          with
          | Mbmcp_bind_failed e ->
              e.mbmcp_message = mbmcp_shutting_down_message
          | _ -> false) );
    ( "mcp local registry precedence",
      let registry = mbmcp_registry_create () in
      mbmcp_bind_agent registry ~session_id:"s" ~caller:"a" ~label:"agent"
      = Ok ()
      && mbmcp_add_board registry ~session_id:"s" ~label:"tree"
         = Error mbmcp_board_registered_message
      && mbmcp_lookup registry ~session_id:"s" ~caller:"a" = Some "agent"
      && mbmcp_lookup registry ~session_id:"s" ~caller:"b" = None );
    ( "mcp local notify routing",
      mbmcp_local_notify_route ~has_app_server:false (Ok "/root")
      = Mbmcp_notify_membership
      && mbmcp_local_notify_route ~has_app_server:true
           (Error `Thread_not_found)
         = Mbmcp_notify_skipped_inactive
      && mbmcp_local_notify_route ~has_app_server:true (Ok "/root/a")
         = Mbmcp_notify_app_server "/root/a" );
    ( "app-server loopback url gate",
      mbmcp_app_server_url_ok "ws://127.0.0.1:9/rpc"
      && mbmcp_app_server_url_ok "ws://localhost/rpc"
      && mbmcp_app_server_url_ok "ws://[::1]/rpc"
      && not (mbmcp_app_server_url_ok "wss://127.0.0.1/rpc")
      && not (mbmcp_app_server_url_ok "ws://example.com/rpc")
      && not (mbmcp_app_server_url_ok "ws://user@localhost/rpc")
      && not (mbmcp_app_server_url_ok "ws://localhost/rpc?x=1") );
    ( "notice budget boundary",
      mbmcp_notice_within_budget ~content:(String.make 1000 'a')
        ~author:"/root" ~recipient:"/root/a"
      && not
           (mbmcp_notice_within_budget ~content:(String.make 1024 'a')
              ~author:"/root" ~recipient:"/root") );
    ( "inject outcome wording",
      mbmcp_inject_message (Mbmcp_inject_rejected (-32601))
      = Some "app-server rejected request (code -32601)"
      && mbmcp_inject_message Mbmcp_inject_accepted = None );
    ( "persisted host verdicts",
      mbmcp_persisted_agent_path ~caller:"root" ~root:"root"
        ~stored:(Ok (Some None)) ~resolved_owner:(Some "root")
      = Mbmcp_persisted_ok "/root"
      && mbmcp_persisted_agent_path ~caller:"kid" ~root:"root"
           ~stored:(Ok (Some None)) ~resolved_owner:(Some "kid")
         = Mbmcp_persisted_invalid mbmcp_no_persisted_path_message
      && mbmcp_persisted_agent_path ~caller:"kid" ~root:"root"
           ~stored:(Ok None) ~resolved_owner:None
         = Mbmcp_persisted_thread_not_found
      && mbmcp_persisted_resolve [ "a"; "b" ]
         = Error mbmcp_unknown_path_message );
    ( "typed error display layers",
      rc_typed_error_display (Rc_transport_error ("m", "io"))
      = "m transport error: io"
      && rc_typed_error_display
           (Rc_server_error ("m", -1, "bad", Some (J.int 3)))
         = "m failed: bad (code -1), data: 3"
      && not (rc_typed_error_has_source (Rc_server_error ("m", 0, "", None))) );
    ( "event queue coalescing and capacity",
      let queue = rc_queue_create 1 in
      rc_queue_send queue (Rc_q_progress ("t", "u", "i", "one"));
      rc_queue_send queue (Rc_q_progress ("t", "u", "i", "two"));
      rc_queue_send queue (Rc_q_progress ("t", "u", "j", "dropped"));
      rc_queue_send queue (Rc_q_other (Rc_disconnected "bye"));
      rc_queue_recv queue = Some (Rc_q_progress ("t", "u", "i", "two"))
      && rc_queue_recv queue = Some (Rc_q_other (Rc_disconnected "bye"))
      && rc_queue_recv queue = None );
    ( "compression negotiation",
      rc_compression_of_response_header None = Ok Rc_plain
      && rc_compression_of_response_header (Some "zstd-stream-v1")
         = Ok Rc_zstd
      && rc_compression_of_response_header (Some "gzip")
         = Error rc_unsupported_compression_message );
    ( "compression stats percent",
      let stats =
        rc_stats_create ~connection_id:1L ~connection_kind:"listener"
          ~direction:"tx"
      in
      rc_stats_saved_percent stats = None
      && rc_stats_record stats ~uncompressed:200 ~compressed:50
           ~elapsed_secs:61
         = Some "periodic"
      && rc_stats_saved_percent stats = Some 75.0 );
    ( "decoder bound verdicts",
      rc_decode_verdict ~max_message_size:10
        [ { rc_step_read = 4; rc_step_written = 11 } ] ~input_len:4
      = Error rc_decompressed_too_large_message
      && rc_decode_verdict ~max_message_size:10
           [ { rc_step_read = 0; rc_step_written = 0 } ] ~input_len:4
         = Error rc_invalid_compressed_message
      && rc_decode_verdict ~max_message_size:10
           [ { rc_step_read = 4; rc_step_written = 9 };
             { rc_step_read = 0; rc_step_written = 0 } ]
           ~input_len:4
         = Ok 9 );
    ( "frame cap advertisement",
      rc_max_frame_bytes None = rc_default_max_frame_bytes
      && rc_max_frame_bytes (Some "1024") = 1024
      && rc_max_frame_bytes (Some "0") = rc_default_max_frame_bytes
      && rc_max_frame_bytes (Some "999999999")
         = rc_default_max_frame_bytes
      && rc_max_frame_bytes (Some "junk") = rc_default_max_frame_bytes );
    ( "send fragmentation plan",
      rc_send_plan ~write_failed:false ~has_codec:true ~encoded_len:2500
        ~max_frame_bytes:1000
      = Rc_send_fragments [ 1000; 1000; 500 ]
      && rc_fragment_opcodes 3 = [ "binary"; "continue"; "continue" ]
      && rc_send_plan ~write_failed:true ~has_codec:true ~encoded_len:1
           ~max_frame_bytes:1000
         = Rc_send_broken_pipe );
    ( "auth token url gate",
      rc_websocket_url_supports_auth_token "wss://example.com/rpc"
      && rc_websocket_url_supports_auth_token "ws://LOCALHOST/rpc"
      && rc_websocket_url_supports_auth_token "ws://127.0.0.2/rpc"
      && not (rc_websocket_url_supports_auth_token "ws://example.com/rpc")
      && not (rc_websocket_url_supports_auth_token "http://localhost/rpc") );
    ( "initialize params shape",
      let args =
        { rc_required_human_approval = false;
          rc_endpoint = Rc_unix_socket "/tmp/s";
          rc_client_name = "n";
          rc_client_version = "1";
          rc_experimental_api = true;
          rc_mcp_form_elicitation = false;
          rc_opt_out_methods = [];
          rc_channel_capacity = 0 }
      in
      rc_effective_channel_capacity args = 1
      && J.get "capabilities" (rc_initialize_params_json args) <> None );
    ( "initialize metadata extraction",
      let meta =
        rc_metadata_of_result
          (J.obj
             [ ("userAgent", J.str "codex/1.2.3 (linux)");
               ("codexHome", J.str "");
               ("platformOs", J.str "linux") ])
      in
      meta.rc_server_version = Some "1.2.3"
      && meta.rc_codex_home = None
      && meta.rc_platform_os = Some "linux" );
    ( "initialize verdict wording",
      (match
         rc_initialize_verdict ~endpoint:"ws://x"
           (Rc_init_error ("initialize", "no"))
       with
       | Rc_init_failed ("other", message) ->
           message = "remote app server at `ws://x` rejected initialize: no"
       | _ -> false)
      && rc_initialize_verdict ~endpoint:"ws://x" (Rc_init_close None)
         = Rc_init_failed
             ( "connection_aborted",
               "remote app server at `ws://x` closed during initialize: \
                connection closed during initialize" ) );
    ( "worker duplicate and routing",
      let worker = rc_worker_create "ws://x" in
      rc_worker_request worker ~id:"1" ~write_result:(Ok ())
      = Rc_reply_none
      && rc_worker_request worker ~id:"1" ~write_result:(Ok ())
         = Rc_reply_error
             ("invalid_input", rc_duplicate_request_message "1")
      && rc_worker_inbound worker (Rc_msg_response "1")
         = Rc_effect_resolve "1"
      && rc_worker_inbound worker (Rc_msg_response "1") = Rc_effect_drop );
    ( "worker teardown drain",
      let worker = rc_worker_create "ws://x" in
      ignore (rc_worker_request worker ~id:"a" ~write_result:(Ok ()));
      ignore (rc_worker_inbound worker Rc_msg_eof);
      (match rc_worker_drain worker with
       | [ ("a", "unexpected_eof", _) ] -> true
       | _ -> false) );
    ( "close error classification",
      rc_close_error_is_already_closed `Already_closed
      && rc_close_error_is_already_closed (`Io "broken_pipe")
      && not (rc_close_error_is_already_closed (`Io "timed_out")) );
    ( "home instructions candidate walk",
      let loaded =
        home_load ~codex_home:"/h"
          [ Home_contents "  \n"; Home_contents " rules \n" ]
      in
      loaded.home_instructions = Some ("rules", "/h/AGENTS.md")
      && loaded.home_warnings = [] );
    ( "home provider last-good and warning dedupe",
      let state = home_provider_create () in
      let good =
        home_provider_apply state
          { home_instructions = Some ("rules", "/h/AGENTS.md");
            home_warnings = [] }
      in
      let failed =
        home_provider_apply state
          { home_instructions = None; home_warnings = [ "w" ] }
      in
      let failed_again =
        home_provider_apply state
          { home_instructions = None; home_warnings = [ "w" ] }
      in
      good.home_instructions = Some ("rules", "/h/AGENTS.md")
      && failed.home_instructions = Some ("rules", "/h/AGENTS.md")
      && failed.home_warnings = [ "w" ]
      && failed_again.home_warnings = [] );
    ( "home resolution plan",
      home_resolve_plan ~codex_home_env:(Some "") ~home_dir:(Some "/home/u")
      = Home_default "/home/u/.codex"
      && home_resolve_plan ~codex_home_env:None ~home_dir:None
         = Home_error ("not_found", home_no_home_message)
      && home_env_missing_message "/nope"
         = "CODEX_HOME points to \"/nope\", but that path does not exist" );
    ( "build info from version",
      let release = build_info_from_version "1.2.3" in
      let source = build_info_from_version "abc123" in
      let zero = build_info_from_version "0.0.0" in
      release.bi_build_commit = "unknown"
      && build_info_display_version release = "v1.2.3"
      && build_info_display source = "abc123"
      && zero.bi_build_commit = "0.0.0"
      && build_info_display_version
           { source with bi_build_commit = "dev" }
         = "dev" );
    ( "build id gate and shape",
      build_id ~build_commit:"abc" ~target:"x86_64" = None
      && build_id ~build_commit:(String.make 40 'a') ~target:"" = None
      && (match
            build_id ~build_commit:(String.make 40 'A')
              ~target:"x86_64-unknown-linux-gnu"
          with
          | Some id ->
              String.length id = 71
              && String.sub id 0 7 = "sha256:"
          | None -> false) );
    ( "redacted string surfaces",
      let value = redacted_of_string "secret" in
      redacted_to_json value = J.str "secret"
      && redacted_debug_string value = "<redacted>"
      && serde_redacted_to_json value = J.str "[redacted]" );
    ( "rustls ensure verdicts",
      rustls_ensure_verdict ~already_ran:false ~install_ok:false
        ~default_visible:false ~supported_schemes:[]
      = Rustls_host_provider_kept
      && rustls_ensure_verdict ~already_ran:false ~install_ok:true
           ~default_visible:true ~supported_schemes:[]
         = Rustls_panic rustls_scheme_assert_message
      && rustls_ensure_verdict ~already_ran:true ~install_ok:true
           ~default_visible:true ~supported_schemes:[]
         = Rustls_already_ran );
    ( "goldens registry totals", goldens_registry_r20_valid );
    ( "root trace validation",
      root_trace_r20_validate root_adoption_r20_phases = Ok ()
      && root_trace_r20_validate [] <> Ok () ) ]

let precision_r20_count = List.length precision_r20_checks
let precision_r20_all_pass =
  List.for_all (fun (_, ok) -> ok) precision_r20_checks
