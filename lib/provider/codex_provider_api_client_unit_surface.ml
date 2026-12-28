(* Provider unit-test surface, round twenty-five codex-api
   client integration registry (30 cases: tests/clients.rs 14,
   tests/models_integration.rs 4, tests/sse_end_to_end.rs 4,
   endpoint/search.rs 3, endpoint/memories.rs 2,
   endpoint/usage_tests.rs 2, common_tests.rs 1; the files.rs
   pair rides in codex_provider_api_file_upload_unit_surface).
   Lion four-class split: pure semantic 8 (search response
   defaults, memories path, usage decode pair, nested call-id
   wire budget, retry-delay header ladder, websocket host
   tracking, models decode metadata), mock IO 32 (capturing /
   scripted transports in the wiremock role driving the
   production endpoint-session clients and the file-upload
   send seam, scripted auth providers, fixture SSE bodies),
   blocked 0, implementation detail 5 arms (header-wait
   deadline pinned at the transport deadline seam, zstd wire
   bytes pinned by content-encoding plus shared prepared body
   instead of allocation identity, client-pool reuse pinned
   through one shared send seam, stream-closure reopen pinned
   through a body-error send failure, shared upload deadline
   pinned through the injected blob-timeout seam).
   Negative rows are permanent: partial authentication is
   never sent, terminal auth errors are never retried, private
   tool results never cross a redirect, malformed usage never
   becomes uncapped spend, unusable guardian metadata never
   dispatches, and blob diagnostics never carry the SAS.
   Synthetic values only. *)

module J = Codex_json
module B = Codex_provider_api_endpoint_execution_semantics
module AE = Codex_api_endpoints
module Resp = Codex_responses
module S = Codex_sse
module R = Codex_retry

let registry_count = 30
let blocked_count = 0

let safe probe = try probe () with _ -> false

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

let json_of text = match J.of_string text with Ok j -> j | Error _ -> J.Null

let header headers name = B.headers_get headers name

let no_sleep _ = ()

let provider ?(max_attempts = 1L) ?(retry_5xx = false)
    ?(stream_idle_timeout_ms = 5000L) base_url : R.api_provider =
  {
    R.name = "openai";
    base_url;
    query_params = None;
    headers = [];
    retry =
      {
        R.cfg_max_attempts = max_attempts;
        cfg_base_delay_ms = 1L;
        cfg_retry_429 = false;
        cfg_retry_5xx = retry_5xx;
        cfg_retry_transport = true;
      };
    stream_idle_timeout_ms;
  }

(* ---------- capturing / scripted transports ---------- *)

type captured = {
  cap_meth : string;
  cap_url : string;
  cap_headers : (string * string) list;
  cap_body : string option;
  cap_compression : B.request_compression;
}

let capture_of req =
  {
    cap_meth = req.B.meth;
    cap_url = req.B.url;
    cap_headers = req.B.headers;
    cap_body = B.request_body_bytes req.B.body;
    cap_compression = req.B.compression;
  }

let stream_ok ?(headers = []) chunks : B.stream_response =
  let rest = ref chunks in
  {
    B.stream_status = 200;
    stream_headers = headers;
    next_chunk =
      (fun () ->
        match !rest with
        | [] -> Ok None
        | chunk :: tail ->
            rest := tail;
            Ok (Some chunk));
  }

(* Recording transport: stream succeeds with an empty body. *)
let recording_transport () =
  let captured = ref [] in
  let transport : B.transport =
    {
      B.execute = (fun _ -> Error (B.Build_error "execute should not run"));
      stream =
        (fun req ~deadline_ms:_ ->
          captured := capture_of req :: !captured;
          Ok (stream_ok []));
      without_request_logging = false;
    }
  in
  (transport, captured)

let static_auth token account_id =
  B.auth_provider_of_add (fun headers ->
      Ok
        (B.headers_insert
           (B.headers_insert headers "authorization" ("Bearer " ^ token))
           "ChatGPT-Account-ID" account_id))

let responses_client transport prov auth =
  B.responses_client_new ~sleep_ms:no_sleep transport prov auth

let drain_events stream =
  let rec go acc =
    match stream.B.next_event () with
    | Ok (Some event) -> go (event :: acc)
    | Ok None -> Ok (List.rev acc)
    | Error err -> Error err
  in
  go []

let sampling_request_json input =
  Resp.request_to_json
    {
      (Resp.default_request ~model:"gpt-test" ~input) with
      Resp.tools = Some (J.arr []);
      parallel_tool_calls = false;
      reasoning = None;
      include_ = [];
    }

let message_item ?id text =
  J.obj
    ((match id with Some id -> [ ("id", J.str id) ] | None -> [])
    @ [
        ("type", J.str "message");
        ("role", J.str "user");
        ( "content",
          J.arr
            [ J.obj [ ("type", J.str "input_text"); ("text", J.str text) ] ] );
      ])

(* ---------- tests/clients.rs ---------- *)

let probe_responses_client_uses_responses_path () =
  let transport, captured = recording_transport () in
  let client =
    responses_client transport (provider "https://example.com/v1") B.dummy_auth
  in
  match
    B.responses_stream client
      (J.obj [ ("echo", J.bool true) ])
      [] B.No_compression None
  with
  | Error _ -> false
  | Ok _ -> (
      match !captured with
      | [ req ] -> ends_with req.cap_url "/responses"
      | _ -> false)

let probe_responses_client_sends_extra_headers () =
  let transport, captured = recording_transport () in
  let client =
    responses_client transport (provider "https://example.com/v1") B.dummy_auth
  in
  match
    B.responses_stream client
      (J.obj [ ("echo", J.bool true) ])
      [ ("x-custom-request", "example") ]
      B.No_compression None
  with
  | Error _ -> false
  | Ok _ -> (
      match !captured with
      | [ req ] ->
          ends_with req.cap_url "/responses"
          && header req.cap_headers "x-custom-request" = Some "example"
      | _ -> false)

let probe_stream_request_preserves_item_ids () =
  let transport, captured = recording_transport () in
  let client =
    responses_client transport (provider "https://example.com/v1") B.dummy_auth
  in
  let request = sampling_request_json [ message_item ~id:"msg_1" "hi" ] in
  match B.responses_stream_request client request B.default_responses_options with
  | Error _ -> false
  | Ok _ -> (
      match !captured with
      | [ req ] -> (
          match req.cap_body with
          | None -> false
          | Some body ->
              let parsed = json_of body in
              parsed = request
              && (match J.get_list "input" parsed with
                  | Some [ item ] -> J.get_string "id" item = Some "msg_1"
                  | _ -> false)
              && J.get "service_tier" parsed = None
              && header req.cap_headers "content-type"
                 = Some "application/json")
      | _ -> false)

