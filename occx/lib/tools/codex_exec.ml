(* exec_command / write_stdin (unified exec) and
   request_permissions spec.
   Upstream: codex-rs/core/src/tools/handlers/shell_spec.rs,
   handlers/unified_exec.rs (ExecCommandArgs),
   handlers/unified_exec/{exec_command,write_stdin}.rs,
   core/src/tools/context.rs (ExecCommandToolOutput header),
   core/src/unified_exec/mod.rs (yield clamps, chunk id,
   DEFAULT_MAX_OUTPUT_TOKENS), unified_exec/errors.rs.
   ococ reuse note: tty=true reuses the ococ forkpty engine
   (lib/pty_stubs.c ocaml_pty_spawn, trimmed copy in
   codex_pty_stubs.c; lib/pty.ml's daemon/session layer is
   opencode-shaped and not reused). Pipe sessions are plain
   unix pipes, mirroring upstream utils/pty pipe.rs. *)

module Json = Codex_json
module Spec = Codex_tool_spec
module Trunc = Codex_truncation

let environment_id_description =
  "ID from <environment_context>. Required when more than one environment \
   is attached."

let legacy_environment_id_description =
  "Environment id from <environment_context>. Omit to use the primary \
   environment."

(* ---- specs (shell_spec.rs) ---- *)

type shell_tool_context = Direct | Code_mode

let max_output_tokens_schema = function
  | Direct ->
      Spec.schema_number
        (Some
           "Output token budget. Defaults to 10000 tokens; larger requests \
            may be capped by policy.")
  | Code_mode ->
      Spec.schema_number
        (Some
           "Output token budget. If omitted, return all captured output up \
            to policy limits.")

type exec_command_handler_options = {
  allow_tty : bool;
  exec_permission_approvals_enabled : bool;
  environment_id_description : string option;
  include_windows_shell_guidance : bool;
  has_powershell : bool;
  (* Upstream shell_spec.rs selects the yield_time_ms
     description by cfg!(windows), a compile-time host
     predicate; the host supplies it here (round 30
     body-level predicate-macro census found the
     Windows branch missing). *)
  cfg_windows : bool;
}

let default_exec_command_options =
  {
    allow_tty = false;
    exec_permission_approvals_enabled = false;
    environment_id_description = None;
    include_windows_shell_guidance = false;
    has_powershell = false;
    cfg_windows = false;
  }

(* shell_spec.rs create_exec_command_tool: the
   cfg!(windows) yield_time_ms description. *)
let yield_time_ms_description ~cfg_windows =
  if cfg_windows then
    "Maximum time to wait before returning a session ID for a still-running \
     command. Commands that finish sooner return immediately. For ordinary \
     commands, omit this parameter to use the 10000 ms default. Effective \
     range on Windows is 10000-30000 ms."
  else
    "Wait before yielding output. Defaults to 10000 ms; effective range is \
     250-30000 ms."

let windows_shell_guidance =
  "Windows safety rules:\n\
   - Do not compose destructive filesystem commands across shells. Do not \
   enumerate paths in PowerShell and then pass them to `cmd /c`, batch \
   builtins, or another shell for deletion or moving. Use one shell \
   end-to-end, prefer native PowerShell cmdlets such as `Remove-Item` / \
   `Move-Item` with `-LiteralPath`, and avoid string-built shell commands \
   for file operations.\n\
   - Before any recursive delete or move on Windows, verify the resolved \
   absolute target paths stay within the intended workspace or explicitly \
   named target directory. Never issue a recursive delete or move against \
   a computed path if the final target has not been checked.\n\
   - When using `Start-Process` to launch a background helper or service, \
   pass `-WindowStyle Hidden` unless the user explicitly asked for a \
   visible interactive window. Use visible windows only for interactive \
   tools the user needs to see or control."

let unified_exec_output_schema =
  Json.Object
    [
      ("type", Json.String "object");
      ( "properties",
        Json.Object
          [
            ( "chunk_id",
              Json.Object
                [
                  ("type", Json.String "string");
                  ( "description",
                    Json.String
                      "Chunk identifier included when the response reports \
                       one." );
                ] );
            ( "wall_time_seconds",
              Json.Object
                [
                  ("type", Json.String "number");
                  ( "description",
                    Json.String
                      "Elapsed wall time spent waiting for output in \
                       seconds." );
                ] );
            ( "exit_code",
              Json.Object
                [
                  ("type", Json.String "number");
                  ( "description",
                    Json.String
                      "Process exit code when the command finished during \
                       this call." );
                ] );
            ( "session_id",
              Json.Object
                [
                  ("type", Json.String "number");
                  ( "description",
                    Json.String
                      "Session identifier to pass to write_stdin when the \
                       process is still running." );
                ] );
            ( "original_token_count",
              Json.Object
                [
                  ("type", Json.String "number");
                  ( "description",
                    Json.String
                      "Approximate token count before output truncation." );
                ] );
            ( "output",
              Json.Object
                [
                  ("type", Json.String "string");
                  ( "description",
                    Json.String "Command output text, possibly truncated." );
                ] );
          ] );
      ( "required",
        Json.Array [ Json.String "wall_time_seconds"; Json.String "output" ] );
      ("additionalProperties", Json.Bool false);
    ]

let network_permissions_schema =
  Spec.with_description
    (Spec.schema_object
       [
         ( "enabled",
           Spec.schema_boolean
             (Some
                "True requests network access; false or omitted requests \
                 none.") );
       ]
       None
       (Some (Spec.Additional_bool false)))
    (Some "Network access request.")

let file_system_permissions_schema =
  Spec.with_description
    (Spec.schema_object
       [
         ( "read",
           Spec.schema_array (Spec.schema_string None)
             (Some
                "Absolute paths to grant read access; omit when none are \
                 needed.") );
         ( "write",
           Spec.schema_array (Spec.schema_string None)
             (Some
                "Absolute paths to grant write access; omit when none are \
                 needed.") );
       ]
       None
       (Some (Spec.Additional_bool false)))
    (Some "Filesystem access request.")

let permission_profile_schema =
  Spec.with_description
    (Spec.schema_object
       [
         ("network", network_permissions_schema);
         ("file_system", file_system_permissions_schema);
       ]
       None
       (Some (Spec.Additional_bool false)))
    (Some "Filesystem or network access request.")

let create_approval_parameters exec_permission_approvals_enabled =
  let sandbox_permission_values =
    [ Json.String "use_default" ]
    @ (if exec_permission_approvals_enabled then
         [ Json.String "with_additional_permissions" ]
       else [])
    @ [ Json.String "require_escalated" ]
  in
  let sandbox_permissions_description =
    if exec_permission_approvals_enabled then
      "Per-command sandbox override. Defaults to `use_default`; use \
       `with_additional_permissions` with `additional_permissions`, or \
       `require_escalated` for unsandboxed execution."
    else
      "Per-command sandbox override. Defaults to `use_default`; use \
       `require_escalated` for unsandboxed execution."
  in
  let properties =
    [
      ( "sandbox_permissions",
        Spec.schema_string_enum sandbox_permission_values
          (Some sandbox_permissions_description) );
      ( "justification",
        Spec.schema_string
          (Some
             "User-facing approval question for `require_escalated`; omit \
              otherwise.") );
      ( "prefix_rule",
        Spec.schema_array (Spec.schema_string None)
          (Some
             "Reusable approval prefix for `cmd`, only with \
              `sandbox_permissions: \"require_escalated\"`; for example \
              [\"git\", \"pull\"].") );
    ]
  in
  if exec_permission_approvals_enabled then
    properties
    @ [
        ( "additional_permissions",
          Spec.with_description permission_profile_schema
            (Some
               "Sandboxed filesystem or network access for this command; \
                only with `sandbox_permissions: \
                \"with_additional_permissions\"`.") );
      ]
  else properties

let create_exec_command_tool options context =
  let yield_time_ms_description =
    yield_time_ms_description ~cfg_windows:options.cfg_windows
  in
  let properties =
    [
      ("cmd", Spec.schema_string (Some "Shell command to execute."));
      ( "workdir",
        Spec.schema_string
          (Some "Working directory for the command. Defaults to the turn cwd.")
      );
      ( "tty",
        Spec.schema_boolean
          (Some
             "True allocates a PTY for the command; false or omitted uses \
              plain pipes.") );
      ( "yield_time_ms",
        Spec.schema_number (Some yield_time_ms_description) );
      ("max_output_tokens", max_output_tokens_schema context);
      ( "shell",
        Spec.schema_string
          (Some "Shell binary to launch. Defaults to the user's default shell.")
      );
      ( "login",
        Spec.schema_boolean
          (Some
             (if options.has_powershell then
                "Login-shell startup. In PowerShell, false skips profiles. \
                 Keep them enabled for profile-defined commands, even \
                 unattended. Omit to inherit."
              else "Request login-shell startup. Omit to inherit.")) );
    ]
  in
  let properties =
    match options.environment_id_description with
    | Some description ->
        properties
        @ [ ("environment_id", Spec.schema_string (Some description)) ]
    | None -> properties
  in
  let properties =
    properties
    @ create_approval_parameters options.exec_permission_approvals_enabled
  in
  Spec.Function
    {
      Spec.name = "exec_command";
      description =
        (if options.include_windows_shell_guidance then
           Printf.sprintf
             "Runs a command in a PTY, returning output or a session ID for \
              ongoing interaction.\n\n%s"
             windows_shell_guidance
         else
           "Runs a command in a PTY, returning output or a session ID for \
            ongoing interaction.");
      strict = false;
      defer_loading = None;
      parameters =
        Spec.schema_object properties (Some [ "cmd" ])
          (Some (Spec.Additional_bool false));
      output_schema = Some unified_exec_output_schema;
    }

let create_write_stdin_tool context =
  let properties =
    [
      ( "session_id",
        Spec.schema_number
          (Some "Identifier of the running unified exec session.") );
      ( "chars",
        Spec.schema_string
          (Some
             "Bytes to write to stdin. Defaults to empty, which polls \
              without writing.") );
      ( "yield_time_ms",
        Spec.schema_number
          (Some
             "Wait before yielding output. Non-empty writes default to 250 \
              ms and cap at 30000 ms; empty polls wait 5000-300000 ms by \
              default.") );
      ("max_output_tokens", max_output_tokens_schema context);
    ]
  in
  Spec.Function
    {
      Spec.name = "write_stdin";
      description =
        "Writes characters to an existing unified exec session and returns \
         recent output.";
      strict = false;
      defer_loading = None;
      parameters =
        Spec.schema_object properties (Some [ "session_id" ])
          (Some (Spec.Additional_bool false));
      output_schema = Some unified_exec_output_schema;
    }

