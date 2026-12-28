(* AWS SDK default credential chain sources + GCP ADC.
   Upstream: aws-auth/src/config.rs delegates to the AWS SDK
   default chain (env, shared config/credentials incl.
   credential_process/source_profile/assume-role/SSO, ECS/EKS
   container credentials, IMDS); model-provider gcp/mod.rs is
   command-backed (`gcloud auth application-default
   print-access-token`, config defaults) — the ADC file/metadata
   mechanisms behind that command are transcribed here too.
   Reuse: Codex_bedrock SigV4/HMAC + INI parsing, Codex_transport
   sqrequest sending, Codex_crypto25519 bignum for RS256 JWT. *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport
module B = Codex_bedrock

type send = T.http_request -> (T.http_response, string) result

type expiring_keys = { keys : B.aws_access_keys; expires_at : float option }

let contains hay needle =
  let n = String.length hay and m = String.length needle in
  let rec go i = i + m <= n && (String.sub hay i m = needle || go (i + 1)) in
  m = 0 || go 0

let env_nonempty getenv name =
  match getenv name with
  | Some value when String.trim value <> "" -> Some (String.trim value)
  | _ -> None

let parse_expiration value =
  match value with
  | None -> None
  | Some text -> (
      match U.epoch_of_rfc3339 text with
      | Some epoch -> Some epoch
      | None -> (
          match float_of_string_opt text with
          | Some f -> Some f
          | None -> None))

let keys_of_json j =
  match
    ( (match J.get_string "AccessKeyId" j with
       | Some _ as v -> v
       | None -> J.get_string "access_key_id" j),
      (match J.get_string "SecretAccessKey" j with
       | Some _ as v -> v
       | None -> J.get_string "secret_access_key" j) )
  with
  | Some access_key_id, Some secret_access_key ->
      let session_token =
        match J.get_string "Token" j with
        | Some _ as v -> v
        | None -> (
            match J.get_string "SessionToken" j with
            | Some _ as v -> v
            | None -> J.get_string "session_token" j)
      in
      let expiration =
        match J.get_string "Expiration" j with
        | Some _ as v -> v
        | None -> J.get_string "expiration" j
      in
      Some
        {
          keys = { B.access_key_id; secret_access_key; session_token };
          expires_at = parse_expiration expiration;
        }
  | _ -> None

(* ---------- IMDS (IMDSv2 token, then role credentials) ---------- *)

let imds_base getenv =
  Option.value (env_nonempty getenv "AWS_EC2_METADATA_SERVICE_ENDPOINT")
    ~default:"http://169.254.169.254"

let imds_disabled getenv =
  match env_nonempty getenv "AWS_EC2_METADATA_DISABLED" with
  | Some v -> String.lowercase_ascii v = "true"
  | None -> false

let imds_credentials ~send ?(getenv = Sys.getenv_opt) () =
  if imds_disabled getenv then Error "IMDS disabled by AWS_EC2_METADATA_DISABLED"
  else
    let base = U.trim_end_matches '/' (imds_base getenv) in
    let token =
      match
        send
          {
            T.meth = "PUT";
            url = base ^ "/latest/api/token";
            headers = [ ("x-aws-ec2-metadata-token-ttl-seconds", "21600") ];
            body = None;
          }
      with
      | Ok resp when resp.T.status >= 200 && resp.T.status < 300 ->
          Some resp.T.body
      | _ -> None
    in
    let headers =
      match token with
      | Some t -> [ ("x-aws-ec2-metadata-token", t) ]
      | None -> []
    in
    match
      send
        {
          T.meth = "GET";
          url = base ^ "/latest/meta-data/iam/security-credentials/";
          headers;
          body = None;
        }
    with
    | Error e -> Error ("IMDS role lookup failed: " ^ e)
    | Ok resp when resp.T.status < 200 || resp.T.status >= 300 ->
        Error (Printf.sprintf "IMDS role lookup failed with status %d" resp.T.status)
    | Ok resp ->
        let role = String.trim resp.T.body in
        if role = "" then Error "IMDS returned no IAM role"
        else
          (match
             send
               {
                 T.meth = "GET";
                 url =
                   base ^ "/latest/meta-data/iam/security-credentials/" ^ role;
                 headers;
                 body = None;
               }
           with
           | Error e -> Error ("IMDS credentials failed: " ^ e)
           | Ok resp when resp.T.status < 200 || resp.T.status >= 300 ->
               Error
                 (Printf.sprintf "IMDS credentials failed with status %d"
                    resp.T.status)
           | Ok resp -> (
               match J.of_string resp.T.body with
               | Ok j -> (
                   match keys_of_json j with
                   | Some keys -> Ok keys
                   | None -> Error "IMDS credentials missing access keys")
               | Error e -> Error e))

(* ---------- ECS / EKS container credentials ---------- *)

let ecs_credentials ~send ?(getenv = Sys.getenv_opt) () =
  let relative = env_nonempty getenv "AWS_CONTAINER_CREDENTIALS_RELATIVE_URI" in
  let full = env_nonempty getenv "AWS_CONTAINER_CREDENTIALS_FULL_URI" in
  let auth_token = env_nonempty getenv "AWS_CONTAINER_AUTHORIZATION_TOKEN" in
  let auth_token_file =
    env_nonempty getenv "AWS_CONTAINER_AUTHORIZATION_TOKEN_FILE"
  in
  let url =
    match (relative, full) with
    | Some rel, _ ->
        Some
          ("http://169.254.170.2"
          ^ (if U.starts_with ~prefix:"/" rel then rel else "/" ^ rel))
    | None, Some full -> Some full
    | None, None -> None
  in
  match url with
  | None -> Error "no container credentials URI configured"
  | Some url ->
      let token =
        match auth_token with
        | Some _ as t -> t
        | None -> (
            match auth_token_file with
            | Some path -> (
                try
                  let ic = open_in_bin path in
                  let text =
                    Fun.protect
                      ~finally:(fun () -> close_in_noerr ic)
                      (fun () -> really_input_string ic (in_channel_length ic))
                  in
                  Some (String.trim text)
                with _ -> None)
            | None -> None)
      in
      let headers =
        match token with
        | Some t -> [ ("Authorization", t) ]
        | None -> []
      in
      (match send { T.meth = "GET"; url; headers; body = None } with
       | Error e -> Error ("container credentials failed: " ^ e)
       | Ok resp when resp.T.status < 200 || resp.T.status >= 300 ->
           Error
             (Printf.sprintf "container credentials failed with status %d"
                resp.T.status)
       | Ok resp -> (
           match J.of_string resp.T.body with
           | Ok j -> (
               match keys_of_json j with
               | Some keys -> Ok keys
               | None -> Error "container credentials missing access keys")
           | Error e -> Error e))

(* ---------- STS AssumeRole / AssumeRoleWithWebIdentity ---------- *)

let xml_tag body tag =
  let open_tag = "<" ^ tag ^ ">" and close_tag = "</" ^ tag ^ ">" in
  let find_from hay needle start =
    let n = String.length hay and m = String.length needle in
    let rec go i =
      if i + m > n then None
      else if String.sub hay i m = needle then Some i
      else go (i + 1)
    in
    go start
  in
  match find_from body open_tag 0 with
  | None -> None
  | Some start -> (
      let content_start = start + String.length open_tag in
      match find_from body close_tag content_start with
      | Some stop -> Some (String.sub body content_start (stop - content_start))
      | None -> None)

let xml_unescape text =
  let replacements =
    [ ("&lt;", "<"); ("&gt;", ">"); ("&quot;", "\""); ("&apos;", "'");
      ("&amp;", "&") ]
  in
  List.fold_left
    (fun acc (from, to_) ->
      let buf = Buffer.create (String.length acc) in
      let n = String.length acc and m = String.length from in
      let rec go i =
        if i >= n then ()
        else if i + m <= n && String.sub acc i m = from then (
          Buffer.add_string buf to_;
          go (i + m))
        else (
          Buffer.add_char buf acc.[i];
          go (i + 1))
      in
      go 0;
      Buffer.contents buf)
    text replacements

let sts_credentials_of_xml body =
  match
    ( xml_tag body "AccessKeyId", xml_tag body "SecretAccessKey",
      xml_tag body "SessionToken" )
  with
  | Some access_key_id, Some secret_access_key, session_token ->
      Ok
        {
          keys =
            {
              B.access_key_id = xml_unescape access_key_id;
              secret_access_key = xml_unescape secret_access_key;
              session_token = Option.map xml_unescape session_token;
            };
          expires_at = parse_expiration (xml_tag body "Expiration");
        }
  | _ -> Error "STS response missing credentials"

let sts_endpoint region =
  Printf.sprintf "https://sts.%s.amazonaws.com" region

let amz_dates now =
  let tm = Unix.gmtime now in
  ( Printf.sprintf "%04d%02d%02dT%02d%02d%02dZ" (tm.Unix.tm_year + 1900)
      (tm.Unix.tm_mon + 1) tm.Unix.tm_mday tm.Unix.tm_hour tm.Unix.tm_min
      tm.Unix.tm_sec,
    Printf.sprintf "%04d%02d%02d" (tm.Unix.tm_year + 1900) (tm.Unix.tm_mon + 1)
      tm.Unix.tm_mday )

let form_encode pairs =
  pairs
  |> List.map (fun (k, v) -> U.percent_encode k ^ "=" ^ U.percent_encode v)
  |> String.concat "&"

let assume_role ~send ~source_keys ~region ~role_arn ~session_name
    ?external_id ?duration_seconds ?(now = Unix.time ()) () =
  let body =
    form_encode
      ([ ("Action", "AssumeRole"); ("Version", "2011-06-15");
         ("RoleArn", role_arn); ("RoleSessionName", session_name) ]
      @ (match external_id with
         | Some id -> [ ("ExternalId", id) ]
         | None -> [])
      @ (match duration_seconds with
         | Some d -> [ ("DurationSeconds", string_of_int d) ]
         | None -> []))
  in
  let url = sts_endpoint region ^ "/" in
  let amz_date, date_stamp = amz_dates now in
  match
    B.sigv4_sign ~keys:source_keys ~region ~service:"sts" ~meth:"POST" ~url
      ~headers:[ ("content-type", "application/x-www-form-urlencoded") ] ~body
      ~amz_date ~date_stamp
  with
  | Error e -> Error (B.aws_auth_error_to_string e)
  | Ok sign_headers -> (
      match
        send
          {
            T.meth = "POST";
            url;
            headers =
              ("content-type", "application/x-www-form-urlencoded")
              :: sign_headers;
            body = Some body;
          }
      with
      | Error e -> Error ("STS AssumeRole failed: " ^ e)
      | Ok resp when resp.T.status < 200 || resp.T.status >= 300 ->
          Error
            (Printf.sprintf "STS AssumeRole failed with status %d: %s"
               resp.T.status resp.T.body)
      | Ok resp -> sts_credentials_of_xml resp.T.body)

let assume_role_with_web_identity ~send ~region ~role_arn ~session_name
    ~web_identity_token ?duration_seconds () =
  let body =
    form_encode
      ([ ("Action", "AssumeRoleWithWebIdentity");
         ("Version", "2011-06-15"); ("RoleArn", role_arn);
         ("RoleSessionName", session_name);
         ("WebIdentityToken", web_identity_token) ]
      @ (match duration_seconds with
         | Some d -> [ ("DurationSeconds", string_of_int d) ]
         | None -> []))
  in
  match
    send
      {
        T.meth = "POST";
        url = sts_endpoint region ^ "/";
        headers = [ ("content-type", "application/x-www-form-urlencoded") ];
        body = Some body;
      }
  with
  | Error e -> Error ("STS AssumeRoleWithWebIdentity failed: " ^ e)
  | Ok resp when resp.T.status < 200 || resp.T.status >= 300 ->
      Error
        (Printf.sprintf "STS AssumeRoleWithWebIdentity failed with status %d: %s"
           resp.T.status resp.T.body)
  | Ok resp -> sts_credentials_of_xml resp.T.body

let web_identity_credentials ~send ?(getenv = Sys.getenv_opt) ~region () =
  match
    ( env_nonempty getenv "AWS_ROLE_ARN",
      env_nonempty getenv "AWS_WEB_IDENTITY_TOKEN_FILE" )
  with
  | Some role_arn, Some token_file -> (
      let token =
        try
          let ic = open_in_bin token_file in
          Fun.protect
            ~finally:(fun () -> close_in_noerr ic)
            (fun () ->
              String.trim (really_input_string ic (in_channel_length ic)))
        with _ -> ""
      in
      if token = "" then Error "web identity token file is empty or unreadable"
      else
        let session_name =
          Option.value (env_nonempty getenv "AWS_ROLE_SESSION_NAME")
            ~default:"codex-session"
        in
        assume_role_with_web_identity ~send ~region ~role_arn ~session_name
          ~web_identity_token:token ())
  | _ -> Error "web identity environment not configured"

(* ---------- SSO (sso_start_url / sso_account_id / sso_role_name) ---------- *)

let sso_cache_path home start_url =
  let digest = B.sha256_hex start_url in
  Filename.concat home
    (Filename.concat ".aws" (Filename.concat "sso" (Filename.concat "cache" (digest ^ ".json"))))

let sso_access_token ~home ~start_url =
  let path = sso_cache_path home start_url in
  try
    let ic = open_in_bin path in
    let text =
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () -> really_input_string ic (in_channel_length ic))
    in
    match J.of_string text with
    | Ok j -> (
        match J.get_string "accessToken" j with
        | Some token ->
            let expires_at =
              match J.get_string "expiresAt" j with
              | Some text -> parse_expiration (Some text)
              | None -> None
            in
            (match expires_at with
             | Some expiry when expiry <= Unix.time () ->
                 Error "SSO access token is expired; run `aws sso login`"
             | _ -> Ok token)
        | None -> Error "SSO cache missing accessToken; run `aws sso login`")
    | Error e -> Error e
  with _ -> Error "SSO cache not found; run `aws sso login`"

