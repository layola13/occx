(* OCCX-012 auth v1.
   Upstream: protocol/src/auth.rs (AuthMode, PlanType),
   login/src/token_data.rs (TokenData, IdTokenInfo, JWT claims),
   login/src/auth/storage.rs (AuthDotJson, $CODEX_HOME/auth.json),
   login/src/auth/storage_file.rs (atomic replacement),
   login/src/auth/manager.rs (login_with_api_key, logout, refresh
   classification/messages, env vars, CLIENT_ID),
   login/src/server.rs + login/src/oauth/{authorization,pkce}.rs
   (browser authorize URL, ports), login/src/device_code_auth.rs
   (device flow payloads/prompt), cli/src/login.rs (status/logout
   wording, safe_format_key, stdin secret wording).
   Reuse: ococ oauth_exec.ml/oauth_refresh.ml/auth_login.ml are the
   mechanism reference (plan OCCX-012); no dune dependency on the
   ococ main library in this first pass, transport is stubbed in
   codex_transport.ml. Credentials are never logged here. *)

module J = Codex_json
module U = Codex_encoding_utilities

(* ---------- constants, verbatim from upstream ---------- *)

(* login/src/auth/manager.rs *)
let client_id = "app_EMoamEEZ73f0CkXaXp7hrann"
let client_id_override_env_var = "CODEX_APP_SERVER_LOGIN_CLIENT_ID"
let openai_api_key_env_var = "OPENAI_API_KEY"
let codex_api_key_env_var = "CODEX_API_KEY"
let codex_access_token_env_var = "CODEX_ACCESS_TOKEN"
let refresh_token_url = "https://auth.openai.com/oauth/token"
let revoke_token_url = "https://auth.openai.com/oauth/revoke"
let refresh_token_url_override_env_var = "CODEX_REFRESH_TOKEN_URL_OVERRIDE"
let revoke_token_url_override_env_var = "CODEX_REVOKE_TOKEN_URL_OVERRIDE"
let token_refresh_interval_days = 8
let chatgpt_access_token_refresh_window_minutes = 5

(* login/src/server.rs *)
let default_issuer = "https://auth.openai.com"
let default_port = 1455
let fallback_port = 1457
let authorize_scope =
  "openid profile email offline_access api.connectors.read \
   api.connectors.invoke"

(* login/src/auth/default_client.rs *)
let default_originator = "codex_cli_rs"
let internal_originator_override_env_var = "CODEX_INTERNAL_ORIGINATOR_OVERRIDE"

(* cli/src/login.rs wording *)
let login_success_message = "Successfully logged in"
let api_key_authentication_notice =
  "Authentication is checked when you send a request."

let chatgpt_login_disabled_message =
  "ChatGPT login is disabled. Use API key login instead."

let api_key_login_disabled_message =
  "API key login is disabled. Use ChatGPT login instead."

let access_token_login_disabled_message =
  "Access token login is disabled. Use API key login instead."

let oauth_client_id ?(getenv = Sys.getenv_opt) () =
  match getenv client_id_override_env_var with
  | Some v when U.trim v <> "" -> v
  | _ -> client_id

(* Managed residency requirement (model-provider-info
   read/set_managed_residency_requirement, re-exported by
   default_client.rs as the default-client residency): one
   process global; default_headers carries it on every
   default-client request when set. *)
let residency_header_name = "x-openai-internal-codex-residency"

type residency_requirement = Us

let residency_requirement_to_string = function Us -> "us"

let managed_residency : residency_requirement option ref = ref None

let set_managed_residency_requirement v = managed_residency := v
let read_managed_residency_requirement () = !managed_residency

(* Process originator (default_client.rs ORIGINATOR): set once
   by the entry point (exec sets "codex_exec", TUI "codex-tui");
   the env override wins over the provided value, an invalid
   header value falls back to the default. *)
let process_originator : string option ref = ref None

(* http crate HeaderValue::from_str: empty is valid; bytes must
   be HTAB, visible ASCII, or obs-text (128-255). DEL and other
   controls are invalid. *)
let header_value_valid value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <= 126) || code >= 128)
    value

(* Build version reported in the User-Agent; mirrors
   occx/lib/codex_version.ml (provider cannot depend on the
   root library). Keep the two in sync. *)
let build_version = "0.164.0-alpha.9"

(* USER_AGENT_SUFFIX: MCP clients set this to differentiate
   themselves; trimmed, empty ignored, parenthesized. *)
let user_agent_suffix : string option ref = ref None

let set_user_agent_suffix value = user_agent_suffix := value

let get_originator_value provided =
  let value =
    match Sys.getenv_opt internal_originator_override_env_var with
    | Some v -> v
    | None -> Option.value provided ~default:default_originator
  in
  if header_value_valid value then value else default_originator

type set_originator_error = Invalid_header_value | Already_initialized

let set_default_originator value =
  if not (header_value_valid value) then Error Invalid_header_value
  else if !process_originator <> None then Error Already_initialized
  else begin
    process_originator := Some (get_originator_value (Some value));
    (* The exec and TUI surfaces both run an in-process
       app-server whose initialize step sets the UA suffix to
       "{client_name}; {client_version}" (exec/src/lib.rs
       client_name codex_exec, tui client_name codex-tui,
       app-server initialize_processor). The root integrator
       only calls set_default_originator at surface entry, so
       supply that suffix here when none was set explicitly;
       initialize_client_identity below is the exact upstream
       two-step form for app-server callers. *)
    (match value with
    | "codex_exec" | "codex-tui" ->
        if !user_agent_suffix = None then
          user_agent_suffix :=
            Some (Printf.sprintf "%s; %s" value build_version)
    | _ -> ());
    Ok ()
  end

(* app-server initialize identity (initialize_processor.rs):
   non-originating client names mutate nothing; otherwise the
   originator is set (AlreadyInitialized is a no-op, e.g. env
   override) and the UA suffix is overwritten with
   "{name}; {version}" even when the originator was already
   set. *)
let non_originating_client_names = [ "codex_app_server_daemon"; "codex-backend" ]

let initialize_client_identity ~name ~version =
  if List.mem name non_originating_client_names then Ok ()
  else
    match set_default_originator name with
    | Error Invalid_header_value as e -> e
    | Ok () | Error Already_initialized ->
        user_agent_suffix := Some (Printf.sprintf "%s; %s" name version);
        Ok ()

let originator () =
  match !process_originator with
  | Some value -> value
  | None ->
      if Sys.getenv_opt internal_originator_override_env_var <> None then begin
        let value = get_originator_value None in
        (match !process_originator with
        | Some existing -> existing
        | None ->
            process_originator := Some value;
            value)
      end
      else get_originator_value None

let is_first_party_originator value =
  value = default_originator || value = "codex-tui" || value = "codex_vscode"
  || U.starts_with ~prefix:"Codex " value

let is_first_party_chat_originator value =
  value = "codex_atlas" || value = "codex_chatgpt_desktop"

