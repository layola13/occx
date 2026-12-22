open Ocaml_opencode_lib

(* par322 composer/home scan vs opencode v2.6.6
   (component/prompt/autocomplete.tsx scoreFn + prompt/frecency.tsx,
   component/prompt/metadata.tsx Show gate, prompt/index.tsx
   locationLabelDisplay, prompt/history.tsx parsePromptInfo,
   prompt/stash.tsx parsePromptStash):
   - the fuzzysort scoreFn scales by 1 + frecency for options
     carrying a path (reference aliases); the provider store is
     loaded into candidates and bumped in memory on a pick.
   - with no agent resolved the metadata row is blank whole,
     model included; a narrow terminal only drops the label.
   - the footer location truncates as a file path (tail kept).
   - parsePromptInfo throws on malformed files (non-array, a
     file without a string uri, a mention without string text),
     dropping the history/stash line whole; a server file with
     an empty path or a null recorded origin gains server:"".
   - frecency parse follows the JS reduce: a null line fails
     the whole load, "__proto__" never lands, scalar lines and
     non-number fields rewrite verbatim, integer-like keys order
     first, and a string frequency concatenates on update. *)

let check name cond = if not cond then failwith ("par322: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let tmpdir () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par322-%d-%d" (Unix.getpid ())
         (Random.int 1_000_000_000))
  in
  Unix.mkdir dir 0o755;
  dir

let write_file path content =
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic;
  data

