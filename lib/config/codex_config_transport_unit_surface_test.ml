(* Upstream unit-test assertion-semantics pins for the
   http-client transport slice whose bodies live in this
   partition: transport_tests (4 fns), transport_limit_tests
   (11), network_policy_tests (6), client_builder_tests (2)
   and the request.rs inline tests (5): 28 cases, a separate
   series beside the 640-case registry and the earlier unit
   series, same convention.  The rest of http-client (pool
   census, redirect census, TLS/custom-CA/native roots,
   windows proxy auth, client trace headers) is not in this
   series and is not claimed here.
   Input -> output/state/error semantics only; no upstream
   test code is transcribed.

   Lion four-class split of the 28:
   - pure semantic (A): network-policy destination/account/
     revocation state machine, request-body preparation and
     Debug redaction, charset decoding, limit accounting;
   - mock IO (B): real loopback TCP fixtures driven through
     the production transport/builder/pool execution bodies
     (framing, chunked streaming, connection reuse, log
     capture over the production log sink, injected env);
   - blocked (C): sub-arms only -- tokio executor identity
     (permit.run cancellation and paused-clock deadline
     arithmetic are pinned over the production permit/clock
     facts; a blocked pull is woken by revocation through
     the production slice loop), reqwest/hyper as wire oracle
     (the exact request line/headers/body and response
     classification they produce are pinned), the OTel trace
     propagator behind client.rs (not in this series);
   - implementation detail (D): header-map comparison as a
     multiset, log line field layout (only the upstream-
     asserted substrings and absences are pinned).

   Negative probes ride inside the checks, fail-open first:
   disabled logging suppresses URL and body secrets on both
   direct and routed clients while the original keeps
   logging, connection errors never carry the request URL,
   oversized bodies (success and error, declared and
   observed, chunked and content-length) fail without
   sensitive diagnostics, endpoint restrictions intersect
   and never widen through credential binding, revoked
   accounts cannot be revived, unsupported SDK work is
   denied under restriction, and a Connection: close
   request is never pooled even when the server ignores it. *)

module P = Codex_config.Codex_config_route_aware_client_pool
module Body = Codex_config.Codex_config_http_transport_decisions
module Exec = Codex_config.Codex_config_http_transport_execution
module Live = Codex_config.Codex_config_auth_claims_proxy_routing
module CB = Codex_config.Codex_config_callback_boundaries
module Cloud = Codex_config.Codex_config_cloud_bundle_delivery
module Zstd = Codex_config.Codex_config_zstd_frame_codec

let results : (string, bool) Hashtbl.t = Hashtbl.create 40

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let now_ms () = int_of_float (Unix.gettimeofday () *. 1000.0)
let now () = Unix.gettimeofday ()

(* ---------- loopback fixture (mock IO) ---------- *)

let next_conn_id = ref 0

let connect ~host ~port ~timeout_ms:_ =
  let address =
    try Unix.inet_addr_of_string host
    with _ -> (Unix.gethostbyname host).Unix.h_addr_list.(0)
  in
  let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  try
    Unix.connect fd (Unix.ADDR_INET (address, port));
    incr next_conn_id;
    let closed = ref false in
    Ok
      { Exec.bc_id = !next_conn_id;
        Exec.bc_read =
          (fun ~timeout_ms ~max_bytes ->
            let timeout =
              match timeout_ms with
              | Some ms -> float_of_int ms /. 1000.0
              | None -> 5.0
            in
            let ready, _, _ = Unix.select [ fd ] [] [] timeout in
            if ready = [] then Error Exec.Conn_timeout
            else
              let chunk = Bytes.create max_bytes in
              try
                let n = Unix.read fd chunk 0 max_bytes in
                Ok (Bytes.sub_string chunk 0 n)
              with Unix.Unix_error (error, _, _) ->
                Error (Exec.Conn_failed (Unix.error_message error)));
        Exec.bc_write =
          (fun data ->
            try
              let bytes = Bytes.of_string data in
              let rec go offset =
                if offset < Bytes.length bytes then
                  go
                    (offset
                     + Unix.write fd bytes offset
                         (Bytes.length bytes - offset))
              in
              go 0;
              Ok ()
            with Unix.Unix_error (error, _, _) ->
              Error (Unix.error_message error));
        Exec.bc_close =
          (fun () ->
            if not !closed then begin
              closed := true;
              try Unix.close fd with _ -> ()
            end) }
  with Unix.Unix_error (error, _, _) ->
    (try Unix.close fd with _ -> ());
    Error (Unix.error_message error)

let read_request_head fd =
  let buf = Buffer.create 1024 in
  let chunk = Bytes.create 1024 in
  let rec loop () =
    let text = Buffer.contents buf in
    if contains text "\r\n\r\n" then text
    else
      let ready, _, _ = Unix.select [ fd ] [] [] 5.0 in
      if ready = [] then text
      else
        let n = Unix.read fd chunk 0 1024 in
        if n = 0 then text
        else begin
          Buffer.add_subbytes buf chunk 0 n;
          loop ()
        end
  in
  loop ()

let write_all fd data =
  let bytes = Bytes.of_string data in
  let rec go offset =
    if offset < Bytes.length bytes then
      go (offset + Unix.write fd bytes offset (Bytes.length bytes - offset))
  in
  go 0

(* One-shot fixture: accept, read the request head, hand the
   connection to [respond], close.  Returns the URL and the
   recorded request. *)
