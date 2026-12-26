(* Cli unit-test surface, eighth executable-pinning round
   (2026-12-26; upstream 52baeae).  Cluster: the residual
   cases that need no ConfigBuilder / http-client / platform
   host -- cli/src/main.rs format_exit_messages 9 (the tui
   AppExitInfo formatting cli main consumes; production
   transcription in Codex_cli_dispatch, tui overlap
   registered, no link), marketplace_cmd parse 3,
   plugin_cmd_tests writer boundary 2, mcp_cmd_tests
   oauth-secret parse/debug 2, daemon_update_tests handoff
   1 (real spawned script), pid_tracker pid_is_alive 1.

   Registry (cli line only, no cross-track sum):
   - Denominator 447; pinned before: 348; remaining was 99.
   - This round: +18 pinned executably.  Cumulative pinned:
     366 of 447.  Remaining: 81.
   - Blocked, not fake-pinned, in cluster: daemon
     package_update_runs_outside_the_project (update_cli_and_
     daemon config-load + daemon state machine, config
     track), mcp application-network 6 + admin-helper 1
     (ConfigBuilder + http-client policy, config/provider
     tracks), pid_tracker list/tracker 3 (macOS kqueue /
     proc_listchildpids, platform), debug_sandbox config
     9 + cloud_config 2 (ConfigBuilder, config track).
   - Lion classes: pure parse/format semantics, mock-IO at
     the plugin-list writer seam, real process spawn +
     filesystem fixture for the daemon handoff, real kill(0)
     liveness.
   - Parameter differentials pinned alongside: colour on/off,
     empty vs named thread, fatal vs user-requested vs
     interrupted disconnect arms, sparse before/after/repeated,
     broken-pipe vs permission/write-zero at write and flush
     in json and human, secret with url-only / id-only /
     neither, daemon source public-stable vs this-cli and
     exit-7 failure, pid self vs 0 vs negative vs reaped child.

   Assertions are upstream input -> output/status/error
   semantics 1:1, never loosened. *)

open Codex_cli_parse

module D = Dispatch
module E = Effect_decisions

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let parsed argv = match parse argv with Parsed m -> Some m | _ -> None

let one argv id =
  match parsed argv with Some m -> Clap.get_one m id | None -> None

let allv argv id =
  match parsed argv with Some m -> Clap.get_all m id | None -> []

let pos argv id =
  match parsed argv with Some m -> Clap.get_positional m id | None -> None

let error_msg argv = match parse argv with Error msg -> Some msg | _ -> None

(* ---- format_exit_messages (cli/src/main.rs tests) ---- *)

let sample_exit_info thread_id thread_name =
  {
    D.default_app_exit_info with
    D.exit_token_usage =
      { D.zero_token_usage with output_tokens = 2; total_tokens = 2 };
    exit_thread_id = thread_id;
    resume_hint =
      Option.map
        (fun id -> { D.thread_id = id; thread_name })
        thread_id;
  }

let session_id = "123e4567-e89b-12d3-a456-426614174000"

