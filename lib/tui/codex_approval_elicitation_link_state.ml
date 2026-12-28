(* Approval overlay + MCP elicitation + app-link decision
   layer.  Upstream: bottom_pane/approval_overlay.rs,
   bottom_pane/mcp_server_elicitation.rs and
   bottom_pane/app_link_view.rs at 52baeae (unit-test
   surface, twenty-second expansion).  Reuses
   Codex_approval option labels/shortcut actions,
   Codex_approval_overlay_surface permission-rule
   formatting and network target, and
   Codex_elicitation_exec approval options / numeric
   validation rather than duplicating them.  Snapshot
   frame format stays frozen (lion D); this layer pins
   state, wording and emitted effects only.
   ococ reuse: permission.ml hybrid gate interaction and
   tui_dialog picker are wiring targets; approval wording
   and elicitation/link semantics are codex surface. *)

module A = Codex_approval
module S = Codex_approval_overlay_surface
module E = Codex_elicitation_exec

let contains hay needle =
  let n = String.length hay and m = String.length needle in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub hay i m = needle || go (i + 1))
    in
    go 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* ---- approval overlay ---- *)

type request_kind =
  | Exec_req
  | Permissions_req
  | Apply_patch_req
  | Elicitation_req

type approval_request = {
  kind : request_kind;
  thread_id : string;
  thread_label : string option;
  request_id : string;
  command : string list;
  reason : string option;
  available : A.exec_decision list;
  network_host : string option;
  has_additional_permissions : bool;
  has_required_fields : bool;
  server_name : string;
}

let exec_request ?(thread_id = "thread-1") ?thread_label
    ?(command = [ "echo"; "hi" ]) ?reason
    ?(available = [ A.Accept; A.Cancel ]) ?network_host
    ?(has_additional_permissions = false) () =
  { kind = Exec_req; thread_id; thread_label;
    request_id = "test"; command; reason; available;
    network_host; has_additional_permissions;
    has_required_fields = false; server_name = "" }

let permissions_request ?thread_label () =
  { kind = Permissions_req; thread_id = "thread-1";
    thread_label; request_id = "test"; command = [];
    reason = Some "need workspace access"; available = [];
    network_host = None; has_additional_permissions = false;
    has_required_fields = false; server_name = "" }

let elicitation_request ?(has_required_fields = false) () =
  { kind = Elicitation_req; thread_id = "thread-1";
    thread_label = None; request_id = "request-1";
    command = []; reason = Some "Need more information";
    available = []; network_host = None;
    has_additional_permissions = false; has_required_fields;
    server_name = "test-server" }

let patch_request ?thread_label ?(changes = []) () =
  { kind = Apply_patch_req; thread_id = "thread-1";
    thread_label; request_id = "test"; command = [];
    reason = None; available = []; network_host = None;
    has_additional_permissions = false;
    has_required_fields = false; server_name = "" }
  |> fun r -> (r, changes)

(* keymap: action name -> bound keys, in configured order.
   A key is a display token: "y", "esc", "ctrl-x y" (chord),
   "ctrl+shift+a", a non-ASCII char, ... *)
type keymap = (string * string list) list

let default_keymap : keymap =
  [ ("approve", [ "y" ]); ("approve_for_session", [ "a" ]);
    ("approve_for_prefix", [ "p" ]); ("deny", [ "d" ]);
    ("decline", [ "n"; "esc" ]); ("cancel", [ "c"; "esc" ]);
    ("open_thread", [ "o" ]);
    ("open_fullscreen", [ "ctrl+shift+a" ]);
    ("strict_auto_review_r", [ "r" ]);
    ("decline_without_esc", [ "n" ]);
    ("cancel_with_esc", [ "esc"; "c" ]);
    ("list_cancel", [ "esc" ]); ("list_accept", [ "enter" ]) ]

let bindings keymap action =
  match List.assoc_opt action keymap with
  | Some keys -> keys
  | None -> []

let with_binding keymap action keys =
  (action, keys)
  :: List.filter (fun (a, _) -> a <> action) keymap

(* Display shortcut is the first configured binding, chord
   or single, in configured order. *)
let display_shortcut keymap action =
  match bindings keymap action with
  | first :: _ -> Some first
  | [] -> None

