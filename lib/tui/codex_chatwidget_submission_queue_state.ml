(* ChatWidget submission + input-queue state machine.
   Upstream: codex-rs/tui/src/chatwidget/input_queue.rs,
   interrupts.rs (queue side), tool_requests.rs approval
   subject, approval_overlay.rs network target, and the
   composer_submission / approval_requests test semantics
   at 52baeae.  This is the executable reducer layer the
   widget applies UI/protocol effects around: queued /
   pending-steer / rejected-steer categories stay separate,
   parent-owned and archived views fail closed, hidden
   shell pastes stay literal through every restore path,
   and approval subjects never leak terminal input.
   ococ overlap: mini pending-input queue shape,
   registered only. *)

(* ---- user message ---- *)

type command_prefix =
  | Prefix_default (* leading ! may be shell *)
  | Prefix_no_shell (* literal: never shell *)

type text_element = {
  range_start : int;
  range_end : int;
  placeholder : string option;
}

type local_image = { placeholder : string; path : string }

type mention_binding = {
  sigil : char;
  mention : string;
  binding_path : string;
}

type user_message = {
  text : string;
  text_elements : text_element list;
  local_images : local_image list;
  remote_image_urls : string list;
  mention_bindings : mention_binding list;
  command_prefix : command_prefix;
}

let message_of_text text =
  { text;
    text_elements = [];
    local_images = [];
    remote_image_urls = [];
    mention_bindings = [];
    command_prefix = Prefix_default }

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let trim s =
  let is_ws = function ' ' | '\t' | '\n' | '\r' -> true | _ -> false in
  let n = String.length s in
  let rec lo i = if i < n && is_ws s.[i] then lo (i + 1) else i in
  let rec hi i = if i > 0 && is_ws s.[i - 1] then hi (i - 1) else i in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

(* What a submission becomes.  A no-shell draft is literal
   even when its text starts with ! (hidden paste, exposed
   bang, image-held bang); a default draft whose trimmed
   text starts with ! is a shell command. *)
type submission =
  | Submit_user_turn of user_message
  | Submit_shell_command of string
  | Submit_nothing

let classify_submission message =
  let trimmed = trim message.text in
  if
    trimmed = "" && message.local_images = []
    && message.remote_image_urls = []
  then Submit_nothing
  else if
    message.command_prefix = Prefix_default
    && starts_with trimmed "!"
    && String.length trimmed > 1
  then
    Submit_shell_command
      (trim (String.sub trimmed 1 (String.length trimmed - 1)))
  else Submit_user_turn { message with text = trimmed }

(* ---- input queue (input_queue.rs) ---- *)

type queued_action = Queued_plain | Queued_literal

type delivery = Delivery_unsent | Delivery_awaiting_dispatch of string

type queued_message = {
  queued : user_message;
  action : queued_action;
  delivery : delivery;
  protect_draft_on_recall : bool;
  pending_pastes : (string * string) list;
}

let queued_of_message queued =
  { queued;
    action = Queued_plain;
    delivery = Delivery_unsent;
    protect_draft_on_recall = false;
    pending_pastes = [] }

let queued_is_unconfirmed q =
  match q.delivery with Delivery_awaiting_dispatch _ -> true | _ -> false

type pending_steer = {
  client_id : string;
  admitted_turn_id : string option;
  retry_on_interrupt : bool;
  needs_confirmation : bool;
  steer_message : user_message;
}

type history_record = History_user_text | History_rendered of string

type input_queue_state = {
  mutable awaiting_dispatch : string list;
  mutable startup_submission : user_message option;
  mutable queued_user_messages : queued_message list;
  mutable queued_history_records : history_record list;
  mutable user_turn_pending_start : bool;
  mutable pending_client_id : string option;
  mutable pending_history_record : history_record option;
  mutable rejected_steers : user_message list;
  mutable rejected_history_records : history_record list;
  mutable pending_steers : pending_steer list;
  mutable submit_pending_steers_after_interrupt : bool;
  mutable suppress_queue_autosend : bool;
  mutable wait_for_picker : bool;
  mutable transcript_copy_active : bool;
  mutable resume_handoff_active : bool;
  mutable rate_limit_recovery_pending : bool;
  mutable recovered_queue : bool;
  mutable recovered_answers : bool;
  mutable pending_compact : bool;
}

