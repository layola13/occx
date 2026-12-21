(* kilomodel standalone CLI: same commands as the
   /kilomodel-* slash commands, for terminal use/testing.
   Usage: kilomodel [fetch|list|sync|use [id]|status|
                     key [key|clear]|remove|help] *)
let () =
  let argv = Array.to_list Sys.argv in
  match argv with
  | _ :: command :: rest ->
      let name =
        if command = "kilomodel" then command
        else if
          String.length command >= 10
          && String.sub command 0 10 = "kilomodel-"
        then command
        else "kilomodel-" ^ command
      in
      (match
         Kilomodel_common.exec name (String.concat " " rest)
       with
       | Ok lines -> List.iter print_endline lines
       | Error message ->
           prerr_endline message;
           exit 1)
  | _ -> (
      match Kilomodel_common.exec "kilomodel" "" with
      | Ok lines -> List.iter print_endline lines
      | Error message ->
          prerr_endline message;
          exit 1)
