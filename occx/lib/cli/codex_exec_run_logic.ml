(* exec run logic: prompt resolution, approval warning, human/JSONL
   event rendering decisions, review target, daybreak gating.

   Upstream: codex-rs/exec/src/lib.rs (StdinPromptBehavior,
   read_prompt_from_stdin, prompt_with_stdin_context, resolve_prompt,
   build_review_request, RequestIdSequencer, EXEC_DEFAULT_LOG_FILTER),
   exec/src/approval_warning.rs, exec/src/daybreak.rs,
   exec/src/mcp_log_filter.rs, exec/src/event_processor.rs
   (CodexStatus, ExecOutput last-message rule),
   exec/src/event_processor_with_human_output.rs (renderers,
   config_summary_entries, reasoning_text, blended_total,
   should_print_final_message_* ), exec/src/cli.rs (ResumeArgs --last
   reinterpretation is in codex_cli_parse), exec/src/main.rs
   (codex-exec standalone entry), exec/src/remote.rs +
   exec/src/worktree.rs (decision surface only; transport/worktree
   execution is the app-server/tools tracks').

   Reuse note (ococ): ococ lib/cli.ml has a non-interactive run mode
   but with opencode prompt/flag semantics; per lion's criterion the
   surface is rewritten from upstream.  No ococ code carried.

   Execution layer at the bottom: initial-operation decision,
   finish_turn loop, server-request rejection, prompt decoding,
   output-schema loading, remote/cloud validation and worktree
   fork_source, all against integrator-supplied client callbacks
   (the app-server client body is the appserver track's). *)

let default_analytics_enabled = true

let exec_default_log_filter =
  "error,codex_mcp_startup=warn,opentelemetry_sdk=off,opentelemetry_otlp=off"

(* RequestIdSequencer: integer ids starting at 1. *)
type request_id_sequencer = { mutable next_id : int }

let sequencer () = { next_id = 1 }

let next_request_id s =
  let id = s.next_id in
  s.next_id <- id + 1;
  id

(* ---- prompt / stdin (exec/src/lib.rs) ---- *)

type stdin_prompt_behavior = Required_if_piped | Forced | Optional_append

type stdin_decision =
  | Read_stdin of string option (* stderr notice, if any *)
  | No_stdin
  | Exit_no_prompt of string (* stderr message, exit 1 *)

let stdin_decision behavior ~stdin_is_terminal =
  match behavior with
  | Required_if_piped when stdin_is_terminal ->
      Exit_no_prompt
        "No prompt provided. Either specify one as an argument or pipe the \
         prompt into stdin."
  | Required_if_piped -> Read_stdin (Some "Reading prompt from stdin...")
  | Forced -> Read_stdin None
  | Optional_append when stdin_is_terminal -> No_stdin
  | Optional_append ->
      Read_stdin
        (Some "Reading additional input from stdin. Close stdin to start the turn.")

(* Empty stdin: OptionalAppend yields None; required modes exit 1. *)
let stdin_content_decision behavior content =
  let trimmed_empty =
    let rec all_ws i =
      i >= String.length content
      || (match content.[i] with ' ' | '\t' | '\n' | '\r' -> all_ws (i + 1)
          | _ -> false)
    in
    all_ws 0
  in
  if not trimmed_empty then `Prompt content
  else
    match behavior with
    | Optional_append -> `None
    | Required_if_piped | Forced -> `Exit "No prompt provided via stdin."

let failed_read_prompt_error e = "Failed to read prompt from stdin: " ^ e

let prompt_with_stdin_context prompt stdin_text =
  let combined = prompt ^ "\n\n<stdin>\n" ^ stdin_text in
  let combined =
    if stdin_text <> "" && stdin_text.[String.length stdin_text - 1] = '\n'
    then combined
    else combined ^ "\n"
  in
  combined ^ "</stdin>"

(* resolve_prompt / resolve_prompt_with_stdin_context decision:
   "-" forces stdin; a real prompt appends piped stdin as context. *)
type prompt_source = Arg_prompt of string | Stdin of stdin_prompt_behavior

let prompt_source = function
  | Some p when p <> "-" -> Arg_prompt p
  | Some _ -> Stdin Forced
  | None -> Stdin Required_if_piped

(* ---- review target (build_review_request) ---- *)

type review_target =
  | Uncommitted_changes
  | Base_branch of string
  | Commit of { sha : string; title : string option }
  | Custom of string

let build_review_target ~uncommitted ~base ~commit ~title ~prompt =
  if uncommitted then Ok Uncommitted_changes
  else
    match base with
    | Some branch -> Ok (Base_branch branch)
    | None -> (
        match commit with
        | Some sha -> Ok (Commit { sha; title })
        | None -> (
            match prompt with
            | Some p ->
                let p = String.trim p in
                if p = "" then Error "Review prompt cannot be empty"
                else Ok (Custom p)
            | None ->
                Error
                  "Specify --uncommitted, --base, --commit, or provide custom \
                   review instructions"))

(* ---- approval warning (approval_warning.rs) ---- *)

(* policy: "never" | "unless-trusted" (untrusted) | other;
   reviewer: "user" | "auto-review".  Returns stderr lines. *)
let human_approval_warning ~policy ~reviewer ~flags_supported =
  if reviewer <> "user" || policy = "never" then []
  else
    let first =
      "WARNING: This thread is configured to ask a human for approval. \
       `codex exec` runs non-interactively and immediately rejects approval \
       requests it receives.\n\
       - To review requests yourself, run this turn from the TUI."
    in
    if flags_supported && policy <> "unless-trusted" then
      [
        first;
        "- To change the thread's saved reviewer, pass \
         `--approvals-reviewer auto-review` to `codex exec resume`.\n\
         - To disable approval prompts for this and future turns, pass \
         `--config 'approval_policy=\"never\"'` to `codex exec resume`.";
      ]
    else [ first ]

(* ---- mcp log filter (mcp_log_filter.rs) ---- *)

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

(* True when the tracing event is a redundant HTTP MCP worker failure
   to suppress from default exec stderr. *)
let mcp_worker_event_suppressed ~target ~message =
  if target <> "rmcp::transport::worker" then false
  else
    let prefix = "worker quit with fatal: Transport channel closed, when " in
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

(* ---- event processor core (event_processor.rs) ---- *)

type codex_status = Running | Initiate_shutdown

let last_message_warning path =
  "Warning: no last agent message; wrote empty content to " ^ path

let last_message_write_error path =
  Printf.sprintf "Failed to write last message file %S" path

(* ---- human output (event_processor_with_human_output.rs) ---- *)

(* config_summary_entries order; reasoning rows only for Responses. *)
let config_summary_entries ~workdir ~model ~provider ~approval ~sandbox
    ~wire_api_responses ~reasoning_effort ~reasoning_summary ~session_id =
  [
    ("workdir", workdir);
    ("model", model);
    ("provider", provider);
    ("approval", approval);
    ("sandbox", sandbox);
  ]
  @ (if wire_api_responses then
       [
         ("reasoning effort", Option.value reasoning_effort ~default:"none");
         ( "reasoning summaries",
           Option.value reasoning_summary ~default:"none" );
       ]
     else [])
  @ [ ("session id", session_id) ]

let reasoning_text ~summary ~content ~show_raw_agent_reasoning =
  let entries =
    if show_raw_agent_reasoning && content <> [] then content else summary
  in
  match entries with [] -> None | _ -> Some (String.concat "\n" entries)

let blended_total ~input_tokens ~cached_input_tokens ~output_tokens =
  let cached = max cached_input_tokens 0 in
  let non_cached = max (input_tokens - cached) 0 in
  max (non_cached + max output_tokens 0) 0

let should_print_final_message_to_stdout ~final_message ~stdout_is_terminal
    ~stderr_is_terminal =
  final_message <> None && not (stdout_is_terminal && stderr_is_terminal)

let should_print_final_message_to_tty ~final_message ~final_message_rendered
    ~stdout_is_terminal ~stderr_is_terminal =
  final_message <> None && (not final_message_rendered) && stdout_is_terminal
  && stderr_is_terminal

(* Item renderers, plain-text form (ANSI styles upstream: exec/codex
   italic magenta, labels bold; integrator applies styling). *)
let render_turn_error message = "ERROR: " ^ message
let render_command_started ~command ~cwd = "exec\n" ^ command ^ " in " ^ cwd

let render_mcp_started ~server ~tool =
  Printf.sprintf "mcp: %s/%s started" server tool

let render_web_search query = "web search: " ^ query
let render_file_change_started = "apply patch"
let render_agent_message text = "codex\n" ^ text

let render_command_completed ~status ~exit_code ~duration_ms =
  let duration_suffix =
    match duration_ms with
    | Some ms -> Printf.sprintf " in %dms" ms
    | None -> ""
  in
  match status with
  | "completed" -> " succeeded" ^ duration_suffix ^ ":"
  | "failed" ->
      Printf.sprintf " exited %d%s:" (Option.value exit_code ~default:1)
        duration_suffix
  | "declined" -> " declined" ^ duration_suffix ^ ":"
  | _ -> " in progress" ^ duration_suffix ^ ":"

(* ---- daybreak (daybreak.rs) ---- *)

let daybreak_provider_error =
  "Daybreak requires a model provider with Cyber access program support"

let daybreak_account_error =
  "Daybreak requires a signed-in ChatGPT account or an OpenAI API key"

let daybreak_unavailable_error model =
  Printf.sprintf
    "Daybreak is unavailable for model %s; turn it off or choose a compatible \
     model"
    model

let daybreak_account_unknown_error e =
  "Daybreak account availability could not be determined: " ^ e

(* ---- remote / worktree decision surface ---- *)

(* worktree.rs fork_source error when the fork source is not found. *)
let fork_session_not_found session_id = "Session not found: " ^ session_id

(* exec/src/lib.rs lagged-event warning (broadcast receiver lag). *)
let lagged_event_warning skipped =
  Printf.sprintf "in-process app-server event stream lagged; dropped %d events"
    skipped

(* print_config_summary / print_thread_started / tokens-used lines. *)
let config_summary_header version = "OpenAI Codex v" ^ version ^ "\n--------"
let config_summary_separator = "--------"
let config_summary_user prompt = "user\n" ^ prompt
let thread_started_line thread_id = "thread id: " ^ thread_id

let format_with_separators n =
  let s = string_of_int (abs n) in
  let len = String.length s in
  let buf = Buffer.create (len + (len / 3)) in
  if n < 0 then Buffer.add_char buf '-';
  String.iteri
    (fun i c ->
      if i > 0 && (len - i) mod 3 = 0 then Buffer.add_char buf ',';
      Buffer.add_char buf c)
    s;
  Buffer.contents buf

let tokens_used_line total =
  "tokens used\n" ^ format_with_separators total

(* ---- execution layer: initial operation, turn loop, server-request
   rejection, remote/cloud validation, worktree fork source
   (exec/src/lib.rs run_exec_session / finish_turn /
   handle_server_request, exec/src/remote.rs, exec/src/worktree.rs).
   The app-server client itself is the appserver track's; the
   integrator supplies it as callbacks, this module owns the exec-side
   state machine, ordering and wording. ---- *)

type user_input_item =
  | Input_text of string
  | Input_local_image of string (* path *)

type initial_operation =
  | Fork_only
  | User_turn of {
      items : user_input_item list;
      output_schema : Codex_exec_events.json_value option;
    }
  | Review of review_target

(* run_exec_session command match: review / resume / fork / plain,
   incl. the fork-without-prompt guards and resume --last prompt
   reinterpretation.  [resolve_prompt] is stdin resolution above. *)
type resume_command = {
  session_id : string option;
  last : bool;
  resume_prompt : string option;
  resume_images : string list;
}

type fork_command = { fork_prompt : string option; fork_images : string list }

let initial_operation ~command ~prompt ~images ~output_schema
    ~last_message_file ~ephemeral ~resolve_prompt =
  let items prompt_text imgs =
    List.map (fun path -> Input_local_image path) imgs
    @ [ Input_text prompt_text ]
  in
  match command with
  | `Review target -> Ok (Review target, None)
  | `Resume ({ session_id; last; resume_prompt; resume_images } : resume_command) ->
      let prompt_arg =
        match resume_prompt with
        | Some _ as p -> p
        | None -> if last then session_id else prompt
      in
      let prompt_text = resolve_prompt prompt_arg in
      Ok
        ( User_turn
            { items = items prompt_text (images @ resume_images); output_schema },
          Some prompt_text )
  | `Fork ({ fork_prompt; fork_images } : fork_command) -> (
      match (match fork_prompt with Some _ as p -> p | None -> prompt) with
      | Some prompt_arg ->
          let prompt_text = resolve_prompt (Some prompt_arg) in
          Ok
            ( User_turn
                {
                  items = items prompt_text (images @ fork_images);
                  output_schema;
                },
              Some prompt_text )
      | None ->
          if images <> [] || fork_images <> [] then
            Error "Forking with images requires a prompt"
          else if output_schema <> None || last_message_file <> None then
            Error "Forking with output options requires a prompt"
          else if ephemeral then Error "Ephemeral forks require a prompt"
          else Ok (Fork_only, Some ""))
  | `Plain ->
      let prompt_text = resolve_prompt prompt in
      Ok
        ( User_turn { items = items prompt_text images; output_schema },
          Some prompt_text )

(* Daybreak gate in run_exec_session. *)
let daybreak_oss_guard ~daybreak_enabled ~is_review ~oss ~is_resume_or_fork =
  if daybreak_enabled && (not is_review) && oss && not is_resume_or_fork then
    Error "Daybreak requires the OpenAI model provider"
  else Ok ()

let oss_provider_missing_error = "OSS provider not set but oss flag was used"
let oss_setup_failed_error e = "OSS setup failed: " ^ e

(* GoalUpdates (lib.rs): goal notifications can overtake turn
   boundaries; pending per-turn status is applied on completion. *)
type goal_updates = {
  mutable goal_active : bool;
  mutable last_completed : string option;
  mutable pending : (string * bool) list;
}

let goal_updates () = { goal_active = false; last_completed = None; pending = [] }

let goal_update g ~turn_id ~active =
  match turn_id with
  | Some id when g.last_completed = Some id -> g.goal_active <- active
  | Some id -> g.pending <- (id, active) :: List.remove_assoc id g.pending
  | None ->
      g.goal_active <- active;
      g.pending <- []

let goal_complete_turn g turn_id =
  g.last_completed <- Some turn_id;
  match List.assoc_opt turn_id g.pending with
  | Some active ->
      g.goal_active <- active;
      g.pending <- List.remove_assoc turn_id g.pending
  | None -> ()

(* should_process_notification filter (lib.rs), by method name +
   thread/turn scoping.  Exact upstream table: only the named
   notifications pass, turn-scoped ones must match both ids,
   hook notifications accept a missing turn id, and a cloud
   turn/started is admitted once (the seen flag flips on the
   first admitted start).  Everything else is dropped. *)
let should_process_notification ~method_ ~thread_id ~turn_id
    ~notification_thread_id ~notification_turn_id
    ?(cloud_turn_started = None) () =
  let same_thread = notification_thread_id = Some thread_id in
  let same_turn = notification_turn_id = Some turn_id in
  match method_ with
  | "configWarning" | "deprecationNotice" -> true
  | "warning" ->
      notification_thread_id = None || notification_thread_id = Some thread_id
  | "hook/started" | "hook/completed" ->
      same_thread && (notification_turn_id = None || same_turn)
  | "turn/started" ->
      same_thread && same_turn
      &&
      (match cloud_turn_started with
      | None -> true
      | Some seen ->
          let was = !seen in
          seen := true;
          not was)
  | "modelProvider/authRecoveryStarted" | "modelProvider/authRecoveryCompleted"
  | "error" | "item/completed"
  | "item/started" | "rawResponseItem/completed" | "item/mcpToolCall/progress"
  | "model/rerouted" | "model/verification" | "thread/tokenUsage/updated"
  | "turn/completed" | "turn/diff/updated" | "turn/plan/updated" ->
      same_thread && same_turn
  | _ -> false

(* handle_server_request rejection table (lib.rs): exec mode never
   answers approvals interactively; MCP elicitation is cancelled. *)
type server_request_decision = Cancel_elicitation | Reject_with of string

let server_request_decision ~method_ ~thread_id =
  let unsupported what =
    Reject_with
      (Printf.sprintf "%s is not supported in exec mode for thread `%s`" what
         thread_id)
  in
  match method_ with
  | "mcpServer/elicitation/request" -> Cancel_elicitation
  | "item/commandExecution/requestApproval" ->
      unsupported "command execution approval"
  | "item/fileChange/requestApproval" -> unsupported "file change approval"
  | "item/tool/requestUserInput" -> unsupported "request_user_input"
  | "item/tool/call" -> unsupported "dynamic tool calls"
  | "account/chatgptAuthTokens/refresh" ->
      Reject_with "chatgpt auth token refresh is not supported in exec mode"
  | "attestation/generate" ->
      Reject_with "attestation generation is not supported in exec mode"
  | "applyPatchApproval" -> unsupported "apply_patch approval"
  | "execCommandApproval" -> unsupported "exec command approval"
  | "item/permissions/requestApproval" -> unsupported "permissions approval"
  | other ->
      Reject_with
        (Printf.sprintf "%s is not supported in exec mode for thread `%s`"
           other thread_id)

let resolve_server_request_error ~method_ e =
  Printf.sprintf "failed to resolve `%s` server request: %s" method_ e

let reject_server_request_error ~method_ e =
  Printf.sprintf "failed to reject `%s` server request: %s" method_ e

let canceled_elicitation_encode_error e =
  "failed to encode mcp elicitation response: " ^ e

(* finish_turn loop (lib.rs), client/processor as callbacks.
   Events arrive already classified by the integrator's client;
   this loop owns error_seen, interrupt handling (untargeted for
   in-process, targeted for cloud/remote), goal-turn deadline and
   the final shutdown request.  Exit status: error_seen -> 1. *)
type turn_event =
  | Turn_notification of string
  | Turn_server_request of string
  | Turn_completed_event of { turn_id : string; failed : bool }
  | Turn_goal_update of { turn_id : string option; active : bool }
  | Turn_lagged of int
  | Turn_interrupt
  | Turn_goal_deadline
  | Turn_stream_closed

type turn_client = {
  next_event : unit -> turn_event;
  send_interrupt : thread_id:string -> turn_id:string -> (unit, string) result;
  send_shutdown : thread_id:string -> (unit, string) result;
  process_notification : string -> unit;
  process_warning : string -> unit;
  resolve_request : string -> server_request_decision -> unit;
}

let finish_turn ~client ~thread_id ~turn_id ~follow_goals ~client_kind =
  let goal = goal_updates () in
  let error_seen = ref false in
  let task_id = ref turn_id in
  let rec loop () =
    match client.next_event () with
    | Turn_interrupt ->
        if follow_goals then error_seen := true;
        let interrupt_turn_id =
          match client_kind with
          | `In_process -> ""
          | `Cloud | `Remote -> !task_id
        in
        (match client.send_interrupt ~thread_id ~turn_id:interrupt_turn_id with
        | Ok () -> ()
        | Error err -> client.process_warning ("turn/interrupt failed: " ^ err));
        loop ()
    | Turn_goal_deadline ->
        client.process_warning
          "Timed out waiting for the next goal turn to start.";
        error_seen := true
    | Turn_lagged skipped ->
        client.process_warning (lagged_event_warning skipped);
        loop ()
    | Turn_notification method_ ->
        client.process_notification method_;
        loop ()
    | Turn_server_request method_ ->
        client.resolve_request method_
          (server_request_decision ~method_ ~thread_id);
        loop ()
    | Turn_goal_update { turn_id = gid; active } ->
        goal_update goal ~turn_id:gid ~active;
        loop ()
    | Turn_completed_event { turn_id = done_id; failed } ->
        if failed then error_seen := true;
        goal_complete_turn goal done_id;
        if follow_goals && goal.goal_active then (
          task_id := done_id;
          loop ())
    | Turn_stream_closed -> ()
  in
  loop ();
  (match client.send_shutdown ~thread_id with
  | Ok () -> ()
  | Error err -> client.process_warning err);
  if !error_seen then 1 else 0

(* ---- prompt decoding (decode_prompt_bytes / decode_utf16) ---- *)

type prompt_decode_error =
  | Invalid_utf8 of int
  | Invalid_utf16 of string
  | Unsupported_bom of string

let prompt_decode_error_message = function
  | Invalid_utf8 valid_up_to ->
      Printf.sprintf
        "input is not valid UTF-8 (invalid byte at offset %d). Convert it to \
         UTF-8 and retry (e.g., `iconv -f <ENC> -t UTF-8 prompt.txt`)."
        valid_up_to
  | Invalid_utf16 encoding ->
      Printf.sprintf
        "input looked like %s but could not be decoded. Convert it to UTF-8 \
         and retry."
        encoding
  | Unsupported_bom encoding ->
      Printf.sprintf "input appears to be %s. Convert it to UTF-8 and retry."
        encoding

let utf8_valid_up_to s =
  let n = String.length s in
  let cont i = i < n && Char.code s.[i] land 0xC0 = 0x80 in
  let rec go i =
    if i >= n then None
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1)
      else if c >= 0xC2 && c <= 0xDF then
        if cont (i + 1) then go (i + 2) else Some i
      else if c >= 0xE0 && c <= 0xEF then
        if cont (i + 1) && cont (i + 2) then go (i + 3) else Some i
      else if c >= 0xF0 && c <= 0xF4 then
        if cont (i + 1) && cont (i + 2) && cont (i + 3) then go (i + 4)
        else Some i
      else Some i
  in
  go 0

let decode_utf16_bytes input ~encoding ~little_endian =
  let n = String.length input in
  if n mod 2 <> 0 then Error (Invalid_utf16 encoding)
  else
    let unit_at i =
      let a = Char.code input.[i] and b = Char.code input.[i + 1] in
      if little_endian then a lor (b lsl 8) else (a lsl 8) lor b
    in
    let buf = Buffer.create n in
    let add_utf8 cp =
      if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
      else if cp < 0x800 then (
        Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))
      else if cp < 0x10000 then (
        Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
        Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))
      else (
        Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
        Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
        Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))
    in
    let rec go i =
      if i >= n then Ok (Buffer.contents buf)
      else
        let u = unit_at i in
        if u >= 0xD800 && u <= 0xDBFF then
          if i + 4 <= n then
            let lo = unit_at (i + 2) in
            if lo >= 0xDC00 && lo <= 0xDFFF then (
              add_utf8 (0x10000 + ((u - 0xD800) lsl 10) + (lo - 0xDC00));
              go (i + 4))
            else Error (Invalid_utf16 encoding)
          else Error (Invalid_utf16 encoding)
        else if u >= 0xDC00 && u <= 0xDFFF then Error (Invalid_utf16 encoding)
        else (
          add_utf8 u;
          go (i + 2))
    in
    go 0

