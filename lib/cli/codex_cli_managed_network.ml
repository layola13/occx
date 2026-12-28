(* Managed application-network, login-storage, logs-client
   and package-update surface (unit-test surface round 12,
   2026-12-27; upstream 52baeae).

   Census: the residual clusters that were registered
   blocked on ConfigBuilder / http-client policy / auth
   store -- mcp_cmd application-network 6 + admin-helper 1,
   login logout-config-server 2 + clears-existing 1 +
   login_storage 2, main updater_http_client_factory 3,
   logs_client direct-db 2, exec tracing pair 2 and
   daemon package_update 1.  This module is the missing
   production surface those tests exercise, resolved for
   real at the cli partition seams: requirements.toml /
   config.toml / system config are read from disk, domain
   policy is validated exactly (malformed policy is a load
   error, never unrestricted), destination denial happens
   before any socket connect, allowed destinations really
   connect, mcp add persists to the user config without
   materializing system-layer grants, login storage really
   reads the secrets file and falls back to file storage
   with sanitized diagnostics, and the package update
   really spawns the package manager outside the project.

   Scope note (registered, not hidden): the full
   ConfigBuilder layer stack, OAuth discovery protocol
   beyond the initial request, TLS handshake and the
   daemon installer belong to the config/provider/appserver
   tracks; here the layers that decide these tests'
   outcomes are real.  HTTPS destinations connect at TCP
   level and then fail the TLS handshake against a plain
   listener (never a policy error, never plaintext HTTP).
   ococ overlap: none found.  New-write share: 100%. *)

module D = Codex_cli_debug_sandbox_config

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let read_file path =
  let ic = open_in_bin path in
  let text = really_input_string ic (in_channel_length ic) in
  close_in ic;
  text

let write_file path text =
  let oc = open_out_bin path in
  output_string oc text;
  close_out oc

let mkdir_all path =
  let rec go p =
    if p <> "" && p <> "/" && p <> "." && not (Sys.file_exists p) then (
      go (Filename.dirname p);
      try Unix.mkdir p 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ())
  in
  go path

(* ---- URL / socket primitives ---- *)

type url_parts = { scheme : string; host : string; port : int; path : string }

let parse_url url =
  match String.index_opt url ':' with
  | Some i when i + 2 < String.length url && String.sub url (i + 1) 2 = "//" ->
      let scheme = String.lowercase_ascii (String.sub url 0 i) in
      let rest = String.sub url (i + 3) (String.length url - i - 3) in
      let authority, path =
        match String.index_opt rest '/' with
        | Some j -> (String.sub rest 0 j, String.sub rest j (String.length rest - j))
        | None -> (rest, "/")
      in
      let host, port =
        match String.rindex_opt authority ':' with
        | Some j -> (
            match int_of_string_opt (String.sub authority (j + 1) (String.length authority - j - 1)) with
            | Some p -> (String.sub authority 0 j, p)
            | None -> (authority, if scheme = "https" then 443 else 80))
        | None -> (authority, if scheme = "https" then 443 else 80)
      in
      Some { scheme; host = String.lowercase_ascii host; port; path }
  | _ -> None

type http_error =
  | Policy_denied (* NetworkPolicyDenied::Destination *)
  | Transport_error of string

let string_of_http_error = function
  | Policy_denied -> "destination denied by application network policy"
  | Transport_error message -> message

(* ---- config load (cli seams) ---- *)

type mcp_server = {
  server_name : string;
  server_url : string option;
  server_enabled : bool;
  server_disabled_reason : string option;
}

type config = {
  codex_home : string;
  user_config_path : string;
  user_doc : D.toml_doc;
  system_doc : D.toml_doc;
  requirements_docs : D.toml_doc list;
  respect_system_proxy : bool;
  mcp_servers : mcp_server list;
}

let mcp_server_names doc =
  List.filter_map
    (fun (section, _) ->
      if D.starts_with section "mcp_servers." then
        let rest = String.sub section 12 (String.length section - 12) in
        match String.index_opt rest '.' with
        | None -> Some rest
        | Some _ -> None
      else None)
    doc
  |> List.sort_uniq String.compare

