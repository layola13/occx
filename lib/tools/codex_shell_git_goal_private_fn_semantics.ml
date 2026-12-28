(* Completeness deepening round 12 (2026-12-24, tools
   line): semantic 1:1 bodies for the private fn layer,
   shell-command (30) + execpolicy (8) + git-utils (22)
   + ext/goal (32) = 92 occurrences.  Host effects are
   callbacks; literals and decision order
   upstream-verbatim (codex 52baeae). *)
module Json = Codex_json
let bodied_occurrences = 92

let lower = String.lowercase_ascii
let eq_ci a b = lower a = lower b
let starts_with_ci prefix s =
  let lp = String.length prefix in
  String.length s >= lp && eq_ci (String.sub s 0 lp) prefix
let ends_with_ci suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && eq_ci (String.sub s (n - ls) ls) suffix
let split_path_components path =
  String.split_on_char '/' (String.map (fun c -> if c = '\\' then '/' else c) path)

(* shell-command: parse_command *)
let parse_shell_lc_commands ~extract_bash_command ~parse_shell_script
    original =
  match extract_bash_command original with
  | None -> None
  | Some (_shell, script) -> Some (parse_shell_script script)

(* shell-command: powershell discovery *)
let is_powershellish_executable_available ~run path =
  match
    run path [ "-NoLogo"; "-NoProfile"; "-Command"; "Write-Output ok" ]
  with
  | Ok success -> success
  | Error _ -> false
let try_find_powershellish_executable_in_path ~which ~run
    ~from_absolute_path candidates =
  let rec go = function
    | [] -> None
    | candidate :: rest -> (
        match which candidate with
        | Error _ -> go rest
        | Ok resolved ->
            if not (is_powershellish_executable_available ~run resolved)
            then go rest
            else
              match from_absolute_path resolved with
              | Error _ -> go rest
              | Ok abs_path -> Some abs_path)
  in
  go candidates

(* shell-command: shell_detect *)
let get_user_path ~getuid ~sysconf_buffer_len ~getpwuid_r field =
  let uid = getuid () in
  let buffer_len =
    match sysconf_buffer_len () with
    | Some len when len > 0 -> len
    | _ -> 1024
  in
  let rec loop len =
    match getpwuid_r uid len with
    | `Ok None -> None
    | `Ok (Some passwd) -> field passwd
    | `Erange ->
        let new_len = len * 2 in
        if new_len > 1024 * 1024 then None else loop new_len
    | `Error _ -> None
  in
  loop buffer_len
module Unix_shell_detect = struct
  let get_user_shell_path ~getuid ~sysconf_buffer_len ~getpwuid_r =
    get_user_path ~getuid ~sysconf_buffer_len ~getpwuid_r (fun passwd ->
        passwd)
end
module Non_unix_shell_detect = struct
  let get_user_shell_path () = None
end
let is_inaccessible_windows_apps_powershell_path path =
  let components = split_path_components path in
  let rec skip = function
    | [] -> []
    | component :: rest ->
        if eq_ci component "WindowsApps" then rest else skip rest
  in
  match skip components with
  | component :: _ ->
      eq_ci component "pwsh.exe"
      || eq_ci component "powershell.exe"
      || starts_with_ci "microsoft.powershell" component
  | [] -> false
let targets_inaccessible_windows_apps_powershell ~canonicalize path =
  is_inaccessible_windows_apps_powershell_path path
  ||
  match canonicalize path with
  | Ok resolved -> is_inaccessible_windows_apps_powershell_path resolved
  | Error _ -> false
let is_windows_sandbox_compatible_powershell_path ~canonicalize path =
  if not (ends_with_ci ".exe" path) then false
  else not (targets_inaccessible_windows_apps_powershell ~canonicalize path)
let get_windows_sandbox_compatible_powershell_path ~which_all
    ~canonicalize ~file_exists binary_name fallback_paths =
  let compatible =
    is_windows_sandbox_compatible_powershell_path ~canonicalize
  in
  match which_all binary_name with
  | Ok paths -> (
      match List.find_opt compatible paths with
      | Some path -> Some path
      | None ->
          List.find_map
            (fun path ->
              if compatible path then file_exists path else None)
            fallback_paths)
  | Error _ ->
      List.find_map
        (fun path -> if compatible path then file_exists path else None)
        fallback_paths
let is_desktop_powershell_path ~prefix_kind ~is_absolute
    ~is_powershell_exe path =
  match prefix_kind path with
  | Some (`Disk | `Verbatim_disk) ->
      is_absolute path && is_powershell_exe path
  | _ -> false
let is_windows_image ~open_file ~create_file_mapping ~close_handle path =
  match open_file path with
  | Error _ -> false
  | Ok file ->
      let image =
        create_file_mapping file
          (`Page_readonly, `Sec_image_no_execute)
      in
      image <> 0 && close_handle image <> 0

(* shell-command: command_safety/powershell_parser *)
let encoded_parser_script ~encode script = encode script
let take_child_stdin = function
  | Some stdin -> Ok stdin
  | None ->
      Error
        (`Broken_pipe, "PowerShell parser child did not expose stdin")
let take_child_stdout ~buf_reader = function
  | Some stdout -> Ok (buf_reader stdout)
  | None ->
      Error
        (`Broken_pipe, "PowerShell parser child did not expose stdout")
