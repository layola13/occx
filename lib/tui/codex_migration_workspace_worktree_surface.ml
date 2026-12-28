(* External-agent config migration flow, workspace command
   runner, worktree startup trust and managed worktree
   creation surface.  Upstream:
   external_agent_config_migration/flow.rs (9 residual
   declarations), workspace_command.rs (8),
   worktree_startup.rs (8) and
   app/managed_worktree_creation.rs (7) non-test bodies at
   52baeae.  Host app-server, git and config effects are
   explicit plans; guard order and wording follow upstream.
   ococ overlap: mini working-directory shapes registered
   only; migration, command/exec and worktree policy are
   codex surface. *)

(* Upstream declarations transcribed: EXTERNAL_AGENT_CONFIG_MIGRATION_NO_ITEMS_MESSAGE,
   DetectedExternalAgentConfigSource, ExternalAgentConfigDetection,
   ExternalAgentConfigDetectionOutcome, record_items, record_error,
   external_agent_config_migration_started_lines,
   external_agent_config_migration_finished_lines,
   remaining_items_handoff, WorkspaceCommandRunner, WorkspaceCommand,
   disable_output_cap, WorkspaceCommandOutput, WorkspaceCommandError,
   has_permission_profile, AppServerWorkspaceCommandRunner,
   has_permission_profile, WorktreeSourceConfig, source_is_untrusted,
   project_is_untrusted, ManagedTuiWorktree, check_source_policy,
   StartupRecovery, report_startup_failure, latest_thread_cwd,
   background_terminals_blocker, check_background_terminals,
   worktree_source_is_untrusted, start_managed_worktree,
   WORKTREE_REQUIRES_IDLE, finish_managed_worktree,
   retained_worktree_error *)

(* ---- external_agent_config_migration/flow.rs ---- *)

let external_agent_config_migration_no_items_message =
  "No compatible setup was found to import."

type migration_item = {
  mi_type : string;
  mi_count : int;
  mi_names : string list;
}

type detected_external_agent_config_source = {
  decs_source : string;
  decs_items : migration_item list;
}

type external_agent_config_detection = {
  ecd_sources : detected_external_agent_config_source list;
  ecd_errors : string list;
}

type external_agent_config_detection_outcome =
  | Detection_sources of detected_external_agent_config_source list
  | Detection_no_items
  | Detection_failed of string

let empty_detection = { ecd_sources = []; ecd_errors = [] }

(* record_items: empty detections are not recorded. *)
let record_items detection ~source ~items =
  if items = [] then detection
  else
    { detection with
      ecd_sources =
        detection.ecd_sources
        @ [ { decs_source = source; decs_items = items } ] }

(* record_error: "{label}: {error}" *)
let record_error detection ~label ~error =
  { detection with
    ecd_errors = detection.ecd_errors @ [ label ^ ": " ^ error ] }

(* finish: any source wins over errors; errors alone fail;
   neither is NoItems. *)
let detection_finish detection =
  if detection.ecd_sources <> [] then
    Detection_sources detection.ecd_sources
  else if detection.ecd_errors = [] then Detection_no_items
  else
    Detection_failed
      ("Could not check for importable setup: "
       ^ String.concat "; " detection.ecd_errors)

(* Names shown per type: plugin names flattened, skills /
   MCP servers / subagents / hooks / commands by name,
   memory strings, session titles only; AgentsMd and
   Config contribute no names.  Counts and names merge by
   item type in first-seen order. *)
let migration_item_names ~item_type ~names =
  match item_type with
  | "AgentsMd" | "Config" -> []
  | _ -> names

let migration_summaries items =
  List.fold_left
    (fun acc item ->
      let names =
        migration_item_names ~item_type:item.mi_type
          ~names:item.mi_names
      in
      if List.exists (fun (t, _, _) -> t = item.mi_type) acc then
        List.map
          (fun (t, count, ns) ->
            if t = item.mi_type then
              (t, count + item.mi_count, ns @ names)
            else (t, count, ns))
          acc
      else acc @ [ (item.mi_type, item.mi_count, names) ])
    [] items

(* remaining_items_handoff *)
let remaining_items_handoff = function
  | 0 -> None
  | 1 ->
      Some
        "1 additional item remains. After it finishes, run /import again to review it."
  | n ->
      Some
        (Printf.sprintf
           "%d additional items remain. After it finishes, run /import again to review them."
           n)

