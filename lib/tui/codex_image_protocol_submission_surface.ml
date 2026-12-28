(* Terminal image protocol detection + user-message submission.
   Upstream: terminal_capabilities/images.rs (15 residual
   declarations) and app_server_session/user_message_submission.rs
   (15) non-test bodies at 52baeae.  Env/terminal-info reads and
   app-server requests are host hooks; guard order, wording and
   admission classification follow upstream (a duplicate or
   unconfirmed response never triggers an automatic resend).
   ococ overlap: none direct; registered only. *)

(* ---- terminal_capabilities/images.rs ---- *)

let iterm2_kitty_min_version = (3, 6, 0)

type image_protocol = Protocol_kitty | Protocol_kitty_local_file
                    | Protocol_sixel

type pet_image_unsupported_reason =
  | Reason_requires_virtual_placement
  | Reason_unsafe_pane_placement
  | Reason_upgrade_required
  | Reason_terminal

type pet_image_support =
  | Supported of image_protocol
  | Unsupported of pet_image_unsupported_reason

let reason_message = function
  | Reason_requires_virtual_placement ->
      "Pets are unavailable in this tmux pane. Use fullscreen Codex \
       with allow-passthrough all, or run Codex outside tmux."
  | Reason_unsafe_pane_placement ->
      "Pets are disabled in Zellij. Terminal images don\xe2\x80\x99t stay \
       reliably pane-local in Zellij. Run Codex outside Zellij to use pets."
  | Reason_upgrade_required ->
      "Pets require iTerm2 3.6 or newer. Upgrade iTerm2 to use \
       terminal pets."
  | Reason_terminal ->
      "Pets aren\xe2\x80\x99t available in this terminal. Terminal pets \
       need image support, and this terminal environment doesn\xe2\x80\x99t \
       expose a supported image protocol. Try a terminal with Kitty \
       graphics or Sixel support, or run Codex outside tmux."

(* protocol(): virtual-placement fallback via fullscreen base. *)
let support_protocol ~fullscreen_virtual_base = function
  | Supported p -> Some p
  | Unsupported Reason_requires_virtual_placement ->
      Option.map (fun _ -> Protocol_kitty) fullscreen_virtual_base
  | Unsupported _ -> None

let unsupported_message ~fullscreen_virtual_base support =
  match support with
  | Supported _ -> None
  | Unsupported reason ->
      if support_protocol ~fullscreen_virtual_base support = None then
        Some (reason_message reason)
      else None

type fullscreen_graphics =
  | Graphics_inline | Graphics_kitty | Graphics_quadrants
  | Graphics_quadrants_dark_gaps

let fullscreen_graphics_of_name = function
  | Some "iterm2" -> Graphics_inline
  | Some ("kitty" | "ghostty" | "rex") -> Graphics_kitty
  | Some "apple-terminal" -> Graphics_quadrants_dark_gaps
  | _ -> Graphics_quadrants

let retains_image_data terminal_name = terminal_name <> "iterm2"
let survives_history_insertion p = p = Protocol_kitty

type terminal_info = {
  name : string;
  version : string option;
  term : string option;
  term_program : string option;
  multiplexer : [ `Tmux | `Zellij ] option;
}

let contains_sub s needle =
  let n = String.length s and m = String.length needle in
  let rec go i = i + m <= n && (String.sub s i m = needle || go (i + 1)) in
  m = 0 || go 0

let terminal_field_contains value needle =
  match value with
  | None -> false
  | Some v -> contains_sub (String.lowercase_ascii v) needle

let parse_dotted_version version =
  match version with
  | None -> None
  | Some v ->
      (match String.split_on_char '.' v with
       | [ major ] ->
           Option.map (fun a -> (a, 0, 0)) (int_of_string_opt major)
       | [ major; minor ] ->
           (match (int_of_string_opt major, int_of_string_opt minor) with
            | Some a, Some b -> Some (a, b, 0) | _ -> None)
       | [ major; minor; patch ] ->
           (match
              ( int_of_string_opt major, int_of_string_opt minor,
                int_of_string_opt patch )
            with
            | Some a, Some b, Some c -> Some (a, b, c) | _ -> None)
       | _ -> None)

let version_is_at_least version minimum =
  match parse_dotted_version version with
  | Some v -> v >= minimum
  | None -> false

let is_iterm2_terminal info =
  info.name = "iterm2"
  || terminal_field_contains info.term_program "iterm"

let supports_iterm2_kitty_graphics info =
  is_iterm2_terminal info
  && version_is_at_least info.version iterm2_kitty_min_version

let supports_kitty_graphics info =
  List.mem info.name [ "ghostty"; "kitty"; "rex"; "wezterm" ]
  || List.exists
       (fun needle ->
         terminal_field_contains info.term needle
         || terminal_field_contains info.term_program needle)
       [ "kitty"; "ghostty"; "wezterm" ]

let supports_sixel info =
  info.name = "windows-terminal"
  || List.exists (terminal_field_contains info.term)
       [ "sixel"; "mlterm"; "foot" ]

