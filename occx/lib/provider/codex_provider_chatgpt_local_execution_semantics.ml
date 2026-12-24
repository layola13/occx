(* Completeness deepening round 22 (2026-12-25): chatgpt +
   local-provider execution本体, semantic 1:1 at baseline
   52baeae.  Round 7 transcribed chatgpt / ollama / lmstudio as
   decision plans over supplied state; this module executes
   them.  chatgpt本体: the cached-client reuse key (factory +
   residency bytes, poisoned lock recovered), get/post auth
   gates with their distinct wording, URL join, header order
   (default headers, auth headers, OAI-Product-Sku, JSON
   content type), timeout application (GET only when present,
   POST always), response classification with the verbatim
   contexts, prepare_client_auth (runtime destination
   validation, auth resolution, factory binding, cached
   client), and the connector directory/metadata reads over it
   (apps gate, cache context, missing-id batch fetch at
   /ps/apps/batch, requested-id filter, store commit, merge
   with plugin apps).  ollama本体: connect probe (openai-compat
   vs native health endpoint, route error surfaces itself,
   every other failure is the connection wording), fetch_models
   (non-success is empty), fetch_version (trim, v-prefix,
   unparsable is None), pull_model_stream over the real
   scanned-prefix line buffer (blank/invalid lines skipped,
   events in order, error line ends the stream after its
   events, success line yields Success again and ends it, a
   chunk error ends it silently), pull_with_reporter (announce
   first, reporter errors propagate, Pull failed / stream-ended
   wordings), the CLI reporter writing to a supplied sink with
   real timing (TUI delegates verbatim), ensure_oss_ready
   (fetch failure warns and proceeds) and
   ensure_responses_supported.  lmstudio本体: connect check,
   load_model, fetch_models (data-array ladder), find_lms
   (PATH, then ~/.lmstudio/bin fallback on the real
   filesystem), download_model (real child process, inherited
   stdout, null stderr, exit-code wording with -1 on signal)
   and ensure_oss_ready (connect failure propagates, missing
   model downloads, fetch failure warns, load spawns in the
   background).  HTTP sends ride the registered sqrequest seam
   through the round-22 backend execution module's send type;
   the send is injectable exactly where upstream injects the
   RouteAwareClientPool.  Credential values never appear in
   results or errors.  Copy complete first; literals verbatim. *)

module J = Codex_json
module B = Codex_provider_backend_local_root_semantics
module E = Codex_provider_backend_local_execution_semantics
module T = Codex_transport

type io_error = { kind : string; message : string }

let io_other message = { kind = "other"; message }
let io_invalid_data message = { kind = "invalid_data"; message }
let io_not_found message = { kind = "not_found"; message }

type 'a io_result = ('a, io_error) result

let trim_ascii = E.trim_ascii

(* ---------- chatgpt client本体 ---------- *)

type chatgpt_auth_snapshot = {
  uses_codex_backend : bool;
  account_id : string option;
  user_id : string option;
  is_workspace_account : bool;
  apply_auth_headers :
    (string * string) list -> ((string * string) list, string) result;
}

type chatgpt_config = {
  chatgpt_base_url : string;
  default_headers : (string * string) list;
  factory_id : string;
  residency : string option;
  apps_enabled : bool;
  apps_mcp_product_sku : string option;
  send : E.send_fn;
  validate_runtime_destination : string -> (unit, string) result;
  resolve_request_auth :
    chatgpt_auth_snapshot ->
    has_runtime:bool ->
    (chatgpt_auth_snapshot * string, string) result;
  (* auth_provider_for_request + bind_http_client_factory: the
     resolved snapshot and the bound factory id. *)
}

(* CachedChatGptClient: one process-wide cell keyed by factory
   and residency bytes; a poisoned lock is recovered. *)
type cached_chatgpt_client = {
  cached_factory : string;
  cached_residency : string option;
  cached_send : E.send_fn;
}

let chatgpt_client_cache : cached_chatgpt_client option ref = ref None
let chatgpt_client_cache_mutex = Mutex.create ()

