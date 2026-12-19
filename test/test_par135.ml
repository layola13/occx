(* par135: file/find/vcs dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth, git project; probes on 127.0.0.1 only).
   list/read/write/vcs mostly matched already. Diffs fixed:
   - fs.read kept the router wildcard when WHATWG dot-segment
     normalization ate into the /api/fs/read/ prefix; original
     slices pathname[13:] unconditionally (../etc/passwd ->
     "asswd", .. -> ""), and an undecodable wildcard is a bare
     404 with empty body, not FileNotFoundError.
   - fs.find (fff) queries of at most two characters return
     every entry including the root directory; ours filtered
     to subsequence matches only.
   - fs.find three-character queries keep every entry sharing
     at least one character in order (loose tail).
   Residual: fff score ordering / longer-query loose tail and
   legacy Web bundle fidelity. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par135: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request_of method_ path =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-length: 0\r\n\r\n"
         method_ path)
  with
  | Ok request -> request
  | Error message -> failwith message

let write path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let run argv =
  let pid =
    Unix.create_process_env argv.(0) argv (Unix.environment ()) Unix.stdin
      Unix.stdout Unix.stderr
  in
  match Unix.waitpid [] pid with
  | _, Unix.WEXITED 0 -> ()
  | _ -> failwith ("command failed: " ^ argv.(0))

let () =
  let dir = Filename.temp_file "par135" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  Unix.mkdir (dir ^ "/sub") 0o755;
  write (dir ^ "/a.txt") "hello\n";
  write (dir ^ "/b.md") "# t\n";
  write (dir ^ "/sub/c.txt") "sub\n";
  write (dir ^ "/uni.txt") "uni\n";
  run [| "git"; "-C"; dir; "init"; "-q"; "-b"; "main" |];
  run [| "git"; "-C"; dir; "config"; "user.email"; "a@b.c" |];
  run [| "git"; "-C"; dir; "config"; "user.name"; "a" |];
  run [| "git"; "-C"; dir; "add"; "-A" |];
  run [| "git"; "-C"; dir; "commit"; "-qm"; "init" |];
  Server_gap.default_state.Server_gap.directory <- dir;
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.5.1" store
  in
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call path =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of "GET" path)
  in
  (* fs.read prefix-eating normalization *)
  let response = call "/api/fs/read/.." in
  check "read .. 404" (response.status = 404);
  check "read .. empty path"
    (contains response.body "\"path\":\"\",\"message\":\"File not found: \"");
  let response = call "/api/fs/read/../etc/passwd" in
  check "read ../etc/passwd sliced" (contains response.body "\"path\":\"asswd\"");
  let response = call "/api/fs/read/%2e%2e/a.txt" in
  check "read %2e%2e/a.txt empty path" (contains response.body "\"path\":\"\"");
  let response = call "/api/fs/read/a/../.." in
  check "read a/../.. empty path" (contains response.body "\"path\":\"\"");
  (* undecodable wildcard: bare 404 *)
  List.iter
    (fun path ->
      let response = call path in
      check ("bare 404 " ^ path) (response.status = 404 && response.body = ""))
    [
      "/api/fs/read/%zz";
      "/api/fs/read/a%zz";
      "/api/fs/read/%2";
      "/api/fs/read/%c3%28";
    ];
  (* normal read still works *)
  let response = call "/api/fs/read/a.txt" in
  check "read a.txt 200" (response.status = 200 && response.body = "hello\n");
  let response = call "/api/fs/read/sub/../a.txt" in
  check "read sub/../a.txt 200" (response.status = 200);
  (* fs.find short queries return everything *)
  let response = call "/api/fs/find?query=a" in
  check "find a all"
    (contains response.body "\"path\":\"/\""
    && contains response.body "\"path\":\"b.md\""
    && contains response.body "\"path\":\"sub/\""
    && contains response.body "\"path\":\"uni.txt\"");
  let response = call "/api/fs/find?query=a&type=directory" in
  check "find a directories"
    (contains response.body "\"path\":\"/\""
    && contains response.body "\"path\":\"sub/\""
    && not (contains response.body "a.txt"));
  let response = call "/api/fs/find?query=sp" in
  check "find sp all" (contains response.body "\"path\":\"b.md\"");
  let response = call "/api/fs/find?query=zzz" in
  check "find zzz empty" (contains response.body "\"data\":[]");
  (* three-character loose tail *)
  let response = call "/api/fs/find?query=uni" in
  check "find uni loose"
    (contains response.body "\"path\":\"uni.txt\""
    && contains response.body "\"path\":\"sub/\""
    && not (contains response.body "\"path\":\"b.md\""));
  print_endline "par135 ok"
