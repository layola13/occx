(* Vertical-slice turn engine (CONTRACT.md section 8, steps 2-4):
   one user prompt -> Responses streaming round(s) over the
   sqrequest transport -> agent text / tool calls -> rollout.
   Provider/auth resolution transcribed from upstream
   model-provider-info + login manager behaviour at baseline
   52baeae; transport reuse is sqrequest (no opencode semantics,
   see Codex_transport).  Base instructions / AGENTS.md assembly,
   compaction, retry/refresh policy and multi-agent semantics are
   transcribed in the provider/tools tracks (semantic rounds 1-4);
   wiring them into this vertical-slice engine is post-transcription
   integration, deferred under the 12h hard rule. *)

module Cfg = Codex_config.Codex_config_toml_types
module Resp = Codex_provider.Codex_responses
module Sse = Codex_provider.Codex_sse
module Transport = Codex_provider.Codex_transport
module Auth = Codex_provider.Codex_auth
module Api_error = Codex_provider.Codex_api_error
module J = Codex_provider.Codex_json

type provider_target = {
  base_url : string;
  headers : (string * string) list;
  model : string;
}

let env_nonempty name =
  match Sys.getenv_opt name with
  | Some v when String.trim v <> "" -> Some (String.trim v)
  | _ -> None

(* Resolve where requests go and with what auth, from the layered
   config.  Custom [model_providers.<id>] wins; the built-in
   openai provider falls back to env keys, then auth.json
   (API key -> api.openai.com, ChatGPT tokens -> chatgpt.com
   backend, account id header). *)
let resolve_provider ~codex_home (config : Cfg.config_toml) =
  let model =
    match config.model with
    | Some m -> m
    (* first bundled catalog slug (models.json); upstream picks
       the catalog default, OCCX-013 remainder *)
    | None -> "gpt-6.3-astra"
  in
  let provider_id = Option.value config.model_provider ~default:"openai" in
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
        let auth_headers =
          match p.env_key with
          | Some env_name -> (
              match env_nonempty env_name with
              | Some key -> [ ("authorization", "Bearer " ^ key) ]
              | None ->
                  (* upstream errors before sending; keep wording
                     generic until OCCX-024 transcribes it *)
                  [])
          | None -> []
        in
        let env_headers =
          List.filter_map
            (fun (header, env_name) ->
              Option.map (fun v -> (header, v)) (env_nonempty env_name))
            p.env_http_headers
        in
        Ok
          {
            base_url;
            headers = auth_headers @ p.http_headers @ env_headers;
            model;
          }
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
                base_url =
                  Option.value config.openai_base_url
                    ~default:Resp.api_openai_base_url;
                headers = [ ("authorization", "Bearer " ^ key) ];
                model;
              }
        | None -> (
            match Auth.load_auth_file codex_home with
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
                        base_url =
                          Option.value config.openai_base_url
                            ~default:Resp.api_openai_base_url;
                        headers = [ ("authorization", "Bearer " ^ key) ];
                        model;
                      }
                | None, Some tokens ->
                    Ok
                      {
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
                        model;
                      }
                | None, None ->
                    Error
                      "not logged in: run `codex login` or set \
                       OPENAI_API_KEY")))

type tool_call = {
  call_id : string;
  name : string;
  arguments : string; (* raw JSON string, upstream function_call *)
  item : J.t; (* the output item as received *)
}

type turn_result = {
  text : string;
  output_items : J.t list;
  usage : Sse.token_usage option;
  response_id : string option;
}

(* Extract function_call items from output_item.done payloads. *)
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
              Some { call_id; name; arguments; item }
          | _ -> None)
      | _ -> None)
    items

(* Run rounds until the model stops calling tools (or max_rounds).
   [tools] is the Responses tools array JSON; [run_tool] executes
   one call and returns its output string.  [on_text_delta] and
   [on_tool_call] are observation hooks for exec/TUI rendering. *)
let run_turn ~target ~thread_id ~input ~tools ~run_tool ~on_text_delta
    ~on_tool_call =
  let headers =
    target.headers
    @ Resp.session_headers ~session_id:(Some thread_id)
        ~thread_id:(Some thread_id)
  in
  let rec round input rounds_left =
    let request =
      {
        (Resp.default_request ~model:target.model ~input) with
        tools;
        prompt_cache_key = Some thread_id;
      }
    in
    let text = Buffer.create 1024 in
    let output_items = ref [] in
    let usage = ref None in
    let response_id = ref None in
    let on_event = function
      | Sse.Output_text_delta delta ->
          Buffer.add_string text delta;
          on_text_delta delta
      | Sse.Output_item_done item -> output_items := item :: !output_items
      | Sse.Completed c ->
          usage := c.token_usage;
          response_id := Some c.response_id
      | Sse.Created c -> response_id := c.response_id
      | _ -> ()
    in
    match
      Transport.stream_responses ~base_url:target.base_url ~headers
        ~request ~on_event
    with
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
              }
        | calls, Some run ->
            if rounds_left <= 0 then
              Error "tool call round limit exceeded"
            else
              let outputs =
                List.map
                  (fun call ->
                    on_tool_call call;
                    let output = run call in
                    Resp.function_call_output_item ~call_id:call.call_id
                      ~output)
                  calls
              in
              (match round (input @ items @ outputs) (rounds_left - 1) with
              | Ok next ->
                  Ok
                    {
                      next with
                      text = Buffer.contents text ^ next.text;
                      output_items = items @ outputs @ next.output_items;
                    }
              | Error e -> Error e))
  in
  round input 10