let empty_queue () =
  { awaiting_dispatch = [];
    startup_submission = None;
    queued_user_messages = [];
    queued_history_records = [];
    user_turn_pending_start = false;
    pending_client_id = None;
    pending_history_record = None;
    rejected_steers = [];
    rejected_history_records = [];
    pending_steers = [];
    submit_pending_steers_after_interrupt = false;
    suppress_queue_autosend = false;
    wait_for_picker = false;
    transcript_copy_active = false;
    resume_handoff_active = false;
    rate_limit_recovery_pending = false;
    recovered_queue = false;
    recovered_answers = false;
    pending_compact = false }

(* clear() resets every queue and submission flag;
   suppression / picker / pause ownership is not queue
   state and survives, matching upstream field list. *)
let clear_queue q =
  q.awaiting_dispatch <- [];
  q.startup_submission <- None;
  q.recovered_queue <- false;
  q.recovered_answers <- false;
  q.queued_user_messages <- [];
  q.queued_history_records <- [];
  q.user_turn_pending_start <- false;
  q.pending_client_id <- None;
  q.pending_history_record <- None;
  q.rejected_steers <- [];
  q.rejected_history_records <- [];
  q.pending_steers <- [];
  q.submit_pending_steers_after_interrupt <- false;
  q.rate_limit_recovery_pending <- false

let preview_text message = function
  | Some (History_rendered rendered) -> rendered
  | _ -> message.text

type pending_preview = {
  preview_queued : string list;
  preview_pending_steers : string list;
  preview_rejected : string list;
}

let preview q =
  { preview_queued =
      List.mapi
        (fun i m ->
          preview_text m.queued
            (List.nth_opt q.queued_history_records i))
        q.queued_user_messages;
    preview_pending_steers =
      List.map (fun s -> s.steer_message.text) q.pending_steers;
    preview_rejected =
      List.mapi
        (fun i m ->
          preview_text m (List.nth_opt q.rejected_history_records i))
        q.rejected_steers }

let submissions_paused q =
  q.suppress_queue_autosend || q.transcript_copy_active
  || q.resume_handoff_active

let has_unconfirmed_messages q =
  List.exists queued_is_unconfirmed q.queued_user_messages
  || List.exists (fun s -> s.needs_confirmation) q.pending_steers

let has_queued_follow_up q =
  q.rejected_steers <> [] || q.queued_user_messages <> []

let take_pending_steer q client_id =
  let rec go acc = function
    | [] -> None
    | s :: rest when s.client_id = client_id ->
        q.pending_steers <- List.rev_append acc rest;
        Some s
    | s :: rest -> go (s :: acc) rest
  in
  go [] q.pending_steers

(* maybe_send_next_queued_input gate: fail closed while
   parent-owned, archived, paused, recovered, waiting on
   a picker, or a compact is pending. *)
type drain_context = {
  parent_owned : bool;
  archived : bool;
  task_running : bool;
}

let can_drain q ctx =
  (not ctx.parent_owned) && (not ctx.archived)
  && (not ctx.task_running)
  && (not (submissions_paused q))
  && (not q.recovered_queue) && (not q.wait_for_picker)
  && (not q.pending_compact)
  && not q.rate_limit_recovery_pending

let maybe_send_next q ctx =
  if not (can_drain q ctx) then None
  else
    match q.rejected_steers with
    | m :: rest ->
        q.rejected_steers <- rest;
        (match q.rejected_history_records with
         | _ :: r -> q.rejected_history_records <- r
         | [] -> ());
        Some m
    | [] -> (
        match q.queued_user_messages with
        | [] -> None
        | m :: rest ->
            q.queued_user_messages <- rest;
            (match q.queued_history_records with
             | _ :: r -> q.queued_history_records <- r
             | [] -> ());
            Some m.queued)

(* Edit-most-recent-queued: pops the last queued message
   into the composer; earlier queue order is preserved.
   Unbound edit binding never falls back to a default. *)
type queued_edit_binding = Edit_bound of string list | Edit_unbound

let default_queued_edit_keys = [ "shift+left"; "alt+up" ]

let queued_edit_hint = function
  | Edit_unbound -> None
  | Edit_bound [] -> None
  | Edit_bound (first :: _) -> Some (first ^ " edit last queued message")