let () =
  Random.self_init ();
  (* --- frecency ranking (autocomplete.tsx scoreFn) --- *)
  let reference name =
    Tui_input.completion_option ~kind:Tui_input.OReference
      ~display:("@" ^ name) ~is_directory:true name
  in
  let options = [ reference "docs"; reference "docs-b" ] in
  let plain =
    Tui_input.filter_options Tui_input.Reference "docs" options
    |> List.map (fun (o : Tui_input.completion_option) -> o.value)
  in
  check "no frecency keeps order" (plain = [ "docs"; "docs-b" ]);
  let now_ms = 1_700_000_000_000. in
  let boosted =
    Tui_input.filter_options
      ~frecency:
        [ (Filename.concat (Sys.getcwd ()) "docs-b", 50., now_ms) ]
      ~now_ms Tui_input.Reference "docs" options
    |> List.map (fun (o : Tui_input.completion_option) -> o.value)
  in
  check "frecency boosts reference alias" (boosted = [ "docs-b"; "docs" ]);
  (* an old, rarely picked alias decays below the tie *)
  let decayed =
    Tui_input.filter_options
      ~frecency:
        [
          ( Filename.concat (Sys.getcwd ()) "docs-b",
            100.,
            now_ms -. (365. *. 86400000.) );
        ]
      ~now_ms Tui_input.Reference "docs" options
    |> List.map (fun (o : Tui_input.completion_option) -> o.value)
  in
  check "decayed frecency still counts" (decayed = [ "docs-b"; "docs" ]);

  (* --- metadata row with no agent (metadata.tsx) --- *)
  let session = Session.create_new () in
  let no_agent =
    Tui.create ~agent:"" ~model:"Some Model" ~provider:"OpenCode"
      ~variant:"high" ~auto:true ~color_enabled:false session
  in
  check "no agent blanks metadata row"
    (Tui.metadata_visible ~width:100 ~terminal_width:80 no_agent = "");
  let with_agent =
    Tui.create ~agent:"build" ~model:"Some Model" ~provider:"OpenCode"
      ~color_enabled:false session
  in
  let narrow =
    Tui.metadata_visible ~width:100 ~terminal_width:40 with_agent
  in
  check "narrow drops agent label only" (narrow = "Some Model");

  (* --- footer location keeps its tail (truncateFilePath) --- *)
  Unix.putenv "HOME" "/home/user";
  let tui =
    Tui.create ~agent:"build" ~model:"m" ~provider:"p"
      ~directory:"/home/user/projects/very/long/path/to/myproject"
      ~color_enabled:false session
  in
  let footer = Tui.footer_line ~color:false ~width:44 ~terminal_width:44 tui in
  check "footer location keeps tail" (contains footer "myproject");
  check "footer location ellipsizes" (contains footer "\u{2026}");

  (* --- parsePromptInfo malformed files (history) --- *)
  let history =
    Prompt_attach.parse_history
      (String.concat "\n"
         [
           {|{"text":"kept","pasted":[],"files":null}|};
           {|{"text":"bad files","pasted":[],"files":"x"}|};
           {|{"text":"bad uri","pasted":[],"files":[{"name":"a"}]}|};
           {|{"text":"bad mention","pasted":[],"files":[{"uri":"file:///a","mention":{}}]}|};
           {|{"text":"null mention","pasted":[],"files":[{"uri":"file:///a","mention":null}]}|};
           {|{"text":"scalar file","pasted":[],"files":[5]}|};
         ]
      ^ "\n")
  in
  check "history drops malformed files whole"
    (List.map (fun (e : Tui_input.history_entry) -> e.text) history
     = [ "kept"; "null mention" ]);

  (* --- stash: server origin normalization + malformed files --- *)
  let stash =
    Tui_data.parse_stash
      (String.concat "\n"
         [
           {|{"prompt":{"text":"empty path","pasted":[],"files":[{"uri":"file:///srv/a.png","path":""}]},"timestamp":1}|};
           {|{"prompt":{"text":"null origin","pasted":[],"files":[{"uri":"file:///srv/b.png","server":null}]},"timestamp":2}|};
           {|{"prompt":{"text":"bad files","pasted":[],"files":{}},"timestamp":3}|};
           {|{"prompt":{"text":"huge ts","pasted":[]},"timestamp":1e999}|};
         ]
      ^ "\n")
  in
  check "stash drops malformed files"
    (List.map (fun (e : Tui_screens.stash_entry) -> e.text) stash
     = [ "empty path"; "null origin"; "huge ts" ]);
  let serialized = Tui_data.serialize_stash stash in
  check "empty path gains server origin"
    (contains serialized {|"path":"","server":""|});
  check "null origin becomes empty"
    (contains serialized {|"uri":"file:///srv/b.png","server":""|});
  check "non-finite timestamp serializes null"
    (contains serialized {|"timestamp":null|});

  (* --- frecency parse (prompt/frecency.tsx) --- *)
  let paths entries =
    List.map
      (fun (e : Prompt_attach.frecency_entry) -> e.frecency_path)
      entries
  in
  check "null line fails whole frecency load"
    (Prompt_attach.parse_frecency
       "{\"path\":\"/a\",\"frequency\":1,\"lastOpen\":2}\nnull\n"
     = []);
  check "__proto__ path never lands"
    (paths
       (Prompt_attach.parse_frecency
          "{\"path\":\"__proto__\",\"frequency\":1,\"lastOpen\":9}\n\
           {\"path\":\"/a\",\"frequency\":1,\"lastOpen\":2}\n")
     = [ "/a" ]);
  (* scalar line keys "undefined" and rewrites verbatim *)
  let dir = tmpdir () in
  write_file
    (Filename.concat dir "frecency.jsonl")
    "5\n{\"path\":\"/a\",\"frequency\":\"2\",\"lastOpen\":2}\n";
  let entries = Prompt_attach.load_frecency dir in
  check "scalar line kept" (paths entries = [ "undefined"; "/a" ]);
  check "scalar and string frequency rewrite verbatim"
    (read_file (Filename.concat dir "frecency.jsonl")
     = "5\n{\"path\":\"/a\",\"frequency\":\"2\",\"lastOpen\":2}\n");
  (* integer-like keys order first on a lastOpen tie *)
  check "integer keys first"
    (paths
       (Prompt_attach.parse_frecency
          "{\"path\":\"/b\",\"frequency\":1,\"lastOpen\":5}\n\
           {\"path\":\"10\",\"frequency\":1,\"lastOpen\":5}\n\
           {\"path\":\"2\",\"frequency\":1,\"lastOpen\":5}\n")
     = [ "2"; "10"; "/b" ]);
  (* a string frequency concatenates on update: "2" + 1 = "21" *)
  let dir2 = tmpdir () in
  let absolute = Filename.concat dir2 "ref" in
  write_file
    (Filename.concat dir2 "frecency.jsonl")
    (Printf.sprintf
       "{\"path\":%S,\"frequency\":\"2\",\"lastOpen\":2}\n" absolute);
  let entry =
    Prompt_attach.record_frecency ~now_ms:1000. dir2 ~cwd:dir2 "ref"
  in
  check "string frequency concatenates" (entry.frequency = 21.);
  check "concatenated frequency stays a string in the file"
    (contains
       (read_file (Filename.concat dir2 "frecency.jsonl"))
       {|"frequency":"21"|});
  print_endline "par322 ok"
