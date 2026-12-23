(* Self-check for the provider line (OCCX-012/013/014):
   builds a Responses request body and asserts key fields,
   replays a recorded SSE stream and asserts the event sequence,
   round-trips auth.json and the bundled model catalog. *)

module P = Codex_provider
module J = P.Codex_json

let failures = ref 0

let check name cond =
  if cond then Printf.printf "ok - %s\n" name
  else begin
    incr failures;
    Printf.printf "FAIL - %s\n" name
  end

let () =
  (* --- Responses request body --- *)
  let req =
    {
      (P.Codex_responses.default_request ~model:"gpt-5.5"
         ~input:
           [
             P.Codex_responses.base_instructions_item "You are Codex.";
             P.Codex_responses.user_message "hi";
           ])
      with
      tools =
        Some
          (J.arr
             [
               P.Codex_responses.function_tool ~name:"exec_command"
                 ~description:"Run a command"
                 ~parameters:
                   (J.obj
                      [
                        ("type", J.str "object");
                        ("properties", J.obj []);
                      ])
                 ~strict:false;
               P.Codex_responses.web_search_tool ~external_web_access:true;
             ]);
      reasoning =
        Some
          {
            P.Codex_responses.effort = Some P.Codex_models.Medium;
            summary = Some P.Codex_models.Summary_auto;
            context = None;
          };
      text =
        P.Codex_responses.create_text_param_for_request
          ~verbosity:(Some P.Codex_models.Verbosity_low) ~output_schema:None
          ~output_schema_strict:false;
      prompt_cache_key = Some "thread-123";
    }
  in
  let body = P.Codex_responses.request_to_json req in
  Printf.printf "request body: %s\n" (J.to_string body);
  check "model field" (J.get_string "model" body = Some "gpt-5.5");
  check "stream true" (J.get_bool "stream" body = Some true);
  check "store false" (J.get_bool "store" body = Some false);
  check "tool_choice auto" (J.get_string "tool_choice" body = Some "auto");
  check "parallel_tool_calls true"
    (J.get_bool "parallel_tool_calls" body = Some true);
  check "include reasoning.encrypted_content"
    (J.get "include" body
    = Some (J.arr [ J.str "reasoning.encrypted_content" ]));
  check "no top-level instructions field" (J.get "instructions" body = None);
  check "reasoning effort/summary"
    (match J.get "reasoning" body with
    | Some r ->
        J.get_string "effort" r = Some "medium"
        && J.get_string "summary" r = Some "auto"
    | None -> false);
  check "text verbosity low"
    (match J.get "text" body with
    | Some t -> J.get_string "verbosity" t = Some "low"
    | None -> false);
  check "field order starts model,stream"
    (match body with
    | J.Obj (("model", _) :: ("stream", _) :: _) -> true
    | _ -> false);
  let ws = P.Codex_responses.ws_request_to_json req in
  check "ws frame type response.create"
    (J.get_string "type" ws = Some "response.create");

  (* --- recorded SSE replay --- *)
  let sse =
    String.concat ""
      [
        "event: response.created\n";
        "data: {\"type\":\"response.created\",\"response\":{\"id\":\"resp_1\"}}\n\n";
        "data: {\"type\":\"response.output_item.added\",\"item\":{\"type\":\"message\",\"id\":\"msg_1\",\"role\":\"assistant\",\"content\":[]}}\n\n";
        "data: {\"type\":\"response.output_text.delta\",\"delta\":\"Hel\"}\n\n";
        "data: {\"type\":\"response.output_text.delta\",\"delta\":\"lo\"}\n\n";
        "data: {\"type\":\"response.function_call_arguments.delta\",\"delta\":\"{}\"}\n\n";
        "data: {\"type\":\"response.output_item.done\",\"item\":{\"type\":\"function_call\",\"name\":\"exec_command\",\"call_id\":\"call_1\",\"arguments\":\"{}\"}}\n\n";
        "data: {\"type\":\"response.completed\",\"response\":{\"id\":\"resp_1\",\"usage\":{\"input_tokens\":10,\"input_tokens_details\":{\"cached_tokens\":4},\"output_tokens\":5,\"output_tokens_details\":{\"reasoning_tokens\":2},\"total_tokens\":15},\"end_turn\":true}}\n\n";
        "data: [DONE]\n\n";
      ]
  in
  let events = P.Codex_sse.parse_sse_text sse in
  let names =
    List.map
      (function
        | Ok e -> P.Codex_sse.event_name e
        | Error e -> "error:" ^ P.Codex_api_error.to_string e)
      events
  in
  Printf.printf "sse events: %s\n" (String.concat "," names);
  check "sse event sequence"
    (names
    = [
        "created";
        "output_item_added";
        "output_text_delta";
        "output_text_delta";
        "output_item_done";
        "completed";
      ]);
  check "completed usage"
    (match List.rev events with
    | Ok (P.Codex_sse.Completed { token_usage = Some u; _ }) :: _ ->
        u.input_tokens = 10L && u.cached_input_tokens = 4L
        && u.reasoning_output_tokens = 2L && u.total_tokens = 15L
    | _ -> false);
  (* chunked feeding across block boundaries *)
  let decoder = P.Codex_sse.create_decoder () in
  let half = String.length sse / 2 in
  let first = P.Codex_sse.feed decoder (String.sub sse 0 half) in
  let second =
    P.Codex_sse.feed decoder
      (String.sub sse half (String.length sse - half))
  in
  let evs = first @ second
  in
  check "sse chunked feed same count" (List.length evs = List.length events);
  (* failed response error mapping *)
  let failed =
    P.Codex_sse.parse_sse_text
      "data: {\"type\":\"response.failed\",\"response\":{\"error\":{\"code\":\"context_length_exceeded\",\"message\":\"too long\"}}}\n\n"
  in
  check "response.failed context window"
    (failed = [ Error P.Codex_api_error.Context_window_exceeded ]);

  (* --- auth --- *)
  check "auth mode strings"
    (P.Codex_auth.auth_mode_to_string P.Codex_auth.Api_key = "apikey"
    && P.Codex_auth.auth_mode_to_string P.Codex_auth.Chatgpt = "chatgpt");
  let tmpdir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-provider-selftest-%d" (Unix.getpid ()))
  in
  Unix.mkdir tmpdir 0o700;
  (match P.Codex_auth.login_with_api_key tmpdir "sk-test-1234567890abcd" with
  | Ok () -> check "login_with_api_key writes" true
  | Error e -> check ("login_with_api_key writes: " ^ e) false);
  let perms = (Unix.stat (P.Codex_auth.auth_json_path tmpdir)).Unix.st_perm in
  check "auth.json mode 0600" (perms land 0o777 = 0o600);
  (match P.Codex_auth.load_auth_file tmpdir with
  | Ok (Some auth) ->
      check "auth.json round-trip mode"
        (P.Codex_auth.effective_auth_mode auth = Some P.Codex_auth.Api_key);
      let status = P.Codex_auth.login_status_of_auth (Some auth) in
      Printf.printf "login status: %s\n" (String.concat " / " status.lines);
      check "login status wording"
        (status.exit_code = 0
        && List.hd status.lines = "API key configured - sk-test-***0abcd")
  | _ -> check "auth.json round-trip" false);
  (match P.Codex_auth.logout_file tmpdir with
  | Ok true -> check "logout removes" true
  | _ -> check "logout removes" false);
  check "not logged in status"
    ((P.Codex_auth.login_status_of_auth None).lines = [ "Not logged in" ]);
  (* PKCE S256 known vector: RFC 7636 appendix B *)
  let pkce =
    P.Codex_auth.pkce_of_verifier
      "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
  in
  check "pkce S256 RFC7636 vector"
    (pkce.code_challenge = "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM");
  let url =
    P.Codex_auth.build_authorize_url ~issuer:P.Codex_auth.default_issuer
      ~client_id:P.Codex_auth.client_id
      ~redirect_uri:(P.Codex_auth.redirect_uri_for_port 1455) ~pkce
      ~state:"state123" ()
  in
  Printf.printf "authorize url: %s\n" url;
  check "authorize url params"
    (P.Codex_util.starts_with
       ~prefix:"https://auth.openai.com/oauth/authorize?response_type=code&"
       url);

  (* --- models --- *)
  (match P.Codex_models.bundled_models () with
  | Error e -> check ("bundled models parse: " ^ e) false
  | Ok models ->
      Printf.printf "bundled models: %d\n" (List.length models);
      check "bundled models non-empty" (List.length models > 0);
      check "visible models sorted by priority"
        (match P.Codex_models.visible_models models with
        | first :: _ -> first.priority = 1
        | [] -> false);
      (match models with
      | m :: _ ->
          check "model round-trip slug"
            (match
               P.Codex_models.model_info_of_json
                 (P.Codex_models.model_info_to_json m)
             with
            | Ok m2 -> m2.slug = m.slug && m2.display_name = m.display_name
            | Error _ -> false);
          check "instructions template present"
            (P.Codex_models.instructions_template m <> None)
      | [] -> check "bundled models head" false));

  if !failures > 0 then begin
    Printf.printf "%d FAILURES\n" !failures;
    exit 1
  end
  else Printf.printf "all self-checks passed\n"
