(* Completeness deepening round 39 (2026-12-25): codex-api
   files + search + images execution本体, semantic 1:1 at
   52baeae.  Transcribes the executing layer earlier rounds
   left as shaping helpers over supplied state — files.rs
   whole (size limit gate, create request hosted/thread
   shaping, strict CreateFileResponse/DownloadLinkResponse
   serde, blob PUT retry ladder over one 5-minute deadline
   with reopen-per-attempt, azure diagnostics without SAS,
   server-delay vs 125ms backoff, retryable status/transport
   matrix, recovered/failed event arms, finalize poll with
   pdf_c2pa reservation echo, authorized_request timeout and
   auth application, blob_retry_after x-ms/seconds/RFC2822,
   OpenAiFileError Display every arm), search.rs whole
   (search_mcp_resource_action segment ladder, SearchRequest/
   SearchInput untagged, SearchCommands and every operation
   strict serde + skip-serialize, finance/sports/time
   enums, SearchSettings/filters/image-settings/allowed
   callers, ExternalWebAccess untagged bool/mode incl.
   indexed, SearchResponse strict with opaque results),
   images.rs whole (generation/edit request serialize with
   flattened gif output, GifOptions, background/quality
   enums, ImageResponse/ImageData strict serde,
   deserialize_image_metadata byte/depth independence).
   HTTP/clock/uuid/open are host callbacks with the same
   ordering; the production upload executes through
   Codex_files_upload.  Overlap registered only: upload flow
   from Codex_files_upload, image/search shapes from
   Codex_api_endpoints; nothing replaced.  ococ overlap
   unchanged. *)

module J = Codex_json
module F = Codex_files_upload
module AE = Codex_api_endpoints

let registry =
  [
    "files constants limits timeouts";
    "files hosted context shape";
    "files uploaded shape uri";
    "files error display arms";
    "files create response strict";
    "files download link strict";
    "files size limit gate";
    "files create request shaping";
    "files hosted thread shaping";
    "files create status decode arms";
    "files blob retry ladder";
    "files blob deadline shared";
    "files blob reopen per attempt";
    "files blob headers replace";
    "files blob diagnostics missing";
    "files blob retryable matrix";
    "files blob server delay backoff";
    "files blob recovered event";
    "files finalize poll success";
    "files finalize retry timeout";
    "files finalize failed arms";
    "files pdf c2pa reservation echo";
    "files authorized request";
    "files blob retry after arms";
    "search mcp constants action";
    "search mcp settings shape";
    "search request serialize";
    "search input untagged";
    "search commands serde";
    "search query open click find";
    "search screenshot finance";
    "search weather sports time";
    "search response length";
    "search external web access";
    "search settings serde";
    "search location context size";
    "search filters image settings";
    "search allowed callers";
    "search response strict";
    "images generation request";
    "images edit request";
    "images gif options flatten";
    "images background quality";
    "images response strict";
    "images data strict";
    "images metadata bytes bound";
    "images metadata depth bound";
    "images metadata independence";
    "files upload host unknown";
    "files transport error kinds";
    "search commands default empty";
    "search settings default empty";
    "images metadata constants";
    "files finalize missing download url";
  ]

let registry_count = List.length registry

(* ---------- strict serde helpers ---------- *)

let fields_of = function J.Obj fields -> Some fields | _ -> None

let dup_known fields known =
  List.exists
    (fun k -> List.length (List.filter (fun (n, _) -> n = k) fields) > 1)
    known

let opt_string fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Str v) -> Ok (Some v)
  | Some _ -> Error ()

let req_string fields name =
  match List.assoc_opt name fields with
  | Some (J.Str v) -> Ok v
  | _ -> Error ()

(* serde_json u64 spelling: plain decimal, no sign, no leading
   zero unless the value is exactly zero, no hex/underscore/
   exponent/fraction forms OCaml's Int64.of_string_opt accepts.
   Values above i64 max stay rejected by the int64
   representation (registered). *)
let u64_of_spelling n =
  let len = String.length n in
  if
    len = 0
    || (len > 1 && n.[0] = '0')
    || not (String.for_all (fun c -> c >= '0' && c <= '9') n)
  then None
  else Int64.of_string_opt n

let opt_u64 fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Num n) -> (
      match u64_of_spelling n with
      | Some v -> Ok (Some v)
      | None -> Error ())
  | Some _ -> Error ()

let req_u64 fields name =
  match opt_u64 fields name with
  | Ok (Some v) -> Ok v
  | _ -> Error ()

let opt_bool fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Bool b) -> Ok (Some b)
  | Some _ -> Error ()

let opt_string_list fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Arr items) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | J.Str v :: rest -> go (v :: acc) rest
        | _ -> Error ()
      in
      go [] items
  | Some _ -> Error ()

let opt_field fields name value =
  match value with Some v -> fields @ [ (name, v) ] | None -> fields

(* ---------- files.rs ---------- *)

let openai_file_uri_prefix = F.uri_prefix
let openai_file_upload_limit_bytes = F.upload_limit_bytes
let openai_file_request_timeout_seconds = F.request_timeout_seconds
let openai_file_blob_upload_timeout_seconds = F.blob_upload_timeout_seconds
let max_blob_upload_attempts = F.max_blob_upload_attempts
let openai_file_finalize_timeout_seconds = 30
let openai_file_finalize_retry_delay_ms = 250
let openai_file_use_case = F.use_case
let openai_file_uri = F.openai_file_uri

type hosted_file_upload_context = F.hosted_upload_context = {
  thread_id : string option;
  connector_id : string;
  action_name : string;
  model : string;
}

type uploaded_openai_file = F.uploaded_file = {
  file_id : string;
  uri : string;
  download_url : string;
  file_name : string;
  file_size_bytes : int64;
  mime_type : string option;
}

type openai_file_error = F.file_error

