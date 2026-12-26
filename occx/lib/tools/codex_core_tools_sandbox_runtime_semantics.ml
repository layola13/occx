(* Completeness deepening round 4 (2026-12-24, tools line):
   semantic 1:1 bodies for 21 registry-only core/tools
   occurrences: network_approval 5 (remote_decisions_drained,
   record_blocked_request, handle_inline_policy_request,
   build_blocked_request_observer, build_network_policy_decider),
   runtimes committed_delta 1, runtimes/mod 5, mod_tests
   test_credential_broker_network_proxy 1, unified_exec launch
   with_launch_failure_events 1, sandboxing 8 (upstream codex
   52baeae).  Root-owned session/proxy/host effects are
   parameters; decision sequence and error wording are
   upstream-verbatim. *)

module Snapshot = Codex_shell_snapshot_body
module Spawn_env = Codex_shell_spawn_environment
module Proxy_env = Codex_network_proxy_env

let is_valid_shell_variable_name =
  Snapshot.is_valid_shell_variable_name

let is_non_inheritable_env_var =
  Spawn_env.is_non_inheritable_env_var

type env = (string * string) list

let env_get env key = List.assoc_opt key env
let env_contains env key = List.mem_assoc key env

let env_insert env key value =
  (key, value) :: List.remove_assoc key env

let env_remove env key =
  (List.assoc_opt key env, List.remove_assoc key env)

(* ============ network_approval.rs ============ *)

