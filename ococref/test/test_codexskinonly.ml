open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  go 0

let write path content =
  let channel = open_out_bin path in
  output_string channel content;
  close_out channel

let () =
  check "help lists --clean-codex"
    (contains Cli.root_help "--clean-codex");
  let root = Filename.temp_file "codexclean" "" in
  Sys.remove root;
  Unix.mkdir root 0o755;
  let config = Filename.concat root "config" in
  let cwd = Filename.concat root "proj" in
  Unix.mkdir config 0o755;
  Unix.mkdir cwd 0o755;
  Unix.mkdir (Filename.concat config "plugin") 0o755;
  Unix.mkdir (Filename.concat config "plugin/codex-skin") 0o755;
  Unix.mkdir (Filename.concat config "plugin/other") 0o755;
  Unix.mkdir (Filename.concat cwd ".opencode") 0o755;
  Unix.mkdir (Filename.concat cwd ".opencode/plugin") 0o755;
  Unix.mkdir (Filename.concat cwd ".opencode/plugin/codex-skin") 0o755;
  write (Filename.concat config "codex-skin.json")
    "{\"skin\":true,\"prompt\":true}\n";
  write (Filename.concat config "plugin/codex-skin/server") "old";
  write (Filename.concat config "plugin/other/server") "keep";
  write (Filename.concat config "opencode.json") "{}\n";
  write (Filename.concat cwd ".opencode/codex-skin.json")
    "{\"prompt\":true}\n";
  write (Filename.concat cwd ".opencode/plugin/codex-skin/tui") "old";
  let lines = Codex_clean.run ~config ~cwd () in
  check "four cleaned" (List.length lines = 4);
  check "lines say cleaned"
    (List.for_all (fun line -> contains line "cleaned ") lines);
  check "state gone"
    (not (Sys.file_exists (Filename.concat config "codex-skin.json")));
  check "plugin gone"
    (not
       (Sys.file_exists (Filename.concat config "plugin/codex-skin")));
  check "project state gone"
    (not
       (Sys.file_exists
          (Filename.concat cwd ".opencode/codex-skin.json")));
  check "project plugin gone"
    (not
       (Sys.file_exists
          (Filename.concat cwd ".opencode/plugin/codex-skin")));
  check "other plugin kept"
    (Sys.file_exists (Filename.concat config "plugin/other/server"));
  check "config kept"
    (Sys.file_exists (Filename.concat config "opencode.json"));
  let backups =
    Sys.readdir config |> Array.to_list
    |> List.filter (fun name -> contains name "codex-skin.json.bak-")
  in
  check "backup kept" (List.length backups = 1);
  let again = Codex_clean.run ~config ~cwd () in
  check "idempotent" (again = [ "no legacy codex state found" ]);
  let event system description =
    Json.Object
      [
        ("system", Json.Array [ Json.String system ]);
        ( "tools",
          Json.Array
            [
              Json.Object
                [
                  ("name", Json.String "read");
                  ("description", Json.String description);
                ];
            ] );
      ]
  in
  check "unchanged hook allowed"
    (Prompt_guard.validate ~system:[ "sys" ]
       ~tools:[ ("read", "desc") ] (event "sys" "desc")
     = Ok ());
  check "system rewrite rejected"
    (match
       Prompt_guard.validate ~system:[ "sys" ]
         ~tools:[ ("read", "desc") ] (event "changed" "desc")
     with Error _ -> true | Ok () -> false);
  check "tool rewrite rejected"
    (match
       Prompt_guard.validate ~system:[ "sys" ]
         ~tools:[ ("read", "desc") ] (event "sys" "changed")
     with Error _ -> true | Ok () -> false);
  print_endline "test_codexskinonly ok"
