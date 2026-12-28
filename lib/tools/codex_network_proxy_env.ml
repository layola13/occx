(* network-proxy environment surface used by
   core/src/tools/runtimes/mod.rs (upstream codex 52baeae):
   proxy.rs PROXY_ENV_KEYS / is_managed_proxy_env_var /
   strip_managed_proxy_env, certs.rs CUSTOM_CA_ENV_KEYS /
   CHILD_ONLY_CA_ENV_KEYS / is_managed_mitm_ca_trust_bundle_
   path, credential_broker.rs env-key matching and
   credential_broker/environment.rs marked/marker/value
   credential key derivation.  Transcribed semantic 1:1 for
   unit-test round 16 (tools line); previously these were
   caller seams, so a caller passing empty key lists
   silently dropped proxy-env restore and managed-env
   stripping.  Platform cfg arms are parameters: [windows]
   (case-insensitive env keys, windows sandbox proxy ports
   key) and [macos] (GIT_SSH_COMMAND marker arm).  The
   managed CA directory is a parameter because upstream
   resolves it from CODEX_HOME / the home directory
   (find_codex_home, root-owned); [None] mirrors upstream
   failing to resolve it, which makes the CA-path check
   false.  Provider-table key derivation
   (brokered_credential_env_keys) stays a caller seam in
   runtimes: it reads the credential provider registry,
   which is not part of this module. *)

module Json = Codex_json

type env = (string * string) list

let proxy_active_env_key = "CODEX_NETWORK_PROXY_ACTIVE"

let credential_broker_active_env_key =
  "CODEX_NETWORK_PROXY_CREDENTIAL_BROKER_ACTIVE"

let brokered_credentials_env_key =
  "CODEX_NETWORK_PROXY_BROKERED_CREDENTIALS"

let allow_local_binding_env_key = "CODEX_NETWORK_ALLOW_LOCAL_BINDING"

let windows_sandbox_proxy_ports_env_key =
  "CODEX_WINDOWS_SANDBOX_PROXY_PORTS"

let proxy_attribution_token_env_key = "CODEX_NETWORK_PROXY_ATTRIBUTION"

let electron_get_use_proxy_env_key = "ELECTRON_GET_USE_PROXY"
let node_use_env_proxy_env_key = "NODE_USE_ENV_PROXY"
let git_ssh_command_env_key = "GIT_SSH_COMMAND"
let codex_proxy_git_ssh_command_marker = "CODEX_PROXY_GIT_SSH_COMMAND=1 "
let aws_ca_bundle_env_key = "AWS_CA_BUNDLE"

(* proxy.rs PROXY_ENV_KEYS, in upstream order; the windows
   sandbox ports key is cfg(windows) upstream. *)
let proxy_env_keys ~windows =
  [
    proxy_active_env_key;
    credential_broker_active_env_key;
    brokered_credentials_env_key;
    allow_local_binding_env_key;
  ]
  @ (if windows then [ windows_sandbox_proxy_ports_env_key ] else [])
  @ [
      proxy_attribution_token_env_key;
      electron_get_use_proxy_env_key;
      node_use_env_proxy_env_key;
      "HTTP_PROXY";
      "HTTPS_PROXY";
      "http_proxy";
      "https_proxy";
      "YARN_HTTP_PROXY";
      "YARN_HTTPS_PROXY";
      "npm_config_http_proxy";
      "npm_config_https_proxy";
      "npm_config_proxy";
      "NPM_CONFIG_HTTP_PROXY";
      "NPM_CONFIG_HTTPS_PROXY";
      "NPM_CONFIG_PROXY";
      "BUNDLE_HTTP_PROXY";
      "BUNDLE_HTTPS_PROXY";
      "PIP_PROXY";
      "DOCKER_HTTP_PROXY";
      "DOCKER_HTTPS_PROXY";
      "WS_PROXY";
      "WSS_PROXY";
      "ws_proxy";
      "wss_proxy";
      "NO_PROXY";
      "no_proxy";
      "npm_config_noproxy";
      "NPM_CONFIG_NOPROXY";
      "YARN_NO_PROXY";
      "BUNDLE_NO_PROXY";
      "ALL_PROXY";
      "all_proxy";
      "FTP_PROXY";
      "ftp_proxy";
    ]

(* certs.rs CUSTOM_CA_ENV_KEYS: child CA variables whose
   startup values contribute roots to the proxy trust
   bundle. *)