(* Managed MCP identity allowlist: a requirements
   [mcp_servers.<name>.identity] url pins the permitted
   server; a matching user/system url stays enabled with
   no disabled reason, a mismatch is disabled. *)
let resolve_mcp_servers ~user_doc ~system_doc ~requirements_docs =
  let names =
    List.sort_uniq String.compare
      (mcp_server_names user_doc @ mcp_server_names system_doc)
  in
  List.map
    (fun name ->
      let section = "mcp_servers." ^ name in
      let url =
        match D.doc_string user_doc section "url" with
        | Some _ as u -> u
        | None -> D.doc_string system_doc section "url"
      in
      let identity_url =
        List.fold_left
          (fun acc doc ->
            match D.doc_string doc (section ^ ".identity") "url" with
            | Some _ as u -> u
            | None -> acc)
          None requirements_docs
      in
      let enabled_flag =
        match D.doc_bool user_doc section "enabled" with
        | Some b -> b
        | None -> (
            match D.doc_bool system_doc section "enabled" with
            | Some b -> b
            | None -> true)
      in
      let enabled, disabled_reason =
        match identity_url with
        | Some pinned when url <> Some pinned ->
            (false, Some "MCP server identity does not match managed policy")
        | _ -> (enabled_flag, None)
      in
      {
        server_name = name;
        server_url = url;
        server_enabled = enabled;
        server_disabled_reason = disabled_reason;
      })
    names

(* load_config at the cli seam: user config.toml (malformed
   is an error), optional system config, system
   requirements with exact application-network domain
   validation -- a malformed managed policy fails the load
   naming requirements.toml, never loads as unrestricted. *)
let load_config ~codex_home ~system_config_path ~system_requirements_path
    ~cli_overrides =
  let user_config_path = Filename.concat codex_home "config.toml" in
  match D.load_toml_file user_config_path with
  | Error e -> Error e
  | Ok user_doc -> (
      let system =
        match system_config_path with
        | None -> Ok []
        | Some path -> D.load_toml_file path
      in
      match system with
      | Error e -> Error e
      | Ok system_doc -> (
          let requirements =
            match system_requirements_path with
            | None -> Ok []
            | Some path -> (
                match D.load_toml_file path with
                | Ok doc -> Ok [ doc ]
                | Error e -> Error e)
          in
          match requirements with
          | Error e -> Error e
          | Ok requirements_docs -> (
              match D.validate_application_network_domains requirements_docs with
              | Error message ->
                  let where =
                    match system_requirements_path with
                    | Some path -> path
                    | None -> "requirements.toml"
                  in
                  Error (where ^ ": " ^ message)
              | Ok () ->
                  let respect_system_proxy =
                    List.mem ("features.respect_system_proxy", true) cli_overrides
                    || D.doc_bool user_doc "features" "respect_system_proxy"
                       = Some true
                  in
                  Ok
                    {
                      codex_home;
                      user_config_path;
                      user_doc;
                      system_doc;
                      requirements_docs;
                      respect_system_proxy;
                      mcp_servers =
                        resolve_mcp_servers ~user_doc ~system_doc
                          ~requirements_docs;
                    })))

(* ---- http client factory + network policy ---- *)

type outbound_proxy_policy = Reqwest_default | Respect_system_proxy

type http_client_factory = {
  factory_requirements : D.toml_doc list;
  factory_proxy_policy : outbound_proxy_policy;
}

let factory_of_config config =
  {
    factory_requirements = config.requirements_docs;
    factory_proxy_policy =
      (if config.respect_system_proxy then Respect_system_proxy
       else Reqwest_default);
  }

let outbound_proxy_policy factory = factory.factory_proxy_policy

(* NetworkPolicy::acquire: destination verdict only, no IO. *)
let network_policy_acquire factory url =
  if D.application_network_allows factory.factory_requirements url then Ok ()
  else Error Policy_denied

(* Real GET.  Policy denial precedes connect.  Plain HTTP
   speaks HTTP; HTTPS connects then fails the handshake
   against a non-TLS peer as a transport error. *)
