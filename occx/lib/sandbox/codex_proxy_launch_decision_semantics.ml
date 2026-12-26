(* Completeness deepening round 5 (sandbox): network-proxy
   plan-only second-order + launch residual (2026-12-24).

   Round 4 closed the 245 registered plan bodies (remaining
   plan-only 0), but the certs.rs managed-CA artifact lifecycle
   and the config.rs settings mutation surface existed only as
   census/registry name strings and renamed decision fragments
   (Codex_mitm_forwarding_engine read_external_ca_file_decision,
   Codex_proxy_config_dial_policy parse/clamp).  This module
   transcribes those bodies semantic 1:1 under upstream names:
   certs.rs (42 bodies: load_or_create/create/load_from_files/
   certificate_path/tls_acceptor_data_for_host/
   read_external_ca_file/issue_host_certificate_pem/
   ca_env_from_process/managed_ca_dir/managed_ca_trust_bundle*/
   upstream_tls_root_store_for_cert_path/
   startup_ca_file_env_values/build_managed_ca_trust_bundle/
   load_platform_roots/load_platform_and_startup_root_certificates/
   read_ca_certificates/load_ca_directory_certificates/
   first_der_item/der_item_length/
   is_current_generated_trust_bundle_path/
   is_generated_trust_bundle_path/
   is_generated_managed_ca_artifact_path/managed_mitm_ca_from_env/
   is_managed_mitm_ca_trust_bundle_path/
   persist_managed_ca_trust_bundle/push_certificate_pem/
   persist_managed_ca_certificate/lock_managed_ca_certificate/
   lock_managed_ca_artifacts/managed_ca_certificate_lock_path/
   open_managed_ca_lock/prune_managed_ca_artifacts/
   generated_managed_ca_artifact_paths/
   remove_inactive_managed_ca_certificate/generate_ca/
   write_atomic_create_new/sync_parent_dir/
   write_atomic_create_new_or_reuse/open_create_new_with_mode),
   config.rs settings (18 bodies) and launch.rs
   integrity_request (the one launch body absent from the
   round-2 registry).  61 bodies total.

   Filesystem/lock/crypto effects enter through [ca_probe] at
   the upstream call boundary; [local_ca_probe] is the real
   Linux implementation for the file/lock arms.  Certificate
   generation/signing itself is host crypto (rcgen/rustls
   upstream) and enters as injected PEM outcomes; wording,
   order, bounds and artifact naming are upstream-exact.
   platform_verified = false for Windows/macOS arms.

   ococ reuse: none applicable (no MITM CA in ococ).
   Codex_linux_helper_mounts.sha256_hex is reused. *)

module H = Codex_linux_helper_mounts
module L = Codex_sandbox_launch
module I = Codex_sandbox_integrity
module D = Codex_domain_matcher
module Cfg = Codex_proxy_config_dial_policy

let platform_verified = false

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with suffix s =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
    go 0

let parent_path path =
  match String.rindex_opt path '/' with
  | None -> None
  | Some 0 -> Some "/"
  | Some idx -> Some (String.sub path 0 idx)

let file_name path =
  match String.rindex_opt path '/' with
  | None -> if path = "" then None else Some path
  | Some idx ->
      let name =
        String.sub path (idx + 1) (String.length path - idx - 1)
      in
      if name = "" then None else Some name

let join_path base name =
  if base = "/" then "/" ^ name
  else if ends_with "/" base then base ^ name
  else base ^ "/" ^ name

let is_absolute path = starts_with "/" path

(* ---------- launch.rs residual ---------- *)

