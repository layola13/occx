(* Hook runner/output synchronous core (sandbox line, unit-test
   round 22).

   Transcribed from upstream hooks/src/engine/mcp_runner.rs
   (run_mcp_tool, expand_mcp_argument_template), hooks/src/
   output_spill.rs (HookOutputSpiller, AdditionalContextLimit)
   with utils/output-truncation + utils/string truncation
   (approx_token_count, formatted_truncate_text, head/tail token
   plan), and the failure-policy engine surface exercised by
   hooks/src/engine/failure_policy_tests.rs (per-event outcome
   folding over the round-20/21 parse_completed cores, opt-in
   onFailure:block conversion, deny/block wins over a later
   successful allow/rewrite).

   Fail-closed notes: a missing MCP placeholder fails the hook
   instead of passing unresolved input to the server; template
   expansion and plugin-trust verification happen before the
   executor is invoked, so a failure there never reaches the
   tool; MCP is_error output is an error, never hook stdout;
   encrypted SessionStart context requires a synchronous MCP
   hook and is size-bounded (40,000 bytes, cumulative serialized
   form), oversized or async encrypted context fails instead of
   being delivered; spilled hook output is written in full to a
   thread-scoped temp directory and the model-visible preview
   budgets the recovery-path footer, and a spill write failure
   falls back to plain truncation (never the full oversized
   text); a zero additional-context limit means unlimited and a
   per-handler limit applies individually; failure blocking is
   opt-in only (absent/continue never blocks), applies only to
   a Failed run, and a failure block cannot be overridden by a
   successful hook (allow/rewrite is suppressed when blocked).
   Async execution, command process management and MCP transport
   stay registered residual (command_runner / engine host
   wiring); executor and trust verification are injected here.

   ococ overlap registered only: ococ has no hook engine.
   platform_verified = false. *)

let platform_verified = false

module J = Codex_linux_sandbox
module E = Codex_hook_tool_event_decisions
module L = Codex_hook_lifecycle_event_decisions
module D = Codex_hook_dispatcher_selection
module H = Codex_hook_discovery_trust

type json = J.json

(* ---------- compact JSON rendering (serde_json::to_string) ---------- *)

let json_escape_into buf s =
  Buffer.add_char buf '"';
  String.iter
    (fun ch ->
      match ch with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\b' -> Buffer.add_string buf "\\b"
      | '\012' -> Buffer.add_string buf "\\f"
      | ch when Char.code ch < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code ch))
      | ch -> Buffer.add_char buf ch)
    s;
  Buffer.add_char buf '"'

let json_to_string value =
  let buf = Buffer.create 128 in
  let rec go = function
    | J.JNull -> Buffer.add_string buf "null"
    | J.JBool true -> Buffer.add_string buf "true"
    | J.JBool false -> Buffer.add_string buf "false"
    | J.JNumber number -> Buffer.add_string buf number
    | J.JString text -> json_escape_into buf text
    | J.JArray items ->
        Buffer.add_char buf '[';
        List.iteri
          (fun index item ->
            if index > 0 then Buffer.add_char buf ',';
            go item)
          items;
        Buffer.add_char buf ']'
    | J.JObject fields ->
        Buffer.add_char buf '{';
        List.iteri
          (fun index (key, item) ->
            if index > 0 then Buffer.add_char buf ',';
            json_escape_into buf key;
            Buffer.add_char buf ':';
            go item)
          fields;
        Buffer.add_char buf '}'
  in
  go value;
  Buffer.contents buf

(* ---------- MCP argument template expansion ---------- *)

(* Placeholder pattern \$\{([^{}]+)\}: a literal ${, one or more
   non-brace characters, then }.  Returns (start, stop, path)
   captures in order; text that does not match (empty path,
   nested brace) is literal, exactly as the regex leaves it. *)
