(* par508: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI component/media/model.ts fileURL/mediaPath,
   routes/session/{message-parts,group-view,find,activity-summary},
   util/{diff,locale,collapse-tool-output,tool-display,filetype}.ts;
   original read as text only, never compiled or run).

   Gaps fixed, all in model.ts's WHATWG URL reading as ported in
   Tui_screens:

   1. fileURL assigns the escaped path to a fresh file:/// URL's
      pathname, so the pathname setter resolves dot segments and
      reads a leading "//" as a host.  The port only escaped and
      concatenated: "/tmp/../etc/a.mp4" stayed
      file:///tmp/../etc/a.mp4 (the original names
      file:///etc/a.mp4), a UNC path and a POSIX
      "//server/share/a.mp4" became file:////server/share/...
      (the original is file://server/share/...), and
      "//localhost/..." kept its host.  A host the setter rejects
      (port, credentials, a forbidden domain code point) leaves
      the URL at file:///.

   2. mediaPath's URL.parse reading dropped empty path segments
      and let ".." pop a lone drive letter: file:///a//b.png
      named /a/b.png and file:///C:/../a.png named /a.png,
      where the original keeps /a//b.png and /C:/a.png (so
      C:\a.png).  A "/c|a.png" first segment also lost its pipe
      to a drive normalization that only an exact "c|" segment
      gets, and a bracketed host with a port
      (file://[::1]:8080/a.png), which URL.parse rejects for a
      file URL, still named a UNC path.

   Rescanned without a further provable gap: markdown block /
   inline edges (entities, reference definitions, fences,
   tables, task/strike forms, HTML, autolinks), reasoning
   summary/header, activity and exploration labels, find
   pattern/ranges, collapse-tool-output, diff hunks / gutter,
   filetype table, and tool rows (execute summaries, generic
   details, diagnostics).  A few of those edges are pinned
   below. *)

open Ocaml_opencode_lib

module S = Tui_screens

let check name cond = if not cond then failwith ("par508: " ^ name)

let check_str name expected actual =
  if expected <> actual then
    failwith
      (Printf.sprintf "par508: %s: expected [%s], got [%s]" name
         expected actual)

let item uri =
  S.media_make ~id:"i" ~kind:S.Media_image ~mime:"image/png" uri

let path_of uri = S.media_path (item uri)

let check_path name expected uri =
  check name (path_of uri = expected)

