(* Remote-control presentation + operation semantics, round 13.

   Upstream: codex-rs/tui at 52baeae, src/app/remote_control.rs
   (Action/Outcome, pairing/menu views, local_daemon target
   resolution, handle() dispatch + pending gate, bounded()
   30 s timeout, verified_daemon_session gates, run() request
   mapping, mutation_error wording) and src/backend_id.rs
   (BackendId/ThreadKey/ThreadViewId identity semantics the
   ForBackend routing depends on).  Remote control configures
   the entire local daemon; device pairing is a separate
   action; pairing codes are redacted from diagnostics.
   Semantics only: requests/effects are values, no socket, no
   spawn, per the hard rule.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): ococ has no daemon or remote control; the
   picker surface is lib/tui_dialog.ml at wiring, identity
   generation is stdlib-only.  New-written: menu/pairing
   views, handle state machine, verification gates, error
   mapping.  Estimate: 0 lines moved. *)

(* ---- backend identity (backend_id.rs) ---- *)

(* BackendId: process-local UUIDv4, never on the wire.
   Reconnecting and auxiliary picker connections reuse the
   launch owner; a different backend gets a fresh identity.
   Only the native thread id goes to the server (ThreadKey);
   ThreadViewId equality is allocation identity of its parked
   cell, so parking a widget updates the return address of
   callbacks already in flight. *)
let foreign_session_message =
  "This session belongs to a different backend. Open the session picker \
   again."

type backend_id = int (* abstract identity token in this model *)

type thread_key = { backend_id : backend_id; thread_id : string }

type thread_view_id = {
  view_backend_id : backend_id option;
  parked : thread_key option ref;
}

let make_thread_view_id view_backend_id = { view_backend_id; parked = ref None }
let parked_key v = !(v.parked)
let set_parked_key v key = v.parked := key
let thread_view_equal a b = a.parked == b.parked
let thread_key_of backend_id thread_id = { backend_id; thread_id }

(* ---- actions and outcomes ---- *)

type action = Menu | Enable | Disable | Add_device

type connection_status = Disabled | Enabled_status of string
(* RemoteControlConnectionStatus: only Disabled-ness is
   branched on in this file; other variants pass through. *)

type outcome =
  | Outcome_menu of connection_status * bool option (* status, saved pref *)
  | Outcome_unavailable of string
  | Outcome_pairing of string (* manual pairing code *)
  | Outcome_info of string
  | Outcome_error of string

(* Debug redaction: Menu shows status+saved; Unavailable shows
   its reason; Pairing/Info/Error payloads are redacted --
   pairing codes and messages never reach diagnostics. *)
let outcome_debug = function
  | Outcome_menu (_, saved) ->
      Printf.sprintf "Menu(status, %s)"
        (match saved with
         | None -> "None"
         | Some b -> Printf.sprintf "Some(%b)" b)
  | Outcome_unavailable reason -> Printf.sprintf "Unavailable(%S)" reason
  | Outcome_pairing _ -> "Pairing([redacted])"
  | Outcome_info _ -> "Info([redacted])"
  | Outcome_error _ -> "Error([redacted])"

let operation_timeout_secs = 30

let admin_update_guidance =
  "Contact your administrator to update the background server for \
   persistent remote control."

(* ---- views ---- *)

type selection_item = {
  name : string;
  is_disabled : bool;
  disabled_reason : string option;
  dismiss_on_select : bool;
  action : action option; (* sent as RemoteControlForBackend *)
}

type selection_view = {
  title : string;
  subtitle : string;
  allow_input_when_disconnected : bool;
  items : selection_item list;
}

(* pairing(code): title Add device, code in subtitle, single
   Done item, input allowed while disconnected. *)
let pairing_view code =
  { title = "Add device";
    subtitle =
      Printf.sprintf
        "Enter this pairing code on your other device: %s. If it \
         expires, select Add device again."
        code;
    allow_input_when_disconnected = true;
    items =
      [ { name = "Done"; is_disabled = false; disabled_reason = None;
          dismiss_on_select = true; action = None } ] }

