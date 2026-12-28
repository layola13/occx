(* Completeness deepening round 57 (2026-12-25): ollama
   execution本体, semantic 1:1 at 52baeae.  Earlier rounds
   transcribed ollama/src/{lib,client,url,line_buffer,parser,
   pull}.rs as shaping over supplied state
   (Codex_local_providers_websocket verdicts/plans,
   Codex_backend list/pull shaping); this module executes the
   layer that shaping left out — connect probing before the
   client exists, fetch_models/fetch_version request order and
   error collapse, the pull NDJSON stream driven chunk by
   chunk, pull_with_reporter forwarding with reporter-error
   abortion, the Cli/Tui progress reporters writing through
   host callbacks with upstream state-mutation order on write
   failure, ensure_oss_ready and ensure_responses_supported.
   Transport, stderr, clock and tracing are host callbacks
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
    "ollama connect derives host root and compat flag";
    "ollama connect native probes api tags";
    "ollama connect compat probes v1 models";
    "ollama connect route error verbatim with warn";
    "ollama connect transport error collapses to connection error";
    "ollama connect non-success collapses with host warn";
    "ollama connect success any 2xx body ignored";
    "ollama connect timeout 5s route class other legacy ca";
    "ollama fetch models get tags url";
    "ollama fetch models transport error propagates";
    "ollama fetch models non-success empty list";
    "ollama fetch models json error propagates";
    "ollama fetch models missing models empty";
    "ollama fetch models non-array models empty";
    "ollama fetch models drops nameless keeps order duplicates";
    "ollama fetch version get version url";
    "ollama fetch version transport error propagates";
    "ollama fetch version non-success none";
    "ollama fetch version json error propagates";
    "ollama fetch version missing or non-string none";
    "ollama fetch version trims unicode and strips every v";
    "ollama fetch version unparsable warns none";
    "ollama supports responses dev zero and cutoff";
    "ollama ensure responses missing version ok";
    "ollama ensure responses too old wording both versions";
    "ollama ensure responses fetch error propagates";
    "ollama pull post body model stream true";
    "ollama pull start transport error propagates";
    "ollama pull start non-success failed wording status";
    "ollama pull stream lines across chunk boundaries";
    "ollama pull stream blank invalid json non-utf8 skipped";
    "ollama pull stream parser events before error event";
    "ollama pull stream error ends ignoring later lines";
    "ollama pull stream success double yield then ends";
    "ollama pull stream chunk error ends silently";
    "ollama pull stream partial trailing line dropped";
    "ollama pull events status then chunk progress";
    "ollama pull events digest defaults empty";
    "ollama pull events u64 full range and negative zero";
    "ollama pull events float negative string counts absent";
    "ollama pull reporter initial status before request";
    "ollama pull reporter initial error aborts before request";
    "ollama pull reporter forwards then success ok";
    "ollama pull reporter error event pull failed wording";
    "ollama pull reporter stream end unexpected wording";
    "ollama pull reporter mid-stream reporter error aborts";
    "ollama cli reporter pulling manifest swallowed any case";
    "ollama cli reporter status pad to previous length";
    "ollama cli reporter status byte length not char length";
    "ollama cli reporter status write then flush error order";
    "ollama cli reporter chunk slots update independently";
    "ollama cli reporter chunk zero total renders nothing";
    "ollama cli reporter header once clear line gb";
    "ollama cli reporter progress text pct speed pad";
    "ollama cli reporter speed dt floor saturating delta";
    "ollama cli reporter sums full u64 unsigned";
    "ollama cli reporter header write failure keeps flag clear";
    "ollama cli reporter error renders nothing success newline";
    "ollama tui reporter delegates cli state";
    "ollama ensure oss default model gpt-oss 20b";
    "ollama ensure oss present model no pull";
    "ollama ensure oss absent model pulls cli reporter";
    "ollama ensure oss fetch error warns not fatal";
    "ollama ensure oss pull error fatal";
  ]

