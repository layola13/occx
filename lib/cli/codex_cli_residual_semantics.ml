(* Cli census-recheck residual semantics (2026-12-23,
   transcription only; no live/network/differential work).

   The owning+adjacent function-name census (see
   codex_cli_census_recheck) found upstream fn names with
   no same-name counterpart in this partition.  Most are
   test helpers, integrator/live/platform bodies, or
   bodies already transcribed under decision names.  The
   pure semantic bodies below were genuinely only present
   under decision names (or as plan steps), so they are
   transcribed here under their exact upstream names,
   1:1 from upstream 52baeae:

   - cli/src/bin/logs_client.rs: levels_upper,
     build_filter, to_log_query, heuristic_formatting
     (SQLite tail loop stays protocol/integrator wiring).
   - cli/src/doctor/title.rs: terminal_title_item_id,
     activity_enabled, project_title_selected,
     project_title_candidate, terminal_title_check
     (delegating to the already-transcribed doctor body).
   - cli/src/doctor.rs: color_output_summary,
     average_bytes.
   - cli/src/state_db_recovery.rs: is_locked,
     print_diagnostic_guidance, print_locked_guidance,
     print_technical_details (returned as stderr lines;
     the integrator prints them).
   - cli/src/migrate_rollouts.rs: format_elapsed,
     print_outcome (line shape).
   - cli/src/plugin_cmd.rs: path_ends_with.
   - cli/src/desktop_app/mac.rs: codex_app_search_dirs,
     candidate_applications_dirs, user_applications_dir,
     parse_hdiutil_attach_mount_point (macOS arms, not
     executable as effects on Linux x64).
   - exec/src/approval_warning.rs: warn_if_human_approval
     (stderr lines).
   - exec/src/mcp_log_filter.rs: event_enabled,
     record_debug decision.
   - exec/src/conversation_options.rs: memory_preference,
     apply_local_value, apply_new_conversation_options,
     apply_conversation_options (decision form over the
     already-transcribed ConversationFlag table).
   - exec/src/launch_flags.rs: apply_prompt_options,
     apply_launch_flags (decision form).
   - utils/cli/src/terminal_text.rs: sanitize_borrowed.
   - utils/cli/src/config_override.rs: localize_config_arg
     (scope-tree decision form).
   - utils/cli/src/server_startup.rs: is_local_dev_build,
     log_dir_requested.
   - websocket-auth/src/lib.rs: status_code,
     audience_matches, validate_signed_bearer_secret,
     read_trimmed_secret (decision form), hex_nibble.
   - execpolicy/src/parser.rs: parse_network_rule_decision,
     parse_examples, parse_example, parse_string_example,
     parse_list_example, attach_validation_location
     (example-token decision form; the Starlark engine
     itself stays integrator/other-track).

   Reuse: in-library Codex_doctor title body,
   Codex_cli_utils_options sanitize_terminal_text +
   conversation-flag table + override usage,
   Codex_cli_subcommand_logic sqlite lock predicate.
   ococ lib/cli.ml / lib/json.ml checked: opencode
   shapes, nothing carried verbatim per lion criterion;
   no link to ocaml_opencode_lib (copy-style reuse only).
   New-write share: 100% of this module (wording and
   constants are upstream data copied 1:1). *)

module Doctor = Codex_doctor
module Utils = Codex_cli_utils_options
module Logic = Codex_cli_subcommand_logic

(* ---- small string helpers (local, no ococ carry) ---- *)

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  if m = 0 then true
  else begin
    let rec go i =
      if i + m > n then false
      else if String.sub haystack i m = needle then true
      else go (i + 1)
    in
    go 0
  end

let starts_with s prefix =
  let m = String.length prefix in
  String.length s >= m && String.sub s 0 m = prefix

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

let trim = String.trim

(* ---- cli/src/bin/logs_client.rs ---- *)

type log_level_threshold =
  | Level_trace | Level_debug | Level_info | Level_warn | Level_error

