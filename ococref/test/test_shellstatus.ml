(* shellstatus: shell running-state visibility vs opencode
   v2.6.6 ShellDisplay (routes/session/index.tsx) + prompt
   footer live counts.  Gaps locked here:
   - a running shell part polls shell.output every 1s and
     previews the tail (10-line budget, "(N earlier lines)");
     ococ painted no output until the call settled, and the
     running part carried no shellID to poll with (the
     original publishes context.progress({shellID}) at spawn).
   - a backgrounded part (completed, metadata status running)
     keeps its spinner + " Background " badge and no "$"
     prefix while the shell runs, collapsed output unpolled,
     expanded output live; ococ froze the spinner at turn end
     (frame only advanced while a turn ran, and the completed
     message's lines were render-cached).
   - idle with background work: the footer live pill
     ("N shells") stays and animates; after the shell exits
     it disappears. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("shellstatus: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let join = String.concat "\n"
let str k v = (k, Message.String v)

let tool state =
  Message.Tool
    {
      id = "tool-1";
      name = "shell";
      executed = None;
      native = None;
      state;
      time_created = 0L;
      time_ran = None;
      time_completed = None;
    }

let lines ?(expanded_keys = []) ?(frame = 0) part =
  join
    (Tui_message.tool_part_lines ~color:false ~width:80 ~frame
       ~expanded_keys part)

let write_file path text =
  let channel = open_out path in
  output_string channel text;
  close_out channel

let append_file path text =
  let channel =
    open_out_gen [ Open_wronly; Open_append; Open_binary ] 0o600 path
  in
  output_string channel text;
  close_out channel

let numbered first last =
  String.concat ""
    (List.init (last - first + 1) (fun i ->
         Printf.sprintf "line%d\n" (first + i)))

let spinner_glyphs =
  [ "⠋"; "⠙"; "⠹"; "⠸"; "⠼"; "⠴"; "⠦"; "⠧"; "⠇"; "⠏" ]

let has_spinner text =
  List.exists (contains text) spinner_glyphs

let () =
  Background_jobs.clear ();
  (* --- foreground running: live tail preview --- *)
  let path = Filename.temp_file "shellstatus_" ".out" in
  write_file path (numbered 1 30);
  let _job =
    Background_jobs.register ~session_id:"ses_shellstatus"
      ~kind:Background_jobs.Shell ~id:"sh_live" ~backgrounded:false
      ~command:"make all" ~path ()
  in
  let running_part =
    tool
      (Message.Running
         {
           input = [ str "command" "make all" ];
           metadata = [ str "shellID" "sh_live" ];
           data = None;
         })
  in
  let text = lines running_part in
  check "running spinner replaces $" (has_spinner text);
  check "running no $ prefix" (not (contains text "$ make"));
  check "running preview tail" (contains text "line30");
  check "running preview hides head" (not (contains text "line1\n"));
  check "running earlier label" (contains text "(23 earlier lines)");
  (* 1s poll throttle: an append inside the window is not
     painted yet, then lands on the next poll *)
  append_file path "line31\n";
  check "poll throttled to 1s"
    (not (contains (lines running_part) "line31"));
  Unix.sleepf 1.1;
  let text = lines running_part in
  check "poll picks up append" (contains text "line31");
  check "earlier label advances" (contains text "(24 earlier lines)");
  (* expanded shows the whole retained output *)
  let text = lines ~expanded_keys:[ "shell tool-1" ] running_part in
  check "expanded full output"
    (contains text "line1" && contains text "line31");

  (* --- background: spinner + badge, collapsed unpolled --- *)
  let bg_path = Filename.temp_file "shellstatus_bg_" ".out" in
  write_file bg_path (numbered 1 5);
  let bg_job =
    Background_jobs.register ~session_id:"ses_shellstatus"
      ~kind:Background_jobs.Shell ~id:"sh_bg" ~command:"make all"
      ~path:bg_path ()
  in
  let bg_part =
    tool
      (Message.Completed
         {
           input = [ str "command" "make all" ];
           content = [ Message.ToolText { text = "moved to background" } ];
           metadata =
             Some [ str "status" "running"; str "shellID" "sh_bg" ];
         })
  in
  let text = lines bg_part in
  check "background badge" (contains text "Background");
  check "background spinner continues" (has_spinner text);
  check "background no $ prefix" (not (contains text "$ make"));
  check "background collapsed hides output"
    (not (contains text "line5"));
  let text = lines ~expanded_keys:[ "shell tool-1" ] bg_part in
  check "background expanded live output" (contains text "line5");
  check "background expanded badge" (contains text "Background");
  (* settle: final lines drain, spinner stops, $ returns *)
  append_file bg_path "final-line\n";
  Background_jobs.settle bg_job Background_jobs.Completed "";
  let text = lines ~expanded_keys:[ "shell tool-1" ] bg_part in
  check "background drain on exit" (contains text "final-line");
  check "background spinner stops" (not (has_spinner text));
  check "background $ returns" (contains text "$ make all");

  (* --- idle footer: pill visible + frame animates --- *)
  Background_jobs.clear ();
  let session = Session.create "ses_shellstatus" in
  let state =
    Tui_wiring.create_state ~width:100 ~height:30 ~directory:"."
      ~data:Tui_wiring.empty_data session
  in
  check "idle no pill"
    (not
       (contains
          (join (Tui_app.render_lines ~color:false ~width:100 ~height:30 state))
          "1 shell"));
  check "idle not animating" (not (Tui_app.animation_active state));
  let job =
    Background_jobs.register ~session_id:"ses_shellstatus"
      ~kind:Background_jobs.Shell ~id:"sh_footer" ~command:"sleep 9"
      ~path ()
  in
  let text =
    join (Tui_app.render_lines ~color:false ~width:100 ~height:30 state)
  in
  check "idle footer pill" (contains text "1 shell");
  check "idle background animates" (Tui_app.animation_active state);
  let frame_before = state.Tui_app.live.Tui_live.frame in
  let state = Tui_app.tick state in
  check "idle tick advances frame"
    (state.Tui_app.live.Tui_live.frame > frame_before);
  Background_jobs.settle job Background_jobs.Completed "";
  let text =
    join (Tui_app.render_lines ~color:false ~width:100 ~height:30 state)
  in
  check "pill disappears on exit" (not (contains text "1 shell"));
  check "animation stops on exit"
    (not (Tui_app.animation_active state));

  (* --- spawn publishes the shell ID (context.progress) --- *)
  Background_jobs.clear ();
  let started = ref None in
  (match
     Tool_bash.execute
       ~authorize:(fun _ -> Ok ())
       ~cwd:(Filename.get_temp_dir_name ())
       ~session_id:"ses_shellstatus"
       ~on_started:(fun shell_id -> started := Some shell_id)
       {
         Tool_bash.command = "sleep 2";
         workdir = None;
         timeout = None;
         background = Some true;
       }
   with
   | Ok output ->
       check "background result running"
         (output.Tool_bash.status = Tool_bash.Running);
       check "on_started shell id"
         (!started = output.Tool_bash.shell_id && !started <> None);
       (match !started with
        | Some shell_id ->
            check "job registered at spawn"
              (match Background_jobs.find_any shell_id with
               | Some job ->
                   job.Background_jobs.status = Background_jobs.Running
                   && job.Background_jobs.path <> None
               | None -> false);
            ignore
              (Background_jobs.cancel ~quiet:true "ses_shellstatus"
                 shell_id)
        | None -> check "started id present" false)
   | Error message -> failwith message);
  Background_jobs.clear ();
  print_endline "test_shellstatus ok"
