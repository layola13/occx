(* par293: terminal pane / diff / review rescan vs opencode
   v2.6.6 (feature-plugins/system/diff-viewer*.tsx,
   component/terminal-pane.tsx + session-frame.tsx,
   routes/session/composer/terminals-tab.tsx,
   plugin/vcs/git.ts base/diff).

   Gaps fixed:
   - the diffs plugin id is opencode.diffs (the singular
     spelling still disables it for old configs).
   - right-pane priority: sidebar toggle shows the sidebar over
     a terminal/diff/plugin pane instead of hiding it;
     terminal.close does nothing while another pane is shown.
   - file tree rows are rails + marker + truncated name +
     status char, with a help footer and a scroll window that
     follows the selection; header/footer/tree mouse targets
     and wheel routing match the scrollboxes.
   - single-patch enter/exit/next/previous select+reveal, and
     leaving single-patch scrolls to the shown file.
   - the diff help dialog scrolls and takes the leader too.
   - the composer Terminals tab is registered with live
     entries + "+ New terminal"; terminal.select opens it,
     preselecting the visible terminal or nothing.
   - review base is vcs.base() (reflog creation branch, else
     default branch on HEAD); no base is the choose-a-base
     error, a reported/selected base that cannot merge-base is
     the reopen error, no HEAD tracks the working tree, and
     diff rows sort by file. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par293: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let make_state ?(width = 160) ?(height = 40) ?(home = false) () =
  let session =
    if home then Session.create_new ()
    else Session.create_new ~title:"Fix the parser" ()
  in
  if not home then Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"big-pickle" ~provider:"opencode"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width ~height tui

let lines_text state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state
  |> String.concat "\n"

let step state event = Tui_app.step_term_event state event
let key c = `Key (`ASCII c, [])
let enter = `Key (`ASCII 'M', [ `Ctrl ])
let escape = `Key (`Escape, [])
let click x y state =
  let state, _ = step state (`Mouse (`Press `Left, (x, y), [])) in
  fst (step state (`Mouse (`Release, (x, y), [])))

let diff_file ?(status = "modified") file patch : Tui_feature.diff_file =
  { file; patch; additions = 1; deletions = 1; status }

let with_diff ?home ?height ?(source = "working") ?detail ?base
    ?(diff_files =
      [
        diff_file "src/a.ml" "@@ -1 +1 @@\n-old\n+new\n";
        diff_file "src/b.ml" "@@ -1 +1 @@\n-x\n+y\n";
      ]) () =
  let state = make_state ?home ?height () in
  let state =
    Tui_app.set_screens state
      {
        Tui_screens.default_data with
        diff_files;
        diff_source = source;
        diff_source_detail = detail;
        diff_base = base;
      }
  in
  fst (Tui_app.dispatch_command state "diff.open")

