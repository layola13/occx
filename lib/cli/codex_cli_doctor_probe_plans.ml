(* Doctor probe plans and detail helpers (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Census: a function-name sweep over the cli-owned and
   adjacent directories (cli, exec, arg0, utils/cli,
   websocket-auth, exec-server-cli, tcp-tunnel, execpolicy)
   against occx/lib/cli found 478 upstream [fn] names with
   no same-name counterpart.  Most are test helpers or
   bodies already transcribed under decision-function
   names in codex_doctor.ml / codex_cli_subcommand_logic.ml
   (output summaries, proxy/startup-warning details,
   remote-control wording).  The genuinely untranscribed
   semantic bodies in cli/src/doctor.rs are the probe-plan
   constructors and detail helpers below: auth-mode naming
   and stored-auth issue derivation, provider reachability
   mode/plan construction, provider URL joining, route
   probe outcome classification, HEAD/GET probe fallback,
   DNS family details, rollout-file statistics collection,
   stdio command resolution, path readiness, codex PATH
   entry dedupe, terminal env tables, locale selection,
   console-mode detail and the color gate.  Effectful
   halves (HTTP send, DNS lookup, directory walk, PATH
   search) enter as classified inputs; every decision,
   wording string and ordering is transcribed 1:1.

   Upstream: codex-rs/cli/src/doctor.rs (52baeae), env-var
   names from codex-rs/login/src/auth/manager.rs.
   Reuse: ococ lib/cli.ml checked -- opencode shapes, no
   codex doctor wording, nothing carried verbatim per
   lion criterion; no link to ocaml_opencode_lib
   (copy-style reuse only).  In-library reuse:
   Codex_doctor check vocabulary stays the rendering
   owner; this module owns plan construction only.
   New-write share: 100% (wording/constants are upstream
   data copied 1:1; masking decision deferred). *)

(* ---- constants (doctor.rs header) ---- *)

let openai_beta_header = "OpenAI-Beta"

let responses_websockets_v2_beta_header_value =
  "responses_websockets=2026-02-06"

let websocket_immediate_close_grace_ms = 250
let slow_check_progress_threshold_secs = 2
let slow_check_progress_interval_secs = 1

let proxy_env_vars =
  [
    "HTTP_PROXY";
    "HTTPS_PROXY";
    "ALL_PROXY";
    "NO_PROXY";
    "http_proxy";
    "https_proxy";
    "all_proxy";
    "no_proxy";
  ]

let color_env_vars =
  [
    "COLORTERM";
    "NO_COLOR";
    "CLICOLOR";
    "CLICOLOR_FORCE";
    "FORCE_COLOR";
    "COLORFGBG";
  ]

let terminal_dimension_env_vars = [ "COLUMNS"; "LINES" ]
let terminfo_env_vars = [ "TERMINFO"; "TERMINFO_DIRS" ]
let locale_env_vars = [ "LC_ALL"; "LC_CTYPE"; "LANG" ]

let remote_terminal_env_vars =
  [
    "SSH_TTY";
    "SSH_CONNECTION";
    "SSH_CLIENT";
    "MOSH_IP";
    "WSL_DISTRO_NAME";
    "WSL_INTEROP";
    "VSCODE_INJECTION";
    "VSCODE_IPC_HOOK_CLI";
    "WAYLAND_DISPLAY";
    "DISPLAY";
    "WT_SESSION";
  ]

let narrow_terminal_columns = 80
let narrow_terminal_rows = 24

(* login/src/auth/manager.rs env-var names (names only,
   never values). *)
let openai_api_key_env_var = "OPENAI_API_KEY"
let codex_api_key_env_var = "CODEX_API_KEY"
let codex_access_token_env_var = "CODEX_ACCESS_TOKEN"

(* env_var_present: set and non-empty. *)
let env_var_present lookup name =
  match lookup name with Some value -> value <> "" | None -> false

(* ---- auth mode naming / stored auth ---- *)

type auth_mode =
  | Api_key
  | Chatgpt
  | Chatgpt_auth_tokens
  | Headers
  | Agent_identity
  | Personal_access_token
  | Bedrock_api_key
  | Bedrock_access_keys

let auth_mode_name = function
  | Api_key -> "api_key"
  | Chatgpt -> "chatgpt"
  | Chatgpt_auth_tokens -> "chatgpt_auth_tokens"
  | Headers -> "headers"
  | Agent_identity -> "agent_identity"
  | Personal_access_token -> "personal_access_token"
  | Bedrock_api_key -> "bedrock_api_key"
  | Bedrock_access_keys -> "bedrock_access_keys"

(* Presence shape of AuthDotJson as doctor reads it.
   Token/key fields carry only emptiness-relevant data:
   [Some s] is the stored string where upstream trims it,
   [Present] where upstream only checks presence. *)
type stored_presence = Absent | Present

type stored_tokens = {
  access_token : string;
  refresh_token : string;
  account_id : stored_presence;
  id_token_chatgpt_account_id : stored_presence;
}

type stored_bedrock_access_keys = {
  access_key_id : string;
  secret_access_key : string;
}

type stored_auth = {
  auth_mode : auth_mode option;
  openai_api_key : string option;
  tokens : stored_tokens option;
  last_refresh : stored_presence;
  agent_identity_has_auth_material : bool option;
  personal_access_token : string option;
  bedrock_api_key : stored_presence;
  bedrock_access_keys : stored_bedrock_access_keys option;
}

let empty_stored_auth =
  {
    auth_mode = None;
    openai_api_key = None;
    tokens = None;
    last_refresh = Absent;
    agent_identity_has_auth_material = None;
    personal_access_token = None;
    bedrock_api_key = Absent;
    bedrock_access_keys = None;
  }

(* stored_auth_mode_value: explicit mode wins; otherwise
   personal access token, then Bedrock API key, then
   Bedrock access keys, then OpenAI API key, else
   ChatGPT. *)
let stored_auth_mode_value auth =
  match auth.auth_mode with
  | Some mode -> mode
  | None ->
      if auth.personal_access_token <> None then
        Personal_access_token
      else if auth.bedrock_api_key = Present then Bedrock_api_key
      else if auth.bedrock_access_keys <> None then
        Bedrock_access_keys
      else if auth.openai_api_key <> None then Api_key
      else Chatgpt

let stored_auth_mode auth = auth_mode_name (stored_auth_mode_value auth)

let trim_is_empty s = String.trim s = ""

(* stored_auth_issues, arm for arm. *)
let stored_auth_issues auth env_present =
  match stored_auth_mode_value auth with
  | Api_key ->
      let stored_key_present =
        match auth.openai_api_key with
        | Some key -> not (trim_is_empty key)
        | None -> false
      in
      let env_key_present =
        env_present openai_api_key_env_var
        || env_present codex_api_key_env_var
      in
      if (not stored_key_present) && not env_key_present then
        [ "API key auth is missing an API key" ]
      else []
  | Chatgpt ->
      let token_issues =
        match auth.tokens with
        | Some tokens ->
            (if trim_is_empty tokens.access_token then
               [ "ChatGPT auth is missing an access token" ]
             else [])
            @
            if trim_is_empty tokens.refresh_token then
              [ "ChatGPT auth is missing a refresh token" ]
            else []
        | None -> [ "ChatGPT auth is missing token data" ]
      in
      token_issues
      @
      if auth.last_refresh = Absent then
        [ "ChatGPT auth is missing refresh metadata" ]
      else []
  | Chatgpt_auth_tokens ->
      let token_issues =
        match auth.tokens with
        | Some tokens ->
            (if trim_is_empty tokens.access_token then
               [ "external ChatGPT auth is missing an access token" ]
             else [])
            @
            if
              tokens.account_id = Absent
              && tokens.id_token_chatgpt_account_id = Absent
            then
              [
                "external ChatGPT auth is missing a ChatGPT account \
                 id";
              ]
            else []
        | None -> [ "external ChatGPT auth is missing token data" ]
      in
      token_issues
      @
      if auth.last_refresh = Absent then
        [ "external ChatGPT auth is missing refresh metadata" ]
      else []
  | Headers -> [ "header auth cannot be loaded from auth storage" ]
  | Agent_identity ->
      if auth.agent_identity_has_auth_material <> Some true then
        [ "agent identity auth is missing an agent identity token" ]
      else []
  | Personal_access_token ->
      let missing =
        match auth.personal_access_token with
        | None -> true
        | Some token -> trim_is_empty token
      in
      if missing then
        [
          "personal access token auth is missing a personal access \
           token";
        ]
      else []
  | Bedrock_api_key ->
      if auth.bedrock_api_key = Absent then
        [ "Bedrock API key auth is missing a Bedrock API key" ]
      else []
  | Bedrock_access_keys -> (
      match auth.bedrock_access_keys with
      | Some keys ->
          (if trim_is_empty keys.access_key_id then
             [ "Bedrock access key auth is missing an access key ID" ]
           else [])
          @
          if trim_is_empty keys.secret_access_key then
            [
              "Bedrock access key auth is missing a secret access \
               key";
            ]
          else []
      | None -> [ "Bedrock access key auth is missing AWS access keys" ])

(* close_reason_detail: never echoes the reason. *)
let close_reason_detail reason =
  if reason = "" then "empty" else "present (redacted)"

(* ---- provider reachability plan ---- *)

type provider_auth_reachability_mode =
  | Not_required
  | Api_key_mode
  | Chatgpt_mode

let provider_auth_reachability_mode_description = function
  | Not_required -> "provider auth"
  | Api_key_mode -> "API key auth"
  | Chatgpt_mode -> "ChatGPT auth"

type reachability_endpoint = {
  label : string;
  url : string;
  required : bool;
  route_probe_url : string option;
}

type reachability_plan = {
  description : string;
  endpoints : reachability_endpoint list;
  (* HttpClientFactory::new(OutboundProxyPolicy::
     ReqwestDefault) in from_parts; provider_reachability_
     plan overwrites it with config.http_client_factory(). *)
  http_client_factory : string;
}

let default_http_client_factory = "reqwest-default"

(* provider_auth_reachability_mode_from_auth.  Note the
   upstream operator precedence: [base_url && env_key]
   or CODEX_API_KEY present selects ApiKey. *)
let provider_auth_reachability_mode_from_auth ~requires_openai_auth
    ~provider_env_key ~provider_base_url ~env_present ~stored_auth =
  if not requires_openai_auth then Not_required
  else
    let non_blank = function
      | Some s -> String.trim s <> ""
      | None -> false
    in
    let provider_env_key_present =
      match provider_env_key with
      | Some env_key ->
          String.trim env_key <> "" && env_present env_key
      | None -> false
    in
    if
      (non_blank provider_base_url && provider_env_key_present)
      || env_present codex_api_key_env_var
    then Api_key_mode
    else if env_present codex_access_token_env_var then Chatgpt_mode
    else
      match
        Option.map stored_auth_mode_value stored_auth
      with
      | Some (Api_key | Bedrock_api_key | Bedrock_access_keys) ->
          Api_key_mode
      | Some
          ( Chatgpt | Chatgpt_auth_tokens | Headers | Agent_identity
          | Personal_access_token )
      | None ->
          Chatgpt_mode

let trim_end_matches s c =
  let rec go i =
    if i > 0 && s.[i - 1] = c then go (i - 1) else i
  in
  String.sub s 0 (go (String.length s))

let trim_start_matches s c =
  let n = String.length s in
  let rec go i = if i < n && s.[i] = c then go (i + 1) else i in
  let i = go 0 in
  String.sub s i (n - i)

(* provider_url_for_path: query params are appended raw
   (no percent-encoding upstream), separator chosen by
   whether the joined URL already contains '?'.  Param
   order is HashMap iteration upstream; callers pass the
   order they captured. *)
let provider_url_for_path base_url path query_params =
  let base = trim_end_matches base_url '/' in
  let path = trim_start_matches path '/' in
  let url = if path = "" then base else base ^ "/" ^ path in
  match query_params with
  | Some ((_ :: _) as params) ->
      let separator =
        if String.contains url '?' then "&" else "?"
      in
      url ^ separator
      ^ String.concat "&"
          (List.map (fun (k, v) -> k ^ "=" ^ v) params)
  | Some [] | None -> url

(* should_probe_models_route: Bedrock and Azure Responses
   providers skip the /models route probe.  The Azure
   predicate itself is codex-api owned and enters as a
   classified input. *)
let should_probe_models_route ~is_amazon_bedrock
    ~is_azure_responses_provider =
  (not is_amazon_bedrock) && not is_azure_responses_provider

(* provider_reachability_plan_from_parts. *)
let provider_reachability_plan_from_parts ~mode ~provider_id
    ~provider_name:_ ~provider_base_url ~provider_query_params
    ~is_amazon_bedrock ~is_azure_responses_provider ~chatgpt_base_url =
  let route_probe_base =
    match provider_base_url with
    | Some _ as url -> url
    | None ->
        if mode = Api_key_mode then Some "https://api.openai.com/v1"
        else None
  in
  let route_probe_url =
    match route_probe_base with
    | Some url
      when should_probe_models_route ~is_amazon_bedrock
             ~is_azure_responses_provider ->
        Some (provider_url_for_path url "models" provider_query_params)
    | Some _ | None -> None
  in
  let endpoints =
    match (mode, provider_base_url) with
    | Api_key_mode, _ | _, Some _ ->
        [
          {
            label = provider_id ^ " API";
            url =
              provider_url_for_path
                (Option.value provider_base_url
                   ~default:"https://api.openai.com/v1")
                "responses" provider_query_params;
            required = true;
            route_probe_url;
          };
        ]
    | Chatgpt_mode, None ->
        [
          {
            label = "ChatGPT";
            url =
              provider_url_for_path chatgpt_base_url "codex/responses"
                provider_query_params;
            required = true;
            route_probe_url = None;
          };
        ]
    | Not_required, None -> []
  in
  {
    description = provider_auth_reachability_mode_description mode;
    endpoints;
    http_client_factory = default_http_client_factory;
  }

(* default_reachability_plan. *)
let default_reachability_plan =
  provider_reachability_plan_from_parts ~mode:Chatgpt_mode
    ~provider_id:"openai" ~provider_name:"OpenAI"
    ~provider_base_url:None ~provider_query_params:None
    ~is_amazon_bedrock:false ~is_azure_responses_provider:false
    ~chatgpt_base_url:"https://chatgpt.com/backend-api/"

(* provider_reachability_plan: config projection; the
   factory overwrite is the only post-construction step. *)
let provider_reachability_plan ~mode ~provider_id ~provider_name
    ~provider_base_url ~provider_query_params ~is_amazon_bedrock
    ~is_azure_responses_provider ~chatgpt_base_url
    ~config_http_client_factory =
  let plan =
    provider_reachability_plan_from_parts ~mode ~provider_id
      ~provider_name ~provider_base_url ~provider_query_params
      ~is_amazon_bedrock ~is_azure_responses_provider ~chatgpt_base_url
  in
  { plan with http_client_factory = config_http_client_factory }

(* ---- probe outcome classification ---- *)

type route_probe_outcome =
  | Route_ok of string
  | Route_warning of string
  | Route_fail of string
  | Route_transport_error of string

(* provider_route_probe_url status arm: 2xx/401/403 ok,
   404 fail, anything else warning. *)
let route_probe_outcome_of_status = function
  | Ok status when (status >= 200 && status < 300) || status = 401
                   || status = 403 ->
      Route_ok (Printf.sprintf "HTTP %d" status)
  | Ok 404 -> Route_fail "HTTP 404"
  | Ok status -> Route_warning (Printf.sprintf "HTTP %d" status)
  | Error err -> Route_transport_error err

type check_status = Status_ok | Status_warning | Status_fail

(* provider_reachability_outcome. *)
let provider_reachability_outcome ~required_failures ~warnings =
  match (required_failures, warnings) with
  | 0, 0 ->
      (Status_ok, "active provider endpoints are reachable over HTTP")
  | 0, _ -> (Status_warning, "provider endpoint checks returned warnings")
  | _, _ ->
      ( Status_fail,
        "one or more required provider endpoints are unreachable \
         over HTTP" )

(* Issue rows provider_reachability_check attaches for
   route-probe failures (measured/expected/remedy/field). *)
type doctor_issue = {
  issue_status : check_status;
  issue_summary : string;
  measured : string;
  expected : string;
  remedy : string;
  field : string;
}

let route_probe_fail_issue route_probe_url status =
  {
    issue_status = Status_fail;
    issue_summary =
      "provider base URL route returned 404 - verify the configured \
       API prefix";
    measured = Printf.sprintf "%s returned %s" route_probe_url status;
    expected = "GET /models returns 2xx, 401, or 403";
    remedy =
      "Set base_url to the provider API root, for example \
       https://api.openai.com/v1";
    field = "route probe";
  }

let route_probe_transport_issue route_probe_url err =
  {
    issue_status = Status_fail;
    issue_summary =
      "provider route probe could not connect - verify network \
       access to the provider API";
    measured = Printf.sprintf "%s %s" route_probe_url err;
    expected = "GET /models completes";
    remedy =
      "Check proxy, VPN, firewall, DNS, and custom CA configuration.";
    field = "route probe";
  }

let reachability_remediation =
  "Check proxy, VPN, firewall, DNS, and custom CA configuration."

(* Endpoint detail lines of provider_reachability_check,
   in probe order. *)
let reachability_endpoint_detail endpoint = function
  | Ok status ->
      Printf.sprintf "%s inference URL: %s reachable (HTTP %d)"
        endpoint.label endpoint.url status
  | Error err ->
      let requirement =
        if endpoint.required then "required" else "optional"
      in
      Printf.sprintf "%s inference URL: %s %s (%s)" endpoint.label
        endpoint.url err requirement

let route_probe_detail label route_probe_url = function
  | Route_ok status ->
      Printf.sprintf "%s route probe: %s route exists (%s)" label
        route_probe_url status
  | Route_warning status ->
      Printf.sprintf "%s route probe: %s returned %s (warning)" label
        route_probe_url status
  | Route_fail status ->
      Printf.sprintf "%s route probe: %s returned %s (required)" label
        route_probe_url status
  | Route_transport_error err ->
      Printf.sprintf "%s route probe: %s %s (required)" label
        route_probe_url err

(* Empty-plan arm of provider_reachability_check. *)
let reachability_empty_plan_details description =
  [
    "reachability mode: " ^ description;
    "active provider endpoint: none configured";
  ]

let reachability_empty_plan_summary =
  "active provider has no HTTP endpoint to probe"

(* ---- HTTP probe error wording / HEAD-GET fallback ---- *)

type http_probe_error =
  | Probe_timeout
  | Probe_connect
  | Probe_builder
  | Probe_other of string

let http_probe_error_message = function
  | Probe_timeout -> "request timed out"
  | Probe_connect -> "connect failed"
  | Probe_builder -> "request could not be built"
  | Probe_other err -> err

let http_probe_status_line status = Printf.sprintf "HTTP %d" status

(* mcp_http_probe_url_with_timeout: HEAD first (3s default
   in mcp_http_probe_url), GET fallback, combined error. *)
let mcp_http_probe_timeout_secs = 3

let mcp_http_probe_combine head_result get_result =
  match head_result with
  | Ok status -> Ok status
  | Error head_err -> (
      match get_result with
      | Ok status -> Ok status
      | Error get_err ->
          Error (Printf.sprintf "HEAD %s; GET %s" head_err get_err))

(* Real plain-HTTP probe transport (doctor.rs
   http_probe_url_with_timeout / http_get_probe_url_with_timeout):
   any HTTP status counts as reachable ("HTTP <code>"); timeout,
   connect and request-build failures keep the upstream wording.
   HTTPS goes through the provider track's TLS client and is not
   faked here: it classifies as request-build until wired. *)
let http_probe_parse_url url =
  let strip prefix =
    let n = String.length prefix in
    if String.length url >= n && String.sub url 0 n = prefix then
      Some (String.sub url n (String.length url - n))
    else None
  in
  match strip "http://" with
  | None -> None
  | Some rest -> (
      let authority, path =
        match String.index_opt rest '/' with
        | Some i ->
            ( String.sub rest 0 i,
              String.sub rest i (String.length rest - i) )
        | None -> (rest, "/")
      in
      if authority = "" then None
      else
        match String.rindex_opt authority ':' with
        | Some i -> (
            let host = String.sub authority 0 i in
            let port_s =
              String.sub authority (i + 1)
                (String.length authority - i - 1)
            in
            match int_of_string_opt port_s with
            | Some port when host <> "" && port > 0 && port <= 65535 ->
                Some (host, port, path)
            | _ -> None)
        | None -> Some (authority, 80, path))

let http_probe_send method_ url timeout_s =
  match http_probe_parse_url url with
  | None -> Error (http_probe_error_message Probe_builder)
  | Some (host, port, path) -> (
      let deadline = Unix.gettimeofday () +. timeout_s in
      let remaining () = deadline -. Unix.gettimeofday () in
      let resolve () =
        match Unix.gethostbyname host with
        | entry when Array.length entry.Unix.h_addr_list > 0 ->
            Some entry.Unix.h_addr_list.(0)
        | _ -> None
        | exception Not_found -> None
      in
      match resolve () with
      | None -> Error (http_probe_error_message Probe_connect)
      | Some addr ->
          let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
          let finish result =
            (try Unix.close fd with Unix.Unix_error _ -> ());
            result
          in
          Unix.set_nonblock fd;
          let connect_result =
            try
              Unix.connect fd (Unix.ADDR_INET (addr, port));
              Ok ()
            with
            | Unix.Unix_error
                ((Unix.EINPROGRESS | Unix.EAGAIN | Unix.EWOULDBLOCK), _, _)
              -> (
                let wait = remaining () in
                if wait <= 0.0 then
                  Error (http_probe_error_message Probe_timeout)
                else
                  match Unix.select [] [ fd ] [] wait with
                  | _, [], _ ->
                      Error (http_probe_error_message Probe_timeout)
                  | _ -> (
                      match Unix.getsockopt_error fd with
                      | None -> Ok ()
                      | Some _ ->
                          Error (http_probe_error_message Probe_connect))
                  | exception Unix.Unix_error _ ->
                      Error (http_probe_error_message Probe_connect))
            | Unix.Unix_error _ ->
                Error (http_probe_error_message Probe_connect)
          in
          match connect_result with
          | Error _ as err -> finish err
          | Ok () -> (
              Unix.clear_nonblock fd;
              let request =
                Printf.sprintf
                  "%s %s HTTP/1.1\r\nHost: %s:%d\r\nConnection: close\r\n\r\n"
                  method_ path host port
              in
              let sent =
                try
                  let bytes = Bytes.of_string request in
                  let rec go off =
                    if off >= Bytes.length bytes then Ok ()
                    else
                      let wait = remaining () in
                      if wait <= 0.0 then
                        Error (http_probe_error_message Probe_timeout)
                      else
                        match Unix.select [] [ fd ] [] wait with
                        | _, [], _ ->
                            Error (http_probe_error_message Probe_timeout)
                        | _ ->
                            go
                              (off
                              + Unix.send fd bytes off
                                  (Bytes.length bytes - off) [])
                  in
                  go 0
                with Unix.Unix_error _ ->
                  Error (http_probe_error_message Probe_connect)
              in
              match sent with
              | Error _ as err -> finish err
              | Ok () ->
                  let buf = Buffer.create 256 in
                  let chunk = Bytes.create 1024 in
                  let rec read_loop () =
                    let contents = Buffer.contents buf in
                    if String.contains contents '\n' then Ok contents
                    else
                      let wait = remaining () in
                      if wait <= 0.0 then
                        Error (http_probe_error_message Probe_timeout)
                      else
                        match Unix.select [ fd ] [] [] wait with
                        | [], _, _ ->
                            Error (http_probe_error_message Probe_timeout)
                        | _ -> (
                            match Unix.recv fd chunk 0 1024 [] with
                            | 0 ->
                                if Buffer.length buf = 0 then
                                  Error
                                    (http_probe_error_message Probe_connect)
                                else Ok (Buffer.contents buf)
                            | n ->
                                Buffer.add_subbytes buf chunk 0 n;
                                read_loop ())
                  in
                  let result =
                    try read_loop ()
                    with Unix.Unix_error _ ->
                      Error (http_probe_error_message Probe_connect)
                  in
                  finish
                    (match result with
                    | Error _ as err -> err
                    | Ok status_line -> (
                        match
                          String.split_on_char ' ' (String.trim status_line)
                        with
                        | _proto :: code :: _ -> (
                            match int_of_string_opt code with
                            | Some status -> Ok (http_probe_status_line status)
                            | None ->
                                Error
                                  (http_probe_error_message
                                     (Probe_other status_line)))
                        | _ ->
                            Error
                              (http_probe_error_message
                                 (Probe_other status_line))))))

let http_probe_url_with_timeout url timeout_s =
  http_probe_send "HEAD" url timeout_s

let http_get_probe_url_with_timeout url timeout_s =
  http_probe_send "GET" url timeout_s

let mcp_http_probe_url_with_timeout url timeout_s =
  match http_probe_url_with_timeout url timeout_s with
  | Ok _ as ok -> ok
  | Error _ as head_result ->
      mcp_http_probe_combine head_result
        (http_get_probe_url_with_timeout url timeout_s)

let mcp_http_probe_url url =
  mcp_http_probe_url_with_timeout url
    (float_of_int mcp_http_probe_timeout_secs)

(* ---- DNS family details ---- *)

type ip_family = Ipv4 | Ipv6

let dns_address_family_details = function
  | Ok addresses ->
      let ipv4_count =
        List.length (List.filter (fun f -> f = Ipv4) addresses)
      in
      let ipv6_count =
        List.length (List.filter (fun f -> f = Ipv6) addresses)
      in
      let first_family =
        match addresses with
        | Ipv4 :: _ -> "IPv4"
        | Ipv6 :: _ -> "IPv6"
        | [] -> "none"
      in
      [
        Printf.sprintf "DNS: %d IPv4, %d IPv6, first %s" ipv4_count
          ipv6_count first_family;
      ]
  | Error err -> [ Printf.sprintf "DNS: lookup failed (%s)" err ]

(* ---- rollout statistics ---- *)

type rollout_stats = {
  files : int;
  total_bytes : int;
  error : string option;
}

let empty_rollout_stats = { files = 0; total_bytes = 0; error = None }

let rollout_average_bytes stats =
  if stats.files = 0 then 0 else stats.total_bytes / stats.files

let push_rollout_stats_detail label stats =
  match stats.error with
  | Some error -> Printf.sprintf "%s: scan failed (%s)" label error
  | None ->
      Printf.sprintf "%s: %d files, %d total bytes, %d average bytes"
        label stats.files stats.total_bytes
        (rollout_average_bytes stats)

(* is_rollout_file: plain_rollout_path (compressed-suffix
   stripping is rollout-track owned, enters pre-applied)
   then extension jsonl and rollout- prefix. *)
let is_rollout_file path =
  (* plain_rollout_path strips the compressed suffix first, so
     rollout-*.jsonl.zst counts and *.jsonl.zst.tmp does not. *)
  let name = Filename.basename path in
  let name =
    if Filename.check_suffix name ".zst" then
      Filename.chop_suffix name ".zst"
    else name
  in
  Filename.check_suffix name ".jsonl"
  && String.length name >= 8
  && String.sub name 0 8 = "rollout-"

(* collect_rollout_stats_inner over an abstract tree:
   first error latches and stops the walk; a missing root
   is silently empty; dirs recurse, rollout files count
   with saturating byte addition. *)
type rollout_tree_entry =
  | Rollout_dir of string * (rollout_tree_entry list, string) result
  | Rollout_file of string * int
  | Rollout_entry_error of string
  | Rollout_metadata_error of string

let collect_rollout_stats root =
  let stats = ref empty_rollout_stats in
  let rec walk entries =
    match entries with
    | [] -> ()
    | entry :: rest ->
        if !stats.error <> None then ()
        else begin
          (match entry with
           | Rollout_entry_error err | Rollout_metadata_error err ->
               stats := { !stats with error = Some err }
           | Rollout_dir (_, Error err) ->
               (* read_dir error other than NotFound; the
                  NotFound arm is modelled by an empty
                  Ok listing at the call site. *)
               stats := { !stats with error = Some err }
           | Rollout_dir (_, Ok children) -> walk children
           | Rollout_file (path, len) ->
               if is_rollout_file path then
                 stats :=
                   {
                     files = !stats.files + 1;
                     total_bytes =
                       (if !stats.total_bytes > max_int - len then
                          max_int
                        else !stats.total_bytes + len);
                     error = None;
                   });
          walk rest
        end
  in
  (match root with
   | Error `Not_found -> ()
   | Error (`Other err) -> stats := { !stats with error = Some err }
   | Ok entries -> walk entries);
  !stats