let openai_file_error_to_string = F.file_error_to_string
let create_file_response_of_json = F.create_file_response_of_json
let download_link_response_of_json = F.download_link_response_of_json
let blob_retry_after_ms_at = F.blob_retry_after_ms_at
let parse_rfc2822_epoch_seconds = F.parse_rfc2822_epoch_seconds
let upload_host_of_url = F.upload_host_of_url

(* Create request shaping: hosted fields replace the plain
   body; codex_thread_id is inserted last when present. *)
let create_file_request_json ~file_name ~file_size_bytes ~hosted_upload =
  let fields =
    [
      ("file_name", J.str file_name);
      ("file_size", J.int64 file_size_bytes);
      ("use_case", J.str openai_file_use_case);
    ]
  in
  let fields =
    match hosted_upload with
    | Some ctx ->
        fields
        @ [
            ("codex_connector_id", J.str ctx.connector_id);
            ("codex_action_name", J.str ctx.action_name);
            ("codex_model", J.str ctx.model);
          ]
        @ (match ctx.thread_id with
          | Some id -> [ ("codex_thread_id", J.str id) ]
          | None -> [])
    | None -> fields
  in
  J.obj fields

let finalize_request_json ~pdf_c2pa_reservation ~create_request =
  if pdf_c2pa_reservation then
    J.obj [ ("pdf_c2pa_create_request", create_request) ]
  else J.obj []

(* Transport error kind ladder: timeout, connect, body,
   request, other; retryable is the first four. *)
type route_error_kind = Kind_timeout | Kind_connect | Kind_body | Kind_request | Kind_other

let route_error_kind_to_string = function
  | Kind_timeout -> "timeout"
  | Kind_connect -> "connect"
  | Kind_body -> "body"
  | Kind_request -> "request"
  | Kind_other -> "other"

let route_error_retryable = function
  | Kind_timeout | Kind_connect | Kind_body | Kind_request -> true
  | Kind_other -> false

let blob_status_retryable status = List.mem status [ 502; 503; 504 ]

(* codex_client::backoff(125ms, attempt): exponential with
   the shared retry policy shape. *)
let blob_backoff_ms attempt =
  Codex_retry.backoff ~base_delay_ms:125L ~attempt:(Int64.of_int attempt)

type blob_attempt_outcome =
  | Blob_success of { status : int }
  | Blob_status of {
      status : int;
      headers : (string * string) list;
    }
  | Blob_transport of { kind : route_error_kind; source : string }
  | Blob_read_contents of string

type upload_event = {
  event_name : string;
  event_file_id : string;
  event_host : string;
  event_attempt : int;
  event_delay_ms : int64;
  event_status : string option;
  event_error_kind : string;
  event_cloudflare_ray_id : string;
  event_azure_client_request_id : string;
  event_azure_request_id : string;
  event_azure_error_code : string;
}

type upload_host = {
  send_authorized :
    meth:string ->
    url:string ->
    body:J.t ->
    ((int * (string * string) list * string), F.file_error) result;
  put_blob :
    url:string ->
    headers:(string * string) list ->
    contents:string ->
    timeout_seconds:float ->
    blob_attempt_outcome;
  open_contents : unit -> (string, string) result;
  now_seconds : unit -> float;
  sleep_seconds : float -> unit;
  new_uuid : unit -> string;
  record_event : upload_event -> unit;
}

let header_first headers name =
  List.find_map
    (fun (k, v) -> if String.lowercase_ascii k = name then Some v else None)
    headers

let diagnostic_id headers name =
  match header_first headers name with
  | Some v when v <> "" && String.for_all (fun c -> Char.code c < 128) v -> v
  | _ -> "missing"

let diagnostic_code headers name =
  match header_first headers name with
  | Some v when String.for_all (fun c -> Char.code c < 128) v -> v
  | _ -> "missing"

(* upload_openai_file over injected host callbacks with the
   upstream ordering: size gate, create, blob attempts under
   one deadline (open + send + backoff), finalize poll. *)
