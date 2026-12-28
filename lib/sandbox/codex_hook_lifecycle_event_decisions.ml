(* Hook lifecycle-event decision core (sandbox line, unit-test
   round 21).

   Transcribed from upstream hooks/src/events/compact.rs,
   stop.rs, session_start.rs, user_prompt_submit.rs,
   interrupt.rs and session_end.rs (command-input shapes,
   parse_completed status/entry/data folding, stop aggregation,
   session-end matcher preview) plus the matching
   engine/output_parser.rs arms (parse_pre_compact /
   parse_post_compact stateless universal-only wire,
   parse_session_start / parse_subagent_start,
   parse_stop / parse_subagent_stop, parse_interrupt
   systemMessage-only wire), against the deny_unknown_fields
   wire shapes in hooks/src/schema.rs.  Shared wire decoding,
   handler/run-result shapes and failure-policy folding come
   from Codex_hook_tool_event_decisions (round 20).

   Fail-closed notes: a compact hook returning decision:block
   is invalid structured output (the stateless wire has no
   decision field), never a block; stop/user-prompt
   decision:block without a non-empty reason fails instead of
   blocking or silently allowing; continue:false overrides a
   block decision; exit code 2 blocks only for synchronous
   (control-capable) handlers and only with a stderr reason,
   otherwise it is a plain failure; async handlers keep
   context/warnings but can never stop, block or decide;
   SubagentStart continue:false is ignored (context only);
   interrupt output may only carry systemMessage -- continue /
   stopReason / suppressOutput / decision are invalid, and a
   failure-block policy is reported without resuming the
   interrupted turn; SessionEnd ignores successful output
   entirely and never applies the failure-block policy;
   invalid JSON-looking stdout fails instead of becoming
   model context, while plain stdout becomes context only
   where upstream says so (session/subagent start, user
   prompt) and is ignored elsewhere (compact).  Encrypted
   context is retained only for non-failed session-start
   runs.  Hook execution itself (runner, dispatcher host
   wiring) stays registered residual; this is the synchronous
   decision core only.

   ococ overlap registered only: ococ has no hook engine.
   platform_verified = false. *)

let platform_verified = false

module E = Codex_hook_tool_event_decisions
module D = Codex_hook_dispatcher_selection
module J = Codex_linux_sandbox

type handler = E.handler
type run_result = E.run_result
type entry = E.entry
type status = E.status

let entry kind text : entry = { E.kind; text }
let warning text = entry E.Warning text
let error_entry text = entry E.Error_entry text
let feedback text = entry E.Feedback text
let stop_entry text = entry E.Stop_entry text

let opt_field key = function
  | None -> []
  | Some value -> [ (key, J.JString value) ]

let nullable_field key = function
  | None -> (key, J.JNull)
  | Some value -> (key, J.JString value)

(* ---------- command inputs ---------- *)

let compact_command_input ~event_name ~session_id ~turn_id ~agent_id
    ~agent_type ~transcript_path ~cwd ~model ~trigger =
  J.JObject
    ([ ("session_id", J.JString session_id);
       ("turn_id", J.JString turn_id) ]
    @ opt_field "agent_id" agent_id
    @ opt_field "agent_type" agent_type
    @ [ nullable_field "transcript_path" transcript_path;
        ("cwd", J.JString cwd);
        ("hook_event_name", J.JString event_name);
        ("model", J.JString model);
        ("trigger", J.JString trigger) ])

let session_end_reason = "other"
let session_end_default_timeout_sec = 1
let session_end_max_timeout_sec = 3

let session_end_command_input ~session_id ~transcript_path ~cwd =
  J.JObject
    [ ("session_id", J.JString session_id);
      nullable_field "transcript_path" transcript_path;
      ("cwd", J.JString cwd);
      ("hook_event_name", J.JString "SessionEnd");
      ("reason", J.JString session_end_reason) ]

(* session_end.rs preview: matcher input is the fixed reason. *)
let session_end_preview handlers =
  D.select_handlers handlers
    Codex_hook_discovery_trust.Session_end
    (Some session_end_reason)

(* ---------- output_parser arms ---------- *)

(* Stateless compact wire: universal fields only. *)
let parse_stateless stdout =
  match E.parse_object stdout with
  | None -> None
  | Some value -> (
      try
        let fields = E.fields_of value in
        E.check_known E.universal_fields fields;
        Some (E.decode_universal fields)
      with E.Invalid_wire -> None)

type session_start_output = {
  start_universal : E.universal;
  start_additional_context : string option;
}

