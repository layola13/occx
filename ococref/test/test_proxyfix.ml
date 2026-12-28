open Ocaml_opencode_lib

(* proxyfix: 0.1.148 free-model breakage paths.
   - sqrequest-linux-x64 downloaded into cwd / a home bin dir
     (occ on PATH/elsewhere) must be discovered by that name.
   - missing message must say current directory is searched. *)

let check name cond =
  if not cond then failwith ("proxyfix: " ^ name)

let contains haystack needle =
  let hlen = String.length haystack and nlen = String.length needle in
  let rec go i =
    i + nlen <= hlen
    && (String.sub haystack i nlen = needle || go (i + 1))
  in
  nlen = 0 || go 0

let () =
  let extra =
    Sqrequest.extra_search_dirs_of ~cwd:"/work/proj"
      ~home:(Some "/home/u") ~xdg_config:(Some "/home/u/.config")
      ~xdg_cache:(Some "/home/u/.cache")
  in
  check "cwd first" (List.hd extra = "/work/proj");
  check "opencode bin" (List.mem "/home/u/.opencode/bin" extra);
  check "local bin" (List.mem "/home/u/.local/bin" extra);
  check "home bin" (List.mem "/home/u/bin" extra);
  check "home" (List.mem "/home/u" extra);
  check "no duplicates"
    (List.length extra
    = List.length (List.sort_uniq String.compare extra));
  let msg =
    Sqrequest.missing_message_of ~searched:[ "/x/sqrequest" ]
      ~path_dirs:[ "/usr/bin" ] ~nonexecutable:[]
  in
  check "missing msg current directory"
    (contains msg "current directory");
  check "missing msg asset name" (contains msg "sqrequest-linux-x64");
  print_endline "test_proxyfix ok"