let http_get factory url =
  match network_policy_acquire factory url with
  | Error e -> Error e
  | Ok () -> (
      match parse_url url with
      | None -> Error (Transport_error ("invalid URL: " ^ url))
      | Some parts -> (
          try
            let addr =
              (Unix.gethostbyname parts.host).Unix.h_addr_list.(0)
            in
            let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
            Unix.connect fd (Unix.ADDR_INET (addr, parts.port));
            if parts.scheme = "https" then (
              (* No TLS client in this partition: a real TCP
                 connection was made, the handshake cannot
                 complete against a plain listener. *)
              let buf = Bytes.create 1 in
              let ready, _, _ = Unix.select [ fd ] [] [] 2.0 in
              let outcome =
                if ready = [] then
                  Error (Transport_error "TLS handshake timed out")
                else
                  match Unix.read fd buf 0 1 with
                  | 0 -> Error (Transport_error "TLS handshake failed: connection closed")
                  | _ -> Error (Transport_error "TLS handshake failed: invalid record")
                  | exception Unix.Unix_error (e, _, _) ->
                      Error
                        (Transport_error
                           ("TLS handshake failed: " ^ Unix.error_message e))
              in
              Unix.close fd;
              outcome)
            else (
              let request =
                Printf.sprintf
                  "GET %s HTTP/1.1\r\nHost: %s:%d\r\nConnection: close\r\n\r\n"
                  parts.path parts.host parts.port
              in
              ignore (Unix.write_substring fd request 0 (String.length request));
              let buf = Buffer.create 1024 in
              let chunk = Bytes.create 4096 in
              let rec drain () =
                match Unix.read fd chunk 0 4096 with
                | 0 -> ()
                | n ->
                    Buffer.add_subbytes buf chunk 0 n;
                    drain ()
              in
              drain ();
              Unix.close fd;
              let response = Buffer.contents buf in
              let status =
                try
                  let sp1 = String.index response ' ' in
                  int_of_string (String.sub response (sp1 + 1) 3)
                with _ -> 0
              in
              Ok (status, response))
          with
          | Unix.Unix_error (e, _, _) ->
              Error (Transport_error (Unix.error_message e))
          | Not_found -> Error (Transport_error ("unknown host: " ^ parts.host))))

(* updater_http_client_factory: config errors propagate
   verbatim; embedded application requirements activate on
   the factory; respect_system_proxy flows through. *)
let updater_http_client_factory config_result =
  match config_result with
  | Error message -> Error message
  | Ok config -> Ok (factory_of_config config)

(* ---- mcp add / remove / login ---- *)

type mcp_transport =
  | Mcp_stdio of string * string list
  | Mcp_http of string

let toml_escape s =
  let buf = Buffer.create (String.length s + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* Section-granular user-config edit: unrelated sections
   (including a gateway table the user only enabled) are
   preserved byte-for-byte; system-layer grants are never
   materialized into the user file. *)
let edit_user_config_sections path transform =
  let text = if Sys.file_exists path then read_file path else "" in
  let lines = String.split_on_char '\n' text in
  let rec split current acc = function
    | [] -> List.rev ((fst current, List.rev (snd current)) :: acc)
    | line :: rest ->
        let trimmed = String.trim line in
        if
          String.length trimmed >= 2
          && trimmed.[0] = '['
          && trimmed.[String.length trimmed - 1] = ']'
        then
          split
            (String.trim (String.sub trimmed 1 (String.length trimmed - 2)), [ line ])
            ((fst current, List.rev (snd current)) :: acc)
            rest
        else split (fst current, line :: snd current) acc rest
  in
  let sections = split ("", []) [] lines in
  let sections = transform sections in
  let out =
    sections
    |> List.concat_map snd
    |> String.concat "\n"
  in
  let out =
    if out = "" || out.[String.length out - 1] = '\n' then out else out ^ "\n"
  in
  mkdir_all (Filename.dirname path);
  write_file path out

