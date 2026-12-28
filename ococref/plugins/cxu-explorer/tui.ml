(* cxu-explorer tui part: /cxu-explorer enters the explorer
   frontend (tree + editor); the rest answer in place.
   /opencode switches back, same session preserved. *)
open Plugin_sdk

let () =
  serve_tui
    {
      id = "cxu-explorer.tui";
      commands =
        List.map
          (fun (name, description) ->
            let enter = name = "cxu-explorer" in
            {
              (default_tui_command ~key:name) with
              id = Some name;
              title = Some ("/" ^ name);
              description = Some description;
              slash_name = Some name;
              slash_arguments = true;
              run =
                (fun input ->
                  Explorer_common.exec name
                    (Option.value input ~default:""));
              run_mode =
                (fun _ -> if enter then Some "cxu-explorer" else None);
              run_layout =
                (fun _ ->
                  if enter then Some (frontend_layout_json ()) else None);
            })
          Explorer_common.command_names
        @ [
            {
              (default_tui_command ~key:"cxu-explorer.leave") with
              id = Some "cxu-explorer.leave";
              title = Some "/opencode";
              description = Some "Return to the original opencode frontend";
              slash_name = Some "opencode";
              run = (fun _ -> Ok [ "opencode mode" ]);
              run_mode = (fun _ -> Some "opencode");
            };
          ];
      toasts = [];
      slots = [ "append:sidebar.content" ];
      slot_texts =
        [
          ( "append",
            "sidebar.content",
            "cxu-explorer · /cxu-explorer tree+editor · /cxu-explorer-search" );
        ];
      on_cleanup = (fun () -> ());
    }
