(* AWS SigV4 signing boundary semantics, completeness
   deepening round 74 (sandbox line).

   Upstream: network-proxy/src/aws_sigv4.rs and
   aws_sigv4_tests.rs at 52baeae -- trusted destination-scoped
   re-signing after hook authorization: secret sources, config
   validate/compile, authorization inspection, guest
   placeholder/env masking, guest-signature plan, and sign()
   preparation/canonicalization.  Earlier rounds transcribed
   these into Codex_aws_sigv4_signing; this round re-embodies
   the boundary algebra under upstream names, cross-checking
   that production copy.  No socket is opened and no real
   credential is read; platform_verified = false.

   52 bodies: secret source 8 (env spelling, file absolute,
   windows spelling, resolve missing/order, resolve bounds,
   resolve file, serde tags, resolve invalid no-callback),
   config 8 (placeholder, region/service, port domain,
   body-limit domain, compile order, compile missing/provider,
   defaults/fields, signer debug), authorization headers 10
   (keys HMAC, keys ECDSA/other, keys multiple/trim,
   unsupported trailer shapes, content-encoding chunked,
   content-encoding to_str, streaming hash, event-stream/
   framing, preserve gate, preserve connection/to_str),
   guest env 8 (placeholders ok, placeholder contains real,
   cross-signer/token overlap, snapshot gates, snapshot case,
   mask selection, mask ambiguity/profile, mask text/ca),
   plan 10 (select, no-select/ECDSA, presigned query,
   preserved keys, ambiguous shapes, fields/signature, date
   calendar, scope/missing signed, signed-header list,
   payload hash/aoss), sign/canonical 8 (IAM vector,
   scheme/port, body framing, connection headers, cookie
   join, canonical URI, canonical query, settings/host/token).

   Production fail-open deviations fixed this round:
   (1) validate_config accepted any nonzero int port and any
   negative max_body_bytes; upstream port is u16 and
   max_body_bytes is usize, so port 70000 validated and sign()
   matched a port no URI can carry.  Port is 1..65535 and
   max_body_bytes non-negative.  (2) HeaderValue::to_str
   guards were is_ascii, so control/DEL bytes rode through
   content-encoding (aws-chunked with a control suffix read
   as supported), authorization selection, x-amz-date,
   cookies and signed header values; to_str succeeds only
   for visible ASCII plus tab/space, and a non-textual first
   x-amz-date reads as missing upstream, not invalid.
   (3) ProxySecretSource::File accepted Windows drive/UNC
   spellings on Unix, where Path::is_absolute and
   AbsolutePathBuf reject them; only a leading '/' is
   absolute here.  (4) valid_signing_date allowed day 31 in
   every month (Feb 30, Apr 31, Feb 29 off leap years) that
   chrono rejects; real calendar month lengths now apply.
   (5) sign() overwrote an existing host header with the URI
   authority, re-signing a host the guest never signed, and
   rendered an empty x-amz-content-sha256 canonical value
   when the guest signed that header but it was absent off
   S3; the existing host wins and the payload-hash header is
   recreated whenever the guest signed it.  (6) Canonical
   URI/query off S3 did not percent-encode (an encoded %20
   stayed %20 instead of double-encoding to %2520), the
   canonical query form-decoded '+' to a space, and
   canonical URI dropped a trailing slash; components now
   encode as they stand, '+' is %2B, and the slash stays.
   (7) signer_debug abbreviated the derived Debug shape,
   dropping the secret-source fields; it renders the full
   config (sources named, credential values never).

   Upstream allowances kept exactly, never tightened: an env
   source name with spaces validates, '//' is an absolute
   file path, a non-textual authorization header is simply
   not selected (Ok None), x-amz-signature in the query
   without a selected authorization is not an error, an
   uppercase-hex signature validates, second 60 parses, and
   exactly 65,536 credential bytes / 128 placeholder bytes /
   16 MiB body limit validate.  platform_verified = false.
   ococ overlap registered only: ococ provider_bedrock /
   credential_chain sign provider requests, a different
   surface from proxy re-signing and guest masking; not
   substituted. *)

let platform_verified = false

let deepened_count = 52

module Aws = Codex_aws_sigv4_signing

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let is_error = function Error _ -> true | Ok _ -> false

let base_config ?(service = "s3") ?(port = 443)
    ?(max_body_bytes = 1024) ?(placeholder = "MASKEDACCESSKEY")
    ?(region = "us-east-1") ?(token_source = true) () =
  { Aws.placeholder_access_key_id = placeholder;
    region;
    service;
    access_key_id = Aws.Env_var "ACCESS_KEY";
    secret_access_key = Aws.Env_var "SECRET_KEY";
    session_token =
      (if token_source then Some (Aws.Env_var "SESSION_TOKEN")
       else None);
    port;
    max_body_bytes }

let env_of pairs name = List.assoc_opt name pairs

let default_env =
  [ ("ACCESS_KEY", "AKIDEXAMPLE");
    ("SECRET_KEY", "wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY");
    ("SESSION_TOKEN", "secret-session-token") ]