let permissions_namespace = "permissions"
let request_permissions_tool_name = "request_permissions"

let create_request_permissions_tool per_environment_context =
  let targeting, id_description =
    if per_environment_context then
      ( "`environment_id` is required when more than one environment is \
         attached.",
        environment_id_description )
    else
      ( "Use environment_id to target a specific attached environment; omit \
         it to use the primary environment.",
        legacy_environment_id_description )
  in
  let properties =
    [
      ( "reason",
        Spec.schema_string
          (Some
             "Optional short explanation for why additional permissions are \
              needed.") );
      ("environment_id", Spec.schema_string (Some id_description));
      ("permissions", permission_profile_schema);
    ]
  in
  let tool : Spec.responses_api_tool =
    {
      Spec.name = request_permissions_tool_name;
      description =
        Printf.sprintf
          "Request additional filesystem or network permissions from the \
           user and wait for the client to grant a subset of the requested \
           permission profile. %s Relative filesystem paths resolve against \
           the selected environment cwd. Granted permissions apply \
           automatically to later shell-like commands in the current turn, \
           or for the rest of the session if the client approves them at \
           session scope."
          targeting;
      strict = false;
      defer_loading = None;
      parameters =
        Spec.schema_object properties (Some [ "permissions" ])
          (Some (Spec.Additional_bool false));
      output_schema = None;
    }
  in
  Spec.Namespace
    {
      Spec.name = permissions_namespace;
      description = "Request additional filesystem or network permissions.";
      tools = [ Spec.Namespace_function tool ];
    }

(* ---- argument types (unified_exec.rs) ---- *)

type sandbox_permissions =
  | Use_default
  | Require_escalated
  | With_additional_permissions

type additional_permission_profile = {
  network_enabled : bool option;
  file_system_read : string list option;
  file_system_write : string list option;
}

type exec_command_args = {
  cmd : string;
  workdir : string option;
  shell : string option;
  login : bool option;
  tty : bool;
  yield_time_ms : int;
  timeout_ms : int option;
  max_output_tokens : int option;
  sandbox_permissions : sandbox_permissions option;
  additional_permissions : additional_permission_profile option;
  justification : string option;
  prefix_rule : string list option;
  environment_id : string option;
}

let default_exec_yield_time_ms = 10_000
let default_write_stdin_yield_time_ms = 250
let default_max_output_tokens = 10_000

(* handlers/mod.rs parse_arguments *)
let parse_arguments_error err =
  Printf.sprintf "failed to parse function arguments: %s" err

let string_list_of_json = function
  | Json.Array items ->
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | Json.String s :: rest -> go (s :: acc) rest
        | _ -> None
      in
      go [] items
  | _ -> None

let parse_additional_permissions json =
  let network_enabled =
    match Json.member "network" json with
    | Some network -> (
        match Json.member "enabled" network with
        | Some v -> Json.to_bool_opt v
        | None -> None)
    | None -> None
  in
  let fs_member name =
    match Json.member "file_system" json with
    | Some fs -> (
        match Json.member name fs with
        | Some v -> string_list_of_json v
        | None -> None)
    | None -> None
  in
  {
    network_enabled;
    file_system_read = fs_member "read";
    file_system_write = fs_member "write";
  }

(* serde-typed field access: a present field of the wrong type
   is a parse error upstream, never a silent default. u64/usize
   fields reject negatives and fractions. *)
let field_error name expected =
  Error
    (parse_arguments_error
       (Printf.sprintf "invalid type for field `%s`, expected %s" name expected))

let opt_string_field json name =
  match Json.member name json with
  | None | Some Json.Null -> Ok None
  | Some (Json.String v) -> Ok (Some v)
  | Some _ -> field_error name "a string"

let opt_bool_field json name =
  match Json.member name json with
  | None | Some Json.Null -> Ok None
  | Some (Json.Bool v) -> Ok (Some v)
  | Some _ -> field_error name "a boolean"

let opt_nonneg_int_field json name =
  match Json.member name json with
  | None | Some Json.Null -> Ok None
  | Some (Json.Int v) when v >= 0 -> Ok (Some v)
  | Some _ -> field_error name "a non-negative integer"

let ( let* ) = Result.bind

let parse_exec_command_args arguments =
  match Json.of_string arguments with
  | Error err -> Error (parse_arguments_error err)
  | Ok (Json.Object _ as json) -> (
      match Json.member "cmd" json with
      | Some (Json.String cmd) ->
          let* workdir = opt_string_field json "workdir" in
          let* shell = opt_string_field json "shell" in
          let* login = opt_bool_field json "login" in
          let* tty = opt_bool_field json "tty" in
          let* yield_time_ms = opt_nonneg_int_field json "yield_time_ms" in
          let* timeout_ms = opt_nonneg_int_field json "timeout_ms" in
          let* max_output_tokens =
            opt_nonneg_int_field json "max_output_tokens"
          in
          let* sandbox_permissions =
            match Json.member "sandbox_permissions" json with
            | None | Some Json.Null -> Ok None
            | Some (Json.String "use_default") -> Ok (Some Use_default)
            | Some (Json.String "require_escalated") ->
                Ok (Some Require_escalated)
            | Some (Json.String "with_additional_permissions") ->
                Ok (Some With_additional_permissions)
            | Some (Json.String other) ->
                Error
                  (parse_arguments_error
                     (Printf.sprintf
                        "unknown variant `%s`, expected one of `use_default`, \
                         `require_escalated`, `with_additional_permissions`"
                        other))
            | Some _ -> field_error "sandbox_permissions" "a string"
          in
          let* prefix_rule =
            match Json.member "prefix_rule" json with
            | None | Some Json.Null -> Ok None
            | Some value -> (
                match string_list_of_json value with
                | Some list -> Ok (Some list)
                | None -> field_error "prefix_rule" "an array of strings")
          in
          let* justification = opt_string_field json "justification" in
          let* environment_id = opt_string_field json "environment_id" in
          Ok
            {
              cmd;
              workdir;
              shell;
              login;
              tty = (match tty with Some b -> b | None -> false);
              yield_time_ms =
                (match yield_time_ms with
                 | Some ms -> ms
                 | None -> default_exec_yield_time_ms);
              timeout_ms;
              max_output_tokens;
              sandbox_permissions;
              additional_permissions =
                (match Json.member "additional_permissions" json with
                 | Some (Json.Object _ as v) ->
                     Some (parse_additional_permissions v)
                 | _ -> None);
              justification;
              prefix_rule;
              environment_id;
            }
      | Some _ -> field_error "cmd" "a string"
      | None -> Error (parse_arguments_error "missing field `cmd`"))
  | Ok _ -> Error (parse_arguments_error "invalid type for exec_command arguments")

type write_stdin_args = {
  session_id : int;
  chars : string;
  yield_time_ms : int;
  max_output_tokens : int option;
}

(* WriteStdinArgs upstream carries chars/yield/max only;
   session_id is the terminal selector read separately by
   terminal_session_for_input (i32). Both shapes parse here. *)
let parse_write_stdin_args arguments =
  match Json.of_string arguments with
  | Error err -> Error (parse_arguments_error err)
  | Ok (Json.Object _ as json) -> (
      match Json.member "session_id" json with
      | None -> Error (parse_arguments_error "missing field `session_id`")
      | Some (Json.Int session_id) ->
          let* chars =
            match Json.member "chars" json with
            | None -> Ok ""
            | Some (Json.String s) -> Ok s
            | Some _ -> field_error "chars" "a string"
          in
          let* yield_time_ms = opt_nonneg_int_field json "yield_time_ms" in
          let* max_output_tokens =
            opt_nonneg_int_field json "max_output_tokens"
          in
          Ok
            {
              session_id;
              chars;
              yield_time_ms =
                (match yield_time_ms with
                 | Some ms -> ms
                 | None -> default_write_stdin_yield_time_ms);
              max_output_tokens;
            }
      | Some _ -> field_error "session_id" "an integer")
  | Ok _ -> Error (parse_arguments_error "invalid type for write_stdin arguments")

(* ---- yield clamps (unified_exec/mod.rs) ---- *)

let min_yield_time_ms = 250
let min_empty_yield_time_ms = 5_000
let max_yield_time_ms = 30_000
let max_write_stdin_yield_time_ms_default = 300_000

let clamp_yield_time yield_time_ms =
  max min_yield_time_ms (min max_yield_time_ms yield_time_ms)

let clamp_write_stdin_yield_time ~has_input ~max_empty yield_time_ms =
  let time_ms = max yield_time_ms min_yield_time_ms in
  if not has_input then
    max min_empty_yield_time_ms (min max_empty time_ms)
  else min time_ms max_yield_time_ms

let resolve_max_tokens = function
  | Some n -> n
  | None -> default_max_output_tokens

let generate_chunk_id () =
  (* upstream: 6 hex digits from rng *)
  let state = Random.State.make_self_init () in
  String.init 6 (fun _ ->
      "0123456789abcdef".[Random.State.int state 16])

(* ---- output rendering (tools/context.rs ExecCommandToolOutput) ---- *)

type exec_output = {
  event_call_id : string;
  hook_command : string option;
  tool_cwd : string option;
  timed_out : bool;
  chunk_id : string;
  wall_time_seconds : float;
  exit_code : int option;
  process_id : int option;
  original_token_count : int option;
  (* CapturedStream.text: retained output, with the omission
     marker inline when the collection cap dropped bytes *)
  raw_output : string;
  output_omitted_bytes : int;
  max_output_tokens : int option;
  truncation_policy : Trunc.policy;
}

(* CapturedStream::render (unified_exec/output.rs) *)
let format_output_omission_marker omitted_bytes =
  Printf.sprintf "... %d bytes omitted ..." omitted_bytes

let captured_stream_render ~text ~omitted_bytes policy original_tokens =
  match policy with
  | Some policy when omitted_bytes = 0 ->
      Trunc.formatted_truncate_text text policy
  | _ ->
      let truncated =
        match policy with
        | Some policy -> Trunc.truncate_text text policy
        | None -> text
      in
      if omitted_bytes = 0 then truncated
      else begin
        let marker = format_output_omission_marker omitted_bytes in
        let contains_marker =
          let n = String.length truncated and m = String.length marker in
          let rec go i =
            i + m <= n && (String.sub truncated i m = marker || go (i + 1))
          in
          go 0
        in
        let notice = if contains_marker then "" else marker ^ "\n" in
        match policy with
        | None -> notice ^ truncated
        | Some policy when String.length text <= Trunc.byte_budget policy ->
            notice ^ truncated
        | Some _ ->
            let tokens =
              match original_tokens with
              | Some tokens -> tokens
              | None -> Trunc.approx_token_count text
            in
            Printf.sprintf
              "Warning: truncated output (original token count: %d)\n%s\n%s"
              tokens notice truncated
      end