let parse_session_start_output stdout =
  match E.parse_object stdout with
  | None -> None
  | Some value -> (
      try
        let fields = E.fields_of value in
        E.check_known
          (E.universal_fields @ [ "hookSpecificOutput" ]) fields;
        let universal = E.decode_universal fields in
        let specific =
          E.hook_specific_fields [ "additionalContext" ] fields
        in
        let additional_context =
          match specific with
          | None -> None
          | Some specific -> E.opt_string specific "additionalContext"
        in
        Some
          { start_universal = universal;
            start_additional_context = additional_context }
      with E.Invalid_wire -> None)

type stop_output = {
  stop_universal : E.universal;
  stop_should_block : bool;
  stop_reason_text : string option;
  stop_invalid_block_reason : string option;
}

let parse_stop_output ~event_name stdout =
  match E.parse_object stdout with
  | None -> None
  | Some value -> (
      try
        let fields = E.fields_of value in
        E.check_known
          (E.universal_fields @ [ "decision"; "reason" ]) fields;
        let universal = E.decode_universal fields in
        let decision =
          match E.opt_string fields "decision" with
          | None -> None
          | Some "block" -> Some "block"
          | Some _ -> raise E.Invalid_wire
        in
        let should_block = decision = Some "block" in
        let reason = E.opt_string fields "reason" in
        let invalid_block_reason =
          if
            should_block
            && (match reason with
               | Some reason -> String.trim reason = ""
               | None -> true)
          then Some (E.invalid_block_message event_name)
          else None
        in
        Some
          { stop_universal = universal;
            stop_should_block =
              should_block && invalid_block_reason = None;
            stop_reason_text = reason;
            stop_invalid_block_reason = invalid_block_reason }
      with E.Invalid_wire -> None)

(* Interrupt wire: systemMessage only; every universal control
   field is an unknown field and rejects the output. *)
let parse_interrupt_output stdout =
  match E.parse_object stdout with
  | None -> None
  | Some value -> (
      try
        let fields = E.fields_of value in
        E.check_known [ "systemMessage" ] fields;
        Some (E.opt_string fields "systemMessage")
      with E.Invalid_wire -> None)

(* ---------- compact parse_completed ---------- *)

type compact_result = {
  compact_status : status;
  compact_entries : entry list;
  compact_should_stop : bool;
  compact_stop_reason : string option;
}

let parse_completed_compact handler result =
  let event_label = handler.E.event_name in
  let status = ref D.Completed in
  let entries = ref [] in
  let should_stop = ref false in
  let stop_reason = ref None in
  (match result.E.error with
   | Some error ->
       status := D.Failed;
       entries := [ error_entry error ]
   | None -> (
       match result.E.exit_code with
       | Some 0 ->
           if String.trim result.E.stdout = "" then ()
           else (
             match parse_stateless result.E.stdout with
             | Some universal ->
                 (match universal.E.system_message with
                  | Some message ->
                      entries := !entries @ [ warning message ]
                  | None -> ());
                 if handler.E.can_apply_control_effects then
                   if not universal.E.continue_processing then begin
                     status := D.Stopped;
                     should_stop := true;
                     stop_reason := universal.E.stop_reason;
                     entries :=
                       !entries
                       @ [ stop_entry
                             (match universal.E.stop_reason with
                              | Some text -> text
                              | None ->
                                  event_label
                                  ^ " hook stopped execution") ]
                   end
             | None ->
                 if E.looks_like_json result.E.stdout then begin
                   status := D.Failed;
                   entries :=
                     [ error_entry
                         ("hook returned invalid " ^ event_label
                        ^ " hook JSON output") ]
                 end
                 (* plain stdout is ignored *))
       | Some code ->
           status := D.Failed;
           entries :=
             [ error_entry
                 (match D.trimmed_non_empty result.E.stderr with
                  | Some text -> text
                  | None ->
                      Printf.sprintf "hook exited with code %d" code)
             ]
       | None ->
           status := D.Failed;
           entries :=
             [ error_entry
                 "hook process terminated without an exit code" ]));
  let status, entries, failure_reason =
    E.apply_failure handler !status !entries
  in
  (match failure_reason with
   | Some reason ->
       should_stop := true;
       stop_reason := Some reason
   | None -> ());
  { compact_status = status;
    compact_entries = entries;
    compact_should_stop = !should_stop;
    compact_stop_reason = !stop_reason }

(* ---------- stop parse_completed + aggregate ---------- *)

type continuation_fragment = { text : string; hook_run_id : string }

type stop_result = {
  stop_status : status;
  stop_entries : entry list;
  stop_should_stop : bool;
  stop_stop_reason : string option;
  stop_should_block : bool;
  stop_block_reason : string option;
  stop_continuation_fragments : continuation_fragment list;
}

