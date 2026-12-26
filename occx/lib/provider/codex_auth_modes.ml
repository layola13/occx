(* Auth modes + storage policy surface, second-pass breadth.
   Upstream: login/src/auth/{access_token,api_key,
   personal_access_token,agent_identity,workload_identity,
   external_bearer,bedrock_api_key,bedrock_access_keys,
   auth_headers,account_grant,change_state,revoke,source,util,
   storage,storage_file,storage_commit,storage_error,
   storage_telemetry}.rs, login/src/{credential_export,
   callback_params,device_login,auth_env_telemetry,
   outbound_proxy}.rs, config/src/types.rs
   (AuthCredentialsStoreMode, OAuthCredentialsStoreMode,
   AuthKeyringBackendKind), manager.rs CodexAuth enum.
   Reuse: ococ lib/oauth_exec.ml + auth_login.ml carry opencode
   login semantics, so surfaces are re-transcribed; the command
   runner mechanism (spawn, bounded stdout, timeout) mirrors
   ococ credential_chain.ml. Credentials never logged here. *)

module A = Codex_auth
module J = Codex_json
module U = Codex_encoding_utilities

(* Rust str::trim: Unicode Pattern_White_Space. *)
let unicode_trim s =
  let is_ws cp =
    List.mem cp
      [
        0x09; 0x0a; 0x0b; 0x0c; 0x0d; 0x20; 0x85; 0xa0; 0x1680; 0x2000;
        0x2001; 0x2002; 0x2003; 0x2004; 0x2005; 0x2006; 0x2007; 0x2008;
        0x2009; 0x200a; 0x2028; 0x2029; 0x202f; 0x205f; 0x3000;
      ]
  in
  let n = String.length s in
  let rec first i =
    if i >= n then n
    else
      let cp, len = U.utf8_decode_at s i in
      match cp with Some cp when is_ws cp -> first (i + len) | _ -> i
  in
  let start = first 0 in
  let rec last i acc =
    if i >= n then acc
    else
      let cp, len = U.utf8_decode_at s i in
      match cp with
      | Some cp when is_ws cp -> last (i + len) acc
      | _ -> last (i + len) (i + len)
  in
  let stop = last start start in
  if stop <= start then "" else String.sub s start (stop - start)

let unicode_trim_is_empty s = unicode_trim s = ""

(* ---------- config types: store modes ---------- *)

type auth_credentials_store_mode = File | Keyring | Auto | Ephemeral

let auth_credentials_store_mode_to_string = function
  | File -> "file"
  | Keyring -> "keyring"
  | Auto -> "auto"
  | Ephemeral -> "ephemeral"

let auth_credentials_store_mode_of_string = function
  | "file" -> Some File
  | "keyring" -> Some Keyring
  | "auto" -> Some Auto
  | "ephemeral" -> Some Ephemeral
  | _ -> None

type oauth_credentials_store_mode =
  | Oauth_auto
  | Oauth_file
  | Oauth_keyring
  | Oauth_disabled

let oauth_credentials_store_mode_to_string = function
  | Oauth_auto -> "auto"
  | Oauth_file -> "file"
  | Oauth_keyring -> "keyring"
  | Oauth_disabled -> "disabled"

type auth_keyring_backend_kind = Direct | Secrets

let auth_keyring_backend_kind_to_string = function
  | Direct -> "direct"
  | Secrets -> "secrets"

(* Linux default is Direct (Secrets is the Windows default). *)
let default_auth_keyring_backend_kind = Direct

(* ---------- manager.rs CodexAuth ---------- *)

(* ApiTokenMetadata (manager.rs): platform workload-identity
   subject carried by an API-key credential. *)
type api_token_metadata = {
  api_organization_id : string;
  api_project_id : string;
  api_user_id : string;
}

type api_key_auth = {
  api_key : string;
  workload_identity : api_token_metadata option;
}

type codex_auth =
  | Api_key_auth of api_key_auth
  | Chatgpt_auth of A.token_data
  | Chatgpt_auth_tokens_auth of A.token_data
  | Headers_auth of (string * string) list
  | Agent_identity_auth of agent_identity_record
  | Personal_access_token_auth of personal_access_token_auth
  | Bedrock_api_key_auth of A.bedrock_api_key_auth
  | Bedrock_access_keys_auth of A.bedrock_access_keys_auth

and agent_identity_record = {
  agent_runtime_id : string;
  agent_private_key : string;
  account_id : string;
  chatgpt_user_id : string;
  email : string option;
  plan_type : string;
  chatgpt_account_is_fedramp : bool;
  task_id : string option;
}

and personal_access_token_auth = {
  pat_access_token : string;
  pat_email : string option;
  pat_chatgpt_user_id : string;
  pat_chatgpt_account_id : string;
  pat_chatgpt_plan_type : string;
  pat_chatgpt_account_is_fedramp : bool;
}

let codex_auth_mode = function
  | Api_key_auth _ -> A.Api_key
  | Chatgpt_auth _ -> A.Chatgpt
  | Chatgpt_auth_tokens_auth _ -> A.Chatgpt_auth_tokens
  | Headers_auth _ -> A.Headers
  | Agent_identity_auth _ -> A.Agent_identity
  | Personal_access_token_auth _ -> A.Personal_access_token
  | Bedrock_api_key_auth _ -> A.Bedrock_api_key
  | Bedrock_access_keys_auth _ -> A.Bedrock_access_keys

(* CodexAuth::from_api_key: no workload-identity metadata. *)
let api_key_auth_of_key api_key =
  Api_key_auth { api_key; workload_identity = None }

type agent_identity_auth_policy = Jwt_only | Chatgpt_auth_policy

let agent_identity_bootstrap_failure_cooldown_seconds = 60 * 60
let max_agent_identity_bootstrap_attempts = 3

(* ---------- access_token.rs / api_key.rs ---------- *)

let personal_access_token_prefix = "at-"

type codex_access_token =
  | Personal_access_token of string
  | Agent_identity_jwt of string

let classify_codex_access_token token =
  let n = String.length personal_access_token_prefix in
  if String.length token >= n && String.sub token 0 n = personal_access_token_prefix
  then Personal_access_token token
  else Agent_identity_jwt token

let is_fedramp_api_key api_key =
  let starts prefix =
    String.length api_key >= String.length prefix
    && String.sub api_key 0 (String.length prefix) = prefix
  in
  starts "sk-proj-fedramp-" || starts "sk-svcacct-fedramp-"

(* ---------- personal_access_token.rs ---------- *)

let prod_authapi_base_url = "https://auth.openai.com/api/accounts"
let codex_authapi_base_url_env_var = "CODEX_AUTHAPI_BASE_URL"
let whoami_path = "/v1/user-auth-credential/whoami"

let whoami_endpoint authapi_base_url =
  Codex_retry.trim_end_slashes authapi_base_url ^ whoami_path

let pat_authapi_base_url () =
  match Sys.getenv_opt codex_authapi_base_url_env_var with
  | Some v ->
      let v = Codex_retry.trim_end_slashes (unicode_trim v) in
      if v = "" then prod_authapi_base_url else v
  | None -> prod_authapi_base_url

(* HTTP status Display (http crate): "401 Unauthorized"; unknown
   codes render as the bare number. Used by the PAT hydrate
   error wording. *)
let http_status_display = Codex_encoding_utilities.http_status_display

let pat_metadata_status_error status =
  Printf.sprintf "personal access token metadata request failed with status %s"
    (http_status_display status)

(* Hydrate via injected GET (transport wiring in
   Codex_login_flow); error wording verbatim. *)
let hydrate_personal_access_token ~get ~endpoint ~access_token =
  match get endpoint [ ("authorization", "Bearer " ^ access_token) ] with
  | Error err ->
      Error
        (Printf.sprintf
           "failed to request personal access token metadata: %s" err)
  | Ok (status, _body) when status < 200 || status >= 300 ->
      Error (pat_metadata_status_error status)
  | Ok (_, body) -> (
      match J.of_string body with
      | Error err ->
          Error
            (Printf.sprintf
               "failed to decode personal access token metadata: %s" err)
      | Ok j -> (
          (* PersonalAccessTokenMetadata serde derive: a
             duplicated known field fails the whole decode;
             unknown fields are ignored. *)
          let duplicated_known =
            match j with
            | J.Obj fields ->
                List.exists
                  (fun name ->
                    List.length
                      (List.filter (fun (k, _) -> k = name) fields)
                    > 1)
                  [
                    "email";
                    "chatgpt_user_id";
                    "chatgpt_account_id";
                    "chatgpt_plan_type";
                    "chatgpt_account_is_fedramp";
                  ]
            | _ -> false
          in
          match
            ( J.get_string "chatgpt_user_id" j,
              J.get_string "chatgpt_account_id" j,
              J.get_string "chatgpt_plan_type" j,
              J.get_bool "chatgpt_account_is_fedramp" j )
          with
          | Some user_id, Some account_id, Some plan, Some fedramp
            when (not duplicated_known)
                 && (match J.get "email" j with
                     | None | Some J.Null | Some (J.Str _) -> true
                     | Some _ -> false) ->
              Ok
                {
                  pat_access_token = access_token;
                  pat_email = J.get_string "email" j;
                  pat_chatgpt_user_id = user_id;
                  pat_chatgpt_account_id = account_id;
                  pat_chatgpt_plan_type = plan;
                  pat_chatgpt_account_is_fedramp = fedramp;
                }
          | _ ->
              Error
                "failed to decode personal access token metadata: missing \
                 required fields"))