let chatgpt_client config ~factory_id ~residency =
  Mutex.lock chatgpt_client_cache_mutex;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock chatgpt_client_cache_mutex)
    (fun () ->
      match !chatgpt_client_cache with
      | Some cached
        when B.chatgpt_client_cache_reuse
               ~cached_factory:cached.cached_factory ~factory:factory_id
               ~cached_residency:cached.cached_residency ~residency ->
          cached.cached_send
      | _ ->
          let send = config.send in
          chatgpt_client_cache :=
            Some
              {
                cached_factory = factory_id;
                cached_residency = residency;
                cached_send = send;
              };
          send)

let reset_chatgpt_client_cache () =
  Mutex.lock chatgpt_client_cache_mutex;
  chatgpt_client_cache := None;
  Mutex.unlock chatgpt_client_cache_mutex

(* prepare_client_auth: runtime presence validates the
   destination first, then auth resolution with empty headers,
   then factory binding, then the cached chatgpt client. *)
let prepare_client_auth config auth ~has_runtime ~url =
  let destination =
    if has_runtime then config.validate_runtime_destination url
    else Ok ()
  in
  match destination with
  | Error message -> Error message
  | Ok () -> (
      match config.resolve_request_auth auth ~has_runtime with
      | Error message -> Error message
      | Ok (resolved, factory_id) ->
          let residency =
            E.header_get config.default_headers
              "x-openai-internal-codex-residency"
          in
          Ok (chatgpt_client config ~factory_id ~residency, resolved))

let chatgpt_request config auth ~has_runtime ~is_post ~path ~product_sku
    ~timeout ~body =
  match
    B.chatgpt_request_gate ~is_post
      ~uses_codex_backend:auth.uses_codex_backend
      ~has_account_id:(auth.account_id <> None)
  with
  | Error message -> Error message
  | Ok () -> (
      let url =
        B.chatgpt_request_url ~chatgpt_base_url:config.chatgpt_base_url
          ~path
      in
      match prepare_client_auth config auth ~has_runtime ~url with
      | Error message -> Error message
      | Ok (send, resolved) -> (
          match resolved.apply_auth_headers [] with
          | Error message -> Error message
          | Ok auth_headers ->
              let headers =
                E.headers_insert_all config.default_headers auth_headers
              in
              let headers =
                E.headers_insert_all headers
                  (B.chatgpt_request_headers ~product_sku)
              in
              let meth = if is_post then "POST" else "GET" in
              let do_send () =
                send { T.meth; url; headers; body }
              in
              let outcome =
                match timeout with
                | None -> Ok (do_send ())
                | Some seconds -> (
                    match E.with_timeout seconds do_send with
                    | None ->
                        Error
                          (E.send_error E.Send_timeout "timeout")
                    | Some (Error message) ->
                        Error (E.send_error E.Send_other message)
                    | Some (Ok result) -> Ok result)
              in
              (match outcome with
               | Error error ->
                   Error
                     (B.chatgpt_send_error_context ^ ": "
                    ^ error.E.message)
               | Ok (Error error) ->
                   Error
                     (B.chatgpt_send_error_context ^ ": "
                    ^ error.E.message)
               | Ok (Ok response) -> (
                   match
                     B.chatgpt_response_decision
                       ~status:response.T.status ~body:response.T.body
                   with
                   | Error message -> Error message
                   | Ok body -> (
                       match J.of_string body with
                       | Ok value -> Ok value
                       | Error error ->
                           Error
                             (B.chatgpt_parse_error_context ^ ": "
                            ^ error))))))

let chatgpt_get_request_with_timeout config auth ~has_runtime ~path
    ~timeout =
  chatgpt_request config auth ~has_runtime ~is_post:false ~path
    ~product_sku:B.chatgpt_get_product_sku ~timeout ~body:None

let chatgpt_post_request_with_timeout config auth ~has_runtime ~path
    ~body ~timeout ~product_sku =
  chatgpt_request config auth ~has_runtime ~is_post:true ~path
    ~product_sku ~timeout:(Some timeout)
    ~body:(Some (J.to_string body))