let () =
  (* --- plugin id --- *)
  check "builtin id is opencode.diffs"
    (List.mem "opencode.diffs" Tui_feature.builtin_tui_plugins
     && not (List.mem "opencode.diff" Tui_feature.builtin_tui_plugins));
  let state = { (make_state ()) with Tui_app.plugin_disabled = [ "opencode.diffs" ] } in
  let state, _ = Tui_app.dispatch_command state "diff.open" in
  check "disabled diffs plugin does not open" (state.Tui_app.panel = None);
  let state = { (make_state ()) with Tui_app.plugin_disabled = [ "opencode.diff" ] } in
  let state, _ = Tui_app.dispatch_command state "diff.open" in
  check "legacy singular id still disables" (state.Tui_app.panel = None);

  (* --- right-pane priority --- *)
  let state = make_state () in
  let state =
    Tui_app.open_terminal_pane state ~title:"Terminal" ~cols:80 ~rows:40
  in
  let state, _ = Tui_app.dispatch_command state "session.sidebar.toggle" in
  check "sidebar toggle over terminal shows sidebar"
    (state.Tui_app.sidebar.Tui_sidebar.open_
     && not state.Tui_app.terminal_active);
  let state = with_diff () in
  let state, _ = Tui_app.dispatch_command state "terminal.close" in
  check "terminal.close leaves the diff panel"
    (match state.Tui_app.panel with
     | Some (Tui_app.Diff, _) -> true
     | _ -> false);
  let state, _ = Tui_app.dispatch_command state "session.sidebar.toggle" in
  check "sidebar toggle over diff shows sidebar"
    (state.Tui_app.sidebar.Tui_sidebar.open_
     && state.Tui_app.panel = None);

  (* --- file tree rows --- *)
  let files =
    [
      diff_file "src/a.ml" "@@ -1 +1 @@\n-old\n+new\n";
      diff_file ~status:"added" "src/b.ml" "@@ -0,0 +1 @@\n+new\n";
      diff_file ~status:"deleted" "lib/c.ml" "@@ -1 +0,0 @@\n-old\n";
    ]
  in
  let state = with_diff ~home:true ~height:20 ~diff_files:files () in
  let state = { state with Tui_app.diff_reviewed = [ "src/b.ml" ] } in
  let text = lines_text state in
  check "tree directory row" (contains text "▾ src");
  check "tree file row rails marker status"
    (contains text "│ ≡ a.ml" && contains text "M  ");
  check "tree reviewed row check" (contains text "│ ≡ b.ml" && contains text "✓  ");
  check "tree deleted status" (contains text "D  ");
  check "tree help footer" (contains text "? help");
  check "tree has no counts" (not (contains text "a.ml +1"));
  (* truncation helpers *)
  check "truncate directory chain"
    (Tui_feature.truncate_directory_chain "alpha/beta/gamma/delta" 12
     = "…/gamma/delta" || Tui_feature.truncate_directory_chain "alpha/beta/gamma/delta" 12 = "…/delta");
  check "truncate file path keeps basename"
    (contains
       (Tui_feature.truncate_file_path "src/very/long/path/component.tsx" 18)
       "component.tsx");
  check "truncate basename keeps extension"
    (Tui_feature.truncate_file_path "a-very-long-name.tsx" 10 = "a-very….tsx"
     || contains (Tui_feature.truncate_file_path "a-very-long-name.tsx" 10) ".tsx");
  (* tree window follows selection *)
  let many =
    List.init 30 (fun i ->
        diff_file
          (Printf.sprintf "src/f%02d.ml" i)
          "@@ -1 +1 @@\n-old\n+new\n")
  in
  let state = with_diff ~home:true ~height:12 ~diff_files:many () in
  let state =
    List.fold_left
      (fun state _ -> fst (step state (key 'n')))
      state (List.init 29 (fun i -> i))
  in
  let text = lines_text state in
  check "tree window shows selected last file" (contains text "f29.ml");
  check "tree window scrolled past first file"
    (not (contains text "≡ f00.ml"));

  (* --- tree/header/footer mouse --- *)
  let state = with_diff ~home:true ~height:20 ~diff_files:files () in
  (* tree pane: top edge row 0, source header row 1, help
     footer three rows above the bottom edge *)
  let clicked = click 5 1 state in
  check "tree header source click opens source dialog"
    (match clicked.Tui_app.dialog with
     | Some (Tui_app.Diff_source, _) -> true
     | _ -> false);
  let clicked = click 5 17 state in
  check "tree help footer click opens help" clicked.Tui_app.diff_help;
  let wheeled, _ =
    step state (`Mouse (`Press (`Scroll `Down), (5, 5), []))
  in
  check "wheel over tree scrolls tree not patches"
    (wheeled.Tui_app.diff_scroll = 0);
  let wheeled, _ =
    step state (`Mouse (`Press (`Scroll `Down), (80, 0), []))
  in
  check "wheel over header does not scroll patches"
    (wheeled.Tui_app.diff_scroll = 0);
  let menu_state = { state with Tui_app.diff_menu = Some (0, 90, 4) } in
  let wheeled, _ =
    step menu_state (`Mouse (`Press (`Scroll `Down), (80, 5), []))
  in
  check "wheel does not dismiss file menu"
    (wheeled.Tui_app.diff_menu <> None);
  (* compact footer clicks: docked focus prompt, help see all *)
  let state = with_diff ~height:20 () in
  check "docked diff is compact" (contains (lines_text state) "focus prompt");
  let clicked = click 150 19 state in
  check "compact footer help click opens help" clicked.Tui_app.diff_help;
  let state = { state with Tui_app.diff_focused = true } in
  let clicked = click 85 19 state in
  check "compact footer left focuses prompt"
    (not clicked.Tui_app.diff_focused);

  (* --- single-patch transitions --- *)
  let long_patch =
    "@@ -1,30 +1,30 @@\n"
    ^ String.concat ""
        (List.init 30 (fun i -> Printf.sprintf " line %d\n" i))
  in
  let state =
    with_diff ~home:true ~height:20
      ~diff_files:
        [ diff_file "src/a.ml" long_patch; diff_file "src/b.ml" long_patch ]
      ()
  in
  let state, _ = step state (key 's') in
  check "enter single selects current"
    (state.Tui_app.diff_single && state.Tui_app.diff_selected = Some 0);
  let state, _ = step state (key 'n') in
  check "single next file"
    (state.Tui_app.diff_selected = Some 1 && state.Tui_app.diff_scroll = 0);
  let state, _ = step state (key 's') in
  check "leave single scrolls to shown file"
    ((not state.Tui_app.diff_single)
     && state.Tui_app.diff_selected = Some 1
     && state.Tui_app.diff_scroll > 0);

  (* --- help dialog scroll + leader --- *)
  let state = with_diff ~home:true ~height:10 () in
  let state, _ = step state (key '?') in
  let state, _ = step state (key 'j') in
  check "help scrolls down" (state.Tui_app.diff_help_scroll = 1);
  let state, _ = step state (key 'k') in
  check "help scrolls up" (state.Tui_app.diff_help_scroll = 0);
  let state, _ = step state (`Key (`ASCII 'x', [ `Ctrl ])) in
  let state, _ = step state (key 'q') in
  check "leader does not escape help dialog" state.Tui_app.diff_help;
  let state, _ = step state escape in
  check "esc closes help" (not state.Tui_app.diff_help);

  (* --- composer terminals tab --- *)
  let entries = [ ("pty_1", "bash"); ("pty_2", "vim") ] in
  let state = make_state () in
  let state = Tui_app.set_terminal_entries state entries in
  let state =
    Tui_app.open_terminal_pane ~id:"pty_2" state ~title:"vim" ~cols:80
      ~rows:40
  in
  let state = Tui_app.set_terminal_entries state entries in
  let state, _ = Tui_app.dispatch_command state "terminal.select" in
  check "terminal.select opens composer terminals"
    (state.Tui_app.composer.Tui_sidebar.open_
     && state.Tui_app.composer.Tui_sidebar.active_tab
        = Tui_sidebar.Terminals
     && state.Tui_app.composer.Tui_sidebar.selected = 1
     && state.Tui_app.panel = None);
  let text = lines_text state in
  check "terminals tab rows"
    (contains text "Terminals" && contains text "bash"
     && contains text "+ New terminal");
  let state, action = step state enter in
  check "select terminal closes composer and selects"
    ((not state.Tui_app.composer.Tui_sidebar.open_)
     && action = Tui_app.Command "session.terminal:pty_2");
  (* switching tabs into Terminals preselects *)
  let state = make_state () in
  let state = Tui_app.set_terminal_entries state entries in
  let state, _ = Tui_app.dispatch_command state "session.child.first" in
  let right = `Key (`Arrow `Right, []) in
  let state, _ = step state right in
  let state, _ = step state right in
  check "tab switch lands on terminals with no selection"
    (state.Tui_app.composer.Tui_sidebar.active_tab = Tui_sidebar.Terminals
     && state.Tui_app.composer.Tui_sidebar.selected = -1);
  let state, action = step state enter in
  check "enter with no selection is a no-op" (action = Tui_app.Continue);
  let state, _ = step state (`Key (`Arrow `Down, [])) in
  check "down from none selects first"
    (state.Tui_app.composer.Tui_sidebar.selected = 0);

  (* --- review base resolution on real repos --- *)
  let repo setup =
    let dir = Filename.temp_file "par293" "" in
    Sys.remove dir;
    Unix.mkdir dir 0o755;
    let sh cmd =
      ignore
        (Sys.command
           (Printf.sprintf "cd %s && %s" (Filename.quote dir) cmd))
    in
    sh "git init -q -b main && git config user.email t@t && git config user.name t";
    setup dir sh;
    dir
  in
  let write dir name body =
    let oc = open_out (Filename.concat dir name) in
    output_string oc body;
    close_out oc
  in
  let cleanup dir =
    ignore (Sys.command ("rm -rf " ^ Filename.quote dir))
  in
  (* on the default branch: base is main *)
  let dir =
    repo (fun dir sh ->
        write dir "a.txt" "one\n";
        sh "git add . && git commit -qm base";
        write dir "a.txt" "two\n")
  in
  let files, detail =
    Tui_data.diff_files_of_source ~directory:dir ~mode:"branch" ()
  in
  check "default branch base" (detail = Some "vs main" && List.length files = 1);
  let files, detail =
    Tui_data.diff_files_of_source ~directory:dir ~mode:"committed" ()
  in
  check "default branch committed empty"
    (detail = Some "vs main" && files = []);
  cleanup dir;
  (* feature created from main: reflog base *)
  let dir =
    repo (fun dir sh ->
        write dir "a.txt" "one\n";
        sh "git add . && git commit -qm base && git checkout -qb feature main";
        write dir "a.txt" "two\n";
        sh "git commit -qam change")
  in
  let _, detail =
    Tui_data.diff_files_of_source ~directory:dir ~mode:"branch" ()
  in
  check "reflog creation base" (detail = Some "vs main");
  cleanup dir;
  (* feature created from HEAD: no base, choose one *)
  let dir =
    repo (fun dir sh ->
        write dir "a.txt" "one\n";
        sh "git add . && git commit -qm base && git checkout -qb feature";
        write dir "a.txt" "two\n";
        sh "git commit -qam change")
  in
  let files, detail =
    Tui_data.diff_files_of_source ~directory:dir ~mode:"branch" ()
  in
  check "created-from-HEAD has no base"
    (files = [] && detail = Some "Base or diff unavailable");
  check "no base body asks to choose"
    (Tui_feature.diff_body_state ~loading:false ~mode:"branch" ~detail
       ~file_count:0
     = Tui_feature.Diff_error
         "Could not load diff. Choose a base branch from Diff source, or select Uncommitted.");
  (* selected missing base: reported, body says reopen *)
  let files, detail =
    Tui_data.diff_files_of_source ~directory:dir ~mode:"branch"
      ~base:"missing" ()
  in
  check "missing selected base is a load error" (files = []);
  check "missing base detail displays unavailable"
    (match detail with
     | Some detail ->
         Tui_feature.diff_detail_display detail
         = "Base or diff unavailable"
         && Tui_feature.diff_detail_reported detail
            = Some ("missing", "missing")
     | None -> false);
  check "missing base body says reopen"
    (Tui_feature.diff_body_state ~loading:false ~mode:"branch" ~detail
       ~file_count:0
     = Tui_feature.Diff_error
         "Could not load diff. Reopen the diff viewer to try again.");
  cleanup dir;
  (* detached HEAD: no base *)
  let dir =
    repo (fun dir sh ->
        write dir "a.txt" "one\n";
        sh "git add . && git commit -qm base && git checkout -q --detach HEAD";
        write dir "a.txt" "two\n")
  in
  let _, detail =
    Tui_data.diff_files_of_source ~directory:dir ~mode:"branch" ()
  in
  check "detached HEAD has no base"
    (detail = Some "Base or diff unavailable");
  cleanup dir;
  (* no HEAD: working/branch track, committed unavailable, sorted *)
  let dir =
    repo (fun dir sh ->
        write dir "zzz.txt" "z\n";
        sh "git add zzz.txt";
        write dir "aaa.txt" "a\n")
  in
  let files, detail =
    Tui_data.diff_files_of_source ~directory:dir ~mode:"working" ()
  in
  check "no-HEAD working tracks sorted"
    (detail = Some "vs HEAD"
     && List.map (fun (f : Tui_feature.diff_file) -> f.file) files
        = [ "aaa.txt"; "zzz.txt" ]);
  let files, detail =
    Tui_data.diff_files_of_source ~directory:dir ~mode:"branch" ()
  in
  check "no-HEAD branch tracks, base not reported"
    (detail = Some "Base not reported" && List.length files = 2);
  let files, detail =
    Tui_data.diff_files_of_source ~directory:dir ~mode:"committed" ()
  in
  check "no-HEAD committed unavailable"
    (detail = Some "Base not reported" && files = []);
  cleanup dir;
  (* untracked sorts among tracked in working *)
  let dir =
    repo (fun dir sh ->
        write dir "zzz.txt" "one\n";
        sh "git add . && git commit -qm base";
        write dir "zzz.txt" "two\n";
        write dir "aaa.txt" "a\n")
  in
  let files, _ =
    Tui_data.diff_files_of_source ~directory:dir ~mode:"working" ()
  in
  check "working rows sort by file"
    (List.map (fun (f : Tui_feature.diff_file) -> f.file) files
     = [ "aaa.txt"; "zzz.txt" ]);
  cleanup dir;

  (* --- foreground process label --- *)
  let dir = Filename.temp_file "par293pty" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let registry = Pty.make_registry ~directory:dir () in
  (match
     Pty.create registry
       {
         Pty.command = Some "/bin/sh";
         args = [ "-c"; "exec sleep 5" ];
         cwd = Some dir;
         title = Some "Terminal";
         env = [];
       }
   with
   | Ok info ->
       Unix.sleepf 0.3;
       check "foreground process is sleep"
         (Pty.foreground_process_of registry info.Pty.id = Some "sleep")
   | Error message -> failwith ("pty create: " ^ message));
  Pty.shutdown registry;
  cleanup dir;
  print_endline "test_par293 ok"
