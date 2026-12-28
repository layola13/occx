(* Live MCP stdio client effect (tools side).
   Upstream: rmcp-client/src/{stdio_server_launcher.rs (local
   spawn: env construction, cwd, stderr drain, process-group
   termination with 2s grace), utils.rs
   (create_env_for_mcp_server), local_stdio_transport.rs +
   bounded_stdio_transport.rs (newline-delimited JSON-RPC),
   rmcp_client.rs (initialize handshake, pagination)} and
   codex-mcp/src/rmcp_client.rs (startup/tool timeouts).
   The pure lifecycle/framing decisions already transcribed in
   Codex_mcp_rmcp / Codex_mcp_server_process are reused
   unchanged; this module is the missing effect that drives
   them against a real child process: spawn in its own
   session/process group, initialize, notifications/initialized,
   tools/list with cursor pagination, tools/call, generic
   request/notify, server-request and notification callbacks
   while a request is in flight, stderr drained (never allowed
   to block the server) into a bounded tail, and close =
   stdin EOF, SIGTERM to the group, grace, SIGKILL, reap.
   ococ reuse: copy-style only (no ocaml_opencode_lib link);
   the fork/error-pipe spawn shape mirrors Codex_exec's pipe
   spawn, and Codex_shell_spawn_environment's non-inheritable
   table is reused unchanged.  ococ lib/mcp.ml carries
   opencode server semantics and is not reused.  No credential
   values are logged or returned: env construction is
   presence-based, stderr lines go only to the caller's
   callback/tail. *)

module Json = Codex_json
module Rmcp = Codex_mcp_rmcp
module Dispatch = Codex_mcp_dispatch
module Spawn_env = Codex_shell_spawn_environment

(* ---------- environment (rmcp-client utils.rs) ---------- *)

(* DEFAULT_ENV_VARS, non-Windows. *)
let default_env_vars =
  [
    "HOME";
    "LOGNAME";
    "PATH";
    "SHELL";
    "USER";
    "__CF_USER_TEXT_ENCODING";
    "LANG";
    "LC_ALL";
    "TERM";
    "TMPDIR";
    "TZ";
  ]

(* CUSTOM_CA_ENV_KEYS (network-proxy certs.rs): inherited
   values are absolutised before forwarding. *)
let custom_ca_env_keys =
  [
    "CODEX_CA_CERTIFICATE";
    "SSL_CERT_FILE";
    "REQUESTS_CA_BUNDLE";
    "CURL_CA_BUNDLE";
    "NODE_EXTRA_CA_CERTS";
    "GIT_SSL_CAINFO";
    "CARGO_HTTP_CAINFO";
    "PIP_CERT";
    "BUNDLE_SSL_CA_CERT";
    "npm_config_cafile";
    "NPM_CONFIG_CAFILE";
  ]

let eq_ci a b =
  String.lowercase_ascii a = String.lowercase_ascii b

let absolutise path =
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
  else path

(* create_env_for_mcp_server over an explicit parent env (the
   live entry point passes Unix.environment): default allowlist
   plus named env_vars forwarded from the parent, custom-CA
   keys absolutised, literal extra_env overlaid last, and
   non-inheritable names scrubbed from every source. *)
let create_env_for_mcp_server_from ~parent_env ~extra_env ~env_var_names =
  let parent name =
    List.find_map
      (fun entry ->
        match String.index_opt entry '=' with
        | Some i when String.sub entry 0 i = name ->
            Some (String.sub entry (i + 1) (String.length entry - i - 1))
        | _ -> None)
      parent_env
  in
  let env = ref [] in
  let set name value =
    env :=
      (name, value)
      :: List.filter (fun (key, _) -> not (eq_ci key name)) !env
  in
  List.iter
    (fun name ->
      match parent name with Some value -> set name value | None -> ())
    (default_env_vars
    @ List.filter
        (fun name -> not (Spawn_env.is_non_inheritable_env_var name))
        env_var_names);
  List.iter
    (fun name ->
      match parent name with
      | Some value when value <> "" -> set name (absolutise value)
      | _ -> ())
    custom_ca_env_keys;
  List.iter (fun (name, value) -> set name value) extra_env;
  List.filter
    (fun (name, _) -> not (Spawn_env.is_non_inheritable_env_var name))
    (List.rev !env)

