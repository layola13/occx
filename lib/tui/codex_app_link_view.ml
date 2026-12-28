(* App link view state machine.
   Upstream: codex-rs/tui/src/bottom_pane/app_link_view.rs
   (AppLinkViewParams::from_url_app_server_request,
   validate_external_url, action_labels, selection,
   activate/toggle/dismiss semantics).  Events are returned
   as values instead of sent on a channel.  External URL
   trust is fail-closed: https only, host required, no
   embedded credentials, and codex-apps auth URLs must be
   on a chatgpt host.  Rendering stays with the render
   surfaces.  ococ overlap: none. *)

type suggestion_type = Install | Enable | Auth | External_action

type elicitation_target = {
  thread_id : string;
  server_name : string;
  request_id : string;
}

type params = {
  app_id : string;
  title : string;
  description : string option;
  instructions : string;
  url : string;
  is_installed : bool;
  is_enabled : bool;
  suggest_reason : string option;
  suggestion_type : suggestion_type option;
  elicitation_target : elicitation_target option;
}

let codex_apps_server_name = "codex_apps"

let is_app_sign_in_url ~server_name ~environment_id =
  server_name = codex_apps_server_name && environment_id = None

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with s suffix =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

(* validate_external_url: returns the URL unchanged when
   trusted, None otherwise. *)
let validate_external_url ~require_chatgpt_host url =
  if not (starts_with url "https://") then None
  else
    let rest = String.sub url 8 (String.length url - 8) in
    let authority =
      match String.index_opt rest '/' with
      | Some i -> String.sub rest 0 i
      | None -> rest
    in
    if authority = "" || String.contains authority '@' then None
    else
      let host =
        match String.index_opt authority ':' with
        | Some i -> String.sub authority 0 i
        | None -> authority
      in
      if host = "" then None
      else if require_chatgpt_host then
        let host = String.lowercase_ascii host in
        if
          host = "chatgpt.com" || host = "chatgpt-staging.com"
          || ends_with host ".chatgpt.com"
          || ends_with host ".chatgpt-staging.com"
        then Some url
        else None
      else Some url

(* Auth-failure meta extracted by the caller from the
   _codex_apps.connector_auth_failure object. *)
type auth_failure_meta = {
  is_auth_failure : bool;
  connector_id : string option;
  connector_name : string option;
}

let trim_nonempty = function
  | None -> None
  | Some s ->
      let s = Codex_markdown_table_render.trim_whitespace s in
      if s = "" then None else Some s

let from_url_request ~thread_id ~server_name ~environment_id
    ~request_id ~message ~url ~elicitation_id ~auth_failure =
  let target = { thread_id; server_name; request_id } in
  if is_app_sign_in_url ~server_name ~environment_id then
    match validate_external_url ~require_chatgpt_host:true url with
    | None -> None
    | Some url -> (
        match auth_failure with
        | Some meta when meta.is_auth_failure ->
            let app_id =
              Option.value ~default:elicitation_id
                (trim_nonempty meta.connector_id)
            in
            let title =
              Option.value ~default:app_id
                (trim_nonempty meta.connector_name)
            in
            Some
              { app_id;
                title;
                description = None;
                instructions =
                  "Sign in to this app in your browser, then return here.";
                url;
                is_installed = true;
                is_enabled = true;
                suggest_reason = Some message;
                suggestion_type = Some Auth;
                elicitation_target = Some target }
        | _ -> None)
  else
    match validate_external_url ~require_chatgpt_host:false url with
    | None -> None
    | Some url ->
        Some
          { app_id = elicitation_id;
            title = "Action required";
            description = Some ("Server: " ^ server_name);
            instructions =
              "Complete the requested action in your browser, then return here.";
            url;
            is_installed = true;
            is_enabled = true;
            suggest_reason = Some message;
            suggestion_type = Some External_action;
            elicitation_target = Some target }

type screen = Link | Install_confirmation

type view = {
  params : params;
  screen : screen;
  selected_action : int;
  complete : bool;
}

