(* par123: file/find/vcs dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth, git project with modified/untracked/binary/
   symlink entries). Mostly matched already (fs.read ranges,
   find type/limit validation, watch/unwatch, vcs base/branch/
   init). Diffs fixed:
   - fs.list included symlinks (stat follows); original Dirent
     semantics exclude them entirely.
   - fs.find empty query sorted by depth/length; original lists
     directories first, then files, each sorted by path.
   - fs.write accepted any content type; original Uint8Array
     payload 415s plain-text on non-octet-stream, and writing a
     directory is a 500 UnknownError+ref, not 503 filesystem.
   - vcs.status kept git-status order (tracked before untracked),
     collapsed untracked folders, and counted added lines by
     following symlinks / counting binary bytes; original sorts
     by file, expands untracked files, and stats via numstat
     against /dev/null (binary 0, symlink 1).
   - vcs.diff empty patch lacked the trailing tabs after the
     ---/+++ file names. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par123: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request_of method_ path ?(body = "") ?(content_type = "application/json")
    () =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-type: %s\r\n\
          content-length: %d\r\n\r\n%s"
         method_ path content_type (String.length body) body)
  with
  | Ok request -> request
  | Error message -> failwith message

let write path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let run argv cwd =
  let pid =
    Unix.create_process_env argv.(0) argv (Unix.environment ()) Unix.stdin
      Unix.stdout Unix.stderr
  in
  ignore cwd;
  match Unix.waitpid [] pid with
  | _, Unix.WEXITED 0 -> ()
  | _ -> failwith ("command failed: " ^ argv.(0))

let git dir args =
  run (Array.of_list ("git" :: "-C" :: dir :: args)) dir

let () =
  let dir = Filename.temp_file "par123" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  Unix.mkdir (dir ^ "/sub") 0o755;
  write (dir ^ "/hello.txt") "hello world\nsecond line\n";
  write (dir ^ "/sub/code.ml") "let x = 1\n";
  write (dir ^ "/.hidden") "secret\n";
  write (dir ^ "/bin.dat") "\x00\x01\x02\xff";
  git dir [ "init"; "-q"; "-b"; "main" ];
  git dir [ "config"; "user.email"; "a@b.c" ];
  git dir [ "config"; "user.name"; "a" ];
  git dir [ "add"; "hello.txt"; "sub/code.ml" ];
  git dir [ "commit"; "-qm"; "init" ];
  write (dir ^ "/hello.txt") "hello world\nsecond line\nmodified\n";
  write (dir ^ "/untracked.txt") "new\n";
  Unix.mkdir (dir ^ "/newdir") 0o755;
  write (dir ^ "/newdir/w.txt") "w\n";
  Unix.symlink "hello.txt" (dir ^ "/link.txt");
  Unix.symlink "sub" (dir ^ "/linkdir");
  Server_gap.default_state.Server_gap.directory <- dir;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.5.1" store
  in
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call method_ path ?body ?content_type () =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of method_ path ?body ?content_type ())
  in
  (* fs.list excludes symlinks *)
  let response = call "GET" "/api/fs/list" () in
  check "list 200" (response.status = 200);
  check "list no symlink file" (not (contains response.body "link.txt"));
  check "list no symlink dir" (not (contains response.body "linkdir"));
  check "list has sub" (contains response.body "\"path\":\"sub/\"");
  (* fs.find empty: directories first, then files by path *)
  let response = call "GET" "/api/fs/find?query=" () in
  check "find empty 200" (response.status = 200);
  check "find empty order"
    (contains response.body
       "\"data\":[{\"path\":\"/\",\"type\":\"directory\"},\
        {\"path\":\"newdir/\",\"type\":\"directory\"},\
        {\"path\":\"sub/\",\"type\":\"directory\"},\
        {\"path\":\".hidden\",\"type\":\"file\"},\
        {\"path\":\"bin.dat\",\"type\":\"file\"},\
        {\"path\":\"hello.txt\",\"type\":\"file\"},\
        {\"path\":\"newdir/w.txt\",\"type\":\"file\"},\
        {\"path\":\"sub/code.ml\",\"type\":\"file\"},\
        {\"path\":\"untracked.txt\",\"type\":\"file\"}]");
  (* fs.write content type gate *)
  let response =
    call "POST" "/api/experimental/fs/write?path=w.txt" ~body:"hi"
      ~content_type:"text/plain" ()
  in
  check "write text/plain 415" (response.status = 415);
  check "write 415 body"
    (response.body = "Unsupported content-type: text/plain");
  check "write 415 not written" (not (Sys.file_exists (dir ^ "/w.txt")));
  let response =
    call "POST" "/api/experimental/fs/write?path=w.txt" ~body:"hi"
      ~content_type:"application/octet-stream" ()
  in
  check "write octet-stream 200" (response.status = 200);
  check "write octet-stream written" (Sys.file_exists (dir ^ "/w.txt"));
  let response =
    call "POST" "/api/experimental/fs/write?path=sub" ~body:"hi"
      ~content_type:"application/octet-stream" ()
  in
  check "write directory 500" (response.status = 500);
  check "write directory unknown error"
    (contains response.body "\"_tag\":\"UnknownError\""
    && contains response.body "\"ref\":\"err_");
  (* vcs.status sorted, expanded, numstat additions *)
  let response = call "GET" "/api/vcs/status" () in
  check "status 200" (response.status = 200);
  check "status sorted expanded"
    (contains response.body
       "\"data\":[{\"file\":\".hidden\",\"additions\":1"
    && contains response.body
         "{\"file\":\"bin.dat\",\"additions\":0,\"deletions\":0,\
          \"status\":\"added\"}"
    && contains response.body "{\"file\":\"hello.txt\",\"additions\":1"
    && contains response.body
         "{\"file\":\"link.txt\",\"additions\":1,\"deletions\":0,\
          \"status\":\"added\"}"
    && contains response.body
         "{\"file\":\"linkdir\",\"additions\":0"
    && contains response.body "{\"file\":\"newdir/w.txt\""
    && not (contains response.body "\"file\":\"newdir/\""));
  (* vcs.diff empty patch tabs (linkdir has no patch body) *)
  let response = call "GET" "/api/vcs/diff?mode=working" () in
  check "diff 200" (response.status = 200);
  check "diff empty patch tabs"
    (contains response.body "--- linkdir\\t\\n+++ linkdir\\t\\n");
  print_endline "par123 ok"