let empty_stop_data =
  { stop_status = D.Completed;
    stop_entries = [];
    stop_should_stop = false;
    stop_stop_reason = None;
    stop_should_block = false;
    stop_block_reason = None;
    stop_continuation_fragments = [] }

let parse_completed_stop handler result =
  let event_name = handler.E.event_name in
  if event_name <> "Stop" && event_name <> "SubagentStop" then
    invalid_arg ("expected stop hook event, got " ^ event_name);
  let status = ref D.Completed in
  let entries = ref [] in
  let should_stop = ref false in
  let stop_reason = ref None in
  let should_block = ref false in
  let block_reason = ref None in
  let continuation_prompt = ref None in
  (match result.E.error with
   | Some error ->
       status := D.Failed;
       entries := [ error_entry error ]
   | None -> (
       match result.E.exit_code with
       | Some 0 ->
           if String.trim result.E.stdout = "" then ()
           else (
             match parse_stop_output ~event_name result.E.stdout with
             | Some parsed ->
                 (match parsed.stop_universal.E.system_message with
                  | Some message ->
                      entries := !entries @ [ warning message ]
                  | None -> ());
                 if handler.E.can_apply_control_effects then
                   if not parsed.stop_universal.E.continue_processing
                   then begin
                     status := D.Stopped;
                     should_stop := true;
                     stop_reason := parsed.stop_universal.E.stop_reason;
                     match parsed.stop_universal.E.stop_reason with
                     | Some text ->
                         entries := !entries @ [ stop_entry text ]
                     | None -> ()
                   end
                   else (
                     match parsed.stop_invalid_block_reason with
                     | Some invalid ->
                         status := D.Failed;
                         entries := !entries @ [ error_entry invalid ]
                     | None ->
                         if parsed.stop_should_block then
                           match
                             E.trimmed_reason parsed.stop_reason_text
                           with
                           | Some reason ->
                               status := D.Blocked;
                               should_block := true;
                               block_reason := Some reason;
                               continuation_prompt := Some reason;
                               entries :=
                                 !entries @ [ feedback reason ]
                           | None -> ())
             | None ->
                 if
                   handler.E.can_apply_control_effects
                   || E.looks_like_json result.E.stdout
                 then begin
                   status := D.Failed;
                   entries :=
                     [ error_entry
                         (if event_name = "Stop" then
                            "hook returned invalid stop hook JSON \
                             output"
                          else
                            "hook returned invalid subagent stop \
                             hook JSON output") ]
                 end)
       | Some 2 when handler.E.can_apply_control_effects -> (
           match D.trimmed_non_empty result.E.stderr with
           | Some reason ->
               status := D.Blocked;
               should_block := true;
               block_reason := Some reason;
               continuation_prompt := Some reason;
               entries := [ feedback reason ]
           | None ->
               status := D.Failed;
               entries :=
                 [ error_entry
                     (event_name
                    ^ " hook exited with code 2 but did not write a \
                       continuation prompt to stderr") ])
       | Some code ->
           status := D.Failed;
           entries :=
             [ error_entry
                 (Printf.sprintf "hook exited with code %d" code) ]
       | None ->
           status := D.Failed;
           entries :=
             [ error_entry "hook exited without a status code" ]));
  let status, entries, failure_reason =
    E.apply_failure handler !status !entries
  in
  (match failure_reason with
   | Some reason ->
       should_block := true;
       block_reason := Some reason;
       continuation_prompt := Some reason
   | None -> ());
  let fragments =
    match !continuation_prompt with
    | Some prompt ->
        [ { text = prompt; hook_run_id = E.run_id handler } ]
    | None -> []
  in
  { stop_status = status;
    stop_entries = entries;
    stop_should_stop = !should_stop;
    stop_stop_reason = !stop_reason;
    stop_should_block = !should_block;
    stop_block_reason = !block_reason;
    stop_continuation_fragments = fragments }

(* aggregate_results: any stop wins over every block; blocking
   reasons concatenate in declaration order. *)
let aggregate_stop_results results =
  let should_stop =
    List.exists (fun r -> r.stop_should_stop) results
  in
  let stop_reason =
    List.find_map (fun r -> r.stop_stop_reason) results
  in
  let should_block =
    (not should_stop)
    && List.exists (fun r -> r.stop_should_block) results
  in
  let block_reason =
    if should_block then
      D.join_text_chunks
        (List.filter_map (fun r -> r.stop_block_reason) results)
    else None
  in
  let fragments =
    if should_block then
      List.concat_map
        (fun r ->
          if r.stop_should_block then r.stop_continuation_fragments
          else [])
        results
    else []
  in
  { empty_stop_data with
    stop_should_stop = should_stop;
    stop_stop_reason = stop_reason;
    stop_should_block = should_block;
    stop_block_reason = block_reason;
    stop_continuation_fragments = fragments }

