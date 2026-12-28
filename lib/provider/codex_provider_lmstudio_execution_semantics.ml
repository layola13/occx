(* Completeness deepening round 57 (2026-12-25): lmstudio
   execution本体, semantic 1:1 at 52baeae.  Earlier rounds
   transcribed lmstudio/src/{lib,client}.rs as shaping over
   supplied state (Codex_local_providers_websocket verdicts/
   plans, Codex_backend list/find shaping); this module
   executes the layer that shaping left out — connect probing
   before the client exists, check/fetch/load request order
   and error wording, find_lms PATH-then-fallback resolution,
   download_model process execution, and ensure_oss_ready
   with its spawned background load.  Transport, process,
   filesystem probes, spawn and tracing are host callbacks
   with upstream ordering.  Overlap registered only: shaping
   from Codex_local_providers_websocket and Codex_backend;
   nothing replaced.  DEMO web_search/default tool supply and
   the permissions bridge are untouched.  ococ overlap
   unchanged. *)

module J = Codex_json
module L = Codex_local_providers_websocket
module B = Codex_backend

let registry =
  [
    "lmstudio connect check server before ok";
    "lmstudio connect get models url trailing slashes trimmed";
    "lmstudio connect transport error connection wording only";
    "lmstudio connect non-success status prefix plus wording";
    "lmstudio connect success any 2xx body ignored";
    "lmstudio connect timeout 5s route class other no legacy ca";
    "lmstudio client clone shares base url";
    "lmstudio fetch models get models url";
    "lmstudio fetch models transport request failed wording";
    "lmstudio fetch models non-success failed wording status";
    "lmstudio fetch models json invalid data wording";
    "lmstudio fetch models missing data invalid data wording";
    "lmstudio fetch models non-array data invalid data wording";
    "lmstudio fetch models drops idless keeps order duplicates";
    "lmstudio load model post responses url";
    "lmstudio load model content type header json body";
    "lmstudio load model body model empty input max tokens 1";
    "lmstudio load model transport request failed wording";
    "lmstudio load model non-success failed wording status";
    "lmstudio load model success info log wording";
    "lmstudio find lms path hit wins no fallback probe";
    "lmstudio find lms unix fallback home lmstudio bin";
    "lmstudio find lms windows fallback exe suffix";
    "lmstudio find lms empty home root fallback";
    "lmstudio find lms fallback existence not executability";
    "lmstudio find lms missing not found install wording";
    "lmstudio download find failure before eprintln";
    "lmstudio download eprintln downloading model";
    "lmstudio download argv get yes model";
    "lmstudio download stdout inherit stderr null";
    "lmstudio download spawn failure wording";
    "lmstudio download nonzero exit code wording";
    "lmstudio download signal exit code minus one";
    "lmstudio download success info log wording";
    "lmstudio ensure oss default model openai gpt-oss-20b";
    "lmstudio ensure oss connect fatal no fetch no spawn";
    "lmstudio ensure oss present model spawns load only";
    "lmstudio ensure oss absent model downloads then spawns";
    "lmstudio ensure oss download failure fatal no spawn";
    "lmstudio ensure oss fetch error warns spawns load";
    "lmstudio ensure oss load runs in spawned task";
    "lmstudio ensure oss load failure warns inside spawn";
    "lmstudio ensure oss returns before load completes";
  ]

let registry_count = List.length registry

(* ---------- host ---------- *)

type request = {
  req_method : string;
  req_url : string;
  req_headers : (string * string) list;
  req_body : J.t option;
}

type response = { resp_status : int; resp_body : string }

(* Process execution: Ok (Some code) exited, Ok None died by
   signal (status.code() is None), Error is the spawn/wait
   io error Display. *)
type process_result = (int option, string) result

type host = {
  send : request -> (response, string) result;
  warn : string -> unit;
  info : string -> unit;
  eprintln : string -> unit;
  which_lms : unit -> bool;
  home_dir : unit -> string;
  windows : bool;
  path_exists : string -> bool;
  run_process :
    program:string ->
    args:string list ->
    stdout:[ `Inherit ] ->
    stderr:[ `Null ] ->
    process_result;
  spawn : (unit -> unit) -> unit;
}

let default_oss_model = L.lmstudio_default_oss_model
let connection_error = L.lmstudio_connection_error
let connection_timeout_secs = L.lmstudio_connection_timeout_secs
let route_class = L.lmstudio_route_class

