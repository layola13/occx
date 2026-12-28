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
  | Auth of string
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
  | Auth msg -> msg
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

(* Rust u64::from_str: optional leading +, digits only, no
   whitespace, overflow fails. *)
let parse_u64_strict value =
  let digits =
    if value <> "" && value.[0] = '+' then
      String.sub value 1 (String.length value - 1)
    else value
  in
  if
    digits = ""
    || not (String.for_all (fun c -> c >= '0' && c <= '9') digits)
  then None
  else Int64.of_string_opt digits

(* chrono DateTime::parse_from_rfc2822 for the Retry-After
   date arm: "Wed, 21 Oct 2015 07:28:00 GMT" / +0000 forms. *)
let parse_rfc2822_epoch_seconds value =
  let months =
    [
      ("Jan", 1); ("Feb", 2); ("Mar", 3); ("Apr", 4); ("May", 5);
      ("Jun", 6); ("Jul", 7); ("Aug", 8); ("Sep", 9); ("Oct", 10);
      ("Nov", 11); ("Dec", 12);
    ]
  in
  let days_before_month = [| 0; 31; 59; 90; 120; 151; 181; 212; 243; 273; 304; 334 |] in
  let is_leap y = y mod 4 = 0 && (y mod 100 <> 0 || y mod 400 = 0) in
  match String.split_on_char ' ' value with
  | [ _weekday; day; month; year; time; zone ] -> (
      match
        ( int_of_string_opt day,
          List.assoc_opt month months,
          int_of_string_opt year,
          String.split_on_char ':' time )
      with
      | Some day, Some month, Some year, [ hh; mm; ss ] -> (
          match
            (int_of_string_opt hh, int_of_string_opt mm, int_of_string_opt ss)
          with
          | Some hh, Some mm, Some ss
            when day >= 1 && day <= 31 && hh < 24 && mm < 60 && ss <= 60 ->
              let offset_seconds =
                if zone = "GMT" || zone = "UT" || zone = "UTC" || zone = "Z"
                then Some 0
                else if
                  String.length zone = 5
                  && (zone.[0] = '+' || zone.[0] = '-')
                then
                  match
                    ( int_of_string_opt (String.sub zone 1 2),
                      int_of_string_opt (String.sub zone 3 2) )
                  with
                  | Some zh, Some zm ->
                      let v = (zh * 3600) + (zm * 60) in
                      Some (if zone.[0] = '-' then -v else v)
                  | _ -> None
                else None
              in
              (match offset_seconds with
              | None -> None
              | Some offset ->
                  let years = year - 1970 in
                  let leap_days =
                    let rec count y acc =
                      if y >= year then acc
                      else count (y + 1) (if is_leap y then acc + 1 else acc)
                    in
                    if years >= 0 then count 1970 0
                    else
                      let rec count_down y acc =
                        if y >= 1970 then acc
                        else
                          count_down (y + 1)
                            (if is_leap y then acc - 1 else acc)
                      in
                      count_down year 0
                  in
                  let days =
                    (years * 365) + leap_days + days_before_month.(month - 1)
                    + (if month > 2 && is_leap year then 1 else 0)
                    + day - 1
                  in
                  Some
                    (Int64.of_int
                       ((days * 86400) + (hh * 3600) + (mm * 60) + ss
                      - offset)))
          | _ -> None)
      | _ -> None)
  | _ -> None

(* blob_retry_after: x-ms-retry-after-ms u64 first, then
   Retry-After u64 seconds, then RFC2822 date (past = zero). *)
let blob_retry_after_ms_at ~now_epoch_ms headers =
  let text name =
    match header_get headers name with
    | Some v when String.for_all (fun c -> Char.code c < 128) v -> Some v
    | _ -> None
  in
  match Option.bind (text "x-ms-retry-after-ms") parse_u64_strict with
  | Some ms -> Some ms
  | None -> (
      match text "retry-after" with
      | None -> None
      | Some value -> (
          match parse_u64_strict value with
          | Some seconds -> Some (Int64.mul seconds 1000L)
          | None ->
              Option.map
                (fun epoch_s ->
                  let delay = Int64.sub (Int64.mul epoch_s 1000L) now_epoch_ms in
                  if delay < 0L then 0L else delay)
                (parse_rfc2822_epoch_seconds value)))

let blob_retry_after_ms headers =
  blob_retry_after_ms_at
    ~now_epoch_ms:(Int64.of_float (Unix.gettimeofday () *. 1000.0))
    headers