let options_of (req : approval_request) : A.option_ list =
  match req.kind with
  | Exec_req ->
      A.exec_options ~available_decisions:req.available
        ~network:(req.network_host <> None)
        ~additional_permissions:req.has_additional_permissions
  | Permissions_req -> A.permissions_options
  | Apply_patch_req -> A.apply_patch_options
  | Elicitation_req ->
      A.options_for
        (A.Mcp_elicitation_req
           { thread_id = req.thread_id;
             server_name = req.server_name;
             request_id = req.request_id;
             message =
               (match req.reason with
                | Some m -> m
                | None -> "");
             has_required_fields = req.has_required_fields })

let option_labels req =
  List.map (fun (o : A.option_) -> o.label) (options_of req)

type effect =
  | Exec_decision of A.exec_decision
  | Permissions_response of
      { id : string; granted : bool; scope : [ `Turn | `Session ];
        strict_auto_review : bool }
  | Elicitation_decision of [ `Accept | `Decline | `Cancel ]
  | Patch_decision of A.exec_decision
  | History_cell of string
  | Select_thread of string
  | Fullscreen

type overlay = {
  mutable current : approval_request option;
  mutable queue : approval_request list;
  mutable effects : effect list;
  mutable complete : bool;
  keymap : keymap;
}

let make_overlay ?(keymap = default_keymap) req =
  { current = Some req; queue = []; effects = [];
    complete = false; keymap }

let enqueue overlay req =
  overlay.queue <- overlay.queue @ [ req ]

let is_complete overlay = overlay.complete

let advance overlay =
  match overlay.queue with
  | next :: rest ->
      overlay.current <- Some next;
      overlay.queue <- rest
  | [] ->
      overlay.current <- None;
      overlay.complete <- true

let history_line req decision =
  match (req.kind, decision) with
  | Exec_req, A.Command d -> (
      let approved =
        match d with
        | A.Accept | A.Accept_with_execpolicy_amendment _
        | A.Apply_network_policy_amendment `Allow ->
            Some "this time"
        | A.Accept_for_session -> Some "every time this session"
        | _ -> None
      in
      match approved with
      | None -> None
      | Some suffix -> (
          match
            S.network_approval_command_target req.command
          with
          | Some target ->
              Some
                ("✔ You approved codex network access to "
                ^ target ^ " " ^ suffix)
          | None ->
              if req.command = [] then
                Some
                  ("✔ You approved this request " ^ suffix)
              else
                Some
                  ("✔ You approved codex to run "
                  ^ String.concat " " req.command
                  ^ " " ^ suffix)))
  | _ -> None

let apply_option overlay (option : A.option_) =
  match overlay.current with
  | None -> ()
  | Some req ->
      (match option.decision with
       | A.Command d ->
           (* History waits for a live reply on cross-thread
              prompts; same-thread exec emits the cell. *)
           if req.thread_label = None then
             (match history_line req option.decision with
              | Some line ->
                  overlay.effects <-
                    overlay.effects @ [ History_cell line ]
              | None -> ());
           overlay.effects <-
             overlay.effects @ [ Exec_decision d ]
       | A.File_change d ->
           overlay.effects <-
             overlay.effects @ [ Patch_decision d ]
       | A.Permissions d ->
           let granted, scope, strict =
             match d with
             | A.Grant_for_turn -> (true, `Turn, false)
             | A.Grant_for_turn_with_strict_auto_review ->
                 (true, `Turn, true)
             | A.Grant_for_session -> (true, `Session, false)
             | A.Deny_permissions -> (false, `Turn, false)
           in
           overlay.effects <-
             overlay.effects
             @ [ Permissions_response
                   { id = req.request_id; granted; scope;
                     strict_auto_review = strict } ]
       | A.Mcp_elicitation d ->
           overlay.effects <-
             overlay.effects @ [ Elicitation_decision d ]);
      advance overlay