let sso_role_credentials ~send ~sso_region ~access_token ~account_id ~role_name =
  let url =
    Printf.sprintf
      "https://portal.sso.%s.amazonaws.com/federation/credentials?account_id=%s&role_name=%s"
      sso_region (U.percent_encode account_id) (U.percent_encode role_name)
  in
  match
    send
      {
        T.meth = "GET";
        url;
        headers = [ ("x-amz-sso_bearer_token", access_token) ];
        body = None;
      }
  with
  | Error e -> Error ("SSO GetRoleCredentials failed: " ^ e)
  | Ok resp when resp.T.status < 200 || resp.T.status >= 300 ->
      Error
        (Printf.sprintf "SSO GetRoleCredentials failed with status %d"
           resp.T.status)
  | Ok resp -> (
      match J.of_string resp.T.body with
      | Ok j -> (
          match J.get "roleCredentials" j with
          | Some creds -> (
              let expiration =
                match J.get_int64 "expiration" creds with
                | Some ms -> Some (Int64.to_float ms /. 1000.0)
                | None -> None
              in
              match
                ( J.get_string "accessKeyId" creds,
                  J.get_string "secretAccessKey" creds )
              with
              | Some access_key_id, Some secret_access_key ->
                  Ok
                    {
                      keys =
                        {
                          B.access_key_id;
                          secret_access_key;
                          session_token = J.get_string "sessionToken" creds;
                        };
                      expires_at = expiration;
                    }
              | _ -> Error "SSO role credentials missing access keys")
          | None -> Error "SSO response missing roleCredentials")
      | Error e -> Error e)

