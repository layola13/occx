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
   queued prompts surface most-recent-first.  Kept as
   the fallback for decisions the overlay shape cannot
   represent (see wiring note below). *)
let advance t =
  match List.rev t.queue with
  | [] -> { current = None; queue = []; selected = 0; done_ = true }
  | next :: rest_rev ->
      { current = Some next; queue = List.rev rest_rev; selected = 0;
        done_ = false }

(* ---- live wiring to the overlay state machine ----
   Close round B: selection application, shortcut
   dispatch, cancel and queue advance are delegated to
   Codex_approval_overlay_surface, the transcribed
   approval_overlay.rs state machine (apply_selection /
   try_handle_shortcut / cancel_current_request /
   advance_queue, pop-from-back).  This module converts
   between the live request/decision shapes and the
   overlay shapes and projects the overlay back;
   navigation / enter / digit handling stays here (the
   ListSelectionView host side upstream), and enqueue
   stays here because the live first prompt surfaces
   immediately rather than through the queue.
   Registered conversion limits: the live request
   carries no thread label, environment or permissions
   profile, so labels are None and the profile is a
   sentinel that only distinguishes grant from deny in
   the overlay effect stream (never rendered or
   persisted); a network-policy amendment is encoded
   by action because the live decision carries no
   amendment id; file-change amendment decisions,
   which options_for never produces, fall back to the
   local advance above. *)
module Overlay = Codex_approval_overlay_surface
module Chord = Codex_keymap_chord_context_surface
module Runtime_keymap = Codex_keymap_runtime_surface

let chord_binding_of_keymap (b : Codex_keymap.binding) =
  let modifiers =
    List.fold_left
      (fun acc part ->
        acc
        lor
        match part with
        | "shift" -> Chord.modifier_shift
        | "ctrl" | "control" -> Chord.modifier_control
        | "alt" -> Chord.modifier_alt
        | "super" -> Chord.modifier_super
        | _ -> 0)
      0
      (String.split_on_char '+' b.modifiers)
  in
  let code =
    match b.key with
    | "Esc" -> Some Chord.Esc
    | "Enter" -> Some Chord.Enter
    | "Tab" -> Some Chord.Tab
    | "Backspace" -> Some Chord.Backspace
    | k when String.length k = 1 -> Some (Chord.Char k.[0])
    | _ -> None
  in
  Option.map (fun code -> Chord.binding code modifiers) code

let overlay_bindings context action =
  List.filter_map chord_binding_of_keymap
    (Codex_keymap.bindings_for context action)

let overlay_keymaps () =
  let approval_table =
    List.map
      (fun action -> (action, overlay_bindings "approval" action))
      [ "open_fullscreen"; "open_thread"; "approve";
        "approve_for_session"; "approve_for_prefix"; "deny";
        "decline"; "cancel" ]
  in
  let list_table =
    List.map
      (fun action -> (action, overlay_bindings "list" action))
      [ "accept"; "cancel" ]
  in
  ( { Runtime_keymap.approval_table;
      approval_chord_hints = Chord.chord_keymap_default () },
    { Runtime_keymap.list_table;
      list_chord_hints = Chord.chord_keymap_default () } )

(* Shortcut bindings per live option action, mirroring
   shortcut_pressed below. *)
let option_shortcuts = function
  | "strict_auto_review_r" -> [ Chord.plain (Chord.Char 'r') ]
  | "decline_without_esc" -> [ Chord.plain (Chord.Char 'n') ]
  | "cancel_with_esc" ->
      Chord.plain Chord.Esc :: overlay_bindings "approval" "cancel"
  | action -> overlay_bindings "approval" action

let overlay_exec_decision = function
  | Accept -> Some Overlay.Command_accept
  | Accept_for_session -> Some Overlay.Command_accept_for_session
  | Accept_with_execpolicy_amendment prefix ->
      Some (Overlay.Command_accept_with_execpolicy_amendment prefix)
  | Apply_network_policy_amendment `Allow ->
      Some (Overlay.Command_apply_network_policy_amendment "allow")
  | Apply_network_policy_amendment `Deny ->
      Some (Overlay.Command_apply_network_policy_amendment "deny")
  | Decline -> Some Overlay.Command_decline
  | Cancel -> Some Overlay.Command_cancel