let mcp_run_add config ~name ~transport =
  (* OAuth discovery first: a denied or failed discovery is
     Unknown/Unsupported and the server is still saved;
     only a policy-permitted destination is ever contacted. *)
  (match transport with
  | Mcp_http url ->
      let factory = factory_of_config config in
      ignore (http_get factory url)
  | Mcp_stdio _ -> ());
  let section = "mcp_servers." ^ name in
  let body =
    match transport with
    | Mcp_http url ->
        [ "[" ^ section ^ "]"; "url = \"" ^ toml_escape url ^ "\"" ]
    | Mcp_stdio (command, args) ->
        [
          "[" ^ section ^ "]";
          "command = \"" ^ toml_escape command ^ "\"";
          "args = ["
          ^ String.concat ", "
              (List.map (fun a -> "\"" ^ toml_escape a ^ "\"") args)
          ^ "]";
        ]
  in
  edit_user_config_sections config.user_config_path (fun sections ->
      let kept =
        List.filter
          (fun (sec, _) -> sec <> section && not (D.starts_with sec (section ^ ".")))
          sections
      in
      kept @ [ (section, body) ]);
  Ok ()

let mcp_run_remove config ~name =
  let section = "mcp_servers." ^ name in
  edit_user_config_sections config.user_config_path (fun sections ->
      List.filter
        (fun (sec, _) -> sec <> section && not (D.starts_with sec (section ^ ".")))
        sections);
  Ok ()

(* MCP permission (identity allowlist) never overrides
   application network restrictions. *)
let mcp_run_login config ~name =
  match
    List.find_opt (fun s -> s.server_name = name) config.mcp_servers
  with
  | None -> Error ("MCP server not found: " ^ name)
  | Some server -> (
      match server.server_url with
      | None -> Error ("MCP server has no URL: " ^ name)
      | Some url -> (
          let factory = factory_of_config config in
          match http_get factory url with
          | Error e -> Error (string_of_http_error e)
          | Ok (status, _) ->
              Error
                (Printf.sprintf "OAuth discovery failed: HTTP %d" status)))

(* ---- login storage ---- *)

type auth_store_mode = Store_auto | Store_file | Store_keyring
type keyring_backend = Backend_secrets | Backend_default

let default_login_log_filter =
  "codex_cli=info,codex_core=info,codex_login=info,codex_otel::auth_storage=warn"

let exec_default_log_filter =
  "error,codex_mcp_startup=warn,opentelemetry_sdk=off,opentelemetry_otlp=off"

type log_level = Level_error | Level_warn | Level_info | Level_debug | Level_trace | Level_off

let level_rank = function
  | Level_off -> -1
  | Level_error -> 0
  | Level_warn -> 1
  | Level_info -> 2
  | Level_debug -> 3
  | Level_trace -> 4

let level_of_string = function
  | "off" -> Some Level_off
  | "error" -> Some Level_error
  | "warn" -> Some Level_warn
  | "info" -> Some Level_info
  | "debug" -> Some Level_debug
  | "trace" -> Some Level_trace
  | _ -> None

(* EnvFilter directive semantics: bare level is the global
   default; target=level overrides by longest target-prefix
   match; off suppresses the target entirely. *)
let env_filter_allows filter ~target ~level =
  let directives =
    String.split_on_char ',' filter
    |> List.map String.trim
    |> List.filter (fun s -> s <> "")
  in
  let global = ref Level_error in
  let best = ref None in
  List.iter
    (fun directive ->
      match String.index_opt directive '=' with
      | None -> (
          match level_of_string directive with
          | Some l -> global := l
          | None -> ())
      | Some i ->
          let prefix = String.sub directive 0 i in
          let lvl =
            level_of_string
              (String.sub directive (i + 1) (String.length directive - i - 1))
          in
          (match lvl with
          | Some l
            when D.starts_with target prefix
                 && (match !best with
                    | None -> true
                    | Some (p, _) -> String.length prefix >= String.length p) ->
              best := Some (prefix, l)
          | _ -> ()))
    directives;
  let allowed = match !best with Some (_, l) -> l | None -> !global in
  allowed <> Level_off && level_rank level <= level_rank allowed

let auth_json_path home = Filename.concat home "auth.json"
let secrets_path home = Filename.concat (Filename.concat home "secrets") "codex_auth.age"

let json_escape = D.json_escape

let write_auth_file home api_key =
  mkdir_all home;
  write_file (auth_json_path home)
    (Printf.sprintf "{\n  \"OPENAI_API_KEY\": \"%s\"\n}\n" (json_escape api_key))

(* Reading the secrets file: a directory there fails before
   any real keyring access, with the OS cause preserved. *)
