open Ocaml_opencode_lib

(* Goal paused on the free limit with a queued prompt: clicking
   resume drove a turn that immediately failed the same way and
   consumed the queued prompt into that failing turn (start,
   then instant stop, queue gone). Queue-delivery prompts must
   stay parked across an error settle and deliver after the
   resume turn succeeds. *)

let assert_ cond msg = if not cond then failwith msg

let reply_events emit prompt =
  emit
    (Turn.Text_delta
       { id = "t1"; text = "reply:" ^ prompt; native = None });
  emit
    (Turn.Finish
       {
         finish = { Turn.reason = Turn.Stop; detail = None; raw = None };
         usage = None;
         native = None;
       })

let () =
  let session = Session.create_new ~title:"Goal resume" () in
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let state, action = Tui_app.submit_prompt state "continue proxy" in
  assert_ (action = Tui_app.Submit "continue proxy") "first submits";
  (* leader+return queues a follow-up while running *)
  let state =
    { state with
      input =
        { state.input with text = "queued follow-up"; cursor = 16 } }
  in
  let state, _ = Tui_app.dispatch_command state "prompt.queue" in
  assert_
    (match state.queued with
     | [ entry ] -> entry.pending_delivery = Tui_app.Queue
     | _ -> false)
    "queued parked";
  (* turn hits the free limit: queue must survive the error *)
  let calls = ref [] in
  let limited (request : Tui_live.request) _emit _ask =
    calls := request.prompt :: !calls;
    Error
      "Free usage limit reached. Connect a provider or subscribe \
       to OpenCode Go to keep going, or switch models."
  in
  let state, result = Tui_app.drive ~transport:limited state "continue proxy" in
  assert_ (match result with Error _ -> true | Ok () -> false) "limited";
  assert_ (!calls = [ "continue proxy" ]) "queue not fed to failing turn";
  assert_
    (match state.queued with
     | [ entry ] ->
         entry.pending_delivery = Tui_app.Queue
         && entry.pending_text = "queued follow-up"
     | _ -> false)
    "queue survives error settle";
  (* resume succeeds: queued prompt delivers right after *)
  let ok_transport (request : Tui_live.request) emit _ask =
    calls := request.prompt :: !calls;
    reply_events emit request.prompt;
    Ok ()
  in
    let state, _ = Tui_app.submit_prompt state "/goal resume" in
  let state, result =
    Tui_app.drive ~transport:ok_transport state "/goal resume"
  in
    assert_ (result = Ok ()) "resume ok";
  assert_
    (List.rev !calls
     = [ "continue proxy"; "/goal resume"; "queued follow-up" ])
    "queue delivered after resume";
  assert_ (state.queued = []) "queue drained";
  print_endline "test_goalresume ok"