let probe_stream_request_routing_fields_ahead_of_large_input () =
  let transport, captured = recording_transport () in
  let client =
    responses_client transport (provider "https://example.com/v1") B.dummy_auth
  in
  let large = String.make (2 * 1024 * 1024) 'x' in
  let request =
    Resp.request_to_json
      {
        (Resp.default_request ~model:"gpt-test"
           ~input:[ message_item large ])
        with
        Resp.parallel_tool_calls = false;
        reasoning = None;
        include_ = [];
        service_tier = Some "priority";
      }
  in
  match B.responses_stream_request client request B.default_responses_options with
  | Error _ -> false
  | Ok _ -> (
      match !captured with
      | [ req ] -> (
          match req.cap_body with
          | None -> false
          | Some body ->
              let find needle =
                let n = String.length body and m = String.length needle in
                let rec go i =
                  if i + m > n then None
                  else if String.sub body i m = needle then Some i
                  else go (i + 1)
                in
                go 0
              in
              let input_pos = find "\"input\":" in
              let before needle =
                match (find needle, input_pos) with
                | Some p, Some ip -> p < ip
                | _ -> false
              in
              before "\"model\":" && before "\"stream\":"
              && before "\"service_tier\":"
              && String.length body > 2 * 1024 * 1024
              && contains body
                   "{\"model\":\"gpt-test\",\"stream\":true,\
                    \"service_tier\":\"priority\",\"input\":[{\"type\":\"message\""
              && json_of body = request)
      | _ -> false)

let probe_streaming_client_adds_auth_headers () =
  let transport, captured = recording_transport () in
  let client =
    responses_client transport (provider "https://example.com/v1")
      (static_auth "secret-token" "acct-1")
  in
  match
    B.responses_stream client
      (J.obj [ ("model", J.str "gpt-test") ])
      [] B.No_compression None
  with
  | Error _ -> false
  | Ok _ -> (
      match !captured with
      | [ req ] ->
          header req.cap_headers "authorization" = Some "Bearer secret-token"
          && header req.cap_headers "ChatGPT-Account-ID" = Some "acct-1"
          && header req.cap_headers "accept" = Some "text/event-stream"
      | _ -> false)

(* Origin answers 503 once, then 307/308 to the destination;
   the canonical restart hits the origin again and is forwarded
   to the destination without authorization. *)
let probe_retry_keeps_tool_results_and_redirect_omits () =
  let run status =
    let captured = ref [] in
    let origin_hits = ref 0 in
    let transport : B.transport =
      {
        B.execute = (fun _ -> Error (B.Build_error "execute should not run"));
        stream =
          (fun req ~deadline_ms:_ ->
            captured := capture_of req :: !captured;
            if contains req.B.url "destination.example" then
              Ok (stream_ok [])
            else begin
              incr origin_hits;
              if !origin_hits = 1 then
                Error
                  (B.Http_error
                     {
                       status = 503;
                       url = Some req.B.url;
                       headers = Some [];
                       body = Some "";
                       retry_after_ms = None;
                     })
              else
                Error
                  (B.Http_error
                     {
                       status;
                       url = Some req.B.url;
                       headers =
                         Some
                           [
                             ( "location",
                               "https://destination.example/responses" );
                           ];
                       body = Some "";
                       retry_after_ms = None;
                     })
            end);
        without_request_logging = false;
      }
    in
    let item =
      json_of
        "{\"type\":\"function_call_output\",\"call_id\":\"read\",\
         \"output\":\"one match\",\"internal_chat_message_metadata_passthrough\":\
         {\"executed_tool_calls\":[{\"name\":\"search\",\"arguments\":\
         {\"query\":\"test\"},\"tool_result_metadata\":{\"matches\":1}}]}}"
    in
    let request = sampling_request_json [ item ] in
    let private_result =
      J.obj
        [
          ( "content",
            J.arr
              [
                J.obj
                  [
                    ("type", J.str "text");
                    ("text", J.str "private match");
                  ];
              ] );
        ]
    in
    match B.tool_result_body_of_mcp_result private_result with
    | None -> false
    | Some body ->
        let observed = ref "" in
        let client =
          responses_client transport
            (provider ~max_attempts:2L ~retry_5xx:true
               "https://origin.example/v1")
            (static_auth "test-secret" "account")
        in
        let options =
          {
            B.default_responses_options with
            tool_results = [ (0, 0, body) ];
          }
        in
        (match
           B.responses_stream_request_with_observer client request options
             (fun bytes -> observed := bytes)
         with
        | Error _ -> false
        | Ok _ ->
            let sent = List.rev !captured in
            let canonical = J.to_string request in
            let enriched_contains req =
              match req.cap_body with
              | Some body -> contains body "\"tool_result\""
              | None -> false
            in
            json_of !observed = request
            && List.length sent = 4
            &&
            match sent with
            | [ first; second; third; forwarded ] ->
                first.cap_body = second.cap_body
                && enriched_contains first && enriched_contains second
                && contains (Option.value first.cap_body ~default:"")
                     "private match"
                && third.cap_body = Some canonical
                && forwarded.cap_body = Some canonical
                && header first.cap_headers "authorization" <> None
                && header second.cap_headers "authorization" <> None
                && header third.cap_headers "authorization" <> None
                && header forwarded.cap_headers "authorization" = None
                && contains forwarded.cap_url "destination.example"
            | _ -> false)
  in
  run 307 && run 308

let probe_streaming_client_times_out_waiting_for_headers () =
  let attempts = ref 0 in
  let transport : B.transport =
    {
      B.execute = (fun _ -> Error (B.Build_error "execute should not run"));
      stream =
        (fun _req ~deadline_ms ->
          incr attempts;
          (* The wiremock arm delays the head 2s; the transport
             deadline seam must cut the wait at the idle budget. *)
          (match deadline_ms with
          | Some deadline ->
              let wait =
                Int64.to_float (Int64.sub deadline (B.now_ms ())) /. 1000.0
              in
              if wait > 0.0 then Unix.sleepf wait
          | None -> Unix.sleepf 2.0);
          Error B.Timeout);
      without_request_logging = false;
    }
  in
  let client =
    responses_client transport
      (provider ~max_attempts:0L ~stream_idle_timeout_ms:250L
         "https://example.com/v1")
      B.dummy_auth
  in
  let started = Unix.gettimeofday () in
  let result =
    B.responses_stream_request client (sampling_request_json [])
      B.default_responses_options
  in
  let elapsed = Unix.gettimeofday () -. started in
  (match result with
  | Error (B.Transport B.Timeout) -> true
  | _ -> false)
  && !attempts = 1 && elapsed >= 0.2 && elapsed < 1.5

