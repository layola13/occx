(* `codex mcp list` / `codex mcp get` text rendering
   (cli/src/mcp_cmd.rs run_list/run_get, utils/cli
   format_env_display.rs, protocol McpAuthStatus Display),
   transcribed as library decisions for the cli/root dispatch
   (cfg-263).  JSON forms already byte-match; this module owns
   the text forms: Auth column Display spelling and padding,
   env values masked as KEY=*****, the http_headers_helper and
   remove: lines in get output. *)

(* format_env_display: env pairs sorted by key, then env_vars in
   order, every value masked; "-" when empty. *)
let format_env_display ~env ~env_vars =
  let parts =
    (match env with
    | None -> []
    | Some pairs ->
        List.map
          (fun (key, _) -> key ^ "=*****")
          (List.sort
             (fun (a, _) (b, _) -> String.compare a b)
             pairs))
    @ List.map (fun var -> var ^ "=*****") env_vars
  in
  match parts with [] -> "-" | _ -> String.concat ", " parts

(* McpAuthStatus Display (protocol.rs); input is the serde
   snake_case spelling used in --json output. *)
let auth_status_display = function
  | "unknown" -> "Unknown"
  | "unsupported" -> "Unsupported"
  | "not_logged_in" -> "Not logged in"
  | "bearer_token" -> "Bearer token"
  | "oauth" -> "OAuth"
  | other -> other

(* format_mcp_status *)
let mcp_status_display ~enabled ~disabled_reason =
  if enabled then "enabled"
  else
    match disabled_reason with
    | Some reason -> "disabled: " ^ reason
    | None -> "disabled"

type stdio_row = {
  stdio_name : string;
  stdio_command : string;
  stdio_args : string list;
  stdio_env : (string * string) list option;
  stdio_env_vars : string list;
  stdio_cwd : string option;
  stdio_enabled : bool;
  stdio_disabled_reason : string option;
  stdio_auth_status : string;
}

type http_row = {
  http_name : string;
  http_url : string;
  http_bearer_token_env_var : string option;
  http_enabled : bool;
  http_disabled_reason : string option;
  http_auth_status : string;
}

(* Column widths are the max byte length of header and cells
   (Rust str::len); every cell is left-padded to its width and
   columns are joined by two spaces, including a padded final
   column. *)
let render_table headers rows =
  let widths =
    Array.of_list (List.map String.length headers)
  in
  List.iter
    (fun row ->
      List.iteri
        (fun i cell ->
          widths.(i) <- max widths.(i) (String.length cell))
        row)
    rows;
  let render_row row =
    String.concat "  "
      (List.mapi
         (fun i cell ->
           cell
           ^ String.make
               (max 0 (widths.(i) - String.length cell))
               ' ')
         row)
  in
  String.concat "\n" (List.map render_row (headers :: rows))

let dash_if_empty = function "" -> "-" | text -> text

let render_mcp_list ~stdio ~http =
  if stdio = [] && http = [] then
    "No MCP servers configured yet. Try `codex mcp add my-tool \
     -- my-command`."
  else
    let stdio_table =
      match stdio with
      | [] -> None
      | rows ->
          Some
            (render_table
               [ "Name"; "Command"; "Args"; "Env"; "Cwd";
                 "Status"; "Auth" ]
               (List.map
                  (fun row ->
                    [
                      row.stdio_name;
                      row.stdio_command;
                      (match row.stdio_args with
                      | [] -> "-"
                      | args -> String.concat " " args);
                      format_env_display ~env:row.stdio_env
                        ~env_vars:row.stdio_env_vars;
                      dash_if_empty
                        (Option.value row.stdio_cwd ~default:"");
                      mcp_status_display
                        ~enabled:row.stdio_enabled
                        ~disabled_reason:
                          row.stdio_disabled_reason;
                      auth_status_display row.stdio_auth_status;
                    ])
                  rows))
    in
    let http_table =
      match http with
      | [] -> None
      | rows ->
          Some
            (render_table
               [ "Name"; "Url"; "Bearer Token Env Var";
                 "Status"; "Auth" ]
               (List.map
                  (fun row ->
                    [
                      row.http_name;
                      row.http_url;
                      Option.value row.http_bearer_token_env_var
                        ~default:"-";
                      mcp_status_display ~enabled:row.http_enabled
                        ~disabled_reason:row.http_disabled_reason;
                      auth_status_display row.http_auth_status;
                    ])
                  rows))
    in
    String.concat "\n\n"
      (List.filter_map Fun.id [ stdio_table; http_table ])