(* ---------- credential_process ---------- *)

let credential_process_credentials command =
  try
    let ic = Unix.open_process_in command in
    let buf = Buffer.create 1024 in
    (try
       while true do
         Buffer.add_channel buf ic 4096
       done
     with End_of_file -> ());
    let text = Buffer.contents buf in
    (match Unix.close_process_in ic with
     | Unix.WEXITED 0 -> ()
     | Unix.WEXITED code ->
         raise
           (Failure
              (Printf.sprintf "credential_process exited with status %d"
                 code))
     | Unix.WSIGNALED signal ->
         raise
           (Failure
              (Printf.sprintf "credential_process killed by signal %d"
                 signal))
     | Unix.WSTOPPED signal ->
         raise
           (Failure
              (Printf.sprintf "credential_process stopped by signal %d"
                 signal)));
    let text = text in
    match J.of_string text with
    | Ok j -> (
        match keys_of_json j with
        | Some keys -> Ok keys
        | None -> Error "credential_process output missing access keys")
    | Error e -> Error ("credential_process output is not JSON: " ^ e)
  with exn -> Error ("credential_process failed: " ^ Printexc.to_string exn)

(* ---------- profile chain resolution ---------- *)

let profile_section getenv profile =
  let credentials = B.parse_ini_file (B.aws_credentials_file getenv) in
  let config = B.parse_ini_file (B.aws_config_file getenv) in
  let from_credentials = List.assoc_opt profile credentials in
  let from_config =
    match List.assoc_opt ("profile " ^ profile) config with
    | Some _ as v -> v
    | None ->
        if profile = "default" then List.assoc_opt "default" config
        else None
  in
  match (from_credentials, from_config) with
  | None, None -> None
  | Some kvs, None -> Some kvs
  | None, Some kvs -> Some kvs
  | Some cred, Some conf ->
      Some
        (cred
        @ List.filter (fun (k, _) -> not (List.mem_assoc k cred)) conf)

