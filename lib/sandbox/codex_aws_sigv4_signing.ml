(* AWS SigV4 trusted re-signing (network-proxy, sandbox side).
   Transcription only: no socket, DNS, proxy listener, credential
   file read, or differential check runs here. 12h hard rule to
   2026-12-24 07:36 CST.

   Upstream (codex 52baeae): network-proxy/src/aws_sigv4.rs (656)
   transcribed as executable pure semantics -- ProxySecretSource
   validate/resolve bounds, AwsSigV4Config validate/compile order,
   preserve_signing_headers + authorization_keys,
   unsupported_signing_headers, guest placeholder validation,
   snapshot_env_keys, mask_local_aws_env / mask_local_aws_text,
   AwsSigV4Signer::plan validation order, and sign() header/body
   preparation order -- plus the canonical-request / string-to-sign
   / signing-key derivation the upstream delegates to the aws-sigv4
   crate (settings pinned in sign(): excluded_headers=None, S3
   family Single percent-encoding + disabled URI normalization,
   XAmzSha256 payload checksum kind when the guest signed that
   header), and aws_sigv4_tests.rs (370) goldens.

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): sha256_hex from Codex_linux_helper_mounts,
   supported_transfer_framing / is_amazon_event_stream /
   content_length_matches + the ordered header-pair shape from
   Codex_network_proxy_request_policy. ococ checked: no AWS
   signing equivalent (sqrequest carries opencode transport
   semantics, CONTRACT section 6). New-written: everything else.
   Verbatim-copy registration: error wordings, bounds, header and
   env names, dummy placeholder constants, and test vectors are
   copied 1:1; real credential values never enter this module --
   compile takes resolver callbacks, exactly the upstream trust
   boundary. *)

(* ---- shared helpers ---- *)

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub s i m = sub || go (i + 1))
    in
    go 0

let lower = String.lowercase_ascii

let trim s =
  let n = String.length s in
  let rec lo i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t') then lo (i + 1) else i
  in
  let rec hi i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t') then hi (i - 1)
    else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

let replace_all s ~from ~into_ =
  if from = "" then s
  else
    let n = String.length s and m = String.length from in
    let buf = Buffer.create n in
    let rec go i =
      if i >= n then ()
      else if i + m <= n && String.sub s i m = from then begin
        Buffer.add_string buf into_;
        go (i + m)
      end
      else begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf

type headers = (string * string) list

let header_values headers name =
  List.filter_map
    (fun (n, v) -> if lower n = lower name then Some v else None)
    headers

let header_present headers name = header_values headers name <> []

let remove_header headers name =
  List.filter (fun (n, _) -> lower n <> lower name) headers

(* HeaderMap::insert replaces every existing value. *)
let insert_header headers name value =
  remove_header headers name @ [ (name, value) ]

let is_ascii s =
  let rec go i =
    i = String.length s || (Char.code s.[i] < 128 && go (i + 1))
  in
  go 0

(* HeaderValue::to_str succeeds only for visible ASCII plus
   tab/space; control, DEL and obs-text bytes fail.  Round 74:
   the is_ascii guards let a control/DEL byte ride through
   content-encoding, authorization, date, cookie and signed
   header values upstream rejects or ignores. *)
let header_value_to_str_ok s =
  let rec go i =
    i = String.length s
    || ((s.[i] = '\t' || (s.[i] >= ' ' && s.[i] <= '~'))
        && go (i + 1))
  in
  go 0

let all_bytes pred s =
  let rec go i = i = String.length s || (pred s.[i] && go (i + 1)) in
  go 0

let is_ascii_alphanumeric c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')