let decode_prompt_bytes input =
  let starts_of s bytes =
    let m = String.length bytes in
    String.length s >= m && String.sub s 0 m = bytes
  in
  let strip_of s bytes =
    String.sub s (String.length bytes) (String.length s - String.length bytes)
  in
  let input =
    if starts_of input "\xEF\xBB\xBF" then strip_of input "\xEF\xBB\xBF"
    else input
  in
  if starts_of input "\xFF\xFE\x00\x00" then Error (Unsupported_bom "UTF-32LE")
  else if starts_of input "\x00\x00\xFE\xFF" then
    Error (Unsupported_bom "UTF-32BE")
  else if starts_of input "\xFF\xFE" then
    decode_utf16_bytes (strip_of input "\xFF\xFE") ~encoding:"UTF-16LE"
      ~little_endian:true
  else if starts_of input "\xFE\xFF" then
    decode_utf16_bytes (strip_of input "\xFE\xFF") ~encoding:"UTF-16BE"
      ~little_endian:false
  else
    match utf8_valid_up_to input with
    | None -> Ok input
    | Some valid_up_to -> Error (Invalid_utf8 valid_up_to)

(* load_output_schema: read + JSON-parse, fatal wording upstream. *)
let load_output_schema = function
  | None -> Ok None
  | Some path -> (
      match
        let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
        Fun.protect
          ~finally:(fun () -> Unix.close fd)
          (fun () ->
            let buf = Buffer.create 4096 in
            let chunk = Bytes.create 4096 in
            let rec loop () =
              match Unix.read fd chunk 0 4096 with
              | 0 -> Buffer.contents buf
              | n ->
                  Buffer.add_subbytes buf chunk 0 n;
                  loop ()
            in
            loop ())
      with
      | exception Unix.Unix_error (err, _, _) ->
          (* Rust io::Error Display: "<strerror> (os error <errno>)". *)
          let errno =
            match err with
            | Unix.ENOENT -> 2
            | Unix.EACCES -> 13
            | Unix.EISDIR -> 21
            | Unix.ENOTDIR -> 20
            | _ -> 1
          in
          Error
            (Printf.sprintf "Failed to read output schema file %s: %s (os error %d)"
               path
               (String.capitalize_ascii (Unix.error_message err))
               errno)
      | contents -> (
          match Codex_exec_events.json_value_of_string contents with
          | Ok value -> Ok (Some value)
          | Error err ->
              Error
                (Printf.sprintf "Output schema file %s is not valid JSON: %s"
                   path err)))