let registry_count = List.length registry

(* ---------- host transport ---------- *)

(* RouteAwareRequestError: the Route arm (transport init) is
   surfaced verbatim by probe_server; every other arm
   collapses.  Other operations map the error through
   io::Error::other, i.e. its Display text. *)
type transport_error = Route_error of string | Other_error of string

let transport_error_display = function
  | Route_error e -> e
  | Other_error e -> e

type request = {
  req_method : string;
  req_url : string;
  req_headers : (string * string) list;
  req_body : J.t option;
}

type response = { resp_status : int; resp_body : string }

type host = {
  send : request -> (response, transport_error) result;
  warn : string -> unit;
  stderr_write : string -> (unit, string) result;
  stderr_flush : unit -> (unit, string) result;
  now : unit -> float;
}

let default_oss_model = L.ollama_default_oss_model
let connection_error = L.ollama_connection_error
let connection_timeout_secs = L.ollama_connection_timeout_secs
let route_class = L.ollama_route_class
let legacy_custom_ca_fallback = L.ollama_legacy_custom_ca_fallback

type client = { host : host; inner : L.ollama_client }

let client_host_root client = client.inner.L.ol_host_root
let client_uses_openai_compat client = client.inner.L.ol_uses_openai_compat

let get host url =
  host.send
    { req_method = "GET"; req_url = url; req_headers = []; req_body = None }

(* client.rs connect + probe_server: the pool is built with a
   5s connect timeout, ClientRouteClass::Other and the legacy
   custom-CA fallback, then the probe runs before Ok. *)
let connect host base_url =
  let inner = L.ollama_client_of_base_url base_url in
  match get host (L.ollama_probe_url inner) with
  | Error (Route_error e) ->
      host.warn "Failed to initialize Ollama HTTP transport";
      Error e
  | Error (Other_error _) ->
      host.warn "Failed to connect to Ollama server";
      Error connection_error
  | Ok resp ->
      if L.is_success_status resp.resp_status then Ok { host; inner }
      else begin
        host.warn
          (Printf.sprintf "Failed to probe server at %s: HTTP %s"
             inner.L.ol_host_root
             (L.status_display resp.resp_status));
        Error connection_error
      end

let fetch_models client =
  match get client.host (L.ollama_tags_url client.inner) with
  | Error e -> Error (transport_error_display e)
  | Ok resp ->
      L.ollama_fetch_models_verdict (Ok (resp.resp_status, resp.resp_body))

let fetch_version client =
  match get client.host (L.ollama_version_url client.inner) with
  | Error e -> Error (transport_error_display e)
  | Ok resp ->
      L.ollama_fetch_version_verdict (Ok (resp.resp_status, resp.resp_body))

(* lib.rs ensure_responses_supported: fetch_version errors
   propagate (?), a missing version is Ok, too old names both
   versions. *)
let ensure_responses_supported client =
  match fetch_version client with
  | Error e -> Error e
  | Ok version -> L.ollama_ensure_responses_supported version

(* ---------- pull stream ---------- *)

type pull_event = L.pull_event

(* pull_model_stream start: POST {root}/api/pull with
   {"model":m,"stream":true}; the stream object only exists
   after a success status. *)
type pull_stream = { ps_state : L.pull_stream_state }

let pull_model_stream client model =
  let request =
    {
      req_method = "POST";
      req_url = L.ollama_pull_url client.inner;
      req_headers = [];
      req_body = Some (L.ollama_pull_body model);
    }
  in
  match client.host.send request with
  | Error e -> Error (transport_error_display e)
  | Ok resp -> (
      match L.ollama_pull_start_verdict (Ok resp.resp_status) with
      | Error e -> Error e
      | Ok () -> Ok { ps_state = L.pull_stream_create () })

let pull_stream_feed stream chunk =
  L.ollama_pull_feed_chunk stream.ps_state chunk