let signer_of ?service ?port ?max_body_bytes ?placeholder ?region
    ?token_source ?(env = default_env) () =
  match
    Aws.compile_config
      (base_config ?service ?port ?max_body_bytes ?placeholder
         ?region ?token_source ())
      ~env:(env_of env)
      ~file:(fun _ -> Error "unexpected file lookup")
  with
  | Ok signer -> signer
  | Error wording -> failwith wording

let signature64 = String.make 64 '0'

let guest_auth ?(service = "s3") ?(signed = "host;x-amz-date")
    ?(algorithm = "AWS4-HMAC-SHA256")
    ?(credential = "MASKEDACCESSKEY/20150830/us-east-1") () =
  Printf.sprintf
    "%s Credential=%s/%s/aws4_request, SignedHeaders=%s, \
     Signature=%s"
    algorithm credential service signed signature64

let plan_of ?(signer = signer_of ()) ?(query = "")
    ?(headers = []) ?unsupported_keys () =
  let headers =
    if List.mem_assoc "authorization" headers then headers
    else ("authorization", guest_auth ()) :: headers
  in
  let headers =
    if List.mem_assoc "x-amz-date" headers then headers
    else headers @ [ ("x-amz-date", "20150830T123600Z") ]
  in
  Aws.plan signer ~query ~headers ~unsupported_keys

let guest ?(signed = [ "host"; "x-amz-date" ]) ?(unsigned = false)
    () =
  { Aws.guest_date = "20150830T123600Z";
    guest_signed_headers = signed;
    guest_unsigned_payload = unsigned }

let sign_input ?(method_ = "GET") ?(scheme = "https")
    ?(host = "bucket.s3.amazonaws.com") ?port ?(path = "/key")
    ?(query = "") ?(headers = []) ?body ?body_exact_len
    ?(trailers = false) () =
  { Aws.sign_method = method_;
    sign_scheme = scheme;
    sign_host = host;
    sign_port = port;
    sign_path = path;
    sign_query = query;
    sign_headers = headers;
    sign_body = body;
    sign_body_exact_len = body_exact_len;
    sign_has_trailers = trailers }

let header_out signed name =
  List.assoc_opt name signed.Aws.signed_headers_out