let placeholder_captures text =
  let n = String.length text in
  let captures = ref [] in
  let i = ref 0 in
  while !i + 1 < n do
    if text.[!i] = '$' && text.[!i + 1] = '{' then begin
      let j = ref (!i + 2) in
      while !j < n && text.[!j] <> '{' && text.[!j] <> '}' do
        incr j
      done;
      if !j < n && text.[!j] = '}' && !j > !i + 2 then begin
        captures :=
          (!i, !j + 1, String.sub text (!i + 2) (!j - !i - 2))
          :: !captures;
        i := !j + 1
      end
      else incr i
    end
    else incr i
  done;
  List.rev !captures

let resolve_placeholder_path hook_event path =
  let fields = String.split_on_char '.' path in
  let rec go value = function
    | [] -> Ok value
    | field :: rest -> (
        match value with
        | J.JObject object_fields -> (
            match List.assoc_opt field object_fields with
            | Some next -> go next rest
            | None ->
                Error
                  (Printf.sprintf
                     "hook input placeholder `${%s}` was not found" path))
        | _ ->
            Error
              (Printf.sprintf
                 "hook input placeholder `${%s}` was not found" path))
  in
  go hook_event fields

let rec resolve_template_value value hook_event =
  match value with
  | J.JObject fields -> (
      match expand_mcp_argument_template fields hook_event with
      | Ok expanded -> Ok (J.JObject expanded)
      | Error _ as error -> error)
  | J.JArray items ->
      let rec go acc = function
        | [] -> Ok (J.JArray (List.rev acc))
        | item :: rest -> (
            match resolve_template_value item hook_event with
            | Ok resolved -> go (resolved :: acc) rest
            | Error _ as error -> error)
      in
      go [] items
  | J.JString text -> resolve_template_string text hook_event
  | other -> Ok other

and resolve_template_string text hook_event =
  match placeholder_captures text with
  | [] -> Ok (J.JString text)
  | [ (start, stop, path) ]
    when start = 0 && stop = String.length text ->
      (* A complete placeholder preserves its JSON type. *)
      resolve_placeholder_path hook_event path
  | captures ->
      let buf = Buffer.create (String.length text) in
      let rec go previous_end = function
        | [] ->
            Buffer.add_string buf
              (String.sub text previous_end
                 (String.length text - previous_end));
            Ok (J.JString (Buffer.contents buf))
        | (start, stop, path) :: rest -> (
            Buffer.add_string buf
              (String.sub text previous_end (start - previous_end));
            match resolve_placeholder_path hook_event path with
            | Error _ as error -> error
            | Ok (J.JString value) ->
                Buffer.add_string buf value;
                go stop rest
            | Ok value ->
                Buffer.add_string buf (json_to_string value);
                go stop rest)
      in
      go 0 captures

and expand_mcp_argument_template template hook_event =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (key, value) :: rest -> (
        match resolve_template_value value hook_event with
        | Ok resolved -> go ((key, resolved) :: acc) rest
        | Error _ as error -> error)
  in
  go [] template

(* ---------- MCP tool runner (synchronous core) ---------- *)

let max_encrypted_context_bytes = 40_000

let is_node_repl_backed_server server =
  server = "node_repl" || server = "cua_repl"

type handler_source =
  | Local_source
  | Environment_source of string (* environment_id *)
  | Executor_scoped_source of {
      environment_id : string;
      mcp_environment_id : string option;
      mcp_metadata : (string * json) list option;
    }

(* Plugin-trust verification outcome, injected by the host:
   verified after [elapsed_sec], failed with a message, or the
   verification itself timed out at the handler deadline. *)
type trust_verification =
  | Trust_verified of float
  | Trust_failed of string
  | Trust_timed_out

type mcp_handler = {
  builtin : bool;
  event_name : string;
  timeout_sec : int;
  synchronous : bool;
  source : handler_source;
  expected_app_connector_id : string option;
  plugin_trust : trust_verification option;
}

type mcp_call = {
  skip_dormant_repl_cleanup : bool;
  expected_app_connector_id : string option;
  server : string;
  tool : string;
  environment_id : string option;
  metadata : (string * json) list option;
  input : (string * json) list;
  timeout_sec : float;
}

type mcp_output = {
  content : json list;
  structured_content : json option;
  is_error : bool option;
  source_tool_namespace : string option;
}

