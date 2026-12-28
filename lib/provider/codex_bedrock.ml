(* Amazon Bedrock / GCP providers + AWS auth, second-pass.
   Upstream: aws-auth/src/{lib,config,discovery,signing,
   transport}.rs, model-provider/src/amazon_bedrock/{mod,auth,
   auth_refresh,catalog,credential_export,error,mantle,region,
   runtime,runtime_catalog}.rs, model-provider/src/gcp/mod.rs.
   Reuse: ococ lib/provider_bedrock.ml (2634 lines) is the
   opencode Bedrock adapter and lib/credential_chain.ml the AWS
   chain mechanism — both carry opencode semantics, so surfaces
   are re-transcribed; SigV4/HMAC mechanics follow the same
   standard algorithm. IMDS/SSO sources in Codex_aws_chain. *)

module U = Codex_encoding_utilities
module Info = Codex_provider_info

(* ---------- HMAC-SHA256 / SigV4 (aws-auth signing.rs) ---------- *)

let hmac_sha256 ~key message =
  let key =
    if String.length key > 64 then U.sha256 key else key
  in
  let key = key ^ String.make (64 - String.length key) '\000' in
  let ipad = String.map (fun c -> Char.chr (Char.code c lxor 0x36)) key in
  let opad = String.map (fun c -> Char.chr (Char.code c lxor 0x5c)) key in
  U.sha256 (opad ^ U.sha256 (ipad ^ message))

