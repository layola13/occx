(* cxu tui part: /cxu-* slash commands. Each answers with
   toast lines summarizing the result (keys always masked). *)
open Plugin_sdk

let () =
  serve_tui
    {
      id = "cxu";
      commands =
        List.map
          (fun (name, description) ->
            {
              (default_tui_command ~key:name) with
              id = Some name;
              title = Some ("/" ^ name);
              description = Some description;
              slash_name = Some name;
              slash_arguments = true;
              run =
                (fun input ->
                  match
                    Cxu_common.exec name
                      (Option.value input ~default:"")
                  with
                  | Ok lines -> Ok lines
                  | Error message -> Error message);
            })
          Cxu_common.command_names;
      toasts = [];
      slots = [];
      slot_texts = [];
      on_cleanup = (fun () -> ());
    }