module Network_approval = struct
  let reason_not_allowed = "not_allowed"

  type protocol = Http | Https_connect | Socks5_tcp | Socks5_udp

  type approval_protocol =
    | Approval_http
    | Approval_https
    | Approval_socks5_tcp
    | Approval_socks5_udp

  let approval_protocol_of = function
    | Http -> Approval_http
    | Https_connect -> Approval_https
    | Socks5_tcp -> Approval_socks5_tcp
    | Socks5_udp -> Approval_socks5_udp

  type network_decision = Deny of string | Allow | Ask of string

  (* DeferredNetworkApproval::remote_decisions_drained:
     with a shared-ingress remote proxy, wait for remote
     deciders and return once shared ingress is observed;
     otherwise pend forever. *)
  type remote_drained =
    | Drained
    | Pending_forever

  let remote_decisions_drained ~execution_proxy
      ~wait_for_remote_policy_deciders ~shared_ingress =
    match execution_proxy with
    | Some () ->
        wait_for_remote_policy_deciders ();
        if shared_ingress () then Drained else Pending_forever
    | None -> Pending_forever

  (* record_blocked_request: no denial message, no record;
     owner resolved by execution id when present, else the
     single active call; outcome recorded if absent. *)
  let record_blocked_request ~denied_network_policy_message
      ~execution_id ~resolve_active_call_by_execution_id
      ~resolve_single_active_call ~record_call_outcome_if_absent =
    match denied_network_policy_message () with
    | None -> ()
    | Some message ->
        let owner_call =
          match execution_id with
          | Some execution_id ->
              resolve_active_call_by_execution_id execution_id
          | None -> resolve_single_active_call ()
        in
        (match owner_call with
        | None -> ()
        | Some registration_id ->
            record_call_outcome_if_absent registration_id message)

  type pending_decision = Pending_deny | Pending_allow_once
    | Pending_allow_for_session

  let pending_to_network_decision = function
    | Pending_deny -> Deny reason_not_allowed
    | Pending_allow_once | Pending_allow_for_session -> Allow

  type review_decision =
    | Approved
    | Approved_execpolicy_amendment
    | Approved_for_session
    | Network_policy_amendment of { action : [ `Allow | `Deny ] }
    | Approved_mcp_policy_amendment
    | Denied of string
    | Timed_out
    | Abort

  type approval_result =
    | Approval_ok of review_decision
    | Approval_rejected of string
    | Approval_codex_error of { turn_aborted : bool; message : string }

  (* handle_inline_policy_request, decision sequence
     verbatim.  Host effects (attribution, session host
     decision, pending registry, approval request, policy
     persistence, telemetry, session host sets) are
     parameters invoked in upstream order. *)
  let handle_inline_policy_request ~protocol ~host
      ~resolve_request_attribution ~owner_cancelled
      ~active_turn ~session_host_decision ~format_network_target
      ~port ~get_or_create_pending_approval ~wait_for_decision
      ~permission_profile_allows ~approval_policy_allows
      ~approval_id ~owner_registration_id ~owner_command
      ~owner_cwd ~environment_cwd ~turn_cwd ~new_uuid
      ~owner_call_id ~owner_tool_name ~request_approval
      ~run_until_cancelled ~record_call_outcome
      ~store_call_outcome ~tool_decision_telemetry
      ~acquire_commit_permit ~session_denied_contains
      ~session_approved_insert ~persist_network_policy_amendment
      ~record_network_policy_amendment_message ~warn
      ~send_warning_event ~session_denied_remove
      ~session_denied_insert ~session_approved_remove
      ~complete_pending ~set_decision_on_drop =
    let _protocol = approval_protocol_of protocol in
    match resolve_request_attribution () with
    | None -> Deny reason_not_allowed
    | Some (owner_present, active_environment_id) ->
        if owner_present && owner_cancelled () then
          Deny reason_not_allowed
        else
          let active_turn_value = active_turn () in
          let environment_id =
            match active_environment_id with
            | Some _ as id -> id
            | None ->
                Option.bind active_turn_value (fun (_, env) -> env)
          in
          (match environment_id with
          | None -> Deny reason_not_allowed
          | Some environment_id -> (
              match session_host_decision () with
              | Some decision -> decision
              | None ->
                  let target =
                    format_network_target host port
                  in
                  let policy_denial_message =
                    Printf.sprintf
                      "Network access to \"%s\" was blocked by policy."
                      target
                  in
                  let prompt_reason =
                    Printf.sprintf
                      "Network access to %s requires approval"
                      host
                  in
                  (match active_turn_value with
                  | None ->
                      if owner_present then
                        record_call_outcome
                          policy_denial_message;
                      Deny reason_not_allowed
                  | Some (turn_id, _) -> (
                      let pending, is_owner =
                        get_or_create_pending_approval ()
                      in
                      if not is_owner then
                        pending_to_network_decision
                          (wait_for_decision pending)
                      else if
                        not (permission_profile_allows ())
                      then begin
                        if owner_present then
                          record_call_outcome
                            policy_denial_message;
                        complete_pending Pending_deny;
                        Deny reason_not_allowed
                      end
                      else if not (approval_policy_allows ()) then begin
                        if owner_present then
                          record_call_outcome
                            policy_denial_message;
                        complete_pending Pending_deny;
                        Deny reason_not_allowed
                      end
                      else
                        let guardian_approval_id = approval_id () in
                        let hook_run_id_suffix =
                          if owner_present then
                            Printf.sprintf "%s#%s"
                              guardian_approval_id
                              (owner_registration_id ())
                          else guardian_approval_id
                        in
                        let prompt_command =
                          [ "network-access"; target ]
                        in
                        let command =
                          if owner_present then owner_command ()
                          else String.concat " " prompt_command
                        in
                        let cwd =
                          match owner_cwd () with
                          | Some cwd -> cwd
                          | None -> (
                              match environment_cwd environment_id with
                              | Some cwd -> cwd
                              | None -> turn_cwd ())
                        in
                        let approval_call_id =
                          Printf.sprintf "%s#%s"
                            guardian_approval_id (new_uuid ())
                        in
                        let telemetry_call_id =
                          if owner_present then owner_call_id ()
                          else new_uuid ()
                        in
                        let telemetry_tool_name =
                          if owner_present then owner_tool_name ()
                          else "network_access"
                        in
                        ignore hook_run_id_suffix;
                        ignore command;
                        ignore cwd;
                        ignore approval_call_id;
                        ignore turn_id;
                        let approval =
                          request_approval ~target ~host
                            ~prompt_reason
                            ~policy_denial_message
                        in
                        let approval_result =
                          if owner_present then
                            run_until_cancelled approval
                          else Some approval
                        in
                        (match approval_result with
                        | None ->
                            complete_pending Pending_deny;
                            Deny reason_not_allowed
                        | Some (Approval_rejected rejection) ->
                            if owner_present then
                              record_call_outcome rejection;
                            tool_decision_telemetry
                              telemetry_tool_name
                              telemetry_call_id
                              (Denied
                                 "network approval was rejected");
                            complete_pending Pending_deny;
                            Deny reason_not_allowed
                        | Some
                            (Approval_codex_error
                               { turn_aborted; message }) ->
                            let telemetry_decision =
                              if turn_aborted then Abort
                              else
                                Denied
                                  "network approval failed"
                            in
                            if owner_present then
                              record_call_outcome
                                (if turn_aborted then
                                   "rejected by user"
                                 else
                                   Printf.sprintf
                                     "Error while requesting approval: %s"
                                     message);
                            tool_decision_telemetry
                              telemetry_tool_name
                              telemetry_call_id
                              telemetry_decision;
                            complete_pending Pending_deny;
                            Deny reason_not_allowed
                        | Some (Approval_ok approval_decision) ->
                            (match approval_decision with
                            | Network_policy_amendment
                                { action = `Deny }
                              when owner_present ->
                                (* Preserve the denial before
                                   waiting for the policy
                                   commit. *)
                                ignore
                                  (store_call_outcome
                                     "rejected by user")
                            | _ -> ());
                            let needs_permit =
                              match approval_decision with
                              | Approved
                              | Approved_execpolicy_amendment
                              | Approved_for_session
                              | Network_policy_amendment _ ->
                                  true
                              | Approved_mcp_policy_amendment
                              | Denied _ | Timed_out | Abort ->
                                  false
                            in
                            if
                              needs_permit
                              && not (acquire_commit_permit ())
                            then begin
                              complete_pending Pending_deny;
                              Deny reason_not_allowed
                            end
                            else
                              let resolved, telemetry_decision =
                                match approval_decision with
                                | Approved
                                | Approved_execpolicy_amendment
                                | Approved_for_session ->
                                    if session_denied_contains ()
                                    then begin
                                      if owner_present then
                                        record_call_outcome
                                          policy_denial_message;
                                      ( Pending_deny,
                                        Denied
                                          "network approval was not applied"
                                      )
                                    end
                                    else if
                                      approval_decision
                                      = Approved_for_session
                                    then begin
                                      session_approved_insert ();
                                      ( Pending_allow_for_session,
                                        approval_decision )
                                    end
                                    else
                                      ( Pending_allow_once,
                                        approval_decision )
                                | Network_policy_amendment
                                    { action } ->
                                    let applied_decision =
                                      match action with
                                      | `Allow ->
                                          Pending_allow_for_session
                                      | `Deny -> Pending_deny
                                    in
                                    (* The proxy can apply a
                                       rule before the disk
                                       write fails. The
                                       callback determines the
                                       live decision, while
                                       the save determines
                                       what we report. *)
                                    let saved =
                                      persist_network_policy_amendment
                                        action
                                        (fun () ->
                                          set_decision_on_drop
                                            applied_decision)
                                    in
                                    let resolved =
                                      applied_decision
                                    in
                                    let telemetry_decision =
                                      match saved with
                                      | Ok () ->
                                          record_network_policy_amendment_message
                                            action;
                                          approval_decision
                                      | Error err ->
                                          let message =
                                            Printf.sprintf
                                              "Failed to apply network policy amendment: %s"
                                              err
                                          in
                                          warn message;
                                          send_warning_event
                                            message;
                                          if
                                            resolved
                                            = Pending_allow_for_session
                                          then Approved_for_session
                                          else
                                            Denied
                                              "network approval was not applied"
                                    in
                                    (match action with
                                    | `Allow
                                      when resolved
                                           = Pending_allow_for_session
                                      ->
                                        session_denied_remove ();
                                        session_approved_insert ()
                                    | `Allow ->
                                        if owner_present then
                                          record_call_outcome
                                            policy_denial_message
                                    | `Deny ->
                                        if owner_present then
                                          record_call_outcome
                                            "rejected by user";
                                        session_approved_remove ();
                                        session_denied_insert ());
                                    (resolved, telemetry_decision)
                                | Approved_mcp_policy_amendment
                                | Denied _ | Timed_out | Abort ->
                                    (* error!: centralized
                                       network approval
                                       returned an invalid
                                       decision *)
                                    if owner_present then
                                      record_call_outcome
                                        "Error while requesting approval";
                                    ( Pending_deny,
                                      Denied
                                        "network approval was not applied"
                                    )
                              in
                              set_decision_on_drop resolved;
                              tool_decision_telemetry
                                telemetry_tool_name
                                telemetry_call_id
                                telemetry_decision;
                              complete_pending resolved;
                              pending_to_network_decision
                                resolved)))))

  let build_blocked_request_observer ~shared_ingress_registered
      ~record_network_sandbox_violation ~record_blocked_request =
    shared_ingress_registered := true;
    fun blocked ->
      record_network_sandbox_violation blocked;
      record_blocked_request blocked

  let build_network_policy_decider ~upgrade_session
      ~handle_inline_policy_request request =
    match upgrade_session () with
    | None -> Ask "not_allowed"
    | Some session -> handle_inline_policy_request session request
end

(* ============ runtimes/apply_patch.rs ============ *)

module Apply_patch_runtime = struct
  type 'delta t = { committed_delta_field : 'delta }

  let committed_delta runtime = runtime.committed_delta_field
