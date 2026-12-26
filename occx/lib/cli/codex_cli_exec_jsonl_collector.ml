(* Exec JSONL event collector: raw-response / typed-item
   reconciliation (upstream exec/src/
   event_processor_with_jsonl_output.rs, 52baeae).

   Typed items are preferred: the first typed event for a call
   removes its pending raw call before the raw output arrives, so
   a tool is never reported twice.  Raw calls with no typed item
   complete on their raw output; calls still pending when the
   turn ends are reported as started (an attempt is not invented
   into a completion), in invocation order.  Code Mode exec has
   no typed item and starts immediately, before its nested tools.
   Call ids are scoped to their output kind; local shell uses
   function outputs.  Agent messages and reasoning are never
   started items; completed agent messages always take a fresh
   id (async message tools reuse the call id for a separate
   agent message).  Sub-agent Started activity emits the
   spawn_agent started+completed pair together on first sight.

   Notifications enter as classified payloads; the emitted
   ThreadEvents are Codex_exec_events values, serialised by the
   existing exec_events JSON writer. *)

module Ev = Codex_exec_events

type raw_call_kind = Function_call | Custom_call | Search_call

type raw_item =
  | Raw_function_call of { call_id : string; tool : string }
  | Raw_custom_call of { call_id : string; tool : string }
  | Raw_tool_search_call of { call_id : string option }
  | Raw_image_generation_call
  | Raw_local_shell_call of {
      call_id : string option;
      completed : bool;
    }
  | Raw_function_output of { call_id : string }
  | Raw_custom_output of { call_id : string }
  | Raw_tool_search_output of { call_id : string }
  | Raw_other

type typed_item =
  | Typed_agent_message of { id : string; text : string }
  | Typed_reasoning of { id : string; summary : string list }
  | Typed_sub_agent_activity of {
      id : string;
      kind : string; (* started | interacted | interrupted | completed *)
      agent_thread_id : string;
    }
  | Typed_tool_call of { id : string; tool : string }
  | Typed_details of { id : string; details : Ev.thread_item_details }
  | Typed_none of { id : string }

type notification =
  | Raw_response_item_completed of raw_item
  | Item_started of { thread_id : string; item : typed_item }
  | Item_completed of { thread_id : string; item : typed_item }
  | Turn_completed of {
      thread_id : string;
      status : string; (* completed | failed | interrupted | inProgress *)
      items : typed_item list;
    }
  | Turn_started

type pending_tool_call = {
  call_kind : raw_call_kind;
  call_id : string;
  tool : string;
  started_id : string option;
}

type collector = {
  mutable next_item_id : int;
  mutable raw_to_exec_item_id : (string * string) list;
  mutable pending_tool_calls : pending_tool_call list;
  mutable spawned_thread_ids : string list;
  mutable last_agent_message_id : string option;
  mutable final_message : string option;
}

let create () =
  {
    next_item_id = 0;
    raw_to_exec_item_id = [];
    pending_tool_calls = [];
    spawned_thread_ids = [];
    last_agent_message_id = None;
    final_message = None;
  }

let next_item_id c =
  let id = Printf.sprintf "item_%d" c.next_item_id in
  c.next_item_id <- c.next_item_id + 1;
  id

let tool_call_item id tool : Ev.thread_item =
  { Ev.id; details = Ev.Tool_call { tool } }

let started_event item : Ev.thread_event = Ev.Item_started { item }
let completed_event item : Ev.thread_event = Ev.Item_completed { item }

(* complete_raw_tool: first pending call of the same kind+id. *)
let complete_raw_tool c kind call_id =
  let rec take acc = function
    | [] -> None
    | pending :: rest ->
        if pending.call_kind = kind && pending.call_id = call_id then (
          c.pending_tool_calls <- List.rev acc @ rest;
          let id =
            match pending.started_id with
            | Some id -> id
            | None -> next_item_id c
          in
          Some (completed_event (tool_call_item id pending.tool)))
        else take (pending :: acc) rest
  in
  take [] c.pending_tool_calls

