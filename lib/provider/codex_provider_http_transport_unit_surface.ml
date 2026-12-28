(* Provider unit-test surface, round seventeen http transport
   registry (24 cases: transport_limit_tests.rs 11,
   transport_tests.rs 4, request.rs tests 5,
   request_builder_tests.rs 2, client_builder_tests.rs 2).
   Lion four-class split: pure semantic 7 (request body
   preparation/debug/trace, draft header replay), mock IO 17
   (loopback HTTP fixtures driving the production transport,
   pool and native engine; zstd CLI as reference decoder),
   blocked 0, implementation detail 2 arms (HeaderMap Debug
   exact spelling inside PreparedRequestBody Debug, and the
   tracing target/level filtering around request logs; the
   log content and suppression semantics pin).
   Negative rows are permanent: oversized bodies never echo
   body/header secrets, revocation stops a stalled bounded
   stream, private/omitted bodies stay out of trace and
   Debug, and connection failures never carry the request
   URL.  Synthetic values only. *)

module H = Codex_http_client
module E = Codex_http_engine
module J = Codex_json
module T = Codex_transport

let registry_count = 24
let blocked_count = 0

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let safe probe = try probe () with _ -> false

(* Loopback fixture: accepts [connections] requests in
   sequence, records each request head, and lets the handler
   write the raw response (and stall, for revocation and
   deadline cases). *)
let start_server ?(connections = 1) handler =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listener Unix.SO_REUSEADDR true;
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 8;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "listener port"
  in
  let recorded = ref [] in
  let read_request fd =
    let buf = Buffer.create 1024 in
    let chunk = Bytes.create 4096 in
    let rec go () =
      let text = Buffer.contents buf in
      if contains text "\r\n\r\n" then text
      else
        match Unix.select [ fd ] [] [] 10.0 with
        | [], _, _ -> text
        | _ ->
            let read = Unix.read fd chunk 0 (Bytes.length chunk) in
            if read = 0 then text
            else begin
              Buffer.add_subbytes buf chunk 0 read;
              go ()
            end
    in
    go ()
  in
  let thread =
    Thread.create
      (fun () ->
        for index = 0 to connections - 1 do
          let fd, _ = Unix.accept listener in
          let request = read_request fd in
          recorded := request :: !recorded;
          (try handler index fd request with _ -> ());
          (try Unix.close fd with _ -> ())
        done;
        (try Unix.close listener with _ -> ()))
      ()
  in
  (Printf.sprintf "http://127.0.0.1:%d" port, recorded, thread)

let write_all fd text =
  let bytes = Bytes.of_string text in
  let rec go off =
    if off < Bytes.length bytes then
      go (off + Unix.write fd bytes off (Bytes.length bytes - off))
  in
  go 0

type delivery = Buffered | Streamed

let transport () =
  E.http_transport_create ~route:H.Direct ~request_logging:false ()

let request_with_limit url limit =
  {
    (H.request_new "GET" url) with
    H.headers = [ ("authorization", "Bearer synthetic-token") ];
    H.timeout_ms = Some 5000L;
    H.response_body_limit_bytes = Option.map Int64.of_int limit;
  }

(* receive_response: one wire response, buffered or streamed
   (streamed chunks collected), normalized to
   (status, headers, body) or the transport error. *)
let receive wire limit delivery =
  let base, _recorded, thread =
    start_server (fun _ fd _ -> write_all fd wire)
  in
  let url = base ^ "/models?credential=url-secret" in
  let request = request_with_limit url limit in
  let result =
    match delivery with
    | Buffered -> (
        match E.transport_execute (transport ()) request with
        | Ok response -> Ok (response.H.status, response.H.headers, response.H.body)
        | Error error -> Error error)
    | Streamed ->
        let chunks = Buffer.create 64 in
        (match
           E.transport_stream (transport ()) request
             ~on_chunk:(Buffer.add_string chunks)
         with
        | Ok (status, headers) -> Ok (status, headers, Buffer.contents chunks)
        | Error error -> Error error)
  in
  Thread.join thread;
  result

let header_value headers name =
  List.find_map
    (fun (key, value) ->
      if String.lowercase_ascii key = name then Some value else None)
    headers

