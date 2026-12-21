(* cxu-git tui part: /cxu-git enters the Git panel frontend
   (mode "cxu-git", renderer beside this executable);
   /cxu-git-* answer in place. /opencode switches back to
   the original frontend, same session preserved. *)
open Plugin_sdk

let command ~key ~title ~description ~slash ?(arguments = false)
    ?run_mode ?run_layout run =
  {
    (default_tui_command ~key) with
    id = Some key;
    title = Some title;
    description = Some description;
    slash_name = Some slash;
    slash_arguments = arguments;
    run;
    run_mode = Option.value run_mode ~default:(fun _ -> None);
    run_layout = Option.value run_layout ~default:(fun _ -> None);
  }

let () =
  serve_tui
    {
      id = "cxu-git.tui";
      commands =
        command ~key:"cxu-git.enter" ~title:"Git panel"
          ~description:
            "Git panel: Changes / History / Branches / Stash"
          ~slash:"cxu-git" ~arguments:true
          ~run_mode:(fun _ -> Some "cxu-git")
          ~run_layout:(fun _ -> Some (frontend_layout_json ()))
          (fun input ->
            Cxu_git_common.exec "cxu-git"
              (Option.value input ~default:""))
        :: command ~key:"cxu-git.leave" ~title:"Back to opencode"
             ~description:"Return to the original opencode frontend"
             ~slash:"opencode"
             ~run_mode:(fun _ -> Some "opencode")
             (fun _ -> Ok [ "opencode mode" ])
        :: List.filter_map
             (fun (name, description) ->
               if name = "cxu-git" then None
               else
                 Some
                   (command ~key:name ~title:("/" ^ name) ~description
                      ~slash:name ~arguments:true (fun input ->
                        Cxu_git_common.exec name
                          (Option.value input ~default:""))))
             Cxu_git_common.command_names;
      toasts = [];
      slots = [];
      slot_texts = [];
      on_cleanup = (fun () -> ());
    }