type encrypted_context = {
  name : string;
  namespace : string option;
  encrypted_content : string;
}

type handler_run_result = {
  exit_code : int option;
  stdout : string;
  stderr : string;
  error : string option;
  encrypted_context : encrypted_context list;
  structured_content : json option;
  source_tool_namespace : string option;
}

let merge_metadata base extra =
  (* serde_json Map extend: existing keys are replaced in place,
     new keys appended. *)
  List.fold_left
    (fun fields (key, value) ->
      if List.mem_assoc key fields then
        List.map
          (fun (k, v) -> if k = key then (k, value) else (k, v))
          fields
      else fields @ [ (key, value) ])
    base extra

let encrypted_block_text block =
  (* FunctionCallOutputContentItem::from_mcp_content_block: a text
     block whose _meta carries codex/encryptedContent = true is
     encrypted content; anything else is not. *)
  match block with
  | J.JObject fields -> (
      match List.assoc_opt "_meta" fields with
      | Some (J.JObject meta) ->
          List.assoc_opt "codex/encryptedContent" meta
          = Some (J.JBool true)
      | _ -> false)
  | _ -> false

let run_mcp_tool ~executor handler ~server ~tool ~template ~hook_event
    ~metadata =
  let failure message =
    { exit_code = None;
      stdout = "";
      stderr = "";
      error = Some message;
      encrypted_context = [];
      structured_content = None;
      source_tool_namespace = None }
  in
  let trust_gate =
    match handler.plugin_trust with
    | None -> Ok (float_of_int handler.timeout_sec)
    | Some (Trust_verified elapsed) ->
        Ok (max 0.0 (float_of_int handler.timeout_sec -. elapsed))
    | Some (Trust_failed message) -> Error message
    | Some Trust_timed_out ->
        Error "hook trust verification timed out"
  in
  match trust_gate with
  | Error message -> failure message
  | Ok timeout_sec -> (
      match expand_mcp_argument_template template hook_event with
      | Error message -> failure message
      | Ok input ->
          let environment_id, base_metadata =
            match handler.source with
            | Local_source -> (None, None)
            | Environment_source environment_id ->
                (Some environment_id, None)
            | Executor_scoped_source scoped ->
                ( Some
                    (match scoped.mcp_environment_id with
                     | Some id -> id
                     | None -> scoped.environment_id),
                  scoped.mcp_metadata )
          in
          let call_metadata =
            match (base_metadata, metadata) with
            | None, None -> None
            | Some base, None -> Some base
            | None, Some extra -> Some extra
            | Some base, Some extra -> Some (merge_metadata base extra)
          in
          let call =
            { skip_dormant_repl_cleanup =
                handler.builtin && is_node_repl_backed_server server
                && tool = "turn_ended";
              expected_app_connector_id =
                handler.expected_app_connector_id;
              server;
              tool;
              environment_id;
              metadata = call_metadata;
              input;
              timeout_sec }
          in
          match executor call with
          | Error message -> failure message
          | Ok (output : mcp_output) -> (
              let plaintext = ref [] in
              let encrypted = ref [] in
              let encrypted_bytes = ref 0 in
              let block_error = ref None in
              List.iter
                (fun block ->
                  if !block_error = None then
                    match block with
                    | J.JObject fields
                      when List.assoc_opt "type" fields
                           = Some (J.JString "text") -> (
                        match List.assoc_opt "text" fields with
                        | Some (J.JString text) ->
                            if
                              handler.event_name = "SessionStart"
                              && encrypted_block_text block
                            then
                              if not handler.synchronous then
                                block_error :=
                                  Some
                                    "encrypted SessionStart context \
                                     requires a synchronous MCP hook"
                              else if
                                text = ""
                                || String.length text
                                   > max_encrypted_context_bytes
                              then
                                block_error :=
                                  Some
                                    "invalid encrypted SessionStart \
                                     context size"
                              else begin
                                let serialized =
                                  json_to_string
                                    (J.JObject
                                       [ ("type",
                                          J.JString
                                            "encrypted_content");
                                         ("encrypted_content",
                                          J.JString text) ])
                                in
                                encrypted_bytes :=
                                  !encrypted_bytes
                                  + String.length serialized;
                                if
                                  !encrypted_bytes
                                  > max_encrypted_context_bytes
                                then
                                  block_error :=
                                    Some
                                      "encrypted SessionStart context \
                                       exceeds 40,000 bytes"
                                else
                                  encrypted :=
                                    { name = tool;
                                      namespace =
                                        output.source_tool_namespace;
                                      encrypted_content = text }
                                    :: !encrypted
                              end
                            else plaintext := text :: !plaintext
                        | _ -> ())
                    | _ -> ())
                output.content;
              match !block_error with
              | Some message -> failure message
              | None ->
                  let stdout =
                    String.concat "\n" (List.rev !plaintext)
                  in
                  if output.is_error = Some true then
                    failure
                      ("MCP tool returned an error: " ^ stdout)
                  else
                    { exit_code = Some 0;
                      stdout;
                      stderr = "";
                      error = None;
                      encrypted_context = List.rev !encrypted;
                      structured_content = output.structured_content;
                      source_tool_namespace =
                        output.source_tool_namespace }))

