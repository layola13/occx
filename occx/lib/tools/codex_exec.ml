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
}

let default_exec_command_options =
  {
    allow_tty = false;
    exec_permission_approvals_enabled = false;
    environment_id_description = None;
    include_windows_shell_guidance = false;
    has_powershell = false;
  }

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
  (* Non-Windows wording; upstream selects by cfg!(windows). *)
  let yield_time_ms_description =
    "Wait before yielding output. Defaults to 10000 ms; effective range is \
     250-30000 ms."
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

let parse_exec_command_args arguments =
  match Json.of_string arguments with
  | Error err -> Error (parse_arguments_error err)
  | Ok json -> (
      match Json.member "cmd" json with
      | Some (Json.String cmd) ->
          let opt_string name =
            match Json.member name json with
            | Some v -> Json.to_string_opt v
            | None -> None
          in
          let opt_bool name =
            match Json.member name json with
            | Some v -> Json.to_bool_opt v
            | None -> None
          in
          let opt_int name =
            match Json.member name json with
            | Some v -> Json.to_int_opt v
            | None -> None
          in
          let sandbox_permissions =
            match opt_string "sandbox_permissions" with
            | Some "use_default" -> Some Use_default
            | Some "require_escalated" -> Some Require_escalated
            | Some "with_additional_permissions" ->
                Some With_additional_permissions
            | _ -> None
          in
          Ok
            {
              cmd;
              workdir = opt_string "workdir";
              shell = opt_string "shell";
              login = opt_bool "login";
              tty = (match opt_bool "tty" with Some b -> b | None -> false);
              yield_time_ms =
                (match opt_int "yield_time_ms" with
                 | Some ms -> ms
                 | None -> default_exec_yield_time_ms);
              timeout_ms = opt_int "timeout_ms";
              max_output_tokens = opt_int "max_output_tokens";
              sandbox_permissions;
              additional_permissions =
                (match Json.member "additional_permissions" json with
                 | Some v -> Some (parse_additional_permissions v)
                 | None -> None);
              justification = opt_string "justification";
              prefix_rule =
                (match Json.member "prefix_rule" json with
                 | Some v -> string_list_of_json v
                 | None -> None);
              environment_id = opt_string "environment_id";
            }
      | _ ->
          Error
            (parse_arguments_error "missing field `cmd`"))

type write_stdin_args = {
  session_id : int;
  chars : string;
  yield_time_ms : int;
  max_output_tokens : int option;
}

let parse_write_stdin_args arguments =
  match Json.of_string arguments with
  | Error err -> Error (parse_arguments_error err)
  | Ok json -> (
      match Json.member "session_id" json with
      | Some v -> (
          match Json.to_int_opt v with
          | None ->
              Error (parse_arguments_error "invalid type for `session_id`")
          | Some session_id ->
              Ok
                {
                  session_id;
                  chars =
                    (match Json.member "chars" json with
                     | Some v -> (
                         match Json.to_string_opt v with
                         | Some s -> s
                         | None -> "")
                     | None -> "");
                  yield_time_ms =
                    (match Json.member "yield_time_ms" json with
                     | Some v -> (
                         match Json.to_int_opt v with
                         | Some ms -> ms
                         | None -> default_write_stdin_yield_time_ms)
                     | None -> default_write_stdin_yield_time_ms);
                  max_output_tokens =
                    (match Json.member "max_output_tokens" json with
                     | Some v -> Json.to_int_opt v
                     | None -> None);
                })
      | None -> Error (parse_arguments_error "missing field `session_id`"))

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
   transcribed in codex_unified_exec_ext.ml, wired by the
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

type session = {
  pid : int;
  stdin_fd : Unix.file_descr;
  stdout_fd : Unix.file_descr;
  tty : bool;
  mutable exited : int option;
  mutable last_used : float;
  mutable failure_message : string option;
}

type manager = {
  sessions : (int, session) Hashtbl.t;
  mutable next_id : int;
  max_write_stdin_yield_time_ms : int;
}

let create_manager ?(max_write_stdin_yield_time_ms =
                      max_write_stdin_yield_time_ms_default) () =
  {
    sessions = Hashtbl.create 16;
    next_id = 1;
    max_write_stdin_yield_time_ms =
      max min_empty_yield_time_ms max_write_stdin_yield_time_ms;
  }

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

(* handler wording (handlers/unified_exec/{exec_command,write_stdin}.rs) *)
let exec_command_unsupported_payload_message =
  "exec_command handler received unsupported payload"

let write_stdin_unsupported_payload_message =
  "write_stdin handler received unsupported payload"

let write_stdin_requires_terminal_message =
  "write_stdin requires a terminal session"

let write_stdin_failed_message err =
  Printf.sprintf "write_stdin failed: %s" (exec_error_to_string err)

let exec_command_failed_message err =
  Printf.sprintf "exec_command failed: %s" (exec_error_to_string err)

let interrupt_input = "\003"

let default_shell () =
  match Sys.getenv_opt "SHELL" with
  | Some shell when shell <> "" -> shell
  | _ -> "/bin/sh"