let is_ascii_hexdigit c =
  (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
  || (c >= 'A' && c <= 'F')

(* ---- ProxySecretSource ---- *)

(* serde rename_all = "snake_case": {"env_var": name} /
   {"file": path}. A credential source in the trusted proxy
   process, never in the executor environment. *)
type proxy_secret_source = Env_var of string | File of string

let proxy_secret_source_serde_tag = function
  | Env_var _ -> "env_var"
  | File _ -> "file"

(* Path::is_absolute on the Unix host this module models: a
   leading '/' only.  Round 74: Windows drive/UNC spellings
   validated here but AbsolutePathBuf::from_absolute_path
   rejects them on Unix, so a C:/... secret source passed
   validate and reached the file callback.  The Windows arm
   is not modelled (platform_verified = false). *)
let is_absolute_path path = starts_with ~prefix:"/" path

let validate_proxy_secret_source = function
  | Env_var name
    when name <> "" && not (String.contains name '=')
         && not (String.contains name '\000') ->
      Ok ()
  | File path when is_absolute_path path -> Ok ()
  | Env_var _ | File _ -> Error "invalid proxy secret source"

let proxy_credential_max_bytes = 65_536

(* resolve: validate first, then the source callback, then the
   empty / 64 KiB bound. File paths go through
   AbsolutePathBuf::from_absolute_path before the callback. *)
let resolve_proxy_secret_source source ~env ~file =
  match validate_proxy_secret_source source with
  | Error _ as e -> e
  | Ok () -> (
      let value =
        match source with
        | Env_var name -> (
            match env name with
            | Some value -> Ok value
            | None -> Error "missing proxy credential")
        | File path -> file path
      in
      match value with
      | Error _ as e -> e
      | Ok value ->
          if value = "" || String.length value > proxy_credential_max_bytes
          then Error "proxy credential is empty or exceeds 64 KiB"
          else Ok value)

(* ---- AwsSigV4Config ---- *)

(* serde deny_unknown_fields; port defaults to https_port,
   max_body_bytes to default_max_body_bytes. *)
type aws_sigv4_config = {
  placeholder_access_key_id : string;
  region : string;
  service : string;
  access_key_id : proxy_secret_source;
  secret_access_key : proxy_secret_source;
  session_token : proxy_secret_source option;
  port : int;
  max_body_bytes : int;
}

let https_port = 443
let default_max_body_bytes = 8 * 1024 * 1024
let max_configured_body_bytes = 16 * 1024 * 1024

let config_field_names =
  [ "placeholder_access_key_id"; "region"; "service";
    "access_key_id"; "secret_access_key"; "session_token"; "port";
    "max_body_bytes" ]

(* validate order: placeholder shape, region/service shape, port,
   body limit, then the three secret sources in field order. *)
let validate_config config =
  let placeholder = config.placeholder_access_key_id in
  if
    placeholder = "" || String.length placeholder > 128
    || not
         (all_bytes
            (fun c -> is_ascii_alphanumeric c || c = '_' || c = '-')
            placeholder)
  then Error "invalid AWS placeholder access key ID"
  else if
    List.exists
      (fun value ->
        value = ""
        || not
             (all_bytes
                (fun c -> is_ascii_alphanumeric c || c = '-')
                value))
      [ config.region; config.service ]
  then Error "invalid AWS signing region or service"
  else if config.port < 1 || config.port > 65_535 then
    (* port is u16 upstream; round 74: 70000 and negatives
       validated and sign() then matched a port no URI can
       carry. *)
    Error "invalid AWS signing port"
  else if
    config.max_body_bytes < 0
    || config.max_body_bytes > max_configured_body_bytes
  then
    Error "AWS signing body limit exceeds 16 MiB"
  else
    match validate_proxy_secret_source config.access_key_id with
    | Error _ as e -> e
    | Ok () -> (
        match validate_proxy_secret_source config.secret_access_key with
        | Error _ as e -> e
        | Ok () -> (
            match config.session_token with
            | None -> Ok ()
            | Some token -> validate_proxy_secret_source token))

type credentials = {
  cred_access_key_id : string;
  cred_secret_access_key : string;
  cred_session_token : string option;
  cred_expires_after : string option;
  cred_provider_name : string;
}

type aws_sigv4_signer = {
  signer_config : aws_sigv4_config;
  signer_credentials : credentials;
}

(* Debug for AwsSigV4Signer prints only the config,
   finish_non_exhaustive: credentials never render. *)
let signer_debug signer =
  let source_debug = function
    | Env_var name -> Printf.sprintf "EnvVar(%S)" name
    | File path -> Printf.sprintf "File(%S)" path
  in
  let config = signer.signer_config in
  Printf.sprintf
    "AwsSigV4Signer { config: AwsSigV4Config { \
     placeholder_access_key_id: %S, region: %S, service: %S, \
     access_key_id: %s, secret_access_key: %s, session_token: \
     %s, port: %d, max_body_bytes: %d }, .. }"
    config.placeholder_access_key_id config.region config.service
    (source_debug config.access_key_id)
    (source_debug config.secret_access_key)
    (match config.session_token with
     | None -> "None"
     | Some source -> "Some(" ^ source_debug source ^ ")")
    config.port config.max_body_bytes

(* compile: validate, then resolve access key, secret, session
   token in that order; expires_after None, provider
   "network-proxy". *)
let compile_config config ~env ~file =
  match validate_config config with
  | Error _ as e -> e
  | Ok () -> (
      match resolve_proxy_secret_source config.access_key_id ~env ~file with
      | Error _ as e -> e
      | Ok access -> (
          match
            resolve_proxy_secret_source config.secret_access_key ~env
              ~file
          with
          | Error _ as e -> e
          | Ok secret -> (
              let token =
                match config.session_token with
                | None -> Ok None
                | Some source -> (
                    match resolve_proxy_secret_source source ~env ~file with
                    | Ok value -> Ok (Some value)
                    | Error _ as e -> e)
              in
              match token with
              | Error _ as e -> e
              | Ok session_token ->
                  Ok
                    {
                      signer_config = config;
                      signer_credentials =
                        {
                          cred_access_key_id = access;
                          cred_secret_access_key = secret;
                          cred_session_token = session_token;
                          cred_expires_after = None;
                          cred_provider_name = "network-proxy";
                        };
                    })))

(* ---- authorization header inspection ---- *)

(* authorization_keys: only the two AWS4 algorithms carry fields;
   each comma field trimmed, Credential= prefix, key is the scope
   segment before the first '/'. *)
let authorization_keys auth =
  let fields =
    match String.index_opt auth ' ' with
    | Some i ->
        let algorithm = String.sub auth 0 i in
        if
          algorithm = "AWS4-HMAC-SHA256"
          || algorithm = "AWS4-ECDSA-P256-SHA256"
        then
          String.sub auth (i + 1) (String.length auth - i - 1)
        else ""
    | None -> ""
  in
  List.filter_map
    (fun field ->
      let field = trim field in
      if starts_with ~prefix:"Credential=" field then
        let value =
          String.sub field 11 (String.length field - 11)
        in
        Some
          (match String.index_opt value '/' with
           | Some i -> String.sub value 0 i
           | None -> value)
      else None)
    (String.split_on_char ',' fields)

(* unsupported_signing_headers: streaming / trailer / chunked
   shapes fail closed. A non-textual content-encoding value also
   counts as aws-chunked (map_or true). *)
let unsupported_signing_headers headers =
  (not
     (Codex_network_proxy_request_policy.supported_transfer_framing
        headers))
  || Codex_network_proxy_request_policy.is_amazon_event_stream headers
  || header_present headers "trailer"
  || header_present headers "x-amz-trailer"
  || header_present headers "x-amz-decoded-content-length"
  || List.exists
       (fun value ->
         (not (header_value_to_str_ok value))
         || List.exists
              (fun coding -> lower (trim coding) = "aws-chunked")
              (String.split_on_char ',' value))
       (header_values headers "content-encoding")
  || List.exists
       (fun value -> starts_with ~prefix:"STREAMING-" value)
       (header_values headers "x-amz-content-sha256")

(* Connection typed header: comma tokens naming hop headers. *)
let connection_contains_header headers name =
  List.exists
    (fun value ->
      List.exists
        (fun token -> lower (trim token) = lower name)
        (String.split_on_char ',' value))
    (header_values headers "connection")

(* preserve_signing_headers: keep only the guest key IDs needed
   to deny a selected request after hop-header removal. The
   extension is inserted only when an authorization header is
   present AND (unsupported framing OR Connection names
   authorization). Debug renders the bare type name. *)
type unsupported_signing_keys = Unsupported_signing_keys of string list

let unsupported_signing_keys_debug = "UnsupportedSigningKeys"

let preserve_signing_headers headers =
  if
    header_present headers "authorization"
    && (unsupported_signing_headers headers
        || connection_contains_header headers "authorization")
  then
    Some
      (Unsupported_signing_keys
         (List.concat_map
            (fun value ->
              if header_value_to_str_ok value then
                authorization_keys value
              else [])
            (header_values headers "authorization")))
  else None

(* ---- guest placeholders + local env masking ---- *)

let dummy_secret = "codex-local-aws-secret"
let dummy_token = "codex-local-aws-token"
let aws_ca_bundle = "AWS_CA_BUNDLE"

(* Every value exposed to a child must be safe with respect to
   every configured pair: neither dummy nor any signer's
   placeholder may contain any real credential component. *)
let validate_guest_placeholders signers =
  let placeholders =
    dummy_secret :: dummy_token
    :: List.map
         (fun signer -> signer.signer_config.placeholder_access_key_id)
         signers
  in
  let ok =
    List.for_all
      (fun signer ->
        let reals =
          signer.signer_credentials.cred_access_key_id
          :: signer.signer_credentials.cred_secret_access_key
          :: (match signer.signer_credentials.cred_session_token with
              | Some token -> [ token ]
              | None -> [])
        in
        List.for_all
          (fun placeholder ->
            List.for_all
              (fun real -> not (contains_sub placeholder real))
              reals)
          placeholders)
      signers
  in
  if ok then Ok ()
  else Error "AWS guest placeholders overlap a real credential"

(* env_value / set_env_value / remove_env_value (credential
   broker): env_key_matches is exact off Windows and
   case-insensitive only under cfg!(windows) upstream; the
   earlier always-case-insensitive form let a lowercase
   aws_secret_access_key trigger the snapshot on Linux, which
   upstream does not.  Round 53 fix. *)
let env_key_matches ~on_windows candidate expected =
  if on_windows then lower candidate = lower expected
  else candidate = expected

let env_value ?(on_windows = false) env name =
  List.find_map
    (fun (key, value) ->
      if env_key_matches ~on_windows key name then Some value
      else None)
    env

let remove_env_value ?(on_windows = false) env name =
  List.filter
    (fun (key, _) -> not (env_key_matches ~on_windows key name))
    env

let set_env_value ?(on_windows = false) env name value =
  remove_env_value ~on_windows env name @ [ (name, value) ]

(* snapshot_env_keys: the five AWS keys join the snapshot only
   when the secret already holds the dummy or AWS_CA_BUNDLE
   points at the managed MITM CA bundle. The path predicate is
   certs::is_managed_mitm_ca_trust_bundle_path, injected. *)
let snapshot_env_keys ?(on_windows = false) env
    ~is_managed_ca_bundle_path =
  if
    env_value ~on_windows env "AWS_SECRET_ACCESS_KEY"
    = Some dummy_secret
    || (match env_value ~on_windows env aws_ca_bundle with
        | Some path -> is_managed_ca_bundle_path path
        | None -> false)
  then
    Some
      [ "AWS_ACCESS_KEY_ID"; "AWS_SECRET_ACCESS_KEY";
        "AWS_SESSION_TOKEN"; "AWS_SECURITY_TOKEN"; aws_ca_bundle ]
  else None

let mask_local_aws_text signers text =
  List.fold_left
    (fun text signer ->
      let pairs =
        [ ( Some signer.signer_credentials.cred_access_key_id,
            signer.signer_config.placeholder_access_key_id );
          ( Some signer.signer_credentials.cred_secret_access_key,
            dummy_secret );
          (signer.signer_credentials.cred_session_token, dummy_token) ]
      in
      List.fold_left
        (fun text (real, dummy) ->
          match real with
          | Some real when contains_sub text real ->
              replace_all text ~from:real ~into_:dummy
          | _ -> text)
        text pairs)
    text signers

(* mask_local_aws_env order: no signers = no-op; fill empty
   AWS_CA_BUNDLE from ca_path; select by access key (real or
   placeholder) or by default only when no profile is named;
   ambiguous access (candidates disagree on placeholder or
   token presence) removes all four keys; a unique selection
   installs placeholder + dummy secret and token iff the pair
   has one. Every env value is text-masked before either arm,
   including pairs the SDK did not select. *)
let mask_local_aws_env signers env ~ca_path =
  if signers = [] then env
  else
    let env =
      match env_value env aws_ca_bundle, ca_path with
      | (None | Some ""), Some path -> set_env_value env aws_ca_bundle path
      | _ -> env
    in
    let access =
      match env_value env "AWS_ACCESS_KEY_ID" with
      | Some id when id <> "" -> Some id
      | _ -> None
    in
    let use_default =
      access = None
      && env_value env "AWS_PROFILE" = None
      && env_value env "AWS_DEFAULT_PROFILE" = None
    in
    let candidates =
      List.filter
        (fun signer ->
          use_default
          || (match access with
              | Some id ->
                  id = signer.signer_credentials.cred_access_key_id
                  || id = signer.signer_config.placeholder_access_key_id
              | None -> false))
        signers
    in
    let first = match candidates with [] -> None | s :: _ -> Some s in
    let selected =
      match first with
      | None -> None
      | Some first ->
          if
            List.for_all
              (fun signer ->
                signer.signer_config.placeholder_access_key_id
                = first.signer_config.placeholder_access_key_id
                && (signer.signer_credentials.cred_session_token <> None)
                   = (first.signer_credentials.cred_session_token <> None))
              candidates
          then Some first
          else None
    in
    let ambiguous_access =
      access <> None && first <> None && selected = None
    in
    let env =
      List.map (fun (key, value) -> (key, mask_local_aws_text signers value)) env
    in
    if ambiguous_access then
      List.fold_left (fun env key -> remove_env_value env key) env
        [ "AWS_ACCESS_KEY_ID"; "AWS_SECRET_ACCESS_KEY";
          "AWS_SESSION_TOKEN"; "AWS_SECURITY_TOKEN" ]
    else
      match selected with
      | None -> env
      | Some signer ->
          let env =
            set_env_value env "AWS_ACCESS_KEY_ID"
              signer.signer_config.placeholder_access_key_id
          in
          let env =
            set_env_value env "AWS_SECRET_ACCESS_KEY" dummy_secret
          in
          let env = remove_env_value env "AWS_SECURITY_TOKEN" in
          if signer.signer_credentials.cred_session_token <> None then
            set_env_value env "AWS_SESSION_TOKEN" dummy_token
          else remove_env_value env "AWS_SESSION_TOKEN"

(* ---- GuestSignature plan ---- *)

type guest_signature = {
  guest_date : string; (* x-amz-date, %Y%m%dT%H%M%SZ *)
  guest_signed_headers : string list;
  guest_unsigned_payload : bool;
}

(* form_urlencoded parse: '+' is space, %XX decodes; a malformed
   escape stays literal (url crate behavior). *)
let form_urlencoded_parse query =
  let decode s =
    let buf = Buffer.create (String.length s) in
    let rec go i =
      if i < String.length s then
        match s.[i] with
        | '+' ->
            Buffer.add_char buf ' ';
            go (i + 1)
        | '%'
          when i + 2 < String.length s
               && is_ascii_hexdigit s.[i + 1]
               && is_ascii_hexdigit s.[i + 2] ->
            Buffer.add_char buf
              (Char.chr
                 (int_of_string
                    ("0x" ^ String.sub s (i + 1) 2)));
            go (i + 3)
        | c ->
            Buffer.add_char buf c;
            go (i + 1)
    in
    go 0;
    Buffer.contents buf
  in
  if query = "" then []
  else
    List.map
      (fun pair ->
        match String.index_opt pair '=' with
        | Some i ->
            ( decode (String.sub pair 0 i),
              decode
                (String.sub pair (i + 1)
                   (String.length pair - i - 1)) )
        | None -> (decode pair, ""))
      (String.split_on_char '&' query)

let valid_signing_date date =
  (* NaiveDateTime %Y%m%dT%H%M%SZ with real calendar ranges. *)
  String.length date = 16 && is_ascii date && date.[8] = 'T'
  && date.[15] = 'Z'
  && all_bytes
       (fun c -> c >= '0' && c <= '9')
       (String.sub date 0 8 ^ String.sub date 9 6)
  &&
  let num start len = int_of_string (String.sub date start len) in
  let month = num 4 2 and day = num 6 2 in
  let hour = num 9 2 and minute = num 11 2 and second = num 13 2 in
  let year = num 0 4 in
  let leap =
    year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0)
  in
  let days_in_month =
    match month with
    | 1 | 3 | 5 | 7 | 8 | 10 | 12 -> 31
    | 4 | 6 | 9 | 11 -> 30
    | 2 -> if leap then 29 else 28
    | _ -> 0
  in
  month >= 1 && month <= 12 && day >= 1 && day <= days_in_month
  && hour <= 23 && minute <= 59 && second <= 60