let exec_decision_of_overlay = function
  | Overlay.Command_accept -> Accept
  | Overlay.Command_accept_for_session -> Accept_for_session
  | Overlay.Command_accept_with_execpolicy_amendment prefix ->
      Accept_with_execpolicy_amendment prefix
  | Overlay.Command_apply_network_policy_amendment "deny" ->
      Apply_network_policy_amendment `Deny
  | Overlay.Command_apply_network_policy_amendment _ ->
      Apply_network_policy_amendment `Allow
  | Overlay.Command_decline -> Decline
  | Overlay.Command_cancel -> Cancel

let overlay_decision = function
  | Command d ->
      Option.map (fun d -> Overlay.Decision_command d)
        (overlay_exec_decision d)
  | File_change Accept ->
      Some (Overlay.Decision_file_change Overlay.File_change_accept)
  | File_change Accept_for_session ->
      Some
        (Overlay.Decision_file_change
           Overlay.File_change_accept_for_session)
  | File_change Decline ->
      Some (Overlay.Decision_file_change Overlay.File_change_decline)
  | File_change Cancel ->
      Some (Overlay.Decision_file_change Overlay.File_change_cancel)
  | File_change _ -> None
  | Permissions Grant_for_turn ->
      Some (Overlay.Decision_permissions Overlay.Grant_for_turn)
  | Permissions Grant_for_turn_with_strict_auto_review ->
      Some
        (Overlay.Decision_permissions
           Overlay.Grant_for_turn_with_strict_auto_review)
  | Permissions Grant_for_session ->
      Some (Overlay.Decision_permissions Overlay.Grant_for_session)
  | Permissions Deny_permissions ->
      Some (Overlay.Decision_permissions Overlay.Permissions_deny)
  | Mcp_elicitation `Accept ->
      Some
        (Overlay.Decision_mcp_elicitation Overlay.Elicitation_accept)
  | Mcp_elicitation `Decline ->
      Some
        (Overlay.Decision_mcp_elicitation Overlay.Elicitation_decline)
  | Mcp_elicitation `Cancel ->
      Some
        (Overlay.Decision_mcp_elicitation Overlay.Elicitation_cancel)

let overlay_options req =
  List.filter_map
    (fun (o : option_) ->
      Option.map
        (fun decision ->
          { Overlay.option_label = o.label;
            option_decision = decision;
            option_shortcuts = option_shortcuts o.shortcut_action })
        (overlay_decision o.decision))
    (options_for req)

(* Sentinel profile: see wiring note. *)
let overlay_permissions_profile =
  { Overlay.network_enabled = Some true;
    file_system_entries = None }

let overlay_request = function
  | Exec
      { thread_id; id; command; reason; available_decisions;
        network_host; has_additional_permissions } ->
      Overlay.Exec_request
        { exec_kind = Overlay.Command_kind;
          exec_thread_id = thread_id;
          exec_thread_label = None;
          exec_id = id;
          exec_environment_id = None;
          exec_command = command;
          exec_reason = reason;
          exec_available_decisions =
            List.filter_map overlay_exec_decision available_decisions;
          exec_network_approval_context =
            Option.map
              (fun host ->
                { Overlay.protocol = Overlay.Protocol_https; host })
              network_host;
          exec_additional_permissions =
            (if has_additional_permissions then
               Some overlay_permissions_profile
             else None) }
  | Permissions_req { thread_id; request_id; reason } ->
      Overlay.Permissions_request
        { perm_thread_id = thread_id;
          perm_thread_label = None;
          perm_request_id = request_id;
          perm_environment_id = None;
          perm_reason = reason;
          perm_permissions = overlay_permissions_profile }
  | Apply_patch { thread_id; id; reason; changed_files } ->
      Overlay.Apply_patch_request
        { patch_thread_id = thread_id;
          patch_thread_label = None;
          patch_id = id;
          patch_reason = reason;
          patch_cwd = None;
          patch_changes =
            List.map
              (fun change_path -> { Overlay.change_path })
              changed_files }
  | Mcp_elicitation_req
      { thread_id; server_name; request_id; message;
        has_required_fields } ->
      Overlay.Mcp_elicitation_request
        { elicitation_has_required_fields = has_required_fields;
          elicitation_thread_id = thread_id;
          elicitation_thread_label = None;
          elicitation_server_name = server_name;
          elicitation_environment_id = None;
          elicitation_request_id = request_id;
          elicitation_message = message }

let request_of_overlay = function
  | Overlay.Exec_request r ->
      Exec
        { thread_id = r.exec_thread_id;
          id = r.exec_id;
          command = r.exec_command;
          reason = r.exec_reason;
          available_decisions =
            List.map exec_decision_of_overlay
              r.exec_available_decisions;
          network_host =
            Option.map
              (fun (c : Overlay.network_approval_context) -> c.host)
              r.exec_network_approval_context;
          has_additional_permissions =
            r.exec_additional_permissions <> None }
  | Overlay.Permissions_request r ->
      Permissions_req
        { thread_id = r.perm_thread_id;
          request_id = r.perm_request_id;
          reason = r.perm_reason }
  | Overlay.Apply_patch_request r ->
      Apply_patch
        { thread_id = r.patch_thread_id;
          id = r.patch_id;
          reason = r.patch_reason;
          changed_files =
            List.map
              (fun (c : Overlay.file_update_change) -> c.change_path)
              r.patch_changes }
  | Overlay.Mcp_elicitation_request r ->
      Mcp_elicitation_req
        { thread_id = r.elicitation_thread_id;
          server_name = r.elicitation_server_name;
          request_id = r.elicitation_request_id;
          message = r.elicitation_message;
          has_required_fields = r.elicitation_has_required_fields }

let overlay_of_t t req =
  let approval_keymap, list_keymap = overlay_keymaps () in
  { Overlay.current_request = Some (overlay_request req);
    queue = List.map overlay_request t.queue;
    options = overlay_options req;
    queued_prompt_needs_draw = false;
    done_ = t.done_;
    approval_keymap;
    list_keymap;
    effects = [] }

let build_overlay_options overlay_req =
  overlay_options (request_of_overlay overlay_req)

let t_of_overlay (overlay : Overlay.approval_overlay) =
  if overlay.done_ then
    { current = None; queue = []; selected = 0; done_ = true }
  else
    { current = Option.map request_of_overlay overlay.current_request;
      queue = List.map request_of_overlay overlay.queue;
      selected = 0;
      done_ = false }

(* The decision the overlay emitted, if any.  A
   permissions response carrying the sentinel profile
   is a grant; the empty profile is the deny. *)
let decision_of_effects effects =
  List.find_map
    (function
      | Overlay.Exec_approval (_, _, d) ->
          Some (Command (exec_decision_of_overlay d))
      | Overlay.Patch_approval (_, _, d) ->
          Some
            (File_change
               (match d with
                | Overlay.File_change_accept -> Accept
                | Overlay.File_change_accept_for_session ->
                    Accept_for_session
                | Overlay.File_change_decline -> Decline
                | Overlay.File_change_cancel -> Cancel))
      | Overlay.Request_permissions_response
          (_, _, profile, scope, strict) ->
          Some
            (Permissions
               (if profile = overlay_permissions_profile then
                  match scope with
                  | `Session -> Grant_for_session
                  | `Turn ->
                      if strict then
                        Grant_for_turn_with_strict_auto_review
                      else Grant_for_turn
                else Deny_permissions))
      | Overlay.Resolve_elicitation (_, _, _, action) ->
          Some
            (Mcp_elicitation
               (match action with
                | Overlay.Elicitation_accept -> `Accept
                | Overlay.Elicitation_decline -> `Decline
                | Overlay.Elicitation_cancel -> `Cancel))
      | Overlay.Insert_history_cell _
      | Overlay.Full_screen_approval_request _
      | Overlay.Select_agent_thread _ -> None)
    effects

