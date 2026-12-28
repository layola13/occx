(* Completeness deepening round 21 (sandbox): windows sandbox
   mode / config / setup orchestration bodies (2026-12-25).

   Census at 9101c75e vs upstream 52baeae: remaining plan-only 0
   (round 4); a function-name sweep over the sandbox crates plus
   adjacent core/cli sandbox files found core/src/windows_
   sandbox.rs (509 lines, 20 bodies absent by name across all of
   occx) and core/src/config/windows_sandbox_config.rs (191,
   6 absent) named by no sandbox module.  This module
   transcribes all 29 bodies semantic 1:1 under upstream names:
   windows_sandbox.rs 21 (log_windows_sandbox_startup/change/
   selection, local_binding_policy_for_sandbox,
   windows_sandbox_level_for_legacy_checks, from_config,
   from_features, resolve_windows_sandbox_mode,
   legacy_windows_sandbox_mode{,_from_entries},
   sandbox_setup_is_complete, prepare_elevated_sandbox,
   provisioning_settings, run_elevated_provisioning_setup,
   run_legacy_setup_preflight,
   run_setup_refresh_with_extra_read_roots,
   run_windows_sandbox_setup{,_and_persist},
   emit_windows_sandbox_setup_{success,failure}_metrics,
   windows_sandbox_setup_mode_tag) and windows_sandbox_
   config.rs 8 (validate_windows_mxc_requirement{,_from},
   windows_sandbox_type_from_config,
   effective_local_windows_sandbox_type,
   resolve_windows_sandbox_type, prepare_windows_sandbox_
   config, config_allows_mxc, windows_mxc_allowed_by_config).

   cfg(windows) arms execute via the [on_windows] parameter;
   host effects (sandbox dir creation, MXC availability probe,
   log_note append, spawn_blocking, elevated/legacy setup and
   refresh, provisioning, config-edit persistence, metrics
   registry, originator, setup-failure extraction) enter as
   injected inputs at the upstream call boundary; selection,
   ordering, wording, metric names/tags and constraint
   fallback execute for real.  Windows arms remain unverified
   on this Linux host (platform_verified = false).
   Approximations registered: PermissionProfile / env map /
   workspace roots are opaque projections (string / assoc
   list); anyhow errors are their Display string; Duration is
   milliseconds; sanitize_metric_tag_value is transcribed
   byte-wise (upstream maps chars, then trims '_', 256 cap);
   FeaturesToml::entries is projected to its entry list (the
   daemon-updates removal and structured-feature insertions
   upstream do not touch the two legacy keys read here);
   ConstrainedWithSource is the mode-option specialization of
   config/src/constraint.rs (validator + optional normalizer).
   ococ overlap registered only: no ococ windows sandbox mode
   or setup code. *)

let platform_verified = false
let deepened_count = 29

(* ---- shared types (protocol/config/features projections) ---- *)

(* SandboxType (protocol/src/sandbox.rs) *)
type sandbox_type =
  | St_none
  | St_macos_seatbelt
  | St_linux_seccomp
  | St_windows_restricted_token
  | St_windows_mxc

let sandbox_type_as_metric_tag = function
  | St_none -> "none"
  | St_macos_seatbelt -> "seatbelt"
  | St_linux_seccomp -> "seccomp"
  | St_windows_restricted_token -> "windows_sandbox"
  | St_windows_mxc -> "windows_mxc"

(* WindowsSandboxLevel (protocol/src/config_types.rs) *)
type windows_sandbox_level =
  | Wsl_disabled
  | Wsl_restricted_token
  | Wsl_elevated

(* effective_windows_sandbox_type (protocol/src/sandbox.rs):
   explicit MXC is preserved; otherwise the legacy level decides. *)
let effective_windows_sandbox_type sandbox_type sandbox_level =
  match (sandbox_type, sandbox_level) with
  | St_windows_mxc, _ -> St_windows_mxc
  | _, Wsl_disabled -> St_none
  | _, (Wsl_restricted_token | Wsl_elevated) ->
      St_windows_restricted_token

(* WindowsSandboxModeToml (config/src/types.rs) *)
type windows_sandbox_mode_toml =
  | Mode_elevated
  | Mode_unelevated
  | Mode_mxc