(* CreateFileResponse / DownloadLinkResponse strict serde
   (round 39): typed required/Option fields, duplicate known
   fields fail, upload_headers Option<HashMap<String,String>>
   (map duplicates keep the last), pdf_c2pa_reservation bool
   default, file_size_bytes Option<u64> default. *)
type create_file_response = {
  create_file_id : string;
  create_upload_url : string;
  create_upload_headers : (string * string) list;
  create_pdf_c2pa_reservation : bool;
}

type download_link_response = {
  download_status : string;
  download_url : string option;
  download_file_name : string option;
  download_mime_type : string option;
  download_error_message : string option;
  download_file_size_bytes : int64 option;
}

let strict_fields known = function
  | J.Obj fields ->
      if
        List.exists
          (fun k ->
            List.length (List.filter (fun (n, _) -> n = k) fields) > 1)
          known
      then None
      else Some fields
  | _ -> None

let strict_opt_string fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Str v) -> Ok (Some v)
  | Some _ -> Error ()

let create_file_response_of_json j =
  match
    strict_fields
      [ "file_id"; "upload_url"; "upload_headers"; "pdf_c2pa_reservation" ]
      j
  with
  | None -> Error ()
  | Some fields -> (
      let headers =
        match List.assoc_opt "upload_headers" fields with
        | None | Some J.Null -> Ok []
        | Some (J.Obj entries) ->
            let rec go acc = function
              | [] -> Ok (List.rev acc)
              | (k, J.Str v) :: rest ->
                  go
                    ((k, v)
                    :: List.filter (fun (n, _) -> n <> k) acc)
                    rest
              | _ :: _ -> Error ()
            in
            go [] entries
        | Some _ -> Error ()
      in
      let pdf =
        match List.assoc_opt "pdf_c2pa_reservation" fields with
        | None -> Ok false
        | Some (J.Bool b) -> Ok b
        | Some _ -> Error ()
      in
      match
        ( List.assoc_opt "file_id" fields,
          List.assoc_opt "upload_url" fields,
          headers,
          pdf )
      with
      | Some (J.Str create_file_id), Some (J.Str create_upload_url),
        Ok create_upload_headers, Ok create_pdf_c2pa_reservation ->
          Ok
            {
              create_file_id;
              create_upload_url;
              create_upload_headers;
              create_pdf_c2pa_reservation;
            }
      | _ -> Error ())

let download_link_response_of_json j =
  match
    strict_fields
      [
        "status"; "download_url"; "file_name"; "mime_type"; "error_message";
        "file_size_bytes";
      ]
      j
  with
  | None -> Error ()
  | Some fields -> (
      let size =
        match List.assoc_opt "file_size_bytes" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Num n) -> (
            (* serde_json u64 spelling (round 74): plain decimal
               only, no sign/leading-zero/hex/underscore forms
               Int64.of_string_opt accepts. *)
            let len = String.length n in
            if
              len = 0
              || (len > 1 && n.[0] = '0')
              || not (String.for_all (fun c -> c >= '0' && c <= '9') n)
            then Error ()
            else
              match Int64.of_string_opt n with
              | Some v -> Ok (Some v)
              | None -> Error ())
        | Some _ -> Error ()
      in
      match
        ( List.assoc_opt "status" fields,
          strict_opt_string fields "download_url",
          strict_opt_string fields "file_name",
          strict_opt_string fields "mime_type",
          strict_opt_string fields "error_message",
          size )
      with
      | Some (J.Str download_status), Ok download_url, Ok download_file_name,
        Ok download_mime_type, Ok download_error_message,
        Ok download_file_size_bytes ->
          Ok
            {
              download_status;
              download_url;
              download_file_name;
              download_mime_type;
              download_error_message;
              download_file_size_bytes;
            }
      | _ -> Error ())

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

(* RouteAwareRequestError::without_url: diagnostics keep the
   failure shape but never the signed upload URL (SAS). *)