let response_header output =
  let sections = ref [] in
  if output.chunk_id <> "" then
    sections := Printf.sprintf "Chunk ID: %s" output.chunk_id :: !sections;
  sections :=
    Printf.sprintf "Wall time: %.4f seconds" output.wall_time_seconds
    :: !sections;
  (match output.exit_code with
   | Some exit_code ->
       sections :=
         Printf.sprintf "Process exited with code %d" exit_code :: !sections
   | None -> ());
  (match output.process_id with
   | Some process_id ->
       sections :=
         Printf.sprintf "Process running with session ID %d" process_id
         :: !sections
   | None -> ());
  (match output.original_token_count with
   | Some count ->
       sections :=
         Printf.sprintf "Original token count: %d" count :: !sections
   | None -> ());
  sections := "Output:" :: !sections;
  String.concat "\n" (List.rev !sections)

let truncated_output output max_tokens =
  captured_stream_render ~text:output.raw_output
    ~omitted_bytes:output.output_omitted_bytes
    (Some (Trunc.Tokens max_tokens)) output.original_token_count

let truncated_output_with_policy output policy =
  captured_stream_render ~text:output.raw_output
    ~omitted_bytes:output.output_omitted_bytes (Some policy)
    output.original_token_count

let log_output output =
  response_header output ^ "\n"
  ^ captured_stream_render ~text:output.raw_output
      ~omitted_bytes:output.output_omitted_bytes None
      output.original_token_count

let response_text output =
  let header = response_header output in
  let output_budget =
    Trunc.byte_budget (Trunc.with_serialization_allowance output.truncation_policy)
    - (String.length header + 1)
  in
  let requested =
    Trunc.Tokens (resolve_max_tokens output.max_output_tokens)
  in
  let policy =
    ref
      (if Trunc.byte_budget requested < Trunc.byte_budget output.truncation_policy
       then requested
       else output.truncation_policy)
  in
  let rendered = ref (truncated_output_with_policy output !policy) in
  while
    String.length !rendered > output_budget && Trunc.byte_budget !policy > 0
  do
    let excess_bytes = String.length !rendered - output_budget in
    policy :=
      (match !policy with
       | Trunc.Bytes bytes -> Trunc.Bytes (max 0 (bytes - excess_bytes))
       | Trunc.Tokens tokens ->
           Trunc.Tokens
             (max 0
                (tokens
                - Trunc.token_budget (Trunc.Bytes excess_bytes))));
    rendered := truncated_output_with_policy output !policy
  done;
  header ^ "\n" ^ !rendered

(* ---- process execution ----
   tty=true runs on a real PTY (forkpty, 80x24 default per
   utils/pty/src/process.rs TerminalSize::default); tty=false
   runs on pipes with stdin held open only for the interrupt
   byte. Output collection is capped by a 1 MiB head-tail buffer
   (utils/head-tail-buffer, unified_exec/output.rs); children run
   in their own process group (utils/pty process_group.rs).
   Sandbox/approval is the T6 line; shell-snapshot eligibility,
   stdin-approval review and async-watcher chunking are
   transcribed in codex_unified_exec_process_state.ml, wired by the
   session line. *)

external pty_spawn :
  string array -> string array -> string -> int -> int -> int * Unix.file_descr
  = "codex_pty_spawn"

external pty_resize : Unix.file_descr -> int -> int -> unit
  = "codex_pty_resize"

(* killpg(2): signal a whole process group; returns false on ESRCH *)
external kill_process_group : int -> int -> bool = "codex_killpg"

let terminal_size_default = (80, 24)

(* UNIFIED_EXEC_ENV (core/src/unified_exec/process_manager.rs),
   applied over the inherited environment for every spawn. *)
let unified_exec_env =
  [
    ("NO_COLOR", "1");
    ("TERM", "dumb");
    ("LANG", "C.UTF-8");
    ("LC_CTYPE", "C.UTF-8");
    ("LC_ALL", "C.UTF-8");
    ("COLORTERM", "");
    ("PAGER", "cat");
    ("GIT_PAGER", "cat");
    ("GH_PAGER", "cat");
    ("CODEX_CI", "1");
  ]

let apply_unified_exec_env env =
  let overrides = unified_exec_env in
  let kept =
    Array.to_list env
    |> List.filter (fun entry ->
           match String.index_opt entry '=' with
           | Some i ->
               not (List.mem_assoc (String.sub entry 0 i) overrides)
           | None -> true)
  in
  Array.of_list
    (kept @ List.map (fun (k, v) -> k ^ "=" ^ v) overrides)


(* HeadTailBuffer (utils/head-tail-buffer/src/lib.rs):
   50% head budget, 50% tail, middle omitted. *)
let unified_exec_output_max_bytes = 1024 * 1024
let unified_exec_output_max_tokens = unified_exec_output_max_bytes / 4
let max_unified_exec_processes = 64

type head_tail_buffer = {
  max_bytes : int;
  mutable head : string;
  mutable tail : string;
  mutable omitted_bytes : int;
}

let create_head_tail_buffer ?(max_bytes = unified_exec_output_max_bytes) () =
  { max_bytes; head = ""; tail = ""; omitted_bytes = 0 }

let head_tail_retained_bytes buf =
  String.length buf.head + String.length buf.tail

let head_tail_total_bytes buf =
  head_tail_retained_bytes buf + buf.omitted_bytes

let head_tail_push_chunk buf chunk =
  let head_budget = buf.max_bytes / 2 in
  let tail_budget = buf.max_bytes - head_budget in
  let remaining_head = max 0 (head_budget - String.length buf.head) in
  let take = min remaining_head (String.length chunk) in
  if take > 0 then buf.head <- buf.head ^ String.sub chunk 0 take;
  let rest =
    String.sub chunk take (String.length chunk - take)
  in
  if rest <> "" then begin
    let combined = buf.tail ^ rest in
    if String.length combined <= tail_budget then buf.tail <- combined
    else begin
      let excess = String.length combined - tail_budget in
      buf.omitted_bytes <- buf.omitted_bytes + excess;
      buf.tail <-
        String.sub combined excess (String.length combined - excess)
    end
  end

let head_tail_push_buffer buf other =
  buf.omitted_bytes <- buf.omitted_bytes + other.omitted_bytes;
  head_tail_push_chunk buf other.head;
  head_tail_push_chunk buf other.tail

let head_tail_to_bytes buf = buf.head ^ buf.tail

let head_tail_to_bytes_with_omission_marker buf =
  if buf.omitted_bytes = 0 then head_tail_to_bytes buf
  else
    buf.head ^ "\n" ^ format_output_omission_marker buf.omitted_bytes
    ^ "\n" ^ buf.tail

(* OutputDrainPolicy: local processes drain on exit; remote
   (exec-server) output must be collected to closure before
   the session finalizes. *)
type output_drain_policy = Drain_on_exit | Wait_for_output_closure

(* ProcessState (unified_exec/process_state.rs): exit, failure
   and sandbox-denial facts; transitions preserve prior facts. *)
type process_state = {
  mutable has_exited : bool;
  mutable cleanup_complete : bool;
  mutable exit_code : int option;
  mutable failure_message : string option;
  mutable sandbox_denied : bool;
}

let create_process_state () =
  {
    has_exited = false;
    cleanup_complete = false;
    exit_code = None;
    failure_message = None;
    sandbox_denied = false;
  }

let process_state_exited state exit_code =
  state.has_exited <- true;
  state.exit_code <- exit_code

let process_state_failed state message =
  state.has_exited <- true;
  state.failure_message <- Some message

type session = {
  pid : int;
  stdin_fd : Unix.file_descr;
  stdout_fd : Unix.file_descr;
  tty : bool;
  (* identity: a removed process id can be reused, so terminal
     handles carry the generation they resolved *)
  generation : int;
  call_id : string;
  hook_command : string;
  cwd : string;
  environment_id : string;
  drain_policy : output_drain_policy;
  state : process_state;
  mutable exited : int option;
  mutable last_used : float;
  mutable failure_message : string option;
  mutable timed_out : bool;
  mutable exit_reported : bool;
  mutable termination_requested : bool;
  mutable interaction_locked : bool;
  mutable initial_exec_command_active : bool;
  mutable output_closed : bool;
}

type manager = {
  sessions : (int, session) Hashtbl.t;
  (* launch_ids: ids reserved by in-flight launches; the
     reservation outlives store removal until launch finishes *)
  launch_ids : (int, unit) Hashtbl.t;
  mutable last_deterministic_id : int;
  mutable deterministic_ids : bool;
  mutable next_generation : int;
  mutable startup_publications : int;
  max_write_stdin_yield_time_ms : int;
}

let create_manager ?(max_write_stdin_yield_time_ms =
                      max_write_stdin_yield_time_ms_default) () =
  {
    sessions = Hashtbl.create 16;
    launch_ids = Hashtbl.create 16;
    last_deterministic_id = 0;
    deterministic_ids = false;
    next_generation = 1;
    startup_publications = 0;
    max_write_stdin_yield_time_ms =
      max min_empty_yield_time_ms max_write_stdin_yield_time_ms;
  }

(* set_deterministic_process_ids_for_tests *)
let set_deterministic_process_ids manager enabled =
  manager.deterministic_ids <- enabled

(* reserve_process_id: random in 1000..100000, deterministic
   ids count up from 1000; collisions with stored or launching
   ids retry. Returns the reservation id; release with
   release_process_id_reservation when launch finishes. *)
let reserve_process_id manager =
  let state = Random.State.make_self_init () in
  let rec go () =
    let id =
      if manager.deterministic_ids then begin
        manager.last_deterministic_id <-
          max manager.last_deterministic_id 999 + 1;
        manager.last_deterministic_id
      end
      else 1000 + Random.State.int state 99_000
    in
    if Hashtbl.mem manager.sessions id || Hashtbl.mem manager.launch_ids id
    then go ()
    else begin
      Hashtbl.replace manager.launch_ids id ();
      id
    end
  in
  go ()

let release_process_id_reservation manager id =
  Hashtbl.remove manager.launch_ids id

let close_session_fds session =
  (try Unix.close session.stdin_fd with _ -> ());
  if session.stdout_fd <> session.stdin_fd then
    try Unix.close session.stdout_fd with _ -> ()

(* UnifiedExecError (unified_exec/errors.rs) *)
type exec_error =
  | Cancelled
  | Unknown_process_id of int
  | Stdin_closed
  | Create_process of string
  | Process_failed of string
  | Write_to_stdin
  | Missing_command_line
  | Login_shell_disabled
  | Stdin_approval_rejected of string
  | Stdin_approval_failed of string
  | Sandbox_denied of string
  | Foreign_path of string