(* ---------- session/subagent start parse_completed ---------- *)

type session_start_result = {
  start_status : status;
  start_entries : entry list;
  start_should_stop : bool;
  start_stop_reason : string option;
  start_contexts : E.additional_context list;
}

let parse_completed_session_start handler ?(encrypted_context = [])
    result =
  let event_name = handler.E.event_name in
  if event_name <> "SessionStart" && event_name <> "SubagentStart"
  then invalid_arg ("expected start hook event, got " ^ event_name);
  let status = ref D.Completed in
  let entries = ref [] in
  let should_stop = ref false in
  let stop_reason = ref None in
  let contexts = ref [] in
  let append_context text =
    let new_entries, new_contexts =
      E.context_entry handler !contexts !entries text
    in
    entries := new_entries;
    contexts := new_contexts
  in
  (match result.E.error with
   | Some error ->
       status := D.Failed;
       entries := [ error_entry error ]
   | None -> (
       match result.E.exit_code with
       | Some 0 ->
           if String.trim result.E.stdout = "" then ()
           else (
             match parse_session_start_output result.E.stdout with
             | Some parsed ->
                 (match parsed.start_universal.E.system_message with
                  | Some message ->
                      entries := !entries @ [ warning message ]
                  | None -> ());
                 (match parsed.start_additional_context with
                  | Some context -> append_context context
                  | None -> ());
                 if
                   handler.E.can_apply_control_effects
                   && event_name = "SessionStart"
                   && not parsed.start_universal.E.continue_processing
                 then begin
                   status := D.Stopped;
                   should_stop := true;
                   stop_reason := parsed.start_universal.E.stop_reason;
                   match parsed.start_universal.E.stop_reason with
                   | Some text ->
                       entries := !entries @ [ stop_entry text ]
                   | None -> ()
                 end
             | None ->
                 if E.looks_like_json result.E.stdout then begin
                   status := D.Failed;
                   entries :=
                     [ error_entry
                         (if event_name = "SessionStart" then
                            "hook returned invalid session start JSON \
                             output"
                          else
                            "hook returned invalid subagent start \
                             JSON output") ]
                 end
                 else append_context (String.trim result.E.stdout))
       | Some code ->
           status := D.Failed;
           entries :=
             [ error_entry
                 (Printf.sprintf "hook exited with code %d" code) ]
       | None ->
           status := D.Failed;
           entries :=
             [ error_entry "hook exited without a status code" ]));
  if !status <> D.Failed then
    contexts :=
      !contexts
      @ List.map
          (fun payload ->
            { E.context = payload;
              limit = handler.E.additional_context_limit })
          encrypted_context;
  let status, entries, failure_reason =
    E.apply_failure handler !status !entries
  in
  (match failure_reason with
   | Some reason ->
       should_stop := true;
       stop_reason := Some reason
   | None -> ());
  { start_status = status;
    start_entries = entries;
    start_should_stop = !should_stop;
    start_stop_reason = !stop_reason;
    start_contexts = !contexts }

(* ---------- user prompt submit parse_completed ---------- *)

type user_prompt_result = {
  prompt_status : status;
  prompt_entries : entry list;
  prompt_should_stop : bool;
  prompt_stop_reason : string option;
  prompt_contexts : E.additional_context list;
}