type client = { host : host; base_url : string }

let client_base_url client = client.base_url

(* LMStudioClient derives Clone over the pool + base_url. *)
let client_clone client = { host = client.host; base_url = client.base_url }

let get host url =
  host.send
    { req_method = "GET"; req_url = url; req_headers = []; req_body = None }

(* client.rs check_server: transport error collapses to the
   connection wording alone; non-success keeps the status
   prefix before the same sentence. *)
let check_server client =
  match get client.host (L.lmstudio_models_url client.base_url) with
  | Error _ -> Error connection_error
  | Ok resp ->
      if L.is_success_status resp.resp_status then Ok ()
      else
        Error
          (Printf.sprintf "Server returned error: %s %s"
             (L.status_display resp.resp_status) connection_error)

(* connect: pool with 5s connect timeout and
   ClientRouteClass::Other (no legacy custom-CA fallback,
   unlike ollama), then check_server before Ok.  The timeout
   bounds connect only; a slow response still passes. *)
let connect host base_url =
  let client = { host; base_url } in
  match check_server client with
  | Ok () -> Ok client
  | Error e -> Error e

let fetch_models client =
  match get client.host (L.lmstudio_models_url client.base_url) with
  | Error e -> Error (L.Lm_other ("Request failed: " ^ e))
  | Ok resp ->
      L.lmstudio_fetch_models_verdict (Ok (resp.resp_status, resp.resp_body))

(* load_model: POST {base}/responses, Content-Type
   application/json, {"model":m,"input":"","max_output_tokens":1};
   success only logs. *)
let load_model client model =
  let request =
    {
      req_method = "POST";
      req_url = L.lmstudio_responses_url client.base_url;
      req_headers = L.lmstudio_load_model_headers;
      req_body = Some (L.lmstudio_load_model_body model);
    }
  in
  match client.host.send request with
  | Error e -> Error ("Request failed: " ^ e)
  | Ok resp ->
      if L.is_success_status resp.resp_status then begin
        client.host.info
          (Printf.sprintf "Successfully loaded model '%s'" model);
        Ok ()
      end
      else
        Error
          (Printf.sprintf "Failed to load model: %s"
             (L.status_display resp.resp_status))

(* find_lms_with_home_dir: which("lms") first; else
   {home}/.lmstudio/bin/lms[.exe] by existence, home from
   HOME/USERPROFILE defaulting to "" (fallback then roots at
   "/.lmstudio/...").  Missing is NotFound. *)
let find_lms host =
  if host.which_lms () then Ok "lms"
  else
    let fallback =
      host.home_dir () ^ "/.lmstudio/bin/lms"
      ^ if host.windows then ".exe" else ""
    in
    if host.path_exists fallback then Ok fallback
    else
      Error
        ( "NotFound",
          "LM Studio not found. Please install LM Studio from \
           https://lmstudio.ai/" )

(* download_model: find_lms first (no eprintln when missing),
   then eprintln, then `lms get --yes {model}` with stdout
   inherited and stderr null; signal exit reports -1. *)
let download_model client model =
  match find_lms client.host with
  | Error (_kind, message) -> Error message
  | Ok lms -> (
      client.host.eprintln (Printf.sprintf "Downloading model: %s" model);
      match
        client.host.run_process ~program:lms
          ~args:[ "get"; "--yes"; model ] ~stdout:`Inherit ~stderr:`Null
      with
      | Error e ->
          Error
            (Printf.sprintf "Failed to execute '%s get --yes %s': %s" lms
               model e)
      | Ok (Some 0) ->
          client.host.info
            (Printf.sprintf "Successfully downloaded model '%s'" model);
          Ok ()
      | Ok code ->
          Error
            (Printf.sprintf "Model download failed with exit code: %d"
               (match code with Some c -> c | None -> -1)))

(* lib.rs ensure_oss_ready: connect is fatal; fetch failure
   warns and skips the download check; a missing model
   downloads (fatal, before any spawn); load_model runs in a
   spawned background task on a cloned client whose failure
   only warns, and ensure returns without waiting for it. *)