let custom_ca_env_keys =
  [
    "CODEX_CA_CERTIFICATE";
    "SSL_CERT_FILE";
    "REQUESTS_CA_BUNDLE";
    "CURL_CA_BUNDLE";
    "NODE_EXTRA_CA_CERTS";
    "GIT_SSL_CAINFO";
    "CARGO_HTTP_CAINFO";
    "PIP_CERT";
    "BUNDLE_SSL_CA_CERT";
    "npm_config_cafile";
    "NPM_CONFIG_CAFILE";
  ]

(* certs.rs CHILD_ONLY_CA_ENV_KEYS: explicit client settings
   preserved as-is, never imported as proxy roots. *)
let child_only_ca_env_keys = [ "CLOUDSDK_CORE_CUSTOM_CA_CERTS_FILE"; "DENO_CERT" ]

(* credential_broker.rs env_key_matches / env_entry /
   env_value: exact on unix, ASCII case-insensitive on
   windows. *)
let env_key_matches ~windows candidate expected =
  if windows then
    String.lowercase_ascii candidate = String.lowercase_ascii expected
  else candidate = expected

let env_entry ~windows env key =
  List.find_opt (fun (candidate, _) -> env_key_matches ~windows candidate key) env

let env_value ~windows env key =
  Option.map snd (env_entry ~windows env key)