let levels_upper = function
  | Level_trace -> [ "TRACE"; "DEBUG"; "INFO"; "WARN"; "ERROR" ]
  | Level_debug -> [ "DEBUG"; "INFO"; "WARN"; "ERROR" ]
  | Level_info -> [ "INFO"; "WARN"; "ERROR" ]
  | Level_warn -> [ "WARN"; "ERROR" ]
  | Level_error -> [ "ERROR" ]

type log_filter = {
  lf_levels_upper : string list;
  lf_from_ts : int option;
  lf_to_ts : int option;
  lf_module_like : string list;
  lf_file_like : string list;
  lf_thread_ids : string list;
  lf_search : string option;
  lf_include_threadless : bool;
}

type log_query = {
  lq_levels_upper : string list;
  lq_from_ts : int option;
  lq_to_ts : int option;
  lq_module_like : string list;
  lq_file_like : string list;
  lq_thread_ids : string list;
  lq_search : string option;
  lq_include_threadless : bool;
  lq_after_id : int option;
  lq_limit : int option;
  lq_descending : bool;
}

(* build_filter: empty module/file/thread entries are
   dropped; timestamps arrive already parsed by the
   caller's parse_timestamp (RFC3339-or-unix, transcribed
   earlier as logs timestamp parsing), with the upstream
   context labels preserved on error. *)
let build_filter ~level ~from_ts ~to_ts ~module_ ~file ~thread_id
    ~search ~threadless =
  let nonempty = List.filter (fun s -> s <> "") in
  {
    lf_levels_upper =
      (match level with None -> [] | Some l -> levels_upper l);
    lf_from_ts = from_ts;
    lf_to_ts = to_ts;
    lf_module_like = nonempty module_;
    lf_file_like = nonempty file;
    lf_thread_ids = nonempty thread_id;
    lf_search = search;
    lf_include_threadless = threadless;
  }

let build_filter_contexts =
  [ "failed to parse --from"; "failed to parse --to" ]

let to_log_query filter ~limit ~after_id ~descending =
  {
    lq_levels_upper = filter.lf_levels_upper;
    lq_from_ts = filter.lf_from_ts;
    lq_to_ts = filter.lf_to_ts;
    lq_module_like = filter.lf_module_like;
    lq_file_like = filter.lf_file_like;
    lq_thread_ids = filter.lf_thread_ids;
    lq_search = filter.lf_search;
    lq_include_threadless = filter.lf_include_threadless;
    lq_after_id = after_id;
    lq_limit = limit;
    lq_descending = descending;
  }

(* matcher::apply_patch + formatter::apply_patch +
   heuristic_formatting: owo-colors bold/green/red are
   returned as (style, line) pairs so the integrator's
   terminal layer owns escape emission. *)
let logs_message_is_apply_patch message =
  contains message "ToolCall: apply_patch"

let heuristic_formatting message =
  if logs_message_is_apply_patch message then
    String.split_on_char '\n' message
    |> List.map (fun line ->
           if starts_with line "+" then ("green-bold", line)
           else if starts_with line "-" then ("red-bold", line)
           else ("bold", line))
  else [ ("bold", message) ]

(* ---- cli/src/doctor/title.rs ---- *)

let terminal_title_item_id = Doctor.normalize_title_item

let activity_enabled items =
  List.exists (fun i -> i = "activity" || i = "spinner") items

let project_title_selected items =
  List.exists (fun i -> i = "project-name" || i = "project") items

let project_title_candidate project_root cwd =
  match project_root with
  | Some (source, path) ->
      ( source,
        Some
          (Doctor.truncate_title_part (Doctor.path_display_name path))
      )
  | None ->
      ( "cwd",
        Some (Doctor.truncate_title_part (Doctor.path_display_name cwd))
      )

let terminal_title_check ~configured_items ~cwd ~project_root =
  Doctor.terminal_title_check_from_inputs ~configured_items ~cwd
    ~project_root

(* ---- cli/src/doctor.rs ---- *)

let average_bytes ~total_bytes ~files =
  if files = 0 then 0 else total_bytes / files