let upload_openai_file host ~base_url ~file_name ~file_size_bytes
    ~hosted_upload =
  if file_size_bytes > openai_file_upload_limit_bytes then
    Error
      (F.File_too_large
         {
           file_name;
           size_bytes = file_size_bytes;
           limit_bytes = openai_file_upload_limit_bytes;
         })
  else
    let base = Codex_encoding_utilities.trim_end_matches '/' base_url in
    let create_url = base ^ "/files" in
    let create_request =
      create_file_request_json ~file_name ~file_size_bytes ~hosted_upload
    in
    match
      host.send_authorized ~meth:"POST" ~url:create_url ~body:create_request
    with
    | Error e -> Error e
    | Ok (create_status, _headers, create_body) ->
        if create_status < 200 || create_status >= 300 then
          Error
            (F.Unexpected_status
               { url = create_url; status = create_status; body = create_body })
        else
          (match J.of_string create_body with
          | Error source -> Error (F.Decode { url = create_url; source })
          | Ok create_j -> (
              match F.create_file_response_of_json create_j with
              | Error () ->
                  Error
                    (F.Decode
                       {
                         url = create_url;
                         source = "missing file_id/upload_url";
                       })
              | Ok create_payload ->
                  let upload_host =
                    F.upload_host_of_url create_payload.create_upload_url
                  in
                  let started = host.now_seconds () in
                  let deadline =
                    started
                    +. float_of_int openai_file_blob_upload_timeout_seconds
                  in
                  let elapsed_ms () =
                    Int64.of_float ((host.now_seconds () -. started) *. 1000.0)
                  in
                  let rec attempt n retry_delay_ms =
                    let azure_client_request_id = host.new_uuid () in
                    let outcome =
                      if host.now_seconds () >= deadline then
                        Blob_transport
                          { kind = Kind_timeout; source = "timeout" }
                      else
                        match host.open_contents () with
                        | Error msg -> Blob_read_contents msg
                        | Ok contents ->
                            let remaining = deadline -. host.now_seconds () in
                            if remaining <= 0.0 then
                              Blob_transport
                                { kind = Kind_timeout; source = "timeout" }
                            else
                              let headers =
                                List.fold_left
                                  (fun acc (k, v) ->
                                    List.filter
                                      (fun (name, _) ->
                                        String.lowercase_ascii name
                                        <> String.lowercase_ascii k)
                                      acc
                                    @ [ (k, v) ])
                                  [
                                    ("x-ms-blob-type", "BlockBlob");
                                    ( "x-ms-client-request-id",
                                      azure_client_request_id );
                                    ( "content-length",
                                      Int64.to_string file_size_bytes );
                                  ]
                                  create_payload.create_upload_headers
                              in
                              host.put_blob
                                ~url:create_payload.create_upload_url ~headers
                                ~contents ~timeout_seconds:remaining
                    in
                    match outcome with
                    | Blob_success { status } ->
                        if n > 1 then
                          host.record_event
                            {
                              event_name =
                                "codex.openai_file_blob_upload_recovered";
                              event_file_id = create_payload.create_file_id;
                              event_host = upload_host;
                              event_attempt = n;
                              event_delay_ms = retry_delay_ms;
                              event_status = Some (string_of_int status);
                              event_error_kind = "http_status";
                              event_cloudflare_ray_id = "missing";
                              event_azure_client_request_id =
                                azure_client_request_id;
                              event_azure_request_id = "missing";
                              event_azure_error_code = "missing";
                            };
                        Ok ()
                    | _ ->
                        let status, headers, error, retryable, error_kind,
                            server_delay =
                          match outcome with
                          | Blob_status { status; headers } ->
                              ( Some status,
                                headers,
                                F.Blob_upload_status
                                  {
                                    host = upload_host;
                                    status;
                                    azure_client_request_id;
                                    azure_request_id =
                                      diagnostic_id headers "x-ms-request-id";
                                    azure_error_code =
                                      diagnostic_code headers "x-ms-error-code";
                                  },
                                blob_status_retryable status,
                                "http_status",
                                F.blob_retry_after_ms_at
                                  ~now_epoch_ms:
                                    (Int64.of_float
                                       (host.now_seconds () *. 1000.0))
                                  headers )
                          | Blob_transport { kind; source } ->
                              ( None,
                                [],
                                F.Blob_upload_request
                                  {
                                    host = upload_host;
                                    elapsed_ms =
                                      Int64.to_int (elapsed_ms ());
                                    error_kind =
                                      route_error_kind_to_string kind;
                                    azure_client_request_id;
                                    source;
                                  },
                                route_error_retryable kind,
                                route_error_kind_to_string kind,
                                None )
                          | Blob_read_contents msg ->
                              ( None,
                                [],
                                F.Read_contents msg,
                                false,
                                "read",
                                None )
                          | Blob_success _ -> assert false
                        in
                        let delay_ms =
                          match server_delay with
                          | Some ms -> ms
                          | None -> blob_backoff_ms n
                        in
                        let will_retry =
                          retryable && n < max_blob_upload_attempts
                          && Int64.to_float delay_ms /. 1000.0
                             < deadline -. host.now_seconds ()
                        in
                        host.record_event
                          {
                            event_name =
                              (if will_retry then
                                 "codex.openai_file_blob_upload_retry"
                               else "codex.openai_file_blob_upload_failed");
                            event_file_id = create_payload.create_file_id;
                            event_host = upload_host;
                            event_attempt = n;
                            event_delay_ms =
                              (if will_retry then delay_ms else 0L);
                            event_status =
                              Option.map string_of_int status;
                            event_error_kind = error_kind;
                            event_cloudflare_ray_id =
                              diagnostic_id headers "cf-ray";
                            event_azure_client_request_id =
                              azure_client_request_id;
                            event_azure_request_id =
                              diagnostic_id headers "x-ms-request-id";
                            event_azure_error_code =
                              diagnostic_code headers "x-ms-error-code";
                          };
                        if not will_retry then Error error
                        else begin
                          host.sleep_seconds
                            (Int64.to_float delay_ms /. 1000.0);
                          attempt (n + 1) delay_ms
                        end
                  in
                  (match attempt 1 0L with
                  | Error e -> Error e
                  | Ok () ->
                      let finalize_url =
                        Printf.sprintf "%s/files/%s/uploaded" base
                          create_payload.create_file_id
                      in
                      let finalize_request =
                        finalize_request_json
                          ~pdf_c2pa_reservation:
                            create_payload.create_pdf_c2pa_reservation
                          ~create_request
                      in
                      let finalize_started = host.now_seconds () in
                      let rec finalize () =
                        match
                          host.send_authorized ~meth:"POST"
                            ~url:finalize_url ~body:finalize_request
                        with
                        | Error e -> Error e
                        | Ok (status, _headers, body) ->
                            if status < 200 || status >= 300 then
                              Error
                                (F.Unexpected_status
                                   { url = finalize_url; status; body })
                            else
                              (match J.of_string body with
                              | Error source ->
                                  Error
                                    (F.Decode { url = finalize_url; source })
                              | Ok payload -> (
                                  match
                                    F.download_link_response_of_json payload
                                  with
                                  | Error () ->
                                      Error
                                        (F.Decode
                                           {
                                             url = finalize_url;
                                             source =
                                               "invalid download link response";
                                           })
                                  | Ok payload -> (
                                      match payload.download_status with
                                      | "success" -> (
                                          match payload.download_url with
                                          | None ->
                                              Error
                                                (F.Upload_failed
                                                   {
                                                     file_id =
                                                       create_payload
                                                         .create_file_id;
                                                     message =
                                                       "missing download_url";
                                                   })
                                          | Some download_url ->
                                              Ok
                                                {
                                                  file_id =
                                                    create_payload
                                                      .create_file_id;
                                                  uri =
                                                    openai_file_uri
                                                      create_payload
                                                        .create_file_id;
                                                  download_url;
                                                  file_name =
                                                    Option.value
                                                      payload
                                                        .download_file_name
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
                                            host.now_seconds ()
                                            -. finalize_started
                                            >= float_of_int
                                                 openai_file_finalize_timeout_seconds
                                          then
                                            Error
                                              (F.Upload_not_ready
                                                 create_payload.create_file_id)
                                          else begin
                                            host.sleep_seconds 0.250;
                                            finalize ()
                                          end
                                      | _ ->
                                          Error
                                            (F.Upload_failed
                                               {
                                                 file_id =
                                                   create_payload.create_file_id;
                                                 message =
                                                   Option.value
                                                     payload
                                                       .download_error_message
                                                     ~default:
                                                       "upload finalization returned an error";
                                               }))))
                      in
                      finalize ())))

(* authorized_request: auth headers applied to an empty map,
   60s timeout, method/url bound. *)
let authorized_request_plan ~apply_auth ~meth ~url =
  match apply_auth [] with
  | Error e -> Error (F.Auth e)
  | Ok headers ->
      Ok
        ( meth,
          url,
          openai_file_request_timeout_seconds,
          headers )

(* ---------- search.rs ---------- *)

let search_mcp_connector_id = AE.search_mcp_connector_id
let search_mcp_context_key = AE.search_mcp_context_key

(* trim_matches('/') then exactly three segments with a
   non-empty target and action. *)
let search_mcp_resource_action uri =
  let n = String.length uri in
  let rec first i = if i < n && uri.[i] = '/' then first (i + 1) else i in
  let rec last i = if i > 0 && uri.[i - 1] = '/' then last (i - 1) else i in
  let start = first 0 and stop = last n in
  if stop <= start then None
  else
    match
      String.split_on_char '/' (String.sub uri start (stop - start))
    with
    | [ connector; target; action ]
      when connector = search_mcp_connector_id && target <> "" && action <> ""
      ->
        Some action
    | _ -> None

type search_mcp_settings = {
  allowed_domains : string list option;
  ephemeral : bool;
}

type search_query = {
  q : string;
  recency : int64 option;
  domains : string list option;
}

type open_operation = { open_ref_id : string; lineno : int64 option }
type click_operation = { click_ref_id : string; click_id : int64 }
type find_operation = { find_ref_id : string; pattern : string }
type screenshot_operation = { shot_ref_id : string; pageno : int64 }

type finance_asset_type = Equity | Fund | Crypto | Index

let finance_asset_type_to_string = function
  | Equity -> "equity"
  | Fund -> "fund"
  | Crypto -> "crypto"
  | Index -> "index"

let finance_asset_type_of_string = function
  | "equity" -> Some Equity
  | "fund" -> Some Fund
  | "crypto" -> Some Crypto
  | "index" -> Some Index
  | _ -> None

type finance_operation = {
  ticker : string;
  finance_type : finance_asset_type;
  market : string option;
}

type weather_operation = {
  location : string;
  weather_start : string option;
  duration : int64 option;
}

type sports_tool_name = Sports_tool
type sports_function = Schedule | Standings

type sports_league =
  | Nba
  | Wnba
  | Nfl
  | Nhl
  | Mlb
  | Epl
  | Ncaamb
  | Ncaawb
  | Ipl

let sports_league_to_string = function
  | Nba -> "nba"
  | Wnba -> "wnba"
  | Nfl -> "nfl"
  | Nhl -> "nhl"
  | Mlb -> "mlb"
  | Epl -> "epl"
  | Ncaamb -> "ncaamb"
  | Ncaawb -> "ncaawb"
  | Ipl -> "ipl"

let sports_league_of_string = function
  | "nba" -> Some Nba
  | "wnba" -> Some Wnba
  | "nfl" -> Some Nfl
  | "nhl" -> Some Nhl
  | "mlb" -> Some Mlb
  | "epl" -> Some Epl
  | "ncaamb" -> Some Ncaamb
  | "ncaawb" -> Some Ncaawb
  | "ipl" -> Some Ipl
  | _ -> None

type sports_operation = {
  tool : sports_tool_name option;
  sports_fn : sports_function;
  league : sports_league;
  team : string option;
  opponent : string option;
  date_from : string option;
  date_to : string option;
  num_games : int64 option;
  locale : string option;
}

type time_operation = { utc_offset : string }
type search_response_length = Short | Medium_length | Long

let search_response_length_to_string = function
  | Short -> "short"
  | Medium_length -> "medium"
  | Long -> "long"

type search_commands = {
  search_query : search_query list option;
  literature_search_query : search_query list option;
  image_query : search_query list option;
  open_ops : open_operation list option;
  click_ops : click_operation list option;
  find_ops : find_operation list option;
  screenshot_ops : screenshot_operation list option;
  finance_ops : finance_operation list option;
  weather_ops : weather_operation list option;
  sports_ops : sports_operation list option;
  time_ops : time_operation list option;
  response_length : search_response_length option;
}

let default_search_commands =
  {
    search_query = None;
    literature_search_query = None;
    image_query = None;
    open_ops = None;
    click_ops = None;
    find_ops = None;
    screenshot_ops = None;
    finance_ops = None;
    weather_ops = None;
    sports_ops = None;
    time_ops = None;
    response_length = None;
  }

let search_query_to_json q =
  let fields = [ ("q", J.str q.q) ] in
  let fields = opt_field fields "recency" (Option.map J.int64 q.recency) in
  let fields =
    opt_field fields "domains"
      (Option.map (fun ds -> J.arr (List.map J.str ds)) q.domains)
  in
  J.obj fields

let search_query_of_json j =
  match fields_of j with
  | None -> Error ()
  | Some fields ->
      if dup_known fields [ "q"; "recency"; "domains" ] then Error ()
      else
        (match
           ( req_string fields "q",
             opt_u64 fields "recency",
             opt_string_list fields "domains" )
         with
        | Ok q, Ok recency, Ok domains -> Ok { q; recency; domains }
        | _ -> Error ())

let list_of decode = function
  | J.Arr items ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest -> (
            match decode item with
            | Ok v -> go (v :: acc) rest
            | Error () -> Error ())
      in
      go [] items
  | _ -> Error ()

let opt_list_of fields name decode =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some v -> (
      match list_of decode v with
      | Ok items -> Ok (Some items)
      | Error () -> Error ())

let open_operation_of_json j =
  match fields_of j with
  | Some fields when not (dup_known fields [ "ref_id"; "lineno" ]) -> (
      match (req_string fields "ref_id", opt_u64 fields "lineno") with
      | Ok open_ref_id, Ok lineno -> Ok { open_ref_id; lineno }
      | _ -> Error ())
  | _ -> Error ()

let click_operation_of_json j =
  match fields_of j with
  | Some fields when not (dup_known fields [ "ref_id"; "id" ]) -> (
      match (req_string fields "ref_id", req_u64 fields "id") with
      | Ok click_ref_id, Ok click_id -> Ok { click_ref_id; click_id }
      | _ -> Error ())
  | _ -> Error ()

let find_operation_of_json j =
  match fields_of j with
  | Some fields when not (dup_known fields [ "ref_id"; "pattern" ]) -> (
      match (req_string fields "ref_id", req_string fields "pattern") with
      | Ok find_ref_id, Ok pattern -> Ok { find_ref_id; pattern }
      | _ -> Error ())
  | _ -> Error ()

let screenshot_operation_of_json j =
  match fields_of j with
  | Some fields when not (dup_known fields [ "ref_id"; "pageno" ]) -> (
      match (req_string fields "ref_id", req_u64 fields "pageno") with
      | Ok shot_ref_id, Ok pageno -> Ok { shot_ref_id; pageno }
      | _ -> Error ())
  | _ -> Error ()

let finance_operation_of_json j =
  match fields_of j with
  | Some fields when not (dup_known fields [ "ticker"; "type"; "market" ]) -> (
      match
        ( req_string fields "ticker",
          req_string fields "type",
          opt_string fields "market" )
      with
      | Ok ticker, Ok type_name, Ok market -> (
          match finance_asset_type_of_string type_name with
          | Some finance_type -> Ok { ticker; finance_type; market }
          | None -> Error ())
      | _ -> Error ())
  | _ -> Error ()

let weather_operation_of_json j =
  match fields_of j with
  | Some fields
    when not (dup_known fields [ "location"; "start"; "duration" ]) -> (
      match
        ( req_string fields "location",
          opt_string fields "start",
          opt_u64 fields "duration" )
      with
      | Ok location, Ok weather_start, Ok duration ->
          Ok { location; weather_start; duration }
      | _ -> Error ())
  | _ -> Error ()

let sports_operation_of_json j =
  match fields_of j with
  | Some fields
    when not
           (dup_known fields
              [
                "tool"; "fn"; "league"; "team"; "opponent"; "date_from";
                "date_to"; "num_games"; "locale";
              ]) -> (
      let tool =
        match List.assoc_opt "tool" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Str "sports") -> Ok (Some Sports_tool)
        | Some _ -> Error ()
      in
      let sports_fn =
        match List.assoc_opt "fn" fields with
        | Some (J.Str "schedule") -> Ok Schedule
        | Some (J.Str "standings") -> Ok Standings
        | _ -> Error ()
      in
      let league =
        match List.assoc_opt "league" fields with
        | Some (J.Str name) -> (
            match sports_league_of_string name with
            | Some league -> Ok league
            | None -> Error ())
        | _ -> Error ()
      in
      match
        ( tool,
          sports_fn,
          league,
          opt_string fields "team",
          opt_string fields "opponent",
          opt_string fields "date_from",
          opt_string fields "date_to",
          opt_u64 fields "num_games",
          opt_string fields "locale" )
      with
      | Ok tool, Ok sports_fn, Ok league, Ok team, Ok opponent, Ok date_from,
        Ok date_to, Ok num_games, Ok locale ->
          Ok
            {
              tool;
              sports_fn;
              league;
              team;
              opponent;
              date_from;
              date_to;
              num_games;
              locale;
            }
      | _ -> Error ())
  | _ -> Error ()

let time_operation_of_json j =
  match fields_of j with
  | Some fields when not (dup_known fields [ "utc_offset" ]) -> (
      match req_string fields "utc_offset" with
      | Ok utc_offset -> Ok { utc_offset }
      | Error () -> Error ())
  | _ -> Error ()

let search_commands_of_json j =
  match fields_of j with
  | None -> Error ()
  | Some fields ->
      let known =
        [
          "search_query"; "literature_search_query"; "image_query"; "open";
          "click"; "find"; "screenshot"; "finance"; "weather"; "sports";
          "time"; "response_length";
        ]
      in
      if dup_known fields known then Error ()
      else
        let response_length =
          match List.assoc_opt "response_length" fields with
          | None | Some J.Null -> Ok None
          | Some (J.Str "short") -> Ok (Some Short)
          | Some (J.Str "medium") -> Ok (Some Medium_length)
          | Some (J.Str "long") -> Ok (Some Long)
          | Some _ -> Error ()
        in
        (match
           ( opt_list_of fields "search_query" search_query_of_json,
             opt_list_of fields "literature_search_query" search_query_of_json,
             opt_list_of fields "image_query" search_query_of_json,
             opt_list_of fields "open" open_operation_of_json,
             opt_list_of fields "click" click_operation_of_json,
             opt_list_of fields "find" find_operation_of_json,
             opt_list_of fields "screenshot" screenshot_operation_of_json,
             opt_list_of fields "finance" finance_operation_of_json,
             opt_list_of fields "weather" weather_operation_of_json,
             opt_list_of fields "sports" sports_operation_of_json,
             opt_list_of fields "time" time_operation_of_json,
             response_length )
         with
        | Ok search_query, Ok literature_search_query, Ok image_query,
          Ok open_ops, Ok click_ops, Ok find_ops, Ok screenshot_ops,
          Ok finance_ops, Ok weather_ops, Ok sports_ops, Ok time_ops,
          Ok response_length ->
            Ok
              {
                search_query;
                literature_search_query;
                image_query;
                open_ops;
                click_ops;
                find_ops;
                screenshot_ops;
                finance_ops;
                weather_ops;
                sports_ops;
                time_ops;
                response_length;
              }
        | _ -> Error ())

let search_commands_to_json c =
  let queries name value fields =
    opt_field fields name
      (Option.map (fun qs -> J.arr (List.map search_query_to_json qs)) value)
  in
  let fields = [] in
  let fields = queries "search_query" c.search_query fields in
  let fields =
    queries "literature_search_query" c.literature_search_query fields
  in
  let fields = queries "image_query" c.image_query fields in
  let fields =
    opt_field fields "open"
      (Option.map
         (fun ops ->
           J.arr
             (List.map
                (fun o ->
                  let f = [ ("ref_id", J.str o.open_ref_id) ] in
                  J.obj (opt_field f "lineno" (Option.map J.int64 o.lineno)))
                ops))
         c.open_ops)
  in
  let fields =
    opt_field fields "click"
      (Option.map
         (fun ops ->
           J.arr
             (List.map
                (fun o ->
                  J.obj
                    [
                      ("ref_id", J.str o.click_ref_id);
                      ("id", J.int64 o.click_id);
                    ])
                ops))
         c.click_ops)
  in
  let fields =
    opt_field fields "find"
      (Option.map
         (fun ops ->
           J.arr
             (List.map
                (fun o ->
                  J.obj
                    [
                      ("ref_id", J.str o.find_ref_id);
                      ("pattern", J.str o.pattern);
                    ])
                ops))
         c.find_ops)
  in
  let fields =
    opt_field fields "screenshot"
      (Option.map
         (fun ops ->
           J.arr
             (List.map
                (fun o ->
                  J.obj
                    [
                      ("ref_id", J.str o.shot_ref_id);
                      ("pageno", J.int64 o.pageno);
                    ])
                ops))
         c.screenshot_ops)
  in
  let fields =
    opt_field fields "finance"
      (Option.map
         (fun ops ->
           J.arr
             (List.map
                (fun o ->
                  let f =
                    [
                      ("ticker", J.str o.ticker);
                      ("type", J.str (finance_asset_type_to_string o.finance_type));
                    ]
                  in
                  J.obj (opt_field f "market" (Option.map J.str o.market)))
                ops))
         c.finance_ops)
  in
  let fields =
    opt_field fields "weather"
      (Option.map
         (fun ops ->
           J.arr
             (List.map
                (fun o ->
                  let f = [ ("location", J.str o.location) ] in
                  let f =
                    opt_field f "start" (Option.map J.str o.weather_start)
                  in
                  J.obj (opt_field f "duration" (Option.map J.int64 o.duration)))
                ops))
         c.weather_ops)
  in
  let fields =
    opt_field fields "sports"
      (Option.map
         (fun ops ->
           J.arr
             (List.map
                (fun o ->
                  let f = [] in
                  let f =
                    opt_field f "tool"
                      (Option.map (fun Sports_tool -> J.str "sports") o.tool)
                  in
                  let f =
                    f
                    @ [
                        ( "fn",
                          J.str
                            (match o.sports_fn with
                            | Schedule -> "schedule"
                            | Standings -> "standings") );
                        ("league", J.str (sports_league_to_string o.league));
                      ]
                  in
                  let f = opt_field f "team" (Option.map J.str o.team) in
                  let f =
                    opt_field f "opponent" (Option.map J.str o.opponent)
                  in
                  let f =
                    opt_field f "date_from" (Option.map J.str o.date_from)
                  in
                  let f =
                    opt_field f "date_to" (Option.map J.str o.date_to)
                  in
                  let f =
                    opt_field f "num_games" (Option.map J.int64 o.num_games)
                  in
                  J.obj (opt_field f "locale" (Option.map J.str o.locale)))
                ops))
         c.sports_ops)
  in
  let fields =
    opt_field fields "time"
      (Option.map
         (fun ops ->
           J.arr
             (List.map
                (fun o -> J.obj [ ("utc_offset", J.str o.utc_offset) ])
                ops))
         c.time_ops)
  in
  let fields =
    opt_field fields "response_length"
      (Option.map
         (fun v -> J.str (search_response_length_to_string v))
         c.response_length)
  in
  J.obj fields

type external_web_access_mode = Access_cached | Access_indexed | Access_live

let external_web_access_mode_to_string = function
  | Access_cached -> "cached"
  | Access_indexed -> "indexed"
  | Access_live -> "live"

type external_web_access =
  | Access_boolean of bool
  | Access_mode of external_web_access_mode

let external_web_access_to_json = function
  | Access_boolean b -> J.bool b
  | Access_mode mode -> J.str (external_web_access_mode_to_string mode)

let external_web_access_of_json = function
  | J.Bool b -> Ok (Access_boolean b)
  | J.Str "cached" -> Ok (Access_mode Access_cached)
  | J.Str "indexed" -> Ok (Access_mode Access_indexed)
  | J.Str "live" -> Ok (Access_mode Access_live)
  | _ -> Error ()

type approximate_location = {
  country : string option;
  region : string option;
  city : string option;
  timezone : string option;
}

type search_context_size = Context_low | Context_medium | Context_high

let search_context_size_to_string = function
  | Context_low -> "low"
  | Context_medium -> "medium"
  | Context_high -> "high"

type search_filters = {
  allowed_domains : string list option;
  blocked_domains : string list option;
}

let default_search_filters = { allowed_domains = None; blocked_domains = None }

type search_image_settings = {
  max_results : int64 option;
  caption : bool option;
}

let default_search_image_settings = { max_results = None; caption = None }

type allowed_caller = Caller_direct | Caller_shell | Caller_code_interpreter

let allowed_caller_to_string = function
  | Caller_direct -> "direct"
  | Caller_shell -> "shell"
  | Caller_code_interpreter -> "code_interpreter"

type search_settings = {
  user_location : approximate_location option;
  search_context_size : search_context_size option;
  filters : search_filters option;
  image_settings : search_image_settings option;
  allowed_callers : allowed_caller list option;
  external_web_access : external_web_access option;
}

let default_search_settings =
  {
    user_location = None;
    search_context_size = None;
    filters = None;
    image_settings = None;
    allowed_callers = None;
    external_web_access = None;
  }

let approximate_location_of_json j =
  match fields_of j with
  | Some fields
    when not
           (dup_known fields
              [ "type"; "country"; "region"; "city"; "timezone" ]) -> (
      match
        ( List.assoc_opt "type" fields,
          opt_string fields "country",
          opt_string fields "region",
          opt_string fields "city",
          opt_string fields "timezone" )
      with
      | Some (J.Str "approximate"), Ok country, Ok region, Ok city,
        Ok timezone ->
          Ok { country; region; city; timezone }
      | _ -> Error ())
  | _ -> Error ()

let search_filters_of_json j =
  match fields_of j with
  | Some fields
    when not (dup_known fields [ "allowed_domains"; "blocked_domains" ]) -> (
      match
        ( opt_string_list fields "allowed_domains",
          opt_string_list fields "blocked_domains" )
      with
      | Ok allowed_domains, Ok blocked_domains ->
          Ok { allowed_domains; blocked_domains }
      | _ -> Error ())
  | _ -> Error ()

let search_image_settings_of_json j =
  match fields_of j with
  | Some fields when not (dup_known fields [ "max_results"; "caption" ]) -> (
      match (opt_u64 fields "max_results", opt_bool fields "caption") with
      | Ok max_results, Ok caption -> Ok { max_results; caption }
      | _ -> Error ())
  | _ -> Error ()

let search_settings_of_json j =
  match fields_of j with
  | None -> Error ()
  | Some fields ->
      let known =
        [
          "user_location"; "search_context_size"; "filters";
          "image_settings"; "allowed_callers"; "external_web_access";
        ]
      in
      if dup_known fields known then Error ()
      else
        let opt_decode name decode =
          match List.assoc_opt name fields with
          | None | Some J.Null -> Ok None
          | Some v -> (
              match decode v with
              | Ok decoded -> Ok (Some decoded)
              | Error () -> Error ())
        in
        let context_size =
          match List.assoc_opt "search_context_size" fields with
          | None | Some J.Null -> Ok None
          | Some (J.Str "low") -> Ok (Some Context_low)
          | Some (J.Str "medium") -> Ok (Some Context_medium)
          | Some (J.Str "high") -> Ok (Some Context_high)
          | Some _ -> Error ()
        in
        let callers =
          opt_decode "allowed_callers" (fun v ->
              match v with
              | J.Arr items ->
                  let rec go acc = function
                    | [] -> Ok (List.rev acc)
                    | J.Str "direct" :: rest -> go (Caller_direct :: acc) rest
                    | J.Str "shell" :: rest -> go (Caller_shell :: acc) rest
                    | J.Str "code_interpreter" :: rest ->
                        go (Caller_code_interpreter :: acc) rest
                    | _ -> Error ()
                  in
                  go [] items
              | _ -> Error ())
        in
        (match
           ( opt_decode "user_location" approximate_location_of_json,
             context_size,
             opt_decode "filters" search_filters_of_json,
             opt_decode "image_settings" search_image_settings_of_json,
             callers,
             opt_decode "external_web_access" external_web_access_of_json )
         with
        | Ok user_location, Ok search_context_size, Ok filters,
          Ok image_settings, Ok allowed_callers, Ok external_web_access ->
            Ok
              {
                user_location;
                search_context_size;
                filters;
                image_settings;
                allowed_callers;
                external_web_access;
              }
        | _ -> Error ())

let search_settings_to_json s =
  let fields = [] in
  let fields =
    opt_field fields "user_location"
      (Option.map
         (fun loc ->
           let f = [ ("type", J.str "approximate") ] in
           let f = opt_field f "country" (Option.map J.str loc.country) in
           let f = opt_field f "region" (Option.map J.str loc.region) in
           let f = opt_field f "city" (Option.map J.str loc.city) in
           J.obj (opt_field f "timezone" (Option.map J.str loc.timezone)))
         s.user_location)
  in
  let fields =
    opt_field fields "search_context_size"
      (Option.map
         (fun v -> J.str (search_context_size_to_string v))
         s.search_context_size)
  in
  let fields =
    opt_field fields "filters"
      (Option.map
         (fun f ->
           let fields = [] in
           let fields =
             opt_field fields "allowed_domains"
               (Option.map (fun ds -> J.arr (List.map J.str ds)) f.allowed_domains)
           in
           J.obj
             (opt_field fields "blocked_domains"
                (Option.map (fun ds -> J.arr (List.map J.str ds))
                   f.blocked_domains)))
         s.filters)
  in
  let fields =
    opt_field fields "image_settings"
      (Option.map
         (fun f ->
           let fields = [] in
           let fields =
             opt_field fields "max_results" (Option.map J.int64 f.max_results)
           in
           J.obj (opt_field fields "caption" (Option.map J.bool f.caption)))
         s.image_settings)
  in
  let fields =
    opt_field fields "allowed_callers"
      (Option.map
         (fun callers ->
           J.arr (List.map (fun c -> J.str (allowed_caller_to_string c)) callers))
         s.allowed_callers)
  in
  let fields =
    opt_field fields "external_web_access"
      (Option.map external_web_access_to_json s.external_web_access)
  in
  J.obj fields

type search_input = Input_text of string | Input_items of J.t list

let search_input_to_json = function
  | Input_text text -> J.str text
  | Input_items items -> J.arr items

type search_request = {
  search_id : string;
  search_model : string;
  search_reasoning : J.t option;
  search_input : search_input option;
  search_commands : search_commands option;
  search_settings : search_settings option;
  max_output_tokens : int64 option;
}

let search_request_to_json r =
  let fields =
    [ ("id", J.str r.search_id); ("model", J.str r.search_model) ]
  in
  let fields = opt_field fields "reasoning" r.search_reasoning in
  let fields =
    opt_field fields "input" (Option.map search_input_to_json r.search_input)
  in
  let fields =
    opt_field fields "commands"
      (Option.map search_commands_to_json r.search_commands)
  in
  let fields =
    opt_field fields "settings"
      (Option.map search_settings_to_json r.search_settings)
  in
  let fields =
    opt_field fields "max_output_tokens"
      (Option.map J.int64 r.max_output_tokens)
  in
  J.obj fields

type search_response = {
  encrypted_output : string option;
  output : string;
  results : J.t list option;
}

(* SearchResponse strict: encrypted_output Option<String>
   (serde derive defaults a missing Option to None, round 74),
   output String, results Option<Vec<Value>> default opaque. *)
let search_response_of_json j =
  match fields_of j with
  | Some fields
    when not (dup_known fields [ "encrypted_output"; "output"; "results" ]) ->
      let encrypted =
        match List.assoc_opt "encrypted_output" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Str v) -> Ok (Some v)
        | _ -> Error ()
      in
      let results =
        match List.assoc_opt "results" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Arr items) -> Ok (Some items)
        | Some _ -> Error ()
      in
      (match (encrypted, req_string fields "output", results) with
      | Ok encrypted_output, Ok output, Ok results ->
          Ok { encrypted_output; output; results }
      | _ -> Error ())
  | _ -> Error ()

