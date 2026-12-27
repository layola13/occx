(* Provider unit-test surface, round twenty-five codex-api
   file-upload registry (10 cases: files.rs 6,
   files_retry_tests.rs 4; companion to
   codex_provider_api_client_unit_surface).
   Lion four-class split: pure semantic 1 (retry-delay header
   ladder), mock IO 9 (scripted send seam in the wiremock
   role), blocked 0, implementation detail 3 arms (client-pool
   reuse through one shared send seam, stream-closure reopen
   through a body-error send failure, shared upload deadline
   through the injected blob-timeout seam).
   Negative rows are permanent: blob diagnostics never carry
   the SAS or the response body, non-transient statuses are
   never retried, and an oversized file is never sent.
   Synthetic values only. *)

module J = Codex_json
module F = Codex_files_upload
module T = Codex_transport

let registry_count = 10
let blocked_count = 0

let safe probe = try probe () with _ -> false

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

let json_of text = match J.of_string text with Ok j -> j | Error _ -> J.Null

let header headers name =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = String.lowercase_ascii name then Some v
      else None)
    headers

(* ---------- files.rs + files_retry_tests.rs ---------- *)

(* serde_json Value equality is map equality: field order
   does not matter. *)
let rec json_eq a b =
  match (a, b) with
  | J.Obj fa, J.Obj fb ->
      List.length fa = List.length fb
      && List.for_all
           (fun (k, v) ->
             match List.assoc_opt k fb with
             | Some other -> json_eq v other
             | None -> false)
           fa
  | J.Arr xs, J.Arr ys ->
      List.length xs = List.length ys && List.for_all2 json_eq xs ys
  | _ -> a = b

let file_auth_headers =
  [ ("authorization", "Bearer chatgpt-token"); ("ChatGPT-Account-ID", "account_id") ]

type file_request = {
  f_meth : string;
  f_url : string;
  f_headers : (string * string) list;
  f_body : string option;
}

(* Scripted send seam in the wiremock role: [handler] maps each
   request to a response or a transport error string. *)
let file_send handler =
  let captured = ref [] in
  let send (req : T.http_request) =
    let request =
      { f_meth = req.T.meth; f_url = req.T.url; f_headers = req.T.headers; f_body = req.T.body }
    in
    captured := request :: !captured;
    handler request
  in
  (send, captured)

let file_ok ?(headers = []) body : (T.http_response, string) result =
  Ok { T.status = 200; headers; body }

let upload_with send ~file_name ~size ~contents ?hosted () =
  let opens = ref 0 in
  let result =
    F.upload_openai_file ~send ~auth_headers:file_auth_headers
      ~base_url:"https://example.com/backend-api" ~file_name
      ~file_size_bytes:size
      ~open_contents:(fun () -> incr opens; Ok contents)
      ~hosted_upload:hosted ()
  in
  (result, opens)

let create_body file_id upload_url extra =
  Printf.sprintf "{\"file_id\":\"%s\",\"upload_url\":\"%s\"%s}" file_id
    upload_url extra