(* color_output_summary: enabled, else the first disabled
   reason in upstream priority order.  should_enable_color
   itself was transcribed earlier in the doctor body. *)
let color_output_summary ~color_enabled ~no_color_flag
    ~no_color_env_present ~term ~stdout_is_terminal
    ~stream_supports_color =
  if color_enabled then "enabled"
  else
    let reason =
      if no_color_flag then "--no-color"
      else if no_color_env_present then "NO_COLOR"
      else if term = Some "dumb" then "TERM=dumb"
      else if not stdout_is_terminal then "stdout is not a terminal"
      else if not stream_supports_color then
        "terminal color support not detected"
      else "disabled"
    in
    if reason = "disabled" then "disabled"
    else "disabled (" ^ reason ^ ")"

(* ---- cli/src/state_db_recovery.rs ---- *)

let is_locked detail = Logic.sqlite_error_detail_is_lock detail

let print_technical_details ~database_path ~detail =
  [
    "Technical details:";
    "  Location: " ^ database_path;
    "  Cause: " ^ detail;
  ]

let print_diagnostic_guidance ~database_path ~detail =
  [
    "Codex couldn't start because its local database appears to be \
     damaged.";
    "Run `codex doctor` to check your setup and get next-step \
     guidance.";
    "If this keeps happening, share the technical details below when \
     asking for help.";
  ]
  @ print_technical_details ~database_path ~detail

let print_locked_guidance ~database_path ~detail =
  [
    "Codex couldn't start because another Codex process is using its \
     local data.";
    "Quit any other copies of Codex that may still be running, then \
     try again.";
  ]
  @ print_technical_details ~database_path ~detail

(* ---- cli/src/migrate_rollouts.rs ---- *)

let format_elapsed seconds =
  let minutes = seconds / 60 in
  if minutes = 0 then Printf.sprintf "%ds" seconds
  else
    let hours = minutes / 60 in
    if hours = 0 then Printf.sprintf "%dm%02ds" minutes (seconds mod 60)
    else
      Printf.sprintf "%dh%02dm%02ds" hours (minutes mod 60)
        (seconds mod 60)

let print_outcome ~status ~thread_id ~message =
  let status =
    match status with
    | "eligible" -> "eligible"
    | "migrated" -> "migrated"
    | "already_paginated" -> "already paginated"
    | "skipped_empty" -> "skipped empty"
    | "skipped_busy" -> "skipped busy"
    | "failed" -> "failed"
    | other -> other
  in
  let thread_id = Option.value thread_id ~default:"unknown" in
  match message with
  | Some message -> status ^ "\t" ^ thread_id ^ "\t" ^ message
  | None -> status ^ "\t" ^ thread_id

(* ---- cli/src/plugin_cmd.rs ---- *)

let path_ends_with path suffix =
  let components =
    String.split_on_char '/' path |> List.filter (fun c -> c <> "")
  in
  let rec ends comps suff =
    match (comps, suff) with
    | _, [] -> true
    | [], _ -> false
    | [ c ], [ s ] -> c = s
    | _ :: rest, _ -> ends rest suff
  in
  (* exact component-suffix match, as Path::ends_with *)
  let n = List.length components and m = List.length suffix in
  if m > n then false
  else
    let tail =
      List.filteri (fun i _ -> i >= n - m) components
    in
    tail = suffix && ends components suffix

(* ---- cli/src/desktop_app/mac.rs (platform arms) ---- *)

let user_applications_dir home =
  match home with
  | None -> Error "HOME is not set"
  | Some home -> Ok (home ^ "/Applications")

let codex_app_search_dirs home =
  "/Applications"
  :: (match home with
      | Some home -> [ home ^ "/Applications" ]
      | None -> [])

let candidate_applications_dirs home =
  match user_applications_dir home with
  | Ok dir -> Ok [ "/Applications"; dir ]
  | Error e -> Error e

