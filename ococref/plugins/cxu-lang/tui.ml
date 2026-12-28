(* cxu-lang tui part: /cxu-lang* slash commands plus a
   sidebar slot showing the current UI language. *)
open Plugin_sdk

let () =
  serve_tui
    {
      id = "cxu-lang";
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
                  Cxu_lang_common.exec name
                    (Option.value input ~default:""));
            })
          Cxu_lang_common.command_names;
      toasts = [];
      slots = [ "append:sidebar.content" ];
      slot_texts =
        [
          ( "append",
            "sidebar.content",
            Cxu_lang_common.slot_text () );
        ];
      on_cleanup = (fun () -> ());
    }