let debug_windows_sandbox_mode = function
  | Mode_elevated -> "Elevated"
  | Mode_unelevated -> "Unelevated"
  | Mode_mxc -> "Mxc"

let debug_mode_option = function
  | None -> "None"
  | Some mode -> "Some(" ^ debug_windows_sandbox_mode mode ^ ")"

(* LocalBindingPolicy (network-proxy runtime) *)
type local_binding_policy = Default_false | Require_true

(* Feature keys read by this cluster (features/src/lib.rs) *)
type feature = Windows_sandbox | Windows_sandbox_elevated

let feature_key = function
  | Windows_sandbox -> "experimental_windows_sandbox"
  | Windows_sandbox_elevated -> "elevated_windows_sandbox"

type features = (feature * bool) list

let features_enabled features feature =
  match List.assoc_opt feature features with
  | Some enabled -> enabled
  | None -> false

type io_error = { io_kind : string; io_message : string }

let io_invalid_input message =
  { io_kind = "InvalidInput"; io_message = message }

(* sanitize_metric_tag_value (utils/string): keep ASCII
   alphanumerics and . _ - /, map the rest to '_', trim '_',
   empty or no-alphanumeric becomes "unspecified", cap 256. *)
let sanitize_metric_tag_value value =
  let mapped =
    String.map
      (fun ch ->
        if
          (ch >= 'a' && ch <= 'z')
          || (ch >= 'A' && ch <= 'Z')
          || (ch >= '0' && ch <= '9')
          || ch = '.' || ch = '_' || ch = '-' || ch = '/'
        then ch
        else '_')
      value
  in
  let len = String.length mapped in
  let first = ref 0 in
  while !first < len && mapped.[!first] = '_' do
    incr first
  done;
  let last = ref (len - 1) in
  while !last >= !first && mapped.[!last] = '_' do
    decr last
  done;
  if !last < !first then "unspecified"
  else
    let trimmed = String.sub mapped !first (!last - !first + 1) in
    let has_alnum = ref false in
    String.iter
      (fun ch ->
        if
          (ch >= 'a' && ch <= 'z')
          || (ch >= 'A' && ch <= 'Z')
          || (ch >= '0' && ch <= '9')
        then has_alnum := true)
      trimmed;
    if not !has_alnum then "unspecified"
    else if String.length trimmed <= 256 then trimmed
    else String.sub trimmed 0 256

(* ---- config projections ---- *)

(* Config fields read by this cluster. *)
type config = {
  cfg_codex_home : string;
  cfg_windows_sandbox_mode : windows_sandbox_mode_toml option;
  cfg_features : features;
  cfg_windows_sandbox_type : sandbox_type;
  cfg_prefer_mxc : bool;
  cfg_require_mxc : bool option;
}

(* ConfigToml fields read by this cluster. *)
type windows_toml = {
  windows_sandbox : windows_sandbox_mode_toml option;
  windows_allow_mxc : bool option;
}

type config_toml = {
  toml_windows : windows_toml option;
  (* FeaturesToml::entries() projection *)
  toml_feature_entries : (string * bool) list option;
  (* features.network_proxy projection for
     network_proxy_toml_config *)
  toml_network_proxy : network_proxy_feature option;
}

and network_proxy_feature =
  | Network_proxy_enabled of bool
  | Network_proxy_config of { np_allow_local_binding : bool option }

(* network_proxy_toml_config (core config): only the table form
   yields a config; the boolean form yields None. *)
(* Returns the table's allow_local_binding; None when there is
   no table form (upstream returns the config itself). *)
let network_proxy_toml_config config_toml =
  match config_toml.toml_network_proxy with
  | Some (Network_proxy_config { np_allow_local_binding }) ->
      Some np_allow_local_binding
  | Some (Network_proxy_enabled _) | None -> None

(* PermissionProfile projection for
   profile_allows_configured_network_proxy. *)
type permission_profile =
  | Profile_managed of { network_enabled : bool }
  | Profile_external of { network_enabled : bool }
  | Profile_disabled

let profile_allows_configured_network_proxy = function
  | Profile_managed { network_enabled }
  | Profile_external { network_enabled } ->
      network_enabled
  | Profile_disabled -> false

