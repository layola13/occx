(* Approval overlay: request records, queue state machine,
   decision dispatch, shortcut handling, footer hint, header
   lines, permission-rule formatting and option builders.
   Upstream: bottom_pane/approval_overlay.rs non-test
   residual body (31 declarations) at 52baeae.  Host effects
   (app events, history cells, list view construction, bash
   highlighting) are ordered effect values / hooks; guard
   order, wording and queue discipline (pop from the back)
   follow upstream.
   ococ overlap: tui_dialog approval prompt shape; requests,
   decisions and wording are codex. *)

module C = Codex_keymap_chord_context_surface
module R = Codex_keymap_runtime_surface

type thread_id = string
type request_id = string

type command_execution_approval_kind =
  | Command_kind
  | Write_stdin_kind

type command_execution_approval_decision =
  | Command_accept
  | Command_accept_for_session
  | Command_accept_with_execpolicy_amendment of string
  | Command_apply_network_policy_amendment of string
  | Command_decline
  | Command_cancel

type file_change_approval_decision =
  | File_change_accept
  | File_change_accept_for_session
  | File_change_decline
  | File_change_cancel

type mcp_elicitation_action =
  | Elicitation_accept
  | Elicitation_decline
  | Elicitation_cancel

type network_approval_protocol =
  | Protocol_http
  | Protocol_https
  | Protocol_socks5_tcp
  | Protocol_socks5_udp

type network_approval_context = {
  protocol : network_approval_protocol;
  host : string;
}

type file_system_access_mode = Access_read | Access_write | Access_deny

type file_system_special_path =
  | Special_root
  | Special_minimal
  | Special_project_roots of string option
  | Special_tmpdir
  | Special_slash_tmp
  | Special_inherited_metadata of string
  | Special_unknown of string * string option

type file_system_path =
  | Fs_path of string
  | Fs_glob_pattern of string
  | Fs_special of file_system_special_path

type file_system_sandbox_entry = {
  entry_path : file_system_path;
  entry_access : file_system_access_mode;
}

type additional_permission_profile = {
  network_enabled : bool option;
  file_system_entries : file_system_sandbox_entry list option;
}

type request_permission_profile = additional_permission_profile

type exec_approval_request = {
  exec_kind : command_execution_approval_kind;
  exec_thread_id : thread_id;
  exec_thread_label : string option;
  exec_id : string;
  exec_environment_id : string option;
  exec_command : string list;
  exec_reason : string option;
  exec_available_decisions :
    command_execution_approval_decision list;
  exec_network_approval_context : network_approval_context option;
  exec_additional_permissions : additional_permission_profile option;
}

type permissions_approval_request = {
  perm_thread_id : thread_id;
  perm_thread_label : string option;
  perm_request_id : request_id;
  perm_environment_id : string option;
  perm_reason : string option;
  perm_permissions : request_permission_profile;
}

(* from_params: thread id parse + permission conversion are
   host hooks; errors surface as io InvalidInput upstream. *)
let permissions_request_from_params ~parse_thread_id
    ~convert_permissions ~thread_label ~request_id
    ~params_thread_id ~environment_id ~reason ~permissions =
  match parse_thread_id params_thread_id with
  | Error err -> Error err
  | Ok thread_id -> (
      match convert_permissions permissions with
      | Error err -> Error err
      | Ok permissions ->
          Ok
            { perm_thread_id = thread_id;
              perm_thread_label = thread_label;
              perm_request_id = request_id;
              perm_environment_id = environment_id;
              perm_reason = reason;
              perm_permissions = permissions })

type file_update_change = { change_path : string }

type apply_patch_approval_request = {
  patch_thread_id : thread_id;
  patch_thread_label : string option;
  patch_id : string;
  patch_reason : string option;
  patch_cwd : string option;
  patch_changes : file_update_change list;
}

type mcp_elicitation_approval_request = {
  elicitation_has_required_fields : bool;
  elicitation_thread_id : thread_id;
  elicitation_thread_label : string option;
  elicitation_server_name : string;
  elicitation_environment_id : string option;
  elicitation_request_id : request_id;
  elicitation_message : string;
}

type approval_request =
  | Exec_request of exec_approval_request
  | Permissions_request of permissions_approval_request
  | Apply_patch_request of apply_patch_approval_request
  | Mcp_elicitation_request of mcp_elicitation_approval_request