let exit_message_probes =
  let lines info color =
    D.format_exit_messages ~color_enabled:color info
  in
  [
    ( "format_exit_messages_skips_zero_usage",
      lines D.default_app_exit_info false = []
      && lines
           {
             D.default_app_exit_info with
             D.exit_token_usage =
               { D.zero_token_usage with output_tokens = 5 };
           }
           false
         = [] );
    ( "format_exit_messages_preserves_auth_env_through_tui_runner",
      let info = sample_exit_info (Some session_id) None in
      let command =
        D.finish_tui_disconnect_command
          ~command:[ "codex"; "--remote"; "wss://example.com:443/" ]
          ~remote_auth_token_env:(Some "CODEX_REMOTE_TOKEN")
      in
      let info =
        {
          info with
          D.disconnect_info =
            Some
              {
                D.disconnect_command = command;
                stop_hint = Some "press ctrl + x";
              };
        }
      in
      lines info false
      = [
          "Disconnected from this task. Any running work continues.";
          "To reconnect, run:";
          "  codex --remote wss://example.com:443/ \
           --remote-auth-token-env CODEX_REMOTE_TOKEN resume "
          ^ session_id;
          "Stop the current turn: run codex --remote \
           wss://example.com:443/ --remote-auth-token-env \
           CODEX_REMOTE_TOKEN agents, select this task, and press \
           ctrl + x.";
          "Token usage so far: total=2 input=0 output=2";
        ]
      (* differential: no stop hint + user-requested is the
         idle arm, usage keeps the plain prefix *)
      && lines
           {
             info with
             D.disconnect_info =
               Some { D.disconnect_command = command; stop_hint = None };
           }
           false
         = [
             "Disconnected. No turn is running.";
             "To reconnect, run:";
             "  codex --remote wss://example.com:443/ \
              --remote-auth-token-env CODEX_REMOTE_TOKEN resume "
             ^ session_id;
             "Token usage: total=2 input=0 output=2";
           ]
      (* differential: fatal / interrupted disconnect arms *)
      && (match
            lines
              { info with D.exit_reason = D.Fatal_reason "boom" }
              false
          with
         | first :: _ ->
             first
             = "Disconnected from this task. Work may still be running."
         | [] -> false)
      && (match
            lines { info with D.exit_reason = D.Turn_interrupted } false
          with
         | first :: _ ->
             first
             = "Disconnected from this task. The current turn was \
                stopped."
         | [] -> false) );
    ( "format_exit_messages_includes_session_id_without_resume_hint",
      let info = sample_exit_info (Some session_id) None in
      let info =
        {
          info with
          D.exit_token_usage = D.zero_token_usage;
          resume_hint = None;
        }
      in
      String.concat "\n" (lines info false) = "Session ID: " ^ session_id );
    ( "format_exit_messages_includes_session_id_for_fatal_exit_without_resume_hint",
      lines
        {
          D.default_app_exit_info with
          D.exit_thread_id = Some session_id;
          exit_reason = D.Fatal_reason "boom";
        }
        false
      = [ "Session ID: " ^ session_id ] );
    ( "format_exit_messages_includes_resume_hint_for_fatal_exit",
      let info = sample_exit_info (Some session_id) None in
      lines { info with D.exit_reason = D.Fatal_reason "boom" } false
      = [
          "Token usage: total=2 input=0 output=2";
          "To continue this session, run:";
          "  codex resume " ^ session_id;
        ] );
    ( "format_exit_messages_includes_resume_hint_without_color",
      List.for_all
        (fun thread_name ->
          String.concat "\n"
            (lines (sample_exit_info (Some session_id) thread_name) false)
          = "Token usage: total=2 input=0 output=2\n\
             To continue this session, run:\n  codex resume " ^ session_id)
        [ None; Some "" ] );
    ( "format_exit_messages_applies_color_when_enabled",
      lines (sample_exit_info (Some session_id) None) true
      = [
          "Token usage: total=2 input=0 output=2";
          "To continue this session, run:";
          "  \x1b[36mcodex resume " ^ session_id ^ "\x1b[39m";
        ] );
    ( "format_exit_messages_names_picker_item_when_thread_has_name",
      String.concat "\n"
        (lines (sample_exit_info (Some session_id) (Some "my-thread")) false)
      = "Token usage: total=2 input=0 output=2\n\
         To continue this session, run:\n  codex resume " ^ session_id
        ^ "\nOr run codex resume --all and select my-thread." );
    ( "format_exit_messages_colors_commands_and_thread_name",
      lines (sample_exit_info (Some session_id) (Some "my-thread")) true
      = [
          "Token usage: total=2 input=0 output=2";
          "To continue this session, run:";
          "  \x1b[36mcodex resume " ^ session_id ^ "\x1b[39m";
          "Or run \x1b[36mcodex resume --all\x1b[39m and select \
           \x1b[36mmy-thread\x1b[39m.";
        ]
      (* differential: usage separators / cached / reasoning *)
      && D.token_usage_display
           {
             D.input_tokens = 1234567;
             cached_input_tokens = 1000;
             cache_write_input_tokens = 0;
             output_tokens = 2000;
             reasoning_output_tokens = 30;
             total_tokens = 1236567;
           }
         = "Token usage: total=1,235,567 input=1,233,567 (+ 1,000 \
            cached) output=2,000 (reasoning 30)" );
  ]

(* ---- marketplace_cmd parse ---- *)