let negative_probes =
  [ (* ---- secret source (8) ---- *)
    probe "env source spelling"
      (Aws.validate_proxy_secret_source (Aws.Env_var "AWS_KEY")
       = Ok ()
       && Aws.validate_proxy_secret_source (Aws.Env_var "A B")
          = Ok ()
       && is_error
            (Aws.validate_proxy_secret_source (Aws.Env_var ""))
       && is_error
            (Aws.validate_proxy_secret_source (Aws.Env_var "A=B"))
       && is_error
            (Aws.validate_proxy_secret_source
               (Aws.Env_var "A\000B")));
    probe "file source absolute only"
      (Aws.validate_proxy_secret_source (Aws.File "/etc/secret")
       = Ok ()
       && is_error
            (Aws.validate_proxy_secret_source
               (Aws.File "etc/secret"))
       && is_error
            (Aws.validate_proxy_secret_source
               (Aws.File "../secret"))
       && is_error
            (Aws.validate_proxy_secret_source (Aws.File "")));
    probe "file source windows spelling rejected"
      (is_error
         (Aws.validate_proxy_secret_source (Aws.File "C:/secret"))
       && is_error
            (Aws.validate_proxy_secret_source
               (Aws.File "C:\\secret"))
       && is_error
            (Aws.validate_proxy_secret_source
               (Aws.File "\\\\host\\secret"))
       && Aws.validate_proxy_secret_source (Aws.File "//etc/secret")
          = Ok ());
    probe "resolve missing and validate order"
      (let called = ref false in
       Aws.resolve_proxy_secret_source (Aws.Env_var "MISSING")
         ~env:(fun _ -> None)
         ~file:(fun _ -> Error "unused")
       = Error "missing proxy credential"
       && Aws.resolve_proxy_secret_source (Aws.Env_var "A=B")
            ~env:(fun _ ->
              called := true;
              Some "value")
            ~file:(fun _ -> Error "unused")
          = Error "invalid proxy secret source"
       && not !called);
    probe "resolve credential bounds"
      (Aws.resolve_proxy_secret_source (Aws.Env_var "K")
         ~env:(fun _ -> Some (String.make 65_536 'x'))
         ~file:(fun _ -> Error "unused")
       = Ok (String.make 65_536 'x')
       && Aws.resolve_proxy_secret_source (Aws.Env_var "K")
            ~env:(fun _ -> Some (String.make 65_537 'x'))
            ~file:(fun _ -> Error "unused")
          = Error "proxy credential is empty or exceeds 64 KiB"
       && is_error
            (Aws.resolve_proxy_secret_source (Aws.Env_var "K")
               ~env:(fun _ -> Some "")
               ~file:(fun _ -> Error "unused")));
    probe "resolve file callback"
      (Aws.resolve_proxy_secret_source (Aws.File "/run/secret")
         ~env:(fun _ -> None)
         ~file:(fun path -> Ok ("from:" ^ path))
       = Ok "from:/run/secret"
       && Aws.resolve_proxy_secret_source (Aws.File "/run/secret")
            ~env:(fun _ -> None)
            ~file:(fun _ -> Error "io wording")
          = Error "io wording");
    probe "secret source serde tags"
      (Aws.proxy_secret_source_serde_tag (Aws.Env_var "K")
       = "env_var"
       && Aws.proxy_secret_source_serde_tag (Aws.File "/k") = "file");
    probe "resolve invalid file no callback"
      (let called = ref false in
       is_error
         (Aws.resolve_proxy_secret_source (Aws.File "relative")
            ~env:(fun _ -> None)
            ~file:(fun _ ->
              called := true;
              Ok "value"))
       && not !called);
    (* ---- config (8) ---- *)
    probe "placeholder shape bounds"
      (Aws.validate_config
         (base_config ~placeholder:(String.make 128 'A') ())
       = Ok ()
       && Aws.validate_config
            (base_config ~placeholder:"MASKED_KEY-1" ())
          = Ok ()
       && Aws.validate_config
            (base_config ~placeholder:(String.make 129 'A') ())
          = Error "invalid AWS placeholder access key ID"
       && is_error
            (Aws.validate_config
               (base_config ~placeholder:"MASKED.KEY" ()))
       && is_error
            (Aws.validate_config (base_config ~placeholder:"" ())));
    probe "region service shape and order"
      (Aws.validate_config
         (base_config ~region:"us-east-1" ~service:"s3-object" ())
       = Ok ()
       && Aws.validate_config
            (base_config ~placeholder:"bad.key" ~region:"" ())
          = Error "invalid AWS placeholder access key ID"
       && Aws.validate_config (base_config ~region:"us_east" ())
          = Error "invalid AWS signing region or service"
       && is_error
            (Aws.validate_config (base_config ~service:"" ())));
    probe "port domain u16"
      (Aws.validate_config (base_config ~port:1 ()) = Ok ()
       && Aws.validate_config (base_config ~port:65_535 ()) = Ok ()
       && Aws.validate_config (base_config ~port:0 ())
          = Error "invalid AWS signing port"
       && Aws.validate_config (base_config ~port:70_000 ())
          = Error "invalid AWS signing port"
       && Aws.validate_config (base_config ~port:(-1) ())
          = Error "invalid AWS signing port");
    probe "body limit domain usize"
      (Aws.validate_config
         (base_config ~max_body_bytes:(16 * 1024 * 1024) ())
       = Ok ()
       && Aws.validate_config
            (base_config ~max_body_bytes:(16 * 1024 * 1024 + 1) ())
          = Error "AWS signing body limit exceeds 16 MiB"
       && Aws.validate_config (base_config ~max_body_bytes:(-1) ())
          = Error "AWS signing body limit exceeds 16 MiB");
    probe "compile resolve order"
      (let order = ref [] in
       match
         Aws.compile_config (base_config ())
           ~env:(fun name ->
             order := name :: !order;
             env_of default_env name)
           ~file:(fun _ -> Error "unused")
       with
       | Ok _ ->
           List.rev !order
           = [ "ACCESS_KEY"; "SECRET_KEY"; "SESSION_TOKEN" ]
       | Error _ -> false);
    probe "compile missing and provider"
      (Aws.compile_config (base_config ())
         ~env:(fun _ -> None)
         ~file:(fun _ -> Error "unused")
       = Error "missing proxy credential"
       &&
       let signer = signer_of () in
       signer.Aws.signer_credentials.Aws.cred_provider_name
       = "network-proxy"
       && signer.Aws.signer_credentials.Aws.cred_expires_after
          = None);
    probe "config defaults and fields"
      (Aws.https_port = 443
       && Aws.default_max_body_bytes = 8 * 1024 * 1024
       && Aws.config_field_names
          = [ "placeholder_access_key_id"; "region"; "service";
              "access_key_id"; "secret_access_key";
              "session_token"; "port"; "max_body_bytes" ]);
    probe "signer debug shape no credentials"
      (let debug = Aws.signer_debug (signer_of ()) in
       debug
       = "AwsSigV4Signer { config: AwsSigV4Config { \
          placeholder_access_key_id: \"MASKEDACCESSKEY\", \
          region: \"us-east-1\", service: \"s3\", access_key_id: \
          EnvVar(\"ACCESS_KEY\"), secret_access_key: \
          EnvVar(\"SECRET_KEY\"), session_token: \
          Some(EnvVar(\"SESSION_TOKEN\")), port: 443, \
          max_body_bytes: 1024 }, .. }"
       && not (Aws.contains_sub debug "AKIDEXAMPLE")
       && not (Aws.contains_sub debug "EXAMPLEKEY"));
    (* ---- authorization headers (10) ---- *)
    probe "authorization keys hmac"
      (Aws.authorization_keys (guest_auth ()) = [ "MASKEDACCESSKEY" ]
       && Aws.authorization_keys
            "AWS4-HMAC-SHA256 Credential=KEY"
          = [ "KEY" ]);
    probe "authorization keys ecdsa and other"
      (Aws.authorization_keys
         (guest_auth ~algorithm:"AWS4-ECDSA-P256-SHA256" ())
       = [ "MASKEDACCESSKEY" ]
       && Aws.authorization_keys
            (guest_auth ~algorithm:"Bearer" ())
          = []
       && Aws.authorization_keys "AWS4-HMAC-SHA256" = []
       && Aws.authorization_keys
            "aws4-hmac-sha256 Credential=KEY/20150830"
          = []);
    probe "authorization keys multiple and trim"
      (Aws.authorization_keys
         "AWS4-HMAC-SHA256 Credential=ONE/20150830, \
          Credential=TWO/20150830"
       = [ "ONE"; "TWO" ]
       && Aws.authorization_keys
            "AWS4-HMAC-SHA256 \t Credential=KEY/20150830 , \
             SignedHeaders=host"
          = [ "KEY" ]
       && Aws.authorization_keys
            "AWS4-HMAC-SHA256 credential=KEY/20150830"
          = []);
    probe "unsupported trailer shapes"
      (Aws.unsupported_signing_headers [ ("trailer", "x") ]
       && Aws.unsupported_signing_headers
            [ ("x-amz-trailer", "x") ]
       && Aws.unsupported_signing_headers
            [ ("x-amz-decoded-content-length", "5") ]
       && not (Aws.unsupported_signing_headers []));
    probe "content encoding aws chunked"
      (Aws.unsupported_signing_headers
         [ ("content-encoding", "aws-chunked") ]
       && Aws.unsupported_signing_headers
            [ ("content-encoding", "gzip, AWS-CHUNKED ") ]
       && not
            (Aws.unsupported_signing_headers
               [ ("content-encoding", "gzip") ])
       && not
            (Aws.unsupported_signing_headers
               [ ("content-encoding", "aws-chunked2") ]));
    probe "content encoding to_str failure"
      (Aws.unsupported_signing_headers
         [ ("content-encoding", "gzip\001") ]
       && Aws.unsupported_signing_headers
            [ ("content-encoding", "aws-chunked\127") ]
       && Aws.unsupported_signing_headers
            [ ("content-encoding", "gzip\195\169") ]
       && not
            (Aws.unsupported_signing_headers
               [ ("content-encoding", "gzip\t") ]));
    probe "streaming payload hash"
      (Aws.unsupported_signing_headers
         [ ( "x-amz-content-sha256",
             "STREAMING-AWS4-HMAC-SHA256-PAYLOAD" ) ]
       && not
            (Aws.unsupported_signing_headers
               [ ("x-amz-content-sha256", "UNSIGNED-PAYLOAD") ])
       && not
            (Aws.unsupported_signing_headers
               [ ("x-amz-content-sha256", "streaming-x") ]));
    probe "event stream and transfer framing"
      (Aws.unsupported_signing_headers
         [ ( "content-type",
             "application/vnd.amazon.eventstream" ) ]
       && Aws.unsupported_signing_headers
            [ ("transfer-encoding", "gzip") ]
       && Aws.unsupported_signing_headers
            [ ("transfer-encoding", "chunked");
              ("content-length", "5") ]
       && not
            (Aws.unsupported_signing_headers
               [ ("transfer-encoding", "chunked") ]));
    probe "preserve signing headers gate"
      (Aws.preserve_signing_headers [ ("trailer", "x") ] = None
       && Aws.preserve_signing_headers
            [ ("authorization", guest_auth ()) ]
          = None
       && Aws.preserve_signing_headers
            [ ("authorization", guest_auth ());
              ("trailer", "x") ]
          = Some
              (Aws.Unsupported_signing_keys [ "MASKEDACCESSKEY" ]));
    probe "preserve connection and to_str"
      (Aws.preserve_signing_headers
         [ ("authorization", guest_auth ());
           ("connection", "keep-alive, Authorization") ]
       = Some (Aws.Unsupported_signing_keys [ "MASKEDACCESSKEY" ])
       && Aws.preserve_signing_headers
            [ ("authorization", guest_auth ());
              ("connection", "keep-alive") ]
          = None
       && Aws.preserve_signing_headers
            [ ("authorization", guest_auth () ^ "\001");
              ("trailer", "x") ]
          = Some (Aws.Unsupported_signing_keys []));
    (* ---- guest env (8) ---- *)
    probe "guest placeholders ok"
      (Aws.validate_guest_placeholders [ signer_of () ] = Ok ()
       && Aws.validate_guest_placeholders [] = Ok ());
    probe "placeholder contains real credential"
      (Aws.validate_guest_placeholders
         [ signer_of ~placeholder:"GUESTAKIDEXAMPLE" () ]
       = Error "AWS guest placeholders overlap a real credential"
       && is_error
            (Aws.validate_guest_placeholders
               [ signer_of
                   ~env:
                     [ ("ACCESS_KEY", "AKIDEXAMPLE");
                       ("SECRET_KEY", "local-aws");
                       ("SESSION_TOKEN", "secret-session-token") ]
                   () ]));
    probe "cross signer and token overlap"
      (is_error
         (Aws.validate_guest_placeholders
            [ signer_of ();
              signer_of ~service:"sts"
                ~placeholder:"GUESTAKIDEXAMPLE"
                ~env:
                  [ ("ACCESS_KEY", "OTHERKEY");
                    ("SECRET_KEY", "other-secret");
                    ("SESSION_TOKEN", "other-token") ]
                () ])
       && is_error
            (Aws.validate_guest_placeholders
               [ signer_of
                   ~env:
                     [ ("ACCESS_KEY", "AKIDEXAMPLE");
                       ("SECRET_KEY", "some-secret");
                       ("SESSION_TOKEN", "local-aws") ]
                   () ]));
    probe "snapshot env keys gates"
      (Aws.snapshot_env_keys
         ~is_managed_ca_bundle_path:(fun _ -> false)
         [ ("AWS_SECRET_ACCESS_KEY", Aws.dummy_secret) ]
       = Some
           [ "AWS_ACCESS_KEY_ID"; "AWS_SECRET_ACCESS_KEY";
             "AWS_SESSION_TOKEN"; "AWS_SECURITY_TOKEN";
             "AWS_CA_BUNDLE" ]
       && Aws.snapshot_env_keys
            ~is_managed_ca_bundle_path:(fun _ -> false)
            [ ("AWS_SECRET_ACCESS_KEY", "unrelated") ]
          = None
       && Aws.snapshot_env_keys
            ~is_managed_ca_bundle_path:(fun path ->
              path = "/managed/ca.pem")
            [ ("AWS_CA_BUNDLE", "/managed/ca.pem") ]
          <> None);
    probe "snapshot env keys case"
      (Aws.snapshot_env_keys
         ~is_managed_ca_bundle_path:(fun _ -> false)
         [ ("aws_secret_access_key", Aws.dummy_secret) ]
       = None
       && Aws.snapshot_env_keys ~on_windows:true
            ~is_managed_ca_bundle_path:(fun _ -> false)
            [ ("aws_secret_access_key", Aws.dummy_secret) ]
          <> None);
    probe "mask env selection installs dummies"
      (let env =
         Aws.mask_local_aws_env [ signer_of () ]
           [ ("AWS_ACCESS_KEY_ID", "AKIDEXAMPLE");
             ("AWS_SECRET_ACCESS_KEY", "real-secret");
             ("AWS_SECURITY_TOKEN", "old");
             ("OTHER", "key AKIDEXAMPLE here") ]
           ~ca_path:None
       in
       Aws.env_value env "AWS_ACCESS_KEY_ID"
       = Some "MASKEDACCESSKEY"
       && Aws.env_value env "AWS_SECRET_ACCESS_KEY"
          = Some Aws.dummy_secret
       && Aws.env_value env "AWS_SESSION_TOKEN"
          = Some Aws.dummy_token
       && Aws.env_value env "AWS_SECURITY_TOKEN" = None
       && Aws.env_value env "OTHER"
          = Some "key MASKEDACCESSKEY here");
    probe "mask env ambiguity and profile"
      (let other =
         signer_of ~service:"sts" ~placeholder:"OTHERPLACEHOLDER"
           ~env:
             [ ("ACCESS_KEY", "AKIDEXAMPLE");
               ("SECRET_KEY", "other-secret");
               ("SESSION_TOKEN", "other-token") ]
           ()
       in
       let env =
         Aws.mask_local_aws_env [ signer_of (); other ]
           [ ("AWS_ACCESS_KEY_ID", "AKIDEXAMPLE");
             ("AWS_SECRET_ACCESS_KEY", "x") ]
           ~ca_path:None
       in
       Aws.env_value env "AWS_ACCESS_KEY_ID" = None
       && Aws.env_value env "AWS_SECRET_ACCESS_KEY" = None
       &&
       let env =
         Aws.mask_local_aws_env [ signer_of () ]
           [ ("AWS_PROFILE", "mine");
             ("OTHER", "AKIDEXAMPLE") ]
           ~ca_path:None
       in
       Aws.env_value env "AWS_ACCESS_KEY_ID" = None
       && Aws.env_value env "OTHER" = Some "MASKEDACCESSKEY");
    probe "mask text and ca bundle fill"
      (Aws.mask_local_aws_text [ signer_of () ]
         "AKIDEXAMPLE wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY \
          secret-session-token"
       = "MASKEDACCESSKEY " ^ Aws.dummy_secret ^ " "
         ^ Aws.dummy_token
       &&
       let env =
         Aws.mask_local_aws_env [ signer_of () ]
           [ ("AWS_CA_BUNDLE", "") ]
           ~ca_path:(Some "/managed/ca.pem")
       in
       Aws.env_value env "AWS_CA_BUNDLE" = Some "/managed/ca.pem"
       &&
       let env =
         Aws.mask_local_aws_env [ signer_of () ]
           [ ("AWS_CA_BUNDLE", "/custom/ca.pem") ]
           ~ca_path:(Some "/managed/ca.pem")
       in
       Aws.env_value env "AWS_CA_BUNDLE" = Some "/custom/ca.pem"
       && Aws.mask_local_aws_env [] [ ("A", "AKIDEXAMPLE") ]
            ~ca_path:None
          = [ ("A", "AKIDEXAMPLE") ]);
    (* ---- plan (10) ---- *)
    probe "plan selects guest signature"
      (match plan_of () with
       | Ok (Some guest) ->
           guest.Aws.guest_signed_headers
           = [ "host"; "x-amz-date" ]
           && not guest.Aws.guest_unsigned_payload
           && guest.Aws.guest_date = "20150830T123600Z"
       | _ -> false);
    probe "plan no select and ecdsa"
      (Aws.plan (signer_of ()) ~query:"" ~headers:[]
         ~unsupported_keys:None
       = Ok None
       && Aws.plan (signer_of ()) ~query:""
            ~headers:
              [ ( "authorization",
                  guest_auth
                    ~credential:"OTHERKEY/20150830/us-east-1" () );
                ("x-amz-date", "20150830T123600Z") ]
            ~unsupported_keys:None
          = Ok None
       && plan_of
            ~headers:
              [ ( "authorization",
                  guest_auth
                    ~algorithm:"AWS4-ECDSA-P256-SHA256" () ) ]
            ()
          = Error "unsupported AWS signature algorithm"
       && Aws.plan (signer_of ()) ~query:""
            ~headers:
              [ ("authorization", guest_auth () ^ "\001");
                ("x-amz-date", "20150830T123600Z") ]
            ~unsupported_keys:None
          = Ok None);
    probe "plan presigned query refusal"
      (plan_of
         ~query:
           "X-Amz-Credential=MASKEDACCESSKEY%2F20150830&\
            X-Amz-Signature=guest"
         ()
       = Error "cannot re-sign a presigned AWS URL"
       && plan_of
            ~query:"x-amz-credential=OTHERKEY%2F20150830" ()
          <> Error "cannot re-sign a presigned AWS URL"
       && Aws.plan (signer_of ())
            ~query:"X-Amz-Signature=guest" ~headers:[]
            ~unsupported_keys:None
          = Ok None);
    probe "plan preserved unsupported keys"
      (plan_of
         ~unsupported_keys:
           (Aws.Unsupported_signing_keys [ "MASKEDACCESSKEY" ])
         ()
       = Error "unsupported AWS signing headers"
       && (match
             plan_of
               ~unsupported_keys:
                 (Aws.Unsupported_signing_keys [ "OTHER" ])
               ()
           with
           | Ok (Some _) -> true
           | _ -> false));
    probe "plan ambiguous shapes"
      (plan_of
         ~headers:
           [ ("authorization", guest_auth ());
             ("authorization", guest_auth ()) ]
         ()
       = Error "ambiguous or unsupported AWS signing request"
       && plan_of ~query:"X-Amz-Signature=guest" ()
          = Error "ambiguous or unsupported AWS signing request"
       && plan_of ~headers:[ ("trailer", "x") ] ()
          = Error "ambiguous or unsupported AWS signing request");
    probe "plan fields and signature"
      (let auth fields =
         "AWS4-HMAC-SHA256 " ^ fields
       in
       let scope =
         "Credential=MASKEDACCESSKEY/20150830/us-east-1/s3/\
          aws4_request"
       in
       plan_of
         ~headers:
           [ ( "authorization",
               auth
                 (scope
                  ^ ", SignedHeaders=host;x-amz-date, \
                     Signature="
                  ^ signature64 ^ ", Extra=1") ) ]
         ()
       = Error "invalid AWS authorization field"
       && plan_of
            ~headers:
              [ ( "authorization",
                  auth
                    (scope ^ ", " ^ scope
                     ^ ", SignedHeaders=host;x-amz-date, \
                        Signature="
                     ^ signature64) ) ]
            ()
          = Error "invalid AWS authorization field"
       && plan_of
            ~headers:
              [ ( "authorization",
                  auth
                    (scope
                     ^ ", SignedHeaders=host;x-amz-date, \
                        Signature="
                     ^ String.make 63 '0') ) ]
            ()
          = Error "invalid AWS signature"
       && (match
             plan_of
               ~headers:
                 [ ( "authorization",
                     auth
                       (scope
                        ^ ", SignedHeaders=host;x-amz-date, \
                           Signature="
                        ^ String.make 64 'A') ) ]
               ()
           with
           | Ok (Some _) -> true
           | _ -> false));
    probe "plan date calendar"
      (let with_date date credential_date =
         plan_of
           ~headers:
             [ ( "authorization",
                 guest_auth
                   ~credential:
                     ("MASKEDACCESSKEY/" ^ credential_date
                      ^ "/us-east-1")
                   () );
               ("x-amz-date", date) ]
           ()
       in
       with_date "20150230T123600Z" "20150230"
       = Error "invalid AWS signing date"
       && with_date "20150229T123600Z" "20150229"
          = Error "invalid AWS signing date"
       && (match with_date "20160229T123600Z" "20160229" with
           | Ok (Some _) -> true
           | _ -> false)
       && plan_of ~headers:[ ("x-amz-date", "20150830T123600Z\001") ]
            ()
          = Error "missing AWS signing date"
       && Aws.plan (signer_of ()) ~query:""
            ~headers:[ ("authorization", guest_auth ()) ]
            ~unsupported_keys:None
          = Error "missing AWS signing date");
    probe "plan scope and missing signed"
      (plan_of
         ~headers:
           [ ( "authorization",
               guest_auth
                 ~credential:"MASKEDACCESSKEY/20150830/eu-west-1"
                 () ) ]
         ()
       = Error
           "AWS credential scope does not match the configured \
            destination"
       && plan_of
            ~headers:
              [ ( "authorization",
                  guest_auth ~service:"sts" () ) ]
            ()
          = Error
              "AWS credential scope does not match the \
               configured destination"
       && plan_of
            ~headers:
              [ ( "authorization",
                  "AWS4-HMAC-SHA256 \
                   Credential=MASKEDACCESSKEY/20150830/us-east-1/\
                   s3/aws4_request, Signature="
                  ^ signature64 ) ]
            ()
          = Error "missing AWS signed headers");
    probe "plan signed header list"
      (let bad signed =
         plan_of
           ~headers:
             [ ("authorization", guest_auth ~signed ()) ]
           ()
       in
       bad "x-amz-date;host"
       = Error "invalid AWS signed header list"
       && bad "host;host;x-amz-date"
          = Error "invalid AWS signed header list"
       && bad "Host;x-amz-date"
          = Error "invalid AWS signed header"
       && bad "host"
          = Error "invalid AWS signed header list"
       && bad "authorization;host;x-amz-date"
          = Error "invalid AWS signed header list"
       && bad "host;x-amz-date;x-missing"
          = Error "invalid AWS signed header list"
       && (match
             plan_of
               ~headers:
                 [ ( "authorization",
                     guest_auth
                       ~signed:"host;x-amz-date;x-amz-security-token"
                       () ) ]
               ()
           with
           | Ok (Some _) -> true
           | _ -> false)
       && plan_of
            ~signer:(signer_of ~token_source:false ())
            ~headers:
              [ ( "authorization",
                  guest_auth
                    ~signed:"host;x-amz-date;x-amz-security-token"
                    () ) ]
            ()
          = Error "invalid AWS signed header list");
    probe "plan payload hash and aoss"
      (plan_of
         ~headers:
           [ ("x-amz-content-sha256", "UNSIGNED-PAYLOAD");
             ("x-amz-content-sha256", "UNSIGNED-PAYLOAD") ]
         ()
       = Error "ambiguous AWS payload hash"
       && plan_of ~signer:(signer_of ~service:"aoss" ())
            ~headers:
              [ ( "authorization",
                  guest_auth ~service:"aoss" () );
                ("x-amz-content-sha256", "UNSIGNED-PAYLOAD") ]
            ()
          = Error "OpenSearch Serverless requires a signed payload"
       && (match
             plan_of
               ~headers:
                 [ ("x-amz-content-sha256", "UNSIGNED-PAYLOAD") ]
               ()
           with
           | Ok (Some guest) -> guest.Aws.guest_unsigned_payload
           | _ -> false)
       && plan_of
            ~headers:
              [ ( "x-amz-content-sha256",
                  "STREAMING-AWS4-HMAC-SHA256-PAYLOAD" ) ]
            ()
          = Error "ambiguous or unsupported AWS signing request");
    (* ---- sign / canonical (8) ---- *)
    probe "iam published signature vector"
      (let signer =
         signer_of ~service:"iam" ~token_source:false ()
       in
       match
         Aws.sign signer
           (guest
              ~signed:[ "content-type"; "host"; "x-amz-date" ]
              ())
           (sign_input ~host:"iam.amazonaws.com" ~path:"/"
              ~query:"Action=ListUsers&Version=2010-05-08"
              ~headers:
                [ ( "content-type",
                    "application/x-www-form-urlencoded; \
                     charset=utf-8" ) ]
              ())
       with
       | Ok signed ->
           header_out signed "authorization"
           = Some Aws.iam_vector_authorization
       | Error _ -> false);
    probe "sign scheme and port"
      (Aws.sign (signer_of ()) (guest ())
         (sign_input ~scheme:"http" ())
       = Error
           "AWS signing requires the configured HTTPS origin and \
            supported framing"
       && is_error
            (Aws.sign (signer_of ()) (guest ())
               (sign_input ~port:8443 ()))
       && (match
             Aws.sign
               (signer_of ~port:8443 ())
               (guest ()) (sign_input ~port:8443 ())
           with
           | Ok _ -> true
           | Error _ -> false));
    probe "sign body framing"
      ((match
          Aws.sign (signer_of ()) (guest ())
            (sign_input ~method_:"PUT" ~body:"hello"
               ~headers:[ ("content-length", "5") ] ())
        with
        | Ok signed ->
            signed.Aws.signed_payload_hash = Aws.hello_payload_hash
            && signed.Aws.signed_retain_body_budget
        | Error _ -> false)
       && is_error
            (Aws.sign (signer_of ()) (guest ())
               (sign_input ~body:"hello" ~trailers:true ()))
       && is_error
            (Aws.sign (signer_of ()) (guest ())
               (sign_input ~body:"hello"
                  ~headers:[ ("content-length", "1") ] ()))
       && is_error
            (Aws.sign
               (signer_of ~max_body_bytes:4 ())
               (guest ()) (sign_input ~body:"hello" ()))
       && is_error
            (Aws.sign (signer_of ())
               (guest ~unsigned:true ())
               (sign_input
                  ~headers:[ ("content-length", "5") ] ()))
       && (match
             Aws.sign (signer_of ())
               (guest ~unsigned:true ())
               (sign_input ~body_exact_len:5
                  ~headers:[ ("content-length", "5") ] ())
           with
           | Ok signed ->
               signed.Aws.signed_payload_hash = "UNSIGNED-PAYLOAD"
               && not signed.Aws.signed_retain_body_budget
           | Error _ -> false));
    probe "sign connection headers"
      (Aws.sign (signer_of ()) (guest ())
         (sign_input ~headers:[ ("connection", "close") ] ())
       = Error
           "AWS signing cannot forward connection-specific headers"
       && is_error
            (Aws.sign (signer_of ()) (guest ())
               (sign_input ~headers:[ ("upgrade", "websocket") ]
                  ()))
       && (match
             Aws.sign (signer_of ()) (guest ())
               (sign_input
                  ~headers:
                    [ ("keep-alive", "timeout=5");
                      ("sec-websocket-key", "abc");
                      ("transfer-encoding", "chunked") ]
                  ())
           with
           | Ok signed ->
               header_out signed "keep-alive" = None
               && header_out signed "sec-websocket-key" = None
               && header_out signed "transfer-encoding" = None
           | Error _ -> false));
    probe "sign cookie join"
      ((match
          Aws.sign (signer_of ())
            (guest ~signed:[ "cookie"; "host"; "x-amz-date" ] ())
            (sign_input
               ~headers:[ ("cookie", "a=1"); ("cookie", "b=2") ]
               ())
        with
        | Ok signed -> header_out signed "cookie" = Some "a=1; b=2"
        | Error _ -> false)
       && Aws.sign (signer_of ()) (guest ())
            (sign_input ~headers:[ ("cookie", "a=1\001") ] ())
          = Error "AWS signing requires textual headers");
    probe "canonical uri modes"
      (Aws.canonical_uri ~service:"s3" "/a%20b//key" = "/a%20b//key"
       && Aws.canonical_uri ~service:"iam" "/a%20b//key/"
          = "/a%2520b/key/"
       && Aws.canonical_uri ~service:"iam" "/a/./b/../c"
          = "/a/c"
       && Aws.canonical_uri ~service:"iam" "" = "/"
       && Aws.canonical_uri ~service:"iam" "/foo/" = "/foo/");
    probe "canonical query modes"
      (Aws.canonical_query ~service:"s3"
         "z=last&a=two&a=one&space=a%20b"
       = "a=one&a=two&space=a%20b&z=last"
       && Aws.canonical_query ~service:"iam" "space=a%20b"
          = "space=a%2520b"
       && Aws.canonical_query ~service:"iam" "a=b+c" = "a=b%2Bc"
       && Aws.canonical_query ~service:"iam" "bare&empty="
          = "bare=&empty=");
    probe "sign settings host token hash"
      (let settings =
         Aws.signing_settings_for (signer_of ())
           (guest
              ~signed:[ "host"; "x-amz-content-sha256"; "x-amz-date" ]
              ())
       in
       settings.Aws.settings_percent_encoding = "single"
       && settings.Aws.settings_uri_normalization = "disabled"
       && settings.Aws.settings_payload_checksum_kind
          = "x-amz-sha256"
       && settings.Aws.settings_excluded_headers = None
       &&
       match
         Aws.sign
           (signer_of ~service:"iam" ())
           (guest
              ~signed:[ "host"; "x-amz-content-sha256"; "x-amz-date" ]
              ())
           (sign_input ~host:"iam.amazonaws.com"
              ~headers:[ ("host", "virtual.example.com") ] ())
       with
       | Ok signed ->
           header_out signed "host" = Some "virtual.example.com"
           && header_out signed "x-amz-content-sha256"
              = Some
                  "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
           && header_out signed "x-amz-security-token"
              = Some "secret-session-token"
           && List.mem "authorization" signed.Aws.signed_sensitive
           && List.mem "x-amz-security-token"
                signed.Aws.signed_sensitive
           && (match header_out signed "authorization" with
               | Some auth ->
                   Aws.contains_sub auth
                     "SignedHeaders=host;x-amz-content-sha256;\
                      x-amz-date;x-amz-security-token"
               | None -> false)
       | Error _ -> false) ]

let negative_probes_pass =
  List.length negative_probes = deepened_count
  && List.for_all (fun p -> p.probe_passed) negative_probes