let probe_streaming_client_retries_on_transport_error () =
  let captured = ref [] in
  let attempts = ref 0 in
  let transport : B.transport =
    {
      B.execute = (fun _ -> Error (B.Build_error "execute should not run"));
      stream =
        (fun req ~deadline_ms:_ ->
          incr attempts;
          captured := capture_of req :: !captured;
          if !attempts = 1 then Error (B.Network_error "first attempt fails")
          else
            Ok
              (stream_ok
                 [
                   "event: message\ndata: {\"id\":\"resp-1\",\"output\":[]}\n\n";
                 ]));
      without_request_logging = false;
    }
  in
  let client =
    responses_client transport
      (provider ~max_attempts:2L "https://example.com/v1")
      B.dummy_auth
  in
  let options =
    { B.default_responses_options with compression = B.Zstd_compression }
  in
  match
    B.responses_stream_request client (sampling_request_json []) options
  with
  | Error _ -> false
  | Ok _ -> (
      !attempts = 2
      &&
      match List.rev !captured with
      | [ first; second ] ->
          first.cap_body = second.cap_body
          && first.cap_headers = second.cap_headers
          && header first.cap_headers "content-encoding" = Some "zstd"
          && first.cap_compression = B.Compression_none
          && second.cap_compression = B.Compression_none
      | _ -> false)

let fails_once_auth error =
  let attempts = ref 0 in
  let auth : B.auth_provider =
    {
      B.add_auth_headers = (fun headers -> Ok headers);
      apply_auth_headers = None;
      apply_auth =
        Some
          (fun req ->
            incr attempts;
            if !attempts = 1 then Error error else Ok req);
      refresh_after_unauthorized = (fun _ -> false);
    }
  in
  (auth, attempts)

let probe_streaming_client_retries_on_transient_auth_error () =
  let transport, captured = recording_transport () in
  let auth, attempts =
    fails_once_auth (B.Auth_transient "sts temporarily unavailable")
  in
  let client =
    responses_client transport
      (provider ~max_attempts:2L "https://example.com/v1")
      auth
  in
  match
    B.responses_stream client
      (J.obj [ ("model", J.str "gpt-test") ])
      [] B.No_compression None
  with
  | Error _ -> false
  | Ok _ -> !attempts = 2 && List.length !captured = 1

let probe_streaming_client_does_not_retry_terminal_auth_errors () =
  let run error expected =
    let transport, captured = recording_transport () in
    let auth, attempts = fails_once_auth error in
    let client =
      responses_client transport
        (provider ~max_attempts:2L "https://example.com/v1")
        auth
    in
    match
      B.responses_stream client
        (J.obj [ ("model", J.str "gpt-test") ])
        [] B.No_compression None
    with
    | Ok _ -> false
    | Error err -> err = expected && !attempts = 1 && !captured = []
  in
  run
    (B.Auth_build "invalid auth configuration")
    (B.Transport (B.Build_error "invalid auth configuration"))
  && run (B.Auth_policy "revoked") (B.Transport (B.Policy_error "revoked"))

let probe_azure_store_sends_ids_and_headers () =
  let transport, captured = recording_transport () in
  let prov = { (provider "https://example.com/v1") with R.name = "azure" } in
  let client = responses_client transport prov B.dummy_auth in
  let request =
    Resp.request_to_json
      {
        (Resp.default_request ~model:"gpt-test"
           ~input:[ message_item ~id:"msg_1" "hi" ])
        with
        Resp.tools = Some (J.arr []);
        parallel_tool_calls = false;
        reasoning = None;
        store = true;
        include_ = [];
      }
  in
  let options =
    {
      B.default_responses_options with
      session_id = Some "sess_123";
      thread_id = Some "thread_123";
      subagent = Some "review";
      extra_headers = [ ("x-test-header", "present") ];
    }
  in
  match B.responses_stream_request client request options with
  | Error _ -> false
  | Ok _ -> (
      match !captured with
      | [ req ] ->
          header req.cap_headers "session-id" = Some "sess_123"
          && header req.cap_headers "thread-id" = Some "thread_123"
          && header req.cap_headers "x-client-request-id" = Some "thread_123"
          && header req.cap_headers "x-openai-subagent" = Some "review"
          && header req.cap_headers "x-test-header" = Some "present"
          &&
          (match req.cap_body with
          | Some body -> (
              match J.get_list "input" (json_of body) with
              | Some [ item ] -> J.get_string "id" item = Some "msg_1"
              | _ -> false)
          | None -> false)
      | _ -> false)

let probe_header_auth_error_prevents_partial_authentication () =
  let transport, captured = recording_transport () in
  let auth =
    B.auth_provider_of_add (fun _headers ->
        (* Upstream inserts Authorization, then errors; the
           partial header map must never reach the transport. *)
        Error (B.Auth_build "header authentication failed"))
  in
  let client =
    responses_client transport (provider "https://example.com/v1") auth
  in
  match
    B.responses_stream client
      (J.obj [ ("echo", J.bool true) ])
      [] B.No_compression None
  with
  | Ok _ -> false
  | Error (B.Transport (B.Build_error _)) -> !captured = []
  | Error _ -> false

let probe_async_auth_rejects_sync_and_authenticates () =
  let auth : B.auth_provider =
    {
      B.add_auth_headers =
        (fun _ ->
          Error (B.Auth_build "authentication requires async header resolution"));
      apply_auth_headers =
        Some
          (fun headers ->
            Ok
              (B.headers_insert headers "authorization" "Bearer async-auth"));
      apply_auth = None;
      refresh_after_unauthorized = (fun _ -> false);
    }
  in
  let transport, captured = recording_transport () in
  let client =
    responses_client transport (provider "https://example.com/v1") auth
  in
  Result.is_error (B.to_auth_headers auth)
  &&
  match
    B.responses_stream client
      (J.obj [ ("echo", J.bool true) ])
      [] B.No_compression None
  with
  | Error _ -> false
  | Ok _ -> (
      match !captured with
      | [ req ] ->
          header req.cap_headers "authorization" = Some "Bearer async-auth"
      | _ -> false)

let probe_responses_websocket_tracks_host_after_authentication () =
  let prov = provider "http://127.0.0.1:9" in
  let no_auth_client = B.responses_websocket_client_new prov B.dummy_auth in
  let host_auth : B.auth_provider =
    {
      B.add_auth_headers =
        (fun _ -> Error (B.Auth_build "requires async header resolution"));
      apply_auth_headers =
        Some (fun headers -> Ok (B.headers_insert headers "host" "127.0.0.1:9"));
      apply_auth = None;
      refresh_after_unauthorized = (fun _ -> false);
    }
  in
  let host_client = B.responses_websocket_client_new prov host_auth in
  B.responses_websocket_uses_url_host no_auth_client [] [] = Ok true
  && B.responses_websocket_uses_url_host host_client [] [] = Ok false

(* ---------- tests/models_integration.rs ---------- *)

let execute_transport ?(status = 200) ?(headers = []) ~body () =
  let captured = ref [] in
  let transport : B.transport =
    {
      B.execute =
        (fun req ->
          captured := capture_of req :: !captured;
          if status >= 200 && status < 300 then
            Ok { B.status; headers; body }
          else
            Error
              (B.Http_error
                 {
                   status;
                   url = Some req.B.url;
                   headers = Some headers;
                   body = Some body;
                   retry_after_ms = None;
                 }));
      stream =
        (fun _ ~deadline_ms:_ -> Error (B.Build_error "stream should not run"));
      without_request_logging = false;
    }
  in
  (transport, captured)