let marketplace_probes =
  let add argv =
    [ "plugin"; "marketplace"; "add" ] @ argv
  in
  [
    ( "sparse_paths_parse_before_or_after_source",
      pos (add [ "--sparse"; "plugins/foo"; "owner/repo" ]) "source"
      = Some "owner/repo"
      && allv (add [ "--sparse"; "plugins/foo"; "owner/repo" ]) "sparse_paths"
         = [ "plugins/foo" ]
      && pos (add [ "owner/repo"; "--sparse"; "plugins/foo" ]) "source"
         = Some "owner/repo"
      && allv (add [ "owner/repo"; "--sparse"; "plugins/foo" ]) "sparse_paths"
         = [ "plugins/foo" ]
      && pos
           (add
              [
                "--sparse";
                "plugins/foo";
                "--sparse";
                "skills/bar";
                "owner/repo";
              ])
           "source"
         = Some "owner/repo"
      && allv
           (add
              [
                "--sparse";
                "plugins/foo";
                "--sparse";
                "skills/bar";
                "owner/repo";
              ])
           "sparse_paths"
         = [ "plugins/foo"; "skills/bar" ]
      (* differential: missing source is a parse error *)
      && error_msg (add [ "--sparse"; "plugins/foo" ]) <> None );
    ( "upgrade_subcommand_parses_optional_marketplace_name",
      pos [ "plugin"; "marketplace"; "upgrade" ] "marketplace_name" = None
      && parsed [ "plugin"; "marketplace"; "upgrade" ] <> None
      && pos [ "plugin"; "marketplace"; "upgrade"; "debug" ]
           "marketplace_name"
         = Some "debug"
      && error_msg [ "plugin"; "marketplace"; "upgrade"; "a"; "b" ] <> None );
    ( "remove_subcommand_parses_marketplace_name",
      pos [ "plugin"; "marketplace"; "remove"; "debug" ] "marketplace_name"
      = Some "debug"
      && error_msg [ "plugin"; "marketplace"; "remove" ] <> None );
  ]

(* ---- plugin_cmd_tests writer boundary ---- *)

let plugin_list_probes =
  let failing_writer ~failure ~kind =
    {
      E.write =
        (fun bytes ->
          match failure with
          | `Write -> Error { E.io_kind = kind; io_message = "output failed" }
          | `Flush ->
              ignore bytes;
              Ok ());
      flush =
        (fun () ->
          match failure with
          | `Write -> Ok ()
          | `Flush ->
              Error { E.io_kind = kind; io_message = "output failed" });
    }
  in
  let run ~failure ~kind ~json =
    E.write_plugin_list
      ~writer:(failing_writer ~failure ~kind)
      ~marketplaces:[] ~marketplace_name:None ~json ~available:true
  in
  [
    ( "plugin_list_treats_broken_pipe_as_success",
      List.for_all
        (fun json ->
          List.for_all
            (fun failure -> run ~failure ~kind:"BrokenPipe" ~json = Ok ())
            [ `Write; `Flush ])
        [ false; true ]
      (* differential: a working writer gets the exact empty
         human / json payloads *)
      && (let buf = Buffer.create 64 in
          let writer =
            {
              E.write =
                (fun bytes ->
                  Buffer.add_string buf bytes;
                  Ok ());
              flush = (fun () -> Ok ());
            }
          in
          E.write_plugin_list ~writer ~marketplaces:[]
            ~marketplace_name:None ~json:false ~available:true
          = Ok ()
          && Buffer.contents buf = "No marketplace plugins found.\n")
      && (let buf = Buffer.create 64 in
          let writer =
            {
              E.write =
                (fun bytes ->
                  Buffer.add_string buf bytes;
                  Ok ());
              flush = (fun () -> Ok ());
            }
          in
          E.write_plugin_list ~writer ~marketplaces:[]
            ~marketplace_name:None ~json:true ~available:true
          = Ok ()
          && Buffer.contents buf
             = "{\n  \"installed\": [],\n  \"available\": []\n}\n") );
    ( "plugin_list_preserves_other_output_errors",
      List.for_all
        (fun json ->
          List.for_all
            (fun failure ->
              List.for_all
                (fun kind ->
                  run ~failure ~kind ~json
                  = Error { E.io_kind = kind; io_message = "output failed" })
                [ "PermissionDenied"; "WriteZero" ])
            [ `Write; `Flush ])
        [ false; true ] );
  ]

(* ---- mcp_cmd_tests oauth secret ---- *)