(* ---------- agent_identity.rs / storage.rs record ---------- *)

let agent_identity_authapi_base_url_env_var =
  "CODEX_AGENT_IDENTITY_AUTHAPI_BASE_URL"

let agent_identity_jwks_base_url_env_var = "CODEX_AGENT_IDENTITY_JWKS_BASE_URL"

type agent_identity_storage =
  | Jwt of string
  | Record of agent_identity_record

let agent_identity_has_auth_material = function
  | Jwt jwt -> String.trim jwt <> ""
  | Record r ->
      String.trim r.agent_runtime_id <> ""
      && String.trim r.agent_private_key <> ""

let agent_identity_record_to_json r =
  let fields =
    [
      ("agent_runtime_id", J.str r.agent_runtime_id);
      ("agent_private_key", J.str r.agent_private_key);
      ("account_id", J.str r.account_id);
      ("chatgpt_user_id", J.str r.chatgpt_user_id);
      (* email serializes as "" when absent (storage.rs) *)
      ("email", J.str (Option.value r.email ~default:""));
      ("plan_type", J.str r.plan_type);
      ("chatgpt_account_is_fedramp", J.bool r.chatgpt_account_is_fedramp);
    ]
  in
  let fields =
    match r.task_id with
    | Some id -> fields @ [ ("task_id", J.str id) ]
    | None -> fields
  in
  J.obj fields

let agent_identity_record_of_json j =
  match
    ( J.get_string "agent_runtime_id" j,
      J.get_string "agent_private_key" j,
      J.get_string "account_id" j,
      J.get_string "chatgpt_user_id" j,
      J.get_string "plan_type" j )
  with
  | Some rid, Some key, Some account, Some user, Some plan ->
      Some
        {
          agent_runtime_id = rid;
          agent_private_key = key;
          account_id = account;
          chatgpt_user_id = user;
          email =
            (match J.get_string "email" j with
            | Some "" -> None
            | other -> other);
          plan_type = plan;
          chatgpt_account_is_fedramp =
            Option.value (J.get_bool "chatgpt_account_is_fedramp" j)
              ~default:false;
          task_id = J.get_string "task_id" j;
        }
  | _ -> None

(* Agent identity registration/assertion/JWKS: Codex_agent_identity + Codex_crypto25519. *)

(* ---------- workload_identity.rs ---------- *)

let workload_prod_token_url = "https://auth.openai.com/oauth/token"
let workload_staging_token_url = "https://auth.api.openai.org/oauth/token"

type workload_identity_environment = Production | Staging

let workload_token_url = function
  | Production -> workload_prod_token_url
  | Staging -> workload_staging_token_url

(* Env markers (protocol shell_environment). *)
let openai_federation_rule_id_env_var = "OPENAI_FEDERATION_RULE_ID"
let openai_identity_token_file_env_var = "OPENAI_IDENTITY_TOKEN_FILE"
let openai_identity_token_source_env_var = "OPENAI_IDENTITY_TOKEN_SOURCE"
let openai_spiffe_audience_env_var = "OPENAI_SPIFFE_AUDIENCE"
let openai_spiffe_id_env_var = "OPENAI_SPIFFE_ID"

let openai_workload_identity_context_env_var =
  "OPENAI_WORKLOAD_IDENTITY_CONTEXT"

let spiffe_endpoint_socket_env_var = "SPIFFE_ENDPOINT_SOCKET"

let workload_identity_markers =
  [
    openai_federation_rule_id_env_var;
    openai_identity_token_file_env_var;
    openai_identity_token_source_env_var;
    openai_workload_identity_context_env_var;
  ]

(* An ambient SPIFFE socket alone does not select the mode. *)
let is_workload_identity_selected ?(getenv = Sys.getenv_opt) () =
  List.exists
    (fun name ->
      match getenv name with Some v -> String.trim v <> "" | None -> false)
    workload_identity_markers

type workload_identity_session_error =
  | Conflicting_configuration
  | Registry_unavailable
  | Invalid_configuration of string

let workload_identity_session_error_to_string = function
  | Conflicting_configuration ->
      "a different workload identity configuration is already active in \
       this process"
  | Registry_unavailable ->
      "the workload identity process-session registry is unavailable"
  | Invalid_configuration msg -> msg

(* SPIFFE assertion fetch + token exchange: Codex_workload_identity. *)

(* ---------- credential_export.rs + external_bearer.rs ---------- *)

let max_credential_output_bytes = 64 * 1024

(* Run a command directly (no shell), stdin null, stderr
   discarded, stdout bounded, timeout kills. Error wording
   verbatim from credential_export.rs. *)
let run_command_bounded ~provider ~command ~args ~timeout_ms =
  let stdin_r, stdin_w = Unix.pipe () in
  let stdout_r, stdout_w = Unix.pipe () in
  let devnull =
    Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0
  in
  List.iter Unix.set_close_on_exec [ stdin_w; stdout_r ];
  let spawn_result =
    try
      Ok
        (Unix.create_process_env command
           (Array.of_list (command :: args))
           (Unix.environment ()) stdin_r stdout_w devnull)
    with Unix.Unix_error (e, _, _) -> Error e
  in
  Unix.close stdin_r;
  Unix.close stdin_w;
  Unix.close stdout_w;
  Unix.close devnull;
  match spawn_result with
  | Error e ->
      Unix.close stdout_r;
      Error
        (Printf.sprintf
           "failed to run %s credential export command `%s`: %s" provider
           command (Unix.error_message e))
  | Ok pid ->
      Unix.set_nonblock stdout_r;
      let buf = Buffer.create 4096 in
      let deadline =
        Unix.gettimeofday () +. (Int64.to_float timeout_ms /. 1000.0)
      in
      let rec loop () =
        if Buffer.length buf > max_credential_output_bytes then `Too_large
        else
          let remaining = deadline -. Unix.gettimeofday () in
          if remaining <= 0.0 then `Timeout
          else
            match Unix.select [ stdout_r ] [] [] remaining with
            | [], _, _ -> `Timeout
            | _ :: _, _, _ -> (
                let chunk = Bytes.create 8192 in
                match Unix.read stdout_r chunk 0 (Bytes.length chunk) with
                | 0 -> `Eof
                | n ->
                    Buffer.add_subbytes buf chunk 0 n;
                    loop ()
                | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> loop ())
      in
      let outcome = loop () in
      Unix.close stdout_r;
      (match outcome with
      | `Timeout | `Too_large -> (
          try Unix.kill pid Sys.sigkill with Unix.Unix_error _ -> ())
      | `Eof -> ());
      let _, status = Unix.waitpid [] pid in
      (match outcome with
      | `Timeout ->
          Error
            (Printf.sprintf
               "%s credential export command timed out after %Ld ms"
               provider timeout_ms)
      | `Too_large ->
          Error
            (Printf.sprintf "%s credential export output exceeds 64 KiB"
               provider)
      | `Eof -> (
          match status with
          | Unix.WEXITED 0 -> Ok (Buffer.contents buf)
          | Unix.WEXITED code ->
              Error
                (Printf.sprintf
                   "%s credential export command exited with exit status: %d"
                   provider code)
          | Unix.WSIGNALED sig_ ->
              (* Rust ExitStatus Display: "signal: N (SIGNAME)" *)
              let name =
                match sig_ with
                | 1 -> " (SIGHUP)"
                | 2 -> " (SIGINT)"
                | 6 -> " (SIGABRT)"
                | 9 -> " (SIGKILL)"
                | 11 -> " (SIGSEGV)"
                | 13 -> " (SIGPIPE)"
                | 15 -> " (SIGTERM)"
                | _ -> ""
              in
              Error
                (Printf.sprintf
                   "%s credential export command exited with signal: %d%s"
                   provider sig_ name)
          | Unix.WSTOPPED _ ->
              Error
                (Printf.sprintf "%s credential export command stopped"
                   provider)))

let run_credential_export ~provider
    (cfg : Codex_provider_info.credential_export_config) =
  match
    Codex_provider_info.validate_credential_export "credential_export" cfg
  with
  | Error msg -> Error msg
  | Ok () ->
      run_command_bounded ~provider ~command:cfg.command ~args:cfg.args
        ~timeout_ms:cfg.timeout_ms

(* ---------- external_bearer.rs ---------- *)

(* resolve_provider_auth_program: absolute as-is; a relative
   path with more than one component joins cwd; a bare name
   resolves via PATH at exec. *)
let resolve_provider_auth_program ~command ~cwd =
  if String.length command > 0 && command.[0] = '/' then command
  else
    (* Path::components: empty and interior "." components are
       normalized away, a leading "./" keeps its CurDir, ".."
       is kept; more than one component joins cwd. *)
    let parts = String.split_on_char '/' command in
    let components =
      List.filteri
        (fun i part -> part <> "" && (part <> "." || i = 0))
        parts
    in
    if List.length components > 1 then Filename.concat cwd command
    else command

