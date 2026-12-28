(* Turn engine root wiring (differential fix round 2).

   One user prompt -> Responses streaming round(s) over the
   sqrequest transport -> agent text / tool calls -> rollout
   (caller records).  Provider-side entry points driven here:

   - Auth.set_default_originator / set_user_agent_suffix at
     surface entry (exec: "codex_exec", TUI: "codex-tui",
     app-server: "codex_cli_rs" default).
   - Resp.assemble_exec_request per round (client_metadata,
     prompt_cache_key, beta/window/turn-metadata/session/
     originator/user-agent headers).
   - Transport retry options with on_retry: the caller is
     notified ("Reconnecting... n/max (...)") and partial
     accumulators from the failed attempt are reset before
     the reconnect replays the stream.
   - Unauthorized_recovery.stream_responses when stored
     ChatGPT auth is in play: 401 -> reload -> refresh ->
     retry with headers rebuilt from the refreshed auth.
   - Auth_modes.run_login_status / run_logout for the cli
     driver effects, with protocol login_status_entry
     wording cross-checked at the root.

   Transport reuse is sqrequest (no opencode semantics);
   the companion binary is resolved beside the executable
   or at ~/.opencode/bin/sqrequest when the provider
   transport has no explicit path. *)

module Cfg = Codex_config.Codex_config_toml_types
module Resp = Codex_provider.Codex_responses
module Sse = Codex_provider.Codex_sse
module Transport = Codex_provider.Codex_transport
module Auth = Codex_provider.Codex_auth
module Auth_modes = Codex_provider.Codex_auth_modes
module Recovery = Codex_provider.Codex_unauthorized_recovery
module Api_error = Codex_provider.Codex_api_error
module J = Codex_provider.Codex_json

(* ---- surface identity ---- *)

let set_originator value =
  match Auth.set_default_originator value with
  | Ok () -> ()
  | Error _ -> ()

let set_user_agent_suffix value = Auth.set_user_agent_suffix value

(* sqrequest companion default path: beside the running
   binary first, then ~/.opencode/bin/sqrequest (the ococ
   install location).  An explicit OCCX_SQREQUEST_PATH
   always wins; the provider transport reads it. *)
let resolve_sqrequest_companion () =
  match Sys.getenv_opt "OCCX_SQREQUEST_PATH" with
  | Some path when path <> "" -> ()
  | _ ->
      let executable path =
        try
          Unix.access path [ Unix.X_OK ];
          true
        with Unix.Unix_error _ -> false
      in
      let beside =
        Filename.concat (Filename.dirname Sys.executable_name) "sqrequest"
      in
      let installed =
        match Sys.getenv_opt "HOME" with
        | Some home -> Filename.concat home ".opencode/bin/sqrequest"
        | None -> ""
      in
      if executable beside then Unix.putenv "OCCX_SQREQUEST_PATH" beside
      else if installed <> "" && executable installed then
        Unix.putenv "OCCX_SQREQUEST_PATH" installed

type provider_target = {
  base_url : string;
  headers : (string * string) list;
  model : string;
  (* stored-auth snapshot for 401 recovery; None for env-key
     and custom-provider targets *)
  stored_auth : Auth.auth_dot_json option;
  codex_home : string;
  store_mode : Auth_modes.auth_credentials_store_mode;
  request_max_retries : int;
  stream_max_retries : int;
}

let env_nonempty name =
  match Sys.getenv_opt name with
  | Some v when String.trim v <> "" -> Some (String.trim v)
  | _ -> None

let store_mode_of_config (config : Cfg.config_toml) =
  match config.cli_auth_credentials_store with
  | Some Cfg.File -> Auth_modes.File
  | Some Cfg.Keyring -> Auth_modes.Keyring
  | Some Cfg.Auto -> Auth_modes.Auto
  | Some Cfg.Ephemeral -> Auth_modes.Ephemeral
  | None -> Auth_modes.File