(* exit_code_from_status (utils/pty/src/process.rs) *)
let check_exited session =
  match session.exited with
  | Some _ as e -> e
  | None -> (
      match Unix.waitpid [ Unix.WNOHANG ] session.pid with
      | 0, _ -> None
      | _, Unix.WEXITED code ->
          session.exited <- Some code;
          Some code
      | _, Unix.WSIGNALED signal ->
          let code = 128 + signal in
          session.exited <- Some code;
          Some code
      | _, Unix.WSTOPPED _ -> None
      | exception Unix.Unix_error (Unix.ECHILD, _, _) -> session.exited)

let has_exited session = check_exited session <> None

(* collect_output_until_deadline: drain until deadline, EOF, or
   exit + post-exit close wait cap. *)
let post_exit_close_wait_cap_ms = 250

let collect session yield_time_ms =
  let deadline =
    Unix.gettimeofday () +. (float_of_int yield_time_ms /. 1000.)
  in
  let collected = create_head_tail_buffer () in
  let chunk = Bytes.create 65536 in
  let eof = ref false in
  let post_exit_deadline = ref None in
  let rec loop () =
    if !eof then ()
    else begin
      let now = Unix.gettimeofday () in
      let remaining = deadline -. now in
      if remaining <= 0. then begin
        match Unix.select [ session.stdout_fd ] [] [] 0. with
        | [ fd ], _, _ -> (
            match Unix.read fd chunk 0 (Bytes.length chunk) with
            | 0 -> eof := true
            | n -> head_tail_push_chunk collected (Bytes.sub_string chunk 0 n)
            | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> ()
            | exception Unix.Unix_error (Unix.EIO, _, _) -> eof := true)
        | _ -> ()
      end
      else begin
        let wait =
          match !post_exit_deadline with
          | Some cap -> min remaining (max 0. (cap -. now))
          | None -> remaining
        in
        if wait <= 0. then ()
        else
          match Unix.select [ session.stdout_fd ] [] [] wait with
          | [ fd ], _, _ -> (
              match Unix.read fd chunk 0 (Bytes.length chunk) with
              | 0 -> eof := true
              | n ->
                  head_tail_push_chunk collected
                    (Bytes.sub_string chunk 0 n);
                  loop ()
              | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> loop ()
              | exception Unix.Unix_error (Unix.EIO, _, _) -> eof := true)
          | _ ->
              (* timed out: if the process exited but a grandchild
                 holds the pipe, bound the extra wait *)
              if has_exited session && !post_exit_deadline = None then begin
                post_exit_deadline :=
                  Some
                    (Unix.gettimeofday ()
                    +. (float_of_int post_exit_close_wait_cap_ms /. 1000.));
                loop ()
              end
      end
    end
  in
  loop ();
  (collected, !eof)