let edit_most_recent_queued q ~binding ~pressed =
  let allowed =
    match binding with
    | Edit_unbound -> false
    | Edit_bound keys -> List.mem pressed keys
  in
  if not allowed then None
  else
    match List.rev q.queued_user_messages with
    | [] -> None
    | last :: rev_rest ->
        q.queued_user_messages <- List.rev rev_rest;
        q.queued_history_records <-
          (match List.rev q.queued_history_records with
           | _ :: r -> List.rev r
           | [] -> []);
        Some last.queued

(* Interrupt restore: queued messages join in order ahead
   of the existing draft; queue clears, recovered flag
   resets, nothing auto-submits.  Archived views keep the
   pending steer parked instead. *)
let interrupt_restore q ~draft ~archived =
  if archived then draft
  else
    let texts = List.map (fun m -> m.queued.text) q.queued_user_messages in
    q.queued_user_messages <- [];
    q.queued_history_records <- [];
    q.recovered_queue <- false;
    match (texts, draft) with
    | [], d -> d
    | _, "" -> String.concat "\n" texts
    | _, d -> String.concat "\n" texts ^ "\n" ^ d

(* Provider error: only the rejected steer moves to the
   rejected queue and autosend suppresses; an accepted
   steer stays pending.  A rejected initial prompt goes
   back to the queued texts and pending-start clears. *)
let provider_error_recover_steer q client_id =
  match take_pending_steer q client_id with
  | None -> false
  | Some steer ->
      q.rejected_steers <- q.rejected_steers @ [ steer.steer_message ];
      q.suppress_queue_autosend <- true;
      true

let provider_error_recover_initial q message =
  q.queued_user_messages <-
    q.queued_user_messages @ [ queued_of_message message ];
  q.user_turn_pending_start <- false;
  q.pending_client_id <- None

(* ---- composer submission gate ---- *)

type enter_context = {
  modal_active : bool;
  input_disabled : bool;
  parent_owned : bool;
  archived : bool;
  disconnected : bool;
  task_running : bool;
  shift_enter : bool;
}

let idle_enter =
  { modal_active = false;
    input_disabled = false;
    parent_owned = false;
    archived = false;
    disconnected = false;
    task_running = false;
    shift_enter = false }

type enter_action =
  | Enter_submit of submission
  | Enter_queue of user_message
  | Enter_noop

(* Enter fails closed under modal / disabled / parent-
   owned / archived; shift-enter never submits; empty
   enter during a task queues nothing; remote-images-only
   is a real submission with empty text. *)
let enter_action ctx message =
  if
    ctx.modal_active || ctx.input_disabled || ctx.parent_owned
    || ctx.archived || ctx.shift_enter
  then Enter_noop
  else
    match classify_submission message with
    | Submit_nothing -> Enter_noop
    | submission ->
        if ctx.task_running || ctx.disconnected then
          Enter_queue message
        else Enter_submit submission

(* Tab while disconnected queues ordinary input but an
   exact /exit stays in the composer, never the queue. *)
let disconnected_tab_action message =
  if trim message.text = "/exit" then Enter_noop
  else Enter_queue message

(* Parent-owned: direct input, slash/shell commands,
   submit_op and settings shortcuts are all blocked;
   the draft is preserved untouched. *)
let parent_owned_blocks_submission text =
  let t = trim text in
  t <> ""

let parent_owned_blocks_settings_key = function
  | "backtab" | "alt+." | "alt+," -> true
  | _ -> false

(* Initial prompt restore: disconnect / parent-owned /
   archived never submit it; it lands ahead of the typed
   draft. *)
let restore_initial_prompt ~initial ~draft =
  match (initial, draft) with
  | None, d -> d
  | Some prompt, "" -> prompt
  | Some prompt, d -> prompt ^ "\n" ^ d

(* Output-free interrupt keeps the submitted prompt in
   history and opens a blank composer.  With a pending
   steer, Esc first leaves vim insert mode; only the
   second Esc interrupts and arms steer resubmission. *)
type esc_action =
  | Esc_leave_vim_insert
  | Esc_interrupt_resubmit_steers
  | Esc_interrupt

let esc_action ~vim_insert ~has_pending_steer =
  if vim_insert then Esc_leave_vim_insert
  else if has_pending_steer then Esc_interrupt_resubmit_steers
  else Esc_interrupt

(* ---- placeholder remap ---- *)

