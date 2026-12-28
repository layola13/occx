open Ocaml_opencode_lib

(* Regression: background compile finishes, its notice wake turn
   owns the session drain while the TUI looks idle; the user sends
   "done?" and must steer into that drain. Starting a second drive
   coalesced to zero provider events and settled locally as
   "The stream ended without a finish event." with no retry.
   Also: a provider stream with no terminal finish is an
   incomplete-stream failure inside the retry loop (step.ts). *)

let assert_ cond msg = if not cond then failwith msg

let text_turn text =
  [
    Turn.Text_start { id = "t1"; native = None };
    Turn.Text_delta { id = "t1"; text; native = None };
    Turn.Text_end { id = "t1"; text = Some text; native = None };
    Turn.Finish
      {
        finish = { reason = Turn.Stop; detail = None; raw = None };
        usage = None;
        native = None;
      };
  ]

let () =
  (* TUI submit while a wake drain owns the session: steer, no Submit *)
  let session = Session.create_new ~title:"Wake" () in
  Session.add_user session "compile it";
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let sid = Session.id session in
  assert_ (Session_execution.begin_drain sid) "wake drain claimed";
  let state, action = Tui_app.submit_prompt state "done?" in
  (match action with
   | Tui_app.Continue -> ()
   | _ -> failwith "submit during wake drain must steer, not Submit");
  assert_
    (List.exists
       (fun (e : Tui_app.pending_prompt) ->
         e.pending_text = "done?"
         && e.pending_delivery = Tui_app.Steer)
       state.Tui_app.queued)
    "steer pending row admitted";
  Session_execution.finish_drain sid;
  (* idle again: ordinary submit *)
  let _state, action = Tui_app.submit_prompt state "again" in
  (match action with
   | Tui_app.Submit _ -> ()
   | _ -> failwith "idle submit must Submit");

  (* provider Ok with no finish event retries, then succeeds *)
  let store = Session_store.create_store () in
  let agents = Agent.registry_of (Agent.builtins ~home:"/home/test" ()) in
  let calls = ref 0 in
  let retries = ref 0 in
  let provider _request =
    incr calls;
    if !calls = 1 then
      Ok [ Turn.Text_delta { id = "t1"; text = "part"; native = None } ]
    else Ok (text_turn "recovered")
  in
  let runner =
    Session_runner.create ~store ~agents ~cwd:(Sys.getcwd ()) ~provider
      ~sleep_ms:(fun _ -> ())
      ~on_event:(function
        | Session_runner.Retry_scheduled _ -> incr retries
        | _ -> ())
      ()
  in
  let session =
    match Session_store.create store () with
    | Ok session -> session
    | Error _ -> assert false
  in
  let sid = Session.id session in
  ignore (Session_runner.admit runner ~session_id:sid "hi");
  (match Session_runner.drain runner ~session_id:sid () with
   | Ok Session_runner.Succeeded -> ()
   | _ -> failwith "no-finish stream must retry and succeed");
  assert_ (!calls = 2) "provider called twice";
  assert_ (!retries = 1) "one retry scheduled";
  print_endline "test_stream_finish_retry ok"