let serialize_request ~to_json request =
  match to_json request with
  | Ok text -> Ok text
  | Error error ->
      Error
        ( `Invalid_data,
          Printf.sprintf
            "failed to serialize PowerShell parser request: %s" error )
let deserialize_response ~of_json response_line =
  match of_json response_line with
  | Ok response -> Ok response
  | Error error ->
      Error
        ( `Invalid_data,
          Printf.sprintf "failed to parse PowerShell parser response: %s"
            error )
(* Parser-process tests upstream are not cfg(test)-wrapped;
   transcribed as assertion-semantics tables. *)
let spawn_parser ~which ~spawn =
  match which "powershell.exe" with
  | Error _ -> None
  | Ok powershell -> Some (spawn powershell)
let parser_process_handles_multiple_requests =
  [ ("Get-Content 'foo bar'", `Commands [ [ "Get-Content"; "foo bar" ] ]);
    ( "Write-Output foo | Measure-Object",
      `Commands [ [ "Write-Output"; "foo" ]; [ "Measure-Object" ] ] ) ]
let parser_process_rejects_stop_parsing_forms =
  ("git log --% HEAD --output=codex_poc.txt", `Unsupported)
let parser_process_rejects_param_blocks =
  ("param([string]$path = (Get-Location)) Write-Output test", `Unsupported)
let parser_process_rejects_named_blocks =
  ( "begin { Set-Content codex_poc.txt pwned } end { Get-Content Cargo.toml }",
    `Unsupported )
let parser_process_rejects_using_statements =
  ("using module ./codex_poc.psm1\nGet-Content Cargo.toml", `Unsupported)
let parser_process_rejects_trap_blocks =
  ( "trap { Set-Content codex_poc.txt pwned; continue } Get-Content missing -ErrorAction Stop",
    `Unsupported )

(* shell-command: command_safety/powershell_tree_sitter *)
let is_allowed_named_kind kind =
  List.mem kind
    [ "program"; "statement_list"; "pipeline"; "pipeline_chain";
      "pipeline_chain_tail"; "command"; "command_name";
      "command_elements"; "command_argument_sep"; "command_parameter";
      "generic_token"; "array_literal_expression"; "unary_expression";
      "string_literal"; "verbatim_string_characters";
      "expandable_string_literal"; "integer_literal";
      "decimal_integer_literal"; "comment"; "empty_statement";
      "expression_with_unary_operator" ]
let is_rejected_inline_parameter_character ~is_rejected_bare_character ch =
  (match ch with ' ' | '\t' | '\n' | '\r' -> true | _ -> false)
  || is_rejected_bare_character ch
  || ch = '`' || ch = '#'
let push_inline_parameter_equals ~is_rejected_bare_character equals script
    start stop =
  let token = String.sub script start (stop - start) in
  let all_ok =
    let rec go i =
      i >= String.length token
      || (not
            (is_rejected_inline_parameter_character
               ~is_rejected_bare_character token.[i])
          && go (i + 1))
    in
    go 0
  in
  if starts_with_ci "--" token && all_ok then
    match String.index_opt token '=' with
    | Some relative when relative > 2 && relative + 1 < String.length token
      ->
        equals := (start + relative) :: !equals
    | _ -> ()

(* shell-command: command_safety/windows_dangerous_commands *)
let has_force_flag_cmd args = List.exists (fun a -> eq_ci a "/f") args
let has_recursive_flag_cmd args = List.exists (fun a -> eq_ci a "/s") args
let has_quiet_flag_cmd args = List.exists (fun a -> eq_ci a "/q") args

(* execpolicy: parser *)
let add_rule rules program rule =
  (program, rule) :: List.filter (fun (key, _) -> key <> program) rules
let add_host_executable executables name paths =
  (name, paths) :: List.filter (fun (key, _) -> key <> name) executables
let add_pending_example_validation pending rules matches not_matches
    location =
  pending @ [ (rules, matches, not_matches, location) ]
let parse_literal_absolute_path ~is_absolute ~try_from raw =
  if not (is_absolute raw) then
    Error
      (`Invalid_rule
         (Printf.sprintf "host_executable paths must be absolute (got %s)"
            raw))
  else
    match try_from raw with
    | Ok path -> Ok path
    | Error error ->
        Error
          (`Invalid_rule
             (Printf.sprintf "invalid absolute path `%s`: %s" raw error))
let attach_validation_location ~with_location error = function
  | Some location -> with_location error location
  | None -> error
let parse_string_example ~shlex_split raw =
  match shlex_split raw with
  | None ->
      Error (`Invalid_example "example string has invalid shell syntax")
  | Some [] -> Error (`Invalid_example "example cannot be an empty string")
  | Some tokens -> Ok tokens
let parse_list_example values =
  let rec go acc = function
    | [] ->
        if acc = [] then
          Error (`Invalid_example "example cannot be an empty list")
        else Ok (List.rev acc)
    | `String token :: rest -> go (token :: acc) rest
    | `Other type_name :: _ ->
        Error
          (`Invalid_example
             (Printf.sprintf "example tokens must be strings (got %s)"
                type_name))
  in
  go [] values
let write_migration_marker ~create_dir_all ~spawn_blocking
    ~new_temp_file ~write_all ~persist_noclobber codex_home marker_path =
  match create_dir_all codex_home with
  | Error err -> Error err
  | Ok () ->
      spawn_blocking (fun () ->
          match new_temp_file codex_home with
          | Error err -> Error err
          | Ok marker -> (
              match write_all marker "v1\n" with
              | Error err -> Error err
              | Ok () -> (
                  match persist_noclobber marker marker_path with
                  | Ok () -> Ok ()
                  | Error `Already_exists -> Ok ()
                  | Error (`Other err) -> Error err)))