let is_valid_header_name name =
  name <> ""
  && all_bytes
       (fun c ->
         is_ascii_alphanumeric c
         || String.contains "!#$%&'*+-.^_`|~" c)
       name

(* plan order: presigned-URL credential check, preserved
   unsupported keys, selection by placeholder key (no selection
   = Ok None, not an error), single authorization + no
   x-amz-signature query + supported framing, algorithm prefix,
   field set (Credential/SignedHeaders/Signature exactly once),
   signature shape, single x-amz-date + scope equality,
   signed-header list (strictly sorted, host + x-amz-date
   present, no authorization, every other name present or the
   token exception), payload-hash ambiguity, aoss unsigned
   refusal. *)
let plan signer ~query ~headers ~unsupported_keys =
  let config = signer.signer_config in
  let placeholder = config.placeholder_access_key_id in
  let selects_pair scope =
    (match String.index_opt scope '/' with
     | Some i -> String.sub scope 0 i
     | None -> scope)
    = placeholder
  in
  let query_pairs = form_urlencoded_parse query in
  if
    List.exists
      (fun (key, value) ->
        lower key = "x-amz-credential" && selects_pair value)
      query_pairs
  then Error "cannot re-sign a presigned AWS URL"
  else if
    match unsupported_keys with
    | Some (Unsupported_signing_keys keys) ->
        List.mem placeholder keys
    | None -> false
  then Error "unsupported AWS signing headers"
  else
    let auths = header_values headers "authorization" in
    let selected =
      List.find_opt
        (fun auth ->
          header_value_to_str_ok auth
          && List.exists (fun key -> key = placeholder)
               (authorization_keys auth))
        auths
    in
    match selected with
    | None -> Ok None
    | Some auth ->
        if
          List.length auths <> 1
          || List.exists
               (fun (key, _) -> lower key = "x-amz-signature")
               query_pairs
          || unsupported_signing_headers headers
        then Error "ambiguous or unsupported AWS signing request"
        else if not (starts_with ~prefix:"AWS4-HMAC-SHA256 " auth) then
          Error "unsupported AWS signature algorithm"
        else
          let fields_text =
            String.sub auth 17 (String.length auth - 17)
          in
          let scope = ref None in
          let signed = ref None in
          let signature = ref None in
          let field_error = ref false in
          List.iter
            (fun field ->
              match String.index_opt (trim field) '=' with
              | Some i ->
                  let name = String.sub (trim field) 0 i in
                  let value =
                    String.sub (trim field) (i + 1)
                      (String.length (trim field) - i - 1)
                  in
                  (match name with
                   | "Credential" when !scope = None -> scope := Some value
                   | "SignedHeaders" when !signed = None ->
                       signed := Some value
                   | "Signature" when !signature = None ->
                       signature := Some value
                   | _ -> field_error := true)
              | None -> field_error := true)
            (String.split_on_char ',' fields_text);
          if !field_error then Error "invalid AWS authorization field"
          else if
            match !signature with
            | Some value ->
                String.length value <> 64
                || not (all_bytes is_ascii_hexdigit value)
            | None -> true
          then Error "invalid AWS signature"
          else
            let dates = header_values headers "x-amz-date" in
            match dates with
            | [] -> Error "missing AWS signing date"
            | date :: _rest when not (header_value_to_str_ok date) ->
                (* dates.next().and_then(to_str.ok): a non-textual
                   first date reads as missing, not invalid. *)
                Error "missing AWS signing date"
            | date :: rest ->
                if not (valid_signing_date date)
                then Error "invalid AWS signing date"
                else if
                  rest <> []
                  || (match !scope with
                      | Some scope ->
                          String.split_on_char '/' scope
                          <> [ placeholder; String.sub date 0 8;
                               config.region; config.service;
                               "aws4_request" ]
                      | None -> true)
                then
                  Error
                    "AWS credential scope does not match the \
                     configured destination"
                else
                  match !signed with
                  | None -> Error "missing AWS signed headers"
                  | Some signed_text ->
                      let names =
                        String.split_on_char ';' signed_text
                      in
                      if
                        List.exists
                          (fun name ->
                            name <> lower name
                            || not (is_valid_header_name name))
                          names
                      then Error "invalid AWS signed header"
                      else
                        let rec strictly_sorted = function
                          | a :: (b :: _ as rest) ->
                              a < b && strictly_sorted rest
                          | _ -> true
                        in
                        if
                          (not (strictly_sorted names))
                          || not (List.mem "host" names)
                          || not (List.mem "x-amz-date" names)
                          || List.exists
                               (fun name ->
                                 name = "authorization"
                                 || not
                                      (name = "host"
                                      || (name = "x-amz-security-token"
                                          && signer.signer_credentials
                                               .cred_session_token
                                             <> None)
                                      || header_present headers name))
                               names
                        then Error "invalid AWS signed header list"
                        else
                          let hashes =
                            header_values headers "x-amz-content-sha256"
                          in
                          if List.length hashes > 1 then
                            Error "ambiguous AWS payload hash"
                          else
                            let unsigned_payload =
                              List.mem "UNSIGNED-PAYLOAD" hashes
                            in
                            if
                              unsigned_payload
                              && config.service = "aoss"
                            then
                              Error
                                "OpenSearch Serverless requires a \
                                 signed payload"
                            else
                              Ok
                                (Some
                                   {
                                     guest_date = date;
                                     guest_signed_headers = names;
                                     guest_unsigned_payload =
                                       unsigned_payload;
                                   })