let valid_utf8 s =
  let n = String.length s in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code s.[i] in
      let len, min_cp =
        if c < 0x80 then (1, 0)
        else if c >= 0xC2 && c <= 0xDF then (2, 0x80)
        else if c >= 0xE0 && c <= 0xEF then (3, 0x800)
        else if c >= 0xF0 && c <= 0xF4 then (4, 0x10000)
        else (0, 0)
      in
      if len = 0 || i + len > n then false
      else if len = 1 then go (i + 1)
      else
        let cp = ref (c land (0x7F lsr len)) in
        let ok = ref true in
        for k = 1 to len - 1 do
          let cc = Char.code s.[i + k] in
          if cc land 0xC0 <> 0x80 then ok := false
          else cp := (!cp lsl 6) lor (cc land 0x3F)
        done;
        !ok && !cp >= min_cp && !cp <= 0x10FFFF
        && not (!cp >= 0xD800 && !cp <= 0xDFFF)
        && go (i + len)
  in
  go 0

(* run_provider_auth_command (external_bearer.rs): direct exec
   in config.cwd with the supplied env layered over the
   inherited environment, stdin/stderr null, stdout captured
   unbounded (upstream wait_with_output), timeout kills.
   Error wording verbatim; the token is stdout trimmed. *)
let run_provider_auth_command_with_env ~env config =
  let open Codex_provider_info in
  let cwd = Option.value config.auth_cwd ~default:(Sys.getcwd ()) in
  let program = resolve_provider_auth_program ~command:config.auth_command ~cwd in
  let timeout_ms = provider_auth_timeout_ms config in
  let environment =
    let inherited = Unix.environment () in
    let overridden =
      Array.to_list inherited
      |> List.filter (fun kv ->
             match String.index_opt kv '=' with
             | Some i ->
                 not (List.mem_assoc (String.sub kv 0 i) env)
             | None -> true)
    in
    Array.of_list
      (overridden @ List.map (fun (k, v) -> k ^ "=" ^ v) env)
  in
  let stdout_r, stdout_w = Unix.pipe () in
  Unix.set_close_on_exec stdout_r;
  let spawn_result =
    try
      match Unix.fork () with
      | 0 -> (
          try
            Unix.chdir cwd;
            let devnull = Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0 in
            Unix.dup2 devnull Unix.stdin;
            Unix.dup2 stdout_w Unix.stdout;
            Unix.dup2 devnull Unix.stderr;
            Unix.close stdout_r;
            Unix.close stdout_w;
            Unix.execvpe program
              (Array.of_list (program :: config.auth_args))
              environment
          with _ -> Unix._exit 127)
      | pid -> Ok pid
    with Unix.Unix_error (e, _, _) -> Error e
  in
  Unix.close stdout_w;
  match spawn_result with
  | Error e ->
      Unix.close stdout_r;
      Error
        (Printf.sprintf "provider auth command `%s` failed to start: %s"
           config.auth_command (Unix.error_message e))
  | Ok pid ->
      Unix.set_nonblock stdout_r;
      let buf = Buffer.create 4096 in
      let deadline =
        Unix.gettimeofday () +. (Int64.to_float timeout_ms /. 1000.0)
      in
      let rec loop () =
        let remaining = deadline -. Unix.gettimeofday () in
        if remaining <= 0.0 then `Timeout
        else
          match Unix.select [ stdout_r ] [] [] remaining with
          | [], _, _ -> `Timeout
          | _ :: _, _, _ -> (
              let chunk = Bytes.create 8192 in
              match Unix.read stdout_r chunk 0 (Bytes.length chunk) with
              | 0 -> `Eof
              | n ->
                  Buffer.add_subbytes buf chunk 0 n;
                  loop ()
              | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> loop ())
      in
      let outcome = loop () in
      Unix.close stdout_r;
      (match outcome with
      | `Timeout -> (
          try Unix.kill pid Sys.sigkill with Unix.Unix_error _ -> ())
      | `Eof -> ());
      let _, status = Unix.waitpid [] pid in
      (match outcome with
      | `Timeout ->
          Error
            (Printf.sprintf
               "provider auth command `%s` timed out after %Ld ms"
               config.auth_command timeout_ms)
      | `Eof -> (
          match status with
          | Unix.WEXITED 0 ->
              let stdout = Buffer.contents buf in
              if not (valid_utf8 stdout) then
                Error
                  (Printf.sprintf
                     "provider auth command `%s` wrote non-UTF-8 data to \
                      stdout"
                     config.auth_command)
              else
                let token = unicode_trim stdout in
                if token = "" then
                  Error
                    (Printf.sprintf
                       "provider auth command `%s` produced an empty token"
                       config.auth_command)
                else Ok token
          | Unix.WEXITED code ->
              Error
                (Printf.sprintf
                   "provider auth command `%s` exited with status exit \
                    status: %d"
                   config.auth_command code)
          | Unix.WSIGNALED sig_ ->
              Error
                (Printf.sprintf
                   "provider auth command `%s` exited with status signal: %d"
                   config.auth_command sig_)
          | Unix.WSTOPPED _ ->
              Error
                (Printf.sprintf
                   "provider auth command `%s` exited with status stopped"
                   config.auth_command)))

let run_provider_auth_command config =
  run_provider_auth_command_with_env ~env:[] config

(* BearerTokenRefresher: cache honours refresh_interval
   (default 300s; 0 = never proactively refresh). A cache miss
   holds across the command upstream (no duplicate refreshes);
   fetched_at stamps when the command completes. Refresh does
   NOT clear the cache first: a failed refresh keeps the old
   token cached. *)
type bearer_token_refresher = {
  config : Codex_provider_info.model_provider_auth_info;
  env : (string * string) list;
  mutable cached : (string * float) option;
}

let bearer_refresher_create ?(env = []) config = { config; env; cached = None }

let bearer_refresher_resolve r =
  let now = Unix.gettimeofday () in
  match r.cached with
  | Some (token, fetched_at)
    when (match
            Codex_provider_info.provider_auth_refresh_interval_ms r.config
          with
         | Some interval_ms ->
             now -. fetched_at < Int64.to_float interval_ms /. 1000.0
         | None -> true) ->
      Ok token
  | _ -> (
      match run_provider_auth_command_with_env ~env:r.env r.config with
      | Ok token ->
          r.cached <- Some (token, Unix.gettimeofday ());
          Ok token
      | Error e -> Error e)

let bearer_refresher_refresh r =
  match run_provider_auth_command_with_env ~env:r.env r.config with
  | Ok token ->
      r.cached <- Some (token, Unix.gettimeofday ());
      Ok token
  | Error e -> Error e

(* ExternalAuth resolve/refresh yield CodexAuth::from_api_key. *)
let bearer_refresher_resolve_auth r =
  Result.map (fun token -> api_key_auth_of_key token) (bearer_refresher_resolve r)

let bearer_refresher_refresh_auth r =
  Result.map (fun token -> api_key_auth_of_key token) (bearer_refresher_refresh r)

(* ---------- revoke.rs ---------- *)

let revoke_http_timeout_seconds = 10

type revoke_token_kind = Access_token | Refresh_token

let revoke_token_kind_hint = function
  | Access_token -> "access_token"
  | Refresh_token -> "refresh_token"

let revocable_token (auth : A.auth_dot_json) =
  let mode =
    match auth.auth_mode with
    | Some m -> m
    | None -> if auth.openai_api_key <> None then A.Api_key else A.Chatgpt
  in
  if mode <> A.Chatgpt then None
  else
    match auth.tokens with
    | None -> None
    | Some tokens ->
        if tokens.refresh_token <> "" then
          Some (tokens.refresh_token, Refresh_token)
        else if tokens.access_token <> "" then
          Some (tokens.access_token, Access_token)
        else None

let revoke_request_json ~token ~kind =
  let fields =
    [
      ("token", J.str token);
      ("token_type_hint", J.str (revoke_token_kind_hint kind));
    ]
  in
  let fields =
    match kind with
    | Refresh_token -> fields @ [ ("client_id", J.str (A.oauth_client_id ())) ]
    | Access_token -> fields
  in
  J.obj fields

(* revoke.rs: the override is used verbatim (no trim); without
   it, a refresh-token override derives /oauth/revoke on the
   same origin with the query cleared. *)
let derive_revoke_token_endpoint refresh_endpoint =
  match String.index_opt refresh_endpoint ':' with
  | None -> None
  | Some colon ->
      let rest =
        String.sub refresh_endpoint (colon + 1)
          (String.length refresh_endpoint - colon - 1)
      in
      if String.length rest < 2 || String.sub rest 0 2 <> "//" then None
      else
        let authority_and_path = String.sub rest 2 (String.length rest - 2) in
        let rec find i =
          if i >= String.length authority_and_path then
            (authority_and_path, "")
          else
            match authority_and_path.[i] with
            | '/' | '?' | '#' ->
                ( String.sub authority_and_path 0 i,
                  String.sub authority_and_path i
                    (String.length authority_and_path - i) )
            | _ -> find (i + 1)
        in
        let authority, suffix = find 0 in
        if authority = "" then None
        else
          let fragment =
            match String.index_opt suffix '#' with
            | Some i -> String.sub suffix i (String.length suffix - i)
            | None -> ""
          in
          (* Url::parse normalization: scheme and host are
             lowercased and a default port is dropped *)
          let scheme =
            String.lowercase_ascii (String.sub refresh_endpoint 0 colon)
          in
          let authority =
            let userinfo, hostport =
              match String.rindex_opt authority '@' with
              | Some i ->
                  ( String.sub authority 0 (i + 1),
                    String.sub authority (i + 1)
                      (String.length authority - i - 1) )
              | None -> ("", authority)
            in
            let host, port =
              if String.length hostport > 0 && hostport.[0] = '[' then
                match String.index_opt hostport ']' with
                | Some j ->
                    let rest =
                      String.sub hostport (j + 1)
                        (String.length hostport - j - 1)
                    in
                    ( String.sub hostport 0 (j + 1),
                      if
                        String.length rest > 1 && rest.[0] = ':'
                      then
                        Some
                          (String.sub rest 1 (String.length rest - 1))
                      else None )
                | None -> (hostport, None)
              else
                match String.rindex_opt hostport ':' with
                | Some j ->
                    ( String.sub hostport 0 j,
                      Some
                        (String.sub hostport (j + 1)
                           (String.length hostport - j - 1)) )
                | None -> (hostport, None)
            in
            let default_port =
              match scheme with "http" -> Some "80" | "https" -> Some "443" | _ -> None
            in
            userinfo ^ String.lowercase_ascii host
            ^
            match port with
            | Some p when Some p <> default_port -> ":" ^ p
            | _ -> ""
          in
          Some (scheme ^ "://" ^ authority ^ "/oauth/revoke" ^ fragment)

let revoke_token_endpoint () =
  match Sys.getenv_opt A.revoke_token_url_override_env_var with
  | Some endpoint -> endpoint
  | None -> (
      match Sys.getenv_opt A.refresh_token_url_override_env_var with
      | Some refresh_endpoint -> (
          match derive_revoke_token_endpoint refresh_endpoint with
          | Some endpoint -> endpoint
          | None -> A.revoke_token_url)
      | None -> A.revoke_token_url)

(* ---------- storage policy dispatch ---------- *)

(* EphemeralAuthStorage: global map keyed by compute_store_key,
   so independent homes never share external tokens. *)
let ephemeral_auth_store : (string, A.auth_dot_json) Hashtbl.t =
  Hashtbl.create 16

(* save_auth: mode dispatch. Keyring/Auto use the Direct backend
   (service "Codex Auth", account compute_store_key); Auto falls
   back to file when the keyring is unavailable; a successful
   keyring write removes the fallback file (storage.rs). *)
let save_auth ~codex_home ~mode auth =
  match mode with
  | Ephemeral ->
      Hashtbl.replace ephemeral_auth_store
        (Codex_keyring.compute_store_key codex_home)
        auth;
      Ok ()
  | File -> A.save_auth_file codex_home auth
  | Keyring | Auto -> (
      let account = Codex_keyring.compute_store_key codex_home in
      let serialized = J.to_string (A.auth_dot_json_to_json auth) in
      match
        Codex_keyring.Secret_service_store.save
          ~service:Codex_keyring.keyring_service ~account ~value:serialized
      with
      | Ok () ->
          ignore (A.logout_file codex_home);
          Ok ()
      | Error e ->
          if mode = Auto then A.save_auth_file codex_home auth
          else
            Error
              (Printf.sprintf "failed to write OAuth tokens to keyring: %s"
                 (Codex_keyring.credential_store_error_to_string e)))

let load_auth ~codex_home ~mode =
  match mode with
  | Ephemeral ->
      Ok
        (Hashtbl.find_opt ephemeral_auth_store
           (Codex_keyring.compute_store_key codex_home))
  | File -> A.load_auth_file codex_home
  | Keyring | Auto -> (
      let account = Codex_keyring.compute_store_key codex_home in
      match
        Codex_keyring.Secret_service_store.load
          ~service:Codex_keyring.keyring_service ~account
      with
      | Ok (Some serialized) -> (
          (* Auto load_active falls back to file on any keyring
             error, deserialize included *)
          let parsed =
            match J.of_string serialized with
            | Ok j -> (
                match A.auth_dot_json_of_json j with
                | Ok a -> Ok (Some a)
                | Error e ->
                    Error
                      ("failed to deserialize CLI auth from keyring: " ^ e))
            | Error e ->
                Error ("failed to deserialize CLI auth from keyring: " ^ e)
          in
          match parsed with
          | Error _ when mode = Auto -> A.load_auth_file codex_home
          | result -> result)
      | Ok None ->
          if mode = Auto then A.load_auth_file codex_home else Ok None
      | Error e ->
          if mode = Auto then A.load_auth_file codex_home
          else
            Error
              (Printf.sprintf "failed to load CLI auth from keyring: %s"
                 (Codex_keyring.credential_store_error_to_string e)))

let delete_auth_for_logout ~codex_home ~mode =
  match mode with
  | Ephemeral ->
      let key = Codex_keyring.compute_store_key codex_home in
      let existed = Hashtbl.mem ephemeral_auth_store key in
      Hashtbl.remove ephemeral_auth_store key;
      Ok existed
  | File -> A.logout_file codex_home
  | Keyring | Auto ->
      let account = Codex_keyring.compute_store_key codex_home in
      (* keyring delete errors propagate with context; the
         fallback file is only removed after it succeeds *)
      match
        Codex_keyring.Secret_service_store.delete
          ~service:Codex_keyring.keyring_service ~account
      with
      | Error e ->
          Error
            (Printf.sprintf "failed to delete auth from keyring: %s"
               (Codex_keyring.credential_store_error_to_string e))
      | Ok keyring_removed -> (
          match A.logout_file codex_home with
          | Ok file_removed -> Ok (keyring_removed || file_removed)
          | Error e -> Error e)

(* login_with_bedrock_* (bedrock_api_key.rs/bedrock_access_keys.rs):
   writes auth containing only that credential. *)
let login_with_bedrock_api_key ~codex_home ~mode ~api_key ~region =
  save_auth ~codex_home ~mode
    {
      A.empty_auth with
      auth_mode = Some A.Bedrock_api_key;
      bedrock_api_key = Some { A.api_key; region };
    }

let login_with_bedrock_access_keys ~codex_home ~mode ~access_key_id
    ~secret_access_key ~session_token =
  save_auth ~codex_home ~mode
    {
      A.empty_auth with
      auth_mode = Some A.Bedrock_access_keys;
      bedrock_access_keys =
        Some { A.access_key_id; secret_access_key; session_token };
    }

let login_with_personal_access_token ~codex_home ~mode ~token =
  save_auth ~codex_home ~mode
    {
      A.empty_auth with
      auth_mode = Some A.Personal_access_token;
      personal_access_token = Some token;
    }

(* ---------- callback_params.rs / device_login.rs ---------- *)

let life_sciences_oauth_state_suffix =
  ".onboarding_entrypoint=life_sciences"

type login_onboarding_entrypoint = Life_sciences

type login_callback_result = {
  onboarding_entrypoint : login_onboarding_entrypoint option;
}

(* terminal-detection is_ssh_session: presence, even empty. *)
let is_ssh_session ?(getenv = Sys.getenv_opt) () =
  getenv "SSH_TTY" <> None || getenv "SSH_CONNECTION" <> None

(* prefer_device_login: SSH session, or Linux without a display,
   or no browser available (spawn_blocking failure counts as
   unavailable upstream). *)
let prefer_device_login ?(getenv = Sys.getenv_opt) ?is_ssh
    ?(browser_available = true) () =
  let is_ssh =
    match is_ssh with Some v -> v | None -> is_ssh_session ~getenv ()
  in
  if is_ssh then true
  else
    let has_display =
      List.exists
        (fun name ->
          match getenv name with Some v -> v <> "" | None -> false)
        [ "DISPLAY"; "WAYLAND_DISPLAY" ]
    in
    if not has_display then true else not browser_available

(* ---------- auth_env_telemetry.rs ---------- *)

type auth_env_telemetry = {
  openai_api_key_env_present : bool;
  codex_api_key_env_present : bool;
  codex_api_key_env_enabled : bool;
  provider_env_key_name : string option;
  provider_env_key_present : bool option;
  refresh_token_url_override_present : bool;
}

(* collect_auth_env_telemetry: the provider env-key name is
   bucketed to "configured" (never the raw name), and
   codex_api_key_env_enabled is the caller's flag, not env
   presence. env_var_present trims; a non-Unicode value counts
   as present upstream (not representable via Sys.getenv). *)
let collect_auth_env_telemetry ?(getenv = Sys.getenv_opt) ~provider_env_key
    ?(codex_api_key_env_enabled = false) () =
  let present name =
    match getenv name with Some v -> String.trim v <> "" | None -> false
  in
  {
    openai_api_key_env_present = present A.openai_api_key_env_var;
    codex_api_key_env_present = present A.codex_api_key_env_var;
    codex_api_key_env_enabled;
    provider_env_key_name =
      Option.map (fun _ -> "configured") provider_env_key;
    provider_env_key_present = Option.map present provider_env_key;
    refresh_token_url_override_present =
      present A.refresh_token_url_override_env_var;
  }

(* ---------- change_state.rs ---------- *)

type auth_change_state = {
  generation : int64;
  owner_generation : int64;
  source_generation : int64;
  login_generation : int64;
}

type request_auth_change = Current | Stale_owner | Changed

let compare_for_request state ~expected_owner ~prepared =
  if state.owner_generation <> expected_owner then Stale_owner
  else if state.generation <> prepared.generation then Changed
  else Current

(* ---------- account_grant.rs / saved accounts ---------- *)

type saved_account = {
  id : string;
  user_id : string option;
  email : string option;
  workspace_id : string option;
  active : bool;
}

(* Saved-session document/workspace switching: Codex_saved_accounts. *)

(* ---------- auth/util.rs ---------- *)

(* try_parse_error_message: error.message when present and a
   string, "Unknown error" for empty text, else the raw text. *)
let try_parse_error_message text =
  let from_json =
    match J.of_string text with
    | Ok j -> (
        match J.get "error" j with
        | Some error -> J.get_string "message" error
        | None -> None)
    | Error _ -> None
  in
  match from_json with
  | Some message -> message
  | None -> if text = "" then "Unknown error" else text

(* ---------- auth/source.rs ---------- *)

(* same_source / has_session_claim: compare actor credential
   sources for local runtime reuse. OAuth session claims are
   continuity hints only. *)
type oauth_source = {
  iss : string;
  session_id : string;
  sub : string option;
  client_id : string option;
  azp : string option;
  identity : (string * J.t) list;
}

let oauth_identity_keys =
  [
    "user_id";
    "chatgpt_user_id";
    "chatgpt_account_id";
    "chatgpt_account_user_id";
    "chatgpt_backing_organization_id";
    "wif_identity_provider_id";
    "wif_federation_rule_id";
    "wif_tenant_id";
    "wif_external_issuer";
    "wif_principal_kind";
    "wif_product";
    "wif_runtime_authorization_version";
    "wif_provider_revision";
    "wif_mapping_revision";
  ]

let parse_oauth_source token =
  if List.length (String.split_on_char '.' token) <> 3 then None
  else
    match A.decode_jwt_payload token with
    | Error _ -> None
    | Ok claims -> (
        match (J.get_string "iss" claims, J.get_string "session_id" claims) with
        | Some iss, Some session_id
          when (not (unicode_trim_is_empty iss))
               && not (unicode_trim_is_empty session_id) ->
            let identity =
              match J.get "https://api.openai.com/auth" claims with
              | Some (J.Obj fields) ->
                  List.filter_map
                    (fun key ->
                      (* Option fields: explicit null is None,
                         identical to a missing field upstream. *)
                      match List.assoc_opt key fields with
                      | Some J.Null | None -> None
                      | Some v -> Some (key, v))
                    oauth_identity_keys
              | _ -> []
            in
            let strict_typed =
              let opt_string_ok name =
                match J.get name claims with
                | None | Some J.Null | Some (J.Str _) -> true
                | Some _ -> false
              in
              let identity_ok =
                match J.get "https://api.openai.com/auth" claims with
                | None -> true
                | Some (J.Obj fields) ->
                    List.for_all
                      (fun key ->
                        let occ =
                          List.filter (fun (k, _) -> k = key) fields
                        in
                        match occ with
                        | [] | [ (_, J.Null) ] -> true
                        | [ (_, J.Str _) ] ->
                            key <> "wif_runtime_authorization_version"
                        | [ (_, J.Num raw) ] ->
                            key = "wif_runtime_authorization_version"
                            && raw <> ""
                            && String.for_all
                                 (fun c -> c >= '0' && c <= '9')
                                 raw
                            && (match Int64.of_string_opt raw with
                               | Some v -> v <= 4294967295L
                               | None -> false)
                        | _ -> false)
                      oauth_identity_keys
                | Some _ -> false
              in
              let duplicate_known =
                match claims with
                | J.Obj fields ->
                    List.exists
                      (fun name ->
                        List.length
                          (List.filter (fun (k, _) -> k = name) fields)
                        > 1)
                      [
                        "iss"; "session_id"; "sub"; "client_id"; "azp";
                        "https://api.openai.com/auth";
                      ]
                | _ -> true
              in
              opt_string_ok "sub" && opt_string_ok "client_id"
              && opt_string_ok "azp" && identity_ok
              && not duplicate_known
            in
            if not strict_typed then None
            else
            Some
              {
                iss;
                session_id;
                sub = J.get_string "sub" claims;
                client_id = J.get_string "client_id" claims;
                azp = J.get_string "azp" claims;
                identity;
              }
        | _ -> None)

let has_session_claim token = parse_oauth_source token <> None

let codex_auth_get_token = function
  | Api_key_auth auth -> Ok auth.api_key
  | Chatgpt_auth tokens | Chatgpt_auth_tokens_auth tokens ->
      Ok tokens.A.access_token
  | Agent_identity_auth _ ->
      Error "agent identity auth does not expose a bearer token"
  | Headers_auth _ -> Error "header auth does not expose a bearer token"
  | Personal_access_token_auth pat -> Ok pat.pat_access_token
  | Bedrock_api_key_auth _ | Bedrock_access_keys_auth _ ->
      Error "Bedrock API key auth does not expose a Codex bearer token"

let codex_auth_account_id = function
  | Headers_auth headers ->
      List.find_map
        (fun (k, v) ->
          if String.lowercase_ascii k = "chatgpt-account-id" then Some v
          else None)
        headers
      |> (function
          | Some id when id <> "" && String.trim id = id -> Some id
          | _ -> None)
  | Agent_identity_auth record -> Some record.account_id
  | Personal_access_token_auth pat -> Some pat.pat_chatgpt_account_id
  (* get_account_id: token-backed auth exposes only the
     selected account_id; the retained ID token may still
     describe the previous workspace. *)
  | Chatgpt_auth tokens | Chatgpt_auth_tokens_auth tokens -> tokens.A.account_id
  | Api_key_auth _ | Bedrock_api_key_auth _ | Bedrock_access_keys_auth _ ->
      None

let codex_auth_chatgpt_user_id = function
  | Headers_auth _ -> None
  | Agent_identity_auth record -> Some record.chatgpt_user_id
  | Personal_access_token_auth pat -> Some pat.pat_chatgpt_user_id
  | Chatgpt_auth tokens | Chatgpt_auth_tokens_auth tokens ->
      tokens.A.id_token.A.chatgpt_user_id
  | Api_key_auth _ | Bedrock_api_key_auth _ | Bedrock_access_keys_auth _ ->
      None

let api_workload_identity = function
  | Api_key_auth auth -> auth.workload_identity
  | _ -> None
let same_source previous current =
  match (previous, current) with
  | Some previous, Some current ->
      if
        codex_auth_mode previous <> codex_auth_mode current
        || codex_auth_account_id previous <> codex_auth_account_id current
        || codex_auth_chatgpt_user_id previous
           <> codex_auth_chatgpt_user_id current
      then false
      else if api_workload_identity previous <> api_workload_identity current
      then false
      else
        (match (previous, current) with
        | Agent_identity_auth a, Agent_identity_auth b -> a = b
        | _ -> (
            match (codex_auth_get_token previous, codex_auth_get_token current)
            with
            | Ok previous_token, Ok current_token ->
                if previous_token = current_token then true
                else if
                  api_workload_identity previous = None
                  && not
                       (match previous with
                       | Chatgpt_auth _ | Chatgpt_auth_tokens_auth _ -> true
                       | _ -> false)
                then false
                else
                  (match
                     ( parse_oauth_source previous_token,
                       parse_oauth_source current_token )
                   with
                  | Some a, Some b -> a = b
                  | _ -> false)
            | _ -> false))
  | _ -> false

(* ---------- agent_identity.rs bootstrap (login) ---------- *)

(* agent_identity_endpoint_override: trim, strip trailing
   slashes, empty is absent. *)
let agent_identity_endpoint_override ?(getenv = Sys.getenv_opt) name =
  match getenv name with
  | Some v ->
      let v = Codex_retry.trim_end_slashes (unicode_trim v) in
      if v = "" then None else Some v
  | None -> None

let agent_identity_jwks_base_url_matches ~chatgpt_base_url ~jwks_base_url =
  Codex_retry.trim_end_slashes (unicode_trim chatgpt_base_url) = jwks_base_url

(* agent_identity_authapi_base_url: an explicit override wins for
   a known environment; for an unknown environment it is only
   accepted when the JWKS override exactly matches the ChatGPT
   base URL (trimmed, no trailing slash). *)
let agent_identity_authapi_base_url ?(getenv = Sys.getenv_opt)
    ~chatgpt_base_url () =
  let environment =
    match chatgpt_base_url with
    | Some url -> Codex_agent_identity.environment_of_chatgpt_base_url url
    | None -> Ok Codex_agent_identity.Production
  in
  let authapi_override =
    agent_identity_endpoint_override ~getenv
      agent_identity_authapi_base_url_env_var
  in
  let jwks_override =
    agent_identity_endpoint_override ~getenv
      agent_identity_jwks_base_url_env_var
  in
  match (environment, authapi_override) with
  | Ok _, Some base_url -> Ok base_url
  | Ok env, None ->
      Ok (Codex_agent_identity.environment_authapi_base_url env)
  | Error _, Some base_url
    when (match (chatgpt_base_url, jwks_override) with
         | Some chatgpt, Some jwks ->
             agent_identity_jwks_base_url_matches ~chatgpt_base_url:chatgpt
               ~jwks_base_url:jwks
         | _ -> false) ->
      Ok base_url
  | Error e, _ -> Error e

let require_agent_identity_authapi_base_url = function
  | Some url -> Ok url
  | None ->
      Error
        "Agent Identity only supports production and staging ChatGPT \
         environments"

(* verified_record_from_jwt JWKS base selection: override is
   used as-is when it matches the ChatGPT base; a mismatched
   override still wins but the environment must be known. *)
let agent_identity_jwks_base_url ?(getenv = Sys.getenv_opt)
    ~chatgpt_base_url () =
  match
    agent_identity_endpoint_override ~getenv
      agent_identity_jwks_base_url_env_var
  with
  | Some base_url ->
      if
        agent_identity_jwks_base_url_matches ~chatgpt_base_url
          ~jwks_base_url:base_url
      then Ok base_url
      else
        (match
           Codex_agent_identity.environment_of_chatgpt_base_url
             chatgpt_base_url
         with
        | Ok _ -> Ok base_url
        | Error e -> Error e)
  | None -> Ok chatgpt_base_url

type agent_identity_bootstrap_error = {
  bootstrap_message : string;
  retryable_registration : bool;
}

let retryable_registration_error message =
  {
    bootstrap_message =
      "retryable agent identity registration failure: " ^ message;
    retryable_registration = true;
  }

let plain_bootstrap_error message =
  { bootstrap_message = message; retryable_registration = false }

(* classify_bootstrap_error: retryable failures become
   BootstrapUnavailable after MAX attempts during [operation]. *)
let classify_bootstrap_error ~operation error =
  if error.retryable_registration then
    {
      bootstrap_message =
        Printf.sprintf
          "agent identity bootstrap unavailable after %d attempts during \
           %s: %s"
          max_agent_identity_bootstrap_attempts operation
          error.bootstrap_message;
      retryable_registration = false;
    }
  else error

(* retry_registration: up to MAX attempts, retrying only
   retryable registration failures. *)
let retry_registration operation =
  let rec go attempt =
    match operation () with
    | Ok _ as ok -> ok
    | Error error
      when attempt < max_agent_identity_bootstrap_attempts
           && error.retryable_registration ->
        go (attempt + 1)
    | Error _ as err -> err
  in
  go 1

let record_needs_task_registration (record : agent_identity_record) =
  match record.task_id with
  | None -> true
  | Some task_id -> unicode_trim_is_empty task_id

(* record_matches_managed_chatgpt_binding: account + user match
   and the stored private key parses (public key derivation). *)
let record_matches_managed_chatgpt_binding (record : agent_identity_record)
    ~account_id ~chatgpt_user_id =
  record.account_id = account_id
  && record.chatgpt_user_id = chatgpt_user_id
  &&
  match
    Codex_agent_identity.seed_of_pkcs8_base64 record.agent_private_key
  with
  | Ok _ -> true
  | Error _ -> false

(* load_with_cached (PAT): a cached PAT with the same token is
   reused without a whoami request. *)
let pat_load_with_cached ~cached ~access_token load =
  match cached with
  | Some pat when pat.pat_access_token = access_token -> Ok pat
  | _ -> load ()

(* PersonalAccessTokenAuth Debug: access_token redacted,
   metadata derived Debug. *)
let pat_metadata_debug pat =
  let email =
    match pat.pat_email with
    | None -> "None"
    | Some email -> Printf.sprintf "Some(%S)" email
  in
  Printf.sprintf
    "PersonalAccessTokenMetadata { email: %s, chatgpt_user_id: %S, \
     chatgpt_account_id: %S, chatgpt_plan_type: %S, \
     chatgpt_account_is_fedramp: %b }"
    email pat.pat_chatgpt_user_id pat.pat_chatgpt_account_id
    pat.pat_chatgpt_plan_type pat.pat_chatgpt_account_is_fedramp

let pat_auth_debug pat =
  Printf.sprintf
    "PersonalAccessTokenAuth { access_token: \"<redacted>\", metadata: %s }"
    (pat_metadata_debug pat)

(* plan_type(): InternalPlanType::from_raw_value then into
   account PlanType (unknown spellings stay Unknown). *)
let pat_plan_type pat = Codex_auth.plan_type_of_raw pat.pat_chatgpt_plan_type

let pat_is_fedramp_account pat = pat.pat_chatgpt_account_is_fedramp

(* AgentIdentityAuthError::bootstrap_unavailable: downcast
   extraction from an io error; modelled as a tagged variant
   so callers can distinguish it from a plain message. *)
type agent_identity_auth_error =
  | Bootstrap_unavailable of {
      bootstrap_operation : string;
      bootstrap_attempts : int;
      bootstrap_error_message : string;
    }

let agent_identity_auth_error_to_string = function
  | Bootstrap_unavailable { bootstrap_operation; bootstrap_attempts; bootstrap_error_message } ->
      Printf.sprintf
        "agent identity bootstrap unavailable after %d attempts during %s: %s"
        bootstrap_attempts bootstrap_operation bootstrap_error_message

let bootstrap_unavailable_of_error = function
  | Some (Bootstrap_unavailable _ as error) -> Some error
  | None -> None

(* classify_bootstrap_error, typed: only a retryable
   registration failure becomes BootstrapUnavailable with
   MAX attempts; anything else passes through unchanged. *)
let classify_bootstrap_error_typed ~operation error =
  if error.retryable_registration then
    Error
      (Bootstrap_unavailable
         {
           bootstrap_operation = operation;
           bootstrap_attempts = max_agent_identity_bootstrap_attempts;
           bootstrap_error_message = error.bootstrap_message;
         })
  else Ok error

(* register_managed_chatgpt_agent_identity request shaping:
   capabilities ["responsesapi"], record built from the
   binding with task_id None, then from_record registers the
   task; failures classify under "agent identity
   registration" / "agent task registration" respectively. *)
let managed_registration_capabilities = [ "responsesapi" ]

let managed_registration_operation = "agent identity registration"

let managed_task_registration_operation = "agent task registration"

let record_of_managed_binding ~runtime_id ~private_key ~account_id
    ~chatgpt_user_id ~email ~plan_type ~chatgpt_account_is_fedramp =
  {
    agent_runtime_id = runtime_id;
    agent_private_key = private_key;
    account_id;
    chatgpt_user_id;
    email;
    plan_type;
    chatgpt_account_is_fedramp;
    task_id = None;
  }


(* ---------- account_grant.rs ---------- *)

(* AccountOAuthGrantRevision: SHA-256 over length-prefixed
   (u64 BE) login_owner_id, account_id, chatgpt_user_id,
   provenance issuer/client_id, refresh token; absent = "". *)
let account_oauth_grant_revision (tokens : A.token_data) =
  let provenance = tokens.A.oauth_provenance in
  let values =
    [
      tokens.A.login_owner_id;
      tokens.A.account_id;
      tokens.A.id_token.A.chatgpt_user_id;
      Option.map (fun p -> p.A.issuer) provenance;
      Option.map (fun p -> p.A.client_id) provenance;
      Some tokens.A.refresh_token;
    ]
  in
  let buf = Buffer.create 256 in
  List.iter
    (fun value ->
      let value = Option.value value ~default:"" in
      let len = String.length value in
      for i = 7 downto 0 do
        Buffer.add_char buf (Char.chr ((len lsr (8 * i)) land 0xff))
      done;
      Buffer.add_string buf value)
    values;
  U.sha256 (Buffer.contents buf)

let account_oauth_grant_revision_debug =
  "AccountOAuthGrantRevision { .. }"

let same_account_login (a : A.token_data) (b : A.token_data) =
  a.A.login_owner_id = b.A.login_owner_id
  && a.A.account_id = b.A.account_id
  && a.A.id_token.A.chatgpt_user_id = b.A.id_token.A.chatgpt_user_id

let same_account_grant (a : A.token_data) (b : A.token_data) =
  a.A.oauth_provenance = b.A.oauth_provenance && same_account_login a b

let grant_same_credential ~login_generation_a ~login_generation_b a b =
  login_generation_a = login_generation_b
  && account_oauth_grant_revision a = account_oauth_grant_revision b

(* ---------- change_state.rs same_owner / same_login ---------- *)

let login_owner_id_of_auth = function
  | Some (Chatgpt_auth tokens) | Some (Chatgpt_auth_tokens_auth tokens) ->
      tokens.A.login_owner_id
  | _ -> None

let same_owner previous current =
  match (previous, current) with
  | Some previous, Some current ->
      if codex_auth_mode previous <> codex_auth_mode current then false
      else if api_workload_identity previous <> None then
        api_workload_identity current = api_workload_identity previous
      else
        (match
           ( codex_auth_chatgpt_user_id previous,
             codex_auth_account_id previous )
         with
        | Some user, Some workspace ->
            let current_login = login_owner_id_of_auth (Some current) in
            (current_login = None
            || login_owner_id_of_auth (Some previous) = current_login)
            && (not (unicode_trim_is_empty user))
            && (not (unicode_trim_is_empty workspace))
            && codex_auth_chatgpt_user_id current = Some user
            && codex_auth_account_id current = Some workspace
        | _ -> false)
  | _ -> false

let same_login previous current =
  same_owner previous current
  && login_owner_id_of_auth previous = login_owner_id_of_auth current

(* chatgpt_preference_key identity digest: SHA-256 hex of the
   JSON tuple (api_auth_mode, user, workspace); generation /
   currency gates are the caller's, as upstream. *)
let chatgpt_preference_key_digest ~api_auth_mode ~user ~workspace =
  let identity =
    J.to_string
      (J.arr [ J.str api_auth_mode; J.str user; J.str workspace ])
  in
  let digest = U.sha256 identity in
  let buf = Buffer.create 64 in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    digest;
  Buffer.contents buf

(* ---------- auth_headers.rs / bedrock Debug ---------- *)

let auth_headers_debug = "AuthHeaders { headers: \"<redacted>\" }"

let bedrock_api_key_auth_debug (auth : A.bedrock_api_key_auth) =
  Printf.sprintf "BedrockApiKeyAuth { api_key: \"<redacted>\", region: %S }"
    auth.A.region

let bedrock_access_keys_auth_debug (auth : A.bedrock_access_keys_auth) =
  Printf.sprintf
    "BedrockAccessKeysAuth { access_key_id: \"<redacted>\", \
     secret_access_key: \"<redacted>\", session_token: %s }"
    (match auth.A.session_token with
    | Some _ -> "Some(\"<redacted>\")"
    | None -> "None")

(* ---------- cli/src/login.rs run_login_status / run_logout
   storage effects ---------- *)

(* One-call login status for the root integrator: load stored
   auth (CODEX_API_KEY env is NOT consulted upstream:
   enable_codex_api_key_env=false) and render the exact
   stderr lines + exit code. Workload-identity status is
   config-owned and stays with the caller. *)
let run_login_status ~codex_home ~mode =
  match load_auth ~codex_home ~mode with
  | Ok auth -> A.login_status_of_auth auth
  | Error err ->
      {
        A.lines = [ Printf.sprintf "Error checking login status: %s" err ];
        exit_code = 1;
      }

(* Stored-auth logout: delete from the configured store and
   render the exact stderr line + exit code (always 0 on
   success, logged in or not). Config-server logout, token
   revocation and Bedrock config clearing are caller-owned
   upstream steps around this. *)
let run_logout ~codex_home ~mode =
  match delete_auth_for_logout ~codex_home ~mode with
  | Ok removed ->
      { A.lines = [ A.logout_message removed ]; exit_code = 0 }
  | Error err ->
      {
        A.lines = [ Printf.sprintf "Error logging out: %s" err ];
        exit_code = 1;
      }

(* ---------- manager.rs CodexAuth constructors / accessors ---------- *)

let codex_auth_api_key = function
  | Api_key_auth auth -> Some auth.api_key
  | _ -> None

let codex_auth_is_chatgpt_auth auth =
  A.has_chatgpt_account (codex_auth_mode auth)

(* get_chatgpt_account_user_id: only token-backed auth, only
   when the access token's workspace claim matches the selected
   account; missing/malformed claims never fall back to a user
   id and never break ordinary auth. *)
let codex_auth_chatgpt_account_user_id = function
  | Chatgpt_auth tokens | Chatgpt_auth_tokens_auth tokens -> (
      match tokens.A.account_id with
      | None -> None
      | Some account_id -> (
          match
            A.parse_chatgpt_account_user_id tokens.A.access_token account_id
          with
          | Ok user_id -> user_id
          | Error _ -> None))
  | _ -> None

let codex_auth_token_data = function
  | Chatgpt_auth tokens | Chatgpt_auth_tokens_auth tokens -> Ok tokens
  | _ -> Error "Token data is not available."

(* from_external_chatgpt_tokens / from_external_access_token:
   claims parse first (malformed account-user claims are not
   part of IdClaims and do not fail construction), the selected
   workspace and plan override the retained ID-token info. *)
let from_external_chatgpt_tokens ~access_token ~chatgpt_account_id
    ~chatgpt_plan_type =
  match A.parse_chatgpt_jwt_claims access_token with
  | Error e -> Error e
  | Ok info ->
      let info =
        {
          info with
          A.chatgpt_account_id = Some chatgpt_account_id;
          A.chatgpt_plan_type =
            (match chatgpt_plan_type with
            | Some raw -> Some (A.plan_type_of_raw raw)
            | None -> (
                match info.A.chatgpt_plan_type with
                | Some _ as plan -> plan
                | None -> Some (A.Unknown "unknown")));
        }
      in
      Ok
        (Chatgpt_auth_tokens_auth
           {
             A.id_token = info;
             A.access_token;
             A.refresh_token = "";
             A.oauth_provenance = None;
             A.login_owner_id = None;
             A.account_id = Some chatgpt_account_id;
           })

(* CodexAuth Debug: credential material is always redacted. *)
let codex_auth_debug = function
  | Api_key_auth _ -> "ApiKey(ApiKeyAuth { api_key: \"[redacted]\", .. })"
  | Bedrock_api_key_auth auth ->
      "BedrockApiKey(" ^ bedrock_api_key_auth_debug auth ^ ")"
  | Bedrock_access_keys_auth auth ->
      "BedrockAccessKeys(" ^ bedrock_access_keys_auth_debug auth ^ ")"
  | Chatgpt_auth _ -> "Chatgpt(ChatgptAuth { .. })"
  | Chatgpt_auth_tokens_auth _ -> "ChatgptAuthTokens(ChatgptAuthTokens { .. })"
  | Headers_auth _ -> "Headers(" ^ auth_headers_debug ^ ")"
  | Agent_identity_auth _ -> "AgentIdentity(AgentIdentityAuth { .. })"
  | Personal_access_token_auth pat ->
      "PersonalAccessToken(" ^ pat_auth_debug pat ^ ")"

(* login_with_api_key (manager.rs): stores only the API key,
   clearing any Bedrock/chatgpt material in the same store. *)
let login_with_api_key ~codex_home ~mode ~api_key =
  save_auth ~codex_home ~mode
    { A.empty_auth with auth_mode = Some A.Api_key; openai_api_key = Some api_key }

(* from_auth_dot_json dispatch on resolved_mode.  Personal
   access token hydration and agent-identity JWT registration
   are network surfaces: they fail closed here rather than
   fabricating a credential (callers with a cached PAT / a
   registered record take those arms). *)
let codex_auth_of_auth_dot_json (auth : A.auth_dot_json) =
  let resolved =
    match A.effective_auth_mode auth with Some mode -> mode | None -> A.Chatgpt
  in
  match resolved with
  | A.Api_key -> (
      match auth.A.openai_api_key with
      | Some key -> Ok (api_key_auth_of_key key)
      | None -> Error "API key auth is missing a key.")
  | A.Bedrock_api_key -> (
      match auth.A.bedrock_api_key with
      | Some bedrock -> Ok (Bedrock_api_key_auth bedrock)
      | None -> Error "Bedrock API key auth is missing a Bedrock API key.")
  | A.Bedrock_access_keys -> (
      match auth.A.bedrock_access_keys with
      | Some keys -> Ok (Bedrock_access_keys_auth keys)
      | None -> Error "Bedrock access keys auth is missing AWS access keys.")
  | A.Headers ->
      Error "externally provided auth cannot be loaded from auth storage."
  | A.Agent_identity -> (
      match auth.A.agent_identity with
      | Some (J.Obj _ as record) -> (
          match agent_identity_record_of_json record with
          | Some record -> Ok (Agent_identity_auth record)
          | None ->
              Error
                "agent identity auth is missing agent identity auth material.")
      | Some _ ->
          Error
            "agent identity JWT auth requires registration before use."
      | None ->
          Error "agent identity auth is missing agent identity auth material.")
  | A.Personal_access_token -> (
      match auth.A.personal_access_token with
      | Some _ ->
          Error
            "personal access token auth requires whoami hydration before use."
      | None ->
          Error
            "personal access token auth is missing a personal access token.")
  | A.Chatgpt -> (
      match auth.A.tokens with
      | Some tokens -> Ok (Chatgpt_auth tokens)
      | None -> Error "Token data is not available.")
  | A.Chatgpt_auth_tokens -> (
      match auth.A.tokens with
      | Some tokens -> Ok (Chatgpt_auth_tokens_auth tokens)
      | None -> Error "Token data is not available.")

(* ---------- manager.rs AuthManager cached-auth state ----------
   Generation bookkeeping (change_state.rs/source.rs): every
   credential change bumps generation; owner/source/login bump
   only when same_owner/same_source/same_login fail.  An owner
   change also invalidates the application network policy
   upstream; the count is retained here for that wiring. *)

type external_auth_source =
  | Fixed_api_key of codex_auth
  | External_resolver of (unit -> (codex_auth, string) result)

type auth_manager_state = {
  manager_home : string;
  manager_mode : auth_credentials_store_mode;
  mutable manager_cached : codex_auth option;
  mutable manager_change_state : auth_change_state;
  mutable manager_external : external_auth_source option;
  mutable manager_owner_invalidations : int;
}

let auth_change_state_default =
  { generation = 0L; owner_generation = 0L; source_generation = 0L;
    login_generation = 0L }

let auth_manager_create ?(codex_home = "non-existent") ?(mode = File) cached =
  {
    manager_home = codex_home;
    manager_mode = mode;
    manager_cached = cached;
    manager_change_state = auth_change_state_default;
    manager_external = None;
    manager_owner_invalidations = 0;
  }

let auth_manager_from_api_key ~codex_home api_key =
  let auth = api_key_auth_of_key api_key in
  let manager = auth_manager_create ~codex_home ~mode:Ephemeral (Some auth) in
  manager.manager_external <- Some (Fixed_api_key auth);
  manager

let auth_manager_cached manager = manager.manager_cached

let auth_manager_change_state manager = manager.manager_change_state

let auth_manager_mode manager =
  Option.map codex_auth_mode manager.manager_cached

let auths_equal_for_refresh previous current =
  match (previous, current) with
  | None, None -> true
  | Some previous, Some current ->
      codex_auth_mode previous = codex_auth_mode current
      && previous = current
  | _ -> false

let auth_manager_set_cached_auth manager new_auth =
  let previous = manager.manager_cached in
  let changed = previous <> new_auth in
  let changed_for_refresh =
    not (auths_equal_for_refresh previous new_auth)
  in
  if changed_for_refresh then begin
    let owner_changed = not (same_owner previous new_auth) in
    let source_changed = not (same_source previous new_auth) in
    let login_changed = not (same_login previous new_auth) in
    let state = manager.manager_change_state in
    manager.manager_change_state <-
      {
        generation = Int64.succ state.generation;
        owner_generation =
          (if owner_changed then Int64.succ state.owner_generation
           else state.owner_generation);
        source_generation =
          (if source_changed then Int64.succ state.source_generation
           else state.source_generation);
        login_generation =
          (if login_changed then Int64.succ state.login_generation
           else state.login_generation);
      };
    if owner_changed then
      manager.manager_owner_invalidations <-
        manager.manager_owner_invalidations + 1
  end;
  manager.manager_cached <- new_auth;
  changed

let auth_manager_change_state_for manager expected =
  if same_source manager.manager_cached (Some expected) then
    Some manager.manager_change_state
  else None

let auth_manager_owner_generation_for manager expected =
  Option.map
    (fun state -> state.owner_generation)
    (auth_manager_change_state_for manager expected)

(* AuthOwner::chatgpt_preference_key: bound to user+workspace,
   survives a same-owner refresh, never minted for an empty
   identity or a stale owner. *)
let auth_manager_chatgpt_preference_key manager ~owner_generation =
  match manager.manager_cached with
  | Some auth when codex_auth_is_chatgpt_auth auth -> (
      match
        (codex_auth_chatgpt_user_id auth, codex_auth_account_id auth)
      with
      | Some user, Some workspace
        when (not (unicode_trim_is_empty user))
             && (not (unicode_trim_is_empty workspace))
             && auth_manager_owner_generation_for manager auth
                = Some owner_generation
             && manager.manager_change_state.owner_generation
                = owner_generation ->
          Some
            (chatgpt_preference_key_digest
               ~api_auth_mode:(A.auth_mode_to_string (codex_auth_mode auth))
               ~user ~workspace)
      | _ -> None)
  | _ -> None

let auth_manager_invalidate_pending_reads manager =
  let state = manager.manager_change_state in
  manager.manager_change_state <-
    { state with generation = Int64.succ state.generation }

let auth_manager_publish_reloaded manager ~generation new_auth =
  if manager.manager_change_state.generation <> generation then None
  else
    let changed_for_refresh =
      not (auths_equal_for_refresh manager.manager_cached new_auth)
    in
    let changed = auth_manager_set_cached_auth manager new_auth in
    Some (changed, changed_for_refresh)

let resolve_external_source = function
  | Fixed_api_key auth -> Ok auth
  | External_resolver resolve -> resolve ()

(* load_auth for the manager: an external source wins and an
   outage keeps the cached credential (a temporary provider
   outage is not a logout); otherwise the stored document is
   dispatched by resolved mode.  Stored agent-identity JWT
   material is validated without echoing credential values. *)
let auth_manager_load manager =
  match manager.manager_external with
  | Some source -> (
      match resolve_external_source source with
      | Ok auth -> Ok (Some auth)
      | Error _ -> Ok manager.manager_cached)
  | None -> (
      match
        load_auth ~codex_home:manager.manager_home ~mode:manager.manager_mode
      with
      | Error e -> Error e
      | Ok None -> Ok None
      | Ok (Some stored) -> (
          match stored.A.agent_identity with
          | Some (J.Str jwt)
            when (match A.decode_jwt_payload jwt with
                  | Ok claims -> agent_identity_record_of_json claims = None
                  | Error _ -> true) ->
              Error
                "failed to deserialize CLI auth from file: invalid \
                 credential JSON (Data at line 1 column 1)"
          | _ -> (
              match codex_auth_of_auth_dot_json stored with
              | Ok auth -> Ok (Some auth)
              | Error e -> Error e)))

let auth_manager_reload_result manager =
  if manager.manager_external <> None then
    match auth_manager_load manager with
    | Ok new_auth -> Ok (auth_manager_set_cached_auth manager new_auth)
    | Error e -> Error e
  else
    let generation = manager.manager_change_state.generation in
    match auth_manager_load manager with
    | Error e -> Error e
    | Ok new_auth -> (
        match auth_manager_publish_reloaded manager ~generation new_auth with
        | Some (changed, _) -> Ok changed
        | None -> Ok false)

let auth_manager_reload manager =
  match auth_manager_reload_result manager with
  | Ok changed -> changed
  | Error _ -> false

let auth_manager_auth manager =
  ignore (auth_manager_reload manager);
  manager.manager_cached

let auth_manager_set_external manager resolver =
  match resolver () with
  | Error e -> Error e
  | Ok auth ->
      manager.manager_external <- Some (External_resolver resolver);
      ignore (auth_manager_set_cached_auth manager (Some auth));
      Ok ()

(* AuthManager::external_bearer_only(_with_env): construction
   never runs the command; the first auth() resolves it and
   has_external_auth is true from construction. *)
let auth_manager_external_bearer_only resolver =
  let manager = auth_manager_create ~mode:Ephemeral None in
  manager.manager_external <- Some (External_resolver resolver);
  manager

let auth_manager_has_external_auth manager =
  manager.manager_external <> None

let auth_manager_clear_external manager =
  match manager.manager_external with
  | Some _ ->
      manager.manager_external <- None;
      ignore (auth_manager_set_cached_auth manager None)
  | None -> ()

(* refresh_token failure classification at this boundary: a
   stored-credential read failure is transient and retains the
   cached credential and every generation. *)
type auth_refresh_error = Refresh_transient of string

let auth_manager_refresh_token manager =
  match auth_manager_reload_result manager with
  | Ok _ -> Ok ()
  | Error e -> Error (Refresh_transient e)

let auth_manager_logout manager =
  match
    delete_auth_for_logout ~codex_home:manager.manager_home
      ~mode:manager.manager_mode
  with
  | Error e -> Error e
  | Ok removed ->
      auth_manager_invalidate_pending_reads manager;
      auth_manager_clear_external manager;
      ignore (auth_manager_reload manager);
      Ok removed

(* persist_agent_identity_record: identity metadata is written
   into the stored document without reloading different
   on-disk credentials into the selected auth value; a stored
   grant from another login is never overwritten. *)
let persist_managed_agent_identity_record ~codex_home ~mode
    ~(previous : A.token_data) record =
  match load_auth ~codex_home ~mode with
  | Error e -> Error e
  | Ok None -> Error "auth data is not available"
  | Ok (Some stored) -> (
      let same_login_for_persistence =
        match stored.A.tokens with
        | Some current ->
            same_account_login previous current
            || (previous.A.login_owner_id <> None
                && current.A.login_owner_id = None
                && current.A.account_id = previous.A.account_id
                && current.A.id_token.A.chatgpt_user_id
                   = previous.A.id_token.A.chatgpt_user_id
                && current.A.refresh_token <> ""
                && current.A.refresh_token = previous.A.refresh_token)
        | None -> false
      in
      if not same_login_for_persistence then
        Error "Account changed during agent identity registration."
      else
        let updated =
          {
            stored with
            A.agent_identity = Some (agent_identity_record_to_json record);
          }
        in
        match mode with
        | File ->
            A.compare_and_save_auth_file codex_home ~expected:stored
              ~auth:updated
        | Ephemeral | Keyring | Auto ->
            save_auth ~codex_home ~mode updated)

(* compare_and_save (storage_commit.rs): refresh commits are
   generation-checked in every store mode. *)
let compare_and_save_auth ~codex_home ~mode ~expected ~auth =
  match mode with
  | File -> A.compare_and_save_auth_file codex_home ~expected ~auth
  | Ephemeral | Keyring | Auto -> (
      match load_auth ~codex_home ~mode with
      | Ok (Some current) when current = expected ->
          save_auth ~codex_home ~mode auth
      | Ok _ -> Error "Credentials changed before refresh commit."
      | Error e -> Error e)
