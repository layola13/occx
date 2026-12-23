(* par504: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI component/media/model.ts mentionedVideos/fileURLPath,
   routes/session/{index,message-parts,group-view,rows,find,
   activity-summary}, util/{tool-display,collapse-tool-output,
   locale,diff}.ts; original read as text only, never compiled
   or run).

   Gaps fixed, both in model.ts fileURLPath as ported in
   Tui_screens.media_mentioned_videos:

   1. The drive-letter slash strip is
      decode(pathname).replace(/^\/(?=[a-z]:\/)/i, ""): only
      "/C:/..." loses its leading slash, becoming the drive
      path "C:/...".  The port tested pathname.[2] = '/' instead
      of ':' followed by '/', so "/C:/vids/a.mp4" stayed a
      rooted path (on a POSIX session it even named a file the
      original rejects as a foreign drive, and on Windows it
      resolved under the session drive instead of C:), while
      "/C/a.mp4" wrongly lost its slash and resolved relative
      to the session directory instead of the root.

   2. A fragment rejects only when url.hash is non-empty, so a
      trailing bare "#" ("file:///tmp/a.mp4#") still names the
      file.  The port rejected any '#' in the mention.

   Rescanned without a further provable gap: tool rows (read
   range, glob/grep counts, question empty answers, patch
   targets/applied/files, execute calls, diagnostics, generic
   summary/details), reasoning summary/header/group, activity
   and exploration labels, collapse-tool-output, diff hunks /
   split rows / gutter digits, find pattern/ranges, footer and
   turn usage, notice/switch rows, user chips and image dedup,
   and the media mention tokenizer (spans, link targets,
   titles, word punctuation/emphasis/key=value, glob/scheme/
   UNC rejection).  A few of those edges are pinned below. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par504: " ^ name)

let check_files name expected actual =
  if expected <> actual then
    failwith
      (Printf.sprintf "par504: %s: expected [%s], got [%s]" name
         (String.concat "; " expected)
         (String.concat "; " actual))

let mentioned ?home ~directory text =
  List.map fst (Tui_screens.media_mentioned_videos ~directory ?home text)

let () =
  (* --- fileURLPath drive strip: /^\/(?=[a-z]:\/)/i --- *)
  check_files "windows drive file url"
    [ "C:\\vids\\a.mp4" ]
    (mentioned ~directory:"C:\\work" "see file:///C:/vids/a.mp4 done");
  check_files "windows drive file url backslashes"
    [ "C:\\vids\\a.mp4" ]
    (mentioned ~directory:"C:\\work" "see file:///C:\\vids\\a.mp4 done");
  check_files "windows drive pipe file url"
    [ "C:\\vids\\a.mp4" ]
    (mentioned ~directory:"C:\\work" "see file:///C|/vids/a.mp4 done");
  check_files "other drive file url"
    [ "D:\\vids\\a.mp4" ]
    (mentioned ~directory:"C:\\work" "see file:///D:/vids/a.mp4 done");
  (* a foreign drive names no file on a POSIX session *)
  check_files "posix session rejects drive file url" []
    (mentioned ~directory:"/work" "see file:///C:/vids/a.mp4 done");
  (* "/C/..." is a rooted POSIX path, not a drive or relative *)
  check_files "posix single letter dir stays rooted"
    [ "/C/a.mp4" ]
    (mentioned ~directory:"/work" "see file:///C/a.mp4 done");
  check_files "windows single letter dir stays rooted"
    [ "C:\\C\\a.mp4" ]
    (mentioned ~directory:"C:\\work" "see file:///C/a.mp4 done");
  (* --- fileURLPath fragment: url.hash must be empty --- *)
  check_files "trailing bare hash still names file"
    [ "/tmp/a.mp4" ]
    (mentioned ~directory:"/work" "see file:///tmp/a.mp4# done");
  check_files "fragment names no file" []
    (mentioned ~directory:"/work" "see file:///tmp/a.mp4#frag done");
  check_files "double hash names no file" []
    (mentioned ~directory:"/work" "see file:///tmp/a.mp4## done");
  check_files "link target trailing bare hash"
    [ "/tmp/a.mp4" ]
    (mentioned ~directory:"/work" "[v](file:///tmp/a.mp4#)");
  (* --- rescanned, already matching --- *)
  check_files "localhost file url"
    [ "/tmp/a.mp4" ]
    (mentioned ~directory:"/work" "see file://localhost/tmp/a.mp4 done");
  check_files "other host file url" []
    (mentioned ~directory:"/work" "see file://host/tmp/a.mp4 done");
  check_files "encoded hash in name"
    [ "/tmp/a#b.mp4" ]
    (mentioned ~directory:"/work" "see file:///tmp/a%23b.mp4 done");
  check_files "query is a glob, no file" []
    (mentioned ~directory:"/work" "see file:///tmp/a.mp4?x=1 done");
  check_files "relative mention"
    [ "/work/out.mp4" ]
    (mentioned ~directory:"/work" "wrote out.mp4.");
  check_files "home mention"
    [ "/home/u/out.mp4" ]
    (mentioned ~directory:"/work" ~home:"/home/u" "wrote ~/out.mp4");
  check_files "scheme mention no file" []
    (mentioned ~directory:"/work" "see https://example.com/a.mp4 done");
  check_files "glob mention no file" []
    (mentioned ~directory:"/work" "see *.mp4 done");
  check "change counts negative"
    (Tui_message.change_counts (-1.) 2. = Some "-2 line");
  check "change counts both negative"
    (Tui_message.change_counts (-1.) (-1.) = Some " lines")