(* ---- host effects ---- *)

type provisioning_settings = {
  proxy_ports : int list;
  allow_local_binding : bool;
}

let default_provisioning_settings =
  { proxy_ports = []; allow_local_binding = false }

type setup_failure = { failure_code : string; failure_message : string }

type config_edit =
  | Set_path of { segments : string list; value : string }
  | Clear_path of { segments : string list }

type metrics = {
  record_duration :
    string -> int -> (string * string) list -> unit;
  counter : string -> int -> (string * string) list -> unit;
}

type host = {
  create_dir_all : string -> unit;
  windows_mxc_available : unit -> bool;
  log_note : string -> string option -> unit;
  spawn_blocking : (unit -> unit) -> unit;
  host_sandbox_setup_is_complete : string -> bool;
  (* ResolvedWindowsSandboxPermissions::try_from_permission_
     profile_for_workspace_roots; Ok value is opaque. *)
  resolve_permissions :
    permission_profile -> string list -> (string, string) result;
  run_elevated_setup :
    permissions:string ->
    command_cwd:string ->
    env_map:(string * string) list ->
    codex_home:string ->
    proxy_enforced:bool ->
    (unit, string) result;
  run_setup_refresh :
    permission_profile ->
    string list ->
    string ->
    (string * string) list ->
    string ->
    proxy_enforced:bool ->
    (unit, string) result;
  run_elevated_provisioning :
    string -> string -> provisioning_settings -> (unit, string) result;
  run_legacy_preflight :
    permission_profile ->
    string list ->
    string ->
    string ->
    (string * string) list ->
    (unit, string) result;
  run_setup_refresh_with_extra :
    permission_profile ->
    string list ->
    string ->
    (string * string) list ->
    string ->
    string list ->
    proxy_enforced:bool ->
    (unit, string) result;
  extract_setup_failure : string -> setup_failure option;
  sanitize_setup_metric_tag_value : string -> string;
  originator_value : unit -> string;
  metrics : metrics option;
  (* ConfigEditsBuilder::apply *)
  apply_config_edits :
    string -> config_edit list -> (unit, string) result;
  (* tokio::task::spawn_blocking join: Error is the JoinError
     Display. *)
  spawn_setup_blocking :
    (unit -> (unit, string) result) ->
    ((unit, string) result, string) result;
  elapsed_ms : unit -> int;
}

(* sandbox_dir (windows-sandbox-rs setup.rs) *)
let sandbox_dir codex_home = codex_home ^ "/.sandbox"

(* ---- windows_sandbox.rs: logging ---- *)

let log_windows_sandbox_selection host ~on_windows codex_home sandbox_type
    sandbox_level =
  if on_windows then begin
    let backend =
      if sandbox_type = St_windows_mxc then "mxc"
      else
        match sandbox_level with
        | Wsl_disabled -> "disabled"
        | Wsl_restricted_token -> "unelevated"
        | Wsl_elevated -> "elevated"
    in
    let dir = sandbox_dir codex_home in
    host.create_dir_all dir;
    host.log_note
      ("Windows sandbox selection: " ^ backend)
      (Some dir)
  end

(* WindowsSandboxLevelExt::from_features / from_config are
   defined below; startup needs them plus the effective type,
   so the level/type resolution section comes first in OCaml
   order (upstream order preserved within each section). *)

let from_features features =
  if features_enabled features Windows_sandbox_elevated then Wsl_elevated
  else if features_enabled features Windows_sandbox then
    Wsl_restricted_token
  else Wsl_disabled

let from_config config =
  match config.cfg_windows_sandbox_mode with
  | Some Mode_elevated -> Wsl_elevated
  | Some Mode_unelevated -> Wsl_restricted_token
  | Some Mode_mxc -> Wsl_disabled
  | None -> from_features config.cfg_features

(* windows_sandbox_config.rs type resolution, needed by the
   startup log. *)
let windows_sandbox_type_from_config config =
  config.cfg_windows_sandbox_type

let resolve_windows_sandbox_type configured prefer_mxc =
  if prefer_mxc then St_windows_mxc else configured