(* ---- remote.rs / cloud validation + prepare ---- *)

let remote_unsupported_error =
  "--remote supports prompt, resume by UUID, model, reasoning effort, and \
   output options; configure other agent settings on the server"

type remote_flags = {
  trust : bool;
  ignore_user_config : bool;
  ignore_rules : bool;
  strict_config : bool;
  ephemeral : bool;
  has_thread_source : bool;
  has_cyber_access_program : bool;
  has_output_schema : bool;
  has_images : bool;
  oss : bool;
  has_oss_provider : bool;
  has_profile_v2 : bool;
  has_sandbox_mode : bool;
  auto_review : bool;
  dangerously_bypass : bool;
  bypass_hook_trust : bool;
  has_cwd : bool;
  worktree : bool;
  has_add_dir : bool;
}

let validate_remote_flags f =
  if
    f.trust || f.ignore_user_config || f.ignore_rules || f.strict_config
    || f.ephemeral || f.has_thread_source || f.has_cyber_access_program
    || f.has_output_schema || f.has_images || f.oss || f.has_oss_provider
    || f.has_profile_v2 || f.has_sandbox_mode || f.auto_review
    || f.dangerously_bypass || f.bypass_hook_trust || f.has_cwd || f.worktree
    || f.has_add_dir
  then Error remote_unsupported_error
  else Ok ()

