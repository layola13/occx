(* Multi-terminal same session + status restoration.

   Original: execution lives in the background server; two TUIs
   share it, closing a terminal does not interrupt, and a claim
   surviving server shutdown/crash resumes on next start.
   Replica: the TUI process drives, so ownership is an flock
   (live owner) plus the durable time_suspended claim (stale
   owner). A second terminal must not drive concurrently, must
   see the active turn, and a dead owner's turn resumes. *)

open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("FAIL " ^ name) else Printf.printf "ok %s\n" name

let temp_dir () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      ("multiterm-" ^ string_of_int (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with _ -> ());
  dir

let () =
  let dir = temp_dir () in
  Unix.putenv "HOME" dir;
  Unix.putenv "XDG_STATE_HOME" (Filename.concat dir "state");
  Unix.putenv "XDG_DATA_HOME" (Filename.concat dir "data");
  Unix.putenv "XDG_CONFIG_HOME" (Filename.concat dir "config");
  Unix.putenv "XDG_CACHE_HOME" (Filename.concat dir "cache");

  (* ---- flock ownership across processes ---- *)
  let session_id = "ses_multiterm1" in
  check "not foreign before owner"
    (not (Session_claim.foreign_active session_id));
  (match Unix.fork () with
   | 0 ->
       (* owner terminal: hold the lock, then die like a closed
          terminal / crash (no release) *)
       ignore (Session_claim.acquire session_id);
       Unix.sleep 30;
       exit 0
   | pid ->
       Unix.sleepf 0.5;
       check "foreign while owner alive"
         (Session_claim.foreign_active session_id);
       check "second driver refused" (not (Session_claim.acquire session_id));
       Unix.kill pid Sys.sigkill;
       ignore (Unix.waitpid [] pid);
       Unix.sleepf 0.6;
       check "lock dies with owner"
         (not (Session_claim.foreign_active session_id));
       check "acquire after owner death" (Session_claim.acquire session_id);
       check "own lock is not foreign"
         (not (Session_claim.foreign_active session_id));
       Session_claim.release session_id);

  (* ---- durable claim in the database ---- *)
  let db =
    match
      Sqlite_store.open_store (Filename.concat dir "opencode.db")
    with
    | Ok db -> db
    | Error e -> failwith (Sqlite_store.error_to_string e)
  in
  let session = Session.create ~title:"multi" session_id in
  ignore (Session.add_message session (Message.user "resume me"));
  let location : Sqlite_store.session_location =
    {
      project_id = "proj_multi";
      directory = dir;
      workspace_id = None;
      path = None;
      slug = "multi";
      version = "2.5.1";
    }
  in
  ignore
    (Sqlite_store.exec db
       "INSERT INTO project (id, worktree, sandboxes, time_created, time_updated) VALUES ('proj_multi', '/tmp', '[]', 0, 0);");
  (match Sqlite_store.save_session db ~location session with
   | Ok _ -> ()
   | Error e -> failwith (Sqlite_store.error_to_string e));
  check "unclaimed initially"
    (Sqlite_store.session_claimed db session_id = Ok false);
  ignore (Sqlite_store.claim_session db session_id);
  check "claimed at turn start"
    (Sqlite_store.session_claimed db session_id = Ok true);
  check "list_suspended sees claim"
    (Sqlite_store.list_suspended_sessions db = Ok [ session_id ]);
  (* a later save (intermediate step persist) must not clear it *)
  ignore (Sqlite_store.save_session db ~location session);
  check "save keeps claim"
    (Sqlite_store.session_claimed db session_id = Ok true);
  check "resume counted"
    (Sqlite_store.count_session_resume db session_id = Ok (Some 1));

  (* ---- resume prompt from stale claim via hooks ---- *)
  let store = Session_store.create_store () in
  ignore (Session_store.put store session);
  let deep = Session_deep.make_state () in
  Session_deep.attach_db deep db;
  let paths : Platform.Paths.t =
    {
      home = dir;
      data = dir;
      cache = dir;
      config = dir;
      state = dir;
      tmp = dir;
      bin = dir;
      log = dir;
      repos = dir;
      db = Filename.concat dir "opencode.db";
    }
  in
  let env : Tui_data.env =
    {
      paths;
      directory = dir;
      version = "2.5.1";
      channel = "latest";
      store;
      deep = Some deep;
      current_session_id = Some session_id;
      server_urls = [];
      signed_in = false;
      fetch_limits = (fun () -> None);
      project_info = None;
      fetch_update = (fun _ -> Ok "{}");
      model_name = None;
      tokens = None;
      cost = 0.;
    }
  in
  let hooks = Tui_wiring.hooks_of_env env in
  check "stale claim resumes last user prompt"
    (hooks.on_resume_prompt session = Some "resume me");
  (* completed tail: only the release was lost, no resume *)
  ignore
    (Session.add_message session
       (Message.assistant ~agent:"build"
          ~model:{ Message.id = "m"; providerID = "p"; variant = None }
          ~time_completed:(Message.now_ms ()) []));
  check "completed tail does not resume"
    (hooks.on_resume_prompt session = None);
  check "completed tail releases claim"
    (Sqlite_store.session_claimed db session_id = Ok false);
  (* turn started/settled hooks claim and release *)
  hooks.on_turn_started session;
  check "turn_started claims"
    (Sqlite_store.session_claimed db session_id = Ok true);
  hooks.on_turn_released session;
  check "turn_released releases"
    (Sqlite_store.session_claimed db session_id = Ok false);

  (* ---- reload merges another process's turns ---- *)
  let backend_session = Session.create ~title:"multi" session_id in
  ignore (Session.add_message backend_session (Message.user "from A"));
  ignore
    (Session.add_message backend_session
       (Message.assistant ~agent:"build"
          ~model:{ Message.id = "m"; providerID = "p"; variant = None }
          []));
  let store2 = Session_store.create_store () in
  let local = Session.create ~title:"multi" session_id in
  ignore (Session.add_message local (Message.user "queued in B"));
  ignore (Session_store.put store2 local);
  Session_store.set_backend store2
    {
      load = (fun id -> if id = session_id then Some backend_session else None);
      load_metadata = (fun _ -> None);
      list = (fun ~order:_ ~parent:_ ~search:_ ~directory:_ ~project_id:_
                  ~subpath:_ ~archived:_ ~limit:_ -> []);
      save = (fun _ -> true);
      remove = (fun _ -> ());
      message_owner = (fun _ -> None);
    };
  (match Session_store.reload store2 session_id with
   | Some reloaded ->
       check "reload keeps live object" (reloaded == local);
       let texts =
         Session.history reloaded |> List.map Message.text_of
       in
       check "reload merges foreign + local queued"
         (texts = [ "from A"; ""; "queued in B" ])
   | None -> failwith "reload returned None");

  (* ---- tabs.json merge across terminals ---- *)
  let tabs_path = Filename.concat dir "tabs.json" in
  let tab id = Tui_sidebar.make_tab ~title:id id in
  Tui_sidebar.save_stored_tabs ~path:tabs_path ~directory:dir [ tab "ses_a" ];
  let loaded =
    Tui_sidebar.load_stored_tabs ~path:tabs_path ~directory:dir ()
  in
  check "tabs load" (List.map (fun t -> t.Tui_sidebar.session_id) loaded = [ "ses_a" ]);
  (* another terminal adds ses_b on disk *)
  let oc = open_out_bin tabs_path in
  output_string oc
    {|{"global":{"tabs":[],"unread":{}},"cwd":{"/DIR":{"tabs":[{"sessionID":"ses_a","title":"a"},{"sessionID":"ses_b","title":"b"}],"unread":{}}}}|}
  ;
  close_out oc;
  (* fix directory key to the real dir *)
  let ic = open_in_bin tabs_path in
  let text = really_input_string ic (in_channel_length ic) in
  close_in ic;
  let text =
    let needle = "/DIR" in
    match String.index_opt text '/' with
    | _ ->
        (* simple replace of the placeholder key *)
        let buf = Buffer.create (String.length text + String.length dir) in
        let rec go i =
          if i >= String.length text then ()
          else if
            i + String.length needle <= String.length text
            && String.sub text i (String.length needle) = needle
          then begin
            Buffer.add_string buf dir;
            go (i + String.length needle)
          end
          else begin
            Buffer.add_char buf text.[i];
            go (i + 1)
          end
        in
        go 0;
        Buffer.contents buf
  in
  let oc = open_out_bin tabs_path in
  output_string oc text;
  close_out oc;
  Tui_sidebar.save_stored_tabs ~path:tabs_path ~directory:dir [ tab "ses_a" ];
  let merged =
    Tui_sidebar.load_stored_tabs_raw ~path:tabs_path ~directory:dir ()
  in
  check "save does not erase other terminal tab"
    (List.map (fun t -> t.Tui_sidebar.session_id) merged
     = [ "ses_a"; "ses_b" ]);
  (* closing ses_b here (known now) stays closed *)
  Tui_sidebar.save_stored_tabs ~path:tabs_path ~directory:dir [ tab "ses_a" ];
  let after_close =
    Tui_sidebar.load_stored_tabs_raw ~path:tabs_path ~directory:dir ()
  in
  check "closed tab stays closed"
    (List.map (fun t -> t.Tui_sidebar.session_id) after_close = [ "ses_a" ]);

  (* ---- foreign interrupt: reopened terminal esc signals owner ---- *)
  let foreign_id = "ses_multiterm_foreign" in
  check "request_interrupt without owner is false"
    (not (Session_claim.request_interrupt foreign_id));
  (match Unix.fork () with
   | 0 ->
       Sys.set_signal Sys.sigusr1
         (Sys.Signal_handle (fun _ -> Unix._exit 42));
       ignore (Session_claim.acquire foreign_id);
       Unix.sleep 30;
       exit 0
   | pid ->
       Unix.sleepf 0.5;
       check "foreign owner pid recorded"
         (Session_claim.owner_pid foreign_id = Some pid);
       check "request_interrupt signals owner"
         (Session_claim.request_interrupt foreign_id);
       check "interrupt flag file written for owner poll"
         (Session_claim.interrupt_requested foreign_id
            ~since:(Unix.gettimeofday () -. 60.));
       let _, status = Unix.waitpid [] pid in
       check "owner received interrupt signal"
         (status = Unix.WEXITED 42);
       Unix.sleepf 0.6;
       check "lock free after owner interrupt exit"
         (not (Session_claim.foreign_active foreign_id)));

  print_endline "test_multiterm ok"