(* ---------- chatgpt connectors本体 ---------- *)

let directory_connectors_timeout_seconds = 60.0
let connector_metadata_timeout_seconds = 60.0
let default_apps_product_sku = "codex"

type connector_directory_cache = {
  mutable entries : (string * J.t list) list;
  mutable metadata_records : (string * (string * J.t) list) list;
}

let new_connector_directory_cache () =
  { entries = []; metadata_records = [] }

(* ConnectorDirectoryCacheContext key: base url + account +
   workspace scope, as the store is scoped. *)
let connector_directory_cache_key config auth =
  String.concat "|"
    [
      config.chatgpt_base_url;
      (match auth.account_id with Some id -> id | None -> "");
      (match auth.user_id with Some id -> id | None -> "");
      string_of_bool auth.is_workspace_account;
    ]

let merge_directory_and_plugin_connectors connectors plugin_apps =
  let known =
    List.filter_map (fun app -> J.get_string "id" app) connectors
  in
  connectors
  @ List.filter_map
      (fun app_id ->
        if List.mem app_id known then None
        else Some (J.obj [ ("id", J.str app_id) ]))
      plugin_apps

let list_cached_all_connectors config cache auth ~plugin_apps =
  if not config.apps_enabled then Some []
  else
    match auth with
    | None -> None
    | Some auth -> (
        let key = connector_directory_cache_key config auth in
        match List.assoc_opt key cache.entries with
        | None -> None
        | Some connectors ->
            Some
              (merge_directory_and_plugin_connectors connectors
                 plugin_apps))

(* list_all_connectors_with_options: apps gate, auth required,
   runtime bound to the chatgpt base url, directory fetch with
   the 60s timeout unless cached and not force-refetch. *)
let list_all_connectors_with_options config cache auth ~has_runtime
    ~force_refetch ~plugin_apps ~directory_path =
  if not config.apps_enabled then Ok []
  else
    match auth with
    | None -> Error "ChatGPT auth not available"
    | Some auth -> (
        let key = connector_directory_cache_key config auth in
        let cached =
          if force_refetch then None else List.assoc_opt key cache.entries
        in
        match cached with
        | Some connectors ->
            Ok (merge_directory_and_plugin_connectors connectors plugin_apps)
        | None -> (
            match
              chatgpt_get_request_with_timeout config auth ~has_runtime
                ~path:directory_path
                ~timeout:(Some directory_connectors_timeout_seconds)
            with
            | Error message -> Error message
            | Ok response ->
                let connectors =
                  match J.get_list "apps" response with
                  | Some apps -> apps
                  | None -> (
                      match response with
                      | J.Arr apps -> apps
                      | _ -> [])
                in
                cache.entries <-
                  (key, connectors)
                  :: List.filter
                       (fun (existing, _) -> existing <> key)
                       cache.entries;
                Ok
                  (merge_directory_and_plugin_connectors connectors
                     plugin_apps)))

type connector_metadata_read_result = {
  apps : J.t list;
  missing_app_ids : string list;
}

(* read_connector_metadata: the store scope is captured before
   the backend request; fresh records serve first, only missing
   ids are batch-fetched, unrequested fetched ids are dropped,
   fetched records commit to the captured scope. *)