let start_server respond =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listener Unix.SO_REUSEADDR true;
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 5;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> assert false
  in
  let request_text = ref "" in
  let thread =
    Thread.create
      (fun () ->
        try
          let conn, _ = Unix.accept listener in
          Unix.setsockopt_float conn Unix.SO_RCVTIMEO 5.0;
          request_text := read_request_head conn;
          respond conn;
          (try Unix.close conn with _ -> ());
          Unix.close listener
        with _ -> (try Unix.close listener with _ -> ()))
      ()
  in
  (Printf.sprintf "http://127.0.0.1:%d/models?credential=url-secret" port,
   thread, request_text)

let unavailable_url () =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> assert false
  in
  Unix.close listener;
  Printf.sprintf "http://127.0.0.1:%d" port

let make_transport ?(log = Exec.no_log) () =
  Exec.transport_new ~connect ~log ~now ~now_ms

let sorted_headers headers = List.sort compare headers

type delivery = Buffered | Streamed

let receive_response wire transport limit delivery =
  let url, thread, _request =
    start_server (fun conn -> write_all conn wire)
  in
  let request =
    { (Body.http_request_new "GET" url) with
      Body.rq_headers = [ ("authorization", "Bearer auth-secret") ];
      Body.rq_timeout_secs = Some 5.0;
      Body.rq_response_body_limit_bytes = limit }
  in
  let result =
    match delivery with
    | Buffered -> (
        match Exec.transport_execute transport request with
        | Ok response ->
            Ok
              ( response.Exec.tp_status,
                response.Exec.tp_headers,
                response.Exec.tp_body )
        | Error _ as e -> e)
    | Streamed -> (
        match Exec.transport_stream transport request with
        | Error _ as e -> e
        | Ok response -> (
            match Exec.collect_stream response.Exec.sr_bytes with
            | Ok body ->
                Ok
                  ( response.Exec.sr_status,
                    response.Exec.sr_headers,
                    body )
            | Error _ as e -> e))
  in
  Thread.join thread;
  result

let http_error_parts = function
  | CB.Transport_http { status; headers; body; _ } ->
      Some (status, headers, body)
  | _ -> None

(* ---------- transport_tests (4) ---------- *)

let capture_transport_logs client =
  let base = unavailable_url () in
  let logs = ref "TRACE codex_http_client::transport: log capture sentinel\n" in
  let transport =
    Exec.transport_from_http_client
      ~log:(fun line -> logs := !logs ^ line ^ "\n")
      ~now ~now_ms client
  in
  let request =
    { (Body.http_request_new "POST"
         (base ^ "/request?token=url-secret"))
      with
      Body.rq_body =
        Some
          (Body.Body_json
             (Cloud.Json_object [ ("token", Cloud.Json_string "body-secret") ]));
      Body.rq_timeout_secs = Some 1.0 }
  in
  ignore (Exec.transport_execute transport request);
  !logs

let () =
  let logs =
    capture_transport_logs
      (Exec.http_client_new ~connect ~log:Exec.no_log)
  in
  check "enabled_request_logging_emits_transport_url_and_body"
    (contains logs "log capture sentinel"
     && contains logs "url-secret" && contains logs "body-secret")

let () =
  let direct =
    Exec.http_client_new ~connect ~log:Exec.no_log
  in
  let logs =
    capture_transport_logs
      (Exec.http_client_without_request_logging direct)
  in
  let direct_ok =
    contains logs "log capture sentinel"
    && not (contains logs "url-secret")
    && not (contains logs "body-secret")
  in
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  ignore
    (P.controller_publish controller (P.policy_revision policy)
       P.Policy_unrestricted);
  let factory =
    Exec.factory_with_network_policy
      (Exec.factory_new ~connect ~env:(fun _ -> None) ~log:Exec.no_log
         ~now_ms Live.Reqwest_default)
      policy
  in
  let client =
    Exec.pool_into_client (Exec.pool_new factory Live.Route_api)
  in
  let enabled_logs = capture_transport_logs client in
  let disabled_logs =
    capture_transport_logs
      (Exec.http_client_without_request_logging client)
  in
  let again_logs = capture_transport_logs client in
  check "disabled_request_logging_suppresses_transport_url_and_body"
    (direct_ok
     && contains enabled_logs "url-secret"
     && not (contains disabled_logs "url-secret")
     && not (contains disabled_logs "body-secret")
     && contains again_logs "url-secret")

let () =
  let base = unavailable_url () in
  let transport = make_transport () in
  let request =
    Body.http_request_new "POST" (base ^ "/responses?token=url-secret")
  in
  let ok =
    match Exec.transport_stream transport request with
    | Error (CB.Transport_connection message) ->
        not (contains (CB.transport_error_message
                         (CB.Transport_connection message)) "url-secret")
        && not (contains message "url-secret")
    | _ -> false
  in
  check "connection_failures_are_classified_without_exposing_request_urls" ok

let () =
  let body =
    Body.encoded_json_encode
      (Body.json_value_canonical_string
         (Cloud.Json_object [ ("secret", Cloud.Json_string "body-marker") ]))
  in
  let body = Body.encoded_json_omit_from_logs body in
  let enriched =
    Body.encoded_json_with_private_json body
      (Body.json_value_canonical_string
         (Cloud.Json_object
            [ ("secret", Cloud.Json_string "body-marker");
              ("extra", Cloud.Json_bool true) ]))
  in
  let ok =
    List.for_all
      (fun body ->
        let expected = body.Body.ej_bytes in
        let request =
          { (Body.http_request_new "POST" "https://example.com") with
            Body.rq_body = Some (Body.Body_encoded_json body);
            Body.rq_compression = Body.Compression_zstd }
        in
        match
          Body.request_into_prepared
            ~compress:(fun bytes -> Ok (Zstd.zstd_encode bytes))
            ~trace_enabled:true request
        with
        | Error _ -> false
        | Ok prepared ->
            List.for_all
              (fun req ->
                Body.request_body_for_trace req = "<redacted>"
                && not (contains (Exec.request_debug req) "body-marker"))
              [ request; prepared ]
            &&
            (match
               Body.prepare_wire_body
                 ~compress:(fun bytes -> Ok (Zstd.zstd_encode bytes))
                 prepared
             with
             | Ok wire -> (
                 match wire.Body.wb_body with
                 | Some bytes ->
                     Zstd.zstd_decode_all bytes = Ok expected
                 | None -> false)
             | Error _ -> false))
      [ body; enriched ]
  in
  check "omitted_body_stays_out_of_logs_after_enrichment_and_compression" ok