let cancel_current overlay =
  match overlay.current with
  | None -> ()
  | Some req ->
      (match req.kind with
       | Exec_req ->
           overlay.effects <-
             overlay.effects @ [ Exec_decision A.Cancel ]
       | Permissions_req ->
           overlay.effects <-
             overlay.effects
             @ [ Permissions_response
                   { id = req.request_id; granted = false;
                     scope = `Turn; strict_auto_review = false } ]
       | Apply_patch_req ->
           overlay.effects <-
             overlay.effects @ [ Patch_decision A.Cancel ]
       | Elicitation_req ->
           overlay.effects <-
             overlay.effects
             @ [ Elicitation_decision `Cancel ]);
      overlay.queue <- [];
      overlay.current <- None;
      overlay.complete <- true

let on_ctrl_c overlay =
  cancel_current overlay;
  `Handled

(* Key routing, fail-open first: fullscreen and
   open-thread never decide; list-cancel aborts/cancels
   (never approves); Esc on an elicitation always cancels
   even when decline also binds Esc; a plain non-ASCII
   key never matches an ASCII approval binding. *)
let handle_key overlay key =
  if overlay.complete then ()
  else
    match overlay.current with
    | None -> ()
    | Some req ->
        if
          List.mem key (bindings overlay.keymap "open_fullscreen")
        then
          overlay.effects <- overlay.effects @ [ Fullscreen ]
        else if
          req.thread_label <> None
          && List.mem key (bindings overlay.keymap "open_thread")
        then
          overlay.effects <-
            overlay.effects @ [ Select_thread req.thread_id ]
        else if
          req.kind = Elicitation_req && key = "esc"
        then cancel_current overlay
        else if
          List.mem key (bindings overlay.keymap "list_cancel")
          && key <> "esc"
        then cancel_current overlay
        else if key = "enter" then (
          match options_of req with
          | first :: _ -> apply_option overlay first
          | [] -> ())
        else
          let rec find = function
            | [] -> None
            | (o : A.option_) :: rest ->
                if
                  List.mem key
                    (bindings overlay.keymap o.shortcut_action)
                then Some o
                else find rest
          in
          (match find (options_of req) with
           | Some option -> apply_option overlay option
           | None -> ())

(* Resolved elsewhere: dismiss only the matching
   thread+id, emit nothing (no abort replay). *)
let dismiss_resolved overlay ~thread_id ~request_id =
  match overlay.current with
  | Some req
    when req.thread_id = thread_id
         && req.request_id = request_id ->
      advance overlay;
      true
  | _ -> false

(* ---- approval header / footer wording ---- *)

let header_lines req =
  let thread =
    match req.thread_label with
    | Some label -> [ "Thread: " ^ label ]
    | None -> []
  in
  match req.kind with
  | Exec_req -> (
      match req.network_host with
      | Some host ->
          thread
          @ [ "Do you want to approve network access to \""
              ^ host ^ "\"?" ]
          @ (match req.reason with
             | Some r -> [ r ]
             | None -> [])
      | None ->
          thread
          @ [ "$ " ^ String.concat " " req.command ]
          @ (match req.reason with
             | Some r -> [ r ]
             | None -> []))
  | Permissions_req ->
      thread
      @ [ "Would you like to grant these permissions?" ]
      @ (match req.reason with Some r -> [ r ] | None -> [])
  | Apply_patch_req ->
      thread
      @ [ "Description: Apply proposed file edits" ]
      @ (match req.reason with Some r -> [ r ] | None -> [])
  | Elicitation_req ->
      thread
      @ (match req.reason with Some r -> [ r ] | None -> [])

let footer_hint req keymap =
  let base = "enter to confirm or esc to cancel" in
  match req.thread_label with
  | None -> base
  | Some _ -> (
      match display_shortcut keymap "open_thread" with
      | Some key -> base ^ " or " ^ key ^ " to open thread"
      | None -> base)

(* Wrapped URL: every fragment cell carries the complete
   OSC 8 destination; stripping rejoins the full URL. *)
let wrapped_url_cells ~width url =
  let rec chunks i acc =
    if i >= String.length url then List.rev acc
    else
      let len = min width (String.length url - i) in
      chunks (i + len)
        (("\x1b]8;;" ^ url ^ "\x07"
          ^ String.sub url i len)
         :: acc)
  in
  chunks 0 []

let strip_osc8 cell =
  (* "\x1b]8;;<url>\x07<fragment>" -> fragment *)
  match String.index_opt cell '\x07' with
  | Some i -> String.sub cell (i + 1) (String.length cell - i - 1)
  | None -> cell

let permission_rule_line profile =
  match S.format_additional_permissions_rule profile with
  | Some rule -> Some ("Permission rule: " ^ rule)
  | None -> None

let patch_destination_lines destinations =
  match destinations with
  | [] -> [ "Destination: unavailable" ]
  | _ -> List.map (fun d -> "Destination: " ^ d) destinations

(* History cell wrap: two-space indent, word wrap. *)
let wrap_words ~width text =
  (* Greedy wrap; long path tokens break after '/'. *)
  let chunks =
    List.concat_map
      (fun word ->
        let rec split i acc =
          if i >= String.length word then List.rev acc
          else
            match String.index_from_opt word i '/' with
            | Some j when j + 1 < String.length word ->
                split (j + 1)
                  (String.sub word i (j + 1 - i) :: acc)
            | _ ->
                List.rev
                  (String.sub word i
                     (String.length word - i)
                   :: acc)
        in
        match split 0 [] with
        | [] -> [ "" ]
        | first :: rest -> (" " ^ first) :: rest)
      (String.split_on_char ' ' text)
  in
  let rec go lines current = function
    | [] -> List.rev (String.trim current :: lines)
    | chunk :: rest ->
        let candidate =
          if current = "" then String.trim chunk
          else current ^ chunk
        in
        if String.length candidate <= width then
          go lines candidate rest
        else go (String.trim current :: lines) (String.trim chunk) rest
  in
  go [] "" chunks

let exec_history_lines ~width command approved_suffix =
  if command = [] then
    [ "✔ You approved this request " ^ approved_suffix ]
  else
    let body =
      String.concat " " command ^ " " ^ approved_suffix
    in
    "✔ You approved codex to run"
    :: List.map
         (fun line -> "  " ^ line)
         (wrap_words ~width:(width - 2) body)

(* ---- MCP elicitation form ---- *)

type tool_suggestion = {
  tool_type : string;
  suggest_type : string;
  suggest_reason : string;
  tool_id : string;
  tool_name : string;
  install_url : string option;
}

type form = {
  message : string;
  response_mode : E.response_mode;
  is_tool_approval : bool;
  fields : E.field list;
  display_params : (string * string * string) list;
  suggestion : tool_suggestion option;
  program_status : [ `Question | `Permission ];
}

let boolean_form ~message ~title ~description ~required =
  let label, prompt =
    E.label_prompt "confirmed" (Some title) description
  in
  { message; response_mode = E.Form_content;
    is_tool_approval = false;
    fields =
      [ E.boolean_field "confirmed" (Some label)
          (Some prompt) required None ];
    display_params = []; suggestion = None;
    program_status = `Question }

