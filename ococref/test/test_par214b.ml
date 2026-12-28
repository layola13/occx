(* par214b: pooled Responses WS + persistent reasoning +
   hosted clock/video_read wiring. *)
open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par214b: " ^ name)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let json_of_string text =
  match Json.parse text with Ok json -> json | Error _ -> failwith "json"

let () =
  (* 1. openai-beta handshake header: added, never overwritten *)
  let headers = Responses_ws.with_openai_beta [ ("authorization", "Bearer x") ] in
  check "beta added"
    (List.assoc_opt "openai-beta" headers
     = Some "responses_websockets=2026-02-06");
  let headers =
    Responses_ws.with_openai_beta [ ("OpenAI-Beta", "custom=1") ]
  in
  check "beta kept"
    (headers = [ ("OpenAI-Beta", "custom=1") ]);

  (* azure enabled/url *)
  check "azure url ok"
    (Responses_ws.azure_websocket_url
       "https://res.openai.azure.com/openai/v1/responses?api-version=v1"
     = Some "https://res.openai.azure.com/openai/v1/responses");
  check "azure url keeps other params"
    (Responses_ws.azure_websocket_url
       "https://res.openai.azure.com/openai/v1/responses?api-version=v1&x=2"
     = Some "https://res.openai.azure.com/openai/v1/responses?x=2");
  check "azure url wrong host"
    (Responses_ws.azure_websocket_url
       "https://example.com/openai/v1/responses?api-version=v1"
     = None);
  check "azure url wrong version"
    (Responses_ws.azure_websocket_url
       "https://res.openai.azure.com/openai/v1/responses?api-version=2024-10-21"
     = None);
  check "azure url http"
    (Responses_ws.azure_websocket_url
       "http://res.openai.azure.com/openai/v1/responses?api-version=v1"
     = None);

  (* 2. xAI continuation shape *)
  let checkpoint : Responses_ws.checkpoint =
    {
      response_id = "resp_1";
      request =
        json_of_string
          {|{"type":"response.create","model":"grok","store":true,"instructions":"sys","input":[{"role":"user","content":"hi"}]}|};
      output =
        [
          json_of_string
            {|{"type":"message","role":"assistant","content":[{"type":"output_text","text":"yo"}]}|};
        ];
    }
  in
  let next store =
    json_of_string
      (Printf.sprintf
         {|{"type":"response.create","model":"grok","store":%s,"instructions":"sys","input":[{"role":"user","content":"hi"},{"type":"message","role":"assistant","content":[{"type":"output_text","text":"yo"}]},{"role":"user","content":"again"}]}|}
         store)
  in
  let message, mode =
    Responses_ws.create ~shape:Responses_ws.xai_continuation_shape ~checkpoint
      (next "false")
  in
  check "xai store false full" (mode = Responses_ws.Full);
  check "xai full no previous"
    (Responses_ws.string_field "previous_response_id" message = None);
  let message, mode =
    Responses_ws.create ~shape:Responses_ws.xai_continuation_shape ~checkpoint
      (next "true")
  in
  check "xai store true incremental" (mode = Responses_ws.Incremental);
  check "xai incremental previous"
    (Responses_ws.string_field "previous_response_id" message = Some "resp_1");
  check "xai incremental drops instructions"
    (Responses_ws.field "instructions" message = None);
  (match Responses_ws.field "input" message with
   | Some (Json.Array [ _ ]) -> ()
   | _ -> failwith "par214b: xai delta is one item");

  (* 3. parser hosted wiring: openai vocabulary on the default
     metadata key, native key untouched *)
  let parser =
    Provider_responses.create_parser ~hosted:Provider_responses.openai_hosted ()
  in
  let feed item =
    match
      Provider_responses.step parser
        (Printf.sprintf
           {|{"type":"response.output_item.done","output_index":0,"item":%s}|}
           item)
    with
    | Ok events -> events
    | Error e -> failwith ("par214b: step " ^ e.message)
  in
  let tool_names events =
    List.filter_map
      (function Turn.Tool_call { name; _ } -> Some name | _ -> None)
      events
  in
  check "clock_call recognized"
    (tool_names
       (feed {|{"type":"clock_call","id":"clk_1","call_id":"c1"}|})
     = [ "clock" ]);
  check "video_read_call recognized"
    (tool_names
       (feed
          {|{"type":"video_read_call","id":"vid_1","call_id":"c2","source":"file_1"}|})
     = [ "video_read" ]);
  check "reasoning_deadline recognized"
    (tool_names
       (feed
          {|{"type":"reasoning_deadline","id":"rd_1","deadline":"2026-01-01T00:00:00Z"}|})
     = [ "reasoning_deadline" ]);
  check "current_time_reminder recognized"
    (tool_names
       (feed
          {|{"type":"current_time_reminder","id":"ctr_1","current_time":"2026-01-01T00:00:00Z"}|})
     = [ "current_time_reminder" ]);
  (* without hosted wiring the same item is ignored (the old break) *)
  let plain = Provider_responses.create_parser () in
  (match
     Provider_responses.step plain
       {|{"type":"response.output_item.done","output_index":0,"item":{"type":"clock_call","id":"clk_2","call_id":"c3"}}|}
   with
   | Ok events -> check "default parser ignores clock" (tool_names events = [])
   | Error e -> failwith ("par214b: plain step " ^ e.message));

  (* 4. hosted items inline at history position, timing order kept *)
  let timing type_ id =
    Message.Object
      [ ("type", Message.String type_); ("id", Message.String id) ]
  in
  let request =
    {
      (Provider_responses.default_request ~provider:"openai" ~model:"gpt-6"
         [
           Provider_openai.User "first";
           Provider_openai.Assistant_hosted
             [ timing "clock_call" "clk_a"; timing "clock_call_output" "clk_b" ];
           Provider_openai.User "second";
         ])
      with
      persistent_deadline = Some "24h";
    }
  in
  let input_types body =
    match Provider_openai.field "input" body with
    | Some (Message.Array items) ->
        List.map
          (fun item ->
            match Provider_openai.string_field "type" item with
            | Some type_ -> type_
            | None -> "?")
          items
    | _ -> []
  in
  check "hosted inline position"
    (input_types (Provider_responses.body request)
     = [ "message"; "clock_call"; "clock_call_output"; "message" ]);
  check "hosted inline filtered when persistent off"
    (input_types
       (Provider_responses.body { request with persistent_deadline = None })
     = [ "message"; "message" ]);

  (* 6. deadline validation: only 24h *)
  let native deadline =
    Provider3_wire.responses_native
      (Some
         (json_of_string
            (Printf.sprintf
               {|{"experimental":{"persistentReasoning":{"deadline":%s}}}|}
               deadline)))
      None
  in
  Provider3_wire.validate_persistent_deadline (native {|"24h"|});
  (match Provider3_wire.validate_persistent_deadline (native {|"1h"|}) with
   | () -> failwith "par214b: bad deadline accepted"
   | exception Failure message ->
       check "bad deadline wording" (contains message "24h"));

  (* 6. /compact transform: experimental+clock, no effort; off
     filters timing items even when the overlay reintroduces them *)
  let compact_request =
    {
      (Provider_responses.default_request ~provider:"openai" ~model:"gpt-6"
         [
           Provider_openai.User "hi";
           Provider_openai.Assistant_hosted [ timing "clock_call" "clk_c" ];
         ])
      with
      persistent_deadline = Some "24h";
      options =
        {
          Provider_responses.default_options with
          reasoning_effort = Some "high";
        };
    }
  in
  let overlay =
    Some
      (Message.Object
         [
           ( "reasoning",
             Message.Object [ ("effort", Message.String "low") ] );
         ])
  in
  let body = Provider_compact.endpoint_body ?overlay compact_request in
  let body_text = Provider_openai.json_to_string body in
  check "compact experimental" (contains body_text {|"experimental"|});
  check "compact clock tool" (contains body_text {|"type":"clock"|});
  check "compact no effort" (not (contains body_text {|"effort"|}));
  check "compact keeps timing" (contains body_text "clock_call");
  let body =
    Provider_compact.endpoint_body ?overlay
      { compact_request with persistent_deadline = None }
  in
  let body_text = Provider_openai.json_to_string body in
  check "compact off filters timing" (not (contains body_text "clock_call"));
  check "compact off no experimental"
    (not (contains body_text {|"experimental"|}));

  (* 7. video_read tool definition lowers to the native declaration *)
  let tool = Provider_responses.video_read_tool in
  check "video_read name" (tool.name = "video_read");
  let lowered = Provider_responses.lower_tool tool in
  check "video_read wire type"
    (Provider_openai.string_field "type" lowered = Some "video_read");
  check "video_read wire execution"
    (Provider_openai.string_field "execution" lowered = Some "server");
  (match
     Provider_responses.lower_tool ~native_tool_key:None tool
   with
   | _ -> failwith "par214b: video_read accepted on generic route"
   | exception Failure message ->
       check "video_read generic rejected"
         (contains message "does not support provider-native tool"));
  (* hostedTools config surface: declaration validates *)
  Provider_responses.validate_hosted_tool
    (Message.Object
       [
         ("type", Message.String "video_read");
         ("execution", Message.String "server");
       ]);
  (match
     Provider_responses.validate_hosted_tool
       (Message.Object
          [
            ("type", Message.String "video_read");
            ("execution", Message.String "client");
          ])
   with
   | () -> failwith "par214b: client video_read accepted"
   | exception Failure message ->
       check "video_read client wording"
         (contains message "supports only server execution"));

  (* 5. pool: affinity order, interrupt retire, fallback modes
     (needs bun + sqrequest like test_provider15) *)
  (match Sqrequest.find () with
   | None -> ()
   | Some _ -> (
       let server_script =
         "const srv=Bun.serve({port:0,fetch(req,s){if(s.upgrade(req))return;"
         ^ "return new Response('no',{status:400})},websocket:{message(ws,m){"
         ^ "ws.send(JSON.stringify({type:'response.created',response:{id:'resp_9'}}));"
         ^ "setTimeout(()=>ws.send(JSON.stringify({type:'response.completed',"
         ^ "response:{id:'resp_9',output:[]}})),250)}}});"
         ^ "console.log(srv.port);process.stdin.on('end',()=>process.exit(0))"
       in
       match
         Unix.open_process_args_full "bun"
           [| "bun"; "-e"; server_script |]
           (Unix.environment ())
       with
       | exception _ -> ()
       | ic, oc, _ec ->
           let port = int_of_string (String.trim (input_line ic)) in
           let url = Printf.sprintf "http://127.0.0.1:%d/responses" port in
           let body =
             {|{"model":"m","input":[{"role":"user","content":"hi"}],"stream":true}|}
           in
           let request headers =
             Provider_transport.make_request ~url ~body ~headers ()
           in
           Responses_ws.reset_metrics ();
           let run ?on_handshake session headers =
             Responses_ws.execute ~session ~name:"OpenAI Responses"
               ~idle_timeout_ms:5000 ?on_handshake (request headers)
               ~on_payload:(fun _ -> ())
           in
           check "ws done"
             (run "aff" [ ("x-a", "1"); ("x-b", "2") ] = Responses_ws.Done);
           Responses_ws.complete "aff";
           check "checkpoint promoted"
             (Responses_ws.checkpoint_response_id "aff" = Some "resp_9");
           check "ws reuse reordered headers"
             (run "aff" [ ("x-b", "2"); ("x-a", "1") ] = Responses_ws.Done);
           check "affinity no rotation"
             (List.assoc_opt "rotation" (Responses_ws.metrics ()) = None);
           (* interrupt mid-exchange retires the socket *)
           let stop = ref false in
           Provider_transport.set_interrupt_check (Some (fun () -> !stop));
           let outcome =
             try
               ignore
                 (Responses_ws.execute ~session:"aff"
                    ~name:"OpenAI Responses" ~idle_timeout_ms:5000
                    (request [ ("x-a", "1"); ("x-b", "2") ])
                    ~on_payload:(fun _ -> stop := true));
               `No_raise
             with Provider_transport.Interrupted_stream -> `Interrupted
           in
           Provider_transport.set_interrupt_check None;
           check "interrupt raised" (outcome = `Interrupted);
           check "interrupt cancellation counted"
             (Option.value
                (List.assoc_opt "cancellation" (Responses_ws.metrics ()))
                ~default:0
              >= 1);
           check "interrupt checkpoint gone"
             (Responses_ws.checkpoint_response_id "aff" = None);
           check "after interrupt reconnects"
             (run "aff" [ ("x-a", "1"); ("x-b", "2") ] = Responses_ws.Done);
           Responses_ws.close "aff";
           (* fallback modes on a dead endpoint *)
           let dead =
             Provider_transport.make_request
               ~url:"http://127.0.0.1:1/responses" ~body ()
           in
           let failures () =
             Option.value
               (List.assoc_opt "connect-failure" (Responses_ws.metrics ()))
               ~default:0
           in
           let before = failures () in
           check "request fallback"
             (Responses_ws.execute ~session:"dead-req"
                ~name:"OpenAI Responses" ~idle_timeout_ms:5000
                ~connect_timeout_ms:3000 ~fallback_mode:Responses_ws.Request
                dead ~on_payload:(fun _ -> ())
              = Responses_ws.Fallback);
           check "request fallback not sticky"
             (Responses_ws.execute ~session:"dead-req"
                ~name:"OpenAI Responses" ~idle_timeout_ms:5000
                ~connect_timeout_ms:3000 ~fallback_mode:Responses_ws.Request
                dead ~on_payload:(fun _ -> ())
              = Responses_ws.Fallback
             && failures () = before + 2);
           (match
              Responses_ws.execute ~session:"dead-never"
                ~name:"OpenAI Responses" ~idle_timeout_ms:5000
                ~connect_timeout_ms:3000 ~fallback_mode:Responses_ws.Never
                dead ~on_payload:(fun _ -> ())
            with
            | Responses_ws.Failed _ -> ()
            | _ -> failwith "par214b: never mode fell back");
           Responses_ws.close_all ();
           close_out oc));

  print_endline "test_par214b ok"