let name_summary names =
  let shown, rest =
    let rec take n = function
      | [] -> ([], [])
      | x :: xs ->
          if n = 0 then ([], x :: xs)
          else
            let a, b = take (n - 1) xs in
            (x :: a, b)
    in
    take 3 names
  in
  String.concat ", " shown
  ^ if rest = [] then ""
    else Printf.sprintf ", +%d more" (List.length rest)

(* external_agent_config_migration_started_lines (plain
   text; upstream styles the bullet dim, headings cyan,
   counts green and the handoff dim). *)
let external_agent_config_migration_started_lines ~label_of
    selected_items remaining_item_count =
  let lines =
    [ "\xe2\x80\xa2 Import started. You can keep working while it finishes.";
      "  Imported setup will apply to new chats.";
      "  Importing:" ]
    @ List.map
        (fun (item_type, count, names) ->
          "    " ^ label_of item_type ^ ": " ^ string_of_int count
          ^ if names = [] then ""
            else " \xe2\x80\x94 " ^ name_summary names)
        (migration_summaries selected_items)
  in
  match remaining_items_handoff remaining_item_count with
  | None -> lines
  | Some handoff -> lines @ [ "  " ^ handoff ]

(* external_agent_config_migration_finished_lines: failed
   counts are green at zero, red otherwise. *)
let external_agent_config_migration_finished_lines ~label_of
    results =
  let imported =
    List.fold_left (fun a (_, s, _) -> a + s) 0 results
  in
  let failed = List.fold_left (fun a (_, _, f) -> a + f) 0 results in
  let failed_tone = if failed = 0 then `Green else `Red in
  let header =
    Printf.sprintf "\xe2\x80\xa2 Import finished: %d imported, %d failed."
      imported failed
  in
  let by_type =
    if results = [] then []
    else
      "  Results by type:"
      :: List.map
           (fun (item_type, successes, failures) ->
             Printf.sprintf "    %s: %d imported, %d failed"
               (label_of item_type) successes failures)
           results
  in
  (header :: by_type
   @ [ "  Run /import again to check for additional items." ],
   failed_tone)

(* Flow guards: in-progress import errors first; detection
   runs per source with include_home and the cwd; one
   source skips the source prompt; a vanished selection
   errors; import failure re-prompts with the error, Skip
   cancels, terminal errors surface as their own outcome. *)
