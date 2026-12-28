(* cxu-permission standalone CLI: same commands as the
   /cxu-permission-* slash commands.
   Usage: cxu-permission [full|ask|toggle|status|help] *)
let () =
  let argv = Array.to_list Sys.argv in
  let run name input =
    match Cxu_permission_common.exec name input with
    | Ok lines -> List.iter print_endline lines
    | Error message ->
        prerr_endline message;
        exit 1
  in
  match argv with
  | _ :: command :: rest ->
      let name =
        if command = "cxu-permission" then command
        else if
          String.length command > 15
          && String.sub command 0 15 = "cxu-permission-"
        then command
        else "cxu-permission"
      in
      let input =
        if name = "cxu-permission" && command <> "cxu-permission"
        then String.concat " " (command :: rest)
        else String.concat " " rest
      in
      run name input
  | _ -> run "cxu-permission" ""