(* ---- canonical request + signing key (aws-sigv4 crate) ---- *)

let sha256_hex = Codex_linux_helper_mounts.sha256_hex

let hex_to_bytes hex =
  let bytes = Bytes.create (String.length hex / 2) in
  for i = 0 to Bytes.length bytes - 1 do
    Bytes.set bytes i
      (Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2)))
  done;
  Bytes.to_string bytes

let hmac_sha256_hex ~key message =
  let key =
    if String.length key > 64 then hex_to_bytes (sha256_hex key)
    else key
  in
  let padded = Bytes.make 64 '\000' in
  Bytes.blit_string key 0 padded 0 (String.length key);
  let xor_with byte =
    Bytes.to_string
      (Bytes.map (fun c -> Char.chr (Char.code c lxor byte)) padded)
  in
  sha256_hex
    (xor_with 0x5c
     ^ hex_to_bytes (sha256_hex (xor_with 0x36 ^ message)))

let generate_signing_key_hex ~secret ~date ~region ~service =
  let k_date =
    hex_to_bytes
      (hmac_sha256_hex ~key:("AWS4" ^ secret) (String.sub date 0 8))
  in
  let k_region = hex_to_bytes (hmac_sha256_hex ~key:k_date region) in
  let k_service =
    hex_to_bytes (hmac_sha256_hex ~key:k_region service)
  in
  hmac_sha256_hex ~key:k_service "aws4_request"