let effective_local_windows_sandbox_type config =
  resolve_windows_sandbox_type
    (windows_sandbox_type_from_config config)
    config.cfg_prefer_mxc

let log_windows_sandbox_startup host ~on_windows config =
  if on_windows then begin
    let dir = sandbox_dir config.cfg_codex_home in
    host.create_dir_all dir;
    let available = host.windows_mxc_available () in
    host.log_note
      (Printf.sprintf "MXC availability: %b" available)
      (Some dir);
    log_windows_sandbox_selection host ~on_windows config.cfg_codex_home
      (effective_local_windows_sandbox_type config)
      (from_config config)
  end

let log_windows_sandbox_change host ~on_windows codex_home sandbox_type
    sandbox_level =
  if on_windows then
    host.spawn_blocking (fun () ->
        log_windows_sandbox_selection host ~on_windows codex_home
          sandbox_type sandbox_level)

(* ---- windows_sandbox.rs: selection helpers ---- *)

let local_binding_policy_for_sandbox sandbox_type platform_os =
  if sandbox_type = St_windows_mxc && platform_os = Some "windows" then
    Require_true
  else Default_false

let windows_sandbox_level_for_legacy_checks sandbox_type sandbox_level =
  if
    effective_windows_sandbox_type sandbox_type sandbox_level
    = St_windows_mxc
  then Wsl_restricted_token
  else sandbox_level

let legacy_windows_sandbox_mode_from_entries entries =
  let get key =
    match List.assoc_opt key entries with
    | Some enabled -> enabled
    | None -> false
  in
  if get (feature_key Windows_sandbox_elevated) then Some Mode_elevated
  else if
    get (feature_key Windows_sandbox)
    || get "enable_experimental_windows_sandbox"
  then Some Mode_unelevated
  else None

let legacy_windows_sandbox_mode feature_entries =
  match feature_entries with
  | None -> None
  | Some entries -> legacy_windows_sandbox_mode_from_entries entries

let resolve_windows_sandbox_mode cfg =
  match cfg.toml_windows with
  | Some windows -> (
      match windows.windows_sandbox with
      | Some _ as mode -> mode
      | None -> legacy_windows_sandbox_mode cfg.toml_feature_entries)
  | None -> legacy_windows_sandbox_mode cfg.toml_feature_entries

(* ---- windows_sandbox.rs: setup entry points ---- *)

let sandbox_setup_is_complete host ~on_windows codex_home =
  if on_windows then host.host_sandbox_setup_is_complete codex_home
  else false

let prepare_elevated_sandbox host ~on_windows permission_profile
    workspace_roots command_cwd env_map codex_home =
  if not on_windows then
    Error "elevated Windows sandbox setup is only supported on Windows"
  else
    let setup =
      if sandbox_setup_is_complete host ~on_windows codex_home then Ok ()
      else
        match
          host.resolve_permissions permission_profile workspace_roots
        with
        | Error _ as err -> err
        | Ok permissions ->
            host.run_elevated_setup ~permissions ~command_cwd ~env_map
              ~codex_home ~proxy_enforced:false
    in
    match setup with
    | Error _ as err -> err
    | Ok () ->
        host.run_setup_refresh permission_profile workspace_roots
          command_cwd env_map codex_home ~proxy_enforced:false

(* NetworkProxySpec projection for provisioning_settings. *)
type network_proxy_spec = {
  spec_enabled : bool;
  spec_configured_proxy_ports : (int list, io_error) result;
  spec_allow_local_binding : bool;
}

let provisioning_settings network =
  match network with
  | Some spec when spec.spec_enabled -> (
      match spec.spec_configured_proxy_ports with
      | Error _ as err -> err
      | Ok proxy_ports ->
          Ok
            { proxy_ports;
              allow_local_binding = spec.spec_allow_local_binding })
  | Some _ | None -> Ok default_provisioning_settings

let run_elevated_provisioning_setup host ~on_windows codex_home real_user
    network =
  if not on_windows then
    Error "elevated Windows sandbox setup is only supported on Windows"
  else
    match provisioning_settings network with
    | Error err -> Error err.io_message
    | Ok settings ->
        host.run_elevated_provisioning codex_home real_user settings