(* ---------- transport_limit_tests (11) ---------- *)

let () =
  let transport = make_transport () in
  let ok =
    List.for_all
      (fun delivery ->
        List.for_all
          (fun (framing, wire_body, max_bytes, expected_body) ->
            let wire =
              Printf.sprintf "HTTP/1.1 200 OK\r\n%sConnection: close\r\n\r\n%s"
                framing wire_body
            in
            match receive_response wire transport (Some max_bytes) delivery with
            | Ok (status, headers, body) ->
                let expected_headers =
                  ("connection", "close")
                  :: List.filter_map
                       (fun line ->
                         match String.index_opt line ':' with
                         | Some i ->
                             Some
                               ( String.lowercase_ascii
                                   (String.sub line 0 i),
                                 P.trim
                                   (String.sub line (i + 1)
                                      (String.length line - i - 1)) )
                         | None -> None)
                       (List.filter
                          (fun line -> line <> "")
                          (P.split_on_char '\n'
                             (String.concat ""
                                (List.map
                                   (fun c -> if c = '\r' then "" else String.make 1 c)
                                   (List.init (String.length framing)
                                      (String.get framing))))))
                in
                status = 200
                && sorted_headers headers = sorted_headers expected_headers
                && body = expected_body
            | Error _ -> false)
          [ ("Content-Length: 4\r\n", "test", 4, "test");
            ("", "test", 4, "test");
            ( "Transfer-Encoding: chunked\r\n",
              "2\r\nte\r\n2\r\nst\r\n0\r\n\r\n", 4, "test" );
            ("Content-Length: 0\r\n", "", 0, "") ])
      [ Buffered; Streamed ]
  in
  check "accepts_complete_bodies_at_the_limit" ok

let () =
  let transport = make_transport () in
  let ok =
    List.for_all
      (fun delivery ->
        List.for_all
          (fun status ->
            List.for_all
              (fun (framing, wire_body) ->
                let wire =
                  Printf.sprintf
                    "HTTP/1.1 %s\r\n%sX-Secret: header-secret\r\nConnection: \
                     close\r\n\r\n%s"
                    status framing wire_body
                in
                match receive_response wire transport (Some 4) delivery with
                | Error error ->
                    CB.transport_error_message error
                    = "response body exceeds the 4 byte limit"
                    && Exec.transport_error_debug error
                       = "ResponseTooLarge { max_bytes: 4 }"
                    && not (contains (CB.transport_error_message error) "secret")
                | Ok _ -> false)
              [ ("Content-Length: 11\r\n", "body-secret");
                ("", "body-secret");
                ( "Transfer-Encoding: chunked\r\n",
                  "4\r\nbody\r\n7\r\n-secret\r\n0\r\n\r\n" );
                ( "Transfer-Encoding: chunked\r\nContent-Length: 1\r\n",
                  "4\r\nbody\r\n7\r\n-secret\r\n0\r\n\r\n" ) ])
          [ "200 OK"; "500 Internal Server Error" ])
      [ Buffered; Streamed ]
  in
  check "rejects_oversized_success_and_error_bodies_without_sensitive_diagnostics"
    ok

let () =
  let transport = make_transport () in
  let ok =
    List.for_all
      (fun delivery ->
        List.for_all
          (fun status ->
            let wire =
              Printf.sprintf
                "HTTP/1.1 %d X\r\nContent-Length: 1000000\r\nConnection: \
                 close\r\n\r\n"
                status
            in
            match receive_response wire transport (Some 4) delivery with
            | Error (CB.Transport_response_too_large { max_bytes = 4 }) ->
                true
            | _ -> false)
          [ 200; 401; 429 ])
      [ Buffered; Streamed ]
  in
  check "rejects_oversized_declared_lengths_before_reading_the_body" ok

let () =
  let finish = Event.new_channel () in
  let url, thread, _request =
    start_server (fun conn ->
        write_all conn
          "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n4\r\npart\r\n";
        Event.sync (Event.receive finish))
  in
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  let published =
    P.controller_publish controller (P.policy_revision policy)
      P.Policy_unrestricted
  in
  let factory =
    Exec.factory_with_network_policy
      (Exec.factory_new ~connect ~env:(fun _ -> None) ~log:Exec.no_log
         ~now_ms Live.Reqwest_default)
      (P.policy_for_current_account policy)
  in
  let ok =
    match Exec.factory_build_client factory url Live.Route_api with
    | Error _ -> false
    | Ok client ->
        let transport =
          Exec.transport_from_http_client ~log:Exec.no_log ~now ~now_ms
            client
        in
        let request =
          { (Body.http_request_new "GET" url) with
            Body.rq_response_body_limit_bytes = Some 5 }
        in
        (match Exec.transport_stream transport request with
         | Error _ -> false
         | Ok response ->
             let first = response.Exec.sr_bytes.Exec.bs_next () in
             P.policy_invalidate policy;
             let second = response.Exec.sr_bytes.Exec.bs_next () in
             let third = response.Exec.sr_bytes.Exec.bs_next () in
             published
             && first = Some (Ok "part")
             && second = Some (Error (CB.Transport_policy CB.Policy_revoked))
             && third = None)
  in
  Event.sync (Event.send finish ());
  Thread.join thread;
  check "bounded_stream_retains_account_revocation" ok