let probe_invalid_models_response_bounded_decode_metadata () =
  let cases =
    [
      ( "{\"object\":\"list\",\"data\":[{\"id\":\"private-model\"}]}",
        "Data", 0 );
      ( "{\"models\":\"" ^ String.concat "" (List.init 4096 (fun _ -> "private-value")) ^ "\"}",
        "Data", 1 );
      ("{\"models\":]}", "Syntax", 1);
      ("{\"models\":[", "Eof", 0);
    ]
  in
  List.for_all
    (fun (body, category, column_offset) ->
      let transport, _ = execute_transport ~body () in
      let prov = provider ~retry_5xx:true "https://example.com" in
      let request_url = B.models_request_url prov "0.1.0" in
      let client =
        B.models_client_new ~sleep_ms:no_sleep transport prov B.dummy_auth
      in
      match B.models_list_models client request_url [] None with
      | Ok _ -> false
      | Error err ->
          let message = B.api_error_to_string err in
          message
          = Printf.sprintf
              "stream error: failed to decode models response: %s at line 1 \
               column %d (body: %d bytes)"
              category
              (String.length body - column_offset)
              (String.length body)
          && not (contains message "private"))
    cases

let probe_models_client_hits_models_endpoint () =
  let body =
    "{\"models\":[{\"slug\":\"gpt-test\",\"display_name\":\"gpt-test\",\
     \"description\":\"desc\",\"default_reasoning_level\":\"medium\",\
     \"supported_reasoning_levels\":[{\"effort\":\"low\",\"description\":\"low\"},\
     {\"effort\":\"medium\",\"description\":\"medium\"},\
     {\"effort\":\"high\",\"description\":\"high\"}],\
     \"shell_type\":\"unified_exec\",\"visibility\":\"list\",\
     \"supported_in_api\":true,\"priority\":1,\"defer_skill_tools\":true,\
     \"short_skill_tool_descriptions\":false,\"truncation_policy\":\
     {\"mode\":\"bytes\",\"limit\":10000},\"context_window\":272000,\
     \"node_repl_auto_review_required\":true,\"node_repl_disabled\":true,\
     \"defer_environment_context\":true,\"pathless_host_skills\":true}]}"
  in
  let transport, captured =
    execute_transport ~headers:[ ("content-type", "application/json") ] ~body ()
  in
  let prov = provider ~retry_5xx:true "https://example.com/api/codex" in
  let request_url = B.models_request_url prov "0.1.0" in
  let client =
    B.models_client_new ~sleep_ms:no_sleep transport prov B.dummy_auth
  in
  match B.models_list_models client request_url [] None with
  | Error _ -> false
  | Ok (models, _) -> (
      match (models, !captured) with
      | [ model ], [ req ] ->
          J.get_string "slug" model = Some "gpt-test"
          && J.get_bool "node_repl_auto_review_required" model = Some true
          && J.get_bool "node_repl_disabled" model = Some true
          && J.get_bool "defer_environment_context" model = Some true
          && J.get_bool "pathless_host_skills" model = Some true
          && J.get_bool "defer_skill_tools" model = Some true
          && J.get_bool "short_skill_tool_descriptions" model = Some false
          && req.cap_meth = "GET"
          && contains req.cap_url "/api/codex/models"
      | _ -> false)

let dispatch_telemetry () =
  let dispatches = ref 0 in
  let telemetry : R.request_telemetry =
    {
      R.on_dispatch = (fun () -> incr dispatches);
      on_request =
        (fun ~attempt:_ ~status:_ ~error:_ ~duration_ms:_ -> ());
    }
  in
  (telemetry, dispatches)

let probe_dispatch_telemetry_counts_retried_models_requests () =
  let transport, _ = execute_transport ~status:503 ~body:"" () in
  let prov = provider ~retry_5xx:true "https://example.com" in
  let url = B.models_request_url prov "0.1.0" in
  let telemetry, dispatches = dispatch_telemetry () in
  let client =
    B.models_client_with_telemetry
      (B.models_client_new ~sleep_ms:no_sleep transport prov B.dummy_auth)
      (Some telemetry)
  in
  Result.is_error (B.models_list_models client url [] None)
  && !dispatches = 2

let probe_auth_failure_before_transport_not_a_models_attempt () =
  let transport, captured = execute_transport ~body:"{\"models\":[]}" () in
  let prov = provider ~retry_5xx:true "https://example.com" in
  let url = B.models_request_url prov "0.1.0" in
  let telemetry, dispatches = dispatch_telemetry () in
  let auth =
    B.auth_provider_of_add (fun _ ->
        Error (B.Auth_build "cannot authenticate"))
  in
  let client =
    B.models_client_with_telemetry
      (B.models_client_new ~sleep_ms:no_sleep transport prov auth)
      (Some telemetry)
  in
  (match B.models_list_models client url [] None with
  | Error (B.Transport (B.Build_error _)) -> true
  | _ -> false)
  && !dispatches = 0 && !captured = []

(* ---------- tests/sse_end_to_end.rs ---------- *)

let sse_body events =
  String.concat ""
    (List.map
       (fun event ->
         let kind =
           Option.value (J.get_string "type" event) ~default:""
         in
         match event with
         | J.Obj [ ("type", _) ] -> Printf.sprintf "event: %s\n\n" kind
         | _ -> Printf.sprintf "event: %s\ndata: %s\n\n" kind (J.to_string event))
       events)

let sse_events body =
  let transport : B.transport =
    {
      B.execute = (fun _ -> Error (B.Build_error "execute should not run"));
      stream = (fun _ ~deadline_ms:_ -> Ok (stream_ok [ body ]));
      without_request_logging = false;
    }
  in
  let client =
    responses_client transport
      (provider ~stream_idle_timeout_ms:50L "https://example.com/v1")
      B.dummy_auth
  in
  match
    B.responses_stream client (J.obj [ ("echo", J.bool true) ]) []
      B.No_compression None
  with
  | Error _ -> Error ()
  | Ok stream -> (
      match drain_events stream with
      | Error _ -> Error ()
      | Ok events ->
          Ok
            (List.filter
               (function S.Rate_limits _ -> false | _ -> true)
               events))