let run_legacy_setup_preflight host ~on_windows permission_profile
    workspace_roots command_cwd env_map codex_home =
  if not on_windows then
    Error "legacy Windows sandbox setup is only supported on Windows"
  else
    (* upstream argument order: profile, roots, codex_home,
       command_cwd, env_map *)
    host.run_legacy_preflight permission_profile workspace_roots
      codex_home command_cwd env_map

let run_setup_refresh_with_extra_read_roots host ~on_windows
    permission_profile workspace_roots command_cwd env_map codex_home
    extra_read_roots =
  if not on_windows then
    Error
      "Windows sandbox read-root refresh is only supported on Windows"
  else
    host.run_setup_refresh_with_extra permission_profile workspace_roots
      command_cwd env_map codex_home extra_read_roots
      ~proxy_enforced:false

(* ---- windows_sandbox.rs: setup + persist + metrics ---- *)

type windows_sandbox_setup_mode = Setup_elevated | Setup_unelevated

type windows_sandbox_setup_request = {
  setup_mode : windows_sandbox_setup_mode;
  setup_permission_profile : permission_profile;
  setup_workspace_roots : string list;
  setup_command_cwd : string;
  setup_env_map : (string * string) list;
  setup_codex_home : string;
}

let windows_sandbox_setup_mode_tag = function
  | Setup_elevated -> "elevated"
  | Setup_unelevated -> "unelevated"

(* ConfigEditsBuilder edits built by
   run_windows_sandbox_setup_and_persist:
   set_windows_sandbox_mode then
   clear_legacy_windows_sandbox_keys (edit.rs). *)
let setup_persist_edits mode =
  Set_path
    { segments = [ "windows"; "sandbox" ];
      value = windows_sandbox_setup_mode_tag mode }
  :: List.map
       (fun key ->
         Clear_path { segments = [ "features"; key ] })
       [ "experimental_windows_sandbox";
         "elevated_windows_sandbox";
         "enable_experimental_windows_sandbox" ]

let run_windows_sandbox_setup_and_persist host ~on_windows request =
  let mode = request.setup_mode in
  let codex_home = request.setup_codex_home in
  let joined =
    host.spawn_setup_blocking (fun () ->
        match mode with
        | Setup_elevated ->
            prepare_elevated_sandbox host ~on_windows
              request.setup_permission_profile
              request.setup_workspace_roots request.setup_command_cwd
              request.setup_env_map codex_home
        | Setup_unelevated ->
            run_legacy_setup_preflight host ~on_windows
              request.setup_permission_profile
              request.setup_workspace_roots request.setup_command_cwd
              request.setup_env_map codex_home)
  in
  match joined with
  | Error join_err ->
      Error ("windows sandbox setup task failed: " ^ join_err)
  | Ok (Error _ as setup_result) -> setup_result
  | Ok (Ok ()) -> (
      match host.apply_config_edits codex_home (setup_persist_edits mode) with
      | Ok () -> Ok ()
      | Error err ->
          Error ("failed to persist windows sandbox mode: " ^ err))

let emit_windows_sandbox_setup_success_metrics host mode originator_tag
    duration_ms =
  match host.metrics with
  | None -> ()
  | Some metrics ->
      let mode_tag = windows_sandbox_setup_mode_tag mode in
      metrics.record_duration "codex.windows_sandbox.setup_duration_ms"
        duration_ms
        [ ("result", "success");
          ("originator", originator_tag);
          ("mode", mode_tag) ];
      metrics.counter "codex.windows_sandbox.setup_success" 1
        [ ("originator", originator_tag); ("mode", mode_tag) ]