type get_transport =
  | Get_stdio of {
      command : string;
      args : string list;
      env : (string * string) list option;
      env_vars : string list;
      cwd : string option;
    }
  | Get_http of {
      url : string;
      bearer_token_env_var : string option;
      http_headers : (string * string) list option;
      env_http_headers : (string * string) list option;
      http_headers_helper : bool;
      http_headers_helper_env_vars : string list;
    }

type get_server = {
  get_name : string;
  get_enabled : bool;
  get_disabled_reason : string option;
  get_enabled_tools : string list option;
  get_disabled_tools : string list option;
  get_transport : get_transport;
  get_startup_timeout_sec : float option;
  get_tool_timeout_sec : float option;
  get_default_tools_approval_mode : string option;
  (* active user profile layer file when the server is defined
     there; switches the remove: line to the profile note *)
  get_profile_settings_file : string option;
}

(* Rust f64 Display: integral values print without a fraction. *)
let format_timeout_sec value =
  if value = Float.floor value && Float.abs value < 1e15 then
    string_of_int (int_of_float value)
  else
    let text = string_of_float value in
    if String.ends_with ~suffix:"." text then
      String.sub text 0 (String.length text - 1)
    else text

let render_mcp_get server =
  if not server.get_enabled then
    match server.get_disabled_reason with
    | Some reason ->
        Printf.sprintf "%s (disabled: %s)" server.get_name reason
    | None -> server.get_name ^ " (disabled)"
  else
    let lines = ref [ server.get_name ] in
    let add line = lines := line :: !lines in
    add
      (Printf.sprintf "  enabled: %s"
         (string_of_bool server.get_enabled));
    let format_tool_list = function
      | Some [] -> "[]"
      | Some tools -> String.concat ", " tools
      | None -> "-"
    in
    (match server.get_enabled_tools with
    | Some _ ->
        add
          ("  enabled_tools: "
          ^ format_tool_list server.get_enabled_tools)
    | None -> ());
    (match server.get_disabled_tools with
    | Some _ ->
        add
          ("  disabled_tools: "
          ^ format_tool_list server.get_disabled_tools)
    | None -> ());
    (match server.get_transport with
    | Get_stdio { command; args; env; env_vars; cwd } ->
        add "  transport: stdio";
        add ("  command: " ^ command);
        add
          ("  args: "
          ^ match args with
            | [] -> "-"
            | _ -> String.concat " " args);
        add
          ("  cwd: "
          ^ dash_if_empty (Option.value cwd ~default:""));
        add ("  env: " ^ format_env_display ~env ~env_vars)
    | Get_http
        {
          url;
          bearer_token_env_var;
          http_headers;
          env_http_headers;
          http_headers_helper;
          http_headers_helper_env_vars;
        } ->
        add "  transport: streamable_http";
        add ("  url: " ^ url);
        add
          ("  bearer_token_env_var: "
          ^ Option.value bearer_token_env_var ~default:"-");
        let masked_pairs = function
          | Some pairs when pairs <> [] ->
              String.concat ", "
                (List.map
                   (fun (key, _) -> key ^ "=*****")
                   (List.sort
                      (fun (a, _) (b, _) -> String.compare a b)
                      pairs))
          | _ -> "-"
        in
        add ("  http_headers: " ^ masked_pairs http_headers);
        let env_pairs = function
          | Some pairs when pairs <> [] ->
              String.concat ", "
                (List.map
                   (fun (key, var) -> key ^ "=" ^ var)
                   (List.sort
                      (fun (a, _) (b, _) -> String.compare a b)
                      pairs))
          | _ -> "-"
        in
        add
          ("  env_http_headers: " ^ env_pairs env_http_headers);
        add
          ("  http_headers_helper: "
          ^ if http_headers_helper then "<redacted>" else "-");
        if http_headers_helper then
          add
            ("  http_headers_helper_env_vars: "
            ^ match http_headers_helper_env_vars with
              | [] -> "-"
              | names -> String.concat ", " names));
    (match server.get_startup_timeout_sec with
    | Some timeout ->
        add
          ("  startup_timeout_sec: "
          ^ format_timeout_sec timeout)
    | None -> ());
    (match server.get_tool_timeout_sec with
    | Some timeout ->
        add ("  tool_timeout_sec: " ^ format_timeout_sec timeout)
    | None -> ());
    (match server.get_default_tools_approval_mode with
    | Some mode -> add ("  default_tools_approval_mode: " ^ mode)
    | None -> ());
    (match server.get_profile_settings_file with
    | Some file ->
        add ("  profile settings: " ^ file);
        add
          "  removal scope: `codex mcp remove` only edits the \
           global config."
    | None ->
        add ("  remove: codex mcp remove " ^ server.get_name));
    String.concat "\n" (List.rev !lines)