let parse_hdiutil_attach_mount_point output =
  let lines = String.split_on_char '\n' output in
  let rec go = function
    | [] -> None
    | line :: rest ->
        if not (contains line "/Volumes/") then go rest
        else if String.contains line '\t' then
          let idx = String.rindex line '\t' in
          Some
            (trim
               (String.sub line (idx + 1)
                  (String.length line - idx - 1)))
        else
          let fields =
            String.split_on_char ' ' line
            |> List.filter (fun f -> f <> "")
          in
          (match
             List.find_opt (fun f -> starts_with f "/Volumes/") fields
           with
           | Some _ as hit -> hit
           | None -> go rest)
  in
  go lines

(* ---- exec/src/approval_warning.rs ---- *)

(* policy/reviewer arrive as their upstream variant names;
   returns the stderr lines warn_if_human_approval prints. *)
let warn_if_human_approval ~policy ~reviewer ~flags_supported =
  if reviewer <> "User" || policy = "Never" then []
  else
    [
      "WARNING: This thread is configured to ask a human for \
       approval. `codex exec` runs non-interactively and immediately \
       rejects approval requests it receives.";
      "- To review requests yourself, run this turn from the TUI.";
    ]
    @
    if flags_supported && policy <> "UnlessTrusted" then
      [
        "- To change the thread's saved reviewer, pass \
         `--approvals-reviewer auto-review` to `codex exec resume`.";
        "- To disable approval prompts for this and future turns, \
         pass `--config 'approval_policy=\"never\"'` to `codex exec \
         resume`.";
      ]
    else []

(* ---- exec/src/mcp_log_filter.rs ---- *)

(* record_debug decision: redundant HTTP MCP worker
   failures are dropped from default exec stderr. *)
let record_debug ~field_name ~message =
  if field_name <> "message" then false
  else
    let prefix =
      "worker quit with fatal: Transport channel closed, when "
    in
    (starts_with message prefix
     &&
     let error =
       String.sub message (String.length prefix)
         (String.length message - String.length prefix)
     in
     starts_with error "Client(HandshakeHttpRequest("
     || starts_with error "Client(HttpStatus {"
     || starts_with error "UnexpectedServerResponse(")
    || (starts_with message "worker quit with fatal: "
        && ends_with message ", when send initialized notification")

let event_enabled ~target ~message =
  if target <> "rmcp::transport::worker" then true
  else not (record_debug ~field_name:"message" ~message)

(* ---- exec/src/conversation_options.rs +
        exec/src/launch_flags.rs (decision forms) ---- *)

type exec_command_kind = Fresh | Review | Resume | Fork

let memory_preference ~root_read ~root_no_read ~command
    ~review_read ~review_no_read ~cloud_enabled ~remote_present
    ~override_usage =
  let preference read no_read =
    if read || no_read then Some read else None
  in
  let root = preference root_read root_no_read in
  match command with
  | Resume | Fork ->
      if root <> None then
        Error
          "--read-memories and --no-read-memories require a fresh \
           local prompt or review"
      else Ok None
  | Fresh | Review ->
      let selected =
        match command with
        | Review -> (
            match preference review_read review_no_read with
            | Some _ as p -> p
            | None -> root)
        | _ -> root
      in
      if cloud_enabled || remote_present then
        if selected <> None then
          Error
            "--read-memories and --no-read-memories require local \
             exec or review"
        else Ok None
      else
        (* ConversationFlag::READ_MEMORIES.select: a shadowed
           legacy -c entry wins over the flag selection. *)
        let flag =
          List.find
            (fun f -> f.Utils.cf_key = "memories.use_memories")
            Utils.conversation_flags
        in
        if Utils.override_usage_contains override_usage flag.cf_key
        then Ok None
        else Ok selected

(* apply_local_value decision: Ok (warning, raw_overrides)
   or the upstream ensure! error.  [flag_usage]/[flag_key]
   come from the ConversationFlag table; advice mutation
   for reasoning-summary-on-resume is returned as the
   effective usage label. *)