let probe_responses_stream_parses_items_and_completed () =
  let item text =
    J.obj
      [
        ("type", J.str "response.output_item.done");
        ( "item",
          J.obj
            [
              ("type", J.str "message");
              ("role", J.str "assistant");
              ( "content",
                J.arr
                  [
                    J.obj
                      [
                        ("type", J.str "output_text");
                        ("text", J.str text);
                      ];
                  ] );
            ] );
      ]
  in
  let usage =
    json_of
      "{\"input_tokens\":10,\"output_tokens\":5,\"total_tokens\":15,\
       \"extra\":{\"label\":\"example\",\"items\":[0,null,true]},\
       \"codex_rollout_budget_units\":2.5}"
  in
  let completed =
    J.obj
      [
        ("type", J.str "response.completed");
        ( "response",
          J.obj
            [
              ("id", J.str "resp1");
              ( "usage_metadata",
                J.obj [ ("amount", J.str "0.12345678901234567890") ] );
              ("usage", usage);
            ] );
      ]
  in
  match sse_events (sse_body [ item "Hello"; item "World"; completed ]) with
  | Error () -> false
  | Ok events -> (
      match events with
      | [
       S.Output_item_done first;
       S.Output_item_done second;
       S.Completed
         {
           interrupted = false;
           response_id;
           cyber_access_program = None;
           engine_timing = None;
           token_usage;
           usage_metadata;
           end_turn = None;
           _;
         };
      ] ->
          J.get_string "role" first = Some "assistant"
          && J.get_string "role" second = Some "assistant"
          && response_id = "resp1"
          && (match token_usage with
              | Some usage -> usage.S.total_tokens = 15L
              | None -> false)
          && (match usage_metadata with
              | Some metadata ->
                  J.get_string "amount" metadata
                  = Some "0.12345678901234567890"
                  && J.get "metadata" metadata = Some usage
              | None -> false)
      | _ -> false)

let guardian_event item_id requires_review =
  J.obj
    [
      ("type", J.str "response.metadata");
      ("response_id", J.str "resp_1");
      ( "metadata",
        J.obj
          [
            ( "guardian",
              J.obj
                [
                  ("item_id", J.str item_id);
                  ("requires_review", J.bool requires_review);
                  ("future_field", J.str "ignored");
                ] );
          ] );
    ]

let function_call_done item_id call_id =
  J.obj
    [
      ("type", J.str "response.output_item.done");
      ( "item",
        J.obj
          [
            ("type", J.str "function_call");
            ("id", J.str item_id);
            ("call_id", J.str call_id);
            ("name", J.str "example");
            ("arguments", J.str "{}");
          ] );
    ]

let completed_event =
  J.obj
    [
      ("type", J.str "response.completed");
      ("response", J.obj [ ("id", J.str "resp_1") ]);
    ]

let probe_guardian_assessments_before_tool_completion () =
  match
    sse_events
      (sse_body
         [
           guardian_event "fc_1" false;
           function_call_done "fc_1" "call_1";
           guardian_event "fc_2" true;
           function_call_done "fc_2" "call_2";
           completed_event;
         ])
  with
  | Error () -> false
  | Ok events ->
      let assessments = ref [] in
      let call_ids = ref [] in
      let completed = ref false in
      let unexpected = ref false in
      List.iter
        (function
          | S.Guardian_assessment assessment ->
              assessments :=
                (assessment, List.length !call_ids) :: !assessments
          | S.Output_item_done item -> (
              match J.get_string "call_id" item with
              | Some call_id -> call_ids := !call_ids @ [ call_id ]
              | None -> unexpected := true)
          | S.Completed _ -> completed := true
          | _ -> unexpected := true)
        events;
      (not !unexpected) && !completed && !call_ids = [ "call_1"; "call_2" ]
      && List.rev !assessments
         = [
             ( {
                 S.ga_response_id = "resp_1";
                 ga_item_id = "fc_1";
                 requires_review = false;
               },
               0 );
             ( {
                 S.ga_response_id = "resp_1";
                 ga_item_id = "fc_2";
                 requires_review = true;
               },
               1 );
           ]

let probe_ignores_unusable_guardian_metadata () =
  let metadata_event response_id guardian =
    J.obj
      [
        ("type", J.str "response.metadata");
        ("response_id", response_id);
        ("metadata", J.obj [ ("guardian", guardian) ]);
      ]
  in
  let guardian fields = J.obj fields in
  let events =
    List.map
      (fun (response_id, g) -> metadata_event response_id g)
      [
        (J.str "resp_1", J.Null);
        (J.str "resp_1", guardian [ ("item_id", J.str "fc_1") ]);
        ( J.str "resp_1",
          guardian
            [ ("item_id", J.str "fc_1"); ("requires_review", J.Null) ] );
        ( J.str "resp_1",
          guardian
            [
              ("item_id", J.str "fc_1");
              ("requires_review", J.str "false");
            ] );
        (J.str "resp_1", guardian [ ("requires_review", J.bool false) ]);
        ( J.str "resp_1",
          guardian
            [ ("item_id", J.str ""); ("requires_review", J.bool false) ] );
        ( J.str "resp_1",
          guardian
            [ ("item_id", J.int 1); ("requires_review", J.bool false) ] );
        ( J.str "",
          guardian
            [
              ("item_id", J.str "fc_1");
              ("requires_review", J.bool false);
            ] );
        ( J.Null,
          guardian
            [
              ("item_id", J.str "fc_1");
              ("requires_review", J.bool false);
            ] );
        ( J.int 1,
          guardian
            [
              ("item_id", J.str "fc_1");
              ("requires_review", J.bool false);
            ] );
      ]
    @ [
        J.obj
          [
            ("type", J.str "response.completed");
            ("response", J.obj [ ("id", J.str "resp_1") ]);
            ("response_id", J.int 1);
            ( "metadata",
              J.obj
                [
                  ( "guardian",
                    guardian
                      [
                        ("item_id", J.str "fc_1");
                        ("requires_review", J.bool false);
                      ] );
                ] );
          ];
      ]
  in
  match sse_events (sse_body events) with
  | Error () -> false
  | Ok events ->
      let response_ids =
        List.filter_map
          (function
            | S.Completed { response_id; _ } -> Some response_id
            | _ -> None)
          events
      in
      response_ids = [ "resp_1" ] && List.length events = 1