(* ---------- mcp login/logout gates (cli/src/mcp_cmd.rs) ----------
   Decision order transcribed 1:1; credential storage and the
   OAuth flow itself stay with the provider/root caller.
   Oracle-probed fix round 12: login on a stdio server and
   logout on a stdio server are rc1 errors (occx binary still
   answers the not-wired / removed lines). *)

type mcp_server_auth_kind = Auth_oauth | Auth_chatgpt | Auth_ema

(* ensure_oauth_storage_enabled (rmcp-client oauth.rs): the
   first gate in run_login, before the server lookup. *)
let mcp_oauth_storage_disabled_error =
  "Error: local MCP OAuth credential storage is disabled by \
   `mcp_oauth_credentials_store`"

(* run_login gate: storage, then existence, then EMA, then
   transport.  Ok () means proceed to discovery/flow. *)
let mcp_login_gate ~store_disabled ~name ~server =
  if store_disabled then Error mcp_oauth_storage_disabled_error
  else
    match server with
    | None ->
        Error (Printf.sprintf "Error: No MCP server named '%s' found." name)
    | Some (Auth_ema, _) ->
        Error
          "Error: Enterprise MCP authorization is managed by Codex \
           account sign-in. Open Codex to sign in."
    | Some (_, false) ->
        Error
          "Error: OAuth login is only supported for streamable HTTP \
           servers."
    | Some (_, true) -> Ok ()

let mcp_login_success_line name =
  Printf.sprintf "Successfully logged in to MCP server '%s'." name

type mcp_logout_action =
  | Logout_skip_disabled
  | Logout_enterprise
  | Logout_delete_tokens

(* run_logout gate: existence first (wording differs from
   login: "found in configuration"), then the disabled-store
   skip line, then EMA, then transport. *)
let mcp_logout_gate ~store_disabled ~name ~server =
  match server with
  | None ->
      Error
        (Printf.sprintf
           "Error: No MCP server named '%s' found in configuration."
           name)
  | Some _ when store_disabled -> Ok Logout_skip_disabled
  | Some (Auth_ema, _) -> Ok Logout_enterprise
  | Some (_, false) ->
      Error
        "Error: OAuth logout is only supported for streamable_http \
         transports."
  | Some (_, true) -> Ok Logout_delete_tokens

let mcp_logout_skip_line name =
  Printf.sprintf
    "Skipped deleting OAuth credentials for '%s' because local MCP \
     OAuth storage is disabled."
    name

let mcp_logout_removed_line name =
  Printf.sprintf "Removed OAuth credentials for '%s'." name

let mcp_logout_none_stored_line name =
  Printf.sprintf "No OAuth credentials stored for '%s'." name

let mcp_logout_enterprise_removed_line name =
  Printf.sprintf
    "Removed the shared enterprise authorization used by EMA MCP \
     servers (selected via '%s')."
    name

let mcp_logout_enterprise_none_line =
  "No shared enterprise authorization is stored."

(* Auth column when no stored-credential discovery has run:
   disabled and stdio servers are Unsupported, a bearer env
   var is Bearer <redacted>, a plain HTTP server is Unknown
   (compute_auth_statuses error/empty arms read Unknown;
   oracle list probe fix round 12).  Input/output are the
   serde spellings auth_status_display consumes. *)
let default_auth_status ~enabled ~is_http ~bearer_token_env_var =
  if not enabled then "unsupported"
  else if not is_http then "unsupported"
  else if bearer_token_env_var <> None then "bearer_token"
  else "unknown"

(* ---------- decoded-server adapters (fix round 13) ----------
   One-call supply for the root/cli dispatch: the decoded
   Codex_config_toml_types.mcp_server_config list in, the exact
   `mcp list` / `mcp get` text or --json bytes out.  Root's own
   renderer still hardcodes Auth "unsupported" lowercase, drops
   http_headers_helper from the JSON transport, prints integral
   timeouts as 5 instead of serde_json's 5.0, and omits the
   helper/remove lines in get text (cfg-263, oracle-probed
   round 13); calling these flips all of that at once.
   disabled_reason is always null here: it is computed from
   requirements/feature policy upstream, never read from the
   config table (oracle: disabled_reason="because" in config
   still answers null / "(disabled)"). *)