(* raw_tool_event. *)
let raw_tool_event c item =
  let standalone tool =
    Some (completed_event (tool_call_item (next_item_id c) tool))
  in
  let enqueue kind call_id tool ~code_mode_exec =
    let started_id = if code_mode_exec then Some (next_item_id c) else None in
    c.pending_tool_calls <-
      c.pending_tool_calls
      @ [ { call_kind = kind; call_id; tool; started_id } ];
    Option.map
      (fun id -> started_event (tool_call_item id tool))
      started_id
  in
  match item with
  | Raw_custom_call { call_id; tool } ->
      (* ToolName default namespace: bare "exec" is Code Mode. *)
      enqueue Custom_call call_id tool ~code_mode_exec:(tool = "exec")
  | Raw_function_call { call_id; tool } ->
      enqueue Function_call call_id tool ~code_mode_exec:false
  | Raw_tool_search_call { call_id = None } -> standalone "tool_search"
  | Raw_tool_search_call { call_id = Some call_id } ->
      enqueue Search_call call_id "tool_search" ~code_mode_exec:false
  | Raw_image_generation_call -> standalone "image_generation"
  | Raw_local_shell_call { completed = true; _ } ->
      standalone "local_shell"
  | Raw_local_shell_call { call_id = None; completed = false } ->
      Some (started_event (tool_call_item (next_item_id c) "local_shell"))
  | Raw_local_shell_call { call_id = Some call_id; completed = false } ->
      enqueue Function_call call_id "local_shell" ~code_mode_exec:false
  | Raw_custom_output { call_id } -> complete_raw_tool c Custom_call call_id
  | Raw_function_output { call_id } ->
      complete_raw_tool c Function_call call_id
  | Raw_tool_search_output { call_id } ->
      complete_raw_tool c Search_call call_id
  | Raw_other -> None

(* new_typed_item_id: only the first typed event replaces a
   pending raw call; searches and Code Mode exec (already
   started) never produce a typed tool item. *)
let new_typed_item_id c call_id =
  let rec take acc = function
    | [] -> ()
    | pending :: rest ->
        if
          pending.started_id = None
          && pending.call_kind <> Search_call
          && pending.call_id = call_id
        then c.pending_tool_calls <- List.rev acc @ rest
        else take (pending :: acc) rest
  in
  take [] c.pending_tool_calls;
  next_item_id c

let started_item_id c raw_id =
  match List.assoc_opt raw_id c.raw_to_exec_item_id with
  | Some existing -> existing
  | None ->
      let exec_id = new_typed_item_id c raw_id in
      c.raw_to_exec_item_id <- (raw_id, exec_id) :: c.raw_to_exec_item_id;
      exec_id

let completed_item_id c raw_id =
  match List.assoc_opt raw_id c.raw_to_exec_item_id with
  | Some existing ->
      c.raw_to_exec_item_id <- List.remove_assoc raw_id c.raw_to_exec_item_id;
      existing
  | None -> new_typed_item_id c raw_id

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref n in
  while !i < n && List.mem s.[!i] [ ' '; '\t'; '\n'; '\r' ] do
    incr i
  done;
  while !j > !i && List.mem s.[!j - 1] [ ' '; '\t'; '\n'; '\r' ] do
    decr j
  done;
  String.sub s !i (!j - !i)

let activity_kind = function
  | "interacted" -> Some Ev.Interacted
  | "interrupted" -> Some Ev.Interrupted
  | "completed" -> Some Ev.Activity_completed
  | _ -> None

(* map_item_with_id over the classified payloads. *)
let map_item _c item ~make_id : Ev.thread_item option =
  match item with
  | Typed_agent_message { text; _ } ->
      Some
        {
          Ev.id = make_id ();
          details = Ev.Agent_message { text; phase = None };
        }
  | Typed_reasoning { summary; _ } ->
      let text = String.concat "\n" summary in
      if trim text = "" then None
      else Some { Ev.id = make_id (); details = Ev.Reasoning { text } }
  | Typed_sub_agent_activity { kind; _ } -> (
      match activity_kind kind with
      | None -> None (* started: collect_spawn owns the pair *)
      | Some kind ->
          Some
            {
              Ev.id = make_id ();
              details = Ev.Sub_agent_activity { kind };
            })
  | Typed_tool_call { tool; _ } -> Some (tool_call_item (make_id ()) tool)
  | Typed_details { details; _ } -> Some { Ev.id = make_id (); details }
  | Typed_none _ -> None

