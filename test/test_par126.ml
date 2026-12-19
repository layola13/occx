(* par126: config endpoints dual-serve vs original v2.5.1
   (GET /api/config, GET /api/config/shell, PATCH
   /api/experimental/config). Shell list, methods and patch
   acceptance matched. Diffs fixed:
   - legacy mcp servers keep input order (was reversed) and
     server keys encode in schema order; compaction keys too.
   - legacy command [subtask] migrates to [subagent] (winning
     over legacy [subagent], which alone drops); native
     [commands] keep both. Command model stays in place.
   - legacy provider settings: known keys in compatible order,
     unknown after; native provider settings put timeout /
     headerTimeout / chunkTimeout first.
   - model/variant/limit keys encode in schema order; a model
     with options but no settings keys emits "settings":{}.
   - PATCH non-object/empty body: "Expected Config.Patch". *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par126: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let info_json text =
  match
    Config_load.parse_document ~home:"/tmp" ~dir:"/tmp" ~source:"par126"
      text
  with
  | Some info, _, _ -> Json.to_string (Config.info_to_json info)
  | None, _, _ -> failwith "par126: parse_document rejected"

let () =
  let json =
    info_json
      {|{"command":{"c1":{"template":"t","subtask":true},
                    "c2":{"template":"t","subagent":false,"subtask":true},
                    "c3":{"template":"t","subagent":true},
                    "c4":{"template":"t","description":"d","agent":"build",
                          "model":"opencode/iceman-free","subtask":true}},
         "mcp":{"local1":{"type":"local","command":["true"],"enabled":false},
                "remote1":{"type":"remote","url":"http://x","enabled":true}},
         "compaction":{"buffer":100,"auto":true},
         "provider":{"p1":{"npm":"@ai-sdk/openai-compatible",
           "options":{"timeout":1,"zzz":2,"apiKey":"k","baseURL":"http://x",
                      "aaa":3,"chunkTimeout":4},
           "models":{"m1":{"options":{"temperature":0.1}}}}}}|}
  in
  check "legacy subtask migrates"
    (contains json {|"c1":{"template":"t","subagent":true}|});
  check "subtask wins over legacy subagent"
    (contains json {|"c2":{"template":"t","subagent":true}|});
  check "legacy subagent alone drops"
    (contains json {|"c3":{"template":"t"}|});
  check "command model in place"
    (contains json
       {|"c4":{"template":"t","description":"d","agent":"build","model":|});
  check "mcp servers input order + schema keys"
    (contains json
       {|"servers":{"local1":{"type":"local","command":["true"],"disabled":true},"remote1":{"type":"remote","url":"http://x","disabled":false}}|});
  check "compaction schema order"
    (contains json {|"compaction":{"auto":true,"buffer":100}|});
  check "provider settings order"
    (contains json
       {|"settings":{"timeout":1,"chunkTimeout":4,"apiKey":"k","baseURL":"http://x","zzz":2,"aaa":3}|});
  check "model empty settings emitted"
    (contains json {|"settings":{},"body":{"temperature":0.1}|});
  let json =
    info_json
      {|{"commands":{"n1":{"template":"t","subagent":false,"subtask":true}},
         "providers":{"p1":{"package":"aisdk:x",
           "settings":{"zzz":1,"chunkTimeout":2,"timeout":3},
           "models":{"m1":{"limit":{"output":5,"context":10},
                           "variants":[{"settings":{"timeout":1},"id":"v"}],
                           "name":"M"}}}}}|}
  in
  check "native commands keep both keys"
    (contains json {|"n1":{"template":"t","subagent":false,"subtask":true}|});
  check "native provider timeouts first"
    (contains json {|"settings":{"timeout":3,"chunkTimeout":2,"zzz":1}|});
  check "model schema order"
    (contains json
       {|"m1":{"name":"M","variants":[{"id":"v","settings":{"timeout":1}}],"limit":{"context":10,"output":5}}|});
  (* PATCH payload decode wording through the serve handler *)
  let dir = Filename.temp_file "par126" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.5.1" store
  in
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call body =
    let request =
      match
        Http_server.parse_request
          (Printf.sprintf
             "PATCH /api/experimental/config HTTP/1.1\r\nhost: \
              localhost\r\ncontent-length: %d\r\n\r\n%s"
             (String.length body) body)
      with
      | Ok request -> request
      | Error message -> failwith message
    in
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      request
  in
  List.iter
    (fun body ->
      let response = call body in
      check ("patch non-object " ^ body)
        (response.status = 400
        && contains response.body "Expected Config.Patch"))
    [ "[]"; "123"; "null"; "true"; "" ];
  let response = call "notjson" in
  check "patch invalid json"
    (response.status = 400
    && contains response.body "Expected a valid JSON body");
  print_endline "test_par126 ok"