let () =
  let continue_channel = Event.new_channel () in
  let url, thread, _request =
    start_server (fun conn ->
        write_all conn
          "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n4\r\npart\r\n";
        Event.sync (Event.receive continue_channel);
        write_all conn "4\r\nnext\r\n0\r\n\r\n")
  in
  let transport = make_transport () in
  let request =
    { (Body.http_request_new "GET" url) with
      Body.rq_response_body_limit_bytes = Some 6 }
  in
  let deadline = now_ms () + 1000 in
  let ok =
    match
      Exec.transport_stream_with_deadline transport request (Some deadline)
    with
    | Error _ -> false
    | Ok response ->
        let first = response.Exec.sr_bytes.Exec.bs_next () in
        (* The setup deadline must not expire an already open
           stream (paused-clock arm upstream). *)
        Unix.sleepf 1.2;
        Event.sync (Event.send continue_channel ());
        let second = response.Exec.sr_bytes.Exec.bs_next () in
        let third = response.Exec.sr_bytes.Exec.bs_next () in
        first = Some (Ok "part")
        && second
           = Some (Error (CB.Transport_response_too_large { max_bytes = 6 }))
        && third = None
  in
  Thread.join thread;
  check "streaming_limit_counts_across_chunks_and_terminates_on_error" ok

let () =
  let transport = make_transport () in
  let ok =
    List.for_all
      (fun delivery ->
        match
          receive_response
            "HTTP/1.1 403 Forbidden\r\nContent-Length: 6\r\nConnection: \
             close\r\n\r\ndenied"
            transport (Some 6) delivery
        with
        | Error error -> (
            match http_error_parts error with
            | Some (status, Some headers, body) ->
                status = 403
                && sorted_headers headers
                   = sorted_headers
                       [ ("content-length", "6");
                         ("connection", "close") ]
                && body = Some "denied"
            | _ -> false)
        | Ok _ -> false)
      [ Buffered; Streamed ]
  in
  check "preserves_http_failures_within_the_limit" ok

let () =
  let ok =
    List.for_all
      (fun limit ->
        let finish = Event.new_channel () in
        let url, thread, _request =
          start_server (fun conn ->
              write_all conn
                "HTTP/1.1 401 Unauthorized\r\nWWW-Authenticate: \
                 Bearer\r\nContent-Length: 8\r\n\r\npart";
              Event.sync (Event.receive finish))
        in
        let transport = make_transport () in
        let request =
          { (Body.http_request_new "GET" url) with
            Body.rq_response_body_limit_bytes = limit }
        in
        let deadline = now_ms () + 500 in
        let result =
          Exec.transport_stream_with_deadline transport request
            (Some deadline)
        in
        Event.sync (Event.send finish ());
        Thread.join thread;
        match result with
        | Error error -> (
            match http_error_parts error with
            | Some (status, Some headers, body) ->
                status = 401
                && List.assoc_opt "www-authenticate" headers = Some "Bearer"
                && body = None
            | _ -> false)
        | Ok _ -> false)
      [ None; Some 64 ]
  in
  check "stream_open_timeout_preserves_status_when_the_error_body_stalls" ok

let () =
  let transport = make_transport () in
  let ok =
    List.for_all
      (fun delivery ->
        List.for_all
          (fun status ->
            List.for_all
              (fun max_bytes ->
                let wire =
                  Printf.sprintf
                    "HTTP/1.1 %d X\r\nTransfer-Encoding: \
                     chunked\r\nRetry-After: 7\r\nWWW-Authenticate: \
                     Bearer\r\nConnection: close\r\n\r\n4\r\npart\r\n"
                    status
                in
                match receive_response wire transport max_bytes delivery with
                | Ok _ -> false
                | Error error ->
                    if delivery = Buffered && max_bytes = None then
                      match error with
                      | CB.Transport_network _ -> true
                      | _ -> false
                    else if max_bytes = Some 3 then
                      error
                      = CB.Transport_response_too_large { max_bytes = 3 }
                    else (
                      match http_error_parts error with
                      | Some (actual, Some headers, body) ->
                          actual = status
                          && sorted_headers headers
                             = sorted_headers
                                 [ ("transfer-encoding", "chunked");
                                   ("retry-after", "7");
                                   ("www-authenticate", "Bearer");
                                   ("connection", "close") ]
                          && body = None
                          && Body.transport_error_retry_after error = Some 7.0
                      | _ -> false))
              [ None; Some 5; Some 4; Some 3 ])
          [ 401; 429 ])
      [ Buffered; Streamed ]
  in
  check "bounded_errors_preserve_status_when_the_body_is_interrupted" ok

let () =
  let transport = make_transport () in
  let ok =
    List.for_all
      (fun delivery ->
        match
          receive_response
            "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\nConnection: \
             close\r\n\r\n4\r\npart\r\n"
            transport (Some 4) delivery
        with
        | Error (CB.Transport_network _) -> true
        | _ -> false)
      [ Buffered; Streamed ]
  in
  check "bounded_successes_report_interrupted_bodies_as_network_errors" ok