let calculate_signature_hex ~signing_key_hex string_to_sign =
  hmac_sha256_hex ~key:(hex_to_bytes signing_key_hex) string_to_sign

let credential_scope ~date ~region ~service =
  Printf.sprintf "%s/%s/%s/aws4_request" (String.sub date 0 8) region
    service

(* Percent-encoding: unreserved A-Za-z0-9-._~ pass through.
   Single mode (S3 family) encodes each byte once, so an existing
   %20 stays %20; Double mode (default) encodes '%' itself. *)
let percent_encode ~single_mode value =
  let buf = Buffer.create (String.length value) in
  String.iter
    (fun c ->
      if
        is_ascii_alphanumeric c || c = '-' || c = '.' || c = '_'
        || c = '~' || (single_mode && c = '%')
      then Buffer.add_char buf c
      else Buffer.add_string buf (Printf.sprintf "%%%02X" (Char.code c)))
    value;
  Buffer.contents buf

let is_s3_family service =
  service = "s3" || service = "s3-object-lambda"
  || service = "s3-outposts"

(* Canonical URI: S3 family keeps the encoded path verbatim
   (normalization disabled); other services normalize dot
   segments and collapse repeated slashes after decoding
   unreserved escapes. Empty path becomes "/". *)
let canonical_uri ~service path =
  let path = if path = "" then "/" else path in
  if is_s3_family service then path
  else
    let segments = String.split_on_char '/' path in
    let rec normalize acc = function
      | [] -> List.rev acc
      | ("" | ".") :: rest -> normalize acc rest
      | ".." :: rest ->
          normalize (match acc with [] -> [] | _ :: tail -> tail) rest
      | segment :: rest -> normalize (segment :: acc) rest
    in
    let normalized = normalize [] segments in
    (* Round 74: segments are percent-encoded in Double mode
       (an already-encoded %20 in the URI path canonicalizes
       to %2520 off S3), and a trailing slash / dot segment
       keeps its slash instead of collapsing to the parent. *)
    let trailing_slash =
      match List.rev segments with
      | ("" | "." | "..") :: _ -> normalized <> []
      | _ -> false
    in
    "/"
    ^ String.concat "/"
        (List.map (percent_encode ~single_mode:false) normalized)
    ^ (if trailing_slash then "/" else "")