(* Resolve where requests go and with what auth, from the layered
   config.  Custom [model_providers.<id>] wins; the built-in
   openai provider falls back to env keys, then stored auth
   (API key -> api.openai.com, ChatGPT tokens -> chatgpt.com
   backend, account id header). *)
let resolve_provider ~codex_home (config : Cfg.config_toml) =
  let model =
    match config.model with
    | Some m -> m
    | None -> "gpt-6.3-astra"
  in
  let provider_id = Option.value config.model_provider ~default:"openai" in
  let base_target =
    {
      base_url = Resp.api_openai_base_url;
      headers = [];
      model;
      stored_auth = None;
      codex_home;
      store_mode = store_mode_of_config config;
      request_max_retries = Resp.default_request_max_retries;
      stream_max_retries = Resp.default_stream_max_retries;
    }
  in
  match
    List.find_opt
      (fun (p : Cfg.model_provider_info) -> p.id = provider_id)
      config.model_providers
  with
  | Some p ->
      if p.wire_api = "chat" then Error Resp.chat_wire_api_removed_error
      else
        let base_url =
          match p.base_url with
          | Some u -> u
          | None -> Resp.api_openai_base_url
        in
        (* bearer_auth_for_provider (model-provider/src/auth.rs):
           env_key api_key first (a set-but-missing env var is
           an EnvVar error, never a fallthrough), then
           experimental_bearer_token as the bearer. *)
        let auth_headers =
          match p.env_key with
          | Some env_name -> (
              match env_nonempty env_name with
              | Some key -> Ok [ ("authorization", "Bearer " ^ key) ]
              | None ->
                  Error
                    (Printf.sprintf
                       "Missing environment variable: `%s`.%s" env_name
                       (match p.env_key_instructions with
                       | Some i -> "\n" ^ i
                       | None -> "")))
          | None -> (
              match p.experimental_bearer_token with
              | Some token ->
                  Ok [ ("authorization", "Bearer " ^ token) ]
              | None -> Ok [])
        in
        (match auth_headers with
        | Error _ as e -> e
        | Ok auth_headers ->
        let env_headers =
          List.filter_map
            (fun (header, env_name) ->
              Option.map (fun v -> (header, v)) (env_nonempty env_name))
            p.env_http_headers
        in
        Ok
          {
            base_target with
            base_url;
            headers = auth_headers @ p.http_headers @ env_headers;
            request_max_retries =
              Option.value
                (Option.map Int64.to_int p.request_max_retries)
                ~default:Resp.default_request_max_retries;
            stream_max_retries =
              Option.value
                (Option.map Int64.to_int p.stream_max_retries)
                ~default:Resp.default_stream_max_retries;
          })
  | None ->
      if provider_id <> "openai" then
        Error
          (Printf.sprintf "model provider `%s` not found" provider_id)
      else
        let from_env =
          match env_nonempty "OPENAI_API_KEY" with
          | Some _ as k -> k
          | None -> env_nonempty "CODEX_API_KEY"
        in
        (match from_env with
        | Some key ->
            Ok
              {
                base_target with
                base_url =
                  Option.value config.openai_base_url
                    ~default:Resp.api_openai_base_url;
                headers = [ ("authorization", "Bearer " ^ key) ];
              }
        | None -> (
            match
              Auth_modes.load_auth ~codex_home
                ~mode:base_target.store_mode
            with
            | Error e -> Error e
            | Ok None ->
                Error
                  "not logged in: run `codex login` or set \
                   OPENAI_API_KEY"
            | Ok (Some auth) -> (
                match (auth.openai_api_key, auth.tokens) with
                | Some key, _ ->
                    Ok
                      {
                        base_target with
                        base_url =
                          Option.value config.openai_base_url
                            ~default:Resp.api_openai_base_url;
                        headers = [ ("authorization", "Bearer " ^ key) ];
                        stored_auth = Some auth;
                      }
                | None, Some tokens ->
                    Ok
                      {
                        base_target with
                        base_url =
                          (match config.chatgpt_base_url with
                          | Some u ->
                              Resp.url_for_path ~base_url:u
                                ~query_params:[] "codex"
                          | None -> Resp.chatgpt_codex_base_url);
                        headers =
                          Resp.bearer_auth_headers
                            ~token:(Some tokens.access_token)
                            ~account_id:tokens.account_id
                            ~is_fedramp_account:false;
                        stored_auth = Some auth;
                      }
                | None, None ->
                    Error
                      "not logged in: run `codex login` or set \
                       OPENAI_API_KEY")))