let probe_upload_returns_canonical_uri () =
  let finalize_attempts = ref 0 in
  let send, captured =
    file_send (fun req ->
        if req.f_url = "https://example.com/backend-api/files" then
          file_ok
            (create_body "file_123" "https://example.com/upload/file_123"
               ",\"upload_headers\":{\"Content-Type\":\"text/plain\",\
                \"Content-Disposition\":\"attachment; filename=hello.txt\",\
                \"x-amz-tagging\":\"purpose=codex\"}")
        else if req.f_meth = "PUT" then file_ok ""
        else begin
          incr finalize_attempts;
          if !finalize_attempts = 1 then file_ok "{\"status\":\"retry\"}"
          else
            file_ok
              "{\"status\":\"success\",\"download_url\":\
               \"https://example.com/download/file_123\",\
               \"file_name\":\"hello.txt\",\"mime_type\":\"text/plain\",\
               \"file_size_bytes\":5}"
        end)
  in
  let result, _ =
    upload_with send ~file_name:"hello.txt" ~size:5L ~contents:"hello" ()
  in
  match result with
  | Error _ -> false
  | Ok uploaded ->
      uploaded.F.file_id = "file_123"
      && uploaded.F.uri = "sediment://file_123"
      && uploaded.F.download_url = "https://example.com/download/file_123"
      && uploaded.F.file_name = "hello.txt"
      && uploaded.F.mime_type = Some "text/plain"
      && !finalize_attempts = 2
      &&
      (match List.rev !captured with
      | create :: put :: finalizes ->
          header create.f_headers "ChatGPT-Account-ID" = Some "account_id"
          && header create.f_headers "x-amz-tagging" = None
          && Option.map json_of create.f_body
             = Some
                 (json_of
                    "{\"file_name\":\"hello.txt\",\"file_size\":5,\
                     \"use_case\":\"codex\"}")
          && header put.f_headers "content-length" = Some "5"
          && header put.f_headers "content-type" = Some "text/plain"
          && header put.f_headers "content-disposition"
             = Some "attachment; filename=hello.txt"
          && header put.f_headers "x-amz-tagging" = Some "purpose=codex"
          && header put.f_headers "authorization" = None
          && header put.f_headers "ChatGPT-Account-ID" = None
          && (match header put.f_headers "x-ms-client-request-id" with
              | Some id -> String.length id = 36
              | None -> false)
          && List.for_all
               (fun req -> header req.f_headers "x-amz-tagging" = None)
               finalizes
      | _ -> false)

let hosted_context thread_id : F.hosted_upload_context =
  {
    F.thread_id;
    connector_id = "library";
    action_name = "create_library_file";
    model = "gpt-work";
  }

let probe_upload_hosted_context_finalizes_reservation () =
  let create_request =
    "{\"file_name\":\"report.pdf\",\"file_size\":8,\"use_case\":\"codex\",\
     \"codex_thread_id\":\"00000000-0000-0000-0000-000000000001\",\
     \"codex_connector_id\":\"library\",\
     \"codex_action_name\":\"create_library_file\",\"codex_model\":\"gpt-work\"}"
  in
  let send, captured =
    file_send (fun req ->
        if req.f_url = "https://example.com/backend-api/files" then
          file_ok
            (create_body "file_pdf" "https://example.com/upload/file_pdf"
               ",\"upload_headers\":null,\"pdf_c2pa_reservation\":true")
        else if req.f_meth = "PUT" then file_ok ""
        else
          file_ok
            "{\"status\":\"success\",\"download_url\":\
             \"https://example.com/download/file_pdf\",\
             \"file_name\":\"report.pdf\",\"mime_type\":\"application/pdf\",\
             \"file_size_bytes\":24}")
  in
  let result, _ =
    upload_with send ~file_name:"report.pdf" ~size:8L ~contents:"%PDF-1.4"
      ~hosted:(hosted_context (Some "00000000-0000-0000-0000-000000000001"))
      ()
  in
  match result with
  | Error _ -> false
  | Ok uploaded ->
      uploaded.F.file_id = "file_pdf" && uploaded.F.file_size_bytes = 24L
      &&
      (match List.rev !captured with
      | [ create; put; finalize ] ->
          header create.f_headers "ChatGPT-Account-ID" = Some "account_id"
          && (match Option.map json_of create.f_body with
              | Some sent -> json_eq sent (json_of create_request)
              | None -> false)
          && header put.f_headers "content-length" = Some "8"
          && (match Option.map json_of finalize.f_body with
              | Some sent ->
                  json_eq sent
                    (J.obj
                       [
                         ( "pdf_c2pa_create_request",
                           json_of create_request );
                       ])
              | None -> false)
      | _ -> false)

