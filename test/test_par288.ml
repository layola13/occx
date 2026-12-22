(* par288: subagent / todo / jobs / background task UI rescan
   vs upstream v2.6.6 (packages/tui TS + cli-rs tui text only).

   Gaps fixed:
   - Subagents tab cost is the child's own cost (client data.ts
     session.cost: parentID -> own, root -> family sum), not the
     subtree sum; archived descendants and their subtrees stay in
     sessionFamily (data.session.list() as loaded).
   - Jobs tab rows show jobProgress (util/session.ts): percent of
     progress/total clamped+rounded, else message, else phase.
     Video progress now reaches the row: generate_ops' progress
     callback records it in the background registry (job.ts
     jobs.progress), job.list carries it, the row prints it.
   - scriptLabel falls back to the job title ("Code Mode script",
     codemode/job.ts), not "Script", and trims lines with JS trim.
   - Jobs elapsed top unit is days (util/duration.ts), not hours
     past 24h.
   - Shell tab / footer pill count running shells of the session,
     foreground included (store/shells.rs session_shells,
     shell-tab.tsx); listed scripts are backgrounded only
     (job/list.ts, jobs-tab.tsx listedJobs), so a foreground
     execute blocking its call is not a Scripts row yet.

   Checked with no gap: todo tool block / sidebar Todo section
   (markers, fold >2, remaining count, revert boundary),
   subagent tool row (icon/continuation/model/cost), background
   hint (3s, shell or background-capable execute, shortcut gate),
   composer box/hints/keys, busyTab order, jobLabel kind/title/
   detail, interrupt cancelling owned jobs. The cli-rs popup /
   child chrome (deviation X04) remains unadopted: the drawer
   stays, as earlier lines settled. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par288: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let entry ~id ~title ?parent_id ?(archived = false) ?(cost = 0.) () =
  Tui_dialog.make_session_entry ~id ~title ~directory:"/tmp/proj"
    ?parent_id ~archived ~cost ()

let make_state ?(sessions = []) session =
  let tui =
    Tui.create ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width:120 ~height:36 ~sessions
    ~composer:(Tui_sidebar.create_composer ~open_:true ())
    tui

let execute_message ~job_id ~code : Message.t =
  Message.Assistant
    {
      base = Message.base ();
      agent = "build";
      model =
        { Message.id = "opus"; providerID = "claude"; variant = None };
      credentialID = None;
      content =
        [
          Message.Tool
            {
              id = "t1";
              name = "execute";
              executed = None;
              native = None;
              time_created = 0L;
              time_ran = None;
              time_completed = None;
              state =
                Message.Completed
                  {
                    input = [ ("code", Message.String code) ];
                    content = [];
                    metadata =
                      Some [ ("jobID", Message.String job_id) ];
                  };
            };
        ];
      snapshot = None;
      finish = Some "stop";
      rawFinish = None;
      native = None;
      cost = None;
      tokens = None;
      error = None;
      retry = None;
      time_first_token = None;
      time_streamed = None;
      time_completed = None;
    }

