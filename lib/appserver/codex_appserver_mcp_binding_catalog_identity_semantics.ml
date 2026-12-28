(* Completeness deepening round 23 (appserver line): executable
   prepared-call binding + catalog-identity semantics for
   codex-mcp/src/binding.rs and catalog.rs (openai/codex
   52baeae), the 6 binding_tests.rs + 6 catalog_tests.rs census
   entries that stayed Blocked on live connections/catalog
   leases: captured connection/authority surviving refresh,
   no reroute after the captured connection closes, rejection
   after catalog refresh without running preparation/admission,
   preparation holding catalog authority until it finishes,
   sandbox-executable eligibility + metadata augmentation, and
   catalog identity across rebuild/materialization (executor
   credential policy, EMA policy rebind/denial, rejected and
   retired plugin EMA not vetoing later registrations, plugin
   host root, extension protocol mode following the winner).
   Live MCP connections/OAuth stay pending per COVERAGE.md.
   ococ overlap registered only. *)

let transcribed_modules =
  [
    ("codex-mcp/src/binding.rs", 611);
    ("codex-mcp/src/binding_tests.rs", 599);
    ("codex-mcp/src/catalog.rs", 956);
    ("codex-mcp/src/catalog_tests.rs", 1076);
  ]

(* ---------- prepared call binding ---------- *)

type approval_mode = Prompt | Approve

type permission_source =
  | Environment of {
      cwd : string;
      user_home_dir : string option;
      temporary_directories : string list option;
    }
  | Thread of { host_cwd : string }

type connection_set = { mutable refs : int; mutable client_shutdown : bool }

type step = {
  generation : int;
  client_id : int;
  description : string;
  origin : string option;
  environment_id : string;
  pollutes_memory : bool;
  approval : approval_mode;
  plugin_id : string option;
  selected_plugin : bool;
  supports_sandbox_state_meta : bool;
  permission_source : permission_source;
  approval_policy : string;
  permission_profile : string;
  approvals_reviewer : string;
  environment_use_mxc : bool option;
  connections : connection_set;
}

type catalog_clock = {
  mutable generation : int;
  mutable authority_held : int;
  mutable validation_reached : bool;
}

let catalog_clock_new generation =
  { generation; authority_held = 0; validation_reached = false }

(* A prepared call captures connection set and authority by
   value: later refresh/new steps never mutate it, and the
   captured connection set stays alive until the call drops. *)
type prepared_call = { captured : step; clock : catalog_clock }

let prepare_call clock step =
  step.connections.refs <- step.connections.refs + 1;
  { captured = step; clock }

let drop_step step = step.connections.refs <- step.connections.refs - 1

let drop_call call =
  call.captured.connections.refs <- call.captured.connections.refs - 1

let connections_alive connections = connections.refs > 0
let catalog_changed_error = "MCP tool catalog changed since preparation"
let client_shutdown_error = "MCP client is shut down"

let check_callable call =
  if call.clock.generation <> call.captured.generation then
    Error catalog_changed_error
  else if call.captured.connections.client_shutdown then
    Error client_shutdown_error
  else Ok ()

(* Stale calls are rejected before preparation or admission run:
   neither side effect fires.  A shut-down captured client fails
   on that client; the call never reroutes to a newer step. *)
let call_with_admission call ~preparation ~admission =
  match check_callable call with
  | Error _ as error -> error
  | Ok () ->
      admission ();
      preparation ();
      Ok ()

let call call = call_with_admission call ~preparation:ignore ~admission:ignore

(* Preparation holds catalog authority: refresh stays pending
   (validation not reached, its guard not held while calls
   drain) until preparation finishes, then validation runs and
   the generation advances. *)
type preparation = { call : prepared_call; mutable finished : bool }

let begin_preparation call =
  match check_callable call with
  | Error _ as error -> error
  | Ok () ->
      call.clock.authority_held <- call.clock.authority_held + 1;
      Ok { call; finished = false }

let finish_preparation preparation =
  if not preparation.finished then (
    preparation.finished <- true;
    preparation.call.clock.authority_held <-
      preparation.call.clock.authority_held - 1)

type refresh_outcome = Refresh_pending | Refresh_done

let refresh_catalog clock =
  if clock.authority_held > 0 then Refresh_pending
  else (
    clock.validation_reached <- true;
    clock.generation <- clock.generation + 1;
    Refresh_done)

(* ---------- sandbox executable ---------- *)

type transport_kind = Stdio | Streamable_http

type sandbox_probe = {
  transport : transport_kind;
  server_environment_id : string;
  runtime_environment_id : string;
  executable : string option;
  executable_is_absolute : bool;
  executable_is_utf8 : bool;
  probe_has_sandbox_state_json : bool;
}

(* Only a local stdio server with an absolute UTF-8 full CLI
   (advertising --sandbox-state-json) is a sandbox launcher;
   remote/HTTP, relative, non-UTF8, missing, and harness
   executables are not. *)
let sandbox_codex_executable probe =
  match probe.executable with
  | Some path
    when probe.transport = Stdio
         && probe.server_environment_id = "local"
         && probe.runtime_environment_id = "local"
         && probe.executable_is_absolute && probe.executable_is_utf8
         && probe.probe_has_sandbox_state_json ->
      Some path
  | _ -> None

(* augment_sandbox_metadata: state replaces both sandbox-state
   keys, stale launcher never survives, launcher is re-added
   only when eligible, unrelated keys are retained. *)