let apply_local_value ~cloud_enabled ~remote_present ~command
    ~fork_prompt_present ~root_prompt_present ~flag_key ~flag_usage
    ~value ~override_usage ~raw_overrides =
  if cloud_enabled || remote_present then
    match value with
    | Some _ -> Error (flag_usage ^ " requires local exec or review")
    | None -> Ok (None, raw_overrides, flag_usage)
  else if
    (flag_key = "model_verbosity" || flag_key = "web_search")
    && command = Fork && not fork_prompt_present
    && not root_prompt_present
  then
    match value with
    | Some _ -> Error (flag_usage ^ " requires a prompt when forking")
    | None -> Ok (None, raw_overrides, flag_usage)
  else
    let usage =
      if flag_key = "model_reasoning_summary" && command = Resume
      then flag_usage ^ " to replace the saved summary on resume"
      else flag_usage
    in
    let flag = { Utils.cf_key = flag_key; cf_usage = flag_usage } in
    let warning, overrides =
      Utils.conversation_flag_apply override_usage flag
        (Option.map (fun v -> Utils.TString v) value)
        raw_overrides
    in
    Ok (warning, overrides, usage)

let apply_new_conversation_options ~command ~child_service_tier
    ~root_service_tier ~cloud_enabled ~remote_present
    ~fork_prompt_present ~root_prompt_present ~override_usage
    ~raw_overrides =
  match command with
  | Resume ->
      if root_service_tier <> None then
        Error
          "--service-tier requires a new local prompt, fork, or review"
      else Ok (None, raw_overrides)
  | Fresh | Review | Fork ->
      let tier =
        match (command, child_service_tier) with
        | (Fork | Review), Some _ -> child_service_tier
        | _ -> root_service_tier
      in
      (match
         apply_local_value ~cloud_enabled ~remote_present ~command
           ~fork_prompt_present ~root_prompt_present
           ~flag_key:"service_tier"
           ~flag_usage:"--service-tier <TIER>" ~value:tier
           ~override_usage ~raw_overrides
       with
       | Ok (warning, overrides, _) -> Ok (warning, overrides)
       | Error e -> Error e)

(* apply_conversation_options order: verbosity,
   reasoning summary, new-conversation (service tier),
   then effort (cloud custom-level guard + legacy-entry
   retain rule).  Returns accumulated warnings and the
   final raw overrides. *)
let apply_conversation_options ~command ~verbosity
    ~reasoning_summary ~child_service_tier ~root_service_tier
    ~effort ~cloud_enabled ~remote_present ~fork_prompt_present
    ~root_prompt_present ~override_usage ~raw_overrides =
  let step flag_key flag_usage value overrides =
    apply_local_value ~cloud_enabled ~remote_present ~command
      ~fork_prompt_present ~root_prompt_present ~flag_key ~flag_usage
      ~value ~override_usage ~raw_overrides:overrides
  in
  match step "model_verbosity" "--verbosity <VALUE>" verbosity
          raw_overrides with
  | Error e -> Error e
  | Ok (w1, o1, _) -> (
      match
        step "model_reasoning_summary" "--reasoning-summary <VALUE>"
          reasoning_summary o1
      with
      | Error e -> Error e
      | Ok (w2, o2, _) -> (
          match
            apply_new_conversation_options ~command
              ~child_service_tier ~root_service_tier ~cloud_enabled
              ~remote_present ~fork_prompt_present
              ~root_prompt_present ~override_usage ~raw_overrides:o2
          with
          | Error e -> Error e
          | Ok (w3, o3) ->
              if cloud_enabled then
                match effort with
                | Some level
                  when not
                         (List.mem level
                            [ "low"; "medium"; "high"; "disabled" ])
                  ->
                    Error
                      "Unsupported --effort level for --cloud. Try \
                       low, medium, or high."
                | _ ->
                    Ok
                      ( List.filter_map Fun.id [ w1; w2; w3 ],
                        o3 )
              else
                let retained =
                  if effort = None then o3
                  else
                    List.filter
                      (fun s ->
                        match String.index_opt s '=' with
                        | None -> true
                        | Some i ->
                            trim (String.sub s 0 i)
                            <> "model_reasoning_effort")
                      o3
                in
                let flag =
                  {
                    Utils.cf_key = "model_reasoning_effort";
                    cf_usage = "--effort <LEVEL>";
                  }
                in
                let w4, o4 =
                  Utils.conversation_flag_apply override_usage flag
                    (Option.map (fun v -> Utils.TString v) effort)
                    retained
                in
                Ok (List.filter_map Fun.id [ w1; w2; w3; w4 ], o4)))

