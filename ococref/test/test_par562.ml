(* par562: composer/home rescan vs opencode v2.6.6 (source read
   as text only, never compiled or run: routes/home.tsx,
   component/prompt/{index,autocomplete,metadata,move,
   draft-stash,local-attachment}.tsx/ts, prompt/{attachment,
   codec,content,display,directory-completion,
   directory-recents,frecency,history,mention,parse,part,
   reference-completion,restore,stash,traits}.ts/tsx,
   feature-plugins/{home,prompt}/footer.tsx,
   feature-plugins/prompt/{btw,goal}.tsx,
   routes/session/composer/{index,tabs,subagents-tab,shell-tab,
   scripts-tab,terminals-tab}.tsx/ts).

   No provable 1:1 gap found in this lane: home placeholders /
   update notification / footer visibility, submit gates, paste
   chips and pasted-filepath parsing, attachment labels,
   autocomplete alias display, directory recents, composer tab
   hints and terminal selection wrap, and the btw/goal dialog
   heights were rechecked item by item and matched (the
   editor-context subsystem and the composer draft media strip
   remain the known gaps recorded earlier, not new findings).
   This test pins edge semantics probed in this lane that
   earlier lines did not pin; zero library change. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par562: " ^ name)

(* --- feature-plugins/prompt/btw.tsx Answer maxHeight
       max(8, floor(h * 0.6)); goal.tsx GoalDialog maxHeight
       max(3, min(floor(h * 0.6), h - ceil(h / 4) - 8)) and its
       footer actions by status --- *)

let () =
  check "btw height floor" (Tui_screens.btw_max_height ~terminal_height:13 = 8);
  check "btw height exact" (Tui_screens.btw_max_height ~terminal_height:14 = 8);
  check "btw height grows" (Tui_screens.btw_max_height ~terminal_height:20 = 12);
  check "goal height floor" (Tui_screens.goal_max_height ~terminal_height:10 = 3);
  check "goal height capped by chrome"
    (Tui_screens.goal_max_height ~terminal_height:20 = 7);
  check "goal height mid" (Tui_screens.goal_max_height ~terminal_height:40 = 22);
  check "goal height sixty percent"
    (Tui_screens.goal_max_height ~terminal_height:100 = 60);
  check "goal actions active"
    (Tui_screens.goal_actions Tui_screens.Goal_active
     = [ ("pause", "p"); ("clear", "x") ]);
  check "goal actions paused"
    (Tui_screens.goal_actions Tui_screens.Goal_paused
     = [ ("resume", "r"); ("clear", "x") ]);
  check "goal actions complete"
    (Tui_screens.goal_actions Tui_screens.Goal_complete = [ ("clear", "x") ])

(* --- routes/home.tsx UpdateNotification: remote installed is
       hidden, remote available has no /update prefix --- *)

let () =
  let text kind remote =
    Tui_feature.update_notification_text
      { Tui_feature.kind; version = "9.9.9"; remote }
  in
  check "update available" (text `Available false = Some "/update to install v9.9.9");
  check "update installed" (text `Installed false = Some "/exit restart to use v9.9.9");
  check "update remote available"
    (text `Available true = Some "remote server update available");
  check "update remote installed hidden" (text `Installed true = None)

(* --- routes/session/composer tab hints: subagents interrupt
       only under the active filter, shell output/kill only with
       a selected entry, scripts cancel, terminals none; the
       scripts tab is Jobs only when mixed with media --- *)

let composer ?(tab = Tui_sidebar.Subagents) ?(entries = [])
    ?(subagents_active = true) ?(subagent_all = []) () =
  Tui_sidebar.create_composer ~open_:true
    ~registered:
      [
        Tui_sidebar.Subagents;
        Tui_sidebar.Shell;
        Tui_sidebar.Jobs;
        Tui_sidebar.Terminals;
      ]
    ~default_tab:tab ~entries ~subagents_active ~subagent_all ()

let () =
  check "hints subagents active"
    (Tui_sidebar.composer_hints
       (composer ~subagent_all:[ ("s1", "A: t", "", true) ] ())
     = [ ("interrupt", "ctrl+d"); ("show inactive", "ctrl+a") ]);
  check "hints subagents inactive"
    (Tui_sidebar.composer_hints
       (composer ~subagents_active:false
          ~subagent_all:[ ("s1", "A: t", "", false) ] ())
     = [ ("show active", "ctrl+a") ]);
  check "hints shell"
    (Tui_sidebar.composer_hints
       (composer ~tab:Tui_sidebar.Shell
          ~entries:[ (Tui_sidebar.Shell, [ "ls" ]) ] ())
     = [ ("output", "return"); ("kill", "ctrl+d") ]);
  check "hints shell empty"
    (Tui_sidebar.composer_hints (composer ~tab:Tui_sidebar.Shell ()) = []);
  check "hints jobs"
    (Tui_sidebar.composer_hints
       (composer ~tab:Tui_sidebar.Jobs
          ~entries:[ (Tui_sidebar.Jobs, [ "script" ]) ] ())
     = [ ("cancel", "ctrl+d") ]);
  check "hints terminals"
    (Tui_sidebar.composer_hints
       (composer ~tab:Tui_sidebar.Terminals
          ~entries:[ (Tui_sidebar.Terminals, [ "+ New terminal" ]) ] ())
     = []);
  check "tab label scripts"
    (Tui_sidebar.composer_tab_label Tui_sidebar.Jobs = "Scripts");
  check "tab label jobs mixed"
    (Tui_sidebar.composer_tab_label ~mixed:true Tui_sidebar.Jobs = "Jobs")

(* --- terminals-tab.tsx: selection may be undefined; up from
       undefined lands on the "+ New terminal" row, down on the
       first, both wrap through it, and select with no selection
       is a no-op. Other tabs close on up at the top. --- *)

let () =
  let terminals selected =
    let c =
      composer ~tab:Tui_sidebar.Terminals
        ~entries:[ (Tui_sidebar.Terminals, [ "t1"; "+ New terminal" ]) ]
        ()
    in
    { c with Tui_sidebar.selected }
  in
  let step c key = fst (Tui_sidebar.step_composer c key) in
  check "terminals up from none"
    ((step (terminals (-1)) Tui_sidebar.Up).Tui_sidebar.selected = 1);
  check "terminals down from none"
    ((step (terminals (-1)) Tui_sidebar.Down).Tui_sidebar.selected = 0);
  check "terminals up wraps"
    ((step (terminals 0) Tui_sidebar.Up).Tui_sidebar.selected = 1);
  check "terminals down wraps"
    ((step (terminals 1) Tui_sidebar.Down).Tui_sidebar.selected = 0);
  let c, action = Tui_sidebar.step_composer (terminals (-1)) Tui_sidebar.Return in
  check "terminals select none noop"
    (action = Tui_sidebar.Composer_continue && c.Tui_sidebar.open_);
  let shell =
    composer ~tab:Tui_sidebar.Shell
      ~entries:[ (Tui_sidebar.Shell, [ "ls" ]) ] ()
  in
  let c, action = Tui_sidebar.step_composer shell Tui_sidebar.Up in
  check "shell up at top closes"
    (action = Tui_sidebar.Close_composer && not c.Tui_sidebar.open_)

(* --- prompt/attachment.ts promptAttachmentLabel: only an
       identical image reuses its label; numbering is per kind
       past the highest existing [Kind N] (Number() of the
       digits, so 007 counts as 7); kind detection is
       case-sensitive except the file: video extension --- *)

let chip ?name ?description uri label : Tui_input.file_chip =
  {
    uri;
    name;
    description;
    path = None;
    server = None;
    label;
    start = 0;
    stop = 0;
  }

let () =
  let image = "data:image/png;base64,AAA" in
  let existing = [ chip ~name:"a.png" image "[Image 3]" ] in
  check "label image reuse"
    (Prompt_attach.label_for ~name:"a.png" existing image = Some "[Image 3]");
  check "label image other name counts on"
    (Prompt_attach.label_for ~name:"b.png" existing image = Some "[Image 4]");
  check "label pdf no reuse"
    (Prompt_attach.label_for
       [
         chip "data:application/pdf;base64,AAA" "[PDF 2]";
         chip image "[Image 9]";
       ]
       "data:application/pdf;base64,AAA"
     = Some "[PDF 3]");
  check "label leading zeros"
    (Prompt_attach.label_for [ chip image "[Image 007]" ] "data:image/png;base64,BBB"
     = Some "[Image 8]");
  check "label malformed ignored"
    (Prompt_attach.label_for [ chip image "[Image 7x]" ] "data:image/png;base64,BBB"
     = Some "[Image 1]");
  check "label video file uppercase ext"
    (Prompt_attach.label_for [] "file:///tmp/clip.MP4" = Some "[Video 1]");
  check "label video query unsupported"
    (Prompt_attach.label_for [] "file:///tmp/clip.mp4?x=1" = None);
  check "label pdf needs semicolon"
    (Prompt_attach.label_for [] "data:application/pdf" = None);
  check "label image case sensitive"
    (Prompt_attach.label_for [] "data:IMAGE/png;base64,AAA" = None)

(* --- prompt/directory-completion.ts directoryRecentValue and
       reference-completion.ts mentionSearchBase --- *)

let () =
  let recent = Tui_input.directory_recent_value in
  check "recent root home" (recent ~home:"/" "/src" = "~/src");
  check "recent dotdot name under home"
    (recent ~home:"/home/u" "/home/u/..foo" = "~/..foo");
  check "recent trailing slash" (recent ~home:"/home/u" "/home/u/src/" = "~/src");
  check "recent sibling prefix" (recent ~home:"/home/u" "/home/u2" = "/home/u2");
  check "recent home trailing slash" (recent ~home:"/home/u/" "/home/u" = "~");
  let base = Tui_input.mention_search_base in
  check "mention base hash alone" (base "#" = "#");
  check "mention base bare hash" (base "a#" = "a");
  check "mention base double hash" (base "a##" = "a#");
  check "mention base hash first" (base "#7" = "#7");
  check "mention base range" (base "a#7-9" = "a");
  check "mention base open range" (base "a#7-" = "a");
  check "mention base not range" (base "a#x" = "a#x")

(* --- prompt/content.ts normalizePromptContent: only a single
       trailing newline on single-line content is the editor's --- *)

let () =
  let normalize = Tui_input.normalize_editor_content in
  check "normalize crlf" (normalize "a\r\n" = "a");
  check "normalize lone newline" (normalize "\n" = "");
  check "normalize blank line kept" (normalize "a\n\n" = "a\n\n");
  check "normalize cr in body kept" (normalize "a\rb\n" = "a\rb\n");
  check "normalize multiline crlf kept" (normalize "a\r\nb\r\n" = "a\r\nb\r\n");
  check "normalize lone cr kept" (normalize "a\r" = "a\r")

(* --- component/prompt/local-attachment.ts
       normalizePastedFilepath / parsePastedFilepaths (non-win32):
       quote stripping, WSL drive mapping, backslash unescape
       stopping at a line terminator, file:// host rejection;
       the list form skips comment lines only for a file:// list,
       caps at 32 paths, and an open quote voids the list --- *)

let () =
  let normalize = Prompt_attach.normalize_filepath in
  check "path quotes stripped" (normalize "'/a/b'" = "/a/b");
  check "path wsl drive" (normalize "\"C:\\Users\\x\"" = "/mnt/c/Users/x");
  check "path wsl forward" (normalize "C:/a\\b" = "/mnt/c/a/b");
  check "path backslash space" (normalize "a\\ b" = "a b");
  check "path backslash newline kept" (normalize "a\\\nb" = "a\\\nb");
  check "path file url decoded" (normalize "file:///a%20b" = "/a b");
  check "path file url host kept as text"
    (normalize "file://host/a" = "file://host/a");
  let parse = Prompt_attach.parse_filepaths in
  check "paths quoted space" (parse "'a b' c" = [ "a b"; "c" ]);
  check "paths open quote" (parse "'a b" = []);
  check "paths comment in file list"
    (parse "# note\nfile:///a.png /b.png" = [ "/a.png"; "/b.png" ]);
  check "paths hash without file url" (parse "#a b" = [ "#a"; "b" ]);
  let many n =
    List.init n (fun i -> Printf.sprintf "f%d" i) |> String.concat " "
  in
  check "paths cap 32" (List.length (parse (many 32)) = 32);
  check "paths over cap" (parse (many 33) = [])

(* --- component/prompt/autocomplete.tsx matchedAlias: a search
       naming an alias shows that alias padded to the command
       display width; a search prefixing the display itself
       keeps the display --- *)

let () =
  let exit =
    Tui_input.completion_option ~kind:Tui_input.OCommand
      ~aliases:[ "quit"; "q" ] ~display:"/exit      " "exit"
  in
  let displays query =
    Tui_input.filter_options Tui_input.Command query [ exit ]
    |> List.map (fun (o : Tui_input.completion_option) -> o.display)
  in
  check "alias exact shown padded" (displays "quit" = [ "/quit      " ]);
  check "alias prefix shown padded" (displays "qu" = [ "/quit      " ]);
  check "display prefix kept" (displays "ex" = [ "/exit      " ])