(* add_originator_header: only a valid non-default thread
   originator overrides the default client's header. *)
let add_originator_header headers originator_value =
  if originator_value = originator () then headers
  else if header_value_valid originator_value then
    ("originator", originator_value)
    :: List.filter (fun (name, _) -> String.lowercase_ascii name <> "originator") headers
  else headers

(* os_info equivalent for Linux: the os_info crate discovers
   the distribution by running lsb_release (Distributor ID +
   Release; oracle: "Ubuntu 24.4.0"), falling back to
   /etc/os-release NAME + VERSION_ID when lsb_release is
   absent or unparseable. Arch is the kernel machine name
   (/proc/sys/kernel/arch). Discovery is cached process-wide
   (upstream LazyLock) so the subprocess runs once. *)
let os_info_cache : string option ref = ref None

let os_info_string_uncached () =
  let read_file path =
    try
      let ic = open_in path in
      (* procfs files report length 0; read to EOF instead *)
      let contents =
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () ->
            let buf = Buffer.create 256 in
            let chunk = Bytes.create 256 in
            let rec go () =
              let n = input ic chunk 0 (Bytes.length chunk) in
              if n > 0 then begin
                Buffer.add_subbytes buf chunk 0 n;
                go ()
              end
            in
            go ();
            Buffer.contents buf)
      in
      Some contents
    with _ -> None
  in
  let field name contents =
    String.split_on_char '\n' contents
    |> List.find_map (fun line ->
           match String.split_on_char '=' line with
           | key :: rest when key = name ->
               let value = String.concat "=" rest |> U.trim in
               let value =
                 if
                   String.length value >= 2
                   && value.[0] = '"'
                   && value.[String.length value - 1] = '"'
                 then String.sub value 1 (String.length value - 2)
                 else value
               in
               Some value
           | _ -> None)
  in
  (* lsb_release -a output: "Distributor ID:\tUbuntu",
     "Release:\t24.04". Run via PATH lookup without a shell;
     any failure falls back to /etc/os-release. *)
  let lsb_release_fields () =
    let find_in_path name =
      match Sys.getenv_opt "PATH" with
      | None -> None
      | Some path ->
          String.split_on_char ':' path
          |> List.find_map (fun dir ->
                 let candidate =
                   Filename.concat (if dir = "" then "." else dir) name
                 in
                 try
                   Unix.access candidate [ Unix.X_OK ];
                   Some candidate
                 with Unix.Unix_error _ -> None)
    in
    match find_in_path "lsb_release" with
    | None -> None
    | Some prog -> (
        try
          let stdout_r, stdout_w = Unix.pipe () in
          Unix.set_close_on_exec stdout_r;
          let devnull =
            Unix.openfile "/dev/null" [ Unix.O_WRONLY ] 0
          in
          let pid =
            Unix.create_process prog [| prog; "-a" |] Unix.stdin
              stdout_w devnull
          in
          Unix.close stdout_w;
          Unix.close devnull;
          let buf = Buffer.create 512 in
          let chunk = Bytes.create 512 in
          let rec go () =
            match Unix.read stdout_r chunk 0 (Bytes.length chunk) with
            | 0 -> ()
            | n ->
                Buffer.add_subbytes buf chunk 0 n;
                go ()
            | exception Unix.Unix_error (Unix.EINTR, _, _) -> go ()
          in
          go ();
          Unix.close stdout_r;
          let _pid, status = Unix.waitpid [] pid in
          match status with
          | Unix.WEXITED 0 ->
              let contents = Buffer.contents buf in
              let colon_field name =
                String.split_on_char '\n' contents
                |> List.find_map (fun line ->
                       match String.split_on_char ':' line with
                       | key :: rest when U.trim key = name ->
                           let value =
                             U.trim (String.concat ":" rest)
                           in
                           if value = "" then None else Some value
                       | _ -> None)
              in
              (match
                 ( colon_field "Distributor ID",
                   colon_field "Release" )
               with
              | Some name, Some release -> Some (name, release)
              | _ -> None)
          | _ -> None
        with _ -> None)
  in
  let os_name, os_version =
    match lsb_release_fields () with
    | Some pair -> pair
    | None -> (
        match read_file "/etc/os-release" with
        | Some contents ->
            ( Option.value (field "NAME" contents) ~default:"Linux",
              Option.value (field "VERSION_ID" contents) ~default:"" )
        | None -> ("Linux", ""))
  in
  let arch =
    match read_file "/proc/sys/kernel/arch" with
    | Some contents when U.trim contents <> "" -> U.trim contents
    | _ -> (
        match Sys.getenv_opt "HOSTTYPE" with
        | Some arch when arch <> "" -> arch
        | _ -> "unknown")
  in
  (* os_info normalizes a numeric release to a semantic
     version: Ubuntu "24.04" reports as "24.4.0". A release
     with non-numeric components stays verbatim (custom). *)
  let os_version =
    let parts = String.split_on_char '.' os_version in
    let numeric =
      List.map
        (fun part ->
          if
            part <> ""
            && String.for_all (fun c -> c >= '0' && c <= '9') part
          then int_of_string_opt part
          else None)
        parts
    in
    if
      parts <> []
      && List.length parts <= 3
      && List.for_all Option.is_some numeric
    then
      let padded = List.filter_map Fun.id numeric @ [ 0; 0; 0 ] in
      Printf.sprintf "%d.%d.%d" (List.nth padded 0) (List.nth padded 1)
        (List.nth padded 2)
    else os_version
  in
  if os_version = "" then Printf.sprintf "%s; %s" os_name arch
  else Printf.sprintf "%s %s; %s" os_name os_version arch

let os_info_string () =
  match !os_info_cache with
  | Some value -> value
  | None ->
      let value = os_info_string_uncached () in
      os_info_cache := Some value;
      value

(* terminal-detection user_agent_token (terminal-detection/src/
   lib.rs detect_terminal_identity_from_env): TERM_PROGRAM
   (except tmux, which identifies the multiplexer, not the
   terminal) wins; then terminal-specific env probes; then
   TERM; else "unknown". Whitespace-only values count as
   absent for the non-empty probes. The token is sanitized to
   [A-Za-z0-9._/-], everything else becomes '_'. *)
let terminal_user_agent_token_of_env getenv =
  let var name = getenv name in
  let var_non_empty name =
    match var name with
    | Some value when U.trim value <> "" -> Some value
    | _ -> None
  in
  let has name = var name <> None in
  let has_non_empty name = var_non_empty name <> None in
  let format_version name version =
    match version with
    | Some version when version <> "" -> name ^ "/" ^ version
    | _ -> name
  in
  let raw =
    match var_non_empty "TERM_PROGRAM" with
    | Some program
      when String.lowercase_ascii program <> "tmux" ->
        format_version program (var_non_empty "TERM_PROGRAM_VERSION")
    | _ ->
        if has_non_empty "GHOSTTY_RESOURCES_DIR" then "Ghostty"
        else if has "WEZTERM_VERSION" then
          format_version "WezTerm" (var_non_empty "WEZTERM_VERSION")
        else if
          has "ITERM_SESSION_ID" || has "ITERM_PROFILE"
          || has "ITERM_PROFILE_NAME"
        then "iTerm.app"
        else if
          has "KITTY_WINDOW_ID"
          || (match var "TERM" with
              | Some term -> U.contains_substring term "kitty"
              | None -> false)
        then "kitty"
        else if
          has "ALACRITTY_SOCKET" || var "TERM" = Some "alacritty"
        then "Alacritty"
        else if has "KONSOLE_VERSION" then
          format_version "Konsole" (var_non_empty "KONSOLE_VERSION")
        else if has "GNOME_TERMINAL_SCREEN" then "gnome-terminal"
        else if has "VTE_VERSION" then
          format_version "VTE" (var_non_empty "VTE_VERSION")
        else if has "WT_SESSION" then "WindowsTerminal"
        else
          match var_non_empty "TERM" with
          | Some term -> term
          | None -> "unknown"
  in
  String.map
    (fun c ->
      if
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '-' || c = '_' || c = '.' || c = '/'
      then c
      else '_')
    raw

let terminal_token_cache : string option ref = ref None

let terminal_user_agent_token () =
  match !terminal_token_cache with
  | Some value -> value
  | None ->
      let value = terminal_user_agent_token_of_env Sys.getenv_opt in
      terminal_token_cache := Some value;
      value

let sanitize_user_agent candidate fallback =
  if header_value_valid candidate then candidate
  else
    (* upstream maps chars, not bytes: one underscore per
       Unicode scalar outside ' '..='~' *)
    let sanitized =
      let buf = Buffer.create (String.length candidate) in
      let rec go i =
        if i < String.length candidate then begin
          let c = candidate.[i] in
          let code = Char.code c in
          if code < 128 then begin
            Buffer.add_char buf (if c >= ' ' && c <= '~' then c else '_');
            go (i + 1)
          end
          else begin
            Buffer.add_char buf '_';
            let step =
              if code >= 0xf0 then 4
              else if code >= 0xe0 then 3
              else if code >= 0xc0 then 2
              else 1
            in
            go (min (String.length candidate) (i + step))
          end
        end
      in
      go 0;
      Buffer.contents buf
    in
    if sanitized <> "" && header_value_valid sanitized then sanitized
    else if header_value_valid fallback then fallback
    else originator ()

(* get_codex_user_agent: "{originator}/{version} ({os} {ver};
   {arch}) {terminal}[ ({suffix})]". *)
let get_codex_user_agent () =
  let prefix =
    Printf.sprintf "%s/%s (%s) %s" (originator ()) build_version
      (os_info_string ()) (terminal_user_agent_token ())
  in
  let suffix =
    match !user_agent_suffix with
    | Some value ->
        let value = U.trim value in
        if value = "" then "" else Printf.sprintf " (%s)" value
    | None -> ""
  in
  sanitize_user_agent (prefix ^ suffix) prefix

(* default_headers (default_client.rs): originator +
   User-Agent on every default-client request, plus the
   residency header when a managed residency requirement is
   set. Without these the sqrequest engine's own User-Agent
   (Bun) leaks onto the wire. *)
let default_headers () =
  let headers =
    [ ("originator", originator ()); ("user-agent", get_codex_user_agent ()) ]
  in
  match read_managed_residency_requirement () with
  | Some requirement ->
      headers
      @ [ (residency_header_name, residency_requirement_to_string requirement) ]
  | None -> headers

(* resolve_installation_id (runtime-agent-instance): persisted
   UUID in $CODEX_HOME/installation_id, mode 0644, regenerated
   when the stored value is not a UUID. *)
let installation_id_filename = "installation_id"

let uuid_parseable value =
  let hex c =
    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  String.length value = 36
  && List.for_all
       (fun i ->
         if i = 8 || i = 13 || i = 18 || i = 23 then value.[i] = '-'
         else hex value.[i])
       (List.init 36 Fun.id)