let probe_upload_hosted_preserves_empty_finalization () =
  let send, captured =
    file_send (fun req ->
        if req.f_url = "https://example.com/backend-api/files" then
          file_ok
            (create_body "file_pdf" "https://example.com/upload/file_pdf" "")
        else if req.f_meth = "PUT" then file_ok ""
        else
          file_ok
            "{\"status\":\"success\",\"download_url\":\
             \"https://example.com/download/file_pdf\",\
             \"file_name\":\"report.pdf\",\"mime_type\":\"application/pdf\"}")
  in
  let result, _ =
    upload_with send ~file_name:"report.pdf" ~size:8L ~contents:"%PDF-1.4"
      ~hosted:(hosted_context None) ()
  in
  match result with
  | Error _ -> false
  | Ok uploaded ->
      uploaded.F.file_size_bytes = 8L
      &&
      (match List.rev !captured with
      | [ create; _put; finalize ] ->
          Option.map json_of create.f_body
          = Some
              (json_of
                 "{\"file_name\":\"report.pdf\",\"file_size\":8,\
                  \"use_case\":\"codex\",\"codex_connector_id\":\"library\",\
                  \"codex_action_name\":\"create_library_file\",\
                  \"codex_model\":\"gpt-work\"}")
          && Option.map json_of finalize.f_body = Some (J.obj [])
      | _ -> false)

let probe_upload_reuses_client_pool_across_uploads () =
  let send, captured =
    file_send (fun req ->
        if req.f_url = "https://example.com/backend-api/files" then
          let name =
            match Option.map json_of req.f_body with
            | Some body -> Option.value (J.get_string "file_name" body) ~default:""
            | None -> ""
          in
          let file_id = if name = "first.txt" then "file_1" else "file_2" in
          file_ok
            (create_body file_id
               ("https://example.com/upload/" ^ file_id) "")
        else if req.f_meth = "PUT" then file_ok ""
        else
          let file_id =
            if contains req.f_url "file_1" then "file_1" else "file_2"
          in
          let name = if file_id = "file_1" then "first.txt" else "second.txt" in
          let size = if file_id = "file_1" then 5 else 6 in
          file_ok
            (Printf.sprintf
               "{\"status\":\"success\",\"download_url\":\
                \"https://example.com/download/%s\",\"file_name\":\"%s\",\
                \"mime_type\":\"text/plain\",\"file_size_bytes\":%d}"
               file_id name size))
  in
  let first, _ =
    upload_with send ~file_name:"first.txt" ~size:5L ~contents:"first" ()
  in
  let second, _ =
    upload_with send ~file_name:"second.txt" ~size:6L ~contents:"second" ()
  in
  (match (first, second) with
  | Ok first, Ok second ->
      first.F.file_id = "file_1" && first.F.uri = "sediment://file_1"
      && first.F.file_size_bytes = 5L && second.F.file_id = "file_2"
      && second.F.uri = "sediment://file_2"
      && second.F.file_size_bytes = 6L
      && second.F.download_url = "https://example.com/download/file_2"
  | _ -> false)
  && List.length !captured = 6

let probe_upload_blob_response_diagnostics_without_sas () =
  let send, _ =
    file_send (fun req ->
        if req.f_url = "https://example.com/backend-api/files" then
          file_ok
            (create_body "file_123"
               "https://example.com/upload/file_123?sig=secret" "")
        else
          Ok
            {
              T.status = 500;
              headers =
                [
                  ("x-ms-request-id", "azure-request");
                  ("x-ms-error-code", "ServerBusy");
                ];
              body = "try again";
            })
  in
  let result, _ =
    upload_with send ~file_name:"hello.txt" ~size:5L ~contents:"hello" ()
  in
  match result with
  | Ok _ -> false
  | Error error ->
      let message = F.file_error_to_string error in
      contains message "failed with status 500"
      && contains message "azure_client_request_id="
      && contains message "azure_request_id=azure-request"
      && contains message "azure_error_code=ServerBusy"
      && not (contains message "try again")
      && not (contains message "sig=secret")

let probe_upload_blob_transport_diagnostics_without_sas () =
  let send, _ =
    file_send (fun req ->
        if req.f_url = "https://example.com/backend-api/files" then
          file_ok
            (create_body "file_123"
               "https://127.0.0.1:9/upload/file_123?sig=secret" "")
        else
          Error
            "error sending request for url \
             (https://127.0.0.1:9/upload/file_123?sig=secret): client error \
             (Connect)")
  in
  let result, _ =
    upload_with send ~file_name:"hello.txt" ~size:5L ~contents:"hello" ()
  in
  match result with
  | Ok _ -> false
  | Error error ->
      let message = F.file_error_to_string error in
      contains message "failed after"
      && contains message "(connect,"
      && contains message "azure_client_request_id="
      && not (contains message "sig=secret")