(* Headers rebuilt from a (possibly refreshed) stored auth
   snapshot, for the 401 recovery retry. *)
let headers_of_stored_auth target auth =
  match auth with
  | Some auth -> (
      match (auth.Auth.openai_api_key, auth.tokens) with
      | Some key, _ -> [ ("authorization", "Bearer " ^ key) ]
      | None, Some tokens ->
          Resp.bearer_auth_headers ~token:(Some tokens.access_token)
            ~account_id:tokens.account_id ~is_fedramp_account:false
      | None, None -> target.headers)
  | None -> target.headers

(* ---- login status / logout / restrictions ---- *)

(* cli driver auth_status effect: stored mode only
   (CODEX_API_KEY env is not consulted upstream for status). *)
let auth_status ~codex_home (config : Cfg.config_toml) =
  match
    Auth_modes.load_auth ~codex_home ~mode:(store_mode_of_config config)
  with
  | Error e -> Error e
  | Ok None -> Ok `Not_logged_in
  | Ok (Some auth) -> (
      match Auth.effective_auth_mode auth with
      | Some Auth.Api_key -> Ok `Api_key
      | Some (Auth.Chatgpt | Auth.Chatgpt_auth_tokens) -> Ok `Chatgpt
      | Some Auth.Agent_identity -> Ok `Access_token
      | Some Auth.Personal_access_token -> Ok `Personal_access_token
      | Some Auth.Bedrock_api_key -> Ok `Bedrock_api_key
      | Some Auth.Bedrock_access_keys -> Ok `Bedrock_aws_keys
      | Some Auth.Headers | None -> Ok `Not_logged_in)

let run_login_status ~codex_home (config : Cfg.config_toml) =
  Auth_modes.run_login_status ~codex_home
    ~mode:(store_mode_of_config config)

let run_logout ~codex_home (config : Cfg.config_toml) =
  Auth_modes.run_logout ~codex_home ~mode:(store_mode_of_config config)

let logout_removed ~codex_home (config : Cfg.config_toml) =
  Auth_modes.delete_auth_for_logout ~codex_home
    ~mode:(store_mode_of_config config)

(* enforce_login_restrictions (login/src/auth/manager.rs):
   forced_login_method / forced_chatgpt_workspace_id against
   the stored login (CODEX_API_KEY env counts as API key);
   a violation logs out and errors with the upstream
   message, printed bare by the exec driver. *)