let mcp_secret_probes =
  let secret = "cli-secret-marker" in
  let add_argv extra =
    [ "mcp"; "add"; "private"; "--oauth-client-secret"; secret ] @ extra
  in
  [
    ( "oauth_client_secret_is_redacted_in_parsed_command_debug",
      let argv =
        [
          "mcp";
          "add";
          "private";
          "--url";
          "https://example.com/mcp";
          "--oauth-client-id";
          "registered-client";
          "--oauth-client-secret";
          secret;
        ]
      in
      one argv "oauth_client_secret" = Some secret
      &&
      let debug =
        Subcommand_logic.mcp_add_debug ~name:"private"
          ~url:(one argv "url")
          ~oauth_client_id:(one argv "oauth_client_id")
          ~oauth_client_secret:(one argv "oauth_client_secret")
      in
      (not (contains debug secret))
      && contains debug "oauth_client_secret: Some(<redacted>)" );
    ( "oauth_client_secret_requires_url_and_client_id_without_disclosure",
      List.for_all
        (fun extra ->
          match error_msg (add_argv extra) with
          | Some msg -> not (contains msg secret)
          | None -> false)
        [
          [ "--url"; "https://example.com/mcp" ];
          [ "--oauth-client-id"; "registered-client" ];
          [];
        ] );
  ]

(* ---- daemon_update_tests handoff (real spawn) ---- *)

let daemon_handoff_probe =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-ut8-daemon-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o700 with Unix.Unix_error _ -> ());
  let executable = Filename.concat dir "launching CLI" in
  let receipt = executable ^ ".args" in
  let write_executable body =
    let oc = open_out_bin executable in
    output_string oc body;
    close_out oc;
    Unix.chmod executable 0o700
  in
  let read_receipt () =
    let ic = open_in_bin receipt in
    let body = really_input_string ic (in_channel_length ic) in
    close_in ic;
    body
  in
  write_executable "#!/bin/sh\nprintf '%s\\n' \"$@\" > \"$0.args\"\n";
  let lines = ref [] in
  let emit line = lines := line :: !lines in
  let public =
    E.run_daemon_update_action ~emit ~cli_executable:(Some executable)
      E.Daemon_public_stable
  in
  let public_receipt = read_receipt () in
  let this_cli =
    E.run_daemon_update_action ~emit ~cli_executable:(Some executable)
      E.Daemon_this_cli
  in
  let this_cli_receipt = read_receipt () in
  write_executable "#!/bin/sh\nexit 7\n";
  let failure =
    E.run_daemon_update_action ~emit ~cli_executable:(Some executable)
      E.Daemon_this_cli
  in
  let missing =
    E.run_daemon_update_action ~emit ~cli_executable:None E.Daemon_this_cli
  in
  (try Sys.remove receipt with Sys_error _ -> ());
  (try Sys.remove executable with Sys_error _ -> ());
  (try Unix.rmdir dir with Unix.Unix_error _ -> ());
  ( "daemon_handoff_uses_selected_executable_and_propagates_failure",
    public = Ok ()
    && public_receipt = "app-server\ndaemon\nupdate\n"
    && this_cli = Ok ()
    && this_cli_receipt = "app-server\ndaemon\nupdate\n--from-cli\n--yes\n"
    && (match failure with
       | Error msg -> contains msg "Daemon update failed"
       | Ok () -> false)
    && missing = Error "Cannot locate the launching Codex CLI"
    && List.rev !lines
       = [
           "Updating the local background server...";
           "Relaunch Codex to reconnect.";
           "Updating the local background server...";
           "Relaunch Codex to reconnect.";
           "Updating the local background server...";
         ] )

(* ---- pid_tracker pid_is_alive ---- *)

let pid_alive_probe =
  let child = Unix.fork () in
  let reaped_dead =
    if child = 0 then exit 0
    else
      let _, _ = Unix.waitpid [] child in
      child
  in
  ( "pid_is_alive_detects_current_process",
    Debug_sandbox_launch.pid_is_alive (Unix.getpid ())
    && not (Debug_sandbox_launch.pid_is_alive 0)
    && not (Debug_sandbox_launch.pid_is_alive (-1))
    && not (Debug_sandbox_launch.pid_is_alive reaped_dead) )

let probes () =
  exit_message_probes @ marketplace_probes @ plugin_list_probes
  @ mcp_secret_probes @ [ daemon_handoff_probe; pid_alive_probe ]
