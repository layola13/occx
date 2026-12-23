(* Exec-server tool surface: the JSON-RPC methods tools run
   through when an executor environment is attached.
   Upstream: exec-server-protocol/src/protocol.rs (method
   constants, ExecParams), exec-server/src/{process,local_process,
   local_file_system,fs_helper}.rs.
   ococ reuse: none — ococ has no exec-server; PTY/pipe execution
   itself is codex_exec.ml (forkpty from ococ). This module is
   the wire surface only; STUB: the RPC server/client, sandbox
   contexts and environment registry belong to OCCX-040 and are
   not implemented here. *)

module Json = Codex_json

let initialize_method = "initialize"
let initialized_method = "initialized"
let exec_method = "process/start"
let exec_read_method = "process/read"
let exec_write_method = "process/write"
let exec_signal_method = "process/signal"
let exec_terminate_method = "process/terminate"
let exec_output_delta_method = "process/output"
let exec_exited_method = "process/exited"
let exec_closed_method = "process/closed"
let plugin_reconcile_method = "plugin/reconcile"
let environment_info_method = "environment/info"
let environment_status_method = "environment/status"
let fs_read_file_method = "fs/readFile"
let fs_open_method = "fs/open"
let fs_read_block_method = "fs/readBlock"
let fs_write_block_method = "fs/writeBlock"
let fs_close_method = "fs/close"
let fs_write_file_method = "fs/writeFile"
let fs_create_directory_method = "fs/createDirectory"
let fs_get_metadata_method = "fs/getMetadata"
let fs_get_metadata_batch_method = "fs/getMetadataBatch"
let fs_watch_missing_method = "fs/watchMissing"
let fs_missing_changed_method = "fs/missingChanged"
let fs_canonicalize_method = "fs/canonicalize"
let fs_read_directory_method = "fs/readDirectory"
let fs_walk_method = "fs/walk"
let fs_remove_method = "fs/remove"
let fs_copy_method = "fs/copy"
let capability_roots_discover_method = "capabilityRoots/discoverV1"
let http_request_method = "http/request"
let http_request_body_delta_method = "http/request/bodyDelta"

let all_methods =
  [
    initialize_method; initialized_method; exec_method; exec_read_method;
    exec_write_method; exec_signal_method; exec_terminate_method;
    exec_output_delta_method; exec_exited_method; exec_closed_method;
    plugin_reconcile_method; environment_info_method;
    environment_status_method; fs_read_file_method; fs_open_method;
    fs_read_block_method; fs_write_block_method; fs_close_method;
    fs_write_file_method; fs_create_directory_method; fs_get_metadata_method;
    fs_get_metadata_batch_method; fs_watch_missing_method;
    fs_missing_changed_method; fs_canonicalize_method;
    fs_read_directory_method; fs_walk_method; fs_remove_method; fs_copy_method;
    capability_roots_discover_method; http_request_method;
    http_request_body_delta_method;
  ]

(* ExecParams (protocol.rs): process_id is a client-chosen
   logical handle, not an OS pid; cwd is a PathUri. *)
type exec_params = {
  process_id : string;
  argv : string list;
  cwd : string;
  tty : bool;
  env : (string * string) list;
}

let exec_params_to_json params =
  Json.Object
    [
      ("processId", Json.String params.process_id);
      ("argv", Json.Array (List.map (fun a -> Json.String a) params.argv));
      ("cwd", Json.String params.cwd);
      ("tty", Json.Bool params.tty);
      ( "env",
        Json.Object (List.map (fun (k, v) -> (k, Json.String v)) params.env) );
    ]

type process_event =
  | Output_delta of { process_id : string; chunk : string }
  | Exited of { process_id : string; exit_code : int option }
  | Closed of { process_id : string }

let process_event_method = function
  | Output_delta _ -> exec_output_delta_method
  | Exited _ -> exec_exited_method
  | Closed _ -> exec_closed_method