let () =
  let transport = make_transport () in
  let ok =
    List.for_all
      (fun (content_type, bytes, expected) ->
        List.for_all
          (fun bounded ->
            let wire =
              Printf.sprintf
                "HTTP/1.1 403 Forbidden\r\nContent-Type: %s\r\nContent-Length: \
                 %d\r\nConnection: close\r\n\r\n%s"
                content_type (String.length bytes) bytes
            in
            let limit =
              if bounded then Some (String.length bytes) else None
            in
            match receive_response wire transport limit Streamed with
            | Error error -> (
                match http_error_parts error with
                | Some (status, Some headers, body) ->
                    status = 403
                    && sorted_headers headers
                       = sorted_headers
                           [ ("content-type", content_type);
                             ( "content-length",
                               string_of_int (String.length bytes) );
                             ("connection", "close") ]
                    && body = Some expected
                | _ -> false)
            | Ok _ -> false)
          [ false; true ])
      [ ("text/plain; charset=windows-1252", "caf\xe9", "caf\xc3\xa9");
        ("text/plain; charset=utf-8", "error: \xff", "error: \xef\xbf\xbd");
        ( "text/plain; charset=unknown",
          "error: \xff",
          "error: \xef\xbf\xbd" );
        ("text/plain", "\xef\xbb\xbfdenied", "denied") ]
  in
  check "bounded_streamed_errors_preserve_text_decoding" ok

let () =
  let transport = make_transport () in
  let ok =
    List.for_all
      (fun delivery ->
        List.for_all
          (fun max_bytes ->
            let response =
              receive_response
                "HTTP/1.1 200 OK\r\nContent-Length: 11\r\nConnection: \
                 close\r\n\r\nbody-secret"
                transport max_bytes delivery
            in
            match max_bytes with
            | Some limit when limit < 11 ->
                response
                = Error
                    (CB.Transport_response_too_large { max_bytes = limit })
            | _ -> (
                match response with
                | Ok (_, _, body) -> body = "body-secret"
                | Error _ -> false))
          [ Some 4; None; Some 11; Some 0; None ])
      [ Buffered; Streamed ]
  in
  check "shared_transport_keeps_each_requests_response_limit_independent" ok

(* ---------- network_policy_tests (6) ---------- *)

let acquire policy url =
  match P.parse_url_facts url with
  | Some facts -> P.policy_acquire policy url facts
  | None -> Error P.Denied_destination

let () =
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  let published =
    P.controller_publish controller (P.policy_revision policy)
      P.Policy_unrestricted
  in
  let a = "https://example.com/a" in
  let b = "https://example.com/b" in
  let c = "https://example.com/c" in
  let credentials =
    P.policy_restrict_to_endpoints
      (P.policy_for_current_account policy) [ b; c ]
  in
  let bound =
    P.policy_with_account_binding
      (P.policy_restrict_to_endpoints policy [ a; b ])
      credentials
  in
  let ok =
    published
    &&
    match bound with
    | None -> false
    | Some bound -> (
        acquire bound a = Error P.Denied_destination
        && acquire bound c = Error P.Denied_destination
        &&
        match acquire bound b with
        | Error _ -> false
        | Ok permit ->
            P.policy_invalidate policy;
            P.controller_publish controller (P.policy_revision policy)
              P.Policy_unrestricted
            && acquire bound b = Error P.Denied_revoked
            && P.permit_check permit = Error P.Denied_revoked)
  in
  check
    "credential_binding_keeps_both_endpoint_restrictions_and_account_revocation"
    ok

let () =
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  let allowed = "https://example.com/allowed" in
  let published =
    P.controller_publish controller (P.policy_revision policy)
      P.Policy_unrestricted
  in
  let caller =
    P.policy_restrict_to_endpoints
      (P.policy_for_current_account policy) [ allowed ]
  in
  let bound =
    P.policy_with_account_binding caller P.network_policy_unmanaged
  in
  let other_controller = P.network_policy_controller_new () in
  let ok =
    published
    &&
    match bound with
    | None -> false
    | Some bound ->
        (match acquire bound allowed with Ok _ -> true | Error _ -> false)
        && acquire bound "https://example.com/other"
           = Error P.Denied_destination
        && P.policy_with_account_binding caller
             (P.controller_policy other_controller)
           = None
        &&
        (P.policy_invalidate policy;
         ignore
           (P.controller_publish controller (P.policy_revision policy)
              P.Policy_unrestricted);
         P.policy_with_account_binding caller
           (P.policy_for_current_account policy)
         = None
         && acquire bound allowed = Error P.Denied_revoked)
  in
  check "credential_binding_cannot_replace_a_callers_policy_or_revive_its_account"
    ok

let () =
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  let published =
    P.controller_publish controller (P.policy_revision policy)
      (P.Policy_restricted [ "example.com" ])
  in
  let ok =
    published
    && List.for_all
         (fun (url, expected) ->
           (match acquire policy url with
            | Ok _ -> true
            | Error _ -> false)
           = expected)
         [ ("https://EXAMPLE.com/path", true);
           ("https://example.com.:8443/path", true);
           ("wss://example.com/path", true);
           ("http://example.com/path", false);
           ("ws://example.com/path", false);
           ("https://sub.example.com/path", false);
           ("https://example.com.evil.test/path", false);
           ("https://example.com@evil.test/path", false);
           ("https://127.0.0.1/path", false) ]
    (* Endpoint identity is Url equality: case, default port
       and empty path normalize; a fragment distinguishes. *)
    && (let restricted =
          P.policy_restrict_to_endpoints policy [ "https://EXAMPLE.com:443" ]
        in
        (match acquire restricted "https://example.com/" with
         | Ok _ -> true
         | Error _ -> false)
        && acquire restricted "https://example.com/#frag"
           = Error P.Denied_destination)
  in
  check "restricted_policy_matches_exact_secure_hosts" ok

