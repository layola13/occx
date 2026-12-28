(* Runtime auth binding, workspace routing, request preparation,
   shared provider state, models-cache identity.
   Upstream: model-provider/src/{runtime_auth,workspace_routing,
   request_setup,request_preparation,client_auth,local_auth,
   shared_state,models_identity,auth}.rs,
   http-client/src/openai_endpoints.rs.
   Reuse: Codex_agent_identity assertion signing,
   Codex_provider_runtime surfaces, Codex_encoding_utilities SHA-256. *)

module U = Codex_encoding_utilities
module Info = Codex_provider_info

let account_routing_header = "x-openai-account-routing-override"
let chatgpt_account_id_header = Codex_http_client.chatgpt_account_id_header
let openai_organization_header = "openai-organization"
let openai_project_header = "openai-project"

let header_value headers name =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = name then Some v else None)
    headers

let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

(* ---------- openai_endpoints.rs ---------- *)

type openai_destination = Supported | Unsupported | Other

let is_allowed_chatgpt_host host =
  host = "chatgpt.com" || host = "chat.openai.com"
  || host = "chatgpt-staging.com"
  || ends_with host ".chatgpt.com"
  || ends_with host ".chatgpt-staging.com"

let classify_openai_api_url destination =
  match Codex_http_client.parse_url destination with
  | None -> Other
  | Some url -> (
      match url.Codex_http_client.host with
      | None -> Other
      | Some raw_host ->
          let host =
            if ends_with raw_host "." then
              String.sub raw_host 0 (String.length raw_host - 1)
            else raw_host
          in
          let openai_owned =
            List.exists
              (fun domain ->
                let trimmed = U.trim_end_matches '.' host in
                trimmed = domain || ends_with trimmed ("." ^ domain))
              [ "openai.com"; "openai.org"; "openai-staging.com"; "chatgpt.com";
                "chatgpt-staging.com" ]
          in
          if not openai_owned then Other
          else
            let supported_host =
              List.mem host
                [ "api.openai.com"; "gov.api.openai.com"; "us.api.openai.com";
                  "eu.api.openai.com"; "au.api.openai.com"; "ca.api.openai.com";
                  "jp.api.openai.com"; "in.api.openai.com"; "sg.api.openai.com";
                  "kr.api.openai.com"; "gb.api.openai.com"; "ae.api.openai.com";
                  "mtls.api.openai.com"; "mtls-us.api.openai.com";
                  "mtls-eu.api.openai.com"; "api.openai.org";
                  "api.openai-staging.com" ]
              || is_allowed_chatgpt_host host
            in
            let port_ok =
              match url.Codex_http_client.port with
              | None -> true
              | Some 443 -> true
              | Some _ -> false
            in
            if
              supported_host && url.Codex_http_client.scheme = "https" && port_ok
              && url.Codex_http_client.username = ""
              && url.Codex_http_client.password = None
            then Supported
            else Unsupported)

let is_openai_api_url destination =
  classify_openai_api_url destination = Supported

(* ---------- workspace_routing.rs ---------- *)

type workspace_routing = {
  backend_origin : string;
  account_routing_override : string;
}

type workspace_routing_context = {
  chatgpt_base_url : string;
  mutable previously_routed : bool;
  session : Codex_saved_accounts.workspace_routing option;
}

let workspace_routing_context_new chatgpt_base_url =
  { chatgpt_base_url; previously_routed = false; session = None }

let workspace_routing_context_with_session context session =
  { context with session = Some session }