let () =
  (* --- elapsed: Locale.duration top unit is days --- *)
  let elapsed = Tui_app.elapsed_label_of_ms in
  check "elapsed under minute" (elapsed 59_999. = "59s");
  check "elapsed minute" (elapsed 60_000. = "1m 0s");
  check "elapsed under hour" (elapsed 3_599_000. = "59m 59s");
  check "elapsed hour" (elapsed 3_600_000. = "1h 0m");
  check "elapsed under day" (elapsed 86_340_000. = "23h 59m");
  check "elapsed day" (elapsed 86_400_000. = "1d 0h");
  check "elapsed days" (elapsed 183_600_000. = "2d 3h");
  check "elapsed negative clamps" (elapsed (-5_000.) = "0s");

  (* --- jobProgress --- *)
  let progress fields =
    Tui_app.job_progress_label (Some (Json.Object fields))
  in
  let num name value = (name, Json.Number value) in
  check "progress share of total"
    (progress [ num "progress" "1"; num "total" "4" ] = Some "25%");
  check "progress bare share rounds"
    (progress [ num "progress" "0.426" ] = Some "43%");
  check "progress clamps above one"
    (progress [ num "progress" "3"; num "total" "2" ] = Some "100%");
  check "progress total zero is bare share"
    (progress [ num "progress" "0.5"; num "total" "0" ] = Some "50%");
  check "progress message before phase"
    (progress
       [
         ("message", Json.String "Rendering");
         ("phase", Json.String "render");
       ]
     = Some "Rendering");
  check "progress phase fallback"
    (progress [ ("phase", Json.String "queued") ] = Some "queued");
  check "progress share beats message"
    (progress
       [ num "progress" "0.1"; ("message", Json.String "Rendering") ]
     = Some "10%");
  check "progress none" (Tui_app.job_progress_label None = None);
  check "progress empty" (progress [] = None);

  (* --- subagents tab: own cost, archived family members --- *)
  let session = Session.create ~title:"Root" "ses_root" in
  let sessions =
    [
      entry ~id:"ses_root" ~title:"Root" ~cost:10. ();
      entry ~id:"ses_child" ~title:"Explore work"
        ~parent_id:"ses_root" ~cost:1.5 ();
      entry ~id:"ses_grand" ~title:"Deep work"
        ~parent_id:"ses_child" ~cost:2.5 ();
      entry ~id:"ses_arch" ~title:"Old work" ~parent_id:"ses_root"
        ~archived:true ();
      entry ~id:"ses_arch_child" ~title:"Old deep"
        ~parent_id:"ses_arch" ~cost:0.25 ();
    ]
  in
  let state = make_state ~sessions session in
  let all = Tui_app.subagent_all_entries state in
  let label_of id =
    List.find_map
      (fun (entry_id, label, suffix, _) ->
        if entry_id = id then Some (label ^ suffix) else None)
      all
  in
  check "child row own cost, not subtree"
    (match label_of "ses_child" with
     | Some label ->
         contains label "$1.50" && not (contains label "$4.00")
     | None -> false);
  check "grandchild row own cost"
    (match label_of "ses_grand" with
     | Some label -> contains label "$2.50"
     | None -> false);
  check "archived child stays in family"
    (label_of "ses_arch" <> None);
  check "archived subtree stays in family"
    (match label_of "ses_arch_child" with
     | Some label -> contains label "└─ " && contains label "$0.25"
     | None -> false);

  (* --- scriptLabel: title fallback, JS trim --- *)
  let job : Codemode_exec.job_info =
    { id = "job_x"; session_id = "ses_root"; started_at = 0. }
  in
  check "script label title fallback"
    (Tui_app.script_label state job = "Code Mode script");
  ignore (Session.add_message session
    (execute_message ~job_id:"job_x" ~code:"\u{3000}\n  \n"));
  check "script label blank code fallback"
    (Tui_app.script_label state job = "Code Mode script");
  ignore (Session.add_message session
    (execute_message ~job_id:"job_x"
       ~code:"\u{3000}\n\u{3000}run thing  \nmore"));
  check "script label first JS-trimmed line"
    (Tui_app.script_label state job = "run thing");

  (* --- jobs row progress + shell listing --- *)
  Background_jobs.clear ();
  let video =
    Background_jobs.register ~session_id:"ses_root"
      ~kind:Background_jobs.Video ~id:"job_video"
      ~path:"/tmp/out/clip.mp4" ()
  in
  Background_jobs.set_progress_by_id "job_video"
    (Json.Object
       [ ("progress", Json.Number "1"); ("total", Json.Number "2") ]);
  check "progress recorded on job"
    (video.progress <> None);
  check "job list json carries progress"
    (contains
       (Json.to_string (Server_gap.job_json video))
       "\"progress\"");
  let foreground_shell =
    Background_jobs.register ~session_id:"ses_root"
      ~kind:Background_jobs.Shell ~id:"shell_fg" ~command:"sleep 9"
      ~backgrounded:false ()
  in
  ignore foreground_shell;
  check "foreground shell is a running shell"
    (List.map
       (fun (job : Background_jobs.job) -> job.id)
       (Tui_app.running_shell_jobs state)
     = [ "shell_fg" ]);
  check "foreground shell is not a listed job"
    (Background_jobs.list "ses_root"
     |> List.for_all
          (fun (job : Background_jobs.job) -> job.id <> "shell_fg"));
  let composer = Tui_app.composer_with_live_jobs state in
  let job_rows =
    Option.value (List.assoc_opt Tui_sidebar.Jobs composer.entries)
      ~default:[]
  in
  (* par354: progress+elapsed are the row's right-edge suffix *)
  let job_suffixes =
    Option.value
      (List.assoc_opt Tui_sidebar.Jobs composer.entry_suffixes)
      ~default:[]
  in
  check "jobs row shows progress"
    (List.exists (fun row -> contains row "clip.mp4") job_rows
    && List.exists (fun row -> contains row "50%") job_suffixes);
  let shell_rows =
    Option.value (List.assoc_opt Tui_sidebar.Shell composer.entries)
      ~default:[]
  in
  check "shell tab lists foreground shell" (shell_rows = [ "sleep 9" ]);
  Background_jobs.settle video Background_jobs.Completed "";
  Background_jobs.set_progress_by_id "job_video"
    (Json.Object [ ("progress", Json.Number "1") ]);
  check "settled job progress stands"
    (match video.progress with
     | Some (Json.Object fields) -> List.mem_assoc "total" fields
     | _ -> false);
  Background_jobs.clear ();
  print_endline "par288 ok"