end

(* ============ runtimes/mod.rs ============ *)

module Runtimes = struct
  let proxy_active_env_key = Proxy_env.proxy_active_env_key

  let credential_broker_active_env_key =
    Proxy_env.credential_broker_active_env_key

  let snapshot_brokered_value_env_prefix =
    Snapshot.snapshot_brokered_value_env_prefix

  let snapshot_brokered_unset_env_prefix =
    Snapshot.snapshot_brokered_unset_env_prefix

  let snapshot_original_bash_env_env_key =
    "CODEX_NETWORK_PROXY_SNAPSHOT_ORIGINAL_BASH_ENV"

  let snapshot_original_posix_env_env_key =
    "CODEX_NETWORK_PROXY_SNAPSHOT_ORIGINAL_POSIX_ENV"

  let snapshot_original_zdotdir_env_key =
    "CODEX_NETWORK_PROXY_SNAPSHOT_ORIGINAL_ZDOTDIR"

  type sandbox_permissions =
    | Use_default
    | Require_escalated
    | With_additional_permissions

  let requires_escalated_permissions = function
    | Require_escalated -> true
    | Use_default | With_additional_permissions -> false

  (* Escalated commands intentionally use the original,
     unbrokered environment.  This branch is defensive
     cleanup for a caller that passes an environment
     already prepared by Codex: without the proxy-active
     marker nothing is stripped, so user proxy/CA settings
     survive escalation.  [managed_ca_dir] / [macos] feed
     strip_managed_proxy_env (see Codex_network_proxy_env). *)
  let exec_env_for_sandbox_permissions ~windows ~macos
      ~managed_ca_dir env sandbox_permissions =
    if
      requires_escalated_permissions sandbox_permissions
      && env_contains env proxy_active_env_key
    then
      Proxy_env.strip_managed_proxy_env ~windows ~macos
        ~managed_ca_dir env
    else env

  (* prepend_path_entry (unix): prepends [path_entry] to
     PATH, removing duplicate and empty existing entries.
     Returns the updated env and PATH value, or the env
     untouched with [None] when [path_entry] is empty, so
     an empty entry does not add the current working
     directory to command lookup. *)
  let prepend_path_entry env path_entry =
    if path_entry = "" then (env, None)
    else
      let updated_path =
        match env_get env "PATH" with
        | Some path when path <> "" ->
            path_entry
            :: (String.split_on_char ':' path
               |> List.filter (fun entry ->
                      entry <> "" && entry <> path_entry))
            |> String.concat ":"
        | _ -> path_entry
      in
      (env_insert env "PATH" updated_path, Some updated_path)

  (* RuntimePathPrepends: PATH entries owned by Codex
     runtime setup, applied to the live exec environment
     immediately and replayed after restoring a shell
     snapshot, unless the user explicitly overrides PATH. *)
  type runtime_path_prepends = { entries : string list }

  let runtime_path_prepends_default = { entries = [] }

  let runtime_path_prepends_prepend prepends env path_entry =
    let env, updated = prepend_path_entry env path_entry in
    match updated with
    | None -> (prepends, env)
    | Some _ ->
        ( {
            entries =
              List.filter (fun entry -> entry <> path_entry)
                prepends.entries
              @ [ path_entry ];
          },
          env )

  let shell_single_quote input =
    let buf = Buffer.create (String.length input + 8) in
    String.iter
      (fun c ->
        if c = '\'' then Buffer.add_string buf "'\"'\"'"
        else Buffer.add_char buf c)
      input;
    Buffer.contents buf

  let runtime_path_prepends_shell_exports_after_snapshot
      prepends explicit_env_overrides =
    if env_contains explicit_env_overrides "PATH" then ""
    else
      prepends.entries
      |> List.filter (fun entry -> entry <> "")
      |> List.map (fun entry ->
             let entry = shell_single_quote entry in
             Printf.sprintf
               "if [ -n \"${PATH:-}\" ]; then export PATH='%s':\"$PATH\"; else export PATH='%s'; fi"
               entry entry)
      |> String.concat "\n"

  (* apply_package_path_prepend (unix): the package layout
     path dir is root-owned install context, a parameter;
     absent layout or path dir leaves env and prepends
     untouched. *)
  let apply_package_path_prepend ~package_path_dir prepends
      env =
    match package_path_dir with
    | None -> (prepends, env)
    | Some path_dir ->
        runtime_path_prepends_prepend prepends env path_dir

  type shell_type = Bash | Zsh | Sh | Powershell | Cmd

  type windows_sandbox_selection =
    | Selection_disabled
    | Selection_restricted_token
    | Selection_elevated
    | Selection_mxc

  (* prepare_powershell_command_for_windows_sandbox_with_
     fallback: only PowerShell, only when a sandbox was
     requested, only for the elevated/Mxc backends, never
     an empty command.  A local command may be rewritten
     to the discovered fallback shell; a remote command
     keeps its remote store path and discovery never runs.
     Only the elevated backend inserts -NoProfile (it runs
     as a dedicated sandbox account while HOME/USERPROFILE
     may still point at the real user profile), and only
     when no -NoProfile is already present
     (case-insensitive). *)
  let prepare_powershell_command_for_windows_sandbox_with_fallback
      ~find_fallback command shell_type sandbox_requested
      windows_sandbox environment_is_remote =
    if
      shell_type <> Some Powershell
      || not sandbox_requested
      || not
           (windows_sandbox = Selection_elevated
           || windows_sandbox = Selection_mxc)
      || command = []
    then command
    else
      let command =
        if not environment_is_remote then
          match find_fallback (List.hd command) with
          | Some fallback_path -> fallback_path :: List.tl command
          | None -> command
        else command
      in
      if
        windows_sandbox <> Selection_elevated
        || List.exists
             (fun arg ->
               String.lowercase_ascii arg = "-noprofile")
             (List.tl command)
      then command
      else
        match command with
        | program :: rest -> program :: "-NoProfile" :: rest
        | [] -> command

  let prepare_powershell_command_for_windows_sandbox
      ~fallback_powershell_shell_for_windows_sandbox command
      shell_type sandbox_requested windows_sandbox
      environment_is_remote =
    prepare_powershell_command_for_windows_sandbox_with_fallback
      ~find_fallback:fallback_powershell_shell_for_windows_sandbox
      command shell_type sandbox_requested windows_sandbox
      environment_is_remote

  let starts_with ~prefix s =
    let plen = String.length prefix in
    String.length s >= plen && String.sub s 0 plen = prefix

  let prepare_brokered_shell_snapshot_env ~windows env
      shell_snapshot shell_type =
    if
      shell_snapshot <> None
      && env_get env credential_broker_active_env_key = Some "1"
    then begin
      let env = ref env in
      if not windows then begin
        env :=
          List.filter
            (fun (key, _) ->
              (not
                 (starts_with
                    ~prefix:snapshot_brokered_value_env_prefix
                    key))
              && not
                   (starts_with
                      ~prefix:snapshot_brokered_unset_env_prefix
                      key))
            !env;
        List.iter
          (fun key ->
            if is_valid_shell_variable_name key then
              match env_get !env key with
              | Some value ->
                  env :=
                    env_insert !env
                      (snapshot_brokered_value_env_prefix ^ key)
                      value
              | None -> ())
          (Proxy_env.brokered_credential_value_env_keys ~windows !env);
        List.iter
          (fun key ->
            if is_valid_shell_variable_name key then
              match env_get !env key with
              | Some value ->
                  if
                    not
                      (env_contains !env
                         (snapshot_brokered_value_env_prefix
                         ^ key))
                  then
                    env :=
                      env_insert !env
                        (snapshot_brokered_value_env_prefix ^ key)
                        value
              | None ->
                  env :=
                    env_insert !env
                      (snapshot_brokered_unset_env_prefix ^ key)
                      "1")
          (Proxy_env.brokered_credential_marker_env_keys ~windows !env)
      end;
      let bash_env, rest = env_remove !env "BASH_ENV" in
      env := rest;
      (match bash_env with
      | Some bash_env when (not windows) && bash_env <> "" ->
          env :=
            env_insert !env snapshot_original_bash_env_env_key
              bash_env
      | _ ->
          env :=
            List.remove_assoc snapshot_original_bash_env_env_key
              !env);
      if shell_type = Zsh then begin
        let zdotdir, rest = env_remove !env "ZDOTDIR" in
        env := rest;
        (match zdotdir with
        | Some zdotdir ->
            env :=
              env_insert !env snapshot_original_zdotdir_env_key
                zdotdir
        | None ->
            env :=
              List.remove_assoc
                snapshot_original_zdotdir_env_key !env);
        env := env_insert !env "ZDOTDIR" "/dev/null"
      end;
      !env
    end
    else env

  (* Private helpers of runtimes/mod.rs, transcribed with
     the one public entry that uses them. *)
  let join_shell_blocks blocks =
    blocks
    |> List.filter (fun block -> block <> "")
    |> String.concat "\n"

  let build_override_exports_for_keys variable_prefix keys =
    if keys = [] then ("", "")
    else
      let captures =
        keys
        |> List.mapi (fun idx key ->
               let set_var =
                 Printf.sprintf "%s_SET_%d" variable_prefix idx
               in
               let value_var =
                 Printf.sprintf "%s_%d" variable_prefix idx
               in
               Printf.sprintf "%s=\"${%s+x}\"\n%s=\"${%s-}\""
                 set_var key value_var key)
        |> String.concat "\n"
      in
      let restores =
        keys
        |> List.mapi (fun idx key ->
               let set_var =
                 Printf.sprintf "%s_SET_%d" variable_prefix idx
               in
               let value_var =
                 Printf.sprintf "%s_%d" variable_prefix idx
               in
               Printf.sprintf
                 "if [ -n \"${%s}\" ]; then\n  if [ -z \"${%s+x}\" ] || [ \"${%s-}\" != \"${%s}\" ]; then export %s=\"${%s}\"; else export %s; fi\nelse builtin unset %s 2>/dev/null || command unset %s; fi\nbuiltin unset %s %s 2>/dev/null || command unset %s %s"
                 set_var key key value_var key value_var key key
                 key set_var value_var set_var value_var)
        |> String.concat "\n"
      in
      (captures, restores)

  let sorted_dedup keys =
    let sorted = List.sort String.compare keys in
    let rec go = function
      | a :: (b :: _ as rest) when a = b -> go rest
      | a :: rest -> a :: go rest
      | [] -> []
    in
    go sorted

  let build_override_exports explicit_env_overrides
      restore_even_when_absent =
    let keys =
      (List.map fst explicit_env_overrides
      @ restore_even_when_absent)
      |> List.filter (fun key ->
             not (is_non_inheritable_env_var key))
      |> List.filter is_valid_shell_variable_name
      |> sorted_dedup
    in
    build_override_exports_for_keys "__CODEX_SNAPSHOT_OVERRIDE"
      keys

  (* build_proxy_env_exports: the proxy and custom-CA key
     lists are the real network-proxy constants; only the
     provider-registry brokered keys stay a seam.  The
     macOS GIT_SSH_COMMAND marker blocks are cfg(macos)
     upstream and are not transcribed here (registered
     platform residual, round 16). *)
  let build_proxy_env_exports ~windows
      ~brokered_credential_env_keys env =
    let keys =
      (Proxy_env.proxy_env_keys ~windows
      @ brokered_credential_env_keys env
      @ Proxy_env.custom_ca_env_keys
      @
      (match env_get env credential_broker_active_env_key with
      | Some "1" -> [ "BASH_ENV" ]
      | _ -> []))
      |> List.filter is_valid_shell_variable_name
      |> sorted_dedup
    in
    let captures, restores =
      build_override_exports_for_keys
        "__CODEX_SNAPSHOT_PROXY_OVERRIDE" keys
    in
    let key = proxy_active_env_key in
    ( Printf.sprintf "%s\n__CODEX_SNAPSHOT_PROXY_ENV_SET=\"${%s+x}\""
        captures key,
      Printf.sprintf
        "if [ -n \"$__CODEX_SNAPSHOT_PROXY_ENV_SET\" ] || [ -n \"${%s+x}\" ]; then\n%s\nfi"
        key restores )

  let codex_session_id_env_var = "CODEX_SESSION_ID"
  let codex_thread_id_env_var = "CODEX_THREAD_ID"
  let codex_tool_call_id_env_var = "CODEX_TOOL_CALL_ID"
  let codex_version_env_var = "CODEX_VERSION"
  let codex_permission_profile_env_var = "CODEX_PERMISSION_PROFILE"

  let codex_apply_patch_preserve_line_endings_env_var =
    "CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS"

  let plugin_metrics_output_env_var = "CODEX_PLUGIN_METRICS_OUTPUT"

  let maybe_wrap_shell_lc_with_snapshot ~windows
      ~snapshot_exists ~brokered_credential_env_keys command
      ~session_shell_type ~session_shell_path shell_snapshot
      ~explicit_env_overrides env runtime_path_prepends =
    if windows then command
    else
      match shell_snapshot with
      | None -> command
      | Some snapshot ->
          if not (snapshot_exists snapshot) then command
          else if List.length command < 3 then command
          else
            let brokered =
              env_get env credential_broker_active_env_key
              = Some "1"
            in
            let flag = List.nth command 1 in
            if flag <> "-lc" && not (brokered && flag = "-c")
            then command
            else
              let shell_path = session_shell_path in
              let command_uses_session_zsh =
                session_shell_type = Zsh
                && List.hd command = shell_path
              in
              let reuse_session_shell =
                brokered
                && List.hd command = shell_path
                && (session_shell_type = Bash
                   || session_shell_type = Zsh)
              in
              let original_shell_is_zsh =
                command_uses_session_zsh
                || Spawn_env.detect_shell_type ~windows:false
                     (List.hd command)
                   = Some Spawn_env.Shell_zsh
              in
              let brokered_zsh_flag =
                if flag = "-lc" then "-lfc" else "-fc"
              in
              let original_shell_flag =
                if brokered && original_shell_is_zsh then
                  brokered_zsh_flag
                else "-c"
              in
              let original_shell =
                shell_single_quote (List.hd command)
              in
              let snapshot_path = shell_single_quote snapshot in
              let trailing =
                match command with
                | _ :: _ :: _ :: rest -> rest
                | _ -> []
              in
              let trailing_args =
                trailing
                |> List.map (fun arg ->
                       Printf.sprintf " '%s'"
                         (shell_single_quote arg))
                |> String.concat ""
              in
              let override_env = ref explicit_env_overrides in
              List.iter
                (fun key ->
                  match env_get env key with
                  | Some value ->
                      override_env :=
                        env_insert !override_env key value
                  | None -> ())
                [
                  codex_session_id_env_var;
                  codex_thread_id_env_var;
                  codex_tool_call_id_env_var;
                  codex_version_env_var;
                  codex_permission_profile_env_var;
                  codex_apply_patch_preserve_line_endings_env_var;
                  plugin_metrics_output_env_var;
                ];
              (* Do not let a snapshot resurrect stale
                 runtime state when it is inactive. *)
              let override_captures, override_exports =
                build_override_exports !override_env
                  [
                    codex_permission_profile_env_var;
                    codex_apply_patch_preserve_line_endings_env_var;
                    plugin_metrics_output_env_var;
                    codex_tool_call_id_env_var;
                  ]
              in
              let proxy_captures, proxy_exports =
                build_proxy_env_exports ~windows
                  ~brokered_credential_env_keys env
              in
              let env_captures, replayed_startup_capture,
                  env_exports =
                if brokered then
                  let bash_env_key =
                    snapshot_original_bash_env_env_key
                  in
                  let posix_env_key =
                    snapshot_original_posix_env_env_key
                  in
                  let startup_env_key =
                    if
                      session_shell_type = Sh
                      && env_contains env posix_env_key
                    then posix_env_key
                    else bash_env_key
                  in
                  let alternate_startup_env_key =
                    if startup_env_key = posix_env_key then
                      bash_env_key
                    else posix_env_key
                  in
                  let zdotdir_key =
                    snapshot_original_zdotdir_env_key
                  in
                  let expand_env_function =
                    Snapshot.posix_env_path_expansion_function
                  in
                  ( Printf.sprintf
                      "__CODEX_SNAPSHOT_ORIGINAL_ENV_SET=\"${ENV+x}\"\n__CODEX_SNAPSHOT_ORIGINAL_ENV=\"${ENV-}\"\n%s\n__codex_snapshot_expand_env_with_zdotdir() (\n  if [ -n \"${%s+x}\" ]; then\n    export ZDOTDIR=\"${%s}\"\n  elif [ -n \"${ZSH_VERSION-}\" ] && [ \"${ZDOTDIR-}\" = /dev/null ]; then\n    unset ZDOTDIR\n  fi\n  __codex_snapshot_expand_env \"$1\"\n)\n__CODEX_SNAPSHOT_PROTECTED_ENV=$(\n  __codex_snapshot_expand_env_with_zdotdir \"${%s-}\"\n)\n__CODEX_SNAPSHOT_ALTERNATE_PROTECTED_ENV=$(\n  __codex_snapshot_expand_env_with_zdotdir \"${%s-}\"\n)"
                      expand_env_function zdotdir_key
                      zdotdir_key startup_env_key
                      alternate_startup_env_key,
                    "__CODEX_SNAPSHOT_REPLAYED_BASH_ENV=\"${BASH_ENV-}\"",
                    Printf.sprintf
                      "__CODEX_SNAPSHOT_CURRENT_ENV=$(\n  __codex_snapshot_expand_env_with_zdotdir \"${ENV-}\"\n)\n__CODEX_SNAPSHOT_ORIGINAL_EXPANDED_ENV=$(\n  __codex_snapshot_expand_env_with_zdotdir \"$__CODEX_SNAPSHOT_ORIGINAL_ENV\"\n)\n__CODEX_SNAPSHOT_REPLAYED_PROTECTED_ENV=$(\n  __codex_snapshot_expand_env_with_zdotdir \"$__CODEX_SNAPSHOT_REPLAYED_BASH_ENV\"\n)\nunset -f __codex_snapshot_expand_env __codex_snapshot_expand_env_with_zdotdir\n__codex_snapshot_env_is_protected() (\n  for __codex_protected_env in \\\n    \"$__CODEX_SNAPSHOT_PROTECTED_ENV\" \\\n    \"$__CODEX_SNAPSHOT_ALTERNATE_PROTECTED_ENV\" \\\n    \"$__CODEX_SNAPSHOT_REPLAYED_PROTECTED_ENV\"; do\n    if [ -n \"$__codex_protected_env\" ] &&\n      { [ \"$1\" = \"$__codex_protected_env\" ] ||\n        [ \"$1\" -ef \"$__codex_protected_env\" ] 2>/dev/null; }; then\n      return 0\n    fi\n  done\n  return 1\n)\nif __codex_snapshot_env_is_protected \"$__CODEX_SNAPSHOT_CURRENT_ENV\"; then\n  if [ -n \"$__CODEX_SNAPSHOT_ORIGINAL_ENV_SET\" ] &&\n    ! __codex_snapshot_env_is_protected \"$__CODEX_SNAPSHOT_ORIGINAL_EXPANDED_ENV\"; then\n    builtin export ENV=\"$__CODEX_SNAPSHOT_ORIGINAL_ENV\" 2>/dev/null ||\n      command export ENV=\"$__CODEX_SNAPSHOT_ORIGINAL_ENV\" || exit 1\n    [ \"${ENV-}\" = \"$__CODEX_SNAPSHOT_ORIGINAL_ENV\" ] || exit 1\n  else\n    builtin unset ENV 2>/dev/null || command unset ENV || exit 1\n    [ -z \"${ENV+x}\" ] || exit 1\n  fi\nfi\nunset -f __codex_snapshot_env_is_protected\nunset __CODEX_SNAPSHOT_ORIGINAL_ENV_SET __CODEX_SNAPSHOT_ORIGINAL_ENV \\\n  __CODEX_SNAPSHOT_PROTECTED_ENV __CODEX_SNAPSHOT_ALTERNATE_PROTECTED_ENV \\\n  __CODEX_SNAPSHOT_REPLAYED_BASH_ENV __CODEX_SNAPSHOT_REPLAYED_PROTECTED_ENV \\\n  __CODEX_SNAPSHOT_CURRENT_ENV __CODEX_SNAPSHOT_ORIGINAL_EXPANDED_ENV \\\n  %s %s"
                      bash_env_key posix_env_key )
                else ("", "", "")
              in
              let zsh_startup_exports =
                if brokered && session_shell_type = Zsh then
                  let key = snapshot_original_zdotdir_env_key in
                  Printf.sprintf
                    "if [ -n \"${%s+x}\" ]; then\n  export ZDOTDIR=\"${%s}\"\nelif [ \"${ZDOTDIR-}\" = /dev/null ]; then\n  unset ZDOTDIR\nfi\nunset %s"
                    key key key
                else ""
              in
              (* Zsh always reads the global zshenv, even
                 with `-f`. *)
              let outer_brokered_credential_exports =
                if brokered then
                  Snapshot.build_brokered_credential_exports env
                    ~remove_copies:false
                else ""
              in
              let inner_brokered_credential_exports =
                if brokered then
                  Snapshot.build_brokered_credential_exports env
                    ~remove_copies:true
                else ""
              in
              let original_script =
                if inner_brokered_credential_exports <> "" then
                  inner_brokered_credential_exports ^ "\n"
                  ^ List.nth command 2
                else List.nth command 2
              in
              let runtime_path_prepend_exports =
                runtime_path_prepends_shell_exports_after_snapshot
                  runtime_path_prepends explicit_env_overrides
              in
              let override_captures =
                join_shell_blocks
                  [
                    outer_brokered_credential_exports;
                    override_captures;
                    proxy_captures;
                    env_captures;
                  ]
              in
              let override_exports =
                join_shell_blocks
                  [
                    outer_brokered_credential_exports;
                    replayed_startup_capture;
                    override_exports;
                    proxy_exports;
                    runtime_path_prepend_exports;
                    env_exports;
                    zsh_startup_exports;
                    outer_brokered_credential_exports;
                  ]
              in
              let run_original =
                if reuse_session_shell then original_script
                else
                  Printf.sprintf "exec '%s' %s '%s'%s"
                    original_shell original_shell_flag
                    (shell_single_quote original_script)
                    trailing_args
              in
              let rewritten_script =
                if override_exports = "" then
                  Printf.sprintf
                    "if . '%s' >/dev/null 2>&1; then :; fi\n\n%s"
                    snapshot_path run_original
                else
                  Printf.sprintf
                    "%s\n\nif . '%s' >/dev/null 2>&1; then :; fi\n\n%s\n\n%s"
                    override_captures snapshot_path
                    override_exports run_original
              in
              let wrapper_flag =
                if brokered && session_shell_type = Zsh then
                  brokered_zsh_flag
                else "-c"
              in
              let rewritten =
                [ shell_path; wrapper_flag; rewritten_script ]
              in
              if reuse_session_shell then rewritten @ trailing
              else rewritten