let apply_workspace_routing ~base_url ~headers routing =
  match
    ( Codex_http_client.parse_url base_url,
      Codex_http_client.parse_url routing.backend_origin )
  with
  | None, _ -> Error ("invalid base url: " ^ base_url)
  | _, None -> Error "invalid workspace backend origin"
  | Some url, Some backend ->
      if
        backend.Codex_http_client.scheme <> "https"
        || backend.Codex_http_client.host = None
        || backend.Codex_http_client.username <> ""
        || backend.Codex_http_client.password <> None
        || (backend.Codex_http_client.path <> "/"
        && backend.Codex_http_client.path <> "")
        || backend.Codex_http_client.query <> None
        || backend.Codex_http_client.fragment <> None
      then Error "invalid workspace backend origin"
      else
        let header =
          match routing.account_routing_override with
          | "NO_CONSTRAINT" -> Ok None
          | "us" | "us_cr" -> Ok (Some routing.account_routing_override)
          | _ -> Error "invalid workspace routing override"
        in
        (match header with
         | Error e -> Error e
         | Ok header ->
             let host = Option.value backend.Codex_http_client.host ~default:"" in
             let port_part =
               match backend.Codex_http_client.port with
               | Some port -> ":" ^ string_of_int port
               | None -> ""
             in
             let path = if url.Codex_http_client.path = "" then "/" else url.Codex_http_client.path in
             let query_part =
               match url.Codex_http_client.query with
               | Some q -> "?" ^ q
               | None -> ""
             in
             let fragment_part =
               match url.Codex_http_client.fragment with
               | Some f -> "#" ^ f
               | None -> ""
             in
             let new_base_url =
               "https://" ^ host ^ port_part ^ path ^ query_part ^ fragment_part
             in
             let headers =
               List.filter
                 (fun (k, _) ->
                   String.lowercase_ascii k <> account_routing_header)
                 headers
             in
             let headers =
               match header with
               | Some value -> headers @ [ (account_routing_header, value) ]
               | None -> headers
             in
             Ok (new_base_url, headers))

type redirect_policy = Default_redirect | Reject_redirect

type resolved_responses_provider = {
  base_url : string;
  headers : (string * string) list;
  redirect_policy : redirect_policy;
}

type responses_connection_key = {
  key_base_url : string;
  routing_header : string option;
  auth_revision : int64 option;
}

let responses_connection_key ~base_url ~headers ~auth_revision =
  {
    key_base_url = base_url;
    routing_header = header_value headers account_routing_header;
    auth_revision;
  }

(* ---------- runtime_auth.rs ---------- *)

type platform_resource_selection = {
  organization_id : string option;
  project_id : string option;
}

let resource_selection headers =
  {
    organization_id = header_value headers openai_organization_header;
    project_id = header_value headers openai_project_header;
  }

type actor_info =
  | Chatgpt_actor of { account_id : string; user_id : string option }
  | Platform_actor of { organization_id : string; project_id : string option }

let validate_runtime_selectors headers actor =
  let validate name expected =
    match header_value headers name with
    | Some value when Some value <> expected ->
        Error
          (Printf.sprintf "configured %s does not match the registered runtime"
             name)
    | _ -> Ok ()
  in
  let ( >>= ) = Result.bind in
  match actor with
  | Chatgpt_actor { account_id; _ } ->
      validate chatgpt_account_id_header (Some account_id) >>= fun () ->
      validate openai_organization_header None >>= fun () ->
      validate openai_project_header None
  | Platform_actor { organization_id; _ } ->
      validate chatgpt_account_id_header None >>= fun () ->
      validate openai_organization_header (Some organization_id)

let validate_runtime_destination destination =
  match destination with
  | Some url when classify_openai_api_url url = Unsupported ->
      Error "runtime auth does not support this OpenAI endpoint"
  | _ -> Ok ()

let validate_runtime_environment ~registration_url ~destination =
  let registration_host =
    match Codex_http_client.parse_url registration_url with
    | Some url -> Option.map (U.trim_end_matches '.') url.Codex_http_client.host
    | None -> None
  in
  match registration_host with
  | Some "auth.openai.com" | Some "auth.api.openai.org" ->
      let registration_is_staging =
        registration_host = Some "auth.api.openai.org"
      in
      let destination_is_staging =
        match destination with
        | None -> Ok false
        | Some destination -> (
            match Codex_http_client.parse_url destination with
            | None -> Error "invalid runtime auth destination"
            | Some url ->
                let host =
                  U.trim_end_matches '.'
                    (Option.value url.Codex_http_client.host ~default:"")
                in
                Ok
                  (List.mem host
                     [ "api.openai.org"; "api.openai-staging.com";
                       "chatgpt-staging.com" ]
                  || ends_with host ".chatgpt-staging.com"))
      in
      (match destination_is_staging with
       | Error e -> Error e
       | Ok staging ->
           if registration_is_staging <> staging then
             Error
               "Requests must use the same production or staging environment \
                as runtime registration"
           else Ok ())
  | _ -> Ok ()