let probe_retries_transient_upload_statuses_within_budget () =
  let cases =
    [
      ([ 502; 200 ], None, None);
      ([ 503; 200 ], Some "ServerBusy", None);
      ([ 504; 200 ], None, None);
      ([ 502; 504; 503; 200 ], None, None);
      ([ 502; 502; 502; 502; 502 ], None, None);
      ([ 503; 503; 503; 503; 503 ], Some "ServerBusy", None);
      ([ 504; 504; 504; 504; 504 ], None, None);
      ([ 403 ], Some "AuthenticationFailed", None);
      ([ 409 ], None, None);
      ([ 500 ], None, None);
      ([ 502 ], None, Some "301");
      ([ 503 ], Some "ServerBusy", Some "301");
      ([ 504 ], None, Some "301");
    ]
  in
  List.for_all
    (fun (statuses, azure_code, retry_after) ->
      let attempts = List.length statuses in
      let succeeds = List.nth statuses (attempts - 1) = 200 in
      let put_count = ref 0 in
      let send, captured =
        file_send (fun req ->
            if req.f_url = "https://example.com/backend-api/files" then
              file_ok
                (create_body "file_123" "https://example.com/upload?sig=secret"
                   "")
            else if req.f_meth = "PUT" then begin
              let index = !put_count in
              incr put_count;
              let headers =
                [ ("x-ms-request-id", Printf.sprintf "request-%d" index) ]
                @ (match retry_after with
                   | Some delay -> [ ("retry-after", delay) ]
                   | None -> [ ("x-ms-retry-after-ms", "0") ])
                @ (match azure_code with
                   | Some code -> [ ("x-ms-error-code", code) ]
                   | None -> [])
              in
              Ok { T.status = List.nth statuses index; headers; body = "" }
            end
            else
              file_ok
                "{\"status\":\"success\",\"download_url\":\
                 \"https://example.com/file\"}")
      in
      let result, opens =
        upload_with send ~file_name:"hello.txt" ~size:5L ~contents:"hello" ()
      in
      Result.is_ok result = succeeds && !opens = attempts
      && (match result with
          | Ok _ -> true
          | Error error ->
              let message = F.file_error_to_string error in
              contains message
                (Printf.sprintf "azure_request_id=request-%d" (attempts - 1))
              && contains message (Option.value azure_code ~default:"missing")
              && not (contains message "sig=secret"))
      &&
      let ids =
        List.filter_map
          (fun req ->
            if req.f_meth = "PUT" then
              header req.f_headers "x-ms-client-request-id"
            else None)
          !captured
      in
      List.length ids = attempts
      && List.length (List.sort_uniq String.compare ids) = attempts
      && List.for_all
           (fun req -> req.f_meth <> "PUT" || req.f_body = Some "hello")
           !captured)
    cases

let probe_reopens_after_stream_closure_sends_complete_body () =
  let put_count = ref 0 in
  let send, captured =
    file_send (fun req ->
        if req.f_url = "https://example.com/backend-api/files" then
          file_ok
            (create_body "file_123" "https://example.com/upload?sig=secret" "")
        else if req.f_meth = "PUT" then begin
          incr put_count;
          if !put_count = 1 then
            Error "error sending request: body stream closed"
          else file_ok ""
        end
        else
          file_ok
            "{\"status\":\"success\",\"download_url\":\
             \"https://example.com/file\"}")
  in
  let result, opens =
    upload_with send ~file_name:"hello.txt" ~size:5L ~contents:"hello" ()
  in
  (match result with
  | Ok uploaded -> uploaded.F.file_id = "file_123"
  | Error _ -> false)
  && !opens = 2
  && List.for_all
       (fun req -> req.f_meth <> "PUT" || req.f_body = Some "hello")
       !captured

