(* cxu server part: /cxu-* commands for serve/API callers.
   No hooks: cxu never touches the system prompt or tool
   surface (free-model prompt shape stays untouched). It
   only manages the relay store and syncs custom provider
   entries into the opencode config. *)
open Plugin_sdk

let () =
  serve_server
    {
      (default_server ~id:"cxu") with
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
                  match Cxu_common.exec name input with
                  | Ok _lines -> Ok ()
                  | Error message -> Error message);
            })
          Cxu_common.command_names;
    }