(* Remap local-image placeholders to fresh labels in
   attachment order, rewriting text and element ranges;
   elements without a placeholder are matched by the
   byte range they cover.  Remote urls pass through. *)
let remap_placeholders message ~next_label =
  let label = ref next_label in
  let mapping =
    List.map
      (fun img ->
        let fresh = Printf.sprintf "[Image #%d]" !label in
        incr label;
        (img, fresh))
      message.local_images
  in
  let replace_all text =
    List.fold_left
      (fun acc (img, fresh) ->
        let old = img.placeholder in
        let n = String.length old and h = String.length acc in
        let buf = Buffer.create h in
        let rec go i =
          if i >= h then ()
          else if i + n <= h && String.sub acc i n = old then begin
            Buffer.add_string buf fresh;
            go (i + n)
          end
          else begin
            Buffer.add_char buf acc.[i];
            go (i + 1)
          end
        in
        go 0;
        Buffer.contents buf)
      text mapping
  in
  (* Element ranges shift by the length delta of every
     replacement before them; placeholder identity comes
     from the covered text when the element has none. *)
  let new_text = replace_all message.text in
  let elements =
    List.map
      (fun el ->
        let covered =
          let len = el.range_end - el.range_start in
          if
            el.range_start >= 0 && len >= 0
            && el.range_start + len <= String.length message.text
          then String.sub message.text el.range_start len
          else ""
        in
        let identity =
          match el.placeholder with Some p -> p | None -> covered
        in
        match
          List.find_opt (fun (img, _) -> img.placeholder = identity)
            mapping
        with
        | None -> el
        | Some (_, fresh) ->
            (* locate fresh label occurrence matching the
               original ordering among identical labels is
               unnecessary: labels are unique per image *)
            let rec find_from i =
              let n = String.length fresh in
              if i + n > String.length new_text then el.range_start
              else if String.sub new_text i n = fresh then i
              else find_from (i + 1)
            in
            let start = find_from 0 in
            { range_start = start;
              range_end = start + String.length fresh;
              placeholder = Some fresh })
      message.text_elements
  in
  ( { message with
      text = new_text;
      text_elements = elements;
      local_images =
        List.map
          (fun (img, fresh) -> { img with placeholder = fresh })
          mapping },
    !label )

(* ---- mention selection ---- *)

type skill_entry = { skill_name : string; skill_path : string }

type connector_entry = {
  connector_id : string;
  connector_name : string;
  is_accessible : bool;
}

(* Selected duplicate skill: the mention binding path
   wins over catalog order.  A plugin @mention does not
   suppress a same-name $skill.  Inaccessible app
   mentions from bindings are ignored entirely. *)
let select_skill_paths ~skills ~bindings ~text =
  let bound =
    List.filter_map
      (fun b ->
        if b.sigil = '$' then
          match
            List.find_opt
              (fun s -> s.skill_path = b.binding_path)
              skills
          with
          | Some s -> Some s.skill_path
          | None -> None
        else None)
      bindings
  in
  if bound <> [] then bound
  else
    List.filter_map
      (fun s ->
        if
          starts_with text ("$" ^ s.skill_name)
          || String.length text > 0
             && (let needle = "$" ^ s.skill_name in
                 let n = String.length needle
                 and h = String.length text in
                 let rec go i =
                   i + n <= h
                   && (String.sub text i n = needle || go (i + 1))
                 in
                 go 0)
        then Some s.skill_path
        else None)
      skills

let accessible_app_mentions ~connectors ~bindings =
  List.filter_map
    (fun b ->
      if starts_with b.binding_path "app://" then
        let id =
          String.sub b.binding_path 6
            (String.length b.binding_path - 6)
        in
        match
          List.find_opt (fun c -> c.connector_id = id) connectors
        with
        | Some c when c.is_accessible -> Some b
        | _ -> None
      else Some b)
    bindings

(* ---- display flattening ---- *)

type user_input =
  | Input_text of string * text_element list
  | Input_remote_image of string
  | Input_local_image of string
  | Input_skill of string * string
  | Input_mention of string * string

type display_message = {
  display_text : string;
  display_elements : text_element list;
  display_local_images : string list;
  display_remote_images : string list;
}

let ide_context_marker = "## My request for Codex:\n"