let emit_windows_sandbox_setup_failure_metrics host ~on_windows mode
    duration_ms err =
  match host.metrics with
  | None -> ()
  | Some metrics ->
      let originator_tag =
        sanitize_metric_tag_value (host.originator_value ())
      in
      let mode_tag = windows_sandbox_setup_mode_tag mode in
      metrics.record_duration "codex.windows_sandbox.setup_duration_ms"
        duration_ms
        [ ("result", "failure");
          ("originator", originator_tag);
          ("mode", mode_tag) ];
      metrics.counter "codex.windows_sandbox.setup_failure" 1
        [ ("originator", originator_tag); ("mode", mode_tag) ];
      (match mode with
       | Setup_elevated ->
           if on_windows then begin
             let failure_tags = ref [ ("originator", originator_tag) ] in
             let code_tag = ref None in
             let message_tag = ref None in
             (match host.extract_setup_failure err with
              | Some failure ->
                  code_tag := Some failure.failure_code;
                  message_tag :=
                    Some
                      (host.sanitize_setup_metric_tag_value
                         failure.failure_message)
              | None -> ());
             (match !code_tag with
              | Some code -> failure_tags := !failure_tags @ [ ("code", code) ]
              | None -> ());
             (match !message_tag with
              | Some message ->
                  failure_tags := !failure_tags @ [ ("message", message) ]
              | None -> ());
             (* upstream extracts the failure a second time to
                pick the metric name *)
             let metric_name =
               match host.extract_setup_failure err with
               | Some failure
                 when failure.failure_code
                      = "orchestrator_helper_launch_canceled" ->
                   "codex.windows_sandbox.elevated_setup_canceled"
               | _ -> "codex.windows_sandbox.elevated_setup_failure"
             in
             metrics.counter metric_name 1 !failure_tags
           end
       | Setup_unelevated ->
           metrics.counter
             "codex.windows_sandbox.legacy_setup_preflight_failed" 1
             [ ("originator", originator_tag) ])

let run_windows_sandbox_setup host ~on_windows request =
  let mode = request.setup_mode in
  let originator_tag =
    sanitize_metric_tag_value (host.originator_value ())
  in
  match run_windows_sandbox_setup_and_persist host ~on_windows request with
  | Ok () ->
      emit_windows_sandbox_setup_success_metrics host mode originator_tag
        (host.elapsed_ms ());
      Ok ()
  | Error err ->
      emit_windows_sandbox_setup_failure_metrics host ~on_windows mode
        (host.elapsed_ms ()) err;
      Error err

(* ---- windows_sandbox_config.rs ---- *)

let validate_windows_mxc_requirement_from ~on_windows config policy_config =
  if
    on_windows
    && policy_config.cfg_require_mxc = Some true
    && effective_local_windows_sandbox_type config <> St_windows_mxc
  then
    Error
      (io_invalid_input
         "windows.require_mxc = true requires MXC to be selected on \
          this Windows host")
  else Ok ()

let validate_windows_mxc_requirement ~on_windows config =
  validate_windows_mxc_requirement_from ~on_windows config config

(* ConstrainedWithSource<Option<WindowsSandboxModeToml>>
   (config/src/constraint.rs + config_requirements.rs). *)
type constrained_mode = {
  mutable constrained_value : windows_sandbox_mode_toml option;
  constrained_validator :
    windows_sandbox_mode_toml option -> (unit, string) result;
  constrained_normalizer :
    (windows_sandbox_mode_toml option ->
     windows_sandbox_mode_toml option)
    option;
  constrained_source : string option;
}

let constrained_allow_any initial_value source =
  { constrained_value = initial_value;
    constrained_validator = (fun _ -> Ok ());
    constrained_normalizer = None;
    constrained_source = source }

let constrained_can_set constrained candidate =
  constrained.constrained_validator candidate

let constrained_set constrained value =
  let value =
    match constrained.constrained_normalizer with
    | Some normalizer -> normalizer value
    | None -> value
  in
  match constrained.constrained_validator value with
  | Error _ as err -> err
  | Ok () ->
      constrained.constrained_value <- value;
      Ok ()

