(* Completeness deepening round 22 (appserver line): daemon
   control-client version parsing and lifecycle output
   serialization for app-server-daemon/src/client.rs and
   app-server-daemon/src/lib.rs (openai/codex 52baeae), the 4
   census entries that stayed Blocked on the live daemon
   process/install filesystem.

   Mirrored rules: parse_version_from_user_agent splits at the
   first '/', then takes the first whitespace-separated token of
   the remainder; a missing separator is "app-server user-agent
   omitted version separator", an empty remainder is "app-server
   user-agent omitted version".  The daemon initialize handshake
   uses request id 1, client name codex_app_server_daemon, title
   "Codex App Server Daemon", a 2s control-socket response
   timeout, and capabilities only when experimental_api is set.
   RemoteControlStatus serializes camelCase ("alreadyEnabled").
   LifecycleOutput/BootstrapOutput serialize camelCase with
   backend/pid/cliVersion/appServerVersion skipped when None
   (managedCodexVersion is NOT skipped: it stays null), and
   RemoteControlStartOutput is untagged: it serializes exactly as
   its inner Bootstrap/Start output with no tag field.
   Live daemon processes stay pending per COVERAGE.md.
   ococ overlap registered only. *)

module J = Codex_json

let transcribed_modules =
  [
    ("app-server-daemon/src/client.rs", 207);
    ("app-server-daemon/src/lib.rs", 1647);
  ]

let control_socket_response_timeout_secs = 2
let client_name = "codex_app_server_daemon"
let client_title = "Codex App Server Daemon"
let initialize_request_id = 1

let parse_version_from_user_agent user_agent =
  match String.index_opt user_agent '/' with
  | None -> Error "app-server user-agent omitted version separator"
  | Some slash ->
      let rest =
        String.sub user_agent (slash + 1)
          (String.length user_agent - slash - 1)
      in
      let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
      let n = String.length rest in
      let start = ref 0 in
      while !start < n && is_space rest.[!start] do
        incr start
      done;
      let stop = ref !start in
      while !stop < n && not (is_space rest.[!stop]) do
        incr stop
      done;
      if !stop = !start then Error "app-server user-agent omitted version"
      else Ok (String.sub rest !start (!stop - !start))

(* Initialize params the daemon sends over the control socket:
   capabilities present only for experimental_api. *)
let initialize_params ~version ~experimental_api =
  J.Object
    ([
       ( "clientInfo",
         J.Object
           [
             ("name", J.String client_name);
             ("title", J.String client_title);
             ("version", J.String version);
           ] );
     ]
    @
    if experimental_api then
      [
        ( "capabilities",
          J.Object
            [
              (* skip-false flags stay omitted; these two booleans
                 and the nullable opt-out list always serialize *)
              ("experimentalApi", J.Bool true);
              ("requestAttestation", J.Bool false);
              ("optOutNotificationMethods", J.Null);
            ] );
      ]
    else [])

(* ---------- output serialization ---------- *)

type lifecycle_status =
  | Already_running
  | Started
  | Restarted
  | Stopped
  | Not_running
  | Running

let lifecycle_status_to_wire = function
  | Already_running -> "alreadyRunning"
  | Started -> "started"
  | Restarted -> "restarted"
  | Stopped -> "stopped"
  | Not_running -> "notRunning"
  | Running -> "running"

type remote_control_status =
  | Enabled
  | Disabled
  | Already_enabled
  | Already_disabled

let remote_control_status_to_wire = function
  | Enabled -> "enabled"
  | Disabled -> "disabled"
  | Already_enabled -> "alreadyEnabled"
  | Already_disabled -> "alreadyDisabled"

let remote_control_status_to_json status =
  J.String (remote_control_status_to_wire status)

type backend_kind = Pid

let backend_kind_to_wire = function Pid -> "pid"

type lifecycle_output = {
  status : lifecycle_status;
  backend : backend_kind option;
  pid : int option;
  managed_codex_path : string;
  managed_codex_version : string option;
  socket_path : string;
  cli_version : string option;
  app_server_version : string option;
}

let skip_none_string key = function
  | None -> []
  | Some value -> [ (key, J.String value) ]

let lifecycle_output_to_json output =
  J.Object
    ([ ("status", J.String (lifecycle_status_to_wire output.status)) ]
    @ (match output.backend with
       | None -> []
       | Some backend ->
           [ ("backend", J.String (backend_kind_to_wire backend)) ])
    @ (match output.pid with
       | None -> []
       | Some pid -> [ ("pid", J.int pid) ])
    @ [
        ("managedCodexPath", J.String output.managed_codex_path);
        (* not skip_serializing_if: absent stays null *)
        ("managedCodexVersion", J.opt_string output.managed_codex_version);
        ("socketPath", J.String output.socket_path);
      ]
    @ skip_none_string "cliVersion" output.cli_version
    @ skip_none_string "appServerVersion" output.app_server_version)

type bootstrap_output = {
  bootstrap_status : string; (* only Bootstrapped upstream *)
  backend : backend_kind;
  auto_update_enabled : bool;
  remote_control_enabled : bool;
  managed_codex_path : string;
  managed_codex_version : string option;
  socket_path : string;
  cli_version : string;
  app_server_version : string;
}

let bootstrap_output_to_json output =
  J.Object
    [
      ("status", J.String output.bootstrap_status);
      ("backend", J.String (backend_kind_to_wire output.backend));
      ("autoUpdateEnabled", J.Bool output.auto_update_enabled);
      ("remoteControlEnabled", J.Bool output.remote_control_enabled);
      ("managedCodexPath", J.String output.managed_codex_path);
      ("managedCodexVersion", J.opt_string output.managed_codex_version);
      ("socketPath", J.String output.socket_path);
      ("cliVersion", J.String output.cli_version);
      ("appServerVersion", J.String output.app_server_version);
    ]

type remote_control_start_output =
  | Bootstrap of bootstrap_output
  | Start of lifecycle_output

(* Untagged: serializes exactly as the inner output. *)
let remote_control_start_output_to_json = function
  | Bootstrap output -> bootstrap_output_to_json output
  | Start output -> lifecycle_output_to_json output