(* ---------- hook output spiller ---------- *)

let hook_outputs_dir = "hook_outputs"
let default_hook_output_token_limit = 2_500
let approx_bytes_per_token = 4

let approx_token_count text =
  (String.length text + approx_bytes_per_token - 1)
  / approx_bytes_per_token

let approx_bytes_for_tokens tokens = tokens * approx_bytes_per_token

let additional_context_limit_of_config = function
  | Some limit -> limit
  | None -> default_hook_output_token_limit

let is_continuation_byte text index =
  let code = Char.code text.[index] in
  code >= 0x80 && code < 0xc0

let floor_char_boundary text index =
  let index = max 0 (min index (String.length text)) in
  let rec go i =
    if i <= 0 || i >= String.length text then i
    else if is_continuation_byte text i then go (i - 1)
    else i
  in
  go index

let ceil_char_boundary text index =
  let index = max 0 (min index (String.length text)) in
  let rec go i =
    if i >= String.length text then i
    else if is_continuation_byte text i then go (i + 1)
    else i
  in
  go index

(* plan_token_truncation + formatted_truncate_text (Tokens). *)
let formatted_truncate_text_tokens text token_limit =
  let max_bytes = approx_bytes_for_tokens token_limit in
  if String.length text <= max_bytes then text
  else begin
    let left_budget = max_bytes / 2 in
    let right_budget = max_bytes - left_budget in
    let removed_start = floor_char_boundary text left_budget in
    let removed_end =
      ceil_char_boundary text (String.length text - right_budget)
    in
    let removed_tokens =
      approx_token_count
        (String.make (String.length text - max_bytes) 'x')
    in
    let total_lines =
      if text = "" then 0
      else
        let lines = String.split_on_char '\n' text in
        let count = List.length lines in
        if text.[String.length text - 1] = '\n' then count - 1
        else count
    in
    Printf.sprintf
      "Warning: truncated output (original token count: %d)\n\
       Total output lines: %d\n\n%s…%d tokens truncated…%s"
      (approx_token_count text) total_lines
      (String.sub text 0 removed_start)
      removed_tokens
      (String.sub text removed_end
         (String.length text - removed_end))
  end

type spiller = { output_dir : string }

let spiller_for_thread ~temp_dir ~thread_id =
  { output_dir =
      Filename.concat
        (Filename.concat temp_dir hook_outputs_dir)
        thread_id }

let spiller_with_output_dir output_dir = { output_dir }

let spiller_output_dir spiller = spiller.output_dir

let spill_counter = ref 0

let rec mkdir_p dir =
  if dir = "" || dir = "." || dir = "/" then ()
  else if Sys.file_exists dir then
    if not (Sys.is_directory dir) then
      raise (Sys_error (dir ^ ": not a directory"))
    else ()
  else begin
    mkdir_p (Filename.dirname dir);
    try Unix.mkdir dir 0o755
    with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
  end