let new_uuid_v4 () =
  let bytes = Bytes.create 16 in
  (try
     let ic = open_in_bin "/dev/urandom" in
     Fun.protect
       ~finally:(fun () -> close_in_noerr ic)
       (fun () -> really_input ic bytes 0 16)
   with _ ->
     Random.self_init ();
     for i = 0 to 15 do
       Bytes.set bytes i (Char.chr (Random.int 256))
     done);
  Bytes.set bytes 6
    (Char.chr ((Char.code (Bytes.get bytes 6) land 0x0f) lor 0x40));
  Bytes.set bytes 8
    (Char.chr ((Char.code (Bytes.get bytes 8) land 0x3f) lor 0x80));
  let hex = Buffer.create 32 in
  Bytes.iter (fun c -> Buffer.add_string hex (Printf.sprintf "%02x" (Char.code c))) bytes;
  let h = Buffer.contents hex in
  Printf.sprintf "%s-%s-%s-%s-%s" (String.sub h 0 8) (String.sub h 8 4)
    (String.sub h 12 4) (String.sub h 16 4) (String.sub h 20 12)

let resolve_installation_id codex_home =
  let rec mkdir_p dir =
    if dir <> "" && dir <> "." && not (Sys.file_exists dir) then begin
      mkdir_p (Filename.dirname dir);
      try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ()
    end
  in
  mkdir_p codex_home;
  let path = Filename.concat codex_home installation_id_filename in
  let read_existing () =
    try
      let ic = open_in path in
      (* procfs files report length 0; read to EOF instead *)
      let contents =
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () ->
            let buf = Buffer.create 256 in
            let chunk = Bytes.create 256 in
            let rec go () =
              let n = input ic chunk 0 (Bytes.length chunk) in
              if n > 0 then begin
                Buffer.add_subbytes buf chunk 0 n;
                go ()
              end
            in
            go ();
            Buffer.contents buf)
      in
      let trimmed = U.trim contents in
      if uuid_parseable trimmed then Some (String.lowercase_ascii trimmed)
      else None
    with _ -> None
  in
  match read_existing () with
  | Some existing -> Ok existing
  | None ->
      let installation_id = new_uuid_v4 () in
      (try
         let fd =
           Unix.openfile path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ]
             0o644
         in
         Fun.protect
           ~finally:(fun () -> Unix.close fd)
           (fun () ->
             ignore
               (Unix.write fd (Bytes.of_string installation_id) 0
                  (String.length installation_id));
             Unix.fsync fd);
         (try Unix.chmod path 0o644 with Unix.Unix_error _ -> ());
         Ok installation_id
       with Unix.Unix_error (err, _, _) -> Error (Unix.error_message err))

(* ---------- AuthMode (protocol/src/auth.rs) ---------- *)

type auth_mode =
  | Api_key
  | Chatgpt
  | Chatgpt_auth_tokens
  | Headers
  | Agent_identity
  | Personal_access_token
  | Bedrock_api_key
  | Bedrock_access_keys

let auth_mode_to_string = function
  | Api_key -> "apikey"
  | Chatgpt -> "chatgpt"
  | Chatgpt_auth_tokens -> "chatgptAuthTokens"
  | Headers -> "headers"
  | Agent_identity -> "agentIdentity"
  | Personal_access_token -> "personalAccessToken"
  | Bedrock_api_key -> "bedrockApiKey"
  | Bedrock_access_keys -> "bedrockAccessKeys"

let auth_mode_of_string = function
  | "apikey" -> Some Api_key
  | "chatgpt" -> Some Chatgpt
  | "chatgptAuthTokens" -> Some Chatgpt_auth_tokens
  | "headers" -> Some Headers
  | "agentIdentity" -> Some Agent_identity
  | "personalAccessToken" -> Some Personal_access_token
  | "bedrockApiKey" -> Some Bedrock_api_key
  | "bedrockAccessKeys" -> Some Bedrock_access_keys
  | _ -> None

let has_chatgpt_account = function
  | Chatgpt | Chatgpt_auth_tokens | Personal_access_token -> true
  | Api_key | Headers | Agent_identity | Bedrock_api_key
  | Bedrock_access_keys ->
      false

let uses_codex_backend = function
  | Chatgpt | Chatgpt_auth_tokens | Headers | Agent_identity
  | Personal_access_token ->
      true
  | Api_key | Bedrock_api_key | Bedrock_access_keys -> false

(* ---------- PlanType / KnownPlan (protocol/src/auth.rs) ---------- *)

type known_plan =
  | Free
  | Go
  | Plus
  | Pro
  | Pro_lite
  | Pro_max
  | Team
  | Self_serve_business_pro_lite
  | Self_serve_business_usage_based
  | Business
  | Ent26
  | Hc_consumption
  | Law
  | Fin_serv
  | Enterprise_cbp_automation
  | Enterprise_cbp_usage_based
  | Enterprise
  | Edu
  | Edu_plus
  | Edu_pro
  | Sci
  | Sci_plus

type plan_type = Known of known_plan | Unknown of string

let plan_type_of_raw raw =
  match String.lowercase_ascii raw with
  | "free" -> Known Free
  | "go" -> Known Go
  | "plus" -> Known Plus
  | "pro" -> Known Pro
  | "prolite" -> Known Pro_lite
  | "promax" -> Known Pro_max
  | "team" -> Known Team
  | "self_serve_business_prolite" -> Known Self_serve_business_pro_lite
  | "self_serve_business_usage_based" ->
      Known Self_serve_business_usage_based
  | "business" -> Known Business
  | "ent26" -> Known Ent26
  | "hc_consumption" -> Known Hc_consumption
  | "law" -> Known Law
  | "finserv" -> Known Fin_serv
  | "enterprise_cbp_automation" -> Known Enterprise_cbp_automation
  | "enterprise_cbp_usage_based" -> Known Enterprise_cbp_usage_based
  | "enterprise" | "hc" -> Known Enterprise
  | "education" | "edu" -> Known Edu
  | "edu_plus" -> Known Edu_plus
  | "edu_pro" -> Known Edu_pro
  | "sci" -> Known Sci
  | "sci_plus" -> Known Sci_plus
  | _ -> Unknown raw

(* PlanType serde decode (protocol/src/auth.rs): untagged
   Known(KnownPlan) / Unknown(String).  KnownPlan spellings are
   exact (rename_all lowercase plus the hc / education
   aliases); unlike PlanType::from_raw_value above, serde does
   not lowercase first, so "PLUS" is Unknown("PLUS"). *)
let plan_type_of_serde_raw raw =
  match raw with
  | "free" -> Known Free
  | "go" -> Known Go
  | "plus" -> Known Plus
  | "pro" -> Known Pro
  | "prolite" -> Known Pro_lite
  | "promax" -> Known Pro_max
  | "team" -> Known Team
  | "self_serve_business_prolite" -> Known Self_serve_business_pro_lite
  | "self_serve_business_usage_based" ->
      Known Self_serve_business_usage_based
  | "business" -> Known Business
  | "ent26" -> Known Ent26
  | "hc_consumption" -> Known Hc_consumption
  | "law" -> Known Law
  | "finserv" -> Known Fin_serv
  | "enterprise_cbp_automation" -> Known Enterprise_cbp_automation
  | "enterprise_cbp_usage_based" -> Known Enterprise_cbp_usage_based
  | "enterprise" | "hc" -> Known Enterprise
  | "education" | "edu" -> Known Edu
  | "edu_plus" -> Known Edu_plus
  | "edu_pro" -> Known Edu_pro
  | "sci" -> Known Sci
  | "sci_plus" -> Known Sci_plus
  | _ -> Unknown raw

let known_plan_display_name = function
  | Free -> "Free"
  | Go -> "Go"
  | Plus -> "Plus"
  | Pro -> "Pro (More)"
  | Pro_lite -> "Pro"
  | Pro_max -> "Pro (Max)"
  | Team -> "Team"
  | Self_serve_business_pro_lite -> "Self Serve Business ProLite"
  | Self_serve_business_usage_based -> "Self Serve Business Usage Based"
  | Business -> "Business"
  | Ent26 -> "Enterprise"
  | Enterprise_cbp_automation -> "Enterprise (Automation)"
  | Enterprise_cbp_usage_based -> "Enterprise CBP Usage Based"
  | Enterprise | Hc_consumption | Law | Fin_serv -> "Enterprise"
  | Edu -> "Edu"
  | Edu_plus -> "Edu Plus"
  | Edu_pro -> "Edu Pro"
  | Sci -> "Academic Researchers"
  | Sci_plus -> "Academic Researchers Plus"

let known_plan_raw_value = function
  | Free -> "free"
  | Go -> "go"
  | Plus -> "plus"
  | Pro -> "pro"
  | Pro_lite -> "prolite"
  | Pro_max -> "promax"
  | Team -> "team"
  | Self_serve_business_pro_lite -> "self_serve_business_prolite"
  | Self_serve_business_usage_based -> "self_serve_business_usage_based"
  | Business -> "business"
  | Ent26 -> "ent26"
  | Hc_consumption -> "hc_consumption"
  | Law -> "law"
  | Fin_serv -> "finserv"
  | Enterprise_cbp_automation -> "enterprise_cbp_automation"
  | Enterprise_cbp_usage_based -> "enterprise_cbp_usage_based"
  | Enterprise -> "enterprise"
  | Edu -> "edu"
  | Edu_plus -> "edu_plus"
  | Edu_pro -> "edu_pro"
  | Sci -> "sci"
  | Sci_plus -> "sci_plus"