let headers_match headers expected =
  List.length headers = List.length expected
  && List.for_all
       (fun (name, value) -> header_value headers name = Some value)
       expected

(* ---------- transport_limit_tests.rs ---------- *)

let probe_accepts_at_limit () =
  List.for_all
    (fun delivery ->
      List.for_all
        (fun (framing, wire_body, max_bytes, expected_body) ->
          match
            receive
              (Printf.sprintf "HTTP/1.1 200 OK\r\n%sConnection: close\r\n\r\n%s"
                 framing wire_body)
              (Some max_bytes) delivery
          with
          | Ok (status, headers, body) ->
              status = 200 && body = expected_body
              && header_value headers "connection" = Some "close"
          | Error _ -> false)
        [
          ("Content-Length: 4\r\n", "test", 4, "test");
          ("", "test", 4, "test");
          ( "Transfer-Encoding: chunked\r\n",
            "2\r\nte\r\n2\r\nst\r\n0\r\n\r\n",
            4,
            "test" );
          ("Content-Length: 0\r\n", "", 0, "");
        ])
    [ Buffered; Streamed ]

let probe_rejects_oversized_without_diagnostics () =
  List.for_all
    (fun delivery ->
      List.for_all
        (fun status ->
          List.for_all
            (fun (framing, wire_body) ->
              match
                receive
                  (Printf.sprintf
                     "HTTP/1.1 %s\r\n%sX-Secret: header-secret\r\nConnection: \
                      close\r\n\r\n%s"
                     status framing wire_body)
                  (Some 4) delivery
              with
              | Error error ->
                  E.transport_error_to_string error
                  = "response body exceeds the 4 byte limit"
                  && E.transport_error_debug error
                     = "ResponseTooLarge { max_bytes: 4 }"
                  && not (contains (E.transport_error_to_string error) "secret")
              | Ok _ -> false)
            [
              ("Content-Length: 11\r\n", "body-secret");
              ("", "body-secret");
              ( "Transfer-Encoding: chunked\r\n",
                "4\r\nbody\r\n7\r\n-secret\r\n0\r\n\r\n" );
              ( "Transfer-Encoding: chunked\r\nContent-Length: 1\r\n",
                "4\r\nbody\r\n7\r\n-secret\r\n0\r\n\r\n" );
            ])
        [ "200 OK"; "500 Internal Server Error" ])
    [ Buffered; Streamed ]

let probe_rejects_declared_length_before_body () =
  List.for_all
    (fun delivery ->
      List.for_all
        (fun status ->
          match
            receive
              (Printf.sprintf
                 "HTTP/1.1 %s\r\nContent-Length: 1000000\r\nConnection: \
                  close\r\n\r\n"
                 status)
              (Some 4) delivery
          with
          | Error (E.Transport_response_too_large 4) -> true
          | _ -> false)
        [ "200 OK"; "401 Unauthorized"; "429 Too Many Requests" ])
    [ Buffered; Streamed ]

let probe_bounded_stream_retains_revocation () =
  let finish = ref false in
  let base, _recorded, thread =
    start_server (fun _ fd _ ->
        write_all fd
          "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n4\r\npart\r\n";
        while not !finish do
          Thread.delay 0.01
        done)
  in
  let controller = H.network_policy_controller_create () in
  let policy = H.controller_policy controller in
  let published =
    H.controller_publish controller (H.network_policy_revision policy)
      H.Unrestricted
  in
  let transport =
    E.http_transport_create ~route:H.Direct ~request_logging:false
      ~policy:(H.policy_for_current_account policy) ()
  in
  let chunks = ref [] in
  let outcome = ref None in
  let worker =
    Thread.create
      (fun () ->
        outcome :=
          Some
            (E.transport_stream transport
               (request_with_limit (base ^ "/models") (Some 5))
               ~on_chunk:(fun chunk -> chunks := chunk :: !chunks)))
      ()
  in
  let rec wait_chunk tries =
    if !chunks <> [] || tries = 0 then ()
    else begin
      Thread.delay 0.01;
      wait_chunk (tries - 1)
    end
  in
  wait_chunk 200;
  let first_ok = List.rev !chunks = [ "part" ] in
  H.network_policy_invalidate policy;
  Thread.join worker;
  finish := true;
  Thread.join thread;
  published && first_ok
  && (match !outcome with
     | Some (Error (E.Transport_policy H.Revoked)) -> true
     | _ -> false)
  && List.rev !chunks = [ "part" ]