(* Flatten inputs to the displayed message: text joins,
   element ranges rebase, a placeholder-less element
   takes its covered text as placeholder, images collect
   in order, skill/mention inputs add no text, and IDE
   prompt context is hidden (ranges rebased past it). *)
let display_from_inputs inputs =
  let text = Buffer.create 64 in
  let elements = ref [] in
  let local = ref [] in
  let remote = ref [] in
  List.iter
    (function
      | Input_text (t, els) ->
          let base = Buffer.length text in
          Buffer.add_string text t;
          List.iter
            (fun (el : text_element) ->
              let placeholder =
                match el.placeholder with
                | Some s -> Some s
                | None ->
                    let len = el.range_end - el.range_start in
                    if
                      el.range_start >= 0 && len >= 0
                      && el.range_start + len <= String.length t
                    then
                      Some (String.sub t el.range_start len)
                    else None
              in
              elements :=
                { range_start = base + el.range_start;
                  range_end = base + el.range_end;
                  placeholder }
                :: !elements)
            els
      | Input_remote_image url -> remote := url :: !remote
      | Input_local_image path -> local := path :: !local
      | Input_skill _ | Input_mention _ -> ())
    inputs;
  let full = Buffer.contents text in
  let els = List.rev !elements in
  let strip_context () =
    let marker = ide_context_marker in
    let n = String.length marker and h = String.length full in
    let rec find i =
      if i + n > h then None
      else if String.sub full i n = marker then Some (i + n)
      else find (i + 1)
    in
    match find 0 with
    | Some cut when starts_with full "# Context from my IDE setup:" ->
        ( String.sub full cut (h - cut),
          List.filter_map
            (fun el ->
              if el.range_start >= cut then
                Some
                  { el with
                    range_start = el.range_start - cut;
                    range_end = el.range_end - cut }
              else None)
            els )
    | _ -> (full, els)
  in
  let display_text, display_elements = strip_context () in
  { display_text;
    display_elements;
    display_local_images = List.rev !local;
    display_remote_images = List.rev !remote }

(* ---- approval subject (tool_requests.rs) ---- *)

type approval_kind = Approval_exec | Approval_write_stdin

type network_context = { host : string; protocol : string }

(* Notification subject: write-stdin never shows the
   terminal input, network shows host only, otherwise
   the shell-stripped command. *)
let approval_notification_subject ~kind ~network ~command =
  match kind with
  | Approval_write_stdin -> "send terminal input"
  | Approval_exec -> (
      match network with
      | Some ctx -> "network access to " ^ ctx.host
      | None -> Codex_app_info_backend_cli.strip_bash_lc command)

let approval_notification_display subject =
  "Approval requested: " ^ subject

(* Decision-cell network target: a network-access command
   target wins; otherwise scheme://host from context. *)
let network_approval_command_target = function
  | [ "network-access"; target ] when target <> "" -> Some target
  | [ single ] ->
      if starts_with single "network-access " then
        let target =
          String.sub single 15 (String.length single - 15)
        in
        if target = "" then None else Some target
      else None
  | _ -> None

let network_approval_target ctx command =
  match network_approval_command_target command with
  | Some target -> target
  | None ->
      let scheme =
        match ctx.protocol with
        | "Http" -> "http"
        | "Https" -> "https"
        | "Socks5Tcp" -> "socks5-tcp"
        | "Socks5Udp" -> "socks5-udp"
        | other -> other
      in
      scheme ^ "://" ^ ctx.host

(* App-server params -> approval request conversion keeps
   permissions context verbatim and splits a shell-wrapped
   command string back into argv. *)
type additional_permissions = {
  network_enabled : bool option;
  fs_read : string list option;
  fs_write : string list option;
}

type exec_approval_request = {
  request_kind : approval_kind;
  call_id : string;
  approval_id : string option;
  environment_id : string option;
  command : string list;
  network : network_context option;
  permissions : additional_permissions option;
}

let effective_approval_id request =
  match request.approval_id with
  | Some id -> id
  | None -> request.call_id

let exec_approval_from_params ~kind ~call_id ~approval_id
    ~environment_id ~command_string ~network ~permissions =
  { request_kind = kind;
    call_id;
    approval_id;
    environment_id;
    command =
      (match command_string with
       | None -> []
       | Some s -> Codex_app_info_backend_cli.split_command_string s);
    network;
    permissions }