let request_thread_id = function
  | Exec_request r -> r.exec_thread_id
  | Permissions_request r -> r.perm_thread_id
  | Apply_patch_request r -> r.patch_thread_id
  | Mcp_elicitation_request r -> r.elicitation_thread_id

let request_thread_label = function
  | Exec_request r -> r.exec_thread_label
  | Permissions_request r -> r.perm_thread_label
  | Apply_patch_request r -> r.patch_thread_label
  | Mcp_elicitation_request r -> r.elicitation_thread_label

type resolved_app_server_request =
  | Resolved_exec_approval of thread_id * string
  | Resolved_permissions_approval of thread_id * request_id
  | Resolved_file_change_approval of thread_id * string
  | Resolved_mcp_elicitation of string * request_id

let matches_resolved_request request resolved =
  match (request, resolved) with
  | Exec_request r, Resolved_exec_approval (thread_id, id) ->
      r.exec_thread_id = thread_id && r.exec_id = id
  | Permissions_request r,
    Resolved_permissions_approval (thread_id, request_id) ->
      r.perm_thread_id = thread_id
      && r.perm_request_id = request_id
  | Apply_patch_request r,
    Resolved_file_change_approval (thread_id, id) ->
      r.patch_thread_id = thread_id && r.patch_id = id
  | Mcp_elicitation_request r,
    Resolved_mcp_elicitation (server_name, request_id) ->
      r.elicitation_server_name = server_name
      && r.elicitation_request_id = request_id
  | _ -> false

(* ---- decisions and options ---- *)

type permissions_decision =
  | Grant_for_turn
  | Grant_for_turn_with_strict_auto_review
  | Grant_for_session
  | Permissions_deny

type approval_decision =
  | Decision_command of command_execution_approval_decision
  | Decision_file_change of file_change_approval_decision
  | Decision_permissions of permissions_decision
  | Decision_mcp_elicitation of mcp_elicitation_action

type approval_option = {
  option_label : string;
  option_decision : approval_decision;
  option_shortcuts : C.key_binding list;
}

type review_decision =
  | Review_approved
  | Review_approved_for_session
  | Review_approved_execpolicy_amendment of string
  | Review_network_policy_amendment of string
  | Review_denied
  | Review_abort

let command_decision_to_review_decision = function
  | Command_accept -> Review_approved
  | Command_accept_for_session -> Review_approved_for_session
  | Command_accept_with_execpolicy_amendment amendment ->
      Review_approved_execpolicy_amendment amendment
  | Command_apply_network_policy_amendment amendment ->
      Review_network_policy_amendment amendment
  | Command_decline -> Review_denied
  | Command_cancel -> Review_abort

(* ---- permission rule formatting ---- *)

let path_label base = function
  | Some subpath -> base ^ "/" ^ subpath
  | None -> base

let special_path_label = function
  | Special_root -> ":root"
  | Special_minimal -> ":minimal"
  | Special_project_roots subpath ->
      path_label ":workspace_roots" subpath
  | Special_tmpdir -> ":tmpdir"
  | Special_slash_tmp -> "/tmp"
  | Special_inherited_metadata source ->
      "no writes to " ^ source
  | Special_unknown (path, subpath) -> path_label path subpath

let format_file_system_entry_paths entries =
  String.concat ", "
    (List.map
       (fun entry ->
         match entry.entry_path with
         | Fs_path path -> "`" ^ path ^ "`"
         | Fs_glob_pattern pattern -> "glob `" ^ pattern ^ "`"
         | Fs_special value ->
             "`" ^ special_path_label value ^ "`")
       entries)

let format_additional_permissions_rule profile =
  let parts = ref [] in
  if profile.network_enabled = Some true then
    parts := !parts @ [ "network" ];
  (match profile.file_system_entries with
   | None -> ()
   | Some entries ->
       let paths_for access =
         format_file_system_entry_paths
           (List.filter
              (fun e -> e.entry_access = access)
              entries)
       in
       let reads = paths_for Access_read in
       if reads <> "" then parts := !parts @ [ "read " ^ reads ];
       let writes = paths_for Access_write in
       if writes <> "" then
         parts := !parts @ [ "write " ^ writes ];
       let denied = paths_for Access_deny in
       if denied <> "" then
         parts := !parts @ [ "deny read " ^ denied ]);
  match !parts with
  | [] -> None
  | parts -> Some (String.concat "; " parts)

let format_requested_permissions_rule
    ~granted_profile_from_request permissions =
  format_additional_permissions_rule
    (granted_profile_from_request permissions)

