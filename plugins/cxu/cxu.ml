(* cxu standalone CLI: same commands as /cxu-* slash,
   for terminal use and testing.
   Usage: cxu add <name> <baseUrl> [apiKey] [protocol]
          cxu list | show <provider> | sync | ... *)
let () =
  let argv = Array.to_list Sys.argv in
  match argv with
  | _ :: "gateway-serve" :: _ -> Cxu_common.gateway_serve ()
  | _ :: command :: rest ->
      let name =
        if
          String.length command >= 4
          && String.sub command 0 4 = "cxu-"
        then command
        else "cxu-" ^ command
      in
      (match Cxu_common.exec name (String.concat " " rest) with
       | Ok lines ->
           List.iter print_endline lines
       | Error message ->
           prerr_endline message;
           exit 1)
  | _ ->
      List.iter print_endline Cxu_common.help_lines
