(* Root supply adapters (fix round fourteen): the
   one-call wiring surface between the integrator
   (occx/bin/main.ml + lib/codex_tools_runtime.ml +
   lib/codex_turn.ml, root-owned) and the tui turn
   context / options. Everything here is plain
   strings/records so the root side needs no new
   types; the tui side owns parsing and cell shapes.

   Wiring contract (root, inside run_turn where [ctx]
   is in scope; entries 7/146/147/157):

   - exec cells: pass
       on_command = Codex_root_supply.on_command ctx
     to the tools runtime context instead of a discarding
     hook. (command, aggregated_output, exit_code) is
     exactly the runtime observation shape; stderr is
     already merged into aggregated_output by the exec
     tool, and exit_code=None (still running / killed)
     renders as a failed cell with code 1 only when the
     output carries no "Process exited with code N".
   - patch / MCP / search / plan cells: wrap the tool
     dispatch so call and output pair up:
       let feed = Codex_root_supply.create_tool_feed ctx in
       ~on_tool_call:(fun call ->
          Codex_root_supply.note_tool_call feed
            ~call_id:call.call_id ~namespace:call.namespace
            ~name:call.name ~arguments:call.arguments
            ~custom_input:call.custom_input)
       ~run_tool:(Some (fun call ->
          let output = dispatch call in
          Codex_root_supply.note_tool_output feed
            ~call_id:call.call_id ~output;
          output))
     exec_command / write_stdin / request_user_input
     are deliberately not re-emitted here: exec arrives
     via on_command (no double cell), elicitation via
     the callback below (answered cell is committed by
     the blocking prompt loop).
   - elicitation callback (entry 7): the tools runtime
     request_user_input host hook becomes
       Some (fun args ->
         Codex_root_supply.request_user_input_arguments
           ctx ~arguments:(args_json args))
     or, where the runtime hands over parsed questions,
     build Codex_elicitation_surface.request and call
     ctx.request_user_input directly, returning
     Codex_elicitation_surface.answers_to_json. Esc in
     the form is Error "request_user_input cancelled"
     (the wording the terminal fallback already uses)
     and sets the turn interrupt flag tui-side.
   - MCP elicitation: the MCP handler calls
       Codex_root_supply.elicitation_outcome_json ctx
         ~server ~message ~schema_json
     and returns the JSON string as the elicitation
     result (accept content / decline / cancel).
   - approval: approve_exec / approve_patch /
     approve_mcp host hooks can route through
     approve_exec ctx / approve_patch ctx /
     approve_mcp ctx instead of a second gate; the
     overlay is the hybrid permission surface (user
     decision), Accept_for_session and prefix
     amendments come back in the decision for the
     root permission session to record.
   - session registry (entries 238/240/256-258/264/
     266 root surfaces): before Session.run, fold the
     registry snapshot into options with
     apply_session_registry (resume rows + current
     session id + usage notice + token-usage status
     line). Thread switch stays a run_slash report:
     "resume" <id> / "new" / "fork" / "archive" /
     "delete" / "rename" <name>; the tui replays the
     rollout locally when the report is unhandled, so
     a root handler only needs to move its thread
     pointer (and answer Slash_done [] to keep the
     local replay, or Slash_unhandled to take over
     painting entirely -- not both).

   Upstream: app.rs thread routing / chatwidget tool
   lifecycle cells / bottom_pane request_user_input +
   mcp_server_elicitation parse_field at 52baeae;
   frames vs oracle 0.164.0-alpha.9 PTY pass fifteen.
   ococ reuse (copy-style): mini tool-event feed shape.
   ococ overlap registered only, no replacement. *)

module Surface = Codex_elicitation_surface

type turn_context = Codex_session_state.turn_context
type options = Codex_session_state.options

(* ---- exec cell feed (entries 146/147) ---- *)

let exit_code_of_output output =
  let marker = "Process exited with code " in
  let n = String.length output and m = String.length marker in
  let rec find i =
    if i + m > n then None
    else if String.sub output i m = marker then
      let start = i + m in
      let rec stop j =
        if
          j < n
          && ((output.[j] >= '0' && output.[j] <= '9')
              || (j = start && output.[j] = '-'))
        then stop (j + 1)
        else j
      in
      int_of_string_opt (String.sub output start (stop start - start))
    else find (i + 1)
  in
  find 0

