(* par460: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view,rows,
   gallery,activity-summary}.tsx/ts, grouping/session.ts,
   component/media/model.ts, context/path-format.tsx,
   util/{tool-display,collapse-tool-output,locale,path-format}.ts;
   original read as text only, never compiled or run).

   One provable gap fixed, same class as par450 (composer/home):
   transcript tool paths still abbreviated against $HOME /
   USERPROFILE.  Every tool component formats through
   usePathFormatter, whose home is paths.home (Global.Path.home:
   OPENCODE_TEST_HOME, else os.homedir() -- USERPROFILE /
   HOMEDRIVE+HOMEPATH on Windows, the passwd entry when $HOME
   is unset), and the gallery's MentionedFiles.home is likewise
   paths.home.  The port read $HOME in tool_part_lines'
   format_path (read/glob/grep/write/edit/patch/shell workdir
   and friends), in tool_toggle_spans' shell-overflow measure,
   and in session_gallery's mentioned-videos home, so with
   OPENCODE_TEST_HOME set (or $HOME absent on Windows) tool
   rows showed the absolute path instead of ~/... and a reply
   naming ~/clip.mp4 resolved against the wrong home.  All
   three now read Platform.Paths.home; an empty paths.home
   stays falsy for ~/ mentions, as in mentionPath.

   Rescanned without further provable gaps: reasoning
   summary/header/group, activity/exploration/instruction
   groups, rows terminal/footer/shownError/turn-usage,
   collapse budgets, locale/duration, user chips, switch/
   notice/skill/compaction/revert/shell/queued/retry, every
   tool component's complete/pending/failed paint, media
   collect/kind/playable/viewer.  Known leftovers untouched:
   ses_ session-mention links and the TurnTokenUsage Hit
   column (existing feature). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par460: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let join = String.concat "\n"
let str k v = (k, Message.String v)

let tool id name state =
  Message.Tool
    {
      id;
      name;
      executed = None;
      native = None;
      state;
      time_created = 0L;
      time_ran = None;
      time_completed = None;
    }

let completed input =
  Message.Completed { input; content = []; metadata = None }

let lines ?directory part =
  join
    (Tui_message.tool_part_lines ~color:false ?directory ~width:80 part)

let model : Message.model_ref =
  { providerID = "p"; id = "m"; variant = None }

let span_keys ~width ~directory part =
  let message =
    Message.assistant ~agent:"build" ~model ~time_completed:1L [ part ]
  in
  Tui_message.group_summary_spans ~color:false
    ~verbosity:Tui_message.High ~width ~directory [ message ]
  |> List.map (fun (span : Tui_message.summary_span) -> span.span_key)

let () =
  let home = "/tmp/par460-paths-home-with-a-long-name" in
  let other = "/tmp/par460-dollar-home" in
  let directory = "/work/proj" in
  let saved_home = Sys.getenv_opt "HOME" in
  let saved_test_home = Sys.getenv_opt "OPENCODE_TEST_HOME" in
  (* $HOME points elsewhere; paths.home is OPENCODE_TEST_HOME *)
  Unix.putenv "HOME" other;
  Unix.putenv "OPENCODE_TEST_HOME" home;
  check "paths.home is the test home"
    ((Platform.Paths.current ()).Platform.Paths.home = home);
  (* read: a path under paths.home abbreviates, one under
     $HOME alone does not *)
  let read path =
    lines ~directory
      (tool "tool-read" "read" (completed [ str "path" path ]))
  in
  check "read abbreviates against paths.home"
    (contains (read (home ^ "/file.txt")) "Read ~/file.txt");
  check "read leaves $HOME-only path absolute"
    (contains (read (other ^ "/file.txt"))
       ("Read " ^ other ^ "/file.txt"));
  check "read of paths.home itself is ~"
    (contains (read home) "Read ~");
  (* glob/grep in-path, write header share the formatter *)
  check "glob in-path abbreviates against paths.home"
    (contains
       (lines ~directory
          (tool "tool-glob" "glob"
             (completed
                [ str "pattern" "*.ml"; str "path" (home ^ "/src") ])))
       "in ~/src");
  check "write header abbreviates against paths.home"
    (contains
       (lines ~directory
          (tool "tool-write" "write"
             (completed
                [ str "path" (home ^ "/out.txt"); str "content" "x" ])))
       "# Wrote ~/out.txt");
  (* shell workdir prefix *)
  let shell id =
    tool id "shell"
      (completed
         [ str "command" "echo hi"; str "workdir" (home ^ "/sub") ])
  in
  check "shell workdir abbreviates against paths.home"
    (contains (lines ~directory (shell "tool-shell"))
       "$ cd ~/sub && echo hi");
  (* toggle span: overflow is measured over the painted
     (abbreviated) prefix, so the short ~/sub form fits the
     collapsed budget and offers no toggle *)
  check "abbreviated workdir does not overflow"
    (not
       (List.mem "shell tool-shell"
          (span_keys ~width:30 ~directory (shell "tool-shell"))));
  (* with paths.home elsewhere the same workdir paints long
     and overflows, so the toggle appears *)
  Unix.putenv "OPENCODE_TEST_HOME" other;
  check "unabbreviated workdir overflows"
    (List.mem "shell tool-shell2"
       (span_keys ~width:31 ~directory (shell "tool-shell2")));
  check "read no longer abbreviates the old paths.home"
    (contains (read (home ^ "/file.txt"))
       ("Read " ^ home ^ "/file.txt"));
  (* restore the environment for anything sharing the process *)
  (match saved_home with
   | Some value -> Unix.putenv "HOME" value
   | None -> Unix.putenv "HOME" home);
  (match saved_test_home with
   | Some value -> Unix.putenv "OPENCODE_TEST_HOME" value
   | None -> Unix.putenv "OPENCODE_TEST_HOME" home);
  print_endline "test_par460 ok"