let pull_stream_transport_error stream =
  L.ollama_pull_feed_transport_error stream.ps_state

let pull_stream_ended stream = stream.ps_state.L.ps_ended

(* pull_with_reporter: the initial Status is reported before
   the request is even started, so a reporter error there
   aborts with no request sent.  Each event is reported
   before it is matched; a reporter error aborts mid-chunk
   (the stream is dropped, later events never delivered).
   Success returns Ok (the parser's Success is the one seen;
   the stream's second Success is never reached), Error is
   "Pull failed: {err}", and a chunk transport error or clean
   end without either is the unexpected-end wording. *)
let pull_with_reporter client model ~reporter ~next_chunk =
  match reporter (L.ollama_pull_initial_status model) with
  | Error e -> Error e
  | Ok () -> (
      match pull_model_stream client model with
      | Error e -> Error e
      | Ok stream ->
          let rec deliver = function
            | [] -> next ()
            | event :: rest -> (
                match reporter event with
                | Error e -> Error e
                | Ok () -> (
                    match event with
                    | L.Pull_success -> Ok ()
                    | L.Pull_error err -> Error ("Pull failed: " ^ err)
                    | L.Pull_status _ | L.Pull_chunk_progress _ ->
                        deliver rest))
          and next () =
            match next_chunk () with
            | Error _chunk_error ->
                ignore (pull_stream_transport_error stream);
                Error "Pull stream ended unexpectedly without success."
            | Ok None ->
                Error "Pull stream ended unexpectedly without success."
            | Ok (Some chunk) -> deliver (pull_stream_feed stream chunk)
          in
          next ())

(* ---------- Cli/Tui progress reporters (pull.rs) ---------- *)

(* u64 values ride in int64 bit patterns; sums wrap, compares
   and float conversion are unsigned. *)
let u64_to_float v =
  if v >= 0L then Int64.to_float v
  else Int64.to_float (Int64.logand v Int64.max_int) +. 9223372036854775808.0

type cli_reporter = {
  mutable printed_header : bool;
  mutable last_line_len : int;
  mutable last_completed_sum : int64;
  mutable last_instant : float;
  mutable totals_by_digest : (string * (int64 * int64)) list;
}

let cli_reporter_create now =
  {
    printed_header = false;
    last_line_len = 0;
    last_completed_sum = 0L;
    last_instant = now;
    totals_by_digest = [];
  }

let gib = 1024.0 *. 1024.0 *. 1024.0
let mib = 1024.0 *. 1024.0

let write_flush host text =
  match host.stderr_write text with
  | Error e -> Error e
  | Ok () -> host.stderr_flush ()

(* State mutation follows upstream order exactly: status sets
   last_line_len before writing; chunk totals update before
   any write; printed_header flips only after both header
   writes succeed; last_completed_sum/last_instant update
   before the progress write; last_line_len flips before the
   progress write.  A failed write therefore leaves the
   reporter in the same state upstream would. *)
let cli_reporter_on_event host reporter event =
  match event with
  | L.Pull_status status ->
      if String.lowercase_ascii status = "pulling manifest" then Ok ()
      else begin
        let pad = max 0 (reporter.last_line_len - String.length status) in
        reporter.last_line_len <- String.length status;
        write_flush host ("\r" ^ status ^ String.make pad ' ')
      end
  | L.Pull_error _ -> Ok ()
  | L.Pull_success -> write_flush host "\n"
  | L.Pull_chunk_progress { digest; total; completed } ->
      if total <> None || completed <> None then begin
        let existing =
          match List.assoc_opt digest reporter.totals_by_digest with
          | Some pair -> pair
          | None -> (0L, 0L)
        in
        let pair =
          ( (match total with Some t -> t | None -> fst existing),
            match completed with Some c -> c | None -> snd existing )
        in
        reporter.totals_by_digest <-
          (digest, pair)
          :: List.filter (fun (d, _) -> d <> digest)
               reporter.totals_by_digest
      end;
      let sum_total, sum_completed =
        List.fold_left
          (fun (at, ac) (_, (t, c)) -> (Int64.add at t, Int64.add ac c))
          (0L, 0L) reporter.totals_by_digest
      in
      if sum_total = 0L then Ok ()
      else
        let header_result =
          if reporter.printed_header then Ok ()
          else
            match host.stderr_write "\r\x1b[2K" with
            | Error e -> Error e
            | Ok () -> (
                let gb = u64_to_float sum_total /. gib in
                match
                  host.stderr_write
                    (Printf.sprintf "Downloading model: total %.2f GB\n" gb)
                with
                | Error e -> Error e
                | Ok () ->
                    reporter.printed_header <- true;
                    Ok ())
        in
        match header_result with
        | Error e -> Error e
        | Ok () ->
            let now = host.now () in
            let dt = max 0.001 (now -. reporter.last_instant) in
            let dbytes =
              if Int64.unsigned_compare sum_completed
                   reporter.last_completed_sum
                 >= 0
              then
                u64_to_float
                  (Int64.sub sum_completed reporter.last_completed_sum)
              else 0.0
            in
            let speed_mb_s = dbytes /. mib /. dt in
            reporter.last_completed_sum <- sum_completed;
            reporter.last_instant <- now;
            let done_gb = u64_to_float sum_completed /. gib in
            let total_gb = u64_to_float sum_total /. gib in
            let pct = u64_to_float sum_completed *. 100.0 /. u64_to_float sum_total in
            let text =
              Printf.sprintf "%.2f/%.2f GB (%.1f%%) %.1f MB/s" done_gb
                total_gb pct speed_mb_s
            in
            let pad = max 0 (reporter.last_line_len - String.length text) in
            reporter.last_line_len <- String.length text;
            write_flush host ("\r" ^ text ^ String.make pad ' ')

(* TuiProgressReporter delegates to the CLI reporter. *)
type tui_reporter = { tui_cli : cli_reporter }

let tui_reporter_create now = { tui_cli = cli_reporter_create now }

let tui_reporter_on_event host reporter event =
  cli_reporter_on_event host reporter.tui_cli event

(* ---------- ensure_oss_ready (lib.rs) ---------- *)

(* fetch failure warns and is not fatal; a missing model
   pulls with a fresh CliProgressReporter (fatal on error);
   a present model does nothing.  No background load. *)
let ensure_oss_ready client model ~next_chunk =
  let model = match model with Some m -> m | None -> default_oss_model in
  match fetch_models client with
  | Error err ->
      client.host.warn
        (Printf.sprintf "Failed to query local models from Ollama: %s." err);
      Ok ()
  | Ok models ->
      if List.exists (fun m -> m = model) models then Ok ()
      else
        let reporter = cli_reporter_create (client.host.now ()) in
        pull_with_reporter client model
          ~reporter:(cli_reporter_on_event client.host reporter)
          ~next_chunk

(* ---------- production agreement ---------- *)

let scripted_host responses =
  let queue = ref responses in
  let requests = ref [] in
  let warns = ref [] in
  let writes = ref [] in
  let host =
    {
      send =
        (fun req ->
          requests := req :: !requests;
          match !queue with
          | [] -> Error (Other_error "no scripted response")
          | r :: rest ->
              queue := rest;
              r);
      warn = (fun w -> warns := w :: !warns);
      stderr_write =
        (fun s ->
          writes := s :: !writes;
          Ok ());
      stderr_flush = (fun () -> Ok ());
      now = (fun () -> 1000.0);
    }
  in
  (host, requests, warns, writes)

let production_agrees () =
  registry_count = 64
  && default_oss_model = "gpt-oss:20b"
  && connection_timeout_secs = 5 && route_class = "Other"
  && legacy_custom_ca_fallback
  && (let host, requests, warns, _ =
        scripted_host [ Ok { resp_status = 200; resp_body = "{}" } ]
      in
      match connect host "http://localhost:11434/v1/" with
      | Ok client ->
          client_host_root client = "http://localhost:11434"
          && client_uses_openai_compat client
          && (match !requests with
              | [ req ] -> req.req_url = "http://localhost:11434/v1/models"
              | _ -> false)
          && !warns = []
      | Error _ -> false)
  && (let host, _, warns, _ =
        scripted_host [ Error (Route_error "tls init boom") ]
      in
      connect host "http://h" = Error "tls init boom"
      && !warns = [ "Failed to initialize Ollama HTTP transport" ])
  && (let host, _, warns, _ =
        scripted_host [ Ok { resp_status = 404; resp_body = "" } ]
      in
      connect host "http://h" = Error connection_error
      && !warns
         = [ "Failed to probe server at http://h: HTTP 404 Not Found" ])
  && (let host, _, _, _ =
        scripted_host
          [
            Ok { resp_status = 200; resp_body = "{}" };
            Ok { resp_status = 500; resp_body = "" };
            Ok
              {
                resp_status = 200;
                resp_body =
                  "{\"models\":[{\"name\":\"a\"},{\"x\":1},{\"name\":\"a\"}]}";
              };
            Ok { resp_status = 200; resp_body = "{\"version\":\" vv0.13.3 \"}" };
          ]
      in
      match connect host "http://h" with
      | Ok client ->
          fetch_models client = Ok []
          && fetch_models client = Ok [ "a"; "a" ]
          && ensure_responses_supported client
             = Error
                 "Ollama 0.13.3 is too old. Codex requires Ollama 0.13.4 \
                  or newer."
      | Error _ -> false)
  && (let host, requests, _, writes =
        scripted_host
          [
            Ok { resp_status = 200; resp_body = "{}" };
            Ok
              {
                resp_status = 200;
                resp_body = "{\"models\":[{\"name\":\"other\"}]}";
              };
            Ok { resp_status = 200; resp_body = "" };
          ]
      in
      match connect host "http://h" with
      | Ok client ->
          let chunks =
            ref
              [
                "{\"status\":\"pulling manifest\"}\n{\"digest\":\"sha256:a\",\"total\":18446744073709551615,\"completed\":-0}\n";
                "{\"status\":\"success\"}\n{\"status\":\"late\"}\n";
              ]
          in
          ensure_oss_ready client None ~next_chunk:(fun () ->
              match !chunks with
              | [] -> Ok None
              | c :: rest ->
                  chunks := rest;
                  Ok (Some c))
          = Ok ()
          && (match List.rev !requests with
              | [ _; _; pull ] ->
                  pull.req_method = "POST"
                  && pull.req_url = "http://h/api/pull"
                  && pull.req_body
                     = Some (L.ollama_pull_body "gpt-oss:20b")
              | _ -> false)
          && List.exists (fun w -> w = "\n") !writes
          && not (List.exists (fun w -> w = "\rpulling manifest") !writes)
      | Error _ -> false)
  && (let host, _, warns, _ =
        scripted_host
          [
            Ok { resp_status = 200; resp_body = "{}" };
            Error (Other_error "conn reset");
          ]
      in
      match connect host "http://h" with
      | Ok client ->
          ensure_oss_ready client (Some "m") ~next_chunk:(fun () -> Ok None)
          = Ok ()
          && !warns
             = [ "Failed to query local models from Ollama: conn reset." ]
      | Error _ -> false)
  && B.json_u64 (Some (J.Num "18446744073709551615")) = Some (-1L)
  && B.json_u64 (Some (J.Num "-0")) = Some 0L
  && L.json_as_u64 (J.Num "9223372036854775808") = Some Int64.min_int
  && L.json_as_u64 (J.Num "18446744073709551616") = None
  && L.json_as_u64 (J.Num "1e3") = None