(* ---------- images.rs ---------- *)

let max_image_metadata_bytes = AE.max_image_metadata_bytes
let max_image_metadata_depth = AE.max_image_metadata_depth

type gif_options = AE.gif_options = {
  frame_count : int option;
  frame_duration_ms : int option;
}

type image_output = Output_gif of gif_options
type image_background = AE.image_background
type image_quality = AE.image_quality

let image_background_to_string = AE.image_background_to_string
let image_quality_to_string = AE.image_quality_to_string

type image_generation_request = {
  prompt : string;
  output : image_output option;
  background : image_background option;
  model : string;
  n : int64 option;
  quality : image_quality option;
  size : string option;
}

type image_edit_request = {
  images : J.t list;
  edit_prompt : string;
  edit_output : image_output option;
  edit_background : image_background option;
  edit_model : string;
  edit_n : int64 option;
  edit_quality : image_quality option;
  edit_size : string option;
}

(* Flattened ImageOutput: output_format plus gif controls as
   sibling fields, in declaration position. *)
let image_output_fields = function
  | None -> []
  | Some (Output_gif gif) ->
      let fields = [ ("output_format", J.str "gif") ] in
      let fields =
        opt_field fields "frame_count" (Option.map J.int gif.frame_count)
      in
      opt_field fields "frame_duration_ms"
        (Option.map J.int gif.frame_duration_ms)

