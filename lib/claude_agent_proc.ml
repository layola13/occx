(* Claude Agent subprocess wire protocol: the local `claude` CLI
   driven the way @anthropic-ai/claude-agent-sdk drives it, aligned
   with opencode packages/core/src/plugin/provider/claude-agent/
   claude/{io,query-options}.ts and the recordings fixture under
   packages/core/test/plugin/provider/claude-agent/fixtures/
   recordings (spawn args, initialize/hooks/sdkMcpServers frames,
   hook_callback and mcp_message reverse requests, control
   responses). No SDK and no network: stdin/stdout NDJSON only.

   The process is synchronous from the caller's side. Inbound
   frames that are not the control response being awaited queue in
   [inbox]; reverse control_requests (hook_callback, mcp_message)
   are handed to the session layer through [on_reverse], which
   answers at once (hooks) or defers (a parked MCP tools/call). *)

let provider_id = "claude-agent"
let package = "@opencode/claude-agent"
let setup_url = "https://code.claude.com/docs/en/setup"

(* query-options.ts ISOLATION_ENV, verbatim: [None] unsets the
   variable in the child even when opencode inherited it. *) let isolation_env = [
    ("CLAUDE_CODE_DISABLE_CLAUDE_MDS", Some "1");
    ("CLAUDE_CODE_DISABLE_AUTO_MEMORY", Some "1");
    ("DISABLE_AUTO_COMPACT", Some "1");
    (* Even with auto-compaction disabled, this caps the capacity
       Claude reports in rawMaxTokens. *)
    ("CLAUDE_CODE_AUTO_COMPACT_WINDOW", None);
    ("CLAUDE_CODE_ENABLE_AWAY_SUMMARY", Some "0");
    ("ENABLE_TOOL_SEARCH", Some "false");
    ("CLAUDE_CODE_DISABLE_ADVISOR_TOOL", Some "1");
    ("CLAUDE_CODE_DISABLE_NONSTREAMING_FALLBACK", Some "1");
    ("CLAUDE_CODE_DISABLE_REFUSAL_FALLBACK", Some "1");
    (* Raised so opencode's own truncation applies instead. *)
    ("MAX_MCP_OUTPUT_TOKENS", Some "200000");
    (* OpenCode changes the system prompt and tools mid-session
       (agent switches, instruction edits). Without this, Claude
       Code replays thinking bound to the old prompt and the API
       rejects the request. *)
    ("CLAUDE_CODE_POLISHED_DEWDROP", Some "drop");
    (* The SDK's default `sdk-ts` label uses the 5-hour plan limit
       about 1.8x faster (anthropics/claude-code#97074). *)
    ("CLAUDE_CODE_ENTRYPOINT", Some "opencode");
    (* Skips OAuth, so the subscription would not be used. *)
    ("CLAUDE_CODE_SIMPLE", None);
    (* A shell-level effort override would take precedence over
       OpenCode's live effort settings. *)
    ("CLAUDE_CODE_EFFORT_LEVEL", None);
    (* Caps every OpenCode tool call, which would fail subagents
       and permission prompts that run longer. *) ("MCP_TOOL_TIMEOUT", None); ]

let home_of getenv =
  match getenv "HOME" with Some home when home <> "" -> home | _ -> "/"

(* query-options.ts configDirs: a string or list of strings, ~/
   expanded against the home directory, resolved absolute. Claude
   Code does not expand ~, so a configDir like ~/.claude-work
   would point inside the project. *) let config_dirs getenv value = let items =
    match value with
    | Some (Json.Array items) -> items | Some item -> [ item ] | None -> [] in
  List.filter_map (function | Json.String item -> let dir =
            if String.length item >= 2 && String.sub item 0 2 = "~/" then
              Filename.concat (home_of getenv)
                (String.sub item 2 (String.length item - 2)) else item in Some
            (if Filename.is_relative dir then
               Filename.concat (Sys.getcwd ()) dir else dir) | _ -> None) items

(* query-options.ts connectionEnv: provider settings/headers/body
   become the child's Anthropic environment. The first configDir
   is the login-check / model-list folder. *)
let connection_env getenv ~settings ~headers ~body = let env = ref [] in
  let add name value = env := !env @ [ (name, value) ] in let field name =
    match settings with
    | Some settings -> Json.find name settings | None -> None in let string_field name =
    match field name with Some (Json.String value) -> Some value | _ -> None in
  Option.iter (add "ANTHROPIC_BASE_URL") (string_field "baseURL");
  Option.iter (add "ANTHROPIC_API_KEY") (string_field "apiKey");
  Option.iter (add "ANTHROPIC_AUTH_TOKEN") (string_field "authToken");
  (match field "headerTimeout" with | Some value -> Option.iter
         (fun ms -> add "API_TIMEOUT_MS" (string_of_int (int_of_float ms)))
         (Json.as_float value) | None -> ()); (match field "chunkTimeout" with
   | Some value -> Option.iter (fun ms ->
           add "CLAUDE_STREAM_IDLE_TIMEOUT_MS"
             (string_of_int (int_of_float ms))) (Json.as_float value) | None -> ());
  (match config_dirs getenv (field "configDir") with
   | dir :: _ -> add "CLAUDE_CONFIG_DIR" dir | [] -> ()); (match headers with
   | Some ((_ :: _) as headers) -> add "ANTHROPIC_CUSTOM_HEADERS" (String.concat "\n"
            (List.map (fun (name, value) -> name ^ ": " ^ value) headers)) | _ -> ());
  (match body with
   | Some (Json.Object (_ :: _)) as body ->
       add "CLAUDE_CODE_EXTRA_BODY" (Json.to_string (Option.get body)) | _ -> ()); !env

(* query-options.ts withoutDefaultFolder: Claude Code keeps its
   state in ~/.claude.json only while CLAUDE_CONFIG_DIR is unset.
   Naming the default folder moves that to ~/.claude/.claude.json,
   which can hold an older model list, so the default folder is
   used by not naming it -- unless opencode itself inherited the
   variable, where leaving it out would run that folder instead. *)
let without_default_folder getenv connection =
  let default_dir = Filename.concat (home_of getenv) ".claude" in
  if List.assoc_opt "CLAUDE_CONFIG_DIR" connection <> Some default_dir then connection
  else if getenv "CLAUDE_CONFIG_DIR" <> None then connection
  else List.remove_assoc "CLAUDE_CONFIG_DIR" connection

(* io.ts which: OPENCODE_CLAUDE_PATH wins, else `claude` on PATH. *)
let which_claude getenv =
  match getenv "OPENCODE_CLAUDE_PATH" with
  | Some path when path <> "" -> Some path | _ -> ( match getenv "PATH" with | None -> None
      | Some path -> String.split_on_char ':' path |> List.find_map (fun dir ->
                 let dir = if dir = "" then "." else dir in
                 let candidate = Filename.concat dir "claude" in try
                   Unix.access candidate [ Unix.X_OK ]; Some candidate
                 with Unix.Unix_error _ -> None))

let uuid () = let bytes = Bytes.create 16 in
  (match (try Some (Platform.Process.random_bytes 16) with _ -> None) with
   | Some random -> Bytes.blit random 0 bytes 0 16 | None ->
       for i = 0 to 15 do
         Bytes.set bytes i (Char.chr (Random.int 256)) done); Bytes.set bytes 6
    (Char.chr ((Char.code (Bytes.get bytes 6) land 0x0f) lor 0x40)); Bytes.set bytes 8
    (Char.chr ((Char.code (Bytes.get bytes 8) land 0x3f) lor 0x80));
  let hex i = Printf.sprintf "%02x" (Char.code (Bytes.get bytes i)) in String.concat "" [
      hex 0; hex 1; hex 2; hex 3; "-"; hex 4; hex 5; "-"; hex 6; hex 7;
      "-"; hex 8; hex 9; "-"; hex 10; hex 11; hex 12; hex 13; hex 14; hex 15; ]

(* Spawn arguments as the SDK builds them (recordings fixture):
   stream-json both ways, no built-in tools, no setting sources,
   dontAsk permissions (real permission checks run in opencode
   when it executes the tool), hooks disabled in settings because
   ours arrive over the control channel. *)
let argv ~model ~effort ~include_partial ~session_id ~resume ~persist =
  [ "--output-format"; "stream-json"; "--verbose"; "--input-format"; "stream-json" ]
  @ (if include_partial then
       [ "--thinking=adaptive"; "--thinking-display=summarized" ] else [])
  @ (match effort with Some effort -> [ "--effort=" ^ effort ] | None -> [])
  @ (match model with Some model -> [ "--model=" ^ model ] | None -> [])
  @ (match resume with Some id -> [ "--resume=" ^ id ] | None -> [])
  @ [ "--allowedTools=mcp__opencode__*"; "--tools="; "--setting-sources=";
      "--strict-mcp-config"; "--permission-mode=dontAsk" ]
  @ (if include_partial then [ "--include-partial-messages" ] else [])
  @ (match (resume, session_id) with
     | None, Some id -> [ "--session-id=" ^ id ] | _ -> [])
  @ (if persist then [] else [ "--no-session-persistence" ])
  @ [ "--settings"; {|{"disableAllHooks":true}|} ]

(* claude/websearch.ts query options as the SDK spawns them
   (websearch recording): thinking disabled, two turns at most,
   the haiku model, WebSearch the only tool, nothing persisted. *)
let argv_websearch =
  [ "--output-format"; "stream-json"; "--verbose"; "--input-format";
    "stream-json"; "--thinking=disabled"; "--max-turns=2"; "--model=haiku";
    "--allowedTools=WebSearch"; "--tools=WebSearch"; "--setting-sources=";
    "--strict-mcp-config"; "--permission-mode=dontAsk";
    "--no-session-persistence"; "--settings"; {|{"disableAllHooks":true}|} ]

type system =
  | Preset_append of string (* claude_code preset + append *)
  | Replace of string list (* utility: opencode's own prompt *)

type tool_def = {
  name : string; (* original opencode name *)
  description : string; input_schema : Json.t; }

(* tools/server.ts definitions: short MCP names, readOnlyHint
   false (Claude serializes non-read-only tools, so each handler
   takes the ID from the preceding hook), alwaysLoad, and the
   500k-char result ceiling. *) let tool_definitions tools = Json.Array (List.map
       (fun tool -> Json.Object [ ( "name", Json.String
                 (Provider_plugins.Claude_agent.short_tool_name tool.name) );
             ("description", Json.String tool.description);
             ("inputSchema", tool.input_schema);
             ("annotations", Json.Object [ ("readOnlyHint", Json.Bool false) ]); ( "_meta",
               Json.Object [
                   ("anthropic/alwaysLoad", Json.Bool true);
                   ("anthropic/maxResultSizeChars", Json.Number "500000"); ] ); ]) tools)

(* The initialize control_request the SDK sends first: hook
   callback ids (hook_0 PreToolUse, hook_1 PostToolUse), the
   in-process MCP server manifest, system prompt form, no skills,
   and bare-name tool aliases when tools are offered. *)
let initialize_request ?(hooks = true) ~system ~tools () =
  let fields = [ ("subtype", Json.String "initialize") ] in let fields = if not hooks then fields else fields @ [
        ( "hooks", Json.Object [ ( "PreToolUse", Json.Array [ Json.Object [
                        ( "hookCallbackIds",
                          Json.Array [ Json.String "hook_0" ] ); ]; ] ); ( "PostToolUse",
                Json.Array [ Json.Object [ ( "hookCallbackIds",
                          Json.Array [ Json.String "hook_1" ] ); ]; ] ); ] ); ] in
  let fields = if tools = [] then fields else fields @ [
          ("sdkMcpServers", Json.Array [ Json.String "opencode" ]);
          ( "sdkMcpServerManifests", Json.Object [ ( "opencode", Json.Object [
                      ( "initializeResult", Json.Object [
                            ("protocolVersion", Json.String "2025-11-25"); ( "capabilities",
                              Json.Object [ ("tools", Json.Object []) ] ); ( "serverInfo",
                              Json.Object [ ("name", Json.String "opencode");
                                  ("version", Json.String "1.0.0"); ] ); ] );
                      ( "toolsListResult",
                        Json.Object [ ("tools", tool_definitions tools) ] ); ] ); ] ); ] in
  let fields = fields @ (match system with | Preset_append append -> [
             ("appendSystemPrompt", Json.String append);
             (* Agent changes must take effect when a process
                resumes the same native session. *)
             ("systemPromptSnapshot", Json.Bool false); ] | Replace blocks -> [
             ( "systemPrompt",
               Json.Array (List.map (fun block -> Json.String block) blocks) ); ]) in
  let fields = fields @ [ ("skills", Json.Array []) ] in let fields = match
      Provider_plugins.Claude_agent.tool_aliases
        (List.map (fun tool -> tool.name) tools) with | None -> fields | Some aliases ->
        fields @ [ ( "toolAliases", Json.Object (List.map
                   (fun (name, target) -> (name, Json.String target)) aliases) ); ] in
  Json.Object fields

type t = { pid : int; stdin : Unix.file_descr; stdout : Unix.file_descr;
  mutable buffer : string; mutable inbox : Json.t list; mutable ended : bool;
  mutable exit_status : Unix.process_status option; mutable counter : int;
  stderr_tail : string ref; }

exception Ended of string

let child_env getenv connection max_output_tokens = let base = Unix.environment ()
    |> Array.to_list |> List.filter_map (fun entry ->
           match String.index_opt entry '=' with | Some i -> Some ( String.sub entry 0 i,
                   String.sub entry (i + 1) (String.length entry - i - 1) ) | None -> None)
  in let merged = ref base in let set name value =
    merged := List.remove_assoc name !merged @ [ (name, value) ] in
  let unset name = merged := List.remove_assoc name !merged in
  List.iter (fun (name, value) -> set name value) connection; List.iter
    (fun (name, value) ->
      match value with Some value -> set name value | None -> unset name) isolation_env;
  Option.iter
    (fun tokens -> set "CLAUDE_CODE_MAX_OUTPUT_TOKENS" (string_of_int tokens))
    max_output_tokens; ignore getenv; Array.of_list
    (List.map (fun (name, value) -> name ^ "=" ^ value) !merged)

(* Spawn with pipes for stdin/stdout and a drained stderr pipe
   (kept as a short tail for error reporting, never inherited:
   the TUI owns the terminal). *)
let spawn ~getenv ~executable ~directory ~connection ~max_output_tokens ~args =
  let stdin_r, stdin_w = Unix.pipe ~cloexec:true () in
  let stdout_r, stdout_w = Unix.pipe ~cloexec:true () in
  let stderr_r, stderr_w = Unix.pipe ~cloexec:true () in
  let env = child_env getenv connection max_output_tokens in
  let stderr_tail = ref "" in
  (* [execve] shape: no PATH search, and a failed chdir to
     [directory] is ignored ([cwd_optional]).  On Windows a
     CreateProcess failure raises here instead of the child
     exiting 127; convert it to that same shape -- an
     already-ended process whose pipes are at EOF once the child
     ends are closed below, with the error in the stderr tail --
     so callers still see [Ended] from the first read. *)
  let pid, ended, exit_status =
    match
      Platform.Process.spawn ~env ~cwd:directory ~cwd_optional:true ~search_path:false
        ~prog:executable ~argv:(Array.of_list (executable :: args))
        ~stdin:stdin_r ~stdout:stdout_w ~stderr:stderr_w ()
    with
    | pid -> (pid, false, None)
    | exception Unix.Unix_error (error, _, _) when Platform.Process.is_windows ->
        stderr_tail := Unix.error_message error;
        (* No child exists.  [exit_status] is preset, so
           [poll_exit]/[close] never signal this placeholder pid
           and their waitpid on it fails ECHILD. *)
        (Unix.getpid (), true, Some (Unix.WEXITED 127))
  in
  List.iter Unix.close [ stdin_r; stdout_w; stderr_w ];
  ignore (Thread.create (fun () -> let chunk = Bytes.create 4096 in (try while true do
              let read = Unix.read stderr_r chunk 0 4096 in if read = 0 then raise Exit;
              let text = !stderr_tail ^ Bytes.sub_string chunk 0 read in stderr_tail :=
                if String.length text > 4096 then
                  String.sub text (String.length text - 4096) 4096 else text done
          with _ -> ());
         try Unix.close stderr_r with Unix.Unix_error _ -> ()) ());
  { pid; stdin = stdin_w; stdout = stdout_r; buffer = ""; inbox = []; ended;
    exit_status; counter = 0; stderr_tail; }

let send proc json =
  let line = Json.to_string json ^ "\n" in
  let bytes = Bytes.of_string line in let rec write offset =
    if offset < Bytes.length bytes then let written =
        Unix.write proc.stdin bytes offset (Bytes.length bytes - offset) in
      write (offset + written) in try write 0
  with Unix.Unix_error (error, _, _) ->
    raise (Ended ("claude stdin closed: " ^ Unix.error_message error))

let request_id proc = proc.counter <- proc.counter + 1;
  Printf.sprintf "oc%d-%d" (Unix.getpid ()) proc.counter

let send_control proc request = let id = request_id proc in send proc (Json.Object [
         ("request_id", Json.String id);
         ("type", Json.String "control_request"); ("request", request); ]); id

let send_control_response proc ~request_id response = send proc (Json.Object [
         ("type", Json.String "control_response"); ( "response", Json.Object [
               ("subtype", Json.String "success");
               ("request_id", Json.String request_id); ("response", response); ] ); ])

let send_control_error proc ~request_id message = send proc (Json.Object [
         ("type", Json.String "control_response"); ( "response", Json.Object [
               ("subtype", Json.String "error");
               ("request_id", Json.String request_id); ("error", Json.String message); ] );
       ])

(* session.ts begin/addUser frames. [priority] is "next" for a
   steer added to a running turn. *)
let send_user proc ?priority ~uuid content = send proc (Json.Object ([
          ("type", Json.String "user"); ("uuid", Json.String uuid); ] @ (match priority with
          | Some priority -> [ ("priority", Json.String priority) ] | None -> []) @ [
           ( "message", Json.Object
               [ ("role", Json.String "user"); ("content", content) ] );
           ("parent_tool_use_id", Json.Null);
           ("client_composed", Json.Bool true); ]))

(* The SDK string-prompt user frame (websearch recording): no
   uuid, empty session_id, the query as one text block. *)
let send_user_text proc text = send proc (Json.Object [
      ("type", Json.String "user"); ("session_id", Json.String "");
      ( "message", Json.Object [ ("role", Json.String "user");
            ( "content", Json.Array [ Json.Object [
                    ("type", Json.String "text"); ("text", Json.String text); ]; ] );
          ] );
      ("parent_tool_use_id", Json.Null); ("client_composed", Json.Bool true); ])

let poll_exit proc = if proc.exit_status = None then
    match Unix.waitpid [ Unix.WNOHANG ] proc.pid with | 0, _ -> () | _, status ->
        proc.exit_status <- Some status; proc.ended <- true
    | exception Unix.Unix_error (Unix.ECHILD, _, _) -> proc.ended <- true

let ended proc = poll_exit proc; proc.ended

(* Read one NDJSON frame. [timeout_ms] bounds the wait for the
   next chunk; a frame split across chunks keeps reading. *)
let read_frame proc ~timeout_ms = let deadline = Option.map
      (fun ms -> Unix.gettimeofday () +. (float_of_int ms /. 1000.)) timeout_ms in
  let rec loop () =
    match String.index_opt proc.buffer '\n' with | Some i ->
        let line = String.sub proc.buffer 0 i in proc.buffer <-
          String.sub proc.buffer (i + 1) (String.length proc.buffer - i - 1);
        if String.trim line = "" then loop () else ( match Json.parse line with
          | Ok json -> json | Error _ -> loop ()) | None -> let wait = match deadline with
          | None -> -1. | Some deadline ->
              let remaining = deadline -. Unix.gettimeofday () in
              if remaining <= 0. then raise (Ended "timeout"); remaining in
        let readable, _, _ = Platform.Process.select [ proc.stdout ] [] [] wait in
        if readable = [] then raise (Ended "timeout"); let chunk = Bytes.create 65536 in
        let read =
          try Unix.read proc.stdout chunk 0 65536 with Unix.Unix_error _ -> 0 in
        if read = 0 then begin proc.ended <- true; poll_exit proc;
          let tail = String.trim !(proc.stderr_tail) in raise (Ended
               (if tail = "" then "Claude Code session has stopped"
                else "Claude Code session has stopped: " ^ tail)) end;
        proc.buffer <- proc.buffer ^ Bytes.sub_string chunk 0 read; loop () in loop ()

let field name json = Json.find name json let string_field name json =
  match field name json with Some (Json.String value) -> Some value | _ -> None

let frame_type json = string_field "type" json

let is_control_response_for id json =
  frame_type json = Some "control_response" && match field "response" json with
  | Some response -> string_field "request_id" response = Some id | None -> false

(* Reverse requests from Claude Code: hook_callback and
   mcp_message. The handler answers synchronously or defers by
   returning [None] (a parked tool call); the session layer
   later sends the response itself. *) type reverse_reply = | Reply of Json.t
  | Error_reply of string | Defer

type reverse_handler = Json.t -> reverse_reply

let handle_reverse proc ~on_reverse json =
  match (frame_type json, string_field "request_id" json) with
  | Some "control_request", Some request_id -> ( match on_reverse json with
      | Reply response -> send_control_response proc ~request_id response
      | Error_reply message -> send_control_error proc ~request_id message | Defer -> ())
  | _ -> ()

(* Next inbound frame that is not a reverse request; reverse
   requests are dispatched as they arrive. Queued frames (read
   while awaiting a control response) come first. *)
let rec next_frame proc ~on_reverse ~timeout_ms = match proc.inbox with | frame :: rest ->
      proc.inbox <- rest;
      if frame_type frame = Some "control_request" then begin
        handle_reverse proc ~on_reverse frame;
        next_frame proc ~on_reverse ~timeout_ms end else frame | [] ->
      let frame = read_frame proc ~timeout_ms in
      if frame_type frame = Some "control_request" then begin
        handle_reverse proc ~on_reverse frame;
        next_frame proc ~on_reverse ~timeout_ms end else frame

(* Send a control request and wait for its response, queueing
   every other frame for the turn reader. Returns the inner
   response object; an error subtype raises [Ended]. *)
let control proc ~on_reverse ~timeout_ms request =
  let id = send_control proc request in let deadline = Option.map
      (fun ms -> Unix.gettimeofday () +. (float_of_int ms /. 1000.)) timeout_ms in
  let rec loop () = let remaining = Option.map (fun deadline ->
          max 0 (int_of_float ((deadline -. Unix.gettimeofday ()) *. 1000.))) deadline in
    let frame = read_frame proc ~timeout_ms:remaining in
    if is_control_response_for id frame then match field "response" frame with
      | Some response -> (
          match string_field "subtype" response with | Some "success" ->
              Option.value (field "response" response) ~default:(Json.Object []) | _ ->
              raise (Ended
                   (Option.value (string_field "error" response)
                      ~default:"Claude Code control request failed")))
      | None -> Json.Object []
    else if frame_type frame = Some "control_request" then begin
      handle_reverse proc ~on_reverse frame; loop () end else begin
      proc.inbox <- proc.inbox @ [ frame ]; loop () end in loop ()

let control_subtype subtype fields =
  Json.Object (("subtype", Json.String subtype) :: fields)

(* session.ts controls: set_model, apply_flag_settings
   {effortLevel}, get_context_usage, interrupt. *)
let set_model proc ~on_reverse ?(timeout_ms = 30_000) model = ignore
    (control proc ~on_reverse ~timeout_ms:(Some timeout_ms)
       (control_subtype "set_model" [ ("model", Json.String model) ]))

let set_effort proc ~on_reverse effort = ignore
    (control proc ~on_reverse ~timeout_ms:(Some 30_000)
       (control_subtype "apply_flag_settings" [ ( "settings", Json.Object [ ( "effortLevel",
                    match effort with
                    | Some effort -> Json.String effort | None -> Json.Null ); ] ); ]))

let context_usage proc ~on_reverse ?(timeout_ms = 30_000) () =
  control proc ~on_reverse ~timeout_ms:(Some timeout_ms)
    (control_subtype "get_context_usage"
       [ ("detail", Json.String "summary") ])

let interrupt proc ~on_reverse = ignore
    (control proc ~on_reverse ~timeout_ms:(Some 30_000) (control_subtype "interrupt" []))

(* Close stdin, give the child a moment, then kill. The
   transcript on disk is what a later --resume reads. *) let close proc =
  (try Unix.close proc.stdin with Unix.Unix_error _ -> ());
  let deadline = Unix.gettimeofday () +. 2. in let rec wait () = poll_exit proc;
    if proc.exit_status = None && Unix.gettimeofday () < deadline then begin
      Unix.sleepf 0.02; wait () end in wait ();
  if proc.exit_status = None then begin
    (try Platform.Process.kill proc.pid Platform.Process.Term with Unix.Unix_error _ -> ()); Unix.sleepf 0.2;
    poll_exit proc; if proc.exit_status = None then
      try Platform.Process.kill proc.pid Platform.Process.Kill with Unix.Unix_error _ -> () end;
  (try ignore (Unix.waitpid [] proc.pid) with Unix.Unix_error _ -> ()); proc.ended <- true;
  try Unix.close proc.stdout with Unix.Unix_error _ -> ()
