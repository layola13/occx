(* kilomodel server part: /kilomodel-* commands for
   serve/API callers. No hooks: kilomodel never touches
   the system prompt or tool surface. It only fetches the
   KiloCode free catalog and syncs the "kilocode" custom
   provider entry into the opencode config. *)
open Plugin_sdk

let () =
  serve_server
    {
      (default_server ~id:"kilomodel") with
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
                  match Kilomodel_common.exec name input with
                  | Ok _lines -> Ok ()
                  | Error message -> Error message);
            })
          Kilomodel_common.command_names;
    }