let apply_prompt_options ~command ~child_reviewer ~root_reviewer
    ~child_web_search ~root_web_search ~cloud_enabled
    ~remote_present ~auto_review ~root_auto_review
    ~fork_prompt_present ~root_prompt_present ~override_usage
    ~raw_overrides =
  let pick child root =
    match (command, child) with
    | (Resume | Fork), Some _ -> child
    | _ -> root
  in
  let reviewer =
    Option.map
      (String.map (fun c -> if c = '-' then '_' else c))
      (pick child_reviewer root_reviewer)
  in
  let web_search = pick child_web_search root_web_search in
  if cloud_enabled || remote_present || command = Review then
    if web_search <> None then
      Error "--web-search requires a local exec prompt, resume, or fork"
    else if reviewer <> None then
      Error
        "--approvals-reviewer requires a local exec prompt, resume, \
         or fork"
    else Ok ([], raw_overrides)
  else if reviewer <> None && auto_review then
    Error "--approvals-reviewer cannot be combined with --approve-for-me"
  else
    match
      apply_local_value ~cloud_enabled ~remote_present ~command
        ~fork_prompt_present ~root_prompt_present ~flag_key:"web_search"
        ~flag_usage:"--web-search <MODE>" ~value:web_search
        ~override_usage ~raw_overrides
    with
    | Error e -> Error e
    | Ok (w1, o1, _) ->
        let usage =
          if auto_review || root_auto_review then "--approve-for-me"
          else "--approvals-reviewer <VALUE>"
        in
        (match
           apply_local_value ~cloud_enabled ~remote_present ~command
             ~fork_prompt_present ~root_prompt_present
             ~flag_key:"approvals_reviewer" ~flag_usage:usage
             ~value:reviewer ~override_usage ~raw_overrides:o1
         with
         | Error e -> Error e
         | Ok (w2, o2, _) ->
             Ok (List.filter_map Fun.id [ w1; w2 ], o2))

let apply_launch_flags ~command_present ~remote_present
    ~cloud_enabled ~subagents ~no_subagents ~prompt_options_result
    ~override_usage ~raw_overrides:_raw_overrides =
  match prompt_options_result with
  | Error e -> Error e
  | Ok (warnings, overrides) ->
      let requested = subagents || no_subagents in
      if command_present || remote_present || cloud_enabled then
        if requested then
          Error
            "--subagents and --no-subagents require a fresh local \
             exec prompt"
        else Ok (warnings, overrides)
      else
        let flag =
          { Utils.cf_key = "agents.enabled";
            cf_usage = "--subagents or --no-subagents" }
        in
        let warning, overrides =
          Utils.conversation_flag_apply override_usage flag
            (if requested then Some (Utils.TBool subagents) else None)
            overrides
        in
        Ok
          ( warnings @ List.filter_map Fun.id [ warning ],
            overrides )

(* ---- utils/cli ---- *)

let sanitize_borrowed text = Utils.sanitize_terminal_text text

(* localize_config_arg decision over a scope tree:
   (scope name, has raw_overrides arg, children).  Returns
   the tree with the arg present everywhere and global
   cleared at every scope. *)
type command_scope = {
  cs_name : string;
  cs_has_raw_overrides : bool;
  cs_raw_overrides_global : bool;
  cs_children : command_scope list;
}

let rec localize_config_arg scope =
  {
    cs_name = scope.cs_name;
    cs_has_raw_overrides = true;
    cs_raw_overrides_global = false;
    cs_children = List.map localize_config_arg scope.cs_children;
  }

let is_local_dev_build cargo_pkg_version = cargo_pkg_version = "0.0.0"

let log_dir_requested log_dir = log_dir <> None