let approval_form ~message ~is_tool_approval ~persist_session
    ~persist_always ?(display_params = []) ?suggestion () =
  { message; response_mode = E.Approval_action;
    is_tool_approval;
    fields =
      [ E.approval_field ~is_tool_approval ~persist_session
          ~persist_always ];
    display_params; suggestion;
    program_status =
      (if is_tool_approval then `Permission else `Question) }

(* Explicit display order wins over tool-params order;
   summary shows at most the display limit. *)
let display_param_summary form =
  let rec take n = function
    | [] -> []
    | _ when n <= 0 -> []
    | x :: rest -> x :: take (n - 1) rest
  in
  take E.approval_tool_param_display_limit form.display_params

type elicitation_overlay = {
  mutable current_form : form;
  mutable current_id : string;
  mutable form_queue : (string * form) list;
  mutable form_effects : effect list;
  mutable form_complete : bool;
  mutable current_idx : int;
  mutable validation_error : string option;
  mutable flash : bool;
  mutable draft : string;
  mutable submit_hint : bool;
}

let make_elicitation ?(id = "request-1") form =
  { current_form = form; current_id = id; form_queue = [];
    form_effects = []; form_complete = false; current_idx = 0;
    validation_error = None; flash = false; draft = "";
    submit_hint = true }

let elicitation_enqueue overlay id form =
  overlay.form_queue <- overlay.form_queue @ [ (id, form) ]