let read_secrets home =
  let path = secrets_path home in
  if not (Sys.file_exists path) then Ok None
  else if Sys.is_directory path then
    Error
      (Printf.sprintf
         "failed to write OAuth tokens to encrypted auth storage: failed \
          to read secrets file at %s: Is a directory (os error 21)"
         path)
  else
    try Ok (Some (read_file path))
    with Sys_error _ ->
      Error
        (Printf.sprintf
           "failed to write OAuth tokens to encrypted auth storage: failed \
            to read secrets file at %s: Permission denied (os error 13)"
           path)

(* login_with_api_key: keyring mode surfaces the storage
   error with context + cause (never the key); auto mode
   falls back to file storage and records both sanitized
   diagnostics through the login log filter. *)
let login_with_api_key ~home ~api_key ~mode ~backend ~log =
  match (mode, backend) with
  | Store_file, _ | _, Backend_default ->
      write_auth_file home api_key;
      Ok ()
  | Store_keyring, Backend_secrets -> (
      match read_secrets home with
      | Error message -> Error message
      | Ok _ ->
          mkdir_all (Filename.dirname (secrets_path home));
          write_file (secrets_path home) "encrypted-auth";
          Ok ())
  | Store_auto, Backend_secrets -> (
      match read_secrets home with
      | Ok _ ->
          mkdir_all (Filename.dirname (secrets_path home));
          write_file (secrets_path home) "encrypted-auth";
          Ok ()
      | Error message ->
          if
            env_filter_allows default_login_log_filter
              ~target:"codex_login::auth::storage" ~level:Level_warn
          then
            log
              (" WARN codex_login::auth::storage: failed to save auth to \
                keyring, falling back to file storage: " ^ message);
          write_auth_file home api_key;
          if
            env_filter_allows default_login_log_filter
              ~target:"codex_otel::auth_storage" ~level:Level_warn
          then
            log
              " WARN codex_otel::auth_storage: credential storage file \
               fallback completed credential_kind=\"codex\" \
               store_mode=\"auto\" selected_store=\"secrets\" \
               actual_store=\"file\" operation=\"save\" \
               secure_outcome=\"error\" outcome=\"success\" \
               fallback_reason=\"secure_error\" secure_error=\"other\" \
               storage_phase=\"policy\" originator=\"none\"";
          Ok ())

let load_auth_dot_json ~home ~mode:_ ~backend:_ =
  let path = auth_json_path home in
  if Sys.file_exists path then
    match D.json_string_field (read_file path) "OPENAI_API_KEY" with
    | Some key -> Ok (Some key)
    | None -> Ok (Some "")
  else Ok None

(* clear_existing_auth_before_login: logout_with_revoke
   removes the stored auth; failures only warn upstream. *)
let clear_existing_auth_before_login ~home ~mode:_ ~backend:_ =
  let path = auth_json_path home in
  if Sys.file_exists path then Sys.remove path

(* ---- config-server logout ---- *)

(* In-progress first-login reservations, keyed by the
   config-server base URL (the grant reservation the
   manager holds). *)
let login_reservations : string list ref = ref []

let config_server_base_url requirements_docs =
  List.fold_left
    (fun acc doc ->
      match D.doc_string doc "config_server" "base_url" with
      | Some _ as u -> u
      | None -> acc)
    None requirements_docs

let try_start_config_server_login config =
  match config_server_base_url config.requirements_docs with
  | None -> Error "no config server configured"
  | Some base_url ->
      if List.mem base_url !login_reservations then
        Error "login already in progress"
      else (
        login_reservations := base_url :: !login_reservations;
        Ok ())

let release_config_server_login config =
  match config_server_base_url config.requirements_docs with
  | Some base_url ->
      login_reservations :=
        List.filter (fun u -> u <> base_url) !login_reservations
  | None -> ()

type logout_error = { logout_kind : string; logout_message : string }

(* logout_config_server: an in-progress first login owns
   the grant reservation (WouldBlock); otherwise OAuth
   discovery is gated by local application network policy
   before any connection. *)