(* ---- network target ---- *)

let strip_prefix prefix s =
  let n = String.length prefix in
  if String.length s >= n && String.sub s 0 n = prefix then
    Some (String.sub s n (String.length s - n))
  else None

let network_approval_command_target = function
  | [ program; target ]
    when program = "network-access" && target <> "" ->
      Some target
  | [ command ] -> (
      match strip_prefix "network-access " command with
      | Some target when target <> "" -> Some target
      | _ -> None)
  | _ -> None

let network_approval_target context command =
  match network_approval_command_target command with
  | Some target -> target
  | None ->
      let scheme =
        match context.protocol with
        | Protocol_http -> "http"
        | Protocol_https -> "https"
        | Protocol_socks5_tcp -> "socks5-tcp"
        | Protocol_socks5_udp -> "socks5-udp"
      in
      scheme ^ "://" ^ context.host

(* ---- header lines ---- *)

(* Styled span: (text, style tag). *)
type header_line = (string * string) list

let plain_span text = (text, "")
let bold_span text = (text, "bold")
let italic_span text = (text, "italic")
let accent_span text = (text, "accent")

(* build_header.  Hooks: bash command flatten/highlight,
   apply-patch header, MCP server label. *)
let build_header ~strip_bash_lc_and_escape
    ~highlight_bash_to_lines ~apply_patch_header
    ~mcp_server_label request =
  let thread_lines label =
    match label with
    | None -> []
    | Some label ->
        [ [ plain_span "Thread: "; bold_span label ]; [] ]
  in
  let environment_lines environment_id =
    match environment_id with
    | None -> []
    | Some environment_id ->
        [ [ plain_span "Environment: ";
            bold_span environment_id ];
          [] ]
  in
  let reason_lines reason =
    match reason with
    | None -> []
    | Some reason ->
        [ [ plain_span "Reason: "; italic_span reason ]; [] ]
  in
  match request with
  | Exec_request r ->
      let header =
        thread_lines r.exec_thread_label
        @ environment_lines r.exec_environment_id
        @ reason_lines r.exec_reason
      in
      let header =
        match r.exec_additional_permissions with
        | Some profile -> (
            match format_additional_permissions_rule profile with
            | Some rule_line ->
                header
                @ [ [ plain_span "Permission rule: ";
                      accent_span rule_line ];
                    [] ]
            | None -> header)
        | None -> header
      in
      if r.exec_kind = Write_stdin_kind then
        let input =
          match List.rev r.exec_command with
          | last :: _ -> last
          | [] -> ""
        in
        header
        @ [ [ plain_span "Input: ";
              plain_span (Printf.sprintf "%S" input) ] ]
      else
        let full_cmd = strip_bash_lc_and_escape r.exec_command in
        let lines = highlight_bash_to_lines full_cmd in
        let lines =
          match lines with
          | first :: rest -> (plain_span "$ " :: first) :: rest
          | [] -> []
        in
        if r.exec_network_approval_context = None then
          header @ lines
        else header
  | Permissions_request r ->
      let header =
        thread_lines r.perm_thread_label
        @ environment_lines r.perm_environment_id
        @ reason_lines r.perm_reason
      in
      (match
         format_requested_permissions_rule
           ~granted_profile_from_request:(fun p -> p)
           r.perm_permissions
       with
       | Some rule_line ->
           header
           @ [ [ plain_span "Permission rule: ";
                 accent_span rule_line ] ]
       | None -> header)
  | Apply_patch_request r -> apply_patch_header r
  | Mcp_elicitation_request r ->
      thread_lines r.elicitation_thread_label
      @ [ [ plain_span "Server: ";
            bold_span
              (mcp_server_label r.elicitation_server_name
                 r.elicitation_environment_id) ];
          [];
          [ plain_span r.elicitation_message ] ]

(* ---- option builders ---- *)

let approval_bindings keymap field =
  R.table_get keymap.R.approval_table field

let patch_options keymap =
  [ { option_label = "Yes, proceed";
      option_decision =
        Decision_file_change File_change_accept;
      option_shortcuts = approval_bindings keymap "approve" };
    { option_label = "Yes, and don't ask again for these files";
      option_decision =
        Decision_file_change File_change_accept_for_session;
      option_shortcuts =
        approval_bindings keymap "approve_for_session" };
    { option_label =
        "No, and tell Codex what to do differently";
      option_decision =
        Decision_file_change File_change_cancel;
      option_shortcuts = approval_bindings keymap "decline" } ]

