(* Cloud backend execution semantics for config: bootstrap GET
   retry execution, prewarm wire encoding, cloud origin guard
   and environment catalog/file execution over injected
   transport (unit-test round 15, config line).  Decision
   shapes and types live in Codex_config_cloud_backend; real
   sockets, proxy discovery and gRPC stay with their tracks. *)

open Codex_config_cloud_backend

(* ---------- bootstrap GET execution (backend-client) ----------
   exec_bootstrap_get over injected route outcomes: the policy
   gate runs before the first attempt, a response (success or
   status error) is returned without proxy retry, only
   connect/timeout/request route errors or the 5s bound retry
   once under RespectSystemProxy with the same URL and headers,
   and a disabled fallback never retries.  Real socket/proxy
   discovery stays with the http-client transport. *)

type bootstrap_transport =
  string -> (string * string) list -> bootstrap_first_outcome

let exec_bootstrap_get client ~url ~auth_headers ~first ~retry
    : (string * string, request_error) result =
  match backend_policy_gate client url with
  | Error e -> Error e
  | Ok () ->
      let headers = backend_client_headers client ~auth_headers in
      let outcome = first url headers in
      match
        bootstrap_get_decision
          ~allows_system_proxy_fallback:
            client.client_allows_system_proxy_fallback outcome
      with
      | Bootstrap_return result -> result
      | Bootstrap_retry_respect_system_proxy -> retry url headers

let get_config_bundle_bootstrap client ~auth_headers ~first ~retry
    : (config_bundle_response, request_error) result =
  let url = config_bundle_url client in
  match exec_bootstrap_get client ~url ~auth_headers ~first ~retry with
  | Error e -> Error e
  | Ok (body, content_type) -> (
      match C.json_parse body with
      | Error serde_error ->
          Error
            (Request_other
               (decode_json_error ~url ~content_type ~body ~serde_error))
      | Ok value -> (
          match config_bundle_response_of_json value with
          | Ok response -> Ok response
          | Error serde_error ->
              Error
                (Request_other
                   (decode_json_error ~url ~content_type ~body
                      ~serde_error))))

let get_accounts_check_bootstrap client ~auth_headers ~first ~retry
    : (accounts_check_response, request_error) result =
  let url = accounts_check_url client in
  match exec_bootstrap_get client ~url ~auth_headers ~first ~retry with
  | Error e -> Error e
  | Ok (body, _content_type) -> (
      match C.json_parse body with
      | Error _ -> Error (Request_other invalid_accounts_response_message)
      | Ok value -> (
          match accounts_check_of_json value with
          | Ok response -> Ok response
          | Error _ ->
              Error (Request_other invalid_accounts_response_message)))

(* ---------- prewarm wire encoding (cloud-client) ----------
   Prost field order: config 5, environments 10, model 15,
   model_provider 16, service_name 24, plugins_mcp 28,
   deferred_environment 29.  An explicit environment defers
   readiness (deferred_environment = true); the default
   managed selection omits it. *)

let proto_varint n =
  let buf = Buffer.create 10 in
  let rec go n =
    if n < 128 then Buffer.add_char buf (Char.chr n)
    else begin
      Buffer.add_char buf (Char.chr ((n land 0x7f) lor 0x80));
      go (n lsr 7)
    end
  in
  go n;
  Buffer.contents buf

let proto_bytes_field tag payload =
  proto_varint ((tag lsl 3) lor 2)
  ^ proto_varint (String.length payload)
  ^ payload

let proto_varint_field tag value =
  proto_varint (tag lsl 3) ^ proto_varint value

let managed_environment_bytes managed =
  let config_id =
    match managed.managed_environment_config_id with
    | Some id -> proto_bytes_field 1 id
    | None -> ""
  in
  let cwd =
    match managed.managed_cwd with
    | Some cwd -> proto_bytes_field 2 cwd
    | None -> ""
  in
  let overrides =
    match managed.managed_overrides with
    | None -> ""
    | Some overrides ->
        let repositories =
          match overrides.override_repositories with
          | None -> ""
          | Some repos ->
              let values =
                String.concat ""
                  (List.map
                     (fun repo ->
                       let origin =
                         match repo.origin_url with
                         | Some url -> proto_bytes_field 5 url
                         | None -> ""
                       in
                       proto_bytes_field 1 origin)
                     repos)
              in
              proto_bytes_field 1 values
        in
        let name =
          match overrides.override_name with
          | Some name -> proto_bytes_field 2 name
          | None -> ""
        in
        proto_bytes_field 3 (repositories ^ name)
  in
  config_id ^ cwd ^ overrides