let exec_error_to_string = function
  | Cancelled -> "command cancelled"
  | Unknown_process_id process_id ->
      Printf.sprintf "Unknown process id %d" process_id
  | Stdin_closed ->
      "stdin is closed for this session; rerun exec_command with tty=true \
       to keep stdin open"
  | Create_process message ->
      Printf.sprintf "Failed to create unified exec process: %s" message
  | Process_failed message ->
      Printf.sprintf "Unified exec process failed: %s" message
  | Write_to_stdin -> "failed to write to stdin"
  | Missing_command_line -> "missing command line for unified exec request"
  | Login_shell_disabled ->
      "login shell is disabled by config; omit `login` or set it to false."
  | Stdin_approval_rejected reason ->
      Printf.sprintf "stdin approval failed: Rejected(%s)" reason
  | Stdin_approval_failed message ->
      Printf.sprintf "stdin approval failed: Codex(%s)" message
  | Sandbox_denied message ->
      Printf.sprintf "Command denied by sandbox: %s" message
  | Foreign_path path -> Printf.sprintf "%s is not valid on linux" path

(* Debug rendering, as exec_command's handler formats errors
   with {err:?} while write_stdin uses Display. *)
let exec_error_debug_string = function
  | Cancelled -> "Cancelled"
  | Unknown_process_id id ->
      Printf.sprintf "UnknownProcessId { process_id: %d }" id
  | Stdin_closed -> "StdinClosed"
  | Create_process message ->
      Printf.sprintf "CreateProcess { message: %S }" message
  | Process_failed message ->
      Printf.sprintf "ProcessFailed { message: %S }" message
  | Write_to_stdin -> "WriteToStdin"
  | Missing_command_line -> "MissingCommandLine"
  | Login_shell_disabled -> "LoginShellDisabled"
  | Stdin_approval_rejected reason ->
      Printf.sprintf "StdinApproval(Rejected(%S))" reason
  | Stdin_approval_failed message ->
      Printf.sprintf "StdinApproval(Codex(%S))" message
  | Sandbox_denied message ->
      Printf.sprintf "SandboxDenied { message: %S, .. }" message
  | Foreign_path path -> Printf.sprintf "ForeignPath { path: %S }" path

(* handler wording (handlers/unified_exec/{exec_command,write_stdin}.rs) *)
let exec_command_unsupported_payload_message =
  "exec_command handler received unsupported payload"

let write_stdin_unsupported_payload_message =
  "write_stdin handler received unsupported payload"

let write_stdin_requires_terminal_message =
  "write_stdin requires a terminal session"

(* write_stdin handler mapping: approval rejection/failure get
   their own prefixes, everything else is "write_stdin failed:" *)
let write_stdin_failed_message err =
  match err with
  | Stdin_approval_rejected reason ->
      Printf.sprintf "write_stdin rejected: %s" reason
  | Stdin_approval_failed message ->
      Printf.sprintf "write_stdin approval failed: %s" message
  | _ -> Printf.sprintf "write_stdin failed: %s" (exec_error_to_string err)

(* exec_command handler mapping: Debug format, truncated to
   900 bytes in the middle (EXEC_COMMAND_REJECTION_MAX_BYTES) *)
let truncate_middle_bytes text max_bytes =
  let n = String.length text in
  if n <= max_bytes then text
  else
    let keep = max_bytes - 3 in
    let head = keep / 2 in
    let tail = keep - head in
    String.sub text 0 head ^ "..." ^ String.sub text (n - tail) tail

let exec_command_failed_message err =
  truncate_middle_bytes
    (Printf.sprintf "exec_command failed: %s" (exec_error_debug_string err))
    900

let interrupt_input = "\003"

let default_shell () =
  match Sys.getenv_opt "SHELL" with
  | Some shell when shell <> "" -> shell
  | _ -> "/bin/sh"

(* OCaml Sys.sig* values are abstract (negative), not OS signal
   numbers; waitpid's WSIGNALED carries the abstract value.
   Map to the Linux signal number for 128+signal exit codes
   and killpg.  Unknown signals map to 0. *)
let os_signal_number signal =
  if signal = Sys.sighup then 1
  else if signal = Sys.sigint then 2
  else if signal = Sys.sigquit then 3
  else if signal = Sys.sigill then 4
  else if signal = Sys.sigtrap then 5
  else if signal = Sys.sigabrt then 6
  else if signal = Sys.sigbus then 7
  else if signal = Sys.sigfpe then 8
  else if signal = Sys.sigkill then 9
  else if signal = Sys.sigusr1 then 10
  else if signal = Sys.sigsegv then 11
  else if signal = Sys.sigusr2 then 12
  else if signal = Sys.sigpipe then 13
  else if signal = Sys.sigalrm then 14
  else if signal = Sys.sigterm then 15
  else if signal = Sys.sigchld then 17
  else if signal = Sys.sigcont then 18
  else if signal = Sys.sigstop then 19
  else if signal = Sys.sigtstp then 20
  else if signal = Sys.sigttin then 21
  else if signal = Sys.sigttou then 22
  else if signal = Sys.sigurg then 23
  else if signal = Sys.sigxcpu then 24
  else if signal = Sys.sigxfsz then 25
  else if signal = Sys.sigvtalrm then 26
  else if signal = Sys.sigprof then 27
  else if signal = Sys.sigpoll then 29
  else if signal = Sys.sigsys then 31
  else 0

(* exit_code_from_status (utils/pty/src/process.rs): exited
   code, or 128+signal, or -1 when neither is available.
   Syncs ProcessState. *)
let check_exited session =
  match session.exited with
  | Some _ as e -> e
  | None -> (
      match Unix.waitpid [ Unix.WNOHANG ] session.pid with
      | 0, _ -> None
      | _, Unix.WEXITED code ->
          session.exited <- Some code;
          process_state_exited session.state (Some code);
          Some code
      | _, Unix.WSIGNALED signal ->
          let os_signal = os_signal_number signal in
          let code = if os_signal = 0 then -1 else 128 + os_signal in
          session.exited <- Some code;
          process_state_exited session.state (Some code);
          Some code
      | _, Unix.WSTOPPED _ -> None
      | exception Unix.Unix_error (Unix.ECHILD, _, _) -> session.exited)

let has_exited session =
  session.state.has_exited || check_exited session <> None

let mark_timed_out session = session.timed_out <- true

let fail_session session message =
  session.failure_message <- Some message;
  process_state_failed session.state message

(* collect_output_until_deadline: drain until deadline, output
   closure, or exit + post-exit close wait cap (50ms). Output
   already buffered at the deadline is drained, not dropped. *)
let post_exit_close_wait_cap_ms = 50

let collect_until session deadline =
  let collected = create_head_tail_buffer () in
  let chunk = Bytes.create 65536 in
  let eof = ref false in
  let post_exit_deadline = ref None in
  let drain_available () =
    let rec go () =
      match Unix.read session.stdout_fd chunk 0 (Bytes.length chunk) with
      | 0 ->
          eof := true;
          session.output_closed <- true
      | n ->
          head_tail_push_chunk collected (Bytes.sub_string chunk 0 n);
          go ()
      | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> ()
      | exception Unix.Unix_error (Unix.EINTR, _, _) -> go ()
      | exception Unix.Unix_error (Unix.EIO, _, _) ->
          eof := true;
          session.output_closed <- true
    in
    go ()
  in
  let rec loop () =
    if !eof then ()
    else begin
      let now = Unix.gettimeofday () in
      let remaining = deadline -. now in
      if remaining <= 0. then drain_available ()
      else begin
        (* exit signalled but output still open: bound the wait *)
        if has_exited session && !post_exit_deadline = None then
          post_exit_deadline :=
            Some
              (now
              +. min remaining
                   (float_of_int post_exit_close_wait_cap_ms /. 1000.));
        let wait =
          match !post_exit_deadline with
          | Some cap -> min remaining (max 0. (cap -. now))
          | None -> remaining
        in
        if wait <= 0. then drain_available ()
        else
          match
            (try Unix.select [ session.stdout_fd ] [] [] wait
             with Unix.Unix_error (Unix.EINTR, _, _) -> ([], [], []))
          with
          | [ _ ], _, _ ->
              drain_available ();
              if Unix.gettimeofday () < deadline then loop ()
          | _ ->
              if has_exited session && !post_exit_deadline = None then loop ()
              else if
                match !post_exit_deadline with
                | Some cap -> Unix.gettimeofday () < cap
                | None -> false
              then loop ()
      end
    end
  in
  loop ();
  (collected, !eof)

let collect session yield_time_ms =
  collect_until session
    (Unix.gettimeofday () +. (float_of_int yield_time_ms /. 1000.))

let make_output ~event_call_id ~hook_command ~tool_cwd ~timed_out
    ~wall_time_seconds ~exit_code ~process_id ~collected
    ~max_output_tokens =
  {
    event_call_id;
    hook_command;
    tool_cwd;
    timed_out;
    chunk_id = generate_chunk_id ();
    wall_time_seconds;
    exit_code;
    process_id;
    original_token_count =
      Some
        (Trunc.approx_tokens_from_byte_count (head_tail_total_bytes collected));
    raw_output = head_tail_to_bytes_with_omission_marker collected;
    output_omitted_bytes = collected.omitted_bytes;
    max_output_tokens;
    truncation_policy = Trunc.Tokens (resolve_max_tokens max_output_tokens);
  }

(* Process-group termination (utils/pty process_group.rs):
   SIGTERM to the group, grace, then SIGKILL. Children are
   session/group leaders (forkpty, or setsid for pipes). *)
let signal_session_group session signal =
  kill_process_group session.pid (os_signal_number signal)
  || (try
        Unix.kill session.pid signal;
        true
      with _ -> false)

let terminate_session ?(grace_ms = 1000) session =
  session.termination_requested <- true;
  if not (has_exited session) then begin
    ignore (signal_session_group session Sys.sigterm);
    let deadline =
      Unix.gettimeofday () +. (float_of_int grace_ms /. 1000.)
    in
    while (not (has_exited session)) && Unix.gettimeofday () < deadline do
      Unix.sleepf 0.01
    done;
    if not (has_exited session) then begin
      ignore (signal_session_group session Sys.sigkill);
      (try ignore (Unix.waitpid [] session.pid) with _ -> ());
      if session.exited = None then begin
        session.exited <- Some (128 + 9);
        process_state_exited session.state (Some (128 + 9))
      end
    end
  end;
  session.state.cleanup_complete <- true;
  close_session_fds session

let interrupt_session session =
  ignore (signal_session_group session Sys.sigint)

(* process_id_to_prune_from_meta: protect the 8 most recent,
   exited LRU first, then live LRU *)