let elicitation_options keymap has_required_fields =
  let cancel_shortcuts =
    List.fold_left
      (fun acc shortcut ->
        if List.mem shortcut acc then acc else acc @ [ shortcut ])
      [ C.plain C.Esc ]
      (approval_bindings keymap "cancel")
  in
  let decline_shortcuts =
    List.filter
      (fun shortcut -> not (List.mem shortcut cancel_shortcuts))
      (approval_bindings keymap "decline")
  in
  let accept =
    if has_required_fields then []
    else
      [ { option_label = "Accept without optional fields";
          option_decision =
            Decision_mcp_elicitation Elicitation_accept;
          option_shortcuts = approval_bindings keymap "approve" } ]
  in
  accept
  @ [ { option_label = "Decline and continue";
        option_decision =
          Decision_mcp_elicitation Elicitation_decline;
        option_shortcuts = decline_shortcuts };
      { option_label = "Cancel this request";
        option_decision =
          Decision_mcp_elicitation Elicitation_cancel;
        option_shortcuts = cancel_shortcuts } ]

(* ---- overlay state machine ---- *)

type approval_effect =
  | Insert_history_cell of string * review_decision
      (* subject description, review decision; actor User *)
  | Exec_approval of thread_id * string
      * command_execution_approval_decision
  | Request_permissions_response of thread_id * request_id
      * request_permission_profile * [ `Turn | `Session ] * bool
  | Patch_approval of thread_id * string
      * file_change_approval_decision
  | Resolve_elicitation of thread_id * string * request_id
      * mcp_elicitation_action
  | Full_screen_approval_request of approval_request
  | Select_agent_thread of thread_id

type approval_overlay = {
  mutable current_request : approval_request option;
  mutable queue : approval_request list;
  mutable options : approval_option list;
  mutable queued_prompt_needs_draw : bool;
  mutable done_ : bool;
  approval_keymap : R.approval_keymap;
  list_keymap : R.list_keymap;
  mutable effects : approval_effect list;
}

let emit overlay effect =
  overlay.effects <- overlay.effects @ [ effect ]

let enqueue_request overlay request =
  overlay.queue <- overlay.queue @ [ request ]

(* set_current: header + options + list view are built by
   the host hook [build_options]. *)
let set_current ~build_options overlay request =
  let options = build_options request in
  overlay.current_request <- Some request;
  overlay.options <- options

let handle_exec_decision overlay id command decision =
  match overlay.current_request with
  | None -> ()
  | Some request ->
      if request_thread_label request = None then begin
        let network_context =
          match request with
          | Exec_request r -> r.exec_network_approval_context
          | _ -> None
        in
        let subject =
          match network_context with
          | Some context ->
              "network:" ^ network_approval_target context command
          | None -> (
              match network_approval_command_target command with
              | Some target -> "network:" ^ target
              | None -> "command:" ^ String.concat " " command)
        in
        emit overlay
          (Insert_history_cell
             ( subject,
               command_decision_to_review_decision decision ))
      end;
      emit overlay
        (Exec_approval (request_thread_id request, id, decision))

let handle_permissions_decision overlay request decision =
  let granted_permissions =
    match decision with
    | Grant_for_turn | Grant_for_turn_with_strict_auto_review
    | Grant_for_session ->
        request.perm_permissions
    | Permissions_deny ->
        { network_enabled = None; file_system_entries = None }
  in
  let scope =
    if decision = Grant_for_session then `Session else `Turn
  in
  let strict_auto_review =
    decision = Grant_for_turn_with_strict_auto_review
  in
  emit overlay
    (Request_permissions_response
       ( request.perm_thread_id, request.perm_request_id,
         granted_permissions, scope, strict_auto_review ))

let handle_patch_decision overlay id decision =
  match overlay.current_request with
  | None -> ()
  | Some request ->
      emit overlay
        (Patch_approval (request_thread_id request, id, decision))

let handle_elicitation_decision overlay server_name request_id
    decision =
  match overlay.current_request with
  | None -> ()
  | Some request ->
      emit overlay
        (Resolve_elicitation
           ( request_thread_id request, server_name, request_id,
             decision ))

let advance_queue ~build_options overlay =
  match List.rev overlay.queue with
  | next :: rest_rev ->
      overlay.queue <- List.rev rest_rev;
      (match overlay.current_request with
       | Some (Permissions_request _) ->
           overlay.queued_prompt_needs_draw <- true
       | _ -> ());
      set_current ~build_options overlay next
  | [] -> overlay.done_ <- true

