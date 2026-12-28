(* Completeness deepening round 4 (2026-12-24, tools line):
   semantic 1:1 bodies for 31 registry-only occurrences:
   core/unified_exec 25 (async_watcher 4, errors 2, oneshot
   publish_process 1, process 9, process_manager 5,
   process_tests 2, stdin_approval 2), apply-patch 4
   (derive_new_contents_from_chunks, new_add_for_test,
   apply_patch_with_options, into_contents), shell-command
   parse_with_powershell_ast 1, tools
   for_each_schema_child_mut 1 (upstream codex 52baeae).
   Root-owned process/host effects are parameters; decision
   sequence and error wording are upstream-verbatim. *)

module Json = Codex_json
module Spawn_env = Codex_shell_spawn_environment

(* ============ unified_exec/async_watcher.rs ============ *)

module Async_watcher = struct
  let max_exec_output_deltas_per_call = 10_000
  let trailing_output_grace_ms = 100

  type recv_result =
    | Chunk of string
    | Lagged
    | Closed

  type stream_event =
    | Exit_token_cancelled
    | Grace_elapsed
    | Output_closed
    | Received of recv_result

  (* start_streaming_output select loop: exit starts the
     trailing-output grace window once; grace expiry or
     output closure (only inside the grace window) breaks;
     lagged chunks are skipped, closure breaks.  After
     the loop, queued chunks are drained when output
     closed, then finish + drained notify. *)
  let start_streaming_output ~next_event ~output_closed
      ~try_recv ~push ~finish ~notify_drained =
    let grace_sleep = ref false in
    let rec loop () =
      match next_event ~grace_sleep:!grace_sleep with
      | Exit_token_cancelled ->
          if not !grace_sleep then grace_sleep := true;
          loop ()
      | Grace_elapsed -> if !grace_sleep then () else loop ()
      | Output_closed -> if !grace_sleep then () else loop ()
      | Received (Chunk chunk) ->
          push chunk;
          loop ()
      | Received Lagged -> loop ()
      | Received Closed -> ()
    in
    loop ();
    (* Closure can win the select while the receiver still
       has queued chunks. *)
    if output_closed () then begin
      let rec drain () =
        match try_recv () with
        | Chunk chunk ->
            push chunk;
            drain ()
        | Lagged -> drain ()
        | Closed -> ()
      in
      drain ()
    end;
    finish ();
    notify_drained ()

  (* exit_watcher: wait exit, drained, graceful
     termination, network-denial monitor settlement, then
     the interaction lock; failure message wins over exit
     classification. *)
  let exit_watcher ~wait_exit ~wait_drained
      ~wait_graceful_termination ~network_denial_monitor
      ~lock_interaction ~duration_ms ~take_plugin_metrics
      ~failure_message ~emit_failed ~exit_code ~timed_out
      ~finish_and_track_measurements ~emit_end =
    wait_exit ();
    wait_drained ();
    wait_graceful_termination ();
    (* Deferred network denial deliberately remains
       observable for a short window after process exit. *)
    (match network_denial_monitor with
    | Some monitor -> monitor ()
    | None -> ());
    lock_interaction ();
    let duration = duration_ms () in
    let plugin_metrics = take_plugin_metrics () in
    match failure_message () with
    | Some message ->
        ignore plugin_metrics;
        emit_failed ~fallback_output:"" ~message ~duration
    | None ->
        let exit_code =
          match exit_code () with Some code -> code | None -> -1
        in
        let timed_out = timed_out () in
        finish_and_track_measurements plugin_metrics exit_code;
        emit_end ~fallback_output:"" ~exit_code ~duration
          ~timed_out

  let emit_exec_end_for_unified_exec ~resolve_aggregated_output
      ~emit_success ~fallback_output ~exit_code ~duration
      ~timed_out =
    let aggregated_output =
      resolve_aggregated_output fallback_output
    in
    emit_success ~exit_code ~aggregated_output ~duration
      ~timed_out

  let emit_failed_exec_end_for_unified_exec
      ~resolve_aggregated_output ~emit_failure ~fallback_output
      ~message ~duration =
    let stdout =
      if fallback_output = "" then
        resolve_aggregated_output fallback_output
      else fallback_output
    in
    let aggregated_output =
      if stdout = "" then message
      else stdout ^ "\n" ^ message
    in
    emit_failure ~exit_code:(-1) ~stdout ~stderr:message
      ~aggregated_output ~duration ~timed_out:false
end

(* ============ unified_exec/errors.rs ============ *)