let known_plan_is_workspace_account = function
  | Team | Self_serve_business_pro_lite | Self_serve_business_usage_based
  | Business | Ent26 | Hc_consumption | Law | Fin_serv
  | Enterprise_cbp_automation | Enterprise_cbp_usage_based | Enterprise
  | Edu | Edu_plus | Edu_pro | Sci | Sci_plus ->
      true
  | Free | Go | Plus | Pro | Pro_lite | Pro_max -> false

(* ---------- JWT claims (login/src/token_data.rs) ---------- *)

type id_token_info = {
  email : string option;
  chatgpt_plan_type : plan_type option;
  chatgpt_user_id : string option;
  chatgpt_account_id : string option;
  chatgpt_account_is_fedramp : bool;
  raw_jwt : string;
}

let empty_id_token_info raw_jwt =
  {
    email = None;
    chatgpt_plan_type = None;
    chatgpt_user_id = None;
    chatgpt_account_id = None;
    chatgpt_account_is_fedramp = false;
    raw_jwt;
  }

let decode_jwt_payload jwt =
  (* upstream takes the first three dot segments and ignores
     any extras; URL_SAFE_NO_PAD rejects '=' padding *)
  match String.split_on_char '.' jwt with
  | h :: p :: s :: _ when h <> "" && p <> "" && s <> "" ->
      if String.contains p '=' then Error "invalid base64url padding"
      else (
        match U.base64url_decode p with
        | Error e -> Error e
        | Ok bytes -> J.of_string bytes)
  | _ -> Error "invalid ID token format"

(* Serde derive strictness for the JWT claim structs below
   (round 80): the payload must be an object, a duplicated
   known field is a decode error (never last-wins), and a
   present field with the wrong type is a decode error, not
   an absent field.  Unknown fields are ignored, duplicated
   or not, exactly as upstream derive does. *)
let claims_fields = function J.Obj fields -> Some fields | _ -> None

let claims_duplicate fields names =
  List.find_opt
    (fun name ->
      List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
    names

let claims_opt_string fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Str v) -> Ok (Some v)
  | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)

(* Option<String> without #[serde(default)]: the field must be
   present, though it may be null. *)
let claims_req_opt_string fields name =
  match List.assoc_opt name fields with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some J.Null -> Ok None
  | Some (J.Str v) -> Ok (Some v)
  | Some _ -> Error (Printf.sprintf "invalid type for field `%s`" name)

let parse_chatgpt_jwt_claims jwt =
  let ( let* ) = Result.bind in
  match decode_jwt_payload jwt with
  | Error e -> Error e
  | Ok claims -> (
      match claims_fields claims with
      | None -> Error "invalid type: expected struct IdClaims"
      | Some fields -> (
          match
            claims_duplicate fields
              [ "email"; "https://api.openai.com/profile";
                "https://api.openai.com/auth" ]
          with
          | Some name -> Error ("duplicate field `" ^ name ^ "`")
          | None ->
              let* email_top = claims_opt_string fields "email" in
              let* profile_email =
                match
                  List.assoc_opt "https://api.openai.com/profile" fields
                with
                | None | Some J.Null -> Ok None
                | Some profile -> (
                    match claims_fields profile with
                    | None -> Error "invalid type for field `profile`"
                    | Some pfields -> (
                        match claims_duplicate pfields [ "email" ] with
                        | Some name ->
                            Error ("duplicate field `" ^ name ^ "`")
                        | None -> claims_opt_string pfields "email"))
              in
              let email =
                match email_top with
                | Some _ as e -> e
                | None -> profile_email
              in
              match List.assoc_opt "https://api.openai.com/auth" fields with
              | None | Some J.Null ->
                  Ok { (empty_id_token_info jwt) with email }
              | Some auth -> (
                  match claims_fields auth with
                  | None -> Error "invalid type for field `auth`"
                  | Some afields -> (
                      match
                        claims_duplicate afields
                          [ "chatgpt_plan_type"; "chatgpt_user_id";
                            "user_id"; "chatgpt_account_id";
                            "chatgpt_account_is_fedramp" ]
                      with
                      | Some name -> Error ("duplicate field `" ^ name ^ "`")
                      | None ->
                          let* plan =
                            claims_opt_string afields "chatgpt_plan_type"
                          in
                          let* user_id =
                            claims_opt_string afields "chatgpt_user_id"
                          in
                          let* legacy_user_id =
                            claims_opt_string afields "user_id"
                          in
                          let* account_id =
                            claims_opt_string afields "chatgpt_account_id"
                          in
                          let* fedramp =
                            match
                              List.assoc_opt
                                "chatgpt_account_is_fedramp" afields
                            with
                            | None -> Ok false
                            | Some (J.Bool b) -> Ok b
                            | Some _ ->
                                Error
                                  "invalid type for field \
                                   `chatgpt_account_is_fedramp`"
                          in
                          Ok
                            {
                              email;
                              raw_jwt = jwt;
                              chatgpt_plan_type =
                                Option.map plan_type_of_serde_raw plan;
                              chatgpt_user_id =
                                (match user_id with
                                | Some _ as u -> u
                                | None -> legacy_user_id);
                              chatgpt_account_id = account_id;
                              chatgpt_account_is_fedramp = fedramp;
                            }))))

