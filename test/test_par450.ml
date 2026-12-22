(* par450: composer/home parity vs opencode v2.6.6 (read as text
   only: component/prompt/index.tsx, component/prompt/
   autocomplete.tsx, prompt/directory-completion.ts,
   prompt/history.tsx, prompt/display.ts, prompt/parse.ts,
   prompt/attachment.ts, prompt/stash.tsx, routes/home.tsx,
   feature-plugins/home/footer.tsx, feature-plugins/prompt/
   footer.tsx + btw.tsx + goal.tsx, routes/session/composer/*
   (tabs/subagents/shell/jobs/terminals), component/prompt/
   metadata.tsx, editor.ts; cli-rs prompt/{shell,history,draft,
   submit,editor,external_editor,metadata}.rs, prompt/
   autocomplete/{mod,parts,reference,cd}.rs, plugins/
   {home_footer,prompt_footer}.rs, routes/home.rs).

   Gap fixed: every composer/home use of the home directory in
   the original reads paths.home (Global.Path.home:
   OPENCODE_TEST_HOME, else os.homedir() -- USERPROFILE /
   HOMEDRIVE+HOMEPATH on Windows, the passwd entry when $HOME
   is unset): session.cd ~ expansion (prompt/index.tsx), the
   /cd directory autocomplete and recent-directory values
   (autocomplete.tsx passes paths.home to
   directoryAutocomplete; directoryRecentValue(item, paths.home)),
   and the footer location label (abbreviateHome(dir,
   paths.home)). ococ read $HOME alone at those sites, so on
   Windows (where $HOME is usually unset) /cd ~, ~/ completion,
   recent values and the location label all resolved against
   the wrong directory, and OPENCODE_TEST_HOME was ignored.
   Now they read Platform.Paths.current().home, as do the
   session.move resolution behind /cd (cli move_session_to,
   server session_move) and the sidebar directory label.

   Already matching, rescanned: mention/slash triggers and JS
   whitespace set; parseFileLineRange / parseSlashHead (incl.
   UTF-16 end); prompt traits; home footer thresholds/counts;
   prompt footer layout shedding and shell hint; metadata row
   layout/truncation; attachment labels; directory completion
   search/matches/recents (symlink dirs excluded, localeCompare
   order); autocomplete options/select/complete/hide/destructive
   and frecency visits; history move/draft restore, append/
   remove restored, clear retention; submit/queue/exit-word and
   argument-slash ordering; shell-mode keys; paste folding and
   attachment resolution; history/stash parsing and caps;
   composer tabs order/busy tab/selection/hints, subagent/shell/
   jobs/terminals rows; home placeholders; /btw and goal footer
   labels/dialog actions; external editor normalize/realign.

   Leftovers: the editor-context subsystem (known gap, too
   large for this line); $HOME-only reads outside composer/home
   (tool file access, MCP config expansion, go-upsell store)
   were not touched here. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par450: " ^ name)

let () =
  let home = Filename.temp_file "par450-home" "" in
  Sys.remove home;
  Unix.mkdir home 0o755;
  Unix.mkdir (Filename.concat home "proj") 0o755;
  let other = Filename.temp_file "par450-other" "" in
  Sys.remove other;
  Unix.mkdir other 0o755;
  Unix.mkdir (Filename.concat other "elsewhere") 0o755;
  let saved_home = Sys.getenv_opt "HOME" in
  let saved_test_home = Sys.getenv_opt "OPENCODE_TEST_HOME" in
  (* $HOME points elsewhere; paths.home is OPENCODE_TEST_HOME *)
  Unix.putenv "HOME" other;
  Unix.putenv "OPENCODE_TEST_HOME" home;
  check "paths.home is the test home"
    ((Platform.Paths.current ()).Platform.Paths.home = home);
  let candidates =
    {
      Tui_input.no_candidates with
      directory_root = other;
      directory_recents = [ Filename.concat home "proj"; home; other ];
    }
  in
  let values query =
    let options, failed = Tui_input.directory_options candidates query in
    check "directory search did not fail" (not failed);
    List.map (fun (o : Tui_input.completion_option) -> o.value) options
  in
  check "~/ completion lists paths.home, not $HOME"
    (values "~/" = [ "~/"; "~/proj/" ]);
  check "~ completion exact row plus paths.home subdirs"
    (values "~" = [ "~"; "~/proj/" ]);
  check "~/p leaf matches under paths.home" (values "~/p" = [ "~/proj/" ]);
  let recents =
    List.map
      (fun (o : Tui_input.completion_option) -> o.value)
      (Tui_input.directory_recent_options candidates)
  in
  check "recent values abbreviate against paths.home"
    (recents = [ "~/proj"; "~"; other ]);
  check "footer location label abbreviates against paths.home"
    (Tui.footer_location_label (Filename.concat home "proj") = "~/proj");
  check "footer location label leaves $HOME-only dir alone"
    (Tui.footer_location_label (Filename.concat other "elsewhere")
    = Filename.concat other "elsewhere");
  (* restore the environment for anything sharing the process *)
  (match saved_home with
   | Some value -> Unix.putenv "HOME" value
   | None -> Unix.putenv "HOME" home);
  (match saved_test_home with
   | Some value -> Unix.putenv "OPENCODE_TEST_HOME" value
   | None -> Unix.putenv "OPENCODE_TEST_HOME" home);
  print_endline "par450 ok"
