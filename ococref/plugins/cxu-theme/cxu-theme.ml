(* cxu-theme standalone CLI: same commands as the
   /cxu-theme* slash commands, for terminal use/testing.
   Usage: cxu-theme [list|show <id>|use <id>|install [id|all]|
                     remove [id|all]|restore|mode cli|web|
                     status|help|system [dark|light]|
                     import <path>|export <id|all> <path>|
                     delete <id>|<id>] *)
let () =
  let argv = Array.to_list Sys.argv in
  let name, rest =
    match argv with
    | _ :: command :: rest ->
        let name =
          if command = "cxu-theme" then command
          else if
            String.length command >= 10
            && String.sub command 0 10 = "cxu-theme-"
          then command
          else if
            List.mem command
              [
                "list"; "show"; "use"; "install"; "remove";
                "restore"; "mode"; "status"; "help";
                "system"; "import"; "export"; "delete";
              ]
          then "cxu-theme-" ^ command
          else "cxu-theme"
        in
        let rest =
          if name = "cxu-theme" && command <> "cxu-theme" then
            command :: rest
          else rest
        in
        (name, rest)
    | _ -> ("cxu-theme", [])
  in
  match Cxu_theme_common.exec name (String.concat " " rest) with
  | Ok lines -> List.iter print_endline lines
  | Error message ->
      prerr_endline message;
      exit 1