let outcome_of_overlay t req overlay =
  match decision_of_effects overlay.Overlay.effects with
  | Some decision -> Decided (req, decision, t_of_overlay overlay)
  | None -> Ignored t

let decide t opt =
  match t.current with
  | None -> Ignored t
  | Some req -> (
      let options = options_for req in
      let index =
        let rec go i = function
          | [] -> None
          | (o : option_) :: rest ->
              if o.label = opt.label && o.decision = opt.decision
              then Some i
              else go (i + 1) rest
        in
        go 0 options
      in
      match (index, overlay_decision opt.decision) with
      | Some idx, Some _ ->
          let overlay = overlay_of_t t req in
          Overlay.apply_selection ~build_options:build_overlay_options
            overlay idx;
          outcome_of_overlay t req overlay
      | _ -> Decided (req, opt.decision, advance t))

(* cancel_current_request (approval_overlay.rs), reached
   via list.cancel (esc), on_ctrl_c, and -- in this port,
   where the terminal reader synthesises ctrl-d on EOF --
   ctrl-d, so a closed PTY cannot spin the overlay
   forever.  Exec/patch/MCP cancel aborts and clears the
   whole queue; denying permissions answers only the
   current request and the queue advances.  This is NOT
   the same as selecting the Cancel option (n / enter),
   which advances the queue like any other selection.
   Delegated to the overlay state machine. *)