end

(* runtimes/mod_tests.rs fixture. *)
let test_credential_broker_network_proxy
    ~test_network_proxy_with_config =
  test_network_proxy_with_config ~credential_broker_enabled:true

(* ============ runtimes/unified_exec/launch.rs ============ *)

module Launch = struct
  type launch_error =
    | Cancelled
    | Sandbox_denied of { exit_code : int }
    | Other_launch_error of string

  type launch_outcome =
    | Launched
    | Turn_aborted
    | Sandbox_denied_error of { exit_code : int }
    | Rejected of string

  (* with_launch_failure_events: only the first attempt
     can trigger a retry; a denied attempt records the
     denial item (aggregated output redacted to the fixed
     string) and returns SandboxDenied; a failed launch
     cannot replace a command that actually ran; otherwise
     begin+failure lifecycle events are published under
     the shutdown token before rejecting. *)
  let with_launch_failure_events ~launch ~has_denial
      ~check_for_early_sandbox_denial ~executor_environment_id
      ~set_executor_environment_id ~record_denial
      ~error_to_string ~plugin_attribution ~writes_closed
      ~publish_failure_events =
    let result =
      match launch () with
      | Ok process when not (has_denial ()) ->
          check_for_early_sandbox_denial process
      | result -> result
    in
    let executor_environment_id = executor_environment_id () in
    match result with
    | Ok process ->
        set_executor_environment_id process
          executor_environment_id;
        Launched
    | Error Cancelled -> Turn_aborted
    | Error (Sandbox_denied { exit_code }) ->
        record_denial ~executor_environment_id ~exit_code
          ~aggregated_output:"Command denied by sandbox";
        Sandbox_denied_error { exit_code }
    | Error (Other_launch_error _ as error) ->
        let message = error_to_string error in
        if has_denial () then Rejected message
        else
          let _plugin_attribution = plugin_attribution () in
          (* Register before checking closure so shutdown
             waits for every admitted write. *)
          if writes_closed () then Rejected message
          else begin
            publish_failure_events message;
            Rejected message
          end