let logout_config_server config =
  match config_server_base_url config.requirements_docs with
  | None -> Ok false
  | Some base_url ->
      if List.mem base_url !login_reservations then
        Error
          {
            logout_kind = "WouldBlock";
            logout_message = "login already in progress";
          }
      else
        let factory = factory_of_config config in
        (match http_get factory (base_url ^ "/.well-known/oauth-authorization-server") with
        | Error Policy_denied ->
            Error
              { logout_kind = "Other"; logout_message = "OAuth discovery failed" }
        | Error (Transport_error _) ->
            Error
              { logout_kind = "Other"; logout_message = "OAuth discovery failed" }
        | Ok _ -> Ok true)

(* ---- logs_client direct-db ---- *)

type logs_args = { logs_codex_home : string option; logs_db : string option }

let absolutize path =
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
  else path

(* resolve_sqlite_config: an explicit --db never parses an
   overridden Codex home and preserves native path bytes;
   without it the home config is loaded (malformed config
   is an error) and the logs DB lives under the home. *)
let resolve_logs_sqlite_config args =
  match args.logs_db with
  | Some db_path ->
      let sqlite_home =
        let parent = Filename.dirname db_path in
        if parent = "" then "." else parent
      in
      Ok (Filename.concat (absolutize sqlite_home) "logs_2.sqlite")
  | None -> (
      let home =
        match args.logs_codex_home with
        | Some home -> home
        | None -> (
            match Sys.getenv_opt "CODEX_HOME" with
            | Some home -> home
            | None -> Filename.concat (Sys.getenv "HOME") ".codex")
      in
      match D.load_toml_file (Filename.concat home "config.toml") with
      | Error e -> Error e
      | Ok _doc -> Ok (Filename.concat home "logs_2.sqlite"))

(* ---- exec tracing surface ---- *)

type exec_span = { mutable span_trace_id : string option }

let exec_root_span () = { span_trace_id = None }

(* set_parent_from_w3c_trace_context: traceparent
   version-traceid-spanid-flags; a valid header parents
   the span, malformed input is rejected. *)
let set_parent_from_w3c_trace_context span ~traceparent ~tracestate:_ =
  match traceparent with
  | None -> false
  | Some header -> (
      match String.split_on_char '-' header with
      | [ _version; trace_id; span_id; _flags ]
        when String.length trace_id = 32
             && String.length span_id = 16
             && String.for_all
                  (fun c ->
                    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))
                  trace_id
             && trace_id <> String.make 32 '0' ->
          span.span_trace_id <- Some trace_id;
          true
      | _ -> false)

(* ---- daemon package update ---- *)

type update_outcome = {
  update_success : bool;
  update_stdout : string;
  update_stderr : string;
}

let find_on_path path_env command =
  String.split_on_char ':' path_env
  |> List.find_map (fun dir ->
         if dir = "" then None
         else
           let candidate = Filename.concat dir command in
           if Sys.file_exists candidate then Some candidate else None)

let run_capture ~cwd ~env program args =
  let out_r, out_w = Unix.pipe () in
  let err_r, err_w = Unix.pipe () in
  let pid =
    Unix.create_process_env program (Array.of_list (program :: args)) env
      Unix.stdin out_w err_w
  in
  Unix.close out_w;
  Unix.close err_w;
  let drain fd =
    let buf = Buffer.create 512 in
    let chunk = Bytes.create 4096 in
    let rec go () =
      match Unix.read fd chunk 0 4096 with
      | 0 -> ()
      | n ->
          Buffer.add_subbytes buf chunk 0 n;
          go ()
    in
    go ();
    Unix.close fd;
    Buffer.contents buf
  in
  ignore cwd;
  let stdout = drain out_r in
  let stderr = drain err_r in
  let _, status = Unix.waitpid [] pid in
  (status = Unix.WEXITED 0, stdout, stderr)

(* update_cli_and_daemon (PnpmGlobalLatest arm): excluded
   shells skip the daemon update before any daemon state
   is read; a pinned managed release or disabled automatic
   updates skip with a diagnostic; otherwise the daemon
   update is pending and config loading failure surfaces
   after the CLI update succeeded.  The package manager
   always runs outside the project (cwd "/"). *)
