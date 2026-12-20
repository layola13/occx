(* par213a: Batch6 ai leftovers.
   1. media-io.ts download: credentialed hops follow redirects by
      hand (withoutRedirects) on the provider origin; a cross-origin
      hop goes out bare through the plain executor.
   2. cohere-chat.ts tool-result images (Command A+ image_url in
      tool messages), Media.fromToolFile mime rules.
   3. OpenRouter reasoning_details capture + replay after tool
      calls (openai-chat.ts + providers/openrouter.ts transform).
   4. Foundry Claude (azure/messages) cache breakpoints:
      AnthropicMessages.api capabilities cache explicit:true. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par213a: " ^ name)

let contains haystack needle =
  let lh = String.length haystack and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub haystack i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let j text =
  match Json.parse text with Ok json -> json | Error _ -> failwith text

let mj text = Provider_openai.message_of_json (j text)

let field name json = Provider_openai.field name json

let messages_of body =
  match field "messages" body with
  | Some (Message.Array messages) -> messages
  | _ -> failwith "par213a: messages shape"

(* ---------- 1. media download redirect stripping ---------- *)

let model ~provider ~id ~type_ ?package ?settings () :
    Models_catalog.model_info =
  {
    id;
    model_id = id;
    provider_id = provider;
    canonical = None;
    type_;
    family = None;
    name = id;
    package;
    settings;
    headers = None;
    body = None;
    capabilities =
      {
        tools = true;
        input = [ "text"; "image" ];
        output = [ "text"; "image" ];
        temperature = None;
        reasoning_updates = None;
        tools_async = None;
        reasoning_block_binding = None;
        tools_freeform = None;
        tools_updates = [];
        system_updates = None;
      };
    variants = [];
    released = 0.;
    cost = [];
    status = "active";
    enabled = true;
    speed = None;
    promotion = None;
    limit_context = 0;
    limit_input = None;
    limit_output = 0;
  }

let snapshot provider models : Models_catalog.snapshot =
  {
    provider =
      {
        (Models_catalog.empty_provider provider) with
        package = "@opencode/ai/providers/" ^ provider;
      };
    models;
    environment = [];
  }

let requests = ref []
let responder = ref (fun _ -> (200, [], "{}"))

let mock_http (request : Provider_transport.request) =
  requests := request :: !requests;
  let status, headers, body = !responder request in
  Ok ({ Provider_transport.status; headers }, body)

let () =
  let catalog =
    [
      snapshot "openai"
        [
          model ~provider:"openai" ~id:"gpt-5" ~type_:"chat"
            ~settings:(j {|{"apiKey":"openai-key"}|}) ();
        ];
    ]
  in
  let env =
    Generate_ops.make_env ~catalog
      ~credentials:(Credential.create_store ())
      ~getenv:(fun _ -> None) ~http:mock_http
      ~text_generate:(fun ~prompt ~model:_ -> Ok prompt)
      ()
  in
  let ref : Server_media.model_ref =
    { provider = "openai"; id = "gpt-5"; variant = None }
  in
  (* cross-origin hop: first hop credentialed + manual, second bare *)
  requests := [];
  responder :=
    (fun (request : Provider_transport.request) ->
      if contains request.url "/content" then
        (302, [ ("location", "https://cdn.example.test/file-1") ], "")
      else (200, [], "bytes"));
  (match Generate_ops.files_download env ref "file-1" with
   | Ok (_info, bytes) ->
       check "media cross bytes" (bytes = "bytes");
       (match List.rev !requests with
        | [ first; second ] ->
            check "media first manual"
              (not first.follow_redirects);
            check "media first credentialed"
              (first.auth <> Provider_transport.No_auth);
            check "media cross bare"
              (second.auth = Provider_transport.No_auth
               && second.headers = [] && second.follow_redirects)
        | _ -> check "media cross request count" false)
   | Error _ -> check "media cross download" false);
  (* same-origin hop keeps credentials and stays manual *)
  requests := [];
  responder :=
    (fun (request : Provider_transport.request) ->
      if contains request.url "/content" then
        (307, [ ("location", "/v1/files/file-1/raw") ], "")
      else (200, [], "raw"));
  (match Generate_ops.files_download env ref "file-1" with
   | Ok (_info, bytes) ->
       check "media same bytes" (bytes = "raw");
       (match List.rev !requests with
        | [ _first; second ] ->
            check "media same credentialed"
              (second.auth <> Provider_transport.No_auth
               && not second.follow_redirects
               && second.url = "https://api.openai.com/v1/files/file-1/raw")
        | _ -> check "media same request count" false)
   | Error _ -> check "media same download" false);
  (* manual redirect cap: 10 hops, then the original error *)
  requests := [];
  responder :=
    (fun _ -> (302, [ ("location", "/v1/files/file-1/content") ], ""));
  (match Generate_ops.files_download env ref "file-1" with
   | Error (Server_media.Invalid_request { message; _ }) ->
       check "media exceeded message"
         (contains message "exceeded 10 redirects");
       check "media exceeded count" (List.length !requests = 11)
   | _ -> check "media exceeded" false);
  (* invalid location on a credentialed hop *)
  requests := [];
  responder := (fun _ -> (302, [ ("location", "") ], ""));
  (match Generate_ops.files_download env ref "file-1" with
   | Error (Server_media.Invalid_request { message; _ }) ->
       check "media invalid location"
         (contains message "redirected to invalid location")
   | _ -> check "media invalid location error" false);
  (* transport frame carries the redirect budget only when manual *)
  check "sq frame manual"
    (contains
       (Sqrequest.request_frame_gen ~redirects:0 ~id:1
          ~url:"https://127.0.0.1/x" ~method_:"GET" ~headers:[] ~body:"")
       {|"redirects":0|});
  check "sq frame default"
    (not
       (contains
          (Sqrequest.request_frame ~id:1 ~url:"https://127.0.0.1/x"
             ~method_:"GET" ~headers:[] ~body:"")
          "redirects"))


(* real wire probe on 127.0.0.1: whichever engine (sqrequest or
   curl) serves the download, the cross-origin hop must not carry
   the credential *)
let () =
  let serve_once response =
    let sock = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    Unix.setsockopt sock Unix.SO_REUSEADDR true;
    Unix.bind sock (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
    Unix.listen sock 1;
    let port =
      match Unix.getsockname sock with
      | Unix.ADDR_INET (_, port) -> port
      | _ -> failwith "par213a: probe port"
    in
    let captured = Filename.temp_file "par213a-probe" ".txt" in
    match Unix.fork () with
    | 0 ->
        let client, _ = Unix.accept sock in
        let buf = Bytes.create 8192 in
        let rec read_all acc =
          let n = Unix.read client buf 0 (Bytes.length buf) in
          if n = 0 then acc
          else
            let acc = acc ^ Bytes.sub_string buf 0 n in
            if contains acc "\n\n" || contains acc "\r\n\r\n" then acc
            else read_all acc
        in
        let request = read_all "" in
        let oc = open_out captured in
        output_string oc request;
        close_out oc;
        let response = response port in
        ignore (Unix.write_substring client response 0 (String.length response));
        Unix.close client;
        exit 0
    | pid -> (port, captured, pid, sock)
  in
  let cdn_port, cdn_captured, cdn_pid, cdn_sock =
    serve_once (fun _ ->
        "HTTP/1.1 200 OK\r\ncontent-length: 5\r\nconnection: close\r\n\r\nbytes")
  in
  let api_port, api_captured, api_pid, api_sock =
    serve_once (fun _ ->
        Printf.sprintf
          "HTTP/1.1 302 Found\r\nlocation: http://127.0.0.1:%d/file-1\r\n\
           content-length: 0\r\nconnection: close\r\n\r\n"
          cdn_port)
  in
  let catalog =
    [
      snapshot "openai"
        [
          model ~provider:"openai" ~id:"gpt-5" ~type_:"chat"
            ~settings:
              (j
                 (Printf.sprintf
                    {|{"apiKey":"probe-key","baseURL":"http://127.0.0.1:%d/v1"}|}
                    api_port))
            ();
        ];
    ]
  in
  let env =
    Generate_ops.make_env ~catalog
      ~credentials:(Credential.create_store ())
      ~getenv:(fun _ -> None)
      ~text_generate:(fun ~prompt ~model:_ -> Ok prompt)
      ()
  in
  let ref : Server_media.model_ref =
    { provider = "openai"; id = "gpt-5"; variant = None }
  in
  let result = Generate_ops.files_download env ref "file-1" in
  List.iter
    (fun (pid, sock) ->
      (try Unix.kill pid Sys.sigkill with Unix.Unix_error _ -> ());
      ignore (Unix.waitpid [] pid);
      Unix.close sock)
    [ (api_pid, api_sock); (cdn_pid, cdn_sock) ];
  let read_file path =
    let ic = open_in path in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    text
  in
  (match result with
   | Ok (_info, bytes) -> check "probe bytes" (bytes = "bytes")
   | Error _ -> check "probe download" false);
  check "probe first credentialed"
    (contains (String.lowercase_ascii (read_file api_captured)) "probe-key");
  check "probe cross stripped"
    (not
       (contains (String.lowercase_ascii (read_file cdn_captured))
          "probe-key"))

(* ---------- 2. Cohere tool-result images ---------- *)

let cohere_body result =
  Provider_cohere.body
    (Provider_cohere.default_request ~provider:"cohere"
       ~model:"command-a-plus"
       [ Provider_cohere.Tool_result { id = "call_1"; name = "look"; result } ])

let () =
  (match
     cohere_body
       (Provider_cohere.Content_result
          [
            Provider_cohere.Tool_text "seen";
            (* declared mime wins over the data URL's own type *)
            Provider_cohere.Tool_file
              { mime = "image/png"; uri = "data:image/jpeg;base64,aGk=" };
            Provider_cohere.Tool_file
              { mime = "image/png"; uri = "https://cdn.example.test/a.png" };
            Provider_cohere.Tool_file { mime = "image/webp"; uri = "aGk=" };
          ])
   with
   | Ok body -> (
       match messages_of body with
       | [ message ] ->
           check "cohere tool role"
             (field "role" message = Some (Message.String "tool"));
           check "cohere tool content"
             (field "content" message
              = Some
                  (mj
                     {|[{"type":"text","text":"seen"},{"type":"image_url","image_url":{"url":"data:image/png;base64,aGk="}},{"type":"image_url","image_url":{"url":"https://cdn.example.test/a.png"}},{"type":"image_url","image_url":{"url":"data:image/webp;base64,aGk="}}]|}))
       | _ -> check "cohere tool messages" false)
   | Error _ -> check "cohere tool images" false);
  (* text-only content stays a plain string *)
  (match
     cohere_body
       (Provider_cohere.Content_result [ Provider_cohere.Tool_text "plain" ])
   with
   | Ok body -> (
       match messages_of body with
       | [ message ] ->
           check "cohere tool text"
             (field "content" message = Some (Message.String "plain"))
       | _ -> check "cohere tool text messages" false)
   | Error _ -> check "cohere tool text body" false);
  (* non-image file is rejected with the original wording *)
  (match
     cohere_body
       (Provider_cohere.Content_result
          [
            Provider_cohere.Tool_file
              { mime = "application/pdf"; uri = "aGk=" };
          ])
   with
   | Error error ->
       check "cohere pdf rejected"
         (contains error.Provider_openai.message
            "Cohere Chat does not support media type application/pdf")
   | Ok _ -> check "cohere pdf rejected" false)

(* ---------- 3. OpenRouter reasoning_details ---------- *)

let openrouter_body ?reasoning_field messages =
  Provider_openai.body
    {
      (Provider_openai.default_request ~provider:"openrouter"
         ~model:"deepseek/deepseek-v4-pro" messages)
      with
      Provider_openai.openrouter = true;
      reasoning_field;
      metadata_key = "openrouter";
    }

let assistant_with_details ~text ~reasoning_text ~details ~tool_calls =
  Provider_openai.Assistant
    {
      text;
      reasoning =
        (if reasoning_text = "" then None else Some reasoning_text);
      reasoning_parts =
        [
          ( reasoning_text,
            Some
              [
                ( "openrouter",
                  Message.Object
                    [
                      ("reasoningField", Message.String "reasoning");
                      ("reasoningDetails", details);
                    ] );
              ] );
        ];
      tool_calls;
    }

let () =
  let details =
    mj
      {|[{"type":"reasoning.text","text":"Think","index":0},{"type":"reasoning.encrypted","data":"opaque","index":1}]|}
  in
  let call : Provider_openai.tool_call =
    {
      id = "call_1";
      name = "lookup";
      input = Message.Object [];
      native = None;
    }
  in
  (* configured reasoning_content: details still replay, scalar
     rides as [reasoning], no reasoning_content/reasoning_text *)
  let body =
    openrouter_body ~reasoning_field:"reasoning_content"
      [
        assistant_with_details ~text:"" ~reasoning_text:"Think" ~details
          ~tool_calls:[ call ];
        Provider_openai.Tool_result { id = "call_1"; content = "Done" };
      ]
  in
  (match messages_of body with
   | [ assistant; _tool ] ->
       check "openrouter reasoning"
         (field "reasoning" assistant = Some (Message.String "Think"));
       check "openrouter details"
         (field "reasoning_details" assistant = Some details);
       check "openrouter no reasoning_content"
         (field "reasoning_content" assistant = None);
       check "openrouter no reasoning_text"
         (field "reasoning_text" assistant = None);
       check "openrouter tool calls"
         (field "tool_calls" assistant <> None)
   | _ -> check "openrouter messages" false);
  (* plain reasoning without details is dropped by the transform *)
  let body =
    openrouter_body ~reasoning_field:"reasoning_content"
      [
        Provider_openai.Assistant
          {
            text = "Answer";
            reasoning = Some "Plain";
            reasoning_parts = [ ("Plain", None) ];
            tool_calls = [];
          };
      ]
  in
  (match messages_of body with
   | [ assistant ] ->
       check "openrouter plain dropped"
         (field "reasoning" assistant = None
          && field "reasoning_content" assistant = None
          && field "reasoning_details" assistant = None)
   | _ -> check "openrouter plain messages" false);
  (* manually supplied details: unknown kinds dropped, duplicate
     continuation entries preserved *)
  let supplied =
    mj
      {|[{"type":"reasoning.future","format":"provider-v2","state":{"opaque":true}},{"type":"reasoning.encrypted","id":"state","data":"opaque"},{"type":"reasoning.encrypted","id":"state","data":"opaque"}]|}
  in
  let body =
    openrouter_body
      [
        assistant_with_details ~text:"Hello" ~reasoning_text:"Thinking"
          ~details:supplied ~tool_calls:[];
      ]
  in
  (match messages_of body with
   | [ assistant ] ->
       check "openrouter supplied details"
         (field "reasoning_details" assistant
          = Some
              (mj
                 {|[{"type":"reasoning.encrypted","id":"state","data":"opaque"},{"type":"reasoning.encrypted","id":"state","data":"opaque"}]|}));
       check "openrouter supplied reasoning"
         (field "reasoning" assistant = Some (Message.String "Thinking"))
   | _ -> check "openrouter supplied messages" false)

(* parser capture: merged details + field land in native *)
let () =
  let parser =
    Provider_openai.create_parser ~metadata_key:"openrouter"
      ~reasoning_field:"reasoning_content" ()
  in
  let step payload =
    match Provider_openai.step parser payload with
    | Ok events -> events
    | Error e -> failwith e.Provider_openai.message
  in
  let _ =
    step
      {|{"choices":[{"delta":{"reasoning":"Thi","reasoning_details":[{"type":"reasoning.text","text":"Thi","index":0}]}}]}|}
  in
  let _ =
    step
      {|{"choices":[{"delta":{"reasoning":"nk","reasoning_details":[{"type":"reasoning.text","text":"nk","index":0},{"type":"reasoning.encrypted","data":"opaque","index":1}],"tool_calls":[{"index":0,"id":"call_1","type":"function","function":{"name":"lookup","arguments":"{}"}}]},"finish_reason":"tool_calls"}]}|}
  in
  let events =
    match Provider_openai.finish_events parser with
    | Ok events -> events
    | Error e -> failwith e.Provider_openai.message
  in
  check "parser reasoning end native"
    (List.exists
       (function
         | Turn.Reasoning_end { native = Some entries; _ } -> (
             match List.assoc_opt "openrouter" entries with
             | Some metadata ->
                 field "reasoningField" metadata
                 = Some (Message.String "reasoning_content")
                 && field "reasoningDetails" metadata
                    = Some
                        (mj
                           {|[{"type":"reasoning.text","text":"Think","index":0},{"type":"reasoning.encrypted","data":"opaque","index":1}]|})
             | None -> false)
         | _ -> false)
       events);
  (* encrypted-only details still open a reasoning block *)
  let parser =
    Provider_openai.create_parser ~metadata_key:"openrouter" ()
  in
  let step payload =
    match Provider_openai.step parser payload with
    | Ok events -> events
    | Error e -> failwith e.Provider_openai.message
  in
  let _ =
    step
      {|{"choices":[{"delta":{"reasoning_details":[{"type":"reasoning.encrypted","data":"opaque","index":0}]}}]}|}
  in
  let _ =
    step
      {|{"choices":[{"delta":{"content":"OK"},"finish_reason":"stop"}]}|}
  in
  let events =
    match Provider_openai.finish_events parser with
    | Ok events -> events
    | Error e -> failwith e.Provider_openai.message
  in
  check "parser encrypted-only native"
    (List.exists
       (function
         | Turn.Reasoning_end { native = Some entries; _ } -> (
             match List.assoc_opt "openrouter" entries with
             | Some metadata ->
                 field "reasoningDetails" metadata
                 = Some
                     (mj
                        {|[{"type":"reasoning.encrypted","data":"opaque","index":0}]|})
             | None -> false)
         | _ -> false)
       events)

(* ---------- 4. Foundry Claude cache breakpoints ---------- *)

let () =
  check "azure messages route"
    (Runner_provider.route_of_package "@opencode/ai/providers/azure/messages"
     = Some Runner_provider.Anthropic_messages);
  check "azure messages auth"
    (Runner_provider.auth_for_secret ~provider_id:"azure"
       Runner_provider.Anthropic_messages "key"
     = Provider_transport.anthropic_auth "key");
  let tool name : Provider_openai.tool =
    Provider_openai.make_tool ~name ~description:name
      ~input_schema:
        (Message.Object
           [
             ("type", Message.String "object");
             ("properties", Message.Object []);
           ])
      ()
  in
  let body cache =
    Provider_anthropic.body
      {
        (Provider_anthropic.default_request ~provider:"azure"
           ~model:"claude-haiku-4-5" [ Provider_anthropic.User "Hi" ])
        with
        Provider_anthropic.system = [ "Sys" ];
        tools = [ tool "first"; tool "last" ];
        cache;
      }
  in
  let marker ttl =
    Message.Object
      (("type", Message.String "ephemeral")
      ::
      match ttl with
      | Some ttl -> [ ("ttl", Message.String ttl) ]
      | None -> [])
  in
  List.iter
    (fun (cache, ttl) ->
      match body cache with
      | Message.Object fields -> (
          (match List.assoc_opt "tools" fields with
           | Some (Message.Array [ Message.Object first; Message.Object last ])
             ->
               check "foundry first tool unmarked"
                 (List.assoc_opt "cache_control" first = None);
               check "foundry last tool marked"
                 (List.assoc_opt "cache_control" last = Some (marker ttl))
           | _ -> check "foundry tools shape" false);
          (match List.assoc_opt "system" fields with
           | Some (Message.Array [ Message.Object system ]) ->
               check "foundry system marked"
                 (List.assoc_opt "cache_control" system = Some (marker ttl))
           | _ -> check "foundry system shape" false);
          match List.assoc_opt "messages" fields with
          | Some
              (Message.Array
                [
                  Message.Object
                    [
                      ("role", _);
                      ("content", Message.Array [ Message.Object part ]);
                    ];
                ]) ->
              check "foundry message marked"
                (List.assoc_opt "cache_control" part = Some (marker ttl))
          | _ -> check "foundry messages shape" false)
      | _ -> check "foundry body shape" false)
    [
      (None, None);
      ( Some
          (Ai_core.Cache_policy.Object
             { tools = None; system = None; messages = None; ttl = Some "1h" }),
        Some "1h" );
    ];
  check "foundry cache none"
    (not
       (contains
          (Provider_openai.json_to_string
             (body (Some Ai_core.Cache_policy.None_policy)))
          "cache_control"))

let () = print_endline "test_par213a ok"