(* Strip the exec tool framing ("Process exited with
   code N", "Output:" header) so the cell shows the
   aggregated output the oracle transcript shows. *)
let exec_output_body output =
  let lines = String.split_on_char '\n' output in
  let rec drop = function
    | [] -> []
    | line :: rest
      when String.length line >= 25
           && String.sub line 0 25 = "Process exited with code " ->
        drop rest
    | "Output:" :: rest -> rest
    | line :: rest -> line :: rest
  in
  let body = String.concat "\n" (drop lines) in
  let rec trim_end i =
    if i > 0 && (body.[i - 1] = '\n' || body.[i - 1] = '\r') then
      trim_end (i - 1)
    else i
  in
  String.sub body 0 (trim_end (String.length body))

let on_command ?duration_ms (ctx : turn_context) command
    output exit_code =
  let exit_code =
    match exit_code with
    | Some code -> code
    | None -> Option.value (exit_code_of_output output) ~default:1
  in
  ctx.emit_exec ~duration_ms ~command
    ~output:(exec_output_body output) ~exit_code

(* ---- tool call/output pairing feed (entry 157) ---- *)

type pending_call = {
  pending_namespace : string option;
  pending_name : string;
  pending_arguments : string;
  pending_custom_input : string option;
}

type tool_feed = {
  feed_ctx : turn_context;
  feed_pending : (string, pending_call) Hashtbl.t;
}

let create_tool_feed ctx =
  { feed_ctx = ctx; feed_pending = Hashtbl.create 16 }

let note_tool_call feed ~call_id ~namespace ~name ~arguments
    ~custom_input =
  Hashtbl.replace feed.feed_pending call_id
    { pending_namespace = namespace;
      pending_name = name;
      pending_arguments = arguments;
      pending_custom_input = custom_input }

let patch_files input =
  String.split_on_char '\n' input
  |> List.filter_map (fun line ->
         List.find_map
           (fun prefix ->
             if
               String.length line >= String.length prefix
               && String.sub line 0 (String.length prefix) = prefix
             then
               Some
                 (String.trim
                    (String.sub line (String.length prefix)
                       (String.length line - String.length prefix)))
             else None)
           [ "*** Add File: "; "*** Update File: ";
             "*** Delete File: " ])

let json_string_field text field =
  match Surface.parse_json text with
  | Some obj -> (
      match Surface.json_field obj field with
      | Some (Surface.JStr value) -> Some value
      | _ -> None)
  | None -> None

(* MCP tool output is usually a JSON envelope; the cell
   shows its text content when present. *)
let mcp_output_text output =
  match json_string_field output "text" with
  | Some text -> text
  | None -> (
      match Surface.parse_json output with
      | Some obj -> (
          match Surface.json_field obj "content" with
          | Some (Surface.JArr items) ->
              items
              |> List.filter_map (fun item ->
                     match Surface.json_field item "text" with
                     | Some (Surface.JStr text) -> Some text
                     | _ -> None)
              |> String.concat "\n"
          | _ -> output)
      | None -> output)

let plan_update_text arguments =
  match Surface.parse_json arguments with
  | Some obj -> (
      match Surface.json_field obj "plan" with
      | Some (Surface.JArr steps) ->
          steps
          |> List.map (fun step ->
                 let status =
                   match Surface.json_field step "status" with
                   | Some (Surface.JStr s) -> s
                   | _ -> "pending"
                 in
                 let mark =
                   match status with
                   | "completed" -> "[x]"
                   | "in_progress" -> "[~]"
                   | _ -> "[ ]"
                 in
                 mark ^ " " ^ Surface.json_string step "step")
          |> String.concat "\n"
      | _ -> "")
  | None -> ""

let note_tool_output feed ~call_id ~output =
  match Hashtbl.find_opt feed.feed_pending call_id with
  | None -> ()
  | Some call ->
      Hashtbl.remove feed.feed_pending call_id;
      let ctx = feed.feed_ctx in
      (match (call.pending_namespace, call.pending_name) with
       | _, ("exec_command" | "write_stdin" | "request_user_input"
            | "request_permissions") ->
           (* exec via on_command; elicitation answered
              cell via the blocking prompt loop *)
           ()
       | _, "apply_patch" ->
           let input =
             Option.value call.pending_custom_input
               ~default:
                 (Option.value
                    (json_string_field call.pending_arguments "input")
                    ~default:call.pending_arguments)
           in
           (match patch_files input with
            | [] -> ctx.emit_patch ~summary:"Edited files"
            | files ->
                List.iter
                  (fun file ->
                    ctx.emit_patch ~summary:("Edited " ^ file))
                  files)
       | _, "update_plan" ->
           let text = plan_update_text call.pending_arguments in
           if text <> "" then
             ctx.emit_cell
               (Codex_history_cell.Plan_update { text })
       | _, "web_search" ->
           let query =
             Option.value
               (json_string_field call.pending_arguments "query")
               ~default:""
           in
           ctx.emit_cell (Codex_history_cell.Web_search { query })
       | Some server, tool ->
           ctx.emit_mcp_tool_call ~server ~tool
             ~output:(mcp_output_text output)
       | None, tool ->
           (* unknown local tool: still surface the call
              rather than dropping it silently *)
           ctx.emit_mcp_tool_call ~server:"" ~tool
             ~output:(mcp_output_text output))

(* ---- elicitation callback (entry 7) ---- *)

let request_user_input_arguments (ctx : turn_context) ~arguments =
  match Surface.request_of_args_json arguments with
  | None -> Error "request_user_input arguments are not valid JSON"
  | Some request -> (
      match ctx.request_user_input request with
      | Some answers -> Ok (Surface.answers_to_json answers)
      | None -> Error "request_user_input cancelled")

(* MCP elicitation requestedSchema -> form fields
   (mcp_server_elicitation.rs parse_field: string =
   text, boolean = True/False select, legacy enum =
   enum/enumNames select, number = text; multi-select
   unsupported upstream and dropped here). *)
let elicitation_request_of_schema ~server ~message ~schema_json =
  match Surface.parse_json schema_json with
  | Some ((Surface.JObj _) as schema) -> (
      let required =
        match Surface.json_field schema "required" with
        | Some (Surface.JArr items) ->
            List.filter_map
              (function Surface.JStr s -> Some s | _ -> None)
              items
        | _ -> []
      in
      match Surface.json_field schema "properties" with
      | Some (Surface.JObj properties) ->
          let fields =
            List.filter_map
              (fun (name, property) ->
                let title = Surface.json_string property "title" in
                let description =
                  Surface.json_string property "description"
                in
                let options =
                  match Surface.json_field property "enum" with
                  | Some (Surface.JArr values) ->
                      let names =
                        match
                          Surface.json_field property "enumNames"
                        with
                        | Some (Surface.JArr names) ->
                            List.map
                              (function
                                | Surface.JStr s -> s | _ -> "")
                              names
                        | _ -> []
                      in
                      List.mapi
                        (fun idx value ->
                          let value =
                            match value with
                            | Surface.JStr s -> s
                            | Surface.JBool b -> string_of_bool b
                            | Surface.JNum f ->
                                if Float.is_integer f then
                                  string_of_int (int_of_float f)
                                else string_of_float f
                            | _ -> ""
                          in
                          { Surface.option_label =
                              (match List.nth_opt names idx with
                               | Some label when label <> "" -> label
                               | _ -> value);
                            option_description = "" })
                        values
                  | _ -> (
                      match Surface.json_field property "type" with
                      | Some (Surface.JStr "boolean") ->
                          [ { Surface.option_label = "True";
                              option_description = "" };
                            { Surface.option_label = "False";
                              option_description = "" } ]
                      | _ -> [])
                in
                Some
                  { Surface.field_name = name;
                    field_title = title;
                    field_description = description;
                    field_required = List.mem name required;
                    field_is_secret =
                      Surface.json_string property "format"
                      = "password";
                    field_options = options })
              properties
          in
          Some
            { Surface.elicitation_server = server;
              elicitation_message = message;
              elicitation_fields = fields }
      | _ ->
          (* message-only schema: Allow/Deny approval
             form (parse_field message-only branch) *)
          Some
            { Surface.elicitation_server = server;
              elicitation_message = message;
              elicitation_fields =
                [ { Surface.field_name = "approval";
                    field_title = "";
                    field_description = message;
                    field_required = true;
                    field_is_secret = false;
                    field_options =
                      [ { Surface.option_label = "Allow";
                          option_description =
                            "Allow this request and continue" };
                        { Surface.option_label = "Deny";
                          option_description =
                            "Decline this request and continue" };
                        { Surface.option_label = "Cancel";
                          option_description =
                            "Cancel this request" } ] } ] })
  | _ -> None

let elicitation_outcome_json (ctx : turn_context) ~server ~message
    ~schema_json =
  match
    elicitation_request_of_schema ~server ~message ~schema_json
  with
  | None -> Surface.outcome_to_json Surface.Elicitation_cancel
  | Some request ->
      Surface.outcome_to_json (ctx.request_elicitation request)

(* ---- approval routing (hybrid surface) ---- *)

let decision_accepted = function
  | Codex_approval.Command
      ( Codex_approval.Accept | Codex_approval.Accept_for_session
      | Codex_approval.Accept_with_execpolicy_amendment _ ) ->
      true
  | Codex_approval.File_change
      ( Codex_approval.Accept | Codex_approval.Accept_for_session
      | Codex_approval.Accept_with_execpolicy_amendment _ ) ->
      true
  | Codex_approval.Permissions
      ( Codex_approval.Grant_for_turn
      | Codex_approval.Grant_for_turn_with_strict_auto_review
      | Codex_approval.Grant_for_session ) ->
      true
  | Codex_approval.Mcp_elicitation `Accept -> true
  | _ -> false

let approve_exec (ctx : turn_context) ~thread_id ~command ~reason
    ~prefix =
  let available =
    [ Codex_approval.Accept ]
    @ (match prefix with
       | [] -> []
       | _ ->
           [ Codex_approval.Accept_with_execpolicy_amendment
               (String.concat " " prefix) ])
    @ [ Codex_approval.Accept_for_session; Codex_approval.Decline;
        Codex_approval.Cancel ]
  in
  ctx.request_approval
    (Codex_approval.Exec
       { thread_id;
         id = "";
         command = [ command ];
         reason;
         available_decisions = available;
         network_host = None;
         has_additional_permissions = false })

let approve_patch (ctx : turn_context) ~thread_id ~patch ~reason =
  ctx.request_approval
    (Codex_approval.Apply_patch
       { thread_id;
         id = "";
         reason;
         changed_files = patch_files patch })

let approve_mcp (ctx : turn_context) ~thread_id ~server ~tool
    ~message =
  ctx.request_approval
    (Codex_approval.Mcp_elicitation_req
       { thread_id;
         server_name = server;
         request_id = tool;
         message;
         has_required_fields = false })

(* ---- session registry supply ---- *)

type registry_entry = {
  registry_id : string;
  registry_title : string;
  registry_cwd : string;
  registry_archived : bool;
  registry_updated_age : string;
  registry_created_age : string;
  registry_path : string;
}

type usage_snapshot = {
  usage_label : string; (* "5h" / "weekly" / "monthly spend" *)
  usage_used_percent : int;
  usage_resets_at : float option;
  usage_turn_only : bool;
  usage_total_tokens : int64;
  usage_input_tokens : int64;
  usage_output_tokens : int64;
}

let resume_entry_of_registry entry =
  { Codex_picker_surfaces.resume_id = entry.registry_id;
    resume_age = entry.registry_updated_age;
    resume_title = entry.registry_title;
    resume_archived = entry.registry_archived;
    resume_path = entry.registry_path;
    resume_cwd = entry.registry_cwd;
    resume_created_age = entry.registry_created_age }

let usage_notice_of_snapshot snapshot =
  { Codex_usage_notice.label = snapshot.usage_label;
    used_percent = snapshot.usage_used_percent;
    resets_at = snapshot.usage_resets_at;
    turn_only = snapshot.usage_turn_only }

(* Replace (or append) the Token usage row of the
   /status card; root status_lines are static at
   startup, so the registry snapshot refreshes them. *)
let status_lines_with_usage lines snapshot =
  let row =
    Printf.sprintf "  Token usage:         %Ld total  (%Ld input + %Ld output)"
      snapshot.usage_total_tokens snapshot.usage_input_tokens
      snapshot.usage_output_tokens
  in
  let rec go replaced = function
    | [] -> if replaced then [] else [ row ]
    | line :: rest ->
        let trimmed = String.trim line in
        if
          String.length trimmed >= 12
          && String.sub trimmed 0 12 = "Token usage:"
        then row :: go true rest
        else line :: go replaced rest
  in
  go false lines

let apply_session_registry (options : options) ~current_id ~entries
    ~usage =
  { options with
    session_id =
      (match current_id with
       | Some _ as id -> id
       | None -> options.session_id);
    resume_sessions =
      (match entries with
       | [] -> options.resume_sessions
       | _ -> List.map resume_entry_of_registry entries);
    usage_notice =
      (match usage with
       | Some snapshot -> Some (usage_notice_of_snapshot snapshot)
       | None -> options.usage_notice);
    status_lines =
      (match usage with
       | Some snapshot ->
           status_lines_with_usage options.status_lines snapshot
       | None -> options.status_lines) }