(* Canonical query: split on '&', each name/value percent-encoded
   as it stands in the URI query, sorted by encoded
   name then value; a bare name renders with '='. *)
let canonical_query ~service query =
  if query = "" then ""
  else
    let single_mode = is_s3_family service in
    let pairs =
      List.map
        (fun pair ->
          let name, value =
            match String.index_opt pair '=' with
            | Some i ->
                ( String.sub pair 0 i,
                  String.sub pair (i + 1)
                    (String.length pair - i - 1) )
            | None -> (pair, "")
          in
          (* Round 74: canonical query encodes the URI query
             components as they stand -- '+' is a literal plus
             (%2B), not a form space, and an encoded %20
             double-encodes off S3 while staying %20 on S3. *)
          ( percent_encode ~single_mode name,
            percent_encode ~single_mode value ))
        (String.split_on_char '&' query)
    in
    let sorted =
      List.sort
        (fun (a_name, a_value) (b_name, b_value) ->
          match String.compare a_name b_name with
          | 0 -> String.compare a_value b_value
          | order -> order)
        pairs
    in
    String.concat "&"
      (List.map (fun (name, value) -> name ^ "=" ^ value) sorted)

(* Canonical headers: signed names in sorted order, values
   trimmed with internal whitespace runs collapsed to one space,
   repeated values joined with ','. *)
let canonical_header_value value =
  let buf = Buffer.create (String.length value) in
  let pending_space = ref false in
  String.iter
    (fun c ->
      if c = ' ' || c = '\t' then pending_space := true
      else begin
        if !pending_space && Buffer.length buf > 0 then
          Buffer.add_char buf ' ';
        pending_space := false;
        Buffer.add_char buf c
      end)
    value;
  Buffer.contents buf

let canonical_headers headers signed_names =
  String.concat ""
    (List.map
       (fun name ->
         Printf.sprintf "%s:%s\n" name
           (String.concat ","
              (List.map canonical_header_value
                 (header_values headers name))))
       signed_names)

let canonical_request ~method_ ~service ~path ~query ~headers
    ~signed_names ~payload_hash =
  String.concat "\n"
    [ method_; canonical_uri ~service path;
      canonical_query ~service query;
      canonical_headers headers signed_names;
      String.concat ";" signed_names; payload_hash ]

let string_to_sign ~date ~region ~service ~canonical_request_text =
  String.concat "\n"
    [ "AWS4-HMAC-SHA256"; date;
      credential_scope ~date ~region ~service;
      sha256_hex canonical_request_text ]

(* ---- sign() preparation + execution (pure projection) ---- *)

type sign_request_input = {
  sign_method : string;
  sign_scheme : string;
  sign_host : string;
  sign_port : int option;
  sign_path : string;
  sign_query : string;
  sign_headers : headers;
  sign_body : string option; (* None = end-stream empty *)
  sign_body_exact_len : int option;
  sign_has_trailers : bool;
}

type signed_request = {
  signed_headers_out : headers;
  signed_sensitive : string list;
  signed_payload_hash : string;
  signed_retain_body_budget : bool;
}

let body_read_timeout_seconds = 30

(* sign order: configured HTTPS origin + supported framing;
   unsigned-payload length ambiguity vs buffered body (30s
   collect bound, max_body_bytes, trailers + content-length
   framing, sha256 digest); connection-specific header refusal;
   drop keep-alive/sec-websocket-key/transfer-encoding; remove
   the four signing headers; join repeated Cookie with "; "
   (sensitivity = any); S3-family settings; payload-hash header
   for had-hash or s3-family/aoss; signed-header presence;
   canonical sign; instruction headers inserted sensitive when
   the SDK marks them or they are authorization /
   x-amz-security-token; body-budget permit retained iff a
   buffered body was collected. Error wordings are static by
   design: SDK errors can include request or credential data. *)
