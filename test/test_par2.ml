open Ocaml_opencode_lib

let () =
  (* routes/session/index.tsx messages.copy (/copy, <leader>y):
     last assistant text before revert boundary, toast wording *)
  let session = Session.create_new () in
  let tui = Tui.create ~agent:"build" ~model:"m0" ~provider:"p0" session in
  let state = Tui_app.create tui in
  let state, action = Tui_app.dispatch_command state "messages.copy" in
  assert (action = Tui_app.Continue);
  let rendered =
    Tui_app.render_lines ~color:false ~width:80 ~height:24 state
    |> String.concat "\n"
  in
  assert (String.length rendered > 0);
  Session.add_user session "hi";
  ignore (Session.add_message session
    (Message.assistant_text ~agent:"build"
       ~model:{ Message.providerID = "p0"; id = "m0"; variant = None }
       "  hello copy  "));
  let state = Tui_app.create tui in
  let _state, action = Tui_app.dispatch_slash state "copy" in
  assert (action = Tui_app.Copy_with_toast ("hello copy", "Message copied to clipboard!", "Failed to copy to clipboard"));
  let _state, action = Tui_app.dispatch_command state "session.copy.id" in
  assert (action = Tui_app.Copy_with_toast (Session.id session, "Session ID copied to clipboard!", "Failed to copy session ID"));
  let _state, action = Tui_app.dispatch_command state "session.copy" in
  (match action with
   | Tui_app.Copy_with_toast (text, _, _) ->
       assert (String.length text > 0)
   | _ -> assert false);
  print_endline "test_par2 ok"