(* remote -c overrides: only model / model_reasoning_effort;
   --model wins over -c model=... *)
let remote_model_effort ~cli_model overrides =
  let rec go model effort = function
    | [] ->
        Ok ((match cli_model with Some _ as m -> m | None -> model), effort)
    | ("model", value) :: rest -> go (Some value) effort rest
    | ("model_reasoning_effort", value) :: rest -> go model (Some value) rest
    | (key, _) :: _ ->
        Error
          (Printf.sprintf
             "--remote does not support config override `%s`; configure it on \
              the server"
             key)
  in
  go None None overrides

let remote_invalid_model_override = "invalid model override: expected a string"
let remote_invalid_effort_override = "invalid model_reasoning_effort override"

let validate_cloud ~cloud_enabled ~has_remote ~trust ~ephemeral ~ignore_rules
    ~has_thread_source ~has_cyber_access_program ~has_output_schema ~command =
  if not cloud_enabled then Ok ()
  else if has_remote then Error "--cloud cannot be combined with --remote"
  else if
    trust || ephemeral || ignore_rules || has_thread_source
    || has_cyber_access_program || has_output_schema
  then
    Error
      "--cloud does not support --trust, --ephemeral, --ignore-rules, \
       --thread-source, --cyber-access-program or --output-schema"
  else if command = `Fork || command = `Review then
    Error "Cloud does not support exec fork or review"
  else Ok ()

