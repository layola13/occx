(* Thread-scoped config sources (OCCX-023).

   Upstream correspondence (baseline 52baeae):
   - ThreadConfigContext / SessionThreadConfig / UserThreadConfig /
     ThreadConfigSource / ThreadConfigLoadError(+Code) /
     ThreadConfigLoader trait shape / StaticThreadConfigLoader /
     NoopThreadConfigLoader / thread_config_source_to_layer:
     config/src/thread_config.rs
   - RemoteThreadConfigLoader: config/src/thread_config/remote.rs
     (gRPC transport; STUB-registered, proto surface in inventory:
     thread_config/proto/codex.thread_config.v1.rs)
   - generate-proto example: config/examples/generate-proto.rs

   Reuse note: no ococ equivalent. *)

module T = Codex_toml

type thread_config_context = {
  thread_id : string option;
  cwd : string option;
}

type session_thread_config = {
  model_provider : string option;
  model_providers : (string * Codex_config_model_provider.model_provider_info) list;
  features : (string * bool) list;
}

let empty_session_thread_config =
  { model_provider = None; model_providers = []; features = [] }

type user_thread_config = unit

type thread_config_source =
  | Session of session_thread_config
  | User of user_thread_config

type thread_config_load_error_code =
  | Auth
  | Timeout
  | Parse
  | Request_failed
  | Internal

type thread_config_load_error = {
  code : thread_config_load_error_code;
  message : string;
  status_code : int option;
}

let load_error code status_code message = { code; message; status_code }

(* session source -> config layer table (model_provider, providers,
   feature pins); empty session config produces no layer upstream *)
let thread_config_source_to_layer = function
  | User () -> None
  | Session session ->
      let entries =
        (match session.model_provider with
        | Some provider -> [ ("model_provider", T.String provider) ]
        | None -> [])
        @ (if session.features = [] then []
           else
             [
               ( "features",
                 T.Table
                   (List.map
                      (fun (k, v) -> (k, T.Boolean v))
                      session.features) );
             ])
        @
        if session.model_providers = [] then []
        else
          [
            ( "model_providers",
              T.Table
                (List.map
                   (fun (id, provider) ->
                     ( id,
                       provider.Codex_config_model_provider.raw ))
                   session.model_providers) );
          ]
      in
      if entries = [] then None else Some (T.Table entries)

type thread_config_loader = {
  load :
    thread_config_context ->
    (thread_config_source list, thread_config_load_error) result;
}

let noop_thread_config_loader = { load = (fun _ -> Ok []) }

let static_thread_config_loader sources = { load = (fun _ -> Ok sources) }

let load_config_layers loader context =
  match loader.load context with
  | Error e -> Error e
  | Ok sources ->
      Ok (List.filter_map thread_config_source_to_layer sources)

(* STUB: RemoteThreadConfigLoader gRPC fetch (thread_config/remote.rs)
   needs the exec-server/transport tracks; error codes and layer
   conversion above are the config surface. *)
let remote_stub_reason =
  "STUB: thread_config/remote.rs gRPC transport awaiting exec-server \
   wiring"