let rollout_stats_details ~active ~archived =
  [
    push_rollout_stats_detail "active rollout files" active;
    push_rollout_stats_detail "archived rollout files" archived;
  ]

(* ---- stdio command resolution ---- *)

(* executable_file_permission (unix arm; non-unix is Ok). *)
let executable_file_permission ~unix path mode =
  if unix && mode land 0o111 = 0 then
    Error (Printf.sprintf "%s is not executable" path)
  else Ok ()

type path_metadata =
  | Metadata_file of int (* unix mode *)
  | Metadata_other
  | Metadata_error of string

let executable_path_exists ~unix path metadata =
  match metadata with
  | Metadata_file mode -> executable_file_permission ~unix path mode
  | Metadata_other -> Error "path is not a file"
  | Metadata_error err -> Error err

let is_absolute_path path =
  String.length path > 0 && path.[0] = '/'

let path_component_count path =
  List.length
    (List.filter
       (fun part -> part <> "" && part <> ".")
       (String.split_on_char '/' path))

let join_path dir name =
  if dir = "" then name
  else if dir.[String.length dir - 1] = '/' then dir ^ name
  else dir ^ "/" ^ name

(* stdio_command_resolves decision sequence.  [metadata]
   classifies a candidate path; [path_env] is the server
   env PATH if present else the process PATH; PATHEXT
   extensions apply on windows only. *)
