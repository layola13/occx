(* par217: core/cli remaining (codemode persistent shells into
   job.list, cli.json schema-invalid last-good fallback, video
   recovery messageID/callID threading) + Claude Agent
   context-window/pricing. Original: core codemode shell.ts
   startJob, cli config config.ts/schema.ts (Effect Schema
   decodeUnknownOption, excess stripped), video-generate.ts
   recovery target, claude-agent probe.ts/provider.ts
   (PRICE_SOURCES) + claude-context-caps.ts. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par217 check failed: " ^ name)

let parse text =
  match Json.parse text with
  | Ok json -> json
  | Error _ -> failwith ("bad json in test: " ^ text)

let field name json = Json.find name json

let write_file path text =
  let channel = open_out_bin path in
  output_string channel text;
  close_out channel

let read_file path =
  let channel = open_in_bin path in
  let text = really_input_string channel (in_channel_length channel) in
  close_in channel;
  text

let temp_dir label =
  let dir = Filename.temp_file label "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  dir

(* ---------- cli.json schema decode + last-good ---------- *)

let () =
  Unix.putenv "OPENCODE_CLI_CONFIG_CONTENT" "";
  let decode text = Tui_effects.decode_cli_config (parse text) in
  (* excess fields stripped recursively, not an error *)
  (match decode {|{"unknown":1,"theme":{"name":"x","extra":2},"mouse":true}|} with
   | Some json ->
       check "excess stripped" (field "unknown" json = None);
       check "nested excess stripped"
         (match field "theme" json with
          | Some theme ->
              field "extra" theme = None
              && field "name" theme = Some (Json.String "x")
          | None -> false);
       check "known kept" (field "mouse" json = Some (Json.Bool true))
   | None -> check "excess decode" false);
  (* known field wrong type / null / constraint fails whole decode *)
  List.iter
    (fun text -> check ("invalid: " ^ text) (decode text = None))
    [
      {|{"mouse":"x"}|};
      {|{"mouse":null}|};
      {|{"attention":{"volume":2}}|};
      {|{"leader":{"timeout":0}}|};
      {|{"leader":{"timeout":1.5}}|};
      {|{"theme":"dark"}|};
      {|{"attention":{"sounds":{"bogus":"x.wav"}}}|};
      {|{"keybinds":{"app.exit":123}}|};
      {|{"experimental":{"flag":"yes"}}|};
      {|{"scroll":{"speed":0}}|};
    ];
  check "int float ok" (decode {|{"leader":{"timeout":500.0}}|} <> None);
  (* keybinds: unknown name stripped, BindingObject rest kept *)
  (match
     decode
       {|{"keybinds":{"no.such":"ctrl+q","app.exit":{"key":"ctrl+q","custom":1}}}|}
   with
   | Some json -> (
       match field "keybinds" json with
       | Some keybinds ->
           check "unknown keybind stripped"
             (field "no.such" keybinds = None);
           check "binding object rest kept"
             (match field "app.exit" keybinds with
              | Some binding -> field "custom" binding = Some (Json.Number "1")
              | None -> false)
       | None -> check "keybinds present" false)
   | None -> check "keybind decode" false);
  (* tabs.enabled legacy normalize through merge *)
  let merged =
    Tui_effects.merge_cli_config (parse {|{"tabs":{"enabled":false}}|}) None
  in
  check "tabs.enabled -> mode off"
    (match field "tabs" merged with
     | Some tabs ->
         field "mode" tabs = Some (Json.String "off")
         && field "enabled" tabs = None
     | None -> false);
  (* load: valid, then schema-invalid keeps last-good *)
  let dir = temp_dir "par217cli" in
  let path = Filename.concat dir "cli.json" in
  write_file path {|{"mouse":true,"theme":{"name":"keep"}}|};
  let loaded = Tui_effects.load_config path in
  check "load valid" (field "mouse" loaded = Some (Json.Bool true));
  write_file path {|{"mouse":"x","theme":{"name":"drop"}}|};
  let loaded = Tui_effects.load_config path in
  check "schema-invalid keeps last-good"
    (field "mouse" loaded = Some (Json.Bool true)
    && (match field "theme" loaded with
        | Some theme -> field "name" theme = Some (Json.String "keep")
        | None -> false));
  (* save refused on schema-invalid disk file, file untouched *)
  let before = read_file path in
  let result =
    Tui_effects.update_config ~path loaded (fun current ->
        match current with
        | Json.Object fields ->
            Json.Object (("mouse", Json.Bool false) :: fields)
        | other -> other)
  in
  check "update refused returns passed" (result = loaded);
  check "update refused file untouched" (read_file path = before);
  (* excess preserved in file after a successful save; stripped
     from the returned config *)
  write_file path {|{"mouse":true,"unknown":7,"theme":{"name":"a","extra":2}}|};
  let loaded = Tui_effects.load_config path in
  check "excess not in loaded" (field "unknown" loaded = None);
  let updated =
    Tui_effects.update_config ~path loaded (fun current ->
        match current with
        | Json.Object fields ->
            Json.Object
              (("mouse", Json.Bool false)
              :: List.remove_assoc "mouse" fields)
        | other -> other)
  in
  check "update applied" (field "mouse" updated = Some (Json.Bool false));
  let disk = parse (read_file path) in
  check "excess preserved on disk"
    (field "unknown" disk = Some (Json.Number "7")
    && (match field "theme" disk with
        | Some theme -> field "extra" theme = Some (Json.Number "2")
        | None -> false));
  check "edit persisted" (field "mouse" disk = Some (Json.Bool false));
  (* schema-invalid env content dropped whole, plugins included *)
  write_file path {|{"mouse":true,"plugins":["file-plugin"]}|};
  Unix.putenv "OPENCODE_CLI_CONFIG_CONTENT"
    {|{"mouse":"x","plugins":["env-plugin"]}|};
  let loaded = Tui_effects.load_config path in
  check "invalid env dropped whole"
    (field "mouse" loaded = Some (Json.Bool true)
    && field "plugins" loaded
       = Some (Json.Array [ Json.String "file-plugin" ]));
  Unix.putenv "OPENCODE_CLI_CONFIG_CONTENT" ""

(* ---------- codemode persistent shell into job.list ---------- *)

let () =
  Background_jobs.clear ();
  Background_jobs.notify_hook := None;
  let dir = temp_dir "par217shell" in
  let registry =
    Shell_registry.make ~output_dir:(Filename.concat dir "shell")
      ~directory:dir ()
  in
  let phases =
    Codemode_exec.shell_durable_phases ~registry
      ~authorize:(fun _ -> Ok ()) ~cwd:dir ~session_id:"ses_par217"
      ~subagent_join:true ()
  in
  let start command persistent =
    match
      phases.start ~key:"k1"
        (Message.Object
           [
             ("command", Message.String command);
             ("persistent", Message.Bool persistent);
           ])
    with
    | Ok (Message.Object fields) -> (
        match List.assoc_opt "shellID" fields with
        | Some (Message.String id) -> id
        | _ -> failwith "start: no shellID")
    | Ok _ -> failwith "start: not object"
    | Error diagnostic -> failwith ("start: " ^ diagnostic.message)
  in
  let shell_id = start "sleep 30" true in
  let jobs = Background_jobs.all_jobs () in
  let job =
    match List.find_opt (fun (j : Background_jobs.job) -> j.id = shell_id) jobs with
    | Some job -> job
    | None -> failwith "persistent shell missing from job.list"
  in
  check "job kind shell" (job.kind = Background_jobs.Shell);
  check "job persistent" job.persistent;
  check "job command" (job.command = Some "sleep 30");
  check "job session" (job.session_id = "ses_par217");
  let json = Server_gap.job_json job in
  check "job_json shellID" (field "shellID" json = Some (Json.String shell_id));
  check "job_json persistent"
    (field "persistent" json = Some (Json.Bool true));
  check "job_json title" (field "title" json = Some (Json.String "sleep 30"));
  check "job_json no path" (field "path" json = None);
  check "job_json no model" (field "model" json = None);
  (* wait reattach does not duplicate the job *)
  (match
     phases.wait ~key:"k1"
       (Message.Object
          [
            ("shellID", Message.String shell_id);
            ("background", Message.Bool true);
            ("persistent", Message.Bool true);
          ])
   with
   | Ok _ -> ()
   | Error diagnostic -> failwith ("wait: " ^ diagnostic.message));
  check "wait no duplicate"
    (List.length
       (List.filter
          (fun (j : Background_jobs.job) -> j.id = shell_id)
          (Background_jobs.all_jobs ()))
     = 1);
  (* non-persistent codemode shell stays out of job.list *)
  let plain_id = start "sleep 30" false in
  check "non-persistent not listed"
    (List.for_all
       (fun (j : Background_jobs.job) -> j.id <> plain_id)
       (Background_jobs.all_jobs ()));
  phases.cancel
    (Message.Object [ ("shellID", Message.String plain_id) ]);
  (* quiet cancel kills and drops from list *)
  check "cancel_any"
    (Background_jobs.cancel_any ~quiet:true shell_id
     = Background_jobs.Cancelled_now);
  check "cancelled dropped"
    (List.for_all
       (fun (j : Background_jobs.job) -> j.id <> shell_id)
       (Background_jobs.all_jobs ()));
  (* natural exit delivers one watch notice *)
  let notices = ref [] in
  Background_jobs.notify_hook :=
    Some (fun job -> notices := job.Background_jobs.id :: !notices);
  let quick_id = start "echo par217-done" true in
  let deadline = Unix.gettimeofday () +. 10. in
  while
    (not (List.mem quick_id !notices))
    && Unix.gettimeofday () < deadline
  do
    Thread.delay 0.05
  done;
  Background_jobs.notify_hook := None;
  check "exit notice" (List.mem quick_id !notices);
  Background_jobs.clear ()

(* ---------- video recovery target ids ---------- *)

let () =
  let recovery : Job_recovery.recovery =
    {
      session_id = "ses_1";
      path = "/tmp/out.mp4";
      video_id = "vid_1";
      target =
        Some
          {
            base_directory = "/tmp/proj";
            cwd = Some "/tmp/proj/sub";
            agent = Some "build";
            message_id = "msg_42";
            call_id = "call_7";
            authorized_external = [ "/tmp/ext" ];
          };
    }
  in
  match Job_recovery.recovery_of_json (Job_recovery.recovery_to_json recovery) with
  | Some decoded -> (
      match decoded.target with
      | Some target ->
          check "video messageID round trip" (target.message_id = "msg_42");
          check "video callID round trip" (target.call_id = "call_7");
          check "video agent round trip" (target.agent = Some "build")
      | None -> check "video target present" false)
  | None -> check "video recovery decode" false

(* ---------- Claude pricing / window cap ---------- *)

let account fields = Json.Object fields

let () =
  let source = Claude_agent.price_source_of_account in
  check "subscription no price"
    (source (account [ ("apiProvider", Json.String "firstParty") ]) None
     = None);
  check "api key anthropic"
    (source
       (account
          [
            ("apiProvider", Json.String "firstParty");
            ("apiKeySource", Json.String "ANTHROPIC_API_KEY");
          ])
       None
     = Some "anthropic");
  check "bedrock source"
    (source (account [ ("apiProvider", Json.String "bedrock") ]) None
     = Some "amazon-bedrock");
  check "vertex source"
    (source (account [ ("apiProvider", Json.String "vertex") ]) None
     = Some "google-vertex");
  check "foundry source"
    (source (account [ ("apiProvider", Json.String "foundry") ]) None
     = Some "azure");
  check "mantle source"
    (source (account [ ("apiProvider", Json.String "mantle") ]) None
     = Some "anthropic");
  check "custom base url no price"
    (source
       (account
          [
            ("apiProvider", Json.String "firstParty");
            ("apiKeySource", Json.String "ANTHROPIC_API_KEY");
          ])
       (Some "https://example.invalid")
     = None);
  check "no apiProvider no price" (source (account []) None = None);
  (* listed lookup: [1m] strip, anthropic. strip, @default *)
  let listed id =
    {
      (Models_catalog.empty_model "anthropic" id) with
      family = Some "claude-opus";
      cost =
        [
          {
            Models_catalog.tier_size = None;
            input = 5.;
            output = 25.;
            cache_read = 0.5;
            cache_write = 6.25;
          };
        ];
    }
  in
  let catalog_model resolved : Claude_agent.catalog_model =
    {
      id = "opus";
      name = "Opus";
      efforts = [ "high" ];
      context_window = Some 1_000_000;
      resolved_model = Some resolved;
      hidden = false;
    }
  in
  let source_models =
    [
      listed "claude-opus-5";
      listed "claude-sonnet-5@default";
    ]
  in
  let found resolved =
    Option.map
      (fun (m : Models_catalog.model_info) -> m.id)
      (Claude_agent.listed_model source_models (catalog_model resolved))
  in
  check "listed [1m] strip" (found "claude-opus-5[1m]" = Some "claude-opus-5");
  check "listed anthropic. strip"
    (found "anthropic.claude-opus-5" = Some "claude-opus-5");
  check "listed @default"
    (found "claude-sonnet-5" = Some "claude-sonnet-5@default");
  check "listed miss" (found "claude-haiku-9" = None);
  (* billable copies cost, subscription borrows family only *)
  let entry = listed "claude-opus-5" in
  let billable =
    Claude_agent.model_info_of_catalog ~listed:entry ~billable:true
      (catalog_model "claude-opus-5")
  in
  check "billable cost copied" (billable.cost = entry.cost);
  check "billable family" (billable.family = Some "claude-opus");
  let subscription =
    Claude_agent.model_info_of_catalog ~listed:entry ~billable:false
      (catalog_model "claude-opus-5")
  in
  check "subscription no cost" (subscription.cost = []);
  check "subscription family borrowed"
    (subscription.family = Some "claude-opus");
  (* priceSource persistence round trip, old saves load as None *)
  let storage = Claude_agent.memory_storage () in
  Claude_agent.catalog_save_full storage ~price_source:"amazon-bedrock"
    [ catalog_model "claude-opus-5" ];
  let models, price_source = Claude_agent.catalog_load_full storage in
  check "priceSource persisted" (price_source = Some "amazon-bedrock");
  check "catalog persisted" (List.length models = 1);
  let storage = Claude_agent.memory_storage () in
  Claude_agent.catalog_save storage [ catalog_model "claude-opus-5" ];
  check "old save no priceSource"
    (snd (Claude_agent.catalog_load_full storage) = None);
  (* inject: borrowed pricing + 432k cap across providers *)
  let anthropic_snapshot : Models_catalog.snapshot =
    {
      provider = Models_catalog.empty_provider "anthropic";
      models =
        [
          {
            (listed "claude-opus-5") with
            limit_context = 1_000_000;
            limit_input = None;
          };
          {
            (Models_catalog.empty_model "anthropic" "other") with
            family = Some "other";
            limit_context = 1_000_000;
          };
        ];
      environment = [];
    }
  in
  let injected =
    Claude_agent.inject_catalog ~price_source:"anthropic"
      [ anthropic_snapshot ]
      [ catalog_model "claude-opus-5" ]
  in
  let model_of provider_id model_id =
    match
      List.find_opt
        (fun (s : Models_catalog.snapshot) -> s.provider.id = provider_id)
        injected
    with
    | Some snapshot ->
        List.find_opt
          (fun (m : Models_catalog.model_info) -> m.id = model_id)
          snapshot.models
    | None -> None
  in
  (match model_of "claude-agent" "opus" with
   | Some model ->
       check "inject cost borrowed" (model.cost = entry.cost);
       check "inject cap 432k" (model.limit_context = 432_000)
   | None -> check "inject claude-agent model" false);
  (match model_of "anthropic" "claude-opus-5" with
   | Some model -> check "cap applies to anthropic too" (model.limit_context = 432_000)
   | None -> check "anthropic model present" false);
  (match model_of "anthropic" "other" with
   | Some model ->
       check "non-claude not capped" (model.limit_context = 1_000_000)
   | None -> check "other model present" false);
  print_endline "par217 ok"