let process_id_to_prune_from_meta meta =
  if meta = [] then None
  else begin
    let by_recency = List.sort (fun (_, a, _) (_, b, _) -> compare b a) meta in
    let protected =
      List.filteri (fun i _ -> i < 8) by_recency |> List.map (fun (id, _, _) -> id)
    in
    let lru = List.sort (fun (_, a, _) (_, b, _) -> compare a b) meta in
    match
      List.find_opt
        (fun (id, _, exited) -> exited && not (List.mem id protected))
        lru
    with
    | Some (id, _, _) -> Some id
    | None -> (
        match
          List.find_opt (fun (id, _, _) -> not (List.mem id protected)) lru
        with
        | Some (id, _, _) -> Some id
        | None -> None)
  end

(* prune_processes_if_needed: soft cap 64 at insert time.
   Interaction-locked processes are never pruned; if an exited
   process is locked, the store may exceed the cap rather than
   evict a live one. Returns the pruned entry to terminate
   after the new entry is stored. *)
let prune_processes_if_needed manager =
  if Hashtbl.length manager.sessions < max_unified_exec_processes then None
  else begin
    let meta =
      Hashtbl.fold
        (fun id session acc -> (id, session.last_used, has_exited session) :: acc)
        manager.sessions []
    in
    let rec go meta found_locked_exited =
      match process_id_to_prune_from_meta meta with
      | None -> None
      | Some process_id -> (
          match Hashtbl.find_opt manager.sessions process_id with
          | None -> go (List.filter (fun (id, _, _) -> id <> process_id) meta) found_locked_exited
          | Some session ->
              if found_locked_exited && not (has_exited session) then None
              else if not session.interaction_locked then begin
                Hashtbl.remove manager.sessions process_id;
                Some session
              end
              else
                go
                  (List.filter (fun (id, _, _) -> id <> process_id) meta)
                  (found_locked_exited || has_exited session))
    in
    go meta false
  end

(* release_process: remove only if the stored entry is still
   the expected generation *)
let release_process manager process_id generation =
  match Hashtbl.find_opt manager.sessions process_id with
  | Some session when session.generation = generation ->
      Hashtbl.remove manager.sessions process_id
  | _ -> ()

(* terminate_process: already-exited entries still get their
   output producer stopped; a process whose initial
   exec_command is still active stays stored. *)
let terminate_process manager process_id =
  match Hashtbl.find_opt manager.sessions process_id with
  | None -> false
  | Some session ->
      let already_exited = has_exited session in
      terminate_session session;
      (match Hashtbl.find_opt manager.sessions process_id with
       | None -> true
       | Some current when current.generation <> session.generation -> true
       | Some current ->
           if current.initial_exec_command_active && not already_exited then
             true
           else begin
             Hashtbl.remove manager.sessions process_id;
             true
           end)

let terminate_all_processes manager =
  let sessions =
    Hashtbl.fold (fun _ session acc -> session :: acc) manager.sessions []
  in
  Hashtbl.clear manager.sessions;
  manager.last_deterministic_id <- 0;
  List.iter terminate_session sessions

(* has_processes: stored processes or in-flight startup
   publications *)
let has_processes manager =
  Hashtbl.length manager.sessions > 0 || manager.startup_publications > 0

(* TerminalSession handle: process + identity at lookup time *)
type terminal_session = {
  process_id : int;
  generation : int;
  call_id : string;
  environment_id : string;
}

let resolve_terminal manager process_id =
  match Hashtbl.find_opt manager.sessions process_id with
  | None -> Error (Unknown_process_id process_id)
  | Some session ->
      Ok
        {
          process_id;
          generation = session.generation;
          call_id = session.call_id;
          environment_id = session.environment_id;
        }

type background_terminal_info = {
  item_id : string;
  process_id : string;
  command : string;
  cwd : string;
}

(* list_processes: live only, sorted by process id *)
let list_processes manager =
  Hashtbl.fold
    (fun id session acc ->
      if has_exited session then acc
      else
        {
          item_id = session.call_id;
          process_id = string_of_int id;
          command = session.hook_command;
          cwd = session.cwd;
        }
        :: acc)
    manager.sessions []
  |> List.sort (fun a b ->
         compare (int_of_string a.process_id) (int_of_string b.process_id))

(* Pipe spawn in its own session/process group (set_process_group
   pre_exec upstream), stdin/stdout/stderr wired to the pipes. *)
let spawn_pipe_process prog argv env workdir stdin_read stdout_write =
  (* Error pipe (CLOEXEC write end): a chdir/exec failure in the
     child is reported synchronously as CreateProcess, matching
     Rust Command::spawn, instead of a silent exit 127 with no
     output.  Successful exec closes the write end. *)
  let error_read, error_write = Unix.pipe () in
  Unix.set_close_on_exec error_write;
  Unix.set_close_on_exec error_read;
  match Unix.fork () with
  | 0 ->
      (try
         Unix.close error_read;
         ignore (Unix.setsid ());
         Unix.chdir workdir;
         Unix.dup2 stdin_read Unix.stdin;
         Unix.dup2 stdout_write Unix.stdout;
         Unix.dup2 stdout_write Unix.stderr;
         Unix.close stdin_read;
         Unix.close stdout_write;
         (* Rust Command::new searches PATH for a program with
            no path separator; execve does not. *)
         if String.contains prog '/' then Unix.execve prog argv env
         else begin
           let path_var =
             Array.fold_left
               (fun acc entry ->
                 match acc with
                 | Some _ -> acc
                 | None ->
                     if
                       String.length entry > 5
                       && String.sub entry 0 5 = "PATH="
                     then
                       Some
                         (String.sub entry 5 (String.length entry - 5))
                     else None)
               None env
           in
           let dirs =
             match path_var with
             | Some path -> String.split_on_char ':' path
             | None -> [ "/bin"; "/usr/bin" ]
           in
           let last_error = ref None in
           List.iter
             (fun dir ->
               let candidate =
                 Filename.concat (if dir = "" then "." else dir) prog
               in
               try Unix.execve candidate argv env
               with Unix.Unix_error (Unix.EACCES, _, _) as e ->
                 last_error := Some e
               | Unix.Unix_error _ -> ())
             dirs;
           match !last_error with
           | Some e -> raise e
           | None ->
               raise (Unix.Unix_error (Unix.ENOENT, "execve", prog))
         end
       with e ->
         let message = Codex_apply_patch.io_error_string e in
         (try
            ignore
              (Unix.write error_write (Bytes.of_string message) 0
                 (String.length message))
          with _ -> ()));
      exit 127
  | pid ->
      Unix.close error_write;
      let buf = Buffer.create 128 in
      let chunk = Bytes.create 256 in
      let rec read_error () =
        match Unix.read error_read chunk 0 (Bytes.length chunk) with
        | 0 -> ()
        | n ->
            Buffer.add_subbytes buf chunk 0 n;
            read_error ()
        | exception Unix.Unix_error (Unix.EINTR, _, _) -> read_error ()
      in
      read_error ();
      Unix.close error_read;
      if Buffer.length buf = 0 then pid
      else begin
        (try ignore (Unix.waitpid [] pid) with _ -> ());
        raise (Sys_error (Buffer.contents buf))
      end

(* get_command (handlers/unified_exec.rs): login resolution;
   a requested shell of a different type replaces the session
   shell (type detection is the shell line's, path is used
   as-is here). *)
let resolve_login_shell ~allow_login_shell args =
  match args.login with
  | Some true when not allow_login_shell -> Error Login_shell_disabled
  | Some b -> Ok b
  | None -> Ok allow_login_shell


module Spawn_env = Codex_shell_spawn_environment
module Shell_effect = Codex_shell_snapshot_effect
module Snapshot_body = Codex_shell_snapshot_body

(* ShellInvocation (core/src/shell.rs) *)
type shell_invocation = {
  invocation_shell : Shell_effect.shell;
  use_login_shell : bool;
}

let shell_is_posix_login invocation =
  invocation.use_login_shell
  && (match invocation.invocation_shell.shell_type with
      | Spawn_env.Shell_bash | Spawn_env.Shell_zsh
      | Spawn_env.Shell_sh ->
          true
      | Spawn_env.Shell_powershell | Spawn_env.Shell_cmd -> false)

(* shlex::try_quote (Rust shlex 1.3, transcribed in
   codex_shell_snapshot_body): only alphanumerics and
   _ . / : - + stay bare; a NUL byte is an error, so the
   caller keeps the original arguments instead of building
   a setup string that cannot be executed as written. *)
let shlex_quote = Snapshot_body.shlex_try_quote