let read_connector_metadata config cache auth ~has_runtime ~app_ids
    ~include_tools =
  match
    B.chatgpt_request_gate ~is_post:true
      ~uses_codex_backend:auth.uses_codex_backend
      ~has_account_id:(auth.account_id <> None)
  with
  | Error message -> Error message
  | Ok () ->
      let key = connector_directory_cache_key config auth in
      let fresh =
        match List.assoc_opt key cache.metadata_records with
        | Some records -> records
        | None -> []
      in
      let metadata_by_id = ref [] in
      List.iter
        (fun app_id ->
          match List.assoc_opt app_id fresh with
          | Some record ->
              metadata_by_id := (app_id, record) :: !metadata_by_id
          | None -> ())
        app_ids;
      let missing_ids =
        List.filter
          (fun app_id -> not (List.mem_assoc app_id !metadata_by_id))
          app_ids
      in
      let fetch_missing () =
        if missing_ids = [] then Ok ()
        else
          let product_sku =
            match config.apps_mcp_product_sku with
            | Some sku -> sku
            | None -> default_apps_product_sku
          in
          let body =
            J.obj
              [
                ("app_ids", J.arr (List.map J.str missing_ids));
                ("include_tools", J.bool include_tools);
              ]
          in
          match
            chatgpt_post_request_with_timeout config auth ~has_runtime
              ~path:"/ps/apps/batch" ~body
              ~timeout:connector_metadata_timeout_seconds ~product_sku
          with
          | Error message -> Error message
          | Ok response ->
              let fetched =
                match J.get_list "apps" response with
                | Some apps -> apps
                | None -> []
              in
              let requested = ref missing_ids in
              let accepted =
                List.filter_map
                  (fun app ->
                    match J.get_string "id" app with
                    | Some id when List.mem id !requested ->
                        requested :=
                          List.filter (fun other -> other <> id)
                            !requested;
                        Some (id, app)
                    | _ -> None)
                  fetched
              in
              (* store.commit under the captured scope *)
              let records =
                accepted
                @ List.filter
                    (fun (id, _) -> not (List.mem_assoc id accepted))
                    fresh
              in
              cache.metadata_records <-
                (key, records)
                :: List.filter
                     (fun (existing, _) -> existing <> key)
                     cache.metadata_records;
              List.iter
                (fun (id, app) ->
                  metadata_by_id := (id, app) :: !metadata_by_id)
                accepted;
              Ok ()
      in
      (match fetch_missing () with
       | Error message -> Error message
       | Ok () ->
           let apps =
             List.filter_map
               (fun app_id -> List.assoc_opt app_id !metadata_by_id)
               app_ids
           in
           let missing_app_ids =
             List.filter
               (fun app_id ->
                 not (List.mem_assoc app_id !metadata_by_id))
               app_ids
           in
           Ok { apps; missing_app_ids })

(* ---------- ollama本体 ---------- *)

type ollama_client = {
  ollama_send : E.send_fn;
  ollama_send_streaming :
    T.http_request -> (string -> unit) -> (int, E.send_error) result;
  host_root : string;
  uses_openai_compat : bool;
  warnings : string list ref;
}

let default_send_streaming send request on_chunk =
  match send request with
  | Error error -> Error error
  | Ok response ->
      on_chunk response.T.body;
      Ok response.T.status

let ollama_probe_server client =
  let url =
    B.ollama_probe_url ~uses_openai_compat:client.uses_openai_compat
      ~host_root:client.host_root
  in
  match
    client.ollama_send
      { T.meth = "GET"; url; headers = []; body = None }
  with
  | Error error when error.E.kind = E.Send_route ->
      client.warnings :=
        ("Failed to initialize Ollama HTTP transport: " ^ error.E.message)
        :: !(client.warnings);
      Error (io_other error.E.message)
  | Error error ->
      client.warnings :=
        ("Failed to connect to Ollama server: " ^ error.E.message)
        :: !(client.warnings);
      Error (io_other B.ollama_connection_error)
  | Ok response ->
      if E.is_success_status response.T.status then Ok ()
      else begin
        client.warnings :=
          Printf.sprintf "Failed to probe server at %s: HTTP %s"
            client.host_root (E.status_display response.T.status)
          :: !(client.warnings);
        Error (io_other B.ollama_connection_error)
      end

let ollama_connect ?(send = E.default_send) ?send_streaming base_url =
  let uses_openai_compat, host_root, _pool =
    B.ollama_connect_plan base_url
  in
  let client =
    {
      ollama_send = send;
      ollama_send_streaming =
        (match send_streaming with
         | Some streaming -> streaming
         | None -> default_send_streaming send);
      host_root;
      uses_openai_compat;
      warnings = ref [];
    }
  in
  match ollama_probe_server client with
  | Ok () -> Ok client
  | Error error -> Error error