let probe_streaming_limit_counts_across_chunks () =
  let release = ref false in
  let base, _recorded, thread =
    start_server (fun _ fd _ ->
        write_all fd
          "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n4\r\npart\r\n";
        while not !release do
          Thread.delay 0.01
        done;
        write_all fd "4\r\nnext\r\n0\r\n\r\n")
  in
  let chunks = ref [] in
  let outcome = ref None in
  let worker =
    Thread.create
      (fun () ->
        outcome :=
          Some
            (E.transport_stream ~deadline_ms:1000 (transport ())
               (request_with_limit (base ^ "/models") (Some 6))
               ~on_chunk:(fun chunk -> chunks := chunk :: !chunks)))
      ()
  in
  let rec wait_chunk tries =
    if !chunks <> [] || tries = 0 then ()
    else begin
      Thread.delay 0.01;
      wait_chunk (tries - 1)
    end
  in
  wait_chunk 200;
  let first_ok = List.rev !chunks = [ "part" ] in
  (* The setup deadline must not expire an already open
     stream: wait past it before releasing the second chunk. *)
  Thread.delay 1.2;
  release := true;
  Thread.join worker;
  Thread.join thread;
  first_ok
  && (match !outcome with
     | Some (Error (E.Transport_response_too_large 6)) -> true
     | _ -> false)
  && List.rev !chunks = [ "part" ]

let probe_preserves_http_failures_within_limit () =
  List.for_all
    (fun delivery ->
      match
        receive
          "HTTP/1.1 403 Forbidden\r\nContent-Length: 6\r\nConnection: \
           close\r\n\r\ndenied"
          (Some 6) delivery
      with
      | Error (E.Transport_http { status; headers; body }) ->
          status = 403 && body = Some "denied"
          && headers_match headers
               [ ("content-length", "6"); ("connection", "close") ]
      | _ -> false)
    [ Buffered; Streamed ]

let probe_stream_open_timeout_preserves_status () =
  List.for_all
    (fun limit ->
      let finish = ref false in
      let base, _recorded, thread =
        start_server (fun _ fd _ ->
            write_all fd
              "HTTP/1.1 401 Unauthorized\r\nWWW-Authenticate: \
               Bearer\r\nContent-Length: 8\r\n\r\npart";
            while not !finish do
              Thread.delay 0.01
            done)
      in
      let result =
        E.transport_stream ~deadline_ms:500 (transport ())
          (request_with_limit (base ^ "/models") limit)
          ~on_chunk:(fun _ -> ())
      in
      finish := true;
      Thread.join thread;
      match result with
      | Error (E.Transport_http { status; headers; body }) ->
          status = 401 && body = None
          && header_value headers "www-authenticate" = Some "Bearer"
      | _ -> false)
    [ None; Some 64 ]

let probe_bounded_errors_preserve_status_interrupted () =
  List.for_all
    (fun delivery ->
      List.for_all
        (fun status ->
          List.for_all
            (fun max_bytes ->
              let wire =
                Printf.sprintf
                  "HTTP/1.1 %s\r\nTransfer-Encoding: chunked\r\nRetry-After: \
                   7\r\nWWW-Authenticate: Bearer\r\nConnection: \
                   close\r\n\r\n4\r\npart\r\n"
                  status
              in
              match receive wire max_bytes delivery with
              | Error (E.Transport_network _) ->
                  delivery = Buffered && max_bytes = None
              | Error (E.Transport_response_too_large 3) -> max_bytes = Some 3
              | Error (E.Transport_http { status = actual; headers; body }) ->
                  max_bytes <> Some 3
                  && not (delivery = Buffered && max_bytes = None)
                  && actual = (if contains status "401" then 401 else 429)
                  && body = None
                  && headers_match headers
                       [
                         ("transfer-encoding", "chunked");
                         ("retry-after", "7");
                         ("www-authenticate", "Bearer");
                         ("connection", "close");
                       ]
              | _ -> false)
            [ None; Some 5; Some 4; Some 3 ])
        [ "401 Unauthorized"; "429 Too Many Requests" ])
    [ Buffered; Streamed ]