let probe_reopening_cannot_extend_shared_upload_deadline () =
  let send, captured =
    file_send (fun req ->
        if req.f_url = "https://example.com/backend-api/files" then
          file_ok
            (create_body "file_123" "https://example.com/upload?sig=secret" "")
        else if req.f_meth = "PUT" then
          Ok
            {
              T.status = 503;
              headers = [ ("x-ms-retry-after-ms", "0") ];
              body = "";
            }
        else file_ok "{\"status\":\"success\",\"download_url\":\"https://example.com/file\"}")
  in
  let opens = ref 0 in
  let result =
    F.upload_openai_file ~send ~auth_headers:file_auth_headers
      ~base_url:"https://example.com/backend-api" ~file_name:"hello.txt"
      ~file_size_bytes:5L
      ~open_contents:(fun () ->
        incr opens;
        (* Second reopen stalls past the shared deadline. *)
        if !opens = 2 then Unix.sleepf 0.3;
        Ok "hello")
      ~hosted_upload:None ~blob_timeout_seconds:0.1 ()
  in
  (match result with
  | Error (F.Blob_upload_request { error_kind = "timeout"; _ }) -> true
  | _ -> false)
  && !opens = 2
  && List.length (List.filter (fun req -> req.f_meth = "PUT") !captured) = 1

let probe_server_retry_delays_ms_seconds_and_http_dates () =
  let cases =
    [
      (Some "250", Some "5", Some 250L);
      (Some "invalid", Some "5", Some 5000L);
      (None, Some "Wed, 21 Oct 2015 07:28:00 GMT", Some 0L);
      (None, Some "invalid", None);
    ]
  in
  List.for_all
    (fun (milliseconds, retry_after, expected) ->
      let headers =
        (match milliseconds with
        | Some value -> [ ("x-ms-retry-after-ms", value) ]
        | None -> [])
        @ (match retry_after with
           | Some value -> [ ("retry-after", value) ]
           | None -> [])
      in
      F.blob_retry_after_ms headers = expected)
    cases


let probe_extra_file_too_large_never_sends () =
  let send, captured = file_send (fun _ -> file_ok "{}") in
  let result, opens =
    upload_with send ~file_name:"big.bin"
      ~size:(Int64.add F.upload_limit_bytes 1L) ~contents:"x" ()
  in
  (match result with
  | Error (F.File_too_large _) -> true
  | _ -> false)
  && !captured = [] && !opens = 0

let probes =
  [
    ("upload_openai_file_returns_canonical_uri", safe probe_upload_returns_canonical_uri);
    ("upload_hosted_app_context_and_finalizes_reservation", safe probe_upload_hosted_context_finalizes_reservation);
    ("upload_hosted_app_preserves_empty_finalization_for_older_servers", safe probe_upload_hosted_preserves_empty_finalization);
    ("upload_openai_file_reuses_client_pool_across_uploads", safe probe_upload_reuses_client_pool_across_uploads);
    ("upload_openai_file_reports_blob_response_diagnostics_without_sas", safe probe_upload_blob_response_diagnostics_without_sas);
    ("upload_openai_file_reports_blob_transport_diagnostics_without_sas", safe probe_upload_blob_transport_diagnostics_without_sas);
    ("retries_transient_upload_statuses_within_budget", safe probe_retries_transient_upload_statuses_within_budget);
    ("reopens_after_a_stream_closure_and_sends_the_complete_body", safe probe_reopens_after_stream_closure_sends_complete_body);
    ("reopening_cannot_extend_the_shared_upload_deadline", safe probe_reopening_cannot_extend_shared_upload_deadline);
    ("server_retry_delays_accept_milliseconds_seconds_and_http_dates", safe probe_server_retry_delays_ms_seconds_and_http_dates);
  ]

let extra_probes =
  [
    ("extra_file_too_large_never_sends", safe probe_extra_file_too_large_never_sends);
  ]

let production_agrees () =
  List.length probes = registry_count && List.for_all snd probes
