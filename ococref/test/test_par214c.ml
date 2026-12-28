(* par214c: video background recovery layer.
   1. job table persistence round-trip (running upsert, settle
      upsert, delete, pending order, undecodable rows dropped).
   2. Recovery JSON codec (original Place-shaped target, bare
      string base tolerated).
   3. Wording: finished/failed/cancelled, three unrecoverable
      failures, terminal defaults, synthetic payload metadata.
   4. Track with fake wait/blob: copy to videoPath targets,
      authorize per file, notice under notification id, row
      deleted after delivery; error settle; claimed-inline skip;
      caller/quiet cancel row handling.
   5. Restart sweep: terminal re-deliver + delete, conflict
      retains, session-gone deletes, running re-tracks with agent
      fallback, project-gone and unexpected degrade to cancelled.
   6. Memory fallback when no database is attached. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par214c: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let temp_dir name =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "%s-%d" name (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  dir

let read path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let wait_until name condition =
  let deadline = Unix.gettimeofday () +. 5. in
  let rec go () =
    if condition () then ()
    else if Unix.gettimeofday () >= deadline then
      failwith ("par214c: timeout waiting for " ^ name)
    else begin
      Thread.delay 0.01;
      go ()
    end
  in
  go ()

let target =
  {
    Job_recovery.base_directory = "/work/project";
    cwd = Some "/work/project/sub";
    agent = Some "build";
    message_id = "msg_1";
    call_id = "call_1";
    authorized_external = [ "/elsewhere/*" ];
  }

let recovery ?(session_id = "ses_1") ?(path = "/work/project/cat.mp4")
    ?(video_id = "video_1") ?(target = Some target) () =
  { Job_recovery.session_id; path; video_id; target }

let record ?notification_id ?recovery:recovery_opt () =
  Job_recovery.make_record
    ~notification_id:(Option.value notification_id ~default:"msg_notice1")
    ~recovery:(Option.value recovery_opt ~default:(recovery ()))
    ()

(* ---------- codec ---------- *)

let () =
  let original = recovery () in
  let json = Job_recovery.recovery_to_json original in
  check "codec kind" (Json.find "kind" json = Some (Json.String "video"));
  (match Json.find "target" json with
   | Some target_json -> (
       match Json.find "base" target_json with
       | Some base ->
           check "codec base place"
             (Json.find "absolute" base
              = Some (Json.String "/work/project"))
       | None -> failwith "par214c: codec base missing")
   | None -> failwith "par214c: codec target missing");
  check "codec round-trip"
    (Job_recovery.recovery_of_json json = Some original);
  let bare =
    match
      Json.parse
        {|{"kind":"video","sessionID":"ses_9","path":"/tmp/a.mp4","videoID":"video_9","target":{"base":"/tmp","messageID":"m","callID":"c","authorizedExternal":[]}}|}
    with
    | Ok json -> Job_recovery.recovery_of_json json
    | Error _ -> None
  in
  check "codec bare-string base"
    (match bare with
     | Some { Job_recovery.target = Some t; _ } ->
         t.Job_recovery.base_directory = "/tmp" && t.cwd = None
         && t.agent = None
     | _ -> false);
  check "codec wrong kind dropped"
    (Job_recovery.recovery_of_string
       {|{"kind":"shell","sessionID":"s","path":"p","videoID":"v"}|}
     = None);
  check "codec garbage dropped"
    (Job_recovery.recovery_of_string "not json" = None)

(* ---------- wording ---------- *)

let () =
  check "finished one"
    (Job_recovery.finished_output [ "/a/cat.mp4" ]
     = "Video request finished. Saved video: /a/cat.mp4.");
  check "finished many"
    (Job_recovery.finished_output [ "/a/cat.mp4"; "/a/cat-1.mp4" ]
     = "Video request finished. Saved 2 videos: /a/cat.mp4, /a/cat-1.mp4.");
  check "failed"
    (Job_recovery.failed_output ~path:"/a/cat.mp4" "boom"
     = "Video request failed for /a/cat.mp4: boom");
  check "cancelled"
    (Job_recovery.cancelled_output ~path:"/a/cat.mp4"
     = "Video request for /a/cat.mp4 was cancelled.");
  check "failure session"
    (Job_recovery.unrecoverable_output ~path:"/a/cat.mp4"
       Job_recovery.Session_gone
     = "Video request for /a/cat.mp4 couldn't be saved after the server \
        restarted: its session no longer exists.");
  check "failure project"
    (Job_recovery.unrecoverable_output ~path:"/a/cat.mp4"
       Job_recovery.Project_gone
     = "Video request for /a/cat.mp4 couldn't be saved after the server \
        restarted: its project folder no longer exists.");
  check "failure unexpected"
    (Job_recovery.unrecoverable_output ~path:"/a/cat.mp4"
       Job_recovery.Unexpected
     = "Video request for /a/cat.mp4 couldn't be saved after the server \
        restarted: an unexpected recovery error.");
  let base = record () in
  check "body completed default"
    (Job_recovery.body_of_record
       { base with Job_recovery.status = Job_recovery.Completed }
     = "Video request finished. Saved video: /work/project/cat.mp4.");
  check "body completed stored"
    (Job_recovery.body_of_record
       {
         base with
         Job_recovery.status = Job_recovery.Completed;
         output = Some "stored output";
       }
     = "stored output");
  check "body error default"
    (Job_recovery.body_of_record
       { base with Job_recovery.status = Job_recovery.Error_status }
     = "Video request failed for /work/project/cat.mp4.");
  check "body error stored"
    (Job_recovery.body_of_record
       {
         base with
         Job_recovery.status = Job_recovery.Error_status;
         error = Some "stored error";
       }
     = "stored error");
  check "body cancelled"
    (Job_recovery.body_of_record
       { base with Job_recovery.status = Job_recovery.Cancelled }
     = "Video request for /work/project/cat.mp4 was cancelled.");
  check "state running is cancelled"
    (Job_recovery.state_of_record base = "cancelled");
  let payload =
    Job_recovery.synthetic_payload ~id:"video_1" ~state:"completed"
      ~path:"/work/project/cat.mp4" "body text"
  in
  check "payload text"
    (Json.find "text" payload
     = Some
         (Json.String
            "<background-result kind=\"video\" id=\"video_1\" \
             state=\"completed\">\nbody text\n</background-result>"));
  check "payload description"
    (Json.find "description" payload = Some (Json.String "Video generation"));
  (match Json.find "metadata" payload with
   | Some metadata ->
       check "payload metadata source"
         (Json.find "source" metadata
          = Some (Json.String "generate_video"));
       check "payload metadata jobID"
         (Json.find "jobID" metadata = Some (Json.String "video_1"));
       check "payload metadata state"
         (Json.find "state" metadata = Some (Json.String "completed"));
       check "payload metadata path"
         (Json.find "path" metadata
          = Some (Json.String "/work/project/cat.mp4"))
   | None -> failwith "par214c: payload metadata missing")

(* ---------- persistence ---------- *)

let open_db () =
  match Sqlite_store.open_store ":memory:" with
  | Ok db -> db
  | Error error -> failwith (Sqlite_store.error_to_string error)

let () =
  let db = open_db () in
  let db = Some db in
  let first = record ~notification_id:"msg_b" () in
  let second =
    {
      (record ~notification_id:"msg_a"
         ~recovery:(recovery ~video_id:"video_2" ~path:"/work/dog.mp4" ())
         ())
      with
      Job_recovery.time_created = Int64.sub first.Job_recovery.time_created 1000L;
    }
  in
  check "persist running" (Job_recovery.persist_running db first);
  check "persist running 2" (Job_recovery.persist_running db second);
  (* An undecodable row and a foreign-kind row are dropped from
     pending, not deleted. *)
  (match db with
   | Some store ->
       ignore
         (Sqlite_store.exec store
            "INSERT INTO job (notification_id, id, session_id, kind, \
             status, recovery, time_created, time_updated) VALUES \
             ('msg_bad', 'video_bad', 'ses_1', 'video', 'running', \
             'not json', 1, 1), ('msg_shell', 'shell_1', 'ses_1', \
             'shell', 'running', \
             '{\"kind\":\"shell\",\"sessionID\":\"ses_1\"}', 2, 2);")
   | None -> ());
  let pending = Job_recovery.pending db in
  check "pending drops undecodable and foreign"
    (List.map
       (fun (r : Job_recovery.record) -> r.Job_recovery.notification_id)
       pending
     = [ "msg_a"; "msg_b" ]);
  let loaded = List.nth pending 1 in
  check "pending round-trip recovery"
    (loaded.Job_recovery.recovery = first.Job_recovery.recovery);
  check "pending round-trip title"
    (loaded.Job_recovery.title = Some "/work/project/cat.mp4");
  check "pending round-trip status"
    (loaded.Job_recovery.status = Job_recovery.Running);
  (* Settle upserts the terminal row in place. *)
  check "persist settled"
    (Job_recovery.persist_settled db first
       ~status:Job_recovery.Completed
       ~output:(Some "Video request finished. Saved video: x.")
       ~error:None);
  let pending = Job_recovery.pending db in
  check "settled still pending until ack" (List.length pending = 2);
  let settled =
    List.find
      (fun (r : Job_recovery.record) ->
        r.Job_recovery.notification_id = "msg_b")
      pending
  in
  check "settled status/output"
    (settled.Job_recovery.status = Job_recovery.Completed
    && settled.Job_recovery.output
       = Some "Video request finished. Saved video: x."
    && settled.Job_recovery.error = None);
  (* Cancelled settle does not persist through persist_settled. *)
  check "cancelled settle refused"
    (not
       (Job_recovery.persist_settled db second
          ~status:Job_recovery.Cancelled ~output:None ~error:None));
  check "persist cancelled (caller)"
    (Job_recovery.persist_cancelled db second);
  (* Delete after acknowledgement. *)
  check "delete" (Job_recovery.delete db "msg_b");
  check "delete again" (Job_recovery.delete db "msg_a");
  check "pending empty after delete" (Job_recovery.pending db = [])

(* ---------- memory fallback ---------- *)

let () =
  let record = record ~notification_id:"msg_memory" () in
  check "memory persist" (Job_recovery.persist_running None record);
  check "memory pending"
    (List.exists
       (fun (r : Job_recovery.record) ->
         r.Job_recovery.notification_id = "msg_memory")
       (Job_recovery.pending None));
  check "memory delete" (Job_recovery.delete None "msg_memory");
  check "memory pending empty"
    (not
       (List.exists
          (fun (r : Job_recovery.record) ->
            r.Job_recovery.notification_id = "msg_memory")
          (Job_recovery.pending None)))

(* ---------- track with fake wait/blob ---------- *)

let () =
  Background_jobs.clear ();
  let dir = temp_dir "par214c-track" in
  let path = Filename.concat dir "cat.mp4" in
  let db = Some (open_db ()) in
  let delivered = ref [] in
  let authorized = ref [] in
  let record =
    record ~notification_id:"msg_track"
      ~recovery:(recovery ~path ~video_id:"video_track" ())
      ()
  in
  let job =
    Job_recovery.track ~db ~record ~model:(Some "prov/model") ~resume:true
      {
        Job_recovery.wait = (fun () -> Ok [ "blob-a"; "blob-b" ]);
        authorize =
          (fun ~index ~target ->
            authorized := (index, target) :: !authorized;
            Ok ());
        copy_blob =
          (fun ~index:_ ~target ~blob ->
            let channel = open_out_bin target in
            output_string channel blob;
            close_out channel;
            Ok ());
        cancel = (fun () -> ());
        deliver =
          (fun record ~state ~body ~resume ->
            delivered :=
              (record.Job_recovery.notification_id, state, body, resume)
              :: !delivered;
            `Delivered);
      }
  in
  check "track registers notification id"
    (job.Background_jobs.notification_id = Some "msg_track");
  check "track registers kind/path"
    (job.Background_jobs.kind = Background_jobs.Video
    && job.Background_jobs.path = Some path);
  wait_until "track delivered" (fun () -> !delivered <> []);
  check "track copied first to path" (read path = "blob-a");
  check "track copied second to -1"
    (read (Filename.concat dir "cat-1.mp4") = "blob-b");
  check "track authorized per file"
    (List.rev !authorized
     = [ (0, path); (1, Filename.concat dir "cat-1.mp4") ]);
  (match !delivered with
   | [ (notification_id, state, body, resume) ] ->
       check "track notice id/state/resume"
         (notification_id = "msg_track" && state = "completed" && resume);
       check "track notice body"
         (body
          = Printf.sprintf
              "Video request finished. Saved 2 videos: %s, %s." path
              (Filename.concat dir "cat-1.mp4"))
   | _ -> failwith "par214c: track delivered shape");
  wait_until "track row deleted" (fun () -> Job_recovery.pending db = []);
  check "track job settled"
    (job.Background_jobs.status = Background_jobs.Completed)

let () =
  Background_jobs.clear ();
  let db = Some (open_db ()) in
  let delivered = ref [] in
  let record =
    record ~notification_id:"msg_track_err"
      ~recovery:(recovery ~video_id:"video_err" ())
      ()
  in
  ignore
    (Job_recovery.track ~db ~record ~model:None ~resume:false
       {
         Job_recovery.wait = (fun () -> Error "provider exploded");
         authorize = (fun ~index:_ ~target:_ -> Ok ());
         copy_blob = (fun ~index:_ ~target:_ ~blob:_ -> Ok ());
         cancel = (fun () -> ());
         deliver =
           (fun _record ~state ~body ~resume ->
             delivered := (state, body, resume) :: !delivered;
             `Delivered);
       });
  wait_until "track error delivered" (fun () -> !delivered <> []);
  check "track error wording"
    (!delivered
     = [
         ( "error",
           "Video request failed for /work/project/cat.mp4: provider \
            exploded",
           false );
       ]);
  wait_until "track error row deleted" (fun () ->
      Job_recovery.pending db = [])

(* Conflict on delivery retains the terminal row for the sweep. *)
let () =
  Background_jobs.clear ();
  let db = Some (open_db ()) in
  let record =
    record ~notification_id:"msg_conflict"
      ~recovery:(recovery ~video_id:"video_conflict" ())
      ()
  in
  ignore
    (Job_recovery.track ~db ~record ~model:None ~resume:true
       {
         Job_recovery.wait = (fun () -> Ok [ "blob" ]);
         authorize = (fun ~index:_ ~target:_ -> Ok ());
         copy_blob = (fun ~index:_ ~target:_ ~blob:_ -> Ok ());
         cancel = (fun () -> ());
         deliver = (fun _record ~state:_ ~body:_ ~resume:_ -> `Conflict);
       });
  wait_until "conflict row retained terminal" (fun () ->
      match Job_recovery.pending db with
      | [ row ] -> row.Job_recovery.status = Job_recovery.Completed
      | _ -> false)

(* Caller cancel: cancelled notice + row deleted. Quiet cancel:
   no notice, row deleted. *)
let cancel_case ~quiet ~notification_id ~video_id =
  Background_jobs.clear ();
  let db = Some (open_db ()) in
  let delivered = ref [] in
  let release = ref false in
  let record =
    record ~notification_id ~recovery:(recovery ~video_id ()) ()
  in
  let job =
    Job_recovery.track ~db ~record ~model:None ~resume:true
      {
        Job_recovery.wait =
          (fun () ->
            while not !release do
              Thread.delay 0.005
            done;
            Error "cancelled");
        authorize = (fun ~index:_ ~target:_ -> Ok ());
        copy_blob = (fun ~index:_ ~target:_ ~blob:_ -> Ok ());
        cancel = (fun () -> ());
        deliver =
          (fun _record ~state ~body ~resume:_ ->
            delivered := (state, body) :: !delivered;
            `Delivered);
      }
  in
  check "cancel outcome"
    (Background_jobs.cancel ~quiet "ses_1" video_id
     = Background_jobs.Cancelled_now);
  release := true;
  wait_until "cancel row deleted" (fun () -> Job_recovery.pending db = []);
  check "cancel job status"
    (job.Background_jobs.status = Background_jobs.Cancelled);
  !delivered

let () =
  let delivered =
    cancel_case ~quiet:false ~notification_id:"msg_cancel"
      ~video_id:"video_cancel"
  in
  check "caller cancel notice"
    (delivered
     = [
         ( "cancelled",
           "Video request for /work/project/cat.mp4 was cancelled." );
       ]);
  let delivered =
    cancel_case ~quiet:true ~notification_id:"msg_quiet"
      ~video_id:"video_quiet"
  in
  check "quiet cancel no notice" (delivered = [])

(* ---------- restart sweep ---------- *)

let sweep_ops ~session ~directory_exists ~track ~deliver =
  { Job_recovery.session; directory_exists; track; deliver }

let () =
  Background_jobs.clear ();
  let db = Some (open_db ()) in
  (* Terminal completed + error + cancelled rows re-deliver. *)
  let completed =
    {
      (record ~notification_id:"msg_done"
         ~recovery:(recovery ~video_id:"video_done" ())
         ())
      with
      Job_recovery.status = Job_recovery.Completed;
      output = Some "stored done";
    }
  in
  let failed =
    {
      (record ~notification_id:"msg_failed"
         ~recovery:(recovery ~video_id:"video_failed" ())
         ())
      with
      Job_recovery.status = Job_recovery.Error_status;
      error = None;
    }
  in
  ignore (Job_recovery.persist db completed);
  ignore (Job_recovery.persist db failed);
  let delivered = ref [] in
  Job_recovery.sweep ~db
    (sweep_ops
       ~session:(fun _ -> Some (Some "build", "/work/project"))
       ~directory_exists:(fun _ -> true)
       ~track:(fun _record ~agent:_ -> failwith "terminal must not track")
       ~deliver:(fun record ~state ~body ~resume ->
         delivered :=
           (record.Job_recovery.notification_id, state, body, resume)
           :: !delivered;
         `Delivered));
  check "sweep terminal delivered resume:false"
    (List.rev !delivered
     = [
         ("msg_done", "completed", "stored done", false);
         ( "msg_failed",
           "error",
           "Video request failed for /work/project/cat.mp4.",
           false );
       ]);
  check "sweep terminal rows deleted" (Job_recovery.pending db = [])

let () =
  let db = Some (open_db ()) in
  (* Conflict retains; session-gone deletes. *)
  let conflicted =
    {
      (record ~notification_id:"msg_sweep_conflict"
         ~recovery:(recovery ~video_id:"video_sc" ())
         ())
      with
      Job_recovery.status = Job_recovery.Completed;
    }
  in
  ignore (Job_recovery.persist db conflicted);
  Job_recovery.sweep ~db
    (sweep_ops
       ~session:(fun _ -> Some (None, "/work/project"))
       ~directory_exists:(fun _ -> true)
       ~track:(fun _record ~agent:_ -> ())
       ~deliver:(fun _record ~state:_ ~body:_ ~resume:_ -> `Conflict));
  check "sweep conflict retains row"
    (List.length (Job_recovery.pending db) = 1);
  Job_recovery.sweep ~db
    (sweep_ops
       ~session:(fun _ -> None)
       ~directory_exists:(fun _ -> true)
       ~track:(fun _record ~agent:_ -> ())
       ~deliver:(fun _record ~state:_ ~body:_ ~resume:_ -> `Session_gone));
  check "sweep session-gone deletes row" (Job_recovery.pending db = [])

let () =
  Background_jobs.clear ();
  let db = Some (open_db ()) in
  (* Running + session exists: re-track same ids, agent from
     target; fake wait/blob completes and deletes the row. *)
  let dir = temp_dir "par214c-sweep" in
  let path = Filename.concat dir "dog.mp4" in
  let running =
    record ~notification_id:"msg_running"
      ~recovery:(recovery ~path ~video_id:"video_running" ())
      ()
  in
  ignore (Job_recovery.persist_running db running);
  let tracked_agent = ref None in
  let delivered = ref [] in
  Job_recovery.sweep ~db
    (sweep_ops
       ~session:(fun _ -> Some (Some "plan", dir))
       ~directory_exists:(fun _ -> true)
       ~track:(fun record ~agent ->
         tracked_agent := Some agent;
         ignore
           (Job_recovery.track ~db ~record ~model:None ~resume:false
              {
                Job_recovery.wait = (fun () -> Ok [ "blob-dog" ]);
                authorize = (fun ~index:_ ~target:_ -> Ok ());
                copy_blob =
                  (fun ~index:_ ~target ~blob ->
                    let channel = open_out_bin target in
                    output_string channel blob;
                    close_out channel;
                    Ok ());
                cancel = (fun () -> ());
                deliver =
                  (fun record ~state ~body ~resume ->
                    delivered :=
                      ( record.Job_recovery.notification_id,
                        record.Job_recovery.recovery.video_id,
                        state,
                        body,
                        resume )
                      :: !delivered;
                    `Delivered);
              }))
       ~deliver:(fun _record ~state:_ ~body:_ ~resume:_ ->
         failwith "running re-track must not synthetic-deliver"));
  check "sweep agent from target" (!tracked_agent = Some "build");
  wait_until "sweep re-track delivered" (fun () -> !delivered <> []);
  check "sweep re-track copied" (read path = "blob-dog");
  (match !delivered with
   | [ (notification_id, video_id, state, body, resume) ] ->
       check "sweep re-track same ids"
         (notification_id = "msg_running" && video_id = "video_running"
         && state = "completed" && not resume);
       check "sweep re-track body"
         (body = "Video request finished. Saved video: " ^ path ^ ".")
   | _ -> failwith "par214c: sweep re-track delivered shape");
  wait_until "sweep re-track row deleted" (fun () ->
      Job_recovery.pending db = [])