let create_env_for_mcp_server ~extra_env ~env_var_names =
  create_env_for_mcp_server_from
    ~parent_env:(Array.to_list (Unix.environment ()))
    ~extra_env ~env_var_names

(* ---------- client ---------- *)

type server_config = {
  program : string;
  args : string list;
  env : (string * string) list option;
  env_var_names : string list;
  cwd : string option;
}

let server_config ~program ~args ?env ?(env_var_names = []) ?cwd () =
  { program; args; env; env_var_names; cwd }

type error =
  | Spawn_error of string
  | Handshake_timeout of int
  | Request_timeout of { method_ : string; timeout_secs : int }
  | Transport_closed of string
  | Protocol_error of { code : int; message : string; data : Json.t option }
  | Malformed_message of string

let error_to_string = function
  | Spawn_error message -> message
  | Handshake_timeout secs -> Rmcp.handshake_timeout_message secs
  | Request_timeout { method_; timeout_secs } ->
      Printf.sprintf "timed out waiting for MCP %s after %ds" method_
        timeout_secs
  | Transport_closed message -> message
  | Protocol_error { code; message; _ } ->
      Printf.sprintf "MCP error %d: %s" code message
  | Malformed_message message -> message

type server_request_outcome =
  | Server_request_result of Json.t
  | Server_request_error of { code : int; message : string }

type client = {
  program_name : string;
  pid : int;
  stdin_fd : Unix.file_descr;
  stdout_fd : Unix.file_descr;
  stderr_fd : Unix.file_descr;
  mutable read_buffer : string;
  mutable stderr_partial : string;
  mutable stderr_tail_lines : string list;
  mutable next_id : int;
  mutable closed : bool;
  mutable initialize_result : Json.t option;
  on_notification : string -> Json.t -> unit;
  on_server_request : string -> Json.t -> server_request_outcome;
  on_stderr_line : string -> unit;
}

let stderr_tail client = List.rev client.stderr_tail_lines
let initialize_result client = client.initialize_result
let is_closed client = client.closed

let max_stderr_tail_lines = 100

let note_stderr_chunk client chunk =
  let text = client.stderr_partial ^ chunk in
  let parts = String.split_on_char '\n' text in
  let rec split_last = function
    | [] -> ([], "")
    | [ last ] -> ([], last)
    | head :: rest ->
        let lines, last = split_last rest in
        (head :: lines, last)
  in
  let lines, partial = split_last parts in
  client.stderr_partial <- partial;
  List.iter
    (fun line ->
      let line =
        if String.length line > 0 && line.[String.length line - 1] = '\r'
        then String.sub line 0 (String.length line - 1)
        else line
      in
      client.stderr_tail_lines <-
        List.filteri
          (fun i _ -> i < max_stderr_tail_lines - 1)
          (line :: client.stderr_tail_lines);
      try client.on_stderr_line line with _ -> ())
    lines

let drain_stderr client =
  let chunk = Bytes.create 8192 in
  let rec go () =
    match Unix.read client.stderr_fd chunk 0 (Bytes.length chunk) with
    | 0 -> ()
    | n ->
        note_stderr_chunk client (Bytes.sub_string chunk 0 n);
        go ()
    | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> ()
    | exception Unix.Unix_error (Unix.EINTR, _, _) -> go ()
    | exception Unix.Unix_error _ -> ()
  in
  go ()

let write_all client text =
  let bytes = Bytes.of_string text in
  let rec go offset =
    if offset >= Bytes.length bytes then Ok ()
    else
      match Unix.write client.stdin_fd bytes offset (Bytes.length bytes - offset)
      with
      | n -> go (offset + n)
      | exception Unix.Unix_error (Unix.EINTR, _, _) -> go offset
      | exception e ->
          Error
            (Transport_closed
               (Printf.sprintf "failed to write to MCP server %s: %s"
                  client.program_name
                  (Codex_apply_patch.io_error_string e)))
  in
  go 0