(* StandardJwtClaims { #[serde(default)] exp: Option<i64> },
   then DateTime::<Utc>::from_timestamp(exp, 0): an exp
   outside the chrono DateTime range collapses to None, but
   a present exp that is not an i64 is a decode error. *)
let parse_jwt_expiration jwt =
  match decode_jwt_payload jwt with
  | Error e -> Error e
  | Ok claims -> (
      match claims_fields claims with
      | None -> Error "invalid type: expected struct StandardJwtClaims"
      | Some fields -> (
          match claims_duplicate fields [ "exp" ] with
          | Some name -> Error ("duplicate field `" ^ name ^ "`")
          | None -> (
              match List.assoc_opt "exp" fields with
              | None | Some J.Null -> Ok None
              | Some (J.Num n) -> (
                  match Int64.of_string_opt n with
                  | None ->
                      Error "invalid type: expected i64 for field `exp`"
                  | Some exp ->
                      if exp < -8334601228800L || exp > 8210266876799L
                      then Ok None
                      else Ok (Some exp))
              | Some _ ->
                  Error "invalid type: expected i64 for field `exp`")))

(* AccountUserClaims: the auth field and both inner
   Option<String> fields carry no #[serde(default)], so each
   must be present (null is allowed).  An empty or untrimmed
   account id is Ok(None) before the JWT is even split; the
   JWT must have exactly three segments; the returned user
   id must be non-empty and already trimmed (Rust Unicode
   White_Space trim). *)
let parse_chatgpt_account_user_id jwt account_id =
  if account_id = "" || U.trim account_id <> account_id then Ok None
  else if List.length (String.split_on_char '.' jwt) <> 3 then
    Error "invalid ID token format"
  else
    let ( let* ) = Result.bind in
    match decode_jwt_payload jwt with
    | Error e -> Error e
    | Ok claims -> (
        match claims_fields claims with
        | None -> Error "invalid type: expected struct AccountUserClaims"
        | Some fields -> (
            match
              claims_duplicate fields [ "https://api.openai.com/auth" ]
            with
            | Some name -> Error ("duplicate field `" ^ name ^ "`")
            | None -> (
                match
                  List.assoc_opt "https://api.openai.com/auth" fields
                with
                | None ->
                    Error "missing field `https://api.openai.com/auth`"
                | Some J.Null -> Ok None
                | Some auth -> (
                    match claims_fields auth with
                    | None -> Error "invalid type for field `auth`"
                    | Some afields -> (
                        match
                          claims_duplicate afields
                            [ "chatgpt_account_user_id";
                              "chatgpt_account_id" ]
                        with
                        | Some name ->
                            Error ("duplicate field `" ^ name ^ "`")
                        | None ->
                            let* claimed_account =
                              claims_req_opt_string afields
                                "chatgpt_account_id"
                            in
                            let* user_id =
                              claims_req_opt_string afields
                                "chatgpt_account_user_id"
                            in
                            if claimed_account <> Some account_id then
                              Ok None
                            else
                              Ok
                                (match user_id with
                                | Some id
                                  when id <> "" && U.trim id = id ->
                                    Some id
                                | _ -> None))))))

let id_token_plan_display info =
  Option.map
    (function
      | Known plan -> known_plan_display_name plan | Unknown s -> s)
    info.chatgpt_plan_type

let id_token_plan_raw info =
  Option.map
    (function Known plan -> known_plan_raw_value plan | Unknown s -> s)
    info.chatgpt_plan_type

let id_token_is_workspace_account info =
  match info.chatgpt_plan_type with
  | Some (Known plan) -> known_plan_is_workspace_account plan
  | _ -> false

(* ---------- TokenData / AuthDotJson ---------- *)

type account_oauth_provenance = { issuer : string; client_id : string }

type token_data = {
  id_token : id_token_info;
  access_token : string;
  refresh_token : string;
  oauth_provenance : account_oauth_provenance option;
  login_owner_id : string option;
  account_id : string option;
}

type bedrock_api_key_auth = { api_key : string; region : string }

type bedrock_access_keys_auth = {
  access_key_id : string;
  secret_access_key : string;
  session_token : string option;
}

(* Expected structure for $CODEX_HOME/auth.json
   (login/src/auth/storage.rs AuthDotJson). agent_identity is kept
   as raw JSON: its two shapes (Jwt string / Record) belong to the
   agent-identity surface, P2 per ALIGNMENT 8-6. *)
type auth_dot_json = {
  auth_mode : auth_mode option;
  openai_api_key : string option;
  tokens : token_data option;
  last_refresh : float option; (* epoch seconds, RFC 3339 on disk *)
  agent_identity : J.t option;
  personal_access_token : string option;
  bedrock_api_key : bedrock_api_key_auth option;
  bedrock_access_keys : bedrock_access_keys_auth option;
}

let empty_auth =
  {
    auth_mode = None;
    openai_api_key = None;
    tokens = None;
    last_refresh = None;
    agent_identity = None;
    personal_access_token = None;
    bedrock_api_key = None;
    bedrock_access_keys = None;
  }

let token_data_to_json t =
  let fields =
    [
      ("id_token", J.str t.id_token.raw_jwt);
      ("access_token", J.str t.access_token);
      ("refresh_token", J.str t.refresh_token);
    ]
  in
  let fields =
    match t.oauth_provenance with
    | Some p ->
        fields
        @ [
            ( "oauth_provenance",
              J.obj
                [ ("issuer", J.str p.issuer); ("client_id", J.str p.client_id) ]
            );
          ]
    | None -> fields
  in
  let fields =
    match t.login_owner_id with
    | Some id -> fields @ [ ("login_owner_id", J.str id) ]
    | None -> fields
  in
  let fields =
    fields
    @ [
        ( "account_id",
          match t.account_id with Some id -> J.str id | None -> J.null );
      ]
  in
  J.obj fields

(* Strict serde shape helpers (round 70): a known field present
   with the wrong type, a duplicated known field, or a missing
   required field is a decode error, never a silent default.
   Unknown fields are ignored, as upstream derive does. *)
let serde_fields = function J.Obj fields -> Some fields | _ -> None

let serde_duplicate fields names =
  List.find_opt
    (fun name ->
      List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
    names

let serde_req_string fields name =
  match List.assoc_opt name fields with
  | Some (J.Str s) -> Ok s
  | Some _ -> Error ("invalid type for field `" ^ name ^ "`")
  | None -> Error ("missing field `" ^ name ^ "`")

let serde_opt_string fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Str s) -> Ok (Some s)
  | Some _ -> Error ("invalid type for field `" ^ name ^ "`")

let serde_req_opt_string fields name =
  match List.assoc_opt name fields with
  | None -> Error ("missing field `" ^ name ^ "`")
  | Some J.Null -> Ok None
  | Some (J.Str s) -> Ok (Some s)
  | Some _ -> Error ("invalid type for field `" ^ name ^ "`")

let token_data_of_json j =
  let ( let* ) = Result.bind in
  match serde_fields j with
  | None -> Error "invalid type: expected struct TokenData"
  | Some fields -> (
      match
        serde_duplicate fields
          [ "id_token"; "access_token"; "refresh_token";
            "oauth_provenance"; "login_owner_id"; "account_id" ]
      with
      | Some name -> Error ("duplicate field `" ^ name ^ "`")
      | None ->
          let* id_jwt = serde_req_string fields "id_token" in
          let* access_token = serde_req_string fields "access_token" in
          let* refresh_token = serde_req_string fields "refresh_token" in
          let* oauth_provenance =
            match List.assoc_opt "oauth_provenance" fields with
            | None | Some J.Null -> Ok None
            | Some (J.Obj pf) -> (
                match
                  serde_duplicate pf [ "issuer"; "client_id" ]
                with
                | Some name -> Error ("duplicate field `" ^ name ^ "`")
                | None ->
                    let* issuer = serde_req_string pf "issuer" in
                    let* client_id = serde_req_string pf "client_id" in
                    Ok (Some { issuer; client_id }))
            | Some _ -> Error "invalid type for field `oauth_provenance`"
          in
          let* login_owner_id = serde_opt_string fields "login_owner_id" in
          let* account_id = serde_opt_string fields "account_id" in
          let* id_token = parse_chatgpt_jwt_claims id_jwt in
          Ok
            { id_token; access_token; refresh_token; oauth_provenance;
              login_owner_id; account_id })

let auth_dot_json_to_json a =
  let fields = [] in
  let fields =
    match a.auth_mode with
    | Some mode -> fields @ [ ("auth_mode", J.str (auth_mode_to_string mode)) ]
    | None -> fields
  in
  let fields =
    fields
    @ [
        ( "OPENAI_API_KEY",
          match a.openai_api_key with Some k -> J.str k | None -> J.null );
      ]
  in
  let fields =
    match a.tokens with
    | Some t -> fields @ [ ("tokens", token_data_to_json t) ]
    | None -> fields
  in
  let fields =
    match a.last_refresh with
    | Some ts -> fields @ [ ("last_refresh", J.str (U.rfc3339_of_epoch ts)) ]
    | None -> fields
  in
  let fields =
    match a.agent_identity with
    | Some (J.Obj record) ->
        (* serialize_optional_string_as_empty: a record with no
           email writes "email": "" (never omitted/null). *)
        let record =
          if List.mem_assoc "email" record then record
          else record @ [ ("email", J.str "") ]
        in
        fields @ [ ("agent_identity", J.obj record) ]
    | Some v -> fields @ [ ("agent_identity", v) ]
    | None -> fields
  in
  let fields =
    match a.personal_access_token with
    | Some v -> fields @ [ ("personal_access_token", J.str v) ]
    | None -> fields
  in
  let fields =
    match a.bedrock_api_key with
    | Some b ->
        fields
        @ [
            ( "bedrock_api_key",
              J.obj
                [ ("api_key", J.str b.api_key); ("region", J.str b.region) ]
            );
          ]
    | None -> fields
  in
  let fields =
    match a.bedrock_access_keys with
    | Some b ->
        let inner =
          [
            ("access_key_id", J.str b.access_key_id);
            ("secret_access_key", J.str b.secret_access_key);
          ]
        in
        let inner =
          match b.session_token with
          | Some t -> inner @ [ ("session_token", J.str t) ]
          | None -> inner
        in
        fields @ [ ("bedrock_access_keys", J.obj inner) ]
    | None -> fields
  in
  J.obj fields

(* AgentIdentityStorage untagged: Jwt string, else Record with
   required typed fields (email default + empty-filtered upstream,
   task_id optional, plan_type any string via PlanType other).
   The raw JSON is preserved for round-trip. *)
let valid_agent_identity_storage = function
  | J.Str _ -> true
  | J.Obj fields ->
      let req_string name =
        match List.assoc_opt name fields with
        | Some (J.Str _) -> true
        | _ -> false
      in
      let opt_string name =
        match List.assoc_opt name fields with
        | None | Some J.Null | Some (J.Str _) -> true
        | _ -> false
      in
      serde_duplicate fields
        [ "agent_runtime_id"; "agent_private_key"; "account_id";
          "chatgpt_user_id"; "email"; "plan_type";
          "chatgpt_account_is_fedramp"; "task_id" ]
      = None
      && req_string "agent_runtime_id" && req_string "agent_private_key"
      && req_string "account_id" && req_string "chatgpt_user_id"
      && req_string "plan_type"
      && (match List.assoc_opt "chatgpt_account_is_fedramp" fields with
         | Some (J.Bool _) -> true
         | _ -> false)
      && opt_string "email" && opt_string "task_id"
  | _ -> false

let auth_dot_json_of_json j =
  let ( let* ) = Result.bind in
  match serde_fields j with
  | None -> Error "invalid type: expected struct AuthDotJson"
  | Some fields -> (
      match
        serde_duplicate fields
          [ "auth_mode"; "OPENAI_API_KEY"; "tokens"; "last_refresh";
            "agent_identity"; "personal_access_token"; "bedrock_api_key";
            "bedrock_access_keys" ]
      with
      | Some name -> Error ("duplicate field `" ^ name ^ "`")
      | None ->
          let* auth_mode =
            match List.assoc_opt "auth_mode" fields with
            | None | Some J.Null -> Ok None
            | Some (J.Str s) -> (
                match auth_mode_of_string s with
                | Some mode -> Ok (Some mode)
                | None -> Error "unknown variant for field `auth_mode`")
            | Some _ -> Error "invalid type for field `auth_mode`"
          in
          let* openai_api_key =
            serde_req_opt_string fields "OPENAI_API_KEY"
          in
          let* tokens =
            match List.assoc_opt "tokens" fields with
            | None | Some J.Null -> Ok None
            | Some t -> (
                match token_data_of_json t with
                | Ok t -> Ok (Some t)
                | Error e -> Error e)
          in
          let* last_refresh =
            match List.assoc_opt "last_refresh" fields with
            | None | Some J.Null -> Ok None
            | Some (J.Str s) -> (
                match U.epoch_of_rfc3339 s with
                | Some ts -> Ok (Some ts)
                | None -> Error "invalid RFC 3339 timestamp")
            | Some _ -> Error "invalid type for field `last_refresh`"
          in
          let* agent_identity =
            match List.assoc_opt "agent_identity" fields with
            | None | Some J.Null -> Ok None
            | Some v ->
                if valid_agent_identity_storage v then
                  (* Record email: deserialize_optional_non_empty_string
                     (empty/null/missing is None); task_id null is
                     None and skipped on serialize.  Normalize the
                     retained raw record to that shape. *)
                  Ok
                    (Some
                       (match v with
                       | J.Obj record ->
                           J.obj
                             (List.filter
                                (fun (name, value) ->
                                  not
                                    ((name = "email"
                                      && (value = J.Null || value = J.Str ""))
                                    || (name = "task_id" && value = J.Null)))
                                record)
                       | other -> other))
                else
                  Error
                    "data did not match any variant of untagged enum \
                     AgentIdentityStorage"
          in
          let* personal_access_token =
            serde_opt_string fields "personal_access_token"
          in
          let* bedrock_api_key =
            match List.assoc_opt "bedrock_api_key" fields with
            | None | Some J.Null -> Ok None
            | Some (J.Obj bf) -> (
                match serde_duplicate bf [ "api_key"; "region" ] with
                | Some name -> Error ("duplicate field `" ^ name ^ "`")
                | None ->
                    let* api_key = serde_req_string bf "api_key" in
                    let* region = serde_req_string bf "region" in
                    Ok (Some { api_key; region }))
            | Some _ -> Error "invalid type for field `bedrock_api_key`"
          in
          let* bedrock_access_keys =
            match List.assoc_opt "bedrock_access_keys" fields with
            | None | Some J.Null -> Ok None
            | Some (J.Obj bf) -> (
                match
                  serde_duplicate bf
                    [ "access_key_id"; "secret_access_key";
                      "session_token" ]
                with
                | Some name -> Error ("duplicate field `" ^ name ^ "`")
                | None ->
                    let* access_key_id =
                      serde_req_string bf "access_key_id"
                    in
                    let* secret_access_key =
                      serde_req_string bf "secret_access_key"
                    in
                    let* session_token =
                      serde_opt_string bf "session_token"
                    in
                    Ok
                      (Some
                         { access_key_id; secret_access_key;
                           session_token }))
            | Some _ ->
                Error "invalid type for field `bedrock_access_keys`"
          in
          Ok
            { auth_mode; openai_api_key; tokens; last_refresh;
              agent_identity; personal_access_token; bedrock_api_key;
              bedrock_access_keys })

(* Effective mode when auth_mode is absent in an old auth.json:
   upstream resolved_mode (manager.rs) infers personal access
   token, then Bedrock API key, then Bedrock access keys, then
   API key, and defaults to ChatGPT; agent-identity material
   alone does not infer AgentIdentity.  The empty record stays
   None here so login-status callers keep their no-credentials
   arm. *)
let effective_auth_mode a =
  match a.auth_mode with
  | Some _ as m -> m
  | None ->
      if a.personal_access_token <> None then Some Personal_access_token
      else if a.bedrock_api_key <> None then Some Bedrock_api_key
      else if a.bedrock_access_keys <> None then Some Bedrock_access_keys
      else if a.openai_api_key <> None then Some Api_key
      else if a.tokens <> None || a.agent_identity <> None then Some Chatgpt
      else None

(* ---------- auth.json file storage ----------
   File mode only in v1; keyring is P1 (ALIGNMENT 8-6,
   OCCX-026). Atomic replace via temp file in the same directory,
   0600, mirroring login/src/auth/storage_file.rs (prefix ".auth-")
   and the 0600 plan requirement (OCCX-012). *)

let auth_json_path codex_home = Filename.concat codex_home "auth.json"

let ensure_dir path =
  if not (Sys.file_exists path) then Unix.mkdir path 0o700

(* storage_file.rs: symlinks retain their target (40-hop cap),
   hard links and read-only files fail rather than split
   identity, replacement is a 0600 temp in the same directory,
   fsynced before rename; serde_json::to_string_pretty has no
   trailing newline. *)
let resolve_auth_file_path path =
  let rec go remaining path =
    if remaining = 0 then Error "too many credential symlinks"
    else
      match Unix.lstat path with
      | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok path
      | exception Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)
      | stats ->
          if stats.Unix.st_kind = Unix.S_LNK then
            match Unix.readlink path with
            | exception Unix.Unix_error (e, _, _) ->
                Error (Unix.error_message e)
            | target ->
                go (remaining - 1)
                  (if Filename.is_relative target then
                     Filename.concat (Filename.dirname path) target
                   else target)
          else Ok path
  in
  go 40 path