let cancel_current t =
  match t.current with
  | None -> Ignored t
  | Some req ->
      let overlay = overlay_of_t t req in
      Overlay.cancel_current_request
        ~build_options:build_overlay_options overlay;
      outcome_of_overlay t req overlay

(* Footer hint text for the live paint, composed by
   the overlay state machine (approval_footer_hint):
   accept/cancel primary hints from the list keymap,
   plus the open-thread affordance for labelled
   threads (the live request carries no label yet, so
   that arm is registered, not reachable). *)
let footer_hint_text req =
  let approval_keymap, list_keymap = overlay_keymaps () in
  let hint_text = function
    | Chord.Hint_single { Chord.code; _ } -> (
        match code with
        | Chord.Enter -> "enter"
        | Chord.Esc -> "esc"
        | Chord.Tab -> "tab"
        | Chord.Back_tab -> "backtab"
        | Chord.Backspace -> "backspace"
        | Chord.Char c -> String.make 1 c
        | Chord.F n -> "f" ^ string_of_int n
        | Chord.Other_key name -> name)
    | Chord.Hint_chord _ -> ""
  in
  let accept_cancel_hint_line accept accept_label cancel cancel_label =
    let first =
      match accept with
      | Some hint -> [ "Press " ^ hint_text hint ^ " " ^ accept_label ]
      | None -> []
    in
    let second =
      match cancel with
      | Some hint ->
          [ (if first = [] then "Press " else " or ")
            ^ hint_text hint ^ " " ^ cancel_label ]
      | None -> []
    in
    first @ second
  in
  Overlay.approval_footer_hint ~accept_cancel_hint_line ~hint_text
    ~parse_keybinding:(fun _ -> None)
    (overlay_request req) approval_keymap list_keymap
  |> String.concat ""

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
let chord_event_of_key (ev : Codex_key.event) =
  let code =
    match ev.code with
    | Codex_key.Char c -> Chord.Char c
    | Codex_key.Enter -> Chord.Enter
    | Codex_key.Tab -> Chord.Tab
    | Codex_key.Esc -> Chord.Esc
    | Codex_key.Backspace -> Chord.Backspace
    | Codex_key.F n -> Chord.F n
    | _ -> Chord.Other_key "other"
  in
  let modifiers =
    (if ev.modifiers.shift then Chord.modifier_shift else 0)
    lor (if ev.modifiers.ctrl then Chord.modifier_control else 0)
    lor (if ev.modifiers.alt then Chord.modifier_alt else 0)
    lor (if ev.modifiers.super_ then Chord.modifier_super else 0)
  in
  { Chord.event_code = code;
    event_modifiers = modifiers;
    event_kind = `Press }

let handle_key t (ev : Codex_key.event) =
  match t.current with
  | None -> Ignored t
  | Some req ->
      let options = options_for req in
      let n = List.length options in
      let selected = max 0 (min t.selected (n - 1)) in
      if
        ev = Codex_key.with_ctrl (Codex_key.Char 'c')
        || ev = Codex_key.with_ctrl (Codex_key.Char 'd')
      then cancel_current t
      else
        (* Shortcut dispatch delegated to the overlay
           state machine (try_handle_shortcut): fullscreen
           and open-thread first (no live surface yet, so
           those effects decide nothing), then list.cancel
           (esc), then the option shortcuts.  Everything
           else falls through to list navigation below;
           the composer behind the overlay sees no input. *)
        let overlay = overlay_of_t t req in
        if
          Overlay.try_handle_shortcut
            ~build_options:build_overlay_options overlay
            (chord_event_of_key ev)
        then outcome_of_overlay t req overlay
        else if n = 0 then Ignored t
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
