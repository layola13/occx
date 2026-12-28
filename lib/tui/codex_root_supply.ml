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


(* ---- collab / subagent cells (multi_agents.rs) ---- *)

let collab_tool_names =
  [ "spawn_agent"; "send_input"; "resume_agent"; "wait_agent";
    "close_agent"; "send_message"; "followup_task";
    "interrupt_agent"; "list_agents" ]

let arg_string arguments fields =
  match Surface.parse_json arguments with
  | Some obj ->
      List.find_map
        (fun field ->
          match Surface.json_field obj field with
          | Some (Surface.JStr value) when String.trim value <> "" ->
              Some value
          | _ -> None)
        fields
  | None -> None

let arg_string_list arguments field =
  match Surface.parse_json arguments with
  | Some obj -> (
      match Surface.json_field obj field with
      | Some (Surface.JArr items) ->
          List.filter_map
            (function Surface.JStr s -> Some s | _ -> None)
            items
      | Some (Surface.JStr s) -> [ s ]
      | _ -> [])
  | None -> []

let preview ~max text =
  let text =
    text |> String.split_on_char '\n'
    |> List.map String.trim
    |> List.filter (fun l -> l <> "")
    |> String.concat " "
  in
  if String.length text <= max then text
  else String.sub text 0 max ^ "\xe2\x80\xa6"

let prompt_preview arguments =
  match
    arg_string arguments [ "message"; "prompt"; "task"; "input" ]
  with
  | Some text -> Some (preview ~max:160 text)
  | None -> (
      match Surface.parse_json arguments with
      | Some obj -> (
          match Surface.json_field obj "items" with
          | Some (Surface.JArr items) ->
              let texts =
                List.filter_map
                  (fun item ->
                    match Surface.json_field item "text" with
                    | Some (Surface.JStr t) -> Some t
                    | _ -> None)
                  items
              in
              if texts = [] then None
              else Some (preview ~max:160 (String.concat " " texts))
          | _ -> None)
      | None -> None)

let agent_target arguments =
  Option.value
    (arg_string arguments
       [ "target"; "agent_id"; "id"; "agent_path"; "task_name" ])
    ~default:"agent"

let emit_agent_activity (ctx : turn_context) ~title ~details =
  ctx.emit_cell
    (Codex_history_cell.Agent_activity { title; details })

(* status_summary_spans: pending_init/running/interrupted/
   completed [- message]/errored/shutdown/not_found *)
let status_summary = function
  | Surface.JStr "pending_init" -> "Pending init"
  | Surface.JStr "running" -> "Running"
  | Surface.JStr "interrupted" -> "Interrupted"
  | Surface.JStr "shutdown" -> "Shutdown"
  | Surface.JStr "not_found" -> "Not found"
  | Surface.JStr other -> other
  | Surface.JObj fields -> (
      match List.assoc_opt "completed" fields with
      | Some (Surface.JStr message) ->
          "Completed - " ^ preview ~max:240 message
      | Some _ -> "Completed"
      | None -> (
          match List.assoc_opt "errored" fields with
          | Some (Surface.JStr message) ->
              "Error - " ^ preview ~max:160 message
          | _ -> "Error"))
  | _ -> "Unknown"

let collab_begin_cell ctx ~name ~arguments =
  match name with
  | "wait_agent" ->
      let targets =
        arg_string_list arguments "targets"
        @ arg_string_list arguments "target"
      in
      let title =
        match targets with
        | [ target ] -> "Waiting for " ^ target
        | [] -> "Waiting for agents"
        | many ->
            Printf.sprintf "Waiting for %d agents"
              (List.length many)
      in
      emit_agent_activity ctx ~title
        ~details:(if List.length targets > 1 then targets else [])
  | "resume_agent" ->
      emit_agent_activity ctx
        ~title:("Resuming " ^ agent_target arguments)
        ~details:[]
  | _ -> ()