let supports_orca_kitty_graphics info protocol term sty_present =
  info.multiplexer = None
  && protocol = Some "kitty"
  && not sty_present
  && not
       (match term with
        | None -> false
        | Some t ->
            t = "dumb"
            || (String.length t >= 6 && String.sub t 0 6 = "screen")
            || (String.length t >= 4 && String.sub t 0 4 = "tmux"))

let pet_image_support_for_terminal info =
  match info.multiplexer with
  | Some `Tmux -> Unsupported Reason_requires_virtual_placement
  | Some `Zellij -> Unsupported Reason_unsafe_pane_placement
  | None ->
      if supports_iterm2_kitty_graphics info then
        Supported Protocol_kitty_local_file
      else if is_iterm2_terminal info then
        Unsupported Reason_upgrade_required
      else if supports_kitty_graphics info then Supported Protocol_kitty
      else if supports_sixel info then Supported Protocol_sixel
      else Unsupported Reason_terminal

type image_env = {
  orca_image_protocol : string option;
  term_env : string option;
  sty_present : bool;
  kitty_window_id : bool;
  wezterm_executable : bool;
  wezterm_version : bool;
}

let image_support_for_terminal_environment info env =
  if info.name = "orca" then
    if supports_orca_kitty_graphics info env.orca_image_protocol
         env.term_env env.sty_present then Supported Protocol_kitty
    else Unsupported Reason_terminal
  else if env.kitty_window_id then Supported Protocol_kitty
  else if env.wezterm_executable || env.wezterm_version then
    Supported Protocol_kitty
  else pet_image_support_for_terminal info

let detect_pet_image_support ~is_tmux ~is_zellij info env =
  if is_tmux then Unsupported Reason_requires_virtual_placement
  else if is_zellij then Unsupported Reason_unsafe_pane_placement
  else image_support_for_terminal_environment info env

let wrap_graphics_command ~tmux_transport ~escaped_dcs command =
  if not tmux_transport then command else escaped_dcs command

(* ---- app_server_session/user_message_submission.rs ---- *)

let jsonrpc_server_overloaded = -32001
let jsonrpc_invalid_request = -32600
let jsonrpc_invalid_params = -32602
let jsonrpc_method_not_found = -32601
let service_tier_default_request_value = "default"

type turn_start_settings = {
  approval_policy : string option;
  approvals_reviewer : string option;
  permissions : string; (* TurnPermissionsOverride tag *)
}

type user_message_admission =
  | Admission_started of string
  | Admission_steered of string
  | Admission_start_response of string
  | Admission_duplicate
  | Admission_queued of string

type submission_error = {
  message : string;
  is_model_provider_error : bool;
  is_unsupported_legacy_permission_profile : bool;
  server_code : int option;
  server_method : string option;
  turn_error_not_steerable : bool;
}

type user_message_submission_failure =
  | Failure_preflight of string
  | Failure_rejected of submission_error
  | Failure_unconfirmed of { error : submission_error; reconnect : bool }
  | Failure_unhandled of submission_error

type cloud_submission_intent = Intent_start_or_steer | Intent_use_known_turn

(* conventional() classification. *)
let conventional error intent =
  if intent = Intent_use_known_turn || error.is_model_provider_error then
    Failure_unhandled error
  else if error.is_unsupported_legacy_permission_profile
          || (match error.server_code with
              | Some code ->
                  List.mem code
                    [ jsonrpc_invalid_request; jsonrpc_invalid_params;
                      jsonrpc_method_not_found; jsonrpc_server_overloaded ]
              | None -> false)
  then Failure_rejected error
  else Failure_unconfirmed { error; reconnect = true }

type cloud_model_selection = { model : string; effort : string option }

type cloud_turn_settings = {
  settings_model : cloud_model_selection option;
  service_tier : string option;
}

let cloud_turn_settings_default =
  { settings_model = None; service_tier = None }

type turn_start_params = {
  thread_id : string;
  client_user_message_id : string option;
  turn_trigger : string option;
  params_model : string option;
  params_effort : string option;
  params_service_tier : string option option;
}

(* CloudTurnSettings::apply *)
let apply_cloud_settings settings params =
  let params =
    match settings.settings_model with
    | Some m ->
        { params with params_model = Some m.model;
                      params_effort = m.effort }
    | None -> params
  in
  { params with params_service_tier = Some settings.service_tier }

(* PendingCloudTurnSettings: per-backend map keyed by thread. *)
type pending_cloud_turn_settings =
  (string * cloud_turn_settings) list ref

let pending_new () : pending_cloud_turn_settings = ref []
let pending_get pending thread = List.assoc_opt thread !pending

let pending_model pending thread =
  match pending_get pending thread with
  | Some s -> s.settings_model
  | None -> None

let pending_put pending thread settings =
  pending :=
    (thread, settings)
    :: List.remove_assoc thread !pending

let pending_remove pending thread =
  let old = pending_get pending thread in
  pending := List.remove_assoc thread !pending;
  old

let same_cloud_speed first second =
  first = second
  || (first = "fast" && second = "priority")
  || (first = "priority" && second = "fast")

