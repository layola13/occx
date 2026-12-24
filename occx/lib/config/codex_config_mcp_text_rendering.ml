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