module Errors = struct
  type t =
    | Process_failed of { message : string }
    | Sandbox_denied of {
        message : string;
        output : string;
        original_token_count : int option;
        output_omitted_bytes : int option;
      }
    | Cancelled
    | Missing_command_line
    | Foreign_path of { path : string }
    | Create_process of { message : string }

  let process_failed message = Process_failed { message }

  let with_output_collection_metadata error
      original_token_count output_omitted_bytes =
    match error with
    | Sandbox_denied { message; output; _ } ->
        Sandbox_denied
          {
            message;
            output;
            original_token_count = Some original_token_count;
            output_omitted_bytes;
          }
    | other -> other
end

(* ============ unified_exec/process.rs ============ *)

module Process = struct
  let early_exit_grace_period_ms = 150
  let unified_exec_output_max_bytes = 1024 * 1024
  let unified_exec_output_max_tokens =
    unified_exec_output_max_bytes / 4

  type output_handles = { output_closed : bool ref }

  type t = {
    output : output_handles;
    output_drained : unit -> unit;
    mutable has_exited : bool;
    mutable exit_code_value : int option;
    mutable sandbox_denied_flag : bool;
    sandbox_type : string option;
    mutable startup_handoff : [ `Managed ] option;
    mutable output_task_started : bool;
  }

  let output_handles process = process.output
  let output_drained_notify process = process.output_drained

  let wait_for_exit ~wait_until process =
    wait_until (fun () -> process.has_exited)

  (* OnceCell get_or_init: first writer wins. *)
  let mark_managed process =
    match process.startup_handoff with
    | Some _ -> ()
    | None -> process.startup_handoff <- Some `Managed

  (* oneshot Completion::publish_process: set-once publish,
     then mark managed either way. *)
  let publish_process completion process =
    (match !completion with
    | Some _ -> ()
    | None -> completion := Some process);
    mark_managed process

  let check_for_sandbox_denial_with_text ~detect_denial
      ~record_denial ~formatted_truncate_text process text =
    let executor_reported_denial = process.sandbox_denied_flag in
    let sandbox_type =
      match process.sandbox_type with
      | Some sandbox_type -> sandbox_type
      | None -> "None"
    in
    if
      (not process.has_exited)
      || ((not executor_reported_denial)
         && sandbox_type = "None")
    then Ok ()
    else
      let exit_code =
        match process.exit_code_value with
        | Some code -> code
        | None -> -1
      in
      (* The heuristic only considers failed commands.
         Explicit executor denials still win. *)
      if exit_code = 0 && not executor_reported_denial then
        Ok ()
      else
        let likely_sandbox_denial =
          match detect_denial sandbox_type exit_code text with
          | Some denial ->
              record_denial denial;
              true
          | None -> false
        in
        if executor_reported_denial || likely_sandbox_denial
        then
          let snippet =
            formatted_truncate_text text
              unified_exec_output_max_tokens
          in
          let message =
            if snippet = "" then
              Printf.sprintf "Process exited with code %d"
                exit_code
            else snippet
          in
          Error
            (Errors.Sandbox_denied
               {
                 message;
                 output = text;
                 original_token_count = None;
                 output_omitted_bytes = None;
               })
        else Ok ()

  (* Wait briefly for output closure/notification (20ms
     cap upstream), snapshot, classify. *)
  let check_for_sandbox_denial ~wait_output_settled
      ~snapshot_output ~detect_denial ~record_denial
      ~formatted_truncate_text process =
    wait_output_settled ~timeout_ms:20;
    let aggregated = snapshot_output () in
    let text =
      Codex_shell_snapshot_body.utf8_lossy aggregated
    in
    check_for_sandbox_denial_with_text ~detect_denial
      ~record_denial ~formatted_truncate_text process text

  let check_for_early_sandbox_denial ~timeout_wait
      ~check_for_sandbox_denial process =
    if
      timeout_wait ~timeout_ms:early_exit_grace_period_ms
        (fun () -> process.has_exited)
    then
      match check_for_sandbox_denial process with
      | Error error -> Error error
      | Ok () -> Ok process
    else Ok process

  (* from_spawned: local handle, BoundedAfterExit drain,
     output task, exit watcher marking state + cancelling
     the exit token. *)
  let from_spawned ~new_process ~spawn_local_output_task
      ~spawn_exit_watcher sandbox_type =
    let process =
      new_process ~handle:`Local
        ~sandbox_type:(Some sandbox_type)
        ~drain_policy:`Bounded_after_exit
    in
    process.output_task_started <-
      spawn_local_output_task (output_handles process);
    spawn_exit_watcher (fun exit_code ->
        process.has_exited <- true;
        process.exit_code_value <- exit_code);
    process

  (* from_exec_server_started: older peers do not report
     sandbox_type; skip local classification rather than
     attributing a violation to a guessed backend. *)
  let from_exec_server_started ~new_process
      ~spawn_exec_server_output_task ~started_sandbox_type
      output_drain_policy =
    let process =
      new_process ~handle:`Exec_server
        ~sandbox_type:started_sandbox_type
        ~drain_policy:output_drain_policy
    in
    process.output_task_started <-
      spawn_exec_server_output_task (output_handles process)
        output_drain_policy;
    process
end

(* ============ unified_exec/process_manager.rs ============ *)

module Process_manager = struct
  let post_exit_close_wait_cap_ms = 50

  let codex_permission_profile_env_var =
    "CODEX_PERMISSION_PROFILE"

  let codex_version_env_var = "CODEX_VERSION"

  let codex_apply_patch_preserve_line_endings_env_var =
    "CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS"

  let plugin_metrics_output_env_var = "CODEX_PLUGIN_METRICS_OUTPUT"

  let runtime_env_keys =
    [
      codex_permission_profile_env_var;
      codex_version_env_var;
      codex_apply_patch_preserve_line_endings_env_var;
      plugin_metrics_output_env_var;
    ]

  type shell_environment_policy = {
    inherit_ : string;
    ignore_default_excludes : bool;
    exclude : string list;
    set : (string * string) list;
    include_only : string list;
  }

  type exec_env_policy = {
    inherit_ : string;
    ignore_default_excludes : bool;
    exclude : string list;
    set : (string * string) list;
    include_only : string list;
  }

  let eq_ignore_case a b =
    String.lowercase_ascii a = String.lowercase_ascii b

  let exec_env_policy_from_shell_policy policy =
    let exclude = policy.exclude @ runtime_env_keys in
    let set =
      List.filter
        (fun (key, _) ->
          (not
             (List.exists
                (fun runtime_key ->
                  eq_ignore_case key runtime_key)
                runtime_env_keys))
          && not (Spawn_env.is_non_inheritable_env_var key))
        policy.set
    in
    {
      inherit_ = policy.inherit_;
      ignore_default_excludes = policy.ignore_default_excludes;
      exclude;
      set;
      include_only = policy.include_only;
    }

  (* open_session_with_exec_env: remote policy decider only
     when the launch carries a decision timeout and the
     network proxy yields one; env config + shell snapshot
     stamped onto the request; cancellation only when no
     completion timeout. *)
  let open_session_with_exec_env
      ~open_session_with_prepared_exec_env
      ~policy_decision_timeout_ms ~remote_policy_decider
      ~allow_local_binding ~completion_timeout_present =
    let network_policy_decider =
      match policy_decision_timeout_ms with
      | None -> None
      | Some _ -> remote_policy_decider allow_local_binding
    in
    open_session_with_prepared_exec_env
      ~network_policy_decider
      ~cancel_before_start:(not completion_timeout_present)

  (* open_session_with_prepared_exec_env: remote (or shell
     snapshot) goes through the exec backend with
     StartCancelled mapped to Cancelled and the drain
     policy by remoteness; local resolves the native cwd
     (ForeignPath), program/args (MissingCommandLine),
     the Windows restricting SID gate, then spawns. *)
  let open_session_with_prepared_exec_env ~is_remote
      ~has_shell_snapshot ~start_with_options
      ~from_exec_server_started ~native_cwd ~cwd
      ~program_and_args ~windows_launch
      ~network_proxy_restricting_sid ~spawn_process
      ~from_spawned ~sandbox_type =
    if is_remote || has_shell_snapshot then
      match start_with_options () with
      | Error `Start_cancelled -> Error Errors.Cancelled
      | Error (`Other message) ->
          Error (Errors.Create_process { message })
      | Ok started ->
          let output_drain_policy =
            if is_remote then `Wait_for_output_closure
            else `Bounded_after_exit
          in
          Ok (from_exec_server_started started output_drain_policy)
    else
      match native_cwd () with
      | Error () -> Error (Errors.Foreign_path { path = cwd })
      | Ok native_cwd -> (
          match program_and_args () with
          | None -> Error Errors.Missing_command_line
          | Some (program, args) -> (
              let sid_result =
                if windows_launch then
                  match network_proxy_restricting_sid () with
                  | Some sid -> Ok (Some sid)
                  | None ->
                      Error
                        (Errors.Create_process
                           {
                             message =
                               "managed Windows proxy route is missing its restricting SID";
                           })
                else Ok None
              in
              match sid_result with
              | Error error -> Error error
              | Ok sid -> (
                  match
                    spawn_process ~program ~args ~cwd:native_cwd
                      ~network_proxy_restricting_sid:sid
                  with
                  | Error message ->
                      Error (Errors.Create_process { message })
                  | Ok spawned ->
                      Ok (from_spawned spawned sandbox_type))))

  type orchestrator_error =
    | Turn_aborted
    | Sandbox_denied_output of {
        aggregated_output : string;
        exit_code : int;
      }
    | Other_codex_error of string
    | Other_tool_error of string

  (* open_session_with_sandbox: env assembly order, then
     orchestrator run with error mapping; command approval
     fails on any error; outcome recorded on the span. *)
  let open_session_with_sandbox ~assemble_env ~run_orchestrator
      ~completion_timeout_present ~is_cancelled
      ~command_approval_fail ~record_outcome =
    let env = assemble_env () in
    let result =
      match run_orchestrator env with
      | Ok outcome -> Ok outcome
      | Error Turn_aborted
        when (not completion_timeout_present) && is_cancelled ()
        ->
          Error Errors.Cancelled
      | Error
          (Sandbox_denied_output { aggregated_output; exit_code })
        ->
          let message =
            if aggregated_output = "" then
              Printf.sprintf "Process exited with code %d"
                exit_code
            else aggregated_output
          in
          Error
            (Errors.Sandbox_denied
               {
                 message;
                 output = aggregated_output;
                 original_token_count = None;
                 output_omitted_bytes = None;
               })
      | Error (Other_codex_error debug) ->
          Error (Errors.Create_process { message = debug })
      | Error (Other_tool_error debug) ->
          Error (Errors.Create_process { message = debug })
      | Error Turn_aborted ->
          Error
            (Errors.Create_process { message = "TurnAborted" })
    in
    if Result.is_error result then command_approval_fail ();
    let outcome =
      match result with
      | Ok _ -> "completed"
      | Error _ when is_cancelled () -> "cancelled"
      | Error _ -> "failed"
    in
    record_outcome outcome;
    result

  (* collect_one_shot_output: wait exit or the (pause-
     extended) deadline; bound the post-exit drain even if
     the deadline elapsed during review; mark timed out
     and terminate when still running. *)
  let collect_one_shot_output ~wait_exit_or_deadline
      ~has_exited ~exit_reported ~wait_for_exit_until
      ~mark_timed_out ~terminate_confirmed
      ~fail_and_terminate ~collect_output_until_deadline
      ~deadline_ms ~now_ms =
    wait_exit_or_deadline ();
    let drain_deadline_ms =
      max deadline_ms (now_ms () + post_exit_close_wait_cap_ms)
    in
    if (not (has_exited ())) && exit_reported () then
      wait_for_exit_until drain_deadline_ms;
    if not (has_exited ()) then begin
      mark_timed_out ();
      match terminate_confirmed () with
      | Ok () -> ()
      | Error message -> fail_and_terminate message
    end;
    collect_output_until_deadline drain_deadline_ms
end

(* process_tests.rs fixtures. *)
let remote_process_with_cleanup ~remote_start
    ~from_exec_server_started ~check_for_early_sandbox_denial =
  let started, observed = remote_start () in
  let process =
    from_exec_server_started started `Wait_for_output_closure
  in
  match check_for_early_sandbox_denial process with
  | Ok process -> (process, observed)
  | Error _ -> failwith "remote process should start"

let remote_process ~remote_start ~from_exec_server_started
    ~check_for_early_sandbox_denial =
  fst
    (remote_process_with_cleanup ~remote_start
       ~from_exec_server_started ~check_for_early_sandbox_denial)

(* ============ unified_exec/stdin_approval.rs ============ *)

module Stdin_approval = struct
  type terminal_permissions = {
    policy : string;
    sandbox_source : string;
    launch_permissions : string;
    filesystem_escalated : bool;
    additional_permissions : string option;
    internal_permissions : string option;
  }

  (* Retain the successful attempt's authority
     independently from its baseline. *)
  let for_launch ~capture_policy ~merge_permission_profiles
      ~sandbox_source ~launch_permissions
      ~additional_permissions ~internal_permissions =
    {
      policy =
        capture_policy ~sandbox_source
          (merge_permission_profiles additional_permissions
             internal_permissions);
      sandbox_source;
      launch_permissions;
      filesystem_escalated = false;
      additional_permissions;
      internal_permissions;
    }

  let with_filesystem_escalation permissions =
    { permissions with filesystem_escalated = true }
end

(* ============ apply-patch ============ *)

module Apply_patch = struct
  type source_line = { text : string; ending : string option }

  let into_contents lines =
    let buf = Buffer.create 256 in
    List.iter
      (fun line ->
        Buffer.add_string buf line.text;
        match line.ending with
        | Some ending -> Buffer.add_string buf ending
        | None -> ())
      lines;
    Buffer.contents buf

  let derive_new_contents_from_chunks ~read_file_text
      ~path_text ~parse_source_file ~line_texts
      ~compute_replacements ~apply_replacements chunks =
    match read_file_text () with
    | Error err ->
        Error
          (Printf.sprintf "Failed to read file to update %s: %s"
             path_text err)
    | Ok original_contents -> (
        let source_file = parse_source_file original_contents in
        let original_lines = line_texts source_file in
        match compute_replacements original_lines path_text chunks with
        | Error error -> Error error
        | Ok replacements ->
            let new_contents =
              into_contents
                (apply_replacements source_file replacements)
            in
            Ok (original_contents, new_contents))

  (* new_add_for_test: basename/parent expect()s and the
     synthesized update patch, verbatim. *)
  let new_add_for_test ~basename ~parent ~path content =
    let filename =
      match basename path with
      | Some filename -> filename
      | None -> failwith "path should not be empty"
    in
    let patch =
      Printf.sprintf
        "*** Begin Patch\n*** Update File: %s\n@@\n+ %s\n*** End Patch"
        filename content
    in
    let cwd =
      match parent path with
      | Some parent -> parent
      | None -> failwith "path should have parent"
    in
    ([ (path, content) ], cwd, patch)

  type parse_error =
    | Invalid_patch_error of string
    | Invalid_hunk_error of { message : string; line_number : int }

  let apply_patch_with_options ~parse_patch ~write_stderr
      ~apply_hunks_with_options patch =
    match parse_patch patch with
    | Ok hunks -> apply_hunks_with_options hunks
    | Error (Invalid_patch_error message as error) -> (
        match
          write_stderr (Printf.sprintf "Invalid patch: %s\n" message)
        with
        | Error io_error -> Error io_error
        | Ok () -> Error (Printf.sprintf "ParseError:%s" (match error with Invalid_patch_error m -> m | Invalid_hunk_error _ -> "")))
    | Error
        (Invalid_hunk_error { message; line_number } as _error) -> (
        match
          write_stderr
            (Printf.sprintf
               "Invalid patch hunk on line %d: %s\n" line_number
               message)
        with
        | Error io_error -> Error io_error
        | Ok () ->
            Error
              (Printf.sprintf "ParseError:%s:%d" message
                 line_number))
end

(* ============ shell-command powershell_parser.rs ============ *)

module Powershell_parser = struct
  (* Process-wide cache keyed by executable, poisoned lock
     recovered into_inner upstream. *)
  let parser_processes : (string * string) list ref = ref []

  let parse_with_powershell_ast ~parse_with_cached_process
      executable script =
    parse_with_cached_process parser_processes executable script
end

(* ============ tools json_schema/traversal.rs ============ *)

module Json_schema_traversal = struct
  let definition_table_keys = [ "$defs"; "definitions" ]
  let schema_child_keys = [ "items"; "anyOf"; "oneOf"; "allOf" ]

  type definition_traversal = Include | Exclude

  (* Visit order: properties values, schema child keys,
     non-bool additionalProperties, then definition table
     values when included.  The map is mutated in place
     upstream; here the visitor sees each child value. *)
  let for_each_schema_child_mut map definition_traversal
      visitor =
    (match List.assoc_opt "properties" map with
    | Some (Json.Object properties) ->
        List.iter (fun (_, value) -> visitor value) properties
    | _ -> ());
    List.iter
      (fun key ->
        match List.assoc_opt key map with
        | Some value -> visitor value
        | None -> ())
      schema_child_keys;
    (match List.assoc_opt "additionalProperties" map with
    | Some (Json.Bool _) -> ()
    | Some value -> visitor value
    | None -> ());
    if definition_traversal = Include then
      List.iter
        (fun key ->
          match List.assoc_opt key map with
          | Some (Json.Object definitions) ->
              List.iter
                (fun (_, value) -> visitor value)
                definitions
          | _ -> ())
        definition_table_keys
end