type thread_params_mode = Mode_cloud | Mode_conventional

let pending_cloud_turn_settings_of mode pending =
  if mode = Mode_cloud then Some pending else None

let move_staged_cloud_settings pending from_thread to_thread =
  match pending_remove pending from_thread with
  | Some settings -> pending_put pending to_thread settings
  | None -> ()

(* cloud_model_catalog_is_current: only Cloud handle, host flag. *)
let cloud_model_catalog_is_current handle_is_cloud catalog_current =
  handle_is_cloud && catalog_current

type model_preset = { preset_model : string; service_tier_ids : string list }

let stage_cloud_model_selection ~catalog_current pending thread preset effort =
  if not catalog_current then Error ()
  else begin
    let settings =
      Option.value (pending_get pending thread)
        ~default:cloud_turn_settings_default
    in
    let settings =
      { settings with
        settings_model = Some { model = preset.preset_model; effort } }
    in
    let dropped, settings =
      match settings.service_tier with
      | Some tier
        when tier <> service_tier_default_request_value
             && not
                  (List.exists
                     (fun id -> same_cloud_speed id tier)
                     preset.service_tier_ids) ->
          (Some tier, { settings with service_tier = None })
      | _ -> (None, settings)
    in
    pending_put pending thread settings;
    Ok dropped
  end

let toggle_cloud_service_tier ~catalog_current pending thread current tier =
  if not catalog_current then None
  else begin
    let settings =
      Option.value (pending_get pending thread)
        ~default:cloud_turn_settings_default
    in
    let current =
      match settings.service_tier with Some _ as s -> s | None -> current
    in
    let selected =
      match current with
      | Some c when same_cloud_speed c tier ->
          service_tier_default_request_value
      | _ -> tier
    in
    pending_put pending thread { settings with service_tier = Some selected };
    Some selected
  end

let active_turn_not_steerable_turn_error error =
  match error.server_code with
  | None -> None
  | Some _ ->
      if error.turn_error_not_steerable then Some error.message else None

type active_turn_steer_race =
  | Race_missing
  | Race_expected_turn_mismatch of string

let active_turn_steer_race error =
  match error.server_method with
  | Some "turn/steer" ->
      if error.message = "no active turn to steer" then Some Race_missing
      else begin
        let prefix = "expected active turn id `" in
        let separator = "` but found `" in
        let msg = error.message in
        if String.length msg > String.length prefix
           && String.sub msg 0 (String.length prefix) = prefix then
          let rest =
            String.sub msg (String.length prefix)
              (String.length msg - String.length prefix)
          in
          (* split_once separator, strip trailing backtick *)
          let rec find i =
            if i + String.length separator > String.length rest then None
            else if String.sub rest i (String.length separator) = separator
            then Some i
            else find (i + 1)
          in
          match find 0 with
          | None -> None
          | Some i ->
              let actual =
                String.sub rest (i + String.length separator)
                  (String.length rest - i - String.length separator)
              in
              if String.length actual > 0
                 && actual.[String.length actual - 1] = '`' then
                Some
                  (Race_expected_turn_mismatch
                     (String.sub actual 0 (String.length actual - 1)))
              else None
        else None
      end
  | _ -> None

(* submit_user_message routing plan (host performs steer/start):
   steer when (!cloud || UseKnownTurn) && active turn; fork
   trigger guard; cloud selection preflight; cloud receipt
   mapping; conventional start with Rejected wrap. *)
type submit_plan =
  | Plan_steer of string
  | Plan_cloud_start
  | Plan_conventional_start
  | Plan_unhandled_fork_active

let submit_plan ~cloud ~intent ~active_turn ~turn_trigger =
  if (not cloud || intent = Intent_use_known_turn) && active_turn <> None
  then
    if turn_trigger <> "user" then Plan_unhandled_fork_active
    else Plan_steer (Option.get active_turn)
  else if cloud && intent = Intent_start_or_steer then Plan_cloud_start
  else Plan_conventional_start

let fork_active_message = "the fork already has an active turn"
let cloud_account_changed_message =
  "The Cloud account changed. Reopen the conversation before sending."
let failed_to_start_turn_wrap = "Failed to start turn"

type cloud_receipt =
  | Receipt_started of string * bool (* turn id, in progress *)
  | Receipt_steered of string * bool
  | Receipt_duplicate

(* admitted_id: cache active turn only for in-progress non-empty. *)
let admitted_id active_turn turn_id in_progress =
  if in_progress && turn_id <> "" then active_turn := Some turn_id;
  turn_id

let cloud_receipt_admission active_turn = function
  | Receipt_started (id, prog) ->
      Ok (Admission_started (admitted_id active_turn id prog))
  | Receipt_steered (id, prog) ->
      Ok (Admission_steered (admitted_id active_turn id prog))
  | Receipt_duplicate -> Ok Admission_duplicate

let cloud_error_failure error =
  if error.server_code = Some jsonrpc_invalid_params then
    Failure_rejected error
  else Failure_unconfirmed { error; reconnect = false }
