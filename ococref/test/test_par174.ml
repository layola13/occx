(* par174: provider/model/agent/command dual-serve vs original
   v2.5.1 (fresh HOME, Basic auth, rich custom provider/agent/
   command config + markdown agent/command incl. nested/global,
   127.0.0.1 probes; activated location, custom entries compared,
   catalog snapshot/order known).
   - Already matched: provider/agent gets, model.default, types
     query matrix, methods, unknown ids, disabled/hidden/badmode
     agents, deprecated models, nested markdown names.
   - Diffs fixed: legacy model type was kept for valid Model.Type
     values (image/video/decision/realtime), hiding the model
     from the chat list and surfacing it under types=<type>;
     legacy migration drops type entirely (native providers keeps
     it). Legacy variant disabled was stripped instead of kept in
     settings (compatible-key order). Provider settings encode
     moved apiKey first, ahead of timeout; named settings now
     encode in schema order. Markdown command description lost
     to the config command because the plugin seed snapshot was
     built without markdown entries. Legacy model decode now
     drops the whole provider on non-object variants/limit/cost/
     modalities/options, non-object variant values, or non-string
     status, like the original. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par174: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let info_json text =
  match
    Config_load.parse_document ~home:"/tmp" ~dir:"/tmp" ~source:"par174"
      text
  with
  | Some info, _, _ -> Json.to_string (Config.info_to_json info)
  | None, _, _ -> failwith "par174: parse_document rejected"

let () =
  let json =
    info_json
      {|{"provider":{"myprov":{"npm":"@ai-sdk/openai-compatible",
           "options":{"apiKey":"k","baseURL":"http://127.0.0.1:9/v1",
                      "timeout":12345},
           "models":{"img":{"name":"Img","type":"image"},
                     "m":{"name":"M","type":5,
                          "variants":{"low":{"reasoningEffort":"low",
                                              "disabled":true}}}}}}}|}
  in
  check "legacy model type dropped (valid and non-string)"
    (contains json {|"img":{"name":"Img"}|}
    && not (contains json {|"type":|}));
  check "variant disabled kept, compatible-key order"
    (contains json
       {|"variants":[{"id":"low","settings":{"disabled":true,"reasoningEffort":"low"}}]|});
  check "provider settings schema order"
    (contains json
       {|"settings":{"timeout":12345,"apiKey":"k","baseURL":"http://127.0.0.1:9/v1"}|});
  let native =
    info_json
      {|{"providers":{"p1":{"name":"P",
           "package":"aisdk:@ai-sdk/openai-compatible",
           "models":{"img":{"name":"Img","type":"image"}}}}}|}
  in
  check "native model type kept"
    (contains native {|"img":{"type":"image","name":"Img"}|});
  List.iter
    (fun model ->
      let json =
        info_json
          (Printf.sprintf
             {|{"provider":{"p1":{"npm":"@ai-sdk/openai-compatible",
                  "name":"P","models":{"m":%s}}}}|}
             model)
      in
      check ("strict legacy model drops provider: " ^ model)
        (not (contains json {|"p1"|})))
    [
      {|{"name":"M","variants":{"v1":"nope"}}|};
      {|{"name":"M","variants":"nope"}|};
      {|{"name":"M","limit":"big"}|};
      {|{"name":"M","cost":"x"}|};
      {|{"name":"M","modalities":"x"}|};
      {|{"name":"M","options":"x"}|};
      {|{"name":"M","status":5}|};
    ];
  (* provider settings encode: named keys in schema order *)
  let provider =
    {
      (Models_catalog.empty_provider "myprov") with
      name = "My Prov";
      package = "@opencode/ai/providers/openai-compatible";
      settings =
        Some
          (Json.Object
             [
               ("apiKey", Json.String "k");
               ("timeout", Json.Number "12345");
               ("baseURL", Json.String "http://127.0.0.1:9/v1");
             ]);
    }
  in
  let json = Json.to_string (Models_catalog.provider_to_json provider) in
  check "provider_to_json settings order"
    (contains json
       {|"settings":{"timeout":12345,"apiKey":"k","baseURL":"http://127.0.0.1:9/v1"}|});
  (* markdown command beats config command of the same name *)
  let dir = Filename.temp_file "par174" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  Unix.mkdir (Filename.concat dir "command") 0o755;
  let oc =
    open_out (Filename.concat (Filename.concat dir "command") "mycmd.md")
  in
  output_string oc "---\ndescription: MD mycmd\n---\nmd template\n";
  close_out oc;
  let config =
    match
      Config_load.parse_document ~home:"/tmp" ~dir:"/tmp"
        ~source:"par174"
        {|{"command":{"mycmd":{"template":"Do it",
                                 "description":"my cmd"}}}|}
    with
    | Some info, _, _ -> info
    | None, _, _ -> failwith "par174: command config rejected"
  in
  let commands =
    Server_seed.commands_with
      ~entries:[ Config_load.Directory dir ]
      ~mcp_prompts:[] config
    |> List.map Json.to_string |> String.concat "\n"
  in
  check "markdown command description wins"
    (contains commands {|"name":"mycmd","description":"MD mycmd"|});
  print_endline "test_par174 ok"