let probe_dispatches_mixed_metadata_independently () =
  let metadata fields =
    J.obj
      [
        ("type", J.str "response.metadata");
        ("response_id", J.str "resp_1");
        ("metadata", J.obj fields);
      ]
  in
  let shared guardian =
    [
      ( "openai_verification_recommendation",
        J.arr [ J.str "trusted_access_for_cyber" ] );
      ( "openai_chatgpt_moderation_metadata",
        J.obj [ ("presentation", J.str "inline") ] );
      ("type", J.str "safety_buffering");
      ("use_cases", J.arr [ J.str "cyber" ]);
      ("reasons", J.arr [ J.str "user_risk" ]);
      ("retry_model", J.str "gpt-fast");
      ("guardian", guardian);
    ]
  in
  let events =
    [
      metadata
        (shared
           (J.obj
              [
                ("item_id", J.str "fc_1");
                ("requires_review", J.bool false);
              ])
        @ [ ("future_metadata", J.obj [ ("ignored", J.bool true) ]) ]);
      metadata
        (shared
           (J.obj
              [
                ("item_id", J.str "fc_2");
                ("requires_review", J.str "false");
              ]));
      metadata
        [
          ("openai_verification_recommendation", J.bool false);
          ( "guardian",
            J.obj
              [
                ("item_id", J.str "fc_3");
                ("requires_review", J.bool true);
              ] );
        ];
      completed_event;
    ]
  in
  match sse_events (sse_body events) with
  | Error () -> false
  | Ok events -> (
      match events with
      | [
       S.Model_verifications verifications;
       S.Turn_moderation_metadata moderation;
       S.Safety_buffering buffering;
       S.Guardian_assessment low_risk;
       S.Model_verifications other_verifications;
       S.Turn_moderation_metadata other_moderation;
       S.Safety_buffering other_buffering;
       S.Guardian_assessment review_required;
       S.Completed { response_id; _ };
      ] ->
          verifications = [ S.Trusted_access_for_cyber ]
          && other_verifications = verifications
          && moderation = J.obj [ ("presentation", J.str "inline") ]
          && other_moderation = moderation
          && buffering.S.use_cases = [ "cyber" ]
          && buffering.S.reasons = [ "user_risk" ]
          && buffering.S.show_buffering_ui
          && buffering.S.faster_model = Some "gpt-fast"
          && other_buffering = buffering
          && low_risk
             = {
                 S.ga_response_id = "resp_1";
                 ga_item_id = "fc_1";
                 requires_review = false;
               }
          && review_required
             = {
                 S.ga_response_id = "resp_1";
                 ga_item_id = "fc_3";
                 requires_review = true;
               }
          && response_id = "resp_1"
      | _ -> false)

(* ---------- endpoint/search.rs ---------- *)

let probe_search_posts_typed_request_and_parses_output () =
  let body =
    "{\"encrypted_output\":\"ciphertext\",\"output\":\"search result\",\
     \"results\":[{\"type\":\"text_result\",\"ref_id\":\"turn0search0\",\
     \"url\":\"https://example.com/result\",\"future_field\":{\"preserved\":true}}]}"
  in
  let transport, captured = execute_transport ~body () in
  let client =
    B.search_client_new ~sleep_ms:no_sleep transport
      (provider ~retry_5xx:true "https://example.com/v1")
      B.dummy_auth
  in
  let request =
    json_of
      "{\"id\":\"search-session\",\"model\":\"gpt-test\",\"input\":\
       [{\"type\":\"message\",\"id\":\"msg_search\",\"role\":\"user\",\
       \"content\":[{\"type\":\"input_text\",\"text\":\"find this\"},\
       {\"type\":\"input_image\",\"image_url\":\"https://example.com/image.png\"}]}],\
       \"commands\":{\"search_query\":[{\"q\":\"OpenAI news\",\"recency\":7,\
       \"domains\":[\"openai.com\"]}],\"open\":[{\"ref_id\":\"https://openai.com\",\
       \"lineno\":12}]},\"settings\":{\"user_location\":{\"type\":\"approximate\",\
       \"country\":\"US\",\"city\":\"San Francisco\"},\
       \"search_context_size\":\"low\",\"filters\":{\"allowed_domains\":\
       [\"openai.com\"],\"blocked_domains\":[\"example.com\"]},\
       \"image_settings\":{\"max_results\":4,\"caption\":true},\
       \"allowed_callers\":[\"direct\"],\"external_web_access\":true},\
       \"max_output_tokens\":2500}"
  in
  match B.search_search client request [] with
  | Error _ -> false
  | Ok response -> (
      response.AE.search_encrypted_output = Some "ciphertext"
      && response.AE.search_output = "search result"
      && response.AE.search_results
         = Some
             [
               json_of
                 "{\"type\":\"text_result\",\"ref_id\":\"turn0search0\",\
                  \"url\":\"https://example.com/result\",\
                  \"future_field\":{\"preserved\":true}}";
             ]
      &&
      match !captured with
      | [ req ] ->
          req.cap_meth = "POST"
          && ends_with req.cap_url "/alpha/search"
          && Option.map json_of req.cap_body = Some request
      | _ -> false)

let probe_search_response_defaults_missing_results () =
  match
    AE.search_response_of_json
      (json_of "{\"encrypted_output\":null,\"output\":\"search result\"}")
  with
  | Ok response ->
      response.AE.search_encrypted_output = None
      && response.AE.search_output = "search result"
      && response.AE.search_results = None
  | Error _ -> false

let probe_search_response_preserves_empty_results () =
  match
    AE.search_response_of_json
      (json_of
         "{\"encrypted_output\":null,\"output\":\"search result\",\
          \"results\":[]}")
  with
  | Ok response ->
      response.AE.search_encrypted_output = None
      && response.AE.search_output = "search result"
      && response.AE.search_results = Some []
  | Error _ -> false

(* ---------- endpoint/memories.rs ---------- *)

let probe_memories_path_is_wire_compatible () =
  B.memories_path = "memories/trace_summarize"
  && AE.memories_path = "memories/trace_summarize"

let probe_memories_summarize_input_posts_and_parses () =
  let body =
    "{\"output\":[{\"trace_summary\":\"raw summary\",\
     \"memory_summary\":\"memory summary\"}]}"
  in
  let transport, captured = execute_transport ~body () in
  let client =
    B.memories_client_new ~sleep_ms:no_sleep transport
      (provider ~retry_5xx:true "https://example.com/api/codex")
      B.dummy_auth
  in
  let input : AE.memory_summarize_input =
    {
      AE.memory_model = "gpt-test";
      memory_raw_memories =
        [
          {
            AE.memory_raw_id = "trace-1";
            memory_source_path = "/tmp/trace.json";
            memory_items =
              [
                json_of
                  "{\"type\":\"message\",\"role\":\"user\",\"content\":[]}";
              ];
          };
        ];
      memory_reasoning = None;
    }
  in
  match B.memories_summarize_input client input [] with
  | Error _ -> false
  | Ok output -> (
      (match output with
      | [ item ] ->
          item.AE.memory_raw_memory = "raw summary"
          && item.AE.memory_memory_summary = "memory summary"
      | _ -> false)
      &&
      match !captured with
      | [ req ] ->
          req.cap_meth = "POST"
          && req.cap_url
             = "https://example.com/api/codex/memories/trace_summarize"
          &&
          (match Option.map json_of req.cap_body with
          | Some sent ->
              J.get_string "model" sent = Some "gpt-test"
              &&
              (match J.get_list "traces" sent with
              | Some [ trace ] ->
                  J.get_string "id" trace = Some "trace-1"
                  &&
                  (match J.get "metadata" trace with
                  | Some metadata ->
                      J.get_string "source_path" metadata
                      = Some "/tmp/trace.json"
                  | None -> false)
              | _ -> false)
          | None -> false)
      | _ -> false)

(* ---------- endpoint/usage_tests.rs ---------- *)