let is_uuid s =
  let n = String.length s in
  n = 36
  && List.for_all (fun i -> s.[i] = '-') [ 8; 13; 18; 23 ]
  &&
  let hex c =
    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')
  in
  let rec go i = i >= n || ((s.[i] = '-' || hex s.[i]) && go (i + 1)) in
  go 0

type remote_resume = {
  remote_session_id : string option;
  remote_last : bool;
  remote_all : bool;
  remote_resume_prompt : string option;
}

(* remote prepare: session id + prompt selection. *)
let remote_prepare ~command ~prompt =
  match command with
  | `Plain -> Ok (None, prompt)
  | `Resume
      ({ remote_session_id; remote_last; remote_all; remote_resume_prompt } :
        remote_resume) ->
      if remote_last || remote_all then
        Error "remote resume requires a thread UUID"
      else
        (match remote_session_id with
        | Some id when is_uuid id ->
            Ok
              ( Some id,
                match remote_resume_prompt with
                | Some _ as p -> p
                | None -> prompt )
        | _ -> Error "remote resume requires a thread UUID")
  | `Fork | `Review -> Error "--remote supports exec and exec resume"

let cloud_image_limit_bytes = 4 * 1024 * 1024
let cloud_images_too_large_error = "Cloud image attachments exceed 4 MiB"
let remote_active_turn_error = "remote thread already has an active turn"

let cloud_check_before_retry ~thread_id ~message_id =
  Printf.sprintf "Check Cloud thread %s (message %s) before retrying submission"
    thread_id message_id

