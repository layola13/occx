(* par298: automations dialog body + Working directory menu +
   home pendingDirectory label vs upstream v2.6.6
   (cli-rs dialogs/automations/{mod,format}.rs,
   dialogs/working_directory.rs, TS prompt/index.tsx
   pendingDirectory; text only).

   Landed: list dialog (columns/tones/order kept across
   refetch/footer actions new-secondary + pause-resume/run/
   delete, ctrl+a draft, space typing-key rule, delete arm,
   refused row, empty/loading/disabled/error states, size by
   terminal width), detail (facts, prompt/code/shell/output
   previews, f/v/o + ctrl+r/space/ctrl+d, esc back on the row,
   v = execute show_given with back), working directory menu
   (copy/reveal/workspaces, selection guard), home /cd pending
   label + footer/sidebar location hover and click.

   Known approximations: order name compare is lowercase_ascii
   (original locale_compare); detail code preview has no syntax
   highlighting; pending label paints one frame before the
   synchronous cd settles (original waits async); copy always
   succeeds via OSC 52 so the failure toast is unreachable in
   practice; automations store is the in-process collection
   (db attach is serve-only, pre-existing). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par298: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

module A = Tui_automations

let zone = A.Fixed 0
(* 2026-12-22 12:00 UTC *)
let now = 1797940800000.

let row_of text =
  match Json.parse text with
  | Ok json -> A.row_of_json json
  | Error _ -> failwith "bad json"

let cron_row =
  row_of
    {|{"id":"aut_1","name":"Morning brief","directory":"/proj",
       "trigger":{"type":"cron","cron":"0 9 * * 1-5"},"tz":"UTC",
       "action":{"type":"prompt","prompt":"Summarize yesterday",
                 "to":{"subagent":"general"}},
       "status":"active","nextDueAt":1798016400000,"runCount":3,
       "lastRunAt":1797939000000,"lastOutcome":"fired",
       "lastOutput":"Started subagent ses_abc\nDone."}|}

let failed_row =
  row_of
    {|{"id":"aut_2","name":"Nightly build","directory":"/proj",
       "trigger":{"type":"every","every":"6 hours"},"tz":"UTC",
       "action":{"type":"shell","command":"make all"},
       "status":"active","nextDueAt":1797944400000,"runCount":312,
       "lastRunAt":1797940620000,"lastOutcome":"failed",
       "lastOutput":"error: boom"}|}

let paused_row =
  row_of
    {|{"id":"aut_3","name":"Paused one","directory":"/proj",
       "trigger":{"type":"at","at":"2026-12-25T10:00:00Z"},"tz":"UTC",
       "action":{"type":"code","code":"return 1","args":{"x":1}},
       "status":"paused","runCount":0}|}

let () =
  (* --- format: schedule / cron words / relative / last / next --- *)
  check "cron schedule words"
    (A.schedule cron_row zone = "Weekdays at 9:00 AM");
  check "every schedule" (A.schedule failed_row zone = "Every 6 hours");
  check "at schedule"
    (A.schedule paused_row zone = "Once, Dec 25, 10:00 AM");
  check "cron monthly no plain form" (A.cron_words "0 9 * 6 *" = None);
  check "cron daily" (match A.cron_words "30 8 * * *" with
     | Some words -> List.mem "Every day at 8:30 AM" words
     | None -> false);
  check "relative ago" (A.relative (now -. 180000.) now zone = "3m ago");
  check "relative in" (A.relative (now +. 3600000.) now zone = "in 1h");
  check "last failed"
    (A.last_run failed_row now zone = Some ("failed 3m ago", A.Error));
  check "last fired plain"
    (match A.last_run cron_row now zone with
     | Some (_, A.Plain) -> true
     | _ -> false);
  check "next paused" (A.next_run paused_row now zone = "paused");
  check "last line failed"
    (fst (A.last_line failed_row now zone)
     = "Failed 3m ago, on run 312");
  check "last line never" (fst (A.last_line paused_row now zone) = "Not run yet");
  check "offered active"
    (let o = A.offered cron_row in
     o.pause && o.run && o.delete && not o.resume);
  check "offered paused"
    (let o = A.offered paused_row in
     o.resume && not o.run && not o.pause);
  check "run session from output" (A.run_session cron_row = Some "ses_abc");
  check "fix prompt"
    (contains (A.fix_prompt failed_row)
       "Fix the failing automation \xe2\x80\x9cNightly build\xe2\x80\x9d (aut_2).");
  check "output strips delivery line"
    (A.output_text cron_row = Some "Done.");

  (* --- order: failed first, then active by next, paused last --- *)
  let sorted =
    List.sort A.order_compare [ paused_row; cron_row; failed_row ]
    |> List.map (fun (row : A.row) -> row.id)
  in
  check "order" (sorted = [ "aut_2"; "aut_1"; "aut_3" ]);

  (* --- cells: wide/middle/narrow columns --- *)
  let wide = A.cells cron_row 100 now zone in
  check "wide middle columns" (List.length wide.middle = 2);
  check "wide right next" (wide.right <> None);
  let middle = A.cells cron_row 60 now zone in
  check "middle one column" (List.length middle.middle = 1);
  let narrow = A.cells failed_row 40 now zone in
  check "narrow failure wins right cell"
    (match narrow.right with
     | Some (text, A.Error) -> contains text "failed"
     | _ -> false);
  let narrow_ok = A.cells cron_row 40 now zone in
  check "narrow ok shows next"
    (match narrow_ok.right with
     | Some (_, A.Plain) -> true
     | _ -> false);

  (* --- list state: arrived keeps order, empty texts --- *)
  let state =
    A.arrived A.empty_list_state (Ok [ cron_row; failed_row; paused_row ])
  in
  check "arrived sorted"
    (List.map (fun (row : A.row) -> row.id) (A.ordered_rows state)
     = [ "aut_2"; "aut_1"; "aut_3" ]);
  let state2 = A.arrived state (Ok [ paused_row; cron_row ]) in
  check "arrived keeps order, drops gone"
    (List.map (fun (row : A.row) -> row.id) (A.ordered_rows state2)
     = [ "aut_1"; "aut_3" ]);
  check "empty loading"
    (fst (A.empty_text A.empty_list_state false)
     = "Loading automations\xe2\x80\xa6");
  check "empty none"
    (fst (A.empty_text (A.arrived A.empty_list_state (Ok [])) false)
     = "No automations in this project yet");
  check "empty no match"
    (fst (A.empty_text state true) = "No automation matches");
  check "empty disabled"
    (fst
       (A.empty_text
          (A.arrived A.empty_list_state
             (Error
                "Automations are disabled. Set automations to true in \
                 config to enable them."))
          false)
     = "Automations are turned off on the server");
  check "empty error"
    (A.empty_text
       (A.arrived A.empty_list_state (Error "boom\nmore"))
       false
     = ("Could not load automations: boom", true));
  check "creatable gated by disabled"
    (not
       (A.creatable
          {
            (A.arrived A.empty_list_state
               (Error "Automations are disabled. x"))
            with
            creatable = true;
          }));
  check "dialog size"
    (A.dialog_size 120 = Tui_dialog.Xlarge
    && A.dialog_size 119 = Tui_dialog.Large);

  (* --- list dialog builder --- *)
  let theme = Tui_theme.default in
  let dialog =
    A.list_dialog ~theme ~color_enabled:false ~terminal_width:140 ~now
      ~zone ~directory:"/home/u/proj" ~selected:(Some "aut_2")
      ~focus:None { state with creatable = true }
  in
  check "list title" (dialog.title = "Automations");
  check "list placeholder basename"
    (dialog.title_placeholder = "Search automations in proj");
  check "list search in title" dialog.search_in_title;
  check "list footer order"
    (dialog.footer_actions
     = [
         ("new", "ctrl+a");
         ("pause", "space");
         ("run now", "ctrl+r");
         ("delete", "ctrl+d");
       ]);
  check "list footer secondary new" (dialog.footer_secondary = 1);
  check "list rows" (List.length dialog.options = 3);
  let armed_dialog =
    A.list_dialog ~theme ~color_enabled:false ~terminal_width:140 ~now
      ~zone ~directory:"/proj" ~selected:(Some "aut_1") ~focus:None
      { state with creatable = false; armed = Some "aut_1" }
  in
  check "armed row title"
    (List.exists
       (fun (item : Tui_dialog.item) ->
         item.title = "Press ctrl+d again to confirm")
       armed_dialog.options);
  check "no new when not creatable"
    (not
       (List.exists
          (fun (title, _) -> title = "new")
          armed_dialog.footer_actions));
  let refused_dialog =
    A.list_dialog ~theme ~color_enabled:false ~terminal_width:140 ~now
      ~zone ~directory:"/proj" ~selected:(Some "aut_1") ~focus:None
      { state with refused = Some ("aut_1", "Resume it first") }
  in
  check "refused row description"
    (List.exists
       (fun (item : Tui_dialog.item) ->
         item.description = Some "Resume it first")
       refused_dialog.options);

  (* --- working directory menu --- *)
  let menu =
    A.working_directory_dialog ~theme ~color_enabled:false
      ~directory:"/home/u/proj" ()
  in
  check "menu title" (menu.title = "Working directory");
  check "menu no filter" (not menu.render_filter);
  check "menu items"
    (List.map
       (fun (item : Tui_dialog.item) -> (item.value, item.title))
       menu.options
     = [
         ("location.copy", "Copy path");
         ("location.open", "Reveal folder");
         ("session.move", "Workspaces");
       ]);
  check "menu copy description is path"
    ((List.hd menu.options).description = Some "/home/u/proj");
  let menu_missing =
    A.working_directory_dialog ~theme ~color_enabled:false
      ~directory:"/nope" ~exists:false ()
  in
  check "menu hides reveal when missing"
    (List.length menu_missing.options = 2);

  (* --- detail builder --- *)
  let detail =
    A.detail ~theme ~terminal_width:140 ~terminal_height:40 ~now ~zone
      ~directory:"/proj" ~home:"/home/u" ~running:false ~armed:false
      ~refused:None ~session_title:(fun _ -> None) failed_row
  in
  check "detail title" (detail.title = "Nightly build");
  check "detail prefix"
    (detail.title_prefix = "Automations \xe2\x80\xba ");
  check "detail failed" detail.failed;
  check "detail footer fix first"
    (List.hd detail.footer_actions = ("fix in session", "f"));
  check "detail secondary count" (detail.footer_secondary >= 1);
  let detail_text =
    String.concat "\n"
      (List.map
         (fun segments -> String.concat "" (List.map fst segments))
         detail.lines)
  in
  check "detail shell body" (contains detail_text "$ make all");
  check "detail output" (contains detail_text "error: boom");
  check "detail session none" (detail.session = None);

  (* --- app state machine --- *)
  let session =
    Session.create_new ~projectID:"proj-1"
      ~location:{ Session.directory = "/proj"; workspaceID = None } ()
  in
  let tui =
    Tui.create ~agent:"build" ~model:"m" ~provider:"opencode"
      ~directory:"/proj" ~color_enabled:false session
  in
  let app = Tui_app.create ~width:140 ~height:40 tui in
  (* dispatch automations.list opens + fetches *)
  let app, action = Tui_app.dispatch_command app "automations.list" in
  check "dispatch fetch action"
    (action = Tui_app.Automations_fetch "/proj");
  check "dispatch opens dialog"
    (match app.dialog with
     | Some (Tui_app.Automations, _) -> true
     | _ -> false);
  let app =
    Tui_app.set_automations_result app
      (Ok [ cron_row; failed_row; paused_row ]) true
  in
  let rendered =
    String.concat "\n" (Tui_app.render_lines ~width:140 ~height:40 app)
  in
  check "list renders names" (contains rendered "Morning brief");
  check "list renders schedule" (contains rendered "Weekdays");
  (* ctrl+a drafts /automation on home *)
  let app_new, action =
    Tui_app.step_term_event app (`Key (`ASCII 'a', [ `Ctrl ]))
  in
  check "ctrl+a continue" (action = Tui_app.Continue);
  check "ctrl+a draft" (app_new.input.text = "/automation ");
  check "ctrl+a closes dialog" (app_new.dialog = None);
  (* space toggles selected (failed row first, active -> pause) *)
  let app_space, action =
    Tui_app.step_term_event app (`Key (`ASCII ' ', []))
  in
  check "space toggle action"
    (action
     = Tui_app.Automation_action ("aut_2", Tui_app.Automation_toggle));
  ignore app_space;
  (* typing into search: space goes to filter *)
  let app_typed, _ =
    Tui_app.step_term_event app (`Key (`ASCII 'm', []))
  in
  let app_typed, action =
    Tui_app.step_term_event app_typed (`Key (`ASCII ' ', []))
  in
  check "space in search no toggle" (action = Tui_app.Continue);
  check "search filter has space"
    (match app_typed.dialog with
     | Some (_, dialog) -> dialog.filter = "m "
     | None -> false);
  (* ctrl+d arms, second ctrl+d deletes *)
  let app_armed, action =
    Tui_app.step_term_event app (`Key (`ASCII 'd', [ `Ctrl ]))
  in
  check "delete arm no action" (action = Tui_app.Continue);
  let rendered =
    String.concat "\n"
      (Tui_app.render_lines ~width:140 ~height:40 app_armed)
  in
  check "delete arm row" (contains rendered "Press ctrl+d again");
  let _app_deleted, action =
    Tui_app.step_term_event app_armed (`Key (`ASCII 'd', [ `Ctrl ]))
  in
  check "delete confirm action"
    (action
     = Tui_app.Automation_action ("aut_2", Tui_app.Automation_delete));
  (* enter opens detail, esc backs to list *)
  let app_detail, _ =
    Tui_app.step_term_event app (`Key (`Enter, []))
  in
  check "enter opens detail panel"
    (match app_detail.panel with
     | Some (Tui_app.Automation_detail, _) -> true
     | _ -> false);
  let rendered =
    String.concat "\n"
      (Tui_app.render_lines ~width:140 ~height:40 app_detail)
  in
  check "detail renders breadcrumb" (contains rendered "Automations");
  check "detail renders fix" (contains rendered "fix in session");
  let app_back, _ =
    Tui_app.step_term_event app_detail (`Key (`Escape, []))
  in
  check "esc back to list"
    (match app_back.dialog with
     | Some (Tui_app.Automations, _) -> true
     | _ -> false);
  (* f drafts fix prompt *)
  let app_fix, _ =
    Tui_app.step_term_event app_detail (`Key (`ASCII 'f', []))
  in
  check "fix draft"
    (contains app_fix.input.text "Fix the failing automation");
  (* working directory dispatch + selection guard *)
  let app_wd, _ = Tui_app.dispatch_command app "workspace.directory" in
  check "working directory opens"
    (match app_wd.dialog with
     | Some (Tui_app.Working_directory, _) -> true
     | _ -> false);
  let app_sel =
    {
      (Tui_app.create ~width:140 ~height:40 tui) with
      text_selection = Some ((0, 0), (3, 0));
    }
  in
  let app_sel, _ =
    Tui_app.dispatch_command app_sel "workspace.directory"
  in
  check "selection guard keeps closed" (app_sel.dialog = None);
  (* copy select -> action, result closes with toast *)
  let app_copy, action =
    Tui_app.step_term_event app_wd (`Key (`Enter, []))
  in
  check "copy action"
    (action = Tui_app.Working_directory_copy "/proj");
  let app_copied = Tui_app.set_working_directory_copy_result app_copy true in
  check "copy success closes" (app_copied.dialog = None);
  let app_copy_fail =
    Tui_app.set_working_directory_copy_result app_copy false
  in
  check "copy failure stays open" (app_copy_fail.dialog <> None);
  (* home /cd pending label *)
  let home_app = Tui_app.create ~width:140 ~height:40 tui in
  let app_cd, action = Tui_app.submit_prompt home_app "/cd /tmp/elsewhere" in
  check "cd action" (action = Tui_app.Cd_directory "/tmp/elsewhere");
  check "pending set" (app_cd.pending_directory = Some "/tmp/elsewhere");
  let rendered =
    String.concat "\n" (Tui_app.render_lines ~width:140 ~height:40 app_cd)
  in
  check "pending label renders" (contains rendered "/tmp/elsewhere");
  let app_cd_rel, _ = Tui_app.submit_prompt home_app "/cd sub" in
  check "pending relative resolved"
    (app_cd_rel.pending_directory = Some "/proj/sub");
  print_endline "par298 ok"
