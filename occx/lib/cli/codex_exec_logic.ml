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

   STUB: driving the app-server client turn loop (exec/src/lib.rs
   run_exec_session / remote.rs run_turn) and worktree creation
   (worktree.rs fork_source) — integration wiring, not CLI surface. *)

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