let rec resolve_profile ~send ~getenv ~region ~depth profile =
  if depth > 10 then Error "AWS profile source chain is too deep"
  else
    match profile_section getenv profile with
    | None -> Error (Printf.sprintf "AWS profile `%s` not found" profile)
    | Some kvs -> (
        let get key = List.assoc_opt key kvs in
        match (get "aws_access_key_id", get "aws_secret_access_key") with
        | Some access_key_id, Some secret_access_key ->
            Ok
              {
                keys =
                  {
                    B.access_key_id;
                    secret_access_key;
                    session_token = get "aws_session_token";
                  };
                expires_at = None;
              }
        | _ -> (
            match get "credential_process" with
            | Some command -> credential_process_credentials command
            | None -> (
                match
                  ( get "sso_start_url", get "sso_account_id",
                    get "sso_role_name" )
                with
                | Some start_url, Some account_id, Some role_name ->
                    let home =
                      Option.value (getenv "HOME") ~default:""
                    in
                    (match sso_access_token ~home ~start_url with
                     | Error e -> Error e
                     | Ok access_token ->
                         let sso_region =
                           Option.value (get "sso_region") ~default:region
                         in
                         sso_role_credentials ~send ~sso_region ~access_token
                           ~account_id ~role_name)
                | _ -> (
                    match (get "role_arn", get "source_profile") with
                    | Some role_arn, Some source_profile -> (
                        match
                          resolve_profile ~send ~getenv ~region
                            ~depth:(depth + 1) source_profile
                        with
                        | Error e -> Error e
                        | Ok source ->
                            let session_name =
                              Option.value (get "role_session_name")
                                ~default:"codex-session"
                            in
                            assume_role ~send ~source_keys:source.keys ~region
                              ~role_arn ~session_name
                              ?external_id:(get "external_id")
                              ?duration_seconds:
                                (Option.bind (get "duration_seconds")
                                   int_of_string_opt)
                              ())
                    | Some role_arn, None -> (
                        match get "web_identity_token_file" with
                        | Some token_file ->
                            let token =
                              try
                                let ic = open_in_bin token_file in
                                Fun.protect
                                  ~finally:(fun () -> close_in_noerr ic)
                                  (fun () ->
                                    String.trim
                                      (really_input_string ic
                                         (in_channel_length ic)))
                              with _ -> ""
                            in
                            if token = "" then
                              Error "web identity token file is empty"
                            else
                              assume_role_with_web_identity ~send ~region
                                ~role_arn
                                ~session_name:
                                  (Option.value (get "role_session_name")
                                     ~default:"codex-session")
                                ~web_identity_token:token ()
                        | None ->
                            Error
                              "AWS profile has role_arn but no source_profile \
                               or web_identity_token_file")
                    | _ ->
                        Error
                          (Printf.sprintf
                             "AWS profile `%s` has no credentials" profile)))))

