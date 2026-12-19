(* par166: pty/shell dual-serve vs original v2.5.1 (fresh HOME,
   Basic auth, 127.0.0.1 probes; 153-case decode matrix + 81-case
   lifecycle round + 76-case size/method round + number-pattern
   round).
   - Already matched: pty/shell list/create/get/update/remove/
     connect-token/output shapes and lifecycle, per-location
     registries, cross-location 404s, env/title/cwd/command
     variants, exit codes, timeout kill, methods, HEAD/OPTIONS,
     gzip, duplicate location query, metadata echo.
   - Diffs fixed:
     * Schema Int is a safe integer: shell.create timeout and
       pty.update size rows/cols accepted 1e400/1e20/
       9007199254740992; the original reports "Expected an
       integer" past 2^53-1, ahead of the range check
       (-9007199254740993 is an integer error, not a range one).
     * shell.output cursor/limit used JS Number semantics:
       " 5" (a raw + in the query), "5.", "", "0x5", "0b101"
       and "0o17" were accepted; the original number-from-string
       pattern rejects them as "a string representing a finite
       number", while "+5", ".5" and "5e1" parse and a
       pattern-valid overflow (1e400) fails the safe-integer
       check. Order is pattern, then integer, then nonnegative
       (-5.5 is an integer error).
     * The output handler parsed cursor/limit with
       int_of_string_opt, so cursor=5.0 was ignored (full output)
       and cursor=0x5 meant 5; it now uses the same
       number-from-string parse. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par166: " ^ name)

let contains haystack needle =
  let rec find i =
    i + String.length needle <= String.length haystack
    && (String.sub haystack i (String.length needle) = needle
       || find (i + 1))
  in
  find 0

let () =
  let base =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par166-%d" (Unix.getpid ()))
  in
  Unix.mkdir base 0o755;
  let state = Server_gap.make_state ~directory:base () in
  let call ?(query = []) method_ path body =
    let route, params =
      match Protocol.match_route ~method_ ~path with
      | Some found -> found
      | None -> failwith ("par166: route " ^ path)
    in
    let request : Http_server.request =
      { method_; path; query; headers = []; body }
    in
    match Server_gap.handler state request route params with
    | Some response -> response
    | None -> failwith ("par166: no response " ^ path)
  in
  let expect name response status needle =
    check (name ^ " status") (response.Http_server.status = status);
    check (name ^ " wording") (contains response.Http_server.body needle)
  in
  (* safe-integer bound on shell timeout / pty size *)
  expect "timeout 1e400"
    (call "POST" "/api/shell" {|{"command":"true","timeout":1e400}|})
    400 {|Expected an integer\n  at [\"timeout\"]|};
  expect "timeout 2^53"
    (call "POST" "/api/shell"
       {|{"command":"true","timeout":9007199254740992}|})
    400 "Expected an integer";
  expect "timeout negative unsafe"
    (call "POST" "/api/shell"
       {|{"command":"true","timeout":-9007199254740993}|})
    400 "Expected an integer";
  expect "timeout negative safe"
    (call "POST" "/api/shell" {|{"command":"true","timeout":-5}|})
    400 "Expected a value greater than or equal to 0";
  expect "size rows 1e400"
    (call "PUT" "/api/pty/pty_nope"
       {|{"size":{"rows":1e400,"cols":40}}|})
    400 {|Expected an integer\n  at [\"size\"][\"rows\"]|};
  expect "size cols 2^53"
    (call "PUT" "/api/pty/pty_nope"
       {|{"size":{"rows":10,"cols":9007199254740992}}|})
    400 {|Expected an integer\n  at [\"size\"][\"cols\"]|};
  (* boundary value passes validation (404 unknown pty) *)
  expect "size rows 2^53-1"
    (call "PUT" "/api/pty/pty_nope"
       {|{"size":{"rows":9007199254740991,"cols":40}}|})
    404 "PtyNotFoundError";
  (* shell.output number-from-string pattern *)
  let output query = call ~query "GET" "/api/shell/shell_nope/output" "" in
  List.iter
    (fun raw ->
      expect ("cursor pattern " ^ raw)
        (output [ ("cursor", raw) ])
        400 "Expected a string representing a finite number")
    [ " 5"; "5 "; "5."; ""; "0x5"; "0b101"; "0o17"; "Infinity"; "NaN";
      "5_0" ];
  List.iter
    (fun raw ->
      expect ("cursor integer " ^ raw)
        (output [ ("cursor", raw) ])
        400 "Expected an integer")
    [ ".5"; "5.5"; "1e400"; "-1e400"; "-5.5"; "9007199254740993"; "1e20" ];
  expect "cursor negative" (output [ ("cursor", "-5") ]) 400
    "Expected a value greater than or equal to 0";
  expect "limit pattern" (output [ ("limit", " 3") ]) 400
    "Expected a string representing a finite number";
  (* pattern-valid values reach the handler: unknown shell 404 *)
  List.iter
    (fun raw ->
      expect ("cursor ok " ^ raw) (output [ ("cursor", raw) ]) 404
        "ShellNotFoundError")
    [ "+5"; "5.0"; "5e1"; "-0"; "007" ];
  Unix.rmdir base;
  print_endline "par166 ok"