let probe_bounded_success_interrupted_is_network () =
  List.for_all
    (fun delivery ->
      match
        receive
          "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\nConnection: \
           close\r\n\r\n4\r\npart\r\n"
          (Some 4) delivery
      with
      | Error (E.Transport_network _) -> true
      | _ -> false)
    [ Buffered; Streamed ]

let probe_bounded_streamed_errors_text_decoding () =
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
          match
            receive wire
              (if bounded then Some (String.length bytes) else None)
              Streamed
          with
          | Error (E.Transport_http { status; headers; body }) ->
              status = 403 && body = Some expected
              && headers_match headers
                   [
                     ("content-type", content_type);
                     ("content-length", string_of_int (String.length bytes));
                     ("connection", "close");
                   ]
          | _ -> false)
        [ false; true ])
    [
      ("text/plain; charset=windows-1252", "caf\xe9", "caf\xc3\xa9");
      ( "text/plain; charset=utf-8",
        "error: \xff",
        "error: \xef\xbf\xbd" );
      ( "text/plain; charset=unknown",
        "error: \xff",
        "error: \xef\xbf\xbd" );
      ("text/plain", "\xef\xbb\xbfdenied", "denied");
    ]

let probe_shared_transport_limit_independent () =
  let shared = transport () in
  List.for_all
    (fun delivery ->
      List.for_all
        (fun max_bytes ->
          let base, _recorded, thread =
            start_server (fun _ fd _ ->
                write_all fd
                  "HTTP/1.1 200 OK\r\nContent-Length: 11\r\nConnection: \
                   close\r\n\r\nbody-secret")
          in
          let request = request_with_limit (base ^ "/models") max_bytes in
          let result =
            match delivery with
            | Buffered -> (
                match E.transport_execute shared request with
                | Ok response -> Ok response.H.body
                | Error error -> Error error)
            | Streamed ->
                let chunks = Buffer.create 16 in
                (match
                   E.transport_stream shared request
                     ~on_chunk:(Buffer.add_string chunks)
                 with
                | Ok _ -> Ok (Buffer.contents chunks)
                | Error error -> Error error)
          in
          Thread.join thread;
          match (max_bytes, result) with
          | Some limit, Error (E.Transport_response_too_large actual) ->
              limit < 11 && actual = limit
          | _, Ok body -> body = "body-secret"
          | _ -> false)
        [ Some 4; None; Some 11; Some 0; None ])
    [ Buffered; Streamed ]

(* ---------- transport_tests.rs ---------- *)

let dead_url path =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "listener port"
  in
  Unix.close listener;
  Printf.sprintf "http://127.0.0.1:%d%s" port path

let capture_logs transport =
  let logs = Buffer.create 256 in
  let transport =
    { transport with E.transport_log = Buffer.add_string logs }
  in
  let request =
    {
      (H.request_new "POST"
         (dead_url "/request?token=url-secret"))
      with
      H.body = H.Json_body (J.obj [ ("token", J.str "body-secret") ]);
      H.timeout_ms = Some 1000L;
    }
  in
  ignore (E.transport_execute transport request);
  Buffer.contents logs

let probe_enabled_logging_emits_url_and_body () =
  let logs =
    capture_logs
      (E.http_transport_create ~route:H.Direct ~request_logging:true ())
  in
  contains logs "url-secret" && contains logs "body-secret"

let probe_disabled_logging_suppresses_url_and_body () =
  let client =
    E.http_transport_create ~route:H.Direct ~request_logging:true ()
  in
  let logs = capture_logs (E.transport_without_request_logging client) in
  let suppressed =
    not (contains logs "url-secret") && not (contains logs "body-secret")
  in
  (* The original client still logs after a disabled copy. *)
  let logs_after = capture_logs client in
  suppressed && contains logs_after "url-secret"
  && contains logs_after "body-secret"