let elicitation_advance overlay =
  match overlay.form_queue with
  | (id, next) :: rest ->
      overlay.current_form <- next;
      overlay.current_id <- id;
      overlay.form_queue <- rest;
      overlay.current_idx <- 0;
      overlay.validation_error <- None
  | [] -> overlay.form_complete <- true

let elicitation_resolve overlay decision =
  overlay.form_effects <-
    overlay.form_effects @ [ Elicitation_decision decision ];
  elicitation_advance overlay

let elicitation_ctrl_c overlay =
  elicitation_resolve overlay `Cancel;
  `Handled

let elicitation_dismiss overlay ~server_name ~request_id =
  ignore server_name;
  if overlay.current_id = request_id then (
    elicitation_advance overlay;
    true)
  else false

(* Persist meta for approval-action choices: session and
   always choices accept with the persist mode recorded;
   once/decline/cancel carry no persist meta. *)
let approval_choice_outcome ~persist_session ~persist_always
    selected_idx =
  let options =
    E.approval_options ~is_tool_approval:true ~persist_session
      ~persist_always
  in
  match List.nth_opt options selected_idx with
  | None -> None
  | Some option -> (
      match option.E.value with
      | E.VString v when v = E.accept_once_value ->
          Some (`Accept, None)
      | E.VString v when v = E.accept_session_value ->
          Some (`Accept, Some "session")
      | E.VString v when v = E.accept_always_value ->
          Some (`Accept, Some "always")
      | E.VString v when v = E.decline_value ->
          Some (`Decline, None)
      | E.VString v when v = E.cancel_value ->
          Some (`Cancel, None)
      | _ -> None)

let footer_tips overlay =
  if overlay.submit_hint then [ "enter to submit" ] else []

(* ---- app link ---- *)

type suggestion_type =
  | Install
  | Enable
  | Auth
  | External_action

type link_params = {
  app_id : string;
  title : string;
  description : string option;
  instructions : string;
  url : string;
  is_installed : bool;
  is_enabled : bool;
  suggest_reason : string option;
  suggestion_type : suggestion_type option;
  target : (string * string * string) option;
    (* thread_id, server_name, request_id *)
}

(* Untrusted URL gate: https only, no userinfo; auth
   links additionally pin the exact chatgpt.com host
   (suffix lookalikes rejected). *)
let url_host url =
  match String.index_opt url '/' with
  | _ -> (
      let prefix = "https://" in
      if not (starts_with url prefix) then None
      else
        let rest =
          String.sub url (String.length prefix)
            (String.length url - String.length prefix)
        in
        if contains rest "@" then
          (* userinfo before the first slash *)
          let authority =
            match String.index_opt rest '/' with
            | Some i -> String.sub rest 0 i
            | None -> rest
          in
          if contains authority "@" then None
          else Some authority
        else
          Some
            (match String.index_opt rest '/' with
             | Some i -> String.sub rest 0 i
             | None -> rest))

let trusted_generic_url url = url_host url <> None

let trusted_auth_url url = url_host url = Some "chatgpt.com"

let auth_link_params ~target ~connector_id ~connector_name
    ~url =
  if not (trusted_auth_url url) then None
  else
    Some
      { app_id = connector_id; title = connector_name;
        description = None;
        instructions =
          "Sign in to this app in your browser, then return here.";
        url; is_installed = true; is_enabled = true;
        suggest_reason =
          Some ("Reconnect " ^ connector_name ^ " on ChatGPT.");
        suggestion_type = Some Auth; target = Some target }

let generic_link_params ~target ~server_name ~message ~url
    ~elicitation_id =
  if not (trusted_generic_url url) then None
  else
    Some
      { app_id = elicitation_id; title = "Action required";
        description = Some ("Server: " ^ server_name);
        instructions =
          "Complete the requested action in your browser, then return here.";
        url; is_installed = true; is_enabled = true;
        suggest_reason = Some message;
        suggestion_type = Some External_action;
        target = Some target }

type link_view = {
  mutable params : link_params;
  mutable selected_action : int;
  mutable screen : [ `Main | `Install_confirmation ];
  mutable link_effects : string list;
  mutable link_complete : bool;
  move_left : string list;
  move_right : string list;
}

let make_link ?(move_left = [ "ctrl-h"; "left" ])
    ?(move_right = [ "ctrl-l"; "right" ]) params =
  { params; selected_action = 0; screen = `Main;
    link_effects = []; link_complete = false; move_left; move_right }

let action_labels view =
  let p = view.params in
  match (p.suggestion_type, view.screen) with
  | Some Auth, `Main -> [ "Open sign-in URL"; "Back" ]
  | Some Auth, `Install_confirmation ->
      [ "I already signed in"; "Back" ]
  | Some External_action, `Main -> [ "Open link"; "Back" ]
  | Some External_action, `Install_confirmation ->
      [ "I finished"; "Back" ]
  | _, `Install_confirmation ->
      [ "I already Installed it"; "Back" ]
  | _, `Main ->
      if p.is_installed then
        [ "Manage on ChatGPT";
          (if p.is_enabled then "Disable app" else "Enable app");
          "Back" ]
      else [ "Install on ChatGPT"; "Back" ]

let terminal_title_requires_action view =
  view.params.suggestion_type <> None
  && view.params.target <> None

let resolve_link view decision =
  match view.params.target with
  | Some (thread_id, server_name, request_id) ->
      view.link_effects <-
        view.link_effects
        @ [ Printf.sprintf "resolve:%s:%s:%s:%s" thread_id
              server_name request_id decision ];
      view.link_complete <- true
  | None -> view.link_complete <- true

let link_handle_key view key =
  if view.link_complete then ()
  else if List.mem key view.move_right then
    view.selected_action <-
      min
        (List.length (action_labels view) - 1)
        (view.selected_action + 1)
  else if List.mem key view.move_left then
    view.selected_action <- max 0 (view.selected_action - 1)
  else
    let p = view.params in
    let digit =
      if String.length key = 1 && key.[0] >= '1'
         && key.[0] <= '9'
      then Some (Char.code key.[0] - Char.code '1')
      else None
    in
    let action_idx =
      match digit with
      | Some i -> Some i
      | None ->
          if key = "enter" then Some view.selected_action
          else None
    in
    match (view.screen, action_idx) with
    | `Install_confirmation, Some 0 ->
        (* Refresh only for codex_apps (or untargeted)
           completions; generic external actions resolve
           without a connector refresh. *)
        (match p.target with
         | None -> view.link_effects <- view.link_effects @ [ "refresh_connectors:force" ]
         | Some (_, "codex_apps", _) ->
             view.link_effects <-
               view.link_effects @ [ "refresh_connectors:force" ]
         | Some _ -> ());
        resolve_link view "accept"
    | `Install_confirmation, Some _ ->
        if p.target <> None then resolve_link view "decline"
        else (
          view.screen <- `Main;
          view.selected_action <- 0)
    | `Main, Some 0 ->
        view.link_effects <- view.link_effects @ [ "open_url:" ^ p.url ];
        if
          (not p.is_installed)
          || p.suggestion_type = Some Auth
          || p.suggestion_type = Some External_action
        then (
          view.screen <- `Install_confirmation;
          view.selected_action <- 0)
    | `Main, Some 1 when p.is_installed ->
        let enabled = not p.is_enabled in
        view.link_effects <-
          view.link_effects
          @ [ "set_app_enabled:" ^ p.app_id ^ ":"
              ^ string_of_bool enabled ];
        view.params <- { p with is_enabled = enabled };
        if p.target <> None then resolve_link view "accept"
    | `Main, Some _ ->
        if p.target <> None then resolve_link view "decline"
        else view.link_complete <- true
    | _, None -> ()

let link_dismiss view ~server_name ~request_id =
  match view.params.target with
  | Some (_, server, id)
    when server = server_name && id = request_id ->
      view.link_complete <- true;
      true
  | _ -> false

(* Confirmation content: the URL stays one token line
   (never split mid-token in content lines); narrow
   rendering wraps it so the tail remains visible. *)
let confirmation_lines view =
  [ view.params.instructions; view.params.url ]

let render_wrapped ~width text =
  let rec go i acc =
    if i >= String.length text then List.rev acc
    else
      let len = min width (String.length text - i) in
      go (i + len) (String.sub text i len :: acc)
  in
  go 0 []