let () =
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  let url = "https://example.com" in
  let unavailable = acquire policy url = Error P.Denied_unavailable in
  let previous = P.policy_revision policy in
  let published =
    P.controller_publish controller previous P.Policy_unrestricted
  in
  let ok =
    unavailable && published
    &&
    match acquire policy url with
    | Error _ -> false
    | Ok permit ->
        P.policy_invalidate policy;
        (not (P.controller_publish controller previous P.Policy_unrestricted))
        && P.controller_publish controller (P.policy_revision policy)
             P.Policy_unrestricted
        && P.permit_run permit "should not run" = Error P.Denied_revoked
        && (match acquire policy url with Ok _ -> true | Error _ -> false)
  in
  check "invalidation_revokes_existing_permits_and_rejects_stale_publication"
    ok

let () =
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  let account = P.policy_for_current_account policy in
  let url = "https://example.com" in
  let ok =
    match P.policy_changes policy with
    | None -> false
    | Some changes ->
        ignore
          (P.controller_publish controller (P.policy_revision policy)
             P.Policy_unrestricted);
        let changed = P.policy_changes_changed changes = Ok () in
        ignore
          (P.controller_publish controller (P.policy_revision policy)
             P.Policy_unrestricted);
        let unchanged = not (P.policy_changes_has_changed changes) in
        (match acquire account url with
         | Error _ -> false
         | Ok old_request ->
             P.controller_unavailable controller (P.policy_revision policy);
             let unavailable =
               acquire account url = Error P.Denied_unavailable
             in
             ignore
               (P.controller_publish controller (P.policy_revision policy)
                  P.Policy_unrestricted);
             let recovered =
               match acquire account url with
               | Ok _ -> true
               | Error _ -> false
             in
             let old_revoked =
               P.permit_check old_request = Error P.Denied_revoked
             in
             P.policy_invalidate policy;
             ignore
               (P.controller_publish controller (P.policy_revision policy)
                  P.Policy_unrestricted);
             changed && unchanged && unavailable && recovered && old_revoked
             && acquire account url = Error P.Denied_revoked
             && (match acquire (P.policy_for_current_account policy) url with
                 | Ok _ -> true
                 | Error _ -> false)
             && P.policy_changes P.network_policy_unmanaged = None)
  in
  check "load_failure_recovers_current_account_but_cannot_revive_previous_account"
    ok

let () =
  let controller = P.network_policy_controller_new () in
  let policy = P.controller_policy controller in
  ignore
    (P.controller_publish controller (P.policy_revision policy)
       P.Policy_unrestricted);
  let ok =
    match P.policy_acquire_for_unsupported_sdk policy with
    | Error _ -> false
    | Ok permit ->
        ignore
          (P.controller_publish controller (P.policy_revision policy)
             (P.Policy_restricted [ "example.com" ]));
        P.policy_acquire_for_unsupported_sdk policy
        = Error P.Denied_unsupported_transport
        && P.permit_run permit () = Error P.Denied_revoked
        && P.policy_acquire_for_unsupported_sdk
             (P.policy_restrict_to_endpoints policy
                [ "https://example.com" ])
           = Error P.Denied_unsupported_transport
  in
  check "unsupported_sdk_work_is_denied_and_running_work_is_cancelled" ok

(* ---------- client_builder_tests (2) ---------- *)