let check_auth_file_replaceable path =
  match Unix.stat path with
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok ()
  | exception Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)
  | stats ->
      if stats.Unix.st_perm land 0o222 = 0 then
        Error "credential file is read-only"
      else if stats.Unix.st_nlink > 1 && stats.Unix.st_kind = Unix.S_REG
      then
        Error
          "atomic credential replacement does not support hard-linked files"
      else
        match Unix.openfile path [ Unix.O_WRONLY ] 0 with
        | exception Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)
        | fd ->
            Unix.close fd;
            Ok ()

let save_auth_json_file codex_home document =
  match resolve_auth_file_path (auth_json_path codex_home) with
  | Error e -> Error e
  | Ok path -> (
      try
        ensure_dir (Filename.dirname path);
        match check_auth_file_replaceable path with
        | Error e -> Error e
        | Ok () ->
            let tmp =
              Filename.concat (Filename.dirname path)
                (".auth-" ^ U.base64url_encode (U.random_bytes 6))
            in
            let fd =
              Unix.openfile tmp
                [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_EXCL ]
                0o600
            in
            let body = J.to_string_pretty document in
            let rec write_all off =
              if off < String.length body then
                write_all
                  (off
                  + Unix.write_substring fd body off
                      (String.length body - off))
            in
            (try
               write_all 0;
               Unix.fsync fd
             with Unix.Unix_error (e, _, _) ->
               Unix.close fd;
               (try Unix.unlink tmp with _ -> ());
               raise (Unix.Unix_error (e, "write", tmp)));
            Unix.close fd;
            Unix.rename tmp path;
            Ok ()
      with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e))

let save_auth_file codex_home auth =
  save_auth_json_file codex_home (auth_dot_json_to_json auth)

let load_auth_file codex_home =
  let path = auth_json_path codex_home in
  if not (Sys.file_exists path) then Ok None
  else
    try
      let ic = open_in_bin path in
      let body = really_input_string ic (in_channel_length ic) in
      close_in ic;
      match J.of_string body with
      | Error e ->
          Error ("failed to deserialize CLI auth from file: " ^ e)
      | Ok j -> (
          match auth_dot_json_of_json j with
          | Ok a -> Ok (Some a)
          | Error e ->
              Error ("failed to deserialize CLI auth from file: " ^ e))
    with Sys_error e -> Error e

(* compare_and_save (storage.rs/storage_commit.rs, file store):
   a refresh commit only lands when the stored root grant is
   still [expected]; another writer's generation is never
   overwritten.  When both grants resolve to ChatGPT, the
   document edit preserves other_sessions and unknown fields
   (replace_grant); otherwise the plain save shape is written. *)
let compare_and_save_auth_file codex_home ~expected ~auth =
  let path = auth_json_path codex_home in
  if not (Sys.file_exists path) then
    Error "Credentials changed before refresh commit."
  else
    try
      let ic = open_in_bin path in
      let body = really_input_string ic (in_channel_length ic) in
      close_in ic;
      match J.of_string body with
      | Error e ->
          Error ("failed to deserialize CLI auth from file: " ^ e)
      | Ok document -> (
          match auth_dot_json_of_json document with
          | Error e ->
              Error ("failed to deserialize CLI auth from file: " ^ e)
          | Ok current ->
              if current <> expected then
                Error "Credentials changed before refresh commit."
              else if
                effective_auth_mode expected = Some Chatgpt
                && effective_auth_mode auth = Some Chatgpt
              then
                let known =
                  [ "auth_mode"; "OPENAI_API_KEY"; "tokens"; "last_refresh";
                    "agent_identity"; "personal_access_token";
                    "bedrock_api_key"; "bedrock_access_keys" ]
                in
                let preserved =
                  match document with
                  | J.Obj fields ->
                      List.filter
                        (fun (name, _) -> not (List.mem name known))
                        fields
                  | _ -> []
                in
                let updated =
                  match auth_dot_json_to_json auth with
                  | J.Obj fields -> J.obj (fields @ preserved)
                  | other -> other
                in
                save_auth_json_file codex_home updated
              else save_auth_file codex_home auth)
    with Sys_error e -> Error e