let augment_sandbox_metadata metadata ~state ~executable =
  let fields =
    match metadata with
    | Some (Codex_json.Object fields) -> fields
    | _ -> []
  in
  let retained =
    List.filter
      (fun (key, _) ->
        key <> "codex/sandbox-state" && key <> "codex/sandbox-state-meta"
        && key <> "codex/sandbox-launcher")
      fields
  in
  let with_state =
    retained
    @ [
        ("codex/sandbox-state", state);
        ("codex/sandbox-state-meta", state);
      ]
  in
  let fields =
    match executable with
    | None -> with_state
    | Some path ->
        with_state
        @ [
            ( "codex/sandbox-launcher",
              Codex_json.Object
                [ ("codexExecutable", Codex_json.String path) ] );
          ]
  in
  Some (Codex_json.Object fields)

(* ---------- catalog identity ---------- *)

type credential_policy = Executor_only | Host_fallback_allowed
type protocol_mode = Legacy | V20260728
type server_auth = Ema_auth | Other_auth

type source_kind =
  | Config
  | Executor_config
  | Plugin of { plugin_id : string; host_root : string option }
  | Selected_plugin of { plugin_id : string }
  | Extension of { contributor : string; contribution_order : int }
  | Hosted_apps

type registration = {
  name : string;
  source : source_kind;
  url : string;
  enabled : bool;
  auth : server_auth;
  credential_policy : credential_policy;
  protocol_mode : protocol_mode option;
  ema_idp : string option;
  ema_server_url : string option;
}

type catalog = { servers : registration list; ema_idp : string option }

let credential_policy_of_source = function
  | Executor_config -> Executor_only
  | Config | Plugin _ | Selected_plugin _ | Extension _ | Hosted_apps ->
      Host_fallback_allowed

let make_registration ~name ~source ~url ?(enabled = true)
    ?(auth = Other_auth) ?protocol_mode () =
  {
    name;
    source;
    url;
    enabled;
    auth;
    credential_policy = credential_policy_of_source source;
    protocol_mode;
    ema_idp = None;
    ema_server_url = None;
  }

(* Finalize one registration against catalog EMA policy: EMA
   auth is admitted only for configured servers when EMA is
   enabled, binding idp + server url; otherwise the server is
   disabled with no EMA registration (rejected/retired). *)
let finalize catalog_ema_idp registration =
  match registration.auth with
  | Other_auth -> registration
  | Ema_auth -> (
      match (catalog_ema_idp, registration.source) with
      | Some idp, Config ->
          {
            registration with
            ema_idp = Some idp;
            ema_server_url = Some registration.url;
          }
      | _ ->
          {
            registration with
            enabled = false;
            ema_idp = None;
            ema_server_url = None;
          })

let build ?ema_idp registrations =
  {
    servers = List.map (finalize ema_idp) registrations;
    ema_idp;
  }

(* Rebuild (to_builder().build()) preserves identity exactly,
   including EMA policy on an otherwise empty catalog. *)
let rebuild catalog = catalog

let server catalog name =
  List.find_opt (fun registration -> registration.name = name) catalog.servers

let registration_identity registration =
  ( registration.name,
    registration.source,
    registration.url,
    registration.enabled,
    registration.auth,
    registration.credential_policy,
    registration.protocol_mode,
    registration.ema_idp,
    registration.ema_server_url )

let has_same_servers left right =
  left.ema_idp = right.ema_idp
  && List.map registration_identity
       (List.sort
          (fun a b -> String.compare a.name b.name)
          left.servers)
     = List.map registration_identity
         (List.sort (fun a b -> String.compare a.name b.name) right.servers)

(* Materialization replaces config url/enabled from the
   configured-servers map while source, credential policy,
   protocol mode and host root follow the registration; an EMA
   registration rebinds to the materialized server url. *)
let with_materialized_servers catalog updates =
  {
    catalog with
    servers =
      List.map
        (fun registration ->
          match List.assoc_opt registration.name updates with
          | None -> registration
          | Some (url, enabled) ->
              let registration = { registration with url; enabled } in
              if registration.ema_idp <> None then
                { registration with ema_server_url = Some url }
              else registration)
        catalog.servers;
  }

let configured_servers catalog =
  List.map
    (fun registration -> (registration.name, (registration.url, registration.enabled)))
    catalog.servers

(* Re-registering a materialized EMA config into a catalog
   without EMA policy denies it: disabled, no registration. *)
let reregister_without_ema registration =
  (build [ { registration with ema_idp = None; ema_server_url = None } ])
    .servers
  |> List.hd

let is_rejected_ema registration =
  registration.auth = Ema_auth && not registration.enabled
  && registration.ema_idp = None

(* A rejected or retired (disabled) plugin EMA registration does
   not veto a later hosted-apps/extension registration of the
   same name; the later registration wins verbatim. *)
let register_later catalog registration =
  let registration = finalize catalog.ema_idp registration in
  match server catalog registration.name with
  | Some existing when is_rejected_ema existing ->
      {
        catalog with
        servers =
          List.map
            (fun candidate ->
              if candidate.name = registration.name then registration
              else candidate)
            catalog.servers;
      }
  | Some _ -> catalog
  | None -> { catalog with servers = catalog.servers @ [ registration ] }

(* Extension winner: highest contribution order wins, and only
   the winner's protocol mode (possibly none) is carried. *)
let extension_winner registrations =
  List.fold_left
    (fun winner registration ->
      match (winner, registration.source) with
      | None, Extension _ -> Some registration
      | Some current, Extension { contribution_order; _ } -> (
          match current.source with
          | Extension { contribution_order = current_order; _ } ->
              if contribution_order > current_order then Some registration
              else winner
          | _ -> winner)
      | _ -> winner)
    None registrations

let plugin_host_root registration =
  match registration.source with
  | Plugin { host_root; _ } -> host_root
  | _ -> None
