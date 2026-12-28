(* Hooks browser view state machine.
   Upstream: codex-rs/tui/src/bottom_pane/hooks_browser_view.rs
   (event rows, active/review counts, toggle/trust keys,
   page navigation).  Hook trust is fail-closed: an
   untrusted or modified hook is never active and cannot be
   toggled; trusting records the current hash without
   changing enablement; managed hooks cannot be toggled.
   Events are returned as values.  Rendering stays with
   the render surfaces.  ococ overlap: none. *)

type trust_status = Managed | Trusted | Untrusted | Modified

type hook = {
  key : string;
  event_name : string;
  enabled : bool;
  is_managed : bool;
  trust_status : trust_status;
  current_hash : string;
  display_order : int;
}

let event_names =
  [ "PreToolUse"; "PermissionRequest"; "PostToolUse";
    "PreCompact"; "PostCompact"; "SessionStart"; "SessionEnd";
    "UserPromptSubmit"; "SubagentStart"; "SubagentStop";
    "Stop"; "Interrupt"; "PreModelRequest"; "PostModelRequest" ]

let hook_is_active hook =
  hook.enabled
  && (hook.trust_status = Managed || hook.trust_status = Trusted)

let hook_needs_review hook =
  hook.trust_status = Untrusted || hook.trust_status = Modified

type event_row = {
  row_event : string;
  installed : int;
  active : int;
  needs_review : int;
}

type page = Events | Handlers of string

type view = {
  hooks : hook list;
  page : page;
  selected_idx : int option;
  complete : bool;
}

type event =
  | Set_hook_enabled of string * bool
  | Trust_hook of string * string
  | Trust_hooks of (string * string) list

let event_rows view =
  List.map
    (fun event_name ->
      let hooks =
        List.filter (fun h -> h.event_name = event_name) view.hooks
      in
      { row_event = event_name;
        installed = List.length hooks;
        active =
          List.length (List.filter hook_is_active hooks);
        needs_review =
          List.length (List.filter hook_needs_review hooks) })
    event_names

let create hooks =
  let hooks =
    List.sort
      (fun a b -> compare a.display_order b.display_order)
      hooks
  in
  let view =
    { hooks; page = Events; selected_idx = None; complete = false }
  in
  let rows = event_rows view in
  let rec find_review i = function
    | [] -> 0
    | row :: _ when row.needs_review > 0 -> i
    | _ :: rest -> find_review (i + 1) rest
  in
  { view with selected_idx = Some (find_review 0 rows) }

let selected_event view =
  match view.selected_idx with
  | Some idx -> List.nth_opt event_names idx
  | None -> None

let handlers_for_event view event_name =
  List.filter (fun h -> h.event_name = event_name) view.hooks

let page_len view =
  match view.page with
  | Events -> List.length event_names
  | Handlers event_name ->
      List.length (handlers_for_event view event_name)

let move_down view =
  let len = page_len view in
  match view.selected_idx with
  | Some idx when len > 0 ->
      { view with selected_idx = Some ((idx + 1) mod len) }
  | _ -> view

let move_up view =
  let len = page_len view in
  match view.selected_idx with
  | Some idx when len > 0 ->
      { view with selected_idx = Some ((idx + len - 1) mod len) }
  | _ -> view

let open_selected_event view =
  match selected_event view with
  | None -> view
  | Some event_name ->
      { view with
        page = Handlers event_name;
        selected_idx =
          (if handlers_for_event view event_name = [] then None
           else Some 0) }

let return_to_events view =
  let selected =
    match view.page with
    | Handlers event_name ->
        let rec find i = function
          | [] -> Some 0
          | name :: _ when name = event_name -> Some i
          | _ :: rest -> find (i + 1) rest
        in
        find 0 event_names
    | Events -> Some 0
  in
  { view with page = Events; selected_idx = selected }

let selected_hook view event_name =
  match view.selected_idx with
  | Some idx ->
      List.nth_opt (handlers_for_event view event_name) idx
  | None -> None

let update_hook view key f =
  { view with
    hooks =
      List.map (fun h -> if h.key = key then f h else h) view.hooks }

let toggle_selected_hook view event_name =
  match selected_hook view event_name with
  | None -> (view, [])
  | Some hook ->
      if hook.is_managed || hook_needs_review hook then (view, [])
      else
        let enabled = not hook.enabled in
        ( update_hook view hook.key (fun h -> { h with enabled }),
          [ Set_hook_enabled (hook.key, enabled) ] )

let trust_selected_hook view event_name =
  match selected_hook view event_name with
  | None -> (view, [])
  | Some hook ->
      if not (hook_needs_review hook) then (view, [])
      else
        ( update_hook view hook.key
            (fun h -> { h with trust_status = Trusted }),
          [ Trust_hook (hook.key, hook.current_hash) ] )

let trust_all_hooks view =
  let updates =
    List.filter_map
      (fun h ->
        if hook_needs_review h then Some (h.key, h.current_hash)
        else None)
      view.hooks
  in
  if updates = [] then (view, [])
  else
    ( { view with
        hooks =
          List.map
            (fun h ->
              if hook_needs_review h then
                { h with trust_status = Trusted }
              else h)
            view.hooks },
      [ Trust_hooks updates ] )

let prefer_esc_to_handle_key_event _view = true

(* Key dispatch: Enter/space toggles on the handlers page
   (Enter opens on the events page), 't' trusts, Esc
   returns/closes, Down/Up navigate with wrap. *)
let handle_key view (ev : Codex_key.event) =
  let open Codex_key in
  if ev.code = Down then (move_down view, [])
  else if ev.code = Up then (move_up view, [])
  else if ev.code = Enter then
    match view.page with
    | Events -> (open_selected_event view, [])
    | Handlers event_name -> toggle_selected_hook view event_name
  else if ev = plain (Char ' ') then
    match view.page with
    | Handlers event_name -> toggle_selected_hook view event_name
    | Events -> (view, [])
  else if ev = plain (Char 't') then
    match view.page with
    | Events -> trust_all_hooks view
    | Handlers event_name -> trust_selected_hook view event_name
  else if ev.code = Esc then
    match view.page with
    | Events -> ({ view with complete = true }, [])
    | Handlers _ -> (return_to_events view, [])
  else (view, [])