(* Full default chain: env -> profile (incl. process/SSO/assume)
   -> web identity env -> ECS -> IMDS. *)
let load_credentials_chain ~send ?(getenv = Sys.getenv_opt) ~region
    (config : B.aws_auth_config) =
  if String.trim config.B.service = "" then Error B.Empty_service
  else
    match B.keys_from_env getenv with
    | Some keys -> Ok { keys; expires_at = None }
    | None ->
        let profile =
          match config.B.profile with
          | Some p -> p
          | None ->
              Option.value (env_nonempty getenv B.aws_profile_env_var)
                ~default:"default"
        in
        (match resolve_profile ~send ~getenv ~region ~depth:0 profile with
         | Ok keys -> Ok keys
         | Error profile_error -> (
             match web_identity_credentials ~send ~getenv ~region () with
             | Ok keys -> Ok keys
             | Error _ -> (
                 match ecs_credentials ~send ~getenv () with
                 | Ok keys -> Ok keys
                 | Error _ -> (
                     match imds_credentials ~send ~getenv () with
                     | Ok keys -> Ok keys
                     | Error _ ->
                         if config.B.profile <> None then
                           Error (B.Credentials_error profile_error)
                         else Error B.Missing_credentials_provider))))

(* ---------- GCP ADC ---------- *)

