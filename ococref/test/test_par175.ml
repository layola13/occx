(* par175: config endpoints dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, 127.0.0.1 probes; ~110 cases over
   GET /api/config, GET /api/config/shell, PATCH
   /api/experimental/config: env content/file/dir, XDG,
   precedence stacks, PATCH target file, shell values, field
   encoding, ancestor chains, disable-project-config, git root,
   BOM/CRLF/comments).
   - Already matched: all of the above with absolute locations.
   - Diffs fixed:
     * A relative location directory (".", "sub", "..",
       "a/b/../..") absolutized config entry paths; the original
       walks the lexical Node chain (normalize, then dirname to
       fixed point, ".." through "."), so document/directory
       paths stay relative ("opencode.json", "sub/opencode.json",
       "../opencode.json", ".opencode").
     * fs/list and fs/read under a relative location 404'd and
       fs/find returned nothing: resolve_path now follows Node
       path.resolve (relative directory against the cwd), entry
       paths relativize against the resolved location, and the
       containment checks use the resolved base.
     * fs/read success carried vary Origin, Accept-Encoding;
       the file response bypasses compression in the original
       (vary Origin only, never gzip), like skill.file.
   - Residual: legacy Web bundle fidelity (known). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par175: " ^ name)

let () =
  let n = Config_discovery.node_normalize in
  check "norm dot" (n "." = ".");
  check "norm empty" (n "" = ".");
  check "norm sub dotdot" (n "sub/.." = ".");
  check "norm deep dotdot" (n "a/b/../.." = ".");
  check "norm leading dotdot" (n "../x" = "../x");
  check "norm root dotdot" (n "/../x" = "/x");
  check "norm dotseg" (n "./a/./b/" = "a/b");
  let d = Config_discovery.node_dirname in
  check "dirname dot" (d "." = ".");
  check "dirname sub" (d "sub" = ".");
  check "dirname dotdot" (d ".." = ".");
  check "dirname deep" (d "a/b" = "a");
  check "dirname root" (d "/" = "/");
  check "dirname abs" (d "/a" = "/");
  let j = Config_discovery.node_join in
  check "join dot" (j "." "opencode.json" = "opencode.json");
  check "join sub" (j "sub" ".opencode" = "sub/.opencode");
  check "join dotdot" (j ".." "opencode.json" = "../opencode.json");
  check "join root" (j "/" "opencode.json" = "/opencode.json");
  let up = Config_discovery.directories_up in
  check "up dot" (up "." = [ "." ]);
  check "up sub" (up "sub" = [ "sub"; "." ]);
  check "up dotdot" (up ".." = [ ".."; "." ]);
  check "up dotdot proj" (up "../proj" = [ "../proj"; ".."; "." ]);
  check "up normalized" (up "a/b/../.." = [ "." ]);
  check "up abs" (up "/a/b" = [ "/a/b"; "/a"; "/" ]);
  (* discovery from a relative start keeps entry paths relative *)
  let root = Filename.temp_file "par175" "" in
  Sys.remove root;
  Unix.mkdir root 0o755;
  let proj = Filename.concat root "proj" in
  Unix.mkdir proj 0o755;
  Unix.mkdir (Filename.concat proj "sub") 0o755;
  Unix.mkdir (Filename.concat proj ".opencode") 0o755;
  let paths : Platform.Paths.t =
    {
      home = Filename.concat root "home";
      data = root;
      cache = root;
      config = Filename.concat root "home/.config/opencode";
      state = root;
      tmp = root;
      bin = root;
      log = root;
      repos = root;
      db = Filename.concat root "db";
    }
  in
  let cwd = Sys.getcwd () in
  Sys.chdir proj;
  let sources = Config_discovery.discover ~paths ~start:"." () in
  check "direct dot"
    (List.mem "opencode.json" sources.Config_discovery.direct);
  check "project dot"
    (List.mem_assoc ".opencode" sources.Config_discovery.project);
  let sources = Config_discovery.discover ~paths ~start:"sub" () in
  check "direct sub"
    (List.mem "sub/opencode.json" sources.Config_discovery.direct
    && List.mem "opencode.json" sources.Config_discovery.direct);
  let sources = Config_discovery.discover ~paths ~start:".." () in
  check "direct dotdot"
    (List.mem "../opencode.json" sources.Config_discovery.direct
    && List.mem "opencode.json" sources.Config_discovery.direct);
  Sys.chdir cwd;
  (* resolve_path: Node path.resolve semantics *)
  let r = Server_gap.resolve_path in
  check "resolve abs path" (r "/a" "/b/c" = "/b/c");
  check "resolve abs dir" (r "/a/b" "../c" = "/a/c");
  check "resolve rel dir" (r "." "x" = cwd ^ "/x");
  check "resolve rel sub" (r "sub" ".." = cwd);
  check "resolve dot dot" (r "." "." = cwd);
  print_endline "par175 ok"