let sign signer guest input =
  let config = signer.signer_config in
  if
    input.sign_scheme <> "https"
    || (match input.sign_port with Some port -> port | None -> 443)
       <> config.port
    || unsupported_signing_headers input.sign_headers
  then
    Error
      "AWS signing requires the configured HTTPS origin and \
       supported framing"
  else
    let had_payload_hash =
      header_present input.sign_headers "x-amz-content-sha256"
    in
    let body_result =
      if guest.guest_unsigned_payload then
        if
          header_present input.sign_headers "content-length"
          && not
               (match input.sign_body_exact_len with
                | Some len ->
                    Codex_network_proxy_request_policy
                    .content_length_matches input.sign_headers len
                | None -> false)
        then Error "ambiguous AWS unsigned payload length"
        else Ok ("UNSIGNED-PAYLOAD", false)
      else
        let bytes =
          match input.sign_body with Some body -> body | None -> ""
        in
        if
          input.sign_body <> None
          && String.length bytes > config.max_body_bytes
        then Error "request body exceeds limit"
        else if
          input.sign_has_trailers
          || not
               (Codex_network_proxy_request_policy
                .content_length_matches input.sign_headers
                  (String.length bytes))
        then Error "AWS signing requires unambiguous payload framing"
        else Ok (sha256_hex bytes, input.sign_body <> None)
    in
    match body_result with
    | Error _ as e -> e
    | Ok (payload_hash, retain) ->
        if
          List.exists
            (header_present input.sign_headers)
            [ "connection"; "proxy-connection"; "upgrade"; "te" ]
        then
          Error "AWS signing cannot forward connection-specific headers"
        else
          let headers =
            List.fold_left remove_header input.sign_headers
              [ "keep-alive"; "sec-websocket-key"; "transfer-encoding" ]
          in
          let headers =
            List.fold_left remove_header headers
              [ "authorization"; "x-amz-date"; "x-amz-security-token";
                "x-amz-content-sha256" ]
          in
          let cookies = header_values headers "cookie" in
          if
            List.exists
              (fun value -> not (header_value_to_str_ok value))
              cookies
          then Error "AWS signing requires textual headers"
          else
            let headers =
              if List.length cookies > 1 then
                insert_header headers "cookie"
                  (String.concat "; " cookies)
              else headers
            in
            let headers =
              if
                had_payload_hash || is_s3_family config.service
                || config.service = "aoss"
                || List.mem "x-amz-content-sha256"
                     guest.guest_signed_headers
              then
                insert_header headers "x-amz-content-sha256" payload_hash
              else headers
            in
            let missing =
              List.exists
                (fun name ->
                  match name with
                  | "host" | "x-amz-date" | "x-amz-content-sha256" ->
                      false
                  | "x-amz-security-token"
                    when signer.signer_credentials.cred_session_token
                         <> None ->
                      false
                  | _ -> not (header_present headers name))
                guest.guest_signed_headers
            in
            if missing then Error "AWS signed header was removed"
            else
              (* Signing header values are recreated: host from the
                 URI authority, date from the guest capture, token
                 from the selected pair. The token joins
                 SignedHeaders when present, per the SDK. *)
              (* An existing host header is the signed value;
                 the URI authority only fills a missing one.
                 Round 74: overwriting it re-signed a host the
                 guest never signed. *)
              let headers =
                if header_present headers "host" then headers
                else insert_header headers "host" input.sign_host
              in
              let headers =
                insert_header headers "x-amz-date" guest.guest_date
              in
              let headers =
                match signer.signer_credentials.cred_session_token with
                | Some token ->
                    insert_header headers "x-amz-security-token" token
                | None -> headers
              in
              let signed_names =
                let names =
                  if
                    signer.signer_credentials.cred_session_token <> None
                    && not
                         (List.mem "x-amz-security-token"
                            guest.guest_signed_headers)
                  then
                    List.sort String.compare
                      ("x-amz-security-token"
                       :: guest.guest_signed_headers)
                  else guest.guest_signed_headers
                in
                names
              in
              if
                List.exists
                  (fun name ->
                    List.exists
                      (fun value ->
                        not (header_value_to_str_ok value))
                      (header_values headers name))
                  signed_names
              then Error "AWS signing requires textual headers"
              else
                let canonical =
                  canonical_request ~method_:input.sign_method
                    ~service:config.service ~path:input.sign_path
                    ~query:input.sign_query ~headers
                    ~signed_names ~payload_hash
                in
                let to_sign =
                  string_to_sign ~date:guest.guest_date
                    ~region:config.region ~service:config.service
                    ~canonical_request_text:canonical
                in
                let signing_key =
                  generate_signing_key_hex
                    ~secret:
                      signer.signer_credentials.cred_secret_access_key
                    ~date:guest.guest_date ~region:config.region
                    ~service:config.service
                in
                let signature =
                  calculate_signature_hex ~signing_key_hex:signing_key
                    to_sign
                in
                let authorization =
                  Printf.sprintf
                    "AWS4-HMAC-SHA256 Credential=%s/%s, \
                     SignedHeaders=%s, Signature=%s"
                    signer.signer_credentials.cred_access_key_id
                    (credential_scope ~date:guest.guest_date
                       ~region:config.region ~service:config.service)
                    (String.concat ";" signed_names) signature
                in
                let headers =
                  insert_header headers "authorization" authorization
                in
                Ok
                  {
                    signed_headers_out = headers;
                    signed_sensitive =
                      "authorization"
                      :: (if
                            signer.signer_credentials.cred_session_token
                            <> None
                          then [ "x-amz-security-token" ]
                          else []);
                    signed_payload_hash = payload_hash;
                    signed_retain_body_budget = retain;
                  }