let ollama_fetch_models client =
  let url = B.ollama_tags_url client.host_root in
  match
    client.ollama_send
      { T.meth = "GET"; url; headers = []; body = None }
  with
  | Error error -> Error (io_other error.E.message)
  | Ok response ->
      if not (E.is_success_status response.T.status) then Ok []
      else
        (match J.of_string response.T.body with
         | Error error -> Error (io_other error)
         | Ok value ->
             let names =
               match J.get_list "models" value with
               | None -> []
               | Some models ->
                   List.filter_map
                     (fun model -> J.get_string "name" model)
                     models
             in
             Ok
               (B.ollama_fetch_models_decision
                  ~status:response.T.status ~names))

let ollama_fetch_version client =
  let url = B.ollama_version_url client.host_root in
  match
    client.ollama_send
      { T.meth = "GET"; url; headers = []; body = None }
  with
  | Error error -> Error (io_other error.E.message)
  | Ok response ->
      if not (E.is_success_status response.T.status) then Ok None
      else
        (match J.of_string response.T.body with
         | Error error -> Error (io_other error)
         | Ok value ->
             let version = J.get_string "version" value in
             (match
                B.ollama_fetch_version_decision
                  ~status:response.T.status ~version
              with
              | Some parsed -> Ok (Some parsed)
              | None ->
                  (match version with
                   | Some version
                     when B.ollama_parse_version version = None ->
                       client.warnings :=
                         Printf.sprintf
                           "Failed to parse Ollama version `%s`"
                           (trim_ascii version)
                         :: !(client.warnings)
                   | _ -> ());
                  Ok None))

(* pull events from one parsed line, upstream order: events,
   then error termination, then success termination. *)