type read_line_error =
  [ `Timeout | `Closed of string | `Malformed of string ]

(* Read one newline-delimited message before [deadline]
   (gettimeofday seconds), draining stderr meanwhile. *)
let read_line client ~deadline =
  let find_newline () = String.index_opt client.read_buffer '\n' in
  let rec go () =
    match find_newline () with
    | Some i ->
        let line = String.sub client.read_buffer 0 i in
        client.read_buffer <-
          String.sub client.read_buffer (i + 1)
            (String.length client.read_buffer - i - 1);
        if String.length line > Rmcp.max_stdio_line_bytes then
          Error (`Malformed "MCP stdio message exceeds size limit")
        else Ok line
    | None ->
        if String.length client.read_buffer > Rmcp.max_stdio_line_bytes then
          Error (`Malformed "MCP stdio message exceeds size limit")
        else
          let remaining = deadline -. Unix.gettimeofday () in
          if remaining <= 0. then Error `Timeout
          else
            let readable, _, _ =
              try
                Unix.select [ client.stdout_fd; client.stderr_fd ] [] []
                  remaining
              with Unix.Unix_error (Unix.EINTR, _, _) -> ([], [], [])
            in
            if List.mem client.stderr_fd readable then drain_stderr client;
            if List.mem client.stdout_fd readable then begin
              let chunk = Bytes.create 65536 in
              match Unix.read client.stdout_fd chunk 0 (Bytes.length chunk) with
              | 0 ->
                  drain_stderr client;
                  Error
                    (`Closed
                      (Printf.sprintf
                         "MCP server %s closed its stdout" client.program_name))
              | n ->
                  client.read_buffer <-
                    client.read_buffer ^ Bytes.sub_string chunk 0 n;
                  go ()
              | exception Unix.Unix_error (Unix.EINTR, _, _) -> go ()
              | exception e ->
                  Error
                    (`Closed
                       (Printf.sprintf "failed to read from MCP server %s: %s"
                          client.program_name
                          (Codex_apply_patch.io_error_string e)))
            end
            else go ()
  in
  go ()

let send_json client json = write_all client (Json.to_string json ^ "\n")

let respond_to_server_request client id outcome =
  let body =
    match outcome with
    | Server_request_result result ->
        Json.Object
          [
            ("jsonrpc", Json.String "2.0");
            ("id", Rmcp.request_id_to_json id);
            ("result", result);
          ]
    | Server_request_error { code; message } ->
        Json.Object
          [
            ("jsonrpc", Json.String "2.0");
            ("id", Rmcp.request_id_to_json id);
            ( "error",
              Json.Object
                [ ("code", Json.Int code); ("message", Json.String message) ]
            );
          ]
  in
  ignore (send_json client body)

(* One request/response round trip.  Server requests and
   notifications arriving while waiting are dispatched to the
   callbacks; responses for other ids are dropped (pending
   table semantics in Codex_mcp_rmcp). *)
let request client ~method_ ~params ~timeout_secs =
  if client.closed then
    Error (Transport_closed "MCP client is closed")
  else begin
    client.next_id <- client.next_id + 1;
    let id = Rmcp.Id_number client.next_id in
    match
      write_all client
        (Rmcp.encode_request ~id ~method_
           ~params:(Rmcp.with_progress_meta ~method_ ~id params))
    with
    | Error e -> Error e
    | Ok () ->
        let deadline =
          Unix.gettimeofday () +. float_of_int timeout_secs
        in
        let rec wait () =
          match read_line client ~deadline with
          | Error `Timeout ->
              Error (Request_timeout { method_; timeout_secs })
          | Error (`Closed message) -> Error (Transport_closed message)
          | Error (`Malformed message) -> Error (Malformed_message message)
          | Ok line -> (
              match Rmcp.decode_line line with
              | Rmcp.Response_result { id = response_id; result }
                when response_id = id ->
                  Ok result
              | Rmcp.Response_error { id = Some response_id; code; message; data }
                when response_id = id ->
                  Error (Protocol_error { code; message; data })
              | Rmcp.Response_result _ | Rmcp.Response_error _ -> wait ()
              | Rmcp.Server_request { id = request_id; method_; params } ->
                  let outcome =
                    try client.on_server_request method_ params
                    with _ ->
                      Server_request_error
                        { code = -32603; message = "Internal error" }
                  in
                  respond_to_server_request client request_id outcome;
                  wait ()
              | Rmcp.Server_notification { method_; params } ->
                  (try client.on_notification method_ params with _ -> ());
                  wait ()
              | Rmcp.Malformed message -> Error (Malformed_message message))
        in
        wait ()
  end

let notify client ~method_ ~params =
  if client.closed then Error (Transport_closed "MCP client is closed")
  else write_all client (Rmcp.encode_notification ~method_ ~params)

(* tools/list with cursor pagination (rmcp_client.rs). *)
let list_tools client ?(timeout_secs = Rmcp.default_tool_timeout_secs) () =
  let rec go cursor acc =
    let params =
      match cursor with
      | None -> Json.Object []
      | Some cursor -> Json.Object [ ("cursor", Json.String cursor) ]
    in
    match request client ~method_:"tools/list" ~params ~timeout_secs with
    | Error e -> Error e
    | Ok result ->
        let tools =
          match Json.member "tools" result with
          | Some (Json.Array items) -> items
          | _ -> []
        in
        (match Json.member "nextCursor" result with
         | Some (Json.String next) when next <> "" -> go (Some next) (acc @ tools)
         | _ -> Ok (acc @ tools))
  in
  go None []

let call_tool client ~name ~arguments ?meta
    ?(timeout_secs = Rmcp.default_tool_timeout_secs) () =
  let params =
    Json.Object
      ((match meta with
        | Some meta -> [ ("_meta", meta) ]
        | None -> [])
       @ [ ("name", Json.String name); ("arguments", arguments) ])
  in
  match request client ~method_:"tools/call" ~params ~timeout_secs with
  | Error e -> Error e
  | Ok result -> Ok (Dispatch.call_tool_result_of_json result)

let ping client ?(timeout_secs = Rmcp.default_tool_timeout_secs) () =
  match
    request client ~method_:"ping" ~params:(Json.Object []) ~timeout_secs
  with
  | Ok _ -> Ok ()
  | Error e -> Error e

(* ---------- spawn / handshake / close ---------- *)

let resolve_program ~env program =
  if String.contains program '/' then program
  else
    let path_var =
      List.find_map
        (fun (name, value) -> if name = "PATH" then Some value else None)
        env
    in
    let dirs =
      match path_var with
      | Some path -> String.split_on_char ':' path
      | None -> [ "/bin"; "/usr/bin" ]
    in
    match
      List.find_map
        (fun dir ->
          let candidate =
            Filename.concat (if dir = "" then "." else dir) program
          in
          try
            Unix.access candidate [ Unix.X_OK ];
            Some candidate
          with _ -> None)
        dirs
    with
    | Some resolved -> resolved
    | None -> program

let spawn config =
  let env =
    create_env_for_mcp_server
      ~extra_env:(match config.env with Some env -> env | None -> [])
      ~env_var_names:config.env_var_names
  in
  let program = resolve_program ~env config.program in
  let argv = Array.of_list (config.program :: config.args) in
  let env_array =
    Array.of_list (List.map (fun (k, v) -> k ^ "=" ^ v) env)
  in
  let cwd =
    match config.cwd with Some cwd -> cwd | None -> Sys.getcwd ()
  in
  let stdin_read, stdin_write = Unix.pipe () in
  let stdout_read, stdout_write = Unix.pipe () in
  let stderr_read, stderr_write = Unix.pipe () in
  let error_read, error_write = Unix.pipe () in
  List.iter Unix.set_close_on_exec
    [ stdin_write; stdout_read; stderr_read; error_read; error_write ];
  match Unix.fork () with
  | 0 ->
      (try
         Unix.close error_read;
         ignore (Unix.setsid ());
         Unix.chdir cwd;
         Unix.dup2 stdin_read Unix.stdin;
         Unix.dup2 stdout_write Unix.stdout;
         Unix.dup2 stderr_write Unix.stderr;
         List.iter Unix.close
           [ stdin_read; stdin_write; stdout_read; stdout_write;
             stderr_read; stderr_write ];
         Unix.execve program argv env_array
       with e ->
         let message = Codex_apply_patch.io_error_string e in
         (try
            ignore
              (Unix.write error_write (Bytes.of_string message) 0
                 (String.length message))
          with _ -> ()));
      exit 127
  | pid ->
      List.iter Unix.close [ stdin_read; stdout_write; stderr_write; error_write ];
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
      if Buffer.length buf > 0 then begin
        (try ignore (Unix.waitpid [] pid) with _ -> ());
        List.iter (fun fd -> try Unix.close fd with _ -> ())
          [ stdin_write; stdout_read; stderr_read ];
        Error (Spawn_error (Buffer.contents buf))
      end
      else begin
        Unix.set_nonblock stderr_read;
        Ok (pid, stdin_write, stdout_read, stderr_read)
      end

let terminate client =
  if not client.closed then begin
    client.closed <- true;
    (try Unix.close client.stdin_fd with _ -> ());
    let exited () =
      try
        match Unix.waitpid [ Unix.WNOHANG ] client.pid with
        | 0, _ -> false
        | _ -> true
      with Unix.Unix_error (Unix.ECHILD, _, _) -> true
    in
    if not (exited ()) then begin
      ignore
        (Codex_exec.kill_process_group client.pid
           (Codex_exec.os_signal_number Sys.sigterm));
      let deadline =
        Unix.gettimeofday ()
        +. float_of_int Codex_mcp_server_process.process_group_term_grace_secs
      in
      while (not (exited ())) && Unix.gettimeofday () < deadline do
        drain_stderr client;
        Unix.sleepf 0.01
      done;
      if not (exited ()) then begin
        ignore
          (Codex_exec.kill_process_group client.pid
             (Codex_exec.os_signal_number Sys.sigkill));
        (try ignore (Unix.waitpid [] client.pid) with _ -> ())
      end
    end;
    drain_stderr client;
    List.iter (fun fd -> try Unix.close fd with _ -> ())
      [ client.stdout_fd; client.stderr_fd ]
  end

let connect ?(startup_timeout_secs = Rmcp.default_startup_timeout_secs)
    ?(client_name = "codex-mcp-client") ~client_version
    ?(on_notification = fun _ _ -> ())
    ?(on_server_request =
      fun _ _ ->
        Server_request_error { code = -32601; message = "Method not found" })
    ?(on_stderr_line = fun _ -> ()) config =
  match spawn config with
  | Error e -> Error e
  | Ok (pid, stdin_fd, stdout_fd, stderr_fd) ->
      let client =
        {
          program_name = config.program;
          pid;
          stdin_fd;
          stdout_fd;
          stderr_fd;
          read_buffer = "";
          stderr_partial = "";
          stderr_tail_lines = [];
          next_id = -1; (* rmcp worker ids start at 0 *)
          closed = false;
          initialize_result = None;
          on_notification;
          on_server_request;
          on_stderr_line;
        }
      in
      let params = Rmcp.initialize_params ~client_name ~client_version () in
      (match
         request client ~method_:"initialize" ~params
           ~timeout_secs:startup_timeout_secs
       with
       | Error (Request_timeout _) ->
           terminate client;
           Error (Handshake_timeout startup_timeout_secs)
       | Error e ->
           terminate client;
           Error e
       | Ok result -> (
           client.initialize_result <- Some result;
           match send_json client Rmcp.initialized_notification with
           | Ok () -> Ok client
           | Error e ->
               terminate client;
               Error e))