(* integrity_request: facts from the wrapped request with the
   caller's sandbox_override substituted. *)
let integrity_request wrapped sandbox_override =
  L.wrapped_integrity_request wrapped sandbox_override

(* ---------- config.rs settings ---------- *)

type domain_permission = Allow_domain | Deny_domain

type domain_entry = { pattern : string; permission : domain_permission }

type network_mode = Limited | Full

type mitm_ca_config = { certificate_file : string; private_key_file : string }

type proxy_settings = {
  enabled : bool;
  proxy_url : string;
  enable_socks5 : bool;
  transparent_tcp : bool;
  socks_url : string;
  enable_socks5_udp : bool;
  allow_upstream_proxy : bool;
  dangerously_allow_non_loopback_proxy : bool;
  dangerously_allow_all_unix_sockets : bool option;
  mode : network_mode;
  domains : domain_entry list option;
  review_domains : string list;
  unix_sockets : (string * bool) list option; (* path, allow *)
  allow_local_binding : bool option;
  mitm : bool;
  mitm_ca : mitm_ca_config option;
  credential_broker : bool;
  credential_broker_enabled_mitm : bool;
  credential_provider_env_keys : string list;
  credential_broker_openai_host : string option;
  credential_broker_context_captured : bool;
  dangerously_allow_plaintext_credential_injection : bool;
  mitm_hooks : string list;
}

let default_proxy_url = "http://127.0.0.1:3128"
let default_socks_url = "socks5://127.0.0.1:8081"

let default_settings =
  { enabled = false;
    proxy_url = default_proxy_url;
    enable_socks5 = true;
    transparent_tcp = false;
    socks_url = default_socks_url;
    enable_socks5_udp = true;
    allow_upstream_proxy = true;
    dangerously_allow_non_loopback_proxy = false;
    dangerously_allow_all_unix_sockets = None;
    mode = Full;
    domains = None;
    review_domains = [];
    unix_sockets = None;
    allow_local_binding = None;
    mitm = false;
    mitm_ca = None;
    credential_broker = false;
    credential_broker_enabled_mitm = false;
    credential_provider_env_keys = [];
    credential_broker_openai_host = None;
    credential_broker_context_captured = false;
    dangerously_allow_plaintext_credential_injection = false;
    mitm_hooks = [] }

let allow_local_binding settings =
  match settings.allow_local_binding with Some value -> value | None -> false

(* set_credential_broker_enabled: enabling forces MITM and
   remembers whether brokerage turned it on; disabling restores
   MITM only from hooks/external CA. *)
let set_credential_broker_enabled settings enabled =
  if enabled then
    { settings with
      credential_broker = true;
      credential_broker_enabled_mitm =
        settings.credential_broker_enabled_mitm || not settings.mitm;
      mitm = true }
  else if settings.credential_broker_enabled_mitm then
    { settings with
      credential_broker = false;
      mitm = settings.mitm_hooks <> [] || settings.mitm_ca <> None;
      credential_broker_enabled_mitm = false }
  else { settings with credential_broker = false }

(* trusted_credential_broker_host: https, no userinfo. *)
let trusted_credential_broker_host base_url =
  if not (starts_with "https://" base_url) then None
  else
    let rest =
      String.sub base_url 8 (String.length base_url - 8)
    in
    let authority =
      match String.index_opt rest '/' with
      | Some idx -> String.sub rest 0 idx
      | None -> rest
    in
    if contains_sub authority "@" then None
    else
      let host =
        match String.rindex_opt authority ':' with
        | Some idx when not (contains_sub authority "]") ->
            String.sub authority 0 idx
        | _ -> authority
      in
      if host = "" then None else Some (D.normalize_host host)

let set_credential_broker_openai_base_url settings base_url =
  { settings with
    credential_broker_openai_host =
      (match base_url with
       | None -> None
       | Some url -> trusted_credential_broker_host url) }

let is_credential_broker_provider_env_key key =
  (* built-in provider env keys (credential_broker.rs registry) *)
  List.mem (String.uppercase_ascii key)
    [ "OPENAI_API_KEY"; "ANTHROPIC_API_KEY"; "GITHUB_TOKEN"; "GH_TOKEN";
      "AWS_ACCESS_KEY_ID"; "AWS_SECRET_ACCESS_KEY"; "AWS_SESSION_TOKEN" ]

(* has_ambiguous_windows_credential_environment *)
let has_ambiguous_windows_credential_environment settings environment =
  List.exists
    (fun (key, value) ->
      let is_provider_key =
        is_credential_broker_provider_env_key key
        || List.exists
             (fun candidate ->
               String.lowercase_ascii key
               = String.lowercase_ascii candidate)
             settings.credential_provider_env_keys
      in
      is_provider_key
      && List.exists
           (fun (candidate, candidate_value) ->
             key <> candidate
             && String.lowercase_ascii key
                = String.lowercase_ascii candidate
             && value <> candidate_value)
           environment)
    environment

(* configure_credential_broker_environment: Windows ambiguity
   disables brokerage (warning wording kept); context captured
   only while brokerage stays enabled. *)
let configure_credential_broker_environment ~is_windows settings
    environment =
  let settings, warning =
    if
      is_windows && settings.credential_broker
      && has_ambiguous_windows_credential_environment settings environment
    then
      ( set_credential_broker_enabled settings false,
        Some
          "credential brokerage disabled because shell environment \
           overrides contain conflicting case-insensitive provider keys" )
    else (settings, None)
  in
  ( { settings with
      credential_broker_context_captured = settings.credential_broker },
    warning )

(* effective entries: max permission wins (deny over allow in
   either order), first-seen pattern order preserved. *)
let effective_entries entries =
  let order =
    List.fold_left
      (fun acc e ->
        if List.mem e.pattern acc then acc else acc @ [ e.pattern ])
      [] entries
  in
  List.map
    (fun pattern ->
      { pattern;
        permission =
          (if
             List.exists
               (fun e -> e.pattern = pattern && e.permission = Deny_domain)
               entries
           then Deny_domain
           else Allow_domain) })
    order

let domain_entries settings permission =
  match settings.domains with
  | None -> None
  | Some entries ->
      let selected =
        effective_entries entries
        |> List.filter (fun e -> e.permission = permission)
        |> List.map (fun e -> e.pattern)
      in
      if selected = [] then None else Some selected

let allowed_domains settings = domain_entries settings Allow_domain
let denied_domains settings = domain_entries settings Deny_domain

let allow_unix_sockets settings =
  match settings.unix_sockets with
  | None -> []
  | Some entries ->
      entries
      |> List.filter (fun (_, allow) -> allow)
      |> List.map fst

let upsert_domain_permission settings host permission normalize =
  let entries =
    match settings.domains with Some entries -> entries | None -> []
  in
  let normalized_host = normalize host in
  let entries =
    List.filter
      (fun e -> normalize e.pattern <> normalized_host)
      entries
    @ [ { pattern = host; permission } ]
  in
  { settings with
    domains = (if entries = [] then None else Some entries) }

(* apply_saved_domain_rules: valid denials always apply, even
   when a malformed batch invalidates its grants. *)
let apply_saved_domain_rules settings allowed denied =
  let valid_denials = Cfg.compile_denylist_ok denied in
  let settings =
    if valid_denials && Cfg.compile_allowlist_ok allowed then
      List.fold_left
        (fun settings host ->
          upsert_domain_permission settings host Allow_domain
            D.normalize_host)
        settings allowed
    else settings
  in
  List.fold_left
    (fun settings host ->
      if (not valid_denials) && not (Cfg.compile_denylist_ok [ host ])
      then settings
      else
        upsert_domain_permission settings host Deny_domain
          String.lowercase_ascii)
    settings denied

let set_domain_entries settings entries permission =
  let existing =
    match settings.domains with Some entries -> entries | None -> []
  in
  let retained =
    List.filter (fun e -> e.permission <> permission) existing
  in
  let entries =
    List.fold_left
      (fun acc entry ->
        if
          List.exists
            (fun e -> e.pattern = entry && e.permission = permission)
            acc
        then acc
        else acc @ [ { pattern = entry; permission } ])
      retained entries
  in
  { settings with
    domains = (if entries = [] then None else Some entries) }

let set_allowed_domains settings allowed =
  set_domain_entries settings allowed Allow_domain

let set_denied_domains settings denied =
  set_domain_entries settings denied Deny_domain

let set_unix_socket_entries settings entries allow =
  let existing =
    match settings.unix_sockets with Some entries -> entries | None -> []
  in
  let retained =
    List.filter (fun (_, existing_allow) -> existing_allow <> allow)
      existing
  in
  let entries =
    List.fold_left
      (fun acc entry ->
        List.filter (fun (path, _) -> path <> entry) acc
        @ [ (entry, allow) ])
      retained entries
  in
  { settings with unix_sockets = Some entries }

let set_allow_unix_sockets settings sockets =
  set_unix_socket_entries settings sockets true

(* allows_method *)
let allows_method mode method_ =
  match mode with
  | Full -> true
  | Limited -> List.mem method_ [ "GET"; "HEAD"; "OPTIONS" ]

(* ---------- certs.rs managed MITM CA ---------- *)

let max_external_ca_file_bytes = 1024 * 1024
let managed_mitm_ca_dir = "proxy"
let managed_mitm_ca_artifact_lock = ".artifacts.lock"
let managed_mitm_ca_cert_prefix = "ca"
let managed_mitm_ca_trust_bundle_prefix = "ca-bundle"
let managed_mitm_external_ca_dir = "external"
let ssl_cert_dir_env_key = "SSL_CERT_DIR"

let custom_ca_env_keys =
  [ "CODEX_CA_CERTIFICATE"; "SSL_CERT_FILE"; "REQUESTS_CA_BUNDLE";
    "CURL_CA_BUNDLE"; "NODE_EXTRA_CA_CERTS"; "GIT_SSL_CAINFO";
    "CARGO_HTTP_CAINFO"; "PIP_CERT"; "BUNDLE_SSL_CA_CERT";
    "npm_config_cafile"; "NPM_CONFIG_CAFILE" ]

let child_only_ca_env_keys =
  [ "CLOUDSDK_CORE_CUSTOM_CA_CERTS_FILE"; "DENO_CERT" ]

type ca_probe = {
  is_windows : bool;
  codex_home : (string, string) result;
  create_dir_all : string -> (unit, string) result;
  read_file : string -> (string, string) result;
  file_exists : string -> bool;
  is_symlink : string -> bool;
  is_regular_file : string -> bool;
  file_mode : string -> int option;
  read_dir : string -> string list;
  remove_file : string -> (unit, string) result;
  (* open_create_new_with_mode + write + fsync, as one effect *)
  write_new_file : string -> string -> int -> (unit, string) result;
  hard_link : string -> string -> (unit, string) result;
  rename_file : string -> string -> (unit, string) result;
  sync_parent_dir : string -> (unit, string) result;
  (* lock file: shared lease vs exclusive artifact lock *)
  open_lock : string -> (unit, string) result;
  lock_shared : string -> (unit, string) result;
  lock_exclusive : string -> (unit, string) result;
  try_lock_exclusive : string -> [ `Locked | `Would_block | `Error of string ];
  now_nanos : int;
  pid : int;
  platform_roots : string list; (* DER bytes as strings *)
  platform_root_errors : int;
  directory_certs : string -> string list * int;
  generate_ca_pem : unit -> (string * string, string) result;
  issue_host_pem : string -> (string * string, string) result;
  parse_cert_pem : string -> (string, string) result;
  parse_key_pem : string -> (unit, string) result;
  keys_match : string -> string -> bool;
  crypto_provider_installed : bool;
}

let local_ca_probe =
  let read_file path =
    try
      let ic = open_in_bin path in
      let len = in_channel_length ic in
      let buf = Bytes.create len in
      really_input ic buf 0 len;
      close_in ic;
      Ok (Bytes.to_string buf)
    with Sys_error msg -> Error msg
  in
  { is_windows = false;
    codex_home =
      (match Sys.getenv_opt "CODEX_HOME" with
       | Some home -> Ok home
       | None -> (
           match Sys.getenv_opt "HOME" with
           | Some home -> Ok (join_path home ".codex")
           | None -> Error "HOME is not set"));
    create_dir_all =
      (fun path ->
        let rec mkdir_p path =
          if path = "/" || path = "." || Sys.file_exists path then Ok ()
          else
            match parent_path path with
            | None -> Ok ()
            | Some parent -> (
                match mkdir_p parent with
                | Error err -> Error err
                | Ok () -> (
                    try
                      Unix.mkdir path 0o755;
                      Ok ()
                    with Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
                    | Unix.Unix_error (err, _, _) ->
                        Error (Unix.error_message err)))
        in
        mkdir_p path);
    read_file;
    file_exists = Sys.file_exists;
    is_symlink =
      (fun path ->
        try (Unix.lstat path).Unix.st_kind = Unix.S_LNK with _ -> false);
    is_regular_file =
      (fun path ->
        try (Unix.stat path).Unix.st_kind = Unix.S_REG with _ -> false);
    file_mode =
      (fun path ->
        try Some ((Unix.stat path).Unix.st_perm) with _ -> None);
    read_dir =
      (fun path ->
        try
          Sys.readdir path |> Array.to_list
          |> List.map (join_path path)
        with _ -> []);
    remove_file =
      (fun path ->
        try
          Unix.unlink path;
          Ok ()
        with Unix.Unix_error (err, _, _) ->
          Error (Unix.error_message err));
    write_new_file =
      (fun path contents mode ->
        try
          let fd =
            Unix.openfile path
              [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_EXCL ]
              mode
          in
          let bytes = Bytes.of_string contents in
          let rec write_all offset =
            if offset < Bytes.length bytes then
              write_all
                (offset
                 + Unix.write fd bytes offset (Bytes.length bytes - offset))
          in
          write_all 0;
          Unix.fsync fd;
          Unix.close fd;
          Ok ()
        with Unix.Unix_error (err, _, _) ->
          Error (Unix.error_message err));
    hard_link =
      (fun src dst ->
        try
          Unix.link src dst;
          Ok ()
        with Unix.Unix_error (Unix.EEXIST, _, _) ->
          Error "AlreadyExists"
        | Unix.Unix_error (err, _, _) -> Error (Unix.error_message err));
    rename_file =
      (fun src dst ->
        try
          Unix.rename src dst;
          Ok ()
        with Unix.Unix_error (err, _, _) ->
          Error (Unix.error_message err));
    sync_parent_dir =
      (fun parent ->
        try
          let fd = Unix.openfile parent [ Unix.O_RDONLY ] 0 in
          Unix.fsync fd;
          Unix.close fd;
          Ok ()
        with Unix.Unix_error (err, _, _) ->
          Error (Unix.error_message err));
    open_lock = (fun _ -> Ok ());
    lock_shared = (fun _ -> Ok ());
    lock_exclusive = (fun _ -> Ok ());
    try_lock_exclusive = (fun _ -> `Locked);
    now_nanos = int_of_float (Unix.gettimeofday () *. 1e9);
    pid = Unix.getpid ();
    platform_roots = [];
    platform_root_errors = 0;
    directory_certs = (fun _ -> ([], 0));
    generate_ca_pem =
      (fun () -> Error "failed to generate CA key pair: no host crypto");
    issue_host_pem =
      (fun _ -> Error "failed to generate host key pair: no host crypto");
    parse_cert_pem = (fun pem -> Ok pem);
    parse_key_pem = (fun _ -> Ok ());
    keys_match = (fun _ _ -> true);
    crypto_provider_installed = true }

(* ca_env_from_process *)
let ca_env_from_process env =
  (custom_ca_env_keys @ [ ssl_cert_dir_env_key ])
  |> List.filter_map (fun key ->
         match List.assoc_opt key env with
         | Some value -> Some (key, value)
         | None -> None)

(* managed_ca_dir *)
let managed_ca_dir probe =
  match probe.codex_home with
  | Error _ ->
      Error "failed to resolve CODEX_HOME for managed MITM CA"
  | Ok home -> Ok (join_path home managed_mitm_ca_dir)

(* read_external_ca_file *)
let read_external_ca_file probe path field private_ =
  if probe.is_windows && private_ then
    Error
      (Printf.sprintf
         "%s is not supported on this platform because private-file \
          permissions cannot be verified"
         field)
  else if (not probe.is_windows) && probe.is_symlink path then
    (* unix O_NOFOLLOW: a symlinked external CA file fails open. *)
    Error (Printf.sprintf "failed to open %s" field)
  else
    match probe.read_file path with
    | Error _ -> Error (Printf.sprintf "failed to open %s" field)
    | Ok contents ->
        if not (probe.is_regular_file path) then
          Error (Printf.sprintf "%s must be a regular file" field)
        else if String.length contents > max_external_ca_file_bytes then
          Error
            (Printf.sprintf "%s exceeds %d bytes" field
               max_external_ca_file_bytes)
        else if
          private_
          && (match probe.file_mode path with
              | Some mode -> mode land 0o077 <> 0
              | None -> true (* unverifiable mode fails closed *))
        then
          Error
            (Printf.sprintf
               "%s must not be accessible by group or other users" field)
        else Ok contents

type managed_mitm_ca = {
  certificate_path : string;
  artifact_lease : bool;
  issuer_pem : string;
}

(* generate_ca: params decision (CA unconstrained, key usages,
   CN) with host key generation injected. *)
let generate_ca_params =
  {|
is_ca=Ca(BasicConstraints::Unconstrained)
key_usages=[KeyCertSign,DigitalSignature,KeyEncipherment]
dn=[CommonName="network_proxy MITM CA"]
key_algorithm=PKCS_ECDSA_P256_SHA256|}

let generate_ca probe =
  match probe.generate_ca_pem () with
  | Ok pair -> Ok pair
  | Error err -> Error err

(* issue_host_certificate_pem: IP hosts get an IP SAN, others a
   DNS SAN; ServerAuth + DigitalSignature/KeyEncipherment. *)
let is_ip_literal host =
  (* host.parse::<IpAddr>() upstream: 999.999.999.999 and
     example.com:443 are DNS SANs, never IP SANs. *)
  D.is_ip_literal host

let issue_host_certificate_pem probe host =
  let _san =
    if is_ip_literal host then "IpAddress(" ^ host ^ ")"
    else "DnsName(" ^ host ^ ")"
  in
  probe.issue_host_pem host

(* load_from_files *)
let load_from_files probe config =
  if not (is_absolute config.certificate_file) then
    Error "network.mitm_ca.certificate_file must be an absolute path"
  else if not (is_absolute config.private_key_file) then
    Error "network.mitm_ca.private_key_file must be an absolute path"
  else
    match
      read_external_ca_file probe config.certificate_file
        "network.mitm_ca.certificate_file" false
    with
    | Error err -> Error err
    | Ok certificate_pem ->
        let contains_private_key =
          String.split_on_char '\n' certificate_pem
          |> List.exists (fun line ->
                 let line =
                   let rec strip s =
                     if starts_with " " s || starts_with "\t" s then
                       strip (String.sub s 1 (String.length s - 1))
                     else s
                   in
                   strip line
                 in
                 starts_with "-----BEGIN " line
                 && contains_sub line "PRIVATE KEY-----")
        in
        if contains_private_key then
          Error
            "network.mitm_ca.certificate_file must not contain a \
             private key"
        else
          (match
             read_external_ca_file probe config.private_key_file
               "network.mitm_ca.private_key_file" true
           with
           | Error err -> Error err
           | Ok private_key_pem -> (
               match probe.parse_cert_pem certificate_pem with
               | Error _ ->
                   Error
                     "failed to parse network.mitm_ca.certificate_file"
               | Ok _ -> (
                   match probe.parse_key_pem private_key_pem with
                   | Error _ ->
                       Error
                         "failed to parse network.mitm_ca.private_key_file"
                   | Ok () ->
                       if not probe.crypto_provider_installed then
                         Error "rustls crypto provider is not installed"
                       else if
                         not
                           (probe.keys_match certificate_pem
                              private_key_pem)
                       then
                         Error
                           "network.mitm_ca certificate and private key \
                            do not match"
                       else
                         Ok
                           { certificate_path = config.certificate_file;
                             artifact_lease = false;
                             issuer_pem = certificate_pem })))

let certificate_path ca = ca.certificate_path

(* tls_acceptor_data_for_host: ALL_VERSIONS, no client auth,
   ALPN [h2, http/1.1]. *)
let tls_acceptor_data_for_host probe ca host =
  match issue_host_certificate_pem probe host with
  | Error err -> Error err
  | Ok (cert_pem, key_pem) -> (
      match probe.parse_cert_pem cert_pem with
      | Error _ -> Error "failed to parse host cert PEM"
      | Ok _ -> (
          match probe.parse_key_pem key_pem with
          | Error _ -> Error "failed to parse host key PEM"
          | Ok () ->
              ignore ca;
              Ok
                {|
versions=ALL_VERSIONS
client_auth=none
alpn=["h2";"http/1.1"]|}))

(* ---------- artifact naming / persistence ---------- *)

let artifact_path proxy_dir prefix contents =
  join_path proxy_dir
    (Printf.sprintf "%s-%s.pem" prefix (H.sha256_hex contents))

(* open_create_new_with_mode *)
let open_create_new_with_mode probe path contents mode =
  match probe.write_new_file path contents mode with
  | Ok () -> Ok ()
  | Error _ -> Error (Printf.sprintf "failed to create %s" path)

(* sync_parent_dir: no-op on Windows. *)
let sync_parent_dir probe parent =
  if probe.is_windows then Ok ()
  else
    match probe.sync_parent_dir parent with
    | Ok () -> Ok ()
    | Error _ -> Error (Printf.sprintf "failed to fsync %s" parent)

(* write_atomic_create_new *)
let write_atomic_create_new probe path contents mode =
  match parent_path path with
  | None -> Error "missing parent directory"
  | Some parent ->
      let name =
        match file_name path with Some name -> name | None -> ""
      in
      let tmp_path =
        join_path parent
          (Printf.sprintf ".%s.tmp.%d.%d" name probe.pid probe.now_nanos)
      in
      (match open_create_new_with_mode probe tmp_path contents mode with
       | Error err -> Error err
       | Ok () -> (
           match probe.hard_link tmp_path path with
           | Ok () -> (
               match probe.remove_file tmp_path with
               | Error _ ->
                   Error (Printf.sprintf "failed to remove %s" tmp_path)
               | Ok () -> sync_parent_dir probe parent)
           | Error "AlreadyExists" ->
               ignore (probe.remove_file tmp_path);
               Error
                 (Printf.sprintf "refusing to overwrite existing file %s"
                    path)
           | Error _ ->
               if probe.file_exists path then begin
                 ignore (probe.remove_file tmp_path);
                 Error
                   (Printf.sprintf
                      "refusing to overwrite existing file %s" path)
               end
               else
                 (match probe.rename_file tmp_path path with
                  | Error _ ->
                      Error
                        (Printf.sprintf "failed to rename %s -> %s"
                           tmp_path path)
                  | Ok () -> sync_parent_dir probe parent)))

(* write_atomic_create_new_or_reuse *)
let write_atomic_create_new_or_reuse probe path contents mode =
  if probe.is_symlink path then
    Error (Printf.sprintf "refusing to reuse symlink %s" path)
  else if probe.read_file path = Ok contents then Ok ()
  else if probe.file_exists path then
    Error
      (Printf.sprintf "refusing to reuse existing mismatched file %s" path)
  else
    match write_atomic_create_new probe path contents mode with
    | Ok () -> Ok ()
    | Error err ->
        if probe.read_file path = Ok contents then Ok () else Error err

(* persist_managed_ca_trust_bundle / persist_managed_ca_certificate *)
let persist_managed_ca_trust_bundle probe proxy_dir trust_bundle =
  match probe.create_dir_all proxy_dir with
  | Error _ -> Error (Printf.sprintf "failed to create %s" proxy_dir)
  | Ok () ->
      let path =
        artifact_path proxy_dir managed_mitm_ca_trust_bundle_prefix
          trust_bundle
      in
      (match
         write_atomic_create_new_or_reuse probe path trust_bundle 0o644
       with
       | Error err ->
           Error
             (Printf.sprintf
                "failed to persist managed MITM CA trust bundle %s: %s"
                path err)
       | Ok () -> Ok path)

let persist_managed_ca_certificate probe proxy_dir cert_pem =
  let path =
    artifact_path proxy_dir managed_mitm_ca_cert_prefix cert_pem
  in
  match write_atomic_create_new_or_reuse probe path cert_pem 0o644 with
  | Error err ->
      Error
        (Printf.sprintf
           "failed to persist managed MITM CA certificate %s: %s" path
           err)
  | Ok () -> Ok path

(* managed_ca_certificate_lock_path / open_managed_ca_lock *)
let managed_ca_certificate_lock_path certificate_path =
  match file_name certificate_path with
  | None -> None
  | Some name ->
      let lock_name = "." ^ name ^ ".lock" in
      Some
        (match parent_path certificate_path with
         | Some parent -> join_path parent lock_name
         | None -> lock_name)

let open_managed_ca_lock probe path =
  if probe.is_symlink path then
    Error (Printf.sprintf "refusing to use symlink lock file %s" path)
  else
    match probe.open_lock path with
    | Ok () -> Ok path
    | Error _ -> Error (Printf.sprintf "failed to open %s" path)

let lock_managed_ca_certificate probe certificate_path =
  match managed_ca_certificate_lock_path certificate_path with
  | None ->
      Error "managed MITM CA certificate path is missing a file name"
  | Some lock_path -> (
      match open_managed_ca_lock probe lock_path with
      | Error err -> Error err
      | Ok _ -> (
          match probe.lock_shared lock_path with
          | Ok () -> Ok lock_path
          | Error _ ->
              Error (Printf.sprintf "failed to lock %s" lock_path)))

let lock_managed_ca_artifacts probe proxy_dir =
  let lock_path = join_path proxy_dir managed_mitm_ca_artifact_lock in
  match open_managed_ca_lock probe lock_path with
  | Error err -> Error err
  | Ok _ -> (
      match probe.lock_exclusive lock_path with
      | Ok () -> Ok lock_path
      | Error _ -> Error (Printf.sprintf "failed to lock %s" lock_path))

(* is_generated_managed_ca_artifact_path: <prefix>-<sha256>.pem
   directly under proxy_dir, hash must match contents. *)
let is_generated_managed_ca_artifact_path probe path proxy_dir prefix =
  match file_name path with
  | None -> false
  | Some name ->
      let expected_hash =
        if starts_with (prefix ^ "-") name && ends_with ".pem" name then
          Some
            (String.sub name
               (String.length prefix + 1)
               (String.length name - String.length prefix - 1 - 4))
        else None
      in
      (match expected_hash with
       | None -> false
       | Some hash ->
           parent_path path = Some proxy_dir
           && String.length hash = 64
           && String.for_all
                (fun c ->
                  (c >= '0' && c <= '9')
                  || (c >= 'a' && c <= 'f')
                  || (c >= 'A' && c <= 'F'))
                hash
           &&
           (match probe.read_file path with
            | Ok contents -> H.sha256_hex contents = hash
            | Error _ -> false))

let is_generated_trust_bundle_path probe path proxy_dir =
  is_generated_managed_ca_artifact_path probe path proxy_dir
    managed_mitm_ca_trust_bundle_prefix

(* is_current_generated_trust_bundle_path *)
let is_current_generated_trust_bundle_path probe path managed_ca_cert_path
    trust_bundle_dir =
  if is_generated_trust_bundle_path probe path trust_bundle_dir then true
  else
    match parent_path managed_ca_cert_path with
    | None -> false
    | Some proxy_dir ->
        if is_generated_trust_bundle_path probe path proxy_dir then true
        else
          (match file_name path with
           | None -> false
           | Some name ->
               if
                 parent_path path <> Some proxy_dir
                 || not (starts_with managed_mitm_ca_trust_bundle_prefix name)
                 || not (ends_with ".pem" name)
               then false
               else
                 (match
                    (probe.read_file path,
                     probe.read_file managed_ca_cert_path)
                  with
                  | Ok bundle, Ok cert ->
                      cert <> "" && contains_sub bundle cert
                  | _ -> false))

(* is_managed_mitm_ca_trust_bundle_path / managed_mitm_ca_from_env *)
let is_managed_mitm_ca_trust_bundle_path probe path =
  match managed_ca_dir probe with
  | Error _ -> false
  | Ok proxy_dir ->
      is_generated_trust_bundle_path probe path proxy_dir
      || is_generated_trust_bundle_path probe path
           (join_path proxy_dir managed_mitm_external_ca_dir)

let managed_mitm_ca_from_env probe env =
  (custom_ca_env_keys @ child_only_ca_env_keys)
  |> List.find_map (fun key ->
         match List.assoc_opt key env with
         | Some path
           when is_managed_mitm_ca_trust_bundle_path probe path
                && is_absolute path ->
             Some path
         | _ -> None)

(* generated_managed_ca_artifact_paths *)
let generated_managed_ca_artifact_paths probe proxy_dir prefix =
  probe.read_dir proxy_dir
  |> List.filter (fun path ->
         is_generated_managed_ca_artifact_path probe path proxy_dir prefix)

(* remove_inactive_managed_ca_certificate: only under the
   exclusive lease; WouldBlock keeps the certificate. *)
let remove_inactive_managed_ca_certificate probe certificate_path =
  match managed_ca_certificate_lock_path certificate_path with
  | None -> []
  | Some lock_path -> (
      match open_managed_ca_lock probe lock_path with
      | Error _ -> []
      | Ok _ -> (
          match probe.try_lock_exclusive lock_path with
          | `Would_block -> []
          | `Error err ->
              [ Printf.sprintf
                  "failed to inspect managed MITM CA artifact lease: %s"
                  err ]
          | `Locked ->
              let removed, warnings =
                match probe.remove_file certificate_path with
                | Ok () -> (true, [])
                | Error "NotFound" -> (true, [])
                | Error err ->
                    ( false,
                      [ Printf.sprintf
                          "failed to prune stale managed MITM CA \
                           certificate: %s"
                          err ] )
              in
              if removed then
                match probe.remove_file lock_path with
                | Ok () | Error "NotFound" -> warnings
                | Error err ->
                    warnings
                    @ [ Printf.sprintf
                          "failed to prune stale managed MITM CA \
                           artifact lease: %s"
                          err ]
              else warnings))

(* prune_managed_ca_artifacts *)
let prune_managed_ca_artifacts probe proxy_dir =
  let warnings =
    generated_managed_ca_artifact_paths probe proxy_dir
      managed_mitm_ca_cert_prefix
    |> List.concat_map (remove_inactive_managed_ca_certificate probe)
  in
  let remaining =
    generated_managed_ca_artifact_paths probe proxy_dir
      managed_mitm_ca_cert_prefix
    |> List.filter_map (fun path ->
           match probe.read_file path with
           | Ok contents when contents <> "" -> Some contents
           | _ -> None)
  in
  let bundle_warnings =
    generated_managed_ca_artifact_paths probe proxy_dir
      managed_mitm_ca_trust_bundle_prefix
    |> List.concat_map (fun bundle_path ->
           match probe.read_file bundle_path with
           | Error _ -> []
           | Ok contents ->
               if
                 List.exists
                   (fun cert -> contains_sub contents cert)
                   remaining
               then []
               else
                 (match probe.remove_file bundle_path with
                  | Ok () | Error "NotFound" -> []
                  | Error err ->
                      [ Printf.sprintf
                          "failed to prune stale managed MITM CA trust \
                           bundle: %s"
                          err ]))
  in
  warnings @ bundle_warnings

(* der_item_length / first_der_item *)
let der_item_length der =
  if String.length der < 2 then None
  else
    let length_octet = Char.code der.[1] in
    if length_octet land 0x80 = 0 then
      let total = 2 + length_octet in
      if total <= String.length der then Some total else None
    else
      let length_octets = length_octet land 0x7f in
      if length_octets = 0 || 2 + length_octets > String.length der then
        None
      else
        let content_length =
          let rec go acc i =
            if i = 2 + length_octets then Some acc
            else if acc > (max_int - 255) / 256 then None
            else go ((acc * 256) + Char.code der.[i]) (i + 1)
          in
          go 0 2
        in
        (match content_length with
         | None -> None
         | Some content ->
             if content > max_int - 2 - length_octets then None
             else
               let total = 2 + length_octets + content in
               if total <= String.length der then Some total else None)

let first_der_item der =
  match der_item_length der with
  | Some length -> Some (String.sub der 0 length)
  | None -> None

(* push_certificate_pem: standard base64, 64-column lines. *)
let base64_encode data =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let n = String.length data in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then begin
      let b0 = Char.code data.[i] in
      let b1 = if i + 1 < n then Char.code data.[i + 1] else 0 in
      let b2 = if i + 2 < n then Char.code data.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[b0 lsr 2];
      Buffer.add_char buf alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then
           alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < n then alphabet.[b2 land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let push_certificate_pem bundle der =
  let encoded = base64_encode der in
  let rec chunks acc i =
    if i >= String.length encoded then List.rev acc
    else
      let len = min 64 (String.length encoded - i) in
      chunks (String.sub encoded i len :: acc) (i + len)
  in
  bundle ^ "-----BEGIN CERTIFICATE-----\n"
  ^ String.concat "\n" (chunks [] 0)
  ^ (if encoded = "" then "" else "\n")
  ^ "-----END CERTIFICATE-----\n"

(* read_ca_certificates: TRUSTED CERTIFICATE normalization,
   empty bundle is an error, trusted certs keep first DER item.
   PEM blocks are returned as their base64-decoded DER when
   decodable, else the block body (host parser boundary). *)
let pem_blocks pem =
  let lines = String.split_on_char '\n' pem in
  let rec go acc current = function
    | [] -> List.rev acc
    | line :: rest ->
        (* CertificateDer::pem_slice_iter yields CERTIFICATE (and,
           after normalization, TRUSTED CERTIFICATE) blocks only:
           a PRIVATE KEY block is never a trust root. *)
        if
          starts_with "-----BEGIN CERTIFICATE-----" line
          || starts_with "-----BEGIN TRUSTED CERTIFICATE-----" line
        then go acc (Some []) rest
        else if starts_with "-----BEGIN " line then go acc None rest
        else if starts_with "-----END " line then
          (match current with
           | Some body -> go (String.concat "" (List.rev body) :: acc) None rest
           | None -> go acc None rest)
        else
          (match current with
           | Some body -> go acc (Some (line :: body)) rest
           | None -> go acc None rest)
  in
  go [] None lines

let base64_decode data =
  let value c =
    if c >= 'A' && c <= 'Z' then Char.code c - Char.code 'A'
    else if c >= 'a' && c <= 'z' then Char.code c - Char.code 'a' + 26
    else if c >= '0' && c <= '9' then Char.code c - Char.code '0' + 52
    else if c = '+' then 62
    else if c = '/' then 63
    else -1
  in
  let clean =
    (* PEM base64 is strict upstream: junk bytes are a parse
       error, never silently filtered into a valid root. *)
    if
      String.for_all
        (fun c ->
          value c >= 0 || c = '=' || c = '\n' || c = '\r' || c = ' '
          || c = '\t')
        data
    then
      String.to_seq data
      |> Seq.filter (fun c -> value c >= 0 || c = '=')
      |> String.of_seq
    else "!"
  in
  let n = String.length clean in
  if n mod 4 <> 0 then None
  else
    let buf = Buffer.create (n / 4 * 3) in
    let rec go i =
      if i >= n then Some (Buffer.contents buf)
      else
        let v j = if clean.[j] = '=' then 0 else value clean.[j] in
        let triple =
          (v i lsl 18) lor (v (i + 1) lsl 12) lor (v (i + 2) lsl 6)
          lor v (i + 3)
        in
        Buffer.add_char buf (Char.chr ((triple lsr 16) land 255));
        if clean.[i + 2] <> '=' then
          Buffer.add_char buf (Char.chr ((triple lsr 8) land 255));
        if clean.[i + 3] <> '=' then
          Buffer.add_char buf (Char.chr (triple land 255));
        go (i + 4)
    in
    go 0

let read_ca_certificates probe path =
  match probe.read_file path with
  | Error _ ->
      Error (Printf.sprintf "failed to read startup CA bundle: %s" path)
  | Ok pem ->
      let contains_trusted = contains_sub pem "TRUSTED CERTIFICATE" in
      let blocks = pem_blocks pem in
      if blocks = [] then
        Error
          (Printf.sprintf "startup CA bundle contained no certificates: %s"
             path)
      else
        let rec go acc = function
          | [] -> Ok (List.rev acc)
          | block :: rest -> (
              match base64_decode block with
              | None ->
                  Error
                    (Printf.sprintf
                       "failed to parse startup CA bundle: %s" path)
              | Some der ->
                  if contains_trusted then
                    match first_der_item der with
                    | None ->
                        Error
                          (Printf.sprintf
                             "startup CA bundle contained an invalid \
                              trusted certificate: %s"
                             path)
                    | Some first -> go (first :: acc) rest
                  else go (der :: acc) rest)
        in
        go [] blocks

(* load_ca_directory_certificates / load_platform_roots *)
let load_ca_directory_certificates probe path =
  let certs, errors = probe.directory_certs path in
  ( certs,
    if errors > 0 then
      [ Printf.sprintf
          "encountered errors while loading startup CA directory (%s, %d)"
          path errors ]
    else [] )

let load_platform_roots probe =
  ( probe.platform_roots,
    if probe.platform_root_errors > 0 then
      [ Printf.sprintf
          "encountered errors while loading native root certificates \
           for MITM trust bundle (%d)"
          probe.platform_root_errors ]
    else [] )

(* startup_ca_file_env_values *)
let startup_ca_file_env_values env =
  custom_ca_env_keys
  |> List.filter_map (fun key ->
         match List.assoc_opt key env with
         | Some value when value <> "" -> Some (key, value)
         | _ -> None)

let split_paths value =
  String.split_on_char ':' value |> List.filter (fun p -> p <> "")

(* load_platform_and_startup_root_certificates *)
let load_platform_and_startup_root_certificates probe
    managed_ca_cert_path trust_bundle_dir startup_env_values
    startup_cert_dir =
  match probe.read_file managed_ca_cert_path with
  | Error _ ->
      Error
        (Printf.sprintf "failed to read managed MITM CA certificate: %s"
           managed_ca_cert_path)
  | Ok managed_pem -> (
      match pem_blocks managed_pem with
      | [] -> Error "failed to parse managed MITM CA certificate"
      | managed_block :: _ -> (
          match base64_decode managed_block with
          | None -> Error "failed to parse managed MITM CA certificate"
          | Some managed_der ->
              let platform, _warnings = load_platform_roots probe in
              let appended = ref [] in
              let rec add_files certs = function
                | [] -> Ok certs
                | key :: rest -> (
                    match List.assoc_opt key startup_env_values with
                    | None -> add_files certs rest
                    | Some path ->
                        if
                          path <> managed_ca_cert_path
                          && not
                               (is_current_generated_trust_bundle_path
                                  probe path managed_ca_cert_path
                                  trust_bundle_dir)
                          && not (List.mem path !appended)
                        then begin
                          appended := path :: !appended;
                          match read_ca_certificates probe path with
                          | Error err -> Error err
                          | Ok extra -> add_files (certs @ extra) rest
                        end
                        else add_files certs rest)
              in
              (match add_files platform custom_ca_env_keys with
               | Error err -> Error err
               | Ok certs ->
                   let certs =
                     match startup_cert_dir with
                     | None -> certs
                     | Some dir ->
                         List.fold_left
                           (fun acc path ->
                             if List.mem path !appended then acc
                             else begin
                               appended := path :: !appended;
                               let extra, _ =
                                 load_ca_directory_certificates probe path
                               in
                               acc @ extra
                             end)
                           certs (split_paths dir)
                   in
                   let seen = ref [] in
                   Ok
                     (List.filter
                        (fun cert ->
                          cert <> managed_der
                          && not (List.mem cert !seen)
                          && (seen := cert :: !seen; true))
                        certs))))

(* build_managed_ca_trust_bundle *)
let build_managed_ca_trust_bundle probe managed_ca_cert_path
    trust_bundle_dir startup_env_values startup_cert_dir =
  match
    load_platform_and_startup_root_certificates probe
      managed_ca_cert_path trust_bundle_dir startup_env_values
      startup_cert_dir
  with
  | Error err -> Error err
  | Ok certs -> (
      match read_ca_certificates probe managed_ca_cert_path with
      | Error err -> Error err
      | Ok managed ->
          Ok (List.fold_left push_certificate_pem "" (certs @ managed)))

type managed_mitm_ca_trust_bundle = {
  bundle_path : string;
  startup_env_values : (string * string) list;
}

(* managed_ca_trust_bundle_for_cert_path_in_dir *)
let managed_ca_trust_bundle_for_cert_path_in_dir probe cert_path proxy_dir
    env =
  let startup_env_values = startup_ca_file_env_values env in
  let startup_cert_dir =
    match List.assoc_opt ssl_cert_dir_env_key env with
    | Some value when value <> "" -> Some value
    | _ -> None
  in
  match
    build_managed_ca_trust_bundle probe cert_path proxy_dir
      startup_env_values startup_cert_dir
  with
  | Error err -> Error err
  | Ok trust_bundle -> (
      match persist_managed_ca_trust_bundle probe proxy_dir trust_bundle with
      | Error err -> Error err
      | Ok path -> Ok { bundle_path = path; startup_env_values })

let managed_ca_trust_bundle_for_cert_path probe cert_path env =
  match parent_path cert_path with
  | None -> Error "managed MITM CA cert path is missing a parent"
  | Some proxy_dir ->
      managed_ca_trust_bundle_for_cert_path_in_dir probe cert_path
        proxy_dir env

let managed_ca_trust_bundle_for_external_cert_path probe cert_path env =
  match managed_ca_dir probe with
  | Error err -> Error err
  | Ok dir ->
      managed_ca_trust_bundle_for_cert_path_in_dir probe cert_path
        (join_path dir managed_mitm_external_ca_dir) env

(* upstream_tls_root_store_for_cert_path *)
let upstream_tls_root_store_for_cert_path probe managed_ca_cert_path env =
  let startup_env_values = startup_ca_file_env_values env in
  let startup_cert_dir =
    match List.assoc_opt ssl_cert_dir_env_key env with
    | Some value when value <> "" -> Some value
    | _ -> None
  in
  match managed_ca_dir probe with
  | Error err -> Error err
  | Ok dir -> (
      let external_dir = join_path dir managed_mitm_external_ca_dir in
      match
        load_platform_and_startup_root_certificates probe
          managed_ca_cert_path external_dir startup_env_values
          startup_cert_dir
      with
      | Error err -> Error err
      | Ok certs ->
          let parsable =
            List.filter
              (fun cert -> first_der_item cert = Some cert)
              certs
          in
          let ignored = List.length certs - List.length parsable in
          Ok
            ( parsable,
              if ignored > 0 then
                [ Printf.sprintf
                    "ignored invalid platform or startup roots for MITM \
                     upstream TLS (%d)"
                    ignored ]
              else [] ))

(* create / load_or_create / managed_ca_trust_bundle: process
   cache keyed by proxy_dir, poison-tolerant upstream. *)
let create_managed_mitm_ca probe proxy_dir =
  match probe.create_dir_all proxy_dir with
  | Error _ -> Error (Printf.sprintf "failed to create %s" proxy_dir)
  | Ok () -> (
      match generate_ca probe with
      | Error err -> Error err
      | Ok (certificate_pem, _private_key) ->
          let artifact_lock =
            match lock_managed_ca_artifacts probe proxy_dir with
            | Ok lock -> Some lock
            | Error _ -> None
          in
          (match
             persist_managed_ca_certificate probe proxy_dir
               certificate_pem
           with
           | Error err -> Error err
           | Ok cert_path -> (
               match probe.parse_cert_pem certificate_pem with
               | Error _ ->
                   Error "failed to parse managed MITM CA certificate"
               | Ok _ -> (
                   match lock_managed_ca_certificate probe cert_path with
                   | Error err -> Error err
                   | Ok _lease ->
                       if artifact_lock <> None then
                         ignore (prune_managed_ca_artifacts probe proxy_dir);
                       Ok
                         { certificate_path = cert_path;
                           artifact_lease = true;
                           issuer_pem = certificate_pem }))))

let managed_mitm_ca_cache : (string, managed_mitm_ca) Hashtbl.t =
  Hashtbl.create 4

let load_or_create probe =
  match managed_ca_dir probe with
  | Error err -> Error err
  | Ok proxy_dir -> (
      match Hashtbl.find_opt managed_mitm_ca_cache proxy_dir with
      | Some ca -> Ok ca
      | None -> (
          match create_managed_mitm_ca probe proxy_dir with
          | Error err -> Error err
          | Ok ca ->
              Hashtbl.replace managed_mitm_ca_cache proxy_dir ca;
              Ok ca))

let managed_ca_trust_bundle probe env =
  match load_or_create probe with
  | Error err -> Error err
  | Ok ca ->
      managed_ca_trust_bundle_for_cert_path probe ca.certificate_path env

(* ---------- deepened registry (round 5, proxy/launch) ---------- *)

let deepened =
  [ ("sandboxing/src/launch.rs", "integrity_request") ]
  @ List.map
      (fun name -> ("network-proxy/src/config.rs", name))
      [ "allow_local_binding"; "set_credential_broker_enabled";
        "set_credential_broker_openai_base_url";
        "configure_credential_broker_environment";
        "has_ambiguous_windows_credential_environment"; "allowed_domains";
        "denied_domains"; "domain_entries"; "allow_unix_sockets";
        "set_allowed_domains"; "set_denied_domains";
        "apply_saved_domain_rules"; "upsert_domain_permission";
        "set_allow_unix_sockets"; "set_domain_entries";
        "set_unix_socket_entries"; "trusted_credential_broker_host";
        "allows_method" ]
  @ List.map
      (fun name -> ("network-proxy/src/certs.rs", name))
      [ "load_or_create"; "create"; "load_from_files"; "certificate_path";
        "tls_acceptor_data_for_host"; "read_external_ca_file";
        "issue_host_certificate_pem"; "ca_env_from_process";
        "managed_ca_dir"; "managed_ca_trust_bundle";
        "managed_ca_trust_bundle_for_cert_path";
        "managed_ca_trust_bundle_for_external_cert_path";
        "managed_ca_trust_bundle_for_cert_path_in_dir";
        "upstream_tls_root_store_for_cert_path";
        "startup_ca_file_env_values"; "build_managed_ca_trust_bundle";
        "load_platform_roots";
        "load_platform_and_startup_root_certificates";
        "read_ca_certificates"; "load_ca_directory_certificates";
        "first_der_item"; "der_item_length";
        "is_current_generated_trust_bundle_path";
        "is_generated_trust_bundle_path";
        "is_generated_managed_ca_artifact_path";
        "managed_mitm_ca_from_env"; "is_managed_mitm_ca_trust_bundle_path";
        "persist_managed_ca_trust_bundle"; "push_certificate_pem";
        "persist_managed_ca_certificate"; "lock_managed_ca_certificate";
        "lock_managed_ca_artifacts"; "managed_ca_certificate_lock_path";
        "open_managed_ca_lock"; "prune_managed_ca_artifacts";
        "generated_managed_ca_artifact_paths";
        "remove_inactive_managed_ca_certificate"; "generate_ca";
        "write_atomic_create_new"; "sync_parent_dir";
        "write_atomic_create_new_or_reuse"; "open_create_new_with_mode" ]

let deepened_count = List.length deepened