(* apply_requirement_constrained_value (core config mod.rs),
   specialized to the mode option: on rejection, warn with the
   fallback (the constraint's current value) and re-set it. *)
let apply_requirement_constrained_value field_name configured_value
    constrained startup_warnings =
  match constrained_set constrained configured_value with
  | Ok () -> Ok false
  | Error err ->
      let fallback_value = constrained.constrained_value in
      startup_warnings :=
        !startup_warnings
        @ [ Printf.sprintf
              "Configured value for `%s` is disallowed by \
               requirements; falling back to required value %s. \
               Details: %s"
              field_name
              (debug_mode_option fallback_value)
              err ];
      (match constrained_set constrained fallback_value with
       | Ok () -> Ok true
       | Error fallback_err ->
           Error
             (io_invalid_input
                (Printf.sprintf
                   "configured value for `%s` is disallowed by \
                    requirements (%s); fallback to a \
                    requirement-compliant value also failed (%s)"
                   field_name err fallback_err)))

type prepared_windows_sandbox_config = {
  prepared_mode : windows_sandbox_mode_toml option;
  prepared_sandbox_type : sandbox_type;
  prepared_level : windows_sandbox_level;
}

let prepare_windows_sandbox_config configured_mode feature_level constraint_
    warnings =
  let mxc_check =
    if configured_mode = Some Mode_mxc then
      match constrained_can_set constraint_ configured_mode with
      | Ok () -> Ok ()
      | Error err -> Error (io_invalid_input err)
    else Ok ()
  in
  match mxc_check with
  | Error _ as err -> err
  | Ok () -> (
      let selected_mode =
        match configured_mode with
        | Some _ as mode -> mode
        | None -> (
            match feature_level with
            | Wsl_elevated -> Some Mode_elevated
            | Wsl_restricted_token -> Some Mode_unelevated
            | Wsl_disabled -> None)
      in
      match
        apply_requirement_constrained_value "windows.sandbox"
          selected_mode constraint_ warnings
      with
      | Error _ as err -> err
      | Ok _ ->
          let effective_mode = constraint_.constrained_value in
          let mode =
            if constraint_.constrained_source <> None then effective_mode
            else configured_mode
          in
          let sandbox_type, level =
            match effective_mode with
            | Some Mode_elevated ->
                (St_windows_restricted_token, Wsl_elevated)
            | Some Mode_unelevated ->
                (St_windows_restricted_token, Wsl_restricted_token)
            | Some Mode_mxc -> (St_windows_mxc, Wsl_disabled)
            | None -> (St_none, Wsl_disabled)
          in
          Ok
            { prepared_mode = mode;
              prepared_sandbox_type = sandbox_type;
              prepared_level = level })

(* NetworkConstraints projection (allow_local_binding only). *)
type network_constraints = {
  constraints_allow_local_binding : bool option;
}

let windows_mxc_allowed_by_config windows_sandbox_mode network_requirements
    cfg enable_network_proxy profile_local_binding =
  match constrained_can_set windows_sandbox_mode (Some Mode_mxc) with
  | Error _ -> false
  | Ok () ->
      let allow_local_binding =
        match network_requirements with
        | Some requirements -> requirements.constraints_allow_local_binding
        | None -> None
      in
      let allow_local_binding =
        match allow_local_binding with
        | Some _ as value -> value
        | None -> (
            match network_proxy_toml_config cfg with
            | Some allow_local_binding
              when enable_network_proxy
                   && allow_local_binding = Some false ->
                allow_local_binding
            | _ -> None)
      in
      let allow_local_binding =
        match allow_local_binding with
        | Some _ as value -> value
        | None -> profile_local_binding
      in
      allow_local_binding <> Some false

type effective_permission_selection = {
  selected_profile_id : string option;
  selection_profiles : string;
}

let config_allows_mxc ~network_proxy_config_for_profile_selection
    windows_sandbox_mode permission_selection profiles_are_active
    permission_profile network_requirements cfg enable_network_proxy =
  let allow_mxc =
    match cfg.toml_windows with
    | Some windows -> windows.windows_allow_mxc
    | None -> None
  in
  if
    allow_mxc = Some false
    || (match constrained_can_set windows_sandbox_mode (Some Mode_mxc) with
        | Error _ -> true
        | Ok () -> false)
  then Ok false
  else
    let profile_local_binding =
      if
        profiles_are_active
        && (match permission_profile with
            | None -> true
            | Some profile ->
                profile_allows_configured_network_proxy profile)
      then
        match permission_selection.selected_profile_id with
        | Some profile ->
            network_proxy_config_for_profile_selection
              permission_selection.selection_profiles profile
        | None -> Ok None
      else Ok None
    in
    match profile_local_binding with
    | Error _ as err -> err
    | Ok profile_local_binding ->
        Ok
          (windows_mxc_allowed_by_config windows_sandbox_mode
             network_requirements cfg enable_network_proxy
             profile_local_binding)