let probe_connection_failure_hides_url () =
  let request =
    H.request_new "POST" (dead_url "/responses?token=url-secret")
  in
  match
    E.transport_stream
      (E.http_transport_create ~route:H.Direct ~request_logging:false ())
      request ~on_chunk:(fun _ -> ())
  with
  | Error (E.Transport_connection message) -> not (contains message "url-secret")
  | _ -> false

let zstd_decompress bytes =
  let path = Filename.temp_file "occx-r17" ".zst" in
  let oc = open_out_bin path in
  output_string oc bytes;
  close_out oc;
  let ic =
    Unix.open_process_in
      (Printf.sprintf "zstd -dc %s 2>/dev/null" (Filename.quote path))
  in
  let output =
    let buf = Buffer.create 256 in
    let chunk = Bytes.create 4096 in
    (try
       while true do
         let read = input ic chunk 0 (Bytes.length chunk) in
         if read = 0 then raise End_of_file;
         Buffer.add_subbytes buf chunk 0 read
       done
     with End_of_file -> ());
    Buffer.contents buf
  in
  ignore (Unix.close_process_in ic);
  Sys.remove path;
  output

let probe_omitted_body_stays_out_of_logs () =
  let body =
    H.encoded_json_omit_from_logs
      (H.encoded_json_encode (J.obj [ ("secret", J.str "body-marker") ]))
  in
  let enriched =
    H.encoded_json_with_private_json body
      "{\"secret\":\"body-marker\",\"extra\":true}"
  in
  List.for_all
    (fun body ->
      let expected = H.encoded_json_as_bytes body in
      let request =
        {
          (H.request_new "POST" "https://example.com") with
          H.body = H.Encoded_json_body body;
          H.compression = H.Zstd;
        }
      in
      match E.request_into_prepared request with
      | Error _ -> false
      | Ok prepared ->
          List.for_all
            (fun req ->
              H.request_body_for_trace req = "<redacted>"
              && not (contains (H.request_debug req) "body-marker"))
            [ request; prepared ]
          &&
          match E.prepare_wire_body prepared with
          | Ok (_, Some wire) -> zstd_decompress wire = expected
          | _ -> false)
    [ body; enriched ]

(* ---------- request.rs tests ---------- *)

let probe_prepare_body_serializes_json () =
  let request =
    {
      (H.request_new "POST" "https://example.com/v1/responses") with
      H.body = H.Json_body (J.obj [ ("model", J.str "test-model") ]);
    }
  in
  match E.prepare_body_for_send request with
  | Ok (headers, Some body) ->
      body = "{\"model\":\"test-model\"}"
      && header_value headers "content-type" = Some "application/json"
      && request.H.body = H.Json_body (J.obj [ ("model", J.str "test-model") ])
      && request.H.compression = H.No_compression
  | _ -> false

let probe_prepare_body_rejects_content_encoding () =
  let request =
    {
      (H.request_new "POST" "https://example.com/v1/responses") with
      H.headers = [ ("content-encoding", "gzip") ];
      H.body = H.Json_body (J.obj [ ("model", J.str "test-model") ]);
      H.compression = H.Zstd;
    }
  in
  E.prepare_body_for_send request
  = Error "request compression was requested but content-encoding is already set"

let probe_into_prepared_stores_compressed () =
  let body = H.encoded_json_encode (J.obj [ ("model", J.str "test-model") ]) in
  let request =
    {
      (H.request_new "POST" "https://example.com/v1/responses") with
      H.body = H.Encoded_json_body body;
      H.compression = H.Zstd;
    }
  in
  match E.request_into_prepared request with
  | Ok prepared -> (
      match prepared.H.body with
      | H.Encoded_json_body prepared_body ->
          zstd_decompress (H.encoded_json_as_bytes prepared_body)
          = "{\"model\":\"test-model\"}"
          && prepared.H.compression = H.No_compression
          && header_value prepared.H.headers "content-encoding" = Some "zstd"
          && header_value prepared.H.headers "content-type"
             = Some "application/json"
      | _ -> false)
  | Error _ -> false