let enforce_login_restrictions ~codex_home (config : Cfg.config_toml) =
  let forced_workspace =
    match
      Codex_config.Codex_toml.get "forced_chatgpt_workspace_id" config.raw
    with
    | Some (Codex_config.Codex_toml.String s) -> Some [ s ]
    | Some (Codex_config.Codex_toml.Array items) ->
        Some
          (List.filter_map
             (function
               | Codex_config.Codex_toml.String s -> Some s | _ -> None)
             items)
    | _ -> None
  in
  if config.forced_login_method = None && forced_workspace = None then
    Ok ()
  else
    let env_api_key = env_nonempty "CODEX_API_KEY" <> None in
    match
      Auth_modes.load_auth ~codex_home ~mode:(store_mode_of_config config)
    with
    | Error e -> Error e
    | Ok stored ->
        let mode =
          if env_api_key then Some Auth.Api_key
          else
            Option.bind stored (fun auth -> Auth.effective_auth_mode auth)
        in
        (match mode with
        | None -> Ok ()
        | Some mode ->
            let violation =
              match (config.forced_login_method, mode) with
              | Some Cfg.Api, (Auth.Chatgpt | Auth.Chatgpt_auth_tokens
                              | Auth.Headers | Auth.Agent_identity
                              | Auth.Personal_access_token) ->
                  Some
                    "API key login is required, but ChatGPT is \
                     currently being used. Logging out."
              | Some Cfg.Chatgpt, (Auth.Api_key | Auth.Bedrock_api_key
                                  | Auth.Bedrock_access_keys) ->
                  Some
                    "ChatGPT login is required, but an API key is \
                     currently being used. Logging out."
              | _ -> None
            in
            (match violation with
            | Some message ->
                ignore (logout_removed ~codex_home config);
                Error message
            | None -> (
                match forced_workspace with
                | None -> Ok ()
                | Some expected -> (
                    match mode with
                    | Auth.Api_key | Auth.Bedrock_api_key
                    | Auth.Bedrock_access_keys ->
                        Ok ()
                    | _ ->
                        let account_id =
                          Option.bind stored Auth.account_id_of_auth
                        in
                        if
                          match account_id with
                          | Some actual -> List.mem actual expected
                          | None -> false
                        then Ok ()
                        else
                          let message =
                            match account_id with
                            | Some actual ->
                                Printf.sprintf
                                  "Login is restricted to \
                                   workspace(s) %s, but current \
                                   credentials belong to %s. Logging \
                                   out."
                                  (String.concat ", " expected) actual
                            | None ->
                                Printf.sprintf
                                  "Login is restricted to \
                                   workspace(s) %s, but current \
                                   credentials do not include a \
                                   workspace. Logging out."
                                  (String.concat ", " expected)
                          in
                          ignore (logout_removed ~codex_home config);
                          Error message))))

(* ---- turn execution ---- *)

type tool_call = {
  call_id : string;
  namespace : string option;
  name : string;
  arguments : string; (* raw JSON string, upstream function_call *)
  custom_input : string option;
  item : J.t; (* the output item as received *)
}

type turn_result = {
  text : string;
  output_items : J.t list;
  usage : Sse.token_usage option;
  response_id : string option;
  turn_id : string;
}

(* Extract function_call / custom_tool_call items from
   output_item.done payloads. *)
let tool_calls_of_items items =
  List.filter_map
    (fun item ->
      match J.get_string "type" item with
      | Some "function_call" -> (
          match
            ( J.get_string "call_id" item,
              J.get_string "name" item,
              J.get_string "arguments" item )
          with
          | Some call_id, Some name, Some arguments ->
              Some
                {
                  call_id;
                  namespace = J.get_string "namespace" item;
                  name;
                  arguments;
                  custom_input = None;
                  item;
                }
          | _ -> None)
      | Some "custom_tool_call" -> (
          match
            ( J.get_string "call_id" item,
              J.get_string "name" item,
              J.get_string "input" item )
          with
          | Some call_id, Some name, Some input ->
              Some
                {
                  call_id;
                  namespace = J.get_string "namespace" item;
                  name;
                  arguments = input;
                  custom_input = Some input;
                  item;
                }
          | _ -> None)
      | _ -> None)
    items

let new_turn_id () =
  Codex_protocol.Codex_ids.Thread_id.to_string
    (Codex_protocol.Codex_ids.Thread_id.new_id ())

(* Run rounds until the model stops calling tools (or max_rounds).
   [tools] is the Responses tools array JSON; [run_tool] executes
   one call and returns its output string.  [on_text_delta],
   [on_tool_call] and [on_retry] are observation hooks for
   exec/TUI rendering; on_retry fires with the upstream
   "Reconnecting... n/max (...)" message before each reconnect,
   after partial accumulators reset.  [poll_input] is invoked
   on every stream event so a TUI turn can drain keys
   (Esc/Ctrl-C interrupt, resize) while blocked. *)
