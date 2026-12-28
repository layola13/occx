(* cxu-git standalone CLI: same commands as /cxu-git-* slash,
   for terminal use and testing.
   Usage: cxu-git [changes|history|branches|stash|diff|...]
          cxu-git stage <path> | commit <message> [--amend] *)
let () =
  let argv = Array.to_list Sys.argv in
  match argv with
  | _ :: command :: rest ->
      let name =
        if
          String.length command >= 8
          && String.sub command 0 8 = "cxu-git-"
        then command
        else if command = "cxu-git" then command
        else "cxu-git-" ^ command
      in
      (match
         Cxu_git_common.exec name (String.concat " " rest)
       with
       | Ok lines -> List.iter print_endline lines
       | Error message ->
           prerr_endline message;
           exit 1)
  | _ -> (
      match Cxu_git_common.exec "cxu-git" "" with
      | Ok lines -> List.iter print_endline lines
      | Error message ->
          prerr_endline message;
          exit 1)
