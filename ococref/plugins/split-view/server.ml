(* split-view server part: real hooks, no model-surface
   change. The session/context hook tracks which session is
   live while the split is on (shared state file the tui part
   writes on every split command) so the plugin's state stays
   accurate across focus swaps and restarts; it returns the
   event unchanged -- split view must not alter the prompt or
   tool surface. Commands mirror the tui actions for
   serve/API callers. Rendering lives in the frontend part
   (layout frame renderer); the host is a generic frame
   client. *)
open Plugin_sdk

let context_hook event =
  let state = Split_common.read_state () in
  if state.on then
    (match Json.find "sessionID" event with
     | Some (Json.String session) when session <> state.session ->
         Split_common.write_state { state with session }
     | _ -> ());
  Ok event

let () =
  serve_server
    {
      (default_server ~id:"split-view") with
      hooks =
        [
          {
            domain = "session";
            name = "context";
            provider_id = None;
            run = context_hook;
          };
        ];
      commands =
        [
          {
            name = "splitview";
            description =
              Some "Toggle split view state (direction argument optional)";
            run =
              (fun invocation ->
                let value =
                  match Json.find "input" invocation with
                  | Some (Json.String input) -> (
                      match
                        String.trim (String.lowercase_ascii input)
                      with
                      | "" -> "toggle"
                      | value -> value)
                  | _ -> "toggle"
                in
                Split_common.record_action value;
                Ok ());
          };
          {
            name = "split-close";
            description = Some "Close split view state";
            run =
              (fun _invocation ->
                Split_common.record_action "close";
                Ok ());
          };
        ];
    }