let hex_of_bytes s =
  let buf = Buffer.create (String.length s * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    s;
  Buffer.contents buf

let sha256_hex s = hex_of_bytes (U.sha256 s)

type aws_access_keys = {
  access_key_id : string;
  secret_access_key : string;
  session_token : string option;
}

type aws_auth_config = {
  profile : string option;
  region : string option;
  service : string;
}

type aws_auth_error =
  | Empty_service
  | Missing_profile
  | Missing_credentials_provider
  | Missing_region
  | Credentials_error of string
  | Invalid_url of string
  | Signing_failure of string

let aws_auth_error_to_string = function
  | Empty_service -> "AWS service name must not be empty"
  | Missing_profile -> "AWS profile must be configured"
  | Missing_credentials_provider ->
      "AWS SDK config did not resolve a credentials provider"
  | Missing_region -> "AWS SDK config did not resolve a region"
  | Credentials_error msg -> "failed to load AWS credentials: " ^ msg
  | Invalid_url msg -> "request URL is not a valid URL: " ^ msg
  | Signing_failure msg -> "SigV4 signing failed: " ^ msg

let aws_auth_error_is_retryable = function
  | Credentials_error _ -> true
  | _ -> false

(* SigV4 canonical request signing. [amz_date] is YYYYMMDDTHHMMSSZ,
   [date_stamp] YYYYMMDD. Returns headers to add. *)
let sigv4_sign ~keys ~region ~service ~meth ~url ~headers ~body ~amz_date
    ~date_stamp =
  match Codex_http_client.parse_url url with
  | None -> Error (Invalid_url url)
  | Some parsed ->
      let host =
        match parsed.host with
        | Some h -> (
            match parsed.port with
            | Some p -> Printf.sprintf "%s:%d" h p
            | None -> h)
        | None -> ""
      in
      let uri_encode ~encode_slash text =
        let buf = Buffer.create (String.length text) in
        String.iter
          (fun c ->
            if (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
               || (c >= '0' && c <= '9')
               || String.contains "-_.~" c
               || (c = '/' && not encode_slash)
            then Buffer.add_char buf c
            else
              Buffer.add_string buf (Printf.sprintf "%%%02X" (Char.code c)))
          text;
        Buffer.contents buf
      in
      (* aws-sigv4 default percent-encoding mode is Double: an
         already-encoded path/query is encoded again. *)
      let canonical_uri =
        uri_encode ~encode_slash:false
          (if parsed.path = "" then "/" else parsed.path)
      in
      let canonical_query =
        match parsed.query with
        | None -> ""
        | Some q ->
            q |> String.split_on_char '&'
            |> List.filter (fun pair -> pair <> "")
            |> List.map (fun pair ->
                   match String.index_opt pair '=' with
                   | Some i ->
                       ( uri_encode ~encode_slash:true
                           (String.sub pair 0 i),
                         uri_encode ~encode_slash:true
                           (String.sub pair (i + 1)
                              (String.length pair - i - 1)) )
                   | None -> (uri_encode ~encode_slash:true pair, ""))
            |> List.sort compare
            |> List.map (fun (k, v) -> k ^ "=" ^ v)
            |> String.concat "&"
      in
      let signed_headers_list =
        (* a caller-supplied host header is signed as supplied;
           the URL authority only fills an absent host *)
        let base =
          (if
             List.exists
               (fun (k, _) -> String.lowercase_ascii k = "host")
               headers
           then []
           else [ ("host", host) ])
          @ [
              ("x-amz-content-sha256", sha256_hex body);
              ("x-amz-date", amz_date);
            ]
        in
        let base =
          match keys.session_token with
          | Some token -> ("x-amz-security-token", token) :: base
          | None -> base
        in
        let collapse value =
          let value = String.trim value in
          let buf = Buffer.create (String.length value) in
          let in_spaces = ref false in
          String.iter
            (fun c ->
              if c = ' ' then begin
                if not !in_spaces then Buffer.add_char buf ' ';
                in_spaces := true
              end
              else begin
                Buffer.add_char buf c;
                in_spaces := false
              end)
            value;
          Buffer.contents buf
        in
        let extra =
          headers
          |> List.map (fun (k, v) -> (String.lowercase_ascii k, collapse v))
          |> List.filter (fun (k, _) ->
                 k <> "authorization"
                 && not (List.mem_assoc k base))
        in
        (* duplicate header names merge into one canonical line,
           values comma-joined in order *)
        let merged =
          List.fold_left
            (fun acc (k, v) ->
              match List.assoc_opt k acc with
              | Some existing ->
                  List.map
                    (fun (name, value) ->
                      if name = k then (name, existing ^ "," ^ v)
                      else (name, value))
                    acc
              | None -> acc @ [ (k, v) ])
            base extra
        in
        List.sort (fun (a, _) (b, _) -> String.compare a b) merged
      in
      let canonical_headers =
        signed_headers_list
        |> List.map (fun (k, v) -> k ^ ":" ^ v ^ "\n")
        |> String.concat ""
      in
      let signed_headers =
        signed_headers_list |> List.map fst |> String.concat ";"
      in
      let canonical_request =
        String.concat "\n"
          [
            meth;
            canonical_uri;
            canonical_query;
            canonical_headers;
            signed_headers;
            sha256_hex body;
          ]
      in
      let scope =
        Printf.sprintf "%s/%s/%s/aws4_request" date_stamp region service
      in
      let string_to_sign =
        String.concat "\n"
          [
            "AWS4-HMAC-SHA256";
            amz_date;
            scope;
            sha256_hex canonical_request;
          ]
      in
      let k_date =
        hmac_sha256 ~key:("AWS4" ^ keys.secret_access_key) date_stamp
      in
      let k_region = hmac_sha256 ~key:k_date region in
      let k_service = hmac_sha256 ~key:k_region service in
      let k_signing = hmac_sha256 ~key:k_service "aws4_request" in
      let signature =
        hex_of_bytes (hmac_sha256 ~key:k_signing string_to_sign)
      in
      let authorization =
        Printf.sprintf
          "AWS4-HMAC-SHA256 Credential=%s/%s, SignedHeaders=%s, \
           Signature=%s"
          keys.access_key_id scope signed_headers signature
      in
      let out_headers =
        [
          ("authorization", authorization);
          ("x-amz-content-sha256", sha256_hex body);
          ("x-amz-date", amz_date);
        ]
      in
      let out_headers =
        match keys.session_token with
        | Some token -> ("x-amz-security-token", token) :: out_headers
        | None -> out_headers
      in
      Ok out_headers

let amz_date_of_epoch epoch =
  let tm = Unix.gmtime epoch in
  ( Printf.sprintf "%04d%02d%02dT%02d%02d%02dZ" (tm.Unix.tm_year + 1900)
      (tm.Unix.tm_mon + 1) tm.Unix.tm_mday tm.Unix.tm_hour tm.Unix.tm_min
      tm.Unix.tm_sec,
    Printf.sprintf "%04d%02d%02d" (tm.Unix.tm_year + 1900)
      (tm.Unix.tm_mon + 1) tm.Unix.tm_mday )

(* ---------- credential chain (config.rs/discovery.rs) ------- *)

let aws_bearer_token_bedrock_env_var = "AWS_BEARER_TOKEN_BEDROCK"
let aws_access_key_id_env_var = "AWS_ACCESS_KEY_ID"
let aws_secret_access_key_env_var = "AWS_SECRET_ACCESS_KEY"
let aws_session_token_env_var = "AWS_SESSION_TOKEN"
let aws_region_env_var = "AWS_REGION"
let aws_default_region_env_var = "AWS_DEFAULT_REGION"
let aws_profile_env_var = "AWS_PROFILE"

let env_nonempty getenv name =
  match getenv name with
  | Some v when String.trim v <> "" -> Some (String.trim v)
  | _ -> None

let keys_from_env getenv =
  match
    ( env_nonempty getenv aws_access_key_id_env_var,
      env_nonempty getenv aws_secret_access_key_env_var )
  with
  | Some access_key_id, Some secret_access_key ->
      Some
        {
          access_key_id;
          secret_access_key;
          session_token = env_nonempty getenv aws_session_token_env_var;
        }
  | _ -> None

(* Minimal INI parse for ~/.aws/credentials and ~/.aws/config. *)
let parse_ini_file path =
  if not (Sys.file_exists path) then []
  else
    try
      let ic = open_in path in
      let sections = ref [] in
      let current = ref None in
      let rec loop () =
        match input_line ic with
        | line ->
            let line = String.trim line in
            if line = "" || line.[0] = '#' || line.[0] = ';' then loop ()
            else if line.[0] = '[' then begin
              let name =
                String.trim
                  (String.sub line 1
                     (max 0 (String.length line - 2)))
              in
              (* section names stay verbatim: config-file
                 [profile <name>] vs credentials-file [<name>]
                 is a semantic distinction callers resolve *)
              let name = name in
              current := Some name;
              if not (List.mem_assoc name !sections) then
                sections := (name, []) :: !sections;
              loop ()
            end
            else begin
              (match (!current, String.index_opt line '=') with
              | Some section, Some i ->
                  let key =
                    String.lowercase_ascii
                      (String.trim (String.sub line 0 i))
                  in
                  let value =
                    String.trim
                      (String.sub line (i + 1)
                         (String.length line - i - 1))
                  in
                  sections :=
                    List.map
                      (fun (s, kvs) ->
                        if s = section then (s, (key, value) :: kvs)
                        else (s, kvs))
                      !sections
              | _ -> ());
              loop ()
            end
        | exception End_of_file -> close_in ic
      in
      loop ();
      !sections
    with Sys_error _ -> []

let aws_home_dir getenv =
  match env_nonempty getenv "HOME" with
  | Some home -> Filename.concat home ".aws"
  | None -> ".aws"

(* SDK shared-file env overrides win over ~/.aws. *)
let aws_credentials_file getenv =
  match getenv "AWS_SHARED_CREDENTIALS_FILE" with
  | Some path when path <> "" -> path
  | _ -> Filename.concat (aws_home_dir getenv) "credentials"

let aws_config_file getenv =
  match getenv "AWS_CONFIG_FILE" with
  | Some path when path <> "" -> path
  | _ -> Filename.concat (aws_home_dir getenv) "config"

type aws_profile = { name : string; region : string option }

let discover_aws_profiles ?(getenv = Sys.getenv_opt) () =
  let credentials = parse_ini_file (aws_credentials_file getenv) in
  (* [sso-session *] / [services *] config sections are not
     profiles; [profile <name>] was stripped by the INI reader *)
  let config =
    parse_ini_file (aws_config_file getenv)
    |> List.filter_map (fun (name, kvs) ->
           if name = "default" then Some (name, kvs)
           else if String.length name > 8 && String.sub name 0 8 = "profile "
           then
             Some
               ( String.trim (String.sub name 8 (String.length name - 8)),
                 kvs )
           else None)
  in
  let names =
    List.sort_uniq String.compare
      (List.map fst credentials @ List.map fst config)
  in
  let selected =
    match getenv "AWS_PROFILE" with
    | Some profile when profile <> "" -> profile
    | _ -> "default"
  in
  (* selected profile first, then name order; region from the
     merged section (credentials file wins per key) *)
  List.map
    (fun name ->
      let region =
        match List.assoc_opt name credentials with
        | Some kvs -> (
            match List.assoc_opt "region" kvs with
            | Some _ as region -> region
            | None -> (
                match List.assoc_opt name config with
                | Some kvs -> List.assoc_opt "region" kvs
                | None -> None))
        | None -> (
            match List.assoc_opt name config with
            | Some kvs -> List.assoc_opt "region" kvs
            | None -> None)
      in
      { name; region })
    names
  |> List.sort (fun a b ->
         compare (a.name <> selected, a.name) (b.name <> selected, b.name))

let keys_from_profile ?(getenv = Sys.getenv_opt) profile =
  let credentials = parse_ini_file (aws_credentials_file getenv) in
  match List.assoc_opt profile credentials with
  | Some kvs -> (
      match
        ( List.assoc_opt "aws_access_key_id" kvs,
          List.assoc_opt "aws_secret_access_key" kvs )
      with
      | Some access_key_id, Some secret_access_key ->
          Some
            {
              access_key_id;
              secret_access_key;
              session_token = List.assoc_opt "aws_session_token" kvs;
            }
      | _ -> None)
  | None -> None

(* Env+profile fast path; full chain in Codex_aws_chain. *)
let load_credentials ?(getenv = Sys.getenv_opt) (config : aws_auth_config) =
  if String.trim config.service = "" then Error Empty_service
  else
    match keys_from_env getenv with
    | Some keys -> Ok keys
    | None -> (
        let profile =
          match config.profile with
          | Some _ as p -> p
          | None -> env_nonempty getenv aws_profile_env_var
        in
        match profile with
        | Some profile -> (
            match keys_from_profile ~getenv profile with
            | Some keys -> Ok keys
            | None -> Error Missing_credentials_provider)
        | None -> (
            match keys_from_profile ~getenv "default" with
            | Some keys -> Ok keys
            | None -> Error Missing_credentials_provider))

let resolve_region ?(getenv = Sys.getenv_opt) (config : aws_auth_config) =
  match config.region with
  | Some region -> Ok region
  | None -> (
      match env_nonempty getenv aws_region_env_var with
      | Some region -> Ok region
      | None -> (
          match env_nonempty getenv aws_default_region_env_var with
          | Some region -> Ok region
          | None -> (
              let profile =
                match config.profile with
                | Some p -> p
                | None ->
                    Option.value (env_nonempty getenv aws_profile_env_var)
                      ~default:"default"
              in
              let profiles = discover_aws_profiles ~getenv () in
              match
                List.find_opt (fun (p : aws_profile) -> p.name = profile)
                  profiles
              with
              | Some { region = Some region; _ } -> Ok region
              | _ -> Error Missing_region)))

(* ---------- mantle.rs / runtime.rs ---------- *)

let bedrock_mantle_service_name = "bedrock-mantle"
let bedrock_runtime_service_name = "bedrock"

let bedrock_mantle_supported_regions =
  [
    "us-east-2";
    "us-east-1";
    "us-west-2";
    "ap-southeast-3";
    "ap-south-1";
    "ap-northeast-1";
    "eu-central-1";
    "eu-west-1";
    "eu-west-2";
    "eu-south-1";
    "eu-north-1";
    "sa-east-1";
  ]

let bedrock_gov_cloud_supported_regions = [ "us-gov-east-1"; "us-gov-west-1" ]

let is_amazon_bedrock_gov_cloud_region region =
  List.mem region bedrock_gov_cloud_supported_regions

let is_supported_amazon_bedrock_region region =
  List.mem region bedrock_mantle_supported_regions
  || is_amazon_bedrock_gov_cloud_region region

let bedrock_mantle_base_url region =
  if is_supported_amazon_bedrock_region region then
    Ok (Printf.sprintf "https://bedrock-mantle.%s.api.aws/openai/v1" region)
  else
    Error
      (Printf.sprintf "Fatal error: Amazon Bedrock does not support region `%s`" region)

let bedrock_runtime_base_url region =
  Ok
    (Printf.sprintf "https://bedrock-runtime.%s.amazonaws.com/openai/v1" region)

type bedrock_endpoint = Mantle | Runtime

let bedrock_service_name = function
  | Mantle -> bedrock_mantle_service_name
  | Runtime -> bedrock_runtime_service_name

(* auth.rs BedrockAuthSource: precedence is command auth, then
   credential export, then a configured AWS profile, then
   Codex-managed Bedrock credentials, then the bearer-token
   env var, then static env access keys, then the AWS SDK
   chain.  A lower-precedence credential must never shadow a
   configured higher one (fail-open routing). *)
type bedrock_auth_source =
  | Command_bearer_token
  | Credential_export
  | Configured_aws_profile
  | Managed_bearer_token
  | Managed_access_keys
  | Env_bearer_token
  | Env_aws_credentials
  | Aws_sdk

let bedrock_auth_source (info : Info.t) ~managed_auth
    ?(getenv = Sys.getenv_opt) () =
  let aws = info.aws in
  if Info.has_command_auth info then Command_bearer_token
  else if
    match aws with
    | Some aws -> aws.credential_export <> None
    | None -> false
  then Credential_export
  else if
    match aws with Some aws -> aws.profile <> None | None -> false
  then Configured_aws_profile
  else
    match managed_auth with
    | Some (Codex_auth_modes.Bedrock_api_key_auth _) -> Managed_bearer_token
    | Some (Codex_auth_modes.Bedrock_access_keys_auth _) ->
        Managed_access_keys
    | _ ->
        if env_nonempty getenv aws_bearer_token_bedrock_env_var <> None
        then Env_bearer_token
        else if
          env_nonempty getenv aws_access_key_id_env_var <> None
          && env_nonempty getenv aws_secret_access_key_env_var <> None
        then Env_aws_credentials
        else Aws_sdk

let bedrock_auth_source_of_env ?(getenv = Sys.getenv_opt) () =
  if env_nonempty getenv aws_bearer_token_bedrock_env_var <> None then
    Env_bearer_token
  else Aws_sdk

(* mantle.rs region_from_config: trimmed, empty is absent. *)
let bedrock_region_from_config (aws : Info.model_provider_aws_auth_info) =
  match aws.region with
  | Some region ->
      let region = String.trim region in
      if region = "" then None else Some region
  | None -> None

(* auth.rs bearer_token_region: configured region, then
   AWS_REGION, then AWS_DEFAULT_REGION (trimmed non-empty);
   missing is a fatal error naming all three sources. *)
let bedrock_bearer_token_region (aws : Info.model_provider_aws_auth_info)
    ?(getenv = Sys.getenv_opt) () =
  match bedrock_region_from_config aws with
  | Some region -> Ok region
  | None -> (
      match env_nonempty getenv aws_region_env_var with
      | Some region -> Ok region
      | None -> (
          match env_nonempty getenv aws_default_region_env_var with
          | Some region -> Ok region
          | None ->
              Error
                "Fatal error: Amazon Bedrock bearer token auth requires \
                 `model_providers.amazon-bedrock.aws.region`, \
                 `AWS_REGION`, or `AWS_DEFAULT_REGION`"))

(* auth.rs remove_headers_not_preserved_by_bedrock_mantle:
   every snake_case header name is dropped before SigV4
   signing; hyphenated names survive. *)
let remove_headers_not_preserved_by_bedrock_mantle headers =
  List.filter (fun (name, _) -> not (String.contains name '_')) headers

(* error.rs wording *)
let credential_export_config_error_prefix =
  "AWS credential export configuration error:"

let bedrock_expired_signature_message =
  "Amazon Bedrock rejected the request because its AWS signature has \
   expired. Refresh your AWS credentials and retry. If \
   `AWS_BEARER_TOKEN_BEDROCK` is set, update or unset it, then restart \
   Codex"

(* error.rs is_refreshable_auth_error *)
let is_refreshable_auth_error ~status ~body =
  if status = 401 then true
  else if status = 403 then
    let lower = String.lowercase_ascii body in
    List.exists
      (fun code ->
        let n = String.length lower and m = String.length code in
        let rec go i =
          i + m <= n && (String.sub lower i m = code || go (i + 1))
        in
        go 0)
      [ "expiredtoken"; "unrecognizedclientexception"; "invalidclienttokenid" ]
  else false

(* catalog.rs: bundled slugs mapped to Bedrock model ids,
   context window override. *)
let gpt_5_bedrock_context_window = 272_000L

let bedrock_model_id_of_slug slug =
  List.assoc_opt slug Info.bedrock_model_ids

let bedrock_runtime_model_id_of_slug slug =
  match List.assoc_opt slug Info.bedrock_runtime_global_model_ids with
  | Some _ as id -> id
  | None -> bedrock_model_id_of_slug slug

let bedrock_catalog_slugs =
  List.map fst Info.bedrock_model_ids

(* credential_export.rs: exported JSON shape is PascalCase
   (AccessKeyId/SecretAccessKey/SessionToken/Expiration), either
   bare (process) or wrapped in STS {Credentials: {...}}; empty
   access keys are rejected and decode failures never quote the
   credential values.  (Round 31 fix: this previously read
   snake_case keys upstream never emits.) *)
let parse_exported_credentials body =
  let invalid =
    Error "AWS credential export returned invalid credentials JSON"
  in
  match Codex_json.of_string body with
  | Error _ -> invalid
  | Ok j ->
      let exported json =
        match
          ( Codex_json.get_string "AccessKeyId" json,
            Codex_json.get_string "SecretAccessKey" json )
        with
        | Some access_key_id, Some secret_access_key ->
            if
              String.trim access_key_id = ""
              || String.trim secret_access_key = ""
            then
              Error "AWS credential export returned empty access keys"
            else
              Ok
                {
                  access_key_id;
                  secret_access_key;
                  session_token = Codex_json.get_string "SessionToken" json;
                }
        | _ -> invalid
      in
      (match Codex_json.get "Credentials" j with
      | Some credentials -> (
          match exported credentials with
          | Ok _ as ok -> ok
          | Error _ -> exported j)
      | None -> exported j)

(* ---------- gcp/mod.rs ---------- *)

let google_cloud_project_env_var = "GOOGLE_CLOUD_PROJECT"
let google_cloud_location_env_var = "GOOGLE_CLOUD_LOCATION"
let default_google_cloud_location = "global"

let gcp_capabilities =
  {
    Codex_provider_runtime.reasoning_summaries = false;
    image_generation = false;
    web_search = false;
    external_web_access = false;
    remote_compaction = Info.V2;
  }

let gcp_approval_review_preferred_model = "gpt-6-luna"
let gcp_memory_extraction_preferred_model = "gpt-6-luna"
let gcp_memory_consolidation_preferred_model = "gpt-6.1-terra"

let gcp_catalog_slugs =
  [
    "gpt-6-astra";
    "gpt-6-luna";
    "gpt-6.1-sol";
    "gpt-6.1-terra";
    "gpt-6.2-astra";
    "gpt-6.2-sol";
    "gpt-6.3-astra";
  ]

let gcp_credentials_unavailable_message =
  "Google Cloud credentials are unavailable or expired. Run `gcloud auth \
   application-default login` to reauthenticate."

let vertex_base_url (info : Info.t) ~environment_project
    ~environment_location =
  let project =
    match info.project_id with
    | Some p -> Some (String.trim p)
    | None -> (
        match environment_project with
        | Some p when String.trim p <> "" -> Some (String.trim p)
        | _ -> None)
  in
  match project with
  | None ->
      Error
        (Printf.sprintf
           "Missing environment variable: `%s`. Set \
            model_providers.gcp.project_id or GOOGLE_CLOUD_PROJECT to \
            your Google Cloud project ID, or configure \
            model_providers.gcp.base_url."
           google_cloud_project_env_var)
  | Some project ->
      let location =
        match info.location with
        | Some l -> String.trim l
        | None -> (
            match environment_location with
            | Some l when String.trim l <> "" -> String.trim l
            | _ -> default_google_cloud_location)
      in
      let valid value =
        value <> ""
        && String.for_all
             (fun c ->
               (c >= 'a' && c <= 'z')
               || (c >= 'A' && c <= 'Z')
               || (c >= '0' && c <= '9')
               || c = '-')
             value
      in
      let project_name =
        if info.project_id <> None then "model_providers.gcp.project_id"
        else google_cloud_project_env_var
      in
      let location_name =
        if info.location <> None then "model_providers.gcp.location"
        else google_cloud_location_env_var
      in
      if not (valid project) then
        Error
          (Printf.sprintf
             "%s must be non-empty and contain only ASCII letters, \
              digits, and hyphens"
             project_name)
      else if not (valid location) then
        Error
          (Printf.sprintf
             "%s must be non-empty and contain only ASCII letters, \
              digits, and hyphens"
             location_name)
      else
        Ok
          (Printf.sprintf
             "https://aiplatform.googleapis.com/v1/projects/%s/locations/%s/publishers/openai/v1"
             project location)

(* Full chain (IMDS/ECS/SSO/STS/process): Codex_aws_chain.load_credentials_chain. *)

(* ---------- error.rs map_api_error (pure classification) ---------- *)

type bedrock_mapped_error =
  | Bedrock_invalid_request of string
  | Bedrock_expired_signature of { retry_after_seconds : float option }
  | Bedrock_other

(* Build errors carrying the credential-export prefix become
   InvalidRequest verbatim; a 401 whose body contains
   "Signature expired:" gets the expired-signature user message
   (retry_after preserved). *)
let map_bedrock_api_error ~build_message ~status ~body ~retry_after_seconds =
  match build_message with
  | Some message
    when String.length message
         >= String.length credential_export_config_error_prefix
         && String.sub message 0
              (String.length credential_export_config_error_prefix)
            = credential_export_config_error_prefix ->
      Bedrock_invalid_request message
  | _ ->
      let contains haystack needle =
        let n = String.length haystack and m = String.length needle in
        let rec go i =
          i + m <= n && (String.sub haystack i m = needle || go (i + 1))
        in
        go 0
      in
      if status = Some 401 && contains body "Signature expired:" then
        Bedrock_expired_signature { retry_after_seconds }
      else Bedrock_other

(* is_refreshable_auth_error, Build/Network arm: credential load
   failures refresh; HTTP arm is is_refreshable_auth_error. *)
let is_refreshable_credential_load_error message =
  let prefix = "failed to load AWS credentials:" in
  String.length message >= String.length prefix
  && String.sub message 0 (String.length prefix) = prefix

(* ---------- gcp/mod.rs catalog shaping ---------- *)

(* capabilities.rs remove_persistent_effort *)
let remove_persistent_effort (model : Codex_models.model_info) =
  {
    model with
    Codex_models.supported_reasoning_levels =
      List.filter
        (fun (level : Codex_models.reasoning_effort_preset) ->
          level.effort <> Codex_models.Persistent)
        model.supported_reasoning_levels;
    default_reasoning_level =
      (match model.default_reasoning_level with
      | Some Codex_models.Persistent -> None
      | other -> other);
  }

(* Vertex catalog: bundled models filtered to gcp_catalog_slugs
   (explicit config catalogs keep their models), then per model:
   persistent effort removed, Fast tiers (fast/priority) removed
   from speed + service tiers, fast default tier cleared,
   apply_patch tool disabled, gpt-6.3-astra loses audio input. *)
let gcp_shape_model (model : Codex_models.model_info) =
  let is_fast tier = tier = "fast" || tier = "priority" in
  let model = remove_persistent_effort model in
  {
    model with
    Codex_models.additional_speed_tiers =
      List.filter
        (fun tier -> not (is_fast tier))
        model.additional_speed_tiers;
    service_tiers =
      List.filter
        (fun (tier : Codex_models.model_service_tier) ->
          not (is_fast tier.id))
        model.service_tiers;
    default_service_tier =
      (match model.default_service_tier with
      | Some tier when is_fast tier -> None
      | other -> other);
    apply_patch_tool_type = None;
    input_modalities =
      (if model.slug = "gpt-6.3-astra" then
         List.filter
           (fun modality -> modality <> Codex_models.Audio)
           model.input_modalities
       else model.input_modalities);
  }

let gcp_models_catalog ~explicit_catalog models =
  let models =
    if explicit_catalog then models
    else
      List.filter
        (fun (model : Codex_models.model_info) ->
          List.mem model.slug gcp_catalog_slugs)
        models
  in
  List.map gcp_shape_model models

(* runtime_base_url: explicit base_url wins; else Vertex URL
   from env project/location. *)
let gcp_runtime_base_url (info : Info.t) ~environment_project
    ~environment_location =
  match info.base_url with
  | Some base_url -> Ok (Some base_url)
  | None ->
      Result.map Option.some
        (vertex_base_url info ~environment_project ~environment_location)

(* ---------- auth_refresh.rs AwsAuthRecovery ----------
   Shared reauthentication command across Bedrock providers:
   only `aws` may run; concurrent refreshes serialize on a
   1-permit semaphore and a generation counter lets waiters
   skip work another caller already completed. Interactive
   stdin is inherited (prompts visible), otherwise null;
   stdout goes to stderr so app-server JSON-RPC stdout is
   never corrupted, stderr is inherited, kill on drop /
   timeout. New code: ococ has no aws-refresh equivalent
   (checked lib/*.ml); process spawning follows the ococ
   external-bearer runner shape in Codex_auth_modes. *)

type aws_auth_recovery = {
  recovery_config : Info.aws_auth_refresh_config;
  mutable recovery_generation : int;
  recovery_lock : Mutex.t;
}

let aws_auth_recovery_create config =
  { recovery_config = config; recovery_generation = 0; recovery_lock = Mutex.create () }

(* Exit status Display (std::process::ExitStatus on Unix):
   "exit status: N" / "signal: N (SIG...)" *)
let exit_status_display status =
  match status with
  | Unix.WEXITED code -> Printf.sprintf "exit status: %d" code
  | Unix.WSIGNALED signal ->
      Printf.sprintf "signal: %d (%s)" signal
        (match signal with
         | 1 -> "SIGHUP"
         | 2 -> "SIGINT"
         | 3 -> "SIGQUIT"
         | 6 -> "SIGABRT"
         | 8 -> "SIGFPE"
         | 9 -> "SIGKILL"
         | 11 -> "SIGSEGV"
         | 13 -> "SIGPIPE"
         | 14 -> "SIGALRM"
         | 15 -> "SIGTERM"
         | _ -> "SIG?")
  | Unix.WSTOPPED signal -> Printf.sprintf "stopped (signal: %d)" signal

let aws_auth_refresh_run recovery =
  let config = recovery.recovery_config in
  if config.Info.refresh_command <> "aws" then
    Error "AWS auth refresh command must be `aws`"
  else begin
    let generation = recovery.recovery_generation in
    Mutex.lock recovery.recovery_lock;
    Fun.protect
      ~finally:(fun () -> Mutex.unlock recovery.recovery_lock)
      (fun () ->
        if recovery.recovery_generation <> generation then Ok ()
        else begin
          let interactive = Unix.isatty Unix.stdin in
          let stdin = if interactive then Unix.stdin else Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0 in
          let result =
            try
              let pid =
                Unix.create_process config.Info.refresh_command
                  (Array.of_list
                     (config.Info.refresh_command :: config.Info.refresh_args))
                  stdin Unix.stderr Unix.stderr
              in
              let deadline =
                Unix.gettimeofday ()
                +. (Int64.to_float config.Info.refresh_timeout_ms /. 1000.0)
              in
              let rec wait () =
                match Unix.waitpid [ Unix.WNOHANG ] pid with
                | 0, _ ->
                    if Unix.gettimeofday () >= deadline then begin
                      (try Unix.kill pid Sys.sigkill with _ -> ());
                      let _, status = Unix.waitpid [] pid in
                      ignore status;
                      Error
                        (Printf.sprintf
                           "AWS auth refresh command timed out after %Ld ms"
                           config.Info.refresh_timeout_ms)
                    end
                    else begin
                      Unix.sleepf 0.01;
                      wait ()
                    end
                | _, Unix.WEXITED 0 ->
                    recovery.recovery_generation <-
                      recovery.recovery_generation + 1;
                    Ok ()
                | _, status ->
                    Error
                      (Printf.sprintf "AWS auth refresh command exited with %s"
                         (exit_status_display status))
              in
              wait ()
            with Unix.Unix_error (error, _, _) ->
              Error
                (Printf.sprintf "failed to run AWS auth refresh command `%s`: %s"
                   config.Info.refresh_command (Unix.error_message error))
          in
          if not interactive then Unix.close stdin;
          result
        end)
  end

(* error.rs map_api_error, full outcome: credential-export
   Build prefix -> InvalidRequest verbatim; 401 +
   "Signature expired:" in body -> UnexpectedStatus with the
   expired-signature user message and retry_after preserved;
   otherwise the codex-api mapping passes through. *)
type bedrock_api_error_input =
  | Bedrock_build_error of string
  | Bedrock_http_error of {
      bedrock_status : int;
      bedrock_body : string;
      bedrock_retry_after_seconds : float option;
    }
  | Bedrock_other_error of string

type bedrock_api_error_output =
  | Bedrock_invalid_request_message of string
  | Bedrock_unexpected_status of {
      bedrock_status : int;
      bedrock_body : string;
      bedrock_user_message : string option;
      bedrock_retry_after_seconds : float option;
    }
  | Bedrock_passthrough of string

let map_bedrock_api_error_full = function
  | Bedrock_build_error message
    when U.starts_with ~prefix:credential_export_config_error_prefix message ->
      Bedrock_invalid_request_message message
  | Bedrock_http_error { bedrock_status = 401; bedrock_body; bedrock_retry_after_seconds }
    when U.contains_substring bedrock_body "Signature expired:" ->
      Bedrock_unexpected_status
        {
          bedrock_status = 401;
          bedrock_body;
          bedrock_user_message = Some bedrock_expired_signature_message;
          bedrock_retry_after_seconds;
        }
  | Bedrock_build_error message -> Bedrock_passthrough message
  | Bedrock_http_error { bedrock_status; bedrock_body; bedrock_retry_after_seconds } ->
      Bedrock_unexpected_status
        {
          bedrock_status;
          bedrock_body;
          bedrock_user_message = None;
          bedrock_retry_after_seconds;
        }
  | Bedrock_other_error message -> Bedrock_passthrough message

(* is_refreshable_auth_error over TransportError variants *)
type bedrock_transport_error =
  | Bedrock_transport_build of string
  | Bedrock_transport_network of string
  | Bedrock_transport_http of { status : int; body : string option }

let is_refreshable_bedrock_transport_error = function
  | Bedrock_transport_build message | Bedrock_transport_network message ->
      is_refreshable_credential_load_error message
  | Bedrock_transport_http { status; body } ->
      is_refreshable_auth_error ~status ~body:(Option.value body ~default:"")

(* ---------- gcp/mod.rs provider surface ---------- *)

(* account_state: Gcp account, no OpenAI auth required *)
let gcp_account_state = ("gcp", false)

(* models_manager origin: explicit config catalog vs provider *)
type gcp_catalog_origin = Gcp_explicit_config | Gcp_provider_origin

let gcp_models_origin ~explicit_catalog =
  if explicit_catalog then Gcp_explicit_config else Gcp_provider_origin

(* api_auth: no auth -> InvalidRequest credentials message;
   otherwise resolve_provider_auth with the GCP info *)
let gcp_api_auth_error ~has_auth =
  if has_auth then None else Some gcp_credentials_unavailable_message

(* api_provider: runtime base URL replaces info.base_url,
   auth mode None *)
let gcp_api_provider_info (info : Info.t) ~environment_project
    ~environment_location =
  match gcp_runtime_base_url info ~environment_project ~environment_location with
  | Ok base_url -> Ok { info with Info.base_url }
  | Error e -> Error e

(* ---------- catalog.rs / runtime_catalog.rs ---------- *)

module Models = Codex_models

(* (openai slug, bedrock slug, display name) in priority order;
   gpt-5.5 is the gpt_5_bedrock_model arm (context clamped). *)
let bedrock_catalog_entries =
  [
    ("gpt-6.3-astra", "openai.gpt-6.3-astra", "GPT-6.3 Astra");
    ("gpt-6.2-sol", "openai.gpt-6.2-sol", "GPT-6.2 Sol");
    ("gpt-6.2-astra", "openai.gpt-6.2-astra", "GPT-6.2 Astra");
    ("gpt-6.1-terra", "openai.gpt-6.1-terra", "GPT-6.1 Terra");
    ("gpt-6.1-sol", "openai.gpt-6.1-sol", "GPT-6.1 Sol");
    ("gpt-6-astra", "openai.gpt-6-astra", "GPT-6-Astra");
    ("gpt-6-sol", "openai.gpt-6-sol", "GPT-6 Sol");
    ("gpt-6-luna", "openai.gpt-6-luna", "GPT-6 Luna");
    ("gpt-5.6-sol", "openai.gpt-5.6-sol", "GPT-5.6 Sol");
    ("gpt-5.6-terra", "openai.gpt-5.6-terra", "GPT-5.6 Terra");
    ("gpt-5.6-luna", "openai.gpt-5.6-luna", "GPT-5.6 Luna");
    ("gpt-5.5", "openai.gpt-5.5", "GPT-5.5");
  ]

let bundled_openai_model slug =
  match Models.bundled_models () with
  | Ok models -> Models.find_model models slug
  | Error _ -> None

(* normalize_bedrock_catalog: configured catalogs keep their
   tier definitions; only wire compatibility is normalized
   (persistent effort removed, gpt-6.3-astra loses audio,
   web search is text-only). *)
let normalize_bedrock_catalog models =
  List.map
    (fun (model : Models.model_info) ->
      let model = remove_persistent_effort model in
      let model =
        if
          List.mem model.slug
            [
              "gpt-6.3-astra";
              "openai.gpt-6.3-astra";
              "global.openai.gpt-6.3-astra";
              "us.openai.gpt-6.3-astra";
            ]
        then
          {
            model with
            Models.input_modalities =
              List.filter
                (fun modality -> modality <> Models.Audio)
                model.input_modalities;
          }
        else model
      in
      { model with Models.web_search_tool_type = Models.Web_search_text })
    models

let bedrock_ultrafast_tier : Models.model_service_tier =
  {
    id = "ultrafast";
    name = "Ultrafast";
    description =
      "The fastest available responses for latency-sensitive work.";
  }

(* normalize_bundled_bedrock_catalog: bundled defaults never
   inherit OpenAI-only tiers or a premium default; only the
   listed Mantle/Runtime slugs gain the ultrafast tier. *)
let normalize_bundled_bedrock_catalog endpoint models =
  let ultrafast_slugs =
    match endpoint with
    | Mantle ->
        [
          "openai.gpt-6-astra";
          "openai.gpt-6.1-sol";
          "openai.gpt-6.2-astra";
        ]
    | Runtime ->
        [
          "global.openai.gpt-6-astra";
          "us.openai.gpt-6-astra";
          "global.openai.gpt-6.1-sol";
          "us.openai.gpt-6.1-sol";
          "global.openai.gpt-6.2-astra";
          "us.openai.gpt-6.2-astra";
        ]
  in
  normalize_bedrock_catalog
    (List.map
       (fun (model : Models.model_info) ->
         {
           model with
           Models.additional_speed_tiers = [];
           service_tiers =
             (if List.mem model.slug ultrafast_slugs then
                [ bedrock_ultrafast_tier ]
              else []);
           default_service_tier = None;
         })
       models)

let bedrock_static_model_catalog () =
  let models =
    List.mapi
      (fun priority (openai_slug, bedrock_slug, display_name) ->
        match bundled_openai_model openai_slug with
        | None -> None
        | Some model ->
            let model =
              {
                model with
                Models.slug = bedrock_slug;
                display_name;
                priority;
                visibility = Models.List;
                availability_nux = None;
                upgrade = None;
              }
            in
            Some
              (if openai_slug = "gpt-5.5" then
                 {
                   model with
                   Models.context_window =
                     Some gpt_5_bedrock_context_window;
                   max_context_window =
                     Some gpt_5_bedrock_context_window;
                 }
               else { model with Models.use_responses_lite = false }))
      bedrock_catalog_entries
    |> List.filter_map Fun.id
  in
  normalize_bundled_bedrock_catalog Mantle models

let bedrock_static_gov_model_catalog () =
  bedrock_static_model_catalog ()
  |> List.filter (fun (model : Models.model_info) ->
         List.mem model.slug
           [ "openai.gpt-5.6-terra"; "openai.gpt-5.6-luna" ])
  |> List.map (fun (model : Models.model_info) ->
         { model with Models.tool_mode = None })

let bedrock_static_runtime_model_catalog () =
  let base =
    List.filter
      (fun (model : Models.model_info) -> model.slug <> "openai.gpt-5.5")
      (bedrock_static_model_catalog ())
  in
  let variants =
    List.concat_map
      (fun (prefix, label, routing_priority) ->
        List.map
          (fun (model : Models.model_info) ->
            {
              model with
              Models.slug = prefix ^ model.slug;
              display_name =
                Printf.sprintf "%s (%s)" model.display_name label;
              priority =
                (routing_priority * List.length base) + model.priority;
              use_responses_lite = true;
              auto_review_model_override = None;
            })
          base)
      [ ("global.", "Global", 0); ("us.", "US cross-region", 1) ]
  in
  normalize_bundled_bedrock_catalog Runtime variants

(* ModelInfo::service_tier_for_request: the explicit default
   sentinel never resolves; flex is an API request option even
   when unadvertised; any other tier must be advertised. *)
let model_service_tier_for_request (model : Models.model_info) requested =
  match requested with
  | Some tier
    when tier <> "default"
         && (tier = "flex"
            || List.exists
                 (fun (advertised : Models.model_service_tier) ->
                   advertised.id = tier)
                 model.service_tiers) ->
      Some tier
  | _ -> None

(* ---------- amazon_bedrock/mod.rs provider ---------- *)

type bedrock_provider = {
  bp_info : Info.t;
  bp_aws : Info.model_provider_aws_auth_info;
  bp_endpoint : bedrock_endpoint;
  bp_manager : Codex_auth_modes.auth_manager_state option;
  bp_command_manager : Codex_auth_modes.auth_manager_state option;
  bp_getenv : string -> string option;
  bp_auth_recovery : bool;
}

let bedrock_provider_create ?(getenv = Sys.getenv_opt) (info : Info.t)
    ~auth_manager =
  let endpoint =
    if Info.is_amazon_bedrock_runtime info then Runtime else Mantle
  in
  let aws =
    Option.value info.aws
      ~default:
        {
          Info.profile = None;
          region = None;
          credential_export = None;
          auth_refresh = None;
        }
  in
  let managed_auth =
    Option.bind auth_manager Codex_auth_modes.auth_manager_cached
  in
  let source = bedrock_auth_source info ~managed_auth ~getenv () in
  let uses_aws_sdk_auth =
    List.mem source [ Credential_export; Configured_aws_profile; Aws_sdk ]
  in
  let command_manager =
    match info.auth with
    | Some config ->
        let refresher = Codex_auth_modes.bearer_refresher_create config in
        Some
          (Codex_auth_modes.auth_manager_external_bearer_only (fun () ->
               Codex_auth_modes.bearer_refresher_resolve_auth refresher))
    | None -> None
  in
  {
    bp_info = info;
    bp_aws = aws;
    bp_endpoint = endpoint;
    bp_manager = auth_manager;
    bp_command_manager = command_manager;
    bp_getenv = getenv;
    bp_auth_recovery = uses_aws_sdk_auth && aws.auth_refresh <> None;
  }

let bedrock_provider_managed_auth provider =
  Option.bind provider.bp_manager Codex_auth_modes.auth_manager_cached

let bedrock_provider_auth_source provider =
  bedrock_auth_source provider.bp_info
    ~managed_auth:(bedrock_provider_managed_auth provider)
    ~getenv:provider.bp_getenv ()

let bedrock_provider_managed_selected provider =
  let source = bedrock_provider_auth_source provider in
  match bedrock_provider_managed_auth provider with
  | Some (Codex_auth_modes.Bedrock_api_key_auth _ as auth)
    when source = Managed_bearer_token ->
      Some auth
  | Some (Codex_auth_modes.Bedrock_access_keys_auth _ as auth)
    when source = Managed_access_keys ->
      Some auth
  | _ -> None

let bedrock_provider_uses_aws_auth_recovery provider =
  let source = bedrock_provider_auth_source provider in
  source = Credential_export
  || (provider.bp_auth_recovery
     && List.mem source [ Configured_aws_profile; Aws_sdk ])

(* auth_manager(): only command/managed sources expose a
   manager; OpenAI ambient auth is never exposed to Bedrock. *)
let bedrock_provider_auth_manager provider =
  match bedrock_provider_auth_source provider with
  | Command_bearer_token -> provider.bp_command_manager
  | Managed_bearer_token | Managed_access_keys -> provider.bp_manager
  | Credential_export | Configured_aws_profile | Env_bearer_token
  | Env_aws_credentials | Aws_sdk ->
      None

let bedrock_provider_auth provider =
  match bedrock_provider_auth_source provider with
  | Command_bearer_token -> (
      match provider.bp_command_manager with
      | Some manager -> Codex_auth_modes.auth_manager_auth manager
      | None -> None)
  | Managed_bearer_token | Managed_access_keys ->
      bedrock_provider_managed_selected provider
  | Credential_export | Configured_aws_profile | Env_bearer_token
  | Env_aws_credentials | Aws_sdk ->
      None

let bedrock_provider_account_state provider =
  Ok
    {
      Codex_provider_runtime.typed_account =
        Some
          (Codex_provider_runtime.Account_amazon_bedrock
             {
               uses_codex_managed_credentials =
                 List.mem (bedrock_provider_auth_source provider)
                   [ Managed_bearer_token; Managed_access_keys ];
             });
      typed_requires_openai_auth = false;
    }

let bedrock_provider_capabilities provider =
  {
    Codex_provider_runtime.reasoning_summaries = true;
    image_generation = false;
    web_search = provider.bp_endpoint = Mantle;
    external_web_access = false;
    remote_compaction = Info.V2;
  }

let bedrock_provider_preferred_models provider =
  match provider.bp_endpoint with
  | Mantle ->
      ( "openai.gpt-5.6-luna",
        "openai.gpt-5.6-luna",
        "openai.gpt-5.6-terra" )
  | Runtime ->
      ( "global.openai.gpt-5.6-luna",
        "global.openai.gpt-5.6-luna",
        "global.openai.gpt-5.6-terra" )

(* resolve_region: managed bearer carries its region; env
   bearer uses bearer_token_region; every other source goes
   through the AWS config chain (configured region, env,
   profile). *)
let bedrock_provider_region provider =
  let source = bedrock_provider_auth_source provider in
  match source with
  | Managed_bearer_token -> (
      match bedrock_provider_managed_selected provider with
      | Some (Codex_auth_modes.Bedrock_api_key_auth auth) -> Ok auth.region
      | _ ->
          Error
            "Fatal error: selected Codex-managed Amazon Bedrock API key \
             is no longer available")
  | Env_bearer_token ->
      bedrock_bearer_token_region provider.bp_aws
        ~getenv:provider.bp_getenv ()
  | Command_bearer_token | Credential_export | Configured_aws_profile
  | Managed_access_keys | Env_aws_credentials | Aws_sdk -> (
      let config =
        {
          profile = provider.bp_aws.profile;
          region = bedrock_region_from_config provider.bp_aws;
          service = bedrock_service_name provider.bp_endpoint;
        }
      in
      match resolve_region ~getenv:provider.bp_getenv config with
      | Ok region -> Ok region
      | Error e -> Error ("Fatal error: " ^ aws_auth_error_to_string e))

let bedrock_provider_runtime_base_url provider =
  match provider.bp_info.base_url with
  | Some base_url -> Ok (Some base_url)
  | None -> (
      match bedrock_provider_region provider with
      | Error e -> Error e
      | Ok region -> (
          match provider.bp_endpoint with
          | Mantle -> (
              match bedrock_mantle_base_url region with
              | Ok url -> Ok (Some url)
              | Error e -> Error e)
          | Runtime -> (
              match bedrock_runtime_base_url region with
              | Ok url -> Ok (Some url)
              | Error e -> Error e)))

(* api_auth headers: bearer sources attach Authorization;
   SigV4 sources attach nothing here (signing is per-request). *)
let bedrock_provider_api_auth_headers provider =
  match bedrock_provider_auth_source provider with
  | Managed_bearer_token -> (
      match bedrock_provider_managed_selected provider with
      | Some (Codex_auth_modes.Bedrock_api_key_auth auth) ->
          Ok [ ("authorization", "Bearer " ^ auth.api_key) ]
      | _ ->
          Error
            "Fatal error: selected Codex-managed Amazon Bedrock API key \
             is no longer available")
  | Env_bearer_token -> (
      match env_nonempty provider.bp_getenv aws_bearer_token_bedrock_env_var with
      | Some token -> Ok [ ("authorization", "Bearer " ^ token) ]
      | None ->
          Error
            "Fatal error: selected `AWS_BEARER_TOKEN_BEDROCK` credential \
             is no longer available")
  | Command_bearer_token -> (
      match bedrock_provider_auth provider with
      | Some auth ->
          Ok (Codex_provider_runtime.auth_headers_of_codex_auth auth)
      | None -> Ok [])
  | Credential_export | Configured_aws_profile | Managed_access_keys
  | Env_aws_credentials | Aws_sdk ->
      Ok []

let bedrock_provider_default_catalog provider =
  match provider.bp_endpoint with
  | Runtime -> bedrock_static_runtime_model_catalog ()
  | Mantle ->
      let is_govcloud =
        match provider.bp_info.base_url with
        | Some base_url ->
            let prefix = "https://bedrock-mantle.us-gov-" in
            String.length base_url > String.length prefix
            && String.sub base_url 0 (String.length prefix) = prefix
        | None -> false
      in
      if is_govcloud then bedrock_static_gov_model_catalog ()
      else bedrock_static_model_catalog ()

(* ---------- gcp/mod.rs provider ---------- *)

type gcp_provider = {
  gp_info : Info.t;
  gp_manager : Codex_auth_modes.auth_manager_state option;
  gp_refresher : Codex_auth_modes.bearer_token_refresher option;
}

(* auth_manager_for_provider GCP arm: command auth runs with
   GOOGLE_APPLICATION_CREDENTIALS scoped to credential_file;
   each provider owns its refresher cache. *)
let gcp_provider_create (info : Info.t) ~auth_manager =
  match info.auth with
  | Some config ->
      let env =
        match info.credential_file with
        | Some path -> [ ("GOOGLE_APPLICATION_CREDENTIALS", path) ]
        | None -> []
      in
      let refresher =
        Codex_auth_modes.bearer_refresher_create ~env config
      in
      {
        gp_info = info;
        gp_manager =
          Some
            (Codex_auth_modes.auth_manager_external_bearer_only (fun () ->
                 Codex_auth_modes.bearer_refresher_resolve_auth refresher));
        gp_refresher = Some refresher;
      }
  | None -> { gp_info = info; gp_manager = auth_manager; gp_refresher = None }

let gcp_provider_auth provider =
  match provider.gp_manager with
  | Some manager -> Codex_auth_modes.auth_manager_auth manager
  | None -> None

let gcp_provider_refresh_auth provider =
  match provider.gp_refresher with
  | Some refresher -> Codex_auth_modes.bearer_refresher_refresh_auth refresher
  | None -> Error gcp_credentials_unavailable_message

let gcp_provider_account_state _provider =
  Ok
    {
      Codex_provider_runtime.typed_account =
        Some Codex_provider_runtime.Account_gcp;
      typed_requires_openai_auth = false;
    }

let gcp_provider_catalog provider ~explicit_catalog =
  let models =
    match explicit_catalog with
    | Some models -> models
    | None -> (
        match Models.bundled_models () with
        | Ok models -> models
        | Error _ -> [])
  in
  ignore provider;
  gcp_models_catalog ~explicit_catalog:(explicit_catalog <> None) models
