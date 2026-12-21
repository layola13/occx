(* cxu-explorer server part: /cxu-explorer-* commands for
   serve/API callers. No hooks: never touches the system prompt
   or tool descriptions. *)
open Plugin_sdk

let () =
  serve_server
    {
      (default_server ~id:"cxu-explorer") with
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
                  match Explorer_common.exec name input with
                  | Ok _lines -> Ok ()
                  | Error message -> Error message);
            })
          Explorer_common.command_names;
    }