let image_generation_request_to_json r =
  let fields = [ ("prompt", J.str r.prompt) ] @ image_output_fields r.output in
  let fields =
    opt_field fields "background"
      (Option.map (fun b -> J.str (image_background_to_string b)) r.background)
  in
  let fields = fields @ [ ("model", J.str r.model) ] in
  let fields = opt_field fields "n" (Option.map J.int64 r.n) in
  let fields =
    opt_field fields "quality"
      (Option.map (fun q -> J.str (image_quality_to_string q)) r.quality)
  in
  let fields = opt_field fields "size" (Option.map J.str r.size) in
  J.obj fields

let image_edit_request_to_json r =
  let fields =
    [ ("images", J.arr r.images); ("prompt", J.str r.edit_prompt) ]
    @ image_output_fields r.edit_output
  in
  let fields =
    opt_field fields "background"
      (Option.map
         (fun b -> J.str (image_background_to_string b))
         r.edit_background)
  in
  let fields = fields @ [ ("model", J.str r.edit_model) ] in
  let fields = opt_field fields "n" (Option.map J.int64 r.edit_n) in
  let fields =
    opt_field fields "quality"
      (Option.map (fun q -> J.str (image_quality_to_string q)) r.edit_quality)
  in
  let fields = opt_field fields "size" (Option.map J.str r.edit_size) in
  J.obj fields

