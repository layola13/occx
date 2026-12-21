(* cxu-lang CLI: same commands as the slash surface.
   Usage: cxu-lang [code|label|list|status|help]
          cxu-lang t <key> [name=value ...] *)
let () =
  let args = List.tl (Array.to_list Sys.argv) in
  let name, input =
    match args with
    | [] -> ("cxu-lang", "")
    | "list" :: _ -> ("cxu-lang-list", "")
    | "status" :: _ -> ("cxu-lang-status", "")
    | "help" :: _ | "--help" :: _ | "-h" :: _ ->
        ("cxu-lang-help", "")
    | "t" :: rest -> ("cxu-lang-t", String.concat " " rest)
    | _ -> ("cxu-lang", String.concat " " args)
  in
  match Cxu_lang_common.exec name input with
  | Ok lines -> List.iter print_endline lines
  | Error message ->
      prerr_endline message;
      exit 1