(* login_with_api_key (manager.rs): stores only the API key. *)
let login_with_api_key codex_home api_key =
  save_auth_file codex_home
    { empty_auth with auth_mode = Some Api_key; openai_api_key = Some api_key }

(* logout, file store (manager.rs logout/logout_store): returns
   whether anything was removed. Token revocation sending is
   Codex_login_flow.revoke_auth_tokens. *)
let logout_file codex_home =
  let path = auth_json_path codex_home in
  if not (Sys.file_exists codex_home) then Ok false
  else if Sys.file_exists path then begin
    Unix.unlink path;
    Ok true
  end
  else Ok false

let read_openai_api_key_from_env () =
  match Sys.getenv_opt openai_api_key_env_var with
  | Some v when U.trim v <> "" -> Some (U.trim v)
  | _ -> None

let read_codex_access_token_from_env () =
  match Sys.getenv_opt codex_access_token_env_var with
  | Some v when U.trim v <> "" -> Some (U.trim v)
  | _ -> None

(* ---------- login status / logout wording (cli/src/login.rs) ---------- *)

(* safe_format_key *)
let safe_format_key key =
  let is_ascii = String.for_all (fun c -> Char.code c < 128) key in
  if String.length key <= 13 || not is_ascii then "***"
  else
    String.sub key 0 8 ^ "***"
    ^ String.sub key (String.length key - 5) 5

type login_status = { lines : string list; exit_code : int }

(* Pure core of run_login_status for a loaded auth (or None).
   Headers mode is unreachable from storage upstream. *)
let login_status_of_auth = function
  | None -> { lines = [ "Not logged in" ]; exit_code = 1 }
  | Some auth -> (
      match effective_auth_mode auth with
      | Some Api_key -> (
          match auth.openai_api_key with
          | Some key ->
              {
                lines =
                  [
                    Printf.sprintf "API key configured - %s"
                      (safe_format_key key);
                    api_key_authentication_notice;
                  ];
                exit_code = 0;
              }
          | None ->
              {
                lines = [ "Unexpected error retrieving API key: no API key" ];
                exit_code = 1;
              })
      | Some (Chatgpt | Chatgpt_auth_tokens) ->
          { lines = [ "Logged in using ChatGPT" ]; exit_code = 0 }
      | Some Agent_identity ->
          { lines = [ "Logged in using access token" ]; exit_code = 0 }
      | Some Personal_access_token ->
          {
            lines = [ "Logged in using personal access token" ];
            exit_code = 0;
          }
      | Some Bedrock_api_key ->
          {
            lines = [ "Logged in using Amazon Bedrock API key" ];
            exit_code = 0;
          }
      | Some Bedrock_access_keys ->
          {
            lines = [ "Logged in using Amazon Bedrock AWS access keys" ];
            exit_code = 0;
          }
      | Some Headers | None -> { lines = [ "Not logged in" ]; exit_code = 1 })

let logout_message removed =
  if removed then "Successfully logged out" else "Not logged in"

(* read_stdin_secret wording (cli/src/login.rs) *)
let with_api_key_terminal_message =
  "--with-api-key expects the API key on stdin. Try piping it, e.g. \
   `printenv OPENAI_API_KEY | codex login --with-api-key`."

let reading_api_key_message = "Reading API key from stdin..."
let no_api_key_message = "No API key provided via stdin."

let with_access_token_terminal_message =
  "--with-access-token expects the access token on stdin. Try piping \
   it, e.g. `printenv CODEX_ACCESS_TOKEN | codex login \
   --with-access-token`."

let reading_access_token_message = "Reading access token from stdin..."
let no_access_token_message = "No access token provided via stdin."

let api_key_saved_message =
  "API key saved. " ^ api_key_authentication_notice

(* print_login_server_start (cli/src/login.rs) *)
let login_server_start_message ~port ~auth_url =
  Printf.sprintf
    "Starting local login server on http://localhost:%d.\n\
     If your browser did not open, navigate to this URL to \
     authenticate:\n\n\
     %s\n\n\
     On a remote or headless machine? Use `codex login --device-auth` \
     instead."
    port auth_url

(* ---------- PKCE + authorize URL ----------
   login/src/oauth/pkce.rs, authorization.rs, server.rs
   build_authorize_url. The local callback server itself is a
   Codex_login_flow.run_login_server. *)

type pkce_codes = { code_verifier : string; code_challenge : string }

let generate_pkce () =
  (* Verifier: URL-safe base64 without padding of 64 random bytes;
     challenge: BASE64URL(SHA256(verifier)) without padding. *)
  let code_verifier = U.base64url_encode (U.random_bytes 64) in
  let code_challenge =
    U.base64url_encode (U.sha256 code_verifier)
  in
  { code_verifier; code_challenge }

let pkce_of_verifier code_verifier =
  {
    code_verifier;
    code_challenge = U.base64url_encode (U.sha256 code_verifier);
  }

(* generate_state: 32 random bytes, base64url no padding *)
let generate_state () = U.base64url_encode (U.random_bytes 32)

let build_authorize_url ~issuer ~client_id ~redirect_uri ~pkce ~state
    ?forced_chatgpt_workspace_ids ?workspace_login ?originator_value () =
  let originator_value =
    Option.value originator_value ~default:(originator ())
  in
  let extra =
    [
      ("id_token_add_organizations", "true");
      ("codex_cli_simplified_flow", "true");
      ("originator", originator_value);
    ]
  in
  let extra =
    match forced_chatgpt_workspace_ids with
    | Some ids -> extra @ [ ("allowed_workspace_id", String.concat "," ids) ]
    | None -> extra
  in
  (* workspace_login (server.rs): current_workspace_id, then
     login_hint / connection when present, in that order. *)
  let extra =
    match workspace_login with
    | None -> extra
    | Some (workspace_id, email, connection) ->
        let extra = extra @ [ ("current_workspace_id", workspace_id) ] in
        let extra =
          match email with
          | Some email -> extra @ [ ("login_hint", email) ]
          | None -> extra
        in
        (match connection with
        | Some connection -> extra @ [ ("connection", connection) ]
        | None -> extra)
  in
  let params =
    [
      ("response_type", "code");
      ("client_id", client_id);
      ("redirect_uri", redirect_uri);
      ("code_challenge", pkce.code_challenge);
      ("code_challenge_method", "S256");
      ("state", state);
      ("scope", authorize_scope);
    ]
    @ extra
  in
  Printf.sprintf "%s/oauth/authorize?%s" issuer (U.encode_query params)

let redirect_uri_for_port port =
  Printf.sprintf "http://127.0.0.1:%d/auth/callback" port

(* Callback validation (authorization.rs CallbackParameters::validate):
   state is checked before accepting a code or provider error. *)
type callback_error =
  | State_mismatch
  | Provider_error of { code : string; description : string option }
  | Missing_code