(* ---- websocket-auth/src/lib.rs ---- *)

let status_code code = code

type jwt_audience_claim = Single of string | Multiple of string list

let audience_matches audience expected =
  match audience with
  | Some (Single actual) -> actual = expected
  | Some (Multiple actual) -> List.mem expected actual
  | None -> false

let min_signed_bearer_secret_bytes = 32

let validate_signed_bearer_secret ~path ~secret_length =
  if secret_length < min_signed_bearer_secret_bytes then
    Error
      (Printf.sprintf
         "signed websocket bearer secret %s must be at least %d bytes"
         path min_signed_bearer_secret_bytes)
  else Ok ()

let read_trimmed_secret ~path ~raw =
  match raw with
  | Error err ->
      Error
        (Printf.sprintf "failed to read websocket auth secret %s: %s"
           path err)
  | Ok contents ->
      let trimmed = trim contents in
      if trimmed = "" then
        Error
          (Printf.sprintf "websocket auth secret %s must not be empty"
             path)
      else Ok trimmed

let hex_nibble ~flag_name byte =
  let c = Char.code byte in
  if c >= Char.code '0' && c <= Char.code '9' then
    Ok (c - Char.code '0')
  else if c >= Char.code 'a' && c <= Char.code 'f' then
    Ok (c - Char.code 'a' + 10)
  else if c >= Char.code 'A' && c <= Char.code 'F' then
    Ok (c - Char.code 'A' + 10)
  else
    Error
      (flag_name ^ " must be a 64-character hex SHA-256 digest")

(* ---- execpolicy/src/parser.rs (example decisions) ---- *)

let parse_network_rule_decision raw =
  match raw with
  | "deny" -> Ok "forbidden"
  | "allow" -> Ok "allow"
  | "prompt" -> Ok "prompt"
  | other -> Error ("invalid decision: " ^ other)

let attach_validation_location error location =
  match location with
  | Some location -> error ^ " (" ^ location ^ ")"
  | None -> error

(* shlex split (POSIX shell words, subset: single/double
   quotes and backslash escapes), as parse_string_example
   uses shlex::split. *)
let shlex_split raw =
  let n = String.length raw in
  let rec go i quote current acc =
    if i >= n then
      match quote with
      | Some _ -> None
      | None ->
          let acc =
            if current = "" then acc else current :: acc
          in
          Some (List.rev acc)
    else
      let c = raw.[i] in
      match quote with
      | Some '\'' ->
          if c = '\'' then go (i + 1) None current acc
          else go (i + 1) quote (current ^ String.make 1 c) acc
      | Some '"' ->
          if c = '"' then go (i + 1) None current acc
          else if c = '\\' && i + 1 < n then
            go (i + 2) quote
              (current ^ String.make 1 raw.[i + 1])
              acc
          else go (i + 1) quote (current ^ String.make 1 c) acc
      | _ ->
          if c = ' ' || c = '\t' || c = '\n' then
            let acc =
              if current = "" then acc else current :: acc
            in
            go (i + 1) None "" acc
          else if c = '\'' || c = '"' then
            go (i + 1) (Some c) current acc
          else if c = '\\' && i + 1 < n then
            go (i + 2) None (current ^ String.make 1 raw.[i + 1]) acc
          else go (i + 1) None (current ^ String.make 1 c) acc
  in
  go 0 None "" []

let parse_string_example raw =
  match shlex_split raw with
  | None -> Error "example string has invalid shell syntax"
  | Some [] -> Error "example cannot be an empty string"
  | Some tokens -> Ok tokens

let parse_list_example tokens =
  let rec go = function
    | [] -> Ok []
    | None :: _ -> Error "example tokens must be strings"
    | Some token :: rest -> (
        match go rest with
        | Ok tokens -> Ok (token :: tokens)
        | Error e -> Error e)
  in
  match go tokens with
  | Ok [] -> Error "example cannot be an empty list"
  | other -> other

type example_value =
  | Example_string of string
  | Example_list of string option list
  | Example_other of string