type event =
  | Open_url of string
  | Set_app_enabled of string * bool
  | Refresh_connectors of bool (* force_refetch *)
  | Resolve_elicitation of elicitation_target * [ `Accept | `Decline | `Cancel ]

let create params =
  { params; screen = Link; selected_action = 0; complete = false }

let is_tool_suggestion v = v.params.elicitation_target <> None

let is_auth_suggestion v =
  is_tool_suggestion v && v.params.suggestion_type = Some Auth

let is_external_action_suggestion v =
  is_tool_suggestion v
  && v.params.suggestion_type = Some External_action

let is_browser_action_suggestion v =
  is_auth_suggestion v || is_external_action_suggestion v

let action_labels v =
  if is_auth_suggestion v then
    match v.screen with
    | Link -> [ "Open sign-in URL"; "Back" ]
    | Install_confirmation -> [ "I already signed in"; "Back" ]
  else if is_external_action_suggestion v then
    match v.screen with
    | Link -> [ "Open link"; "Back" ]
    | Install_confirmation -> [ "I finished"; "Back" ]
  else
    match v.screen with
    | Link ->
        if v.params.is_installed then
          [ "Manage on ChatGPT";
            (if v.params.is_enabled then "Disable app"
             else "Enable app");
            "Back" ]
        else [ "Install on ChatGPT"; "Back" ]
    | Install_confirmation -> [ "I already Installed it"; "Back" ]

let move_selection_prev v =
  { v with selected_action = max 0 (v.selected_action - 1) }

let move_selection_next v =
  { v with
    selected_action =
      min (v.selected_action + 1) (List.length (action_labels v) - 1) }

let terminal_title_requires_action v = is_tool_suggestion v

let resolve_event v decision =
  match v.params.elicitation_target with
  | Some target -> [ Resolve_elicitation (target, decision) ]
  | None -> []

let decline_tool_suggestion v =
  ({ v with complete = true }, resolve_event v `Decline)

let open_external_url v =
  let v =
    if (not v.params.is_installed) || is_browser_action_suggestion v
    then { v with screen = Install_confirmation; selected_action = 0 }
    else v
  in
  (v, [ Open_url v.params.url ])

let complete_external_flow_and_close v =
  let should_refresh =
    match v.params.elicitation_target with
    | None -> true
    | Some target -> target.server_name = codex_apps_server_name
  in
  let events =
    (if should_refresh then [ Refresh_connectors true ] else [])
    @ if is_tool_suggestion v then resolve_event v `Accept else []
  in
  ({ v with complete = true }, events)

let toggle_enabled v =
  let is_enabled = not v.params.is_enabled in
  let v = { v with params = { v.params with is_enabled } } in
  let events = [ Set_app_enabled (v.params.app_id, is_enabled) ] in
  if is_tool_suggestion v then
    ({ v with complete = true }, events @ resolve_event v `Accept)
  else (v, events)

let activate_selected_action v =
  if is_tool_suggestion v then
    match (v.screen, v.selected_action) with
    | Link, 0 -> open_external_url v
    | Link, 1
      when v.params.suggestion_type = Some Enable
           && v.params.is_installed ->
        toggle_enabled v
    | Install_confirmation, 0 -> complete_external_flow_and_close v
    | _ -> decline_tool_suggestion v
  else
    match (v.screen, v.selected_action) with
    | Link, 0 -> open_external_url v
    | Link, 1 when v.params.is_installed -> toggle_enabled v
    | Install_confirmation, 0 -> complete_external_flow_and_close v
    | Install_confirmation, _ ->
        ({ v with screen = Link; selected_action = 0 }, [])
    | _ -> ({ v with complete = true }, [])

let on_ctrl_c v =
  let events =
    if is_tool_suggestion v then resolve_event v `Decline else []
  in
  ({ v with complete = true }, events)

(* dismiss_app_server_request: only a matching resolved
   request dismisses, and it emits nothing. *)
let dismiss_resolved v ~server_name ~request_id =
  match v.params.elicitation_target with
  | Some target
    when target.server_name = server_name
         && target.request_id = request_id ->
      ({ v with complete = true }, true)
  | _ -> (v, false)