module Cfg = Codex_config_toml_types
module Toml = Codex_toml
module Json = Codex_config_cloud_bundle_delivery

let raw_string (server : Cfg.mcp_server_config) key =
  match Toml.get key server.Cfg.raw with
  | Some (Toml.String value) -> Some value
  | _ -> None

let raw_string_list (server : Cfg.mcp_server_config) key =
  match Toml.get key server.Cfg.raw with
  | Some (Toml.Array items) ->
      List.filter_map
        (function Toml.String value -> Some value | _ -> None)
        items
  | _ -> []

let mcp_server_auth_kind_of server =
  match raw_string server "auth" with
  | Some "chatgpt" -> Auth_chatgpt
  | Some "ema_auth" -> Auth_ema
  | _ -> Auth_oauth

let sorted_servers servers =
  List.sort
    (fun (a : Cfg.mcp_server_config) b -> String.compare a.name b.name)
    servers

let auth_status_of_server server =
  default_auth_status ~enabled:server.Cfg.enabled
    ~is_http:(server.Cfg.url <> None)
    ~bearer_token_env_var:server.Cfg.bearer_token_env_var

let mcp_list_text_of_servers servers =
  let servers = sorted_servers servers in
  let stdio, http =
    List.partition
      (fun (s : Cfg.mcp_server_config) -> s.url = None)
      servers
  in
  render_mcp_list
    ~stdio:
      (List.map
         (fun (s : Cfg.mcp_server_config) ->
           {
             stdio_name = s.name;
             stdio_command = Option.value s.command ~default:"-";
             stdio_args = s.args;
             stdio_env = (if s.env = [] then None else Some s.env);
             stdio_env_vars = s.env_vars;
             stdio_cwd = s.cwd;
             stdio_enabled = s.enabled;
             stdio_disabled_reason = None;
             stdio_auth_status = auth_status_of_server s;
           })
         stdio)
    ~http:
      (List.map
         (fun (s : Cfg.mcp_server_config) ->
           {
             http_name = s.name;
             http_url = Option.value s.url ~default:"-";
             http_bearer_token_env_var = s.bearer_token_env_var;
             http_enabled = s.enabled;
             http_disabled_reason = None;
             http_auth_status = auth_status_of_server s;
           })
         http)

let get_server_of_decoded (s : Cfg.mcp_server_config) =
  {
    get_name = s.name;
    get_enabled = s.enabled;
    get_disabled_reason = None;
    get_enabled_tools = s.enabled_tools;
    get_disabled_tools = s.disabled_tools;
    get_transport =
      (match s.url with
      | Some url ->
          Get_http
            {
              url;
              bearer_token_env_var = s.bearer_token_env_var;
              http_headers =
                (if s.http_headers = [] then None
                 else Some s.http_headers);
              env_http_headers =
                (if s.env_http_headers = [] then None
                 else Some s.env_http_headers);
              http_headers_helper =
                raw_string s "http_headers_helper" <> None;
              http_headers_helper_env_vars =
                raw_string_list s "http_headers_helper_env_vars";
            }
      | None ->
          Get_stdio
            {
              command = Option.value s.command ~default:"";
              args = s.args;
              env = (if s.env = [] then None else Some s.env);
              env_vars = s.env_vars;
              cwd = s.cwd;
            });
    get_startup_timeout_sec = s.startup_timeout_sec;
    get_tool_timeout_sec = s.tool_timeout_sec;
    get_default_tools_approval_mode =
      raw_string s "default_tools_approval_mode";
    get_profile_settings_file = None;
  }

let mcp_get_text_of_servers ~name servers =
  match
    List.find_opt
      (fun (s : Cfg.mcp_server_config) -> s.name = name)
      servers
  with
  | None ->
      Error (Printf.sprintf "No MCP server named '%s' found." name)
  | Some server -> Ok (render_mcp_get (get_server_of_decoded server))

(* --json forms (mcp_cmd.rs McpServerListEntry / get entry serde
   shapes): transport is externally tagged by "type", empty
   header/env maps serialize as null, http_headers_helper is
   "<redacted>" or null, timeouts are serde_json f64 (5.0). *)