let stdio_command_resolves ~unix ~windows ~command ~cwd ~path_env
    ~current_dir ~pathext ~metadata =
  if is_absolute_path command then
    executable_path_exists ~unix command (metadata command)
  else if path_component_count command > 1 then
    let base =
      match cwd with
      | Some dir -> dir
      | None -> Option.value current_dir ~default:"."
    in
    let candidate = join_path base command in
    executable_path_exists ~unix candidate (metadata candidate)
  else
    match path_env with
    | None -> Error "PATH is not set"
    | Some path_env ->
        let dirs = String.split_on_char ':' path_env in
        let extensions =
          if windows then
            List.filter (fun e -> e <> "")
              (String.split_on_char ';'
                 (Option.value pathext
                    ~default:".COM;.EXE;.BAT;.CMD"))
          else []
        in
        let rec search = function
          | [] -> Error "not found on PATH"
          | dir :: rest ->
              let candidates =
                join_path dir command
                :: List.map
                     (fun ext -> join_path dir (command ^ ext))
                     extensions
              in
              if
                List.exists
                  (fun candidate ->
                    executable_path_exists ~unix candidate
                      (metadata candidate)
                    = Ok ())
                  candidates
              then Ok ()
              else search rest
        in
        search dirs

(* ---- path / env detail lines ---- *)

