(* cxu-theme tui part: /cxu-theme* slash commands. Applying
   a theme also returns the host theme request (run_theme)
   so the running TUI repaints immediately; the common core
   installs themes/cxu-<id>.json and persists cli.json. *)
open Plugin_sdk

let () =
  serve_tui
    {
      id = "cxu-theme";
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
                  Cxu_theme_common.exec name
                    (Option.value input ~default:""));
              run_theme =
                (fun input ->
                  Cxu_theme_common.theme_request name
                    (Option.value input ~default:""));
            })
          Cxu_theme_common.command_names;
      toasts = [];
      slots = [];
      slot_texts = [];
      on_cleanup = (fun () -> ());
    }
