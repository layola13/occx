(* Named session lookup, OSC notifications, gateway and
   provider onboarding, open-in-Codex documents, OSS
   provider selection, projectless defaults and realtime
   call provider.  Upstream: named_session_lookup.rs (3
   residual declarations), notifications/osc.rs (3),
   onboarding/gateway_login.rs (3),
   onboarding/provider_setup.rs (3), open_in_codex.rs (3),
   oss_selection.rs (3), projectless.rs (3) and
   realtime_call.rs (3) non-test bodies at 52baeae.  Host
   effects are explicit plans; wording follows upstream.
   ococ overlap: mini/tui_dialog shapes registered only. *)

(* Upstream declarations transcribed: SessionCollection,
   LabelVerification, AmbiguousSessionName, OscProtocol,
   OscBackend, PostNotification, authenticate_gateway,
   start_gateway_oauth, on_gateway_oauth_changed,
   ProviderInput, FieldDisplay, spawn_provider_setup, NAME,
   MAX_PENDING_DOCUMENTS, deserialize_line,
   OSS_SELECT_OPTIONS, MOVE_LEFT_KEYS, MOVE_RIGHT_KEYS,
   AppliedDefaults, apply_defaults,
   has_only_local_environments, CallBackend, voice_provider,
   provider_at *)

(* ---- named_session_lookup.rs ---- *)

type session_collection = Active | Archived

type label_verification =
  | Read_thread
  | Read_thread_with_named_exec
  | Cloud_startup_inventory

type ambiguous_session_name =
  | Multiple of string * string * string
  | Paginated of string

let ambiguous_session_name_message = function
  | Multiple (name, first_id, second_id) ->
      Printf.sprintf
        "Multiple sessions match '%s' (including %s and %s); \
         use a session UUID to disambiguate."
        name first_id second_id
  | Paginated id ->
      Printf.sprintf
        "Cannot verify a unique session label across server \
         pages; matching session UUID: %s. Use it only if \
         this is the session you want."
        id

(* ---- notifications/osc.rs ---- *)

type osc_protocol = Osc9 | Osc777

type osc_backend = {
  ob_protocol : osc_protocol;
  ob_max_body_bytes : int;
  ob_dcs_passthrough : bool;
}

type post_notification = {
  pn_protocol : osc_protocol;
  pn_message : string;
  pn_max_body_bytes : int;
  pn_dcs_passthrough : bool;
}

(* ---- onboarding/gateway_login.rs ---- *)

let gateway_login_unavailable_message =
  "The gateway login screen is unavailable."

(* Primary login finishes before gateway OAuth; each step
   is skipped when not required/configured.  The screen
   shows login only: no gateway/GCP/Bedrock/trust steps,
   embedded target. *)
let authenticate_gateway_plan ~primary_login ~gateway_oauth =
  (if primary_login then [ "Primary" ] else [])
  @ if gateway_oauth then [ "GatewayOAuth" ] else []

let gateway_changed_message =
  "The selected gateway changed during sign-in."

(* OAuth login starts only when required, not succeeded and
   no device login is needed; a changed provider aborts. *)
let start_gateway_oauth_plan ~provider_matches ~required
    ~succeeded ~needs_device_login =
  if not provider_matches then `Error gateway_changed_message
  else if required && not succeeded && not needs_device_login
  then `Gateway_oauth_login
  else `No_login_request

(* A new auth URL for the current provider schedules a
   frame and opens the browser; repeats and other
   providers are ignored. *)
let on_gateway_oauth_changed_plan ~has_url ~provider_matches
    ~url_changed =
  has_url && provider_matches && url_changed

(* ---- onboarding/provider_setup.rs ---- *)

type provider_input = string

type field_display =
  | Focused
  | Unfocused
  | Focused_secret
  | Unfocused_secret

(* Completion applies only to the configuring request;
   success marks configured, failure returns to the retry
   state with the error.  Poisoned locks recover. *)
let spawn_provider_setup_plan ~configuring ~result =
  if not configuring then `Return
  else
    match result with
    | `Ok -> `Configured_no_error
    | `Error err -> `Retry_with_error err

(* ---- open_in_codex.rs ---- *)

let open_in_codex_name = "open_in_codex"
let max_pending_documents = 32

(* A present line must be non-zero. *)
let deserialize_line_plan = function
  | Some n when n > 0 -> Ok (Some n)
  | Some _ -> Error "non-zero"
  | None -> Error "missing"

(* ---- oss_selection.rs ---- *)

let oss_select_options =
  [ ("LM Studio",
     "Local LM Studio server (default port 1234)", 'l');
    ("Ollama",
     "Local Ollama server (Responses API, default port 11434)",
     'o') ]

let oss_move_left_keys = [ "Left"; "ctrl-h" ]
let oss_move_right_keys = [ "Right"; "ctrl-l" ]

(* ---- projectless.rs ---- *)

type applied_defaults = {
  ad_workspace_write : bool;
  ad_prompt_windows_sandbox : bool;
  ad_approval_policy : string option;
}

(* Any project layer, remote workspace, configured
   sandbox/permissions/network, marker or trust mismatch,
   non-projectless stack, trust level, non-single or
   non-cwd root, remote environment, sandbox override or
   disallowed workspace profile leaves defaults untouched. *)
let apply_defaults_guard_plan ~blocked =
  if blocked then `Default_noop else `Apply

let projectless_granular_approval =
  (false, false, false, true, true)

(* Approval defaults to granular (request-permissions and
   MCP elicitations only); Windows without a sandbox
   prompts instead of applying workspace-write. *)
let apply_defaults_plan ~approval_configured ~windows_no_sandbox
    ~profile_set_ok =
  ( (if approval_configured then None else Some "Granular"),
    windows_no_sandbox,
    (not windows_no_sandbox) && profile_set_ok )

let has_only_local_environments environments =
  environments <> []
  && List.for_all (fun remote -> not remote) environments

(* ---- realtime_call.rs ---- *)

type call_backend = Local | Local_live | Cloud

(* The voice root strips trailing slashes then a trailing
   /backend-api before appending /backend-api/codex. *)
let voice_provider_url base =
  let strip_suffix suffix s =
    let n = String.length s and m = String.length suffix in
    if n >= m && String.sub s (n - m) m = suffix then
      String.sub s 0 (n - m)
    else s
  in
  let rec strip_slashes s =
    if s <> "" && s.[String.length s - 1] = '/' then
      strip_slashes (String.sub s 0 (String.length s - 1))
    else s
  in
  strip_suffix "/backend-api" (strip_slashes base)
  ^ "/backend-api/codex"

let voice_sign_in_message = "Sign in with ChatGPT to use voice chat."

(* Runtime auth mode passes only with RuntimeAgentInstances;
   non-ChatGPT auth is rejected. *)
let provider_at_plan ~runtime_instances ~chatgpt_auth =
  if chatgpt_auth then `Provider runtime_instances
  else `Error voice_sign_in_message
