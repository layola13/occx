(* par163: provider/model/agent/command dual-serve vs original
   v2.5.1 (fresh HOME, Basic auth, custom provider/agent/command
   config + markdown agent/command, 127.0.0.1 probes; activated
   location compared, cold activation/catalog snapshot known).
   - Already matched once activated: provider/model/agent/command
     lists, gets, default, disabled provider, hidden agent,
     methods, unknown ids.
   - Diffs fixed: legacy config agents were reversed (the mode
     merge folded then List.rev'd even with no mode entries), so
     agent.list showed custom agents backwards; a config model
     type outside Model.Type (chat/decision/image/video/realtime,
     e.g. "embedding") was kept, hiding the model from the chat
     list instead of dropping the type; model.list types=chat
     excluded type-unset models (unset means chat). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par163: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let info_json text =
  match
    Config_load.parse_document ~home:"/tmp" ~dir:"/tmp" ~source:"par163"
      text
  with
  | Some info, _, _ -> Json.to_string (Config.info_to_json info)
  | None, _, _ -> failwith "par163: parse_document rejected"

let () =
  let json =
    info_json
      {|{"agent":{"myagent":{"description":"mine"},
                  "hiddenagent":{"description":"h","hidden":true},
                  "build":{"temperature":0.9}},
         "provider":{"myprov":{"npm":"@ai-sdk/openai-compatible",
           "models":{"mymodel":{"name":"My Model"},
                     "emb":{"name":"Emb","type":"embedding"},
                     "img":{"name":"Img","type":"image"}}}}}|}
  in
  check "legacy agents keep config order"
    (contains json {|"agents":{"myagent":|}
    && contains json {|"hiddenagent":|}
    && contains json {|"build":|});
  let index_of needle =
    let rec go i =
      if i + String.length needle > String.length json then -1
      else if String.sub json i (String.length needle) = needle then i
      else go (i + 1)
    in
    go 0
  in
  check "myagent before hiddenagent before build"
    (index_of {|"myagent":|} < index_of {|"hiddenagent":|}
    && index_of {|"hiddenagent":|} < index_of {|"build":|});
  check "invalid model type dropped, model kept"
    (contains json {|"emb":{"name":"Emb"}|}
    && not (contains json "embedding"));
  (* par174: legacy migration drops model type entirely (native
     providers spelling keeps it); the model stays a chat model. *)
  check "legacy model type dropped"
    (contains json {|"img":{"name":"Img"}|}
    && not (contains json {|"type":"image"|}));
  (* model.list types filter: unset type is chat *)
  let dir = Filename.temp_file "par163" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.5.1" store
  in
  ctx.Server_handlers.models <-
    [
      Json.Object
        [ ("id", Json.String "unset"); ("providerID", Json.String "p") ];
      Json.Object
        [
          ("id", Json.String "chatty");
          ("providerID", Json.String "p");
          ("type", Json.String "chat");
        ];
      Json.Object
        [
          ("id", Json.String "pic");
          ("providerID", Json.String "p");
          ("type", Json.String "image");
        ];
    ];
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call path =
    let request =
      match
        Http_server.parse_request
          (Printf.sprintf
             "GET %s HTTP/1.1\r\nhost: localhost\r\ncontent-length: \
              0\r\n\r\n"
             path)
      with
      | Ok request -> request
      | Error message -> failwith message
    in
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      request
  in
  let body = (call "/api/model?types=chat").body in
  check "types=chat includes unset and chat, excludes image"
    (contains body {|"unset"|} && contains body {|"chatty"|}
    && not (contains body {|"pic"|}));
  let body = (call "/api/model?types=image&types=chat").body in
  check "types order preserved"
    (contains body {|"pic"|} && contains body {|"unset"|});
  let body = (call "/api/model").body in
  check "default list is chat incl unset"
    (contains body {|"unset"|} && not (contains body {|"pic"|}));
  print_endline "test_par163 ok"
