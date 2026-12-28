(* par182: skill endpoint dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth, probes only 127.0.0.1; ~249 list/file cases
   + ~35 discovery/config/live-change cases + relative-location
   matrix). Already matched: discovery roots and scan shape
   (depth, name.md only at root, hidden/lowercase skipped, id is
   the directory basename), duplicate-id precedence and order,
   .claude/.agents compat, configured relative/~/glob/$HOME/
   {env:} entries, URL index pull with unsafe-skill rejection,
   skill.file manifest-only and segment matrix, methods/auth.
   Diffs fixed:
   - skill.list for the serve directory answered a static seed:
     a skill added, edited, or deleted after serve start never
     showed up, even after location.reload. The original watches
     skill sources and rescans; skill_rows now always rescans
     through the provider.
   - Configured skills entries came from the serve directory's
     merged config for every location, leaking url/~/glob
     entries into plain, /tmp, and sibling-project locations.
     They now load from the requested location's own documents.
   - The URL skill download cache directory was MD5(base)
     (Digest.string); Hash.fast is SHA-1, so the cache path (and
     the skill path inside it) differed from the original.
   - A SKILL.md body with invalid UTF-8 bytes was copied raw
     into the JSON response, making it invalid JSON. The
     original holds JS strings decoded lossily, so the printer
     now emits U+FFFD per WHATWG maximal subpart (a WTF-8 lone
     surrogate still escapes as \udXXX, par167). skill.file
     still returns the raw body bytes on both sides.
   - Relative location path forms: configured sources are
     path.join(location, item) lexical ("myskills/..." for "."),
     an absolute item verbatim, ~/ joined against home; the
     .claude/.agents compatibility scan runs on the realpath, so
     its skill paths are absolute and symlink-resolved.
   - The location gate stat'ed the raw named directory:
     "proj/.." and "x/.." reported LocationNotFoundError and
     "a/../missing" echoed unnormalized. The directory is
     Node-normalized before activation and in the error body.
   Known gaps unchanged: cold location activation timing (a
   fresh location lists [] or builtins first in the original),
   legacy Web bundle fidelity, gzip byte-level differences,
   err ref noise. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par182: " ^ name)

let () =
  (* JSON printer sanitizes invalid UTF-8, WHATWG maximal subpart *)
  check "raw ff fe"
    (Json.to_string (Json.String "\xff\xfe binary \x80\x81 \xe2\x82\n")
     = "\"\xef\xbf\xbd\xef\xbf\xbd binary \xef\xbf\xbd\xef\xbf\xbd \
        \xef\xbf\xbd\\n\"");
  check "valid utf8 verbatim"
    (Json.to_string (Json.String "uni-\xe4\xb8\xad\xe6\x96\x87")
     = "\"uni-\xe4\xb8\xad\xe6\x96\x87\"");
  check "overlong"
    (Json.to_string (Json.String "\xc0\xaf") = "\"\xef\xbf\xbd\xef\xbf\xbd\"");
  check "truncated 4-byte maximal subpart"
    (Json.to_string (Json.String "\xf0\x9f\x92")
     = "\"\xef\xbf\xbd\"");
  check "lone surrogate still escapes"
    (Json.to_string (Json.String "\xed\xa0\xbd") = "\"\\ud83d\"");
  check "key sanitized"
    (Json.to_string (Json.Object [ ("\xff", Json.Number "1") ])
     = "{\"\xef\xbf\xbd\":1}");
  (* URL skill cache hash is SHA-1 *)
  check "sha1 base"
    (Skill_discovery.sha1_hex "http://127.0.0.1:44291/idx/"
     = "8eafbba2e3d589b766c89299eeb56e4c06ad56bb");
  (* configured sources: lexical join, absolute verbatim *)
  let sources =
    Instructions.resolve_sources ~config_directories:[]
      ~configured:
        [ "./myskills"; "~/homeskills"; "/abs/./skills"; "a/../b" ]
      ~home:"/home/u" ~location:"."
  in
  check "configured relative forms"
    (sources
     = [
         Instructions.Directory_source "myskills";
         Instructions.Directory_source "/home/u/homeskills";
         Instructions.Directory_source "/abs/./skills";
         Instructions.Directory_source "b";
       ]);
  let sources =
    Instructions.resolve_sources ~config_directories:[]
      ~configured:[ "./myskills" ] ~home:"/home/u" ~location:"/proj"
  in
  check "configured absolute location"
    (sources = [ Instructions.Directory_source "/proj/myskills" ]);
  (* compatibility directories are realpath-resolved *)
  let base =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par182-%d" (Unix.getpid ()))
  in
  let root = Filename.concat base "root" in
  let skills = Filename.concat root "skills" in
  Platform.Paths.mkdir_p skills;
  let link = Filename.concat base "link" in
  Unix.symlink root link;
  check "compat realpath"
    (Instructions.compatibility_directories ~claude:[ link ] ~agents:[]
     = [ Unix.realpath skills ]);
  check "compat missing keeps lexical"
    (Instructions.compatibility_directories
       ~claude:[ Filename.concat base "missing" ] ~agents:[]
     = [ Filename.concat (Filename.concat base "missing") "skills" ]);
  (* location gate normalization *)
  check "normalize proj/.."
    (Config_discovery.node_normalize "proj/.." = ".");
  check "normalize a/../missing"
    (Config_discovery.node_normalize "a/../missing" = "missing");
  check "normalize sub/../../missing"
    (Config_discovery.node_normalize "sub/../../missing" = "../missing");
  print_endline "par182 ok"