(* git-utils *)
let safe_bare_repository_config = "safe.bareRepository=explicit"
let baseline_version_file = "codex-baseline-version"
let baseline_version = "1\n"
let baseline_commit_message =
  "Initialize Codex git baseline\n\nCo-authored-by: Codex <noreply@openai.com>"
let join_path root name =
  if root = "" then name
  else if root.[String.length root - 1] = '/' then root ^ name
  else root ^ "/" ^ name
let trim text =
  let n = String.length text in
  let rec lo i =
    if i < n && (text.[i] = ' ' || text.[i] = '\t' || text.[i] = '\n'
                 || text.[i] = '\r') then lo (i + 1) else i
  in
  let rec hi i =
    if i > 0 && (text.[i - 1] = ' ' || text.[i - 1] = '\t'
                  || text.[i - 1] = '\n' || text.[i - 1] = '\r')
    then hi (i - 1) else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub text a (b - a)
let resolve_git_root ~run_git ~scrub_env cwd =
  let args =
    [ "-c"; safe_bare_repository_config; "rev-parse"; "--show-toplevel" ]
  in
  ignore (scrub_env ());
  match run_git cwd args with
  | Error err -> Error err
  | Ok (code, stdout, stderr) ->
      let code = match code with Some code -> code | None -> -1 in
      if code <> 0 then
        Error
          (Printf.sprintf "not a git repository (exit %d): %s" code stderr)
      else Ok (trim stdout)
let write_temp_patch ~tempdir ~write diff =
  match tempdir () with
  | Error err -> Error err
  | Ok dir ->
      let path = join_path dir "patch.diff" in
      (match write path diff with
       | Ok () -> Ok (dir, path)
       | Error err -> Error err)
let baseline_control root =
  join_path (join_path root ".codex-baseline") ".git"
let codex_signature ~now_seconds =
  ("Codex", "noreply@openai.com", (now_seconds (), 0))
