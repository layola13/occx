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
  | Mcp_elicitation_req _ ->
      (* labels verbatim; required-fields form: codex_elicitation_form.ml,
         approval_overlay.rs mcp_elicitation_options *)
      [
        { label = "Accept without optional fields";
          decision = Mcp_elicitation `Accept; shortcut_action = "approve" };
        { label = "Decline and continue";
          decision = Mcp_elicitation `Decline; shortcut_action = "decline" };
        { label = "Cancel this request";
          decision = Mcp_elicitation `Cancel; shortcut_action = "cancel" };
      ]

(* ApprovalOverlay: one current request + FIFO queue,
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

let decide t opt =
  match t.current with
  | None -> Ignored t
  | Some req ->
      let next, queue =
        match t.queue with [] -> (None, []) | h :: rest -> (Some h, rest)
      in
      Decided
        ( req,
          opt.decision,
          { current = next; queue; selected = 0; done_ = next = None } )

(* Keys: list navigation (up/down, j/k via list keymap),
   Enter accepts selected, approval shortcuts jump-decide. *)
let handle_key t (ev : Codex_key.event) =
  match t.current with
  | None -> Ignored t
  | Some req ->
      let options = options_for req in
      let n = List.length options in
      if Codex_key.action_pressed "list" "move_down" ev then
        Moved { t with selected = min (t.selected + 1) (n - 1) }
      else if Codex_key.action_pressed "list" "move_up" ev then
        Moved { t with selected = max (t.selected - 1) 0 }
      else if Codex_key.action_pressed "list" "accept" ev then
        decide t (List.nth options t.selected)
      else
        match
          List.find_opt
            (fun o ->
              if o.shortcut_action = "strict_auto_review_r" then
                ev = Codex_key.plain (Codex_key.Char 'r')
              else
                Codex_key.action_pressed "approval" o.shortcut_action ev)
            options
        with
        | Some o -> decide t o
        | None -> Ignored t