let prewarm_request_bytes request =
  let config =
    match request.prewarm_config_effort with
    | Some effort ->
        proto_bytes_field 5 (proto_bytes_field 10 effort)
    | None -> ""
  in
  let environments =
    proto_bytes_field 10
      (proto_bytes_field 1
         (proto_bytes_field 1
            (managed_environment_bytes request.prewarm_managed)))
  in
  let model =
    match request.prewarm_model with
    | Some model -> proto_bytes_field 15 model
    | None -> ""
  in
  let provider =
    match request.prewarm_model_provider with
    | Some provider -> proto_bytes_field 16 provider
    | None -> ""
  in
  let service_name =
    match request.prewarm_service_name with
    | Some name -> proto_bytes_field 24 name
    | None -> ""
  in
  let plugins =
    proto_bytes_field 28
      (proto_bytes_field 1 request.prewarm_product_sku)
  in
  let deferred =
    match request.prewarm_deferred_environment with
    | Some true -> proto_varint_field 29 1
    | Some false -> proto_varint_field 29 0
    | None -> ""
  in
  config ^ environments ^ model ^ provider ^ service_name ^ plugins
  ^ deferred

(* ---------- cloud origin / client (cloud-client lib.rs) ----------
   Client::new endpoint guard: HTTPS required except http on
   loopback (127.0.0.0/8, ::1, localhost); userinfo, query,
   fragment and any path beyond "/" are InvalidEndpoint; a
   loopback http origin is also rejected under a managed
   network policy or one that cannot acquire for an
   unsupported SDK transport. *)

let split_once s sep =
  let n = String.length s and m = String.length sep in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = sep then
      Some (String.sub s 0 i, String.sub s (i + m) (n - i - m))
    else go (i + 1)
  in
  go 0

let host_is_loopback host =
  if host = "localhost" || host = "::1" then true
  else
    match String.split_on_char '.' host with
    | [ "127"; _; _; _ ] -> true
    | _ -> false

