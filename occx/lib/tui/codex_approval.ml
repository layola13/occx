(* Approval overlay state machine.
   Upstream: codex-rs/tui/src/bottom_pane/approval_overlay.rs
   (ApprovalRequest Exec/Permissions/ApplyPatch/McpElicitation,
   ApprovalOverlay current+queue, exec_options /
   apply_patch_options / permissions_options labels verbatim)
   + approval keymap defaults (y/a/p/d/esc/n/c/o, ctrl-a).
   ococ reuse: lib/mini_service.ml permission state machine,
   lib/tui_dialog.ml selection mechanism at wiring time.
   Rendering + hybrid Once/Always/Reject mapping:
   Codex_approval_render (second pass).
   Depth pass: detail formatting in
   Codex_approval_render.detail_lines_full. Remaining:
   MCP elicitation form fields — approval_overlay.rs. *)

type exec_decision =
  | Accept
  | Accept_for_session
  | Accept_with_execpolicy_amendment of string (* rendered prefix *)
  | Apply_network_policy_amendment of [ `Allow | `Deny ]
  | Decline
  | Cancel

type permissions_decision =
  | Grant_for_turn
  | Grant_for_turn_with_strict_auto_review
  | Grant_for_session
  | Deny_permissions

type decision =
  | Command of exec_decision
  | File_change of exec_decision
  | Permissions of permissions_decision
  | Mcp_elicitation of [ `Accept | `Decline | `Cancel ]

type request =
  | Exec of {
      thread_id : string;
      id : string;
      command : string list;
      reason : string option;
      available_decisions : exec_decision list;
      network_host : string option;
      has_additional_permissions : bool;
    }
  | Permissions_req of {
      thread_id : string;
      request_id : string;
      reason : string option;
    }
  | Apply_patch of {
      thread_id : string;
      id : string;
      reason : string option;
      changed_files : string list;
    }
  | Mcp_elicitation_req of {
      thread_id : string;
      server_name : string;
      request_id : string;
      message : string;
      has_required_fields : bool;
    }

type option_ = {
  label : string;
  decision : decision;
  shortcut_action : string; (* approval keymap action name *)
}

(* exec_options() labels verbatim. *)
let exec_options ~available_decisions ~network ~additional_permissions =
  List.filter_map
    (fun d ->
      match d with
      | Accept ->
          Some
            {
              label =
                (if network then "Yes, just this once" else "Yes, proceed");
              decision = Command Accept;
              shortcut_action = "approve";
            }
      | Accept_with_execpolicy_amendment prefix ->
          if String.contains prefix '\n' || String.contains prefix '\r'
          then None
          else
            Some
              {
                label =
                  Printf.sprintf
                    "Yes, and don't ask again for commands that start with `%s`"
                    prefix;
                decision = Command d;
                shortcut_action = "approve_for_prefix";
              }
      | Accept_for_session ->
          Some
            {
              label =
                (if network then
                   "Yes, and allow this host for this conversation"
                 else if additional_permissions then
                   "Yes, and allow these permissions for this session"
                 else
                   "Yes, and don't ask again for this command in this session");
              decision = Command Accept_for_session;
              shortcut_action = "approve_for_session";
            }
      | Apply_network_policy_amendment `Allow ->
          Some
            {
              label = "Yes, and allow this host in the future";
              decision = Command d;
              shortcut_action = "approve_for_prefix";
            }
      | Apply_network_policy_amendment `Deny ->
          Some
            {
              label = "No, and block this host in the future";
              decision = Command d;
              shortcut_action = "deny";
            }
      | Decline ->
          Some
            {
              label = "No, continue without running it";
              decision = Command Decline;
              shortcut_action = "deny";
            }
      | Cancel ->
          Some
            {
              label = "No, and tell Codex what to do differently";
              decision = Command Cancel;
              shortcut_action = "decline";
            })
    available_decisions

(* apply_patch / permissions option labels verbatim. *)
let apply_patch_options =
  [
    { label = "Yes, proceed"; decision = File_change Accept;
      shortcut_action = "approve" };
    { label = "Yes, and don't ask again for these files";
      decision = File_change Accept_for_session;
      shortcut_action = "approve_for_session" };
    { label = "No, and tell Codex what to do differently";
      decision = File_change Cancel; shortcut_action = "decline" };
  ]

let permissions_options =
  [
    { label = "Yes, grant these permissions for this turn";
      decision = Permissions Grant_for_turn; shortcut_action = "approve" };
    { label = "Yes, grant for this turn with strict auto review";
      decision = Permissions Grant_for_turn_with_strict_auto_review;
      (* upstream hard-codes plain 'r', not a keymap action *)
      shortcut_action = "strict_auto_review_r" };
    { label = "Yes, grant these permissions for this session";
      decision = Permissions Grant_for_session;
      shortcut_action = "approve_for_session" };
    { label = "No, continue without permissions";
      decision = Permissions Deny_permissions; shortcut_action = "deny" };
  ]

let options_for = function
  | Exec { available_decisions; network_host; has_additional_permissions; _ } ->
      exec_options ~available_decisions
        ~network:(network_host <> None)
        ~additional_permissions:has_additional_permissions
  | Permissions_req _ -> permissions_options
  | Apply_patch _ -> apply_patch_options
  | Mcp_elicitation_req { has_required_fields; _ } ->
      (* elicitation_options (approval_overlay.rs): a form
         with required fields offers no Accept row at all;
         Esc is hard-wired to Cancel (never Decline), so
         the decline shortcuts drop Esc (n only) and the
         cancel shortcuts gain it (esc + c). *)
      (if has_required_fields then []
       else
         [ { label = "Accept without optional fields";
             decision = Mcp_elicitation `Accept;
             shortcut_action = "approve" } ])
      @ [
          { label = "Decline and continue";
            decision = Mcp_elicitation `Decline;
            shortcut_action = "decline_without_esc" };
          { label = "Cancel this request";
            decision = Mcp_elicitation `Cancel;
            shortcut_action = "cancel_with_esc" };
        ]