let write_file path text =
  let channel = open_out_bin path in
  output_string channel text;
  close_out channel

let spilled_preview text path token_limit =
  let footer = "\n\nFull hook output saved to: " ^ path in
  let preview_limit =
    max 0 (token_limit - approx_token_count footer)
  in
  formatted_truncate_text_tokens text preview_limit ^ footer

let maybe_spill_text_with_limit spiller text token_limit =
  if token_limit = 0 || approx_token_count text <= token_limit then
    text
  else begin
    incr spill_counter;
    let name =
      Printf.sprintf "%08x-%04x-4%03x-%04x-%012x.txt"
        (Unix.getpid ())
        (!spill_counter land 0xffff)
        (int_of_float (Unix.gettimeofday () *. 1000.0) land 0xfff)
        (Random.int 0x10000)
        (Random.int 0x1000000 lsl 24 lor Random.int 0x1000000)
    in
    let path = Filename.concat spiller.output_dir name in
    try
      mkdir_p spiller.output_dir;
      write_file path text;
      spilled_preview text path token_limit
    with _ ->
      (* Spill failure falls back to plain truncation, never the
         full oversized text. *)
      formatted_truncate_text_tokens text token_limit
  end

let maybe_spill_text spiller text =
  maybe_spill_text_with_limit spiller text
    default_hook_output_token_limit

type context_payload =
  | Text_payload of string
  | Encrypted_payload of encrypted_context

type additional_context = {
  payload : context_payload;
  limit : int option;
}

let maybe_spill_additional_contexts spiller contexts =
  List.map
    (fun context ->
      match context.payload with
      | Text_payload text ->
          { context with
            payload =
              Text_payload
                (maybe_spill_text_with_limit spiller text
                   (additional_context_limit_of_config
                      context.limit)) }
      | Encrypted_payload _ -> context)
    contexts

type prompt_fragment = {
  fragment_text : string;
  hook_run_id : string;
  fragment_metadata : (string * json) list option;
}

let maybe_spill_prompt_fragments spiller fragments =
  List.map
    (fun fragment ->
      { fragment with
        fragment_text =
          maybe_spill_text spiller fragment.fragment_text })
    fragments

(* ---------- failure-policy engine surface ---------- *)

type event = H.event

let blocking_events =
  [ H.Pre_tool_use; H.Permission_request; H.Post_tool_use;
    H.Pre_compact; H.Post_compact; H.Session_start;
    H.User_prompt_submit; H.Subagent_start; H.Subagent_stop;
    H.Stop; H.Interrupt ]

type handler_run = {
  policy : H.failure_policy option;
  result : E.run_result;
}

type event_outcome = {
  blocked : bool;
  statuses : D.run_status list;
  entries : E.entry list list;
  updated_input : json option;
  permission_denied : bool;
  feedback : string list;
  continuation_fragments : L.continuation_fragment list;
}

let empty_outcome =
  { blocked = false;
    statuses = [];
    entries = [];
    updated_input = None;
    permission_denied = false;
    feedback = [];
    continuation_fragments = [] }

let handler_for event policy =
  let label =
    String.map
      (fun ch -> if ch = '_' then '-' else ch)
      (H.event_key_label event)
  in
  let handler =
    E.make_handler ~event_label:label
      ~event_name:(H.event_label event)
  in
  match policy with
  | Some H.Block -> E.with_failure_block handler
  | Some H.Continue | None -> handler