let probe_ordinary_bodies_keep_debug_fields () =
  let canonical = H.encoded_json_encode (J.obj [ ("model", J.str "test") ]) in
  let json = H.encoded_json_as_bytes canonical in
  H.encoded_json_debug canonical
  = Printf.sprintf
      "EncodedJsonBody { bytes: %s, trace_bytes: None, prepared: false }"
      (H.rust_bytes_debug json)
  && List.for_all
       (fun compression ->
         let request =
           {
             (H.request_new "POST" "https://example.com") with
             H.headers = [ ("x-test", "header-marker") ];
             H.body = H.Encoded_json_body canonical;
             H.compression;
           }
         in
         match E.request_into_prepared ~trace_enabled:true request with
         | Ok prepared -> (
             match
               (prepared.H.body, E.prepare_body_for_send prepared)
             with
             | H.Encoded_json_body encoded, Ok (headers, Some wire) ->
                 let trace =
                   if compression = H.Zstd then
                     "Some(" ^ H.rust_bytes_debug json ^ ")"
                   else "None"
                 in
                 H.encoded_json_debug encoded
                 = Printf.sprintf
                     "EncodedJsonBody { bytes: %s, trace_bytes: %s, \
                      prepared: true }"
                     (H.rust_bytes_debug wire) trace
                 && contains
                      (E.prepared_request_body_debug
                         {
                           E.prepared_headers = headers;
                           E.prepared_body = Some wire;
                         })
                      ("body: Some(" ^ H.rust_bytes_debug wire ^ ")")
             | _ -> false)
         | Error _ -> false)
       [ H.No_compression; H.Zstd ]

let probe_private_json_keeps_canonical_trace () =
  let canonical =
    H.encoded_json_encode
      (J.obj
         [
           ("arguments", J.str "argument-marker");
           ("tool_result_metadata", J.str "metadata-marker");
         ])
  in
  let wire_json =
    "{\"arguments\":\"argument-marker\",\"tool_result_metadata\":\
     \"metadata-marker\",\"tool_result\":\"private-result-marker\"}"
  in
  let enriched = H.encoded_json_with_private_json canonical wire_json in
  List.for_all
    (fun compression ->
      let request =
        {
          (H.request_new "POST" "https://example.com") with
          H.body = H.Encoded_json_body enriched;
          H.compression;
        }
      in
      match E.request_into_prepared request with
      | Ok prepared -> (
          List.for_all
            (fun req ->
              E.prepare_body_for_send req
              = Error "private JSON requires Request::into_prepared")
            [ request; prepared ]
          &&
          match prepared.H.body with
          | H.Encoded_json_body body ->
              List.for_all
                (fun encoded ->
                  H.encoded_json_debug encoded
                  = Printf.sprintf "EncodedJsonBody { byte_len: %d, .. }"
                      (String.length (H.encoded_json_as_bytes encoded)))
                [ enriched; body ]
              && H.encoded_json_trace_bytes body
                 = H.encoded_json_as_bytes canonical
              &&
              (match E.prepare_wire_body prepared with
              | Ok (_, Some wire) ->
                  let decoded =
                    if compression = H.Zstd then zstd_decompress wire
                    else wire
                  in
                  (* into_prepared already compressed: wire bytes
                     are the prepared body itself. *)
                  wire = H.encoded_json_as_bytes body
                  && (if compression = H.Zstd then decoded = wire_json
                      else wire = wire_json)
              | _ -> false)
          | _ -> false)
      | Error _ -> false)
    [ H.No_compression; H.Zstd ]

(* ---------- request_builder_tests.rs ---------- *)

let probe_same_origin_redirects_reject_unprotected () =
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default)
      ~route_class:H.Api ~getenv:(fun _ -> None) ()
  in
  let builder =
    E.builder_same_origin_redirects_only
      (E.pool_request_builder pool "GET" "https://example.com")
  in
  match E.builder_build builder with
  | Error message ->
      message = "same-origin redirects require sensitive header protection"
  | Ok _ -> false

