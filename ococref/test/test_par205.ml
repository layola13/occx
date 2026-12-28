(* par205: upstream 2.6.6 tui batch.
   - keybind.ts defaults: command.palette.show gains
     ctrl+shift+p,super+k; session.message.user.next/previous
     super+alt+]/[.
   - composer jobs-tab.tsx: scripts tab becomes jobs tab
     (codemode+image+video listed jobs; Scripts name when scripts
     alone, Jobs when media joins); tabs.ts busyTab opens jobs on
     scripts/images/videos.
   - util/tool-display.ts fitExecuteCallSummary: upstream test
     cases transcribed.
   - dialog-model.tsx sign-in default gemini-helium (2.6.6; par431 corrected a post-tag reading). *)

open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("par205: " ^ name)

let default_of name =
  (List.find (fun (d : Tui_keybind.definition) -> d.name = name)
     Tui_keybind.definitions)
    .default

let () =
  check "palette default"
    (default_of "command.palette.show" = "ctrl+p,ctrl+shift+p,super+k");
  check "user next default"
    (default_of "session.message.user.next" = "super+alt+]");
  check "user previous default"
    (default_of "session.message.user.previous" = "super+alt+[");
  (* busyTab *)
  check "busy subagents first"
    (Tui_sidebar.busy_tab ~scripts:1 ~images:1 ~videos:1 ~subagents:1
       ~shells:1
     = Tui_sidebar.Subagents);
  check "busy scripts jobs"
    (Tui_sidebar.busy_tab ~scripts:1 ~images:0 ~videos:0 ~subagents:0
       ~shells:1
     = Tui_sidebar.Jobs);
  check "busy images jobs"
    (Tui_sidebar.busy_tab ~scripts:0 ~images:1 ~videos:0 ~subagents:0
       ~shells:1
     = Tui_sidebar.Jobs);
  check "busy videos jobs"
    (Tui_sidebar.busy_tab ~scripts:0 ~images:0 ~videos:1 ~subagents:0
       ~shells:0
     = Tui_sidebar.Jobs);
  check "busy shell"
    (Tui_sidebar.busy_tab ~scripts:0 ~images:0 ~videos:0 ~subagents:0
       ~shells:1
     = Tui_sidebar.Shell);
  check "busy idle subagents"
    (Tui_sidebar.busy_tab ~scripts:0 ~images:0 ~videos:0 ~subagents:0
       ~shells:0
     = Tui_sidebar.Subagents);
  (* jobs tab label: Scripts alone, Jobs mixed *)
  check "label scripts"
    (Tui_sidebar.composer_tab_label Tui_sidebar.Jobs = "Scripts");
  check "label jobs mixed"
    (Tui_sidebar.composer_tab_label ~mixed:true Tui_sidebar.Jobs
     = "Jobs");
  (* fitExecuteCallSummary upstream cases *)
  let host = "https://raw.githubusercontent.com" in
  let raw =
    host ^ "/opencode-ai/opencode/v1.0.0/code/lib/cli/src/generate.ts"
  in
  let fit entries width =
    Tui_message.fit_execute_call_summary "fetch" entries width
  in
  check "fit unchanged"
    (fit [ ("method", "GET"); ("url", raw) ] 120
     = "fetch [method=GET, url=" ^ raw ^ "]");
  check "fit host+final"
    (fit [ ("method", "GET"); ("url", raw) ] 71
     = "fetch [method=GET, url=" ^ host ^ "/\u{2026}/generate.ts]");
  check "fit host only"
    (fit [ ("method", "GET"); ("url", raw) ] 59
     = "fetch [method=GET, url=" ^ host ^ "/\u{2026}]");
  check "fit non-http unchanged"
    (fit [ ("url", "ftp://files.example.com/a/b/c.tgz") ] 30
     = "fetch [url=ftp://files.example.com/a/b/c.tgz]");
  check "fit userinfo elided"
    (fit
       [
         ( "url",
           "https://very-long-username:very-long-password@example.com/v1/items/report.json"
         );
       ]
       48
     = "fetch [url=https://\u{2026}@example.com/\u{2026}/report.json]");
  check "fit sibling before host"
    (fit
       [
         ("method", "POST");
         ("body", String.make 80 'x');
         ("url", raw);
       ]
       71
     = "fetch [method=POST, body=xxx\u{2026}, url=" ^ host
       ^ "/\u{2026}]");
  let wide =
    fit
      [ ("url", "https://\u{4f8b}\u{3048}.jp/\u{30c7}\u{30a3}\u{30ec}\u{30af}\u{30c8}\u{30ea}/\u{30b5}\u{30d6}/\u{30d5}\u{30a1}\u{30a4}\u{30eb}.txt") ]
      34
  in
  check "fit wide chars"
    (wide
     = "fetch [url=https://\u{4f8b}\u{3048}.jp/\u{30c7}\u{30a3}\u{2026}]");
  check "fit wide width" (Tui_util.string_width wide <= 34);
  print_endline "par205 ok"