let apply_selection ~build_options overlay actual_idx =
  if overlay.done_ then ()
  else
    match List.nth_opt overlay.options actual_idx with
    | None -> ()
    | Some option ->
        (match overlay.current_request with
         | Some (Exec_request r) -> (
             match option.option_decision with
             | Decision_command decision ->
                 handle_exec_decision overlay r.exec_id
                   r.exec_command decision
             | _ -> ())
         | Some (Permissions_request r) -> (
             match option.option_decision with
             | Decision_permissions decision ->
                 handle_permissions_decision overlay r decision
             | _ -> ())
         | Some (Apply_patch_request r) -> (
             match option.option_decision with
             | Decision_file_change decision ->
                 handle_patch_decision overlay r.patch_id decision
             | _ -> ())
         | Some (Mcp_elicitation_request r) -> (
             match option.option_decision with
             | Decision_mcp_elicitation decision ->
                 handle_elicitation_decision overlay
                   r.elicitation_server_name
                   r.elicitation_request_id decision
             | _ -> ())
         | None -> ());
        advance_queue ~build_options overlay

let cancel_current_request ~build_options overlay =
  if overlay.done_ then ()
  else
    let keep_queue =
      match overlay.current_request with
      | Some (Exec_request r) ->
          handle_exec_decision overlay r.exec_id r.exec_command
            Command_cancel;
          false
      | Some (Permissions_request r) ->
          handle_permissions_decision overlay r Permissions_deny;
          (* Denying permissions answers just this request.
             Other prompts stay live. *)
          advance_queue ~build_options overlay;
          true
      | Some (Apply_patch_request r) ->
          handle_patch_decision overlay r.patch_id
            File_change_cancel;
          false
      | Some (Mcp_elicitation_request r) ->
          handle_elicitation_decision overlay
            r.elicitation_server_name r.elicitation_request_id
            Elicitation_cancel;
          false
      | None -> false
    in
    if not keep_queue then begin
      overlay.queue <- [];
      overlay.done_ <- true
    end

let try_handle_shortcut ~build_options overlay key_event =
  let is_press_kind = key_event.C.event_kind = `Press in
  if is_press_kind
     && R.bindings_is_pressed
          (approval_bindings overlay.approval_keymap
             "open_fullscreen")
          key_event
  then
    match overlay.current_request with
    | Some request ->
        emit overlay (Full_screen_approval_request request);
        true
    | None -> false
  else if is_press_kind
          && R.bindings_is_pressed
               (approval_bindings overlay.approval_keymap
                  "open_thread")
               key_event
  then
    match overlay.current_request with
    | Some request when request_thread_label request <> None ->
        emit overlay (Select_agent_thread (request_thread_id request));
        true
    | _ -> false
  else if
    R.bindings_is_pressed
      (R.list_bindings_for overlay.list_keymap R.Cancel)
      key_event
  then begin
    cancel_current_request ~build_options overlay;
    true
  end
  else
    let rec find idx = function
      | [] -> None
      | option :: rest ->
          if
            List.exists
              (fun s -> C.is_press s key_event)
              option.option_shortcuts
          then Some idx
          else find (idx + 1) rest
    in
    match find 0 overlay.options with
    | Some idx ->
        apply_selection ~build_options overlay idx;
        true
    | None -> false

let try_consume_approval_request overlay request =
  enqueue_request overlay request;
  None

(* approval_footer_hint: accept/cancel spans plus the
   open-thread affordance for labelled threads.  Hints are
   rendered by the host hook [hint_text]. *)
let approval_footer_hint ~accept_cancel_hint_line ~hint_text
    ~parse_keybinding request approval_keymap list_keymap =
  let spans =
    accept_cancel_hint_line
      (R.list_primary_hint list_keymap ~parse_keybinding R.Accept)
      "to confirm"
      (R.list_primary_hint list_keymap ~parse_keybinding R.Cancel)
      "to cancel"
  in
  if request_thread_label request <> None then
    match
      R.approval_primary_hint approval_keymap ~parse_keybinding
        "open_thread"
        (approval_bindings approval_keymap "open_thread")
    with
    | Some open_thread ->
        let joiner = if spans <> [] then " or " else "Press " in
        spans @ [ joiner; hint_text open_thread; " to open thread" ]
    | None -> spans
  else spans