let path_readiness_detail label path = function
  | `Dir -> Printf.sprintf "%s: %s (dir)" label path
  | `File -> Printf.sprintf "%s: %s (file)" label path
  | `Other -> Printf.sprintf "%s: %s (other)" label path
  | `Not_found -> Printf.sprintf "%s: %s (missing)" label path
  | `Error err -> Printf.sprintf "%s: %s (%s)" label path err

let push_path_detail label = function
  | Some path -> Printf.sprintf "%s: %s" label path
  | None -> Printf.sprintf "%s: none" label

let push_env_path_detail label lookup name =
  match lookup name with
  | Some path -> Printf.sprintf "%s: %s" label path
  | None -> Printf.sprintf "%s: not set" label

(* push_presence_env_values: present names only, in the
   caller's name order. *)
let push_presence_env_values env_present names =
  List.filter_map
    (fun name ->
      if env_present name then Some (name ^ ": present") else None)
    names

(* push_proxy_env_details over PROXY_ENV_VARS order. *)
let push_proxy_env_details env_present =
  let present = List.filter env_present proxy_env_vars in
  match present with
  | [] -> [ "proxy env vars: none" ]
  | _ ->
      [
        "proxy env vars present: " ^ String.concat ", " present;
      ]

(* standalone_release_cache_details: only for standalone
   installs with a parent releases dir that lists. *)
let standalone_release_cache_detail ~release_dir ~entry_count =
  match release_dir with
  | None -> []
  | Some dir -> (
      let parent = Filename.dirname dir in
      if parent = dir || parent = "." && not (String.contains dir '/')
      then []
      else
        match entry_count parent with
        | None -> []
        | Some count ->
            [
              Printf.sprintf
                "standalone release cache: %d entries in %s" count
                parent;
            ])

(* codex_path_entries: which_all("codex") deduped in
   first-seen order; lookup failure is empty. *)
let codex_path_entries = function
  | Error _ -> []
  | Ok candidates ->
      let seen = ref [] in
      List.filter
        (fun candidate ->
          if List.mem candidate !seen then false
          else begin
            seen := candidate :: !seen;
            true
          end)
        candidates

(* effective_locale: first set of LC_ALL/LC_CTYPE/LANG. *)
let effective_locale lookup =
  List.find_map (fun name -> lookup name) locale_env_vars

(* console_mode_detail (windows): null/invalid handle or
   GetConsoleMode failure is "unavailable"; otherwise
   hex mode plus VT-processing flag (0x0004). *)
let enable_virtual_terminal_processing = 0x0004

let console_mode_detail label handle =
  match handle with
  | None -> Printf.sprintf "%s: unavailable" label
  | Some mode ->
      let vt_enabled =
        mode land enable_virtual_terminal_processing <> 0
      in
      Printf.sprintf "%s: 0x%08x (VT processing: %b)" label mode
        vt_enabled

(* should_enable_color / human_output_options gate. *)
let should_enable_color ~no_color_flag ~no_color_env ~term
    ~stdout_is_tty ~stream_supports_color =
  (not no_color_flag) && (not no_color_env) && term <> Some "dumb"
  && stdout_is_tty && stream_supports_color

type human_output_options = {
  show_details : bool;
  show_all : bool;
  ascii : bool;
  color_enabled : bool;
}

let human_output_options ~summary ~all ~ascii ~no_color ~no_color_env
    ~term ~stdout_is_tty ~stream_supports_color =
  {
    show_details = not summary;
    show_all = all;
    ascii;
    color_enabled =
      should_enable_color ~no_color_flag:no_color ~no_color_env ~term
        ~stdout_is_tty ~stream_supports_color;
  }


(* ---- fix16 upstream unit-semantics decisions ----
   Semantic counterparts of cli/src/doctor.rs unit tests
   (main-path subset): decision bodies transcribed 1:1,
   effectful halves (HTTP probe, PATH search, fs readiness)
   enter as classified inputs. *)

let str_contains_ci haystack needle =
  let haystack = String.lowercase_ascii haystack in
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  go 0

(* push_startup_warning_counts: total, then per-source
   substring counts in fixed order (a warning may count
   toward several sources). *)
let startup_warning_count_details warnings =
  Printf.sprintf "startup warnings: %d" (List.length warnings)
  :: List.map
       (fun (label, needle) ->
         Printf.sprintf "%s: %d" label
           (List.length
              (List.filter
                 (fun warning -> str_contains_ci warning needle)
                 warnings)))
       [
         ("startup warning skills", "skill");
         ("startup warning hooks", "hook");
         ("startup warning plugins", "plugin");
         ("startup warning MCP", "mcp");
         ("startup warning deprecated", "deprecated");
       ]

(* websocket_error_detail: categories preserved, wire
   values never echoed.  Status arms carry the HTTP status
   Display ("403 Forbidden"); fixed-text arms carry the
   upstream Display of the variant. *)
type websocket_api_error =
  | Ws_transport_http of string
  | Ws_transport_policy of string
  | Ws_transport_retry_limit
  | Ws_transport_timeout
  | Ws_transport_connection
  | Ws_transport_network
  | Ws_transport_build
  | Ws_transport_response_too_large of int
  | Ws_api_status of string
  | Ws_stream
  | Ws_response_incomplete
  | Ws_fixed_text of string
  | Ws_retryable
  | Ws_rate_limit_exceeded
  | Ws_rate_limit
  | Ws_invalid_request
  | Ws_invalid_audio_input
  | Ws_model_not_found
  | Ws_invalid_prompt
  | Ws_inference_hook_denied
  | Ws_content_policy_violation
  | Ws_access_program_not_enabled
  | Ws_strong_session_required
  | Ws_cyber_policy
  | Ws_bio_policy
  | Ws_misalignment_policy_violation

let websocket_error_detail = function
  | Ws_transport_http status ->
      Printf.sprintf "handshake transport error: http %s: [redacted]"
        status
  | Ws_transport_policy denied ->
      "handshake transport error: " ^ denied
  | Ws_transport_retry_limit ->
      "handshake transport error: retry limit reached"
  | Ws_transport_timeout -> "handshake transport error: timeout"
  | Ws_transport_connection ->
      "handshake transport error: connection failed: [redacted]"
  | Ws_transport_network ->
      "handshake transport error: network error: [redacted]"
  | Ws_transport_build ->
      "handshake transport error: request build error: [redacted]"
  | Ws_transport_response_too_large max_bytes ->
      Printf.sprintf
        "handshake transport error: response body exceeds the %d \
         byte limit"
        max_bytes
  | Ws_api_status status ->
      Printf.sprintf "handshake API error: %s [redacted]" status
  | Ws_stream -> "handshake stream error: [redacted]"
  | Ws_response_incomplete ->
      "handshake error: incomplete response: [redacted]"
  | Ws_fixed_text text -> "handshake error: " ^ text
  | Ws_retryable -> "handshake error: retryable error: [redacted]"
  | Ws_rate_limit_exceeded ->
      "handshake error: rate limit exceeded: [redacted]"
  | Ws_rate_limit -> "handshake error: rate limit: [redacted]"
  | Ws_invalid_request ->
      "handshake error: invalid request: [redacted]"
  | Ws_invalid_audio_input ->
      "handshake error: invalid audio input: [redacted]"
  | Ws_model_not_found ->
      "handshake error: model not found: [redacted]"
  | Ws_invalid_prompt -> "handshake error: invalid prompt: [redacted]"
  | Ws_inference_hook_denied ->
      "handshake error: inference hook denied: [redacted]"
  | Ws_content_policy_violation ->
      "handshake error: content policy violation"
  | Ws_access_program_not_enabled ->
      "handshake error: access program not enabled"
  | Ws_strong_session_required ->
      "handshake error: stronger sign-in required"
  | Ws_cyber_policy -> "handshake error: cyber policy: [redacted]"
  | Ws_bio_policy -> "handshake error: bio policy: [redacted]"
  | Ws_misalignment_policy_violation ->
      "handshake error: misalignment policy violation: [redacted]"

(* ---- mcp_check_from_servers decision ---- *)

type mcp_env_var_entry = { env_var_name : string; remote_source : bool }

type mcp_server_transport =
  | Mcp_stdio of {
      command : string;
      env_keys : string list;
      env_vars : mcp_env_var_entry list;
      cwd : string option;
      local_environment : bool;
      (* Classified effect results: cwd existence (local)
         and stdio_command_resolves outcome. *)
      cwd_exists : bool;
      command_resolves : (unit, string) result;
    }
  | Mcp_streamable_http of {
      url : string;
      bearer_token_env_var : string option;
      header_env_vars : string list;
      (* mcp_http_probe_url outcome. *)
      probe : (unit, string) result;
    }

type mcp_server_descriptor = {
  server_name : string;
  enabled : bool;
  disabled_reason : bool;
  required : bool;
  transport : mcp_server_transport;
}

type mcp_check_decision = {
  mcp_status : check_status;
  mcp_summary : string;
  mcp_details : string list;
  mcp_remediation : string option;
}

let is_absolute_cwd cwd =
  String.length cwd > 0
  && (cwd.[0] = '/'
     || (String.length cwd >= 3
        && ((cwd.[0] >= 'A' && cwd.[0] <= 'Z')
           || (cwd.[0] >= 'a' && cwd.[0] <= 'z'))
        && cwd.[1] = ':'
        && (cwd.[2] = '\\' || cwd.[2] = '/')))

let mcp_check_from_servers ~env_present servers =
  match servers with
  | [] ->
      {
        mcp_status = Status_ok;
        mcp_summary = "no MCP servers configured";
        mcp_details = [];
        mcp_remediation = None;
      }
  | _ ->
      let disabled = ref 0 in
      let stdio_count = ref 0 in
      let http_count = ref 0 in
      let invalid_config = ref [] in
      let missing_env = ref [] in
      let unreachable_required = ref [] in
      let unreachable_optional = ref [] in
      let push r v = r := !r @ [ v ] in
      List.iter
        (fun server ->
          let name = server.server_name in
          let disabled_server =
            (not server.enabled) || server.disabled_reason
          in
          if disabled_server then incr disabled;
          match server.transport with
          | Mcp_stdio stdio ->
              incr stdio_count;
              if not disabled_server then begin
                let command_is_empty =
                  String.trim stdio.command = ""
                in
                if command_is_empty then
                  push invalid_config
                    (name ^ ": stdio command is empty");
                if stdio.local_environment then begin
                  (match stdio.cwd with
                  | Some cwd when not stdio.cwd_exists ->
                      push invalid_config
                        (Printf.sprintf "%s: cwd does not exist (%s)"
                           name cwd)
                  | _ -> ());
                  if not command_is_empty then
                    match stdio.command_resolves with
                    | Error err ->
                        push invalid_config
                          (Printf.sprintf
                             "%s: stdio command %S is not resolvable \
                              (%s)"
                             name stdio.command err)
                    | Ok () -> ()
                end
                else begin
                  match stdio.cwd with
                  | Some cwd when not (is_absolute_cwd cwd) ->
                      push invalid_config
                        (Printf.sprintf
                           "%s: remote stdio cwd is not absolute (%s)"
                           name cwd)
                  | None ->
                      push invalid_config
                        (name
                       ^ ": remote stdio requires an explicit cwd")
                  | Some _ -> ()
                end;
                List.iter
                  (fun key ->
                    if String.trim key = "" then
                      push invalid_config
                        (Printf.sprintf "%s: empty env key %s" name
                           key))
                  stdio.env_keys;
                List.iter
                  (fun entry ->
                    if entry.remote_source then begin
                      if stdio.local_environment then
                        push invalid_config
                          (Printf.sprintf
                             "%s: env_vars entry `%s` uses source \
                              `remote`, which requires remote MCP \
                              stdio"
                             name entry.env_var_name)
                    end
                    else if not (env_present entry.env_var_name) then
                      push missing_env
                        (Printf.sprintf "%s: env var %s is not set"
                           name entry.env_var_name))
                  stdio.env_vars
              end
          | Mcp_streamable_http http ->
              incr http_count;
              if not disabled_server then begin
                (match http.bearer_token_env_var with
                | Some env_var when not (env_present env_var) ->
                    push missing_env
                      (Printf.sprintf
                         "%s: bearer token env var %s is not set" name
                         env_var)
                | _ -> ());
                List.iter
                  (fun env_var ->
                    if not (env_present env_var) then
                      push missing_env
                        (Printf.sprintf
                           "%s: header env var %s is not set" name
                           env_var))
                  http.header_env_vars;
                match http.probe with
                | Error err ->
                    let detail =
                      Printf.sprintf "%s: %s (%s)" name http.url err
                    in
                    if server.required then
                      push unreachable_required detail
                    else push unreachable_optional detail
                | Ok () -> ()
              end)
        servers;
      let details =
        [
          Printf.sprintf "configured servers: %d"
            (List.length servers);
          Printf.sprintf "disabled servers: %d" !disabled;
        ]
        @ (if !http_count > 0 then
             [
               Printf.sprintf "streamable_http servers: %d"
                 !http_count;
             ]
           else [])
        @ (if !stdio_count > 0 then
             [ Printf.sprintf "stdio servers: %d" !stdio_count ]
           else [])
      in
      let hints =
        (if !invalid_config <> [] then
           [ "Correct the listed MCP server configuration errors." ]
         else [])
        @ (if !missing_env <> [] then
             [ "Set the missing MCP env vars." ]
           else [])
        @
        if !unreachable_required <> [] || !unreachable_optional <> []
        then
          [
            "Check that the MCP server is running and its URL is \
             reachable.";
          ]
        else []
      in
      let required_missing =
        List.exists
          (fun server ->
            server.required
            && List.exists
                 (fun detail ->
                   let prefix = server.server_name ^ ":" in
                   String.length detail >= String.length prefix
                   && String.sub detail 0 (String.length prefix)
                      = prefix)
                 (!invalid_config @ !missing_env))
          servers
      in
      let details =
        details @ !invalid_config @ !missing_env
        @ List.map
            (fun d -> "required reachability failed: " ^ d)
            !unreachable_required
        @ List.map
            (fun d -> "optional reachability failed: " ^ d)
            !unreachable_optional
      in
      let status =
        if required_missing || !unreachable_required <> [] then
          Status_fail
        else if hints <> [] then Status_warning
        else Status_ok
      in
      let summary =
        match status with
        | Status_ok -> "MCP configuration is locally consistent"
        | Status_warning -> "MCP configuration has optional issues"
        | Status_fail ->
            "MCP configuration has failing required inputs or \
             reachability"
      in
      {
        mcp_status = status;
        mcp_summary = summary;
        mcp_details = details;
        mcp_remediation =
          (if status = Status_ok then None
           else
             Some
               (String.concat " "
                  (hints
                  @ [ "Alternatively, disable the affected server." ])));
      }

(* ---- terminal_check_from_inputs decision ---- *)

type terminal_issue = {
  term_severity : check_status;
  term_cause : string;
  term_measured : string option;
  term_expected : string option;
  term_remedy : string option;
  term_fields : string list;
}

type terminal_check_inputs = {
  terminal_name : string;
  term_is_dumb : bool;
  term_program : string option;
  terminal_version : string option;
  term : string option;
  multiplexer : string option;
  env_value : string -> string option;
  env_present : string -> bool;
  no_color_flag : bool;
  stdin_is_terminal : bool;
  stdout_is_terminal : bool;
  stderr_is_terminal : bool;
  stream_supports_color : bool;
  terminal_size : (int * int, string) result;
  (* push_terminfo_details classified result: detail rows
     plus the unreadable flag. *)
  terminfo_details : string list;
  terminfo_unreadable : bool;
  tmux_details : string list;
  windows_console_details : string list;
}

type terminal_check_decision = {
  terminal_status : check_status;
  terminal_summary : string;
  terminal_details : string list;
  terminal_issues : terminal_issue list;
}

let is_non_utf8_locale locale =
  let locale = String.lowercase_ascii locale in
  not (str_contains_ci locale "utf-8" || str_contains_ci locale "utf8")

let color_output_summary_of_inputs inputs =
  if
    should_enable_color ~no_color_flag:inputs.no_color_flag
      ~no_color_env:(inputs.env_present "NO_COLOR")
      ~term:(inputs.env_value "TERM")
      ~stdout_is_tty:inputs.stdout_is_terminal
      ~stream_supports_color:inputs.stream_supports_color
  then "enabled"
  else
    let reason =
      if inputs.no_color_flag then "--no-color"
      else if inputs.env_present "NO_COLOR" then "NO_COLOR"
      else if inputs.env_value "TERM" = Some "dumb" then "TERM=dumb"
      else if not inputs.stdout_is_terminal then
        "stdout is not a terminal"
      else if not inputs.stream_supports_color then
        "terminal color support not detected"
      else "disabled"
    in
    "disabled (" ^ reason ^ ")"

let terminal_size_issues inputs =
  let issues = ref [] in
  let push issue = issues := !issues @ [ issue ] in
  (match inputs.terminal_size with
  | Ok (columns, rows) ->
      if columns > 0 && columns < narrow_terminal_columns then
        push
          {
            term_severity = Status_warning;
            term_cause =
              Printf.sprintf
                "width %d cols - output may wrap (recommended >=80)"
                columns;
            term_measured =
              Some (Printf.sprintf "%d x %d" columns rows);
            term_expected =
              Some
                (Printf.sprintf ">= %d columns"
                   narrow_terminal_columns);
            term_remedy =
              Some "resize the window to at least 80 columns";
            term_fields = [ "terminal size" ];
          };
      if rows > 0 && rows < narrow_terminal_rows then
        push
          {
            term_severity = Status_warning;
            term_cause =
              Printf.sprintf
                "height %d rows - content may scroll off \
                 (recommended >=24)"
                rows;
            term_measured =
              Some (Printf.sprintf "%d x %d" columns rows);
            term_expected =
              Some (Printf.sprintf ">= %d rows" narrow_terminal_rows);
            term_remedy =
              Some "resize the window to at least 24 rows";
            term_fields = [ "terminal size" ];
          }
  | Error _ -> ());
  let env_dimension name =
    match inputs.env_value name with
    | Some raw -> int_of_string_opt (String.trim raw)
    | None -> None
  in
  (match env_dimension "COLUMNS" with
  | Some columns when columns > 0 && columns < narrow_terminal_columns
    ->
      push
        {
          term_severity = Status_warning;
          term_cause =
            Printf.sprintf
              "COLUMNS=%d - output may wrap (recommended >=80)"
              columns;
          term_measured = Some (Printf.sprintf "%d columns" columns);
          term_expected =
            Some
              (Printf.sprintf ">= %d columns" narrow_terminal_columns);
          term_remedy = Some "resize the window to at least 80 columns";
          term_fields = [ "COLUMNS" ];
        }
  | _ -> ());
  (match env_dimension "LINES" with
  | Some rows when rows > 0 && rows < narrow_terminal_rows ->
      push
        {
          term_severity = Status_warning;
          term_cause =
            Printf.sprintf
              "LINES=%d - content may scroll off (recommended >=24)"
              rows;
          term_measured = Some (Printf.sprintf "%d rows" rows);
          term_expected =
            Some (Printf.sprintf ">= %d rows" narrow_terminal_rows);
          term_remedy = Some "resize the window to at least 24 rows";
          term_fields = [ "LINES" ];
        }
  | _ -> ());
  !issues

let terminal_check_from_inputs inputs =
  let env_rows names =
    List.filter_map
      (fun name ->
        match inputs.env_value name with
        | Some value -> Some (name ^ ": " ^ value)
        | None ->
            if inputs.env_present name then Some (name ^ ": present")
            else None)
      names
  in
  let locale = effective_locale inputs.env_value in
  let details =
    [ "terminal: " ^ inputs.terminal_name ]
    @ (match inputs.term_program with
      | Some v -> [ "TERM_PROGRAM: " ^ v ]
      | None -> [])
    @ (match inputs.terminal_version with
      | Some v -> [ "terminal version: " ^ v ]
      | None -> [])
    @ (match inputs.term with
      | Some v -> [ "TERM: " ^ v ]
      | None -> [])
    @ (match inputs.multiplexer with
      | Some v -> [ "multiplexer: " ^ v ]
      | None -> [])
    @ [
        Printf.sprintf "stdin is terminal: %b"
          inputs.stdin_is_terminal;
        Printf.sprintf "stdout is terminal: %b"
          inputs.stdout_is_terminal;
        Printf.sprintf "stderr is terminal: %b"
          inputs.stderr_is_terminal;
      ]
    @ [
        (match inputs.terminal_size with
        | Ok (columns, rows) ->
            Printf.sprintf "terminal size: %dx%d" columns rows
        | Error err ->
            Printf.sprintf "terminal size: unavailable (%s)" err);
      ]
    @ env_rows terminal_dimension_env_vars
    @ [ "color output: " ^ color_output_summary_of_inputs inputs ]
    @ env_rows color_env_vars @ inputs.terminfo_details
    @ (match locale with
      | Some l -> [ "effective locale: " ^ l ]
      | None -> [])
    @ push_presence_env_values inputs.env_present
        remote_terminal_env_vars
    @ inputs.tmux_details @ inputs.windows_console_details
  in
  let issues = ref [] in
  let push issue = issues := !issues @ [ issue ] in
  if inputs.term_is_dumb then
    push
      (if inputs.stdin_is_terminal || inputs.stdout_is_terminal then
         {
           term_severity = Status_fail;
           term_cause =
             "TERM=dumb - colors and cursor control are disabled";
           term_measured = Some "TERM=dumb";
           term_expected =
             Some "TERM=xterm-256color or another real terminal type";
           term_remedy =
             Some "set TERM to a real value, for example xterm-256color";
           term_fields = [ "TERM" ];
         }
       else
         {
           term_severity = Status_warning;
           term_cause =
             "TERM=dumb - colors and cursor control are disabled in \
              this non-interactive run";
           term_measured = Some "TERM=dumb";
           term_expected = None;
           term_remedy = None;
           term_fields = [ "TERM" ];
         });
  (match locale with
  | Some locale when is_non_utf8_locale locale ->
      push
        {
          term_severity = Status_warning;
          term_cause =
            "locale is not UTF-8 - unicode glyphs may render \
             incorrectly";
          term_measured = Some locale;
          term_expected = Some "UTF-8 locale, for example en_US.UTF-8";
          term_remedy =
            Some "export LANG=en_US.UTF-8 or another UTF-8 locale";
          term_fields = [ "effective locale" ];
        }
  | _ -> ());
  if inputs.terminfo_unreadable then
    push
      {
        term_severity = Status_fail;
        term_cause =
          "TERMINFO unreadable - terminal capabilities are unknown";
        term_measured = None;
        term_expected = Some "readable terminfo file or directory";
        term_remedy =
          Some "check that $TERMINFO points to a readable directory";
        term_fields = [ "TERMINFO"; "TERMINFO_DIRS entry" ];
      };
  List.iter push (terminal_size_issues inputs);
  (* Stable sort by descending severity (upstream
     sort_by_key Reverse(severity) is stable). *)
  let rank = function
    | Status_fail -> 2
    | Status_warning -> 1
    | Status_ok -> 0
  in
  let issues =
    List.stable_sort
      (fun a b -> compare (rank b.term_severity) (rank a.term_severity))
      !issues
  in
  let status =
    List.fold_left
      (fun acc issue ->
        if rank issue.term_severity > rank acc then issue.term_severity
        else acc)
      Status_ok issues
  in
  {
    terminal_status = status;
    terminal_summary =
      (match issues with
      | first :: _ -> first.term_cause
      | [] -> "terminal metadata was detected");
    terminal_details = details;
    terminal_issues = issues;
  }