let validate_cloud_origin ~policy_managed
    ~policy_acquire_unsupported_ok endpoint
    : (string, cloud_error) result =
  let invalid = Error Cloud_invalid_endpoint in
  match split_once endpoint "://" with
  | None -> invalid
  | Some (scheme, rest) -> (
      if scheme <> "https" && scheme <> "http" then invalid
      else
        (* authority ends at the first /, ? or # *)
        let rec auth_end i =
          if i >= String.length rest then i
          else
            match rest.[i] with
            | '/' | '?' | '#' -> i
            | _ -> auth_end (i + 1)
        in
        let cut = auth_end 0 in
        let authority = String.sub rest 0 cut in
        let tail =
          String.sub rest cut (String.length rest - cut)
        in
        if authority = "" || contains_sub authority "@" then invalid
        else if contains_sub tail "?" || contains_sub tail "#" then
          invalid
        else if tail <> "" && tail <> "/" then invalid
        else
          let host =
            if starts_with authority "[" then
              match split_once authority "]" with
              | Some (inside, _) ->
                  String.sub inside 1 (String.length inside - 1)
              | None -> authority
            else
              match split_once authority ":" with
              | Some (host, _port) -> host
              | None -> authority
          in
          let loopback = host_is_loopback host in
          if scheme = "http" && not loopback then invalid
          else if
            scheme = "http"
            && (policy_managed || not policy_acquire_unsupported_ok)
          then invalid
          else Ok (scheme ^ "://" ^ authority))

type cloud_client = {
  cloud_origin : string;
  cloud_credentials : cloud_credentials;
  cloud_model_catalog_url : string;
  cloud_catalog_acquire : unit -> bool;
}

let cloud_client_new ~policy_managed ~policy_acquire_unsupported_ok
    ~catalog_acquire endpoint credentials
    : (cloud_client, cloud_error) result =
  match
    validate_cloud_origin ~policy_managed
      ~policy_acquire_unsupported_ok endpoint
  with
  | Error e -> Error e
  | Ok origin ->
      Ok
        {
          cloud_origin = origin;
          cloud_credentials = credentials;
          cloud_model_catalog_url = origin ^ "/v2/models";
          cloud_catalog_acquire = catalog_acquire;
        }

(* Recheck the bound account before delivering an already
   completed catalog read: a revoked/invalidated policy makes
   the catalog stale even if a later publish succeeds. *)
let model_catalog_is_current client = client.cloud_catalog_acquire ()

let cloud_client_matches_account client account_id =
  match
    List.assoc_opt chatgpt_account_id_header
      client.cloud_credentials.credential_headers
  with
  | Some bound -> bound = account_id
  | None -> false

(* ---------- environment catalog / file execution ----------
   Injected transport: url -> headers -> (status, body).
   Catalog: user scope then workspace scope, cursor pagination
   per scope (repeated cursor is unavailable, never a silent
   stop), page bound, first occurrence of an id wins, every
   failure collapses to EnvironmentCatalogUnavailable.
   File preview: id guard before any request, non-200 and
   transport failures collapse to FilePreviewUnavailable
   (response body never surfaces), oversize to
   FilePreviewTooLarge. *)

type cloud_rest_transport =
  string -> (string * string) list -> (int * string, string) result

let list_saved_environments client ~transport
    : (saved_environment list, cloud_error) result =
  let headers =
    client.cloud_credentials.credential_headers @ [ product_sku_header ]
  in
  let rec scope_pages scope seen_cursors cursor acc =
    let query =
      query_string (saved_environment_catalog_query ~scope ~cursor)
    in
    let url =
      client.cloud_origin ^ saved_environment_catalog_path ^ "?"
      ^ query
    in
    match transport url headers with
    | Error _ -> Error Cloud_environment_catalog_unavailable
    | Ok (status, body) ->
        if status < 200 || status >= 300 then
          Error Cloud_environment_catalog_unavailable
        else if String.length body > max_catalog_page_bytes then
          Error Cloud_environment_catalog_unavailable
        else
          match C.json_parse body with
          | Error _ -> Error Cloud_environment_catalog_unavailable
          | Ok value -> (
              match catalog_page_of_json value with
              | Error _ -> Error Cloud_environment_catalog_unavailable
              | Ok page ->
                  let accepted =
                    List.filter_map
                      (catalog_entry_accepted ~scope)
                      page.page_data
                  in
                  let acc = acc @ accepted in
                  match
                    catalog_pagination_step ~seen_cursors page
                  with
                  | Catalog_done -> Ok acc
                  | Catalog_unavailable ->
                      Error Cloud_environment_catalog_unavailable
                  | Catalog_next_page next ->
                      scope_pages scope (next :: seen_cursors)
                        (Some next) acc)
  in
  match scope_pages "user" [] None [] with
  | Error e -> Error e
  | Ok user_envs -> (
      match scope_pages "workspace" [] None [] with
      | Error e -> Error e
      | Ok workspace_envs ->
          Ok (dedup_saved_environments (user_envs @ workspace_envs)))

let read_environment_file client ~transport ~environment_id ~root
    ~path ~max_bytes : (string, cloud_error) result =
  if not (environment_file_id_valid environment_id) then
    Error Cloud_file_preview_unavailable
  else
    let url =
      environment_file_url ~origin:client.cloud_origin
        ~environment_id ~root ~path
    in
    let headers =
      client.cloud_credentials.credential_headers
      @ [ product_sku_header ]
    in
    match transport url headers with
    | Error _ -> Error Cloud_file_preview_unavailable
    | Ok (status, body) ->
        if status <> 200 then Error Cloud_file_preview_unavailable
        else if String.length body > max_bytes then
          Error Cloud_file_preview_too_large
        else Ok body