let validate_callback ~expected_state params =
  (* from_url assigns each recognized field in query order:
     a repeated parameter's last value wins. *)
  let get k =
    List.fold_left
      (fun acc (name, value) -> if name = k then Some value else acc)
      None params
  in
  if get "state" <> Some expected_state then Error State_mismatch
  else
    match get "error" with
    | Some code ->
        Error (Provider_error { code; description = get "error_description" })
    | None -> (
        match get "code" with
        | Some code when code <> "" -> Ok code
        | _ -> Error Missing_code)

(* ensure_workspace_allowed wording (login/src/server.rs):
   no restriction permits; a restriction (even an empty list)
   requires the chatgpt_account_id claim, then membership. *)
let workspace_claim_missing_message =
  "Login is restricted to a specific workspace, but the token did not \
   include an chatgpt_account_id claim."

let ensure_workspace_account_allowed forced_ids actual =
  match forced_ids with
  | None -> Ok ()
  | Some ids ->
      if List.mem actual ids then Ok ()
      else
        Error
          (Printf.sprintf "Login is restricted to workspace id(s) %s."
             (String.concat ", " ids))

let ensure_workspace_allowed forced_ids id_token_info =
  match forced_ids with
  | None -> Ok ()
  | Some _ -> (
      match id_token_info.chatgpt_account_id with
      | None -> Error workspace_claim_missing_message
      | Some account -> ensure_workspace_account_allowed forced_ids account)

(* Token exchange / refresh request bodies. Exchange is form
   encoded (TokenEncoding::Form, server.rs); refresh is JSON
   (TokenEncoding::Json, manager.rs request_chatgpt_token_refresh,
   45s timeout). Sending is Codex_login_flow. *)
let token_exchange_form ~client_id ~redirect_uri ~pkce ~code =
  U.encode_query
    [
      ("grant_type", "authorization_code");
      ("client_id", client_id);
      ("code", code);
      ("redirect_uri", redirect_uri);
      ("code_verifier", pkce.code_verifier);
    ]

let token_endpoint_of_issuer issuer =
  U.trim_end_matches '/' issuer ^ "/oauth/token"

let refresh_request_json ~client_id ~refresh_token =
  J.obj
    [
      ("client_id", J.str client_id);
      ("grant_type", J.str "refresh_token");
      ("refresh_token", J.str refresh_token);
    ]

(* oauth/client.rs RefreshReason::as_str + parameter order.
   JSON encoding collects into a BTreeMap (keys sort
   alphabetically on the wire); form encoding keeps order. *)
type oauth_refresh_reason =
  | Refresh_proactive_expiry
  | Refresh_scheduled
  | Refresh_unauthorized_recovery
  | Refresh_forced

let oauth_refresh_reason_to_string = function
  | Refresh_proactive_expiry -> "proactive_expiry"
  | Refresh_scheduled -> "scheduled"
  | Refresh_unauthorized_recovery -> "unauthorized_recovery"
  | Refresh_forced -> "forced"

let authorization_code_parameters ~client_id ~redirect_uri ~pkce ~code
    ~resource =
  [
    ("grant_type", "authorization_code");
    ("client_id", client_id);
    ("code", code);
    ("redirect_uri", redirect_uri);
    ("code_verifier", pkce.code_verifier);
  ]
  @ (match resource with Some r -> [ ("resource", r) ] | None -> [])

let token_exchange_form_with_resource ~client_id ~redirect_uri ~pkce ~code
    ~resource =
  U.encode_query
    (authorization_code_parameters ~client_id ~redirect_uri ~pkce ~code
       ~resource)

let refresh_parameters ~client_id ~refresh_token ~resource ~refresh_reason =
  [
    ("grant_type", "refresh_token");
    ("client_id", client_id);
    ("refresh_token", refresh_token);
  ]
  @ (match resource with Some r -> [ ("resource", r) ] | None -> [])
  @ (match refresh_reason with
     | Some reason ->
         [ ("refresh_reason", oauth_refresh_reason_to_string reason) ]
     | None -> [])

let refresh_request_json_with ~client_id ~refresh_token ~resource
    ~refresh_reason =
  J.obj
    (List.map
       (fun (k, v) -> (k, J.str v))
       (List.sort
          (fun (a, _) (b, _) -> String.compare a b)
          (refresh_parameters ~client_id ~refresh_token ~resource
             ~refresh_reason)))

let refresh_form_with ~client_id ~refresh_token ~resource ~refresh_reason =
  U.encode_query
    (refresh_parameters ~client_id ~refresh_token ~resource ~refresh_reason)

let refresh_token_endpoint provenance =
  match Sys.getenv_opt refresh_token_url_override_env_var with
  | Some url -> url
  | None -> (
      match provenance with
      | Some p -> token_endpoint_of_issuer p.issuer
      | None -> refresh_token_url)

(* ---------- refresh classification (manager.rs) ---------- *)

type refresh_failed_reason = Expired | Exhausted | Revoked | Other

let refresh_expired_message =
  "Your access token could not be refreshed because your refresh \
   token has expired. Please log out and sign in again."

let refresh_reused_message =
  "Your access token could not be refreshed because your refresh \
   token was already used. Please log out and sign in again."

let refresh_invalidated_message =
  "Your access token could not be refreshed because your refresh \
   token was revoked. Please log out and sign in again."

let refresh_unknown_message =
  "Your access token could not be refreshed. Please log out and \
   sign in again."

let refresh_account_mismatch_message =
  "Your access token could not be refreshed because you have since \
   logged out or signed in to another account. Please sign in again."

type refresh_failed = { reason : refresh_failed_reason; message : string }

let classify_refresh_token_failure ~code ~is_invalid_grant_bad_request =
  ignore is_invalid_grant_bad_request;
  let reason =
    match Option.map String.lowercase_ascii code with
    | Some "refresh_token_expired" -> Expired
    | Some "refresh_token_reused" -> Exhausted
    | Some "refresh_token_invalidated" -> Revoked
    | _ -> Other
  in
  let message =
    match reason with
    | Expired -> refresh_expired_message
    | Exhausted -> refresh_reused_message
    | Revoked -> refresh_invalidated_message
    | Other -> refresh_unknown_message
  in
  { reason; message }

type refresh_reason =
  | Proactive_expiry
  | Scheduled
  | Unauthorized_401
  | Forced

let oauth_refresh_reason_of_refresh_reason = function
  | Proactive_expiry -> Refresh_proactive_expiry
  | Scheduled -> Refresh_scheduled
  | Unauthorized_401 -> Refresh_unauthorized_recovery
  | Forced -> Refresh_forced

(* proactive_refresh_reason (manager.rs): refresh when the access
   token expires within 5 minutes, else when last_refresh is older
   than 8 days. *)
let proactive_refresh_reason ~now auth =
  match auth.tokens with
  | None -> None
  | Some tokens -> (
      match parse_jwt_expiration tokens.access_token with
      | Ok (Some exp) ->
          if
            Int64.to_float exp
            <= now
               +. float_of_int
                    (chatgpt_access_token_refresh_window_minutes * 60)
          then Some Proactive_expiry
          else None
      | _ -> (
          match auth.last_refresh with
          | Some last
            when last
                 < now
                   -. float_of_int (token_refresh_interval_days * 86400) ->
              Some Scheduled
          | _ -> None))

(* ---------- device code flow (login/src/device_code_auth.rs) ----------
   Payloads, endpoints and prompt verbatim; polling execution is
   Codex_login_flow.poll_for_token. *)

type device_code = {
  verification_url : string;
  user_code : string;
  device_auth_id : string;
  interval : int;
}

let device_api_base_url issuer =
  U.trim_end_matches '/' issuer ^ "/api/accounts"

let device_usercode_url issuer = device_api_base_url issuer ^ "/deviceauth/usercode"
let device_token_url issuer = device_api_base_url issuer ^ "/deviceauth/token"
let device_verification_url issuer =
  U.trim_end_matches '/' issuer ^ "/codex/device"

let device_redirect_uri issuer =
  U.trim_end_matches '/' issuer ^ "/deviceauth/callback"

let device_usercode_request_json ~client_id =
  J.obj [ ("client_id", J.str client_id) ]

let device_token_poll_request_json ~device_auth_id ~user_code =
  J.obj
    [
      ("device_auth_id", J.str device_auth_id);
      ("user_code", J.str user_code);
    ]

let device_code_not_enabled_message =
  "device code login is not enabled for this Codex server. Use the \
   browser login or verify the server URL."

let device_auth_timeout_message = "device auth timed out after 15 minutes"
let device_auth_max_wait_seconds = 15 * 60

let device_code_prompt ~version ~verification_url ~code =
  let ansi_blue = "\x1b[94m" and ansi_gray = "\x1b[90m" and ansi_reset = "\x1b[0m" in
  Printf.sprintf
    "\nWelcome to Codex [v%s%s%s]\n%sOpenAI's command-line coding \
     agent%s\n\nFollow these steps to sign in with ChatGPT using \
     device code authorization:\n\n1. Open this link in your browser \
     and sign in to your account\n   %s%s%s\n\n2. Enter this one-time \
     code %s(expires in 15 minutes)%s\n   %s%s%s\n\n%sContinue only if \
     you started this login in Codex. If a website or another person \
     gave you this code, cancel.%s\n"
    ansi_gray version ansi_reset ansi_gray ansi_reset ansi_blue
    verification_url ansi_reset ansi_gray ansi_reset ansi_blue code
    ansi_reset ansi_gray ansi_reset

(* ---------- 401 recovery predicates (manager.rs) ---------- *)

(* CodexAuth::supports_unauthorized_recovery: Chatgpt,
   ChatgptAuthTokens and Headers only. API key / PAT / bedrock /
   agent-identity auth bubbles the 401 to the user. *)
let supports_unauthorized_recovery auth =
  match effective_auth_mode auth with
  | Some (Chatgpt | Chatgpt_auth_tokens | Headers) -> true
  | _ -> false

let is_personal_access_token_auth auth =
  effective_auth_mode auth = Some Personal_access_token

(* CodexAuth::get_account_id for the stored ChatGPT tokens. *)
let account_id_of_auth auth =
  match auth.tokens with
  | Some tokens -> (
      match tokens.account_id with
      | Some _ as id -> id
      | None -> tokens.id_token.chatgpt_account_id)
  | None -> None

(* request_chatgpt_token_refresh rejection permanence: permanent
   iff status 401, the classified reason is not Other, or the
   invalid_grant 400 shape; otherwise transient
   "Failed to refresh token: {status}". *)
let refresh_rejection_is_permanent ~status ~code =
  let is_invalid_grant_bad_request =
    status = 400
    && match code with
       | Some c -> String.lowercase_ascii c = "invalid_grant"
       | None -> false
  in
  let failed =
    classify_refresh_token_failure ~code ~is_invalid_grant_bad_request
  in
  ( status = 401 || failed.reason <> Other || is_invalid_grant_bad_request,
    failed )
