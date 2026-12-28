(* cxu-explorer plugin: independent package builds; frontend
   NDJSON drives tree/search/hidden/new-file/edit/save/delete
   against a fixture workspace (CXU_EXPLORER_ROOT). *)

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let write path content =
  let channel = open_out_bin path in
  output_string channel content;
  close_out channel

let read path =
  let channel = open_in_bin path in
  let content = really_input_string channel (in_channel_length channel) in
  close_in channel;
  content

let () =
  let repo =
    let rec go dir depth =
      if
        Sys.file_exists (Filename.concat dir "lib/plugin_sdk.ml")
        && Sys.file_exists (Filename.concat dir "dune-project")
      then dir
      else if depth = 0 then failwith "repo root not found"
      else go (Filename.dirname dir) (depth - 1)
    in
    go (Sys.getcwd ()) 6
  in
  let plugin = Filename.concat repo "plugins/cxu-explorer" in
  check "build.sh"
    (Sys.command
       (Printf.sprintf "cd %s && ./build.sh >/dev/null 2>&1"
          (Filename.quote plugin))
     = 0);
  let root = Filename.temp_file "cxu-explorer-test" "" in
  Sys.remove root;
  Unix.mkdir root 0o755;
  Unix.mkdir (Filename.concat root "src") 0o755;
  write (Filename.concat root "src/main.ml") "let x = 1\n";
  write (Filename.concat root "README.md") "# hi\n";
  write (Filename.concat root ".hidden") "secret\n";
  Unix.putenv "CXU_EXPLORER_ROOT" root;
  let frontend = Filename.concat plugin "frontend" in
  let stdin, stdout, _stderr =
    Unix.open_process_full frontend (Unix.environment ())
  in
  let send line =
    output_string stdout (line ^ "\n");
    flush stdout;
    input_line stdin
  in
  let hello = input_line stdin in
  check "hello" (contains hello "cxu-explorer");
  let frame () =
    send
      {|{"type":"frame","width":100,"height":40,"input":"","cursor":0,"notice":"","settled":[]}|}
  in
  let key k =
    ignore (send (Printf.sprintf {|{"type":"key","key":"%s"}|} k))
  in
  let first = frame () in
  check "tree shows src" (contains first "src");
  check "hidden off" (not (contains first ".hidden"));
  key "ctrl+e";
  (* expand src: root row selected, j to src (dirs first), enter *)
  key "j";
  key "return";
  let expanded = frame () in
  check "expanded main.ml" (contains expanded "main.ml");
  (* hidden toggle *)
  key ".";
  let shown = frame () in
  check "hidden on" (contains shown ".hidden");
  key ".";
  (* search *)
  key "/";
  List.iter (fun c -> key (String.make 1 c)) [ 'R'; 'E'; 'A'; 'D' ];
  key "return";
  let searched = frame () in
  check "search README" (contains searched "README.md");
  check "search excludes main" (not (contains searched "main.ml"));
  key "escape";
  (* new file in root: select root first *)
  for _ = 1 to 5 do
    key "k"
  done;
  key "n";
  List.iter
    (fun c -> key (String.make 1 c))
    [ 'n'; 'o'; 't'; 'e'; '.'; 't'; 'x'; 't' ];
  key "return";
  check "file created" (Sys.file_exists (Filename.concat root "note.txt"));
  (* editor focus after create: type and save *)
  List.iter (fun c -> key (String.make 1 c)) [ 'h'; 'i' ];
  let dirty_frame = frame () in
  check "dirty shown" (contains dirty_frame "Unsaved");
  key "ctrl+s";
  check "saved content" (read (Filename.concat root "note.txt") = "hi");
  key "escape";
  (* delete with confirm: search note, select, D, y *)
  key "/";
  List.iter
    (fun c -> key (String.make 1 c))
    [ 'n'; 'o'; 't'; 'e' ];
  key "return";
  key "D";
  let confirm = frame () in
  check "delete confirm" (contains confirm "cannot be undone");
  key "y";
  check "deleted" (not (Sys.file_exists (Filename.concat root "note.txt")));
  ignore (Unix.close_process_full (stdin, stdout, _stderr));
  print_endline "test_cxuexplorer ok"
