open Ocaml_opencode_lib

(* Steer vs queue, original v2.5.1:
   - component/prompt submit() defaults delivery="steer" (Enter);
     prompt.queue (<leader>return) submits delivery="queue".
   - mini footer.prompt submitPrompt defaults "steer", leader
     menu prompt.queue submits "queue"; blank Enter steers the
     first queued prompt (routes/session onEmptySubmit too).
   - core runner advanceToStep promotes steers at a step
     boundary (before the next model call); queued prompts stay
     parked until the turn ends, then run one at a time.
   Regression: mini mid-turn admission was local-only, so a
   steer never reached the session inbox and waited for the
   whole turn like a queued prompt. *)

let assert_ cond msg = if not cond then failwith msg

let wire deep =
  Mini_live.set_pending_hooks
    ~admit:(fun session_id (queued : Mini_service.queued_prompt) ->
      ignore
        (Session_deep.admit deep ~session_id ~id:queued.message_id
           ~kind:"user"
           ~payload:(Json.Object [ ("text", Json.String queued.text) ])
           ~delivery:
             (match queued.delivery with
              | Mini_service.Steer -> "steer"
              | Mini_service.Queue -> "queue")
           ~admitted_after:0))
    ~update:(fun session_id inbox_id action ->
      match action with
      | `Cancel -> Session_deep.cancel_inbox deep ~session_id ~inbox_id
      | `Steer ->
          ignore
            (Session_deep.change_delivery deep ~session_id ~inbox_id
               ~delivery:"steer")
      | `Queue ->
          ignore
            (Session_deep.change_delivery deep ~session_id ~inbox_id
               ~delivery:"queue"))

let texts session = Session.history session |> List.map Message.text_of

let () =
  let deep = Session_deep.make_state () in
  wire deep;
  let session = Session.create_new ~title:"Steerfix" () in
  let state = Mini_live.create session in
  let state, _ = Mini_live.submit_text state "first" in
  assert_ (Mini_live.is_running state) "mini running";
  (* busy Enter = steer, admitted to the inbox at once *)
  let state, action = Mini_live.submit_text state "steer me" in
  assert_ (action = Mini_live.Queued Mini_service.Steer) "enter steers";
  (* leader+return = queue, parked *)
  let state, action =
    Mini_live.submit_text state ~delivery:Mini_service.Queue "queue me"
  in
  assert_ (action = Mini_live.Queued Mini_service.Queue) "leader queues";
  assert_ (List.length state.Mini_live.pending = 2) "both pending";
  (* step boundary: steer promotes, queue stays parked *)
  let promoted = Session_deep.promote_inbox deep session in
  assert_ (promoted = 1) "steer promoted at boundary";
  assert_ (List.mem "steer me" (texts session)) "steer in history";
  assert_ (not (List.mem "queue me" (texts session))) "queue parked";
  (* settle: promoted steer leaves pending (no second drive),
     queue is promoted as the next turn *)
  let state, next, _ = Mini_live.finish_turn state in
  assert_ (state.Mini_live.pending = []) "pending drained";
  (match next with
   | Some prompt ->
       assert_ (prompt.Mini_service.text = "queue me")
         "queue runs after turn"
   | None -> assert_ false "queue runs after turn");
  let steer_rows =
    texts session |> List.filter (fun t -> t = "steer me") |> List.length
  in
  assert_ (steer_rows = 1) "steer not duplicated";

  (* blank Enter steers the first queued prompt: delivery change
     reaches the inbox, so the boundary promotes it *)
  let deep = Session_deep.make_state () in
  wire deep;
  let session = Session.create_new ~title:"Steerfix2" () in
  let state = Mini_live.create session in
  let state, _ = Mini_live.submit_text state "first" in
  let state, action =
    Mini_live.submit_text state ~delivery:Mini_service.Queue "later"
  in
  assert_ (action = Mini_live.Queued Mini_service.Queue) "queued first";
  let promoted = Session_deep.promote_inbox deep session in
  assert_ (promoted = 0) "queue parked at boundary";
  let state, action = Mini_live.step_key state Mini.Enter in
  assert_ (action = Mini_live.Queued Mini_service.Steer)
    "blank enter steers queued";
  let promoted = Session_deep.promote_inbox deep session in
  assert_ (promoted = 1) "steered queue promotes at boundary";
  assert_ (List.mem "later" (texts session)) "steered text in history";
  let state, next, _ = Mini_live.finish_turn state in
  assert_ (next = None) "no second drive after steer";
  assert_ (state.Mini_live.pending = []) "pending empty";
  print_endline "test_steerfix ok"