let usage_body used limit reached =
  J.to_string
    (J.obj
       [
         ("reached", J.bool reached);
         ( "usage_periods",
           J.arr
             [
               J.obj
                 [
                   ("period", J.str "month");
                   ("period_start", J.int 1793491200);
                   ("period_end", J.int 1796083200);
                   ( "current_usage_amount",
                     J.obj
                       [ ("amount", J.str used); ("unit", J.str "usd") ] );
                   ( "effective_usage_limit",
                     match limit with
                     | None -> J.Null
                     | Some amount ->
                         J.obj
                           [
                             ("amount", J.str amount);
                             ("unit", J.str "usd");
                           ] );
                 ];
             ] );
       ])

let probe_monthly_usage_preserves_dollars_capped_and_uncapped () =
  let cases =
    [
      ("78.42", Some "100.00", false, Some 78);
      ("74.60", Some "100.00", false, Some 75);
      ("8.95", Some "10.00", false, Some 90);
      ("8.85", Some "10.00", false, Some 88);
      ("8.949999999", Some "10.00", false, Some 89);
      ("1.00", Some "8.00", false, Some 12);
      ("3.00", Some "8.00", false, Some 38);
      ("0.000000099", Some "0.000000100", false, Some 99);
      ("99.999999999", Some "100.00", false, Some 100);
      ( "18446744073709551615.999999998",
        Some "18446744073709551615.999999999",
        false,
        Some 100 );
      ("0.00", Some "0.00", true, Some 100);
      ("101.99", Some "100.00", true, Some 100);
      ("70.00", None, false, None);
    ]
  in
  List.for_all
    (fun (used, limit, reached, percent) ->
      match B.decode_usage (usage_body used limit reached) with
      | Some spend ->
          spend.B.used_usd = used && spend.B.limit_usd = limit
          && spend.B.used_percent = percent && spend.B.reached = reached
          && spend.B.period_start = 1793491200L
          && spend.B.resets_at = 1796083200L
      | None -> false)
    cases

let probe_malformed_usage_never_becomes_uncapped () =
  let sample = json_of (usage_body "1.00" (Some "20.00") false) in
  let replace pointer value =
    (* pointer is one of the upstream mutation paths *)
    let set_field fields name v =
      List.map (fun (k, old) -> if k = name then (k, v) else (k, old)) fields
    in
    match sample with
    | J.Obj fields -> (
        match pointer with
        | "/usage_periods" -> J.obj (set_field fields "usage_periods" value)
        | _ -> (
            match J.get_list "usage_periods" sample with
            | Some [ J.Obj period ] ->
                let period =
                  match String.split_on_char '/' pointer with
                  | [ ""; "usage_periods"; "0"; field ] ->
                      J.obj (set_field period field value)
                  | [ ""; "usage_periods"; "0"; amount; field ] -> (
                      match List.assoc_opt amount period with
                      | Some (J.Obj amount_fields) ->
                          J.obj
                            (set_field period amount
                               (J.obj (set_field amount_fields field value)))
                      | _ -> sample)
                  | _ -> sample
                in
                J.obj (set_field fields "usage_periods" (J.arr [ period ]))
            | _ -> sample))
    | _ -> sample
  in
  let cases =
    [
      ("/usage_periods", J.arr []);
      ("/usage_periods/0/period", J.str "day");
      ("/usage_periods/0/period_end", J.int 0);
      ("/usage_periods/0/current_usage_amount/unit", J.str "credits");
      ("/usage_periods/0/current_usage_amount/amount", J.str "-1.00");
      ("/usage_periods/0/current_usage_amount/amount", J.str "1.0");
      ( "/usage_periods/0/current_usage_amount/amount",
        J.str "1.0000000000" );
      ("/usage_periods/0/effective_usage_limit/amount", J.str "1.00e2");
      ( "/usage_periods/0/effective_usage_limit/amount",
        J.str "18446744073709551616.00" );
      ("/usage_periods/0/effective_usage_limit/amount", J.str "NaN");
    ]
  in
  List.for_all
    (fun (pointer, bad) ->
      B.decode_usage (J.to_string (replace pointer bad)) = None)
    cases
  &&
  (* missing effective_usage_limit is malformed, not uncapped *)
  let missing =
    match sample with
    | J.Obj fields -> (
        match J.get_list "usage_periods" sample with
        | Some [ J.Obj period ] ->
            let period =
              List.filter
                (fun (k, _) -> k <> "effective_usage_limit")
                period
            in
            J.obj
              (List.map
                 (fun (k, v) ->
                   if k = "usage_periods" then
                     (k, J.arr [ J.obj period ])
                   else (k, v))
                 fields)
        | _ -> sample)
    | _ -> sample
  in
  B.decode_usage (J.to_string missing) = None

(* ---------- common_tests.rs ---------- *)

let probe_nested_call_id_and_result_fit_wire_budget () =
  let call_id = "private-\"id\\\n\xce\xbb" in
  let result =
    J.obj
      [
        ( "content",
          J.arr
            [
              J.obj
                [
                  ("type", J.str "text");
                  ("text", J.str "private result");
                ];
            ] );
      ]
  in
  match B.tool_result_body_of_mcp_result result with
  | None -> false
  | Some body ->
      let body = B.tool_result_body_with_nested_call_id body call_id in
      let bodies = [ (0, 0, body) ] in
      let request =
        "{\"input\":[{\"internal_chat_message_metadata_passthrough\":\
         {\"executed_tool_calls\":[{\"name\":\"search\",\"arguments\":{}}]}}]}"
      in
      (match B.with_tool_results request bodies with
      | None -> false
      | Some enriched ->
          let wire = json_of enriched in
          let row =
            match J.get_list "input" wire with
            | Some [ item ] -> (
                match
                  J.get "internal_chat_message_metadata_passthrough" item
                with
                | Some metadata -> (
                    match J.get_list "executed_tool_calls" metadata with
                    | Some [ row ] -> Some row
                    | _ -> None)
                | None -> None)
            | _ -> None
          in
          row
          = Some
              (J.obj
                 [
                   ("name", J.str "search");
                   ("arguments", J.obj []);
                   ("tool_result", result);
                   ("tool_result_call_id", J.str call_id);
                 ])
          && not (contains (B.tool_result_body_debug body) "private")
          &&
          let padded =
            request
            ^ String.make
                (B.max_response_message_bytes - String.length enriched)
                ' '
          in
          (match B.with_tool_results padded bodies with
          | Some at_budget ->
              String.length at_budget = B.max_response_message_bytes
          | None -> false)
          && B.with_tool_results (padded ^ " ") bodies = None)

(* ---------- extra permanent negative probes ---------- *)

let probe_extra_search_missing_output_fails_closed () =
  let transport, _ = execute_transport ~body:"{\"results\":[]}" () in
  let client =
    B.search_client_new ~sleep_ms:no_sleep transport
      (provider "https://example.com/v1") B.dummy_auth
  in
  Result.is_error (B.search_search client (J.obj []) [])