let exec_client_name = "codex_exec"
let remote_turn_trigger = "exec"

(* ---- worktree.rs fork_source: resolve name/ID through a temporary
   client that never starts a thread; returns source cwd and the
   canonical thread id.  Lookup/read/shutdown are integrator
   callbacks against the appserver track. ---- *)

let fork_source ~session_id ~resolve_thread_id ~read_latest_cwd ~shutdown =
  let result =
    match resolve_thread_id session_id with
    | Error e -> Error e
    | Ok None -> Error (fork_session_not_found session_id)
    | Ok (Some thread_id) -> (
        match read_latest_cwd thread_id with
        | Ok cwd -> Ok (thread_id, cwd)
        | Error e -> Error e)
  in
  let shutdown_result = shutdown () in
  match (result, shutdown_result) with
  | Ok value, Ok () -> Ok value
  | Error e, _ -> Error e
  | Ok _, Error e -> Error e

(* ---- human-output processor state (event_processor_with_
   human_output.rs) + terminal sanitizer (utils/cli
   terminal_text.rs) + permission summary (utils/sandbox-summary)
   + jsonl final-message state (event_processor_with_jsonl_
   output.rs).  Rendering returns plain stderr lines; ANSI
   styling is the integrator's, as with the renderers above. ---- *)

(* Strip CSI formatting, OSC 8 hyperlink markup, and controls
   except tabs and newlines.  C1 controls arrive UTF-8 encoded
   (0xC2 0x9B / 0xC2 0x9D / 0xC2 0x9C). *)
let sanitize_terminal_text text =
  (* Same unit algorithm as the utils/cli copy
     (Codex_cli_utils_options.sanitize_terminal_text): decode
     UTF-8 units (invalid bytes are single units, never
     swallowing following ASCII), then strip CSI / OSC 8 /
     lone controls except tab and newline. *)
  let n = String.length text in
  let units =
    let rec go i acc =
      if i >= n then List.rev acc
      else
        let b = Char.code text.[i] in
        let cont j =
          j < n
          && Char.code text.[j] >= 0x80
          && Char.code text.[j] <= 0xBF
        in
        let len, cp =
          if b < 0x80 then (1, b)
          else if b >= 0xC2 && b <= 0xDF && cont (i + 1) then
            (2, ((b land 0x1F) lsl 6) lor (Char.code text.[i + 1] land 0x3F))
          else if b >= 0xE0 && b <= 0xEF && cont (i + 1) && cont (i + 2)
          then
            ( 3,
              ((b land 0x0F) lsl 12)
              lor ((Char.code text.[i + 1] land 0x3F) lsl 6)
              lor (Char.code text.[i + 2] land 0x3F) )
          else if
            b >= 0xF0 && b <= 0xF4 && cont (i + 1) && cont (i + 2)
            && cont (i + 3)
          then
            ( 4,
              ((b land 0x07) lsl 18)
              lor ((Char.code text.[i + 1] land 0x3F) lsl 12)
              lor ((Char.code text.[i + 2] land 0x3F) lsl 6)
              lor (Char.code text.[i + 3] land 0x3F) )
          else (1, b)
        in
        go (i + len) ((cp, String.sub text i len) :: acc)
    in
    Array.of_list (go 0 [])
  in
  let m = Array.length units in
  let buf = Buffer.create n in
  let i = ref 0 in
  while !i < m do
    let cp, raw = units.(!i) in
    let is_control = cp < 0x20 || (cp >= 0x7F && cp <= 0x9F) in
    if (not is_control) || cp = 0x0A || cp = 0x09 then (
      Buffer.add_string buf raw;
      incr i)
    else if
      (cp = 0x1B && !i + 1 < m && fst units.(!i + 1) = 0x5B) || cp = 0x9B
    then (
      i := !i + if cp = 0x1B then 2 else 1;
      while
        !i < m
        &&
        let c = fst units.(!i) in
        not (c >= 0x40 && c <= 0x7E)
      do
        incr i
      done;
      if !i < m then incr i)
    else if
      (cp = 0x1B && !i + 3 < m
       && fst units.(!i + 1) = 0x5D
       && fst units.(!i + 2) = 0x38
       && fst units.(!i + 3) = 0x3B)
      || (cp = 0x9D && !i + 2 < m
          && fst units.(!i + 1) = 0x38
          && fst units.(!i + 2) = 0x3B)
    then (
      i := !i + if cp = 0x1B then 4 else 3;
      let closed = ref false in
      while !i < m && not !closed do
        let c = fst units.(!i) in
        if c = 0x07 || c = 0x9C then (
          incr i;
          closed := true)
        else if c = 0x1B && !i + 1 < m && fst units.(!i + 1) = 0x5C then (
          i := !i + 2;
          closed := true)
        else incr i
      done)
    else incr i
  done;
  Buffer.contents buf

type turn_item_text =
  | Turn_agent_message of string
  | Turn_plan of string
  | Turn_other_item

(* Latest agent message wins; otherwise the latest plan. *)
let final_message_from_turn_items items =
  let rec latest pick = function
    | [] -> None
    | item :: rest -> (
        match pick item with Some _ as hit -> hit | None -> latest pick rest)
  in
  let rev = List.rev items in
  match
    latest (function Turn_agent_message t -> Some t | _ -> None) rev
  with
  | Some _ as hit -> hit
  | None -> latest (function Turn_plan t -> Some t | _ -> None) rev

type human_processor = {
  mutable hp_final_message : string option;
  mutable hp_final_message_rendered : bool;
  mutable hp_emit_final_on_shutdown : bool;
  mutable hp_last_turn_diff : string;
  mutable hp_running_mcp : (string * (string * string)) list;
}

let human_processor () =
  {
    hp_final_message = None;
    hp_final_message_rendered = false;
    hp_emit_final_on_shutdown = false;
    hp_last_turn_diff = "";
    hp_running_mcp = [];
  }

let trim_is_empty s = String.trim s = ""

(* ItemStarted McpToolCall: label + empty last-progress slot. *)
let human_mcp_started p ~item_id ~server ~tool =
  let label = server ^ "/" ^ tool in
  p.hp_running_mcp <-
    (item_id, (label, "")) :: List.remove_assoc item_id p.hp_running_mcp;
  [ render_mcp_started ~server ~tool ]

(* McpToolCallProgress: sanitized, newline/tab flattened,
   printed only for active calls when changed and non-blank. *)
let human_mcp_progress p ~item_id ~message =
  let message =
    String.map
      (fun c -> if c = '\n' || c = '\t' then ' ' else c)
      (sanitize_terminal_text message)
  in
  match List.assoc_opt item_id p.hp_running_mcp with
  | Some (label, last) when (not (trim_is_empty message)) && last <> message ->
      p.hp_running_mcp <-
        (item_id, (label, message)) :: List.remove_assoc item_id p.hp_running_mcp;
      [ "mcp: " ^ label ^ " " ^ message ]
  | _ -> []

(* ItemCompleted AgentMessage renders and becomes final. *)
let human_agent_message_completed p text =
  p.hp_final_message <- Some text;
  p.hp_final_message_rendered <- true;
  [ render_agent_message text ]

type turn_status = Turn_in_progress | Turn_completed | Turn_failed | Turn_interrupted

(* TurnCompleted notification.  Completed recovers/overwrites
   the final message from turn items (rendered only when it is
   the already-rendered text) and arms shutdown emission;
   failed/interrupted clear it and disarm. *)
let human_turn_completed p ~status ~items ~error =
  match status with
  | Turn_in_progress -> (Running, [])
  | Turn_completed ->
      let rendered_message =
        if p.hp_final_message_rendered then p.hp_final_message else None
      in
      (match final_message_from_turn_items items with
      | Some final ->
          p.hp_final_message_rendered <- rendered_message = Some final;
          p.hp_final_message <- Some final
      | None -> ());
      p.hp_emit_final_on_shutdown <- true;
      (Initiate_shutdown, [])
  | Turn_failed ->
      p.hp_final_message <- None;
      p.hp_final_message_rendered <- false;
      p.hp_emit_final_on_shutdown <- false;
      ( Initiate_shutdown,
        match error with Some e -> [ render_turn_error e ] | None -> [] )
  | Turn_interrupted ->
      p.hp_final_message <- None;
      p.hp_final_message_rendered <- false;
      p.hp_emit_final_on_shutdown <- false;
      (Initiate_shutdown, [ "turn interrupted" ])

(* TurnDiffUpdated: render only changes; empty updates are
   remembered so a restored diff renders again. *)
let human_turn_diff p diff =
  let lines =
    if diff <> p.hp_last_turn_diff && not (trim_is_empty diff) then [ diff ]
    else []
  in
  p.hp_last_turn_diff <- diff;
  lines

(* TurnStarted: a recovered-but-unrendered message prints now
   (continuation skips shutdown); per-turn state resets. *)
let human_turn_started p =
  let lines =
    match p.hp_final_message with
    | Some message when not p.hp_final_message_rendered ->
        [ render_agent_message message ]
    | _ -> []
  in
  p.hp_final_message <- None;
  p.hp_final_message_rendered <- false;
  p.hp_running_mcp <- [];
  p.hp_last_turn_diff <- "";
  lines

(* Permission-profile summary (utils/sandbox-summary), over
   classified entries.  Access: can_write for Write; path kinds
   mirror FileSystemPath (plain / special / glob). *)
type summary_access = Summary_read | Summary_write | Summary_deny

type summary_path =
  | Summary_plain_path of string
  | Summary_project_roots of string option (* subpath *)
  | Summary_root
  | Summary_tmpdir
  | Summary_slash_tmp
  | Summary_minimal_or_unknown
  | Summary_glob

type permission_profile_summary_input =
  | Profile_disabled
  | Profile_external of { network_enabled : bool }
  | Profile_managed of {
      entries : (summary_path * summary_access) list;
      network_enabled : bool;
      full_disk_write : bool;
    }

let summarize_permission_profile profile ~cwd ~workspace_roots =
  let network_suffix enabled =
    if enabled then " (network access enabled)" else ""
  in
  match profile with
  | Profile_disabled -> "danger-full-access"
  | Profile_external { network_enabled } ->
      "external-sandbox" ^ network_suffix network_enabled
  | Profile_managed { entries; network_enabled; full_disk_write } ->
      if full_disk_write then
        if network_enabled then "danger-full-access" else "external-sandbox"
      else
        let workspace_writable = ref false in
        let other_writes = ref false in
        let tmpdir_writable = ref false in
        let slash_tmp_writable = ref false in
        List.iter
          (fun (path, access) ->
            if access = Summary_write then
              match path with
              | Summary_plain_path p ->
                  if p = cwd then workspace_writable := true
                  else other_writes := true
              | Summary_project_roots None -> workspace_writable := true
              | Summary_project_roots (Some _) -> other_writes := true
              | Summary_root -> other_writes := true
              | Summary_tmpdir -> tmpdir_writable := true
              | Summary_slash_tmp -> slash_tmp_writable := true
              | Summary_minimal_or_unknown | Summary_glob -> ())
          entries;
        (* can_write_path over classified entries: a plain write
           entry covering the path, project-roots covering cwd
           and workspace roots, root covering everything; a
           covering deny entry narrows it back off. *)
        let covers entry_path path =
          match entry_path with
          | Summary_plain_path p ->
              path = p
              || (String.length path > String.length p
                 && String.sub path 0 (String.length p) = p
                 && (p = "/" || path.[String.length p] = '/'))
          | Summary_project_roots None ->
              path = cwd || List.mem path workspace_roots
          | Summary_project_roots (Some sub) ->
              List.exists
                (fun root ->
                  let base = root ^ "/" ^ sub in
                  path = base
                  || (String.length path > String.length base
                     && String.sub path 0 (String.length base) = base
                     && path.[String.length base] = '/'))
                (cwd :: workspace_roots)
          | Summary_root -> true
          | Summary_tmpdir | Summary_slash_tmp | Summary_minimal_or_unknown
          | Summary_glob ->
              false
        in
        let can_write path =
          List.exists
            (fun (p, a) -> a = Summary_write && covers p path)
            entries
          && not
               (List.exists
                  (fun (p, a) -> a = Summary_deny && covers p path)
                  entries)
        in
        let summary =
          if !workspace_writable && can_write cwd then
            let writable =
              [ "workdir" ]
              @ (if !slash_tmp_writable then [ "/tmp" ] else [])
              @ (if !tmpdir_writable then [ "$TMPDIR" ] else [])
              @ List.filter
                  (fun root -> root <> cwd && can_write root)
                  workspace_roots
            in
            "workspace-write [" ^ String.concat ", " writable ^ "]"
          else if
            !workspace_writable || !other_writes || !tmpdir_writable
            || !slash_tmp_writable
          then "custom permissions"
          else "read-only"
        in
        summary ^ network_suffix network_enabled

(* config_summary_entries sandbox row: only writable workspace
   roots are listed (read-only roots filtered by the summary). *)
let config_summary_sandbox profile ~cwd ~workspace_roots =
  summarize_permission_profile profile ~cwd ~workspace_roots

(* ---- jsonl processor final-message state ---- *)

type jsonl_processor = {
  mutable jp_final_message : string option;
  mutable jp_emit_final_on_shutdown : bool;
  mutable jp_next_item_id : int;
}

let jsonl_processor () =
  { jp_final_message = None; jp_emit_final_on_shutdown = false; jp_next_item_id = 0 }

let jsonl_agent_message_completed p text =
  p.jp_final_message <- Some text;
  Running

(* TurnCompleted for jsonl: completed arms final emission
   (recovering from items like human output); failed and
   interrupted clear the final message and disarm, so
   print_final_output never overwrites the last-message file. *)
let jsonl_turn_completed p ~status ~items =
  match status with
  | Turn_in_progress -> Running
  | Turn_completed ->
      (match final_message_from_turn_items items with
      | Some final -> p.jp_final_message <- Some final
      | None -> ());
      p.jp_emit_final_on_shutdown <- true;
      Initiate_shutdown
  | Turn_failed | Turn_interrupted ->
      p.jp_final_message <- None;
      p.jp_emit_final_on_shutdown <- false;
      Initiate_shutdown

(* Whether print_final_output writes the last-message file. *)
let jsonl_writes_last_message p = p.jp_emit_final_on_shutdown

(* Runtime warning: non-fatal error item with the next
   synthetic item id (item_0, item_1, ...). *)
let jsonl_warning_item_id p =
  let id = Printf.sprintf "item_%d" p.jp_next_item_id in
  p.jp_next_item_id <- p.jp_next_item_id + 1;
  id

(* ---- exec lib.rs small pure helpers ---- *)

(* turn_items_for_thread: items of the matching turn only. *)
let turn_items_for_thread turns turn_id =
  match List.find_opt (fun (id, _) -> id = turn_id) turns with
  | Some (_, items) -> Some items
  | None -> None

(* should_backfill_turn_completed_items: persisted (non-
   ephemeral) turn/completed whose items are not Full. *)
let should_backfill_turn_completed_items ~thread_ephemeral ~is_turn_completed
    ~items_view_full =
  is_turn_completed && (not thread_ephemeral) && not items_view_full

(* permission_profile_id_from_active_profile: id only. *)
let permission_profile_id_from_active_profile ~id = id

let built_in_permission_profile_workspace = ":workspace"

(* canceled_mcp_server_elicitation_response: cancel action;
   the non-interactive reason meta is attached only for MCP
   tool-call approvals (codex_approval_kind = mcp_tool_call).
   Returns the JSON object fields in wire order. *)
let canceled_mcp_elicitation_response ~approval_kind =
  let meta =
    if approval_kind = Some "mcp_tool_call" then
      Some [ ("codex_approval_cancellation_reason", "non_interactive") ]
    else None
  in
  ("cancel", None, meta)

(* session_configured_from_thread_response: ids must parse as
   UUIDs (wording per field), live permission profile and
   reviewer win over the response sandbox, thread source and
   parent/forked ids are preserved. *)
type session_configured = {
  sc_session_id : string;
  sc_thread_id : string;
  sc_forked_from_id : string option;
  sc_parent_thread_id : string option;
  sc_thread_source : string option;
  sc_thread_name : string option;
  sc_model : string;
  sc_model_provider_id : string;
  sc_approvals_reviewer : string;
  sc_permission_profile : string;
}

let session_configured_from_thread_response ~session_id ~thread_id
    ~forked_from_id ~parent_thread_id ~thread_source ~thread_name ~model
    ~model_provider_id ~approvals_reviewer ~permission_profile =
  let check label value =
    if is_uuid value then Ok value
    else Error (Printf.sprintf "%s `%s` is invalid" label value)
  in
  let check_opt label = function
    | None -> Ok None
    | Some value ->
        if is_uuid value then Ok (Some value)
        else Error (Printf.sprintf "%s is invalid" label)
  in
  match check "session id" session_id with
  | Error _ as e -> e
  | Ok session_id -> (
      match check "thread id" thread_id with
      | Error _ as e -> e
      | Ok thread_id -> (
          match check_opt "forked-from thread id" forked_from_id with
          | Error _ as e -> e
          | Ok forked_from_id -> (
              match check_opt "parent thread id" parent_thread_id with
              | Error _ as e -> e
              | Ok parent_thread_id ->
                  Ok
                    {
                      sc_session_id = session_id;
                      sc_thread_id = thread_id;
                      sc_forked_from_id = forked_from_id;
                      sc_parent_thread_id = parent_thread_id;
                      sc_thread_source = thread_source;
                      sc_thread_name = thread_name;
                      sc_model = model;
                      sc_model_provider_id = model_provider_id;
                      sc_approvals_reviewer = approvals_reviewer;
                      sc_permission_profile = permission_profile;
                    })))