let without_url ~upload_url source =
  let replace_all haystack needle replacement =
    if needle = "" then haystack
    else
      let n = String.length haystack and m = String.length needle in
      let buf = Buffer.create n in
      let rec go i =
        if i + m <= n && String.sub haystack i m = needle then begin
          Buffer.add_string buf replacement;
          go (i + m)
        end
        else if i < n then begin
          Buffer.add_char buf haystack.[i];
          go (i + 1)
        end
      in
      go 0;
      Buffer.contents buf
  in
  let source = replace_all source upload_url "<redacted>" in
  (* any remaining sig=... query value, whatever URL carried it *)
  let rec strip_sig text =
    let needle = "sig=" in
    let n = String.length text and m = String.length needle in
    let rec find i =
      if i + m > n then None
      else if String.sub text i m = needle then Some i
      else find (i + 1)
    in
    match find 0 with
    | None -> text
    | Some i ->
        let value_start = i + m in
        let rec value_end j =
          if j < n
             && (let c = text.[j] in
                 c <> '&' && c <> ' ' && c <> ')' && c <> '"' && c <> '\'')
          then value_end (j + 1)
          else j
        in
        let j = value_end value_start in
        strip_sig
          (String.sub text 0 value_start ^ "<redacted>"
          ^ String.sub text j (n - j))
  in
  strip_sig source

let upload_openai_file ~send ~auth_headers ~base_url ~file_name ~file_size_bytes
    ~open_contents ~hosted_upload
    ?(blob_timeout_seconds = float_of_int blob_upload_timeout_seconds) () =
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
              match create_file_response_of_json create_j with
              | Error () ->
                  Error
                    (Decode
                       { url = create_url; source = "missing file_id/upload_url" })
              | Ok create_payload ->
                  let file_id = create_payload.create_file_id in
                  let upload_url = create_payload.create_upload_url in
                  let upload_headers = create_payload.create_upload_headers in
                  let pdf_c2pa = create_payload.create_pdf_c2pa_reservation in
                  let upload_host = upload_host_of_url upload_url in
                  let started = Unix.gettimeofday () in
                  let deadline = started +. blob_timeout_seconds in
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
                        | Ok _contents
                          when Unix.gettimeofday () >= deadline ->
                            (* Reopening cannot extend the shared
                               deadline: a stalled reopen times
                               out before another PUT is sent. *)
                            Error
                              (Blob_upload_request
                                 {
                                   host = upload_host;
                                   elapsed_ms = elapsed_ms ();
                                   error_kind = "timeout";
                                   azure_client_request_id;
                                   source = "timeout";
                                 })
                        | Ok contents -> (
                            let headers =
                              List.fold_left
                                (fun acc (k, v) ->
                                  List.filter
                                    (fun (n, _) ->
                                      String.lowercase_ascii n
                                      <> String.lowercase_ascii k)
                                    acc
                                  @ [ (k, v) ])
                                [ ("x-ms-blob-type", "BlockBlob");
                                  ( "x-ms-client-request-id",
                                    azure_client_request_id );
                                  ( "content-length",
                                    Int64.to_string file_size_bytes ) ]
                                upload_headers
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
                                       error_kind =
                                         classify_transport_error source;
                                       azure_client_request_id;
                                       source =
                                         without_url ~upload_url source;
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
                                (match
                                   header_get resp.T.headers "x-ms-request-id"
                                 with
                                | Some v
                                  when v <> ""
                                       && String.for_all
                                            (fun c -> Char.code c < 128)
                                            v ->
                                    v
                                | _ -> "missing");
                              azure_error_code =
                                (match
                                   header_get resp.T.headers "x-ms-error-code"
                                 with
                                | Some v
                                  when String.for_all
                                         (fun c -> Char.code c < 128)
                                         v ->
                                    v
                                | _ -> "missing");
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
                                match download_link_response_of_json payload with
                                | Error () ->
                                    Error
                                      (Decode
                                         {
                                           url = finalize_url;
                                           source = "invalid download link response";
                                         })
                                | Ok payload -> (
                                    match payload.download_status with
                                    | "success" -> (
                                        match payload.download_url with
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
                                                    payload.download_file_name
                                                    ~default:file_name;
                                                file_size_bytes =
                                                  Option.value
                                                    payload
                                                      .download_file_size_bytes
                                                    ~default:file_size_bytes;
                                                mime_type =
                                                  payload.download_mime_type;
                                              })
                                    | "retry" ->
                                        if
                                          Unix.gettimeofday ()
                                          -. finalize_started
                                          >= finalize_timeout_seconds
                                        then Error (Upload_not_ready file_id)
                                        else begin
                                          Unix.sleepf
                                            finalize_retry_delay_seconds;
                                          finalize ()
                                        end
                                    | _ ->
                                        Error
                                          (Upload_failed
                                             {
                                               file_id;
                                               message =
                                                 Option.value
                                                   payload
                                                     .download_error_message
                                                   ~default:
                                                     "upload finalization returned an error";
                                             })))
                      in
                      finalize ())