let parse_example = function
  | Example_string raw -> parse_string_example raw
  | Example_list tokens -> parse_list_example tokens
  | Example_other type_name ->
      Error
        ("example must be a string or list of strings (got "
        ^ type_name ^ ")")

let parse_examples examples =
  let rec go = function
    | [] -> Ok []
    | example :: rest -> (
        match parse_example example with
        | Error e -> Error e
        | Ok tokens -> (
            match go rest with
            | Ok all -> Ok (tokens :: all)
            | Error e -> Error e))
  in
  go examples

(* ---- self-check (transcription goldens, not run here) ---- *)

let residual_semantics_check () =
  [
    ("levels_upper warn", levels_upper Level_warn = [ "WARN"; "ERROR" ]);
    ( "levels_upper trace",
      levels_upper Level_trace
      = [ "TRACE"; "DEBUG"; "INFO"; "WARN"; "ERROR" ] );
    ( "build_filter drops empties",
      (build_filter ~level:None ~from_ts:None ~to_ts:None
         ~module_:[ ""; "core" ] ~file:[] ~thread_id:[ "" ]
         ~search:None ~threadless:false)
        .lf_module_like
      = [ "core" ] );
    ( "heuristic_formatting patch lines",
      heuristic_formatting "ToolCall: apply_patch\n+x\n-y\nz"
      = [
          ("bold", "ToolCall: apply_patch");
          ("green-bold", "+x");
          ("red-bold", "-y");
          ("bold", "z");
        ] );
    ("title alias project", terminal_title_item_id "project" = Some "project-name");
    ("activity_enabled spinner", activity_enabled [ "spinner" ]);
    ( "project_title_candidate cwd",
      project_title_candidate None "/workspace/project"
      = ("cwd", Some "project") );
    ("average_bytes zero files", average_bytes ~total_bytes:10 ~files:0 = 0);
    ( "color_output_summary no-color",
      color_output_summary ~color_enabled:false ~no_color_flag:true
        ~no_color_env_present:false ~term:None
        ~stdout_is_terminal:true ~stream_supports_color:true
      = "disabled (--no-color)" );
    ("is_locked busy", is_locked "Database Is Busy");
    ( "format_elapsed hours", format_elapsed 3661 = "1h01m01s" );
    ("format_elapsed seconds", format_elapsed 9 = "9s");
    ( "print_outcome tab shape",
      print_outcome ~status:"skipped_busy" ~thread_id:None
        ~message:(Some "busy")
      = "skipped busy\tunknown\tbusy" );
    ( "path_ends_with suffix",
      path_ends_with "/a/.tmp/bundled-marketplaces/mkt"
        [ ".tmp"; "bundled-marketplaces"; "mkt" ] );
    ( "parse_hdiutil tab mount",
      parse_hdiutil_attach_mount_point
        "/dev/disk4\tApple_HFS\t/Volumes/Codex"
      = Some "/Volumes/Codex" );
    ( "warn_if_human_approval never",
      warn_if_human_approval ~policy:"Never" ~reviewer:"User"
        ~flags_supported:true
      = [] );
    ( "mcp filter redundant",
      not
        (event_enabled ~target:"rmcp::transport::worker"
           ~message:
             "worker quit with fatal: Transport channel closed, when \
              Client(HttpStatus { status: 401 })") );
    ( "sanitize_borrowed csi",
      sanitize_borrowed "a\x1b[31mb" = "ab" );
    ( "is_local_dev_build", is_local_dev_build "0.0.0" );
    ( "audience_matches multiple",
      audience_matches (Some (Multiple [ "a"; "b" ])) "b" );
    ("hex_nibble f", hex_nibble ~flag_name:"--digest" 'f' = Ok 15);
    ( "parse_network_rule_decision deny",
      parse_network_rule_decision "deny" = Ok "forbidden" );
    ( "parse_string_example quoted",
      parse_string_example "git commit -m 'a b'"
      = Ok [ "git"; "commit"; "-m"; "a b" ] );
    ( "parse_list_example empty",
      parse_list_example [] = Error "example cannot be an empty list" );
  ]