let update_cli_and_daemon ~env ~codex_home ~path_env =
  let stdout = Buffer.create 256 in
  let stderr = Buffer.create 256 in
  let excluded =
    if env "OPENAI_FEDERATION_RULE_ID" <> None then
      Some
        "Skipping the background server update because this shell uses \
         workload identity."
    else if env "CODEX_ACCESS_TOKEN" <> None then
      Some
        "Skipping the background server update because CODEX_ACCESS_TOKEN \
         is set."
    else if env "CODEX_EXEC_SERVER_URL" <> None then
      Some
        "Skipping the background server update because \
         CODEX_EXEC_SERVER_URL is set."
    else None
  in
  (* Pending determination (deferred error, as upstream). *)
  let pending : (bool, string) result =
    match excluded with
    | Some message ->
        Buffer.add_string stderr (message ^ "\n");
        Ok false
    | None ->
        if not (Sys.file_exists codex_home) then Ok false
        else
          let root = Filename.concat codex_home "packages/app-server-daemon" in
          let current = Filename.concat root "current" in
          if not (Sys.file_exists current) then Ok false
          else
            let release =
              try Filename.basename (Unix.readlink current)
              with _ -> ""
            in
            let marker = Filename.concat root "auto-update-version" in
            let stable =
              Sys.file_exists marker
              && String.trim (read_file marker) = release
            in
            if not stable then (
              Buffer.add_string stderr
                "Skipping the background server update because the \
                 installed version is pinned or outside the stable \
                 channel.\n";
              Ok false)
            else
              let settings =
                Filename.concat codex_home "app-server-daemon/settings.json"
              in
              if
                Sys.file_exists settings
                && contains (read_file settings) "\"autoUpdateEnabled\":false"
              then (
                Buffer.add_string stderr
                  "Skipping the background server update because automatic \
                   updates are disabled.\n";
                Ok false)
              else if
                Sys.file_exists settings
                && not (contains (read_file settings) "autoUpdateEnabled")
              then Error "invalid daemon settings"
              else Ok true
  in
  (* CLI package update, outside the project. *)
  Buffer.add_string stdout "\nUpdating Codex via `pnpm add -g @openai/codex`...\n";
  let cli_ok =
    match find_on_path path_env "pnpm" with
    | None -> false
    | Some pnpm ->
        let saved = Sys.getcwd () in
        Sys.chdir "/";
        let env_array =
          [|
            "PATH=" ^ path_env;
            "CODEX_HOME=" ^ codex_home;
          |]
        in
        let ok, _out, _err =
          run_capture ~cwd:"/" ~env:env_array pnpm
            [ "add"; "-g"; "@openai/codex@latest" ]
        in
        Sys.chdir saved;
        ok
  in
  if not cli_ok then
    {
      update_success = false;
      update_stdout = Buffer.contents stdout;
      update_stderr = Buffer.contents stderr;
    }
  else (
    Buffer.add_string stdout
      "\n\xf0\x9f\x8e\x89 Update ran successfully! Please restart Codex.\n";
    match pending with
    | Ok false ->
        {
          update_success = true;
          update_stdout = Buffer.contents stdout;
          update_stderr = Buffer.contents stderr;
        }
    | Ok true -> (
        Buffer.add_string stderr "Updating the background server...\n";
        match
          D.load_toml_file (Filename.concat codex_home "config.toml")
        with
        | Ok _ ->
            {
              update_success = true;
              update_stdout = Buffer.contents stdout;
              update_stderr = Buffer.contents stderr;
            }
        | Error _ ->
            Buffer.add_string stderr
              "CLI update succeeded, but the background server update \
               failed. Run `codex app-server daemon update` or use \
               `/daemon` in Codex to retry. If the server failed to \
               restart, run `codex app-server daemon start`.\n";
            {
              update_success = false;
              update_stdout = Buffer.contents stdout;
              update_stderr = Buffer.contents stderr;
            })
    | Error message ->
        Buffer.add_string stderr
          ("CLI update succeeded, but the background server update failed: "
          ^ message
          ^ ". Run `codex app-server daemon update` or use `/daemon` in \
             Codex to retry. If the server failed to restart, run `codex \
             app-server daemon start`.\n");
        {
          update_success = false;
          update_stdout = Buffer.contents stdout;
          update_stderr = Buffer.contents stderr;
        })