type runtime_provider_selection =
  | Bind_api_key of string
  | Bind_credentials
  | Runtime_unsupported of string

let runtime_unsupported_message =
  "runtime auth requires the model provider's selected OpenAI credential"

let select_runtime_provider (info : Info.t) ~has_credentials ~bearer_token =
  if info.Info.aws <> None then Runtime_unsupported runtime_unsupported_message
  else if not has_credentials then
    Runtime_unsupported runtime_unsupported_message
  else
    match bearer_token with
    | Some token -> Bind_api_key token
    | None ->
        if (not info.Info.requires_openai_auth) && info.Info.auth = None then
          Runtime_unsupported runtime_unsupported_message
        else Bind_credentials

let runtime_auth_for_url ~has_runtime ~registration_url url =
  if not has_runtime then Ok false
  else
    match validate_runtime_destination (Some url) with
    | Error e -> Error e
    | Ok () ->
        if classify_openai_api_url url <> Supported then Ok false
        else
          (match
             validate_runtime_environment ~registration_url
               ~destination:(Some url)
           with
           | Error e -> Error e
           | Ok () -> Ok true)

(* ---------- auth.rs agent identity provider ---------- *)

let agent_identity_auth_headers (record : Codex_auth_modes.agent_identity_record)
    ~task_id ~account_id ~is_fedramp =
  let headers = [] in
  let headers =
    match
      Codex_agent_identity.authorization_header_for_agent_task
        {
          Codex_agent_identity.agent_runtime_id = record.agent_runtime_id;
          private_key_pkcs8_base64 = record.agent_private_key;
        }
        ~task_id
    with
    | Ok value -> ("authorization", value) :: headers
    | Error _ -> headers
  in
  let headers = (chatgpt_account_id_header, account_id) :: headers in
  let headers =
    if is_fedramp then ("X-OpenAI-Fedramp", "true") :: headers else headers
  in
  List.rev headers

type agent_identity_telemetry = { agent_id : string; task_id : string }

let agent_identity_telemetry
    (record : Codex_auth_modes.agent_identity_record) ~task_id =
  { agent_id = record.agent_runtime_id; task_id }

(* ---------- client_auth.rs ---------- *)

type client_auth =
  | Client_provider of (string * string) list
  | Client_runtime of { mode : string; source_generation : int64 }

let client_auth_set_provider auth headers =
  match auth with
  | Client_provider _ -> Ok (Client_provider headers)
  | Client_runtime _ ->
      Error "cannot replace credentials on a runtime-bound client"

let client_auth_validate_destination auth ~base_url ~url =
  match auth with
  | Client_provider _ -> Ok ()
  | Client_runtime _ -> (
      match validate_runtime_destination (Some url) with
      | Error e -> Error e
      | Ok () ->
          if is_openai_api_url url then Ok ()
          else
            let origin value =
              match Codex_http_client.parse_url value with
              | Some parsed ->
                  Some
                    ( parsed.Codex_http_client.scheme,
                      parsed.Codex_http_client.host,
                      parsed.Codex_http_client.port )
              | None -> None
            in
            if origin url = origin base_url && origin url <> None then Ok ()
            else
              Error
                "runtime-authenticated clients cannot send requests to \
                 another provider")

(* ---------- request_preparation.rs ---------- *)

type auth_change_state = { owner_generation : int64; generation : int64 }

type request_auth_change = Unchanged | Credentials_changed | Owner_changed

let compare_for_request ~before ~after =
  if after.owner_generation <> before.owner_generation then Owner_changed
  else if after.generation <> before.generation then Credentials_changed
  else Unchanged