let run_event event runs =
  let parsed handler_run =
    handler_for event handler_run.policy
  in
  match event with
  | H.Pre_tool_use ->
      let results =
        List.map
          (fun run ->
            E.parse_completed_pre_tool_use (parsed run) run.result)
          runs
      in
      let blocked =
        List.exists (fun r -> r.E.pre_should_block) results
      in
      { empty_outcome with
        blocked;
        statuses = List.map (fun r -> r.E.pre_status) results;
        entries = List.map (fun r -> r.E.pre_entries) results;
        (* A blocked tool call never carries a rewrite, even from
           a later successful allow hook. *)
        updated_input =
          (if blocked then None
           else E.latest_updated_input results) }
  | H.Permission_request ->
      let results =
        List.map
          (fun run ->
            E.parse_completed_permission_request (parsed run)
              run.result)
          runs
      in
      let decision =
        E.resolve_permission_request_decision
          (List.filter_map
             (fun r -> r.E.permission_decision_result)
             results)
      in
      let denied =
        match decision with Some (E.Deny _) -> true | _ -> false
      in
      { empty_outcome with
        blocked = denied;
        permission_denied = denied;
        statuses =
          List.map (fun r -> r.E.permission_status) results;
        entries =
          List.map (fun r -> r.E.permission_entries) results }
  | H.Post_tool_use ->
      let results =
        List.map
          (fun run ->
            E.parse_completed_post_tool_use (parsed run) run.result)
          runs
      in
      { empty_outcome with
        blocked =
          List.exists
            (fun r -> r.E.post_should_block_result)
            results;
        statuses = List.map (fun r -> r.E.post_status) results;
        entries = List.map (fun r -> r.E.post_entries) results;
        feedback =
          List.concat_map (fun r -> r.E.post_feedback) results }
  | H.Pre_compact | H.Post_compact ->
      let results =
        List.map
          (fun run ->
            L.parse_completed_compact (parsed run) run.result)
          runs
      in
      { empty_outcome with
        blocked =
          List.exists (fun r -> r.L.compact_should_stop) results;
        statuses =
          List.map (fun r -> r.L.compact_status) results;
        entries =
          List.map (fun r -> r.L.compact_entries) results }
  | H.Session_start | H.Subagent_start ->
      let results =
        List.map
          (fun run ->
            L.parse_completed_session_start (parsed run) run.result)
          runs
      in
      { empty_outcome with
        blocked =
          List.exists (fun r -> r.L.start_should_stop) results;
        statuses = List.map (fun r -> r.L.start_status) results;
        entries = List.map (fun r -> r.L.start_entries) results }
  | H.User_prompt_submit ->
      let results =
        List.map
          (fun run ->
            L.parse_completed_user_prompt_submit (parsed run)
              run.result)
          runs
      in
      { empty_outcome with
        blocked =
          List.exists (fun r -> r.L.prompt_should_stop) results;
        statuses =
          List.map (fun r -> r.L.prompt_status) results;
        entries =
          List.map (fun r -> r.L.prompt_entries) results }
  | H.Stop | H.Subagent_stop ->
      let results =
        List.map
          (fun run ->
            L.parse_completed_stop (parsed run) run.result)
          runs
      in
      let fragments =
        List.concat_map
          (fun r -> r.L.stop_continuation_fragments)
          results
      in
      { empty_outcome with
        blocked =
          List.exists (fun r -> r.L.stop_should_block) results;
        statuses = List.map (fun r -> r.L.stop_status) results;
        entries = List.map (fun r -> r.L.stop_entries) results;
        continuation_fragments = fragments }
  | H.Interrupt ->
      let results =
        List.map
          (fun run ->
            L.parse_completed_interrupt (parsed run) run.result)
          runs
      in
      let statuses =
        List.map (fun r -> r.L.interrupt_status) results
      in
      { empty_outcome with
        (* Cancellation already happened; only the lifecycle
           status changes. *)
        blocked = List.exists (fun s -> s = D.Blocked) statuses;
        statuses;
        entries =
          List.map (fun r -> r.L.interrupt_entries) results }
  | H.Session_end ->
      let results =
        List.map
          (fun run ->
            L.parse_completed_session_end (parsed run) run.result)
          runs
      in
      { empty_outcome with
        blocked = false;
        statuses = List.map (fun r -> r.L.end_status) results;
        entries = List.map (fun r -> r.L.end_entries) results }
  | H.Pre_model_request | H.Post_model_request ->
      invalid_arg
        ("event does not support blocking hooks: "
        ^ H.event_label event)

let has_error_entry entries =
  List.exists (fun entry -> entry.E.kind = E.Error_entry) entries