let () =
  let db = Some (open_db ()) in
  (* Agent fallback: no target agent -> session agent -> default. *)
  let no_agent_target = { target with Job_recovery.agent = None } in
  let running =
    record ~notification_id:"msg_agent"
      ~recovery:
        (recovery ~video_id:"video_agent" ~target:(Some no_agent_target) ())
      ()
  in
  ignore (Job_recovery.persist_running db running);
  let agents = ref [] in
  let sweep_with session_agent =
    Job_recovery.sweep ~db
      (sweep_ops
         ~session:(fun _ -> Some (session_agent, "/work/project"))
         ~directory_exists:(fun _ -> true)
         ~track:(fun _record ~agent -> agents := agent :: !agents)
         ~deliver:(fun _record ~state:_ ~body:_ ~resume:_ -> `Delivered))
  in
  sweep_with (Some "plan");
  sweep_with None;
  check "agent fallback session then default"
    (List.rev !agents = [ "plan"; "build" ]);
  ignore (Job_recovery.delete db "msg_agent")

let () =
  let db = Some (open_db ()) in
  (* Running + project folder gone: cancelled synthetic. *)
  let running =
    record ~notification_id:"msg_noproject"
      ~recovery:(recovery ~video_id:"video_np" ())
      ()
  in
  ignore (Job_recovery.persist_running db running);
  let delivered = ref [] in
  Job_recovery.sweep ~db
    (sweep_ops
       ~session:(fun _ -> Some (None, "/gone/project"))
       ~directory_exists:(fun _ -> false)
       ~track:(fun _record ~agent:_ -> failwith "must not track")
       ~deliver:(fun _record ~state ~body ~resume ->
         delivered := (state, body, resume) :: !delivered;
         `Delivered));
  check "sweep project-gone wording"
    (!delivered
     = [
         ( "cancelled",
           "Video request for /work/project/cat.mp4 couldn't be saved \
            after the server restarted: its project folder no longer \
            exists.",
           false );
       ]);
  check "sweep project-gone row deleted" (Job_recovery.pending db = [])