let ensure_oss_ready host model base_url =
  let model = match model with Some m -> m | None -> default_oss_model in
  match connect host base_url with
  | Error e -> Error e
  | Ok client -> (
      let proceed =
        match fetch_models client with
        | Ok models ->
            if List.exists (fun m -> m = model) models then Ok ()
            else download_model client model
        | Error err ->
            let message =
              match err with
              | L.Lm_other m -> m
              | L.Lm_invalid_data m -> m
            in
            host.warn
              (Printf.sprintf
                 "Failed to query local models from LM Studio: %s." message);
            Ok ()
      in
      match proceed with
      | Error e -> Error e
      | Ok () ->
          let cloned = client_clone client in
          host.spawn (fun () ->
              match load_model cloned model with
              | Ok () -> ()
              | Error e -> host.warn (L.lmstudio_load_warn model e));
          Ok ())

(* ---------- production agreement ---------- *)

let scripted_host responses =
  let queue = ref responses in
  let requests = ref [] in
  let warns = ref [] in
  let infos = ref [] in
  let eprintlns = ref [] in
  let spawned = ref [] in
  let processes = ref [] in
  let host =
    {
      send =
        (fun req ->
          requests := req :: !requests;
          match !queue with
          | [] -> Error "no scripted response"
          | r :: rest ->
              queue := rest;
              r);
      warn = (fun w -> warns := w :: !warns);
      info = (fun w -> infos := w :: !infos);
      eprintln = (fun w -> eprintlns := w :: !eprintlns);
      which_lms = (fun () -> false);
      home_dir = (fun () -> "/home/tester");
      windows = false;
      path_exists = (fun p -> p = "/home/tester/.lmstudio/bin/lms");
      run_process =
        (fun ~program ~args ~stdout:_ ~stderr:_ ->
          processes := (program, args) :: !processes;
          Ok (Some 0));
      spawn = (fun task -> spawned := task :: !spawned);
    }
  in
  (host, requests, warns, infos, eprintlns, spawned, processes)

let production_agrees () =
  registry_count = 43
  && default_oss_model = "openai/gpt-oss-20b"
  && connection_timeout_secs = 5 && route_class = "Other"
  && (let host, requests, _, _, _, spawned, processes =
        scripted_host
          [
            Ok { resp_status = 200; resp_body = "{}" };
            Ok
              {
                resp_status = 200;
                resp_body = "{\"data\":[{\"id\":\"other\"},{\"x\":1}]}";
              };
            Ok { resp_status = 200; resp_body = "{}" };
          ]
      in
      ensure_oss_ready host None "http://localhost:1234/v1/" = Ok ()
      && (match List.rev !requests with
          | [ check; fetch; ] ->
              check.req_url = "http://localhost:1234/v1/models"
              && fetch.req_url = "http://localhost:1234/v1/models"
          | _ -> false)
      && !processes
         = [
             ( "/home/tester/.lmstudio/bin/lms",
               [ "get"; "--yes"; "openai/gpt-oss-20b" ] );
           ]
      && (match !spawned with
          | [ task ] ->
              task ();
              (match List.rev !requests with
               | [ _; _; load ] ->
                   load.req_method = "POST"
                   && load.req_url = "http://localhost:1234/v1/responses"
                   && load.req_headers
                      = [ ("Content-Type", "application/json") ]
                   && load.req_body
                      = Some (L.lmstudio_load_model_body "openai/gpt-oss-20b")
               | _ -> false)
          | _ -> false))
  && (let host, _, warns, _, _, spawned, _ =
        scripted_host
          [
            Ok { resp_status = 200; resp_body = "{}" };
            Ok { resp_status = 500; resp_body = "" };
            Error "conn refused";
          ]
      in
      ensure_oss_ready host (Some "m") "http://h/v1" = Ok ()
      && !warns
         = [
             "Failed to query local models from LM Studio: Failed to \
              fetch models: 500 Internal Server Error.";
           ]
      && (match !spawned with
          | [ task ] ->
              task ();
              !warns
              = [
                  "Failed to load model m: Request failed: conn refused";
                  "Failed to query local models from LM Studio: Failed \
                   to fetch models: 500 Internal Server Error.";
                ]
          | _ -> false))
  && (let host, requests, _, _, _, spawned, _ =
        scripted_host [ Error "conn refused" ]
      in
      ensure_oss_ready host None "http://h/v1" = Error connection_error
      && List.length !requests = 1 && !spawned = [])
  && B.http_status_display 418 = "418 I'm a teapot"
  && B.http_status_display 599 = "599 <unknown status code>"