let migration_flow_plan ~import_in_progress ~source_count
    ~selected_available =
  if import_in_progress then `Error_in_progress
  else if source_count = 0 then `No_items
  else if not selected_available then
    `Error "Selected import source is no longer available."
  else if source_count = 1 then `Prompt_items_directly
  else `Prompt_source_then_items

let migration_import_failure error = "Import failed: " ^ error

(* ---- workspace_command.rs ---- *)

type workspace_command = {
  wc_argv : string list;
  wc_cwd : string;
  wc_permission_profile : string option;
  wc_env : (string * string option) list;
  wc_timeout_secs : int;
  wc_disable_output_cap : bool;
}

(* Conservative metadata-probe defaults: 5s, capped output,
   no profile, no env overrides.  Argv-based, never shell. *)
let workspace_command_new ~argv ~cwd =
  { wc_argv = argv; wc_cwd = cwd; wc_permission_profile = None;
    wc_env = []; wc_timeout_secs = 5; wc_disable_output_cap = false }

let workspace_command_env command key value =
  { command with
    wc_env =
      (key, Some value)
      :: List.remove_assoc key command.wc_env }

let workspace_command_timeout command secs =
  { command with wc_timeout_secs = secs }

(* disable_output_cap: only callers owning a full
   user-visible payload (e.g. /diff) opt out. *)
let disable_output_cap command =
  { command with wc_disable_output_cap = true }

type workspace_command_output = {
  wco_exit_code : int;
  wco_stdout : string;
  wco_stderr : string;
}

let workspace_command_success output = output.wco_exit_code = 0

(* Transport/protocol failure; non-zero exits stay outputs
   so a probe miss differs from an infra failure. *)
type workspace_command_error = { wce_message : string }

(* WorkspaceCommandRunner: shared handle; the trait's
   default has_permission_profile is false. *)
type workspace_command_runner = {
  wcr_has_permission_profile : cwd:string -> id:string -> bool;
  wcr_run :
    workspace_command ->
    (workspace_command_output, workspace_command_error) result;
}

let default_has_permission_profile ~cwd:_ ~id:_ = false

type app_server_workspace_command_runner = {
  aswcr_request_handle : string;
}

(* has_permission_profile (app-server): full catalog list
   in the cwd, membership by id; requirements are left to
   command/exec enforcement. *)
let app_server_has_permission_profile ~catalog_ids ~id =
  List.mem id catalog_ids

let workspace_profiles_request_prefix = "workspace-profiles-"
let workspace_requirements_request_prefix = "workspace-requirements-"
let workspace_command_request_prefix = "workspace-command-"

(* gh with a permission profile cannot enforce host
   restrictions: requirements must prove the application
   network unrestricted (explicit null at any level, or
   enabled=false; missing fields do not count). *)
let gh_requirements_unrestricted ~requirements_null
    ~application_null ~network_null ~network_enabled =
  requirements_null || application_null || network_null
  || network_enabled = Some false

let gh_check_needed command =
  command.wc_permission_profile <> None
  && (match command.wc_argv with "gh" :: _ -> true | _ -> false)

let gh_timeout_error = "timed out checking gh permissions"

let gh_unverifiable_error =
  "cannot verify application network permissions for gh"

(* One-off command/exec params: non-tty, no streaming, no
   stdin, timeout in ms (saturating), env omitted when
   empty, no sandbox policy (profile resolved in cwd). *)
let workspace_command_exec_plan command =
  [ `Non_tty; `No_stream_stdin; `No_stream_stdout_stderr;
    `Timeout_ms (command.wc_timeout_secs * 1000);
    (if command.wc_env = [] then `Env_omitted else `Env_present);
    `Disable_output_cap command.wc_disable_output_cap;
    `No_sandbox_policy ]

(* ---- worktree_startup.rs ---- *)

type worktree_source_config = {
  wsc_cli_overrides : (string * string) list;
  wsc_options : string;
}

(* source_is_untrusted: effective project map from the
   layer stack, without resolving execution permissions;
   source distrust is never upgraded. *)
let source_is_untrusted_plan config =
  (`Load_layer_stack config.wsc_cli_overrides, `Project_map_only)

(* project_is_untrusted: active project for the normalized
   cwd under its git trust root, explicitly untrusted. *)
let project_is_untrusted ~active_project_present ~is_untrusted =
  active_project_present && is_untrusted

type managed_tui_worktree = {
  mtw_checkout_root : string;
  mtw_checkout_cwd : string;
  mtw_source_cwd : string;
  mtw_recovery_finished : bool;
}

let bind_worktree_error = "failed to bind managed worktree thread"

(* bind: ownership is bound before exposing the new thread;
   only then is recovery marked finished. *)
let bind_worktree_plan worktree ~thread_id =
  (`Bind_thread (worktree.mtw_checkout_root, thread_id),
   `Mark_recovery_finished)

let untrusted_source_error =
  "`--worktree` cannot create a checkout from an explicitly untrusted source"

(* check_source_policy: reload ignoring project config;
   both the canonical checkout source and the original
   spelling are checked (a symlink into a subdirectory can
   have a different repository ancestor). *)
let check_source_policy ~canonical_untrusted ~canonical
    ~source_cwd ~original_untrusted =
  if canonical_untrusted
     || (canonical <> source_cwd && original_untrusted)
  then Error untrusted_source_error
  else Ok ()

type startup_recovery = {
  sr_root : string;
  sr_finished : bool;
}

(* StartupRecovery: reports at most once, on drop or
   explicit failure; the checkout is kept for manual
   recovery, never force-removed. *)
let startup_recovery_message root =
  Printf.sprintf
    "Startup did not finish binding a thread to this worktree: %S\nThe checkout was kept. Inspect it and confirm no session is using it.\nTo remove it, run `git worktree remove <checkout-path>` from the source repository,\nreplacing <checkout-path> with the path above. Do not use --force."
    root

let report_startup_failure recovery =
  if recovery.sr_finished then `Already_reported_or_bound
  else `Restore_terminal_then_stderr (startup_recovery_message recovery.sr_root)

(* latest_thread_cwd: reverse-scan the rollout for the
   newest TurnContext cwd; any failure keeps the fallback. *)
let latest_thread_cwd ~rollout_cwds_newest_first ~fallback =
  match rollout_cwds_newest_first with
  | Some cwd :: _ -> cwd
  | _ -> fallback

let worktree_local_only_error =
  "`--worktree` is only supported for local sessions"

(* ---- app/managed_worktree_creation.rs ---- *)

let worktree_requires_idle =
  "Creating a worktree requires an idle primary session without queued input."

type background_terminals_result =
  | Terminals_ok of string option (* first process id *)
  | Terminals_server_error of int * string
  | Terminals_other_error

(* background_terminals_blocker: first terminal blocks; a
   local daemon that does not know the method asks for an
   update (wording depends on the DaemonUpdates feature);
   other errors are a plain could-not-check. *)
let background_terminals_blocker ~thread_id ~local_daemon
    ~daemon_updates_enabled ~message_of result =
  match result with
  | Terminals_ok (Some process_id) ->
      Some (message_of thread_id (Some process_id))
  | Terminals_ok None -> None
  | Terminals_server_error (code, message)
    when local_daemon
         && (code = -32601
             || code = -32600
                && (let contains needle =
                      let n = String.length needle
                      and m = String.length message in
                      let rec go i =
                        i + n <= m
                        && (String.sub message i n = needle
                            || go (i + 1))
                      in
                      go 0
                    in
                    contains "thread/backgroundTerminals/list"
                    && (contains "unknown variant"
                        || contains "unknown method"))) ->
      Some
        (if daemon_updates_enabled then
           "The local Codex service cannot check background terminals. Run `codex app-server daemon update`, then restart Codex."
         else
           "The local Codex service cannot check background terminals. Contact your administrator to update it.")
  | _ ->
      Some
        (Printf.sprintf
           "Could not check background terminals for thread %s."
           thread_id)

(* check_background_terminals: limit 1 per thread; a
   retained non-root agent confirmed NotLoaded is skipped,
   never the primary session. *)
let background_terminal_skip ~is_root ~code ~message ~thread_id
    ~status_not_loaded =
  (not is_root) && code = -32600
  && message = "thread not found: " ^ thread_id
  && status_not_loaded

(* worktree_source_is_untrusted wraps config rebuild
   failures with the cwd. *)
let worktree_source_config_error cwd =
  "Failed to rebuild config for cwd " ^ cwd

(* start_managed_worktree guard order (source-only checks
   precede allocation; the transition repeats them). *)
let start_managed_worktree_guard ~untrusted ~remote ~has_root
    ~working_directory_blocker ~pending_creation ~mcp_loading
    ~another_agent_running ~fork_without_saved_history
    ~background_blocker =
  if untrusted then
    Some "Cannot create a worktree from an explicitly untrusted source."
  else if remote then
    Some "Managed worktrees are only supported for local sessions."
  else if not has_root then Some worktree_requires_idle
  else if working_directory_blocker <> None then
    working_directory_blocker
  else if pending_creation then
    Some "A worktree is already being created."
  else if mcp_loading then Some "MCP inventory is still loading."
  else if another_agent_running then
    Some "Cannot change: another agent is running."
  else if fork_without_saved_history then
    Some "Conversation history is not saved."
  else background_blocker

let worktree_creation_task_failed error =
  "Worktree creation task failed: " ^ error

(* finish_managed_worktree: pending flag clears first; the
   completion rechecks the original session (offline,
   misalignment, remote, root thread, cwd, can-change),
   source trust, and destination trust; every retained
   checkout reports its recovery path. *)
let finish_managed_worktree_guard ~offline ~misalignment ~remote
    ~root_matches ~cwd_differs ~can_change ~source_trust
    ~destination_trust_level ~destination_config_error =
  if offline || misalignment || remote || not root_matches
     || cwd_differs || not can_change
  then
    `Retained
      "Cannot continue into the new worktree while the source session changed or is unavailable."
  else if source_trust <> `Trusted then
    `Retained
      "Cannot continue into the new worktree because source configuration changed."
  else
    match destination_config_error with
    | Some error ->
        `Retained
          ("Cannot load the new worktree configuration: " ^ error)
    | None ->
        if destination_trust_level = None then
          `Retained "The new worktree is not trusted; run Codex there."
        else `Transition

(* retained_worktree_error *)
let retained_worktree_error ~reason ~root =
  Printf.sprintf
    "%s A checkout was retained at %s; remove it with `git worktree remove <checkout-path>` from the source repository if it is no longer needed."
    reason root