let pull_events_of_line line =
  let text = trim_ascii line in
  if text = "" then ([], `Continue)
  else
    match J.of_string text with
    | Error _ -> ([], `Continue)
    | Ok value ->
        let status = J.get_string "status" value in
        let digest = J.get_string "digest" value in
        let total = J.get_int64 "total" value in
        let completed = J.get_int64 "completed" value in
        let events =
          B.pull_events_from_value ~status ~digest ~total ~completed
        in
        (match J.get_string "error" value with
         | Some message -> (events @ [ B.Pull_error message ], `End)
         | None ->
             if status = Some "success" then
               (* pull_events_from_value already yielded Success;
                  the stream yields it again and returns. *)
               (events @ [ B.Pull_success ], `End)
             else (events, `Continue))

(* pull_model_stream: events are delivered to [on_event] as
   lines complete; a chunk error ends the stream silently. *)
let ollama_pull_model_stream client model on_event =
  let url = B.ollama_pull_url client.host_root in
  let buffer = B.line_buffer_new () in
  let ended = ref false in
  let status_seen = ref None in
  let on_chunk chunk =
    if not !ended then begin
      B.line_buffer_extend buffer chunk;
      let rec drain () =
        match B.line_buffer_take_line buffer with
        | None -> ()
        | Some line ->
            let events, outcome = pull_events_of_line line in
            List.iter on_event events;
            (match outcome with
             | `End -> ended := true
             | `Continue -> drain ())
      in
      drain ()
    end
  in
  match
    client.ollama_send_streaming
      {
        T.meth = "POST";
        url;
        headers = [ ("content-type", "application/json") ];
        body = Some (J.to_string (B.ollama_pull_body model));
      }
      on_chunk
  with
  | Error error ->
      (* A send failure before any status is the io error; a
         chunk error mid-stream ends silently. *)
      if !status_seen = None && not !ended then
        Error (io_other error.E.message)
      else Ok ()
  | Ok status -> (
      status_seen := Some status;
      match B.ollama_pull_start_decision status with
      | Ok () -> Ok ()
      | Error message -> Error (io_other message))

(* CliProgressReporter本体 over a supplied sink (stderr
   upstream); TuiProgressReporter delegates verbatim. *)
type cli_reporter = {
  mutable state : B.cli_reporter_state;
  mutable last_instant : float;
  sink : string -> (unit, io_error) result;
}

let cli_reporter_new ?(sink = fun text ->
      output_string stderr text;
      flush stderr;
      Ok ())
    () =
  { state = B.cli_reporter_new; last_instant = Unix.gettimeofday (); sink }

let cli_reporter_on_event reporter event =
  match event with
  | B.Pull_status status -> (
      let state, rendered = B.cli_status_render reporter.state status in
      reporter.state <- state;
      match rendered with
      | None -> Ok ()
      | Some line -> reporter.sink line)
  | B.Pull_chunk_progress { progress_digest; progress_total;
                            progress_completed } ->
      let state, sum_total, sum_completed =
        B.cli_progress_update reporter.state ~digest:progress_digest
          ~total:progress_total ~completed:progress_completed
      in
      reporter.state <- state;
      if sum_total <= 0L then Ok ()
      else
        let header_result =
          if not reporter.state.B.reporter_printed_header then begin
            reporter.state <-
              { reporter.state with B.reporter_printed_header = true };
            reporter.sink (B.cli_progress_header sum_total)
          end
          else Ok ()
        in
        (match header_result with
         | Error error -> Error error
         | Ok () ->
             let now = Unix.gettimeofday () in
             let dt = now -. reporter.last_instant in
             let text =
               B.cli_progress_line ~sum_total ~sum_completed
                 ~last_completed_sum:
                   reporter.state.B.reporter_last_completed_sum ~dt
             in
             reporter.state <-
               {
                 reporter.state with
                 B.reporter_last_completed_sum = sum_completed;
               };
             reporter.last_instant <- now;
             let pad =
               max 0
                 (reporter.state.B.reporter_last_line_len
                - String.length text)
             in
             reporter.state <-
               {
                 reporter.state with
                 B.reporter_last_line_len = String.length text;
               };
             reporter.sink ("\r" ^ text ^ String.make pad ' '))
  | B.Pull_error _ -> Ok ()
  | B.Pull_success -> reporter.sink "\n"

let tui_reporter_on_event = cli_reporter_on_event

(* pull_with_reporter: announce, drive the reporter, Success
   returns, Error is Pull failed, exhaustion is the
   unexpected-end wording; reporter errors propagate first. *)
let ollama_pull_with_reporter client model reporter =
  match
    cli_reporter_on_event reporter
      (B.Pull_status (B.ollama_pull_announce model))
  with
  | Error error -> Error error
  | Ok () ->
      let outcome = ref `Exhausted in
      let reporter_error = ref None in
      let on_event event =
        if !reporter_error = None then
          match cli_reporter_on_event reporter event with
          | Error error -> reporter_error := Some error
          | Ok () -> (
              match event with
              | B.Pull_success -> outcome := `Success
              | B.Pull_error message -> outcome := `Error message
              | B.Pull_status _ | B.Pull_chunk_progress _ -> ())
      in
      (match ollama_pull_model_stream client model on_event with
       | Error error -> Error error
       | Ok () -> (
           match !reporter_error with
           | Some error -> Error error
           | None -> (
               match B.ollama_pull_outcome !outcome with
               | Ok () -> Ok ()
               | Error message -> Error (io_other message))))

let ollama_ensure_oss_ready ?reporter client model =
  let model =
    match model with
    | Some model -> model
    | None -> B.ollama_default_oss_model
  in
  match ollama_fetch_models client with
  | Ok models ->
      if List.mem model models then Ok ()
      else
        let reporter =
          match reporter with
          | Some reporter -> reporter
          | None -> cli_reporter_new ()
        in
        ollama_pull_with_reporter client model reporter
  | Error error ->
      client.warnings :=
        B.ollama_fetch_models_warn error.message :: !(client.warnings);
      Ok ()

let ollama_ensure_responses_supported client =
  match ollama_fetch_version client with
  | Error error -> Error error
  | Ok version -> (
      match B.ollama_ensure_responses_supported version with
      | Ok () -> Ok ()
      | Error message -> Error (io_other message))

(* ---------- lmstudio本体 ---------- *)

type lmstudio_client = {
  lmstudio_send : E.send_fn;
  base_url : string;
  warnings : string list ref;
  run_download : string -> string -> (int option, string) result;
  (* lms path -> model -> exit code (None = signal) *)
  find_lms_override : (unit -> (string, io_error) result) option;
}

let default_run_download lms model =
  try
    let pid =
      Unix.create_process lms
        (Array.of_list (lms :: B.lmstudio_download_args model))
        Unix.stdin Unix.stdout
        (Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0o666)
    in
    let _, status = Unix.waitpid [] pid in
    Ok
      (match status with
       | Unix.WEXITED code -> Some code
       | Unix.WSIGNALED _ | Unix.WSTOPPED _ -> None)
  with Unix.Unix_error (error, _, _) ->
    Error (Unix.error_message error)

let lmstudio_check_server client =
  let url = B.lmstudio_models_url client.base_url in
  match
    client.lmstudio_send
      { T.meth = "GET"; url; headers = []; body = None }
  with
  | Error _ -> (
      match
        B.lmstudio_check_server_decision ~send_outcome:`Send_error
          ~status:0
      with
      | Ok () -> Ok ()
      | Error message -> Error (io_other message))
  | Ok response -> (
      match
        B.lmstudio_check_server_decision ~send_outcome:`Sent
          ~status:response.T.status
      with
      | Ok () -> Ok ()
      | Error message -> Error (io_other message))

let lmstudio_connect ?(send = E.default_send)
    ?(run_download = default_run_download) ?find_lms_override base_url =
  let client =
    {
      lmstudio_send = send;
      base_url;
      warnings = ref [];
      run_download;
      find_lms_override;
    }
  in
  match lmstudio_check_server client with
  | Ok () -> Ok client
  | Error error -> Error error

let lmstudio_load_model client model =
  let url = B.lmstudio_responses_url client.base_url in
  match
    client.lmstudio_send
      {
        T.meth = "POST";
        url;
        headers = [ ("Content-Type", "application/json") ];
        body = Some (J.to_string (B.lmstudio_load_model_body model));
      }
  with
  | Error error -> (
      match
        B.lmstudio_load_model_decision
          ~send_outcome:(`Send_error error.E.message) ~status:0
      with
      | Ok () -> Ok ()
      | Error message -> Error (io_other message))
  | Ok response -> (
      match
        B.lmstudio_load_model_decision ~send_outcome:`Sent
          ~status:response.T.status
      with
      | Ok () -> Ok ()
      | Error message -> Error (io_other message))

let lmstudio_fetch_models client =
  let url = B.lmstudio_models_url client.base_url in
  match
    client.lmstudio_send
      { T.meth = "GET"; url; headers = []; body = None }
  with
  | Error error -> (
      match
        B.lmstudio_fetch_models_decision
          ~send_outcome:(`Send_error error.E.message) ~status:0
          ~data_ids:None
      with
      | Ok ids -> Ok ids
      | Error message -> Error (io_other message))
  | Ok response ->
      if not (E.is_success_status response.T.status) then
        match
          B.lmstudio_fetch_models_decision ~send_outcome:`Sent
            ~status:response.T.status ~data_ids:None
        with
        | Ok ids -> Ok ids
        | Error message -> Error (io_other message)
      else
        (match J.of_string response.T.body with
         | Error error ->
             Error (io_invalid_data (B.lmstudio_json_parse_error error))
         | Ok value ->
             let data_ids =
               match J.get_list "data" value with
               | None -> None
               | Some data ->
                   Some
                     (List.filter_map
                        (fun model -> J.get_string "id" model)
                        data)
             in
             (match
                B.lmstudio_fetch_models_decision ~send_outcome:`Sent
                  ~status:response.T.status ~data_ids
              with
              | Ok ids -> Ok ids
              | Error message -> Error (io_invalid_data message)))

let which_in_path name =
  match Sys.getenv_opt "PATH" with
  | None -> false
  | Some path ->
      List.exists
        (fun dir ->
          dir <> ""
          &&
          try
            Unix.access (Filename.concat dir name) [ Unix.X_OK ];
            true
          with Unix.Unix_error _ -> false)
        (String.split_on_char ':' path)

let lmstudio_find_lms_with_home_dir home_dir =
  let home =
    match home_dir with
    | Some dir -> dir
    | None -> (
        match Sys.getenv_opt "HOME" with
        | Some home -> home
        | None -> "")
  in
  let fallback = home ^ "/.lmstudio/bin/lms" in
  match
    B.lmstudio_find_lms_decision ~in_path:(which_in_path "lms") ~home
      ~is_windows:false ~fallback_exists:(Sys.file_exists fallback)
  with
  | Ok lms -> Ok lms
  | Error message -> Error (io_not_found message)

let lmstudio_find_lms () = lmstudio_find_lms_with_home_dir None

let lmstudio_download_model client model =
  let find =
    match client.find_lms_override with
    | Some find -> find
    | None -> lmstudio_find_lms
  in
  match find () with
  | Error error -> Error error
  | Ok lms -> (
      output_string stderr (B.lmstudio_downloading_line model ^ "\n");
      flush stderr;
      match client.run_download lms model with
      | Error message -> (
          match
            B.lmstudio_download_decision ~lms ~model
              ~spawn_outcome:(`Spawn_error message) ~exit_code:None
          with
          | Ok () -> Ok ()
          | Error message -> Error (io_other message))
      | Ok exit_code -> (
          match
            B.lmstudio_download_decision ~lms ~model
              ~spawn_outcome:`Ran ~exit_code
          with
          | Ok () -> Ok ()
          | Error message -> Error (io_other message)))

(* ensure_oss_ready (LM Studio): connect propagates, missing
   downloads, fetch failure warns, load spawns in background. *)
let lmstudio_ensure_oss_ready ?send ?run_download ?find_lms_override
    ~model ~base_url () =
  let model =
    match model with
    | Some model -> model
    | None -> B.lmstudio_default_oss_model
  in
  match lmstudio_connect ?send ?run_download ?find_lms_override base_url with
  | Error error -> Error error
  | Ok client ->
      let ready =
        match lmstudio_fetch_models client with
        | Ok models ->
            if List.mem model models then Ok ()
            else lmstudio_download_model client model
        | Error error ->
            client.warnings :=
              B.lmstudio_fetch_models_warn error.message
              :: !(client.warnings);
            Ok ()
      in
      (match ready with
       | Error error -> Error error
       | Ok () ->
           let _thread =
             Thread.create
               (fun () ->
                 match lmstudio_load_model client model with
                 | Ok () -> ()
                 | Error error ->
                     client.warnings :=
                       B.lmstudio_load_failure_warn ~model
                         ~error:error.message
                       :: !(client.warnings))
               ()
           in
           Ok client)

(* ---------- registry ---------- *)

let registry =
  [
    "chatgpt_client"; "chatgpt_get_request_with_timeout";
    "chatgpt_post_request_with_timeout"; "prepare_client_auth";
    "list_cached_all_connectors"; "list_all_connectors_with_options";
    "read_connector_metadata"; "merge_connectors_with_accessible";
    "OllamaClient::connect"; "OllamaClient::probe_server";
    "OllamaClient::fetch_models"; "OllamaClient::fetch_version";
    "OllamaClient::pull_model_stream";
    "OllamaClient::pull_with_reporter";
    "CliProgressReporter::on_event"; "TuiProgressReporter::on_event";
    "ollama::ensure_oss_ready"; "ollama::ensure_responses_supported";
    "LMStudioClient::connect"; "LMStudioClient::check_server";
    "LMStudioClient::load_model"; "LMStudioClient::fetch_models";
    "LMStudioClient::find_lms"; "LMStudioClient::download_model";
    "lmstudio::ensure_oss_ready";
  ]

let registry_count = List.length registry