let () =
  let db = Some (open_db ()) in
  (* Running + session deleted: row deleted, no notice. *)
  let running =
    record ~notification_id:"msg_nosession"
      ~recovery:(recovery ~video_id:"video_ns" ())
      ()
  in
  ignore (Job_recovery.persist_running db running);
  Job_recovery.sweep ~db
    (sweep_ops ~session:(fun _ -> None)
       ~directory_exists:(fun _ -> true)
       ~track:(fun _record ~agent:_ -> failwith "must not track")
       ~deliver:(fun _record ~state:_ ~body:_ ~resume:_ ->
         failwith "session-gone must not deliver"));
  check "sweep session-gone running row deleted"
    (Job_recovery.pending db = [])

let () =
  let db = Some (open_db ()) in
  (* Running + track raises: unexpected-recovery cancelled. *)
  let running =
    record ~notification_id:"msg_unexpected"
      ~recovery:(recovery ~video_id:"video_un" ())
      ()
  in
  ignore (Job_recovery.persist_running db running);
  let delivered = ref [] in
  Job_recovery.sweep ~db
    (sweep_ops
       ~session:(fun _ -> Some (None, "/work/project"))
       ~directory_exists:(fun _ -> true)
       ~track:(fun _record ~agent:_ -> failwith "boom")
       ~deliver:(fun _record ~state ~body ~resume ->
         delivered := (state, body, resume) :: !delivered;
         `Delivered));
  check "sweep unexpected wording"
    (!delivered
     = [
         ( "cancelled",
           "Video request for /work/project/cat.mp4 couldn't be saved \
            after the server restarted: an unexpected recovery error.",
           false );
       ]);
  check "sweep unexpected row deleted" (Job_recovery.pending db = []);
  check "contains helper" (contains "abcdef" "cd")

let () = print_endline "par214c ok"
