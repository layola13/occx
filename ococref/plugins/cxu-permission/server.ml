(* cxu-permission server part: /cxu-permission-* commands
   for serve/API callers. Persists cli.json
   session.permissions; a running TUI picks the mode up on
   its next start (live switching is the TUI part). No
   hooks: the system prompt is never touched. *)
open Plugin_sdk

let () =
  serve_server
    {
      (default_server ~id:"cxu-permission") with
      commands =
        List.map
          (fun (name, description) ->
            {
              name;
              description = Some description;
              run =
                (fun invocation ->
                  let input =
                    match Json.find "input" invocation with
                    | Some (Json.String input) -> input
                    | _ -> ""
                  in
                  match Cxu_permission_common.exec name input with
                  | Ok _lines -> Ok ()
                  | Error message -> Error message);
            })
          Cxu_permission_common.command_names;
    }