(* Settings pinned in sign(): excluded_headers None; S3 family
   Single + normalization disabled; payload checksum kind
   XAmzSha256 iff the guest signed x-amz-content-sha256. *)
type signing_settings = {
  settings_excluded_headers : string list option;
  settings_percent_encoding : string;
  settings_uri_normalization : string;
  settings_payload_checksum_kind : string;
}

let signing_settings_for signer guest =
  let s3 = is_s3_family signer.signer_config.service in
  {
    settings_excluded_headers = None;
    settings_percent_encoding = if s3 then "single" else "double";
    settings_uri_normalization = if s3 then "disabled" else "enabled";
    settings_payload_checksum_kind =
      if List.mem "x-amz-content-sha256" guest.guest_signed_headers
      then "x-amz-sha256"
      else "header";
  }

(* ---- aws_sigv4_tests.rs goldens ---- *)

let aws_sigv4_test_names =
  [ "matches_aws_published_iam_signature_vector";
    "signs_actual_payload_and_replaces_untrusted_signing_headers";
    "canonicalizes_query_order_without_changing_encoded_s3_path";
    "rejects_wrong_transport_port_streaming_presigning_and_body_overflow";
    "credentials_are_required_and_configured_limits_are_bounded";
    "sdk_trace_does_not_log_canonical_secret_headers" ]

let aws_sigv4_golden_count = List.length aws_sigv4_test_names

(* Published IAM ListUsers vector facts (test fixture values). *)
let iam_vector_authorization =
  "AWS4-HMAC-SHA256 \
   Credential=AKIDEXAMPLE/20150830/us-east-1/iam/aws4_request, \
   SignedHeaders=content-type;host;x-amz-date, \
   Signature=5d672d79c15b13162d9279b0855cfba6789a8edb4c82c400e06b5924a6f2b5d7"

let iam_vector_canonical_request =
  "GET\n/\nAction=ListUsers&Version=2010-05-08\n\
   content-type:application/x-www-form-urlencoded; charset=utf-8\n\
   host:iam.amazonaws.com\nx-amz-date:20150830T123600Z\n\n\
   content-type;host;x-amz-date\n\
   e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"

let hello_payload_hash =
  "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824"

(* ---- differential scan registry extension 320-339 ---- *)

type differential_surface = {
  surface_id : int;
  surface_name : string;
  surface_upstream : string;
  surface_module : string;
  surface_verdict : string;
}

let differential_surfaces_aws_sigv4 =
  let entry surface_id surface_name surface_upstream =
    {
      surface_id;
      surface_name;
      surface_upstream;
      surface_module = "codex_aws_sigv4_signing";
      surface_verdict = "not-run";
    }
  in
  [ entry 320 "proxy secret source validate env file shapes"
      "network-proxy/src/aws_sigv4.rs";
    entry 321 "proxy secret resolve empty 64kib bound"
      "network-proxy/src/aws_sigv4.rs";
    entry 322 "aws config validate placeholder region service order"
      "network-proxy/src/aws_sigv4.rs";
    entry 323 "aws config compile resolve order provider name"
      "network-proxy/src/aws_sigv4.rs";
    entry 324 "authorization keys algorithms credential scope"
      "network-proxy/src/aws_sigv4.rs";
    entry 325 "unsupported signing headers streaming trailer chunked"
      "network-proxy/src/aws_sigv4.rs";
    entry 326 "preserve signing headers connection hop removal"
      "network-proxy/src/aws_sigv4.rs";
    entry 327 "guest placeholders overlap real credential refusal"
      "network-proxy/src/aws_sigv4.rs";
    entry 328 "snapshot env keys dummy secret ca bundle gate"
      "network-proxy/src/aws_sigv4.rs";
    entry 329 "mask local aws env selection ambiguity token arms"
      "network-proxy/src/aws_sigv4.rs";
    entry 330 "mask local aws text placeholder dummy replacement"
      "network-proxy/src/aws_sigv4.rs";
    entry 331 "plan presigned credential query refusal"
      "network-proxy/src/aws_sigv4.rs";
    entry 332 "plan authorization fields signature date scope"
      "network-proxy/src/aws_sigv4.rs";
    entry 333 "plan signed header list sorted host date token"
      "network-proxy/src/aws_sigv4.rs";
    entry 334 "plan payload hash ambiguity aoss unsigned refusal"
      "network-proxy/src/aws_sigv4.rs";
    entry 335 "canonical request query sort s3 encoded path"
      "network-proxy/src/aws_sigv4_tests.rs";
    entry 336 "iam published signature vector authorization"
      "network-proxy/src/aws_sigv4_tests.rs";
    entry 337 "sign payload hash cookie join sensitive headers"
      "network-proxy/src/aws_sigv4_tests.rs";
    entry 338 "sign transport port streaming body overflow rejects"
      "network-proxy/src/aws_sigv4_tests.rs";
    entry 339 "filename naming scan resident semantic names"
      "occx/lib/sandbox/COVERAGE.md" ]

let differential_aws_sigv4_count =
  List.length differential_surfaces_aws_sigv4

let aws_sigv4_signing_hold =
  differential_aws_sigv4_count = 20
  && aws_sigv4_golden_count = 6
  && https_port = 443
  && default_max_body_bytes = 8 * 1024 * 1024
  && authorization_keys
       "AWS4-HMAC-SHA256 Credential=KEY/20150830/us-east-1/s3/aws4_request, SignedHeaders=host, Signature=00"
     = [ "KEY" ]