let make_output ~wall_time_seconds ~exit_code ~process_id ~collected
    ~max_output_tokens =
  {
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
let os_signal_number signal =
  if signal = Sys.sigint then 2
  else if signal = Sys.sigkill then 9
  else if signal = Sys.sigterm then 15
  else if signal = Sys.sighup then 1
  else if signal = Sys.sigquit then 3
  else 0

let signal_session_group session signal =
  kill_process_group session.pid (os_signal_number signal)
  || (try
        Unix.kill session.pid signal;
        true
      with _ -> false)

let terminate_session ?(grace_ms = 1000) session =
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
      if session.exited = None then session.exited <- Some (128 + 9)
    end
  end;
  close_session_fds session

let interrupt_session session =
  ignore (signal_session_group session Sys.sigint)

(* prune_processes_if_needed: soft cap 64, protect 8 most recent,
   exited LRU first, then live LRU; pruned process terminates. *)
let prune_processes_if_needed manager =
  if Hashtbl.length manager.sessions >= max_unified_exec_processes then begin
    let meta =
      Hashtbl.fold
        (fun id session acc -> (id, session.last_used, has_exited session) :: acc)
        manager.sessions []
    in
    let by_recency =
      List.sort (fun (_, a, _) (_, b, _) -> compare b a) meta
    in
    let protected =
      List.filteri (fun i _ -> i < 8) by_recency |> List.map (fun (id, _, _) -> id)
    in
    let lru = List.sort (fun (_, a, _) (_, b, _) -> compare a b) meta in
    let candidate =
      match
        List.find_opt
          (fun (id, _, exited) -> exited && not (List.mem id protected))
          lru
      with
      | Some _ as found -> found
      | None ->
          List.find_opt (fun (id, _, _) -> not (List.mem id protected)) lru
    in
    match candidate with
    | Some (process_id, _, _) -> (
        match Hashtbl.find_opt manager.sessions process_id with
        | Some session ->
            Hashtbl.remove manager.sessions process_id;
            terminate_session session
        | None -> ())
    | None -> ()
  end

let terminate_process manager process_id =
  match Hashtbl.find_opt manager.sessions process_id with
  | None -> false
  | Some session ->
      Hashtbl.remove manager.sessions process_id;
      terminate_session session;
      true

let terminate_all_processes manager =
  let sessions =
    Hashtbl.fold (fun _ session acc -> session :: acc) manager.sessions []
  in
  Hashtbl.clear manager.sessions;
  manager.next_id <- 1;
  List.iter terminate_session sessions

let has_processes manager = Hashtbl.length manager.sessions > 0

(* Pipe spawn in its own session/process group (set_process_group
   pre_exec upstream), stdin/stdout/stderr wired to the pipes. *)
let spawn_pipe_process prog argv env workdir stdin_read stdout_write =
  match Unix.fork () with
  | 0 ->
      (try
         ignore (Unix.setsid ());
         Sys.chdir workdir;
         Unix.dup2 stdin_read Unix.stdin;
         Unix.dup2 stdout_write Unix.stdout;
         Unix.dup2 stdout_write Unix.stderr;
         Unix.close stdin_read;
         Unix.close stdout_write;
         Unix.execve prog argv env
       with _ -> ());
      exit 127
  | pid -> pid

let run_exec_command_with_prefix manager ~cwd ~allow_login_shell ~prefix args =
  if args.cmd = "" then Error Missing_command_line
  else
    let use_login_shell =
      match args.login with
      | Some true when not allow_login_shell -> Error Login_shell_disabled
      | Some b -> Ok b
      | None -> Ok allow_login_shell
    in
    match use_login_shell with
    | Error e -> Error e
    | Ok use_login_shell -> (
        let shell =
          match args.shell with Some s -> s | None -> default_shell ()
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
              (prefix
              @ (if use_login_shell then [ shell; "-lc"; args.cmd ]
                 else [ shell; "-c"; args.cmd ]))
          in
          let prog = match prefix with p :: _ -> p | [] -> shell in
          let env = apply_unified_exec_env (Unix.environment ()) in
          prune_processes_if_needed manager;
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
          let session =
            {
              pid;
              stdin_fd;
              stdout_fd;
              tty = args.tty;
              exited = None;
              last_used = Unix.gettimeofday ();
              failure_message = None;
            }
          in
          let session_id = manager.next_id in
          manager.next_id <- session_id + 1;
          Hashtbl.replace manager.sessions session_id session;
          let started = Unix.gettimeofday () in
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
          session.last_used <- Unix.gettimeofday ();
          let process_id =
            match exit_code with
            | Some _ ->
                Hashtbl.remove manager.sessions session_id;
                close_session_fds session;
                None
            | None -> Some session_id
          in
          Ok
            (make_output ~wall_time_seconds ~exit_code ~process_id ~collected
               ~max_output_tokens:args.max_output_tokens)
        with
        | Unix.Unix_error (err, fn, _) ->
            Error (Create_process (fn ^ ": " ^ Unix.error_message err))
        | Sys_error msg -> Error (Create_process msg))

let run_exec_command manager ~cwd ~allow_login_shell args =
  run_exec_command_with_prefix manager ~cwd ~allow_login_shell ~prefix:[] args

(* write_stdin_inner: unknown id, pipe stdin closed except the
   interrupt byte, tty write failure on an exited process is
   ignored so final output can still be collected, yield clamps
   (empty poll 5000..max, non-empty 250..30000). *)
let run_write_stdin manager args =
  match Hashtbl.find_opt manager.sessions args.session_id with
  | None -> Error (Unknown_process_id args.session_id)
  | Some session -> (
      let has_input = args.chars <> "" in
      let write_result =
        if not has_input then Ok ()
        else if not session.tty then
          if args.chars = interrupt_input then begin
            interrupt_session session;
            Ok ()
          end
          else Error Stdin_closed
        else begin
          let bytes = Bytes.of_string args.chars in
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
              | exception _ ->
                  if has_exited session then Ok ()
                  else Error Write_to_stdin
          in
          write_all 0
        end
      in
      match write_result with
      | Error e -> Error e
      | Ok () ->
          let started = Unix.gettimeofday () in
          let yield_time_ms =
            clamp_write_stdin_yield_time ~has_input
              ~max_empty:manager.max_write_stdin_yield_time_ms
              args.yield_time_ms
          in
          let collected, _eof = collect session yield_time_ms in
          let exit_code =
            match check_exited session with
            | Some _ as e -> e
            | None ->
                Unix.sleepf 0.01;
                check_exited session
          in
          session.last_used <- Unix.gettimeofday ();
          (match session.failure_message with
           | Some message ->
               Hashtbl.remove manager.sessions args.session_id;
               close_session_fds session;
               Error (Process_failed message)
           | None ->
               let process_id =
                 match exit_code with
                 | Some _ ->
                     Hashtbl.remove manager.sessions args.session_id;
                     close_session_fds session;
                     None
                 | None -> Some args.session_id
               in
               Ok
                 (make_output
                    ~wall_time_seconds:(Unix.gettimeofday () -. started)
                    ~exit_code ~process_id ~collected
                    ~max_output_tokens:args.max_output_tokens)))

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