let gcp_adc_env_var = "GOOGLE_APPLICATION_CREDENTIALS"
let gcp_metadata_host_env_var = "GCE_METADATA_HOST"
let gcp_scope = "https://www.googleapis.com/auth/cloud-platform"

let gcp_well_known_adc_path getenv =
  match env_nonempty getenv gcp_adc_env_var with
  | Some path -> Some path
  | None -> (
      match getenv "HOME" with
      | Some home ->
          Some
            (Filename.concat home
               ".config/gcloud/application_default_credentials.json")
      | None -> None)

let read_file_text path =
  try
    let ic = open_in_bin path in
    Some
      (Fun.protect
         ~finally:(fun () -> close_in_noerr ic)
         (fun () -> really_input_string ic (in_channel_length ic)))
  with _ -> None

let token_of_response body =
  match J.of_string body with
  | Ok j -> (
      match J.get_string "access_token" j with
      | Some token when token <> "" -> Ok token
      | _ -> Error B.gcp_credentials_unavailable_message)
  | Error _ -> Error B.gcp_credentials_unavailable_message

let gcp_authorized_user_token ~send adc =
  match
    ( J.get_string "client_id" adc, J.get_string "client_secret" adc,
      J.get_string "refresh_token" adc )
  with
  | Some client_id, Some client_secret, Some refresh_token -> (
      let body =
        form_encode
          [ ("client_id", client_id); ("client_secret", client_secret);
            ("refresh_token", refresh_token); ("grant_type", "refresh_token") ]
      in
      match
        send
          {
            T.meth = "POST";
            url = "https://oauth2.googleapis.com/token";
            headers = [ ("content-type", "application/x-www-form-urlencoded") ];
            body = Some body;
          }
      with
      | Ok resp when resp.T.status >= 200 && resp.T.status < 300 ->
          token_of_response resp.T.body
      | _ -> Error B.gcp_credentials_unavailable_message)
  | _ -> Error B.gcp_credentials_unavailable_message