let () =
  (* --- fileURL: the pathname setter resolves dot segments --- *)
  check_str "file url dotdot" "file:///etc/a.mp4"
    (S.media_file_url "/tmp/../etc/a.mp4");
  check_str "file url dot" "file:///tmp/a.mp4"
    (S.media_file_url "/tmp/./a.mp4");
  check_str "file url trailing dot" "file:///tmp/"
    (S.media_file_url "/tmp/.");
  check_str "file url trailing dotdot" "file:///"
    (S.media_file_url "/tmp/..");
  check_str "file url root dotdot" "file:///a.mp4"
    (S.media_file_url "/../a.mp4");
  check_str "file url empty segment kept" "file:///a//b.mp4"
    (S.media_file_url "/a//b.mp4");
  check_str "file url dotdot pops empty segment" "file:///a/b.mp4"
    (S.media_file_url "/a//../b.mp4");
  check_str "file url windows dotdot" "file:///C:/b.png"
    (S.media_file_url "C:\\a\\..\\b.png");
  check_str "file url drive cannot pop" "file:///C:/b.png"
    (S.media_file_url "C:\\..\\b.png");
  check_str "file url relative dotdot" "file:///a.mp4"
    (S.media_file_url "rel/../a.mp4");
  (* --- fileURL: a leading // names a host --- *)
  check_str "file url unc" "file://server/share/a%20b.mp4"
    (S.media_file_url "\\\\server\\share\\a b.mp4");
  check_str "file url posix double slash" "file://server/share/a.mp4"
    (S.media_file_url "//server/share/a.mp4");
  check_str "file url localhost hostless" "file:///tmp/a.mp4"
    (S.media_file_url "//localhost/tmp/a.mp4");
  check_str "file url LOCALHOST hostless" "file:///tmp/a.mp4"
    (S.media_file_url "//LOCALHOST/tmp/a.mp4");
  check_str "file url host lowercased" "file://server/share/a.mp4"
    (S.media_file_url "//SERVER/share/a.mp4");
  check_str "file url triple slash" "file:///tmp/a.mp4"
    (S.media_file_url "///tmp/a.mp4");
  check_str "file url host dot segments" "file://server/share/b.mp4"
    (S.media_file_url "//server/share/a/../b.mp4");
  check_str "file url host only" "file://server/"
    (S.media_file_url "//server");
  (* a host the setter rejects leaves file:/// *)
  check_str "file url host space rejected" "file:///"
    (S.media_file_url "//my server/share/a.mp4");
  check_str "file url host port rejected" "file:///"
    (S.media_file_url "//server:8080/share/a.mp4");
  check_str "file url host credentials rejected" "file:///"
    (S.media_file_url "//user@server/share/a.mp4");
  (* --- fileURL: drive segment normalization --- *)
  check_str "file url bare drive" "file:///C:/"
    (S.media_file_url "/C:");
  check_str "file url pipe drive" "file:///c:/a.png"
    (S.media_file_url "/c|/a.png");
  check_str "file url pipe name kept" "file:///c|a.png"
    (S.media_file_url "/c|a.png");
  (* --- mediaPath: URL.parse keeps empty segments, drive stays --- *)
  check_path "path empty segment kept" (Some "/a//b.png")
    "file:///a//b.png";
  check_path "path trailing double slash" (Some "/a//")
    "file:///a//";
  check_path "path dotdot pops empty segment" (Some "/a/b.png")
    "file:///a//../b.png";
  check_path "path drive cannot pop" (Some "C:\\a.png")
    "file:///C:/../a.png";
  check_path "path drive pops only below it" (Some "C:\\b.png")
    "file:///C:/a/../../b.png";
  check_path "path host empty segment" (Some "\\\\host\\a\\\\b.png")
    "file://host/a//b.png";
  check_path "path pipe name kept" (Some "/c|a.png")
    "file:///c|a.png";
  check_path "path pipe drive" (Some "c:\\a.png") "file:///c|/a.png";
  check_path "path bracket host port rejected" None
    "file://[::1]:8080/a.png";
  check_path "path bracket host" (Some "\\\\[::1]\\a.png")
    "file://[::1]/a.png";
  (* --- rescanned, already matching --- *)
  check_str "file url spaces and percent" "file:///tmp/my%20clip%25.png"
    (S.media_file_url "/tmp/my clip%.png");
  check_str "file url windows" "file:///C:/a%20b.png"
    (S.media_file_url "C:\\a b.png");
  check_str "file url posix backslash" "file:///tmp/a%5Cb.png"
    (S.media_file_url "/tmp/a\\b.png");
  check_path "path dot segments" (Some "/b.png")
    "file:///a/../b.png";
  check_path "path localhost" (Some "/a.png")
    "file://localhost/a.png";
  check "markdown entity nul"
    (Tui_message.markdown_lines ~color:false ~width:80 "a &#0; b"
     = [ "a \xef\xbf\xbd b" ]);
  check "markdown strike single"
    (Tui_message.markdown_lines ~color:false ~width:80 "~a~ ~~b~~"
     = [ "a b" ]);
  check "collapse shell tail"
    (Tui_util.collapse_shell_output "" "1\n2\n3\n4" 2 100
     = ("", "(3 earlier lines)\n4", true));
  check "split added count zero marker"
    (Tui_util.split_added_patch
       "@@ -0,0 +1,0 @@\n\\ No newline at end of file" 10
     = Some []);
  print_endline "par508 ok"