type image_data = AE.image_data = {
  b64_json : string;
  generation_id : string option;
  image_metadata : (string * J.t) list;
}

type image_response = AE.image_response = {
  created : int64;
  data : image_data list;
  background : image_background option;
  size : string option;
}

let image_response_of_json = AE.image_response_of_json
let image_metadata_of_raw = AE.image_metadata_of_raw
let fits_image_metadata_depth = AE.fits_image_metadata_depth

(* GifOptions Deserialize (images.rs, round 74): frame_count /
   frame_duration_ms Option<u32>; a missing Option defaults to
   None under serde derive, null is None, duplicate known
   fields fail, unknown fields are ignored, and the u32 range
   plus plain-decimal spelling are enforced (the schemars
   2-16 / 20-2000 ranges are schema hints, not decode gates). *)
let gif_options_of_json j =
  match fields_of j with
  | Some fields
    when not (dup_known fields [ "frame_count"; "frame_duration_ms" ]) ->
      let opt_u32 name =
        match List.assoc_opt name fields with
        | None | Some J.Null -> Ok None
        | Some (J.Num n) -> (
            match u64_of_spelling n with
            | Some v when v <= 4294967295L -> Ok (Some (Int64.to_int v))
            | _ -> Error ())
        | Some _ -> Error ()
      in
      (match (opt_u32 "frame_count", opt_u32 "frame_duration_ms") with
      | Ok frame_count, Ok frame_duration_ms ->
          Ok { frame_count; frame_duration_ms }
      | _ -> Error ())
  | _ -> Error ()
