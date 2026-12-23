(* Hosted OpenAI file upload three-step flow.
   Upstream: codex-api/src/files.rs upload_openai_file.
   Reuse: Codex_transport sqrequest sending (blob PUT body is the
   reopened contents per attempt), Codex_retry backoff/Retry-After,
   Codex_api_endpoints constants. *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

let uri_prefix = "sediment://"
let upload_limit_bytes = Int64.mul 512L (Int64.mul 1024L 1024L)
let request_timeout_seconds = 60
let blob_upload_timeout_seconds = 5 * 60
let max_blob_upload_attempts = 5
let finalize_timeout_seconds = 30.0
let finalize_retry_delay_seconds = 0.250
let use_case = "codex"

type hosted_upload_context = {
  thread_id : string option;
  connector_id : string;
  action_name : string;
  model : string;
}

type uploaded_file = {
  file_id : string;
  uri : string;
  download_url : string;
  file_name : string;
  file_size_bytes : int64;
  mime_type : string option;
}

type file_error =
  | Read_contents of string
  | File_too_large of { file_name : string; size_bytes : int64; limit_bytes : int64 }
  | Request of { url : string; source : string }
  | Blob_upload_request of {
      host : string;
      elapsed_ms : int;
      error_kind : string;
      azure_client_request_id : string;
      source : string;
    }
  | Blob_upload_status of {
      host : string;
      status : int;
      azure_client_request_id : string;
      azure_request_id : string;
      azure_error_code : string;
    }
  | Unexpected_status of { url : string; status : int; body : string }
  | Decode of { url : string; source : string }
  | Upload_not_ready of string
  | Upload_failed of { file_id : string; message : string }

let file_error_to_string = function
  | Read_contents msg ->
      Printf.sprintf "failed to open OpenAI file upload contents: %s" msg
  | File_too_large { file_name; size_bytes; limit_bytes } ->
      Printf.sprintf
        "file `%s` is too large: %Ld bytes exceeds the limit of %Ld bytes"
        file_name size_bytes limit_bytes
  | Request { url; source } ->
      Printf.sprintf "failed to send OpenAI file request to %s: %s" url source
  | Blob_upload_request { host; elapsed_ms; error_kind; azure_client_request_id; source } ->
      Printf.sprintf
        "OpenAI file blob upload to %s failed after %d ms (%s, \
         azure_client_request_id=%s): %s"
        host elapsed_ms error_kind azure_client_request_id source
  | Blob_upload_status { host; status; azure_client_request_id; azure_request_id; azure_error_code } ->
      Printf.sprintf
        "OpenAI file blob upload to %s failed with status %d \
         (azure_client_request_id=%s, azure_request_id=%s, azure_error_code=%s)"
        host status azure_client_request_id azure_request_id azure_error_code
  | Unexpected_status { url; status; body } ->
      Printf.sprintf "OpenAI file request to %s failed with status %d: %s" url
        status body
  | Decode { url; source } ->
      Printf.sprintf "failed to parse OpenAI file response from %s: %s" url source
  | Upload_not_ready file_id ->
      Printf.sprintf "OpenAI file upload for `%s` is not ready yet" file_id
  | Upload_failed { file_id; message } ->
      Printf.sprintf "OpenAI file upload for `%s` failed: %s" file_id message

let openai_file_uri file_id = uri_prefix ^ file_id

let uuid_v4 () =
  let b = Bytes.of_string (U.random_bytes 16) in
  Bytes.set b 6 (Char.chr ((Char.code (Bytes.get b 6) land 0x0f) lor 0x40));
  Bytes.set b 8 (Char.chr ((Char.code (Bytes.get b 8) land 0x3f) lor 0x80));
  let hex = Codex_secrets_local.hex_of_bytes (Bytes.to_string b) in
  Printf.sprintf "%s-%s-%s-%s-%s" (String.sub hex 0 8) (String.sub hex 8 4)
    (String.sub hex 12 4) (String.sub hex 16 4) (String.sub hex 20 12)

let header_get headers name =
  let lower = String.lowercase_ascii name in
  List.find_map
    (fun (k, v) -> if String.lowercase_ascii k = lower then Some v else None)
    headers

(* blob_retry_after *)
let blob_retry_after_ms headers =
  match header_get headers "x-ms-retry-after-ms" with
  | Some value -> (
      match Int64.of_string_opt (String.trim value) with
      | Some ms -> Some ms
      | None -> (
          match header_get headers "retry-after" with
          | Some value -> (
              match
                Codex_retry.parse_retry_after_header
                  ~now_epoch_ms:(Int64.of_float (Unix.gettimeofday () *. 1000.0))
                  value
              with
              | Some ra ->
                  Some
                    (Codex_retry.retry_after_remaining_delay_ms
                       ~now_epoch_ms:
                         (Int64.of_float (Unix.gettimeofday () *. 1000.0))
                       ra)
              | None -> None)
          | None -> None))
  | None -> (
      match header_get headers "retry-after" with
      | Some value -> (
          match
            Codex_retry.parse_retry_after_header
              ~now_epoch_ms:(Int64.of_float (Unix.gettimeofday () *. 1000.0))
              value
          with
          | Some ra ->
              Some
                (Codex_retry.retry_after_remaining_delay_ms
                   ~now_epoch_ms:(Int64.of_float (Unix.gettimeofday () *. 1000.0))
                   ra)
          | None -> None)
      | None -> None)

let upload_host_of_url url =
  match Codex_http_client.parse_url url with
  | Some parsed -> Option.value parsed.Codex_http_client.host ~default:"unknown-host"
  | None -> "unknown-host"

let classify_transport_error msg =
  let lower = String.lowercase_ascii msg in
  let contains sub =
    let n = String.length lower and m = String.length sub in
    let rec go i = i + m <= n && (String.sub lower i m = sub || go (i + 1)) in
    go 0
  in
  if contains "timeout" || contains "timed out" then "timeout"
  else if contains "connect" then "connect"
  else if contains "body" then "body"
  else if contains "request" then "request"
  else "other"

let upload_openai_file ~send ~auth_headers ~base_url ~file_name ~file_size_bytes
    ~open_contents ~hosted_upload =
  if file_size_bytes > upload_limit_bytes then
    Error
      (File_too_large
         { file_name; size_bytes = file_size_bytes; limit_bytes = upload_limit_bytes })
  else
    let base = U.trim_end_matches '/' base_url in
    let create_url = base ^ "/files" in
    let create_fields =
      [ ("file_name", J.str file_name);
        ("file_size", J.int64 file_size_bytes);
        ("use_case", J.str use_case) ]
    in
    let create_fields =
      match hosted_upload with
      | Some ctx ->
          create_fields
          @ [ ("codex_connector_id", J.str ctx.connector_id);
              ("codex_action_name", J.str ctx.action_name);
              ("codex_model", J.str ctx.model) ]
          @ (match ctx.thread_id with
             | Some id -> [ ("codex_thread_id", J.str id) ]
             | None -> [])
      | None -> create_fields
    in
    let create_request = J.obj create_fields in
    match
      send
        {
          T.meth = "POST";
          url = create_url;
          headers = auth_headers @ [ ("content-type", "application/json") ];
          body = Some (J.to_string create_request);
        }
    with
    | Error source -> Error (Request { url = create_url; source })
    | Ok create_resp ->
        if create_resp.T.status < 200 || create_resp.T.status >= 300 then
          Error
            (Unexpected_status
               { url = create_url; status = create_resp.T.status; body = create_resp.T.body })
        else
          match J.of_string create_resp.T.body with
          | Error source -> Error (Decode { url = create_url; source })
          | Ok create_j -> (
              match
                (J.get_string "file_id" create_j, J.get_string "upload_url" create_j)
              with
              | None, _ | _, None ->
                  Error (Decode { url = create_url; source = "missing file_id/upload_url" })
              | Some file_id, Some upload_url ->
                  let upload_headers =
                    match J.get "upload_headers" create_j with
                    | Some (J.Obj fields) ->
                        List.filter_map
                          (fun (k, v) ->
                            match v with J.Str s -> Some (k, s) | _ -> None)
                          fields
                    | _ -> []
                  in
                  let pdf_c2pa =
                    Option.value (J.get_bool "pdf_c2pa_reservation" create_j)
                      ~default:false
                  in
                  let upload_host = upload_host_of_url upload_url in
                  let started = Unix.gettimeofday () in
                  let deadline =
                    started +. float_of_int blob_upload_timeout_seconds
                  in
                  let rec blob_attempt attempt =
                    let azure_client_request_id = uuid_v4 () in
                    let elapsed_ms () =
                      int_of_float ((Unix.gettimeofday () -. started) *. 1000.0)
                    in
                    let result =
                      if Unix.gettimeofday () >= deadline then
                        Error
                          (Blob_upload_request
                             {
                               host = upload_host;
                               elapsed_ms = elapsed_ms ();
                               error_kind = "timeout";
                               azure_client_request_id;
                               source = "timeout";
                             })
                      else
                        match open_contents () with
                        | Error msg -> Error (Read_contents msg)
                        | Ok contents -> (
                            let headers =
                              [ ("x-ms-blob-type", "BlockBlob");
                                ("x-ms-client-request-id", azure_client_request_id);
                                ("content-length", Int64.to_string file_size_bytes) ]
                              @ upload_headers
                            in
                            match
                              send
                                {
                                  T.meth = "PUT";
                                  url = upload_url;
                                  headers;
                                  body = Some contents;
                                }
                            with
                            | Error source ->
                                Error
                                  (Blob_upload_request
                                     {
                                       host = upload_host;
                                       elapsed_ms = elapsed_ms ();
                                       error_kind = classify_transport_error source;
                                       azure_client_request_id;
                                       source;
                                     })
                            | Ok resp -> Ok resp)
                    in
                    match result with
                    | Ok resp when resp.T.status >= 200 && resp.T.status < 300 ->
                        Ok ()
                    | Ok resp ->
                        let error =
                          Blob_upload_status
                            {
                              host = upload_host;
                              status = resp.T.status;
                              azure_client_request_id;
                              azure_request_id =
                                Option.value
                                  (header_get resp.T.headers "x-ms-request-id")
                                  ~default:"missing";
                              azure_error_code =
                                Option.value
                                  (header_get resp.T.headers "x-ms-error-code")
                                  ~default:"missing";
                            }
                        in
                        let retryable =
                          List.mem resp.T.status [ 502; 503; 504 ]
                        in
                        let retry_delay_ms =
                          match blob_retry_after_ms resp.T.headers with
                          | Some ms -> ms
                          | None ->
                              Codex_retry.backoff ~base_delay_ms:125L ~attempt:(Int64.of_int attempt)
                        in
                        maybe_retry attempt error retryable retry_delay_ms
                    | Error error ->
                        let retryable =
                          match error with
                          | Blob_upload_request { error_kind; _ } ->
                              List.mem error_kind
                                [ "timeout"; "connect"; "body"; "request" ]
                          | _ -> false
                        in
                        let retry_delay_ms =
                          Codex_retry.backoff ~base_delay_ms:125L ~attempt:(Int64.of_int attempt)
                        in
                        maybe_retry attempt error retryable retry_delay_ms
                  and maybe_retry attempt error retryable retry_delay_ms =
                    let delay_seconds =
                      Int64.to_float retry_delay_ms /. 1000.0
                    in
                    let will_retry =
                      retryable && attempt < max_blob_upload_attempts
                      && delay_seconds < deadline -. Unix.gettimeofday ()
                    in
                    if not will_retry then Error error
                    else begin
                      Unix.sleepf delay_seconds;
                      blob_attempt (attempt + 1)
                    end
                  in
                  match blob_attempt 1 with
                  | Error e -> Error e
                  | Ok () ->
                      let finalize_url =
                        Printf.sprintf "%s/files/%s/uploaded" base file_id
                      in
                      let finalize_request =
                        if pdf_c2pa then
                          J.obj [ ("pdf_c2pa_create_request", create_request) ]
                        else J.obj []
                      in
                      let finalize_started = Unix.gettimeofday () in
                      let rec finalize () =
                        match
                          send
                            {
                              T.meth = "POST";
                              url = finalize_url;
                              headers =
                                auth_headers
                                @ [ ("content-type", "application/json") ];
                              body = Some (J.to_string finalize_request);
                            }
                        with
                        | Error source ->
                            Error (Request { url = finalize_url; source })
                        | Ok resp ->
                            if resp.T.status < 200 || resp.T.status >= 300 then
                              Error
                                (Unexpected_status
                                   {
                                     url = finalize_url;
                                     status = resp.T.status;
                                     body = resp.T.body;
                                   })
                            else
                              match J.of_string resp.T.body with
                              | Error source ->
                                  Error (Decode { url = finalize_url; source })
                              | Ok payload -> (
                                  match J.get_string "status" payload with
                                  | Some "success" -> (
                                      match J.get_string "download_url" payload with
                                      | None ->
                                          Error
                                            (Upload_failed
                                               {
                                                 file_id;
                                                 message = "missing download_url";
                                               })
                                      | Some download_url ->
                                          Ok
                                            {
                                              file_id;
                                              uri = openai_file_uri file_id;
                                              download_url;
                                              file_name =
                                                Option.value
                                                  (J.get_string "file_name" payload)
                                                  ~default:file_name;
                                              file_size_bytes =
                                                Option.value
                                                  (J.get_int64 "file_size_bytes" payload)
                                                  ~default:file_size_bytes;
                                              mime_type =
                                                J.get_string "mime_type" payload;
                                            })
                                  | Some "retry" ->
                                      if
                                        Unix.gettimeofday () -. finalize_started
                                        >= finalize_timeout_seconds
                                      then Error (Upload_not_ready file_id)
                                      else begin
                                        Unix.sleepf finalize_retry_delay_seconds;
                                        finalize ()
                                      end
                                  | _ ->
                                      Error
                                        (Upload_failed
                                           {
                                             file_id;
                                             message =
                                               Option.value
                                                 (J.get_string "error_message" payload)
                                                 ~default:
                                                   "upload finalization returned an error";
                                           }))
                      in
                      finalize ())
