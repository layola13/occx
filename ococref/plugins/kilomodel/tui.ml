(* kilomodel tui part: /kilomodel-* slash commands. Each
   answers with toast lines summarizing the result. *)
open Plugin_sdk

let () =
  serve_tui
    {
      id = "kilomodel";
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
                    Kilomodel_common.exec name
                      (Option.value input ~default:"")
                  with
                  | Ok lines -> Ok lines
                  | Error message -> Error message);
            })
          Kilomodel_common.command_names;
      toasts = [];
      slots = [];
      slot_texts = [];
      on_cleanup = (fun () -> ());
    }