let json_string_opt = function
  | Some value -> Json.Json_string value
  | None -> Json.Json_null

let json_pairs_opt = function
  | [] -> Json.Json_null
  | pairs ->
      Json.Json_object
        (List.map (fun (k, v) -> (k, Json.Json_string v)) pairs)

let json_string_list_opt = function
  | Some values ->
      Json.Json_array (List.map (fun v -> Json.Json_string v) values)
  | None -> Json.Json_null

let json_timeout_opt = function
  | Some value -> (
      match
        Codex_config_ecma_regexp_json_rendering.ryu_format_finite value
      with
      | Some text -> Json.Json_number text
      | None -> Json.Json_null)
  | None -> Json.Json_null

let mcp_transport_json_of_server (s : Cfg.mcp_server_config) =
  match s.url with
  | Some url ->
      Json.Json_object
        [
          ("type", Json.Json_string "streamable_http");
          ("url", Json.Json_string url);
          ("bearer_token_env_var", json_string_opt s.bearer_token_env_var);
          ("http_headers", json_pairs_opt s.http_headers);
          ("env_http_headers", json_pairs_opt s.env_http_headers);
          ( "http_headers_helper",
            match raw_string s "http_headers_helper" with
            | Some _ -> Json.Json_string "<redacted>"
            | None -> Json.Json_null );
        ]
  | None ->
      Json.Json_object
        [
          ("type", Json.Json_string "stdio");
          ( "command",
            Json.Json_string (Option.value s.command ~default:"") );
          ( "args",
            Json.Json_array
              (List.map (fun a -> Json.Json_string a) s.args) );
          ("env", json_pairs_opt s.env);
          ( "env_vars",
            Json.Json_array
              (List.map (fun v -> Json.Json_string v) s.env_vars) );
          ("cwd", json_string_opt s.cwd);
        ]

let mcp_list_json_of_servers servers =
  Json.json_to_string_pretty
    (Json.Json_array
       (List.map
          (fun (s : Cfg.mcp_server_config) ->
            Json.Json_object
              [
                ("name", Json.Json_string s.name);
                ("enabled", Json.Json_bool s.enabled);
                ("disabled_reason", Json.Json_null);
                ("transport", mcp_transport_json_of_server s);
                ( "startup_timeout_sec",
                  json_timeout_opt s.startup_timeout_sec );
                ("tool_timeout_sec", json_timeout_opt s.tool_timeout_sec);
                ( "auth_status",
                  Json.Json_string (auth_status_of_server s) );
              ])
          (sorted_servers servers)))

let mcp_get_json_of_servers ~name servers =
  match
    List.find_opt
      (fun (s : Cfg.mcp_server_config) -> s.name = name)
      servers
  with
  | None ->
      Error (Printf.sprintf "No MCP server named '%s' found." name)
  | Some s ->
      Ok
        (Json.json_to_string_pretty
           (Json.Json_object
              [
                ("name", Json.Json_string s.name);
                ("enabled", Json.Json_bool s.enabled);
                ("disabled_reason", Json.Json_null);
                ("transport", mcp_transport_json_of_server s);
                ("enabled_tools", json_string_list_opt s.enabled_tools);
                ("disabled_tools", json_string_list_opt s.disabled_tools);
                ( "startup_timeout_sec",
                  json_timeout_opt s.startup_timeout_sec );
                ("tool_timeout_sec", json_timeout_opt s.tool_timeout_sec);
              ]))

(* login/logout gates over the decoded list: store_disabled is
   config.mcp_oauth_credentials_store = Disabled (source-newer
   variant, cfg-284; oracle rejects it at bootstrap). *)
let gate_server_of_servers ~name servers =
  match
    List.find_opt
      (fun (s : Cfg.mcp_server_config) -> s.name = name)
      servers
  with
  | None -> None
  | Some s -> Some (mcp_server_auth_kind_of s, s.url <> None)

let mcp_login_gate_of_servers ~store_disabled ~name servers =
  mcp_login_gate ~store_disabled ~name
    ~server:(gate_server_of_servers ~name servers)

let mcp_logout_gate_of_servers ~store_disabled ~name servers =
  mcp_logout_gate ~store_disabled ~name
    ~server:(gate_server_of_servers ~name servers)

let mcp_store_disabled_of_config (config : Cfg.config_toml) =
  match config.mcp_oauth_credentials_store with
  | Some Cfg.Oauth_disabled -> true
  | _ -> false
