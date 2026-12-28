(* par204: mcp endpoint dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth, probes only 127.0.0.1; 167-case method/
   location/resource/add/connect matrix, config-server
   lifecycle, resource catalog, prompt commands, 16 config
   variants). Already matched: everything above except spawn
   error classification. Diffs fixed: a missing local cwd
   answers NotFound FileSystem.access on the resolved path
   (relative resolved against the project directory), a
   non-directory cwd answers BadResource ChildProcess.spawn,
   an existing non-executable or directory program answers
   PermissionDenied ChildProcess.spawn, and an over-long
   program name answers Unknown ChildProcess.spawn; ours
   previously reported process-exited or NotFound for all. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par204: " ^ name)

let local ?cwd command : Mcp.local =
  {
    command;
    cwd;
    environment = None;
    disabled = None;
    codemode = None;
    timeout = None;
    protocol = None;
    pool = None;
  }

let expect name directory local expected =
  match Mcp.spawn ~directory ~name:"probe" local with
  | Error message -> check name (message = expected)
  | Ok _ -> check name false

let () =
  let dir = Filename.temp_file "par204" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let script = Filename.concat dir "server.py" in
  let oc = open_out script in
  output_string oc "import sys\n";
  close_out oc;
  Unix.chmod script 0o644;
  expect "cwd missing" dir
    (local ~cwd:"/nonexistent-xyz" [ "python3"; script ])
    "NotFound: FileSystem.access (/nonexistent-xyz)";
  expect "cwd relative missing" dir
    (local ~cwd:"nope-rel" [ "python3"; script ])
    ("NotFound: FileSystem.access (" ^ Filename.concat dir "nope-rel" ^ ")");
  expect "cwd is file" dir
    (local ~cwd:script [ "python3"; script ])
    ("BadResource: ChildProcess.spawn (python3 " ^ script ^ ")");
  expect "program not executable" dir (local [ script ])
    ("PermissionDenied: ChildProcess.spawn (" ^ script ^ " )");
  expect "program is directory" dir (local [ dir ])
    ("PermissionDenied: ChildProcess.spawn (" ^ dir ^ " )");
  expect "program missing" dir (local [ "/nonexistent-xyz" ])
    "NotFound: ChildProcess.spawn (/nonexistent-xyz )";
  let long = "/" ^ String.make 300 'a' in
  expect "program name too long" dir (local [ long ])
    ("Unknown: ChildProcess.spawn (" ^ long ^ " )");
  print_endline "par204 ok"