(* DER parse for RSA private key (PKCS#8 wrapping PKCS#1) *)
let der_read_length bytes pos =
  let first = Char.code bytes.[pos] in
  if first < 0x80 then (first, pos + 1)
  else
    let count = first land 0x7f in
    let rec go i acc =
      if i = count then acc
      else go (i + 1) ((acc lsl 8) lor Char.code bytes.[pos + 1 + i])
    in
    (go 0 0, pos + 1 + count)

let der_read_tlv bytes pos =
  let tag = Char.code bytes.[pos] in
  let length, content_start = der_read_length bytes (pos + 1) in
  (tag, String.sub bytes content_start length, content_start + length)

let rsa_key_of_pem pem =
  let lines = String.split_on_char '\n' pem in
  let b64 =
    lines
    |> List.filter (fun line ->
           not (contains line "-----") && String.trim line <> "")
    |> String.concat ""
  in
  match Codex_age.b64_decode_nopad (String.concat "" (String.split_on_char '=' b64)) with
  | Error _ -> None
  | Ok der -> (
      try
        let tag, outer, _ = der_read_tlv der 0 in
        if tag <> 0x30 then None
        else
          (* PKCS#8: SEQUENCE { version, algId, OCTET STRING } *)
          let _vtag, _version, pos = der_read_tlv outer 0 in
          let atag, _alg, pos = der_read_tlv outer pos in
          let inner =
            if atag = 0x30 then
              let otag, octet, _ = der_read_tlv outer pos in
              if otag = 0x04 then octet else outer
            else outer
          in
          let tag, seq, _ = der_read_tlv inner 0 in
          if tag <> 0x30 then None
          else
            let read_int pos =
              let tag, content, next = der_read_tlv seq pos in
              if tag <> 0x02 then raise Exit;
              (content, next)
            in
            let _version, pos = read_int 0 in
            let modulus, pos = read_int pos in
            let _e, pos = read_int pos in
            let private_exponent, _pos = read_int pos in
            Some (modulus, private_exponent)
      with _ -> None)

let rsa_sign_sha256 ~modulus ~private_exponent message =
  let digest = U.sha256 message in
  let digest_info_prefix =
    "\x30\x31\x30\x0d\x06\x09\x60\x86\x48\x01\x65\x03\x04\x02\x01\x05\x00\x04\x20"
  in
  let key_len =
    let rec strip i =
      if i < String.length modulus && modulus.[i] = '\000' then strip (i + 1)
      else String.length modulus - i
    in
    strip 0
  in
  let t = digest_info_prefix ^ digest in
  let ps_len = key_len - String.length t - 3 in
  if ps_len < 8 then Error "RSA key too small"
  else
    let em = "\x00\x01" ^ String.make ps_len '\xff' ^ "\x00" ^ t in
    let bn = Codex_crypto25519.bn_of_bytes_be in
    let signature =
      Codex_crypto25519.bn_modpow (bn em)
        (String.init (String.length private_exponent) (fun i ->
             private_exponent.[String.length private_exponent - 1 - i]))
        (bn modulus)
    in
    let bytes = Codex_crypto25519.bn_to_bytes_le signature key_len |> fun le -> String.init key_len (fun i -> le.[key_len - 1 - i]) in
    let padded =
      if String.length bytes >= key_len then bytes
      else String.make (key_len - String.length bytes) '\000' ^ bytes
    in
    Ok padded

let gcp_service_account_token ~send adc =
  match
    ( J.get_string "client_email" adc, J.get_string "private_key" adc,
      J.get_string "token_uri" adc )
  with
  | Some client_email, Some private_key, token_uri -> (
      let token_uri =
        Option.value token_uri ~default:"https://oauth2.googleapis.com/token"
      in
      match rsa_key_of_pem private_key with
      | None -> Error B.gcp_credentials_unavailable_message
      | Some (modulus, private_exponent) ->
          let now = int_of_float (Unix.time ()) in
          let header =
            U.base64url_encode
              (J.to_string
                 (J.obj [ ("alg", J.str "RS256"); ("typ", J.str "JWT") ]))
          in
          let claims =
            U.base64url_encode
              (J.to_string
                 (J.obj
                    [ ("iss", J.str client_email);
                      ("scope", J.str gcp_scope); ("aud", J.str token_uri);
                      ("iat", J.int now); ("exp", J.int (now + 3600)) ]))
          in
          let signing_input = header ^ "." ^ claims in
          (match
             rsa_sign_sha256 ~modulus ~private_exponent signing_input
           with
           | Error _ -> Error B.gcp_credentials_unavailable_message
           | Ok signature ->
               let assertion =
                 signing_input ^ "." ^ U.base64url_encode signature
               in
               let body =
                 form_encode
                   [ ("grant_type", "urn:ietf:params:oauth:grant-type:jwt-bearer");
                     ("assertion", assertion) ]
               in
               (match
                  send
                    {
                      T.meth = "POST";
                      url = token_uri;
                      headers =
                        [ ("content-type", "application/x-www-form-urlencoded") ];
                      body = Some body;
                    }
                with
                | Ok resp when resp.T.status >= 200 && resp.T.status < 300 ->
                    token_of_response resp.T.body
                | _ -> Error B.gcp_credentials_unavailable_message)))
  | _ -> Error B.gcp_credentials_unavailable_message

let gcp_impersonated_token ~send adc =
  match J.get_string "service_account_impersonation_url" adc with
  | None -> Error B.gcp_credentials_unavailable_message
  | Some url -> (
      match J.get "source_credentials" adc with
      | Some source -> (
          match gcp_authorized_user_token ~send source with
          | Error e -> Error e
          | Ok source_token -> (
              let body =
                J.to_string
                  (J.obj
                     [ ("scope", J.arr [ J.str gcp_scope ]);
                       ("lifetime", J.str "3600s") ])
              in
              match
                send
                  {
                    T.meth = "POST";
                    url;
                    headers =
                      [ ("authorization", "Bearer " ^ source_token);
                        ("content-type", "application/json") ];
                    body = Some body;
                  }
              with
              | Ok resp when resp.T.status >= 200 && resp.T.status < 300 ->
                  token_of_response resp.T.body
              | _ -> Error B.gcp_credentials_unavailable_message))
      | None -> Error B.gcp_credentials_unavailable_message)

let gcp_metadata_token ~send ?(getenv = Sys.getenv_opt) () =
  let host =
    Option.value (env_nonempty getenv gcp_metadata_host_env_var)
      ~default:"metadata.google.internal"
  in
  let url =
    Printf.sprintf
      "http://%s/computeMetadata/v1/instance/service-accounts/default/token"
      host
  in
  match
    send
      {
        T.meth = "GET";
        url;
        headers = [ ("Metadata-Flavor", "Google") ];
        body = None;
      }
  with
  | Ok resp when resp.T.status >= 200 && resp.T.status < 300 ->
      token_of_response resp.T.body
  | _ -> Error B.gcp_credentials_unavailable_message

let gcp_adc_token ~send ?(getenv = Sys.getenv_opt) () =
  match gcp_well_known_adc_path getenv with
  | Some path -> (
      match read_file_text path with
      | Some text -> (
          match J.of_string text with
          | Ok adc -> (
              match J.get_string "type" adc with
              | Some "authorized_user" -> gcp_authorized_user_token ~send adc
              | Some "service_account" -> gcp_service_account_token ~send adc
              | Some "impersonated_service_account" ->
                  gcp_impersonated_token ~send adc
              | _ -> gcp_metadata_token ~send ~getenv ())
          | Error _ -> Error B.gcp_credentials_unavailable_message)
      | None -> gcp_metadata_token ~send ~getenv ())
  | None -> gcp_metadata_token ~send ~getenv ()