let typed_id = function
  | Typed_agent_message { id; _ }
  | Typed_reasoning { id; _ }
  | Typed_sub_agent_activity { id; _ }
  | Typed_tool_call { id; _ }
  | Typed_details { id; _ }
  | Typed_none { id } ->
      id

(* map_started_item: agent message / reasoning never start. *)
let map_started_item c item =
  match item with
  | Typed_agent_message _ | Typed_reasoning _ -> None
  | other ->
      let raw_id = typed_id other in
      map_item c other ~make_id:(fun () -> started_item_id c raw_id)

(* map_completed_item_mut. *)
let map_completed_item c item =
  match item with
  | Typed_reasoning { summary; _ }
    when trim (String.concat "\n" summary) = "" ->
      None
  | Typed_agent_message { id; _ } ->
      c.last_agent_message_id <- Some id;
      map_item c item ~make_id:(fun () -> next_item_id c)
  | Typed_reasoning _ -> map_item c item ~make_id:(fun () -> next_item_id c)
  | other ->
      let raw_id = typed_id other in
      map_item c other ~make_id:(fun () -> completed_item_id c raw_id)

(* collect_spawn: pair together on first sight of the child. *)
let collect_spawn c ~thread_id item events =
  match item with
  | Typed_sub_agent_activity { id; kind = "started"; agent_thread_id } ->
      if List.mem agent_thread_id c.spawned_thread_ids then events
      else (
        c.spawned_thread_ids <- agent_thread_id :: c.spawned_thread_ids;
        let exec_id = new_typed_item_id c id in
        let spawn_item status : Ev.thread_item =
          {
            Ev.id = exec_id;
            details =
              Ev.Collab_tool_call
                {
                  tool = Ev.Spawn_agent;
                  sender_thread_id = thread_id;
                  receiver_thread_ids = [ agent_thread_id ];
                  prompt = None;
                  agents_states = [];
                  status;
                };
          }
        in
        events
        @ [
            started_event (spawn_item Ev.Collab_in_progress);
            completed_event (spawn_item Ev.Collab_completed);
          ])
  | _ -> events

(* collect_thread_events for the notification arms the raw/typed
   reconciliation owns; other notifications are Running with no
   events here (warning/error/usage arms live in the run logic). *)
let collect_thread_events c notification : Ev.thread_event list =
  match notification with
  | Raw_response_item_completed item -> (
      match raw_tool_event c item with Some event -> [ event ] | None -> [])
  | Item_started { thread_id; item } ->
      let events = collect_spawn c ~thread_id item [] in
      (match map_started_item c item with
      | Some mapped -> events @ [ started_event mapped ]
      | None -> events)
  | Item_completed { thread_id; item } ->
      let events = collect_spawn c ~thread_id item [] in
      (match map_completed_item c item with
      | Some mapped ->
          (match mapped.Ev.details with
          | Ev.Agent_message { text; _ } -> c.final_message <- Some text
          | _ -> ());
          events @ [ completed_event mapped ]
      | None -> events)
  | Turn_started ->
      c.final_message <- None;
      c.last_agent_message_id <- None;
      c.spawned_thread_ids <- [];
      [ Ev.Turn_started ]
  | Turn_completed { thread_id; status; items } ->
      let events = ref [] in
      (* Pending calls flush as started, invocation order; a
         Code Mode exec already started is not re-emitted. *)
      let pending = c.pending_tool_calls in
      c.pending_tool_calls <- [];
      List.iter
        (fun call ->
          if call.started_id = None then
            events :=
              !events
              @ [
                  started_event
                    (tool_call_item (next_item_id c) call.tool);
                ])
        pending;
      List.iter
        (fun item ->
          events := collect_spawn c ~thread_id item !events;
          if List.mem_assoc (typed_id item) c.raw_to_exec_item_id then
            match map_completed_item c item with
            | Some mapped -> events := !events @ [ completed_event mapped ]
            | None -> ())
        items;
      if status <> "completed" then c.final_message <- None;
      !events
