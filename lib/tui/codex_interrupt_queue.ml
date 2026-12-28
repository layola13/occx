(* Defer prompt overlays and tool activity until assistant
   streams finish.  Upstream:
   codex-rs/tui/src/chatwidget/interrupts.rs at 52baeae,
   body (15 declarations; inline tests stay registered):
   QueuedInterrupt, InterruptManager queue/push/flush/
   remove-resolved, matches_resolved_prompt.  Turn
   termination settles background activity without opening
   queued prompts (flush_activity).  Payloads carry the
   identity fields upstream matching reads; dispatch goes
   through the handler record, upstream's handle_*_now.
   ococ overlap: lib/mini.ml pending-input queue shape. *)

type request_id = String_id of string | Integer_id of int

type exec_approval_event = {
  call_id : string;
  approval_id : string option;
  turn_id : string;
}

(* ExecApprovalRequestEvent::effective_approval_id *)
let effective_approval_id ev =
  match ev.approval_id with Some id -> id | None -> ev.call_id

type apply_patch_approval_event = { patch_call_id : string }

type elicitation_params = { server_name : string }

type permissions_approval_request = {
  permissions_request_id : request_id;
}

type user_input_request = { user_input_request_id : request_id }

(* ThreadItemPayload reduced to its id() identity. *)
type thread_item_payload = { item_id : string }

type queued_interrupt =
  | Exec_approval of exec_approval_event
  | Apply_patch_approval of apply_patch_approval_event
  | Elicitation of {
      request_id : request_id;
      params : elicitation_params;
    }
  | Request_permissions of permissions_approval_request
  | Request_user_input of user_input_request
  | Item_started of thread_item_payload
  | Item_completed of thread_item_payload

type interrupt_manager = { mutable queue : queued_interrupt list }

let interrupt_manager_new () = { queue = [] }
let is_empty manager = manager.queue = []
let queue_len manager = List.length manager.queue

(* Excludes lifecycle events that never claim protected
   interactive input. *)
let has_pending_prompt manager =
  List.exists
    (function
      | Exec_approval _ | Apply_patch_approval _ | Elicitation _
      | Request_permissions _ | Request_user_input _ -> true
      | Item_started _ | Item_completed _ -> false)
    manager.queue

let push_back manager queued =
  manager.queue <- manager.queue @ [ queued ]

let push_exec_approval manager ev =
  push_back manager (Exec_approval ev)

let push_apply_patch_approval manager ev =
  push_back manager (Apply_patch_approval ev)

let push_elicitation manager ~request_id ~params =
  push_back manager (Elicitation { request_id; params })

let push_request_permissions manager ev =
  push_back manager (Request_permissions ev)

let push_user_input manager ev =
  push_back manager (Request_user_input ev)

let push_item_started manager item =
  push_back manager (Item_started item)

let push_item_completed manager item =
  push_back manager (Item_completed item)

let has_item_completion manager id =
  List.exists
    (function
      | Item_completed item -> item.item_id = id | _ -> false)
    manager.queue

type handlers = {
  handle_exec_approval_now : exec_approval_event -> unit;
  handle_apply_patch_approval_now :
    apply_patch_approval_event -> unit;
  handle_elicitation_request_now :
    request_id -> elicitation_params -> unit;
  handle_request_permissions_now :
    permissions_approval_request -> unit;
  handle_request_user_input_now : user_input_request -> unit;
  handle_queued_item_started_now : thread_item_payload -> unit;
  handle_queued_item_completed_now : thread_item_payload -> unit;
}

(* Settle background activity at turn end without opening
   queued prompts. *)
let flush_activity manager handlers =
  let pending_prompts = ref [] in
  List.iter
    (function
      | Item_started item ->
          handlers.handle_queued_item_started_now item
      | Item_completed item ->
          handlers.handle_queued_item_completed_now item
      | prompt -> pending_prompts := prompt :: !pending_prompts)
    manager.queue;
  manager.queue <- List.rev !pending_prompts

let flush_all manager handlers =
  let rec loop () =
    match manager.queue with
    | [] -> ()
    | queued :: rest ->
        manager.queue <- rest;
        dispatch queued;
        loop ()
  and dispatch = function
      | Exec_approval ev -> handlers.handle_exec_approval_now ev
      | Apply_patch_approval ev ->
          handlers.handle_apply_patch_approval_now ev
      | Elicitation { request_id; params } ->
          handlers.handle_elicitation_request_now request_id params
      | Request_permissions ev ->
          handlers.handle_request_permissions_now ev
      | Request_user_input ev ->
          handlers.handle_request_user_input_now ev
      | Item_started item ->
          handlers.handle_queued_item_started_now item
      | Item_completed item ->
          handlers.handle_queued_item_completed_now item
  in
  loop ()

(* ResolvedAppServerRequest identity shapes. *)
type resolved_app_server_request =
  | Resolved_exec_approval of { thread_id : string; id : string }
  | Resolved_file_change_approval of {
      thread_id : string;
      id : string;
    }
  | Resolved_mcp_elicitation of {
      server_name : string;
      request_id : request_id;
    }
  | Resolved_app_sign_in of {
      server_name : string;
      request_id : request_id;
    }
  | Resolved_permissions_approval of { request_id : request_id }
  | Resolved_user_input of { request_id : request_id }

let matches_resolved_prompt queued request =
  match (queued, request) with
  | Exec_approval ev, Resolved_exec_approval { id; _ } ->
      effective_approval_id ev = id
  | Apply_patch_approval ev, Resolved_file_change_approval { id; _ }
    -> ev.patch_call_id = id
  | ( Elicitation { request_id; params },
      Resolved_mcp_elicitation
        { server_name; request_id = resolved_request_id } )
  | ( Elicitation { request_id; params },
      Resolved_app_sign_in
        { server_name; request_id = resolved_request_id } ) ->
      params.server_name = server_name
      && request_id = resolved_request_id
  | ( Request_permissions ev,
      Resolved_permissions_approval { request_id } ) ->
      ev.permissions_request_id = request_id
  | Request_user_input ev, Resolved_user_input { request_id } ->
      ev.user_input_request_id = request_id
  | _ -> false

let remove_resolved_prompt manager request =
  if not (has_pending_prompt manager) then false
  else
    let original_len = queue_len manager in
    manager.queue <-
      List.filter
        (fun queued -> not (matches_resolved_prompt queued request))
        manager.queue;
    queue_len manager <> original_len