let probe_draft_preserves_url_auth_and_precedence () =
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Respect_system_proxy)
      ~route_class:H.Api ~getenv:(fun _ -> None) ()
  in
  let headers =
    [
      ("authorization", "Bearer second");
      ("content-type", "application/custom+json");
    ]
  in
  let variants builder =
    [
      builder;
      E.builder_header builder "authorization" "Bearer first";
      E.builder_header
        (E.builder_headers
           (E.builder_header builder "authorization" "Bearer first")
           headers)
        "authorization" "Bearer third";
      E.builder_headers
        (E.builder_header builder "content-type" "application/custom+json")
        [];
      E.builder_json builder (J.obj [ ("previous", J.bool true) ]);
    ]
  in
  let expected_auth url variant =
    (* reqwest replay: header() appends (sensitive for
       Authorization), headers() replaces, URL auth fills only
       an absent Authorization. *)
    let url_auth =
      match url with
      | "https://example.com/path" -> []
      | "https://user:p%40ss@example.com/path" ->
          [ ("Basic " ^ E.base64_standard_encode "user:p@ss", true) ]
      | "https://:%E2%98%83@example.com/path" ->
          [ ("Basic " ^ E.base64_standard_encode ":\xe2\x98\x83", true) ]
      | _ ->
          [
            ( "Basic "
              ^ E.base64_standard_encode "\xef\xbf\xbd:password",
              true );
          ]
    in
    match variant with
    | 0 -> url_auth
    | 1 -> [ ("Bearer first", true) ]
    | 2 -> [ ("Bearer second", false); ("Bearer third", true) ]
    | 3 -> url_auth
    | _ -> url_auth
  in
  List.for_all
    (fun url ->
      List.for_all
        (fun (index, builder) ->
          let builder =
            E.builder_timeout
              (E.builder_json builder (J.obj [ ("query", J.str "test") ]))
              7000L
          in
          match E.builder_build builder with
          | Ok built ->
              let auth =
                List.filter_map
                  (fun header ->
                    if header.E.draft_name = "authorization" then
                      Some (header.E.draft_value, header.E.draft_sensitive)
                    else None)
                  built.E.built_headers
              in
              let content_type =
                List.find_map
                  (fun header ->
                    if header.E.draft_name = "content-type" then
                      Some header.E.draft_value
                    else None)
                  built.E.built_headers
              in
              built.E.built_url = url && built.E.built_meth = "POST"
              && built.E.built_body = Some "{\"query\":\"test\"}"
              && built.E.built_timeout_ms = Some 7000L
              && auth = expected_auth url index
              && content_type
                 = Some
                     (if index = 2 || index = 3 then
                        "application/custom+json"
                      else "application/json")
          | Error _ -> false)
        (List.mapi (fun index builder -> (index, builder))
           (variants (E.pool_request_builder pool "POST" url))))
    [
      "https://example.com/path";
      "https://user:p%40ss@example.com/path";
      "https://:%E2%98%83@example.com/path";
      "https://%FF:password@example.com/path";
    ]

(* ---------- client_builder_tests.rs ---------- *)

let probe_custom_ca_fallback_preserves_builder () =
  let base, recorded, thread =
    start_server (fun _ fd _ ->
        write_all fd
          "HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
  in
  let builder =
    {
      H.default_http_client_builder with
      H.default_headers = [ ("x-builder-test", "preserved") ];
    }
  in
  let client =
    E.build_with_custom_ca_fallback_using builder (fun () ->
        Error
          (H.Invalid_ca_file
             {
               source_env = "TEST_CA_ENV";
               path = "invalid-test-ca.pem";
               detail = "synthetic invalid CA";
             }))
  in
  let pool =
    E.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default)
      ~route_class:H.Api ~getenv:(fun _ -> None)
      ~default_headers:client.E.client_default_headers
      ~request_logging:client.E.client_request_logging ()
  in
  let result =
    E.route_aware_pool_execute pool
      { T.meth = "GET"; url = base ^ "/fallback"; headers = []; body = None }
  in
  Thread.join thread;
  (match result with Ok response -> response.T.status = 200 | Error _ -> false)
  && client.E.client_custom_ca_error <> None
  && List.exists
       (fun request ->
         contains (String.lowercase_ascii request) "x-builder-test: preserved")
       !recorded

