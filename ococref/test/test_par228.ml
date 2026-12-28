(* par228: core/cli jobs tails.
   - codemode persistent shell: durable recovery row from start
     (shell.ts startJob background:true + job.ts persistBackground),
     restart sweep reattach/replay/lost (restart.ts recoverShellJob).
   - non-persistent foreground shell registers its job at start
     (shell.ts startJob for every non-automation call), unlisted
     and row-less until backgrounded (job.ts isBackgrounded /
     markBackground).
   - video recovery authorize decided from the target context
     (video-generate.ts track authorization, restart.ts
     recoverVideoJob): assertNotDenied vs assert per file. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par228: " ^ name)

let () =
  Background_jobs.clear ();
  Background_jobs.notify_hook := None;
  Job_recovery.attach None;
  let dir = Filename.temp_file "par228" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  let registry =
    Shell_registry.make ~output_dir:(Filename.concat dir "shell")
      ~directory:dir ()
  in
  let phases =
    Codemode_exec.shell_durable_phases ~registry
      ~authorize:(fun _ -> Ok ()) ~cwd:dir ~session_id:"ses_par228"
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
        | Some (Message.String id) -> (id, Message.Object fields)
        | _ -> failwith "start: no shellID")
    | Ok _ -> failwith "start: not object"
    | Error diagnostic -> failwith ("start: " ^ diagnostic.message)
  in
  let pending id =
    Job_recovery.pending_shell None
    |> List.find_opt (fun (r : Job_recovery.shell_record) ->
           r.shell_recovery.shell_id = id)
  in

  (* --- persistent codemode shell: row from start --- *)
  let persistent_id, _ = start "sleep 30" true in
  let job =
    match Background_jobs.find "ses_par228" persistent_id with
    | Some job -> job
    | None -> failwith "persistent job missing"
  in
  check "persistent backgrounded" job.backgrounded;
  check "persistent marker" job.persistent;
  check "persistent notification id" (job.notification_id <> None);
  check "persistent listed"
    (List.exists
       (fun (j : Background_jobs.job) -> j.id = persistent_id)
       (Background_jobs.list "ses_par228"));
  (match pending persistent_id with
   | Some record ->
       check "row running" (record.shell_status = Job_recovery.Running);
       check "row persistent" record.shell_recovery.persistent;
       check "row command" (record.shell_recovery.command = "sleep 30");
       check "row session"
         (record.shell_recovery.shell_session_id = "ses_par228");
       check "row notification = job notification"
         (Some record.shell_notification_id = job.notification_id)
   | None -> failwith "persistent recovery row missing");
  (* recovery JSON shape: persistent marker spread, as original *)
  (match job.recovery with
   | Some json ->
       check "recovery kind"
         (Json.find "kind" json = Some (Json.String "shell"));
       check "recovery persistent"
         (Json.find "persistent" json = Some (Json.Bool true))
   | None -> failwith "job recovery missing");
  ignore (Background_jobs.cancel ~quiet:true "ses_par228" persistent_id);
  check "quiet cancel deletes row" (pending persistent_id = None);

  (* --- non-persistent codemode shell: foreground job --- *)
  let foreground_id, data = start "sleep 30" false in
  let job =
    match Background_jobs.find "ses_par228" foreground_id with
    | Some job -> job
    | None -> failwith "foreground job not registered"
  in
  check "foreground not backgrounded" (not job.backgrounded);
  check "foreground no notification id" (job.notification_id = None);
  check "foreground unlisted"
    (not
       (List.exists
          (fun (j : Background_jobs.job) -> j.id = foreground_id)
          (Background_jobs.list "ses_par228")));
  check "foreground no row" (pending foreground_id = None);
  (match job.recovery with
   | Some json ->
       check "foreground recovery has no persistent marker"
         (Json.find "persistent" json = None)
   | None -> failwith "foreground recovery missing");
  (* backgrounding flips it: row + listing appear *)
  check "background flip" (Background_jobs.background job);
  check "flip assigns notification id" (job.notification_id <> None);
  check "backgrounded listed"
    (List.exists
       (fun (j : Background_jobs.job) -> j.id = foreground_id)
       (Background_jobs.list "ses_par228"));
  (match pending foreground_id with
   | Some record ->
       check "flipped row running"
         (record.shell_status = Job_recovery.Running);
       check "flipped row not persistent"
         (not record.shell_recovery.persistent)
   | None -> failwith "flipped recovery row missing");
  check "second flip is no-op" (not (Background_jobs.background job));
  ignore (Background_jobs.cancel ~quiet:true "ses_par228" foreground_id);
  check "flipped quiet cancel deletes row" (pending foreground_id = None);
  ignore data;

  (* foreground completion consumes the job, no row/notice *)
  let echo_id, echo_data = start "echo par228" false in
  (match phases.wait ~key:"k1" echo_data with
   | Ok _ -> ()
   | Error diagnostic -> failwith ("wait: " ^ diagnostic.message));
  (match Background_jobs.find "ses_par228" echo_id with
   | Some job -> check "foreground consumed" job.claimed
   | None -> failwith "echo job missing");
  check "echo no row" (pending echo_id = None);

  (* --- direct foreground shell (tool_bash): registered, ctrl+b
     backgrounds it through background_all --- *)
  let allow _ = Ok () in
  let input command =
    { Tool_bash.command; workdir = None; timeout = None; background = None }
  in
  let result = ref None in
  let thread =
    Thread.create
      (fun () ->
        result :=
          Some
            (Tool_bash.execute ~authorize:allow ~cwd:dir
               ~session_id:"ses_par228_direct" (input "sleep 30")))
      ()
  in
  let rec wait_registered tries =
    (* foreground job is unlisted; background_all only flips a
       registered blocking/foreground job *)
    let flipped = Background_jobs.background_all "ses_par228_direct" in
    if flipped <> [] then flipped
    else if tries <= 0 then failwith "direct foreground never registered"
    else begin
      Thread.delay 0.05;
      wait_registered (tries - 1)
    end
  in
  ignore (wait_registered 100);
  Thread.join thread;
  (match !result with
   | Some (Ok output) ->
       check "direct backgrounded running"
         (output.Tool_bash.status = Tool_bash.Running);
       (match output.shell_id with
        | Some shell_id ->
            (match Background_jobs.find "ses_par228_direct" shell_id with
             | Some job ->
                 check "direct job backgrounded" job.backgrounded;
                 check "direct row exists" (pending shell_id <> None)
             | None -> failwith "direct job missing");
            ignore
              (Background_jobs.cancel ~quiet:true "ses_par228_direct"
                 shell_id);
            check "direct row deleted on quiet cancel"
              (pending shell_id = None)
        | None -> failwith "direct shell_id missing")
   | Some (Error message) -> failwith ("direct: " ^ message)
   | None -> failwith "direct: no result");
  (* direct foreground completion: no listed job, no row *)
  (match
     Tool_bash.execute ~authorize:allow ~cwd:dir
       ~session_id:"ses_par228_direct" (input "echo done")
   with
   | Ok output -> check "direct echo output" (output.output = "done\n")
   | Error message -> failwith message);
  check "direct foreground unlisted after settle"
    (Background_jobs.list "ses_par228_direct"
    |> List.for_all (fun (j : Background_jobs.job) ->
           j.status <> Background_jobs.Running));

  (* --- shell restart sweep --- *)
  let record ~notification_id ~status ?output ?error ~session_id ~shell_id
      ~command ~persistent () : Job_recovery.shell_record =
    {
      shell_notification_id = notification_id;
      shell_status = status;
      shell_output = output;
      shell_error = error;
      shell_recovery =
        {
          shell_session_id = session_id;
          shell_id;
          command;
          persistent;
        };
      shell_time_created = 1L;
      shell_time_updated = 1L;
    }
  in
  List.iter
    (fun r -> ignore (Job_recovery.persist_shell None r))
    [
      record ~notification_id:"msg_lost" ~status:Job_recovery.Running
        ~session_id:"ses_alive" ~shell_id:"sh_lost" ~command:"sleep 9"
        ~persistent:true ();
      record ~notification_id:"msg_done" ~status:Job_recovery.Completed
        ~output:"hello\n" ~session_id:"ses_alive" ~shell_id:"sh_done"
        ~command:"echo hello" ~persistent:false ();
      record ~notification_id:"msg_err" ~status:Job_recovery.Error_status
        ~error:"boom" ~session_id:"ses_alive" ~shell_id:"sh_err"
        ~command:"false" ~persistent:false ();
      record ~notification_id:"msg_cancel"
        ~status:Job_recovery.Cancelled ~session_id:"ses_alive"
        ~shell_id:"sh_cancel" ~command:"sleep 1" ~persistent:false ();
      record ~notification_id:"msg_gone" ~status:Job_recovery.Running
        ~session_id:"ses_gone" ~shell_id:"sh_gone" ~command:"sleep 2"
        ~persistent:true ();
      record ~notification_id:"msg_live" ~status:Job_recovery.Running
        ~session_id:"ses_alive" ~shell_id:"sh_live" ~command:"sleep 3"
        ~persistent:true ();
      record ~notification_id:"msg_conflict"
        ~status:Job_recovery.Completed ~output:"x" ~session_id:"ses_alive"
        ~shell_id:"sh_conflict" ~command:"echo x" ~persistent:false ();
    ];
  let delivered = ref [] in
  Job_recovery.sweep_shell ~db:None
    {
      shell_session_exists = (fun id -> id = "ses_alive");
      reattach =
        (fun r -> r.shell_recovery.shell_id = "sh_live");
      deliver_shell =
        (fun r ~state ~body ->
          delivered :=
            (r.shell_recovery.shell_id, state, body) :: !delivered;
          if r.shell_recovery.shell_id = "sh_conflict" then `Conflict
          else `Delivered);
    };
  let delivered = List.rev !delivered in
  check "sweep deliveries"
    (delivered
    = [
        ("sh_cancel", "cancelled", "Command cancelled");
        ("sh_conflict", "completed", "x");
        ("sh_done", "completed", "hello\n");
        ("sh_err", "error", "boom");
        ( "sh_lost",
          "cancelled",
          "Command cancelled because the server restarted" );
      ]);
  let remaining =
    Job_recovery.pending_shell None
    |> List.map (fun (r : Job_recovery.shell_record) ->
           r.shell_recovery.shell_id)
  in
  check "sweep keeps reattached + conflict rows"
    (remaining = [ "sh_conflict"; "sh_live" ]);

  (* --- video authorize plan from target context --- *)
  let target : Job_recovery.target =
    {
      base_directory = "/work";
      cwd = Some "/work/sub";
      agent = Some "explore";
      message_id = "msg_1";
      call_id = "call_1";
      authorized_external = [ "/elsewhere/*" ];
    }
  in
  let context =
    Job_recovery.authorize_context ~session_id:"ses_v" ~agent:"explore"
      target
  in
  check "context session" (context.session_id = "ses_v");
  check "context agent" (context.agent = "explore");
  check "context message" (context.message_id = "msg_1");
  check "context call" (context.call_id = "call_1");
  check "context base" (context.base_directory = "/work");
  check "context cwd" (context.cwd = Some "/work/sub");
  let plan ~index ~file ~exists =
    Job_recovery.authorize_plan target ~index ~file ~exists
    |> List.map
         (fun (r : Job_recovery.authorize_request) ->
           ( (match r.mode with
              | Job_recovery.Assert -> "assert"
              | Job_recovery.Assert_not_denied -> "not-denied"),
             r.action,
             r.resources,
             r.save ))
  in
  check "inside first file: edit not-denied only"
    (plan ~index:0 ~file:"/work/out.mp4" ~exists:true
    = [ ("not-denied", "edit", [ "out.mp4" ], None) ]);
  check "inside replacing sibling: edit asserts"
    (plan ~index:1 ~file:"/work/out-1.mp4" ~exists:true
    = [ ("assert", "edit", [ "out-1.mp4" ], Some [ "*" ]) ]);
  check "inside new sibling: edit not-denied"
    (plan ~index:1 ~file:"/work/out-1.mp4" ~exists:false
    = [ ("not-denied", "edit", [ "out-1.mp4" ], None) ]);
  check "authorized external: not-denied + edit"
    (plan ~index:0 ~file:"/elsewhere/out.mp4" ~exists:false
    = [
        ("not-denied", "external_directory", [ "/elsewhere/*" ], None);
        ("not-denied", "edit", [ "/elsewhere/out.mp4" ], None);
      ]);
  check "unauthorized external: asserts with save"
    (plan ~index:0 ~file:"/other/out.mp4" ~exists:false
    = [
        ( "assert",
          "external_directory",
          [ "/other/*" ],
          Some [ "/other/*" ] );
        ("not-denied", "edit", [ "/other/out.mp4" ], None);
      ]);

  Background_jobs.clear ();
  print_endline "par228 ok"