let prepare_provider_request ~check_auth ~auth_state ~prepare =
  let before = ref (auth_state ()) in
  let rec loop () =
    match prepare !before with
    | Error e -> Error e
    | Ok prepared ->
        if not check_auth then Ok prepared
        else
          let after = auth_state () in
          let change =
            match (!before, after) with
            | Some b, Some a -> compare_for_request ~before:b ~after:a
            | None, None -> Unchanged
            | _ -> Owner_changed
          in
          (match change with
           | Unchanged -> Ok prepared
           | Credentials_changed ->
               before := after;
               loop ()
           | Owner_changed ->
               Error "account changed while preparing model request")
  in
  loop ()

(* ---------- request_setup.rs redirect policy ---------- *)

let http_redirect_policy ~headers ~redirect_policy =
  if header_value headers account_routing_header <> None then Reject_redirect
  else redirect_policy

let gateway_rejects_redirects (info : Info.t) =
  match info.Info.gateway_oauth with
  | Some gateway -> Codex_provider_info.gateway_rejects_redirects gateway
  | None -> false

(* ---------- shared_state.rs ---------- *)

type 'a shared_cache = { mutable entries : (string * 'a Weak.t) list }

let shared_cache_create () = { entries = [] }

let shared_cache_get_or_create cache key create =
  cache.entries <-
    List.filter
      (fun (_, weak) -> Weak.check weak 0)
      cache.entries;
  match List.assoc_opt key cache.entries with
  | Some weak -> (
      match Weak.get weak 0 with
      | Some value -> value
      | None ->
          let value = create () in
          let weak = Weak.create 1 in
          Weak.set weak 0 (Some value);
          cache.entries <- (key, weak) :: List.remove_assoc key cache.entries;
          value)
  | None ->
      let value = create () in
      let weak = Weak.create 1 in
      Weak.set weak 0 (Some value);
      cache.entries <- (key, weak) :: cache.entries;
      value

(* ---------- models_identity.rs ---------- *)

let debug_option_string = function
  | None -> "None"
  | Some value -> Printf.sprintf "Some(%S)" value

let models_cache_identity ~name ~base_url ~model_catalog_url ~query_params
    ~requires_openai_auth ~has_command_auth ~auth_mode_debug ~account_id
    ~chatgpt_user_id ~account_email ~plan_type ~plan_type_raw ~is_fedramp
    ~headers ~gateway_oauth_json =
  let buf = Buffer.create 512 in
  let field value =
    let len = String.length value in
    for i = 0 to 7 do
      Buffer.add_char buf (Char.chr ((len lsr (8 * i)) land 0xff))
    done;
    Buffer.add_string buf value
  in
  field "models-cache-v1";
  field name;
  field base_url;
  (match model_catalog_url with
   | Some url ->
       field "model_catalog_url";
       field url
   | None -> ());
  let query = List.sort compare query_params in
  let count_field count =
    let bytes = Bytes.create 8 in
    for i = 0 to 7 do
      Bytes.set bytes i (Char.chr ((count lsr (8 * i)) land 0xff))
    done;
    field (Bytes.to_string bytes)
  in
  count_field (List.length query);
  List.iter
    (fun (k, v) ->
      field k;
      field v)
    query;
  field (if requires_openai_auth then "\001" else "\000");
  field (if has_command_auth then "\001" else "\000");
  field auth_mode_debug;
  (match auth_mode_debug with
   | "None" -> ()
   | _ ->
       field (debug_option_string account_id);
       field (debug_option_string chatgpt_user_id);
       field (debug_option_string account_email);
       field (debug_option_string plan_type);
       field (debug_option_string plan_type_raw);
       field (if is_fedramp then "\001" else "\000"));
  let sorted_headers =
    List.sort
      (fun (a, av) (b, bv) ->
        match String.compare a b with 0 -> String.compare av bv | c -> c)
      headers
  in
  count_field (List.length sorted_headers);
  List.iter
    (fun (k, v) ->
      field k;
      field v)
    sorted_headers;
  (match gateway_oauth_json with
   | Some json -> field json
   | None -> ());
  Codex_bedrock.sha256_hex (Buffer.contents buf)