let collab_end_cell ctx ~name ~arguments ~output =
  let out_field field =
    match Surface.parse_json output with
    | Some obj -> Surface.json_field obj field
    | None -> None
  in
  let out_string field =
    match out_field field with
    | Some (Surface.JStr value) when String.trim value <> "" ->
        Some value
    | _ -> None
  in
  let prompt_detail =
    match prompt_preview arguments with
    | Some text -> [ text ]
    | None -> []
  in
  match name with
  | "spawn_agent" -> (
      match
        ( out_string "nickname",
          out_string "agent_id",
          arg_string arguments [ "task_name" ] )
      with
      | None, None, None ->
          emit_agent_activity ctx ~title:"Agent spawn failed"
            ~details:[ preview ~max:160 output ]
      | nickname, agent_id, task_name ->
          let label =
            Option.value nickname
              ~default:
                (Option.value task_name
                   ~default:(Option.value agent_id ~default:"agent"))
          in
          let role =
            match arg_string arguments [ "agent_type" ] with
            | Some role -> " [" ^ role ^ "]"
            | None -> ""
          in
          let request =
            match
              ( arg_string arguments [ "model" ],
                arg_string arguments [ "reasoning_effort" ] )
            with
            | Some model, Some effort ->
                " (" ^ model ^ " " ^ effort ^ ")"
            | Some model, None -> " (" ^ model ^ ")"
            | None, Some effort -> " (" ^ effort ^ ")"
            | None, None -> ""
          in
          emit_agent_activity ctx
            ~title:("Spawned " ^ label ^ role ^ request)
            ~details:prompt_detail)
  | "send_input" ->
      emit_agent_activity ctx
        ~title:("Sent input to " ^ agent_target arguments)
        ~details:prompt_detail
  | "send_message" | "followup_task" ->
      emit_agent_activity ctx
        ~title:("Interacted with " ^ agent_target arguments)
        ~details:prompt_detail
  | "resume_agent" ->
      let detail =
        match out_field "status" with
        | Some status -> status_summary status
        | None -> preview ~max:160 output
      in
      emit_agent_activity ctx
        ~title:("Resumed " ^ agent_target arguments)
        ~details:[ detail ]
  | "wait_agent" ->
      let details =
        match out_field "status" with
        | Some (Surface.JObj entries) ->
            entries
            |> List.filter (fun (_, status) ->
                   status <> Surface.JStr "not_found")
            |> List.map (fun (id, status) ->
                   id ^ ": " ^ status_summary status)
        | _ -> []
      in
      (match out_field "status" with
       | Some (Surface.JObj _) ->
           emit_agent_activity ctx ~title:"Finished waiting"
             ~details:
               (if details = [] then [ "No agents completed yet" ]
                else details)
       | _ ->
           emit_agent_activity ctx
             ~title:"Finished waiting with an error"
             ~details:[ preview ~max:160 output ])
  | "close_agent" ->
      emit_agent_activity ctx
        ~title:("Closed " ^ agent_target arguments)
        ~details:[]
  | "interrupt_agent" ->
      emit_agent_activity ctx
        ~title:("Interrupted " ^ agent_target arguments)
        ~details:[]
  | "list_agents" ->
      let details =
        match out_field "agents" with
        | Some (Surface.JArr agents) ->
            List.filter_map
              (fun agent ->
                match Surface.json_field agent "agent_name" with
                | Some (Surface.JStr agent_name) ->
                    let status =
                      match
                        Surface.json_field agent "agent_status"
                      with
                      | Some status -> status_summary status
                      | None -> "Unknown"
                    in
                    Some (agent_name ^ ": " ^ status)
                | _ -> None)
              agents
        | _ -> []
      in
      emit_agent_activity ctx ~title:"Agents" ~details
  | _ -> ()

let note_tool_call feed ~call_id ~namespace ~name ~arguments
    ~custom_input =
  Hashtbl.replace feed.feed_pending call_id
    { pending_namespace = namespace;
      pending_name = name;
      pending_arguments = arguments;
      pending_custom_input = custom_input };
  (* live status rows before the (possibly long) dispatch:
     Waiting for / Resuming, upstream in-progress cells *)
  if List.mem name collab_tool_names then
    collab_begin_cell feed.feed_ctx ~name ~arguments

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
           (* only a successful apply shows Edited; a
              failed/unsupported/denied patch is a failure
              cell, never a fake edit (upstream patches.rs
              PatchFailureCell) *)
           (if
              String.length output >= 7
              && String.sub output 0 7 = "Success"
            then
              match patch_files input with
              | [] -> ctx.emit_patch ~summary:"Edited files"
              | files ->
                  List.iter
                    (fun file ->
                      ctx.emit_patch ~summary:("Edited " ^ file))
                    files
            else
              ctx.emit_cell
                (Codex_history_cell.Patch_failure
                   { message = String.trim output }))
       | _, name when List.mem name collab_tool_names ->
           collab_end_cell ctx ~name
             ~arguments:call.pending_arguments ~output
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