let parse_completed_user_prompt_submit handler result =
  let status = ref D.Completed in
  let entries = ref [] in
  let should_stop = ref false in
  let stop_reason = ref None in
  let contexts = ref [] in
  let append_context text =
    let new_entries, new_contexts =
      E.context_entry handler !contexts !entries text
    in
    entries := new_entries;
    contexts := new_contexts
  in
  (match result.E.error with
   | Some error ->
       status := D.Failed;
       entries := [ error_entry error ]
   | None -> (
       match result.E.exit_code with
       | Some 0 ->
           if String.trim result.E.stdout = "" then ()
           else (
             match E.parse_user_prompt_submit result.E.stdout with
             | Some parsed ->
                 (match parsed.E.prompt_universal.E.system_message with
                  | Some message ->
                      entries := !entries @ [ warning message ]
                  | None -> ());
                 (if
                    (not handler.E.can_apply_control_effects)
                    || parsed.E.prompt_invalid_block_reason = None
                  then
                    match parsed.E.prompt_additional_context with
                    | Some context -> append_context context
                    | None -> ());
                 if handler.E.can_apply_control_effects then
                   if
                     not
                       parsed.E.prompt_universal.E.continue_processing
                   then begin
                     status := D.Stopped;
                     should_stop := true;
                     stop_reason :=
                       parsed.E.prompt_universal.E.stop_reason;
                     match parsed.E.prompt_universal.E.stop_reason with
                     | Some text ->
                         entries := !entries @ [ stop_entry text ]
                     | None -> ()
                   end
                   else (
                     match parsed.E.prompt_invalid_block_reason with
                     | Some invalid ->
                         status := D.Failed;
                         entries := !entries @ [ error_entry invalid ]
                     | None -> (
                         match parsed.E.prompt_reason with
                         | Some reason ->
                             if parsed.E.prompt_should_block then begin
                               status := D.Blocked;
                               should_stop := true;
                               stop_reason := Some reason
                             end;
                             entries := !entries @ [ feedback reason ]
                         | None -> ()))
             | None ->
                 if E.looks_like_json result.E.stdout then begin
                   status := D.Failed;
                   entries :=
                     [ error_entry
                         "hook returned invalid user prompt submit \
                          JSON output" ]
                 end
                 else append_context (String.trim result.E.stdout))
       | Some 2 when handler.E.can_apply_control_effects -> (
           match D.trimmed_non_empty result.E.stderr with
           | Some reason ->
               status := D.Blocked;
               should_stop := true;
               stop_reason := Some reason;
               entries := [ feedback reason ]
           | None ->
               status := D.Failed;
               entries :=
                 [ error_entry
                     "UserPromptSubmit hook exited with code 2 but \
                      did not write a blocking reason to stderr" ])
       | Some code ->
           status := D.Failed;
           entries :=
             [ error_entry
                 (Printf.sprintf "hook exited with code %d" code) ]
       | None ->
           status := D.Failed;
           entries :=
             [ error_entry "hook exited without a status code" ]));
  let status, entries, failure_reason =
    E.apply_failure handler !status !entries
  in
  (match failure_reason with
   | Some reason ->
       should_stop := true;
       stop_reason := Some reason
   | None -> ());
  { prompt_status = status;
    prompt_entries = entries;
    prompt_should_stop = !should_stop;
    prompt_stop_reason = !stop_reason;
    prompt_contexts = !contexts }

(* ---------- interrupt parse_completed ---------- *)

type interrupt_result = {
  interrupt_status : status;
  interrupt_entries : entry list;
}

let parse_completed_interrupt handler result =
  let status = ref D.Completed in
  let entries = ref [] in
  (match result.E.error with
   | Some error ->
       status := D.Failed;
       entries := [ error_entry error ]
   | None -> (
       match result.E.exit_code with
       | Some 0 ->
           if String.trim result.E.stdout = "" then ()
           else (
             match parse_interrupt_output result.E.stdout with
             | Some system_message -> (
                 match system_message with
                 | Some message -> entries := [ warning message ]
                 | None -> ())
             | None ->
                 status := D.Failed;
                 entries :=
                   [ error_entry
                       (if E.looks_like_json result.E.stdout then
                          "hook returned invalid interrupt hook JSON \
                           output"
                        else
                          "Interrupt hook returned non-JSON stdout")
                   ])
       | Some code ->
           status := D.Failed;
           entries :=
             [ error_entry
                 (Printf.sprintf "hook exited with code %d" code) ]
       | None ->
           status := D.Failed;
           entries :=
             [ error_entry "hook exited without a status code" ]));
  (* The turn is already interrupted; the failure-block policy
     only relabels the run, it never resumes or undoes it. *)
  let status, entries, _failure_reason =
    E.apply_failure handler !status !entries
  in
  { interrupt_status = status; interrupt_entries = entries }

(* ---------- session end parse_completed ---------- *)

type session_end_result = {
  end_status : status;
  end_entries : entry list;
}

(* Successful output is ignored entirely and the failure-block
   policy never applies to SessionEnd. *)
let parse_completed_session_end _handler result =
  match result.E.error with
  | Some error ->
      { end_status = D.Failed; end_entries = [ error_entry error ] }
  | None -> (
      match result.E.exit_code with
      | Some 0 -> { end_status = D.Completed; end_entries = [] }
      | Some code ->
          { end_status = D.Failed;
            end_entries =
              [ error_entry
                  (match D.trimmed_non_empty result.E.stderr with
                   | Some text -> text
                   | None ->
                       Printf.sprintf "hook exited with code %d" code)
              ] }
      | None ->
          { end_status = D.Failed;
            end_entries =
              [ error_entry
                  "hook process terminated without an exit code" ] })
