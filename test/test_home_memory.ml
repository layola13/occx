(* home-memory (core/src/plugin/home-memory.ts): shared personal
   workspace reference + daily maintenance session. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("home_memory: " ^ name)

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  go 0

let user text =
  Message.User
    { base = Message.base (); text; files = None; agents = None; skills = None }

let assistant text =
  Message.Assistant
    {
      base = Message.base ();
      agent = "build";
      model = { providerID = "opencode"; id = "iceman-free"; variant = None };
      credentialID = None;
      content = [ Message.Text { text; native = None } ];
      snapshot = None;
      finish = Some "stop";
      rawFinish = None;
      native = None;
      cost = None;
      tokens = None;
      error = None;
      retry = None;
      time_first_token = None;
      time_streamed = None;
      time_completed = None;
    }

let info id ~updated ?title ?metadata ?(archived = false) () :
    Home_memory.session_info =
  {
    id;
    title;
    directory = "/proj/" ^ id;
    updated_ms = updated;
    metadata;
    archived;
  }

let () =
  (* cut: 4000 limit, 1500 head + [cut] + 2500 tail, UTF-16 units *)
  check "cut short" (Home_memory.cut "hi" = "hi");
  let long = String.make 5000 'a' in
  let cut = Home_memory.cut long in
  check "cut marker" (contains cut "\n[cut]\n");
  check "cut length"
    (Home_memory.utf16_length cut = 1500 + 7 + 2500);
  (* description paths *)
  let desc =
    Home_memory.description ~directory:"/data/files" ~skills:"/config/skills"
  in
  check "desc memory" (contains desc "/data/files/memory:");
  check "desc projects" (contains desc "/data/files/memory/projects/<name>");
  check "desc docs" (contains desc "/data/files/docs:");
  check "desc scripts" (contains desc "/data/files/scripts:");
  check "desc skills" (contains desc "/config/skills/<name>/SKILL.md");
  (* folders *)
  check "folders"
    (Home_memory.folders ~directory:"/data/files" ~skills:"/config/skills"
    = [
        "/data/files/memory";
        "/data/files/memory/projects";
        "/data/files/docs";
        "/data/files/scripts";
        "/config/skills";
      ]);
  (* transcript: user required, assistant text only, title quoted *)
  check "transcript no user"
    (Home_memory.transcript ~title:"t" ~directory:"/p" [ assistant "x" ] = "");
  let tr =
    Home_memory.transcript ~title:"a\"b" ~directory:"/p"
      [ user "hello"; assistant "world" ]
  in
  check "transcript body"
    (contains tr "user: hello" && contains tr "assistant: world"
    && contains tr "title=\"a'b\"");
  (* state roundtrip + invalid *)
  let state =
    { Home_memory.session = Some "ses_1"; pending = None; last = 123L }
  in
  check "state roundtrip"
    (Home_memory.state_of_json (Some (Home_memory.state_to_json state))
    = Some state);
  check "state invalid"
    (Home_memory.state_of_json
       (Some (Json.Object [ ("last", Json.String "x") ]))
    = None);
  check "maintenance meta"
    (Home_memory.is_maintenance_session
       (Some [ ("homeMemoryMaintenance", Json.Bool true) ])
    && not (Home_memory.is_maintenance_session None));
  (* run_maintenance state machine *)
  let storage = Hashtbl.create 4 in
  let prompted = ref [] in
  let created = ref [] in
  let archived = ref [] in
  let sessions =
    [
      info "ses_new" ~updated:200_000_000L ~title:"New" ();
      info "ses_maint" ~updated:200_000_000L
        ~metadata:[ ("homeMemoryMaintenance", Json.Bool true) ]
        ();
      info "ses_old" ~updated:1L ();
    ]
  in
  let deps : Home_memory.deps =
    {
      storage_get = (fun key -> Hashtbl.find_opt storage key);
      storage_set = (fun key value -> Hashtbl.replace storage key value);
      list_sessions = (fun () -> sessions);
      context =
        (fun id ->
          if id = "ses_new" then Some [ user "remember this" ] else Some []);
      get_session =
        (fun id -> List.find_opt (fun s -> s.Home_memory.id = id) sessions);
      create_session =
        (fun ~title:_ ~directory:_ ~metadata:_ ->
          created := "ses_maintenance" :: !created;
          "ses_maintenance");
      archive_session = (fun id -> archived := id :: !archived);
      prompt =
        (fun ~session_id ~text -> prompted := (session_id, text) :: !prompted);
    }
  in
  let run now =
    Home_memory.run_maintenance deps ~directory:"/data/files"
      ~skills:"/config/skills" ~home:"/home/u" ~now_ms:now
  in
  (* first run only marks watermark *)
  run 100_000_000L;
  check "first run no prompt" (!prompted = []);
  check "first run watermark"
    (match Home_memory.state_of_json (Hashtbl.find_opt storage "state/global") with
     | Some s -> s.last = 100_000_000L && s.session = None
     | None -> false);
  (* within a day: nothing *)
  run 100_000_001L;
  check "within day no prompt" (!prompted = []);
  (* after a day: collect cross-project, create+archive, prompt queue *)
  run (Int64.add 100_000_000L 86_400_000L);
  check "prompted once" (List.length !prompted = 1);
  let session_id, text = List.hd !prompted in
  check "maintenance session" (session_id = "ses_maintenance");
  check "archived" (!archived = [ "ses_maintenance" ]);
  check "prompt transcripts" (contains text "remember this");
  check "prompt excludes maintenance" (not (contains text "ses_maint"));
  check "state committed"
    (match Home_memory.state_of_json (Hashtbl.find_opt storage "state/global") with
     | Some s -> s.session = Some "ses_maintenance" && s.pending = None
     | None -> false);
  (* prompt failure keeps pending, does not advance last *)
  let storage2 = Hashtbl.create 4 in
  Hashtbl.replace storage2 "state/global"
    (Home_memory.state_to_json
       { session = None; pending = None; last = 0L });
  let deps_fail =
    {
      deps with
      storage_get = (fun key -> Hashtbl.find_opt storage2 key);
      storage_set = (fun key value -> Hashtbl.replace storage2 key value);
      prompt = (fun ~session_id:_ ~text:_ -> failwith "prompt failed");
    }
  in
  (try
     Home_memory.run_maintenance deps_fail ~directory:"/data/files"
       ~skills:"/config/skills" ~home:"/home/u" ~now_ms:200_000_000L;
     check "prompt failure raises" false
   with Failure _ -> ());
  check "pending kept"
    (match
       Home_memory.state_of_json (Hashtbl.find_opt storage2 "state/global")
     with
     | Some s -> s.pending = Some "ses_maintenance" && s.last = 0L
     | None -> false);
  (* flag: release channel default off, env/config can turn on *)
  let enabled channel entries =
    Server_seed.resolve_flags ~channel entries
    |> List.assoc_opt "home_memory"
    |> Option.map (fun (s : Server_seed.flag_state) -> s.enabled)
    |> Option.value ~default:false
  in
  check "release default off" (not (enabled "latest" []));
  check "dev default on" (enabled "dev" []);
  (* /memory slash (user addition): parse + config persist *)
  check "parse on" (Home_memory.parse_command "on" = Home_memory.On);
  check "parse off" (Home_memory.parse_command " OFF " = Home_memory.Off);
  check "parse status" (Home_memory.parse_command "" = Home_memory.Status);
  check "parse usage" (Home_memory.parse_command "x" = Home_memory.Usage);
  check "slash registry"
    (match Tui_slash.resolve "memory" with
     | Some c -> c.Tui_slash.arguments
     | None -> false);
  check "mini builtin"
    (List.exists
       (fun o -> o.Tui_slash.mini_name = "memory")
       (Tui_slash.mini_options ()));
  check "mini args" (Mini.memory_command_args "/memory on" = Some "on");
  let dir = Filename.temp_file "memcfg" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  (match
     Config_update.update ~directory:dir
       (Json.Object
          [ ( "experimental",
              Json.Object [ ("home_memory", Json.Bool true) ] ) ])
   with
   | Ok path ->
       let ic = open_in_bin path in
       let text = really_input_string ic (in_channel_length ic) in
       close_in ic;
       check "config persisted" (contains text "\"home_memory\": true")
   | Error message -> check ("config update: " ^ message) false);
  print_endline "test_home_memory: ok"