end

(* ============ sandboxing.rs ============ *)

module Sandboxing = struct
  type sandbox_permissions = Runtimes.sandbox_permissions

  let ensure_executor_can_escalate_with_denied_reads ~is_remote
      ~info =
    if not is_remote then Ok ()
    else
      match info () with
      | Error err ->
          Error
            (Printf.sprintf
               "could not verify exec-server support for escalation with denied reads: %s"
               err)
      | Ok (platform_os, linux_preserves_restrictions) ->
          if
            (not
               (platform_os = Some "windows"
               || platform_os = Some "macos"))
            && not linux_preserves_restrictions
          then
            Error
              "this exec-server cannot safely escalate with denied reads; upgrade the exec-server and retry"
          else Ok ()

  let sandbox_permissions_preserving_denied_reads
      sandbox_permissions has_denied_reads =
    if
      Runtimes.requires_escalated_permissions sandbox_permissions
      && has_denied_reads
    then
      (* RequireEscalated normally bypasses the sandbox;
         with denied reads that would drop their only
         enforcement, so fall back to the default attempt. *)
      Runtimes.Use_default
    else sandbox_permissions

  let managed_network_for_sandbox_permissions network
      sandbox_permissions =
    if Runtimes.requires_escalated_permissions sandbox_permissions
    then None
    else network

  type sandbox_type =
    | Sandbox_none
    | Sandbox_macos_seatbelt
    | Sandbox_linux_seccomp
    | Sandbox_windows_restricted_token
    | Sandbox_windows_mxc

  type windows_sandbox_level =
    | Level_disabled
    | Level_restricted_token
    | Level_elevated

  type windows_sandbox_selection =
    | Selection_disabled
    | Selection_restricted_token
    | Selection_elevated
    | Selection_mxc

  let selection_of_level = function
    | Level_disabled -> Selection_disabled
    | Level_restricted_token -> Selection_restricted_token
    | Level_elevated -> Selection_elevated

  (* cwd_is_windows: infer_path_convention == Windows. *)
  let executor_windows_sandbox_level windows_sandbox_type
      windows_sandbox_level ~cwd_is_windows =
    if
      windows_sandbox_type <> Sandbox_windows_mxc
      && windows_sandbox_level = Level_disabled
      && cwd_is_windows
    then Level_restricted_token
    else windows_sandbox_level

  let configured_windows_sandbox_selection windows_sandbox_type
      windows_sandbox_level ~cwd_is_windows =
    if not cwd_is_windows then Selection_disabled
    else if windows_sandbox_type = Sandbox_windows_mxc then
      Selection_mxc
    else selection_of_level windows_sandbox_level

  let executor_windows_sandbox_selection windows_sandbox_type
      windows_sandbox_level ~cwd_is_windows =
    configured_windows_sandbox_selection windows_sandbox_type
      (executor_windows_sandbox_level windows_sandbox_type
         windows_sandbox_level ~cwd_is_windows)
      ~cwd_is_windows

  let is_escalated ~sandbox_requested ~should_sandbox_auto =
    (not sandbox_requested) && should_sandbox_auto ()

  (* SandboxAttempt::env_for_exec_server: build the
     exec-server request (SandboxType::None locally; the
     executor applies the sandbox context), attach managed
     network, drop a controller-disabled proxy launch, and
     only when sandboxing was requested attach the
     filesystem sandbox context with managed-network
     enforcement gated on the proxy not being disabled. *)
  let env_for_exec_server ~effective_permission_profile
      ~from_sandbox_exec_request ~sandbox_requested
      ~sandbox_override ~sandbox_cwd ~workspace_roots
      ~enforce_managed_network ~windows_sandbox_selection
      ~exec_server_permissions ~additional_permissions
      ~managed_network ~network_proxy_launch
      ~proxy_launch_enabled =
    let exec_server_permissions =
      effective_permission_profile exec_server_permissions
        additional_permissions
    in
    match
      from_sandbox_exec_request ~sandbox:Sandbox_none
        ~permission_profile:exec_server_permissions
    with
    | Error error -> Error error
    | Ok exec_request ->
        let proxy_disabled =
          match network_proxy_launch with
          | Some launch -> not (proxy_launch_enabled launch)
          | None -> false
        in
        (* A controller-only proxy may be disabled on the
           executor. With no launch config, a sandboxed
           attempt can still require managed networking. *)
        let exec_server_network_proxy =
          if proxy_disabled then None else network_proxy_launch
        in
        let exec_server_enforce_managed_network,
            exec_server_sandbox =
          if sandbox_requested then
            ( enforce_managed_network && not proxy_disabled,
              Some
                ( exec_server_permissions,
                  sandbox_override,
                  sandbox_cwd,
                  workspace_roots,
                  windows_sandbox_selection () ) )
          else (false, None)
        in
        Ok
          ( exec_request,
            managed_network,
            exec_server_network_proxy,
            exec_server_enforce_managed_network,
            exec_server_sandbox )
end