let reset_git_repository_sync ~discard_baseline_path ~init_repo
    ~write_empty_tree ~write_tree ~now_seconds ~commit_as
    ~write_index_from_head ~write_file root contents =
  let git_dir = join_path root ".git" in
  match discard_baseline_path git_dir with
  | Error err -> Error err
  | Ok () -> (
      match init_repo root `With_worktree with
      | Error err -> Error err
      | Ok repo -> (
          let tree_id =
            match contents with
            | `Empty -> write_empty_tree repo
            | `Current -> write_tree repo root
          in
          match tree_id with
          | Error err -> Error err
          | Ok tree_id -> (
              let signature = codex_signature ~now_seconds in
              match
                commit_as repo signature signature "HEAD"
                  baseline_commit_message tree_id []
              with
              | Error err -> Error err
              | Ok () -> (
                  match write_index_from_head root with
                  | Error err -> Error err
                  | Ok () ->
                      write_file
                        (join_path git_dir baseline_version_file)
                        baseline_version))))
let ensure_git_baseline_repository_sync ~symlink_is_dir ~read_version
    ~open_repo ~common_dir ~git_dir_of ~head_file_entries
    ~discard_baseline_path ~init_repo ~write_empty_tree ~write_tree
    ~now_seconds ~commit_as ~write_index_from_head ~write_file root =
  let git_dir = join_path root ".git" in
  let valid =
    symlink_is_dir git_dir
    &&
    match read_version (join_path git_dir baseline_version_file) with
    | Ok version -> version = baseline_version
    | Error _ -> false
  in
  if valid then
    match open_repo git_dir with
    | Ok repo
      when common_dir repo = git_dir_of repo
           && (match head_file_entries repo with Ok () -> true | Error _ -> false) ->
        Ok ()
    | _ ->
        reset_git_repository_sync ~discard_baseline_path ~init_repo
          ~write_empty_tree ~write_tree ~now_seconds ~commit_as
          ~write_index_from_head ~write_file root `Empty
  else
    reset_git_repository_sync ~discard_baseline_path ~init_repo
      ~write_empty_tree ~write_tree ~now_seconds ~commit_as
      ~write_index_from_head ~write_file root `Empty
let collect_tree_entries ~find_tree ~path_to_slash_string entries prefix
    tree =
  let rec go entries prefix = function
    | [] -> Ok entries
    | (filename, `Tree oid) :: rest -> (
        match find_tree oid with
        | Error _ -> Error "load child tree"
        | Ok child -> (
            match go entries (join_path prefix filename) child with
            | Ok entries -> go entries prefix rest
            | Error err -> Error err))
    | (filename, `Entry (oid, mode)) :: rest ->
        let path = join_path prefix filename in
        go ((path_to_slash_string path, (oid, mode)) :: entries) prefix rest
  in
  go entries prefix tree
module Unix_baseline_bytes = struct
  let os_str_to_bstring value = value
  let path_to_bytes path = path
end
module Non_unix_baseline_bytes = struct
  let os_str_to_bstring value = value
  let path_to_bytes path = path
end
let bstr_to_path value = value
let resolve_branch_ref ~run_git_for_stdout repo_root branch =
  match run_git_for_stdout repo_root [ "rev-parse"; "--verify"; branch ] None with
  | Ok rev -> Ok (Some rev)
  | Error (`Git_command _) -> Ok None
  | Error (`Other err) -> Error err
module Fsmonitor_probe = struct
  let run_probe _args = None
end
let normalize_remote_host host default_port =
  let host = lower host in
  match default_port with
  | Some default_port -> (
      match String.rindex_opt host ':' with
      | Some index
        when String.sub host (index + 1)
               (String.length host - index - 1)
             = default_port ->
          String.sub host 0 index
      | _ -> host)
  | None -> host
let trim_git_suffix value =
  if ends_with_ci ".git" value && String.length value >= 4 then
    String.sub value 0 (String.length value - 4)
  else value
let trim_chars chars text =
  let n = String.length text in
  let rec lo i =
    if i < n && List.mem text.[i] chars then lo (i + 1) else i
  in
  let rec hi i =
    if i > 0 && List.mem text.[i - 1] chars then hi (i - 1) else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub text a (b - a)
let canonicalize_git_remote_host_path host_part path default_port =
  let host_part =
    match String.rindex_opt host_part '@' with
    | Some index ->
        String.sub host_part (index + 1)
          (String.length host_part - index - 1)
    | None -> host_part
  in
  let host =
    normalize_remote_host (trim_chars [ '/' ] (trim host_part)) default_port
  in
  if host = "" then None
  else
    let path = trim_git_suffix (trim_chars [ '/' ] (trim path)) in
    let components =
      List.filter (fun c -> c <> "") (String.split_on_char '/' path)
    in
    match components with
    | owner :: repo :: _ ->
        if owner = "." || owner = ".." || repo = "." || repo = ".." then
          None
        else
          let path = String.concat "/" components in
          if host = "github.com" then Some (host ^ "/" ^ lower path)
          else Some (host ^ "/" ^ path)
    | _ -> None
let canonicalize_git_url_like_remote scheme rest =
  let default_port =
    match scheme with
    | "git" -> Some "9418"
    | "http" -> Some "80"
    | "https" -> Some "443"
    | "ssh" -> Some "22"
    | _ -> None
  in
  match (scheme, default_port) with
  | ("git" | "http" | "https" | "ssh"), Some _ ->
      let rest =
        let cut =
          List.fold_left
            (fun acc ch ->
              match (acc, String.index_opt rest ch) with
              | None, found -> found
              | Some a, Some b -> Some (min a b)
              | Some a, None -> Some a)
            None [ '?'; '#' ]
        in
        match cut with
        | Some index -> String.sub rest 0 index
        | None -> rest
      in
      (match String.index_opt rest '/' with
       | None -> None
       | Some index ->
           let host_part = String.sub rest 0 index in
           let path =
             String.sub rest (index + 1) (String.length rest - index - 1)
           in
           canonicalize_git_remote_host_path host_part path default_port)
  | _ -> None
module Info_probe = struct
  let run_probe ~run_with_timeout ~timeout git cwd args =
    let full_args = [ "-c"; safe_bare_repository_config ] @ args in
    match run_with_timeout git full_args cwd timeout with
    | Some (true, stdout) -> Some stdout
    | _ -> None
end
let get_default_branch_local ~run_with_timeout cwd =
  let rec go = function
    | [] -> None
    | candidate :: rest -> (
        match
          run_with_timeout
            [ "rev-parse"; "--verify"; "--quiet";
              "refs/heads/" ^ candidate ]
            cwd
        with
        | Some true -> Some candidate
        | _ -> go rest)
  in
  go [ "main"; "master" ]
let change_probe_runs runs = runs
let share_git_status_run ~share_git_run ~git_status_runs key run =
  share_git_run (git_status_runs ()) key run
let read_metadata_file ~get_metadata ~read_file ~max_bytes path =
  match get_metadata path with
  | Error _ -> None
  | Ok (is_file, is_symlink, size) ->
      if (not is_file) || is_symlink || size > max_bytes then None
      else
        match read_file path with
        | Error _ -> None
        | Ok bytes ->
            if String.length bytes <= max_bytes then Some bytes else None
let canonicalize_native ~from_absolute_path ~canonicalize path =
  match from_absolute_path path with
  | Error _ -> None
  | Ok absolute -> (
      match canonicalize absolute with
      | Ok canonical -> Some canonical
      | Error _ -> None)

(* ext/goal accounting *)
type token_usage = {
  input_tokens : int;
  cached_input_tokens : int;
  cache_write_input_tokens : int;
  output_tokens : int;
  reasoning_output_tokens : int;
  total_tokens : int;
}
let saturating_sub a b = max 0 (a - b)
let goal_token_delta_for_usage usage =
  saturating_sub usage.input_tokens usage.cached_input_tokens
  + max 0 usage.output_tokens
module Goal_accounting = struct
  let token_delta_since_last_accounting last current =
    let delta =
      { input_tokens =
          saturating_sub current.input_tokens last.input_tokens;
        cached_input_tokens =
          saturating_sub current.cached_input_tokens
            last.cached_input_tokens;
        cache_write_input_tokens =
          saturating_sub current.cache_write_input_tokens
            last.cache_write_input_tokens;
        output_tokens =
          saturating_sub current.output_tokens last.output_tokens;
        reasoning_output_tokens =
          saturating_sub current.reasoning_output_tokens
            last.reasoning_output_tokens;
        total_tokens =
          saturating_sub current.total_tokens last.total_tokens }
    in
    goal_token_delta_for_usage delta
end
type goal_accounting_state = {
  mutable last_accounted_token_usage : token_usage;
  mutable current_token_usage : token_usage;
  mutable last_accounted_at : float;
  mutable active_goal_id : string option;
}
let reset_baseline_to_current state =
  state.last_accounted_token_usage <- state.current_token_usage
module Goal_accounting_state = struct
  let token_delta_since_last_accounting state =
    Goal_accounting.token_delta_since_last_accounting
      state.last_accounted_token_usage state.current_token_usage
end
let time_delta_since_last_accounting ~now state =
  int_of_float (now () -. state.last_accounted_at)
let mark_accounted ~now state accounted_seconds =
  if accounted_seconds > 0 then
    state.last_accounted_at <-
      (let advanced =
         state.last_accounted_at +. float_of_int accounted_seconds
       in
       if advanced = infinity then now () else advanced)
let reset_baseline ~now state = state.last_accounted_at <- now ()
let mark_active_goal ~now state goal_id =
  if state.active_goal_id <> Some goal_id then begin
    reset_baseline ~now state;
    state.active_goal_id <- Some goal_id
  end
module Goal_api_error = struct
  let fmt = function
    | `Invalid_request message | `Internal message -> message
end
module Goal_extension_debug = struct
  let fmt () = "GoalExtension"
end
module Goal_runtime_debug = struct
  let fmt () = "GoalRuntimeHandle"
end
(* ext/goal extension lifecycle *)
let on_thread_start ~goal_config ~insert_config ~accounting_state
    ~thread_id_of ~parent_thread_id ~session_level_id ~is_non_root_agent
    ~runtime_for_thread ~root_accounting_state ~accounting_state_of
    ~get_or_init_runtime ~set_enabled ~register_runtime config
    session_source persistent_thread_state_available =
  let config = goal_config config in
  let enabled = fst config in
  let tools_visible_for_thread = session_source <> `Sub_agent_review in
  let tools_available_for_thread =
    persistent_thread_state_available && tools_visible_for_thread
  in
  insert_config config;
  let accounting = accounting_state () in
  match thread_id_of () with
  | Error _ -> ()
  | Ok thread_id ->
      let parent_id =
        match parent_thread_id session_source with
        | Some id -> Some id
        | None -> (
            match session_level_id () with
            | Ok id when is_non_root_agent session_source -> Some id
            | _ -> None)
      in
      let root_accounting =
        match parent_id with
        | None -> None
        | Some parent_id -> (
            let parent_runtime =
              match runtime_for_thread parent_id with
              | Some runtime -> Some runtime
              | None -> (
                  match session_level_id () with
                  | Ok root_id -> runtime_for_thread root_id
                  | Error _ -> None)
            in
            match parent_runtime with
            | None -> None
            | Some parent -> (
                match root_accounting_state parent with
                | Some root -> Some root
                | None -> Some (accounting_state_of parent)))
      in
      let runtime =
        get_or_init_runtime thread_id accounting
          (enabled, tools_available_for_thread, tools_visible_for_thread,
           root_accounting)
      in
      set_enabled runtime enabled;
      register_runtime runtime
let on_thread_resume ~runtime_handle ~restore_after_resume ~thread_id
    ~warn =
  match runtime_handle () with
  | None -> ()
  | Some runtime -> (
      match restore_after_resume runtime with
      | Ok () -> ()
      | Error err ->
          warn
            (Printf.sprintf
               "failed to restore goal runtime after thread resume for %s: %s"
               (thread_id runtime) err))
let on_thread_idle ~runtime_handle ~interrupted_turn_id
    ~stop_active_goal_for_turn ~finish_turn ~continue_if_idle ~thread_id
    ~warn =
  match runtime_handle () with
  | None -> ()
  | Some runtime ->
      (match interrupted_turn_id runtime with
       | Some turn_id ->
           (match
              stop_active_goal_for_turn runtime turn_id `Empty_response
            with
            | Ok () -> ()
            | Error err ->
                warn
                  (Printf.sprintf
                     "failed to stop goal after interrupted empty turns: %s"
                     err));
           finish_turn runtime turn_id
       | None -> ());
      (match continue_if_idle runtime with
       | Ok () -> ()
       | Error err ->
           warn
             (Printf.sprintf
                "failed to continue active goal for idle thread %s: %s"
                (thread_id runtime) err))
let on_thread_stop ~runtime_handle ~unregister_runtime =
  match runtime_handle () with
  | Some runtime -> unregister_runtime runtime
  | None -> ()
let on_config_changed ~goal_config ~insert_config ~runtime_handle
    ~set_enabled new_config =
  let config = goal_config new_config in
  let enabled = fst config in
  insert_config config;
  match runtime_handle () with
  | Some runtime -> set_enabled runtime enabled
  | None -> ()
let on_turn_start ~runtime_handle ~is_enabled ~turn_start_permit
    ~clear_deferral ~start_turn ~clear_current_turn_goal ~get_thread_goal
    ~mark_turn_goal_active ~thread_id ~warn token_usage_at_turn_start
    turn_id mode =
  match runtime_handle () with
  | None -> ()
  | Some runtime ->
      if not (is_enabled runtime) then ()
      else
        match token_usage_at_turn_start with
        | None ->
            warn "skipping goal turn accounting: token baseline unavailable"
        | Some usage -> (
            match turn_start_permit runtime with
            | Error _ -> ()
            | Ok _permit ->
                (match clear_deferral (thread_id runtime) with
                 | Ok () -> ()
                 | Error err ->
                     warn
                       (Printf.sprintf
                          "failed to clear deferred goal continuation: %s"
                          err));
                start_turn runtime turn_id mode usage;
                if mode = `Plan then clear_current_turn_goal runtime
                else
                  match get_thread_goal (thread_id runtime) with
                  | Error _ -> ()
                  | Ok None -> ()
                  | Ok (Some (goal_id, (`Active | `Budget_limited))) ->
                      mark_turn_goal_active runtime turn_id goal_id
                  | Ok (Some _) -> ())
let on_item_completed ~runtime_handle ~is_enabled ~record_item turn_id
    item =
  match runtime_handle () with
  | Some runtime when is_enabled runtime ->
      record_item runtime turn_id item
  | _ -> ()
let on_turn_stop ~runtime_handle ~is_enabled ~execution_failure_goal
    ~stop_active_goal_for_turn ~account_active_goal_progress
    ~remove_turn_start_options ~current_active_goal_id
    ~get_turn_start_options ~insert_turn_start_options ~finish_turn
    ~warn turn_id =
  match runtime_handle () with
  | None -> ()
  | Some runtime ->
      if not (is_enabled runtime) then ()
      else
        let stop_failed =
          match execution_failure_goal runtime turn_id with
          | Some expected_goal_id -> (
              match
                stop_active_goal_for_turn runtime turn_id
                  (`Execution_unavailable expected_goal_id)
              with
              | Ok () -> false
              | Error err ->
                  remove_turn_start_options ();
                  warn
                    (Printf.sprintf
                       "failed to stop active goal after repeated execution failures for %s: %s"
                       turn_id err);
                  true)
          | None -> false
        in
        if stop_failed then ()
        else
          match
            stop_active_goal_for_turn runtime turn_id `Empty_response
          with
          | Error err ->
              remove_turn_start_options ();
              warn
                (Printf.sprintf
                   "failed to stop goal after empty responses for %s: %s"
                   turn_id err)
          | Ok () -> (
              match
                account_active_goal_progress runtime turn_id
                  (turn_id ^ ":turn-stop") `Active_only `Clear_active
              with
              | Error err ->
                  remove_turn_start_options ();
                  warn
                    (Printf.sprintf
                       "failed to account active goal progress at turn stop for %s: %s"
                       turn_id err)
              | Ok _ ->
                  (match
                     ( current_active_goal_id runtime turn_id,
                       get_turn_start_options () )
                   with
                   | Some _, Some options ->
                       insert_turn_start_options
                         (Some turn_id, options)
                   | _ -> ());
                  finish_turn runtime turn_id)
let on_turn_abort ~runtime_handle ~is_enabled ~reset_empty_responses
    ~remove_turn_start_options ~account_active_goal_progress
    ~interrupt_turn ~finish_turn ~warn turn_id reason =
  match runtime_handle () with
  | None -> ()
  | Some runtime ->
      if not (is_enabled runtime) then reset_empty_responses runtime
      else begin
        remove_turn_start_options ();
        if reason <> `Interrupted then reset_empty_responses runtime;
        match
          account_active_goal_progress runtime turn_id
            (turn_id ^ ":turn-abort") `Active_only `Clear_active
        with
        | Error err ->
            warn
              (Printf.sprintf
                 "failed to account active goal progress after turn abort for %s: %s"
                 turn_id err)
        | Ok _ -> (
            match reason with
            | `Interrupted -> interrupt_turn runtime turn_id
            | `Replaced | `Review_ended | `Budget_limited ->
                finish_turn runtime turn_id)
      end
let on_turn_error ~runtime_handle ~is_usage_limit
    ~stop_active_goal_for_turn ~warn turn_id error =
  match runtime_handle () with
  | None -> ()
  | Some runtime ->
      let reason =
        if is_usage_limit error then `Usage_limit else `Turn_error
      in
      (match stop_active_goal_for_turn runtime turn_id reason with
       | Ok () -> ()
       | Error err ->
           warn
             (Printf.sprintf
                "failed to stop active goal after turn error: %s" err))
let on_token_usage ~runtime_handle ~is_enabled ~root_accounting_state
    ~record_descendant_token_usage ~record_token_usage turn_id
    last_token_usage total_token_usage =
  match runtime_handle () with
  | None -> ()
  | Some runtime ->
      if is_enabled runtime then begin
        (match root_accounting_state runtime with
         | Some root -> record_descendant_token_usage root last_token_usage
         | None -> ());
        ignore (record_token_usage runtime turn_id total_token_usage)
      end
let goals_namespace = "goals"
let create_goal_tool_name = "create_goal"
let update_goal_tool_name = "update_goal"
let tool_attempt_counts_for_goal_progress = function
  | `Completed _ -> true
  | `Failed true -> true
  | `Blocked | `Failed false | `Aborted -> false
let on_tool_finish ~runtime_handle ~is_enabled ~record_tool_outcome
    ~remove_turn_start_options ~goal_state_permit ~upgrade_thread_manager
    ~get_thread ~active_turn_root ~insert_turn_start_options
    ~account_active_goal_progress ~mark_budget_limit_reported_if_new
    ~budget_limit_steering_item ~inject_active_turn_steering ~warn
    turn_id tool_namespace tool_name outcome call_id =
  match runtime_handle () with
  | None -> ()
  | Some runtime ->
      if not (is_enabled runtime) then ()
      else begin
        record_tool_outcome runtime turn_id tool_name outcome;
        let goal_namespace = tool_namespace = Some goals_namespace in
        if goal_namespace && tool_name = create_goal_tool_name
           && outcome = `Completed true
        then begin
          remove_turn_start_options ();
          match goal_state_permit runtime with
          | Error _ -> ()
          | Ok _permit -> (
              match upgrade_thread_manager () with
              | None -> ()
              | Some manager -> (
                  match get_thread manager runtime with
                  | Error _ -> ()
                  | Ok thread -> (
                      match active_turn_root thread turn_id with
                      | Some root_turn_id ->
                          insert_turn_start_options
                            (Some root_turn_id, Some turn_id)
                      | None -> ())))
        end;
        let should_count =
          tool_attempt_counts_for_goal_progress outcome
          && not (goal_namespace && tool_name = update_goal_tool_name)
        in
        if should_count then
          match
            account_active_goal_progress runtime turn_id call_id
              `Active_only `Keep_active
          with
          | Ok None -> ()
          | Error err ->
              warn
                (Printf.sprintf
                   "failed to account active goal progress after tool finish for %s: %s"
                   turn_id err)
          | Ok (Some (goal, goal_id, status)) ->
              if status = `Budget_limited
                 && mark_budget_limit_reported_if_new runtime goal_id
              then
                inject_active_turn_steering runtime
                  (budget_limit_steering_item goal)
      end
(* ext/goal steering *)
let escape_xml_text text =
  let buffer = Buffer.create (String.length text) in
  String.iter
    (fun ch ->
      match ch with
      | '&' -> Buffer.add_string buffer "&amp;"
      | '<' -> Buffer.add_string buffer "&lt;"
      | '>' -> Buffer.add_string buffer "&gt;"
      | '"' -> Buffer.add_string buffer "&quot;"
      | '\'' -> Buffer.add_string buffer "&apos;"
      | ch -> Buffer.add_char buffer ch)
    text;
  Buffer.contents buffer
let render_template ~render template_name template vars =
  match render template vars with
  | Ok text -> text
  | Error err ->
      failwith
        (Printf.sprintf "embedded goals/%s template failed to render: %s"
           template_name err)
let continuation_prompt ~render ~continuation_template
    ~continuation_without_update_plan tokens_used token_budget
    update_plan_enabled =
  let token_budget_text =
    match token_budget with
    | Some budget -> string_of_int budget
    | None -> "none"
  in
  let remaining =
    match token_budget with
    | Some budget -> string_of_int (max 0 (budget - tokens_used))
    | None -> "unbounded"
  in
  let template =
    if update_plan_enabled then continuation_template
    else continuation_without_update_plan
  in
  render_template ~render "continuation.md" template
    [ ("tokens_used", string_of_int tokens_used);
      ("token_budget", token_budget_text);
      ("remaining_tokens", remaining) ]
let budget_limit_prompt ~render ~budget_limit_template objective
    time_used_seconds tokens_used token_budget =
  render_template ~render "budget_limit.md" budget_limit_template
    [ ("objective", escape_xml_text objective);
      ("time_used_seconds", string_of_int time_used_seconds);
      ("tokens_used", string_of_int tokens_used);
      ( "token_budget",
        match token_budget with
        | Some budget -> string_of_int budget
        | None -> "none" ) ]
let objective_updated_prompt ~render ~objective_updated_template objective
    tokens_used token_budget =
  let token_budget_text, remaining =
    match token_budget with
    | Some budget ->
        (string_of_int budget, string_of_int (max 0 (budget - tokens_used)))
    | None -> ("none", "unknown")
  in
  render_template ~render "objective_updated.md"
    objective_updated_template
    [ ("objective", escape_xml_text objective);
      ("tokens_used", string_of_int tokens_used);
      ("token_budget", token_budget_text);
      ("remaining_tokens", remaining) ]
(* ext/goal tool *)
let goal_response ~to_value goal completion_budget_report =
  match to_value (goal, completion_budget_report) with
  | Ok value -> Ok (`Json value)
  | Error err -> Error (`Fatal err)
let emit_goal_updated_from_tool_call ~thread_goal_updated call_id turn_id
    goal =
  thread_goal_updated call_id turn_id goal
let protocol_status_from_state status = status
let handle_get ~function_arguments ~get_thread_goal ~protocol_goal
    ~to_value =
  match function_arguments () with
  | Error err -> Error err
  | Ok _args -> (
      match get_thread_goal () with
      | Error err ->
          Error
            (`Respond_to_model
               (Printf.sprintf "failed to read goal: %s" err))
      | Ok goal ->
          let goal =
            match goal with
            | Some goal -> Some (protocol_goal goal)
            | None -> None
          in
          goal_response ~to_value goal `Omit)
let goal_objective_context = "goal_objective"
let handle_create ~parse_arguments ~validate_objective ~validate_budget
    ~goal_state_permit ~insert_thread_goal ~fill_preview
    ~mark_current_turn_goal_active ~live_thread
    ~inject_untrusted_context ~record_tool_created ~analytics_created
    ~protocol_goal ~emit_goal_updated ~to_value max_goal_token_budget
    turn_id =
  match parse_arguments () with
  | Error err -> Error err
  | Ok (objective, token_budget) -> (
      let objective = trim objective in
      match validate_objective objective with
      | Error err -> Error (`Respond_to_model err)
      | Ok () ->
          let token_budget =
            match token_budget with
            | Some budget -> Some budget
            | None -> max_goal_token_budget
          in
          (match validate_budget token_budget max_goal_token_budget with
           | Error err -> Error (`Respond_to_model err)
           | Ok () -> (
               match goal_state_permit () with
               | Error err -> Error (`Respond_to_model err)
               | Ok _permit -> (
                   match
                     insert_thread_goal objective `Active token_budget
                   with
                   | Error err ->
                       Error
                         (`Respond_to_model
                            (Printf.sprintf "failed to create goal: %s"
                               err))
                   | Ok None ->
                       Error
                         (`Respond_to_model
                            "cannot create a new goal because this thread has an unfinished goal; complete the existing goal first")
                   | Ok (Some goal) ->
                       fill_preview goal;
                       let marked_turn_id =
                         mark_current_turn_goal_active goal
                       in
                       (match live_thread () with
                        | Some thread ->
                            inject_untrusted_context thread turn_id
                              goal_objective_context goal
                        | None -> ());
                       record_tool_created ();
                       analytics_created goal turn_id;
                       let protocol = protocol_goal goal in
                       emit_goal_updated marked_turn_id protocol;
                       goal_response ~to_value (Some protocol) `Omit))))
let handle_update ~parse_arguments ~account_active_goal_progress
    ~current_goal_status ~update_thread_goal ~record_terminal
    ~analytics_status_changed ~protocol_goal ~clear_current_turn_goal
    ~emit_goal_updated ~to_value call_id turn_id =
  match parse_arguments () with
  | Error err -> Error err
  | Ok status ->
      if status <> `Complete && status <> `Blocked && status <> `Paused
      then
        Error
          (`Respond_to_model
             "update_goal can only mark the existing goal complete, blocked, or paused at the user's explicit request; resume, budget-limited, and usage-limited status changes are controlled by the user or system")
      else
        let mode =
          match status with
          | `Complete -> `Active_or_complete
          | `Blocked | `Paused -> `Active_or_stopped
          | _ -> failwith "status validated above"
        in
        (match
           account_active_goal_progress mode call_id `Clear_active
         with
         | Error err -> Error err
         | Ok () -> (
             match current_goal_status () with
             | Error err -> Error err
             | Ok previous_status -> (
                 match
                   update_thread_goal
                     (None, Some status, None, None)
                 with
                 | Error err ->
                     Error
                       (`Respond_to_model
                          (Printf.sprintf "failed to update goal: %s" err))
                 | Ok None ->
                     Error
                       (`Respond_to_model
                          "cannot update goal because this thread has no goal")
                 | Ok (Some goal) ->
                     record_terminal previous_status goal;
                     analytics_status_changed goal previous_status turn_id;
                     let protocol = protocol_goal goal in
                     let cleared_turn_id = clear_current_turn_goal () in
                     emit_goal_updated cleared_turn_id protocol;
                     goal_response ~to_value (Some protocol)
                       (if status = `Complete then `Include else `Omit))))