let () =
  let url, thread, request_text =
    start_server (fun conn ->
        write_all conn
          "HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
  in
  let base =
    String.sub url 0 (String.length url - String.length "/models?credential=url-secret")
  in
  let headers =
    match P.header_value "preserved" with
    | Some value -> P.hm_insert P.hm_empty "x-builder-test" value
    | None -> P.hm_empty
  in
  let builder =
    Exec.builder_default_headers Exec.client_builder_new headers
  in
  let client =
    Exec.builder_build_with_custom_ca_fallback_using builder
      ~log:Exec.no_log ~proxy_routing:P.Routing_direct
      ~build_with_custom_ca:(fun _routing _builder ->
        Error
          (Exec.Invalid_ca_file
             { source_env = "TEST_CA_ENV";
               path = "invalid-test-ca.pem";
               detail = "synthetic invalid CA" }))
      ~build_fallback:(fun _routing _builder ->
        Ok { Exec.sc_connect = connect; Exec.sc_route = Live.Direct })
      ~build_default:(fun () ->
        { Exec.sc_connect = connect; Exec.sc_route = Live.Direct })
  in
  let ok =
    match
      Exec.request_builder_send ~log:Exec.no_log ~now ~now_ms
        (Exec.client_get client (base ^ "/fallback"))
    with
    | Ok response -> response.Exec.brp_status = 200
    | Error _ -> false
  in
  Thread.join thread;
  let request = !request_text in
  let header_ok =
    List.exists
      (fun line ->
        String.lowercase_ascii (P.trim line) = "x-builder-test: preserved")
      (P.split_on_char '\n' request)
  in
  check "custom_ca_fallback_preserves_builder_configuration"
    (ok && header_ok)

let () =
  (* The server deliberately ignores Connection: close and
     answers keep-alive; the client must still open a second
     connection for the second request. *)
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listener Unix.SO_REUSEADDR true;
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 5;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> assert false
  in
  let reused = ref true in
  let response =
    "HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: keep-alive\r\n\r\n"
  in
  let thread =
    Thread.create
      (fun () ->
        try
          let conn, _ = Unix.accept listener in
          ignore (read_request_head conn);
          write_all conn response;
          let ready, _, _ = Unix.select [ conn; listener ] [] [] 5.0 in
          let second, prefix =
            if List.mem listener ready then begin
              reused := false;
              (fst (Unix.accept listener), "")
            end
            else
              (* Only the first connection woke us: a byte means
                 reuse, EOF means the client closed it and the
                 second request arrives on a fresh connection. *)
              let byte = Bytes.create 1 in
              let n = Unix.read conn byte 0 1 in
              if n = 0 then begin
                reused := false;
                (fst (Unix.accept listener), "")
              end
              else begin
                reused := true;
                (conn, Bytes.sub_string byte 0 1)
              end
          in
          ignore (prefix ^ read_request_head second);
          write_all second response;
          (try Unix.close second with _ -> ());
          (try Unix.close conn with _ -> ());
          Unix.close listener
        with _ -> (try Unix.close listener with _ -> ()))
      ()
  in
  let client =
    match
      Exec.builder_build_direct Exec.client_builder_new ~log:Exec.no_log
        ~build_with_custom_ca:(fun _routing _builder ->
          Ok { Exec.sc_connect = connect; Exec.sc_route = Live.Direct })
    with
    | Ok client -> client
    | Error _ -> assert false
  in
  let url = Printf.sprintf "http://127.0.0.1:%d/" port in
  let ok =
    List.for_all
      (fun () ->
        match
          Exec.request_builder_send ~log:Exec.no_log ~now ~now_ms
            (Exec.request_builder_header (Exec.client_get client url)
               "connection" "close")
        with
        | Ok response -> response.Exec.brp_bytes () = Ok ""
        | Error _ -> false)
      [ (); () ]
  in
  Thread.join thread;
  check "connection_close_prevents_reuse_when_server_ignores_it"
    (ok && not !reused)

(* ---------- request.rs inline tests (5) ---------- *)

let json_object pairs = Cloud.Json_object pairs

let () =
  let request =
    { (Body.http_request_new "POST" "https://example.com/v1/responses")
      with
      Body.rq_body =
        Some
          (Body.Body_json
             (json_object [ ("model", Cloud.Json_string "test-model") ])) }
  in
  let ok =
    match
      Body.prepare_body_for_send
        ~compress:(fun bytes -> Ok (Zstd.zstd_encode bytes))
        request
    with
    | Ok wire ->
        wire.Body.wb_body = Some "{\"model\":\"test-model\"}"
        && Body.header_get wire.Body.wb_headers "content-type"
           = Some "application/json"
        && request.Body.rq_body
           = Some
               (Body.Body_json
                  (json_object
                     [ ("model", Cloud.Json_string "test-model") ]))
        && request.Body.rq_compression = Body.Compression_none
    | Error _ -> false
  in
  check "prepare_body_for_send_serializes_json_and_sets_content_type" ok

let () =
  let request =
    { (Body.http_request_new "POST" "https://example.com/v1/responses")
      with
      Body.rq_headers = [ ("content-encoding", "gzip") ];
      Body.rq_body =
        Some
          (Body.Body_json
             (json_object [ ("model", Cloud.Json_string "test-model") ]));
      Body.rq_compression = Body.Compression_zstd }
  in
  let ok =
    Body.prepare_body_for_send
      ~compress:(fun bytes -> Ok (Zstd.zstd_encode bytes))
      request
    = Error
        "request compression was requested but content-encoding is already \
         set"
  in
  check "prepare_body_for_send_rejects_existing_content_encoding_when_compressing"
    ok

let () =
  let body =
    Body.encoded_json_encode
      (Body.json_value_canonical_string
         (json_object [ ("model", Cloud.Json_string "test-model") ]))
  in
  let request =
    { (Body.http_request_new "POST" "https://example.com/v1/responses")
      with
      Body.rq_body = Some (Body.Body_encoded_json body);
      Body.rq_compression = Body.Compression_zstd }
  in
  let ok =
    match
      Body.request_into_prepared
        ~compress:(fun bytes -> Ok (Zstd.zstd_encode bytes))
        ~trace_enabled:true request
    with
    | Ok prepared -> (
        match prepared.Body.rq_body with
        | Some (Body.Body_encoded_json body) ->
            Zstd.zstd_decode_all body.Body.ej_bytes
            = Ok "{\"model\":\"test-model\"}"
            && prepared.Body.rq_compression = Body.Compression_none
            && Body.header_get prepared.Body.rq_headers "content-encoding"
               = Some "zstd"
            && Body.header_get prepared.Body.rq_headers "content-type"
               = Some "application/json"
        | _ -> false)
    | Error _ -> false
  in
  check "into_prepared_stores_compressed_body_for_reuse" ok

let () =
  let canonical =
    Body.encoded_json_encode
      (Body.json_value_canonical_string
         (json_object [ ("model", Cloud.Json_string "test") ]))
  in
  let json = canonical.Body.ej_bytes in
  let debug_ok =
    Body.encoded_json_debug canonical
    = Printf.sprintf
        "EncodedJsonBody { bytes: %s, trace_bytes: None, prepared: false }"
        (Codex_config.Codex_toml.rust_debug_bytes json)
  in
  let ok =
    debug_ok
    && List.for_all
         (fun compression ->
           let request =
             { (Body.http_request_new "POST" "https://example.com") with
               Body.rq_headers = [ ("x-test", "header-marker") ];
               Body.rq_body = Some (Body.Body_encoded_json canonical);
               Body.rq_compression = compression }
           in
           match
             Body.request_into_prepared
               ~compress:(fun bytes -> Ok (Zstd.zstd_encode bytes))
               ~trace_enabled:true request
           with
           | Error _ -> false
           | Ok prepared -> (
               match
                 ( Body.prepare_body_for_send
                     ~compress:(fun bytes -> Ok (Zstd.zstd_encode bytes))
                     prepared,
                   prepared.Body.rq_body )
               with
               | Ok wire, Some (Body.Body_encoded_json encoded) -> (
                   match wire.Body.wb_body with
                   | Some bytes ->
                       let trace_bytes =
                         if compression = Body.Compression_zstd then
                           Printf.sprintf "Some(%s)"
                             (Codex_config.Codex_toml.rust_debug_bytes json)
                         else "None"
                       in
                       Body.encoded_json_debug encoded
                       = Printf.sprintf
                           "EncodedJsonBody { bytes: %s, trace_bytes: %s, \
                            prepared: true }"
                           (Codex_config.Codex_toml.rust_debug_bytes bytes) trace_bytes
                       && Exec.prepared_body_debug wire
                          = Printf.sprintf
                              "PreparedRequestBody { headers: %s, body: \
                               Some(%s) }"
                              (Exec.header_map_debug wire.Body.wb_headers)
                              (Codex_config.Codex_toml.rust_debug_bytes bytes)
                   | None -> false)
               | _ -> false))
         [ Body.Compression_none; Body.Compression_zstd ]
  in
  check "ordinary_request_bodies_keep_debug_fields" ok

let () =
  let canonical =
    Body.encoded_json_encode
      (Body.json_value_canonical_string
         (json_object
            [ ("arguments", Cloud.Json_string "argument-marker");
              ("tool_result_metadata", Cloud.Json_string "metadata-marker") ]))
  in
  let wire =
    Body.json_value_canonical_string
      (json_object
         [ ("arguments", Cloud.Json_string "argument-marker");
           ("tool_result_metadata", Cloud.Json_string "metadata-marker");
           ("tool_result", Cloud.Json_string "private-result-marker") ])
  in
  let enriched = Body.encoded_json_with_private_json canonical wire in
  let ok =
    List.for_all
      (fun compression ->
        let request =
          { (Body.http_request_new "POST" "https://example.com") with
            Body.rq_body = Some (Body.Body_encoded_json enriched);
            Body.rq_compression = compression }
        in
        match
          Body.request_into_prepared
            ~compress:(fun bytes -> Ok (Zstd.zstd_encode bytes))
            ~trace_enabled:true request
        with
        | Error _ -> false
        | Ok prepared ->
            List.for_all
              (fun req ->
                Body.prepare_body_for_send
                  ~compress:(fun bytes -> Ok (Zstd.zstd_encode bytes))
                  req
                = Error "private JSON requires Request::into_prepared")
              [ request; prepared ]
            &&
            (match prepared.Body.rq_body with
             | Some (Body.Body_encoded_json body) ->
                 List.for_all
                   (fun encoded ->
                     Body.encoded_json_debug encoded
                     = Printf.sprintf "EncodedJsonBody { byte_len: %d, .. }"
                         (String.length encoded.Body.ej_bytes))
                   [ enriched; body ]
                 && Body.encoded_json_trace_bytes body = canonical.Body.ej_bytes
                 &&
                 (match
                    Body.prepare_wire_body
                      ~compress:(fun bytes -> Ok (Zstd.zstd_encode bytes))
                      prepared
                  with
                  | Ok wire_body -> (
                      match wire_body.Body.wb_body with
                      | Some bytes ->
                          bytes = body.Body.ej_bytes
                          &&
                          (match compression with
                           | Body.Compression_none -> bytes = wire
                           | Body.Compression_zstd ->
                               Zstd.zstd_decode_all bytes = Ok wire)
                      | None -> false)
                  | Error _ -> false)
             | _ -> false))
      [ Body.Compression_none; Body.Compression_zstd ]
  in
  check "private_json_keeps_canonical_trace_body" ok

let registry =
  [ "enabled_request_logging_emits_transport_url_and_body";
    "disabled_request_logging_suppresses_transport_url_and_body";
    "connection_failures_are_classified_without_exposing_request_urls";
    "omitted_body_stays_out_of_logs_after_enrichment_and_compression";
    "accepts_complete_bodies_at_the_limit";
    "rejects_oversized_success_and_error_bodies_without_sensitive_diagnostics";
    "rejects_oversized_declared_lengths_before_reading_the_body";
    "bounded_stream_retains_account_revocation";
    "streaming_limit_counts_across_chunks_and_terminates_on_error";
    "preserves_http_failures_within_the_limit";
    "stream_open_timeout_preserves_status_when_the_error_body_stalls";
    "bounded_errors_preserve_status_when_the_body_is_interrupted";
    "bounded_successes_report_interrupted_bodies_as_network_errors";
    "bounded_streamed_errors_preserve_text_decoding";
    "shared_transport_keeps_each_requests_response_limit_independent";
    "credential_binding_keeps_both_endpoint_restrictions_and_account_revocation";
    "credential_binding_cannot_replace_a_callers_policy_or_revive_its_account";
    "restricted_policy_matches_exact_secure_hosts";
    "invalidation_revokes_existing_permits_and_rejects_stale_publication";
    "load_failure_recovers_current_account_but_cannot_revive_previous_account";
    "unsupported_sdk_work_is_denied_and_running_work_is_cancelled";
    "custom_ca_fallback_preserves_builder_configuration";
    "connection_close_prevents_reuse_when_server_ignores_it";
    "prepare_body_for_send_serializes_json_and_sets_content_type";
    "prepare_body_for_send_rejects_existing_content_encoding_when_compressing";
    "into_prepared_stores_compressed_body_for_reuse";
    "ordinary_request_bodies_keep_debug_fields";
    "private_json_keeps_canonical_trace_body" ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d transport unit cases registered; %d checks executed, %d failures \
     (blocked sub-arms: tokio executor identity, reqwest/hyper wire oracle)\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
