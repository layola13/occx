(* cxu-lang server part: /cxu-lang* commands for
   serve/API callers. No hooks: the system prompt and
   tool surface are never touched. *)
open Plugin_sdk

let () =
  serve_server
    {
      (default_server ~id:"cxu-lang") with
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
                  match Cxu_lang_common.exec name input with
                  | Ok _lines -> Ok ()
                  | Error message -> Error message);
            })
          Cxu_lang_common.command_names;
    }