let run_turn ~target ~thread_id ~input ~tools ~run_tool ~on_text_delta
    ~on_tool_call ?(on_retry = fun _ -> ()) ?(poll_input = fun () -> ())
    ?(on_output_item = fun _ -> ()) ?turn_id () =
  resolve_sqrequest_companion ();
  let turn_id = Option.value turn_id ~default:(new_turn_id ()) in
  let installation_id =
    match Auth.resolve_installation_id target.codex_home with
    | Ok id -> id
    | Error _ -> Auth.new_uuid_v4 ()
  in
  let identity =
    Resp.exec_identity ~installation_id ~session_id:thread_id ~thread_id
      ~turn_id ~window_number:0 ~context_window_id:thread_id
      ~agent_name:""
  in
  let auth_cell_value = ref target.stored_auth in
  (* Upstream loops until the model stops calling tools; there is
     no fixed tool-round cap. A hard cap here made multi-step tasks
     (explore + build) die mid-turn. *)
  let rec round input =
    let request, assembled_headers =
      Resp.assemble_exec_request ~identity ~model:target.model ~input
        ~tools
    in
    let text = Buffer.create 1024 in
    let output_items = ref [] in
    let usage = ref None in
    let response_id = ref None in
    let reset_partial () =
      Buffer.clear text;
      output_items := [];
      usage := None;
      response_id := None
    in
    let on_event event =
      poll_input ();
      match event with
      | Sse.Output_text_delta delta ->
          Buffer.add_string text delta;
          on_text_delta delta
      | Sse.Output_item_done item ->
          output_items := item :: !output_items;
          (* incremental rollout persistence hook: completed
             items are durable as they occur, not at turn end *)
          on_output_item item
      | Sse.Completed c ->
          usage := c.token_usage;
          response_id := Some c.response_id
      | Sse.Created c -> response_id := c.response_id
      | _ -> ()
    in
    let retry_options =
      {
        Transport.default_stream_retry_options with
        request_max_retries = target.request_max_retries;
        stream_max_retries = target.stream_max_retries;
        on_retry =
          (fun message ->
            reset_partial ();
            on_retry message);
      }
    in
    let stream_result =
      match target.stored_auth with
      | Some _ ->
          let recovery =
            Recovery.create ~codex_home:target.codex_home
              ~store_mode:target.store_mode
              ~cell:
                {
                  Recovery.current = (fun () -> !auth_cell_value);
                  publish = (fun auth -> auth_cell_value := auth);
                }
              ()
          in
          Recovery.stream_responses ~retry_options
            ~base_url:target.base_url
            ~headers_of_auth:(fun () ->
              headers_of_stored_auth target !auth_cell_value
              @ assembled_headers)
            ~request ~on_event ~auth_recovery:(Some recovery) ()
      | None ->
          Transport.stream_responses_with_options retry_options
            ~base_url:target.base_url
            ~headers:(target.headers @ assembled_headers)
            ~request ~on_event
    in
    match stream_result with
    | Error e -> Error (Api_error.to_string e)
    | Ok () ->
        let items = List.rev !output_items in
        let calls = tool_calls_of_items items in
        (match (calls, run_tool) with
        | [], _ | _, None ->
            Ok
              {
                text = Buffer.contents text;
                output_items = items;
                usage = !usage;
                response_id = !response_id;
                turn_id;
              }
        | calls, Some run ->
              let outputs =
                List.map
                  (fun call ->
                    on_tool_call call;
                    let output = run call in
                    let output_item =
                      Resp.function_call_output_item
                        ~call_id:call.call_id ~output
                    in
                    on_output_item output_item;
                    output_item)
                  calls
              in
              (match round (input @ items @ outputs) with
              | Ok next ->
                  Ok
                    {
                      next with
                      text = Buffer.contents text ^ next.text;
                      output_items = items @ outputs @ next.output_items;
                    }
              | Error e -> Error e))
  in
  round input