(* credential_broker/configured.rs valid_environment_key. *)
let valid_environment_key key =
  let len = String.length key in
  len > 0
  && (key.[0] = '_' || (key.[0] >= 'A' && key.[0] <= 'Z')
     || (key.[0] >= 'a' && key.[0] <= 'z'))
  && String.for_all
       (fun c ->
         c = '_' || (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
         || (c >= '0' && c <= '9'))
       key

let min_embedded_credential_length = 16
let brokered_credential_alias_marker_prefix = "@alias:"

let starts_with ~prefix s =
  let plen = String.length prefix in
  String.length s >= plen && String.sub s 0 plen = prefix

let strip_prefix ~prefix s =
  if starts_with ~prefix s then
    Some (String.sub s (String.length prefix) (String.length s - String.length prefix))
  else None

let contains ~needle s =
  let nlen = String.length needle in
  let slen = String.length s in
  if nlen = 0 then true
  else
    let rec go i =
      i + nlen <= slen && (String.sub s i nlen = needle || go (i + 1))
    in
    go 0

(* The brokered-credentials marker is a JSON array of
   [key, dummy_value] pairs; an absent or unparseable
   marker reads as no entries, never as a fabricated
   credential. *)
let brokered_credential_marker_entries ~windows env =
  match env_value ~windows env brokered_credentials_env_key with
  | None -> []
  | Some marker -> (
      match Json.of_string marker with
      | Ok (Json.Array items) ->
          let pairs =
            List.map
              (function
                | Json.Array [ Json.String key; Json.String value ] ->
                    Some (key, value)
                | _ -> None)
              items
          in
          if List.exists Option.is_none pairs then []
          else List.filter_map Fun.id pairs
      | _ -> [])

(* environment.rs marked_credential_dummy_env_keys: keys
   whose current value still equals the marked dummy. *)
let marked_credential_dummy_env_keys ~windows env =
  brokered_credential_marker_entries ~windows env
  |> List.filter_map (fun (key, dummy_value) ->
         match env_entry ~windows env key with
         | Some (actual_key, actual_value) when actual_value = dummy_value ->
             Some actual_key
         | _ -> None)

(* environment.rs brokered_credential_marker_env_keys:
   canonical credential and known alias keys recorded for
   an active brokered child, including keys currently
   absent; empty unless the broker is active. *)
let brokered_credential_marker_env_keys ~windows env =
  if env_value ~windows env credential_broker_active_env_key <> Some "1" then []
  else
    let entries = brokered_credential_marker_entries ~windows env in
    let dummy_values =
      entries
      |> List.filter (fun (key, value) ->
             valid_environment_key key && value <> "")
      |> List.map snd
    in
    let keys =
      entries
      |> List.filter_map (fun (key, value) ->
             if valid_environment_key key then
               if value <> "" then Some key else None
             else
               match
                 strip_prefix ~prefix:brokered_credential_alias_marker_prefix key
               with
               | None -> None
               | Some alias_key ->
                   let known_alias =
                     List.exists
                       (fun dummy_value -> contains ~needle:dummy_value value)
                       dummy_values
                   in
                   if known_alias && valid_environment_key alias_key then
                     Some alias_key
                   else None)
      |> List.sort String.compare
    in
    let rec dedup = function
      | a :: (b :: _ as rest) when a = b -> dedup rest
      | a :: rest -> a :: dedup rest
      | [] -> []
    in
    dedup keys

(* environment.rs brokered_credential_value_env_keys: keys
   whose current values are brokered dummies or aliases
   containing them; empty unless the broker is active. *)
let brokered_credential_value_env_keys ~windows env =
  if env_value ~windows env credential_broker_active_env_key <> Some "1" then []
  else
    let marked_values =
      brokered_credential_marker_entries ~windows env
      |> List.filter (fun (key, dummy_value) ->
             dummy_value <> ""
             && (valid_environment_key key
                || Option.is_some
                     (Option.bind
                        (strip_prefix
                           ~prefix:brokered_credential_alias_marker_prefix key)
                        (fun alias_key ->
                          if valid_environment_key alias_key then Some ()
                          else None))))
    in
    env
    |> List.filter (fun (key, _) ->
           (not (env_key_matches ~windows key credential_broker_active_env_key))
           && not (env_key_matches ~windows key brokered_credentials_env_key))
    |> List.filter (fun (key, value) ->
           List.exists
             (fun (marked_key, dummy) ->
               value = dummy
               || ((String.length dummy >= min_embedded_credential_length
                   || Option.is_some
                        (Option.bind
                           (strip_prefix
                              ~prefix:brokered_credential_alias_marker_prefix
                              marked_key)
                           (fun alias_key ->
                             if env_key_matches ~windows key alias_key then
                               Some ()
                             else None)))
                  && contains ~needle:dummy value))
             marked_values)
    |> List.map fst
    |> List.sort String.compare

(* certs.rs is_generated_managed_ca_artifact_path with the
   trust-bundle prefix: [ca-bundle-<64 hex>.pem] directly
   under the managed proxy directory (or its external
   subdirectory), and the file contents must hash
   (SHA-256, lowercase hex) to the name.  A same-named
   user file, a missing file, or an uppercase hash is not
   a managed bundle and is never stripped. *)
let read_file_opt path =
  try
    let ic = open_in_bin path in
    let buf = Buffer.create 4096 in
    (try
       while true do
         Buffer.add_channel buf ic 4096
       done
     with End_of_file -> ());
    close_in ic;
    Some (Buffer.contents buf)
  with _ -> None

let is_generated_trust_bundle_path path proxy_dir =
  let file_name = Filename.basename path in
  let parent = Filename.dirname path in
  match strip_prefix ~prefix:"ca-bundle-" file_name with
  | None -> false
  | Some rest ->
      let len = String.length rest in
      len > 4
      && String.sub rest (len - 4) 4 = ".pem"
      &&
      let expected_hash = String.sub rest 0 (len - 4) in
      parent = proxy_dir
      && String.length expected_hash = 64
      && String.for_all
           (fun c ->
             (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
             || (c >= 'A' && c <= 'F'))
           expected_hash
      &&
      match read_file_opt path with
      | None -> false
      | Some contents ->
          Codex_plugin_bundle.sha256_hex contents = expected_hash

(* certs.rs is_managed_mitm_ca_trust_bundle_path;
   [managed_ca_dir] is CODEX_HOME/proxy upstream, [None]
   when CODEX_HOME cannot be resolved. *)
let is_managed_mitm_ca_trust_bundle_path ~managed_ca_dir path =
  match managed_ca_dir with
  | None -> false
  | Some proxy_dir ->
      is_generated_trust_bundle_path path proxy_dir
      || is_generated_trust_bundle_path path (Filename.concat proxy_dir "external")

(* proxy.rs is_managed_proxy_env_var. *)
let is_managed_proxy_env_var ~windows ~macos ~managed_ca_dir key value =
  if List.mem key (proxy_env_keys ~windows) then true
  else if
    key = aws_ca_bundle_env_key
    || List.mem key custom_ca_env_keys
    || List.mem key child_only_ca_env_keys
  then is_managed_mitm_ca_trust_bundle_path ~managed_ca_dir value
  else if macos then
    key = git_ssh_command_env_key
    && starts_with ~prefix:codex_proxy_git_ssh_command_marker value
  else false

(* proxy.rs strip_managed_proxy_env: drop marked dummy
   credentials and every managed proxy variable, keep
   everything else (user proxy/CA settings included). *)
let strip_managed_proxy_env ~windows ~macos ~managed_ca_dir env =
  let dummy_keys = marked_credential_dummy_env_keys ~windows env in
  List.filter
    (fun (key, value) ->
      (not (List.mem key dummy_keys))
      && not (is_managed_proxy_env_var ~windows ~macos ~managed_ca_dir key value))
    env