(* menu(connection, unavailable):
   enabled := status present and not Disabled.
   retry_disable := not enabled, connection present, and the
     saved preference is not Some(false) -- i.e. off now but
     may return after restart, so the toggle offered is
     Disable (to save the preference), not Enable.
   Toggle label: "Disable" if enabled or retry_disable;
     "Enable (disabled)" if no connection at all; else
     "Enable".
   Subtitle: unavailable reason when no connection; the
     retry-disable explanation; else the local-sessions scope.
   Items: toggle + Add device (disabled_reason "Enable remote
     control first" whenever not enabled -- note: reason set
     even when the item itself is enabled in the retry case),
     truncated to 1 item when there is no connection; every
     item is_disabled when status is None.  Selecting sends
     RemoteControlForBackend only when a connection (hence a
     backend id) exists. *)
let menu_view connection unavailable =
  let status =
    match connection with Some (_, s, _) -> Some s | None -> None
  in
  let enabled =
    match status with Some Disabled | None -> false | Some _ -> true
  in
  let retry_disable =
    (not enabled)
    &&
    match connection with
    | Some (_, _, saved) -> saved <> Some false
    | None -> false
  in
  let name, toggle_action =
    if enabled || retry_disable then ("Disable", Disable)
    else if status = None then ("Enable (disabled)", Enable)
    else ("Enable", Enable)
  in
  let subtitle =
    match status with
    | None -> unavailable
    | Some _ when retry_disable ->
        "Remote control is off now, but may return after restart. \
         Choose Disable to save the preference."
    | Some _ -> "Applies to local sessions; cloud sessions are unaffected."
  in
  let raw_items =
    [ (name, toggle_action, None);
      ( "Add device",
        Add_device,
        if enabled then None else Some "Enable remote control first" ) ]
  in
  let raw_items =
    if status <> None then raw_items
    else match raw_items with h :: _ -> [ h ] | [] -> []
  in
  { title = "Remote control";
    subtitle;
    allow_input_when_disconnected = true;
    items =
      List.map
        (fun (name, act, reason) ->
          { name;
            is_disabled = status = None;
            disabled_reason = reason;
            dismiss_on_select = true;
            action = (match connection with Some _ -> Some act | None -> None)
          })
        raw_items }

(* ---- local daemon resolution ---- *)

type target =
  | Embedded_target
  | Local_daemon_target of { socket_path : string }
  | Local_daemon_non_socket (* LocalDaemon, non-UnixSocket endpoint *)
  | Remote_target
  | Cloud_target

(* local_daemon: a LocalDaemon app target resolves to the
   selected backend; a Cloud app target searches backend
   settings (iteration order) for the first LocalDaemon
   backend; anything else resolves to nothing.  The endpoint
   must be a Unix socket, and a live session for the owner
   must exist. *)
let resolve_local_daemon ~app_target ~selected_backend ~settings
    ~has_session =
  let found =
    match app_target with
    | Local_daemon_target _ | Local_daemon_non_socket ->
        Some (selected_backend, app_target)
    | Cloud_target ->
        List.find_map
          (fun (owner, t) ->
            match t with
            | Local_daemon_target _ | Local_daemon_non_socket -> Some (owner, t)
            | _ -> None)
          settings
    | Embedded_target | Remote_target -> None
  in
  match found with
  | Some (owner, Local_daemon_target { socket_path }) when has_session owner ->
      Some (owner, socket_path)
  | _ -> None

(* ---- handle() dispatch ---- *)

type event =
  | Remote_control of action
  | Remote_control_for_backend of backend_id * action
  | Remote_control_finished of backend_id * outcome
  | Other_event

type handle_effect =
  | Show_view of selection_view
  | Info_message of string
  | Error_message of string
  | Spawn_operation of backend_id * action
  | No_effect

type handle_state = { mutable pending : bool }

(* Finished: pending clears unconditionally, but the result
   is presented only if the daemon session still exists and
   its backend id matches -- a result for a replaced backend
   is silently dropped.  Menu/Unavailable/Pairing show views;
   Info/Error are chat messages. *)
let handle_finished state ~daemon_backend event =
  match event with
  | Remote_control_finished (backend_id, result) ->
      state.pending <- false;
      if daemon_backend = Some backend_id then
        match result with
        | Outcome_menu (status, saved) ->
            Show_view (menu_view (Some (backend_id, status, saved)) "")
        | Outcome_unavailable reason ->
            Show_view (menu_view None reason)
        | Outcome_pairing code -> Show_view (pairing_view code)
        | Outcome_info message -> Info_message message
        | Outcome_error message -> Error_message message
      else No_effect
  | _ -> No_effect