let percent_decode text =
  let hex c =
    if c >= '0' && c <= '9' then Char.code c - Char.code '0'
    else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
    else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
    else -1
  in
  let buf = Buffer.create (String.length text) in
  let rec go i =
    if i < String.length text then
      if
        text.[i] = '%' && i + 2 < String.length text
        && hex text.[i + 1] >= 0 && hex text.[i + 2] >= 0
      then (
        Buffer.add_char buf
          (Char.chr ((hex text.[i + 1] * 16) + hex text.[i + 2]));
        go (i + 3))
      else (
        Buffer.add_char buf text.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

(* PathUri convention/native projection for the path-prepend
   setup: a Windows-drive URI is not POSIX; anything else
   under file:// is. *)
let path_uri_native_posix uri =
  let prefix = "file://" in
  if
    String.length uri < String.length prefix
    || String.sub uri 0 (String.length prefix) <> prefix
  then None
  else
    let path =
      percent_decode
        (String.sub uri (String.length prefix)
           (String.length uri - String.length prefix))
    in
    let is_drive =
      String.length path >= 3
      && path.[0] = '/'
      && ((path.[1] >= 'a' && path.[1] <= 'z')
          || (path.[1] >= 'A' && path.[1] <= 'Z'))
      && path.[2] = ':'
    in
    if is_drive then None else Some path

(* derive_exec_args_with_path_prepends (core/src/shell.rs):
   restore executor directories to PATH after login startup,
   without duplicating entries and without letting a
   read-only PATH kill the login shell.  None keeps the
   original arguments. *)
let derive_exec_args_with_path_prepends invocation ~command ~paths =
  if not (shell_is_posix_login invocation) || paths = [] then None
  else
    let rec setup acc = function
      | [] -> Some acc
      | uri :: rest -> (
          match path_uri_native_posix uri with
          | None -> None
          | Some path ->
              if String.contains path ':' then None
              else
                match shlex_quote path with
                | None -> None
                | Some quoted ->
                    setup
                      (Printf.sprintf
                         "case \":${PATH-}:\" in *:%s:*) export PATH ;; \
                          *) if (export PATH=) 2>/dev/null; then \
                          export PATH=%s${PATH:+:\"$PATH\"}; fi ;; esac"
                         quoted quoted
                       :: acc)
                      rest)
    in
    (* paths are visited in reverse upstream so the executor
       order is retained; [setup] consing over the original
       order yields the same sequence *)
    match setup [] paths with
    | None -> None
    | Some parts -> (
        let setup = String.concat "; " parts in
        let setup =
          if String.contains setup '\n' then
            let escaped =
              setup
              |> String.split_on_char '\\'
              |> String.concat "\\\\"
              |> String.split_on_char '\n'
              |> String.concat "\\n"
            in
            Option.map
              (Printf.sprintf "eval \"$(command -p printf '%%b' %s)\"")
              (shlex_quote escaped)
          else Some setup
        in
        match setup with
        | None -> None
        | Some setup ->
            Some
              (Shell_effect.derive_exec_args
                 invocation.invocation_shell
                 ~login:invocation.use_login_shell
                 (setup ^ "; " ^ command)))

(* get_command (handlers/unified_exec.rs): explicit login
   under a disallowing config/environment is rejected; a
   requested shell only selects a type -- the executable is
   rediscovered by the host, never executed as given; a
   matching type reuses the selected executable. *)
let get_command args ~session_shell ~allow_login_shell ~discover =
  match resolve_login_shell ~allow_login_shell args with
  | Error _ ->
      Error
        "login shell is disabled by config; omit `login` or set it \
         to false."
  | Ok use_login_shell ->
      let shell =
        match args.shell with
        | Some requested
          when Spawn_env.detect_shell_type ~windows:false requested
               <> Some session_shell.Shell_effect.shell_type ->
            let found =
              Spawn_env.shell_by_model_path ~windows:false requested
                discover
            in
            { Shell_effect.shell_type = found.Spawn_env.shell_type;
              shell_path = found.Spawn_env.shell_path }
        | _ -> session_shell
      in
      Ok
        ( Shell_effect.derive_exec_args shell ~login:use_login_shell
            args.cmd,
          { invocation_shell = shell; use_login_shell } )

(* Host discovery over the real filesystem (shell_detect.rs
   get_shell): user shell, then PATH, then fallbacks. *)
let discover_shell shell_type =
  let binary = Spawn_env.shell_binary_name shell_type in
  let which_result =
    match Sys.getenv_opt "PATH" with
    | None -> None
    | Some path ->
        String.split_on_char ':' path
        |> List.find_map (fun dir ->
               let candidate =
                 if dir = "" then binary
                 else Filename.concat dir binary
               in
               if Sys.file_exists candidate then Some candidate
               else None)
  in
  let existing =
    Spawn_env.shell_fallback_paths ~windows:false shell_type
    |> List.filter Sys.file_exists
  in
  let user_shell_path = Sys.getenv_opt "SHELL" in
  let existing =
    match user_shell_path with
    | Some path when Sys.file_exists path -> path :: existing
    | _ -> existing
  in
  match
    Spawn_env.get_shell_path ~windows:false shell_type
      { Spawn_env.user_shell_path; which_result;
        existing_fallbacks = existing }
  with
  | Some shell_path -> Some { Spawn_env.shell_type; shell_path }
  | None -> None

let session_shell () =
  let path = default_shell () in
  match Spawn_env.detect_shell_type ~windows:false path with
  | Some shell_type -> { Shell_effect.shell_type; shell_path = path }
  | None ->
      { Shell_effect.shell_type = Spawn_env.Shell_sh;
        shell_path = "/bin/sh" }

(* Spawn wiring: the model-provided shell string is never
   executed as a path (see get_command). *)
let resolve_spawn_shell args ~use_login_shell =
  let session = session_shell () in
  let shell =
    match args.shell with
    | Some requested
      when Spawn_env.detect_shell_type ~windows:false requested
           <> Some session.Shell_effect.shell_type ->
        let found =
          Spawn_env.shell_by_model_path ~windows:false requested
            discover_shell
        in
        { Shell_effect.shell_type = found.Spawn_env.shell_type;
          shell_path = found.Spawn_env.shell_path }
    | _ -> session
  in
  ( shell.Shell_effect.shell_path,
    Shell_effect.derive_exec_args shell ~login:use_login_shell
      args.cmd )

let spawn_session manager ~cwd ~allow_login_shell ~prefix ~call_id
    ~environment_id args =
  if args.cmd = "" then Error Missing_command_line
  else
    match resolve_login_shell ~allow_login_shell args with
    | Error e -> Error e
    | Ok use_login_shell -> (
        let shell, shell_args =
          resolve_spawn_shell args ~use_login_shell
        in
        let workdir =
          match args.workdir with
          | Some dir when dir <> "" ->
              if Filename.is_relative dir then Filename.concat cwd dir else dir
          | _ -> cwd
        in
        try
          let argv =
            Array.of_list
              (prefix @ shell_args)
          in
          let prog = match prefix with p :: _ -> p | [] -> shell in
          let env = apply_unified_exec_env (Unix.environment ()) in
          let pid, stdin_fd, stdout_fd =
            if args.tty then begin
              let cols, rows = terminal_size_default in
              let pid, master = pty_spawn argv env workdir cols rows in
              Unix.set_nonblock master;
              (pid, master, master)
            end
            else begin
              let stdin_read, stdin_write = Unix.pipe () in
              let stdout_read, stdout_write = Unix.pipe () in
              Unix.set_close_on_exec stdin_write;
              Unix.set_close_on_exec stdout_read;
              Unix.set_nonblock stdout_read;
              let pid =
                spawn_pipe_process prog argv env workdir stdin_read
                  stdout_write
              in
              Unix.close stdin_read;
              Unix.close stdout_write;
              (pid, stdin_write, stdout_read)
            end
          in
          let generation = manager.next_generation in
          manager.next_generation <- generation + 1;
          Ok
            {
              pid;
              stdin_fd;
              stdout_fd;
              tty = args.tty;
              generation;
              call_id;
              hook_command = args.cmd;
              cwd = workdir;
              environment_id;
              drain_policy = Drain_on_exit;
              state = create_process_state ();
              exited = None;
              last_used = Unix.gettimeofday ();
              failure_message = None;
              timed_out = false;
              exit_reported = false;
              termination_requested = false;
              interaction_locked = false;
              initial_exec_command_active = true;
              output_closed = false;
            }
        with
        | Unix.Unix_error _ as e ->
            Error (Create_process (Codex_apply_patch.io_error_string e))
        | Sys_error msg -> Error (Create_process msg))

(* Store a live session (pruning first, terminating the pruned
   entry after insert); short-lived exited sessions are not
   stored unless remote output remains pollable. *)
let store_session manager session_id session =
  let process_stored =
    (not (has_exited session))
    || (session.drain_policy = Wait_for_output_closure
        && not session.output_closed)
  in
  if process_stored then begin
    let pruned = prune_processes_if_needed manager in
    Hashtbl.replace manager.sessions session_id session;
    (match pruned with Some s -> terminate_session s | None -> ());
    true
  end
  else false

(* exec_command_inner (resumable): reserve id, spawn, store if
   alive, collect for the clamped yield, then Alive (session
   id returned) / Exited (entry released) / failure. *)
let run_exec_command_with_prefix manager ~cwd ~allow_login_shell ~prefix
    ?(call_id = "") ?(environment_id = "local") args =
  let session_id = reserve_process_id manager in
  let result =
    match
      spawn_session manager ~cwd ~allow_login_shell ~prefix ~call_id
        ~environment_id args
    with
    | Error e -> Error e
    | Ok session ->
        let started = Unix.gettimeofday () in
        session.last_used <- started;
        let stored = store_session manager session_id session in
        let yield_time_ms = clamp_yield_time args.yield_time_ms in
        let collected, _eof = collect session yield_time_ms in
        let exit_code =
          match check_exited session with
          | Some _ as e -> e
          | None ->
              Unix.sleepf 0.01;
              check_exited session
        in
        let wall_time_seconds = Unix.gettimeofday () -. started in
        session.initial_exec_command_active <- false;
        (match session.failure_message with
         | Some message ->
             if stored then release_process manager session_id session.generation;
             close_session_fds session;
             Error (Process_failed message)
         | None ->
             let process_id =
               match exit_code with
               | Some _ ->
                   if stored then
                     release_process manager session_id session.generation;
                   close_session_fds session;
                   None
               | None -> Some session_id
             in
             Ok
               (make_output ~event_call_id:call_id
                  ~hook_command:(Some args.cmd) ~tool_cwd:(Some session.cwd)
                  ~timed_out:false ~wall_time_seconds ~exit_code ~process_id ~collected
                  ~max_output_tokens:args.max_output_tokens))
  in
  release_process_id_reservation manager session_id;
  result

let run_exec_command manager ~cwd ~allow_login_shell args =
  run_exec_command_with_prefix manager ~cwd ~allow_login_shell ~prefix:[] args

(* One-shot lifetime (oneshot.rs + preparation.rs): tty forced
   off, timeout defaults to 10000ms, the caller never receives
   a resumable process; on timeout the process is terminated
   and marked timed_out. *)
let default_exec_command_timeout_ms = 10_000

let run_exec_command_to_completion manager ~cwd ~allow_login_shell
    ?(call_id = "") ?(environment_id = "local") args =
  let timeout_ms =
    match args.timeout_ms with
    | Some ms -> ms
    | None -> default_exec_command_timeout_ms
  in
  if timeout_ms > 86_400_000 * 365 then
    Error (Process_failed "timeout_ms is too large")
  else
    let args = { args with tty = false } in
    let session_id = reserve_process_id manager in
    let result =
      match
        spawn_session manager ~cwd ~allow_login_shell ~prefix:[] ~call_id
          ~environment_id args
      with
      | Error e -> Error e
      | Ok session ->
          let started = Unix.gettimeofday () in
          session.last_used <- started;
          let stored = store_session manager session_id session in
          let deadline =
            started +. (float_of_int timeout_ms /. 1000.)
          in
          (* wait for exit or the execution limit, collecting
             throughout; a post-exit drain is bounded by the
             close-wait cap past the deadline *)
          let collected = create_head_tail_buffer () in
          let rec wait_loop () =
            let now = Unix.gettimeofday () in
            if has_exited session || now >= deadline then ()
            else begin
              let slice, _ =
                collect_until session (min deadline (now +. 0.05))
              in
              head_tail_push_buffer collected slice;
              wait_loop ()
            end
          in
          wait_loop ();
          if not (has_exited session) then begin
            mark_timed_out session;
            terminate_session session
          end;
          let drain_deadline =
            max deadline
              (Unix.gettimeofday ()
              +. (float_of_int post_exit_close_wait_cap_ms /. 1000.))
          in
          let tail, _ = collect_until session drain_deadline in
          head_tail_push_buffer collected tail;
          let exit_code = check_exited session in
          let wall_time_seconds = Unix.gettimeofday () -. started in
          session.initial_exec_command_active <- false;
          if stored then release_process manager session_id session.generation;
          close_session_fds session;
          (match session.failure_message with
           | Some message -> Error (Process_failed message)
           | None ->
               Ok
                 (make_output ~event_call_id:call_id ~hook_command:(Some args.cmd)
                    ~tool_cwd:(Some session.cwd) ~timed_out:session.timed_out
                    ~wall_time_seconds ~exit_code ~process_id:None ~collected
                    ~max_output_tokens:args.max_output_tokens))
    in
    release_process_id_reservation manager session_id;
    result

(* one_shot_exec_command_spec: description swap, tty and
   yield_time_ms removed, timeout_ms added, session_id dropped
   from the output schema *)
let one_shot_exec_command_spec spec =
  match spec with
  | Spec.Function tool ->
      let description =
        let needle =
          "Runs a command in a PTY, returning output or a session ID for \
           ongoing interaction."
        in
        let replacement =
          "Runs a command to completion and returns its output. The process \
           is terminated on timeout or cancellation and cannot be resumed."
        in
        let n = String.length tool.Spec.description in
        let m = String.length needle in
        let rec find i =
          if i + m > n then None
          else if String.sub tool.Spec.description i m = needle then Some i
          else find (i + 1)
        in
        match find 0 with
        | Some i ->
            String.sub tool.Spec.description 0 i ^ replacement
            ^ String.sub tool.Spec.description (i + m) (n - i - m)
        | None -> tool.Spec.description
      in
      let properties =
        match tool.Spec.parameters.Spec.properties with
        | Some props ->
            List.filter
              (fun (name, _) -> name <> "tty" && name <> "yield_time_ms")
              props
            @ [
                ( "timeout_ms",
                  Spec.schema_number
                    (Some "Maximum command runtime. Defaults to 10000 ms.") );
              ]
        | None ->
            [
              ( "timeout_ms",
                Spec.schema_number
                  (Some "Maximum command runtime. Defaults to 10000 ms.") );
            ]
      in
      Spec.Function
        {
          tool with
          Spec.description;
          parameters =
            { tool.Spec.parameters with Spec.properties = Some properties };
        }
  | other -> other

(* write_stdin_inner: serialize on the interaction lock,
   revalidate identity (generation), cancellation check before
   a write, pipe stdin closed except the interrupt byte, tty
   write failure on an exited process ignored, ProcessFailed
   write errors terminate and release, yield clamps, failure
   and network-denial finalization, interaction event when
   input was sent or the process is still running. *)
let run_write_stdin_terminal manager (terminal : terminal_session) ~input ~yield_time_ms
    ~max_output_tokens ?(is_cancelled = fun () -> false)
    ?(on_interaction = fun ~call_id:_ ~process_id:_ ~stdin:_ -> ()) () =
  match Hashtbl.find_opt manager.sessions terminal.process_id with
  | Some session when session.generation = terminal.generation ->
      session.interaction_locked <- true;
      let finish result =
        session.interaction_locked <- false;
        result
      in
      (* prepare_process_handles: last_used touches at prepare *)
      session.last_used <- Unix.gettimeofday ();
      let has_input = input <> "" in
      if has_input && is_cancelled () then finish (Error Cancelled)
      else begin
        let remote_exited =
          has_exited session
          && session.drain_policy = Wait_for_output_closure
        in
        let write_result =
          if (not has_input) || remote_exited then Ok ()
          else if not session.tty then
            if input = interrupt_input then begin
              interrupt_session session;
              Ok ()
            end
            else Error Stdin_closed
          else begin
            let bytes = Bytes.of_string input in
            let rec write_all offset =
              if offset >= Bytes.length bytes then Ok ()
              else
                match
                  Unix.write session.stdin_fd bytes offset
                    (Bytes.length bytes - offset)
                with
                | n -> write_all (offset + n)
                | exception Unix.Unix_error (Unix.EAGAIN, _, _) ->
                    Unix.sleepf 0.001;
                    write_all offset
                | exception Unix.Unix_error (Unix.EINTR, _, _) ->
                    write_all offset
                | exception _ ->
                    if has_exited session then Ok ()
                    else Error Write_to_stdin
            in
            write_all 0
          end
        in
        match write_result with
        | Error e -> finish (Error e)
        | Ok () ->
            let started = Unix.gettimeofday () in
            let yield_time_ms =
              clamp_write_stdin_yield_time ~has_input
                ~max_empty:manager.max_write_stdin_yield_time_ms yield_time_ms
            in
            let collected, _eof = collect session yield_time_ms in
            let exit_code =
              match check_exited session with
              | Some _ as e -> e
              | None ->
                  Unix.sleepf 0.01;
                  check_exited session
            in
            (match session.failure_message with
             | Some message ->
                 release_process manager terminal.process_id session.generation;
                 close_session_fds session;
                 finish (Error (Process_failed message))
             | None ->
                 (* refresh_process_state: remote sessions stay
                    Alive until output closure is collected *)
                 let still_pollable =
                   exit_code <> None
                   && session.drain_policy = Wait_for_output_closure
                   && not session.termination_requested
                   && not session.output_closed
                 in
                 let process_id, exit_code =
                   if still_pollable then (Some terminal.process_id, None)
                   else
                     match exit_code with
                     | Some _ ->
                         release_process manager terminal.process_id
                           session.generation;
                         close_session_fds session;
                         (None, exit_code)
                     | None -> (Some terminal.process_id, None)
                 in
                 let output =
                   make_output ~event_call_id:session.call_id
                     ~hook_command:(Some session.hook_command)
                     ~tool_cwd:(Some session.cwd) ~timed_out:session.timed_out
                     ~wall_time_seconds:(Unix.gettimeofday () -. started)
                     ~exit_code ~process_id ~collected ~max_output_tokens
                 in
                 if has_input || process_id <> None then
                   on_interaction ~call_id:session.call_id
                     ~process_id:
                       (match process_id with
                        | Some id -> id
                        | None -> terminal.process_id)
                     ~stdin:input;
                 finish (Ok output))
      end
  | _ -> Error (Unknown_process_id terminal.process_id)

let run_write_stdin manager args =
  match resolve_terminal manager args.session_id with
  | Error e -> Error e
  | Ok terminal ->
      run_write_stdin_terminal manager terminal ~input:args.chars
        ~yield_time_ms:args.yield_time_ms
        ~max_output_tokens:args.max_output_tokens ()

(* stdin approval review requirement (stdin_approval.rs): pure
   policy comparison; the approval round-trip is session wiring.
   Empty input and the pipe interrupt byte never need review. *)
type stdin_review_requirement =
  | No_review
  | Review_use_default
  | Review_with_additional_permissions
  | Review_require_escalated
  | Review_rejected of string

let stdin_review_requirement ~input ~tty ~feature_enabled ~strict_auto_review
    ~launch_requires_escalated ~filesystem_escalated ~policy_changed
    ~has_denied_reads ~file_system_context_changed ~baseline_matches =
  if input = "" || ((not tty) && input = interrupt_input) || not feature_enabled
  then No_review
  else if
    has_denied_reads
    && (launch_requires_escalated || file_system_context_changed)
  then
    Review_rejected
      "this terminal cannot enforce the current denied-read restrictions; \
       start a new terminal"
  else
    let requirement =
      if launch_requires_escalated || filesystem_escalated || policy_changed
      then Review_require_escalated
      else if baseline_matches then Review_use_default
      else Review_with_additional_permissions
    in
    if requirement = Review_use_default && not strict_auto_review then
      No_review
    else if String.contains input '\000' then
      Review_rejected
        "terminal input contains a NUL byte and cannot be reviewed safely"
    else requirement

let stdin_approval_reason ~launch_requires_escalated ~filesystem_escalated
    ~sandbox_disabled ~requirement ~has_internal_permissions
    ~additional_permissions_json =
  let authority =
    if launch_requires_escalated then
      "This terminal was launched outside the sandbox, bypassing any managed \
       network proxy."
    else if filesystem_escalated then
      "This terminal has approved broader filesystem access; denied reads are \
       still enforced."
    else if sandbox_disabled then
      "This terminal runs without a filesystem sandbox."
    else
      match requirement with
      | Review_use_default -> "This terminal uses the current permissions."
      | Review_with_additional_permissions ->
          "This terminal retains additional permissions."
      | _ ->
          "This terminal retains sandbox or network settings that differ from \
           the current permissions."
  in
  let reason =
    Printf.sprintf "Send input to an existing terminal. %s" authority
  in
  let reason =
    if has_internal_permissions then
      reason ^ " It also has an internal filesystem grant."
    else reason
  in
  let reason =
    reason
    ^ " The cwd is its launch directory; the terminal's current directory and \
       state may have changed."
  in
  match additional_permissions_json with
  | Some json -> Printf.sprintf "%s Retained grants: %s." reason json
  | None -> reason


(* ---- request_permissions handler logic
   (handlers/request_permissions.rs) ----
   Pure argument preparation; the approval round-trip itself
   (session.request_permissions_for_environment) is session-line
   wiring. Path resolution against the environment cwd
   (resolve_permission_path_strings) is transcribed for the
   legacy read/write -> entries reshaping; literal-path
   absolutisation needs the sandbox policy context (T6) and is
   left to the caller via [resolve_path]. *)

let request_permissions_unsupported_payload_message =
  "request_permissions handler received unsupported payload"

let request_permissions_cancelled_message =
  "request_permissions was cancelled before receiving a response"

let request_permissions_empty_message =
  "request_permissions requires at least one permission"

type request_permissions_args = {
  reason : string option;
  environment_id : string option;
  permissions : additional_permission_profile;
  (* reshaped permissions JSON (legacy read/write folded into
     file_system.entries), as upstream forwards to serde *)
  permissions_json : Json.t;
}

let profile_is_empty profile =
  profile.network_enabled = None
  && (match profile.file_system_read with None | Some [] -> true | _ -> false)
  && match profile.file_system_write with
     | None | Some [] -> true
     | _ -> false

(* resolve_permission_path_strings reshaping half: legacy
   file_system.read/write string arrays become entries
   {path:{type:"path",path},access}. *)
let reshape_legacy_permission_entries permissions_json =
  match Json.member "file_system" permissions_json with
  | Some (Json.Object fs_fields) ->
      let legacy = ref [] in
      let kept = ref [] in
      List.iter
        (fun (name, value) ->
          if (name = "read" || name = "write") && value <> Json.Null then
            match value with
            | Json.Array paths ->
                List.iter
                  (fun path ->
                    legacy :=
                      Json.Object
                        [
                          ( "path",
                            Json.Object
                              [
                                ("type", Json.String "path");
                                ("path", path);
                              ] );
                          ("access", Json.String name);
                        ]
                      :: !legacy)
                  paths
            | _ -> kept := (name, value) :: !kept
          else if name = "read" || name = "write" then
            (* null legacy fields are dropped upstream *)
            ()
          else kept := (name, value) :: !kept)
        fs_fields;
      if !legacy = [] then Ok permissions_json
      else
        let kept = List.rev !kept in
        let entries =
          match List.assoc_opt "entries" kept with
          | Some (Json.Array existing) -> Ok (existing @ List.rev !legacy)
          | Some _ ->
              Error
                "request_permissions file_system.entries must be an array"
          | None -> Ok (List.rev !legacy)
        in
        (match entries with
         | Error _ as e -> e
         | Ok entries ->
             let fs_fields =
               List.filter (fun (n, _) -> n <> "entries") kept
               @ [ ("entries", Json.Array entries) ]
             in
             (match permissions_json with
              | Json.Object fields ->
                  Ok
                    (Json.Object
                       (List.map
                          (fun (n, v) ->
                            if n = "file_system" then
                              (n, Json.Object fs_fields)
                            else (n, v))
                          fields))
              | _ -> Ok permissions_json))
  | _ -> Ok permissions_json

let parse_request_permissions_args arguments =
  match Json.of_string arguments with
  | Error err -> Error (parse_arguments_error err)
  | Ok json -> (
      (* environmentId alias (with_updated_hook_input): both
         spellings present is a duplicate-field error. *)
      let environment_id =
        match
          (Json.member "environment_id" json, Json.member "environmentId" json)
        with
        | Some _, Some _ -> Error "duplicate field `environment_id`"
        | Some v, None | None, Some v -> Ok (Json.to_string_opt v)
        | None, None -> Ok None
      in
      match environment_id with
      | Error _ as e -> e
      | Ok environment_id -> (
          match Json.member "permissions" json with
          | None -> Error (parse_arguments_error "missing field `permissions`")
          | Some permissions_json -> (
              match reshape_legacy_permission_entries permissions_json with
              | Error _ as e -> e
              | Ok permissions_json ->
                  let permissions =
                    parse_additional_permissions permissions_json
                  in
                  (* entries-only requests are non-empty even though
                     the legacy read/write view is empty *)
                  let has_entries =
                    match Json.member "file_system" permissions_json with
                    | Some fs -> (
                        match Json.member "entries" fs with
                        | Some (Json.Array (_ :: _)) -> true
                        | _ -> false)
                    | None -> false
                  in
                  if profile_is_empty permissions && not has_entries then
                    Error request_permissions_empty_message
                  else
                    Ok
                      {
                        reason =
                          (match Json.member "reason" json with
                           | Some v -> Json.to_string_opt v
                           | None -> None);
                        environment_id;
                        permissions;
                        permissions_json;
                      })))

(* ---- handler specs (handlers/unified_exec/*.rs) ----
   Approval/sandbox orchestration and registry runtime
   assembly are the session/T6 injection points; spec and
   hook-payload semantics are transcribed here. Both handlers
   support parallel calls and accept Function payloads only. *)

let exec_command_tool_name = Spec.plain "exec_command"
let write_stdin_tool_name = Spec.plain "write_stdin"
let exec_supports_parallel_tool_calls = true
let write_stdin_supports_parallel_tool_calls = true

(* pre_tool_use_payload: Bash hook name, {command} input;
   unparseable arguments yield no payload. write_stdin has no
   pre-tool hook (transport for an existing session). *)
let exec_pre_tool_use_payload arguments =
  match parse_exec_command_args arguments with
  | Ok args ->
      Some ("bash", Json.Object [ ("command", Json.String args.cmd) ])
  | Error _ -> None


(* write_stdin has no pre-tool hook payload. *)
let write_stdin_pre_tool_use_payload _arguments = None

(* PostToolUse payload (handlers/unified_exec.rs +
   context.rs ExecCommandToolOutput): a still-running
   session (process_id present) or a missing hook command
   yields no payload; the tool use id is the original exec
   call id, so write_stdin completion reports against it. *)
type post_tool_use_payload = {
  post_tool_cwd : string option;
  post_tool_name : string;
  post_tool_use_id : string;
  post_parent_tool_use_id : string option;
  post_tool_input : Json.t;
  post_tool_response : Json.t;
}

let exec_post_tool_use_payload ~call_id ?committed_tool (output : exec_output) =
  match output.hook_command with
  | None -> None
  | Some _ when output.process_id <> None -> None
  | Some command ->
      let tool_use_id =
        if output.event_call_id = "" then call_id
        else output.event_call_id
      in
      let requested = Trunc.Tokens (resolve_max_tokens output.max_output_tokens) in
      let policy =
        if
          Trunc.byte_budget requested
          < Trunc.byte_budget output.truncation_policy
        then requested
        else output.truncation_policy
      in
      Some
        { post_tool_cwd = output.tool_cwd;
          post_tool_name =
            (match committed_tool with
             | Some name -> name
             | None -> "bash");
          post_tool_use_id = tool_use_id;
          post_parent_tool_use_id =
            (match committed_tool with
             | Some _ -> Some call_id
             | None -> None);
          post_tool_input =
            Json.Object [ ("command", Json.String command) ];
          post_tool_response =
            Json.String (truncated_output_with_policy output policy) }

(* shell_snapshot_mode_tag: configured cohort, v2 wins. *)
let shell_snapshot_mode_tag ~v1_enabled ~v2_enabled =
  ( "shell_snapshot_mode",
    if v2_enabled then "v2"
    else if v1_enabled then "v1"
    else "disabled" )

(* pre_tool_use_cwd: resolve workdir against the selected
   environment; remote environments never replace the host
   hook cwd.  Environment selection errors are
   respond-to-model with upstream wording. *)
type exec_environment = {
  environment_id : string;
  environment_cwd_uri : string;
  environment_is_remote : bool;
}

let path_uri_join base_uri path =
  if String.contains path '\000' then
    Error
      (Printf.sprintf "invalid file URI path: %s" path)
  else if path = "" then Ok base_uri
  else
    let windows_drive =
      String.length path >= 2
      && ((path.[0] >= 'a' && path.[0] <= 'z')
          || (path.[0] >= 'A' && path.[0] <= 'Z'))
      && path.[1] = ':'
    in
    if windows_drive then
      let rest =
        String.sub path 2 (String.length path - 2)
        |> String.split_on_char '\\' |> String.concat "/"
      in
      let rest =
        if rest = "" || rest.[0] <> '/' then "/" ^ rest else rest
      in
      Ok
        (Printf.sprintf "file:///%c:%s" path.[0]
           (let segments =
              String.split_on_char '/' rest
              |> List.filter (fun s -> s <> "" && s <> ".")
            in
            match segments with
            | [] -> "/"
            | _ -> "/" ^ String.concat "/" segments))
    else if path.[0] = '/' then Ok ("file://" ^ path)
    else
      let base =
        let prefix = "file://" in
        if
          String.length base_uri >= String.length prefix
          && String.sub base_uri 0 (String.length prefix) = prefix
        then
          String.sub base_uri (String.length prefix)
            (String.length base_uri - String.length prefix)
        else base_uri
      in
      let base_segments =
        String.split_on_char '/' base
        |> List.filter (fun s -> s <> "")
      in
      let path_segments =
        path |> String.split_on_char '\\' |> String.concat "/"
        |> String.split_on_char '/'
      in
      let rec normalize acc = function
        | [] -> List.rev acc
        | ("" | ".") :: rest -> normalize acc rest
        | ".." :: rest -> (
            match acc with
            | _ :: tail -> normalize tail rest
            | [] -> normalize [] rest)
        | segment :: rest -> normalize (segment :: acc) rest
      in
      (* a Windows-drive base keeps its drive segment pinned *)
      let pinned, base_rest =
        match base_segments with
        | drive :: rest
          when String.length drive = 2 && drive.[1] = ':' ->
            ([ drive ], rest)
        | _ -> ([], base_segments)
      in
      let segments =
        pinned @ normalize (List.rev base_rest) path_segments
      in
      Ok ("file:///" ^ String.concat "/" segments)

let exec_pre_tool_use_cwd ~environments arguments =
  match Json.of_string arguments with
  | Error err -> Error (parse_arguments_error err)
  | Ok json -> (
      match
        ( opt_string_field json "environment_id",
          opt_string_field json "workdir" )
      with
      | Error err, _ | _, Error err -> Error err
      | Ok environment_id, Ok workdir -> (
          let selected =
            match environment_id with
            | Some id -> (
                match
                  List.find_opt
                    (fun env -> env.environment_id = id)
                    environments
                with
                | Some env -> Ok env
                | None ->
                    Error
                      (Printf.sprintf
                         "unknown turn environment id `%s`" id))
            | None -> (
                match environments with
                | [] ->
                    Error
                      "No execution environment is selected for \
                       this turn."
                | [ only ] -> Ok only
                | _ ->
                    Error
                      "environment_id is required when multiple \
                       environments are selected.")
          in
          match selected with
          | Error _ as e -> e
          | Ok env -> (
              let resolved =
                match workdir with
                | Some dir when dir <> "" ->
                    path_uri_join env.environment_cwd_uri dir
                | _ -> Ok env.environment_cwd_uri
              in
              match resolved with
              | Error _ as e -> e
              | Ok cwd ->
                  Ok
                    (if env.environment_is_remote then None
                     else Some cwd))))

type exec_command_lifetime = Interactive | One_shot

let exec_command_handler_spec ~options ~lifetime =
  let spec = create_exec_command_tool options Direct in
  let spec =
    match lifetime with
    | Interactive -> spec
    | One_shot -> one_shot_exec_command_spec spec
  in
  if not options.allow_tty then
    match spec with
    | Spec.Function tool ->
        Spec.Function
          {
            tool with
            Spec.parameters =
              {
                tool.Spec.parameters with
                Spec.properties =
                  (match tool.Spec.parameters.Spec.properties with
                   | Some props ->
                       Some (List.filter (fun (n, _) -> n <> "tty") props)
                   | None -> None);
              };
          }
    | other -> other
  else spec

let write_stdin_handler_spec = create_write_stdin_tool Direct
let write_stdin_code_mode_spec = create_write_stdin_tool Code_mode
let exec_command_code_mode_spec ~options ~lifetime =
  let spec = create_exec_command_tool options Code_mode in
  match lifetime with
  | Interactive -> spec
  | One_shot -> one_shot_exec_command_spec spec