(* ApprovalOverlay: one current request + queue,
   selected index into options. *)
type t = {
  current : request option;
  queue : request list;
  selected : int;
  done_ : bool;
}

let empty = { current = None; queue = []; selected = 0; done_ = false }
let is_active t = t.current <> None

let enqueue t req =
  match t.current with
  | None -> { t with current = Some req; selected = 0; done_ = false }
  | Some _ -> { t with queue = t.queue @ [ req ] }

type outcome =
  | Decided of request * decision * t
  | Moved of t
  | Ignored of t

(* advance_queue (approval_overlay.rs): the next request
   is popped from the BACK of the queue (Vec::pop), so
   queued prompts surface most-recent-first. *)
let advance t =
  match List.rev t.queue with
  | [] -> { current = None; queue = []; selected = 0; done_ = true }
  | next :: rest_rev ->
      { current = Some next; queue = List.rev rest_rev; selected = 0;
        done_ = false }

let decide t opt =
  match t.current with
  | None -> Ignored t
  | Some req -> Decided (req, opt.decision, advance t)

(* cancel_current_request (approval_overlay.rs), reached
   via list.cancel (esc), on_ctrl_c, and -- in this port,
   where the terminal reader synthesises ctrl-d on EOF --
   ctrl-d, so a closed PTY cannot spin the overlay
   forever.  Exec/patch/MCP cancel aborts and clears the
   whole queue; denying permissions answers only the
   current request and the queue advances.  This is NOT
   the same as selecting the Cancel option (n / enter),
   which advances the queue like any other selection. *)
let cancel_current t =
  match t.current with
  | None -> Ignored t
  | Some (Permissions_req _ as req) ->
      Decided (req, Permissions Deny_permissions, advance t)
  | Some (Exec _ as req) ->
      Decided
        ( req,
          Command Cancel,
          { current = None; queue = []; selected = 0; done_ = true } )
  | Some (Apply_patch _ as req) ->
      Decided
        ( req,
          File_change Cancel,
          { current = None; queue = []; selected = 0; done_ = true } )
  | Some (Mcp_elicitation_req _ as req) ->
      Decided
        ( req,
          Mcp_elicitation `Cancel,
          { current = None; queue = []; selected = 0; done_ = true } )

let shortcut_pressed action (ev : Codex_key.event) =
  match action with
  | "strict_auto_review_r" -> ev = Codex_key.plain (Codex_key.Char 'r')
  | "decline_without_esc" ->
      (* decline bindings minus the cancel set: n only *)
      ev = Codex_key.plain (Codex_key.Char 'n')
  | "cancel_with_esc" ->
      ev = Codex_key.plain Codex_key.Esc
      || Codex_key.action_pressed "approval" "cancel" ev
  | _ -> Codex_key.action_pressed "approval" action ev

(* Keys, in upstream order (try_handle_shortcut, then
   ListSelectionView::handle_key_event): list.cancel
   (esc) and ctrl-c/ctrl-d cancel the current request
   before any option shortcut is consulted -- so esc
   cancels even when no Cancel option is offered, and
   never falls through to a decline row.  Then approval
   shortcuts jump-decide (y/p/a/d/n/c/r), list navigation
   wraps (move_up_wrap/move_down_wrap, j/k, ctrl-p/n),
   page/jump clamp, Enter accepts the selection, and
   plain digits 1-9 select-and-accept that row
   (auto_number_shortcuts).  Everything else is ignored:
   the composer behind the overlay sees no input. *)
let handle_key t (ev : Codex_key.event) =
  match t.current with
  | None -> Ignored t
  | Some req ->
      let options = options_for req in
      let n = List.length options in
      let selected = max 0 (min t.selected (n - 1)) in
      if
        Codex_key.action_pressed "list" "cancel" ev
        || ev = Codex_key.with_ctrl (Codex_key.Char 'c')
        || ev = Codex_key.with_ctrl (Codex_key.Char 'd')
      then cancel_current t
      else
        match
          List.find_opt
            (fun o -> shortcut_pressed o.shortcut_action ev)
            options
        with
        | Some o -> decide t o
        | None ->
            if n = 0 then Ignored t
            else if Codex_key.action_pressed "list" "move_down" ev then
              Moved { t with selected = (selected + 1) mod n }
            else if Codex_key.action_pressed "list" "move_up" ev then
              Moved { t with selected = (selected + n - 1) mod n }
            else if Codex_key.action_pressed "list" "page_down" ev then
              (* page step = visible rows (max_popup_rows 8),
                 clamped, no wrap (scroll_state.rs) *)
              Moved
                { t with selected = min (selected + min n 8) (n - 1) }
            else if Codex_key.action_pressed "list" "page_up" ev then
              Moved { t with selected = max (selected - min n 8) 0 }
            else if Codex_key.action_pressed "list" "jump_top" ev then
              Moved { t with selected = 0 }
            else if Codex_key.action_pressed "list" "jump_bottom" ev then
              Moved { t with selected = n - 1 }
            else if Codex_key.action_pressed "list" "accept" ev then
              decide t (List.nth options selected)
            else
              match ev with
              | { Codex_key.code = Codex_key.Char c;
                  modifiers = { ctrl = false; alt = false; _ } }
                when c >= '1' && c <= '9' ->
                  let idx = Char.code c - Char.code '1' in
                  if idx < n then decide t (List.nth options idx)
                  else Ignored t
              | _ -> Ignored t