(* Request path: resolve daemon, filter by requested owner
   (ForBackend must match the resolved session).  No daemon:
   Menu shows the unavailable menu, other actions error --
   both wordings differ by the trailing period.  Pending gate
   second: one operation at a time.  Otherwise pending sets
   and the operation spawns with the daemon's backend id. *)
let handle_request state ~daemon event =
  let action, requested_owner =
    match event with
    | Remote_control a -> (a, None)
    | Remote_control_for_backend (id, a) -> (a, Some id)
    | _ -> (Menu, None)
  in
  let daemon =
    match daemon with
    | Some (backend_id, _socket)
      when requested_owner = None || requested_owner = Some backend_id ->
        Some backend_id
    | _ -> None
  in
  match daemon with
  | None ->
      if action = Menu then
        Show_view
          (menu_view None "Remote control requires the local background server")
      else
        Error_message "Remote control requires the local background server."
  | Some backend_id ->
      if state.pending then
        Error_message
          "A remote control operation is already in progress. Try again \
           when it finishes."
      else begin
        state.pending <- true;
        Spawn_operation (backend_id, action)
      end

(* ---- bounded() timeout ---- *)

(* 30 s bound on the whole operation (verification included).
   Menu timeout reads as a status read failure; mutation /
   pairing timeouts admit the outcome is unknown and point
   back at /rc. *)
let timeout_outcome = function
  | Menu -> Outcome_error "Remote control status timed out. Try again."
  | Enable | Disable | Add_device ->
      Outcome_error
        "The remote control operation timed out. Its outcome is \
         unknown; reopen /rc to check the state."

(* ---- verified_daemon_session gates ---- *)

(* Gate order: lifecycle Version probe (any error -> generic
   unverified wording); verified socket must resolve;
   backend must be reported and the requested endpoint must
   equal the status socket or the protected socket; connect
   to the protected socket with embedded fallback forbidden
   (error carries the connect error); server version must be
   0.0.0 (dev) or >= 0.163.0-alpha.2, else update guidance
   depends on the DaemonUpdates feature; settings file is
   <home>/app-server-daemon/settings.json where home is two
   parents above the status socket. *)
let unverified_wording =
  "Codex could not verify that it manages the local background server."

type version = { major : int; minor : int; patch : int; pre : string }

let compare_version a b =
  let c = compare (a.major, a.minor, a.patch) (b.major, b.minor, b.patch) in
  if c <> 0 then c
  else
    (* semver: a release outranks any prerelease of itself *)
    match (a.pre, b.pre) with
    | "", "" -> 0
    | "", _ -> 1
    | _, "" -> -1
    | x, y -> compare x y

let minimum_supported_version =
  { major = 0; minor = 163; patch = 0; pre = "alpha.2" }

let version_supported = function
  | None -> false
  | Some v ->
      v = { major = 0; minor = 0; patch = 0; pre = "" }
      || compare_version v minimum_supported_version >= 0

type verify_inputs = {
  probe_ok : bool;
  protected_socket : string option;
  backend_reported : bool;
  endpoint : string;
  status_socket : string;
  connect_error : string option;
  server_version : version option;
  updates_allowed : bool;
  settings_home : string option;
}

type verify_result =
  | Verified of { protected_socket : string; settings_file : string }
  | Verify_error of string

let verified_daemon_session inputs =
  if not inputs.probe_ok then Verify_error unverified_wording
  else
    match inputs.protected_socket with
    | None -> Verify_error unverified_wording
    | Some protected ->
        if
          (not inputs.backend_reported)
          || (inputs.endpoint <> inputs.status_socket
              && inputs.endpoint <> protected)
        then Verify_error unverified_wording
        else if inputs.connect_error <> None then
          Verify_error
            ("Could not connect to the verified local background server: "
             ^ Option.get inputs.connect_error)
        else if not (version_supported inputs.server_version) then
          Verify_error
            (if inputs.updates_allowed then
               "Update the background server with /daemon to use \
                persistent remote control."
             else admin_update_guidance)
        else
          match inputs.settings_home with
          | None -> Verify_error "Could not locate background server settings."
          | Some home ->
              Verified
                { protected_socket = protected;
                  settings_file = home ^ "/app-server-daemon/settings.json" }

(* ---- run() request mapping ---- *)

type client_request =
  | Remote_control_status_read
  | Remote_control_enable
  | Remote_control_disable
  | Remote_control_pairing_start of { manual_code : bool }

let request_of_action = function
  | Menu -> Remote_control_status_read
  | Enable -> Remote_control_enable
  | Disable -> Remote_control_disable
  | Add_device -> Remote_control_pairing_start { manual_code = true }

type request_error =
  | Server_error of string (* source.message *)
  | Transport_error

(* mutation_error: two server messages get dedicated wording
   (auth, managed requirements); everything else admits the
   daemon may already have changed. *)
let mutation_error operation = function
  | Server_error
      ( "remote control requires ChatGPT authentication"
      | "remote control requires ChatGPT authentication; API key auth is \
         not supported" ) ->
      "Sign in with ChatGPT to manage remote control."
  | Server_error "remote control is disabled by managed requirements" ->
      "Remote control is disabled by managed requirements."
  | _ ->
      Printf.sprintf
        "Could not complete %s remote control. The running daemon may \
         already have changed; reopen /rc to check its state."
        operation

(* run() outcome mapping.  AddDevice is a separate typed
   request: missing manual code and any error have their own
   wordings (no server-message inspection).  Menu/Enable
   success -> Menu(status, None) (saved filled in later);
   Disable success -> Info.  Menu + managed-requirements
   server error -> Unavailable (menu still opens); other Menu
   errors -> Error. *)
type run_result =
  | Pairing_code of string option
  | Status_response of connection_status
  | Unit_response
  | Run_error of request_error

let run_outcome action result =
  match (action, result) with
  | Add_device, Pairing_code (Some code) -> Outcome_pairing code
  | Add_device, Pairing_code None ->
      Outcome_error "No manual pairing code was returned."
  | Add_device, Run_error _ -> Outcome_error "Could not add device. Try again."
  | (Menu | Enable), Status_response status -> Outcome_menu (status, None)
  | Disable, Unit_response ->
      Outcome_info
        "Remote control is disabled for local sessions. Cloud sessions \
         are unaffected."
  | Menu, Run_error (Server_error "remote control is disabled by managed requirements") ->
      Outcome_unavailable "Remote control is disabled by managed requirements."
  | Menu, Run_error _ -> Outcome_error "Could not read remote control status."
  | Enable, Run_error e -> Outcome_error (mutation_error "enabling" e)
  | Disable, Run_error e -> Outcome_error (mutation_error "disabling" e)
  | _ ->
      (* unreachable upstream: response shape follows the request *)
      Outcome_error "Could not read remote control status."

(* ---- saved-preference reconciliation ---- *)

(* After run(): expected saved value is Some(true) for
   Enable->Menu and Some(false) for Disable->Info; the
   settings file is read whenever expected is set OR the
   result is a Menu (to fill the saved field).  Saved reads:
   remoteControlEnabled bool; missing key -> Some(false);
   non-bool value -> None; missing file -> Some(false);
   unreadable/unparseable -> None.  A mismatch between
   expected and saved replaces the outcome with the
   may-revert error; Menu outcomes get saved filled in
   either way.  Verification failure maps Menu->Unavailable,
   other actions->Error with the same reason. *)
type settings_read =
  | Settings_value of bool option (* key present: bool or non-bool *)
  | Settings_key_absent
  | Settings_file_absent
  | Settings_unreadable

let saved_preference = function
  | Settings_value v -> v
  | Settings_key_absent -> Some false
  | Settings_file_absent -> Some false
  | Settings_unreadable -> None

let reconcile_saved action result settings =
  let expected =
    match (action, result) with
    | Enable, Outcome_menu _ -> Some true
    | Disable, Outcome_info _ -> Some false
    | _ -> None
  in
  let is_menu = match result with Outcome_menu _ -> true | _ -> false in
  if expected = None && not is_menu then result
  else
    let saved = saved_preference settings in
    let result =
      match result with
      | Outcome_menu (status, _) -> Outcome_menu (status, saved)
      | other -> other
    in
    match expected with
    | Some e when saved <> Some e ->
        Outcome_error
          "Remote control changed for the running daemon, but the \
           preference could not be saved. It may revert after restart."
    | _ -> result

let verification_failure_outcome action reason =
  match action with
  | Menu -> Outcome_unavailable reason
  | Enable | Disable | Add_device -> Outcome_error reason
