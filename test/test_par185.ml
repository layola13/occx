(* par185: provider/model/agent/command dual-serve vs original
   v2.5.1 (fresh HOME, Basic auth, 127.0.0.1 probes; rich custom
   provider/agent/command config + global/project markdown,
   enabled/disabled providers, model.default variants, npm
   package mapping, env/file substitution, location params).
   - Already matched: provider/agent gets, types query matrix,
     methods, enabled/disabled providers, model.default fallback,
     npm mapping, env/file substitution, native providers.
   - Diffs fixed: legacy model interleaved string/{field} now
     migrates to compatibility.reasoningField (was dropped), and
     a malformed interleaved ({}, {field: non-string}) drops the
     whole provider like other strict legacy model fields.
     Command list order is entry order (global document, global
     markdown, project document, project markdown); merged config
     commands only append names no entry carried, so markdown
     descriptions keep winning. Provider/model settings encode
     apiKey/baseURL after the named schema keys (catalog
     opencode/cerebras merged settings), and legacy provider
     options keep input order past apiKey/baseURL (unknown keys
     and reasoningEffort alike). The cerebras attribution header
     applies only to the catalog cerebras provider, not a custom
     provider using the cerebras package. Legacy agent decode is
     strict: malformed permission effects, tools, options, or
     color drop the agent (markdown frontmatter color is caught
     and drops only the color); legacy request is an unknown key
     landing in request.body verbatim; body key order is options,
     then custom keys, then temperature/top_p. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par185: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let info_of text =
  match
    Config_load.parse_document ~home:"/tmp" ~dir:"/tmp" ~source:"par185"
      text
  with
  | Some info, _, _ -> info
  | None, _, _ -> failwith "par185: parse_document rejected"

let info_json text = Json.to_string (Config.info_to_json (info_of text))

let agent_names text =
  match (info_of text).Config.agents with
  | Some agents -> List.map fst agents
  | None -> []

let () =
  (* interleaved migrates to compatibility.reasoningField *)
  let json =
    info_json
      {|{"provider":{"il":{"npm":"@ai-sdk/openai-compatible",
           "options":{"apiKey":"k","baseURL":"http://127.0.0.1:9/v1"},
           "models":{"a":{"name":"A","interleaved":"reasoning_content"},
                     "b":{"name":"B","interleaved":{"field":"reasoning"}},
                     "c":{"name":"C","interleaved":true}}}}}|}
  in
  check "interleaved string -> reasoningField"
    (contains json {|"compatibility":{"reasoningField":"reasoning_content"}|});
  check "interleaved field -> reasoningField"
    (contains json {|"compatibility":{"reasoningField":"reasoning"}|});
  check "interleaved bool -> no compatibility"
    (not (contains json {|"interleaved"|}));
  (* malformed interleaved drops the whole provider *)
  List.iter
    (fun value ->
      let json =
        info_json
          (Printf.sprintf
             {|{"provider":{"il":{"npm":"@ai-sdk/openai-compatible",
                  "options":{"apiKey":"k"},
                  "models":{"m":{"name":"M","interleaved":%s}}}}}|}
             value)
      in
      check ("malformed interleaved drops provider: " ^ value)
        (not (contains json {|"il"|})))
    [ "{}"; {|{"field":5}|}; "5"; {|["x"]|} ];
  (* provider options keep input order past apiKey/baseURL *)
  let json =
    info_json
      {|{"provider":{"il":{"npm":"@ai-sdk/openai-compatible",
           "options":{"chunkTimeout":111,"headerTimeout":222,
                      "unknownOpt":"zzz","reasoningEffort":"low",
                      "apiKey":"k","baseURL":"http://127.0.0.1:9/v1"},
           "models":{"m":{"name":"M"}}}}}|}
  in
  check "provider settings order"
    (contains json
       {|"settings":{"headerTimeout":222,"chunkTimeout":111,"apiKey":"k","baseURL":"http://127.0.0.1:9/v1","unknownOpt":"zzz","reasoningEffort":"low"}|});
  (* legacy agent strict decode *)
  List.iter
    (fun (name, agent) ->
      check ("strict agent dropped: " ^ name)
        (agent_names
           (Printf.sprintf {|{"agent":{"bad":%s,"good":{"description":"g"}}}|}
              agent)
         = [ "good" ]))
    [
      ("permission bogus", {|{"permission":{"edit":"bogus"}}|});
      ("permission bash bogus", {|{"permission":{"bash":{"*":"bogus"}}}|});
      ("permission num", {|{"permission":{"edit":5}}|});
      ("permission string bogus", {|{"permission":"bogus"}|});
      ("tools string", {|{"tools":"all"}|});
      ("tools write string", {|{"tools":{"write":"yes"}}|});
      ("options array", {|{"options":[1]}|});
      ("color bad", {|{"color":"notacolor"}|});
      ("color short hex", {|{"color":"#abc"}|});
      ("color bool", {|{"color":true}|});
    ];
  check "valid agents kept"
    (agent_names
       {|{"agent":{"a":{"permission":"allow","tools":{"write":false},
                        "options":{"x":1},"color":"accent"},
                   "b":{"color":"#aabbcc"}}}|}
     = [ "a"; "b" ]);
  (* body order: options, custom, temperature; request is custom *)
  let json =
    info_json
      {|{"agent":{"a":{"description":"x","zzz":1,"aaa":2,
                        "temperature":0.5,
                        "options":{"foo":"bar","n":1},
                        "request":{"body":{"x":1}}}}}|}
  in
  check "agent body order + request verbatim"
    (contains json
       {|"body":{"foo":"bar","n":1,"zzz":1,"aaa":2,"request":{"body":{"x":1}},"temperature":0.5}|});
  (* markdown color caught, permission/tools strict *)
  check "markdown bad color kept without color"
    (match
       Agent.parse_agent_markdown ~directory:"/repo/.opencode"
         ~filepath:"/repo/.opencode/agent/bad.md" ~primary:false
         "---\ndescription: x\ncolor: notacolor\n---\nbody\n"
     with
     | Some (_, agent) -> agent.Config.color = None
     | None -> false);
  check "markdown bad permission dropped"
    (Agent.parse_agent_markdown ~directory:"/repo/.opencode"
       ~filepath:"/repo/.opencode/agent/bad.md" ~primary:false
       "---\ndescription: x\npermission:\n  edit: bogus\n---\nbody\n"
     = None);
  (* command entry order: global doc, global md, project doc,
     project md; markdown description wins in place *)
  let dir = Filename.temp_file "par185" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  Unix.mkdir (Filename.concat dir "command") 0o755;
  let oc =
    open_out (Filename.concat (Filename.concat dir "command") "gmd.md")
  in
  output_string oc "---\ndescription: global md\n---\ng\n";
  close_out oc;
  let doc text =
    match
      Config_load.parse_document ~home:"/tmp" ~dir:"/tmp" ~source:"par185"
        text
    with
    | Some info, _, _ -> Config_load.Document { info; path = Some "/tmp/x" }
    | None, _, _ -> failwith "par185: doc rejected"
  in
  let config =
    info_of
      {|{"command":{"gconf":{"template":"g","description":"global config"},
                     "pconf":{"template":"p","description":"project config"}}}|}
  in
  let commands =
    Server_seed.commands_with
      ~entries:
        [
          doc
            {|{"command":{"gconf":{"template":"g","description":"global config"}}}|};
          Config_load.Directory dir;
          doc
            {|{"command":{"pconf":{"template":"p","description":"project config"}}}|};
        ]
      ~mcp_prompts:[] config
    |> List.filter_map (fun command ->
           match Json.find "name" command with
           | Some (Json.String name) -> Some name
           | _ -> None)
  in
  check "command entry order"
    (commands
     = [ "init"; "review"; "goal"; "automation"; "gconf"; "gmd"; "pconf" ]);
  (* cerebras attribution only for the catalog provider *)
  let provider id =
    {
      Models_catalog.id;
      canonical = None;
      integration_id = None;
      name = id;
      activation = Models_catalog.Enabled;
      package = "@opencode/ai/providers/cerebras";
      settings = None;
      headers = None;
      body = None;
      identity = None;
    }
  in
  let applied =
    Provider_plugins.Attribution.apply
      Provider_plugins.Attribution.cerebras
      [ provider "cerebras"; provider "custom" ]
  in
  check "cerebras header on catalog provider"
    ((List.nth applied 0).Models_catalog.headers
     = Some [ ("X-Cerebras-3rd-Party-Integration", "opencode") ]);
  check "no cerebras header on custom provider"
    ((List.nth applied 1).Models_catalog.headers = None);
  print_endline "test_par185 ok"
