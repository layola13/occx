(* cxu-theme server part: /cxu-theme* commands for
   serve/API callers. No hooks: cxu-theme never touches
   the system prompt or tool surface. It only installs
   theme files and persists the cli.json theme entry. *)
open Plugin_sdk

let () =
  serve_server
    {
      (default_server ~id:"cxu-theme") with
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
                  match Cxu_theme_common.exec name input with
                  | Ok _lines -> Ok ()
                  | Error message -> Error message);
            })
          Cxu_theme_common.command_names;
    }
