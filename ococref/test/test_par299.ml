(* par299: terminal pane / diff / review rescan vs opencode
   v2.6.6.

   Gaps fixed:
   - turn diff is the real session.diff snapshot diff
     (SessionDiff.turn, context 12), not "files edit tools
     touched, diffed against HEAD": a file changed by a shell
     command in the turn shows, a file changed before the turn
     does not, steered prompts belong to the same turn, and a
     still-running step compares against the working copy.
   - the built-in TUI plugin table is the original's full
     registration list (home.footer, prompt.footer, btw,
     sidebar.context/limit/mcp/todo/footer, notifications,
     plugins, stats, merman, latex, diffs), not the invented
     home/session/system trio; the old opencode.home /
     opencode.diff spellings still toggle their plugin.
   - deactivating home.footer / prompt.footer / sidebar.* /
     notifications actually unmounts those surfaces, and the
     update notification (a host feature, not a plugin) is no
     longer hidden by disabling a plugin. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par299: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let sh command =
  match Unix.system command with
  | Unix.WEXITED 0 -> ()
  | _ -> failwith ("command failed: " ^ command)

let write path content =
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc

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

let () =
  (* --- built-in TUI plugin table --- *)
  check "builtin table is the original registration order"
    (Tui_feature.builtin_tui_plugins
     = [
         "opencode.home.footer";
         "opencode.prompt.footer";
         "opencode.btw";
         "opencode.sidebar.context";
         "opencode.sidebar.limit";
         "opencode.sidebar.mcp";
         "opencode.sidebar.todo";
         "opencode.sidebar.footer";
         "opencode.notifications";
         "opencode.plugins";
         "opencode.stats";
         "opencode.merman";
         "opencode.latex";
         "opencode.diffs";
       ]);
  let entries =
    Tui_feature.builtin_plugin_entries
      ~active:Tui_feature.builtin_tui_plugins
  in
  check "manager excluded from its own list"
    (not
       (List.exists
          (fun (e : Tui_feature.plugin_entry) ->
            e.id = Some "opencode.plugins")
          entries));
  check "every other builtin listed internal"
    (List.length entries = 13
     && List.for_all
          (fun (e : Tui_feature.plugin_entry) -> e.internal)
          entries);
  (* legacy spellings still toggle *)
  check "legacy -opencode.home disables home.footer"
    (not
       (Plugin.tui_enabled_of_targets [ "-opencode.home" ]
          "opencode.home.footer"));
  check "legacy -opencode.diff disables diffs"
    (not
       (Plugin.tui_enabled_of_targets [ "-opencode.diff" ] "opencode.diffs"));
  check "later add re-enables over legacy disable"
    (Plugin.tui_enabled_of_targets
       [ "-opencode.home"; "opencode.home.footer" ]
       "opencode.home.footer");
  check "wildcard still works"
    (not
       (Plugin.tui_enabled_of_targets [ "-opencode.sidebar.*" ]
          "opencode.sidebar.todo"));

  (* --- home.footer / prompt.footer deactivation --- *)
  let home_state () =
    let state = make_state ~home:true () in
    Tui_app.set_mcp_servers state
      [
        {
          Tui_dialogs.name = "srv";
          status = "connected";
          error = None;
          integration_id = None;
        };
      ]
  in
  check "home footer shows MCP row"
    (contains (lines_text (home_state ())) "1 MCP");
  let state =
    {
      (home_state ()) with
      Tui_app.plugin_disabled = [ "opencode.home.footer" ];
    }
  in
  check "disabled home.footer hides MCP row"
    (not (contains (lines_text state) "1 MCP"));
  let state =
    { (home_state ()) with Tui_app.plugin_disabled = [ "opencode.home" ] }
  in
  check "legacy home id hides footer too"
    (not (contains (lines_text state) "1 MCP"));
  (* prompt footer: the hints row under the prompt *)
  let footer_text state = lines_text state in
  check "prompt footer present by default"
    (contains (footer_text (make_state ())) "commands");
  let state =
    {
      (make_state ()) with
      Tui_app.plugin_disabled = [ "opencode.prompt.footer" ];
    }
  in
  check "disabled prompt.footer hides hints row"
    (not (contains (footer_text state) "commands"));

  (* --- sidebar sections --- *)
  let sidebar =
    Tui_sidebar.create_sidebar ~visible:true ~title:"Fix the parser"
      ~tokens:1200 ~percent:3 ~cost:0.5
      ~mcp:
        [
          {
            Tui_sidebar.name = "srv";
            status = Tui_sidebar.Connected;
          };
        ]
      ~todos:
        [
          {
            Tui_sidebar.content = "write tests";
            status = Tui_sidebar.Pending;
          };
        ]
      ~directory:"/tmp/proj" ()
  in
  let render sidebar =
    Tui_sidebar.render_sidebar ~color:false ~width:42 ~height:40 sidebar
    |> String.concat "\n"
  in
  let text = render sidebar in
  check "sidebar sections present"
    (contains text "Context" && contains text "MCP"
     && contains text "Todo" && contains text "/tmp/proj");
  let text =
    render
      {
        sidebar with
        Tui_sidebar.disabled_sections =
          [ "opencode.sidebar.context"; "opencode.sidebar.todo" ];
      }
  in
  check "disabled sidebar sections gone, neighbours stay"
    ((not (contains text "Context"))
     && (not (contains text "write tests"))
     && contains text "MCP" && contains text "/tmp/proj");
  let text =
    render
      {
        sidebar with
        Tui_sidebar.disabled_sections = [ "opencode.sidebar.footer" ];
      }
  in
  check "disabled sidebar.footer hides directory"
    (not (contains text "/tmp/proj"));

  (* --- turn diff: real snapshot diff --- *)
  let tmp =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par299-%d" (Unix.getpid ()))
  in
  sh ("rm -rf " ^ Filename.quote tmp);
  Unix.mkdir tmp 0o755;
  let repo = Filename.concat tmp "repo" in
  Unix.mkdir repo 0o755;
  sh (Printf.sprintf "git init -q %s" (Filename.quote repo));
  sh
    (Printf.sprintf
       "git -C %s config user.email a@b.c && git -C %s config user.name t"
       (Filename.quote repo) (Filename.quote repo));
  write (Filename.concat repo "a.txt") "one\n";
  write (Filename.concat repo "b.txt") "bee\n";
  sh
    (Printf.sprintf "git -C %s add . && git -C %s commit -qm init"
       (Filename.quote repo) (Filename.quote repo));
  let data = Filename.concat tmp "data" in
  Unix.mkdir data 0o755;
  let snapshot =
    Snapshot.create ~directory:repo ~project_directory:repo ~data
      ~project_id:"proj" ~vcs_git:true ()
  in
  (* b.txt changes BEFORE the turn starts *)
  write (Filename.concat repo "b.txt") "changed before\n";
  let start = Option.get (Snapshot.capture snapshot) in
  (* the turn changes a.txt (say via shell, no edit tool) and
     adds c.txt; b.txt is untouched during the turn *)
  write (Filename.concat repo "a.txt") "two\n";
  write (Filename.concat repo "c.txt") "see\n";
  let end_ = Option.get (Snapshot.capture snapshot) in
  let assistant ?snapshot ?time_completed () =
    Message.assistant ?snapshot ?time_completed ~agent:"build"
      ~model:{ Message.id = "big-pickle"; providerID = "opencode"; variant = None }
      [ Message.Text { text = "done"; native = None } ]
  in
  let snap start end_ : Message.assistant_snapshot =
    { start = Some start; end_ = Some end_; files = None }
  in
  let history =
    [
      Message.user "first";
      assistant ~snapshot:(snap start end_) ~time_completed:1L ();
      Message.idle "succeeded";
    ]
  in
  let files, detail =
    Tui_data.turn_diff_files ~history ~active:false
      ~snapshot:(Some snapshot) ()
  in
  check "turn detail none" (detail = None);
  check "turn shows a.txt and c.txt, not pre-turn b.txt"
    (List.map (fun (f : Tui_feature.diff_file) -> f.file) files
     = [ "a.txt"; "c.txt" ]);
  check "turn patch is the snapshot patch"
    (contains (List.hd files).patch "+two");
  check "added status"
    ((List.nth files 1).status = "added");
  (* steered prompt belongs to the same turn: the anchor is the
     latest user message, the range still opens at the first
     prompt after the previous idle marker *)
  let history =
    [
      Message.user "first";
      assistant ~snapshot:(snap start end_) ~time_completed:1L ();
      Message.user "steered";
      assistant ~snapshot:(snap end_ end_) ~time_completed:2L ();
      Message.idle "succeeded";
    ]
  in
  let files, _ =
    Tui_data.turn_diff_files ~history ~active:false
      ~snapshot:(Some snapshot) ()
  in
  check "steered turn still diffs from turn start"
    (List.map (fun (f : Tui_feature.diff_file) -> f.file) files
     = [ "a.txt"; "c.txt" ]);
  (* a later turn does not re-report the earlier one *)
  let history =
    history
    @ [
        Message.user "second turn";
        assistant ~snapshot:(snap end_ end_) ~time_completed:3L ();
        Message.idle "succeeded";
      ]
  in
  let files, _ =
    Tui_data.turn_diff_files ~history ~active:false
      ~snapshot:(Some snapshot) ()
  in
  check "latest turn only" (files = []);
  (* still running: compares against the working copy *)
  write (Filename.concat repo "a.txt") "three\n";
  let history =
    [
      Message.user "go";
      assistant
        ~snapshot:{ Message.start = Some end_; end_ = None; files = None }
        ();
    ]
  in
  let files, _ =
    Tui_data.turn_diff_files ~history ~active:true
      ~snapshot:(Some snapshot) ()
  in
  check "running turn diffs working copy"
    (List.map (fun (f : Tui_feature.diff_file) -> f.file) files
     = [ "a.txt" ]
     && contains (List.hd files).patch "+three");
  let files, _ =
    Tui_data.turn_diff_files ~history ~active:false
      ~snapshot:(Some snapshot) ()
  in
  check "inactive unfinished turn has no end snapshot" (files = []);
  (* no snapshots recorded: empty, not an error *)
  let files, detail =
    Tui_data.turn_diff_files
      ~history:[ Message.user "hi"; assistant ~time_completed:1L () ]
      ~active:false ~snapshot:(Some snapshot) ()
  in
  check "no snapshots is empty ready" (files = [] && detail = None);
  sh ("rm -rf " ^ Filename.quote tmp);
  print_endline "test_par299 ok"
