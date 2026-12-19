(* par124: provider/model/agent/command dual-serve vs original
   v2.5.1 (fresh HOME, directory-activated location, custom
   config provider/agent/command). Agent/command lists and gets,
   provider/model lists, defaults, 404 shapes, disabled/hidden
   agents and disabled providers mostly matched already. Diffs
   fixed:
   - a config-created provider carried integrationID=<its id>;
     the original omits integrationID for custom providers (only
     catalog/integration providers carry it).
   - a config-created model carried type:"chat"; the original
     omits type when unset (schema/model.ts: unset means chat),
     so empty_model/model_of_json now leave type unset and the
     chat filters treat unset as chat. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par124: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let () =
  (* custom provider: no integrationID *)
  let custom =
    {
      (Models_catalog.empty_provider "myprov") with
      name = "My Prov";
      activation = Models_catalog.Enabled;
      package = "@opencode/ai/providers/openai-compatible";
    }
  in
  let json = Json.to_string (Models_catalog.provider_to_json custom) in
  check "custom provider omits integrationID"
    (not (contains json "integrationID"));
  check "custom provider id first"
    (contains json "{\"id\":\"myprov\",\"name\":\"My Prov\"");
  (* catalog provider: integrationID = id *)
  let catalog_json =
    match
      Json.parse
      {|{"deepseek":{"id":"deepseek","name":"DeepSeek","env":["DEEPSEEK_API_KEY"],"npm":"@ai-sdk/openai-compatible","api":"https://api.deepseek.com","models":{"deepseek-flash":{"id":"deepseek-flash","name":"DeepSeek Flash","release_date":"2026-01-01","modalities":{"input":["text"],"output":["text"]},"capabilities":{"tools":{"supported":true}},"cost":{"input":0.1,"output":0.2},"limit":{"context":1000,"output":100}}}}}|}
    with
    | Ok value -> value
    | Error _ -> failwith "par124: catalog json"
  in
  let catalog = Models_catalog.decode_catalog catalog_json in
  check "catalog decoded" (List.length catalog = 1);
  let snapshot = List.hd catalog in
  let json =
    Json.to_string (Models_catalog.provider_to_json snapshot.provider)
  in
  check "catalog provider integrationID"
    (contains json "\"integrationID\":\"deepseek\"");
  (* custom model: type omitted, still a chat model *)
  let model = Models_catalog.empty_model "myprov" "mymodel" in
  check "empty model type unset" (model.type_ = "");
  check "empty model is chat" (Models_catalog.is_chat_model model);
  let json = Json.to_string (Models_catalog.model_to_json model) in
  check "custom model omits type" (not (contains json "\"type\""));
  (* typed model keeps type *)
  let typed = { model with type_ = "image" } in
  check "image model not chat"
    (not (Models_catalog.is_chat_model typed));
  let json = Json.to_string (Models_catalog.model_to_json typed) in
  check "typed model keeps type" (contains json "\"type\":\"image\"");
  (* available_models includes unset-type models *)
  let catalog =
    [
      {
        Models_catalog.provider = custom;
        models = [ model ];
        environment = [];
      };
    ]
  in
  let available = Models_catalog.available_models catalog in
  check "available includes unset type"
    (List.exists
       (fun (m : Models_catalog.model_info) -> m.id = "mymodel")
       available);
  print_endline "par124 ok"