let probe_connection_close_prevents_reuse () =
  let base, recorded, thread =
    start_server ~connections:2 (fun _ fd _ ->
        write_all fd
          "HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: \
           keep-alive\r\n\r\n")
  in
  let transport = transport () in
  let request =
    {
      (H.request_new "GET" (base ^ "/")) with
      H.headers = [ ("connection", "close") ];
    }
  in
  let first = E.transport_execute transport request in
  let second = E.transport_execute transport request in
  Thread.join thread;
  (match (first, second) with
  | Ok a, Ok b -> a.H.status = 200 && b.H.status = 200
  | _ -> false)
  && List.length !recorded = 2

let probes =
  [
    ("accepts_complete_bodies_at_the_limit", safe probe_accepts_at_limit);
    ( "rejects_oversized_success_and_error_bodies_without_sensitive_diagnostics",
      safe probe_rejects_oversized_without_diagnostics );
    ( "rejects_oversized_declared_lengths_before_reading_the_body",
      safe probe_rejects_declared_length_before_body );
    ( "bounded_stream_retains_account_revocation",
      safe probe_bounded_stream_retains_revocation );
    ( "streaming_limit_counts_across_chunks_and_terminates_on_error",
      safe probe_streaming_limit_counts_across_chunks );
    ( "preserves_http_failures_within_the_limit",
      safe probe_preserves_http_failures_within_limit );
    ( "stream_open_timeout_preserves_status_when_the_error_body_stalls",
      safe probe_stream_open_timeout_preserves_status );
    ( "bounded_errors_preserve_status_when_the_body_is_interrupted",
      safe probe_bounded_errors_preserve_status_interrupted );
    ( "bounded_successes_report_interrupted_bodies_as_network_errors",
      safe probe_bounded_success_interrupted_is_network );
    ( "bounded_streamed_errors_preserve_text_decoding",
      safe probe_bounded_streamed_errors_text_decoding );
    ( "shared_transport_keeps_each_requests_response_limit_independent",
      safe probe_shared_transport_limit_independent );
    ( "enabled_request_logging_emits_transport_url_and_body",
      safe probe_enabled_logging_emits_url_and_body );
    ( "disabled_request_logging_suppresses_transport_url_and_body",
      safe probe_disabled_logging_suppresses_url_and_body );
    ( "connection_failures_are_classified_without_exposing_request_urls",
      safe probe_connection_failure_hides_url );
    ( "omitted_body_stays_out_of_logs_after_enrichment_and_compression",
      safe probe_omitted_body_stays_out_of_logs );
    ( "prepare_body_for_send_serializes_json_and_sets_content_type",
      safe probe_prepare_body_serializes_json );
    ( "prepare_body_for_send_rejects_existing_content_encoding_when_compressing",
      safe probe_prepare_body_rejects_content_encoding );
    ( "into_prepared_stores_compressed_body_for_reuse",
      safe probe_into_prepared_stores_compressed );
    ( "ordinary_request_bodies_keep_debug_fields",
      safe probe_ordinary_bodies_keep_debug_fields );
    ( "private_json_keeps_canonical_trace_body",
      safe probe_private_json_keeps_canonical_trace );
    ( "same_origin_redirects_reject_a_transport_that_can_follow_redirects_internally",
      safe probe_same_origin_redirects_reject_unprotected );
    ( "request_draft_preserves_reqwest_url_auth_and_header_precedence",
      safe probe_draft_preserves_url_auth_and_precedence );
    ( "custom_ca_fallback_preserves_builder_configuration",
      safe probe_custom_ca_fallback_preserves_builder );
    ( "connection_close_prevents_reuse_when_server_ignores_it",
      safe probe_connection_close_prevents_reuse );
  ]

let extra_probes =
  [
    ( "extra_oversized_error_never_echoes_url_secret",
      safe (fun () ->
          match
            receive
              "HTTP/1.1 500 Internal Server Error\r\nContent-Length: \
               11\r\nConnection: close\r\n\r\nbody-secret"
              (Some 4) Buffered
          with
          | Error error ->
              not (contains (E.transport_error_to_string error) "url-secret")
              && not (contains (E.transport_error_debug error) "body-secret")
          | Ok _ -> false) );
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