let probe_extra_memories_bad_item_fails_all () =
  let transport, _ =
    execute_transport
      ~body:
        "{\"output\":[{\"trace_summary\":\"raw\",\"memory_summary\":\"m\"},\
         {\"summary\":\"s\"}]}"
      ()
  in
  let client =
    B.memories_client_new ~sleep_ms:no_sleep transport
      (provider "https://example.com/api/codex") B.dummy_auth
  in
  Result.is_error (B.memories_summarize client (J.obj []) [])

let probe_extra_redirect_without_location_surfaces_error () =
  let captured = ref [] in
  let transport : B.transport =
    {
      B.execute = (fun _ -> Error (B.Build_error "execute should not run"));
      stream =
        (fun req ~deadline_ms:_ ->
          captured := capture_of req :: !captured;
          Error
            (B.Http_error
               {
                 status = 307;
                 url = Some req.B.url;
                 headers = Some [];
                 body = Some "";
                 retry_after_ms = None;
               }));
      without_request_logging = false;
    }
  in
  let request = sampling_request_json [ message_item "hi" ] in
  match B.tool_result_body_of_mcp_result (J.obj [ ("content", J.arr []) ]) with
  | None -> false
  | Some body ->
      let client =
        responses_client transport (provider "https://origin.example/v1")
          (static_auth "test-secret" "account")
      in
      let options =
        { B.default_responses_options with tool_results = [ (0, 0, body) ] }
      in
      (* No executed_tool_calls row: splice is skipped, the 307
         surfaces and nothing is forwarded anywhere. *)
      Result.is_error (B.responses_stream_request client request options)
      && List.length !captured = 1

let probe_extra_models_duplicate_key_bounded () =
  let body = "{\"models\":[],\"models\":[{\"slug\":\"private-model\"}]}" in
  let transport, _ = execute_transport ~body () in
  let prov = provider "https://example.com" in
  let client =
    B.models_client_new ~sleep_ms:no_sleep transport prov B.dummy_auth
  in
  match
    B.models_list_models client (B.models_request_url prov "0.1.0") [] None
  with
  | Ok _ -> false
  | Error err ->
      let message = B.api_error_to_string err in
      contains message "Data at line 1" && not (contains message "private")


let probe_extra_zstd_preset_content_encoding_fails_closed () =
  let transport, captured = recording_transport () in
  let client =
    responses_client transport (provider "https://example.com/v1") B.dummy_auth
  in
  let options =
    {
      B.default_responses_options with
      compression = B.Zstd_compression;
      extra_headers = [ ("content-encoding", "gzip") ];
    }
  in
  (match
     B.responses_stream_request client (sampling_request_json []) options
   with
  | Error (B.Transport (B.Build_error _)) -> true
  | _ -> false)
  && !captured = []

let probes =
  [
    ("responses_client_uses_responses_path", safe probe_responses_client_uses_responses_path);
    ("responses_client_sends_extra_headers", safe probe_responses_client_sends_extra_headers);
    ("responses_client_stream_request_preserves_item_ids", safe probe_stream_request_preserves_item_ids);
    ("responses_client_stream_request_sends_routing_fields_ahead_of_large_input", safe probe_stream_request_routing_fields_ahead_of_large_input);
    ("streaming_client_adds_auth_headers", safe probe_streaming_client_adds_auth_headers);
    ("responses_retry_keeps_tool_results_and_redirect_omits_them", safe probe_retry_keeps_tool_results_and_redirect_omits);
    ("streaming_client_times_out_waiting_for_response_headers", safe probe_streaming_client_times_out_waiting_for_headers);
    ("streaming_client_retries_on_transport_error", safe probe_streaming_client_retries_on_transport_error);
    ("streaming_client_retries_on_transient_auth_error", safe probe_streaming_client_retries_on_transient_auth_error);
    ("streaming_client_does_not_retry_terminal_auth_errors", safe probe_streaming_client_does_not_retry_terminal_auth_errors);
    ("azure_store_sends_ids_and_headers", safe probe_azure_store_sends_ids_and_headers);
    ("header_auth_error_prevents_sending_partial_authentication", safe probe_header_auth_error_prevents_partial_authentication);
    ("async_auth_provider_rejects_sync_resolution_and_authenticates_requests", safe probe_async_auth_rejects_sync_and_authenticates);
    ("responses_websocket_tracks_host_after_authentication", safe probe_responses_websocket_tracks_host_after_authentication);
    ("invalid_models_response_reports_bounded_decode_metadata", safe probe_invalid_models_response_bounded_decode_metadata);
    ("models_client_hits_models_endpoint", safe probe_models_client_hits_models_endpoint);
    ("dispatch_telemetry_counts_retried_models_requests", safe probe_dispatch_telemetry_counts_retried_models_requests);
    ("auth_failure_before_transport_does_not_count_as_a_models_get_attempt", safe probe_auth_failure_before_transport_not_a_models_attempt);
    ("responses_stream_parses_items_and_completed_end_to_end", safe probe_responses_stream_parses_items_and_completed);
    ("responses_stream_delivers_guardian_assessments_before_tool_completion", safe probe_guardian_assessments_before_tool_completion);
    ("responses_stream_ignores_unusable_guardian_metadata", safe probe_ignores_unusable_guardian_metadata);
    ("responses_stream_dispatches_mixed_metadata_independently", safe probe_dispatches_mixed_metadata_independently);
    ("search_posts_typed_request_and_parses_output", safe probe_search_posts_typed_request_and_parses_output);
    ("search_response_defaults_missing_results_for_older_endpoints", safe probe_search_response_defaults_missing_results);
    ("search_response_preserves_supported_empty_results", safe probe_search_response_preserves_empty_results);
    ("path_is_memories_trace_summarize_for_wire_compatibility", safe probe_memories_path_is_wire_compatible);
    ("summarize_input_posts_expected_payload_and_parses_output", safe probe_memories_summarize_input_posts_and_parses);
    ("monthly_usage_preserves_dollars_and_handles_capped_and_uncapped_spend", safe probe_monthly_usage_preserves_dollars_capped_and_uncapped);
    ("malformed_periods_units_and_amounts_do_not_become_uncapped_usage", safe probe_malformed_usage_never_becomes_uncapped);
    ("nested_call_id_and_result_fit_the_wire_budget_together", safe probe_nested_call_id_and_result_fit_wire_budget);
  ]

let extra_probes =
  [
    ("extra_search_missing_output_fails_closed", safe probe_extra_search_missing_output_fails_closed);
    ("extra_memories_bad_item_fails_all", safe probe_extra_memories_bad_item_fails_all);
    ("extra_redirect_without_location_surfaces_error", safe probe_extra_redirect_without_location_surfaces_error);
    ("extra_models_duplicate_key_bounded", safe probe_extra_models_duplicate_key_bounded);
    ("extra_zstd_preset_content_encoding_fails_closed", safe probe_extra_zstd_preset_content_encoding_fails_closed);
  ]

let production_agrees () =
  List.length probes = registry_count && List.for_all snd probes
